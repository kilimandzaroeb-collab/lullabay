from __future__ import annotations

import base64
import hashlib
import json
import os
import re
import shutil
import sqlite3
import stat
import tempfile
from datetime import datetime, timezone
from pathlib import Path, PurePosixPath
from typing import Any

RELEASE_SCHEMA_VERSION = 1
PACK_ID_RE = re.compile(r"[a-z0-9][a-z0-9._-]{0,95}")
CARD_ID_RE = re.compile(r"[a-z0-9][a-z0-9._-]{0,95}")
SHA256_RE = re.compile(r"[0-9a-f]{64}")


class ReleaseError(ValueError):
    """Raised when a local signed-release operation fails closed."""


def _crypto_api() -> tuple[Any, Any, Any, Any]:
    try:
        from cryptography.exceptions import InvalidSignature
        from cryptography.hazmat.primitives import serialization
        from cryptography.hazmat.primitives.asymmetric.ed25519 import (
            Ed25519PrivateKey,
            Ed25519PublicKey,
        )
    except ImportError as error:  # pragma: no cover - exercised when signing extra is absent
        raise ReleaseError(
            "Funkcje M5 wymagają opcjonalnego pakietu cryptography; zainstaluj projekt z dodatkiem [signing]."
        ) from error
    return serialization, Ed25519PrivateKey, Ed25519PublicKey, InvalidSignature


def _has_symlink_component(path: Path) -> bool:
    absolute = Path(os.path.abspath(path))
    current = Path(absolute.anchor)
    for part in absolute.parts[1:]:
        current = current / part
        if current.is_symlink():
            return True
    return False


def _canonical_json(value: dict[str, Any]) -> bytes:
    try:
        return json.dumps(
            value,
            ensure_ascii=False,
            sort_keys=True,
            separators=(",", ":"),
            allow_nan=False,
        ).encode("utf-8")
    except (TypeError, ValueError) as error:
        raise ReleaseError(f"Nie można kanonizować dokumentu wydania: {error}") from error


def _strict_object(pairs: list[tuple[str, Any]]) -> dict[str, Any]:
    result: dict[str, Any] = {}
    for key, value in pairs:
        if key in result:
            raise ReleaseError(f"Powtórzone pole JSON: {key!r}.")
        result[key] = value
    return result


def _read_json_object(path: Path, label: str) -> dict[str, Any]:
    if path.is_symlink() or not path.is_file():
        raise ReleaseError(f"{label} musi być istniejącym zwykłym plikiem, nie symlinkiem.")
    try:
        value = json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=_strict_object)
    except (OSError, UnicodeDecodeError, json.JSONDecodeError) as error:
        raise ReleaseError(f"Nie można odczytać {label}: {error}") from error
    if not isinstance(value, dict):
        raise ReleaseError(f"{label} musi być obiektem JSON.")
    return value


def _private_directory(path: Path, *, create: bool) -> None:
    if _has_symlink_component(path):
        raise ReleaseError("Ścieżka katalogu klucza prywatnego nie może zawierać symlinków.")
    if create:
        path.mkdir(parents=True, exist_ok=True, mode=0o700)
    if not path.is_dir():
        raise ReleaseError("Katalog zawierający klucz prywatny musi istnieć.")
    if os.name == "posix" and stat.S_IMODE(path.stat().st_mode) & 0o077:
        raise ReleaseError("Katalog klucza prywatnego musi mieć prawa 0700.")


def _write_new_file(path: Path, content: bytes, mode: int) -> None:
    flags = os.O_WRONLY | os.O_CREAT | os.O_EXCL
    if hasattr(os, "O_NOFOLLOW"):
        flags |= os.O_NOFOLLOW
    try:
        descriptor = os.open(path, flags, mode)
    except OSError as error:
        raise ReleaseError(f"Nie można bezpiecznie utworzyć pliku {path.name!r}: {error}") from error
    try:
        with os.fdopen(descriptor, "wb") as handle:
            handle.write(content)
            handle.flush()
            os.fsync(handle.fileno())
    except Exception:
        path.unlink(missing_ok=True)
        raise
    if os.name == "posix":
        os.chmod(path, mode)


