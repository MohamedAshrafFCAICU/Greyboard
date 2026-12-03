FROM python:3.11-slim

ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1
ENV HF_HOME=/root/.cache/huggingface

WORKDIR /app

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    python3-dev \
    git \
    p7zip-full \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt .

RUN pip install --no-cache-dir --upgrade pip && \
    pip install --no-cache-dir -r requirements.txt

RUN python -m nltk.downloader stopwords

RUN python -m spacy download en_core_web_sm && \
    python -m spacy download fr_core_news_sm && \
    python -m spacy download de_core_news_sm && \
    python -m spacy download es_core_news_sm && \
    python -m spacy download pt_core_news_sm && \
    python -m spacy download it_core_news_sm && \
    python -m spacy download nl_core_news_sm && \
    python -m spacy download ru_core_news_sm

RUN python -c "from sentence_transformers import SentenceTransformer; \
SentenceTransformer('all-MiniLM-L6-v2'); \
SentenceTransformer('flax-sentence-embeddings/st-codesearch-distilroberta-base')"

COPY . .

CMD ["python", "api/rabbitmq_worker.py"]
