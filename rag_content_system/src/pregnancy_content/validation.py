from __future__ import annotations

import hashlib
import json
import re
from datetime import datetime
from typing import Any

from .normalization import tokens

PUBLIC_CARD_FIELDS = (
    "card_id",
    "version",
    "topic",
    "title",
    "body",
    "risk_class",
    "week_from",
    "week_to",
    "questions",
    "keywords",
)
REVIEW_ROLES = {"wiernosc", "bezpieczenstwo"}
ALLOWED_STATUSES = {"zatwierdzone"}
ALLOWED_RISK_CLASSES = {"A", "B", "C"}
CLAIM_STATUSES = {"candidate", "accepted", "quarantined", "rejected"}
CONTRADICTION_STATUSES = {"open", "resolved", "quarantined"}
CLAIM_ID_RE = re.compile(r"[A-Z][A-Z0-9._-]{0,95}")


class ValidationError(ValueError):
    pass


def canonical_card_payload(card: dict[str, Any]) -> dict[str, Any]:
    """Hash the user-facing card plus its private evidence links for every approval."""
    return {
        "card": {field: card.get(field) for field in PUBLIC_CARD_FIELDS},
        "evidence": card.get("evidence"),
    }


def content_sha256(card: dict[str, Any]) -> str:
    payload = json.dumps(
        canonical_card_payload(card),
        ensure_ascii=False,
        sort_keys=True,
        separators=(",", ":"),
    ).encode("utf-8")
    return hashlib.sha256(payload).hexdigest()


def claim_sha256(claim: dict[str, Any]) -> str:
    payload = {
        field: claim.get(field)
        for field in ("claim_id", "version", "text", "scope", "status", "evidence")
    }
    encoded = json.dumps(
        payload,
        ensure_ascii=False,
        sort_keys=True,
        separators=(",", ":"),
    ).encode("utf-8")
    return hashlib.sha256(encoded).hexdigest()


def _parse_datetime(value: Any, path: str) -> datetime:
    if not isinstance(value, str) or not value:
        raise ValidationError(f"{path}: wymagana jest data ISO-8601.")
    try:
        parsed = datetime.fromisoformat(value.replace("Z", "+00:00"))
    except ValueError as error:
        raise ValidationError(f"{path}: niepoprawna data ISO-8601.") from error
    if parsed.utcoffset() is None:
        raise ValidationError(f"{path}: data musi zawierać strefę czasową, np. Z.")
    return parsed


def _contains_forbidden_term(card: dict[str, Any], terms: list[str]) -> str | None:
    haystack = " ".join(
        [str(card.get("title", "")), str(card.get("body", ""))]
        + [str(item) for item in card.get("questions", [])]
        + [str(item) for item in card.get("keywords", [])]
    ).casefold()
    for term in terms:
        candidate = term.strip().casefold()
        if candidate and candidate in haystack:
            return term
    return None


def _has_shared_run_at_least(left: str, right: str, minimum: int) -> bool:
    a = tokens(left)
    b = tokens(right)
    if len(a) < minimum or len(b) < minimum:
        return False
    # A set of n-grams makes this gate linear in the passage length, not O(n*m).
    source_ngrams = {tuple(b[index : index + minimum]) for index in range(len(b) - minimum + 1)}
    return any(
        tuple(a[index : index + minimum]) in source_ngrams
        for index in range(len(a) - minimum + 1)
    )