def _write_json_file(path: Path, value: dict[str, Any], *, replace: bool = False) -> None:
    raw = (json.dumps(value, ensure_ascii=False, sort_keys=True, indent=2) + "\n").encode("utf-8")
    if not replace:
        _write_new_file(path, raw, 0o600)
        return
    descriptor, temporary_name = tempfile.mkstemp(prefix=f".{path.name}.", suffix=".pending", dir=path.parent)
    temporary = Path(temporary_name)
    try:
        with os.fdopen(descriptor, "wb") as handle:
            handle.write(raw)
            handle.flush()
            os.fsync(handle.fileno())
        if os.name == "posix":
            os.chmod(temporary, 0o600)
        os.replace(temporary, path)
    except Exception:
        temporary.unlink(missing_ok=True)
        raise


def _public_key_id(public_key: Any) -> str:
    serialization, _, _, _ = _crypto_api()
    raw = public_key.public_bytes(serialization.Encoding.Raw, serialization.PublicFormat.Raw)
    return "ed25519-" + hashlib.sha256(raw).hexdigest()[:24]


def generate_signing_keypair(
    private_key_path: str | Path,
    public_key_path: str | Path,
) -> dict[str, str]:
    """Create a local Ed25519 key pair; the PEM private key is unencrypted and mode 0600."""
    serialization, private_key_type, _, _ = _crypto_api()
    private_path = Path(private_key_path).expanduser()
    public_path = Path(public_key_path).expanduser()
    if private_path == public_path or private_path.resolve() == public_path.resolve():
        raise ReleaseError("Ścieżki klucza prywatnego i publicznego muszą być różne.")
    if private_path.exists() or private_path.is_symlink() or public_path.exists() or public_path.is_symlink():
        raise ReleaseError("Nie nadpisuję istniejącego pliku klucza.")
    _private_directory(private_path.parent, create=True)
    if _has_symlink_component(public_path.parent) or not public_path.parent.is_dir():
        raise ReleaseError("Ścieżka katalogu klucza publicznego nie może zawierać symlinków.")

    private_key = private_key_type.generate()
    private_bytes = private_key.private_bytes(
        encoding=serialization.Encoding.PEM,
        format=serialization.PrivateFormat.PKCS8,
        encryption_algorithm=serialization.NoEncryption(),
    )
    public_bytes = private_key.public_key().public_bytes(
        encoding=serialization.Encoding.PEM,
        format=serialization.PublicFormat.SubjectPublicKeyInfo,
    )
    _write_new_file(private_path, private_bytes, 0o600)
    try:
        _write_new_file(public_path, public_bytes, 0o644)
    except Exception:
        private_path.unlink(missing_ok=True)
        raise
    return {
        "key_id": _public_key_id(private_key.public_key()),
        "private_key": str(private_path),
        "public_key": str(public_path),
    }


def _load_private_key(path_value: str | Path) -> Any:
    serialization, private_key_type, _, _ = _crypto_api()
    path = Path(path_value).expanduser()
    if _has_symlink_component(path) or not path.is_file():
        raise ReleaseError("Klucz prywatny musi wskazywać zwykły plik bez symlinków w ścieżce.")
    if os.name == "posix" and stat.S_IMODE(path.stat().st_mode) & 0o077:
        raise ReleaseError("Klucz prywatny musi być dostępny wyłącznie dla właściciela (np. chmod 600).")
    try:
        key = serialization.load_pem_private_key(path.read_bytes(), password=None)
    except (OSError, ValueError, TypeError) as error:
        raise ReleaseError(f"Nie można odczytać klucza prywatnego PEM: {error}") from error
    if not isinstance(key, private_key_type):
        raise ReleaseError("Oczekiwano klucza Ed25519.")
    return key


def _load_public_key(path_value: str | Path) -> Any:
    serialization, _, public_key_type, _ = _crypto_api()
    path = Path(path_value).expanduser()
    if _has_symlink_component(path) or not path.is_file():
        raise ReleaseError("Klucz publiczny musi wskazywać zwykły plik bez symlinków w ścieżce.")
    try:
        key = serialization.load_pem_public_key(path.read_bytes())
    except (OSError, ValueError, TypeError) as error:
        raise ReleaseError(f"Nie można odczytać klucza publicznego PEM: {error}") from error
    if not isinstance(key, public_key_type):
        raise ReleaseError("Oczekiwano klucza publicznego Ed25519.")
    return key


def _sign_document(document: dict[str, Any], private_key: Any) -> dict[str, Any]:
    unsigned = dict(document)
    unsigned.pop("signature", None)
    signed = dict(unsigned)
    signed["signature"] = base64.b64encode(private_key.sign(_canonical_json(unsigned))).decode("ascii")
    return signed


