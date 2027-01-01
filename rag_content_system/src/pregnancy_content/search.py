from __future__ import annotations

import json
import sqlite3
from pathlib import Path
from typing import Any

from .normalization import fold_text, fts_or_expression, tokens


class PackReadError(RuntimeError):
    pass


def _expand_query_terms(connection: sqlite3.Connection, query_tokens: list[str]) -> list[str]:
    expanded = set(query_tokens)
    for token in query_tokens:
        rows = connection.execute(
            """SELECT lemma_norm FROM forms WHERE form_norm = ?
               UNION SELECT lemma_norm FROM forms WHERE lemma_norm = ?
               UNION SELECT lemma_norm FROM synonyms WHERE term_norm = ?
               UNION SELECT lemma_norm FROM synonyms WHERE lemma_norm = ?""",
            (token, token, token, token),
        ).fetchall()
        lemmas = {row[0] for row in rows}
        expanded.update(lemmas)
        if lemmas:
            placeholders = ",".join("?" for _ in lemmas)
            aliases = connection.execute(
                f"""SELECT form_norm FROM forms WHERE lemma_norm IN ({placeholders})
                    UNION SELECT term_norm FROM synonyms WHERE lemma_norm IN ({placeholders})""",
                tuple(lemmas) + tuple(lemmas),
            ).fetchall()
            expanded.update(row[0] for row in aliases)
    return sorted(expanded)


def read_pack_metadata(connection: sqlite3.Connection) -> dict[str, Any]:
    try:
        rows = connection.execute("SELECT key, value FROM pack_meta").fetchall()
    except sqlite3.OperationalError as error:
        raise PackReadError("Nie znaleziono metadanych paczki; plik nie jest obsługiwanym pakietem.") from error
    try:
        return {key: json.loads(value) for key, value in rows}
    except (TypeError, json.JSONDecodeError) as error:
        raise PackReadError("Metadane paczki są uszkodzone.") from error


def search_pack(
    pack_path: str | Path,
    question: str,
    *,
    gestational_week: int | None = None,
    limit: int = 5,
) -> dict[str, Any]:
    """Search an already downloaded pack locally; never invokes a model or network."""
    if not isinstance(question, str):
        raise TypeError("question musi być tekstem.")
    if gestational_week is not None and not 1 <= gestational_week <= 42:
        raise ValueError("gestational_week musi mieścić się w zakresie 1–42 albo być None.")
    if not 1 <= limit <= 10:
        raise ValueError("limit musi mieścić się w zakresie 1–10.")
    path = Path(pack_path).expanduser().resolve()
    if not path.is_file():
        raise FileNotFoundError(f"Nie znaleziono lokalnej paczki: {path}")

    connection = sqlite3.connect(f"{path.as_uri()}?mode=ro", uri=True)
    connection.row_factory = sqlite3.Row
    try:
        metadata = read_pack_metadata(connection)
        raw_tokens = tokens(fold_text(question), remove_stop_words=True)
        query_tokens = _expand_query_terms(connection, raw_tokens)
        expression = fts_or_expression(query_tokens)
        if not expression:
            return {
                "status": "no_match",
                "items": [],
                "topics": _available_topics(connection),
                "pack": _public_pack_info(metadata),
            }

        sql = """SELECT c.card_id, c.title, c.topic, c.body,
                        c.week_from, c.week_to, bm25(card_fts, 0.0, 4.0, 2.0, 1.0, 3.0, 2.0, 0.75) AS score
                 FROM card_fts
                 JOIN cards AS c ON c.card_id = card_fts.card_id
                 WHERE card_fts MATCH ?"""
        params: list[Any] = [expression]
        if gestational_week is not None:
            sql += " AND (c.week_from IS NULL OR (c.week_from <= ? AND c.week_to >= ?))"
            params.extend([gestational_week, gestational_week])
        sql += " ORDER BY score ASC, c.card_id ASC LIMIT ?"
        params.append(limit)
        rows = connection.execute(sql, params).fetchall()
        items = [
            {
                "card_id": row["card_id"],
                "title": row["title"],
                "topic": row["topic"],
                "body": row["body"],
                "week_from": row["week_from"],
                "week_to": row["week_to"],
            }
            for row in rows
        ]
        return {
            "status": "suggestions" if items else "no_match",
            "items": items,
            "topics": _available_topics(connection),
            "pack": _public_pack_info(metadata),
        }
    except sqlite3.OperationalError as error:
        raise PackReadError("Nie można odczytać paczki lub indeksu FTS5.") from error
    finally:
        connection.close()


def _available_topics(connection: sqlite3.Connection) -> list[str]:
    return [row[0] for row in connection.execute("SELECT DISTINCT topic FROM cards ORDER BY topic")]


def _public_pack_info(metadata: dict[str, Any]) -> dict[str, Any]:
    """Expose only safe version info; do not leak source or review metadata."""
    allowed = ("pack_id", "version", "release", "issued_at", "expires_at", "demo_only")
    return {key: metadata[key] for key in allowed if key in metadata}
