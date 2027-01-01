from __future__ import annotations

import hashlib
import io
import os
import sqlite3
import stat
from dataclasses import asdict, dataclass
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

from .source_registry import SourceRegistry, SourceRegistryError

EXTRACTOR_ID = "utf8-plain-text"
EXTRACTOR_VERSION = "1"
PDF_EXTRACTOR_ID = "pypdf-text-only"
PDF_EXTRACTOR_VERSION = "1"
SUPPORTED_MEDIA_TYPES = {"text/plain", "text/markdown", "text/x-markdown", "application/pdf"}
DEFAULT_MAX_BYTES = 20 * 1024 * 1024
DEFAULT_PDF_MAX_BYTES = 100 * 1024 * 1024
PDF_MAX_PAGES = 5_000
PDF_MAX_TEXT_CHARS = 20_000_000


class ExtractionError(ValueError):
    """Raised when local M2 extraction or its privacy guard fails."""


@dataclass(frozen=True)
class ExtractionRecord:
    extraction_id: int
    source_id: str
    source_version: int
    source_sha256: str
    extractor_id: str
    extractor_version: str
    media_type: str
    content_sha256: str
    byte_count: int
    char_count: int
    line_count: int
    segment_count: int
    created_at: str


@dataclass(frozen=True)
class TextSegment:
    segment_index: int
    locator: str
    text: str


