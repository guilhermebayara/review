"""Byte sizes and compression wording. The wording does not claim a reduction that did not happen."""


def format_bytes(size: int) -> str:
    if size < 0:
        size = 0
    if size < 1024:
        return f"{size} B"
    value = size / 1024
    unit = "KB"
    if value >= 1024:
        value /= 1024
        unit = "MB"
    if value >= 1024:
        value /= 1024
        unit = "GB"
    text = f"{value:.0f}" if value >= 10 else f"{value:.1f}"
    return f"{text} {unit}"


def size_summary(original: int, new_size: int) -> str:
    before = format_bytes(original)
    after = format_bytes(new_size)
    if new_size < original:
        saved = format_bytes(original - new_size)
        outcome = f"The new file is smaller by {saved}."
    elif new_size > original:
        outcome = "The new file is not smaller."
    else:
        outcome = "The size did not change."
    return (
        f"Original size {before}. New file {after}. {outcome} "
        "Compression depends on the PDF content. Images that are already compressed often do not shrink. "
        "A new copy was saved. The original was not changed."
    )
