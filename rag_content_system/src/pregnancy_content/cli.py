from __future__ import annotations

import argparse
import json
import os
import sqlite3
import sys
import tempfile
from dataclasses import asdict
from pathlib import Path
from typing import Any

from .distribution import (
    create_release,
    generate_signing_keypair,
    update_revocations,
    verify_release,
)
from .extraction import ExtractionStore
from .knowledge_store import KnowledgeStore, KnowledgeStoreError
from .pack import PackBuildError, build_pack, verify_pack_sources
from .search import PackReadError, search_pack
from .source_registry import SourceRegistry
from .validation import ValidationError, validate_pack_spec


def _load_json(path: str) -> dict[str, Any]:
    try:
        with Path(path).expanduser().open("r", encoding="utf-8") as handle:
            value = json.load(handle)
    except (OSError, json.JSONDecodeError) as error:
        raise ValueError(f"Nie można wczytać JSON z {path!r}: {error}") from error
    if not isinstance(value, dict):
        raise ValueError("Główny element JSON musi być obiektem.")
    return value


def _require_fields(
    value: dict[str, Any], *, required: set[str], optional: set[str] | None = None
) -> None:
    optional = optional or set()
    missing = required - value.keys()
    unknown = value.keys() - required - optional
    if missing:
        raise ValueError("Brak pól JSON: " + ", ".join(sorted(missing)))
    if unknown:
        raise ValueError("Nieznane pola JSON: " + ", ".join(sorted(unknown)))


def _save_private_json(path: str, value: dict[str, Any]) -> Path:
    """Atomically save an M3 export spec under a caller-provided private directory."""
    target = Path(path).expanduser()
    if target.is_symlink():
        raise ValueError("Plik eksportu nie może być dowiązaniem symbolicznym.")
    parent = target.parent.resolve()
    if not parent.is_dir():
        raise ValueError("Katalog eksportu musi wcześniej istnieć i być prywatny.")
    if os.name == "posix" and parent.stat().st_mode & 0o077:
        raise ValueError("Katalog eksportu musi mieć prawa 0700; nie zapisuję danych M3 w katalogu współdzielonym.")

    descriptor, temporary_name = tempfile.mkstemp(prefix=f".{target.name}.", suffix=".pending", dir=parent)
    temporary_path = Path(temporary_name)
    try:
        if os.name == "posix":
            os.fchmod(descriptor, 0o600)
        with os.fdopen(descriptor, "w", encoding="utf-8") as handle:
            json.dump(value, handle, ensure_ascii=False, indent=2)
            handle.write("\n")
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(temporary_path, target)
    except Exception:
        temporary_path.unlink(missing_ok=True)
        raise
    return target.resolve()


def _add_knowledge_store_options(parser: argparse.ArgumentParser) -> None:
    parser.add_argument("--db", required=True, help="Ścieżka lokalnej bazy M3; przechowuj poza repozytorium.")
    parser.add_argument("--source-store", required=True, help="Wcześniej utworzony lokalny magazyn źródeł M1.")
    parser.add_argument(
        "--extraction-store",
        help="Lokalna baza M2; wymagana dla evidence z text/plain/Markdown/PDF i sprawdzana przy bramce publikacji.",
    )
    parser.add_argument(
        "--allow-synthetic",
        action="store_true",
        help="Jawnie zezwól na testowe dane synthetic_test; nie używaj dla produkcyjnych materiałów.",
    )


def _add_extraction_options(parser: argparse.ArgumentParser) -> None:
    parser.add_argument("--db", required=True, help="Ścieżka prywatnej bazy ekstrakcji M2; poza M1/M3/repozytorium.")
    parser.add_argument("--source-store", required=True, help="Lokalny magazyn źródeł M1.")


