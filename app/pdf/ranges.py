"""Page range text such as '1-3, 6, 8-10'. Numbers are 1-based and inclusive."""

from app.errors import AppError


def _page_word(count: int) -> str:
    return "page" if count == 1 else "pages"


def parse_ranges(text: str, page_count: int) -> list[int]:
    """Return 0-based page indexes in the order typed. Duplicates are kept."""
    raw = text.strip()
    if not raw:
        raise AppError("Enter pages or ranges, such as 1-3, 6, 8-10.")
    if page_count < 1:
        raise AppError("This PDF has no pages to split.")
    indexes: list[int] = []
    for part in raw.split(","):
        token = part.strip()
        if not token:
            raise AppError("There is an empty entry in the page list. Remove the extra comma.")
        if token.isdigit():
            indexes.append(_one_page(int(token), page_count))
            continue
        ends = token.split("-", 1)
        if len(ends) != 2 or not ends[0].strip().isdigit() or not ends[1].strip().isdigit():
            raise AppError(f'"{token}" is not a page or a range. Use a page like 6 or a range like 8-10.')
        start = int(ends[0].strip())
        end = int(ends[1].strip())
        if start < 1 or end < 1:
            raise AppError("Page numbers start at 1.")
        if start > end:
            raise AppError(f"A range must go from a lower page to a higher page. {start}-{end} is not valid.")
        if start > page_count or end > page_count:
            bad = start if start > page_count else end
            raise AppError(
                f"Page {bad} is outside this document, which has {page_count} {_page_word(page_count)}."
            )
        for number in range(start, end + 1):
            indexes.append(number - 1)
    if not indexes:
        raise AppError("Choose at least one page.")
    return indexes


def _one_page(number: int, page_count: int) -> int:
    if number < 1:
        raise AppError("Page numbers start at 1.")
    if number > page_count:
        raise AppError(
            f"Page {number} is outside this document, which has {page_count} {_page_word(page_count)}."
        )
    return number - 1


def parse_order(text: str, page_count: int) -> list[int]:
    """1-based page numbers, each used at most once."""
    raw = text.strip()
    if not raw:
        raise AppError("Keep at least one page.")
    pages: list[int] = []
    seen: set[int] = set()
    for part in raw.split(","):
        token = part.strip()
        if not token.isdigit():
            raise AppError(f'"{token}" is not a page number.')
        number = int(token)
        if number < 1 or number > page_count:
            raise AppError(
                f"Page {number} is outside this document, which has {page_count} {_page_word(page_count)}."
            )
        if number in seen:
            raise AppError(f"Page {number} is listed more than once.")
        seen.add(number)
        pages.append(number)
    return pages


def parse_rects(text: str, page_count: int) -> list[tuple[int, float, float, float, float]]:
    """Lines of 'page x0 y0 x1 y1' in PDF points, origin at the top left."""
    rects: list[tuple[int, float, float, float, float]] = []
    for line in text.splitlines():
        token = line.strip()
        if not token:
            continue
        parts = token.replace(",", " ").split()
        if len(parts) != 5:
            raise AppError("Each box needs five values: page x0 y0 x1 y1.")
        try:
            page = int(parts[0])
            x0, y0, x1, y1 = (float(part) for part in parts[1:])
        except ValueError as exc:
            raise AppError("A box has a value that is not a number. Use: page x0 y0 x1 y1.") from exc
        if page < 1 or page > page_count:
            raise AppError(
                f"Box page {page} is outside this document, which has {page_count} {_page_word(page_count)}."
            )
        if x1 < x0 or y1 < y0:
            raise AppError("A box must start at its top-left and end at its bottom-right.")
        if (x1 - x0) < 1 or (y1 - y0) < 1:
            raise AppError("That box is too small to apply.")
        rects.append((page, x0, y0, x1, y1))
    return rects
