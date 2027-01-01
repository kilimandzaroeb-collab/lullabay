from __future__ import annotations

import hashlib
import mimetypes
import os
import re
import sqlite3
import stat
import tempfile
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path

SOURCE_ID_RE = re.compile(r"[a-z0-9][a-z0-9._-]{0,95}")
RIGHTS_STATUSES = {"owner_confirmed", "public_domain", "synthetic_test"}
CHUNK_SIZE = 1024 * 1024
DEFAULT_MAX_BYTES = 1024 * 1024 * 1024


class SourceRegistryError(ValueError):
    """Raised when a local source cannot safely be registered."""


@dataclass(frozen=True)
class SourceRecord:
    source_id: str
    version: int
    sha256: str
    rights_status: str
    rights_basis: str
    byte_size: int
    media_type: str
    registered_at: str


class SourceRegistry:
    """Local, content-addressed source store; it has no network or parser code.

    The selected source file is copied into the caller-provided store. Original
    filenames and absolute paths are not kept in the registry. Rights fields are
    operator declarations, not legal verification.
    """

    def __init__(self, store_root: str | Path, *, max_bytes: int = DEFAULT_MAX_BYTES) -> None:
        if type(max_bytes) is not int or max_bytes < 1:
            raise ValueError("max_bytes musi być dodatnią liczbą całkowitą.")
        requested_root = Path(store_root).expanduser()
        if requested_root.is_symlink():
            raise SourceRegistryError("Katalog magazynu nie może być dowiązaniem symbolicznym.")
        self.root = requested_root.resolve()
        self.originals_root = self.root / "originals"
        self.staging_root = self.root / ".staging"
        self.db_path = self.root / "registry.sqlite3"
        self.max_bytes = max_bytes
        _prepare_store_root(self.root)
        _make_private_directory(self.originals_root)
        _make_private_directory(self.staging_root)
        self._initialize_database()

    def register_file(
        self,
        file_path: str | Path,
        *,
        source_id: str,
        version: int,
        rights_status: str,
        rights_basis: str,
        confirm_rights: bool = False,
        allow_synthetic: bool = False,
    ) -> SourceRecord:
        """Copy a caller-selected file locally, hash it, and register the version.

        This does not extract text, perform OCR, or make any network request.
        `confirm_rights` is required for real-material statuses; it records an
        explicit operator assertion but does not establish the legal facts.
        """
        self._validate_registration(
            source_id=source_id,
            version=version,
            rights_status=rights_status,
            rights_basis=rights_basis,
            confirm_rights=confirm_rights,
            allow_synthetic=allow_synthetic,
        )
        source_path = Path(file_path).expanduser()
        if source_path.is_symlink():
            raise SourceRegistryError("Nie rejestruję ścieżki będącej dowiązaniem symbolicznym.")
        try:
            source_path = source_path.resolve(strict=True)
            source_stat = source_path.stat()
        except OSError as error:
            raise SourceRegistryError("Nie można otworzyć wskazanego pliku źródłowego.") from error
        if not stat.S_ISREG(source_stat.st_mode):
            raise SourceRegistryError("Źródło musi być zwykłym plikiem, nie katalogiem ani urządzeniem.")
        if source_stat.st_size <= 0:
            raise SourceRegistryError("Pusty plik nie może zostać zarejestrowany.")
        if source_stat.st_size > self.max_bytes:
            raise SourceRegistryError(f"Plik przekracza limit {self.max_bytes} bajtów.")

        staged_path, digest, byte_size = self._stage_and_hash(source_path, source_stat)
        try:
            media_type = mimetypes.guess_type(source_path.name)[0] or "application/octet-stream"
            return self._commit_staged(
                staged_path,
                digest=digest,
                byte_size=byte_size,
                media_type=media_type,
                source_id=source_id,
                version=version,
                rights_status=rights_status,
                rights_basis=rights_basis.strip(),
            )
        finally:
            staged_path.unlink(missing_ok=True)

    def list_sources(self) -> list[SourceRecord]:
        connection = self._connect()
        try:
            rows = connection.execute(
                """SELECT source_id, version, sha256, rights_status, rights_basis,
                          byte_size, media_type, registered_at
                   FROM sources ORDER BY source_id, version"""
            ).fetchall()
            return [_record_from_row(row) for row in rows]
        finally:
            connection.close()

    def get_source(self, source_id: str, version: int) -> SourceRecord:
        connection = self._connect()
        try:
            row = connection.execute(
                """SELECT source_id, version, sha256, rights_status, rights_basis,
                          byte_size, media_type, registered_at
                   FROM sources WHERE source_id = ? AND version = ?""",
                (source_id, version),
            ).fetchone()
            if row is None:
                raise SourceRegistryError("Nie znaleziono zarejestrowanej wersji źródła.")
            return _record_from_row(row)
        finally:
            connection.close()

    def resolve_original(self, source_id: str, version: int, *, verify_hash: bool = True) -> Path:
        """Resolve a registered original for a future local extractor.

        `verify_hash=True` re-hashes the file before returning it, so a changed
        object is not silently passed to later processing stages.
        """
        record = self.get_source(source_id, version)
        object_path = self._object_path(record.sha256)
        if not object_path.is_file() or object_path.is_symlink():
            raise SourceRegistryError("Brakuje zwykłego pliku oryginału w lokalnym magazynie.")
        if verify_hash:
            _verify_object(object_path, record.sha256)
        return object_path

    def _validate_registration(
        self,
        *,
        source_id: str,
        version: int,
        rights_status: str,
        rights_basis: str,
        confirm_rights: bool,
        allow_synthetic: bool,
    ) -> None:
        if not isinstance(source_id, str) or not SOURCE_ID_RE.fullmatch(source_id):
            raise SourceRegistryError("source_id musi być małym identyfikatorem ASCII z cyframi, '.'/'_'/'-'.")
        if type(version) is not int or version < 1:
            raise SourceRegistryError("version musi być dodatnią liczbą całkowitą.")
        if type(confirm_rights) is not bool or type(allow_synthetic) is not bool:
            raise SourceRegistryError("confirm_rights i allow_synthetic muszą być bool.")
        if not isinstance(rights_status, str) or rights_status not in RIGHTS_STATUSES:
            raise SourceRegistryError("rights_status musi być owner_confirmed, public_domain albo synthetic_test.")
        if not isinstance(rights_basis, str) or not rights_basis.strip() or len(rights_basis) > 500:
            raise SourceRegistryError("rights_basis jest wymagane (maksymalnie 500 znaków).")
        if rights_status == "synthetic_test":
            if not allow_synthetic:
                raise SourceRegistryError("synthetic_test wymaga jawnego allow_synthetic=True.")
        elif not confirm_rights:
            raise SourceRegistryError(
                "Wymagane jawne potwierdzenie praw do przetwarzania (`confirm_rights=True`)."
            )

    def _stage_and_hash(self, source_path: Path, original_stat: os.stat_result) -> tuple[Path, str, int]:
        fd, temp_name = tempfile.mkstemp(prefix="source-", suffix=".pending", dir=self.staging_root)
        staged_path = Path(temp_name)
        digest = hashlib.sha256()
        total = 0
        source_fd: int | None = None
        try:
            if hasattr(os, "O_NOFOLLOW"):
                source_fd = os.open(source_path, os.O_RDONLY | os.O_NOFOLLOW)
            else:
                source_fd = os.open(source_path, os.O_RDONLY)
            with os.fdopen(source_fd, "rb") as source_handle, os.fdopen(fd, "wb") as target_handle:
                source_fd = None
                source_before = os.fstat(source_handle.fileno())
                if not stat.S_ISREG(source_before.st_mode):
                    raise SourceRegistryError("Źródło zmieniło się i nie jest już zwykłym plikiem.")
                while True:
                    chunk = source_handle.read(CHUNK_SIZE)
                    if not chunk:
                        break
                    total += len(chunk)
                    if total > self.max_bytes:
                        raise SourceRegistryError(f"Plik przekracza limit {self.max_bytes} bajtów.")
                    digest.update(chunk)
                    target_handle.write(chunk)
                target_handle.flush()
                os.fsync(target_handle.fileno())
                source_after = os.fstat(source_handle.fileno())
                stable_before = (
                    source_before.st_dev,
                    source_before.st_ino,
                    source_before.st_size,
                    source_before.st_mtime_ns,
                )
                stable_after = (
                    source_after.st_dev,
                    source_after.st_ino,
                    source_after.st_size,
                    source_after.st_mtime_ns,
                )
                if stable_before != stable_after or total != original_stat.st_size:
                    raise SourceRegistryError("Plik źródłowy zmienił się podczas kopiowania; spróbuj ponownie.")
            _chmod_file(staged_path)
            return staged_path, digest.hexdigest(), total
        except Exception:
            if source_fd is not None:
                os.close(source_fd)
            staged_path.unlink(missing_ok=True)
            raise

    def _commit_staged(
        self,
        staged_path: Path,
        *,
        digest: str,
        byte_size: int,
        media_type: str,
        source_id: str,
        version: int,
        rights_status: str,
        rights_basis: str,
    ) -> SourceRecord:
        object_path = self._object_path(digest)
        _make_private_directory(object_path.parent)
        connection = self._connect()
        created_blob = False
        try:
            connection.execute("BEGIN IMMEDIATE")
            existing = connection.execute(
                "SELECT * FROM sources WHERE source_id = ? AND version = ?",
                (source_id, version),
            ).fetchone()
            if existing is not None:
                same_version = (
                    existing["sha256"] == digest
                    and existing["rights_status"] == rights_status
                    and existing["rights_basis"] == rights_basis
                    and existing["byte_size"] == byte_size
                    and existing["media_type"] == media_type
                )
                if not same_version:
                    raise SourceRegistryError(
                        "Ta wersja source_id jest już zarejestrowana z inną treścią lub metadanymi."
                    )
                if object_path.exists():
                    _verify_object(object_path, digest)
                else:
                    os.replace(staged_path, object_path)
                    _chmod_file(object_path)
                    created_blob = True
                record = _record_from_row(existing)
            else:
                latest = connection.execute(
                    "SELECT MAX(version) FROM sources WHERE source_id = ?", (source_id,)
                ).fetchone()[0]
                if latest is not None and version <= latest:
                    raise SourceRegistryError("Nowa wersja musi mieć numer większy od ostatniej zarejestrowanej.")
                if object_path.exists():
                    _verify_object(object_path, digest)
                else:
                    os.replace(staged_path, object_path)
                    _chmod_file(object_path)
                    created_blob = True
                registered_at = _utc_now()
                connection.execute(
                    """INSERT INTO sources(
                        source_id, version, sha256, rights_status, rights_basis,
                        byte_size, media_type, object_relpath, registered_at
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)""",
                    (
                        source_id,
                        version,
                        digest,
                        rights_status,
                        rights_basis,
                        byte_size,
                        media_type,
                        object_path.relative_to(self.root).as_posix(),
                        registered_at,
                    ),
                )
                record = SourceRecord(
                    source_id=source_id,
                    version=version,
                    sha256=digest,
                    rights_status=rights_status,
                    rights_basis=rights_basis,
                    byte_size=byte_size,
                    media_type=media_type,
                    registered_at=registered_at,
                )
            connection.commit()
            return record
        except Exception:
            connection.rollback()
            if created_blob:
                referenced = connection.execute(
                    "SELECT 1 FROM sources WHERE sha256 = ? LIMIT 1", (digest,)
                ).fetchone()
                if referenced is None:
                    object_path.unlink(missing_ok=True)
            raise
        finally:
            connection.close()

    def _object_path(self, digest: str) -> Path:
        if not re.fullmatch(r"[0-9a-f]{64}", digest):
            raise SourceRegistryError("Niepoprawny hash obiektu źródłowego.")
        return self.originals_root / digest[:2] / digest

    def _initialize_database(self) -> None:
        if self.db_path.is_symlink():
            raise SourceRegistryError("Plik rejestru nie może być dowiązaniem symbolicznym.")
        connection = self._connect()
        try:
            connection.executescript(
                """
                PRAGMA journal_mode = DELETE;
                CREATE TABLE IF NOT EXISTS sources (
                    source_id TEXT NOT NULL,
                    version INTEGER NOT NULL CHECK(version > 0),
                    sha256 TEXT NOT NULL CHECK(length(sha256) = 64),
                    rights_status TEXT NOT NULL CHECK(rights_status IN (
                        'owner_confirmed', 'public_domain', 'synthetic_test'
                    )),
                    rights_basis TEXT NOT NULL,
                    byte_size INTEGER NOT NULL CHECK(byte_size > 0),
                    media_type TEXT NOT NULL,
                    object_relpath TEXT NOT NULL,
                    registered_at TEXT NOT NULL,
                    PRIMARY KEY (source_id, version)
                );
                CREATE INDEX IF NOT EXISTS idx_sources_hash ON sources(sha256);
                CREATE TRIGGER IF NOT EXISTS sources_immutable_update
                  BEFORE UPDATE ON sources BEGIN SELECT RAISE(ABORT, 'sources_are_versioned'); END;
                CREATE TRIGGER IF NOT EXISTS sources_immutable_delete
                  BEFORE DELETE ON sources BEGIN SELECT RAISE(ABORT, 'sources_are_versioned'); END;
                """
            )
        finally:
            connection.close()
        _chmod_file(self.db_path)

    def _connect(self) -> sqlite3.Connection:
        connection = sqlite3.connect(self.db_path, timeout=30)
        connection.row_factory = sqlite3.Row
        connection.execute("PRAGMA foreign_keys = ON")
        connection.execute("PRAGMA busy_timeout = 30000")
        return connection


