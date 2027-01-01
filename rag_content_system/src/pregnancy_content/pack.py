from __future__ import annotations

import hashlib
import json
import os
import sqlite3
import tempfile
from pathlib import Path
from typing import Any

from .extraction import ExtractionError, ExtractionStore, SUPPORTED_MEDIA_TYPES
from .normalization import fold_text, tokens
from .source_registry import SourceRecord, SourceRegistry, SourceRegistryError
from .validation import validate_pack_spec

SCHEMA_VERSION = 1


class PackBuildError(RuntimeError):
    pass


def _has_fts5(connection: sqlite3.Connection) -> bool:
    try:
        connection.execute("CREATE VIRTUAL TABLE temp.__fts5_probe USING fts5(value)")
        connection.execute("DROP TABLE temp.__fts5_probe")
        return True
    except sqlite3.OperationalError:
        return False


def _alias_index(spec: dict[str, Any]) -> tuple[dict[str, set[str]], dict[str, set[str]]]:
    """Return alias->lemmas and lemma->aliases using normalized terms."""
    alias_to_lemmas: dict[str, set[str]] = {}
    lemma_to_aliases: dict[str, set[str]] = {}
    for collection_name, alias_key in (("forms", "form"), ("synonyms", "term")):
        for entry in spec.get(collection_name, []):
            alias = fold_text(entry[alias_key])
            lemma = fold_text(entry["lemma"])
            alias_terms = tokens(alias)
            lemma_terms = tokens(lemma)
            # Multi-word expressions are indexed as their individual tokens.
            for alias_term in alias_terms:
                for lemma_term in lemma_terms:
                    alias_to_lemmas.setdefault(alias_term, set()).add(lemma_term)
                    lemma_to_aliases.setdefault(lemma_term, set()).add(alias_term)
    return alias_to_lemmas, lemma_to_aliases


def _expand_index_terms(
    values: list[str], alias_to_lemmas: dict[str, set[str]], lemma_to_aliases: dict[str, set[str]]
) -> str:
    result: set[str] = set()
    for value in values:
        for term in tokens(value):
            result.add(term)
            lemmas = alias_to_lemmas.get(term, {term})
            result.update(lemmas)
            for lemma in lemmas:
                result.update(lemma_to_aliases.get(lemma, set()))
    return " ".join(sorted(result))


def _verify_source_store(
    spec: dict[str, Any], source_store: str | Path | None
) -> SourceRegistry | None:
    if source_store is None:
        if not spec.get("demo_only"):
            raise PackBuildError(
                "Build poza demo wymaga --source-store wskazującego lokalny rejestr źródeł."
            )
        return None

    store_path = Path(source_store).expanduser()
    registry_file = store_path / "registry.sqlite3"
    if not store_path.is_dir() or not registry_file.is_file() or registry_file.is_symlink():
        raise PackBuildError("Nie znaleziono poprawnego lokalnego source-store.")
    try:
        registry = SourceRegistry(store_path)
        for source in spec["sources"]:
            record = registry.get_source(source["source_id"], source["version"])
            if record.sha256 != source["sha256"] or record.rights_status != source["rights_status"]:
                raise PackBuildError(
                    f"Source-store nie zgadza się z build-spec dla source_id={source['source_id']!r}."
                )
            registry.resolve_original(record.source_id, record.version, verify_hash=True)
        return registry
    except (SourceRegistryError, sqlite3.Error, OSError) as error:
        raise PackBuildError(f"Nie można zweryfikować source-store: {error}") from error


