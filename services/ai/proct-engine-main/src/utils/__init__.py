"""utils — shared utilities for the proctoring system."""

from .config_loader import load_config
from .annotation import annotate_frame
from .video_utils import VideoRecorder
from .pipeline_utils import build_detectors
from .screenshot_capture import ScreenshotCapture

__all__ = [
    "load_config",
    "AlertSystem",
    "annotate_frame",
    "VideoRecorder",
    "build_detectors",
    "ScreenshotCapture",
]


def __getattr__(name: str):
    # Lazy-import live-only audio/TTS alerting (requires pygame + gTTS, not needed on headless servers)
    if name == "AlertSystem":
        from .alert_system import AlertSystem

        return AlertSystem
    raise AttributeError(f"module {__name__!r} has no attribute {name!r}")
