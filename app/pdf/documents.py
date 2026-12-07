"""Open, save, and describe PDFs. Failures become short messages with no document text."""

from __future__ import annotations

import pymupdf

from app.errors import AppError
from app.formatutil import format_bytes

MAX_PDF_BYTES = 80 * 1024 * 1024
MAX_PAGES = 300


def open_pdf(data: bytes, password: str = "") -> pymupdf.Document:
    if not data:
        raise AppError("This file is empty.")
    if len(data) > MAX_PDF_BYTES:
        raise AppError(
            f"This PDF is {format_bytes(len(data))}, which is over the {format_bytes(MAX_PDF_BYTES)} limit. "
            "Review skips very large files so the app stays responsive."
        )
    if not data.lstrip().startswith(b"%PDF"):
        raise AppError("This file is not a valid PDF, or it is damaged and cannot be read.")
    try:
        doc = pymupdf.open(stream=data, filetype="pdf")
    except Exception as exc:
        raise AppError("This file is not a valid PDF, or it is damaged and cannot be read.") from exc
    if doc.needs_pass:
        authenticated = doc.authenticate(password) if password else 0
        if not authenticated:
            doc.close()
            raise AppError(
                "This PDF is password-protected. Enter the password. "
                "Review cannot open it without the password, and the file stays on this computer."
            )
    if doc.page_count < 1:
        doc.close()
        raise AppError("This PDF has no pages.")
    if doc.page_count > MAX_PAGES:
        count = doc.page_count
        doc.close()
        raise AppError(f"This PDF has {count} pages. Review works with up to {MAX_PAGES} pages at a time.")
    return doc


def save_pdf(doc: pymupdf.Document, **extra) -> bytes:
    return doc.tobytes(garbage=4, deflate=True, **extra)


def page_texts(data: bytes, password: str = "") -> list[str]:
    doc = open_pdf(data, password)
    try:
        return [page.get_text() for page in doc]
    finally:
        doc.close()


def describe_pdf(data: bytes, password: str = "") -> int:
    doc = open_pdf(data, password)
    try:
        return doc.page_count
    finally:
        doc.close()


def render_page_png(data: bytes, page_index: int, extra_rotation: int = 0, scale: float = 0.35) -> bytes:
    doc = open_pdf(data)
    try:
        if page_index < 0 or page_index >= doc.page_count:
            raise AppError("That page is not in the document.")
        page = doc[page_index]
        if extra_rotation:
            page.set_rotation((page.rotation + extra_rotation) % 360)
        matrix = pymupdf.Matrix(scale, scale)
        pixmap = page.get_pixmap(matrix=matrix, alpha=False)
        return pixmap.tobytes("png")
    except AppError:
        raise
    except Exception as exc:
        raise AppError(f"Page {page_index + 1} could not be previewed.") from exc
    finally:
        doc.close()
