from __future__ import annotations

import copy
import json
import sqlite3
import tempfile
import unittest
from pathlib import Path

from pregnancy_content.extraction import ExtractionStore
from pregnancy_content.pack import PackBuildError, build_pack
from pregnancy_content.search import search_pack
from pregnancy_content.source_registry import SourceRegistry
from pregnancy_content.validation import ValidationError, claim_sha256, content_sha256, validate_pack_spec

ROOT = Path(__file__).resolve().parents[1]
DEMO_PATH = ROOT / "examples" / "demo_pack.json"


def load_demo() -> dict:
    return json.loads(DEMO_PATH.read_text(encoding="utf-8"))


def refresh_test_approvals(card: dict) -> None:
    digest = content_sha256(card)
    card["quality_gate"]["content_sha256"] = digest
    for review in card["reviews"]:
        review["content_sha256"] = digest


def set_demo_evidence_locator(spec: dict, locator: str) -> None:
    claim = spec["claims"][0]
    claim["evidence"][0]["locator"] = locator
    card = spec["cards"][0]
    evidence = card["evidence"][0]
    evidence["locator"] = locator
    evidence["claim_hashes"][claim["claim_id"]] = claim_sha256(claim)
    refresh_test_approvals(card)


class ContentSystemTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temp_dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp_dir.cleanup)
        self.pack_path = Path(self.temp_dir.name) / "demo.sqlite"

    def build_demo(self) -> None:
        build_pack(load_demo(), self.pack_path, allow_synthetic_demo=True)

    def test_demo_fixture_passes_publication_gate(self) -> None:
        validate_pack_spec(load_demo())

    def test_synthetic_fixture_requires_explicit_demo_flag(self) -> None:
        with self.assertRaises(PackBuildError):
            build_pack(load_demo(), self.pack_path)
        self.assertFalse(self.pack_path.exists())

    def test_non_demo_build_requires_a_registered_local_source_store(self) -> None:
        spec = load_demo()
        spec["demo_only"] = False
        spec["sources"][0]["rights_status"] = "owner_confirmed"
        with self.assertRaisesRegex(PackBuildError, "--source-store"):
            build_pack(spec, self.pack_path)

    def test_non_demo_build_checks_m1_and_m2_evidence_against_local_stores(self) -> None:
        spec = load_demo()
        spec["demo_only"] = False
        spec["sources"][0]["rights_status"] = "owner_confirmed"
        set_demo_evidence_locator(spec, "line:1-1")
        source_store = Path(self.temp_dir.name) / "source-store"
        registry = SourceRegistry(source_store)
        registry.register_file(
            ROOT / "examples" / "synthetic_source.txt",
            source_id="synthetic-only",
            version=1,
            rights_status="owner_confirmed",
            rights_basis="generated test fixture owned by this test",
            confirm_rights=True,
        )
        with self.assertRaisesRegex(PackBuildError, "--extraction-store"):
            build_pack(spec, self.pack_path, source_store=source_store)

        extraction_path = Path(self.temp_dir.name) / "extraction.sqlite3"
        extraction = ExtractionStore(
            extraction_path,
            source_store,
            confirm_local_processing=True,
        )
        extraction.extract("synthetic-only", 1)
        result = build_pack(
            spec,
            self.pack_path,
            source_store=source_store,
            extraction_store=extraction_path,
        )
        self.assertTrue(self.pack_path.is_file())
        self.assertEqual(result["m2_text_locator_count"], 1)

    def test_non_demo_build_rejects_rights_status_mismatch_with_local_registry(self) -> None:
        spec = load_demo()
        spec["demo_only"] = False
        spec["sources"][0]["rights_status"] = "public_domain"
        source_store = Path(self.temp_dir.name) / "source-store"
        registry = SourceRegistry(source_store)
        registry.register_file(
            ROOT / "examples" / "synthetic_source.txt",
            source_id="synthetic-only",
            version=1,
            rights_status="owner_confirmed",
            rights_basis="generated test fixture owned by this test",
            confirm_rights=True,
        )
        with self.assertRaisesRegex(PackBuildError, "Source-store nie zgadza"):
            build_pack(spec, self.pack_path, source_store=source_store)

    def test_pack_is_built_and_search_returns_prepared_card(self) -> None:
        self.build_demo()
        result = search_pack(self.pack_path, "jak przygotować pytania do wizyty")
        self.assertEqual(result["status"], "suggestions")
        self.assertEqual(result["items"][0]["card_id"], "demo-visit-prep")
        self.assertIn("syntetyczna karta", result["items"][0]["body"])
        self.assertNotIn("answer", result)
        self.assertNotIn("citations", result)
        self.assertNotIn("sources", result)
        self.assertEqual(result["topics"], ["organizacja rozmowy"])

    def test_polish_forms_and_synonyms_expand_locally(self) -> None:
        self.build_demo()
        result = search_pack(self.pack_path, "notatka ze spotkaniu")
        self.assertEqual(result["status"], "suggestions")

    def test_no_match_returns_browse_topics_without_invented_answer(self) -> None:
        self.build_demo()
        result = search_pack(self.pack_path, "kaktus orbitarny")
        self.assertEqual(result["status"], "no_match")
        self.assertEqual(result["items"], [])
        self.assertEqual(result["topics"], ["organizacja rozmowy"])
        self.assertNotIn("answer", result)

    def test_query_is_treated_as_text_not_fts_syntax(self) -> None:
        self.build_demo()
        result = search_pack(self.pack_path, '" OR * DROP TABLE cards --')
        self.assertEqual(result["status"], "no_match")
        connection = sqlite3.connect(self.pack_path)
        try:
            self.assertEqual(connection.execute("SELECT count(*) FROM cards").fetchone()[0], 1)
        finally:
            connection.close()

    def test_internal_sources_claim_ids_and_reviewers_are_not_in_pack(self) -> None:
        self.build_demo()
        raw = self.pack_path.read_bytes()
        self.assertNotIn(b"synthetic-only", raw)
        self.assertNotIn(b"CLAIM-SYNTH-01", raw)
        self.assertNotIn(b"synthetic-fixture-not-a-real-review", raw)
        connection = sqlite3.connect(self.pack_path)
        try:
            names = {row[0] for row in connection.execute("SELECT name FROM sqlite_master")}
            self.assertNotIn("evidence", names)
            columns = {row[1] for row in connection.execute("PRAGMA table_info(cards)")}
            self.assertNotIn("source_id", columns)
            self.assertNotIn("claim_ids", columns)
        finally:
            connection.close()

    def test_changed_card_requires_fresh_quality_gate_and_reviews(self) -> None:
        spec = load_demo()
        spec["cards"][0]["body"] += " Zmieniony tekst."
        with self.assertRaisesRegex(ValidationError, "bramka nie dotyczy"):
            validate_pack_spec(spec)

    def test_approval_cannot_publish_a_source_without_explicit_rights(self) -> None:
        spec = load_demo()
        spec["sources"][0]["rights_status"] = "unknown"
        with self.assertRaisesRegex(ValidationError, "rights_status"):
            validate_pack_spec(spec)

    def test_claim_revision_invalidates_the_card_evidence_link(self) -> None:
        spec = load_demo()
        spec["claims"][0]["text"] += " Revised wording."
        with self.assertRaisesRegex(ValidationError, "skrót claim"):
            validate_pack_spec(spec)

    def test_unresolved_contradiction_quarantines_a_linked_card(self) -> None:
        spec = load_demo()
        second_claim = copy.deepcopy(spec["claims"][0])
        second_claim["claim_id"] = "CLAIM-SYNTH-02"
        second_claim["text"] = "A second synthetic claim for the conflict test."
        spec["claims"].append(second_claim)
        spec["contradictions"].append(
            {
                "contradiction_id": "CONFLICT-SYNTH-01",
                "claim_ids": ["CLAIM-SYNTH-01", "CLAIM-SYNTH-02"],
                "status": "open",
            }
        )
        with self.assertRaisesRegex(ValidationError, "nierozstrzygniętą sprzeczność"):
            validate_pack_spec(spec)

    def test_nonaccepted_claim_cannot_be_published(self) -> None:
        spec = load_demo()
        spec["claims"][0]["status"] = "candidate"
        with self.assertRaisesRegex(ValidationError, "nie jest zaakceptowany"):
            validate_pack_spec(spec)

    def test_resolved_contradiction_requires_auditable_resolution_record(self) -> None:
        spec = load_demo()
        second_claim = copy.deepcopy(spec["claims"][0])
        second_claim["claim_id"] = "CLAIM-SYNTH-02"
        second_claim["text"] = "A second synthetic claim for the resolution test."
        spec["claims"].append(second_claim)
        spec["contradictions"].append(
            {
                "contradiction_id": "CONFLICT-SYNTH-01",
                "claim_ids": ["CLAIM-SYNTH-01", "CLAIM-SYNTH-02"],
                "status": "resolved",
            }
        )
        with self.assertRaisesRegex(ValidationError, "resolution_note"):
            validate_pack_spec(spec)
        spec["contradictions"][0].update(
            {
                "resolution_note": "Synthetic test only: the conflict was explicitly resolved.",
                "resolved_by": "test-owner",
                "resolved_at": "2026-12-12T00:00:00Z",
            }
        )
        validate_pack_spec(spec)

    def test_week_filter_excludes_nonmatching_scoped_card(self) -> None:
        spec = load_demo()
        scoped = copy.deepcopy(spec["cards"][0])
        scoped["card_id"] = "demo-week-scoped"
        scoped["topic"] = "przygotowanie rozmowy w tygodniu"
        scoped["title"] = "Lista tematów do rozmowy w określonym tygodniu"
        scoped["body"] = "To druga karta testowa o organizacji listy tematów do rozmowy."
        scoped["week_from"] = 20
        scoped["week_to"] = 24
        scoped["questions"] = [
            "jak przygotować pytania do wizyty",
            "co zapisać przed rozmową",
            "jak ułożyć listę pytań",
            "gdzie zanotować pytania na wizytę",
            "przygotowanie do rozmowy edukacyjnej",
            "czy mogę spisać tematy do omówienia",
            "jak uporządkować pytania przed wizytą",
            "notatka z pytaniami do spotkania",
        ]
        refresh_test_approvals(scoped)
        spec["cards"].append(scoped)
        build_pack(spec, self.pack_path, allow_synthetic_demo=True)

        early = search_pack(self.pack_path, "pytania do wizyty", gestational_week=10)
        later = search_pack(self.pack_path, "pytania do wizyty", gestational_week=22)
        self.assertNotIn("demo-week-scoped", {item["card_id"] for item in early["items"]})
        self.assertIn("demo-week-scoped", {item["card_id"] for item in later["items"]})

    def test_invalid_week_is_rejected(self) -> None:
        self.build_demo()
        with self.assertRaises(ValueError):
            search_pack(self.pack_path, "pytania", gestational_week=43)


if __name__ == "__main__":
    unittest.main()
