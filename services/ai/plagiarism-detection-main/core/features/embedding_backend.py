from __future__ import annotations

import importlib.util
import time
from typing import Any

import numpy as np
from sklearn.feature_extraction.text import HashingVectorizer

import config

_EMBEDDING_DIM = 384
_local_model_cache: dict[str, Any] = {}
_word_vectorizer = HashingVectorizer(
    n_features=_EMBEDDING_DIM,
    ngram_range=(1, 2),
    alternate_sign=True,
    norm="l2",
    lowercase=True,
)
_char_vectorizer = HashingVectorizer(
    n_features=_EMBEDDING_DIM,
    analyzer="char_wb",
    ngram_range=(3, 5),
    alternate_sign=True,
    norm="l2",
    lowercase=True,
)


def _has_sentence_transformers() -> bool:
    return importlib.util.find_spec("sentence_transformers") is not None


def get_active_provider() -> str:
    """Resolves the active embedding backend based on config and installed libraries."""
    configured = config.EMBEDDING_PROVIDER
    if configured in ("local", "hf_inference", "lightweight"):
        if configured == "local" and not _has_sentence_transformers():
            return "hf_inference" if config.HF_API_TOKEN else "lightweight"
        if configured == "hf_inference" and not config.HF_API_TOKEN:
            return "lightweight"
        return configured

    # "auto"
    if _has_sentence_transformers():
        return "local"
    if config.HF_API_TOKEN:
        return "hf_inference"
    return "lightweight"


def _normalize_rows(matrix: np.ndarray) -> np.ndarray:
    arr = np.asarray(matrix, dtype=np.float32)
    if arr.ndim == 1:
        arr = arr[np.newaxis, :]
    norms = np.linalg.norm(arr, axis=1, keepdims=True)
    norms = np.where(norms == 0, 1.0, norms)
    return (arr / norms).astype(np.float32)


def _encode_lightweight(texts: list[str]) -> np.ndarray:
    """
    Zero-PyTorch, low-RAM (~1 MB) 384-dim dense unit-normalized cosine representation
    combining word 1-2 grams and character 3-5 grams via scikit-learn HashingVectorizer.
    """
    safe_texts = [t if t and t.strip() else " " for t in texts]
    word_vecs = _word_vectorizer.transform(safe_texts).toarray().astype(np.float32)
    char_vecs = _char_vectorizer.transform(safe_texts).toarray().astype(np.float32)
    combined = 0.65 * word_vecs + 0.35 * char_vecs
    return _normalize_rows(combined)


def _pool_hf_response(raw: Any, expected_count: int) -> np.ndarray:
    """Converts HF Router feature-extraction JSON (2D or 3D token embeddings) into (N, D) float32."""
    arr = np.asarray(raw, dtype=np.float32)
    if arr.ndim == 1:
        return _normalize_rows(arr[np.newaxis, :])
    if arr.ndim == 2:
        # Single input returned as (seq_len, dim) vs batch of (N, dim)
        if expected_count == 1 and arr.shape[0] != 1:
            return _normalize_rows(arr.mean(axis=0, keepdims=True))
        return _normalize_rows(arr)
    if arr.ndim == 3:
        # (N, seq_len, dim) -> mean-pool over tokens
        return _normalize_rows(arr.mean(axis=1))
    raise ValueError(f"Unexpected embedding response shape from HF Inference API: {arr.shape}")


def _encode_hf_inference(texts: list[str]) -> np.ndarray:
    """Calls Hugging Face Inference Router for 384-dim semantic embeddings with automatic fallback."""
    import httpx

    model_id = config.HF_INFERENCE_MODEL or "sentence-transformers/all-MiniLM-L6-v2"
    url = f"https://router.huggingface.co/hf-inference/models/{model_id}/pipeline/feature-extraction"
    headers = {
        "Authorization": f"Bearer {config.HF_API_TOKEN}",
        "Content-Type": "application/json",
    }

    safe_texts = [t if t and t.strip() else " " for t in texts]
    batch_size = 16
    all_batches: list[np.ndarray] = []

    try:
        with httpx.Client(timeout=config.HF_INFERENCE_TIMEOUT_SECONDS) as client:
            for start in range(0, len(safe_texts), batch_size):
                batch = safe_texts[start : start + batch_size]
                payload = {"inputs": batch, "options": {"wait_for_model": True}}

                resp = None
                for attempt in range(2):
                    resp = client.post(url, headers=headers, json=payload)
                    if resp.status_code == 503 and attempt == 0:
                        time.sleep(5)
                        continue
                    break

                if resp is None or resp.status_code != 200:
                    status = resp.status_code if resp is not None else "no-response"
                    preview = resp.text[:200] if resp is not None and resp.text else ""
                    raise RuntimeError(f"HF Inference returned HTTP {status}: {preview}")

                vecs = _pool_hf_response(resp.json(), expected_count=len(batch))
                if vecs.shape[1] != _EMBEDDING_DIM:
                    # Keep uniform dimensionality if a custom HF model differs
                    all_batches.append(vecs)
                else:
                    all_batches.append(vecs)

        return np.vstack(all_batches).astype(np.float32)
    except Exception as exc:
        print(
            f" [!] HF Inference API embedding failed ({type(exc).__name__}: {exc}). "
            "Falling back to lightweight scikit-learn embeddings."
        )
        return _encode_lightweight(texts)


def _encode_local(texts: list[str], model_name: str) -> np.ndarray:
    from sentence_transformers import SentenceTransformer

    if model_name not in _local_model_cache:
        _local_model_cache[model_name] = SentenceTransformer(model_name)
    model = _local_model_cache[model_name]
    vecs = model.encode(
        texts,
        normalize_embeddings=True,
        show_progress_bar=False,
        batch_size=32,
    )
    return np.asarray(vecs, dtype=np.float32)


def encode_texts(texts: list[str], model_name: str) -> np.ndarray:
    """
    Encodes a list of text/code strings into unit-normalized float32 embeddings
    using the configured backend (local PyTorch, HF Inference API, or lightweight).
    """
    if not texts:
        return np.zeros((0, _EMBEDDING_DIM), dtype=np.float32)

    provider = get_active_provider()
    if provider == "local":
        return _encode_local(texts, model_name)
    if provider == "hf_inference":
        return _encode_hf_inference(texts)
    return _encode_lightweight(texts)
