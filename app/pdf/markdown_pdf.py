"""Turn a small subset of Markdown into a PDF with Python-Markdown and PyMuPDF Story.

Python-Markdown's ``markdown`` function produces HTML. PyMuPDF Story places that HTML
on letter pages. The Story loop matches the documented place/draw example.
"""

from __future__ import annotations

import html
import tempfile
from html.parser import HTMLParser
from pathlib import Path

import markdown
import pymupdf

from app.errors import AppError

MAX_MARKDOWN_BYTES = 1024 * 1024

ALLOWED_TAGS = {"h1", "h2", "h3", "h4", "h5", "h6", "p", "ul", "ol", "li", "strong", "em", "a", "code", "pre", "blockquote", "br", "hr"}

CSS = """
body { font-family: sans-serif; font-size: 11pt; color: #1d1d1f; }
h1 { font-size: 22pt; }
h2 { font-size: 18pt; }
h3 { font-size: 15pt; }
pre, code { font-family: monospace; }
a { color: #0842a0; }
"""


class _Sanitizer(HTMLParser):
    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.parts: list[str] = []
        self.skip = 0
        self.anchors: list[tuple[str, list[str]]] = []

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        tag = tag.lower()
        if tag in {"script", "style"}:
            self.skip += 1
            return
        if self.skip:
            return
        values = {key.lower(): value or "" for key, value in attrs}
        if tag == "img":
            alt = values.get("alt", "").strip()
            self.parts.append(html.escape(f"[Image: {alt}]" if alt else "[Image omitted]"))
            return
        if tag not in ALLOWED_TAGS:
            return
        if tag == "a":
            href = values.get("href", "").strip()
            safe = href if href.startswith(("http://", "https://", "mailto:")) else ""
            self.anchors.append((safe, []))
            if safe:
                self.parts.append(f'<a href="{html.escape(safe, quote=True)}">')
            else:
                self.parts.append("<a>")
            return
        if tag in {"br", "hr"}:
            self.parts.append(f"<{tag}>")
            return
        self.parts.append(f"<{tag}>")

    def handle_endtag(self, tag: str) -> None:
        tag = tag.lower()
        if tag in {"script", "style"}:
            if self.skip:
                self.skip -= 1
            return
        if self.skip or tag not in ALLOWED_TAGS:
            return
        if tag == "a" and self.anchors:
            href, chunks = self.anchors.pop()
            if href and href not in "".join(chunks):
                self.parts.append(html.escape(f" ({href})"))
            self.parts.append("</a>")
            return
        if tag in {"br", "hr"}:
            return
        self.parts.append(f"</{tag}>")

    def handle_data(self, data: str) -> None:
        if self.skip:
            return
        self.parts.append(html.escape(data))
        if self.anchors:
            self.anchors[-1][1].append(data)


def decode_markdown_bytes(data: bytes) -> str:
    if not data:
        raise AppError("This Markdown file is empty.")
    if len(data) > MAX_MARKDOWN_BYTES:
        raise AppError("This Markdown file is over 1 MB. Review did not keep it.")
    if b"\x00" in data:
        raise AppError("This file could not be read as text. Choose a plain Markdown file.")
    try:
        return data.decode("utf-8")
    except UnicodeDecodeError as exc:
        raise AppError("This file is not valid UTF-8 text, so it could not be read.") from exc


def markdown_to_html(text: str) -> str:
    if not text.strip():
        raise AppError("Enter some Markdown, or choose a Markdown file that is not empty.")
    rendered = markdown.markdown(text, extensions=["fenced_code", "sane_lists"], output_format="html")
    cleaner = _Sanitizer()
    cleaner.feed(rendered)
    cleaner.close()
    body = "".join(cleaner.parts).strip()
    if not body:
        raise AppError(
            "There was no supported Markdown to put in the PDF. "
            "Headings, paragraphs, lists, links, bold, italic, and fenced code are supported."
        )
    return f"<html><body>{body}</body></html>"


def markdown_to_pdf(text: str) -> bytes:
    html_doc = markdown_to_html(text)
    mediabox = pymupdf.paper_rect("letter")
    where = pymupdf.Rect(mediabox.x0 + 54, mediabox.y0 + 54, mediabox.x1 - 54, mediabox.y1 - 54)
    story = pymupdf.Story(html=html_doc, user_css=CSS)
    links: list[tuple[int, str, pymupdf.Rect]] = []
    with tempfile.TemporaryDirectory(prefix="review-md-") as tmp:
        target = str(Path(tmp) / "markdown.pdf")
        writer = pymupdf.DocumentWriter(target)
        more = 1
        page_index = 0
        while more:
            if page_index > 200:
                raise AppError("This Markdown is too long to place in one PDF.")
            device = writer.begin_page(mediabox)
            more, _filled = story.place(where)

            def remember(current):
                def recorder(elpos):
                    href = getattr(elpos, "href", None) or ""
                    opens = getattr(elpos, "open_close", 1) & 1
                    if href.startswith(("http://", "https://")) and opens:
                        links.append((current, href, pymupdf.Rect(elpos.rect)))

                return recorder

            story.element_positions(remember(page_index))
            story.draw(device)
            writer.end_page()
            page_index += 1
        writer.close()
        doc = pymupdf.open(target)
        try:
            for index, href, rect in links:
                if 0 <= index < doc.page_count:
                    doc[index].insert_link({"kind": pymupdf.LINK_URI, "from": rect, "uri": href})
            if links:
                final = str(Path(tmp) / "markdown-links.pdf")
                doc.save(final, garbage=4, deflate=True)
                data = Path(final).read_bytes()
            else:
                data = Path(target).read_bytes()
        finally:
            doc.close()
    check = pymupdf.open(stream=data, filetype="pdf")
    try:
        if check.page_count < 1:
            raise AppError("The PDF would have been blank, so nothing was saved.")
        extracted = "".join(page.get_text() for page in check).strip()
    finally:
        check.close()
    if not extracted:
        raise AppError("The PDF would have had no readable text, so nothing was saved.")
    return data
