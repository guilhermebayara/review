import os
import tempfile
from pathlib import Path

ROOT = Path(tempfile.mkdtemp(prefix="review-test-"))
os.environ["REVIEW_TMP"] = str(ROOT)
