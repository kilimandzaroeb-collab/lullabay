from __future__ import annotations

import re
import unicodedata

_TOKEN_RE = re.compile(r"[a-z0-9]+", re.IGNORECASE)
_POLISH_FOLD = str.maketrans({"ł": "l", "Ł": "l"})

# A small baseline only; a production release should generate/validate forms
# using the selected Polish morphology dictionary (e.g. Morfeusz2).
STOP_WORDS = frozenset(
    {
        "a",
        "aby",
        "albo",
        "ale",
        "bo",
        "by",
        "co",
        "czy",
        "do",
        "dla",
        "i",
        "jak",
        "jest",
        "mi",
        "na",
        "o",
        "od",
        "oraz",
        "po",
        "pod",
        "się",
        "w",
        "we",
        "z",
        "za",
        "ze",
    }
)


def fold_text(value: str) -> str:
    """Normalize Polish text for the pack's index while preserving display text."""
    value = unicodedata.normalize("NFKD", value.casefold().translate(_POLISH_FOLD))
    return "".join(char for char in value if not unicodedata.combining(char))


def tokens(value: str, *, remove_stop_words: bool = False) -> list[str]:
    normalized = fold_text(value)
    result = _TOKEN_RE.findall(normalized)
    if remove_stop_words:
        result = [token for token in result if token not in STOP_WORDS]
    return result


def fts_or_expression(words: list[str]) -> str:
    """Build a safe FTS5 expression from already tokenized plain words."""
    unique = list(dict.fromkeys(words))
    if not unique:
        return ""
    # Tokens are quoted even though the tokenizer already restricts their alphabet.
    return " OR ".join(f'"{word.replace(chr(34), chr(34) * 2)}"' for word in unique)
