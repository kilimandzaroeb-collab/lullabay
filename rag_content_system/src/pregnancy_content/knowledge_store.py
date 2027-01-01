from __future__ import annotations

import hashlib
import json
import os
import re
import sqlite3
import stat
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

from .extraction import ExtractionError, ExtractionStore, SUPPORTED_MEDIA_TYPES
from .source_registry import SourceRegistry, SourceRegistryError
from .validation import REVIEW_ROLES, claim_sha256, content_sha256, validate_pack_spec

CLAIM_ID_RE = re.compile(r"[A-Z][A-Z0-9._-]{0,95}")
CARD_ID_RE = re.compile(r"[a-z0-9][a-z0-9._-]{0,95}")
CLAIM_STATUSES = {"candidate", "accepted", "quarantined", "rejected"}
CLAIM_TRANSITIONS = {
    "candidate": {"accepted", "quarantined", "rejected"},
    "accepted": {"quarantined", "rejected"},
    "quarantined": {"candidate", "rejected"},
    "rejected": set(),
}
REVIEW_DECISIONS = {"akceptacja", "poprawki", "odrzucenie"}
QUALITY_CHECKS = {"schema", "scope", "source_fidelity", "no_source_leak", "similarity"}
CARD_FIELDS = (
    "topic",
    "title",
    "body",
    "risk_class",
    "week_from",
    "week_to",
    "questions",
    "keywords",
)


class KnowledgeStoreError(ValueError):
    """Raised for a local knowledge-ledger policy or data-integrity failure."""


@dataclass(frozen=True)
class GateResult:
    status: str
    card_id: str
    version: int
    content_sha256: str
    reasons: tuple[str, ...]

    def as_dict(self) -> dict[str, Any]:
        return {
            "status": self.status,
            "card_id": self.card_id,
            "version": self.version,
            "content_sha256": self.content_sha256,
            "reasons": list(self.reasons),
        }


