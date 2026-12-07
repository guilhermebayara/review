"""Ghostscript, ocrmypdf, and LibreOffice. Each tool is optional and reported when missing.

Ghostscript presets used here are the documented PDFSETTINGS values /screen, /ebook, and /printer.
ocrmypdf is invoked as ``ocrmypdf --skip-text -l LANGUAGE input output``.
LibreOffice is invoked headless with a private user profile so the user's profile is not touched.
"""

from __future__ import annotations

import re
import shutil
import subprocess
from pathlib import Path

import pymupdf

from app.errors import AppError
from app.formatutil import size_summary
from app.pdf.documents import open_pdf, save_pdf

PRESETS = {
    "screen": "/screen",
    "ebook": "/ebook",
    "printer": "/printer",
}

INSTALL = {
    "ghostscript": (
        "Ghostscript is not installed, so this step cannot run.",
        "brew install ghostscript",
        "sudo apt install ghostscript",
    ),
    "ocrmypdf": (
        "ocrmypdf is not installed, so OCR cannot run.",
        "brew install ocrmypdf",
        "sudo apt install ocrmypdf",
    ),
    "tesseract": (
        "Tesseract is not installed, so OCR cannot run.",
        "brew install tesseract tesseract-lang",
        "sudo apt install tesseract-ocr tesseract-ocr-eng",
    ),
    "libreoffice": (
        "LibreOffice is not installed, so this conversion cannot run.",
        "brew install --cask libreoffice",
        "sudo apt install libreoffice-writer",
    ),
}

OFFICE_TO_PDF = {".doc", ".docx", ".odt", ".rtf", ".ppt", ".pptx", ".odp", ".xls", ".xlsx", ".ods", ".txt"}
TO_DOCX = {".pdf", ".doc", ".docx", ".odt", ".rtf", ".txt"}


def missing_tool_message(tool: str) -> str:
    lead, brew, apt = INSTALL[tool]
    return f"{lead} macOS: {brew}. Debian/Ubuntu: {apt}."


def _require(binary: str, tool: str) -> str:
    found = shutil.which(binary)
    if not found:
        raise AppError(missing_tool_message(tool))
    return found


def _run(args: list[str], timeout: int) -> subprocess.CompletedProcess[bytes]:
    try:
        return subprocess.run(args, capture_output=True, timeout=timeout, check=False)
    except subprocess.TimeoutExpired as exc:
        raise AppError("That step took too long and was stopped. Nothing was saved.") from exc


def _readable_pdf(path: Path) -> bytes:
    data = path.read_bytes()
    if not data.startswith(b"%PDF"):
        raise AppError("The tool did not produce a readable PDF, so nothing was saved.")
    try:
        doc = pymupdf.open(stream=data, filetype="pdf")
    except Exception as exc:
        raise AppError("The tool did not produce a readable PDF, so nothing was saved.") from exc
    try:
        if doc.page_count < 1:
            raise AppError("The tool produced a PDF with no pages, so nothing was saved.")
    finally:
        doc.close()
    return data


def compress_pdf(data: bytes, preset: str, password: str, folder: Path) -> tuple[bytes, str]:
    if preset not in PRESETS:
        raise AppError("Choose Screen, Ebook, or Printer.")
    gs = _require("gs", "ghostscript")
    source = open_pdf(data, password)
    try:
        unlocked = folder / "unlocked.pdf"
        source.save(unlocked, garbage=4, deflate=True)
    finally:
        source.close()
    output = folder / "compressed.pdf"
    completed = _run(
        [
            gs,
            "-sDEVICE=pdfwrite",
            "-dCompatibilityLevel=1.5",
            f"-dPDFSETTINGS={PRESETS[preset]}",
            "-dNOPAUSE",
            "-dQUIET",
            "-dBATCH",
            "-dSAFER",
            f"-sOutputFile={output}",
            str(unlocked),
        ],
        timeout=120,
    )
    if completed.returncode != 0 or not output.exists():
        raise AppError("Ghostscript could not compress this PDF. Nothing was saved.")
    result = _readable_pdf(output)
    return result, size_summary(len(data), len(result))