def _add_extraction_commands(subparsers: argparse._SubParsersAction[argparse.ArgumentParser]) -> None:
    extraction = subparsers.add_parser(
        "extract", help="Lokalna ekstrakcja UTF-8 text/Markdown lub tekstu PDF z M1 do prywatnego M2; bez OCR."
    )
    actions = extraction.add_subparsers(dest="extraction_action", required=True)

    extract_text = actions.add_parser(
        "text", help="Wyodrębnij lokalny UTF-8 lub tekstowy PDF; skany bez warstwy tekstowej są pomijane."
    )
    _add_extraction_options(extract_text)
    extract_text.add_argument("--source-id", required=True)
    extract_text.add_argument("--version", type=int, required=True)
    extract_text.add_argument(
        "--allow-synthetic",
        action="store_true",
        help="Jawnie zezwól na syntetyczny plik testowy.",
    )
    extract_text.add_argument(
        "--confirm-local-processing",
        action="store_true",
        help="Dla innych niż synthetic_test źródeł: osobne potwierdzenie lokalnej ekstrakcji.",
    )

    extract_list = actions.add_parser("list", help="Pokaż metadane ekstrakcji M2 bez treści.")
    _add_extraction_options(extract_list)
    extract_list.add_argument("--source-id", help="Opcjonalny filtr źródła.")

    extract_show = actions.add_parser("show", help="Pokaż lokalny tekst M2 lub pojedynczy segment z locatorem.")
    _add_extraction_options(extract_show)
    extract_show.add_argument("--source-id", required=True)
    extract_show.add_argument("--version", type=int, required=True)
    extract_show.add_argument("--segment-index", type=int, help="Opcjonalny 1-based indeks segmentu.")

    extract_purge = actions.add_parser("purge", help="Usuń ekstrakcję M2 i zachowaj wyłącznie metadane audytu usunięcia.")
    _add_extraction_options(extract_purge)
    extract_purge.add_argument("--source-id", required=True)
    extract_purge.add_argument("--version", type=int, required=True)
    extract_purge.add_argument("--actor", required=True)
    extract_purge.add_argument("--reason", required=True)

    purge_events = actions.add_parser("purge-events", help="Pokaż metadane audytowe usunięć M2.")
    _add_extraction_options(purge_events)
    purge_events.add_argument("--source-id", help="Opcjonalny filtr źródła.")


def _add_knowledge_commands(subparsers: argparse._SubParsersAction[argparse.ArgumentParser]) -> None:
    knowledge = subparsers.add_parser(
        "knowledge", help="Lokalne wersjonowanie claimów/kart, recenzje, audyt i bramki M3."
    )
    actions = knowledge.add_subparsers(dest="knowledge_action", required=True)

    def add_action(name: str, help_text: str) -> argparse.ArgumentParser:
        command = actions.add_parser(name, help=help_text)
        _add_knowledge_store_options(command)
        return command

    add_action("init", "Utwórz lub otwórz lokalną bazę M3.")

    claim_create = add_action("claim-create", "Dodaj nową, niezmienną wersję kandydującego claimu z evidence M1.")
    claim_create.add_argument("--input", required=True, help="Prywatny JSON: claim_id, statement, scope, evidence, actor.")

    claim_list = add_action("claim-list", "Pokaż wersje claimów z ich wewnętrznym evidence.")
    claim_list.add_argument("--claim-id", help="Opcjonalnie ogranicz wynik do jednego claim_id.")

    claim_transition = add_action("claim-transition", "Dodaj nową wersję claimu ze zmianą statusu.")
    claim_transition.add_argument("--claim-id", required=True)
    claim_transition.add_argument("--expected-version", type=int, required=True)
    claim_transition.add_argument("--status", choices=("accepted", "quarantined", "rejected", "candidate"), required=True)
    claim_transition.add_argument("--actor", required=True)
    claim_transition.add_argument("--reason", required=True)

    contradiction_open = add_action("contradiction-open", "Otwórz sprzeczność i skieruj powiązane claimy do kwarantanny publikacyjnej.")
    contradiction_open.add_argument("--input", required=True, help="Prywatny JSON: contradiction_id, claims, summary, actor.")

    contradiction_get = add_action("contradiction-get", "Pokaż sprzeczność i powiązane wersje claimów.")
    contradiction_get.add_argument("--contradiction-id", required=True)

    contradiction_resolve = add_action("contradiction-resolve", "Zapisz audytowalne rozstrzygnięcie sprzeczności.")
    contradiction_resolve.add_argument("--contradiction-id", required=True)
    contradiction_resolve.add_argument("--resolution-note", required=True)
    contradiction_resolve.add_argument("--resolved-by", required=True)

    card_create = add_action("card-create", "Dodaj nową, niezmienną wersję karty z linkami do claimów.")
    card_create.add_argument("--input", required=True, help="Prywatny JSON: card_id, content, claims, actor.")

    card_get = add_action("card-get", "Pokaż wersję karty, wewnętrzne evidence i hash do recenzji.")
    card_get.add_argument("--card-id", required=True)
    card_get.add_argument("--version", type=int, required=True)

    quality_gate = add_action("quality-gate", "Dopisz wynik wymaganej bramki jakości do wersji i hasha karty.")
    quality_gate.add_argument("--input", required=True, help="Prywatny JSON z card_id, version, decyzją, kontrolami i hashem.")

    review = add_action("review", "Zapisz decyzję recenzji wierności albo bezpieczeństwa dla konkretnego hasha.")
    review.add_argument("--input", required=True, help="Prywatny JSON z danymi recenzji; nie jest wysyłany do AI.")

    release_gate = add_action("gate", "Sprawdź bramkę publikacji M3.")
    release_gate.add_argument("--card-id", required=True)
    release_gate.add_argument("--version", type=int, required=True)

    owner_approve = add_action("owner-approve", "Zapisz końcową akceptację właściciela po przejściu pozostałych bramek.")
    owner_approve.add_argument("--card-id", required=True)
    owner_approve.add_argument("--version", type=int, required=True)
    owner_approve.add_argument("--owner-id", required=True)
    owner_approve.add_argument("--reviewed-sha256", required=True)

    events = add_action("events", "Pokaż ostatnie zdarzenia audytowe M3.")
    events.add_argument("--limit", type=int, default=100)

    export_spec = add_action("export-spec", "Eksportuj zatwierdzone karty do prywatnego specyfikatora paczki.")
    export_spec.add_argument("--input", required=True, help="Prywatny JSON z metadanymi paczki i listą kart.")
    export_spec.add_argument("--out", required=True, help="Docelowy JSON; katalog musi być prywatny (POSIX 0700).")