def _verify_document(document: dict[str, Any], public_key: Any, expected_key_id: str, label: str) -> None:
    _, _, _, invalid_signature_type = _crypto_api()
    if document.get("key_id") != expected_key_id:
        raise ReleaseError(f"key_id w {label} nie odpowiada zaufanemu kluczowi publicznemu.")
    signature_text = document.get("signature")
    if not isinstance(signature_text, str) or not signature_text:
        raise ReleaseError(f"Brak podpisu w {label}.")
    try:
        signature = base64.b64decode(signature_text, validate=True)
        unsigned = dict(document)
        unsigned.pop("signature", None)
        public_key.verify(signature, _canonical_json(unsigned))
    except (ValueError, invalid_signature_type) as error:
        raise ReleaseError(f"Niepoprawny podpis Ed25519 dokumentu {label}.") from error


def _sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    try:
        with path.open("rb") as handle:
            while chunk := handle.read(1024 * 1024):
                digest.update(chunk)
    except OSError as error:
        raise ReleaseError(f"Nie można odczytać pliku {path.name!r}: {error}") from error
    return digest.hexdigest()


def _read_pack_metadata(path_value: str | Path) -> dict[str, Any]:
    path = Path(path_value).expanduser()
    if _has_symlink_component(path) or not path.is_file():
        raise ReleaseError("Paczka SQLite musi być zwykłym plikiem bez symlinków w ścieżce.")
    try:
        connection = sqlite3.connect(path.resolve(strict=True).as_uri() + "?mode=ro", uri=True)
        try:
            integrity = connection.execute("PRAGMA integrity_check").fetchone()
            if integrity != ("ok",):
                raise ReleaseError(f"SQLite integrity_check nie powiódł się: {integrity!r}.")
            rows = connection.execute("SELECT key, value FROM pack_meta").fetchall()
            metadata = {key: json.loads(value) for key, value in rows}
            required = {
                "schema_version",
                "pack_id",
                "version",
                "release",
                "issued_at",
                "expires_at",
                "demo_only",
                "card_count",
                "runtime_mode",
                "source_citations_in_pack",
            }
            if required - metadata.keys():
                raise ReleaseError("Paczce brakuje wymaganych pól pack_meta.")
            if type(metadata["schema_version"]) is not int or metadata["schema_version"] != 1:
                raise ReleaseError("Nieobsługiwana wersja schematu paczki.")
            if not isinstance(metadata["pack_id"], str) or not PACK_ID_RE.fullmatch(metadata["pack_id"]):
                raise ReleaseError("Niepoprawny pack_id w SQLite.")
            if any(type(metadata[field]) is not int or metadata[field] < 1 for field in ("version", "release")):
                raise ReleaseError("Wersja i numer wydania w SQLite muszą być dodatnimi liczbami całkowitymi.")
            if type(metadata["card_count"]) is not int or metadata["card_count"] < 1:
                raise ReleaseError("Niepoprawny card_count w SQLite.")
            if type(metadata["demo_only"]) is not bool:
                raise ReleaseError("demo_only w SQLite musi być wartością logiczną.")
            if metadata["runtime_mode"] != "offline_retrieval_only" or metadata["source_citations_in_pack"] is not False:
                raise ReleaseError("Paczka nie spełnia kontraktu offline retrieval bez cytowań źródeł.")
            actual_card_count = connection.execute("SELECT count(*) FROM cards").fetchone()[0]
            if actual_card_count != metadata["card_count"]:
                raise ReleaseError("Liczba kart nie zgadza się z pack_meta.")
            return metadata
        finally:
            connection.close()
    except ReleaseError:
        raise
    except (OSError, sqlite3.Error, json.JSONDecodeError, TypeError, ValueError) as error:
        raise ReleaseError(f"Nie można zweryfikować paczki SQLite: {error}") from error


def _parse_datetime(value: Any, label: str) -> datetime:
    if not isinstance(value, str) or not value:
        raise ReleaseError(f"{label} wymaga daty ISO-8601 ze strefą czasową.")
    try:
        parsed = datetime.fromisoformat(value.replace("Z", "+00:00"))
    except ValueError as error:
        raise ReleaseError(f"Niepoprawna data ISO-8601 w {label}.") from error
    if parsed.utcoffset() is None:
        raise ReleaseError(f"{label} musi zawierać strefę czasową.")
    return parsed.astimezone(timezone.utc)


