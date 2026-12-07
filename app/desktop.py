"""Open Review in a native window. The page is served only on 127.0.0.1."""

from __future__ import annotations

import socket
import threading
import time
from pathlib import Path

import uvicorn

HOST = "127.0.0.1"
PREFERRED_PORT = 5100
ICON = Path(__file__).resolve().parent / "static" / "icon.png"


def pick_port(preferred: int = PREFERRED_PORT) -> int:
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
        try:
            sock.bind((HOST, preferred))
            return preferred
        except OSError:
            sock.bind((HOST, 0))
            return sock.getsockname()[1]


def start_server(port: int) -> uvicorn.Server:
    config = uvicorn.Config(
        "app.main:app",
        host=HOST,
        port=port,
        access_log=False,
        log_level="warning",
    )
    server = uvicorn.Server(config)
    thread = threading.Thread(target=server.run, name="review-server", daemon=True)
    thread.start()
    deadline = time.monotonic() + 15
    while time.monotonic() < deadline:
        if server.started:
            return server
        time.sleep(0.05)
    server.should_exit = True
    raise RuntimeError("Review could not start its local service.")


def launch() -> None:
    port = pick_port()
    server = start_server(port)
    try:
        import webview
    except ImportError as exc:
        server.should_exit = True
        raise SystemExit(
            "Review needs pywebview for its window. Install it with pip install pywebview. "
            "On Linux, also install the system WebKit libraries: "
            "sudo apt install python3-gi python3-gi-cairo gir1.2-gtk-3.0 gir1.2-webkit2-4.1 "
            "and create the virtual environment with --system-site-packages. "
            "On macOS, pywebview uses the system WebKit."
        ) from exc

    # Native save dialogs for <a download>. The key already exists on pywebview's settings.
    webview.settings["ALLOW_DOWNLOADS"] = True
    webview.create_window(
        "Review",
        f"http://{HOST}:{port}/",
        width=1100,
        height=760,
        min_size=(860, 600),
        text_select=True,
        background_color="#E7E7EC",
    )
    try:
        webview.start(icon=str(ICON) if ICON.is_file() else None)
    finally:
        server.should_exit = True
