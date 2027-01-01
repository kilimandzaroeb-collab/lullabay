from __future__ import annotations

import importlib.util
import json
import os
import stat
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout
from datetime import datetime, timezone
from io import StringIO
from pathlib import Path

from pregnancy_content.cli import main
from pregnancy_content.distribution import (
    ReleaseError,
    create_release,
    generate_signing_keypair,
    update_revocations,
    verify_release,
)
from pregnancy_content.pack import build_pack

ROOT = Path(__file__).resolve().parents[1]
NOW = datetime(2026, 12, 12, 12, 0, tzinfo=timezone.utc)
HAS_CRYPTOGRAPHY = importlib.util.find_spec("cryptography") is not None


@unittest.skipUnless(HAS_CRYPTOGRAPHY, "M5 testy wymagają dodatku opcjonalnego [signing].")
class DistributionTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temp_dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp_dir.cleanup)
        self.root = Path(self.temp_dir.name)
        self.pack_path = self.root / "demo-pack.sqlite"
        spec = json.loads((ROOT / "examples" / "demo_pack.json").read_text(encoding="utf-8"))
        build_pack(spec, self.pack_path, allow_synthetic_demo=True)
        self.key_dir = self.root / "keys"
        self.keys = generate_signing_keypair(
            self.key_dir / "test-private.pem",
            self.key_dir / "test-public.pem",
        )

    def make_release(self, name: str = "release") -> Path:
        output = self.root / name
        create_release(
            self.pack_path,
            output,
            self.keys["private_key"],
            allow_synthetic_demo=True,
            now=NOW,
        )
        return output

    def test_signed_release_verifies_and_does_not_bundle_private_key(self) -> None:
        release = self.make_release()
        result = verify_release(release, self.keys["public_key"], now=NOW)
        self.assertEqual(result["status"], "verified")
        self.assertEqual(result["pack_count"], 1)
        self.assertEqual(result["revocation_seq"], 0)
        self.assertTrue(result["packs"][0]["demo_only"])
        private_bytes = Path(self.keys["private_key"]).read_bytes()
        for path in release.rglob("*"):
            if path.is_file():
                self.assertNotIn(private_bytes, path.read_bytes())
        self.assertEqual({path.name for path in release.iterdir()}, {"catalog.json", "revocations.json", "packs"})
        if os.name == "posix":
            self.assertEqual(stat.S_IMODE(Path(self.keys["private_key"]).stat().st_mode), 0o600)
            self.assertEqual(stat.S_IMODE(release.stat().st_mode), 0o700)

    def test_demo_pack_needs_an_explicit_flag_and_output_is_not_created(self) -> None:
        output = self.root / "not-allowed"
        with self.assertRaisesRegex(ReleaseError, "allow-synthetic-demo"):
            create_release(self.pack_path, output, self.keys["private_key"], now=NOW)
        self.assertFalse(output.exists())

    def test_pack_tampering_breaks_hash_verification(self) -> None:
        release = self.make_release()
        pack = release / "packs" / "pregnancy-education-demo-pl-1.sqlite"
        with pack.open("ab") as handle:
            handle.write(b"tamper")
        with self.assertRaisesRegex(ReleaseError, "Rozmiar paczki"):
            verify_release(release, self.keys["public_key"], now=NOW)

    def test_catalog_tampering_and_wrong_public_key_are_rejected(self) -> None:
        release = self.make_release()
        catalog_path = release / "catalog.json"
        catalog = json.loads(catalog_path.read_text(encoding="utf-8"))
        catalog["release"] = 12
        catalog_path.write_text(json.dumps(catalog), encoding="utf-8")
        with self.assertRaisesRegex(ReleaseError, "podpis Ed25519"):
            verify_release(release, self.keys["public_key"], now=NOW)

        second_dir = self.root / "other-keys"
        other = generate_signing_keypair(second_dir / "private.pem", second_dir / "public.pem")
        with self.assertRaisesRegex(ReleaseError, "key_id"):
            verify_release(self.make_release("other-release"), other["public_key"], now=NOW)

    def test_expired_release_is_rejected(self) -> None:
        release = self.make_release()
        future = datetime(2028, 1, 1, tzinfo=timezone.utc)
        with self.assertRaisesRegex(ReleaseError, "wygasło"):
            verify_release(release, self.keys["public_key"], now=future)

    def test_revocations_are_signed_monotonic_and_cumulative(self) -> None:
        release = self.make_release()
        first = update_revocations(
            release,
            self.keys["private_key"],
            [{"card_id": "demo-visit-prep", "max_version": 1}],
            now=NOW,
        )
        self.assertEqual(first["revocation_seq"], 1)
        second = update_revocations(
            release,
            self.keys["private_key"],
            [
                {"card_id": "demo-visit-prep", "max_version": 3},
                {"card_id": "another-demo-card", "max_version": 1},
            ],
            now=NOW,
        )
        self.assertEqual(second["revocation_seq"], 2)
        self.assertEqual(second["revoked_card_count"], 2)
        document = json.loads((release / "revocations.json").read_text(encoding="utf-8"))
        self.assertEqual(
            document["items"],
            [
                {"card_id": "another-demo-card", "max_version": 1},
                {"card_id": "demo-visit-prep", "max_version": 3},
            ],
        )
        verified = verify_release(release, self.keys["public_key"], now=NOW)
        self.assertEqual(verified["revocation_seq"], 2)

    def test_unexpected_files_are_rejected(self) -> None:
        release = self.make_release()
        (release / "private.pem").write_text("not a release asset", encoding="utf-8")
        with self.assertRaisesRegex(ReleaseError, "Zawartość katalogu wydania"):
            verify_release(release, self.keys["public_key"], now=NOW)

    def test_symlink_paths_and_broad_private_key_permissions_are_rejected(self) -> None:
        release = self.make_release()
        release_link = self.root / "release-link"
        private_link = self.root / "private-link.pem"
        pack_link = self.root / "pack-link.sqlite"
        try:
            release_link.symlink_to(release, target_is_directory=True)
            private_link.symlink_to(Path(self.keys["private_key"]))
            pack_link.symlink_to(self.pack_path)
        except (OSError, NotImplementedError):
            self.skipTest("Symlinks are not available on this platform.")
        with self.assertRaisesRegex(ReleaseError, "symlink"):
            verify_release(release_link, self.keys["public_key"], now=NOW)
        with self.assertRaisesRegex(ReleaseError, "symlink"):
            create_release(
                self.pack_path,
                self.root / "bad-key-release",
                private_link,
                allow_synthetic_demo=True,
                now=NOW,
            )
        with self.assertRaisesRegex(ReleaseError, "symlink"):
            create_release(
                pack_link,
                self.root / "bad-pack-release",
                self.keys["private_key"],
                allow_synthetic_demo=True,
                now=NOW,
            )
        if os.name == "posix":
            private_path = Path(self.keys["private_key"])
            os.chmod(private_path, 0o644)
            try:
                with self.assertRaisesRegex(ReleaseError, "wyłącznie dla właściciela"):
                    create_release(
                        self.pack_path,
                        self.root / "bad-mode-release",
                        private_path,
                        allow_synthetic_demo=True,
                        now=NOW,
                    )
            finally:
                os.chmod(private_path, 0o600)

    def test_cli_keygen_create_verify_and_revoke(self) -> None:
        private_path = self.root / "cli-keys" / "private.pem"
        public_path = self.root / "cli-keys" / "public.pem"
        output = StringIO()
        with redirect_stdout(output):
            status = main(
                [
                    "release",
                    "keygen",
                    "--private-key",
                    str(private_path),
                    "--public-key",
                    str(public_path),
                ]
            )
        self.assertEqual(status, 0)
        self.assertTrue(private_path.is_file())

        release = self.root / "cli-release"
        with redirect_stdout(StringIO()):
            status = main(
                [
                    "release",
                    "create",
                    str(self.pack_path),
                    "--out",
                    str(release),
                    "--private-key",
                    str(private_path),
                    "--allow-synthetic-demo",
                ]
            )
        self.assertEqual(status, 0)

        verify_output = StringIO()
        with redirect_stdout(verify_output):
            status = main(
                ["release", "verify", str(release), "--public-key", str(public_path)]
            )
        self.assertEqual(status, 0)
        self.assertEqual(json.loads(verify_output.getvalue())["status"], "verified")

        revocation_path = self.root / "revocations-input.json"
        revocation_path.write_text(
            json.dumps({"items": [{"card_id": "demo-visit-prep", "max_version": 1}]}),
            encoding="utf-8",
        )
        with redirect_stdout(StringIO()):
            status = main(
                [
                    "release",
                    "revoke",
                    str(release),
                    "--private-key",
                    str(private_path),
                    "--items",
                    str(revocation_path),
                ]
            )
        self.assertEqual(status, 0)


if __name__ == "__main__":
    unittest.main()