class ExtractionStore:
    """Private M2 store for local UTF-8 text and embedded PDF-text extraction.

    It reads only a registered, hash-verified object from the caller-provided
    source store. PDF extraction uses pypdf's existing text layer only; it does
    not run OCR, call AI, or access the network. EPUB/DOCX are unsupported. The
    extracted text is stored separately from both M1 and M3.
    """

    def __init__(
        self,
        database_path: str | Path,
        source_store: str | Path,
        *,
        allow_synthetic: bool = False,
        confirm_local_processing: bool = False,
        max_bytes: int = DEFAULT_MAX_BYTES,
        max_pdf_bytes: int = DEFAULT_PDF_MAX_BYTES,
    ) -> None:
        if type(allow_synthetic) is not bool or type(confirm_local_processing) is not bool:
            raise ExtractionError("allow_synthetic i confirm_local_processing muszą być bool.")
        if type(max_bytes) is not int or max_bytes < 1:
            raise ExtractionError("max_bytes musi być dodatnią liczbą całkowitą.")
        if type(max_pdf_bytes) is not int or max_pdf_bytes < 1:
            raise ExtractionError("max_pdf_bytes musi być dodatnią liczbą całkowitą.")

        requested_db = Path(database_path).expanduser()
        if requested_db.is_symlink():
            raise ExtractionError("Plik bazy M2 nie może być dowiązaniem symbolicznym.")
        self.database_path = requested_db.resolve()

        requested_source_store = Path(source_store).expanduser()
        if requested_source_store.is_symlink():
            raise ExtractionError("Katalog source-store nie może być dowiązaniem symbolicznym.")
        self.source_store_path = requested_source_store.resolve()
        registry_file = self.source_store_path / "registry.sqlite3"
        if not self.source_store_path.is_dir() or not registry_file.is_file() or registry_file.is_symlink():
            raise ExtractionError("Wymagany jest wcześniej utworzony lokalny source-store M1.")
        try:
            self.source_registry = SourceRegistry(self.source_store_path)
        except (SourceRegistryError, sqlite3.Error, OSError) as error:
            raise ExtractionError(f"Nie można otworzyć lokalnego source-store M1: {error}") from error
        if (
            self.database_path == self.source_registry.db_path
            or self.database_path.is_relative_to(self.source_registry.root)
        ):
            raise ExtractionError("Baza ekstrakcji M2 musi być poza katalogiem M1/source-store.")

        self.allow_synthetic = allow_synthetic
        self.confirm_local_processing = confirm_local_processing
        self.max_bytes = max_bytes
        self.max_pdf_bytes = max_pdf_bytes
        _prepare_private_parent(self.database_path.parent)
        if self.database_path.is_symlink():
            raise ExtractionError("Plik bazy M2 nie może być dowiązaniem symbolicznym.")
        _reject_other_store_database(self.database_path)
        self._initialize_database()

    def extract(self, source_id: str, version: int) -> ExtractionRecord:
        """Extract UTF-8 text/Markdown or embedded PDF text locally, without OCR."""
        if not isinstance(source_id, str) or not source_id.strip():
            raise ExtractionError("source_id jest wymagane.")
        if type(version) is not int or version < 1:
            raise ExtractionError("version musi być dodatnią liczbą całkowitą.")
        try:
            source = self.source_registry.get_source(source_id, version)
        except SourceRegistryError as error:
            raise ExtractionError(f"Nie można znaleźć źródła M1: {error}") from error

        if source.rights_status == "synthetic_test":
            if not self.allow_synthetic:
                raise ExtractionError("Źródło synthetic_test wymaga jawnego allow_synthetic=True.")
        elif not self.confirm_local_processing:
            raise ExtractionError(
                "Źródło inne niż synthetic_test wymaga osobnego confirm_local_processing=True "
                "przed lokalną ekstrakcją."
            )
        if source.media_type not in SUPPORTED_MEDIA_TYPES:
            raise ExtractionError(
                "M2 obsługuje UTF-8 text/plain/Markdown oraz lokalny tekstowy PDF; OCR, EPUB i DOCX nie są obsługiwane."
            )

        extractor_id = PDF_EXTRACTOR_ID if source.media_type == "application/pdf" else EXTRACTOR_ID
        extractor_version = _current_extractor_version(source.media_type)
        max_bytes = self.max_pdf_bytes if source.media_type == "application/pdf" else self.max_bytes
        try:
            object_path = self.source_registry.resolve_original(source_id, version, verify_hash=True)
            raw = _read_verified_object(object_path, expected_sha256=source.sha256, max_bytes=max_bytes)
        except (SourceRegistryError, OSError) as error:
            raise ExtractionError(f"Nie można bezpiecznie odczytać obiektu M1: {error}") from error
        if len(raw) != source.byte_size:
            raise ExtractionError("Rozmiar pliku M1 nie zgadza się z lokalnym rejestrem.")

        if source.media_type == "application/pdf":
            content, segments = _extract_pdf_text(raw)
        else:
            try:
                decoded = raw.decode("utf-8-sig", errors="strict")
            except UnicodeDecodeError as error:
                raise ExtractionError("M2 prototyp wymaga poprawnego tekstu UTF-8.") from error
            if "\x00" in decoded:
                raise ExtractionError("Tekst zawiera bajt NUL; nie traktuję go jako zwykłego tekstu UTF-8.")
            content = decoded.replace("\r\n", "\n").replace("\r", "\n")
            if not content.strip():
                raise ExtractionError("Pusty albo składający się wyłącznie z białych znaków tekst nie może być ekstrakcją.")
            segments = _make_segments(content)

        digest = hashlib.sha256(content.encode("utf-8")).hexdigest()
        return self._store_extraction(
            source_id=source.source_id,
            source_version=source.version,
            source_sha256=source.sha256,
            extractor_id=extractor_id,
            extractor_version=extractor_version,
            media_type=source.media_type,
            raw_byte_count=len(raw),
            content=content,
            content_sha256=digest,
            segments=segments,
        )

    def get_extraction(
        self,
        source_id: str,
        version: int,
        *,
        extractor_version: str | None = None,
    ) -> dict[str, Any]:
        try:
            source = self.source_registry.get_source(source_id, version)
        except SourceRegistryError as error:
            raise ExtractionError(f"Nie można zweryfikować źródła M1 dla ekstrakcji: {error}") from error
        selected_id = PDF_EXTRACTOR_ID if source.media_type == "application/pdf" else EXTRACTOR_ID
        if extractor_version is not None:
            _validate_extractor_version(extractor_version)
        connection = self._connect()
        try:
            if extractor_version is None:
                row = connection.execute(
                    """SELECT * FROM extractions
                       WHERE source_id = ? AND source_version = ? AND extractor_id = ?
                       ORDER BY created_at DESC, extraction_id DESC LIMIT 1""",
                    (source_id, version, selected_id),
                ).fetchone()
            else:
                row = connection.execute(
                    """SELECT * FROM extractions
                       WHERE source_id = ? AND source_version = ?
                         AND extractor_id = ? AND extractor_version = ?""",
                    (source_id, version, selected_id, extractor_version),
                ).fetchone()
            if row is None:
                raise ExtractionError(f"Nie znaleziono ekstrakcji {source_id}@{version}.")
            content = row["content"]
            calculated_hash = hashlib.sha256(content.encode("utf-8")).hexdigest()
            if (
                calculated_hash != row["content_sha256"]
                or len(content) != row["char_count"]
                or len(content.splitlines()) != row["line_count"]
                or row["source_sha256"] != source.sha256
                or row["media_type"] != source.media_type
            ):
                raise ExtractionError("Hash, typ lub liczniki ekstrakcji M2 nie zgadzają się z M1/bazą.")
            segment_rows = connection.execute(
                "SELECT segment_index, locator, text FROM segments WHERE extraction_id = ? ORDER BY segment_index",
                (row["extraction_id"],),
            ).fetchall()
            stored_segments = [TextSegment(**dict(segment)) for segment in segment_rows]
            if row["extractor_id"] == PDF_EXTRACTOR_ID:
                segments_valid = _pdf_segments_are_consistent(stored_segments, content)
            else:
                segments_valid = stored_segments == _make_segments(content)
            if not segments_valid or len(stored_segments) != row["segment_count"]:
                raise ExtractionError("Segmenty/locatory ekstrakcji M2 nie zgadzają się z treścią.")
            record = _record_from_row(row)
            return {
                "record": asdict(record),
                "content": content,
                "segments": [asdict(segment) for segment in stored_segments],
            }
        finally:
            connection.close()

    def list_extractions(self, source_id: str | None = None) -> list[ExtractionRecord]:
        connection = self._connect()
        try:
            if source_id is None:
                rows = connection.execute(
                    """SELECT * FROM extractions ORDER BY source_id, source_version,
                              extractor_id, extractor_version"""
                ).fetchall()
            else:
                if not isinstance(source_id, str) or not source_id.strip():
                    raise ExtractionError("source_id musi być niepustym tekstem.")
                rows = connection.execute(
                    """SELECT * FROM extractions WHERE source_id = ?
                       ORDER BY source_version, extractor_id, extractor_version""",
                    (source_id,),
                ).fetchall()
            return [_record_from_row(row) for row in rows]
        finally:
            connection.close()

    def purge_extraction(
        self,
        source_id: str,
        version: int,
        *,
        actor: str,
        reason: str,
    ) -> dict[str, Any]:
        """Remove all extraction versions for a source revision; keep metadata-only purge events."""
        if not isinstance(source_id, str) or not source_id.strip():
            raise ExtractionError("source_id jest wymagane.")
        if type(version) is not int or version < 1:
            raise ExtractionError("version musi być dodatnią liczbą całkowitą.")
        actor = _required_text(actor, "actor", max_length=200)
        reason = _required_text(reason, "reason", max_length=2_000)
        connection = self._connect()
        try:
            connection.execute("BEGIN IMMEDIATE")
            rows = connection.execute(
                """SELECT * FROM extractions
                   WHERE source_id = ? AND source_version = ? ORDER BY extraction_id""",
                (source_id, version),
            ).fetchall()
            if not rows:
                connection.commit()
                return {"status": "no_extraction", "source_id": source_id, "source_version": version}
            deleted_at = _utc_now()
            purge_ids: list[int] = []
            for row in rows:
                connection.execute("DELETE FROM segments WHERE extraction_id = ?", (row["extraction_id"],))
                connection.execute("DELETE FROM extractions WHERE extraction_id = ?", (row["extraction_id"],))
                purge_id = connection.execute(
                    """INSERT INTO purge_events(
                    source_id, source_version, source_sha256, extractor_id,
                    extractor_version, content_sha256, actor, reason, deleted_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)""",
                    (
                        row["source_id"],
                        row["source_version"],
                        row["source_sha256"],
                        row["extractor_id"],
                        row["extractor_version"],
                        row["content_sha256"],
                        actor,
                        reason,
                        deleted_at,
                    ),
                ).lastrowid
                purge_ids.append(purge_id)
            connection.commit()
            return {
                "status": "purged",
                "purge_ids": purge_ids,
                "purged_extractions": len(rows),
                "source_id": source_id,
                "source_version": version,
                "actor": actor,
                "reason": reason,
                "deleted_at": deleted_at,
            }
        except Exception:
            connection.rollback()
            raise
        finally:
            connection.close()

    def list_purge_events(self, source_id: str | None = None) -> list[dict[str, Any]]:
        connection = self._connect()
        try:
            if source_id is None:
                rows = connection.execute(
                    "SELECT * FROM purge_events ORDER BY purge_id DESC"
                ).fetchall()
            else:
                rows = connection.execute(
                    "SELECT * FROM purge_events WHERE source_id = ? ORDER BY purge_id DESC",
                    (source_id,),
                ).fetchall()
            return [dict(row) for row in rows]
        finally:
            connection.close()

    def _store_extraction(
        self,
        *,
        source_id: str,
        source_version: int,
        source_sha256: str,
        extractor_id: str,
        extractor_version: str,
        media_type: str,
        raw_byte_count: int,
        content: str,
        content_sha256: str,
        segments: list[TextSegment],
    ) -> ExtractionRecord:
        connection = self._connect()
        try:
            connection.execute("BEGIN IMMEDIATE")
            existing = connection.execute(
                """SELECT * FROM extractions
                   WHERE source_id = ? AND source_version = ?
                     AND extractor_id = ? AND extractor_version = ?""",
                (source_id, source_version, extractor_id, extractor_version),
            ).fetchone()
            if existing is not None:
                existing_segments = [
                    TextSegment(**dict(row))
                    for row in connection.execute(
                        "SELECT segment_index, locator, text FROM segments WHERE extraction_id = ? ORDER BY segment_index",
                        (existing["extraction_id"],),
                    ).fetchall()
                ]
                if (
                    existing["source_sha256"] != source_sha256
                    or existing["media_type"] != media_type
                    or existing["content_sha256"] != content_sha256
                    or existing["content"] != content
                    or existing_segments != segments
                ):
                    raise ExtractionError("Istniejący wpis M2 dla tej wersji ma inną treść lub niezgodny hash.")
                record = _record_from_row(existing)
                connection.commit()
                return record

            created_at = _utc_now()
            extraction_id = connection.execute(
                """INSERT INTO extractions(
                    source_id, source_version, source_sha256, extractor_id,
                    extractor_version, media_type, content, content_sha256,
                    byte_count, char_count, line_count, segment_count, created_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)""",
                (
                    source_id,
                    source_version,
                    source_sha256,
                    extractor_id,
                    extractor_version,
                    media_type,
                    content,
                    content_sha256,
                    raw_byte_count,
                    len(content),
                    len(content.splitlines()),
                    len(segments),
                    created_at,
                ),
            ).lastrowid
            connection.executemany(
                """INSERT INTO segments(extraction_id, segment_index, locator, text)
                   VALUES (?, ?, ?, ?)""",
                [
                    (extraction_id, segment.segment_index, segment.locator, segment.text)
                    for segment in segments
                ],
            )
            row = connection.execute(
                "SELECT * FROM extractions WHERE extraction_id = ?", (extraction_id,)
            ).fetchone()
            connection.commit()
            return _record_from_row(row)
        except Exception:
            connection.rollback()
            raise
        finally:
            connection.close()

    def _connect(self) -> sqlite3.Connection:
        connection = sqlite3.connect(self.database_path, timeout=30)
        connection.row_factory = sqlite3.Row
        connection.execute("PRAGMA foreign_keys = ON")
        connection.execute("PRAGMA busy_timeout = 30000")
        connection.execute("PRAGMA secure_delete = ON")
        return connection

    def _initialize_database(self) -> None:
        connection = self._connect()
        try:
            connection.executescript(
                """
                PRAGMA journal_mode = DELETE;
                CREATE TABLE IF NOT EXISTS extractions (
                    extraction_id INTEGER PRIMARY KEY AUTOINCREMENT,
                    source_id TEXT NOT NULL,
                    source_version INTEGER NOT NULL CHECK(source_version > 0),
                    source_sha256 TEXT NOT NULL CHECK(length(source_sha256) = 64),
                    extractor_id TEXT NOT NULL,
                    extractor_version TEXT NOT NULL,
                    media_type TEXT NOT NULL,
                    content TEXT NOT NULL,
                    content_sha256 TEXT NOT NULL CHECK(length(content_sha256) = 64),
                    byte_count INTEGER NOT NULL CHECK(byte_count > 0),
                    char_count INTEGER NOT NULL CHECK(char_count > 0),
                    line_count INTEGER NOT NULL CHECK(line_count > 0),
                    segment_count INTEGER NOT NULL CHECK(segment_count > 0),
                    created_at TEXT NOT NULL,
                    UNIQUE(source_id, source_version, extractor_id, extractor_version)
                );
                CREATE TABLE IF NOT EXISTS segments (
                    extraction_id INTEGER NOT NULL,
                    segment_index INTEGER NOT NULL CHECK(segment_index > 0),
                    locator TEXT NOT NULL,
                    text TEXT NOT NULL,
                    PRIMARY KEY(extraction_id, segment_index),
                    FOREIGN KEY(extraction_id) REFERENCES extractions(extraction_id) ON DELETE RESTRICT
                );
                CREATE INDEX IF NOT EXISTS idx_extractions_source
                  ON extractions(source_id, source_version);
                CREATE TABLE IF NOT EXISTS purge_events (
                    purge_id INTEGER PRIMARY KEY AUTOINCREMENT,
                    source_id TEXT NOT NULL,
                    source_version INTEGER NOT NULL CHECK(source_version > 0),
                    source_sha256 TEXT NOT NULL CHECK(length(source_sha256) = 64),
                    extractor_id TEXT NOT NULL,
                    extractor_version TEXT NOT NULL,
                    content_sha256 TEXT NOT NULL CHECK(length(content_sha256) = 64),
                    actor TEXT NOT NULL,
                    reason TEXT NOT NULL,
                    deleted_at TEXT NOT NULL
                );
                CREATE TRIGGER IF NOT EXISTS purge_events_immutable_update
                  BEFORE UPDATE ON purge_events BEGIN SELECT RAISE(ABORT, 'purge_events_are_append_only'); END;
                CREATE TRIGGER IF NOT EXISTS purge_events_immutable_delete
                  BEFORE DELETE ON purge_events BEGIN SELECT RAISE(ABORT, 'purge_events_are_append_only'); END;
                """
            )
        finally:
            connection.close()
        _chmod_file(self.database_path)


