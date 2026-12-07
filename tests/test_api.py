from fastapi.testclient import TestClient

from app.main import app
from app.pdf.external import missing_tool_message
from app.storage import data_root
from tests.helpers import pdf_with_labels


def test_missing_tool_instructions():
    text = missing_tool_message("ghostscript")
    assert "brew install ghostscript" in text
    assert "sudo apt install ghostscript" in text
    office = missing_tool_message("libreoffice")
    assert "brew install --cask libreoffice" in office
    assert "libreoffice-writer" in office


def test_merge_download_is_wiped():
    client = TestClient(app)
    first = pdf_with_labels(["AlphaOne"])
    second = pdf_with_labels(["BetaOne"])
    preview = client.post(
        "/merge/preview",
        files=[
            ("files", ("a.pdf", first, "application/pdf")),
            ("files", ("b.pdf", second, "application/pdf")),
        ],
    )
    assert preview.status_code == 200
    assert "a.pdf" in preview.text
    assert "1 page" in preview.text
    exported = client.post("/merge/export", data={"work_id": _work_id(preview.text)})
    assert "Download merged.pdf" in exported.text
    job = exported.text.split("/download/")[1].split('"')[0]
    downloaded = client.get(f"/download/{job}")
    assert downloaded.status_code == 200
    assert downloaded.content.startswith(b"%PDF")
    assert "AlphaOne" in "\n".join(__import__("tests.helpers", fromlist=["texts"]).texts(downloaded.content))
    again = client.get(f"/download/{job}")
    assert again.status_code == 404
    assert not (data_root() / "jobs").exists() or job not in str(list(data_root().rglob("*")))


def test_invalid_upload_message():
    client = TestClient(app)
    response = client.post("/split", data={"ranges": "1"}, files={"file": ("bad.pdf", b"hello", "application/pdf")})
    assert "not a valid PDF" in response.text


def test_clear_session():
    client = TestClient(app)
    client.post("/merge/preview", files=[("files", ("a.pdf", pdf_with_labels(["A"]), "application/pdf")), ("files", ("b.pdf", pdf_with_labels(["B"]), "application/pdf"))])
    cleared = client.post("/session/clear")
    assert "deleted" in cleared.text


def test_reorder_preview_thumbnail_and_export():
    client = TestClient(app)
    preview = client.post(
        "/reorder/preview",
        files={"file": ("pages.pdf", pdf_with_labels(["A", "B", "C"]), "application/pdf")},
    )
    assert "Preview of original page 1" in preview.text
    assert "3 pages" in preview.text
    image_src = preview.text.split('src="')[1].split('"')[0]
    image = client.get(image_src)
    assert image.status_code == 200
    assert image.content.startswith(b"\x89PNG")
    work_id = _work_id(preview.text)
    moved = client.post("/reorder/action", data={"work_id": work_id, "action": "down", "index": 0})
    assert moved.status_code == 200
    exported = client.post("/reorder/export", data={"work_id": work_id})
    job = exported.text.split("/download/")[1].split('"')[0]
    downloaded = client.get(f"/download/{job}")
    from tests.helpers import texts

    assert [text.strip() for text in texts(downloaded.content)] == ["B", "A", "C"]


def _work_id(html: str) -> str:
    marker = 'name="work_id" value="'
    start = html.index(marker) + len(marker)
    return html[start : html.index('"', start)]