def _validate_revocation_items(items: Any) -> list[dict[str, Any]]:
    if not isinstance(items, list):
        raise ReleaseError("revocations.items musi być listą.")
    result: list[dict[str, Any]] = []
    seen: set[str] = set()
    for index, item in enumerate(items):
        if (
            not isinstance(item, dict)
            or set(item) != {"card_id", "max_version"}
            or not isinstance(item.get("card_id"), str)
            or not CARD_ID_RE.fullmatch(item["card_id"])
            or type(item.get("max_version")) is not int
            or item["max_version"] < 1
        ):
            raise ReleaseError(f"revocations.items[{index}] wymaga card_id i dodatniego max_version.")
        if item["card_id"] in seen:
            raise ReleaseError(f"Powtórzony card_id na liście wycofań: {item['card_id']!r}.")
        seen.add(item["card_id"])
        result.append({"card_id": item["card_id"], "max_version": item["max_version"]})
    return sorted(result, key=lambda item: item["card_id"])


def _read_release_files(root: Path) -> tuple[dict[str, Any], dict[str, Any]]:
    if _has_symlink_component(root) or not root.is_dir():
        raise ReleaseError("Ścieżka katalogu wydania nie może zawierać symlinków.")
    catalog = _read_json_object(root / "catalog.json", "catalog.json")
    revocations = _read_json_object(root / "revocations.json", "revocations.json")
    return catalog, revocations