def verify_pack_sources(
    spec: dict[str, Any],
    *,
    source_store: str | Path | None = None,
    extraction_store: str | Path | None = None,
    allow_synthetic_demo: bool = False,
) -> dict[str, int | bool]:
    """Recheck M1 and, for supported text sources, exact M2 evidence locators.

    A demo fixture without an M1 store is intentionally allowed to remain a
    schema-only fixture. Any non-demo release requires M1, and a supported text
    source backed by M1 requires a live M2 extraction at this final boundary.
    """
    if type(allow_synthetic_demo) is not bool:
        raise PackBuildError("allow_synthetic_demo musi być wartością bool.")
    registry = _verify_source_store(spec, source_store)
    if registry is None:
        if extraction_store is not None:
            raise PackBuildError("--extraction-store wymaga również --source-store.")
        return {"m1_verified": False, "m2_text_locator_count": 0}

    evidence_sources: dict[tuple[str, int], tuple[SourceRecord, set[str]]] = {}
    try:
        for claim in spec["claims"]:
            for evidence in claim["evidence"]:
                source_id = evidence["source_id"]
                source_version = evidence["source_version"]
                key = (source_id, source_version)
                source = registry.get_source(source_id, source_version)
                if source.rights_status == "synthetic_test" and not allow_synthetic_demo:
                    raise PackBuildError(
                        "Syntetyczne evidence wymaga jawnego --allow-synthetic-demo."
                    )
                if source.media_type in SUPPORTED_MEDIA_TYPES:
                    if key not in evidence_sources:
                        evidence_sources[key] = (source, set())
                    evidence_sources[key][1].add(evidence["locator"])
    except SourceRegistryError as error:
        raise PackBuildError(f"Nie można zweryfikować źródła evidence w M1: {error}") from error

    if evidence_sources and extraction_store is None:
        raise PackBuildError(
            "Evidence z text/plain/Markdown lub PDF wymaga końcowej weryfikacji M2; podaj --extraction-store."
        )
    if extraction_store is None:
        return {"m1_verified": True, "m2_text_locator_count": 0}

    extraction_path = Path(extraction_store).expanduser()
    if extraction_path.is_symlink() or not extraction_path.is_file():
        raise PackBuildError("--extraction-store musi wskazywać istniejącą, zwykłą bazę M2.")
    try:
        m2 = ExtractionStore(
            extraction_path,
            registry.root,
            allow_synthetic=allow_synthetic_demo,
        )
        verified: dict[tuple[str, int], dict[str, Any]] = {}
        locator_count = 0
        for (source_id, source_version), (source, locators) in evidence_sources.items():
            extraction = verified.get((source_id, source_version))
            if extraction is None:
                extraction = m2.get_extraction(source_id, source_version)
                verified[(source_id, source_version)] = extraction
            record = extraction["record"]
            if record["source_sha256"] != source.sha256:
                raise PackBuildError(
                    f"Ekstrakcja M2 {source_id}@{source_version} nie odpowiada hash-source M1."
                )
            if record["media_type"] != source.media_type:
                raise PackBuildError(
                    f"Typ ekstrakcji M2 {source_id}@{source_version} nie zgadza się z M1."
                )
            available = {
                segment["locator"]
                for segment in extraction["segments"]
                if isinstance(segment["text"], str) and segment["text"].strip()
            }
            for locator in locators:
                if locator not in available:
                    raise PackBuildError(
                        f"Locator {locator!r} nie istnieje w ekstrakcji M2 {source_id}@{source_version}."
                    )
                locator_count += 1
    except PackBuildError:
        raise
    except (ExtractionError, SourceRegistryError, sqlite3.Error, OSError) as error:
        raise PackBuildError(f"Nie można zweryfikować evidence w M2: {error}") from error

    return {"m1_verified": True, "m2_text_locator_count": locator_count}


def _create_schema(connection: sqlite3.Connection) -> None:
    connection.executescript(
        """
        PRAGMA foreign_keys = ON;
        CREATE TABLE pack_meta (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
        );
        CREATE TABLE cards (
            card_id TEXT PRIMARY KEY,
            version INTEGER NOT NULL,
            topic TEXT NOT NULL,
            title TEXT NOT NULL,
            body TEXT NOT NULL,
            risk_class TEXT NOT NULL,
            week_from INTEGER,
            week_to INTEGER,
            reviewed_at TEXT NOT NULL
        );
        CREATE VIRTUAL TABLE card_fts USING fts5(
            card_id UNINDEXED,
            title,
            topic,
            body,
            questions,
            keywords,
            expanded,
            tokenize = 'unicode61 remove_diacritics 2'
        );
        CREATE TABLE forms (
            form_norm TEXT NOT NULL,
            lemma_norm TEXT NOT NULL,
            PRIMARY KEY (form_norm, lemma_norm)
        );
        CREATE TABLE synonyms (
            term_norm TEXT NOT NULL,
            lemma_norm TEXT NOT NULL,
            PRIMARY KEY (term_norm, lemma_norm)
        );
        CREATE INDEX idx_cards_week ON cards(week_from, week_to);
        """
    )


