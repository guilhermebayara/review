import pymupdf


def pdf_with_labels(labels: list[str]) -> bytes:
    doc = pymupdf.open()
    for label in labels:
        page = doc.new_page(width=400, height=220)
        page.insert_text((36, 48), label, fontsize=18, fontname="helv")
    data = doc.tobytes()
    doc.close()
    return data


def texts(data: bytes) -> list[str]:
    doc = pymupdf.open(stream=data, filetype="pdf")
    try:
        return [page.get_text() for page in doc]
    finally:
        doc.close()


def tiny_png() -> bytes:
    samples = bytes([20, 40, 180]) * (12 * 12)
    pix = pymupdf.Pixmap(pymupdf.csRGB, 12, 12, samples, 0)
    return pix.tobytes("png")