def _add_release_commands(subparsers: argparse._SubParsersAction[argparse.ArgumentParser]) -> None:
    release = subparsers.add_parser(
        "release",
        help="Twórz i weryfikuj lokalne wydania M5; żadna komenda nie wysyła plików do sieci.",
    )
    actions = release.add_subparsers(dest="release_action", required=True)

    keygen = actions.add_parser("keygen", help="Utwórz lokalny klucz Ed25519 do podpisów wydań.")
    keygen.add_argument("--private-key", required=True, help="Nowy plik PEM w prywatnym katalogu 0700.")
    keygen.add_argument("--public-key", required=True, help="Nowy plik PEM klucza publicznego.")

    create = actions.add_parser("create", help="Utwórz katalog statycznego wydania z podpisanymi metadanymi.")
    create.add_argument("pack", help="Istniejąca paczka M4 SQLite.")
    create.add_argument("--out", required=True, help="Nowy katalog docelowy; istniejący nie jest nadpisywany.")
    create.add_argument("--private-key", required=True, help="Lokalny klucz Ed25519 PEM.")
    create.add_argument(
        "--allow-synthetic-demo",
        action="store_true",
        help="Jawnie zezwól na podpisanie fixture'a demo; nie oznacza to prawdziwej publikacji.",
    )

    verify = actions.add_parser("verify", help="Sprawdź podpisy, daty, hashe i SQLite wydania lokalnego.")
    verify.add_argument("directory", help="Katalog zawierający catalog.json, revocations.json i packs/.")
    verify.add_argument("--public-key", required=True, help="Zaufany klucz publiczny dostarczony niezależnie.")

    revoke = actions.add_parser("revoke", help="Dodaj podpisane wycofania kart/wersji do wydania lokalnego.")
    revoke.add_argument("directory", help="Istniejący katalog wydania.")
    revoke.add_argument("--private-key", required=True, help="Ten sam lokalny klucz, który podpisał catalog.json.")
    revoke.add_argument("--items", required=True, help="Prywatny JSON: {\"items\":[{\"card_id\":...,\"max_version\":...}]}.")


