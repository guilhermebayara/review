import pymupdf
import pytest

from app.errors import AppError
from app.formatutil import size_summary
from app.pdf.markdown_pdf import markdown_to_pdf
from app.pdf.operations import (
    _phrase_still_present,
    add_password,
    add_signature,
    compare_pdfs,
    fill_fields,
    list_fields,
    mark_pdf,
    merge_pdfs,
    redact_pdf,
    remove_password,
    reorder_pdf,
    split_pdf,
    strip_metadata,
)
from app.pdf.documents import open_pdf
from tests.helpers import pdf_with_labels, texts, tiny_png

SAMPLE = """# Hello Review

A paragraph with **bold** and *italic* words.

- alpha
- beta

```
line of code
```

See [Example](https://example.com) for more.
"""


def test_merge_keeps_order():
    merged = merge_pdfs([pdf_with_labels(["AlphaOne", "AlphaTwo"]), pdf_with_labels(["BetaOne"])])
    joined = "\n".join(texts(merged))
    assert joined.index("AlphaOne") < joined.index("AlphaTwo") < joined.index("BetaOne")
    assert len(texts(merged)) == 3


def test_merge_needs_two_files():
    with pytest.raises(AppError) as caught:
        merge_pdfs([pdf_with_labels(["Only"])])
    assert "at least two" in caught.value.message


def test_split_by_ranges():
    source = pdf_with_labels([f"P{number:02d}" for number in range(1, 11)])
    result = split_pdf(source, "1-3, 6, 8-10")
    found = [text.strip() for text in texts(result)]
    assert found == ["P01", "P02", "P03", "P06", "P08", "P09", "P10"]


def test_split_bad_range_does_not_crash():
    source = pdf_with_labels(["P01"])
    with pytest.raises(AppError) as caught:
        split_pdf(source, "3-1")
    assert "3-1 is not valid" in caught.value.message


def test_reorder_and_remove():
    source = pdf_with_labels(["A", "B", "C", "D"])
    result = reorder_pdf(source, [3, 1, 4])
    assert [text.strip() for text in texts(result)] == ["C", "A", "D"]


def test_reorder_rotates_page():
    source = pdf_with_labels(["Upright"])
    result = reorder_pdf(source, [1], {1: 90})
    doc = pymupdf.open(stream=result, filetype="pdf")
    try:
        assert doc[0].rotation == 90
    finally:
        doc.close()


def test_markdown_sample_makes_non_empty_pdf():
    pdf = markdown_to_pdf(SAMPLE)
    assert pdf.startswith(b"%PDF")
    assert len(pdf) > 500
    extracted = "\n".join(texts(pdf))
    for word in ("Hello Review", "bold", "italic", "alpha", "line of code", "Example", "https://example.com"):
        assert word in extracted


def test_empty_markdown_is_rejected():
    with pytest.raises(AppError) as caught:
        markdown_to_pdf("   \n")
    assert "Enter some Markdown" in caught.value.message


def test_invalid_pdf_message():
    with pytest.raises(AppError) as caught:
        open_pdf(b"this is not a pdf")
    assert "not a valid PDF" in caught.value.message


def test_password_round_trip_and_metadata():
    original = pdf_with_labels(["SecretPage"])
    doc = pymupdf.open(stream=original, filetype="pdf")
    doc.set_metadata({"author": "Secret Author"})
    original = doc.tobytes()
    doc.close()
    locked = add_password(original, "", "user-secret", "")
    with pytest.raises(AppError) as caught:
        open_pdf(locked, "")
    assert "password-protected" in caught.value.message
    doc = open_pdf(locked, "user-secret")
    try:
        assert "SecretPage" in doc[0].get_text()
    finally:
        doc.close()
    unlocked = remove_password(locked, "user-secret")
    assert "SecretPage" in "\n".join(texts(unlocked))
    cleared = strip_metadata(original, "")
    meta = pymupdf.open(stream=cleared, filetype="pdf")
    try:
        author = str((meta.metadata or {}).get("author", ""))
    finally:
        meta.close()
    assert "Secret Author" not in author


def test_redact_removes_phrase_and_fails_if_it_remains():
    source = pdf_with_labels(["Token SECRET remains here"])
    result = redact_pdf(source, "SECRET", "")
    assert "SECRET" not in "\n".join(texts(result)).upper()
    assert _phrase_still_present(source, "SECRET") is True
    with pytest.raises(AppError) as missing:
        redact_pdf(source, "not-in-file", "")
    assert "not found" in missing.value.message


def test_redact_fails_loudly_when_phrase_survives(monkeypatch):
    source = pdf_with_labels(["SECRET"])

    def noop(self, *args, **kwargs):
        return 0

    monkeypatch.setattr(pymupdf.Page, "apply_redactions", noop)
    with pytest.raises(AppError) as caught:
        redact_pdf(source, "SECRET", "")
    assert "still present" in caught.value.message


def test_redact_box_removes_text():
    source = pdf_with_labels(["BoxTarget"])
    doc = pymupdf.open(stream=source, filetype="pdf")
    rect = doc[0].search_for("BoxTarget")[0]
    doc.close()
    result = redact_pdf(source, "", f"1 {rect.x0} {rect.y0} {rect.x1} {rect.y1}")
    assert "BoxTarget" not in "\n".join(texts(result))


def test_compare_finds_text_change():
    first = pdf_with_labels(["same words"])
    second = pdf_with_labels(["same WORDS changed"])
    pages = compare_pdfs(first, second)
    assert "changed" in pages[0]["diff"]
    assert pages[0]["png"].startswith(b"\x89PNG")


def test_mark_text_stamp_and_numbers():
    source = pdf_with_labels(["Body"])
    marked, _note = mark_pdf(source, "text", "AddedNote", "")
    assert "AddedNote" in "\n".join(texts(marked))
    stamped, _note = mark_pdf(source, "stamp", "STAMPED", "1")
    assert "STAMPED" in "\n".join(texts(stamped))
    numbered, _note = mark_pdf(source, "numbers", "Folio {n}", "")
    assert "Folio 1" in "\n".join(texts(numbered))


def test_form_fill_and_signature():
    doc = pymupdf.open()
    page = doc.new_page()
    widget = pymupdf.Widget()
    widget.field_name = "full_name"
    widget.field_type = pymupdf.PDF_WIDGET_TYPE_TEXT
    widget.rect = pymupdf.Rect(72, 72, 320, 100)
    widget.field_value = ""
    page.add_widget(widget)
    raw = doc.tobytes()
    doc.close()
    fields = list_fields(raw)
    assert fields[0]["name"] == "full_name"
    filled = fill_fields(raw, {"full_name": "Ada"})
    again = list_fields(filled)
    assert again[0]["value"] == "Ada"
    signed = add_signature(raw, tiny_png(), 1)
    check = pymupdf.open(stream=signed, filetype="pdf")
    try:
        assert check[0].get_images()
    finally:
        check.close()


def test_size_summary_does_not_claim_a_reduction():
    assert "not smaller" in size_summary(100, 120)
    assert "is smaller by" in size_summary(120, 100)
    assert "did not change" in size_summary(80, 80)