def _record_from_row(row: sqlite3.Row) -> SourceRecord:
    return SourceRecord(
        source_id=row["source_id"],
        version=row["version"],
        sha256=row["sha256"],
        rights_status=row["rights_status"],
        rights_basis=row["rights_basis"],
        byte_size=row["byte_size"],
        media_type=row["media_type"],
        registered_at=row["registered_at"],
    )


def _sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        while chunk := handle.read(CHUNK_SIZE):
            digest.update(chunk)
    return digest.hexdigest()


def _verify_object(path: Path, expected_sha256: str) -> None:
    if path.is_symlink() or not path.is_file():
        raise SourceRegistryError("Plik content-addressed nie jest zwykłym plikiem.")
    if _sha256_file(path) != expected_sha256:
        raise SourceRegistryError("Wykryto uszkodzony plik w magazynie content-addressed.")


def _utc_now() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="seconds").replace("+00:00", "Z")


def _prepare_store_root(path: Path) -> None:
    if path.exists():
        if not path.is_dir():
            raise SourceRegistryError("store musi być katalogiem dedykowanym temu rejestrowi.")
        if os.name == "posix" and stat.S_IMODE(path.stat().st_mode) & 0o077:
            raise SourceRegistryError(
                "Istniejący katalog store ma zbyt szerokie uprawnienia; ustaw 0700 albo wskaż nowy katalog."
            )
        return
    path.mkdir(parents=True, mode=0o700)
    if os.name == "posix":
        os.chmod(path, 0o700)


def _make_private_directory(path: Path) -> None:
    if path.is_symlink():
        raise SourceRegistryError("Podkatalog magazynu nie może być dowiązaniem symbolicznym.")
    path.mkdir(parents=True, exist_ok=True, mode=0o700)
    if os.name == "posix":
        os.chmod(path, 0o700)


def _chmod_file(path: Path) -> None:
    if path.exists() and os.name == "posix":
        os.chmod(path, 0o600)
