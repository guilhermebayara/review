"""Merge, split, reorder, marks, redaction, compare, forms, and passwords."""

from __future__ import annotations

import pymupdf

from app.errors import AppError
from app.pdf.documents import open_pdf, save_pdf
from app.pdf.ranges import parse_ranges, parse_rects

MARK_MODES = {"text", "stamp", "watermark", "numbers"}


def merge_pdfs(documents: list[bytes], password: str = "") -> bytes:
    if len(documents) < 2:
        raise AppError("Choose at least two PDFs to merge.")
    if len(documents) > 15:
        raise AppError("Merge up to 15 PDFs at a time.")
    out = pymupdf.open()
    try:
        for index, data in enumerate(documents, start=1):
            src = open_pdf(data, password)
            try:
                out.insert_pdf(src)
            except AppError:
                raise
            except Exception as exc:
                raise AppError(f"File {index} has a page that could not be read, so nothing was saved.") from exc
            finally:
                src.close()
        if out.page_count < 1:
            raise AppError("The merged PDF would have no pages.")
        return save_pdf(out)
    finally:
        out.close()


def split_pdf(data: bytes, ranges: str, password: str = "") -> bytes:
    src = open_pdf(data, password)
    try:
        indexes = parse_ranges(ranges, src.page_count)
        out = pymupdf.open()
        try:
            for index in indexes:
                try:
                    out.insert_pdf(src, from_page=index, to_page=index)
                except Exception as exc:
                    raise AppError(f"Page {index + 1} could not be read, so nothing was saved.") from exc
            return save_pdf(out)
        finally:
            out.close()
    finally:
        src.close()


def reorder_pdf(data: bytes, order: list[int], rotations: dict[int, int] | None = None, password: str = "") -> bytes:
    """order is 1-based source page numbers. rotations are extra degrees (multiples of 90)."""
    if not order:
        raise AppError("Keep at least one page.")
    src = open_pdf(data, password)
    try:
        seen: set[int] = set()
        for number in order:
            if not isinstance(number, int) or number < 1 or number > src.page_count:
                raise AppError(f"Page {number} is outside this document, which has {src.page_count} pages.")
            if number in seen:
                raise AppError(f"Page {number} is listed more than once.")
            seen.add(number)
        out = pymupdf.open()
        try:
            turns = rotations or {}
            for number in order:
                index = number - 1
                try:
                    out.insert_pdf(src, from_page=index, to_page=index)
                except Exception as exc:
                    raise AppError(f"Page {number} could not be read, so nothing was saved.") from exc
                extra = int(turns.get(number, 0)) % 360
                if extra:
                    if extra not in {90, 180, 270}:
                        raise AppError("Rotation must be 90, 180, or 270 degrees.")
                    page = out[-1]
                    page.set_rotation((page.rotation + extra) % 360)
            return save_pdf(out)
        finally:
            out.close()
    finally:
        src.close()


def _selected_indexes(page_count: int, ranges: str) -> list[int]:
    if not ranges.strip() or ranges.strip().lower() == "all":
        return list(range(page_count))
    return parse_ranges(ranges, page_count)


