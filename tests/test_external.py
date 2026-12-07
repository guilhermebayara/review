import shutil
import zipfile
from io import BytesIO
from xml.sax.saxutils import escape

import pymupdf
import pytest

from app.pdf.external import compress_pdf, convert_office, ocr_pdf
from tests.helpers import texts


def _large_pdf() -> bytes:
    doc = pymupdf.open()
    page = doc.new_page()
    samples = bytearray(900 * 900 * 3)
    for index in range(0, len(samples), 3):
        samples[index] = (index // 3) % 251
        samples[index + 1] = (index // 9) % 251
        samples[index + 2] = 40
    image = pymupdf.Pixmap(pymupdf.csRGB, 900, 900, bytes(samples), 0)
    page.insert_image(page.rect, pixmap=image)
    data = doc.tobytes(deflate=False)
    doc.close()
    return data


def test_compress_reports_both_sizes(tmp_path):
    if not shutil.which("gs"):
        pytest.skip("Ghostscript is not installed")
    original = _large_pdf()
    result, summary = compress_pdf(original, "screen", "", tmp_path)
    assert result.startswith(b"%PDF")
    assert "Original size" in summary
    assert "New file" in summary
    if len(result) < len(original):
        assert "is smaller by" in summary
    elif len(result) > len(original):
        assert "not smaller" in summary
    else:
        assert "did not change" in summary
    assert texts(result)


def test_ocr_image_only_page(tmp_path):
    if not shutil.which("ocrmypdf") or not shutil.which("tesseract"):
        pytest.skip("ocrmypdf or tesseract is not installed")
    src = pymupdf.open()
    page = src.new_page(width=500, height=200)
    page.insert_text((40, 80), "HELLO", fontsize=48, fontname="helv")
    pix = page.get_pixmap(matrix=pymupdf.Matrix(2, 2), alpha=False)
    out = pymupdf.open()
    image_page = out.new_page(width=500, height=200)
    image_page.insert_image(image_page.rect, pixmap=pix)
    raw = out.tobytes()
    src.close()
    out.close()
    result = ocr_pdf(raw, "eng", "", tmp_path)
    assert "HELLO" in "\n".join(texts(result)).upper()


def _docx(word: str) -> bytes:
    document = f"""<?xml version="1.0" encoding="UTF-8"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:body><w:p><w:r><w:t>{escape(word)}</w:t></w:r></w:p></w:body>
</w:document>"""
    content_types = """<?xml version="1.0" encoding="UTF-8"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
</Types>"""
    rels = """<?xml version="1.0" encoding="UTF-8"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
</Relationships>"""
    buffer = BytesIO()
    with zipfile.ZipFile(buffer, "w") as archive:
        archive.writestr("[Content_Types].xml", content_types)
        archive.writestr("_rels/.rels", rels)
        archive.writestr("word/document.xml", document)
    return buffer.getvalue()


def test_office_docx_to_pdf_and_back(tmp_path):
    if not (shutil.which("soffice") or shutil.which("libreoffice")):
        pytest.skip("LibreOffice is not installed")
    pdf, kind = convert_office(_docx("OfficeWord"), "note.docx", "pdf", tmp_path / "to-pdf")
    assert kind == "pdf"
    assert "OfficeWord" in "\n".join(texts(pdf))
    docx, kind = convert_office(pdf, "note.pdf", "docx", tmp_path / "to-docx")
    assert kind == "docx"
    with zipfile.ZipFile(BytesIO(docx)) as archive:
        xml = archive.read("word/document.xml").decode("utf-8", errors="replace")
    assert "OfficeWord" in xml