def _verify_release_root(root: Path, public_key: Any, now: datetime | None = None) -> dict[str, Any]:
    _, _, _, _ = _crypto_api()
    catalog, revocations = _read_release_files(root)
    expected_key_id = _public_key_id(public_key)
    _verify_document(catalog, public_key, expected_key_id, "catalog.json")
    _verify_document(revocations, public_key, expected_key_id, "revocations.json")

    expected_catalog_keys = {
        "schema_version", "release", "issued_at", "expires_at", "packs", "key_id", "signature"
    }
    if set(catalog) != expected_catalog_keys:
        raise ReleaseError("catalog.json ma nieobsługiwane lub brakujące pola.")
    if type(catalog["schema_version"]) is not int or catalog["schema_version"] != RELEASE_SCHEMA_VERSION:
        raise ReleaseError("Nieobsługiwana wersja katalogu.")
    if type(catalog["release"]) is not int or catalog["release"] < 1:
        raise ReleaseError("release musi być dodatnią liczbą całkowitą.")
    issued = _parse_datetime(catalog["issued_at"], "catalog.issued_at")
    expires = _parse_datetime(catalog["expires_at"], "catalog.expires_at")
    if expires <= issued:
        raise ReleaseError("expires_at musi być późniejsze od issued_at.")
    current = now.astimezone(timezone.utc) if now is not None else datetime.now(timezone.utc)
    if current < issued:
        raise ReleaseError("Katalog nie jest jeszcze ważny (issued_at jest w przyszłości).")
    if current >= expires:
        raise ReleaseError("Wydanie wygasło.")

    expected_revocation_keys = {"seq", "items", "key_id", "signature"}
    if set(revocations) != expected_revocation_keys:
        raise ReleaseError("revocations.json ma nieobsługiwane lub brakujące pola.")
    if type(revocations["seq"]) is not int or revocations["seq"] < 0:
        raise ReleaseError("revocations.seq musi być nieujemną liczbą całkowitą.")
    revocation_items = _validate_revocation_items(revocations["items"])

    if not isinstance(catalog["packs"], list) or not catalog["packs"]:
        raise ReleaseError("catalog.packs musi zawierać co najmniej jedną paczkę.")
    release_root = root.resolve(strict=True)
    expected_files = {"catalog.json", "revocations.json"}
    seen: set[tuple[str, int]] = set()
    verified_packs: list[dict[str, Any]] = []
    for index, item in enumerate(catalog["packs"]):
        if (
            not isinstance(item, dict)
            or set(item) != {"id", "version", "file", "size_bytes", "sha256"}
            or not isinstance(item.get("id"), str)
            or not PACK_ID_RE.fullmatch(item["id"])
            or type(item.get("version")) is not int
            or item["version"] < 1
            or type(item.get("size_bytes")) is not int
            or item["size_bytes"] < 1
            or not isinstance(item.get("sha256"), str)
            or not SHA256_RE.fullmatch(item["sha256"])
            or not isinstance(item.get("file"), str)
        ):
            raise ReleaseError(f"catalog.packs[{index}] ma niepoprawny schemat.")
        key = (item["id"], item["version"])
        if key in seen:
            raise ReleaseError("Katalog powtarza tę samą paczkę i wersję.")
        seen.add(key)
        relative = PurePosixPath(item["file"])
        if (
            relative.is_absolute()
            or "\\" in item["file"]
            or len(relative.parts) != 2
            or relative.parts[0] != "packs"
            or any(part in {"", ".", ".."} for part in relative.parts)
            or not relative.name.endswith(".sqlite")
        ):
            raise ReleaseError("Ścieżka paczki w katalogu jest niebezpieczna albo nieobsługiwana.")
        pack_dir = root / "packs"
        if pack_dir.is_symlink() or not pack_dir.is_dir():
            raise ReleaseError("Brakuje zwykłego katalogu packs/.")
        pack_path = root.joinpath(*relative.parts)
        if pack_path.is_symlink() or not pack_path.is_file():
            raise ReleaseError(f"Brakuje zwykłego pliku paczki {item['file']!r}.")
        resolved_pack = pack_path.resolve(strict=True)
        if not resolved_pack.is_relative_to(release_root):
            raise ReleaseError("Ścieżka paczki wychodzi poza katalog wydania.")
        expected_files.add(relative.as_posix())
        if pack_path.stat().st_size != item["size_bytes"]:
            raise ReleaseError(f"Rozmiar paczki {item['file']!r} nie zgadza się z katalogiem.")
        if _sha256_file(pack_path) != item["sha256"]:
            raise ReleaseError(f"Hash paczki {item['file']!r} nie zgadza się z katalogiem.")
        metadata = _read_pack_metadata(pack_path)
        if (
            metadata["pack_id"] != item["id"]
            or metadata["version"] != item["version"]
            or metadata["release"] != catalog["release"]
            or metadata["issued_at"] != catalog["issued_at"]
            or metadata["expires_at"] != catalog["expires_at"]
        ):
            raise ReleaseError(f"Metadane SQLite paczki {item['file']!r} nie zgadzają się z katalogiem.")
        verified_packs.append(
            {
                "id": item["id"],
                "version": item["version"],
                "size_bytes": item["size_bytes"],
                "sha256": item["sha256"],
                "demo_only": metadata["demo_only"],
                "card_count": metadata["card_count"],
            }
        )

    actual_files: set[str] = set()
    for path in root.rglob("*"):
        if path.is_symlink():
            raise ReleaseError("W katalogu wydania nie dopuszcza się symlinków.")
        if path.is_file():
            actual_files.add(path.relative_to(root).as_posix())
    if actual_files != expected_files:
        unexpected = sorted(actual_files - expected_files)
        missing = sorted(expected_files - actual_files)
        raise ReleaseError(f"Zawartość katalogu wydania jest niezgodna (nadmiar: {unexpected}, brak: {missing}).")

    return {
        "status": "verified",
        "key_id": expected_key_id,
        "release": catalog["release"],
        "issued_at": catalog["issued_at"],
        "expires_at": catalog["expires_at"],
        "pack_count": len(verified_packs),
        "packs": verified_packs,
        "revocation_seq": revocations["seq"],
        "revoked_card_count": len(revocation_items),
    }