def mark_pdf(data: bytes, mode: str, text: str, ranges: str, password: str = "") -> tuple[bytes, str]:
    if mode not in MARK_MODES:
        raise AppError("Choose text, a stamp, a watermark, or page numbers.")
    label = text.strip()
    if mode != "numbers" and not label:
        raise AppError("Enter the text to add.")
    if len(label) > 200:
        raise AppError("Use 200 characters or fewer.")
    src = open_pdf(data, password)
    note = ""
    try:
        indexes = _selected_indexes(src.page_count, ranges)
        for number, index in enumerate(indexes, start=1):
            page = src[index]
            if mode == "text":
                unused = page.insert_textbox(
                    pymupdf.Rect(72, 64, page.rect.width - 72, 160),
                    label,
                    fontsize=14,
                    fontname="helv",
                    color=(0, 0, 0),
                    overlay=True,
                )
                if isinstance(unused, str) and unused.strip():
                    note = "Some text did not fit on the page."
            elif mode == "stamp":
                rect = pymupdf.Rect(page.rect.width - 210, 36, page.rect.width - 36, 84)
                page.draw_rect(rect, color=(0.65, 0.1, 0.1), width=1.5)
                page.insert_textbox(rect, label, fontsize=12, fontname="helv", color=(0.65, 0.1, 0.1), align=pymupdf.TEXT_ALIGN_CENTER)
            elif mode == "watermark":
                page.insert_textbox(
                    page.rect,
                    label,
                    fontsize=48,
                    fontname="helv",
                    color=(0.75, 0.75, 0.75),
                    align=pymupdf.TEXT_ALIGN_CENTER,
                    rotate=45,
                    overlay=True,
                )
            else:
                rendered = (label or "Page {n}").replace("{n}", str(index + 1))
                page.insert_text(
                    (page.rect.width - 72 - 6 * len(rendered), page.rect.height - 36),
                    rendered,
                    fontsize=11,
                    fontname="helv",
                    color=(0.2, 0.2, 0.2),
                )
                _ = number
        return save_pdf(src), note
    finally:
        src.close()


def _phrase_still_present(data: bytes, phrase: str) -> bool:
    needle = phrase.strip().lower()
    if not needle:
        return False
    doc = pymupdf.open(stream=data, filetype="pdf")
    try:
        text = "\n".join(page.get_text() for page in doc)
        meta = " ".join(str(value) for value in (doc.metadata or {}).values())
    finally:
        doc.close()
    return needle in text.lower() or needle in meta.lower()


def redact_pdf(data: bytes, phrase: str, rects_text: str, password: str = "") -> bytes:
    needle = phrase.strip()
    src = open_pdf(data, password)
    try:
        rects = parse_rects(rects_text, src.page_count)
        if not needle and not rects:
            raise AppError("Enter a phrase to remove, or give at least one box.")
        found = False
        for page in src:
            added = False
            if needle:
                for hit in page.search_for(needle):
                    page.add_redact_annot(hit, fill=(0, 0, 0))
                    found = True
                    added = True
            for page_no, x0, y0, x1, y1 in rects:
                if page_no == page.number + 1:
                    box = pymupdf.Rect(x0, y0, x1, y1) & page.rect
                    if box.is_empty:
                        raise AppError(f"The box on page {page_no} is outside the page.")
                    page.add_redact_annot(box, fill=(0, 0, 0))
                    added = True
            if added:
                page.apply_redactions()
        if needle and not found and not rects:
            raise AppError("That phrase was not found, so nothing was saved.")
        src.set_metadata({})
        src.del_xml_metadata()
        result = save_pdf(src)
    finally:
        src.close()
    if needle and _phrase_still_present(result, needle):
        raise AppError("That phrase is still present after redaction, so Review did not save the file.")
    return result


def compare_pdfs(first: bytes, second: bytes, password_first: str = "", password_second: str = "") -> list[dict]:
    import difflib

    left = open_pdf(first, password_first)
    right = open_pdf(second, password_second)
    pages: list[dict] = []
    overlays = 0
    try:
        count = max(left.page_count, right.page_count)
        for index in range(count):
            item: dict = {"page": index + 1, "diff": "", "png": b"", "note": ""}
            if index >= left.page_count:
                item["note"] = "This page exists only in the second PDF."
                item["diff"] = right[index].get_text()
            elif index >= right.page_count:
                item["note"] = "This page exists only in the first PDF."
                item["diff"] = left[index].get_text()
            else:
                text_a = left[index].get_text().splitlines()
                text_b = right[index].get_text().splitlines()
                diff = "\n".join(
                    difflib.unified_diff(text_a, text_b, fromfile="First", tofile="Second", lineterm="")
                )
                item["diff"] = diff or "No text changes on this page."
                changed = bool(diff)
                if changed and overlays < 30:
                    item["png"] = _overlay(left[index], right[index])
                    overlays += 1
                elif changed:
                    item["note"] = "Image highlights stop after 30 pages. The text comparison is above."
            pages.append(item)
        return pages
    finally:
        left.close()
        right.close()


