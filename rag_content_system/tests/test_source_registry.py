from __future__ import annotations

import hashlib
import os
import sqlite3
import stat
import tempfile
import unittest
from contextlib import redirect_stdout
from io import StringIO
from pathlib import Path

from pregnancy_content.cli import main
from pregnancy_content.source_registry import SourceRegistry, SourceRegistryError


class SourceRegistryTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temp_dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp_dir.cleanup)
        self.root = Path(self.temp_dir.name)
        self.store = self.root / "private-store"
        self.source_file = self.root / "synthetic_fixture.txt"
        self.source_bytes = b"SYNTHETIC TEST DATA ONLY; NO REAL SOURCE MATERIAL."
        self.source_file.write_bytes(self.source_bytes)
        self.registry = SourceRegistry(self.store)

    def register(self, *, version: int = 1, rights_status: str = "owner_confirmed"):
        return self.registry.register_file(
            self.source_file,
            source_id="synthetic-fixture",
            version=version,
            rights_status=rights_status,
            rights_basis="test-fixture-only",
            confirm_rights=(rights_status != "synthetic_test"),
            allow_synthetic=(rights_status == "synthetic_test"),
        )

    def test_real_source_registration_requires_explicit_rights_ack(self) -> None:
        with self.assertRaisesRegex(SourceRegistryError, "confirm_rights"):
            self.registry.register_file(
                self.source_file,
                source_id="synthetic-fixture",
                version=1,
                rights_status="owner_confirmed",
                rights_basis="operator must check this first",
            )
        self.assertEqual(self.registry.list_sources(), [])

    def test_registration_copies_hash_named_blob_and_does_not_store_filename(self) -> None:
        record = self.register()
        expected_hash = hashlib.sha256(self.source_bytes).hexdigest()
        self.assertEqual(record.sha256, expected_hash)
        self.assertEqual(record.byte_size, len(self.source_bytes))
        self.assertEqual(self.registry.resolve_original(record.source_id, record.version).read_bytes(), self.source_bytes)
        self.assertEqual(len(self.registry.list_sources()), 1)
        self.assertFalse(hasattr(record, "original_filename"))
        self.assertNotIn(b"synthetic_fixture.txt", self.registry.db_path.read_bytes())

        if os.name == "posix":
            self.assertEqual(stat.S_IMODE(self.store.stat().st_mode), 0o700)
            stored_path = self.registry.resolve_original(record.source_id, record.version)
            self.assertEqual(stat.S_IMODE(stored_path.stat().st_mode), 0o600)
            self.assertEqual(stat.S_IMODE(self.registry.db_path.stat().st_mode), 0o600)

    def test_registration_is_idempotent_for_same_version_and_metadata(self) -> None:
        first = self.register()
        second = self.register()
        self.assertEqual(first, second)
        self.assertEqual(len(self.registry.list_sources()), 1)

    def test_registered_source_versions_are_immutable_in_sqlite(self) -> None:
        self.register()
        connection = sqlite3.connect(self.registry.db_path)
        try:
            with self.assertRaisesRegex(sqlite3.IntegrityError, "sources_are_versioned"):
                connection.execute("UPDATE sources SET rights_basis = 'tampered' WHERE source_id = ?", ("synthetic-fixture",))
            with self.assertRaisesRegex(sqlite3.IntegrityError, "sources_are_versioned"):
                connection.execute("DELETE FROM sources WHERE source_id = ?", ("synthetic-fixture",))
        finally:
            connection.close()

    def test_same_version_cannot_be_replaced_with_different_bytes(self) -> None:
        self.register(version=1)
        self.source_file.write_bytes(b"different synthetic bytes")
        with self.assertRaisesRegex(SourceRegistryError, "inną treścią"):
            self.register(version=1)
        self.assertEqual(len(self.registry.list_sources()), 1)
        self.assertEqual(self.registry.get_source("synthetic-fixture", 1).sha256, hashlib.sha256(self.source_bytes).hexdigest())

    def test_newer_version_is_allowed_but_older_version_is_rejected(self) -> None:
        self.register(version=2)
        self.source_file.write_bytes(b"synthetic version three")
        self.register(version=3)
        with self.assertRaisesRegex(SourceRegistryError, "większy od ostatniej"):
            self.register(version=1)
        self.assertEqual([item.version for item in self.registry.list_sources()], [2, 3])

    def test_synthetic_status_requires_explicit_demo_flag(self) -> None:
        with self.assertRaisesRegex(SourceRegistryError, "allow_synthetic"):
            self.registry.register_file(
                self.source_file,
                source_id="synthetic-fixture",
                version=1,
                rights_status="synthetic_test",
                rights_basis="test-fixture-only",
            )
        record = self.register(rights_status="synthetic_test")
        self.assertEqual(record.rights_status, "synthetic_test")

    def test_changed_stored_blob_fails_hash_verification(self) -> None:
        record = self.register()
        object_path = self.registry.resolve_original(record.source_id, record.version)
        object_path.write_bytes(b"tampered")
        with self.assertRaisesRegex(SourceRegistryError, "uszkodzony plik"):
            self.registry.resolve_original(record.source_id, record.version)

    def test_existing_store_with_broad_permissions_is_rejected_not_rewritten(self) -> None:
        if os.name != "posix":
            self.skipTest("POSIX permission bits are not available on this platform.")
        broad_store = self.root / "shared-store"
        broad_store.mkdir(mode=0o755)
        broad_store.chmod(0o755)
        with self.assertRaisesRegex(SourceRegistryError, "zbyt szerokie uprawnienia"):
            SourceRegistry(broad_store)
        self.assertEqual(stat.S_IMODE(broad_store.stat().st_mode), 0o755)

    def test_symlink_source_is_rejected(self) -> None:
        link = self.root / "source-link.txt"
        try:
            link.symlink_to(self.source_file)
        except (OSError, NotImplementedError):
            self.skipTest("Symlinks are not available on this platform.")
        with self.assertRaisesRegex(SourceRegistryError, "dowiązaniem symbolicznym"):
            self.registry.register_file(
                link,
                source_id="synthetic-fixture",
                version=1,
                rights_status="owner_confirmed",
                rights_basis="test-only",
                confirm_rights=True,
            )

    def test_cli_registers_only_synthetic_fixture_when_explicitly_allowed(self) -> None:
        output = StringIO()
        with redirect_stdout(output):
            result = main(
                [
                    "source-register",
                    str(self.source_file),
                    "--store",
                    str(self.root / "cli-private-store"),
                    "--source-id",
                    "synthetic-fixture",
                    "--version",
                    "1",
                    "--rights-status",
                    "synthetic_test",
                    "--rights-basis",
                    "fixture-only",
                    "--allow-synthetic",
                ]
            )
        self.assertEqual(result, 0)
        self.assertIn('"rights_status": "synthetic_test"', output.getvalue())
        self.assertNotIn(str(self.source_file), output.getvalue())


if __name__ == "__main__":
    unittest.main()