class KnowledgeStore:
    """Private M3 SQLite ledger, separate from M1 originals and M4 app packs.

    It stores claim/card versions, evidence links, conflicts, quality checks,
    reviews, owner approvals, and an append-only event history. It never parses
    documents, calls a model, or accesses the network.
    """

    def __init__(
        self,
        database_path: str | Path,
        source_store: str | Path,
        *,
        allow_synthetic: bool = False,
        extraction_store: str | Path | None = None,
    ) -> None:
        if type(allow_synthetic) is not bool:
            raise KnowledgeStoreError("allow_synthetic musi być wartością bool.")
        requested_db = Path(database_path).expanduser()
        if requested_db.is_symlink():
            raise KnowledgeStoreError("Plik bazy wiedzy nie może być dowiązaniem symbolicznym.")
        self.database_path = requested_db.resolve()
        requested_source_store = Path(source_store).expanduser()
        if requested_source_store.is_symlink():
            raise KnowledgeStoreError("Katalog source-store nie może być dowiązaniem symbolicznym.")
        self.source_store_path = requested_source_store.resolve()
        registry_file = self.source_store_path / "registry.sqlite3"
        if not self.source_store_path.is_dir() or not registry_file.is_file() or registry_file.is_symlink():
            raise KnowledgeStoreError("Wymagany jest wcześniej utworzony lokalny source-store.")
        try:
            self.source_registry = SourceRegistry(self.source_store_path)
        except (SourceRegistryError, sqlite3.Error, OSError) as error:
            raise KnowledgeStoreError(f"Nie można otworzyć lokalnego source-store: {error}") from error
        if self.database_path == self.source_registry.db_path or self.database_path.is_relative_to(self.source_registry.root):
            raise KnowledgeStoreError("Baza M3 musi być poza katalogiem M1/source-store.")
        self.allow_synthetic = allow_synthetic
        self.extraction_store: ExtractionStore | None = None
        if extraction_store is not None:
            requested_extraction_db = Path(extraction_store).expanduser()
            if requested_extraction_db.is_symlink() or not requested_extraction_db.is_file():
                raise KnowledgeStoreError("Wskazana baza M2 musi być istniejącym, zwykłym plikiem SQLite.")
            try:
                self.extraction_store = ExtractionStore(
                    requested_extraction_db,
                    self.source_store_path,
                    allow_synthetic=allow_synthetic,
                )
            except (ExtractionError, SourceRegistryError, sqlite3.Error, OSError) as error:
                raise KnowledgeStoreError(f"Nie można otworzyć lokalnego extraction-store M2: {error}") from error
        _prepare_private_parent(self.database_path.parent)
        if self.database_path.is_symlink():
            raise KnowledgeStoreError("Plik bazy wiedzy nie może być dowiązaniem symbolicznym.")
        _reject_other_store_database(self.database_path)
        self._initialize_database()

    def create_claim_version(
        self,
        claim_id: str,
        *,
        statement: str,
        scope: str,
        evidence: list[dict[str, Any]],
        actor: str,
    ) -> dict[str, Any]:
        """Create a new immutable candidate claim version linked to M1 evidence."""
        _validate_claim_id(claim_id)
        statement = _required_text(statement, "statement", max_length=20_000)
        scope = _required_text(scope, "scope", max_length=2_000)
        actor = _required_text(actor, "actor", max_length=200)
        resolved_evidence = self._resolve_evidence(evidence)

        connection = self._connect()
        try:
            connection.execute("BEGIN IMMEDIATE")
            latest = connection.execute(
                "SELECT MAX(version) FROM claim_versions WHERE claim_id = ?", (claim_id,)
            ).fetchone()[0]
            version = 1 if latest is None else latest + 1
            record = _insert_claim_version(
                connection,
                claim_id=claim_id,
                version=version,
                statement=statement,
                scope=scope,
                status="candidate",
                evidence=resolved_evidence,
                actor=actor,
                created_at=_utc_now(),
            )
            _append_event(
                connection,
                event_type="claim.created",
                entity_type="claim",
                entity_id=f"{claim_id}@{version}",
                actor=actor,
                payload={"status": "candidate", "claim_sha256": record["sha256"]},
            )
            connection.commit()
        except Exception:
            connection.rollback()
            raise
        finally:
            connection.close()
        return self.get_claim_version(claim_id, version)

    def transition_claim(
        self,
        claim_id: str,
        *,
        expected_version: int,
        new_status: str,
        actor: str,
        reason: str,
    ) -> dict[str, Any]:
        """Append a claim status version; the prior version remains immutable."""
        _validate_claim_id(claim_id)
        if type(expected_version) is not int or expected_version < 1:
            raise KnowledgeStoreError("expected_version musi być dodatnią liczbą całkowitą.")
        if not isinstance(new_status, str) or new_status not in CLAIM_STATUSES:
            raise KnowledgeStoreError("Nieobsługiwany status claim.")
        actor = _required_text(actor, "actor", max_length=200)
        reason = _required_text(reason, "reason", max_length=4_000)

        connection = self._connect()
        try:
            connection.execute("BEGIN IMMEDIATE")
            current = connection.execute(
                "SELECT * FROM claim_versions WHERE claim_id = ? ORDER BY version DESC LIMIT 1",
                (claim_id,),
            ).fetchone()
            if current is None:
                raise KnowledgeStoreError(f"Nie znaleziono claim {claim_id!r}.")
            if current["version"] != expected_version:
                raise KnowledgeStoreError("Claim ma nowszą wersję; odśwież dane przed zmianą statusu.")
            if new_status not in CLAIM_TRANSITIONS[current["status"]]:
                raise KnowledgeStoreError(
                    f"Niedozwolone przejście statusu {current['status']!r} -> {new_status!r}."
                )
            evidence = _load_claim_evidence(connection, claim_id, expected_version)
            next_version = expected_version + 1
            record = _insert_claim_version(
                connection,
                claim_id=claim_id,
                version=next_version,
                statement=current["statement"],
                scope=current["scope"],
                status=new_status,
                evidence=evidence,
                actor=actor,
                created_at=_utc_now(),
            )
            _append_event(
                connection,
                event_type="claim.status_changed",
                entity_type="claim",
                entity_id=f"{claim_id}@{next_version}",
                actor=actor,
                payload={
                    "previous_version": expected_version,
                    "previous_status": current["status"],
                    "new_status": new_status,
                    "reason": reason,
                    "claim_sha256": record["sha256"],
                },
            )
            connection.commit()
        except Exception:
            connection.rollback()
            raise
        finally:
            connection.close()
        return self.get_claim_version(claim_id, next_version)

    def create_contradiction(
        self,
        contradiction_id: str,
        *,
        claims: list[dict[str, Any]],
        summary: str,
        actor: str,
    ) -> dict[str, Any]:
        """Open a contradiction between exact immutable claim versions."""
        _validate_claim_id(contradiction_id, field="contradiction_id")
        summary = _required_text(summary, "summary", max_length=4_000)
        actor = _required_text(actor, "actor", max_length=200)
        claim_refs = _normalize_claim_refs(claims, minimum=2)
        if len({ref["claim_id"] for ref in claim_refs}) < 2:
            raise KnowledgeStoreError("Sprzeczność musi dotyczyć co najmniej dwóch różnych claim_id.")

        connection = self._connect()
        try:
            connection.execute("BEGIN IMMEDIATE")
            if connection.execute(
                "SELECT 1 FROM contradictions WHERE contradiction_id = ?", (contradiction_id,)
            ).fetchone():
                raise KnowledgeStoreError(f"Sprzeczność {contradiction_id!r} już istnieje.")
            for ref in claim_refs:
                if connection.execute(
                    "SELECT 1 FROM claim_versions WHERE claim_id = ? AND version = ?",
                    (ref["claim_id"], ref["version"]),
                ).fetchone() is None:
                    raise KnowledgeStoreError(
                        f"Nie znaleziono claim {ref['claim_id']}@{ref['version']}."
                    )
            created_at = _utc_now()
            connection.execute(
                """INSERT INTO contradictions(
                    contradiction_id, status, summary, created_by, created_at, updated_at
                ) VALUES (?, 'open', ?, ?, ?, ?)""",
                (contradiction_id, summary, actor, created_at, created_at),
            )
            connection.executemany(
                """INSERT INTO contradiction_claims(contradiction_id, claim_id, claim_version)
                   VALUES (?, ?, ?)""",
                [(contradiction_id, ref["claim_id"], ref["version"]) for ref in claim_refs],
            )
            _append_event(
                connection,
                event_type="contradiction.opened",
                entity_type="contradiction",
                entity_id=contradiction_id,
                actor=actor,
                payload={"claims": claim_refs, "summary": summary},
            )
            connection.commit()
        except Exception:
            connection.rollback()
            raise
        finally:
            connection.close()
        return self.get_contradiction(contradiction_id)

    def resolve_contradiction(
        self,
        contradiction_id: str,
        *,
        resolution_note: str,
        resolved_by: str,
    ) -> dict[str, Any]:
        """Resolve an open conflict and retain the resolution in the event log."""
        _validate_claim_id(contradiction_id, field="contradiction_id")
        resolution_note = _required_text(resolution_note, "resolution_note", max_length=8_000)
        resolved_by = _required_text(resolved_by, "resolved_by", max_length=200)
        connection = self._connect()
        try:
            connection.execute("BEGIN IMMEDIATE")
            row = connection.execute(
                "SELECT * FROM contradictions WHERE contradiction_id = ?", (contradiction_id,)
            ).fetchone()
            if row is None:
                raise KnowledgeStoreError(f"Nie znaleziono sprzeczności {contradiction_id!r}.")
            if row["status"] != "open":
                raise KnowledgeStoreError("Rozstrzygnąć można wyłącznie sprzeczność w statusie open.")
            resolved_at = _utc_now()
            connection.execute(
                """UPDATE contradictions SET status = 'resolved', resolution_note = ?,
                          resolved_by = ?, resolved_at = ?, updated_at = ?
                   WHERE contradiction_id = ?""",
                (resolution_note, resolved_by, resolved_at, resolved_at, contradiction_id),
            )
            _append_event(
                connection,
                event_type="contradiction.resolved",
                entity_type="contradiction",
                entity_id=contradiction_id,
                actor=resolved_by,
                payload={"resolution_note": resolution_note, "resolved_at": resolved_at},
            )
            connection.commit()
        except Exception:
            connection.rollback()
            raise
        finally:
            connection.close()
        return self.get_contradiction(contradiction_id)

    def create_card_version(
        self,
        card_id: str,
        *,
        content: dict[str, Any],
        claims: list[dict[str, Any]],
        actor: str,
    ) -> dict[str, Any]:
        """Create an immutable card draft linked to exact claim versions."""
        _validate_card_id(card_id)
        normalized_content = _normalize_card_content(content)
        actor = _required_text(actor, "actor", max_length=200)
        claim_refs = _normalize_claim_refs(claims, minimum=1)

        connection = self._connect()
        try:
            connection.execute("BEGIN IMMEDIATE")
            claim_rows: list[sqlite3.Row] = []
            for ref in claim_refs:
                row = connection.execute(
                    "SELECT * FROM claim_versions WHERE claim_id = ? AND version = ?",
                    (ref["claim_id"], ref["version"]),
                ).fetchone()
                if row is None:
                    raise KnowledgeStoreError(
                        f"Nie znaleziono claim {ref['claim_id']}@{ref['version']}."
                    )
                claim_rows.append(row)
            latest = connection.execute(
                "SELECT MAX(version) FROM card_versions WHERE card_id = ?", (card_id,)
            ).fetchone()[0]
            version = 1 if latest is None else latest + 1
            evidence = _build_card_evidence(connection, claim_rows)
            hash_payload = {"card_id": card_id, "version": version, **normalized_content, "evidence": evidence}
            digest = content_sha256(hash_payload)
            created_at = _utc_now()
            connection.execute(
                """INSERT INTO card_versions(
                    card_id, version, content_json, content_sha256, created_by, created_at
                ) VALUES (?, ?, ?, ?, ?, ?)""",
                (card_id, version, _canonical_json(normalized_content), digest, actor, created_at),
            )
            connection.executemany(
                """INSERT INTO card_claims(card_id, card_version, claim_id, claim_version, claim_sha256)
                   VALUES (?, ?, ?, ?, ?)""",
                [
                    (card_id, version, row["claim_id"], row["version"], row["sha256"])
                    for row in claim_rows
                ],
            )
            _append_event(
                connection,
                event_type="card.version_created",
                entity_type="card",
                entity_id=f"{card_id}@{version}",
                actor=actor,
                payload={
                    "content_sha256": digest,
                    "claims": [
                        {"claim_id": row["claim_id"], "version": row["version"], "sha256": row["sha256"]}
                        for row in claim_rows
                    ],
                },
            )
            connection.commit()
        except Exception:
            connection.rollback()
            raise
        finally:
            connection.close()
        return self.get_card_version(card_id, version)

    def record_quality_gate(
        self,
        card_id: str,
        version: int,
        *,
        decision: str,
        checks: dict[str, bool],
        checker_id: str,
        checked_sha256: str,
    ) -> dict[str, Any]:
        """Append a quality-gate result. Checks are recorded, not independently inferred here."""
        _validate_card_id(card_id)
        _validate_version(version, "version")
        if not isinstance(decision, str) or decision not in {"pass", "fail"}:
            raise KnowledgeStoreError("decision musi być pass albo fail.")
        if not isinstance(checks, dict) or not QUALITY_CHECKS.issubset(checks):
            raise KnowledgeStoreError("checks musi zawierać wszystkie wymagane kontrole.")
        if any(type(checks[key]) is not bool for key in QUALITY_CHECKS):
            raise KnowledgeStoreError("Każda wymagana kontrola musi mieć wartość bool.")
        checker_id = _required_text(checker_id, "checker_id", max_length=200)
        if not _is_sha256(checked_sha256):
            raise KnowledgeStoreError("checked_sha256 musi być 64-znakowym SHA-256.")
        connection = self._connect()
        try:
            connection.execute("BEGIN IMMEDIATE")
            card = _load_card_payload(connection, card_id, version)
            if decision == "pass" and card["content"].get("risk_class") not in {"A", "B", "C"}:
                raise KnowledgeStoreError(
                    "Nie można zaliczyć bramki jakości przed przypisaniem zatwierdzonego risk_class A/B/C."
                )
            gate_id = connection.execute(
                """INSERT INTO quality_gates(
                    card_id, card_version, decision, checks_json, checker_id,
                    content_sha256, checked_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?)""",
                (
                    card_id,
                    version,
                    decision,
                    _canonical_json(checks),
                    checker_id,
                    checked_sha256,
                    _utc_now(),
                ),
            ).lastrowid
            _append_event(
                connection,
                event_type="quality_gate.recorded",
                entity_type="card",
                entity_id=f"{card_id}@{version}",
                actor=checker_id,
                payload={
                    "quality_gate_id": gate_id,
                    "decision": decision,
                    "content_sha256": checked_sha256,
                    "current_hash_match": checked_sha256 == card["content_sha256"],
                },
            )
            connection.commit()
        except Exception:
            connection.rollback()
            raise
        finally:
            connection.close()
        return self.get_quality_gate(card_id, version)

    def record_review(
        self,
        card_id: str,
        version: int,
        *,
        role: str,
        reviewer_id: str,
        decision: str,
        reviewed_sha256: str,
        notes: str = "",
    ) -> dict[str, Any]:
        """Append a fidelity/safety review, retaining stale hashes for audit."""
        _validate_card_id(card_id)
        _validate_version(version, "version")
        if not isinstance(role, str) or role not in REVIEW_ROLES:
            raise KnowledgeStoreError(f"role musi być jednym z: {', '.join(sorted(REVIEW_ROLES))}.")
        if not isinstance(decision, str) or decision not in REVIEW_DECISIONS:
            raise KnowledgeStoreError("decision musi być akceptacja, poprawki albo odrzucenie.")
        reviewer_id = _required_text(reviewer_id, "reviewer_id", max_length=200)
        if not _is_sha256(reviewed_sha256):
            raise KnowledgeStoreError("reviewed_sha256 musi być 64-znakowym SHA-256.")
        if not isinstance(notes, str) or len(notes) > 8_000:
            raise KnowledgeStoreError("notes musi być tekstem o długości do 8000 znaków.")

        connection = self._connect()
        try:
            connection.execute("BEGIN IMMEDIATE")
            card = _load_card_payload(connection, card_id, version)
            reviewed_at = _utc_now()
            review_id = connection.execute(
                """INSERT INTO reviews(
                    card_id, card_version, role, reviewer_id, decision,
                    content_sha256, notes, reviewed_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)""",
                (card_id, version, role, reviewer_id, decision, reviewed_sha256, notes, reviewed_at),
            ).lastrowid
            _append_event(
                connection,
                event_type="review.recorded",
                entity_type="card",
                entity_id=f"{card_id}@{version}",
                actor=reviewer_id,
                payload={
                    "review_id": review_id,
                    "role": role,
                    "decision": decision,
                    "content_sha256": reviewed_sha256,
                    "current_hash_match": reviewed_sha256 == card["content_sha256"],
                    "notes": notes,
                },
            )
            connection.commit()
        except Exception:
            connection.rollback()
            raise
        finally:
            connection.close()
        return {
            "review_id": review_id,
            "card_id": card_id,
            "version": version,
            "role": role,
            "reviewer_id": reviewer_id,
            "decision": decision,
            "content_sha256": reviewed_sha256,
            "current_hash_match": reviewed_sha256 == card["content_sha256"],
            "reviewed_at": reviewed_at,
        }

    def evaluate_release(self, card_id: str, version: int) -> GateResult:
        _validate_card_id(card_id)
        _validate_version(version, "version")
        connection = self._connect()
        try:
            return self._evaluate_release_with_m2(connection, card_id, version)
        finally:
            connection.close()

    def _evaluate_release_with_m2(
        self, connection: sqlite3.Connection, card_id: str, version: int
    ) -> GateResult:
        gate = _evaluate_release(connection, card_id, version)
        m2_blockers = self._card_m2_blockers(connection, card_id, version)
        if not m2_blockers:
            return gate
        return GateResult(
            "blocked",
            card_id,
            version,
            gate.content_sha256,
            tuple([*gate.reasons, *m2_blockers]),
        )

    def approve_for_release(
        self,
        card_id: str,
        version: int,
        *,
        owner_id: str,
        reviewed_sha256: str,
    ) -> GateResult:
        """Record owner sign-off only after all claim, quality, and review gates pass."""
        _validate_card_id(card_id)
        _validate_version(version, "version")
        owner_id = _required_text(owner_id, "owner_id", max_length=200)
        if not _is_sha256(reviewed_sha256):
            raise KnowledgeStoreError("reviewed_sha256 musi być 64-znakowym SHA-256.")
        connection = self._connect()
        try:
            connection.execute("BEGIN IMMEDIATE")
            gate = self._evaluate_release_with_m2(connection, card_id, version)
            if gate.content_sha256 != reviewed_sha256:
                raise KnowledgeStoreError("Owner musi zatwierdzić dokładny hash aktualnej wersji karty.")
            if gate.status != "awaiting_owner_approval":
                raise KnowledgeStoreError(
                    f"Nie można zatwierdzić karty; aktualny gate ma status {gate.status!r}: "
                    + "; ".join(gate.reasons)
                )
            reviewed_at = _utc_now()
            review_id = connection.execute(
                """INSERT INTO reviews(
                    card_id, card_version, role, reviewer_id, decision,
                    content_sha256, notes, reviewed_at
                ) VALUES (?, ?, 'owner', ?, 'approve', ?, '', ?)""",
                (card_id, version, owner_id, reviewed_sha256, reviewed_at),
            ).lastrowid
            _append_event(
                connection,
                event_type="card.owner_approved",
                entity_type="card",
                entity_id=f"{card_id}@{version}",
                actor=owner_id,
                payload={"review_id": review_id, "content_sha256": reviewed_sha256},
            )
            connection.commit()
        except Exception:
            connection.rollback()
            raise
        finally:
            connection.close()
        return self.evaluate_release(card_id, version)

    def get_claim_version(self, claim_id: str, version: int) -> dict[str, Any]:
        _validate_claim_id(claim_id)
        _validate_version(version, "version")
        connection = self._connect()
        try:
            row = connection.execute(
                "SELECT * FROM claim_versions WHERE claim_id = ? AND version = ?",
                (claim_id, version),
            ).fetchone()
            if row is None:
                raise KnowledgeStoreError(f"Nie znaleziono claim {claim_id}@{version}.")
            return _claim_record(connection, row)
        finally:
            connection.close()

    def list_claim_versions(self, claim_id: str | None = None) -> list[dict[str, Any]]:
        connection = self._connect()
        try:
            if claim_id is None:
                rows = connection.execute(
                    "SELECT * FROM claim_versions ORDER BY claim_id, version"
                ).fetchall()
            else:
                _validate_claim_id(claim_id)
                rows = connection.execute(
                    "SELECT * FROM claim_versions WHERE claim_id = ? ORDER BY version", (claim_id,)
                ).fetchall()
            return [_claim_record(connection, row) for row in rows]
        finally:
            connection.close()

    def get_contradiction(self, contradiction_id: str) -> dict[str, Any]:
        _validate_claim_id(contradiction_id, field="contradiction_id")
        connection = self._connect()
        try:
            row = connection.execute(
                "SELECT * FROM contradictions WHERE contradiction_id = ?", (contradiction_id,)
            ).fetchone()
            if row is None:
                raise KnowledgeStoreError(f"Nie znaleziono sprzeczności {contradiction_id!r}.")
            claims = connection.execute(
                """SELECT claim_id, claim_version FROM contradiction_claims
                   WHERE contradiction_id = ? ORDER BY claim_id, claim_version""",
                (contradiction_id,),
            ).fetchall()
            result = dict(row)
            result["claims"] = [dict(item) for item in claims]
            return result
        finally:
            connection.close()

    def get_card_version(self, card_id: str, version: int) -> dict[str, Any]:
        _validate_card_id(card_id)
        _validate_version(version, "version")
        connection = self._connect()
        try:
            return _load_card_payload(connection, card_id, version)
        finally:
            connection.close()

    def get_quality_gate(self, card_id: str, version: int) -> dict[str, Any]:
        _validate_card_id(card_id)
        _validate_version(version, "version")
        connection = self._connect()
        try:
            row = connection.execute(
                """SELECT * FROM quality_gates WHERE card_id = ? AND card_version = ?
                   ORDER BY quality_gate_id DESC LIMIT 1""",
                (card_id, version),
            ).fetchone()
            if row is None:
                raise KnowledgeStoreError("Nie znaleziono bramki jakości dla tej wersji karty.")
            result = dict(row)
            result["checks"] = json.loads(result.pop("checks_json"))
            return result
        finally:
            connection.close()

    def list_events(self, *, limit: int = 100) -> list[dict[str, Any]]:
        if type(limit) is not int or not 1 <= limit <= 1_000:
            raise KnowledgeStoreError("limit musi mieścić się w zakresie 1–1000.")
        connection = self._connect()
        try:
            rows = connection.execute(
                "SELECT * FROM events ORDER BY event_id DESC LIMIT ?", (limit,)
            ).fetchall()
            result = []
            for row in rows:
                item = dict(row)
                item["payload"] = json.loads(item.pop("payload_json"))
                result.append(item)
            return result
        finally:
            connection.close()

    def export_pack_spec(
        self,
        *,
        pack_id: str,
        version: int,
        release: int,
        issued_at: str,
        expires_at: str,
        cards: list[dict[str, Any]],
        forms: list[dict[str, str]] | None = None,
        synonyms: list[dict[str, str]] | None = None,
        forbidden_source_terms: list[str] | None = None,
    ) -> dict[str, Any]:
        """Export only owner-approved cards and their exact current evidence links."""
        _validate_pack_id(pack_id)
        _validate_version(version, "version")
        _validate_version(release, "release")
        if not isinstance(cards, list) or not cards:
            raise KnowledgeStoreError("cards musi zawierać co najmniej jedną referencję card_id/version.")
        card_refs = [_normalize_card_ref(ref) for ref in cards]
        if len({(ref["card_id"], ref["version"]) for ref in card_refs}) != len(card_refs):
            raise KnowledgeStoreError("Powtórzona referencja karty w eksporcie.")

        connection = self._connect()
        try:
            connection.execute("BEGIN")
            card_specs: list[dict[str, Any]] = []
            selected_claims: dict[tuple[str, int], dict[str, Any]] = {}
            used_sources: dict[tuple[str, int], dict[str, Any]] = {}
            verified_sources: set[tuple[str, int]] = set()
            for ref in card_refs:
                gate = self._evaluate_release_with_m2(connection, ref["card_id"], ref["version"])
                if gate.status != "approved":
                    raise KnowledgeStoreError(
                        f"Karta {ref['card_id']}@{ref['version']} nie jest zatwierdzona do eksportu: "
                        f"{gate.status}; {'; '.join(gate.reasons)}"
                    )
                card = _load_card_payload(connection, ref["card_id"], ref["version"])
                refs = _load_card_claim_refs(connection, ref["card_id"], ref["version"])
                evidence = _build_card_evidence(connection, [
                    connection.execute(
                        "SELECT * FROM claim_versions WHERE claim_id = ? AND version = ?",
                        (claim_ref["claim_id"], claim_ref["version"]),
                    ).fetchone()
                    for claim_ref in refs
                ])
                card_spec = {
                    "card_id": card["card_id"],
                    "version": card["version"],
                    **card["content"],
                    "status": "zatwierdzone",
                    "reviewed_at": _latest_reviewer_timestamp(connection, ref["card_id"], ref["version"], gate.content_sha256),
                    "evidence": evidence,
                    "quality_gate": _export_quality_gate(connection, ref["card_id"], ref["version"], gate.content_sha256),
                    "reviews": _export_reviews(connection, ref["card_id"], ref["version"], gate.content_sha256),
                }
                if content_sha256(card_spec) != gate.content_sha256:
                    raise KnowledgeStoreError("Hash karty zmienił się podczas eksportu; przerwano.")
                card_specs.append(card_spec)

                for claim_ref in refs:
                    key = (claim_ref["claim_id"], claim_ref["version"])
                    claim = _claim_record(
                        connection,
                        connection.execute(
                            "SELECT * FROM claim_versions WHERE claim_id = ? AND version = ?", key
                        ).fetchone(),
                    )
                    existing = selected_claims.get(key)
                    if existing and existing["sha256"] != claim["sha256"]:
                        raise KnowledgeStoreError("Niejednoznaczny claim w eksporcie.")
                    selected_claims[key] = claim
                    for item in claim["evidence"]:
                        source_key = (item["source_id"], item["source_version"])
                        source_record = self.source_registry.get_source(*source_key)
                        if (
                            source_record.sha256 != item["source_sha256"]
                            or (source_record.rights_status == "synthetic_test" and not self.allow_synthetic)
                        ):
                            raise KnowledgeStoreError("Status/hash źródła nie zgadza się z rejestrem M1.")
                        if source_key not in verified_sources:
                            try:
                                self.source_registry.resolve_original(*source_key, verify_hash=True)
                            except SourceRegistryError as error:
                                raise KnowledgeStoreError(f"Nie można zweryfikować M1 evidence przy eksporcie: {error}") from error
                            verified_sources.add(source_key)
                        source_spec = {
                            "source_id": source_record.source_id,
                            "version": source_record.version,
                            "sha256": source_record.sha256,
                            "rights_status": source_record.rights_status,
                        }
                        used_sources[source_key] = source_spec

            claim_specs: dict[str, dict[str, Any]] = {}
            for (claim_id, claim_version), claim in selected_claims.items():
                if claim_id in claim_specs:
                    raise KnowledgeStoreError(
                        f"Eksport wymaga jednej aktualnej wersji claim {claim_id}; utwórz nową wersję karty."
                    )
                claim_specs[claim_id] = {
                    "claim_id": claim_id,
                    "version": claim_version,
                    "text": claim["text"],
                    "scope": claim["scope"],
                    "status": claim["status"],
                    "evidence": claim["evidence"],
                }

            spec = {
                "pack_id": pack_id,
                "version": version,
                "release": release,
                "issued_at": issued_at,
                "expires_at": expires_at,
                "demo_only": any(item["rights_status"] == "synthetic_test" for item in used_sources.values()),
                "sources": sorted(used_sources.values(), key=lambda item: (item["source_id"], item["version"])),
                "claims": sorted(claim_specs.values(), key=lambda item: item["claim_id"]),
                # Konflikty są przechowywane i audytowane w M3. Zatwierdzona karta
                # może wyjść tylko po rozwiązaniu wszystkich konfliktów dotyczących jej claimów.
                "contradictions": [],
                "cards": card_specs,
                "forms": forms or [],
                "synonyms": synonyms or [],
                "forbidden_source_terms": forbidden_source_terms or [],
                "source_passages_for_similarity_check": [],
                "max_shared_run": 12,
            }
            validate_pack_spec(spec)
            connection.commit()
            return spec
        except Exception:
            connection.rollback()
            raise
        finally:
            connection.close()

    def _m2_locator_error(self, source: Any, locator: str) -> str | None:
        if source.media_type not in SUPPORTED_MEDIA_TYPES:
            return None
        if self.extraction_store is None:
            return (
                f"Źródło obsługiwane przez M2 {source.source_id}@{source.version} wymaga --extraction-store "
                "i zweryfikowanego locatora M2."
            )
        try:
            extraction = self.extraction_store.get_extraction(source.source_id, source.version)
        except (ExtractionError, sqlite3.Error) as error:
            return f"Brak poprawnej ekstrakcji M2 dla {source.source_id}@{source.version}: {error}"
        if extraction["record"]["source_sha256"] != source.sha256:
            return f"Ekstrakcja M2 {source.source_id}@{source.version} dotyczy innego hasha M1."
        if locator not in {
            segment["locator"]
            for segment in extraction["segments"]
            if isinstance(segment["text"], str) and segment["text"].strip()
        }:
            return (
                f"Locator {locator!r} nie istnieje w ekstrakcji M2 "
                f"{source.source_id}@{source.version}."
            )
        return None

    def _card_m2_blockers(
        self, connection: sqlite3.Connection, card_id: str, version: int
    ) -> list[str]:
        blockers: list[str] = []
        seen: set[tuple[str, int, str]] = set()
        for claim_ref in _load_card_claim_refs(connection, card_id, version):
            for item in _load_claim_evidence(connection, claim_ref["claim_id"], claim_ref["version"]):
                key = (item["source_id"], item["source_version"], item["locator"])
                if key in seen:
                    continue
                seen.add(key)
                try:
                    source = self.source_registry.get_source(item["source_id"], item["source_version"])
                except SourceRegistryError as error:
                    blockers.append(f"Nie można zweryfikować źródła M1 dla evidence {key[:2]}: {error}")
                    continue
                blocker = self._m2_locator_error(source, item["locator"])
                if blocker:
                    blockers.append(blocker)
        return blockers

    def _resolve_evidence(self, evidence: list[dict[str, Any]]) -> list[dict[str, Any]]:
        if not isinstance(evidence, list) or not evidence:
            raise KnowledgeStoreError("evidence musi zawierać co najmniej jeden source_id/version/locator.")
        resolved: list[dict[str, Any]] = []
        seen: set[tuple[str, int, str]] = set()
        verified_sources: set[tuple[str, int]] = set()
        for index, item in enumerate(evidence):
            if not isinstance(item, dict):
                raise KnowledgeStoreError(f"evidence[{index}] musi być obiektem JSON.")
            source_id = item.get("source_id")
            source_version = item.get("source_version")
            locator = item.get("locator")
            if not isinstance(source_id, str) or not source_id.strip():
                raise KnowledgeStoreError(f"evidence[{index}].source_id jest wymagane.")
            _validate_version(source_version, f"evidence[{index}].source_version")
            locator = _required_text(locator, f"evidence[{index}].locator", max_length=1_000)
            key = (source_id, source_version, locator)
            if key in seen:
                raise KnowledgeStoreError("Powtórzony evidence locator.")
            seen.add(key)
            try:
                source = self.source_registry.get_source(source_id, source_version)
                if source.rights_status == "synthetic_test" and not self.allow_synthetic:
                    raise KnowledgeStoreError("Źródło synthetic_test wymaga allow_synthetic=True.")
                if key[:2] not in verified_sources:
                    self.source_registry.resolve_original(source_id, source_version, verify_hash=True)
                    verified_sources.add(key[:2])
                m2_error = self._m2_locator_error(source, locator)
                if m2_error:
                    raise KnowledgeStoreError(m2_error)
            except SourceRegistryError as error:
                raise KnowledgeStoreError(f"Nie można zweryfikować M1 evidence: {error}") from error
            resolved.append(
                {
                    "source_id": source.source_id,
                    "source_version": source.version,
                    "source_sha256": source.sha256,
                    "locator": locator,
                }
            )
        return sorted(resolved, key=lambda item: (item["source_id"], item["source_version"], item["locator"]))

    def _connect(self) -> sqlite3.Connection:
        connection = sqlite3.connect(self.database_path, timeout=30)
        connection.row_factory = sqlite3.Row
        connection.execute("PRAGMA foreign_keys = ON")
        connection.execute("PRAGMA busy_timeout = 30000")
        return connection

    def _initialize_database(self) -> None:
        connection = self._connect()
        try:
            connection.executescript(
                """
                PRAGMA journal_mode = DELETE;
                CREATE TABLE IF NOT EXISTS claim_versions (
                    claim_id TEXT NOT NULL,
                    version INTEGER NOT NULL CHECK(version > 0),
                    statement TEXT NOT NULL,
                    scope TEXT NOT NULL,
                    status TEXT NOT NULL CHECK(status IN ('candidate','accepted','quarantined','rejected')),
                    sha256 TEXT NOT NULL CHECK(length(sha256) = 64),
                    created_by TEXT NOT NULL,
                    created_at TEXT NOT NULL,
                    PRIMARY KEY (claim_id, version)
                );
                CREATE TABLE IF NOT EXISTS claim_evidence (
                    claim_id TEXT NOT NULL,
                    claim_version INTEGER NOT NULL,
                    source_id TEXT NOT NULL,
                    source_version INTEGER NOT NULL,
                    source_sha256 TEXT NOT NULL,
                    locator TEXT NOT NULL,
                    PRIMARY KEY (claim_id, claim_version, source_id, source_version, locator),
                    FOREIGN KEY (claim_id, claim_version)
                      REFERENCES claim_versions(claim_id, version) ON DELETE RESTRICT
                );
                CREATE TABLE IF NOT EXISTS contradictions (
                    contradiction_id TEXT PRIMARY KEY,
                    status TEXT NOT NULL CHECK(status IN ('open','resolved','quarantined')),
                    summary TEXT NOT NULL,
                    created_by TEXT NOT NULL,
                    created_at TEXT NOT NULL,
                    updated_at TEXT NOT NULL,
                    resolution_note TEXT,
                    resolved_by TEXT,
                    resolved_at TEXT
                );
                CREATE TABLE IF NOT EXISTS contradiction_claims (
                    contradiction_id TEXT NOT NULL,
                    claim_id TEXT NOT NULL,
                    claim_version INTEGER NOT NULL,
                    PRIMARY KEY (contradiction_id, claim_id, claim_version),
                    FOREIGN KEY (contradiction_id)
                      REFERENCES contradictions(contradiction_id) ON DELETE RESTRICT,
                    FOREIGN KEY (claim_id, claim_version)
                      REFERENCES claim_versions(claim_id, version) ON DELETE RESTRICT
                );
                CREATE TABLE IF NOT EXISTS card_versions (
                    card_id TEXT NOT NULL,
                    version INTEGER NOT NULL CHECK(version > 0),
                    content_json TEXT NOT NULL,
                    content_sha256 TEXT NOT NULL CHECK(length(content_sha256) = 64),
                    created_by TEXT NOT NULL,
                    created_at TEXT NOT NULL,
                    PRIMARY KEY (card_id, version)
                );
                CREATE TABLE IF NOT EXISTS card_claims (
                    card_id TEXT NOT NULL,
                    card_version INTEGER NOT NULL,
                    claim_id TEXT NOT NULL,
                    claim_version INTEGER NOT NULL,
                    claim_sha256 TEXT NOT NULL CHECK(length(claim_sha256) = 64),
                    PRIMARY KEY (card_id, card_version, claim_id, claim_version),
                    FOREIGN KEY (card_id, card_version)
                      REFERENCES card_versions(card_id, version) ON DELETE RESTRICT,
                    FOREIGN KEY (claim_id, claim_version)
                      REFERENCES claim_versions(claim_id, version) ON DELETE RESTRICT
                );
                CREATE TABLE IF NOT EXISTS quality_gates (
                    quality_gate_id INTEGER PRIMARY KEY AUTOINCREMENT,
                    card_id TEXT NOT NULL,
                    card_version INTEGER NOT NULL,
                    decision TEXT NOT NULL CHECK(decision IN ('pass','fail')),
                    checks_json TEXT NOT NULL,
                    checker_id TEXT NOT NULL,
                    content_sha256 TEXT NOT NULL CHECK(length(content_sha256) = 64),
                    checked_at TEXT NOT NULL,
                    FOREIGN KEY (card_id, card_version)
                      REFERENCES card_versions(card_id, version) ON DELETE RESTRICT
                );
                CREATE TABLE IF NOT EXISTS reviews (
                    review_id INTEGER PRIMARY KEY AUTOINCREMENT,
                    card_id TEXT NOT NULL,
                    card_version INTEGER NOT NULL,
                    role TEXT NOT NULL CHECK(role IN ('wiernosc','bezpieczenstwo','owner')),
                    reviewer_id TEXT NOT NULL,
                    decision TEXT NOT NULL,
                    content_sha256 TEXT NOT NULL CHECK(length(content_sha256) = 64),
                    notes TEXT NOT NULL,
                    reviewed_at TEXT NOT NULL,
                    FOREIGN KEY (card_id, card_version)
                      REFERENCES card_versions(card_id, version) ON DELETE RESTRICT
                );
                CREATE TABLE IF NOT EXISTS events (
                    event_id INTEGER PRIMARY KEY AUTOINCREMENT,
                    event_type TEXT NOT NULL,
                    entity_type TEXT NOT NULL,
                    entity_id TEXT NOT NULL,
                    actor TEXT NOT NULL,
                    created_at TEXT NOT NULL,
                    payload_json TEXT NOT NULL
                );
                CREATE INDEX IF NOT EXISTS idx_claim_evidence_source
                  ON claim_evidence(source_id, source_version);
                CREATE INDEX IF NOT EXISTS idx_card_claims_claim
                  ON card_claims(claim_id, claim_version);
                CREATE INDEX IF NOT EXISTS idx_contradiction_claims_claim
                  ON contradiction_claims(claim_id, claim_version);
                CREATE INDEX IF NOT EXISTS idx_reviews_card
                  ON reviews(card_id, card_version, role, review_id);
                CREATE TRIGGER IF NOT EXISTS claim_versions_immutable_update
                  BEFORE UPDATE ON claim_versions BEGIN SELECT RAISE(ABORT, 'claim_versions_are_immutable'); END;
                CREATE TRIGGER IF NOT EXISTS claim_versions_immutable_delete
                  BEFORE DELETE ON claim_versions BEGIN SELECT RAISE(ABORT, 'claim_versions_are_immutable'); END;
                CREATE TRIGGER IF NOT EXISTS events_immutable_update
                  BEFORE UPDATE ON events BEGIN SELECT RAISE(ABORT, 'events_are_append_only'); END;
                CREATE TRIGGER IF NOT EXISTS events_immutable_delete
                  BEFORE DELETE ON events BEGIN SELECT RAISE(ABORT, 'events_are_append_only'); END;
                CREATE TRIGGER IF NOT EXISTS reviews_immutable_update
                  BEFORE UPDATE ON reviews BEGIN SELECT RAISE(ABORT, 'reviews_are_append_only'); END;
                CREATE TRIGGER IF NOT EXISTS reviews_immutable_delete
                  BEFORE DELETE ON reviews BEGIN SELECT RAISE(ABORT, 'reviews_are_append_only'); END;
                CREATE TRIGGER IF NOT EXISTS card_versions_immutable_update
                  BEFORE UPDATE ON card_versions BEGIN SELECT RAISE(ABORT, 'card_versions_are_immutable'); END;
                CREATE TRIGGER IF NOT EXISTS card_versions_immutable_delete
                  BEFORE DELETE ON card_versions BEGIN SELECT RAISE(ABORT, 'card_versions_are_immutable'); END;
                CREATE TRIGGER IF NOT EXISTS card_claims_immutable_update
                  BEFORE UPDATE ON card_claims BEGIN SELECT RAISE(ABORT, 'card_claims_are_immutable'); END;
                CREATE TRIGGER IF NOT EXISTS card_claims_immutable_delete
                  BEFORE DELETE ON card_claims BEGIN SELECT RAISE(ABORT, 'card_claims_are_immutable'); END;
                CREATE TRIGGER IF NOT EXISTS claim_evidence_immutable_update
                  BEFORE UPDATE ON claim_evidence BEGIN SELECT RAISE(ABORT, 'claim_evidence_is_immutable'); END;
                CREATE TRIGGER IF NOT EXISTS claim_evidence_immutable_delete
                  BEFORE DELETE ON claim_evidence BEGIN SELECT RAISE(ABORT, 'claim_evidence_is_immutable'); END;
                CREATE TRIGGER IF NOT EXISTS quality_gates_immutable_update
                  BEFORE UPDATE ON quality_gates BEGIN SELECT RAISE(ABORT, 'quality_gates_are_append_only'); END;
                CREATE TRIGGER IF NOT EXISTS quality_gates_immutable_delete
                  BEFORE DELETE ON quality_gates BEGIN SELECT RAISE(ABORT, 'quality_gates_are_append_only'); END;
                """
            )
        finally:
            connection.close()
        _chmod_file(self.database_path)


