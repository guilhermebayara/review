"""Local-only Review server. Bind it to 127.0.0.1. It does not log document text."""

from __future__ import annotations

import logging
import re
from pathlib import Path

from fastapi import FastAPI, File, Form, Request, UploadFile
from fastapi.responses import FileResponse, HTMLResponse, Response
from fastapi.staticfiles import StaticFiles
from starlette.background import BackgroundTask

from app.errors import AppError
from app.formatutil import format_bytes
from app.pdf.documents import MAX_PDF_BYTES, describe_pdf, open_pdf, render_page_png, save_pdf
from app.pdf.external import compress_pdf, convert_office, missing_tool_message, ocr_pdf
from app.pdf.markdown_pdf import MAX_MARKDOWN_BYTES, decode_markdown_bytes, markdown_to_pdf
from app.pdf.operations import (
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
from app.storage import (
    job_file,
    new_session_id,
    new_work_dir,
    publish,
    read_state,
    session_dir,
    valid_id,
    wipe_job,
    wipe_session,
    work_dir,
    write_state,
)
from app.ui import compare_html, file_facts, forms_panel, merge_panel, redact_panel, reorder_panel, result_err, result_ok, safe_name

logger = logging.getLogger("review")
BASE = Path(__file__).resolve().parent
LOCAL_HOSTS = {"127.0.0.1", "::1", "testclient"}

app = FastAPI(title="Review", docs_url=None, redoc_url=None, openapi_url=None)
app.mount("/static", StaticFiles(directory=BASE / "static"), name="static")


@app.middleware("http")
async def local_only(request: Request, call_next):
    host = request.client.host if request.client else ""
    if host not in LOCAL_HOSTS:
        return HTMLResponse("Review only accepts connections from this computer.", status_code=403)
    response = await call_next(request)
    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers["Referrer-Policy"] = "no-referrer"
    response.headers["Cache-Control"] = "no-store"
    response.headers["Content-Security-Policy"] = (
        "default-src 'self'; img-src 'self' data:; style-src 'self'; script-src 'self'; "
        "base-uri 'none'; form-action 'self'"
    )
    return response


def _sid(request: Request) -> str:
    sid = request.cookies.get("review_session", "")
    if valid_id(sid):
        return sid
    sid = getattr(request.state, "review_sid", "")
    if not valid_id(sid):
        sid = new_session_id()
        request.state.review_sid = sid
    return sid


def _finish(request: Request, body: str) -> HTMLResponse:
    response = HTMLResponse(body)
    response.set_cookie(
        "review_session",
        _sid(request),
        httponly=True,
        samesite="strict",
        max_age=8 * 60 * 60,
        path="/",
    )
    return response


def _guard(request: Request, operation) -> HTMLResponse:
    try:
        body = operation()
    except AppError as exc:
        body = result_err(exc.message)
    except Exception:
        logger.error("operation failed")
        body = result_err("Review could not finish that step. The original file was not changed.")
    return _finish(request, body)


def _read(upload: UploadFile, limit: int) -> bytes:
    data = upload.file.read(limit + 1)
    upload.file.close()
    if len(data) > limit:
        raise AppError(f"That file is over {format_bytes(limit)}. Review did not keep it.")
    return data


def _pdf_name(upload: UploadFile | None) -> str:
    if upload is None or not upload.filename:
        raise AppError("Choose a PDF.")
    name = Path(upload.filename).name
    if not name.lower().endswith(".pdf"):
        raise AppError("Choose a PDF file (.pdf).")
    return name


def _one_pdf(upload: UploadFile | None, password: str) -> tuple[str, bytes, int]:
    name = _pdf_name(upload)
    assert upload is not None
    data = _read(upload, MAX_PDF_BYTES)
    pages = describe_pdf(data, password)
    return name, data, pages


def _unlock(data: bytes, password: str) -> bytes:
    doc = open_pdf(data, password)
    try:
        return save_pdf(doc)
    finally:
        doc.close()


@app.get("/", response_class=HTMLResponse)
def home() -> HTMLResponse:
    return HTMLResponse((BASE / "static" / "index.html").read_text(encoding="utf-8"))


@app.get("/health")
def health() -> dict[str, bool]:
    return {"ok": True}


@app.post("/inspect")
def inspect(request: Request, files: list[UploadFile] = File(default=[]), password: str = Form("")):
    def operation() -> str:
        rows: list[tuple[str, int, int | None, str]] = []
        if not files:
            raise AppError("Choose a file first.")
        for upload in files:
            if not upload.filename:
                continue
            name = Path(upload.filename).name
            try:
                data = _read(upload, MAX_PDF_BYTES)
                pages = describe_pdf(data, password) if name.lower().endswith(".pdf") else None
                rows.append((name, len(data), pages, ""))
            except AppError as exc:
                rows.append((name, 0, None, exc.message))
        if not rows:
            raise AppError("Choose a file first.")
        return file_facts(rows)

    return _guard(request, operation)


@app.post("/session/clear")
def clear_session(request: Request):
    sid = request.cookies.get("review_session", "")
    if valid_id(sid):
        wipe_session(sid)
    response = HTMLResponse(
        '<div class="banner ok" role="status"><p>Cleared. Temporary files from this session were deleted. You can start over.</p></div>'
    )
    response.delete_cookie("review_session", path="/")
    return response


@app.post("/merge/preview")
def merge_preview(request: Request, files: list[UploadFile] = File(default=[]), password: str = Form("")):
    def operation() -> str:
        chosen = [item for item in files if item.filename]
        if len(chosen) < 2:
            raise AppError("Choose at least two PDFs to merge.")
        if len(chosen) > 15:
            raise AppError("Merge up to 15 PDFs at a time.")
        sid = _sid(request)
        work_id, folder = new_work_dir(sid)
        items = []
        for index, upload in enumerate(chosen):
            name = _pdf_name(upload)
            data = _read(upload, MAX_PDF_BYTES)
            doc = open_pdf(data, password)
            try:
                pages = doc.page_count
                (folder / f"src-{index}.pdf").write_bytes(save_pdf(doc))
            finally:
                doc.close()
            items.append({"name": name, "file": f"src-{index}.pdf", "pages": pages, "size": len(data)})
        write_state(folder, {"kind": "merge", "items": items})
        return merge_panel(work_id, items)

    return _guard(request, operation)


def _merge_items(request: Request, work_id: str) -> tuple[str, Path, list[dict]]:
    sid = _sid(request)
    folder = work_dir(sid, work_id)
    state = read_state(folder)
    if state.get("kind") != "merge":
        raise AppError("That file expired or was cleared. Choose it again.")
    return sid, folder, state["items"]


@app.post("/merge/action")
def merge_action(request: Request, work_id: str = Form(...), action: str = Form(...), index: int = Form(...)):
    def operation() -> str:
        _sid, folder, items = _merge_items(request, work_id)
        if index < 0 or index >= len(items):
            raise AppError("That file is no longer in the list.")
        if action == "delete":
            items.pop(index)
            if not items:
                raise AppError("The list is empty. Choose PDFs again.")
        elif action == "up" and index > 0:
            items[index - 1], items[index] = items[index], items[index - 1]
        elif action == "down" and index < len(items) - 1:
            items[index + 1], items[index] = items[index], items[index + 1]
        write_state(folder, {"kind": "merge", "items": items})
        return merge_panel(work_id, items)

    return _guard(request, operation)


@app.post("/merge/export")
def merge_export(request: Request, work_id: str = Form(...)):
    def operation() -> str:
        sid, folder, items = _merge_items(request, work_id)
        if len(items) < 2:
            raise AppError("Choose at least two PDFs to merge.")
        documents = []
        for item in items:
            filename = item["file"]
            if not re.fullmatch(r"src-\d+\.pdf", filename):
                raise AppError("That file expired or was cleared. Choose it again.")
            documents.append((folder / filename).read_bytes())
        pdf = merge_pdfs(documents)
        job = publish(sid, "merged.pdf", pdf, work_id)
        return result_ok("Merged PDF is ready.", job, "merged.pdf")

    return _guard(request, operation)


@app.post("/split")
def split_route(request: Request, file: UploadFile | None = File(None), ranges: str = Form(""), password: str = Form("")):
    def operation() -> str:
        name, data, _pages = _one_pdf(file, password)
        pdf = split_pdf(data, ranges, password)
        sid = _sid(request)
        job = publish(sid, "split.pdf", pdf)
        return result_ok("Selected pages were saved together, in the order you entered.", job, "split.pdf")

    return _guard(request, operation)


@app.post("/reorder/preview")
def reorder_preview(request: Request, file: UploadFile | None = File(None), password: str = Form("")):
    def operation() -> str:
        name, data, pages = _one_pdf(file, password)
        sid = _sid(request)
        work_id, folder = new_work_dir(sid)
        (folder / "source.pdf").write_bytes(_unlock(data, password))
        state = {
            "kind": "reorder",
            "name": name,
            "size": len(data),
            "page_count": pages,
            "order": list(range(1, pages + 1)),
            "rotations": {},
        }
        write_state(folder, state)
        return reorder_panel(work_id, name, len(data), state["order"], {})

    return _guard(request, operation)


def _reorder_state(request: Request, work_id: str) -> tuple[str, Path, dict]:
    sid = _sid(request)
    folder = work_dir(sid, work_id)
    state = read_state(folder)
    if state.get("kind") != "reorder":
        raise AppError("That file expired or was cleared. Choose it again.")
    return sid, folder, state


@app.post("/reorder/action")
def reorder_action(request: Request, work_id: str = Form(...), action: str = Form(...), index: int = Form(...)):
    def operation() -> str:
        _sid, folder, state = _reorder_state(request, work_id)
        order: list[int] = state["order"]
        rotations: dict[str, int] = state["rotations"]
        if index < 0 or index >= len(order):
            raise AppError("That page is no longer in the list.")
        if action == "delete":
            if len(order) == 1:
                raise AppError("Keep at least one page.")
            order.pop(index)
        elif action == "up" and index > 0:
            order[index - 1], order[index] = order[index], order[index - 1]
        elif action == "down" and index < len(order) - 1:
            order[index + 1], order[index] = order[index], order[index + 1]
        elif action in {"rotate-left", "rotate-right"}:
            page_no = str(order[index])
            delta = 90 if action == "rotate-right" else -90
            rotations[page_no] = (int(rotations.get(page_no, 0)) + delta) % 360
        state["order"] = order
        state["rotations"] = rotations
        write_state(folder, state)
        return reorder_panel(work_id, state["name"], state["size"], order, rotations)

    return _guard(request, operation)


@app.post("/reorder/export")
def reorder_export(request: Request, work_id: str = Form(...)):
    def operation() -> str:
        sid, folder, state = _reorder_state(request, work_id)
        data = (folder / "source.pdf").read_bytes()
        rotations = {int(key): int(value) for key, value in state["rotations"].items()}
        pdf = reorder_pdf(data, state["order"], rotations)
        job = publish(sid, "reordered.pdf", pdf, work_id)
        return result_ok("Reordered PDF is ready.", job, "reordered.pdf")

    return _guard(request, operation)


@app.get("/work/{work_id}/thumb/{position}.png")
def thumb(work_id: str, position: int, request: Request):
    try:
        sid = request.cookies.get("review_session", "")
        folder = work_dir(sid, work_id)
        state = read_state(folder)
        if state.get("kind") == "reorder":
            order = state["order"]
            if position < 0 or position >= len(order):
                raise AppError("That page is not in the document.")
            page_no = order[position]
            extra = int(state["rotations"].get(str(page_no), 0))
            png = render_page_png((folder / "source.pdf").read_bytes(), page_no - 1, extra)
        elif state.get("kind") in {"redact", "forms"}:
            png = render_page_png((folder / "source.pdf").read_bytes(), position, 0)
        else:
            raise AppError("That preview is not available.")
        return Response(content=png, media_type="image/png", headers={"Cache-Control": "no-store"})
    except Exception:
        return Response(status_code=404)


@app.post("/compress")
def compress_route(
    request: Request,
    file: UploadFile | None = File(None),
    preset: str = Form("ebook"),
    password: str = Form(""),
):
    def operation() -> str:
        _name, data, _pages = _one_pdf(file, password)
        sid = _sid(request)
        folder = session_dir(sid) / "scratch-compress"
        if folder.exists():
            import shutil

            shutil.rmtree(folder)
        folder.mkdir()
        try:
            pdf, summary = compress_pdf(data, preset, password, folder)
        finally:
            import shutil

            shutil.rmtree(folder, ignore_errors=True)
        job = publish(sid, "compressed.pdf", pdf)
        return result_ok("Compressed copy is ready.", job, "compressed.pdf", f"<p>{summary}</p>")

    return _guard(request, operation)


@app.post("/markdown")
def markdown_route(
    request: Request,
    file: UploadFile | None = File(None),
    source: str = Form(""),
):
    def operation() -> str:
        text = source
        if not text.strip() and file is not None and file.filename:
            name = Path(file.filename).name
            if Path(name).suffix.lower() not in {".md", ".markdown", ".txt"}:
                raise AppError("Choose a Markdown file (.md, .markdown, or .txt).")
            text = decode_markdown_bytes(_read(file, MAX_MARKDOWN_BYTES))
        pdf = markdown_to_pdf(text)
        sid = _sid(request)
        job = publish(sid, "markdown.pdf", pdf)
        return result_ok("Markdown was saved as a new PDF.", job, "markdown.pdf")

    return _guard(request, operation)


@app.post("/mark")
def mark_route(
    request: Request,
    file: UploadFile | None = File(None),
    mode: str = Form("text"),
    text: str = Form(""),
    ranges: str = Form(""),
    password: str = Form(""),
):
    def operation() -> str:
        _name, data, _pages = _one_pdf(file, password)
        pdf, note = mark_pdf(data, mode, text, ranges, password)
        sid = _sid(request)
        job = publish(sid, "marked.pdf", pdf)
        extra = f"<p>{note}</p>" if note else ""
        return result_ok("The marked PDF is ready.", job, "marked.pdf", extra)

    return _guard(request, operation)


@app.post("/redact/preview")
def redact_preview(request: Request, file: UploadFile | None = File(None), password: str = Form("")):
    def operation() -> str:
        name, data, pages = _one_pdf(file, password)
        doc = open_pdf(data, password)
        try:
            widths = [page.rect.width for page in doc]
            heights = [page.rect.height for page in doc]
            unlocked = save_pdf(doc)
        finally:
            doc.close()
        sid = _sid(request)
        work_id, folder = new_work_dir(sid)
        (folder / "source.pdf").write_bytes(unlocked)
        write_state(folder, {"kind": "redact", "name": name, "size": len(data), "page_count": pages})
        return redact_panel(work_id, name, len(data), pages, widths, heights)

    return _guard(request, operation)


@app.post("/redact/apply")
def redact_apply(request: Request, work_id: str = Form(...), phrase: str = Form(""), rects: str = Form("")):
    def operation() -> str:
        sid = _sid(request)
        folder = work_dir(sid, work_id)
        state = read_state(folder)
        if state.get("kind") != "redact":
            raise AppError("That file expired or was cleared. Choose it again.")
        pdf = redact_pdf((folder / "source.pdf").read_bytes(), phrase, rects)
        job = publish(sid, "redacted.pdf", pdf, work_id)
        return result_ok("Redacted PDF is ready. The phrase check passed.", job, "redacted.pdf")

    return _guard(request, operation)


@app.post("/compare")
def compare_route(
    request: Request,
    first: UploadFile | None = File(None),
    second: UploadFile | None = File(None),
    password_first: str = Form(""),
    password_second: str = Form(""),
):
    def operation() -> str:
        _pdf_name(first)
        _pdf_name(second)
        assert first is not None and second is not None
        left = _read(first, MAX_PDF_BYTES)
        right = _read(second, MAX_PDF_BYTES)
        pages = compare_pdfs(left, right, password_first, password_second)
        return compare_html(pages)

    return _guard(request, operation)


@app.post("/forms/preview")
def forms_preview(request: Request, file: UploadFile | None = File(None), password: str = Form("")):
    def operation() -> str:
        _name, data, _pages = _one_pdf(file, password)
        fields = list_fields(data, password)
        sid = _sid(request)
        work_id, folder = new_work_dir(sid)
        (folder / "source.pdf").write_bytes(_unlock(data, password))
        write_state(folder, {"kind": "forms"})
        return forms_panel(work_id, fields)

    return _guard(request, operation)


@app.post("/forms/fill")
async def forms_fill(request: Request):
    form = await request.form()
    work_id = str(form.get("work_id") or "")

    def operation() -> str:
        sid = _sid(request)
        folder = work_dir(sid, work_id)
        state = read_state(folder)
        if state.get("kind") != "forms":
            raise AppError("That file expired or was cleared. Choose it again.")
        values = {}
        for key, value in form.items():
            if key.startswith("field_"):
                values[key[len("field_") :]] = str(value)
        pdf = fill_fields((folder / "source.pdf").read_bytes(), values)
        job = publish(sid, "filled.pdf", pdf, work_id)
        return result_ok("Filled form is ready.", job, "filled.pdf")

    return _guard(request, operation)


@app.post("/forms/sign")
def forms_sign(
    request: Request,
    work_id: str = Form(...),
    page: int = Form(1),
    image: UploadFile | None = File(None),
):
    def operation() -> str:
        if image is None or not image.filename:
            raise AppError("Draw a signature or choose a PNG or JPEG.")
        blob = _read(image, 5 * 1024 * 1024)
        sid = _sid(request)
        folder = work_dir(sid, work_id)
        state = read_state(folder)
        if state.get("kind") != "forms":
            raise AppError("That file expired or was cleared. Choose it again.")
        pdf = add_signature((folder / "source.pdf").read_bytes(), blob, page)
        job = publish(sid, "signed.pdf", pdf, work_id)
        return result_ok("Signature was placed on a new PDF.", job, "signed.pdf")

    return _guard(request, operation)


@app.post("/password")
def password_route(
    request: Request,
    file: UploadFile | None = File(None),
    mode: str = Form("add"),
    current: str = Form(""),
    user_password: str = Form(""),
    owner_password: str = Form(""),
):
    def operation() -> str:
        _pdf_name(file)
        assert file is not None
        data = _read(file, MAX_PDF_BYTES)
        if mode == "remove":
            pdf = remove_password(data, current)
            label = "password-removed.pdf"
            message = "Password removed. The new file opens without that password."
        else:
            pdf = add_password(data, current, user_password, owner_password)
            label = "password-added.pdf"
            message = "Password added to a new copy. The original file was not changed."
        sid = _sid(request)
        job = publish(sid, label, pdf)
        return result_ok(message, job, label)

    return _guard(request, operation)


@app.post("/metadata")
def metadata_route(request: Request, file: UploadFile | None = File(None), password: str = Form("")):
    def operation() -> str:
        _name, data, _pages = _one_pdf(file, password)
        pdf = strip_metadata(data, password)
        sid = _sid(request)
        job = publish(sid, "metadata-removed.pdf", pdf)
        return result_ok("Document info was cleared on a new copy.", job, "metadata-removed.pdf")

    return _guard(request, operation)


@app.post("/ocr")
def ocr_route(request: Request, file: UploadFile | None = File(None), language: str = Form("eng"), password: str = Form("")):
    def operation() -> str:
        _name, data, _pages = _one_pdf(file, password)
        sid = _sid(request)
        folder = session_dir(sid) / "scratch-ocr"
        import shutil

        shutil.rmtree(folder, ignore_errors=True)
        folder.mkdir()
        try:
            pdf = ocr_pdf(data, language, password, folder)
        finally:
            shutil.rmtree(folder, ignore_errors=True)
        job = publish(sid, "searchable.pdf", pdf)
        return result_ok("Searchable PDF is ready.", job, "searchable.pdf")

    return _guard(request, operation)


@app.post("/office")
def office_route(request: Request, file: UploadFile | None = File(None), target: str = Form("pdf")):
    def operation() -> str:
        if file is None or not file.filename:
            raise AppError("Choose an Office file or a PDF.")
        name = Path(file.filename).name
        data = _read(file, 40 * 1024 * 1024)
        sid = _sid(request)
        folder = session_dir(sid) / "scratch-office"
        import shutil

        shutil.rmtree(folder, ignore_errors=True)
        folder.mkdir()
        try:
            payload, kind = convert_office(data, name, target, folder)
        finally:
            shutil.rmtree(folder, ignore_errors=True)
        download = safe_name(name, kind)
        job = publish(sid, download, payload)
        return result_ok("Converted file is ready.", job, download)

    return _guard(request, operation)


@app.get("/download/{job_id}")
def download(job_id: str, request: Request):
    sid = request.cookies.get("review_session", "")
    try:
        path, name, work = job_file(sid, job_id)
    except AppError:
        return HTMLResponse(result_err("That download is not available."), status_code=404)
    media = "application/pdf" if name.lower().endswith(".pdf") else "application/octet-stream"
    if name.lower().endswith(".docx"):
        media = "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
    return FileResponse(
        path,
        media_type=media,
        filename=name,
        headers={"Cache-Control": "no-store"},
        background=BackgroundTask(wipe_job, sid, job_id, work),
    )


@app.get("/tools/missing/{tool}")
def tool_hint(tool: str) -> HTMLResponse:
    if tool not in {"ghostscript", "ocrmypdf", "tesseract", "libreoffice"}:
        return HTMLResponse(result_err("Unknown tool."), status_code=404)
    return HTMLResponse(result_err(missing_tool_message(tool)))
