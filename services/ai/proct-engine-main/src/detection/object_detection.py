from __future__ import annotations

import importlib.util
import os
from datetime import datetime
from pathlib import Path

import cv2

from models import AppConfig
from .base import BaseDetector

_PROJECT_ROOT = Path(__file__).resolve().parent.parent.parent
_DEFAULT_TFLITE_MODEL = _PROJECT_ROOT / "models" / "efficientdet_lite0.tflite"

_PROHIBITED_COCO_LABELS = {
    "cell phone",
    "book",
    "laptop",
    "remote",
    "keyboard",
}


class ObjectDetector(BaseDetector):
    """
    Dual-backend prohibited object detector:
      - 'yolo'      : Local Ultralytics/PyTorch fine-tuned model (when installed & weights exist)
      - 'mediapipe' : Lightweight MediaPipe TFLite EfficientDet-Lite0 (~25 MB RAM, zero PyTorch — ideal for Render 512 MB)
      - 'disabled'  : Graceful no-op when no model is available
    """

    def __init__(self, config: AppConfig):
        self.obj_config = config.detection.objects
        self.model = None
        self.mp_detector = None
        self.backend_name = "disabled"
        self.class_map = {
            0: "book",
            1: "cell phone",
            2: "headphone",
        }
        self.detection_interval = max(1, int(self.obj_config.detection_interval))
        self.frame_count = 0
        self.last_detection_time = datetime.now()
        self.last_detected_objects: list[dict] = []
        self._initialize_model()

    def _resolve_path(self, raw_path: str) -> Path:
        p = Path(raw_path)
        if p.is_absolute():
            return p
        candidate = _PROJECT_ROOT / p
        return candidate if candidate.exists() else p

    def _initialize_model(self) -> None:
        preferred = os.getenv("OBJECT_DETECTION_BACKEND", "auto").strip().lower()
        yolo_path = self._resolve_path(self.obj_config.model_path)
        tflite_path = self._resolve_path(
            os.getenv("MEDIAPIPE_OBJECT_MODEL_PATH", str(_DEFAULT_TFLITE_MODEL))
        )

        if preferred == "disabled":
            self.backend_name = "disabled"
            return

        # 1. Try Ultralytics YOLO when requested or in auto mode (if torch+ultralytics and .pt exist)
        if preferred in ("auto", "yolo"):
            has_yolo = (
                importlib.util.find_spec("ultralytics") is not None
                and importlib.util.find_spec("torch") is not None
                and yolo_path.is_file()
            )
            if has_yolo:
                try:
                    import torch
                    from ultralytics import YOLO

                    self.model = YOLO(str(yolo_path))
                    self.model.overrides["conf"] = self.obj_config.min_confidence
                    self.model.overrides["device"] = "cuda" if torch.cuda.is_available() else "cpu"
                    self.model.overrides["iou"] = 0.45

                    dummy_input = torch.zeros((1, 3, 640, 480)).to(self.model.device)
                    self.model(dummy_input, verbose=False)
                    self.backend_name = "yolo"
                    print(f" [x] ObjectDetector initialized using YOLO ({yolo_path.name})")
                    return
                except Exception as exc:
                    print(f" [!] YOLO ObjectDetector init failed ({exc}); falling back...")
            elif preferred == "yolo":
                print(f" [!] YOLO requested but weights/ultralytics missing at '{yolo_path}'.")

        # 2. Try MediaPipe TFLite EfficientDet-Lite0 (~25 MB RAM, zero PyTorch)
        if preferred in ("auto", "mediapipe") and tflite_path.is_file():
            try:
                from mediapipe.tasks import python as mp_python
                from mediapipe.tasks.python import vision as mp_vision

                min_score = float(
                    os.getenv("MEDIAPIPE_OBJECT_MIN_CONF", str(min(self.obj_config.min_confidence, 0.45)))
                )
                base_options = mp_python.BaseOptions(model_asset_path=str(tflite_path))
                options = mp_vision.ObjectDetectorOptions(
                    base_options=base_options,
                    score_threshold=min_score,
                    max_results=5,
                )
                self.mp_detector = mp_vision.ObjectDetector.create_from_options(options)
                self.backend_name = "mediapipe"
                print(f" [x] ObjectDetector initialized using MediaPipe TFLite ({tflite_path.name})")
                return
            except Exception as exc:
                print(f" [!] MediaPipe ObjectDetector init failed ({exc}); disabling object detector.")

        self.backend_name = "disabled"
        print(" [i] ObjectDetector running in disabled fallback mode (no model weights available).")

    def process(self, frame, visualize=False, **kwargs) -> bool:
        self.last_detected_objects = []
        if self.backend_name == "disabled":
            return False

        self.frame_count += 1
        if self.frame_count % self.detection_interval != 0:
            return False

        if self.backend_name == "yolo":
            return self._process_yolo(frame, visualize=visualize)
        if self.backend_name == "mediapipe":
            return self._process_mediapipe(frame, visualize=visualize)
        return False

    def _process_yolo(self, frame, visualize: bool = False) -> bool:
        try:
            orig_h, orig_w = frame.shape[:2]
            new_w = 320
            new_h = max(1, int(orig_h * (new_w / max(orig_w, 1))))
            resized_frame = cv2.resize(frame, (new_w, new_h))

            results = self.model(resized_frame, verbose=False)
            detected_items: list[dict] = []

            for result in results:
                for box in result.boxes:
                    cls = int(box.cls)
                    conf = float(box.conf)
                    if cls in self.class_map and conf > self.obj_config.min_confidence:
                        label = self.class_map[cls]
                        detected_items.append({"label": label, "confidence": round(conf, 4)})
                        if visualize:
                            x1, y1, x2, y2 = box.xyxy[0]
                            x1 = int(x1 * (orig_w / new_w))
                            y1 = int(y1 * (orig_h / new_h))
                            x2 = int(x2 * (orig_w / new_w))
                            y2 = int(y2 * (orig_h / new_h))
                            cv2.rectangle(frame, (x1, y1), (x2, y2), (0, 0, 255), 2)
                            cv2.putText(
                                frame,
                                f"{label} {conf:.2f}",
                                (x1, max(12, y1 - 10)),
                                cv2.FONT_HERSHEY_SIMPLEX,
                                0.5,
                                (0, 0, 255),
                                1,
                            )

            self.last_detected_objects = detected_items
            self.last_detection_time = datetime.now()
            return len(detected_items) > 0
        except Exception:
            return False

    def _process_mediapipe(self, frame, visualize: bool = False) -> bool:
        try:
            import mediapipe as mp

            orig_h, orig_w = frame.shape[:2]
            new_w = min(orig_w, 320)
            new_h = max(1, int(orig_h * (new_w / max(orig_w, 1))))
            resized = cv2.resize(frame, (new_w, new_h)) if orig_w > new_w else frame
            rgb = cv2.cvtColor(resized, cv2.COLOR_BGR2RGB)
            mp_image = mp.Image(image_format=mp.ImageFormat.SRGB, data=rgb)

            detection_result = self.mp_detector.detect(mp_image)
            detected_items: list[dict] = []

            for det in detection_result.detections:
                if not det.categories:
                    continue
                cat = det.categories[0]
                label = (cat.category_name or "").strip().lower()
                score = float(cat.score)
                if label in _PROHIBITED_COCO_LABELS:
                    detected_items.append({"label": label, "confidence": round(score, 4)})
                    if visualize:
                        bbox = det.bounding_box
                        scale_x = orig_w / max(resized.shape[1], 1)
                        scale_y = orig_h / max(resized.shape[0], 1)
                        x1 = int(bbox.origin_x * scale_x)
                        y1 = int(bbox.origin_y * scale_y)
                        x2 = int((bbox.origin_x + bbox.width) * scale_x)
                        y2 = int((bbox.origin_y + bbox.height) * scale_y)
                        cv2.rectangle(frame, (x1, y1), (x2, y2), (0, 0, 255), 2)
                        cv2.putText(
                            frame,
                            f"{label} {score:.2f}",
                            (x1, max(12, y1 - 10)),
                            cv2.FONT_HERSHEY_SIMPLEX,
                            0.5,
                            (0, 0, 255),
                            1,
                        )

            self.last_detected_objects = detected_items
            self.last_detection_time = datetime.now()
            return len(detected_items) > 0
        except Exception:
            return False

    def close(self):
        if self.mp_detector is not None:
            try:
                self.mp_detector.close()
            except Exception:
                pass
            self.mp_detector = None
        self.model = None
