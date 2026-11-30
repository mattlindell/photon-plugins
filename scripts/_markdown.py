from __future__ import annotations

import re

FENCE = re.compile(r"^\s*(```|~~~)")
FRONTMATTER = re.compile(r"^---\n(.*?)\n---", re.DOTALL)
NOT_A_KEY = (" ", "\t", "#", "-")


def unfenced_lines(text: str) -> list[tuple[int, str]]:
    """Lines outside fenced code blocks, as (1-based lineno, line)."""
    out: list[tuple[int, str]] = []
    in_fence = False
    for lineno, line in enumerate(text.splitlines(), 1):
        if FENCE.match(line):
            in_fence = not in_fence
            continue
        if not in_fence:
            out.append((lineno, line))
    return out


def frontmatter_keys(text: str) -> list[str]:
    return list(frontmatter_scalars(text))


def frontmatter_scalars(text: str | None) -> dict[str, str]:
    if not text:
        return {}
    match = FRONTMATTER.match(text)
    if not match:
        return {}
    fields: dict[str, str] = {}
    for line in match.group(1).splitlines():
        if ":" in line and not line.startswith(NOT_A_KEY):
            key, _, value = line.partition(":")
            fields[key.strip()] = value.strip().strip("\"'")
    return fields


Lines = list[tuple[int, str]]


def cells(line: str) -> list[str]:
    """A pipe-table row's cells, trimmed of whitespace and enclosing backticks."""
    return [c.strip().strip("`").strip() for c in line.strip().strip("|").split("|")]


def section(text: str, heading: str) -> Lines | None:
    """Unfenced lines under `heading`, up to the next H1 or H2."""
    lines = unfenced_lines(text)
    for i, (_, line) in enumerate(lines):
        if line.rstrip() == heading:
            body = lines[i + 1 :]
            end = next(
                (j for j, (_, ln) in enumerate(body) if ln.startswith(("# ", "## "))),
                len(body),
            )
            return body[:end]
    return None


def first_table(body: Lines) -> tuple[int, list[str], list[tuple[int, list[str]]]] | None:
    """The first pipe table in `body`: header line, header cells, and data rows."""
    start = next((i for i, (_, ln) in enumerate(body) if ln.lstrip().startswith("|")), None)
    if start is None:
        return None
    block: Lines = []
    for lineno, line in body[start:]:
        if not line.lstrip().startswith("|"):
            break
        block.append((lineno, line))
    header_line, header = block[0]
    rows = [(lineno, cells(line)) for lineno, line in block[2:]]  # skip header and separator
    return header_line, cells(header), rows
