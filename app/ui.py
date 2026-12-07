"""HTML fragments. User-controlled strings are escaped. Document text is not written to logs."""

from __future__ import annotations

import base64
import html
from pathlib import Path

from app.formatutil import format_bytes


def esc(value: object) -> str:
    return html.escape(str(value), quote=True)


def result_err(message: str) -> str:
    return f'<div class="banner err" role="alert"><p>{esc(message)}</p></div>'


def result_ok(message: str, job_id: str, download_name: str, extra: str = "") -> str:
    return (
        '<div class="banner ok" role="status">'
        f"<p>{esc(message)}</p>"
        f"{extra}"
        f'<p><a class="button" href="/download/{esc(job_id)}" download="{esc(download_name)}">Download {esc(download_name)}</a></p>'
        '<p class="fine">This is a new file. Review does not change the original.</p>'
        "</div>"
    )


def file_facts(items: list[tuple[str, int, int | None, str]]) -> str:
    rows = []
    for name, size, pages, error in items:
        if error:
            rows.append(f"<li><span class=\"name\">{esc(name)}</span> · {esc(error)}</li>")
            continue
        details = esc(format_bytes(size))
        if pages is not None:
            details += " · " + esc("1 page" if pages == 1 else f"{pages} pages")
        rows.append(f"<li><span class=\"name\">{esc(name)}</span> · {details}</li>")
    return f'<ul class="file-facts">{"".join(rows)}</ul>'


def merge_panel(work_id: str, items: list[dict]) -> str:
    cards = []
    last = len(items) - 1
    for index, item in enumerate(items):
        pages = item["pages"]
        page_text = "1 page" if pages == 1 else f"{pages} pages"
        cards.append(
            "<li class=\"card\">"
            f"<p><span class=\"name\">{esc(item['name'])}</span> · {esc(format_bytes(item['size']))} · {esc(page_text)}</p>"
            "<p class=\"row\">"
            f"{_action('merge', work_id, 'up', index, 'Move up', index == 0)}"
            f"{_action('merge', work_id, 'down', index, 'Move down', index == last)}"
            f"{_action('merge', work_id, 'delete', index, 'Remove', False)}"
            "</p></li>"
        )
    return (
        f'<ul class="stack">{"".join(cards)}</ul>'
        f'<form hx-post="/merge/export" hx-target="#result" hx-indicator="#busy">'
        f'<input type="hidden" name="work_id" value="{esc(work_id)}">'
        '<button type="submit">Save merged PDF</button>'
        "</form>"
    )


def reorder_panel(work_id: str, name: str, size: int, order: list[int], rotations: dict[str, int]) -> str:
    cards = []
    last = len(order) - 1
    page_text = "1 page" if len(order) == 1 else f"{len(order)} pages"
    for index, page_no in enumerate(order):
        turn = int(rotations.get(str(page_no), 0)) % 360
        turn_text = f" · rotated {turn}°" if turn else ""
        cards.append(
            "<li class=\"page-card\">"
            f'<img src="/work/{esc(work_id)}/thumb/{index}.png" alt="Preview of original page {page_no}" width="140">'
            f"<p>Page {page_no}{esc(turn_text)}</p>"
            "<p class=\"row\">"
            f"{_action('reorder', work_id, 'up', index, 'Move up', index == 0)}"
            f"{_action('reorder', work_id, 'down', index, 'Move down', index == last)}"
            f"{_action('reorder', work_id, 'rotate-left', index, 'Rotate left', False)}"
            f"{_action('reorder', work_id, 'rotate-right', index, 'Rotate right', False)}"
            f"{_action('reorder', work_id, 'delete', index, 'Remove', False)}"
            "</p></li>"
        )
    return (
        f'<p class="fine"><span class="name">{esc(name)}</span> · {esc(format_bytes(size))} · {esc(page_text)} in this draft.</p>'
        f'<ul class="pages">{"".join(cards)}</ul>'
        f'<form hx-post="/reorder/export" hx-target="#result" hx-indicator="#busy">'
        f'<input type="hidden" name="work_id" value="{esc(work_id)}">'
        '<button type="submit">Save reordered PDF</button>'
        "</form>"
    )


def _action(kind: str, work_id: str, action: str, index: int, label: str, disabled: bool) -> str:
    disabled_attr = " disabled" if disabled else ""
    return (
        f'<button type="button" hx-post="/{kind}/action" hx-target="#{kind}-panel" '
        f'hx-vals=\'{{"work_id":"{esc(work_id)}","action":"{esc(action)}","index":"{index}"}}\' '
        f'hx-indicator="#busy"{disabled_attr}>{esc(label)}</button>'
    )