def tesseract_languages() -> list[str]:
    binary = shutil.which("tesseract")
    if not binary:
        return []
    completed = _run([binary, "--list-langs"], timeout=30)
    text = completed.stdout.decode("utf-8", errors="replace") + "\n" + completed.stderr.decode("utf-8", errors="replace")
    return [line.strip() for line in text.splitlines() if re.fullmatch(r"[A-Za-z][A-Za-z0-9_+-]{1,30}", line.strip())]


def ocr_pdf(data: bytes, language: str, password: str, folder: Path) -> bytes:
    _require("gs", "ghostscript")
    _require("tesseract", "tesseract")
    ocrmypdf = _require("ocrmypdf", "ocrmypdf")
    code = language.strip() or "eng"
    if not re.fullmatch(r"[A-Za-z][A-Za-z0-9_+-]{1,30}", code):
        raise AppError("Enter a Tesseract language code such as eng.")
    available = tesseract_languages()
    if available and code not in available:
        raise AppError(
            f"Tesseract does not have the language '{code}'. "
            "Install that language data and try again. macOS: brew install tesseract-lang. "
            "Debian/Ubuntu: sudo apt install tesseract-ocr-eng, or the package for that language."
        )
    source = open_pdf(data, password)
    try:
        unlocked = folder / "unlocked.pdf"
        source.save(unlocked, garbage=4, deflate=True)
    finally:
        source.close()
    output = folder / "ocr.pdf"
    completed = _run([ocrmypdf, "--skip-text", "-l", code, str(unlocked), str(output)], timeout=180)
    if completed.returncode != 0 or not output.exists():
        raise AppError("OCR could not make a searchable PDF from this file. Nothing was saved.")
    return _readable_pdf(output)


def _libreoffice() -> str:
    return shutil.which("soffice") or shutil.which("libreoffice") or _require("soffice", "libreoffice")


def convert_office(data: bytes, filename: str, target: str, folder: Path) -> tuple[bytes, str]:
    if target not in {"pdf", "docx"}:
        raise AppError("Choose PDF or Word (.docx).")
    suffix = Path(filename).suffix.lower()
    allowed = OFFICE_TO_PDF if target == "pdf" else TO_DOCX
    if suffix not in allowed:
        choices = ", ".join(sorted(allowed))
        raise AppError(f"This file type cannot be converted to {target}. Supported types: {choices}.")
    if suffix == ".pdf" and target == "pdf":
        raise AppError("This file is already a PDF. Choose Word (.docx) or a different file.")
    binary = _libreoffice()
    profile = folder / "lo-profile"
    profile.mkdir(parents=True, exist_ok=True)
    source = folder / f"source{suffix}"
    source.write_bytes(data)
    outdir = folder / "out"
    outdir.mkdir()
    command = [
        binary,
        "--headless",
        "--norestore",
        "--nolockcheck",
        f"-env:UserInstallation={profile.resolve().as_uri()}",
    ]
    # PDF files open in Draw unless Writer's PDF import filter is named.
    if suffix == ".pdf" and target == "docx":
        command.append("--infilter=writer_pdf_import")
    command.extend(["--convert-to", target, "--outdir", str(outdir), str(source)])
    completed = _run(command, timeout=180)
    produced = outdir / f"source.{target}"
    if completed.returncode != 0 or not produced.exists() or produced.stat().st_size < 16:
        raise AppError("LibreOffice could not convert this file. Nothing was saved.")
    payload = produced.read_bytes()
    if target == "pdf":
        payload = _readable_pdf(produced)
    elif not payload.startswith(b"PK"):
        raise AppError("LibreOffice did not produce a Word file. Nothing was saved.")
    return payload, target