def _evaluate_release(connection: sqlite3.Connection, card_id: str, version: int) -> GateResult:
    card = _load_card_payload(connection, card_id, version)
    digest = card["content_sha256"]
    reasons: list[str] = []
    blockers: list[str] = []
    latest_conflict_update: str | None = None
    claim_refs = _load_card_claim_refs(connection, card_id, version)

    if card["content"].get("risk_class") not in {"A", "B", "C"}:
        blockers.append("risk_class nie został przypisany; karta pozostaje szkicem M3 i nie może wejść do M4.")
    if not claim_refs:
        blockers.append("Karta nie ma powiązanych claimów.")
    for ref in claim_refs:
        latest_version = connection.execute(
            "SELECT MAX(version) FROM claim_versions WHERE claim_id = ?", (ref["claim_id"],)
        ).fetchone()[0]
        if latest_version != ref["version"]:
            blockers.append(f"Claim {ref['claim_id']} ma nowszą wersję; kartę trzeba odświeżyć.")
        claim = connection.execute(
            "SELECT * FROM claim_versions WHERE claim_id = ? AND version = ?",
            (ref["claim_id"], ref["version"]),
        ).fetchone()
        if claim is None:
            blockers.append(f"Brakuje claim {ref['claim_id']}@{ref['version']}.")
            continue
        evidence = _load_claim_evidence(connection, ref["claim_id"], ref["version"])
        claim_object = {
            "claim_id": claim["claim_id"],
            "version": claim["version"],
            "text": claim["statement"],
            "scope": claim["scope"],
            "status": claim["status"],
            "evidence": evidence,
        }
        if claim_sha256(claim_object) != claim["sha256"] or ref["sha256"] != claim["sha256"]:
            blockers.append(f"Hash claim {ref['claim_id']} nie zgadza się z rejestrem.")
        if claim["status"] != "accepted":
            blockers.append(f"Claim {ref['claim_id']} nie ma statusu accepted.")
        conflicts = connection.execute(
            """SELECT co.contradiction_id, co.status, co.updated_at
               FROM contradictions AS co
               JOIN contradiction_claims AS cc ON cc.contradiction_id = co.contradiction_id
               WHERE cc.claim_id = ? AND cc.claim_version = ?""",
            (ref["claim_id"], ref["version"]),
        ).fetchall()
        for conflict in conflicts:
            if latest_conflict_update is None or conflict["updated_at"] > latest_conflict_update:
                latest_conflict_update = conflict["updated_at"]
            if conflict["status"] in {"open", "quarantined"}:
                blockers.append(
                    f"Claim {ref['claim_id']} jest objęty sprzecznością {conflict['contradiction_id']} "
                    f"({conflict['status']})."
                )

    if blockers:
        return GateResult("blocked", card_id, version, digest, tuple(blockers))

    quality = connection.execute(
        """SELECT * FROM quality_gates WHERE card_id = ? AND card_version = ?
           ORDER BY quality_gate_id DESC LIMIT 1""",
        (card_id, version),
    ).fetchone()
    if quality is None:
        return GateResult("needs_quality", card_id, version, digest, ("Brak bramki jakości.",))
    checks = json.loads(quality["checks_json"])
    if quality["content_sha256"] != digest:
        return GateResult("needs_quality", card_id, version, digest, ("Bramka jakości dotyczy innego hasha.",))
    if quality["decision"] != "pass" or any(checks.get(name) is not True for name in QUALITY_CHECKS):
        return GateResult("needs_quality", card_id, version, digest, ("Bramka jakości nie przeszła wszystkich kontroli.",))
    if latest_conflict_update and quality["checked_at"] < latest_conflict_update:
        return GateResult(
            "needs_quality", card_id, version, digest,
            ("Po zmianie stanu sprzeczności należy ponowić bramkę jakości.",),
        )

    review_times: list[str] = []
    for role in sorted(REVIEW_ROLES):
        review = connection.execute(
            """SELECT * FROM reviews WHERE card_id = ? AND card_version = ?
                 AND role = ? AND content_sha256 = ?
               ORDER BY review_id DESC LIMIT 1""",
            (card_id, version, role, digest),
        ).fetchone()
        if review is None:
            reasons.append(f"Brak aktualnej akceptacji roli {role}.")
            continue
        if review["decision"] != "akceptacja":
            blockers.append(f"Rola {role} nie zaakceptowała karty: {review['decision']}.")
            continue
        if review["reviewed_at"] < quality["checked_at"]:
            reasons.append(f"Recenzja {role} jest starsza od najnowszej bramki jakości.")
            continue
        if latest_conflict_update and review["reviewed_at"] < latest_conflict_update:
            reasons.append(f"Recenzja {role} jest starsza od ostatniej zmiany sprzeczności.")
            continue
        review_times.append(review["reviewed_at"])

    if blockers:
        return GateResult("blocked", card_id, version, digest, tuple(blockers))
    if reasons or len(review_times) != len(REVIEW_ROLES):
        return GateResult("needs_reviews", card_id, version, digest, tuple(reasons))

    owner_review = connection.execute(
        """SELECT * FROM reviews WHERE card_id = ? AND card_version = ?
             AND role = 'owner' AND content_sha256 = ?
           ORDER BY review_id DESC LIMIT 1""",
        (card_id, version, digest),
    ).fetchone()
    latest_required_time = max(review_times + [quality["checked_at"]])
    if owner_review is None or owner_review["decision"] != "approve" or owner_review["reviewed_at"] < latest_required_time:
        return GateResult(
            "awaiting_owner_approval", card_id, version, digest,
            ("Wymagana jest końcowa akceptacja właściciela po recenzjach.",),
        )
    return GateResult("approved", card_id, version, digest, ())