def make_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="pregnancy-rag",
        description="Budowanie paczki offline i lokalne wyszukiwanie gotowych kart.",
    )
    subparsers = parser.add_subparsers(dest="command", required=True)

    validate_parser = subparsers.add_parser("validate", help="Sprawdź gate publikacji bez budowania paczki.")
    validate_parser.add_argument("spec", help="Lokalny plik JSON z kartami.")
    validate_parser.add_argument("--source-store", help="Opcjonalny M1 do końcowej kontroli źródeł/evidence.")
    validate_parser.add_argument("--extraction-store", help="M2 wymagany dla evidence z UTF-8 text/Markdown lub PDF.")
    validate_parser.add_argument(
        "--allow-synthetic-demo",
        action="store_true",
        help="Jawnie zezwól na weryfikację wyłącznie syntetycznej paczki demo.",
    )

    build_parser = subparsers.add_parser("build", help="Zbuduj lokalną paczkę SQLite FTS5.")
    build_parser.add_argument("spec", help="Lokalny plik JSON z kartami.")
    build_parser.add_argument("--out", required=True, help="Docelowa ścieżka pliku SQLite.")
    build_parser.add_argument(
        "--source-store",
        help="Wymagany przy buildzie poza demo: lokalny rejestr źródeł M1.",
    )
    build_parser.add_argument(
        "--extraction-store",
        help="Wymagany przy evidence z text/plain/Markdown lub PDF: lokalna baza ekstrakcji M2.",
    )
    build_parser.add_argument(
        "--allow-synthetic-demo",
        action="store_true",
        help="Jawnie zezwól na build wyłącznie demonstracyjnej, syntetycznej paczki.",
    )

    source_parser = subparsers.add_parser(
        "source-register", help="Zarejestruj i skopiuj plik do lokalnego, prywatnego magazynu źródeł."
    )
    source_parser.add_argument("file", help="Ścieżka do pliku wskazanego przez operatora; nie jest wysyłany w sieć.")
    source_parser.add_argument("--store", required=True, help="Lokalny katalog prywatnego magazynu poza repozytorium.")
    source_parser.add_argument("--source-id", required=True, help="Stabilny, wewnętrzny identyfikator źródła.")
    source_parser.add_argument("--version", type=int, required=True, help="Numer wersji źródła.")
    source_parser.add_argument(
        "--rights-status",
        required=True,
        choices=("owner_confirmed", "public_domain", "synthetic_test"),
        help="Status zadeklarowany przez operatora; nie jest automatycznie weryfikowany.",
    )
    source_parser.add_argument("--rights-basis", required=True, help="Wewnętrzny odnośnik/notatka o podstawie praw.")
    source_parser.add_argument(
        "--confirm-rights",
        action="store_true",
        help="Potwierdź, że operator sprawdził prawo do lokalnego przetwarzania.",
    )
    source_parser.add_argument(
        "--allow-synthetic",
        action="store_true",
        help="Jawnie zezwól wyłącznie na plik testowy ze statusem synthetic_test.",
    )

    search_parser = subparsers.add_parser("search", help="Szukaj lokalnie w istniejącej paczce.")
    search_parser.add_argument("pack", help="Ścieżka lokalnego pliku SQLite.")
    search_parser.add_argument("question", help="Pytanie użytkownika (pozostaje lokalne).")
    search_parser.add_argument("--week", type=int, help="Opcjonalny tydzień ciąży: 1–42.")
    search_parser.add_argument("--limit", type=int, default=5, help="Liczba kart (1–10, domyślnie 5).")

    _add_extraction_commands(subparsers)
    _add_knowledge_commands(subparsers)
    _add_release_commands(subparsers)
    return parser