def create_release(
    pack_path: str | Path,
    output_directory: str | Path,
    private_key_path: str | Path,
    *,
    allow_synthetic_demo: bool = False,
    now: datetime | None = None,
) -> dict[str, Any]:
    """Create a local signed bundle. No network access or upload is performed."""
    if type(allow_synthetic_demo) is not bool:
        raise ReleaseError("allow_synthetic_demo musi być wartością bool.")
    private_key = _load_private_key(private_key_path)
    public_key = private_key.public_key()
    metadata = _read_pack_metadata(pack_path)
    if metadata["demo_only"] and not allow_synthetic_demo:
        raise ReleaseError("Paczka demo wymaga jawnego --allow-synthetic-demo; fixture nie jest publikacją.")
    issued = _parse_datetime(metadata["issued_at"], "pack_meta.issued_at")
    expires = _parse_datetime(metadata["expires_at"], "pack_meta.expires_at")
    if expires <= issued:
        raise ReleaseError("W paczce expires_at musi być późniejsze od issued_at.")

    source_path = Path(pack_path).expanduser()
    output_path = Path(output_directory).expanduser()
    if source_path.resolve(strict=True) == output_path.resolve(strict=False):
        raise ReleaseError("Katalog wydania nie może zastąpić pliku wejściowej paczki.")
    if output_path.exists() or _has_symlink_component(output_path):
        raise ReleaseError("Katalog docelowy wydania już istnieje lub jego ścieżka zawiera symlink.")
    if _has_symlink_component(output_path.parent) or not output_path.parent.is_dir():
        raise ReleaseError("Katalog nadrzędny wydania musi istnieć bez symlinków.")

    key_id = _public_key_id(public_key)
    pack_filename = f"{metadata['pack_id']}-{metadata['version']}.sqlite"
    relative_pack_path = f"packs/{pack_filename}"
    temp_root = Path(tempfile.mkdtemp(prefix=f".{output_path.name}.", dir=output_path.parent))
    if os.name == "posix":
        os.chmod(temp_root, 0o700)
    try:
        pack_dir = temp_root / "packs"
        pack_dir.mkdir(mode=0o700)
        staged_pack = pack_dir / pack_filename
        shutil.copyfile(source_path, staged_pack)
        if os.name == "posix":
            os.chmod(staged_pack, 0o600)
        source_size = source_path.stat().st_size
        source_hash = _sha256_file(source_path)
        staged_size = staged_pack.stat().st_size
        staged_hash = _sha256_file(staged_pack)
        if source_size != staged_size or source_hash != staged_hash:
            raise ReleaseError("Paczka zmieniła się w trakcie kopiowania do wydania.")
        staged_metadata = _read_pack_metadata(staged_pack)
        if staged_metadata != metadata:
            raise ReleaseError("Metadane paczki zmieniły się w trakcie kopiowania.")

        catalog = _sign_document(
            {
                "schema_version": RELEASE_SCHEMA_VERSION,
                "release": metadata["release"],
                "issued_at": metadata["issued_at"],
                "expires_at": metadata["expires_at"],
                "packs": [
                    {
                        "id": metadata["pack_id"],
                        "version": metadata["version"],
                        "file": relative_pack_path,
                        "size_bytes": staged_size,
                        "sha256": staged_hash,
                    }
                ],
                "key_id": key_id,
            },
            private_key,
        )
        revocations = _sign_document(
            {"seq": 0, "items": [], "key_id": key_id},
            private_key,
        )
        _write_json_file(temp_root / "catalog.json", catalog)
        _write_json_file(temp_root / "revocations.json", revocations)
        verified = _verify_release_root(temp_root, public_key, now)
        os.replace(temp_root, output_path)
        return {**verified, "release_directory": str(output_path)}
    except Exception:
        shutil.rmtree(temp_root, ignore_errors=True)
        raise


def verify_release(
    release_directory: str | Path,
    public_key_path: str | Path,
    *,
    now: datetime | None = None,
) -> dict[str, Any]:
    """Verify Ed25519 signatures, expiry, safe paths, pack hashes and SQLite integrity."""
    public_key = _load_public_key(public_key_path)
    return _verify_release_root(Path(release_directory).expanduser(), public_key, now)


def update_revocations(
    release_directory: str | Path,
    private_key_path: str | Path,
    items: list[dict[str, Any]],
    *,
    now: datetime | None = None,
) -> dict[str, Any]:
    """Append signed card-version revocations without permitting sequence rollback or un-revoking."""
    private_key = _load_private_key(private_key_path)
    public_key = private_key.public_key()
    root = Path(release_directory).expanduser()
    current = _verify_release_root(root, public_key, now)
    _, revocations = _read_release_files(root)
    new_items = _validate_revocation_items(items)
    merged = {item["card_id"]: item["max_version"] for item in revocations["items"]}
    for item in new_items:
        merged[item["card_id"]] = max(merged.get(item["card_id"], 0), item["max_version"])
    updated = _sign_document(
        {
            "seq": current["revocation_seq"] + 1,
            "items": [
                {"card_id": card_id, "max_version": max_version}
                for card_id, max_version in sorted(merged.items())
            ],
            "key_id": current["key_id"],
        },
        private_key,
    )
    _write_json_file(root / "revocations.json", updated, replace=True)
    return _verify_release_root(root, public_key, now)
