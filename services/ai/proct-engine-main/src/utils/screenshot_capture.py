from __future__ import annotations

import time
import uuid
from pathlib import Path

import cv2
import numpy as np


_PROJECT_ROOT = Path(__file__).resolve().parent.parent.parent
_DEFAULT_CAPTURE_DIR = _PROJECT_ROOT / "reports" / "violation_captures"

_JPEG_QUALITY = 75
_MAX_CAPTURE_WIDTH = 640


class ScreenshotCapture:
    def __init__(
        self,
        capture_dir: str | Path | None = None,
        cooldown: float = 10.0,
        submission_id: str | None = None,
    ) -> None:
        self.capture_dir = Path(capture_dir) if capture_dir else _DEFAULT_CAPTURE_DIR
        self.capture_dir.mkdir(parents=True, exist_ok=True)
        self.cooldown = cooldown
        self.submission_id = submission_id
        self._last_capture: dict[str, float] = {}
        self.captured_files: list[Path] = []

    def capture(
        self,
        frame: np.ndarray,
        violation_type: str,
        timestamp: str | None = None,
        video_time: float | None = None,
    ) -> str | None:
        now_val = video_time if video_time is not None else time.time()
        if not self._can_capture(violation_type, now_val):
            return None

        self._last_capture[violation_type] = now_val

        safe_ts = self._safe_timestamp(timestamp)
        short_id = uuid.uuid4().hex[:6]
        if self.submission_id:
            filename = f"{self.submission_id}_{violation_type}_{safe_ts}_{short_id}.jpg"
        else:
            filename = f"{violation_type}_{safe_ts}_{short_id}.jpg"
        full_path = self.capture_dir / filename

        img_to_save = frame
        h, w = frame.shape[:2]
        if w > _MAX_CAPTURE_WIDTH:
            scale = _MAX_CAPTURE_WIDTH / w
            img_to_save = cv2.resize(frame, (_MAX_CAPTURE_WIDTH, max(1, int(h * scale))))

        cv2.imwrite(
            str(full_path),
            img_to_save,
            [cv2.IMWRITE_JPEG_QUALITY, _JPEG_QUALITY],
        )
        self.captured_files.append(full_path)

        relative = f"violation_captures/{filename}"
        return relative

    def _can_capture(self, violation_type: str, now_val: float) -> bool:
        if self.cooldown <= 0:
            return True
        last = self._last_capture.get(violation_type)
        if last is None:
            return True
        return (now_val - last) >= self.cooldown

    @staticmethod
    def _safe_timestamp(ts: str | None) -> str:
        if ts is None:
            from datetime import datetime, timezone

            ts = datetime.now(timezone.utc).strftime("%Y%m%d_%H%M%S")
            return ts

        return (
            ts.replace(":", "")
            .replace("-", "")
            .replace("T", "_")
            .replace("+", "_")
            .replace(".", "_")
            .replace(" ", "_")
        )