def _required_text(value: Any, field: str, *, max_length: int) -> str:
    if not isinstance(value, str) or not value.strip() or len(value) > max_length:
        raise ExtractionError(f"{field} musi być niepustym tekstem do {max_length} znaków.")
    return value.strip()


def _make_segments(text: str) -> list[TextSegment]:
    lines = text.splitlines()
    segments: list[TextSegment] = []
    start_line: int | None = None
    current_lines: list[str] = []

    def flush() -> None:
        nonlocal start_line, current_lines
        if start_line is not None:
            end_line = start_line + len(current_lines) - 1
            segments.append(
                TextSegment(
                    segment_index=len(segments) + 1,
                    locator=f"line:{start_line}-{end_line}",
                    text="\n".join(current_lines),
                )
            )
        start_line = None
        current_lines = []

    for line_number, line in enumerate(lines, start=1):
        if line.strip():
            if start_line is None:
                start_line = line_number
            current_lines.append(line)
        else:
            flush()
    flush()
    return segments


def _current_extractor_version(media_type: str) -> str:
    if media_type != "application/pdf":
        return EXTRACTOR_VERSION
    try:
        import pypdf
    except ImportError as error:  # pragma: no cover - exercised without the optional PDF extra
        raise ExtractionError(
            "Ekstrakcja PDF wymaga dodatku pypdf; zainstaluj projekt z dodatkiem [pdf]."
        ) from error
    return f"{PDF_EXTRACTOR_VERSION}+pypdf-{pypdf.__version__}"


