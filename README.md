# Review

Review is a free, local PDF utility. It listens only on your computer, at [http://127.0.0.1:5100](http://127.0.0.1:5100). It does not create an account, does not send files anywhere, and does not collect usage data.

The repository started empty. A native Swift app could not be built or tested on this Linux machine, so Review is a small Python 3.12 app: FastAPI serves one HTML page, and HTMX submits the forms without a full page reload. PDF work uses PyMuPDF. Markdown is turned into HTML with Python-Markdown and placed on the page with PyMuPDF Story. Compression uses Ghostscript’s `/screen`, `/ebook`, and `/printer` presets. OCR uses ocrmypdf and Tesseract. Office conversion uses headless LibreOffice. Those three programs are optional. If one is missing, the page says so and gives the install command.

The interface is English.

## Privacy

- The server binds to `127.0.0.1` only.
- Uploads are copies in a temporary folder. Review never writes back to the original file.
- Every result is a new download. Replacing an existing file is left to your browser’s save dialog.
- The temporary copy is deleted after the download is sent, and **Clear session** deletes the rest of that session.
- The app does not log document text, passwords, or file bytes.

## Install

Python 3.12 and a virtual environment:

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

On Debian or Ubuntu, if `python3 -m venv` fails:

```bash
sudo apt install python3.12-venv
```

Optional tools, used only by the features that name them:

macOS (Homebrew):

```bash
brew install ghostscript
brew install tesseract tesseract-lang
brew install ocrmypdf
brew install --cask libreoffice
```

Debian or Ubuntu:

```bash
sudo apt install ghostscript
sudo apt install tesseract-ocr tesseract-ocr-eng
sudo apt install ocrmypdf
sudo apt install libreoffice-writer libreoffice-draw
```

`libreoffice-draw` is needed so PDF to Word can open the PDF. Writer’s PDF import filter then exports `.docx`.

## Run

```bash
source .venv/bin/activate
python -m app
```

Open [http://127.0.0.1:5100](http://127.0.0.1:5100). Leave that terminal running. Quit with Ctrl+C.

There is no separate package step. The app is the Python process above. It is not a signed Mac `.app`.

## Test

```bash
source .venv/bin/activate
pytest
```

`pytest` runs the automated checks: merge order, split ranges such as `1-3, 6, 8-10`, reorder (including rotate and a thumbnail request), Markdown to a non-empty PDF, redaction (including a refusal when the phrase is still present), compare, forms, passwords, metadata, and, when the programs are installed, Ghostscript compression, OCR, and LibreOffice.

## What the page does

**Merge.** Two or more PDFs, shown with name, size, and page count. Move up, move down, or remove, then save one new PDF in that order.

**Split.** One PDF. Page numbers and ranges such as `1-3, 6, 8-10`. Invalid text is explained and nothing is saved. The selected pages are saved together, in the order you typed.

**Reorder.** Page previews. Move, rotate left or right, or remove. Save a new PDF. If a preview cannot be drawn, that request fails with a short message; the page list is still what export uses.

**Compress.** Ghostscript presets Screen, Ebook, and Printer. The result shows the original size and the new size. If the new file is not smaller, the message says so. The original is not changed.

**Markdown to PDF.** A `.md`, `.markdown`, or `.txt` file, or text pasted in the box. If the box has text, that text is used. Supported: headings, paragraphs, lists, bold, italic, fenced code, and links. Links are written in the text and http(s) links are clickable. Not supported: images (the alt text is kept), tables as grids, footnotes, and raw HTML (tags are dropped; script and style contents are dropped). The Markdown file is never overwritten.

**Mark pages.** Text, a corner stamp, a diagonal watermark, or page numbers (`{n}` is the page number).

**Redact.** A phrase, boxes typed as `page x0 y0 x1 y1`, or boxes drawn on the preview. The underlying text is removed. If the phrase is still in the extracted text or document info, Review does not offer the file.

**Compare.** Per-page text diff and, for changed pages, a low-resolution image with changed pixels in red. Neither PDF is modified.

**Forms and signature.** Fills AcroForm text fields. Places a PNG or JPEG, or a drawing from the pad (choose **Use drawing** before saving). This does not send a signature request.

**Passwords and metadata.** Adds or removes an open password. Removing a password requires the current one. Clearing document info writes a new copy. PyMuPDF may leave the placeholder `none` in some info fields; the previous values are removed.

**OCR.** ocrmypdf with a Tesseract language code. Pages that already contain text are skipped. Needs Ghostscript, Tesseract, and ocrmypdf.

**Office.** LibreOffice converts Word, ODT, RTF, PowerPoint, and Excel files to PDF, and PDF or those text documents to `.docx`. PDF to Word is a reconstruction. Layout can change.

**Clear session** deletes temporary files for this browser session and returns to Home.

Dragging a file onto a dashed area fills the file picker. You can also use the system file dialog.

## Limits

- Not a native Mac app bundle. Use the local page above.
- PDFs over 80 MB, Office files over 40 MB, and Markdown over 1 MB are refused. More than 300 pages is refused. Merge accepts up to 15 files.
- Password-protected PDFs need the password. One password box is used for every file in a merge.
- Phrase redaction finds text PyMuPDF can search. Text that exists only inside a picture is not found that way. Drawn boxes blank the area, including image pixels that overlap the box.
- Existing sentences are not edited in place. Review writes new text on top, or removes text by redaction.
- Compression depends on the file. Already-compressed images often stay the same size or get larger.
- OCR quality depends on the scan and the installed language data. The automated check used a clear `HELLO`, not a phone photo.
- Markdown is placed with PyMuPDF Story. The automated sample is English. Other writing systems were not verified.
- Office conversion is whatever LibreOffice produces.
- If Ghostscript, Tesseract, ocrmypdf, or LibreOffice is not installed, that tool stops with the install command. The other tools still run.
- Drag-and-drop onto the dashed area and the signature drawing pad are implemented in the page script. The automated tests use the file upload and PNG placement, not a pointing device.

## Libraries

- FastAPI, Uvicorn, HTMX (vendored in `app/static/htmx.min.js`)
- PyMuPDF (AGPL) for PDF reading and writing
- Python-Markdown (BSD) for Markdown
- Ghostscript (AGPL), ocrmypdf, Tesseract, and LibreOffice when those features are used

HTMX is stored in the repo so the page does not fetch it from the network.