def validate_card(
    card: dict[str, Any],
    *,
    index: int,
    forbidden_source_terms: list[str] | None = None,
    source_passages: list[str] | None = None,
    source_manifest: dict[str, dict[str, Any]] | None = None,
    claim_manifest: dict[str, dict[str, Any]] | None = None,
    blocked_claim_ids: set[str] | None = None,
    max_shared_run: int = 12,
) -> None:
    path = f"cards[{index}]"
    required = ("card_id", "version", "topic", "title", "body", "risk_class", "reviewed_at")
    missing = [field for field in required if card.get(field) in (None, "")]
    if missing:
        raise ValidationError(f"{path}: brak wymaganych pól: {', '.join(missing)}")
    if not isinstance(card.get("status"), str) or card["status"] not in ALLOWED_STATUSES:
        raise ValidationError(f"{path}: można publikować wyłącznie status 'zatwierdzone'.")
    if not isinstance(card["risk_class"], str) or card["risk_class"] not in ALLOWED_RISK_CLASSES:
        raise ValidationError(f"{path}: risk_class musi być jednym z A/B/C.")
    if type(card["version"]) is not int or card["version"] < 1:
        raise ValidationError(f"{path}.version: oczekiwano dodatniej liczby całkowitej.")
    if not re.fullmatch(r"[a-z0-9][a-z0-9._-]{0,95}", str(card["card_id"])):
        raise ValidationError(f"{path}.card_id: dozwolone są małe litery ASCII, cyfry, kropka, '_' i '-'.")
    for field in ("topic", "title", "body"):
        if not isinstance(card[field], str) or not card[field].strip():
            raise ValidationError(f"{path}.{field}: oczekiwano niepustego tekstu.")

    questions = card.get("questions")
    keywords = card.get("keywords")
    if not isinstance(questions, list) or not 8 <= len(questions) <= 30:
        raise ValidationError(f"{path}.questions: wymagane jest 8–30 pytań wzorcowych.")
    if any(not isinstance(question, str) or not question.strip() for question in questions):
        raise ValidationError(f"{path}.questions: pytania muszą być niepustymi tekstami.")
    if not isinstance(keywords, list) or any(
        not isinstance(keyword, str) or not keyword.strip() for keyword in keywords
    ):
        raise ValidationError(f"{path}.keywords: oczekiwano listy niepustych słów/wyrażeń.")

    week_from = card.get("week_from")
    week_to = card.get("week_to")
    if (week_from is None) != (week_to is None):
        raise ValidationError(f"{path}: week_from i week_to muszą być podane razem.")
    if week_from is not None:
        if not all(type(week) is int for week in (week_from, week_to)):
            raise ValidationError(f"{path}: zakres tygodni musi składać się z liczb całkowitych.")
        if not 1 <= week_from <= week_to <= 42:
            raise ValidationError(f"{path}: zakres tygodni musi mieścić się w przedziale 1–42.")
    _parse_datetime(card["reviewed_at"], f"{path}.reviewed_at")

    evidence = card.get("evidence")
    if not isinstance(evidence, list) or not evidence:
        raise ValidationError(f"{path}.evidence: brak wewnętrznego śladu do zatwierdzonych twierdzeń.")
    for evidence_index, item in enumerate(evidence):
        if not isinstance(item, dict):
            raise ValidationError(f"{path}.evidence[{evidence_index}] musi być obiektem JSON.")
        claim_ids = item.get("claim_ids")
        claim_hashes = item.get("claim_hashes")
        if (
            not isinstance(item.get("source_id"), str)
            or not item["source_id"].strip()
            or type(item.get("source_version")) is not int
            or item["source_version"] < 1
            or not re.fullmatch(r"[0-9a-f]{64}", str(item.get("source_sha256", "")))
            or not isinstance(item.get("locator"), str)
            or not item["locator"].strip()
            or not isinstance(claim_ids, list)
            or not claim_ids
            or any(not isinstance(claim_id, str) or not CLAIM_ID_RE.fullmatch(claim_id) for claim_id in claim_ids)
            or len(set(claim_ids)) != len(claim_ids)
            or not isinstance(claim_hashes, dict)
            or set(claim_hashes) != set(claim_ids)
            or any(not re.fullmatch(r"[0-9a-f]{64}", str(value)) for value in claim_hashes.values())
        ):
            raise ValidationError(
                f"{path}.evidence[{evidence_index}]: wymagane są źródło, locator, claim_ids "
                "oraz claim_hashes zgodne z tymi identyfikatorami (nie trafiają do paczki)."
            )
        if source_manifest is not None:
            source = source_manifest.get(item["source_id"])
            if source is None:
                raise ValidationError(
                    f"{path}.evidence[{evidence_index}]: source_id nie występuje w prywatnym rejestrze sources."
                )
            if item["source_version"] != source["version"] or item["source_sha256"] != source["sha256"]:
                raise ValidationError(
                    f"{path}.evidence[{evidence_index}]: wersja/hash nie pasują do prywatnego rejestru sources."
                )
        if claim_manifest is not None:
            for claim_id in claim_ids:
                claim = claim_manifest.get(claim_id)
                if claim is None:
                    raise ValidationError(
                        f"{path}.evidence[{evidence_index}]: brak wewnętrznego claim_id {claim_id!r}."
                    )
                if claim["status"] != "accepted":
                    raise ValidationError(
                        f"{path}: claim {claim_id!r} nie jest zaakceptowany; karta trafia do kwarantanny."
                    )
                if blocked_claim_ids and claim_id in blocked_claim_ids:
                    raise ValidationError(
                        f"{path}: claim {claim_id!r} ma nierozstrzygniętą sprzeczność; karta trafia do kwarantanny."
                    )
                if claim_hashes[claim_id] != claim_sha256(claim):
                    raise ValidationError(
                        f"{path}: skrót claim {claim_id!r} jest nieaktualny; wymagana ponowna recenzja."
                    )
                evidence_matches = any(
                    claim_evidence["source_id"] == item["source_id"]
                    and claim_evidence["source_version"] == item["source_version"]
                    and claim_evidence["source_sha256"] == item["source_sha256"]
                    and claim_evidence["locator"] == item["locator"]
                    for claim_evidence in claim["evidence"]
                )
                if not evidence_matches:
                    raise ValidationError(
                        f"{path}: ślad źródłowy karty nie odpowiada dowodowi claim {claim_id!r}."
                    )

    expected_hash = content_sha256(card)
    quality = card.get("quality_gate")
    if not isinstance(quality, dict) or quality.get("decision") != "pass":
        raise ValidationError(f"{path}.quality_gate: wymagana jest automatyczna bramka decision='pass'.")
    if quality.get("content_sha256") != expected_hash:
        raise ValidationError(f"{path}.quality_gate: bramka nie dotyczy bieżącego skrótu treści.")
    _parse_datetime(quality.get("checked_at"), f"{path}.quality_gate.checked_at")
    checks = quality.get("checks")
    required_checks = {"schema", "scope", "source_fidelity", "no_source_leak", "similarity"}
    if not isinstance(checks, dict) or not required_checks.issubset(checks):
        raise ValidationError(f"{path}.quality_gate.checks: brakuje wymaganych kontroli automatycznych.")
    if any(checks[name] is not True for name in required_checks):
        raise ValidationError(f"{path}.quality_gate.checks: każda kontrola musi mieć wartość true.")

    reviews = card.get("reviews")
    if not isinstance(reviews, list):
        raise ValidationError(f"{path}.reviews: brakuje akceptacji recenzentów.")
    accepted_roles = set()
    for review in reviews:
        if not isinstance(review, dict):
            continue
        role = review.get("role")
        if isinstance(role, str) and role in REVIEW_ROLES and review.get("decision") == "akceptacja":
            if review.get("content_sha256") != expected_hash:
                raise ValidationError(
                    f"{path}: recenzja {role} nie dotyczy bieżącego skrótu treści."
                )
            if not review.get("reviewer_id"):
                raise ValidationError(f"{path}: recenzja {role} nie ma reviewer_id.")
            _parse_datetime(review.get("reviewed_at"), f"{path}.reviews.{role}.reviewed_at")
            accepted_roles.add(role)
    missing_roles = REVIEW_ROLES - accepted_roles
    if missing_roles:
        raise ValidationError(
            f"{path}: brak akceptacji dla ról: {', '.join(sorted(missing_roles))}."
        )

    forbidden = _contains_forbidden_term(card, forbidden_source_terms or [])
    if forbidden:
        raise ValidationError(f"{path}: treść zawiera termin źródłowy z listy zakazanej: {forbidden!r}.")

    candidate_text = " ".join(
        [card["title"], card["body"]] + questions + keywords
    )
    for passage_index, passage in enumerate(source_passages or []):
        if _has_shared_run_at_least(candidate_text, passage, max_shared_run):
            raise ValidationError(
                f"{path}: wykryto wspólny ciąg co najmniej {max_shared_run} słów "
                f"ze źródłem {passage_index}."
            )


