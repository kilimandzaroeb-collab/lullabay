from __future__ import annotations

import hashlib
import json
import os
import stat
import tempfile
import unittest
from contextlib import redirect_stdout
from io import StringIO
from pathlib import Path

from pdf_fixtures import make_synthetic_pdf
from pregnancy_content.cli import main
from pregnancy_content.extraction import ExtractionError, ExtractionStore
from pregnancy_content.knowledge_store import KnowledgeStore, KnowledgeStoreError
from pregnancy_content.source_registry import SourceRegistry

SOURCE_TEXT = (
    "Synthetic source fixture line one.\r\n"
    "Second line in the same paragraph.\r\n"
    "\r\n"
    "Third synthetic paragraph.\n"
)


class ExtractionStoreTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temp_dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp_dir.cleanup)
        self.root = Path(self.temp_dir.name)
        self.source_store = self.root / "m1-source-store"
        self.source_path = self.root / "synthetic-fixture.txt"
        self.source_path.write_bytes(SOURCE_TEXT.encode("utf-8"))
        self.registry = SourceRegistry(self.source_store)
        self.registry.register_file(
            self.source_path,
            source_id="synthetic-only",
            version=1,
            rights_status="synthetic_test",
            rights_basis="synthetic-fixture-only",
            allow_synthetic=True,
        )
        self.database_path = self.root / "m2-extraction" / "extraction.sqlite3"
        self.store = ExtractionStore(
            self.database_path,
            self.source_store,
            allow_synthetic=True,
        )

    def test_extracts_utf8_text_to_separate_m2_with_stable_line_locators(self) -> None:
        record = self.store.extract("synthetic-only", 1)
        self.assertEqual(record.source_id, "synthetic-only")
        self.assertEqual(record.source_version, 1)
        self.assertEqual(record.extractor_id, "utf8-plain-text")
        self.assertEqual(record.extractor_version, "1")
        self.assertEqual(record.content_sha256, hashlib.sha256(
            SOURCE_TEXT.replace("\r\n", "\n").replace("\r", "\n").encode("utf-8")
        ).hexdigest())

        extraction = self.store.get_extraction("synthetic-only", 1)
        self.assertEqual(extraction["content"], "Synthetic source fixture line one.\nSecond line in the same paragraph.\n\nThird synthetic paragraph.\n")
        self.assertEqual(
            [(item["locator"], item["text"]) for item in extraction["segments"]],
            [
                ("line:1-2", "Synthetic source fixture line one.\nSecond line in the same paragraph."),
                ("line:4-4", "Third synthetic paragraph."),
            ],
        )
        self.assertEqual(record.segment_count, 2)
        self.assertEqual(record.line_count, 4)
        self.assertEqual(len(self.store.list_extractions()), 1)
        self.assertNotIn(str(self.source_path), self.database_path.read_bytes().decode("utf-8", errors="ignore"))

    def test_extracted_line_locator_can_be_recorded_as_m3_evidence(self) -> None:
        self.store.extract("synthetic-only", 1)
        segment = self.store.get_extraction("synthetic-only", 1)["segments"][0]
        knowledge_store = KnowledgeStore(
            self.root / "m3-knowledge" / "knowledge.sqlite3",
            self.source_store,
            allow_synthetic=True,
            extraction_store=self.database_path,
        )
        claim = knowledge_store.create_claim_version(
            "CLAIM-FROM-M2-SYNTH",
            statement="Synthetic test linkage, not a factual claim.",
            scope="test-only",
            evidence=[
                {
                    "source_id": "synthetic-only",
                    "source_version": 1,
                    "locator": segment["locator"],
                }
            ],
            actor="synthetic-m2-test",
        )
        self.assertEqual(claim["evidence"][0]["locator"], "line:1-2")

    def test_same_extractor_run_is_idempotent(self) -> None:
        first = self.store.extract("synthetic-only", 1)
        second = self.store.extract("synthetic-only", 1)
        self.assertEqual(first, second)
        self.assertEqual(len(self.store.list_extractions()), 1)

    def test_synthetic_source_requires_explicit_flag_and_m2_is_private(self) -> None:
        store_without_synthetic = ExtractionStore(
            self.root / "m2-no-synthetic" / "extraction.sqlite3",
            self.source_store,
        )
        with self.assertRaisesRegex(ExtractionError, "allow_synthetic"):
            store_without_synthetic.extract("synthetic-only", 1)
        if os.name == "posix":
            self.assertEqual(stat.S_IMODE(self.database_path.parent.stat().st_mode), 0o700)
            self.assertEqual(stat.S_IMODE(self.database_path.stat().st_mode), 0o600)

    def test_non_synthetic_status_needs_separate_local_processing_confirmation(self) -> None:
        # The bytes remain synthetic; this status is only used to exercise the permission guard.
        policy_fixture = self.root / "synthetic-policy-test.txt"
        policy_fixture.write_text("Synthetic policy-guard fixture only.", encoding="utf-8")
        self.registry.register_file(
            policy_fixture,
            source_id="synthetic-policy-guard",
            version=1,
            rights_status="owner_confirmed",
            rights_basis="synthetic policy test only; no real source or legal assessment",
            confirm_rights=True,
        )
        without_ack = ExtractionStore(
            self.root / "m2-policy-no-ack" / "extraction.sqlite3",
            self.source_store,
        )
        with self.assertRaisesRegex(ExtractionError, "confirm_local_processing"):
            without_ack.extract("synthetic-policy-guard", 1)

        with_ack = ExtractionStore(
            self.root / "m2-policy-ack" / "extraction.sqlite3",
            self.source_store,
            confirm_local_processing=True,
        )
        self.assertEqual(with_ack.extract("synthetic-policy-guard", 1).source_id, "synthetic-policy-guard")

    def test_m2_cannot_be_created_inside_m1(self) -> None:
        with self.assertRaisesRegex(ExtractionError, "poza katalogiem M1"):
            ExtractionStore(
                self.source_store / "m2.sqlite3",
                self.source_store,
                allow_synthetic=True,
            )

    def test_m2_and_m3_refuse_to_reuse_each_others_database(self) -> None:
        m3_path = self.root / "m3-knowledge" / "knowledge.sqlite3"
        KnowledgeStore(m3_path, self.source_store, allow_synthetic=True)
        with self.assertRaisesRegex(ExtractionError, "bazy innej warstwy"):
            ExtractionStore(m3_path, self.source_store, allow_synthetic=True)
        with self.assertRaisesRegex(KnowledgeStoreError, "bazy innej warstwy"):
            KnowledgeStore(self.database_path, self.source_store, allow_synthetic=True)

    def test_tampered_m1_blob_is_rejected(self) -> None:
        object_path = self.registry.resolve_original("synthetic-only", 1)
        object_path.write_bytes(b"tampered synthetic text")
        with self.assertRaisesRegex(ExtractionError, "uszkodzony plik"):
            self.store.extract("synthetic-only", 1)
        self.assertEqual(self.store.list_extractions(), [])

    def test_invalid_utf8_is_rejected_without_storing_an_extraction(self) -> None:
        invalid_path = self.root / "invalid-utf8.txt"
        invalid_path.write_bytes(b"synthetic\xfftext")
        self.registry.register_file(
            invalid_path,
            source_id="synthetic-invalid-utf8",
            version=1,
            rights_status="synthetic_test",
            rights_basis="synthetic-fixture-only",
            allow_synthetic=True,
        )
        with self.assertRaisesRegex(ExtractionError, "UTF-8"):
            self.store.extract("synthetic-invalid-utf8", 1)
        self.assertEqual(self.store.list_extractions(), [])

    def test_extracts_pdf_text_layer_with_stable_page_locators(self) -> None:
        pdf_path = self.root / "synthetic-text-layer.pdf"
        pdf_path.write_bytes(
            make_synthetic_pdf(
                [
                    "Synthetic PDF page one text.",
                    "",
                    "Synthetic PDF page three text.",
                ]
            )
        )
        self.registry.register_file(
            pdf_path,
            source_id="synthetic-text-pdf",
            version=1,
            rights_status="synthetic_test",
            rights_basis="synthetic-fixture-only",
            allow_synthetic=True,
        )

        record = self.store.extract("synthetic-text-pdf", 1)
        self.assertEqual(record.extractor_id, "pypdf-text-only")
        self.assertTrue(record.extractor_version.startswith("1+pypdf-"))
        self.assertEqual(record.media_type, "application/pdf")
        self.assertEqual(record.segment_count, 3)

        extraction = self.store.get_extraction("synthetic-text-pdf", 1)
        self.assertEqual(
            extraction["content"],
            "Synthetic PDF page one text.\n\nSynthetic PDF page three text.",
        )
        self.assertEqual(
            [(item["locator"], item["text"]) for item in extraction["segments"]],
            [
                ("page:1", "Synthetic PDF page one text."),
                ("page:2", ""),
                ("page:3", "Synthetic PDF page three text."),
            ],
        )
        self.assertEqual(self.store.extract("synthetic-text-pdf", 1), record)

        knowledge_store = KnowledgeStore(
            self.root / "m3-pdf" / "knowledge.sqlite3",
            self.source_store,
            allow_synthetic=True,
            extraction_store=self.database_path,
        )
        claim = knowledge_store.create_claim_version(
            "CLAIM-FROM-PDF-SYNTH",
            statement="Synthetic test linkage, not a factual claim.",
            scope="test-only",
            evidence=[
                {
                    "source_id": "synthetic-text-pdf",
                    "source_version": 1,
                    "locator": "page:3",
                }
            ],
            actor="synthetic-pdf-test",
        )
        self.assertEqual(claim["evidence"][0]["locator"], "page:3")
        with self.assertRaisesRegex(KnowledgeStoreError, "[Ll]ocator"):
            knowledge_store.create_claim_version(
                "CLAIM-EMPTY-PDF-PAGE",
                statement="This page has no extracted text.",
                scope="test-only",
                evidence=[
                    {
                        "source_id": "synthetic-text-pdf",
                        "source_version": 1,
                        "locator": "page:2",
                    }
                ],
                actor="synthetic-pdf-test",
            )

    def test_pdf_without_extractable_text_is_skipped_without_ocr(self) -> None:
        pdf_path = self.root / "synthetic-no-text-layer.pdf"
        pdf_path.write_bytes(make_synthetic_pdf(["", ""]))
        self.registry.register_file(
            pdf_path,
            source_id="synthetic-no-text-pdf",
            version=1,
            rights_status="synthetic_test",
            rights_basis="synthetic-fixture-only",
            allow_synthetic=True,
        )
        with self.assertRaisesRegex(ExtractionError, "OCR nie jest wykonywany"):
            self.store.extract("synthetic-no-text-pdf", 1)
        self.assertEqual(self.store.list_extractions(), [])

    def test_malformed_pdf_is_rejected_without_storing_an_extraction(self) -> None:
        pdf_path = self.root / "synthetic-malformed.pdf"
        pdf_path.write_bytes(b"synthetic PDF placeholder; not a real document")
        self.registry.register_file(
            pdf_path,
            source_id="synthetic-malformed-pdf",
            version=1,
            rights_status="synthetic_test",
            rights_basis="synthetic-fixture-only",
            allow_synthetic=True,
        )
        with self.assertRaisesRegex(ExtractionError, "struktury PDF"):
            self.store.extract("synthetic-malformed-pdf", 1)
        self.assertEqual(self.store.list_extractions(), [])

    def test_unsupported_media_type_is_rejected(self) -> None:
        epub_path = self.root / "synthetic-unsupported.epub"
        epub_path.write_bytes(b"synthetic unsupported fixture")
        self.registry.register_file(
            epub_path,
            source_id="synthetic-unsupported-format",
            version=1,
            rights_status="synthetic_test",
            rights_basis="synthetic-fixture-only",
            allow_synthetic=True,
        )
        with self.assertRaisesRegex(ExtractionError, "lokalny tekstowy PDF"):
            self.store.extract("synthetic-unsupported-format", 1)
        self.assertEqual(self.store.list_extractions(), [])

    def test_purge_removes_text_and_keeps_metadata_only_audit(self) -> None:
        self.store.extract("synthetic-only", 1)
        event = self.store.purge_extraction(
            "synthetic-only",
            1,
            actor="synthetic-operator",
            reason="synthetic retention test",
        )
        self.assertEqual(event["status"], "purged")
        self.assertEqual(self.store.list_extractions(), [])
        with self.assertRaisesRegex(ExtractionError, "Nie znaleziono ekstrakcji"):
            self.store.get_extraction("synthetic-only", 1)
        audit = self.store.list_purge_events()
        self.assertEqual(len(audit), 1)
        self.assertEqual(audit[0]["reason"], "synthetic retention test")
        self.assertNotIn("Synthetic source fixture line one.", str(audit))
        self.assertEqual(
            self.store.purge_extraction(
                "synthetic-only", 1, actor="synthetic-operator", reason="already purged"
            )["status"],
            "no_extraction",
        )

    def test_cli_extract_list_and_show_use_local_m2(self) -> None:
        output = StringIO()
        with redirect_stdout(output):
            status = main(
                [
                    "extract",
                    "text",
                    "--db",
                    str(self.database_path),
                    "--source-store",
                    str(self.source_store),
                    "--source-id",
                    "synthetic-only",
                    "--version",
                    "1",
                    "--allow-synthetic",
                ]
            )
        self.assertEqual(status, 0)
        result = json.loads(output.getvalue())
        self.assertEqual(result["segment_count"], 2)
        self.assertNotIn("content", result)
        self.assertNotIn(str(self.source_path), output.getvalue())

        show_output = StringIO()
        with redirect_stdout(show_output):
            status = main(
                [
                    "extract",
                    "show",
                    "--db",
                    str(self.database_path),
                    "--source-store",
                    str(self.source_store),
                    "--source-id",
                    "synthetic-only",
                    "--version",
                    "1",
                    "--segment-index",
                    "2",
                ]
            )
        self.assertEqual(status, 0)
        shown = json.loads(show_output.getvalue())
        self.assertEqual(shown["segment"]["locator"], "line:4-4")
        self.assertEqual(shown["segment"]["text"], "Third synthetic paragraph.")

        list_output = StringIO()
        with redirect_stdout(list_output):
            status = main(
                [
                    "extract",
                    "list",
                    "--db",
                    str(self.database_path),
                    "--source-store",
                    str(self.source_store),
                ]
            )
        self.assertEqual(status, 0)
        self.assertEqual(len(json.loads(list_output.getvalue())), 1)

        purge_output = StringIO()
        with redirect_stdout(purge_output):
            status = main(
                [
                    "extract",
                    "purge",
                    "--db",
                    str(self.database_path),
                    "--source-store",
                    str(self.source_store),
                    "--source-id",
                    "synthetic-only",
                    "--version",
                    "1",
                    "--actor",
                    "synthetic-operator",
                    "--reason",
                    "synthetic retention test",
                ]
            )
        self.assertEqual(status, 0)
        self.assertEqual(json.loads(purge_output.getvalue())["status"], "purged")

        audit_output = StringIO()
        with redirect_stdout(audit_output):
            status = main(
                [
                    "extract",
                    "purge-events",
                    "--db",
                    str(self.database_path),
                    "--source-store",
                    str(self.source_store),
                ]
            )
        self.assertEqual(status, 0)
        self.assertEqual(len(json.loads(audit_output.getvalue())), 1)


if __name__ == "__main__":

    unittest.main()