def _extraction_command(args: argparse.Namespace) -> int:
    if args.extraction_action == "text":
        store = ExtractionStore(
            args.db,
            args.source_store,
            allow_synthetic=args.allow_synthetic,
            confirm_local_processing=args.confirm_local_processing,
        )
        result: Any = asdict(store.extract(args.source_id, args.version))
    elif args.extraction_action == "list":
        store = ExtractionStore(args.db, args.source_store)
        result = [asdict(record) for record in store.list_extractions(args.source_id)]
    elif args.extraction_action == "show":
        store = ExtractionStore(args.db, args.source_store)
        extraction = store.get_extraction(args.source_id, args.version)
        if args.segment_index is None:
            result = extraction
        else:
            segment = next(
                (item for item in extraction["segments"] if item["segment_index"] == args.segment_index),
                None,
            )
            if segment is None:
                raise ValueError("Nie znaleziono segmentu o podanym indeksie.")
            result = {
                "record": extraction["record"],
                "segment": segment,
            }
    elif args.extraction_action == "purge":
        store = ExtractionStore(args.db, args.source_store)
        result = store.purge_extraction(
            args.source_id,
            args.version,
            actor=args.actor,
            reason=args.reason,
        )
    elif args.extraction_action == "purge-events":
        store = ExtractionStore(args.db, args.source_store)
        result = store.list_purge_events(args.source_id)
    else:  # pragma: no cover - argparse constrains this branch
        raise ValueError(f"Nieznana komenda extract: {args.extraction_action}")
    print(json.dumps(result, ensure_ascii=False, indent=2))
    return 0


def _knowledge_command(args: argparse.Namespace) -> int:
    store = KnowledgeStore(
        args.db,
        args.source_store,
        allow_synthetic=args.allow_synthetic,
        extraction_store=args.extraction_store,
    )
    action = args.knowledge_action

    if action == "init":
        result: Any = {"status": "ready", "database": str(store.database_path)}
    elif action == "claim-create":
        data = _load_json(args.input)
        _require_fields(data, required={"claim_id", "statement", "scope", "evidence", "actor"})
        result = store.create_claim_version(
            data["claim_id"],
            statement=data["statement"],
            scope=data["scope"],
            evidence=data["evidence"],
            actor=data["actor"],
        )
    elif action == "claim-list":
        result = store.list_claim_versions(args.claim_id)
    elif action == "claim-transition":
        result = store.transition_claim(
            args.claim_id,
            expected_version=args.expected_version,
            new_status=args.status,
            actor=args.actor,
            reason=args.reason,
        )
    elif action == "contradiction-open":
        data = _load_json(args.input)
        _require_fields(data, required={"contradiction_id", "claims", "summary", "actor"})
        result = store.create_contradiction(
            data["contradiction_id"],
            claims=data["claims"],
            summary=data["summary"],
            actor=data["actor"],
        )
    elif action == "contradiction-get":
        result = store.get_contradiction(args.contradiction_id)
    elif action == "contradiction-resolve":
        result = store.resolve_contradiction(
            args.contradiction_id,
            resolution_note=args.resolution_note,
            resolved_by=args.resolved_by,
        )
    elif action == "card-create":
        data = _load_json(args.input)
        _require_fields(data, required={"card_id", "content", "claims", "actor"})
        result = store.create_card_version(
            data["card_id"], content=data["content"], claims=data["claims"], actor=data["actor"]
        )
    elif action == "card-get":
        result = store.get_card_version(args.card_id, args.version)
    elif action == "quality-gate":
        data = _load_json(args.input)
        _require_fields(
            data,
            required={"card_id", "version", "decision", "checks", "checker_id", "checked_sha256"},
        )
        result = store.record_quality_gate(
            data["card_id"],
            data["version"],
            decision=data["decision"],
            checks=data["checks"],
            checker_id=data["checker_id"],
            checked_sha256=data["checked_sha256"],
        )
    elif action == "review":
        data = _load_json(args.input)
        _require_fields(
            data,
            required={"card_id", "version", "role", "reviewer_id", "decision", "reviewed_sha256"},
            optional={"notes"},
        )
        result = store.record_review(
            data["card_id"],
            data["version"],
            role=data["role"],
            reviewer_id=data["reviewer_id"],
            decision=data["decision"],
            reviewed_sha256=data["reviewed_sha256"],
            notes=data.get("notes", ""),
        )
    elif action == "gate":
        result = store.evaluate_release(args.card_id, args.version).as_dict()
    elif action == "owner-approve":
        result = store.approve_for_release(
            args.card_id,
            args.version,
            owner_id=args.owner_id,
            reviewed_sha256=args.reviewed_sha256,
        ).as_dict()
    elif action == "events":
        result = store.list_events(limit=args.limit)
    elif action == "export-spec":
        data = _load_json(args.input)
        _require_fields(
            data,
            required={"pack_id", "version", "release", "issued_at", "expires_at", "cards"},
            optional={"forms", "synonyms", "forbidden_source_terms"},
        )
        exported = store.export_pack_spec(
            pack_id=data["pack_id"],
            version=data["version"],
            release=data["release"],
            issued_at=data["issued_at"],
            expires_at=data["expires_at"],
            cards=data["cards"],
            forms=data.get("forms"),
            synonyms=data.get("synonyms"),
            forbidden_source_terms=data.get("forbidden_source_terms"),
        )
        output_path = _save_private_json(args.out, exported)
        result = {
            "status": "exported",
            "path": str(output_path),
            "card_count": len(exported["cards"]),
            "demo_only": exported["demo_only"],
        }
    else:  # pragma: no cover - argparse constrains this branch
        raise ValueError(f"Nieznana komenda knowledge: {action}")

    print(json.dumps(result, ensure_ascii=False, indent=2, default=asdict))
    return 0