def redact_panel(work_id: str, name: str, size: int, page_count: int, widths: list[float], heights: list[float]) -> str:
    pages = []
    for index in range(page_count):
        pages.append(
            "<div class=\"preview-page\">"
            f'<img src="/work/{esc(work_id)}/thumb/{index}.png" alt="Page {index + 1} for redaction" width="280">'
            f'<canvas class="draw-box" data-page="{index + 1}" data-pdf-width="{widths[index]}" data-pdf-height="{heights[index]}"></canvas>'
            f"<p>Page {index + 1}. Draw a box, or type its position below.</p>"
            "</div>"
        )
    return (
        f'<p class="fine"><span class="name">{esc(name)}</span> · {esc(format_bytes(size))} · {page_count} pages.</p>'
        f'<div class="previews">{"".join(pages)}</div>'
        '<form hx-post="/redact/apply" hx-target="#result" hx-indicator="#busy">'
        f'<input type="hidden" name="work_id" value="{esc(work_id)}">'
        '<label>Phrase to remove<input name="phrase" type="text" autocomplete="off"></label>'
        '<label>Boxes, one per line: page x0 y0 x1 y1<textarea name="rects" rows="4" '
        'placeholder="1 72 72 200 110"></textarea></label>'
        '<p class="fine">Drawing a box fills the box list. Applying redaction removes the underlying text. '
        "If a phrase is still in the file afterward, Review does not offer the download.</p>"
        '<button type="submit">Apply redaction and save</button>'
        "</form>"
    )


def forms_panel(work_id: str, fields: list[dict[str, str]]) -> str:
    if not fields:
        field_block = "<p>This PDF has no form fields. You can still place a signature image.</p>"
    else:
        inputs = []
        for field in fields:
            name = field["name"]
            inputs.append(
                f'<label>{esc(name)} ({esc(field["type"])})'
                f'<input name="field_{esc(name)}" type="text" value="{esc(field["value"])}" autocomplete="off"></label>'
            )
        field_block = (
            '<form hx-post="/forms/fill" hx-target="#result" hx-indicator="#busy">'
            f'<input type="hidden" name="work_id" value="{esc(work_id)}">'
            f'{"".join(inputs)}'
            '<button type="submit">Save filled form</button></form>'
        )
    return (
        field_block
        + '<form id="sign-form" hx-post="/forms/sign" hx-target="#result" hx-encoding="multipart/form-data" hx-indicator="#busy">'
        + f'<input type="hidden" name="work_id" value="{esc(work_id)}">'
        + '<label>Page number<input name="page" type="number" min="1" value="1"></label>'
        + '<label>Signature image (PNG or JPEG)<input name="image" type="file" accept="image/png,image/jpeg,.png,.jpg,.jpeg"></label>'
        + '<p class="fine">Or draw in the box, then choose “Use drawing” before you save.</p>'
        + '<canvas id="sign-pad" width="360" height="120" aria-label="Draw a signature"></canvas>'
        + '<p class="row"><button type="button" id="use-drawing">Use drawing</button>'
        + '<button type="button" id="clear-drawing">Clear drawing</button></p>'
        + '<button type="submit">Save PDF with signature</button></form>'
    )


def compare_html(pages: list[dict]) -> str:
    blocks = ['<div class="banner ok" role="status"><p>Comparison ready. Nothing was changed in either PDF.</p></div>']
    any_diff = False
    for page in pages:
        diff = page["diff"]
        if diff and diff != "No text changes on this page.":
            any_diff = True
        image = ""
        if page["png"]:
            encoded = base64.b64encode(page["png"]).decode("ascii")
            image = f'<img class="overlay" alt="Page {page["page"]} with changed pixels in red" src="data:image/png;base64,{encoded}">'
        note = f'<p class="fine">{esc(page["note"])}</p>' if page["note"] else ""
        blocks.append(
            f'<section class="diff-page"><h3>Page {page["page"]}</h3>{note}'
            f'<pre class="diff">{esc(diff)}</pre>{image}</section>'
        )
    if not any_diff and all(not page["note"] for page in pages):
        blocks.insert(1, "<p>No text differences were found.</p>")
    return "".join(blocks)


def safe_name(name: str, extension: str) -> str:
    stem = Path(name).name
    stem = "".join(ch if ch.isalnum() or ch in "._-" else "-" for ch in stem).strip(".-")
    if "." in stem:
        stem = stem.rsplit(".", 1)[0]
    if not stem:
        stem = "document"
    return f"{stem}.{extension.lstrip('.')}"