def _insert_claim_version(
    connection: sqlite3.Connection,
    *,
    claim_id: str,
    version: int,
    statement: str,
    scope: str,
    status: str,
    evidence: list[dict[str, Any]],
    actor: str,
    created_at: str,
) -> dict[str, Any]:
    claim = {
        "claim_id": claim_id,
        "version": version,
        "text": statement,
        "scope": scope,
        "status": status,
        "evidence": evidence,
    }
    digest = claim_sha256(claim)
    connection.execute(
        """INSERT INTO claim_versions(
            claim_id, version, statement, scope, status, sha256, created_by, created_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)""",
        (claim_id, version, statement, scope, status, digest, actor, created_at),
    )
    connection.executemany(
        """INSERT INTO claim_evidence(
            claim_id, claim_version, source_id, source_version, source_sha256, locator
        ) VALUES (?, ?, ?, ?, ?, ?)""",
        [
            (
                claim_id,
                version,
                item["source_id"],
                item["source_version"],
                item["source_sha256"],
                item["locator"],
            )
            for item in evidence
        ],
    )
    return {**claim, "sha256": digest, "created_by": actor, "created_at": created_at}


def _claim_record(connection: sqlite3.Connection, row: sqlite3.Row) -> dict[str, Any]:
    evidence = _load_claim_evidence(connection, row["claim_id"], row["version"])
    claim = {
        "claim_id": row["claim_id"],
        "version": row["version"],
        "text": row["statement"],
        "scope": row["scope"],
        "status": row["status"],
        "evidence": evidence,
        "sha256": row["sha256"],
        "created_by": row["created_by"],
        "created_at": row["created_at"],
    }
    if claim_sha256(claim) != row["sha256"]:
        raise KnowledgeStoreError(f"Hash claim {row['claim_id']}@{row['version']} nie zgadza się z bazą.")
    return claim