def validate_pack_spec(spec: dict[str, Any]) -> None:
    for field in (
        "pack_id", "version", "release", "issued_at", "expires_at", "cards", "claims", "contradictions"
    ):
        if field not in spec:
            raise ValidationError(f"brak pola głównego {field!r}.")
    if not isinstance(spec["cards"], list) or not spec["cards"]:
        raise ValidationError("cards musi zawierać co najmniej jedną kartę.")
    if type(spec["version"]) is not int or spec["version"] < 1:
        raise ValidationError("version musi być dodatnią liczbą całkowitą.")
    if type(spec["release"]) is not int or spec["release"] < 1:
        raise ValidationError("release musi być dodatnią liczbą całkowitą.")
    if not re.fullmatch(r"[a-z0-9][a-z0-9._-]{0,95}", str(spec["pack_id"])):
        raise ValidationError("pack_id może zawierać małe litery ASCII, cyfry, kropkę, '_' i '-'.")
    if "demo_only" in spec and type(spec["demo_only"]) is not bool:
        raise ValidationError("demo_only musi być wartością logiczną.")
    issued = _parse_datetime(spec["issued_at"], "issued_at")
    expires = _parse_datetime(spec["expires_at"], "expires_at")
    if expires <= issued:
        raise ValidationError("expires_at musi być późniejsze od issued_at.")

    sources = spec.get("sources")
    if not isinstance(sources, list) or not sources:
        raise ValidationError("sources musi zawierać rejestr wewnętrzny źródeł i ich praw.")
    source_manifest: dict[str, dict[str, Any]] = {}
    allowed_rights = {"owner_confirmed", "public_domain", "synthetic_test"}
    for source_index, source in enumerate(sources):
        if not isinstance(source, dict):
            raise ValidationError(f"sources[{source_index}] musi być obiektem JSON.")
        source_id = source.get("source_id")
        if not isinstance(source_id, str) or not source_id.strip():
            raise ValidationError(f"sources[{source_index}].source_id jest wymagane.")
        if source_id in source_manifest:
            raise ValidationError(f"powtórzone source_id w rejestrze: {source_id!r}.")
        source_version = source.get("version")
        if (
            type(source_version) is not int
            or source_version < 1
            or not re.fullmatch(r"[0-9a-f]{64}", str(source.get("sha256", "")))
        ):
            raise ValidationError(f"sources[{source_index}]: wymagane są version i 64-znakowy sha256.")
        rights_status = source.get("rights_status")
        if not isinstance(rights_status, str) or rights_status not in allowed_rights:
            raise ValidationError(
                f"sources[{source_index}].rights_status musi być owner_confirmed, public_domain albo synthetic_test."
            )
        if rights_status == "synthetic_test" and not spec.get("demo_only"):
            raise ValidationError("synthetic_test może wystąpić wyłącznie w paczce demo_only.")
        source_manifest[source_id] = source

    claims = spec["claims"]
    if not isinstance(claims, list) or not claims:
        raise ValidationError("claims musi zawierać wewnętrzny rejestr twierdzeń.")
    claim_manifest: dict[str, dict[str, Any]] = {}
    for claim_index, claim in enumerate(claims):
        if not isinstance(claim, dict):
            raise ValidationError(f"claims[{claim_index}] musi być obiektem JSON.")
        claim_id = claim.get("claim_id")
        if not isinstance(claim_id, str) or not CLAIM_ID_RE.fullmatch(claim_id):
            raise ValidationError(f"claims[{claim_index}].claim_id jest niepoprawny.")
        if claim_id in claim_manifest:
            raise ValidationError(f"powtórzone claim_id: {claim_id!r}.")
        if type(claim.get("version")) is not int or claim["version"] < 1:
            raise ValidationError(f"claims[{claim_index}].version musi być dodatnią liczbą całkowitą.")
        if not isinstance(claim.get("text"), str) or not claim["text"].strip():
            raise ValidationError(f"claims[{claim_index}].text jest wymagane.")
        if not isinstance(claim.get("scope"), str) or not claim["scope"].strip():
            raise ValidationError(f"claims[{claim_index}].scope jest wymagane.")
        if not isinstance(claim.get("status"), str) or claim["status"] not in CLAIM_STATUSES:
            raise ValidationError(f"claims[{claim_index}].status jest nieobsługiwany.")
        claim_evidence = claim.get("evidence")
        if not isinstance(claim_evidence, list) or not claim_evidence:
            raise ValidationError(f"claims[{claim_index}].evidence musi mieć co najmniej jeden locator.")
        for evidence_index, item in enumerate(claim_evidence):
            if (
                not isinstance(item, dict)
                or not isinstance(item.get("source_id"), str)
                or not item["source_id"].strip()
                or type(item.get("source_version")) is not int
                or item["source_version"] < 1
                or not re.fullmatch(r"[0-9a-f]{64}", str(item.get("source_sha256", "")))
                or not isinstance(item.get("locator"), str)
                or not item["locator"].strip()
            ):
                raise ValidationError(
                    f"claims[{claim_index}].evidence[{evidence_index}] wymaga źródła, wersji, hasha i locatora."
                )
            source = source_manifest.get(item["source_id"])
            if source is None or item["source_version"] != source["version"] or item["source_sha256"] != source["sha256"]:
                raise ValidationError(
                    f"claims[{claim_index}].evidence[{evidence_index}] nie pasuje do rejestru źródeł."
                )
        claim_manifest[claim_id] = claim

    contradictions = spec["contradictions"]
    if not isinstance(contradictions, list):
        raise ValidationError("contradictions musi być listą, pustą gdy brak sprzeczności.")
    contradiction_ids: set[str] = set()
    blocked_claim_ids: set[str] = set()
    for contradiction_index, contradiction in enumerate(contradictions):
        if not isinstance(contradiction, dict):
            raise ValidationError(f"contradictions[{contradiction_index}] musi być obiektem JSON.")
        contradiction_id = contradiction.get("contradiction_id")
        linked_claims = contradiction.get("claim_ids")
        status = contradiction.get("status")
        if not isinstance(contradiction_id, str) or not CLAIM_ID_RE.fullmatch(contradiction_id):
            raise ValidationError(f"contradictions[{contradiction_index}].contradiction_id jest niepoprawny.")
        if contradiction_id in contradiction_ids:
            raise ValidationError(f"powtórzone contradiction_id: {contradiction_id!r}.")
        contradiction_ids.add(contradiction_id)
        if (
            not isinstance(linked_claims, list)
            or any(not isinstance(claim_id, str) for claim_id in linked_claims)
            or len(set(linked_claims)) < 2
            or any(claim_id not in claim_manifest for claim_id in linked_claims)
        ):
            raise ValidationError(
                f"contradictions[{contradiction_index}] musi wiązać co najmniej dwa znane claim_id."
            )
        if not isinstance(status, str) or status not in CONTRADICTION_STATUSES:
            raise ValidationError(f"contradictions[{contradiction_index}].status jest nieobsługiwany.")
        if status == "resolved":
            if (
                not isinstance(contradiction.get("resolution_note"), str)
                or not contradiction["resolution_note"].strip()
                or not isinstance(contradiction.get("resolved_by"), str)
                or not contradiction["resolved_by"].strip()
            ):
                raise ValidationError(
                    f"contradictions[{contradiction_index}]: resolved wymaga resolution_note i resolved_by."
                )
            _parse_datetime(contradiction.get("resolved_at"), f"contradictions[{contradiction_index}].resolved_at")
        else:
            blocked_claim_ids.update(linked_claims)

    forbidden_source_terms = spec.get("forbidden_source_terms", [])
    if not isinstance(forbidden_source_terms, list) or any(
        not isinstance(term, str) for term in forbidden_source_terms
    ):
        raise ValidationError("forbidden_source_terms musi być listą tekstów.")
    source_passages = spec.get("source_passages_for_similarity_check", [])
    if not isinstance(source_passages, list) or any(
        not isinstance(passage, str) for passage in source_passages
    ):
        raise ValidationError("source_passages_for_similarity_check musi być listą tekstów.")
    if any(len(tokens(passage)) > 50_000 for passage in source_passages):
        raise ValidationError(
            "Fragmenty do kontroli podobieństwa muszą być dzielone na porcje maks. 50 000 słów."
        )
    max_shared_run = spec.get("max_shared_run", 12)
    if type(max_shared_run) is not int or max_shared_run < 1:
        raise ValidationError("max_shared_run musi być dodatnią liczbą całkowitą.")

    seen = set()
    for index, card in enumerate(spec["cards"]):
        if not isinstance(card, dict):
            raise ValidationError(f"cards[{index}] musi być obiektem JSON.")
        card_id = card.get("card_id")
        if not isinstance(card_id, str) or not re.fullmatch(r"[a-z0-9][a-z0-9._-]{0,95}", card_id):
            raise ValidationError(f"cards[{index}].card_id: wymagany identyfikator z małych liter ASCII i cyfr.")
        if card_id in seen:
            raise ValidationError(f"powtórzone card_id: {card_id!r}.")
        seen.add(card_id)
        validate_card(
            card,
            index=index,
            forbidden_source_terms=forbidden_source_terms,
            source_passages=source_passages,
            source_manifest=source_manifest,
            claim_manifest=claim_manifest,
            blocked_claim_ids=blocked_claim_ids,
            max_shared_run=max_shared_run,
        )

    for collection_name in ("forms", "synonyms"):
        entries = spec.get(collection_name, [])
        if not isinstance(entries, list):
            raise ValidationError(f"{collection_name} musi być listą.")
        alias_key = "form" if collection_name == "forms" else "term"
        for index, item in enumerate(entries):
            if (
                not isinstance(item, dict)
                or not isinstance(item.get(alias_key), str)
                or not item[alias_key].strip()
                or not isinstance(item.get("lemma"), str)
                or not item["lemma"].strip()
            ):
                raise ValidationError(f"{collection_name}[{index}] wymaga tekstowego terminu i lemma.")

    if spec.get("urgent_rules"):
        raise ValidationError(
            "urgent_rules nie są obsługiwane w tym prototypie; nie można ich po cichu pominąć ani uznać braku za sygnał bezpieczeństwa."
        )