def _extract_pdf_text(raw: bytes) -> tuple[str, list[TextSegment]]:
    try:
        from pypdf import PdfReader
    except ImportError as error:  # pragma: no cover - exercised without the optional PDF extra
        raise ExtractionError(
            "Ekstrakcja PDF wymaga dodatku pypdf; zainstaluj projekt z dodatkiem [pdf]."
        ) from error
    try:
        reader = PdfReader(io.BytesIO(raw), strict=True)
        if reader.is_encrypted:
            raise ExtractionError("Zaszyfrowany PDF nie jest otwierany; nie próbuję odgadywać hasła.")
        page_count = len(reader.pages)
    except ExtractionError:
        raise
    except Exception as error:
        raise ExtractionError(f"Nie można bezpiecznie sparsować struktury PDF: {error}") from error
    if page_count < 1:
        raise ExtractionError("PDF nie zawiera stron.")
    if page_count > PDF_MAX_PAGES:
        raise ExtractionError(f"PDF przekracza limit M2 {PDF_MAX_PAGES} stron.")

    segments: list[TextSegment] = []
    text_pages: list[str] = []
    total_chars = 0
    for page_number in range(1, page_count + 1):
        try:
            page = reader.pages[page_number - 1]
            extracted = page.extract_text() or ""
        except Exception as error:
            raise ExtractionError(f"Nie udało się odczytać warstwy tekstowej strony {page_number}: {error}") from error
        if not isinstance(extracted, str):
            raise ExtractionError(f"Parser PDF zwrócił nieoczekiwany wynik dla strony {page_number}.")
        if "\x00" in extracted:
            extracted = extracted.replace("\x00", "")
        page_text = extracted.replace("\r\n", "\n").replace("\r", "\n").strip()
        if page_text:
            total_chars += len(page_text)
            if total_chars > PDF_MAX_TEXT_CHARS:
                raise ExtractionError(f"PDF przekracza limit M2 {PDF_MAX_TEXT_CHARS} znaków tekstu.")
            text_pages.append(page_text)
        segments.append(
            TextSegment(
                segment_index=page_number,
                locator=f"page:{page_number}",
                text=page_text,
            )
        )

    content = "\n\n".join(text_pages)
    if not content.strip():
        raise ExtractionError("PDF nie ma odczytywalnej warstwy tekstowej; OCR nie jest wykonywany.")
    return content, segments