def _load_claim_evidence(
    connection: sqlite3.Connection, claim_id: str, version: int
) -> list[dict[str, Any]]:
    rows = connection.execute(
        """SELECT source_id, source_version, source_sha256, locator
           FROM claim_evidence WHERE claim_id = ? AND claim_version = ?
           ORDER BY source_id, source_version, locator""",
        (claim_id, version),
    ).fetchall()
    return [dict(row) for row in rows]


def _build_card_evidence(connection: sqlite3.Connection, claim_rows: list[sqlite3.Row]) -> list[dict[str, Any]]:
    groups: dict[tuple[str, int, str, str], dict[str, Any]] = {}
    for claim_row in claim_rows:
        evidence = _load_claim_evidence(connection, claim_row["claim_id"], claim_row["version"])
        claim_record = _claim_record(connection, claim_row)
        claim_digest = claim_record["sha256"]
        for item in evidence:
            key = (item["source_id"], item["source_version"], item["source_sha256"], item["locator"])
            group = groups.setdefault(
                key,
                {"source_id": key[0], "source_version": key[1], "source_sha256": key[2],
                 "locator": key[3], "claim_ids": set(), "claim_hashes": {}},
            )
            group["claim_ids"].add(claim_row["claim_id"])
            group["claim_hashes"][claim_row["claim_id"]] = claim_digest
    result = []
    for key in sorted(groups):
        item = groups[key]
        result.append(
            {
                "source_id": item["source_id"],
                "source_version": item["source_version"],
                "source_sha256": item["source_sha256"],
                "locator": item["locator"],
                "claim_ids": sorted(item["claim_ids"]),
                "claim_hashes": {key: item["claim_hashes"][key] for key in sorted(item["claim_hashes"])},
            }
        )
    return result