def _release_command(args: argparse.Namespace) -> int:
    if args.release_action == "keygen":
        result = generate_signing_keypair(args.private_key, args.public_key)
    elif args.release_action == "create":
        result = create_release(
            args.pack,
            args.out,
            args.private_key,
            allow_synthetic_demo=args.allow_synthetic_demo,
        )
    elif args.release_action == "verify":
        result = verify_release(args.directory, args.public_key)
    elif args.release_action == "revoke":
        data = _load_json(args.items)
        _require_fields(data, required={"items"})
        result = update_revocations(args.directory, args.private_key, data["items"])
    else:  # pragma: no cover - argparse constrains this branch
        raise ValueError(f"Nieznana komenda release: {args.release_action}")
    print(json.dumps(result, ensure_ascii=False, indent=2))
    return 0


def main(argv: list[str] | None = None) -> int:
    parser = make_parser()
    args = parser.parse_args(argv)
    try:
        if args.command == "validate":
            spec = _load_json(args.spec)
            validate_pack_spec(spec)
            evidence_checks = verify_pack_sources(
                spec,
                source_store=args.source_store,
                extraction_store=args.extraction_store,
                allow_synthetic_demo=args.allow_synthetic_demo,
            )
            print(
                json.dumps(
                    {
                        "status": "pass",
                        "card_count": len(spec["cards"]),
                        "source_store_verified": evidence_checks["m1_verified"],
                        "m2_text_locator_count": evidence_checks["m2_text_locator_count"],
                    }
                )
            )
            return 0
        if args.command == "build":
            spec = _load_json(args.spec)
            result = build_pack(
                spec,
                args.out,
                allow_synthetic_demo=args.allow_synthetic_demo,
                source_store=args.source_store,
                extraction_store=args.extraction_store,
            )
            print(json.dumps(result, ensure_ascii=False, indent=2))
            return 0
        if args.command == "source-register":
            registry = SourceRegistry(args.store)
            record = registry.register_file(
                args.file,
                source_id=args.source_id,
                version=args.version,
                rights_status=args.rights_status,
                rights_basis=args.rights_basis,
                confirm_rights=args.confirm_rights,
                allow_synthetic=args.allow_synthetic,
            )
            print(json.dumps(asdict(record), ensure_ascii=False, indent=2))
            return 0
        if args.command == "knowledge":
            return _knowledge_command(args)
        if args.command == "release":
            return _release_command(args)
        if args.command == "extract":
            return _extraction_command(args)
        if args.command == "search":
            result = search_pack(args.pack, args.question, gestational_week=args.week, limit=args.limit)
            print(json.dumps(result, ensure_ascii=False, indent=2))
            return 0
    except (ValueError, ValidationError, PackBuildError, PackReadError, OSError, sqlite3.Error) as error:
        print(f"Błąd: {error}", file=sys.stderr)
        return 2
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