def _pdf_segments_are_consistent(segments: list[TextSegment], content: str) -> bool:
    if not segments:
        return False
    normalized_pages: list[str] = []
    for page_number, segment in enumerate(segments, start=1):
        if segment.segment_index != page_number or segment.locator != f"page:{page_number}":
            return False
        normalized = segment.text.replace("\r\n", "\n").replace("\r", "\n").strip()
        if normalized:
            normalized_pages.append(normalized)
    reconstructed = "\n\n".join(normalized_pages)
    return bool(reconstructed.strip()) and reconstructed == content


def _read_verified_object(path: Path, *, expected_sha256: str, max_bytes: int) -> bytes:
    flags = os.O_RDONLY
    if hasattr(os, "O_NOFOLLOW"):
        flags |= os.O_NOFOLLOW
    descriptor = os.open(path, flags)
    try:
        handle = os.fdopen(descriptor, "rb")
        descriptor = -1
        with handle:
            before = os.fstat(handle.fileno())
            if not stat.S_ISREG(before.st_mode):
                raise ExtractionError("Obiekt źródła M1 nie jest zwykłym plikiem.")
            if before.st_size > max_bytes:
                raise ExtractionError(f"Plik przekracza limit M2 {max_bytes} bajtów.")
            raw = handle.read(max_bytes + 1)
            if len(raw) > max_bytes:
                raise ExtractionError(f"Plik przekracza limit M2 {max_bytes} bajtów.")
            after = os.fstat(handle.fileno())
            before_key = (before.st_dev, before.st_ino, before.st_size, before.st_mtime_ns)
            after_key = (after.st_dev, after.st_ino, after.st_size, after.st_mtime_ns)
            if before_key != after_key or len(raw) != before.st_size:
                raise ExtractionError("Obiekt M1 zmienił się podczas ekstrakcji; przerwano.")
    finally:
        if descriptor >= 0:
            os.close(descriptor)
    if hashlib.sha256(raw).hexdigest() != expected_sha256:
        raise ExtractionError("Hash pliku M1 nie zgadza się z rejestrem podczas ekstrakcji.")
    return raw