def _load_card_claim_refs(connection: sqlite3.Connection, card_id: str, version: int) -> list[dict[str, Any]]:
    rows = connection.execute(
        """SELECT claim_id, claim_version, claim_sha256 FROM card_claims
           WHERE card_id = ? AND card_version = ? ORDER BY claim_id, claim_version""",
        (card_id, version),
    ).fetchall()
    return [
        {"claim_id": row["claim_id"], "version": row["claim_version"], "sha256": row["claim_sha256"]}
        for row in rows
    ]


def _load_card_payload(connection: sqlite3.Connection, card_id: str, version: int) -> dict[str, Any]:
    row = connection.execute(
        "SELECT * FROM card_versions WHERE card_id = ? AND version = ?", (card_id, version)
    ).fetchone()
    if row is None:
        raise KnowledgeStoreError(f"Nie znaleziono karty {card_id}@{version}.")
    content = json.loads(row["content_json"])
    claim_rows = [
        connection.execute(
            "SELECT * FROM claim_versions WHERE claim_id = ? AND version = ?",
            (ref["claim_id"], ref["version"]),
        ).fetchone()
        for ref in _load_card_claim_refs(connection, card_id, version)
    ]
    if any(claim is None for claim in claim_rows):
        raise KnowledgeStoreError("Karta odwołuje się do nieistniejącego claim.")
    evidence = _build_card_evidence(connection, claim_rows)
    payload = {"card_id": card_id, "version": version, **content, "evidence": evidence}
    digest = content_sha256(payload)
    if digest != row["content_sha256"]:
        raise KnowledgeStoreError(f"Hash karty {card_id}@{version} nie zgadza się z bazą.")
    return {
        "card_id": card_id,
        "version": version,
        "content": content,
        "evidence": evidence,
        "content_sha256": digest,
        "created_by": row["created_by"],
        "created_at": row["created_at"],
        "claims": _load_card_claim_refs(connection, card_id, version),
    }