def _overlay(page_a, page_b) -> bytes:
    width = 360
    scale_a = width / max(page_a.rect.width, 1)
    scale_b = width / max(page_b.rect.width, 1)
    pix_a = page_a.get_pixmap(matrix=pymupdf.Matrix(scale_a, scale_a), alpha=False)
    pix_b = page_b.get_pixmap(matrix=pymupdf.Matrix(scale_b, scale_b), alpha=False)
    if pix_a.width != pix_b.width or pix_a.height != pix_b.height or pix_a.n != pix_b.n:
        return pix_b.tobytes("png")
    samples = bytearray(pix_b.samples)
    source = pix_a.samples
    step = pix_a.n
    for offset in range(0, len(samples) - step + 1, step):
        if source[offset : offset + 3] != samples[offset : offset + 3]:
            samples[offset : offset + 3] = b"\xdc\x1e\x1e"
    highlighted = pymupdf.Pixmap(pymupdf.csRGB, pix_b.width, pix_b.height, bytes(samples), 0)
    return highlighted.tobytes("png")


def list_fields(data: bytes, password: str = "") -> list[dict[str, str]]:
    doc = open_pdf(data, password)
    try:
        fields: list[dict[str, str]] = []
        for page in doc:
            for widget in page.widgets() or []:
                fields.append(
                    {
                        "name": widget.field_name or "",
                        "value": widget.field_value or "",
                        "type": str(widget.field_type_string or widget.field_type),
                    }
                )
        return fields
    finally:
        doc.close()


def fill_fields(data: bytes, values: dict[str, str], password: str = "") -> bytes:
    if not values:
        raise AppError("Enter a value for at least one field.")
    doc = open_pdf(data, password)
    try:
        matched = 0
        for page in doc:
            for widget in page.widgets() or []:
                name = widget.field_name or ""
                if name in values:
                    widget.field_value = values[name]
                    widget.update()
                    matched += 1
        if matched == 0:
            raise AppError("None of those field names are in this PDF.")
        return save_pdf(doc)
    finally:
        doc.close()


def add_signature(data: bytes, image: bytes, page_number: int, password: str = "") -> bytes:
    if not image:
        raise AppError("Draw a signature or choose a PNG image.")
    doc = open_pdf(data, password)
    try:
        if page_number < 1 or page_number > doc.page_count:
            raise AppError(f"Page {page_number} is outside this document, which has {doc.page_count} pages.")
        page = doc[page_number - 1]
        rect = pymupdf.Rect(page.rect.width - 230, page.rect.height - 130, page.rect.width - 36, page.rect.height - 36)
        try:
            page.insert_image(rect, stream=image, keep_proportion=True)
        except Exception as exc:
            raise AppError("That image could not be placed. Use a PNG or JPEG.") from exc
        return save_pdf(doc)
    finally:
        doc.close()


def add_password(data: bytes, current: str, user_password: str, owner_password: str) -> bytes:
    if len(user_password) < 1:
        raise AppError("Enter the new password to add.")
    doc = open_pdf(data, current)
    try:
        owner = owner_password or user_password
        return doc.tobytes(
            garbage=4,
            deflate=True,
            encryption=pymupdf.PDF_ENCRYPT_AES_256,
            user_pw=user_password,
            owner_pw=owner,
        )
    finally:
        doc.close()


def remove_password(data: bytes, current: str) -> bytes:
    if not data.lstrip().startswith(b"%PDF"):
        raise AppError("This file is not a valid PDF, or it is damaged and cannot be read.")
    try:
        doc = pymupdf.open(stream=data, filetype="pdf")
    except Exception as exc:
        raise AppError("This file is not a valid PDF, or it is damaged and cannot be read.") from exc
    try:
        if not doc.needs_pass:
            raise AppError("This PDF does not have an open password. Nothing was saved.")
        if not current or not doc.authenticate(current):
            raise AppError("The current password is not correct, so the file was not changed.")
        return save_pdf(doc)
    finally:
        doc.close()


def strip_metadata(data: bytes, password: str = "") -> bytes:
    doc = open_pdf(data, password)
    try:
        doc.set_metadata({})
        doc.del_xml_metadata()
        return save_pdf(doc)
    finally:
        doc.close()