def _record_from_row(row: sqlite3.Row) -> ExtractionRecord:
    return ExtractionRecord(
        extraction_id=row["extraction_id"],
        source_id=row["source_id"],
        source_version=row["source_version"],
        source_sha256=row["source_sha256"],
        extractor_id=row["extractor_id"],
        extractor_version=row["extractor_version"],
        media_type=row["media_type"],
        content_sha256=row["content_sha256"],
        byte_count=row["byte_count"],
        char_count=row["char_count"],
        line_count=row["line_count"],
        segment_count=row["segment_count"],
        created_at=row["created_at"],
    )


def _validate_extractor_version(value: Any) -> None:
    if not isinstance(value, str) or not value.strip() or len(value) > 80:
        raise ExtractionError("extractor_version musi być tekstem o długości 1–80.")


def _utc_now() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="microseconds").replace("+00:00", "Z")


def _reject_other_store_database(path: Path) -> None:
    if not path.exists() or path.stat().st_size == 0:
        return
    other_store_tables = {
        "sources",
        "claim_versions",
        "card_versions",
        "card_claims",
        "quality_gates",
        "reviews",
        "contradictions",
        "pack_meta",
        "cards",
        "card_fts",
        "forms",
        "synonyms",
    }
    try:
        connection = sqlite3.connect(path.as_uri() + "?mode=ro", uri=True)
        try:
            table_names = {
                row[0]
                for row in connection.execute("SELECT name FROM sqlite_master WHERE type IN ('table','view')")
            }
        finally:
            connection.close()
    except sqlite3.Error as error:
        raise ExtractionError(f"Istniejący plik M2 nie jest poprawną bazą SQLite: {error}") from error
    conflict = table_names & other_store_tables
    if conflict:
        raise ExtractionError(
            "M2 nie może używać bazy innej warstwy; znalezione tabele: " + ", ".join(sorted(conflict))
        )


def _prepare_private_parent(path: Path) -> None:
    if path.exists():
        if not path.is_dir():
            raise ExtractionError("Katalog bazy M2 jest niepoprawny.")
        if os.name == "posix" and stat.S_IMODE(path.stat().st_mode) & 0o077:
            raise ExtractionError("Katalog bazy M2 musi mieć prawa 0700; nie zmieniam istniejących uprawnień.")
    else:
        path.mkdir(parents=True, mode=0o700)
        if os.name == "posix":
            os.chmod(path, 0o700)


def _chmod_file(path: Path) -> None:
    if path.exists() and os.name == "posix":
        os.chmod(path, 0o600)