def _latest_reviewer_timestamp(
    connection: sqlite3.Connection, card_id: str, version: int, digest: str
) -> str:
    rows = connection.execute(
        """SELECT reviewed_at FROM reviews WHERE card_id = ? AND card_version = ?
           AND role IN ('wiernosc','bezpieczenstwo') AND decision = 'akceptacja'
           AND content_sha256 = ? ORDER BY reviewed_at DESC LIMIT 2""",
        (card_id, version, digest),
    ).fetchall()
    if len(rows) != 2:
        raise KnowledgeStoreError("Brakuje dwóch aktualnych recenzji akceptujących.")
    return max(row["reviewed_at"] for row in rows)


def _export_quality_gate(
    connection: sqlite3.Connection, card_id: str, version: int, digest: str
) -> dict[str, Any]:
    row = connection.execute(
        """SELECT * FROM quality_gates WHERE card_id = ? AND card_version = ?
           ORDER BY quality_gate_id DESC LIMIT 1""",
        (card_id, version),
    ).fetchone()
    if row is None or row["content_sha256"] != digest:
        raise KnowledgeStoreError("Brakuje bramki jakości dla aktualnego hasha karty.")
    return {
        "decision": row["decision"],
        "content_sha256": row["content_sha256"],
        "checked_at": row["checked_at"],
        "checks": json.loads(row["checks_json"]),
    }