def build_pack(
    spec: dict[str, Any],
    output_path: str | Path,
    *,
    allow_synthetic_demo: bool = False,
    source_store: str | Path | None = None,
    extraction_store: str | Path | None = None,
) -> dict[str, Any]:
    """Build a minimal, source-free SQLite pack using an atomic file replace.

    `allow_synthetic_demo` is an explicit guard so synthetic fixture reviews cannot
    accidentally be treated as real approvals. This function never calls a network.
    """
    validate_pack_spec(spec)
    if spec.get("demo_only") and not allow_synthetic_demo:
        raise PackBuildError(
            "Paczka oznaczona demo_only wymaga jawnego --allow-synthetic-demo; "
            "nie wolno traktować syntetycznych akceptacji jako prawdziwych."
        )
    evidence_checks = verify_pack_sources(
        spec,
        source_store=source_store,
        extraction_store=extraction_store,
        allow_synthetic_demo=allow_synthetic_demo,
    )

    target = Path(output_path).expanduser().resolve()
    target.parent.mkdir(parents=True, exist_ok=True)
    fd, temp_name = tempfile.mkstemp(prefix=f".{target.name}.", suffix=".tmp", dir=target.parent)
    os.close(fd)
    temp_path = Path(temp_name)
    alias_to_lemmas, lemma_to_aliases = _alias_index(spec)

    try:
        connection = sqlite3.connect(temp_path)
        try:
            if not _has_fts5(connection):
                raise PackBuildError("Ta kompilacja SQLite nie zawiera FTS5.")
            _create_schema(connection)
            metadata = {
                "schema_version": SCHEMA_VERSION,
                "pack_id": spec["pack_id"],
                "version": spec["version"],
                "release": spec["release"],
                "issued_at": spec["issued_at"],
                "expires_at": spec["expires_at"],
                "demo_only": bool(spec.get("demo_only", False)),
                "card_count": len(spec["cards"]),
                "runtime_mode": "offline_retrieval_only",
                "source_citations_in_pack": False,
            }
            with connection:
                connection.executemany(
                    "INSERT INTO pack_meta(key, value) VALUES (?, ?)",
                    [(key, json.dumps(value, ensure_ascii=False)) for key, value in metadata.items()],
                )
                for card in spec["cards"]:
                    connection.execute(
                        """INSERT INTO cards(
                            card_id, version, topic, title, body, risk_class,
                            week_from, week_to, reviewed_at
                        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)""",
                        (
                            card["card_id"],
                            card["version"],
                            card["topic"],
                            card["title"],
                            card["body"],
                            card["risk_class"],
                            card.get("week_from"),
                            card.get("week_to"),
                            card["reviewed_at"],
                        ),
                    )
                    fts_fields = {
                        "title": card["title"],
                        "topic": card["topic"],
                        "body": card["body"],
                        "questions": " ".join(card["questions"]),
                        "keywords": " ".join(card["keywords"]),
                    }
                    normalized_fields = {
                        key: fold_text(value) for key, value in fts_fields.items()
                    }
                    expanded = _expand_index_terms(
                        list(fts_fields.values()), alias_to_lemmas, lemma_to_aliases
                    )
                    connection.execute(
                        """INSERT INTO card_fts(
                            card_id, title, topic, body, questions, keywords, expanded
                        ) VALUES (?, ?, ?, ?, ?, ?, ?)""",
                        (
                            card["card_id"],
                            normalized_fields["title"],
                            normalized_fields["topic"],
                            normalized_fields["body"],
                            normalized_fields["questions"],
                            normalized_fields["keywords"],
                            expanded,
                        ),
                    )
                connection.executemany(
                    "INSERT INTO forms(form_norm, lemma_norm) VALUES (?, ?)",
                    sorted(
                        {
                            (fold_text(item["form"]), fold_text(item["lemma"]))
                            for item in spec.get("forms", [])
                        }
                    ),
                )
                connection.executemany(
                    "INSERT INTO synonyms(term_norm, lemma_norm) VALUES (?, ?)",
                    sorted(
                        {
                            (fold_text(item["term"]), fold_text(item["lemma"]))
                            for item in spec.get("synonyms", [])
                        }
                    ),
                )
            connection.execute("PRAGMA optimize")
        finally:
            connection.close()

        # Re-open to ensure the file is structurally sound before replacing target.
        verify = sqlite3.connect(temp_path)
        try:
            result = verify.execute("PRAGMA integrity_check").fetchone()
            if result != ("ok",):
                raise PackBuildError(f"SQLite integrity_check nie powiódł się: {result!r}")
        finally:
            verify.close()
        os.replace(temp_path, target)
    except Exception:
        try:
            temp_path.unlink(missing_ok=True)
        except OSError:
            pass
        raise

    digest = hashlib.sha256(target.read_bytes()).hexdigest()
    return {
        "output": str(target),
        "sha256": digest,
        "pack_id": spec["pack_id"],
        "version": spec["version"],
        "release": spec["release"],
        "card_count": len(spec["cards"]),
        "demo_only": bool(spec.get("demo_only", False)),
        "source_store_verified": evidence_checks["m1_verified"],
        "m2_text_locator_count": evidence_checks["m2_text_locator_count"],
        "signed": False,
    }
