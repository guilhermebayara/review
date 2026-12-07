"""Temporary files for one session. Download and clear both delete them."""

from __future__ import annotations

import json
import os
import re
import secrets
import shutil
import tempfile
from pathlib import Path

from app.errors import AppError

_HEX = re.compile(r"^[a-f0-9]{32}$")


def data_root() -> Path:
    configured = os.environ.get("REVIEW_TMP")
    if configured:
        root = Path(configured)
    else:
        root = Path(tempfile.gettempdir()) / "review-local"
    root.mkdir(parents=True, exist_ok=True)
    return root.resolve()


def _safe(root: Path, path: Path) -> Path:
    resolved = path.resolve()
    if resolved != root and root not in resolved.parents:
        raise AppError("That temporary file is not available.")
    return resolved


def new_session_id() -> str:
    return secrets.token_hex(16)


def valid_id(value: str) -> bool:
    return bool(_HEX.fullmatch(value or ""))


def session_dir(session_id: str) -> Path:
    if not valid_id(session_id):
        raise AppError("This session is not valid. Clear it and start again.")
    root = data_root()
    path = _safe(root, root / session_id)
    path.mkdir(parents=True, exist_ok=True)
    return path


def new_work_dir(session_id: str) -> tuple[str, Path]:
    work_id = secrets.token_hex(16)
    folder = session_dir(session_id) / work_id
    folder.mkdir(parents=True, exist_ok=False)
    return work_id, folder


def work_dir(session_id: str, work_id: str) -> Path:
    if not valid_id(work_id):
        raise AppError("That file expired or was cleared. Choose it again.")
    folder = session_dir(session_id) / work_id
    if not folder.is_dir():
        raise AppError("That file expired or was cleared. Choose it again.")
    return folder


def write_state(folder: Path, state: dict) -> None:
    (folder / "state.json").write_text(json.dumps(state), encoding="utf-8")


def read_state(folder: Path) -> dict:
    path = folder / "state.json"
    if not path.is_file():
        raise AppError("That file expired or was cleared. Choose it again.")
    return json.loads(path.read_text(encoding="utf-8"))


def publish(session_id: str, filename: str, data: bytes, work_id: str = "") -> str:
    if not data:
        raise AppError("The new file was empty, so nothing was saved.")
    job_id = secrets.token_hex(16)
    folder = session_dir(session_id) / "jobs" / job_id
    folder.mkdir(parents=True, exist_ok=False)
    (folder / "file.bin").write_bytes(data)
    (folder / "name.txt").write_text(filename, encoding="utf-8")
    if work_id:
        (folder / "work.txt").write_text(work_id, encoding="utf-8")
    return job_id


def job_file(session_id: str, job_id: str) -> tuple[Path, str, str]:
    if not valid_id(job_id):
        raise AppError("That download is not available.")
    folder = session_dir(session_id) / "jobs" / job_id
    target = folder / "file.bin"
    if not target.is_file():
        raise AppError("That download is not available.")
    name = (folder / "name.txt").read_text(encoding="utf-8")
    work = ""
    work_path = folder / "work.txt"
    if work_path.is_file():
        work = work_path.read_text(encoding="utf-8").strip()
    return target, name, work


def wipe_job(session_id: str, job_id: str, work_id: str = "") -> None:
    if valid_id(job_id):
        shutil.rmtree(session_dir(session_id) / "jobs" / job_id, ignore_errors=True)
    if valid_id(work_id):
        shutil.rmtree(session_dir(session_id) / work_id, ignore_errors=True)


def wipe_session(session_id: str) -> None:
    if valid_id(session_id):
        shutil.rmtree(data_root() / session_id, ignore_errors=True)
