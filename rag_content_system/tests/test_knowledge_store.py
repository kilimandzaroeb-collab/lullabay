from __future__ import annotations

import json
import os
import sqlite3
import tempfile
import unittest
from contextlib import redirect_stdout
from io import StringIO
from pathlib import Path

from pdf_fixtures import make_synthetic_pdf
from pregnancy_content.cli import main
from pregnancy_content.extraction import ExtractionStore
from pregnancy_content.knowledge_store import KnowledgeStore, KnowledgeStoreError
from pregnancy_content.pack import PackBuildError, build_pack
from pregnancy_content.search import search_pack
from pregnancy_content.source_registry import SourceRegistry
from pregnancy_content.validation import ValidationError, claim_sha256, content_sha256, validate_pack_spec

ROOT = Path(__file__).resolve().parents[1]
QUALITY_CHECKS = {
    "schema": True,
    "scope": True,
    "source_fidelity": True,
    "no_source_leak": True,
    "similarity": True,
}
CARD_CONTENT = {
    "topic": "test-only",
    "title": "Syntetyczna karta testowa",
    "body": "Wyłącznie treść syntetyczna do sprawdzenia przepływu redakcyjnego. Nie jest poradą medyczną.",
    "risk_class": "A",
    "week_from": None,
    "week_to": None,
    "questions": [
        "jak działa próbny przepływ",
        "gdzie znaleźć kartę testową",
        "jak sprawdzić lokalne źródło",
        "jak powiązać claim z kartą",
        "czy ta treść jest syntetyczna",
        "jak trafić do tematu testowego",
        "jak przygotować wyszukiwanie próbne",
        "jak sprawdzić wersję karty",
    ],
    "keywords": ["syntetyczny test", "lokalny przepływ"],
}


def rewrite_export_locator(spec: dict, locator: str) -> None:
    claim = spec["claims"][0]
    claim["evidence"][0]["locator"] = locator
    claim_digest = claim_sha256(claim)
    card = spec["cards"][0]
    card_evidence = card["evidence"][0]
    card_evidence["locator"] = locator
    card_evidence["claim_hashes"][claim["claim_id"]] = claim_digest
    digest = content_sha256(card)
    card["quality_gate"]["content_sha256"] = digest
    for review in card["reviews"]:
        review["content_sha256"] = digest


class KnowledgeStoreTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temp_dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp_dir.cleanup)
        self.root = Path(self.temp_dir.name)
        self.source_store = self.root / "m1-source-store"
        self.source_registry = SourceRegistry(self.source_store)
        self.source_registry.register_file(
            ROOT / "examples" / "synthetic_source.txt",
            source_id="synthetic-only",
            version=1,
            rights_status="synthetic_test",
            rights_basis="synthetic-example-file-only",
            allow_synthetic=True,
        )
        self.extraction_db = self.root / "m2-extraction" / "extraction.sqlite3"
        self.extraction_store = ExtractionStore(
            self.extraction_db,
            self.source_store,
            allow_synthetic=True,
        )
        self.extraction_store.extract("synthetic-only", 1)
        self.knowledge_db = self.root / "m3-knowledge" / "knowledge.sqlite3"
        self.store = KnowledgeStore(
            self.knowledge_db,
            self.source_store,
            allow_synthetic=True,
            extraction_store=self.extraction_db,
        )

    def add_accepted_claim(self, claim_id: str = "CLAIM-SYNTH-01") -> dict:
        candidate = self.store.create_claim_version(
            claim_id,
            statement="This is a synthetic claim used only to test local workflow wiring.",
            scope="test-only; no pregnancy or clinical guidance",
            evidence=[
                {
                    "source_id": "synthetic-only",
                    "source_version": 1,
                    "locator": "line:1-1",
                }
            ],
            actor="synthetic-author",
        )
        return self.store.transition_claim(
            claim_id,
            expected_version=candidate["version"],
            new_status="accepted",
            actor="synthetic-reviewer",
            reason="Synthetic test fixture passes status-transition test only.",
        )

    def add_card(self, claim: dict, card_id: str = "demo-knowledge-card") -> dict:
        return self.store.create_card_version(
            card_id,
            content=CARD_CONTENT,
            claims=[{"claim_id": claim["claim_id"], "version": claim["version"]}],
            actor="synthetic-author",
        )

    def pass_quality_gate(self, card: dict) -> None:
        self.store.record_quality_gate(
            card["card_id"],
            card["version"],
            decision="pass",
            checks=QUALITY_CHECKS,
            checker_id="synthetic-static-checks",
            checked_sha256=card["content_sha256"],
        )

    def add_two_reviews(self, card: dict) -> None:
        for role in ("wiernosc", "bezpieczenstwo"):
            self.store.record_review(
                card["card_id"],
                card["version"],
                role=role,
                reviewer_id=f"synthetic-{role}",
                decision="akceptacja",
                reviewed_sha256=card["content_sha256"],
                notes="Synthetic review fixture, not a real review.",
            )

    def approve(self, card: dict) -> None:
        self.store.approve_for_release(
            card["card_id"],
            card["version"],
            owner_id="synthetic-owner",
            reviewed_sha256=card["content_sha256"],
        )

    def ready_export_spec(self) -> dict:
        claim = self.add_accepted_claim()
        card = self.add_card(claim)
        self.pass_quality_gate(card)
        self.add_two_reviews(card)
        self.approve(card)
        return self.store.export_pack_spec(
            pack_id="synthetic-knowledge-demo",
            version=1,
            release=1,
            issued_at="2026-12-12T00:00:00Z",
            expires_at="2027-12-12T00:00:00Z",
            cards=[{"card_id": card["card_id"], "version": card["version"]}],
        )

    def test_claim_status_change_creates_a_new_immutable_version(self) -> None:
        candidate = self.store.create_claim_version(
            "CLAIM-SYNTH-01",
            statement="Synthetic claim candidate.",
            scope="test only",
            evidence=[
                {
                    "source_id": "synthetic-only",
                    "source_version": 1,
                    "locator": "line:1-1",
                }
            ],
            actor="synthetic-author",
        )
        accepted = self.store.transition_claim(
            candidate["claim_id"],
            expected_version=1,
            new_status="accepted",
            actor="synthetic-owner",
            reason="Test version transition.",
        )
        self.assertEqual(candidate["status"], "candidate")
        self.assertEqual(accepted["status"], "accepted")
        self.assertEqual(accepted["version"], 2)
        self.assertNotEqual(candidate["sha256"], accepted["sha256"])
        self.assertEqual([item["version"] for item in self.store.list_claim_versions()], [1, 2])

    def test_m3_draft_can_keep_risk_class_unassigned_but_cannot_pass_or_publish(self) -> None:
        claim = self.add_accepted_claim()
        content = dict(CARD_CONTENT)
        content["risk_class"] = None
        card = self.store.create_card_version(
            "unclassified-m3-draft",
            content=content,
            claims=[{"claim_id": claim["claim_id"], "version": claim["version"]}],
            actor="synthetic-author",
        )
        self.assertIsNone(card["content"]["risk_class"])
        gate = self.store.evaluate_release(card["card_id"], card["version"])
        self.assertEqual(gate.status, "blocked")
        self.assertTrue(any("risk_class nie został przypisany" in reason for reason in gate.reasons))
        with self.assertRaisesRegex(KnowledgeStoreError, "przypisaniem zatwierdzonego risk_class"):
            self.store.record_quality_gate(
                card["card_id"], card["version"],
                decision="pass", checks=QUALITY_CHECKS,
                checker_id="synthetic-checker", checked_sha256=card["content_sha256"],
            )

    def test_m4_spec_rejects_an_unassigned_risk_class(self) -> None:
        spec = self.ready_export_spec()
        spec["cards"][0]["risk_class"] = None
        with self.assertRaisesRegex(ValidationError, "risk_class"):
            validate_pack_spec(spec)

    def test_text_claim_evidence_requires_an_exact_m2_locator(self) -> None:
        evidence = [
            {
                "source_id": "synthetic-only",
                "source_version": 1,
                "locator": "line:99-99",
            }
        ]
        with self.assertRaisesRegex(KnowledgeStoreError, "nie istnieje w ekstrakcji M2"):
            self.store.create_claim_version(
                "CLAIM-BAD-LOCATOR",
                statement="Synthetic invalid-locator test only.",
                scope="test only",
                evidence=evidence,
                actor="synthetic-author",
            )
        self.assertEqual(self.store.list_claim_versions("CLAIM-BAD-LOCATOR"), [])

        store_without_m2 = KnowledgeStore(
            self.root / "m3-without-m2" / "knowledge.sqlite3",
            self.source_store,
            allow_synthetic=True,
        )
        with self.assertRaisesRegex(KnowledgeStoreError, "wymaga --extraction-store"):
            store_without_m2.create_claim_version(
                "CLAIM-NO-M2",
                statement="Synthetic missing-M2 test only.",
                scope="test only",
                evidence=[{**evidence[0], "locator": "line:1-1"}],
                actor="synthetic-author",
            )

    def test_m4_build_validates_pdf_page_locator_against_local_m2(self) -> None:
        pdf_path = self.root / "synthetic-pdf-evidence.pdf"
        pdf_path.write_bytes(make_synthetic_pdf(["Synthetic PDF evidence page."]))
        self.source_registry.register_file(
            pdf_path,
            source_id="synthetic-pdf",
            version=1,
            rights_status="synthetic_test",
            rights_basis="synthetic-example-file-only",
            allow_synthetic=True,
        )
        self.extraction_store.extract("synthetic-pdf", 1)

        candidate = self.store.create_claim_version(
            "CLAIM-PDF-SYNTH-01",
            statement="Synthetic PDF evidence linkage for an integration test.",
            scope="test-only; no pregnancy or clinical guidance",
            evidence=[
                {
                    "source_id": "synthetic-pdf",
                    "source_version": 1,
                    "locator": "page:1",
                }
            ],
            actor="synthetic-author",
        )
        claim = self.store.transition_claim(
            candidate["claim_id"],
            expected_version=candidate["version"],
            new_status="accepted",
            actor="synthetic-reviewer",
            reason="Synthetic PDF integration fixture only.",
        )
        card = self.store.create_card_version(
            "synthetic-pdf-card",
            content=CARD_CONTENT,
            claims=[{"claim_id": claim["claim_id"], "version": claim["version"]}],
            actor="synthetic-author",
        )
        self.pass_quality_gate(card)
        self.add_two_reviews(card)
        self.approve(card)
        spec = self.store.export_pack_spec(
            pack_id="synthetic-pdf-demo",
            version=1,
            release=1,
            issued_at="2026-12-12T00:00:00Z",
            expires_at="2027-12-12T00:00:00Z",
            cards=[{"card_id": card["card_id"], "version": card["version"]}],
        )

        pack_path = self.root / "synthetic-pdf-pack.sqlite"
        result = build_pack(
            spec,
            pack_path,
            allow_synthetic_demo=True,
            source_store=self.source_store,
            extraction_store=self.extraction_db,
        )
        self.assertEqual(result["m2_text_locator_count"], 1)

        rewrite_export_locator(spec, "page:99")
        invalid_pack_path = self.root / "synthetic-pdf-invalid-pack.sqlite"
        with self.assertRaisesRegex(PackBuildError, "Locator .* nie istnieje w ekstrakcji M2"):
            build_pack(
                spec,
                invalid_pack_path,
                allow_synthetic_demo=True,
                source_store=self.source_store,
                extraction_store=self.extraction_db,
            )
        self.assertFalse(invalid_pack_path.exists())

    def test_publication_gate_reblocks_if_m2_extraction_is_purged(self) -> None:
        claim = self.add_accepted_claim()
        card = self.add_card(claim)
        self.pass_quality_gate(card)
        self.add_two_reviews(card)
        self.approve(card)
        self.assertEqual(self.store.evaluate_release(card["card_id"], 1).status, "approved")

        self.extraction_store.purge_extraction(
            "synthetic-only",
            1,
            actor="synthetic-operator",
            reason="synthetic test of M2 locator invalidation",
        )
        gate = self.store.evaluate_release(card["card_id"], 1)
        self.assertEqual(gate.status, "blocked")
        self.assertTrue(any("ekstrakcji M2" in reason for reason in gate.reasons))

    def test_release_gate_requires_quality_reviews_then_owner_approval(self) -> None:
        claim = self.add_accepted_claim()
        card = self.add_card(claim)
        self.assertEqual(self.store.evaluate_release(card["card_id"], 1).status, "needs_quality")

        self.pass_quality_gate(card)
        self.assertEqual(self.store.evaluate_release(card["card_id"], 1).status, "needs_reviews")

        self.add_two_reviews(card)
        gate = self.store.evaluate_release(card["card_id"], 1)
        self.assertEqual(gate.status, "awaiting_owner_approval")

        self.approve(card)
        self.assertEqual(self.store.evaluate_release(card["card_id"], 1).status, "approved")

    def test_stale_quality_hash_and_review_hash_do_not_open_publication_gate(self) -> None:
        claim = self.add_accepted_claim()
        card = self.add_card(claim)
        stale_hash = "0" * 64
        self.store.record_quality_gate(
            card["card_id"],
            card["version"],
            decision="pass",
            checks=QUALITY_CHECKS,
            checker_id="synthetic-static-checks",
            checked_sha256=stale_hash,
        )
        self.assertEqual(self.store.evaluate_release(card["card_id"], 1).status, "needs_quality")

        self.pass_quality_gate(card)
        for role in ("wiernosc", "bezpieczenstwo"):
            self.store.record_review(
                card["card_id"],
                card["version"],
                role=role,
                reviewer_id=f"synthetic-{role}",
                decision="akceptacja",
                reviewed_sha256=stale_hash,
                notes="Stale-hash test fixture.",
            )
        self.assertEqual(self.store.evaluate_release(card["card_id"], 1).status, "needs_reviews")
        with self.assertRaisesRegex(KnowledgeStoreError, "aktualnej akceptacji"):
            self.approve(card)

    def test_unresolved_conflict_blocks_and_resolution_requires_fresh_checks(self) -> None:
        claim_one = self.add_accepted_claim("CLAIM-SYNTH-01")
        claim_two = self.add_accepted_claim("CLAIM-SYNTH-02")
        card = self.add_card(claim_one)
        self.pass_quality_gate(card)
        self.add_two_reviews(card)
        self.approve(card)
        self.assertEqual(self.store.evaluate_release(card["card_id"], 1).status, "approved")

        self.store.create_contradiction(
            "CONFLICT-SYNTH-01",
            claims=[
                {"claim_id": claim_one["claim_id"], "version": claim_one["version"]},
                {"claim_id": claim_two["claim_id"], "version": claim_two["version"]},
            ],
            summary="Synthetic conflict used only to verify the quarantine gate.",
            actor="synthetic-reviewer",
        )
        self.assertEqual(self.store.evaluate_release(card["card_id"], 1).status, "blocked")

        self.store.resolve_contradiction(
            "CONFLICT-SYNTH-01",
            resolution_note="Synthetic test resolution; no substantive evidence.",
            resolved_by="synthetic-owner",
        )
        self.assertEqual(self.store.evaluate_release(card["card_id"], 1).status, "needs_quality")
        self.pass_quality_gate(card)
        self.assertEqual(self.store.evaluate_release(card["card_id"], 1).status, "needs_reviews")
        self.add_two_reviews(card)
        self.assertEqual(self.store.evaluate_release(card["card_id"], 1).status, "awaiting_owner_approval")
        self.approve(card)
        self.assertEqual(self.store.evaluate_release(card["card_id"], 1).status, "approved")

    def test_new_claim_version_blocks_cards_that_reference_the_old_version(self) -> None:
        accepted = self.add_accepted_claim()
        card = self.add_card(accepted)
        self.pass_quality_gate(card)
        self.add_two_reviews(card)
        self.approve(card)
        self.assertEqual(self.store.evaluate_release(card["card_id"], 1).status, "approved")

        self.store.create_claim_version(
            accepted["claim_id"],
            statement="Revised synthetic statement, still not factual knowledge.",
            scope=accepted["scope"],
            evidence=[
                {
                    "source_id": "synthetic-only",
                    "source_version": 1,
                    "locator": "line:1-1",
                }
            ],
            actor="synthetic-author",
        )
        gate = self.store.evaluate_release(card["card_id"], 1)
        self.assertEqual(gate.status, "blocked")
        self.assertTrue(any("nowszą wersję" in reason for reason in gate.reasons))

    def test_export_build_and_offline_search_keep_internal_m3_data_private(self) -> None:
        claim = self.add_accepted_claim()
        card = self.add_card(claim)
        self.pass_quality_gate(card)
        self.add_two_reviews(card)
        self.approve(card)

        spec = self.store.export_pack_spec(
            pack_id="synthetic-knowledge-demo",
            version=1,
            release=1,
            issued_at="2026-12-12T00:00:00Z",
            expires_at="2027-12-12T00:00:00Z",
            cards=[{"card_id": card["card_id"], "version": card["version"]}],
        )
        self.assertTrue(spec["demo_only"])
        self.assertEqual(spec["claims"][0]["status"], "accepted")

        pack_path = self.root / "m4-pack.sqlite"
        with self.assertRaisesRegex(PackBuildError, "--extraction-store"):
            build_pack(
                spec,
                pack_path,
                allow_synthetic_demo=True,
                source_store=self.source_store,
            )
        build_result = build_pack(
            spec,
            pack_path,
            allow_synthetic_demo=True,
            source_store=self.source_store,
            extraction_store=self.extraction_db,
        )
        self.assertEqual(build_result["m2_text_locator_count"], 1)
        result = search_pack(pack_path, "jak działa próbny przepływ")
        self.assertEqual(result["status"], "suggestions")
        self.assertEqual(result["items"][0]["card_id"], card["card_id"])
        self.assertNotIn("answer", result)
        self.assertNotIn("citations", result)

        raw_pack = pack_path.read_bytes()
        self.assertNotIn(b"CLAIM-SYNTH-01", raw_pack)
        self.assertNotIn(b"synthetic-only", raw_pack)
        self.assertNotIn(b"synthetic-owner", raw_pack)

    def test_m4_build_rechecks_exact_m2_locator_after_private_spec_edit(self) -> None:
        spec = self.ready_export_spec()
        rewrite_export_locator(spec, "line:99-99")
        pack_path = self.root / "invalid-locator-pack.sqlite"
        with self.assertRaisesRegex(PackBuildError, "Locator .* nie istnieje w ekstrakcji M2"):
            build_pack(
                spec,
                pack_path,
                allow_synthetic_demo=True,
                source_store=self.source_store,
                extraction_store=self.extraction_db,
            )
        self.assertFalse(pack_path.exists())

    def test_m4_build_reblocks_if_m2_is_purged_after_export(self) -> None:
        spec = self.ready_export_spec()
        self.extraction_store.purge_extraction(
            "synthetic-only",
            1,
            actor="synthetic-test",
            reason="Verify final M4 build cannot use a stale exported spec.",
        )
        pack_path = self.root / "purged-m2-pack.sqlite"
        with self.assertRaisesRegex(PackBuildError, "evidence w M2"):
            build_pack(
                spec,
                pack_path,
                allow_synthetic_demo=True,
                source_store=self.source_store,
                extraction_store=self.extraction_db,
            )
        self.assertFalse(pack_path.exists())

    def test_event_log_records_workflow_without_original_paths(self) -> None:
        claim = self.add_accepted_claim()
        self.assertGreaterEqual(len(self.store.list_events()), 2)
        event_text = str(self.store.list_events())
        self.assertNotIn(str(ROOT / "examples" / "synthetic_source.txt"), event_text)
        self.assertEqual(claim["evidence"][0]["source_id"], "synthetic-only")

    def test_sqlite_triggers_keep_workflow_rows_and_audit_events_append_only(self) -> None:
        claim = self.add_accepted_claim()
        card = self.add_card(claim)
        self.pass_quality_gate(card)
        self.add_two_reviews(card)
        connection = self.store._connect()
        try:
            with self.assertRaisesRegex(sqlite3.IntegrityError, "claim_versions_are_immutable"):
                connection.execute(
                    "UPDATE claim_versions SET scope = 'tampered' WHERE claim_id = ? AND version = ?",
                    (claim["claim_id"], claim["version"]),
                )
            with self.assertRaisesRegex(sqlite3.IntegrityError, "claim_evidence_is_immutable"):
                connection.execute(
                    "DELETE FROM claim_evidence WHERE claim_id = ? AND claim_version = ?",
                    (claim["claim_id"], claim["version"]),
                )
            with self.assertRaisesRegex(sqlite3.IntegrityError, "card_versions_are_immutable"):
                connection.execute(
                    "UPDATE card_versions SET content_json = '{}' WHERE card_id = ? AND version = ?",
                    (card["card_id"], card["version"]),
                )
            with self.assertRaisesRegex(sqlite3.IntegrityError, "card_claims_are_immutable"):
                connection.execute(
                    "DELETE FROM card_claims WHERE card_id = ? AND card_version = ?",
                    (card["card_id"], card["version"]),
                )
            with self.assertRaisesRegex(sqlite3.IntegrityError, "quality_gates_are_append_only"):
                connection.execute("UPDATE quality_gates SET decision = 'fail'")
            with self.assertRaisesRegex(sqlite3.IntegrityError, "reviews_are_append_only"):
                connection.execute("DELETE FROM reviews")
            with self.assertRaisesRegex(sqlite3.IntegrityError, "events_are_append_only"):
                connection.execute("DELETE FROM events")
        finally:
            connection.close()

    def test_m3_cli_can_create_and_list_a_synthetic_claim(self) -> None:
        input_path = self.root / "claim-input.json"
        input_path.write_text(
            json.dumps(
                {
                    "claim_id": "CLAIM-CLI-01",
                    "statement": "Synthetic CLI integration fixture only.",
                    "scope": "test only",
                    "evidence": [
                        {
                            "source_id": "synthetic-only",
                            "source_version": 1,
                            "locator": "line:1-1",
                        }
                    ],
                    "actor": "synthetic-cli-test",
                }
            ),
            encoding="utf-8",
        )
        output = StringIO()
        with redirect_stdout(output):
            status = main(
                [
                    "knowledge",
                    "claim-create",
                    "--db",
                    str(self.knowledge_db),
                    "--source-store",
                    str(self.source_store),
                    "--extraction-store",
                    str(self.extraction_db),
                    "--allow-synthetic",
                    "--input",
                    str(input_path),
                ]
            )
        self.assertEqual(status, 0)
        created = json.loads(output.getvalue())
        self.assertEqual(created["claim_id"], "CLAIM-CLI-01")
        self.assertEqual(created["version"], 1)
        self.assertNotIn(str(ROOT), output.getvalue())

        listed = StringIO()
        with redirect_stdout(listed):
            status = main(
                [
                    "knowledge",
                    "claim-list",
                    "--db",
                    str(self.knowledge_db),
                    "--source-store",
                    str(self.source_store),
                    "--allow-synthetic",
                    "--claim-id",
                    "CLAIM-CLI-01",
                ]
            )
        self.assertEqual(status, 0)
        self.assertEqual(json.loads(listed.getvalue())[0]["version"], 1)

    def test_m3_export_cli_writes_private_spec_and_builds_offline_pack(self) -> None:
        claim = self.add_accepted_claim()
        card = self.add_card(claim)
        self.pass_quality_gate(card)
        self.add_two_reviews(card)
        self.approve(card)

        export_input = self.root / "export-input.json"
        export_input.write_text(
            json.dumps(
                {
                    "pack_id": "synthetic-knowledge-demo",
                    "version": 1,
                    "release": 1,
                    "issued_at": "2026-12-12T00:00:00Z",
                    "expires_at": "2027-12-12T00:00:00Z",
                    "cards": [{"card_id": card["card_id"], "version": card["version"]}],
                }
            ),
            encoding="utf-8",
        )
        spec_path = self.knowledge_db.parent / "release-spec.json"
        export_output = StringIO()
        with redirect_stdout(export_output):
            status = main(
                [
                    "knowledge",
                    "export-spec",
                    "--db",
                    str(self.knowledge_db),
                    "--source-store",
                    str(self.source_store),
                    "--extraction-store",
                    str(self.extraction_db),
                    "--allow-synthetic",
                    "--input",
                    str(export_input),
                    "--out",
                    str(spec_path),
                ]
            )
        self.assertEqual(status, 0)
        self.assertEqual(json.loads(export_output.getvalue())["status"], "exported")
        exported = json.loads(spec_path.read_text(encoding="utf-8"))
        self.assertTrue(exported["demo_only"])
        if os_name_is_posix():
            import stat

            self.assertEqual(stat.S_IMODE(spec_path.stat().st_mode), 0o600)

        validation_output = StringIO()
        with redirect_stdout(validation_output):
            status = main(
                [
                    "validate",
                    str(spec_path),
                    "--source-store",
                    str(self.source_store),
                    "--extraction-store",
                    str(self.extraction_db),
                    "--allow-synthetic-demo",
                ]
            )
        self.assertEqual(status, 0)
        self.assertEqual(json.loads(validation_output.getvalue())["m2_text_locator_count"], 1)

        pack_path = self.root / "cli-demo-pack.sqlite"
        build_output = StringIO()
        with redirect_stdout(build_output):
            status = main(
                [
                    "build",
                    str(spec_path),
                    "--out",
                    str(pack_path),
                    "--source-store",
                    str(self.source_store),
                    "--extraction-store",
                    str(self.extraction_db),
                    "--allow-synthetic-demo",
                ]
            )
        self.assertEqual(status, 0)
        search_output = StringIO()
        with redirect_stdout(search_output):
            status = main(["search", str(pack_path), "jak działa próbny przepływ"])
        self.assertEqual(status, 0)
        self.assertEqual(json.loads(search_output.getvalue())["status"], "suggestions")

    def test_m3_rechecks_source_blob_hash_on_new_claims_and_export(self) -> None:
        claim = self.add_accepted_claim()
        card = self.add_card(claim)
        self.pass_quality_gate(card)
        self.add_two_reviews(card)
        self.approve(card)

        source_registry = SourceRegistry(self.source_store)
        blob = source_registry.resolve_original("synthetic-only", 1)
        blob.write_bytes(b"tampered synthetic fixture")
        evidence = [
            {
                "source_id": "synthetic-only",
                "source_version": 1,
                "locator": "line:1-1",
            }
        ]
        with self.assertRaisesRegex(KnowledgeStoreError, "uszkodzony plik"):
            self.store.create_claim_version(
                "CLAIM-SYNTH-02",
                statement="Second synthetic claim.",
                scope="test only",
                evidence=evidence,
                actor="synthetic-author",
            )
        with self.assertRaisesRegex(KnowledgeStoreError, "przy eksporcie"):
            self.store.export_pack_spec(
                pack_id="synthetic-knowledge-demo",
                version=1,
                release=1,
                issued_at="2026-12-12T00:00:00Z",
                expires_at="2027-12-12T00:00:00Z",
                cards=[{"card_id": card["card_id"], "version": card["version"]}],
            )

    def test_m3_rejects_a_symlink_source_store(self) -> None:
        link = self.root / "source-store-alias"
        try:
            link.symlink_to(self.source_store, target_is_directory=True)
        except (OSError, NotImplementedError):
            self.skipTest("Symlinks are not available on this platform.")
        with self.assertRaisesRegex(KnowledgeStoreError, "source-store.*dowiązaniem symbolicznym"):
            KnowledgeStore(self.root / "symlink-test" / "knowledge.sqlite3", link, allow_synthetic=True)

    def test_non_demo_knowledge_store_rejects_synthetic_evidence(self) -> None:
        production_store = KnowledgeStore(
            self.root / "m3-production" / "knowledge.sqlite3",
            self.source_store,
            allow_synthetic=False,
        )
        with self.assertRaisesRegex(KnowledgeStoreError, "synthetic_test"):
            production_store.create_claim_version(
                "CLAIM-SYNTH-01",
                statement="Synthetic only.",
                scope="test",
                evidence=[
                    {
                        "source_id": "synthetic-only",
                        "source_version": 1,
                        "locator": "line:1-1",
                    }
                ],
                actor="test",
            )

    def test_m3_is_separate_from_m1_and_owner_only_on_posix(self) -> None:
        self.assertNotEqual(self.knowledge_db.resolve(), (self.source_store / "registry.sqlite3").resolve())
        if os_name_is_posix():
            import stat

            self.assertEqual(stat.S_IMODE(self.knowledge_db.parent.stat().st_mode), 0o700)
            self.assertEqual(stat.S_IMODE(self.knowledge_db.stat().st_mode), 0o600)


# Small helper avoids making platform-specific imports part of the test suite API.
def os_name_is_posix() -> bool:
    import os

    return os.name == "posix"


if __name__ == "__main__":
    unittest.main()
