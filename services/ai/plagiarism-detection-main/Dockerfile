FROM python:3.11-slim

ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1
ENV PORT=7860

# System dependencies for PyMuPDF, tree-sitter, and RAR/ZIP extraction
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    python3-dev \
    git \
    p7zip-full \
    && rm -rf /var/lib/apt/lists/*

# Create non-root user (uid 1000) required by Hugging Face Spaces
RUN useradd -m -u 1000 user

WORKDIR /app

COPY requirements.txt .

# Install CPU-only PyTorch first to save ~3 GB of image size on free cloud hosts
RUN pip install --no-cache-dir --upgrade pip && \
    pip install --no-cache-dir torch --index-url https://download.pytorch.org/whl/cpu && \
    pip install --no-cache-dir -r requirements.txt

# Pre-download English spaCy model (optional build arg for additional models)
ARG SPACY_MODELS="en_core_web_sm"
RUN for model in $SPACY_MODELS; do python -m spacy download "$model"; done

# Switch to non-root user and pre-cache NLTK + SentenceTransformer models in user home
USER user
ENV HOME=/home/user
ENV PATH="/home/user/.local/bin:${PATH}"
ENV HF_HOME=/home/user/.cache/huggingface
ENV NLTK_DATA=/home/user/nltk_data

RUN python -m nltk.downloader -d /home/user/nltk_data stopwords

RUN python -c "from sentence_transformers import SentenceTransformer; \
SentenceTransformer('all-MiniLM-L6-v2'); \
SentenceTransformer('flax-sentence-embeddings/st-codesearch-distilroberta-base')"

COPY --chown=user:user . /app

EXPOSE 7860

# Default to HTTP API (Hugging Face Spaces / Cloud). Override CMD for RabbitMQ worker mode.
CMD ["uvicorn", "api.server:app", "--host", "0.0.0.0", "--port", "7860"]