def _export_reviews(
    connection: sqlite3.Connection, card_id: str, version: int, digest: str
) -> list[dict[str, Any]]:
    result = []
    for role in sorted(REVIEW_ROLES):
        row = connection.execute(
            """SELECT * FROM reviews WHERE card_id = ? AND card_version = ?
               AND role = ? AND content_sha256 = ? ORDER BY review_id DESC LIMIT 1""",
            (card_id, version, role, digest),
        ).fetchone()
        if row is None or row["decision"] != "akceptacja":
            raise KnowledgeStoreError(f"Brakuje aktualnej akceptacji roli {role}.")
        result.append(
            {
                "role": row["role"],
                "reviewer_id": row["reviewer_id"],
                "decision": row["decision"],
                "reviewed_at": row["reviewed_at"],
                "content_sha256": row["content_sha256"],
            }
        )
    return result


def _append_event(
    connection: sqlite3.Connection,
    *,
    event_type: str,
    entity_type: str,
    entity_id: str,
    actor: str,
    payload: dict[str, Any],
) -> None:
    connection.execute(
        """INSERT INTO events(event_type, entity_type, entity_id, actor, created_at, payload_json)
           VALUES (?, ?, ?, ?, ?, ?)""",
        (event_type, entity_type, entity_id, actor, _utc_now(), _canonical_json(payload)),
    )


def _normalize_claim_refs(claims: list[dict[str, Any]], *, minimum: int) -> list[dict[str, Any]]:
    if not isinstance(claims, list) or len(claims) < minimum:
        raise KnowledgeStoreError(f"Wymagane są co najmniej {minimum} referencje claim_id/version.")
    refs: list[dict[str, Any]] = []
    seen = set()
    for index, item in enumerate(claims):
        if not isinstance(item, dict):
            raise KnowledgeStoreError(f"claims[{index}] musi być obiektem JSON.")
        claim_id = item.get("claim_id")
        _validate_claim_id(claim_id)
        version = item.get("version")
        _validate_version(version, f"claims[{index}].version")
        key = (claim_id, version)
        if key in seen:
            raise KnowledgeStoreError("Powtórzona referencja claim_id/version.")
        seen.add(key)
        refs.append({"claim_id": claim_id, "version": version})
    return sorted(refs, key=lambda item: (item["claim_id"], item["version"]))


def _normalize_card_ref(card: dict[str, Any]) -> dict[str, Any]:
    if not isinstance(card, dict):
        raise KnowledgeStoreError("Referencja karty musi być obiektem JSON.")
    card_id = card.get("card_id")
    _validate_card_id(card_id)
    version = card.get("version")
    _validate_version(version, "card.version")
    return {"card_id": card_id, "version": version}


def _normalize_card_content(content: dict[str, Any]) -> dict[str, Any]:
    if not isinstance(content, dict):
        raise KnowledgeStoreError("content musi być obiektem JSON.")
    allowed = set(CARD_FIELDS)
    unknown = set(content) - allowed
    if unknown:
        raise KnowledgeStoreError(
            "Nieznane pola karty (m.in. źródła/cytowania nie należą do treści publicznej): "
            + ", ".join(sorted(str(item) for item in unknown))
        )
    required = {"topic", "title", "body", "risk_class", "questions", "keywords"}
    missing = required - set(content)
    if missing:
        raise KnowledgeStoreError("Brak pól karty: " + ", ".join(sorted(missing)))
    normalized = {field: content.get(field) for field in CARD_FIELDS}
    for field in ("topic", "title", "body"):
        normalized[field] = _required_text(normalized[field], field, max_length=20_000)
    # Private M3 drafts may leave the class unset while product semantics are pending.
    # M3 publication gates and the stricter M4 pack validator both reject an unset value.
    if normalized["risk_class"] is not None and (
        not isinstance(normalized["risk_class"], str)
        or normalized["risk_class"] not in {"A", "B", "C"}
    ):
        raise KnowledgeStoreError("risk_class musi być null (wyłącznie szkic M3) albo A/B/C.")
    questions = normalized["questions"]
    if not isinstance(questions, list) or not 8 <= len(questions) <= 30:
        raise KnowledgeStoreError("questions musi zawierać 8–30 pytań wzorcowych.")
    normalized["questions"] = [
        _required_text(question, "question", max_length=500) for question in questions
    ]
    keywords = normalized["keywords"]
    if not isinstance(keywords, list):
        raise KnowledgeStoreError("keywords musi być listą tekstów.")
    normalized["keywords"] = [
        _required_text(keyword, "keyword", max_length=250) for keyword in keywords
    ]
    week_from, week_to = normalized["week_from"], normalized["week_to"]
    if (week_from is None) != (week_to is None):
        raise KnowledgeStoreError("week_from i week_to muszą być podane razem albo oba puste.")
    if week_from is not None:
        if type(week_from) is not int or type(week_to) is not int or not 1 <= week_from <= week_to <= 42:
            raise KnowledgeStoreError("Zakres tygodni musi być całkowity i mieścić się w 1–42.")
    return normalized


def _validate_claim_id(value: Any, *, field: str = "claim_id") -> None:
    if not isinstance(value, str) or not CLAIM_ID_RE.fullmatch(value):
        raise KnowledgeStoreError(f"{field} musi być wielkimi literami ASCII, cyframi, '.'/'_'/'-'.")


def _validate_card_id(value: Any) -> None:
    if not isinstance(value, str) or not CARD_ID_RE.fullmatch(value):
        raise KnowledgeStoreError("card_id musi być małym identyfikatorem ASCII z cyframi, '.'/'_'/'-'.")


def _validate_pack_id(value: Any) -> None:
    _validate_card_id(value)


def _validate_version(value: Any, field: str) -> None:
    if type(value) is not int or value < 1:
        raise KnowledgeStoreError(f"{field} musi być dodatnią liczbą całkowitą.")


def _required_text(value: Any, field: str, *, max_length: int) -> str:
    if not isinstance(value, str) or not value.strip() or len(value) > max_length:
        raise KnowledgeStoreError(f"{field} musi być niepustym tekstem do {max_length} znaków.")
    return value.strip()


def _is_sha256(value: Any) -> bool:
    return isinstance(value, str) and re.fullmatch(r"[0-9a-f]{64}", value) is not None


def _canonical_json(value: Any) -> str:
    return json.dumps(value, ensure_ascii=False, sort_keys=True, separators=(",", ":"))


def _utc_now() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="microseconds").replace("+00:00", "Z")


def _reject_other_store_database(path: Path) -> None:
    if not path.exists() or path.stat().st_size == 0:
        return
    other_store_tables = {"sources", "extractions", "segments", "purge_events", "pack_meta", "card_fts", "forms", "synonyms"}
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
        raise KnowledgeStoreError(f"Istniejący plik M3 nie jest poprawną bazą SQLite: {error}") from error
    conflict = table_names & other_store_tables
    if conflict:
        raise KnowledgeStoreError(
            "M3 nie może używać bazy innej warstwy; znalezione tabele: " + ", ".join(sorted(conflict))
        )


def _prepare_private_parent(path: Path) -> None:
    if path.exists():
        if not path.is_dir():
            raise KnowledgeStoreError("Katalog bazy M3 jest niepoprawny.")
        if os.name == "posix" and stat.S_IMODE(path.stat().st_mode) & 0o077:
            raise KnowledgeStoreError("Katalog bazy M3 musi mieć prawa 0700; nie zmieniam istniejących uprawnień.")
    else:
        path.mkdir(parents=True, mode=0o700)
        if os.name == "posix":
            os.chmod(path, 0o700)


def _chmod_file(path: Path) -> None:
    if path.exists() and os.name == "posix":
        os.chmod(path, 0o600)
