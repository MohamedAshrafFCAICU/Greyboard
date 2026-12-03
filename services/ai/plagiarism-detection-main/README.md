# Plagiarism Detection System

A multi-strategy plagiarism detection engine that supports both **text documents** (PDF, DOCX, TXT, Markdown) and **source code** (Python, Java, C/C++, JavaScript, TypeScript, C#). The system operates as an asynchronous RabbitMQ worker: it consumes plagiarism-check requests from a queue, runs a full detection pipeline, and publishes structured JSON reports back to a response queue.

---

## Table of Contents

- [Architecture Overview](#architecture-overview)
- [Project Structure](#project-structure)
- [Pipeline Flow](#pipeline-flow)
  - [1. Message Reception](#1-message-reception)
  - [2. Ingestion](#2-ingestion)
  - [3. Preprocessing](#3-preprocessing)
  - [4. Feature Extraction](#4-feature-extraction)
  - [5. Detection (All-Pairs Comparison)](#5-detection-all-pairs-comparison)
  - [6. Score Fusion and Verdict Classification](#6-score-fusion-and-verdict-classification)
  - [7. Report Generation](#7-report-generation)
- [Algorithms in Detail](#algorithms-in-detail)
  - [Syntax Detection -- N-Gram Overlap and LCS](#syntax-detection----n-gram-overlap-and-lcs)
  - [Fingerprint Detection -- MinHash and Jaccard Similarity](#fingerprint-detection----minhash-and-jaccard-similarity)
  - [Semantic Detection -- Sentence Embeddings and Cosine Similarity](#semantic-detection----sentence-embeddings-and-cosine-similarity)
  - [Structural Detection -- AST Subtree Hashing (Code Only)](#structural-detection----ast-subtree-hashing-code-only)
  - [Weighted Fusion](#weighted-fusion)
- [Configuration Reference](#configuration-reference)
- [RabbitMQ Message Format](#rabbitmq-message-format)
- [Running the System](#running-the-system)
  - [Running with Docker (Recommended)](#running-with-docker-recommended)
  - [Running without Docker](#running-without-docker)
- [Supported File Types](#supported-file-types)
- [Dependencies](#dependencies)

---

## Architecture Overview

![Plagiarism Detection Architecture](plagiarism%20detection%20arch.png)

The system follows a modular pipeline architecture. A RabbitMQ worker listens on a request queue, processes incoming batches of submissions through a multi-stage detection pipeline, and publishes per-submission plagiarism reports to a response queue.

The pipeline branches depending on the input type:

- **Text pipeline**: applies NLP-based preprocessing (tokenization, stopword removal, lemmatization) followed by TF-IDF, n-gram, and sentence-embedding feature extraction.
- **Code pipeline**: applies AST-based preprocessing (tree-sitter parsing, identifier/literal normalization) followed by token n-gram, AST subtree hashing, and code-embedding feature extraction.
- **ZIP pipeline**: extracts archive contents, classifies files as code or text, pools them separately, runs both pipelines, and aggregates results back to their source submissions with per-file granularity.

All pipelines converge at the **detection** stage (all-pairs syntax, fingerprint, semantic, and optionally structural comparison), then pass through **score fusion** to produce a single composite score per document pair.

---

## Project Structure

```
plagiarism_detection/
|
|-- api/
|   |-- rabbitmq_worker.py          # RabbitMQ consumer, message parsing, orchestration
|
|-- core/
|   |-- pipeline.py                  # High-level pipeline entry points
|   |
|   |-- ingestion/                   # File parsing and archive extraction
|   |   |-- text_parser.py           # PDF, DOCX, TXT, Markdown parser
|   |   |-- code_parser.py           # Source code reader with language detection
|   |   |-- zip_extractor.py         # ZIP/RAR extraction, validation, inventory
|   |
|   |-- preprocessing/               # Document normalization
|   |   |-- text_preprocessor/       # Text NLP pipeline
|   |   |   |-- pipeline.py          # Orchestrates clean -> tokenize -> filter -> lemmatize
|   |   |   |-- cleaner.py           # Unicode normalization, URL/email/number removal
|   |   |   |-- tokenizer.py         # spaCy-based sentence-aware tokenization
|   |   |   |-- stopword_filter.py   # NLTK stopword removal
|   |   |   |-- lemmatizer.py        # spaCy lemmatization
|   |   |
|   |   |-- code_preprocessor/       # Code normalization pipeline
|   |       |-- pipeline.py          # Orchestrates parse -> AST -> normalize
|   |       |-- ast_parser.py        # tree-sitter AST parsing (7 languages)
|   |       |-- normalizer.py        # Identifier/literal normalization, comment stripping
|   |
|   |-- features/                    # Feature extraction
|   |   |-- text_features/
|   |   |   |-- pipeline.py          # Fits TF-IDF vectorizer, extracts all text features
|   |   |   |-- ngrams.py            # Character/word n-gram (shingle) generation
|   |   |   |-- tfidf.py             # TF-IDF vectorization via scikit-learn
|   |   |   |-- embeddings.py        # Sentence-BERT embeddings (all-MiniLM-L6-v2)
|   |   |
|   |   |-- code_features/
|   |       |-- pipeline.py          # Extracts all code features
|   |       |-- token_ngrams.py      # Token-level n-gram generation from normalized AST
|   |       |-- ast_hash.py          # Subtree hashing for structural fingerprinting
|   |       |-- code_embeddings.py   # Code embeddings (st-codesearch-distilroberta-base)
|   |
|   |-- detection/                   # Pairwise comparison algorithms
|   |   |-- syntax/
|   |   |   |-- string_match.py      # All-pairs n-gram overlap + LCS
|   |   |   |-- ngram_overlap.py     # Precision, recall, F1 on shingle sets
|   |   |   |-- lcs.py               # Longest Common Subsequence
|   |   |
|   |   |-- fingerprint/
|   |   |   |-- fingerprint.py       # All-pairs MinHash + exact Jaccard
|   |   |   |-- minhash.py           # MinHash signature construction
|   |   |   |-- lsh_index.py         # Locality-Sensitive Hashing index
|   |   |
|   |   |-- semantic/
|   |   |   |-- semantic.py          # All-pairs cosine similarity on embeddings
|   |   |   |-- semantic_index.py    # In-memory cosine index with chunk-level matching
|   |   |
|   |   |-- structural/
|   |       |-- ast_match.py         # All-pairs AST subtree Jaccard (code only)
|   |
|   |-- score/                       # Score normalization and fusion
|   |   |-- _types.py                # Verdict, DetectorScore, PairVerdict
|   |   |-- normalizers.py           # Per-detector raw metrics -> [0,1] score
|   |   |-- fusion.py                # Weighted fusion, threshold classification
|   |   |-- file_aggregator.py       # Per-file aggregation for ZIP submissions
|   |
|   |-- reporting/
|       |-- report_generator.py      # JSON report generation (single-file and ZIP)
|
|-- config.py                        # All configurable parameters and thresholds
|-- requirements.txt                 # Python dependencies
|-- Dockerfile                       # Container build (Python 3.11-slim)
|-- docker-compose.yml               # Multi-service deployment (RabbitMQ + Worker)
|-- .env                             # Environment variable overrides
```

---

## Pipeline Flow

The detection pipeline executes in seven sequential stages. Each stage feeds its output into the next.

### 1. Message Reception

**Module**: `api/rabbitmq_worker.py`

The RabbitMQ worker (`main()`) establishes a persistent connection to the message broker using the `pika` library. It declares two durable queues:

| Queue | Purpose |
|---|---|
| `plagiarism-check-queue` | Incoming plagiarism check requests |
| `plagiarism-result-queue` | Outgoing result reports |

When a message arrives, the `process_message()` function:

1. Parses the JSON body to extract `AssignmentId`, `SubmissionObjects`, and `Options` (language, risk threshold).
2. Resolves each submission's file path relative to `SUBMISSIONS_BASE_PATH`.
3. Determines the submission type -- if any file is a ZIP/RAR archive, it routes to the **ZIP pipeline**; otherwise, it determines whether the files are code or text based on extension, and routes to the appropriate **single-file pipeline**.
4. Handles edge cases: directory paths (resolves to first child file), extensionless files (copies with the declared extension), and missing paths (skips with warnings).

### 2. Ingestion

**Modules**: `core/ingestion/text_parser.py`, `core/ingestion/code_parser.py`, `core/ingestion/zip_extractor.py`

The ingestion layer converts raw files into strings that the preprocessors can consume.

**Text Parser** (`text_parser.parse()`):
- **PDF**: Extracts text page-by-page using PyMuPDF (`fitz`).
- **DOCX**: Extracts paragraph text using `python-docx`.
- **Markdown**: Strips formatting (headings, links, images, code blocks, emphasis) to produce plain prose.
- **TXT**: Reads raw UTF-8 content.

**Code Parser** (`code_parser.parse()`):
- Reads the source file as UTF-8.
- Detects the programming language from the file extension.
- Returns a dict: `{ "source": <raw code>, "language": <detected language>, "filename": <basename> }`.

**ZIP Extractor** (`zip_extractor.extract_zip()`):
- Validates the archive before extraction with security checks against:
  - Path traversal (`..` in member paths or absolute paths)
  - Zip bombs (total extracted size exceeding 100 MB)
  - Excessive file count (more than 200 files)
  - Oversized individual files (more than 10 MB each)
  - Nested archives (ZIP-inside-ZIP)
- Extracts to a temporary working directory.
- Walks the extracted directory tree, skipping build output, IDE configs, and binary artifacts.
- Classifies every file as `code`, `text`, or `skip` based on its extension.
- Returns a `ZipInventory` with categorized file lists and the extraction path.
- Supports RAR archives via 7-Zip or WinRAR/UnRAR command-line tools.

### 3. Preprocessing

**Modules**: `core/preprocessing/text_preprocessor/`, `core/preprocessing/code_preprocessor/`

Preprocessing normalizes raw content into token sequences that the feature extractors consume.

#### Text Preprocessing Pipeline

The text pipeline (`preprocess()`) executes five sequential steps:

| Step | Module | Description |
|---|---|---|
| Parse | `text_parser.py` | Extract plain text from the document format |
| Clean | `cleaner.py` | Unicode normalization (NFKD), lowercasing, strip URLs, emails, numbers, and punctuation |
| Tokenize | `tokenizer.py` | Sentence-aware word splitting using a spaCy language model |
| Filter | `stopword_filter.py` | Remove stopwords using NLTK's language-specific stopword lists |
| Lemmatize | `lemmatizer.py` | Reduce tokens to base forms using spaCy's lemmatizer |

The output is a `PreprocessedDocument` containing:
- `tokens`: flat list of lemmatized tokens (used for n-gram and LCS operations)
- `sentences`: sentence-grouped token lists (used for per-sentence n-gram generation)
- `clean_text`: the cleaned text before lemmatization (used for SBERT embedding input)
- Metadata: file path, language code, token count, counts of removed URLs/emails/numbers

**Supported languages**: English, French, German, Spanish, Portuguese, Italian, Dutch, Russian. Each language uses its own spaCy model and NLTK stopword list.

#### Code Preprocessing Pipeline

The code pipeline (`preprocess_code()`) executes three steps:

| Step | Module | Description |
|---|---|---|
| Parse | `code_parser.py` | Read source code and detect programming language from extension |
| AST Parse | `ast_parser.py` | Parse source code into an AST using tree-sitter grammars |
| Normalize | `normalizer.py` | Walk the AST: strip comments, replace identifiers with `VAR_N` tokens, replace literals with `LIT_N` tokens |

The output is a `PreprocessedCode` containing:
- `tokens`: flattened list of normalized AST node types and placeholder tokens
- `source`: original source code (used for code embedding input)
- `ast_tree`: the normalized AST dict (used for subtree hashing)
- Metadata: file path, language, token count

The identifier and literal normalization is critical: it makes the system resilient to variable renaming and constant changes, which are common plagiarism obfuscation strategies.

### 4. Feature Extraction

**Modules**: `core/features/text_features/`, `core/features/code_features/`

Feature extraction transforms preprocessed documents into numeric representations suitable for pairwise comparison.

#### Text Features

The text feature pipeline (`fit_pipeline()` + `extract_features_bulk()`) produces three feature types per document:

| Feature | Module | Description |
|---|---|---|
| **TF-IDF Vector** | `tfidf.py` | Sparse term-frequency / inverse-document-frequency vector. The vectorizer is fit on the current batch with configurable `min_df` (2), `max_df` (0.95), and `max_features` (50,000). Uses sublinear TF scaling. |
| **N-Gram Shingles** | `ngrams.py` | Set of word-level n-grams (default n=3) extracted from the token sequence. Used for exact and approximate set-overlap comparisons. |
| **Sentence Embedding** | `embeddings.py` | Dense 384-dimensional vector from the `all-MiniLM-L6-v2` Sentence-BERT model. Long documents are split into chunks; chunk-level vectors are stored alongside the mean vector for fine-grained comparison. |

#### Code Features

The code feature pipeline (`fit_code_pipeline()` + `extract_code_features_bulk()`) produces three feature types per file:

| Feature | Module | Description |
|---|---|---|
| **Token N-Grams** | `token_ngrams.py` | Set of n-grams (default n=3) over the normalized AST token sequence (with identifiers/literals replaced). |
| **AST Subtree Hashes** | `ast_hash.py` | Set of hash strings computed by recursively hashing AST subtrees. Captures structural patterns independent of naming or formatting. |
| **Code Embedding** | `code_embeddings.py` | Dense vector from the `flax-sentence-embeddings/st-codesearch-distilroberta-base` model, encoding the semantic meaning of the source code. |

### 5. Detection (All-Pairs Comparison)

**Module**: `core/detection/`

The detection stage compares every unique pair of documents using multiple independent strategies. For N documents, this produces N*(N-1)/2 comparison results per strategy.

#### Syntax Detection (`detection/syntax/`)

Computes two metrics per pair:

- **N-Gram Overlap**: Treats each document's n-grams as a set. Computes precision (fraction of query n-grams found in candidate), recall (fraction of candidate n-grams found in query), and F1 (harmonic mean).
- **Longest Common Subsequence (LCS)**: Finds the longest ordered subsequence of tokens common to both documents. Reports the LCS length and coverage (LCS length divided by the length of the shorter document).

Both metrics are combined into a `StringMatchResult`.

#### Fingerprint Detection (`detection/fingerprint/`)

Computes two Jaccard similarity measures per pair:

- **Estimated Jaccard (MinHash)**: Each document's n-gram set is compressed into a fixed-size MinHash signature (128 permutations). The Jaccard similarity is estimated by comparing signatures, providing O(1) comparison time regardless of set size.
- **Exact Jaccard**: The standard set intersection over union, computed directly on the n-gram shingle sets for ground-truth accuracy.

The MinHash approach enables approximate near-duplicate detection that scales efficiently.

#### Semantic Detection (`detection/semantic/`)

Measures meaning-level similarity using dense vector representations:

1. All document embeddings are collected into a normalized matrix.
2. For each pair, the system computes the maximum cosine similarity across all chunk pairs (chunk-level matching). This handles cases where two documents share a copied passage but differ overall -- the copied chunk pair will produce a high similarity even if the full-document vectors average it away.

This detector catches paraphrased plagiarism that syntax-based methods miss.

#### Structural Detection (`detection/structural/`) -- Code Only

Compares the structural skeleton of two programs:

1. Each document's AST subtree hashes are treated as a set.
2. The Jaccard similarity of these hash sets measures how much structural overlap exists, independent of variable names, literal values, or formatting.

This detector identifies code that has been cosmetically modified but retains the same control flow and logic structure.

### 6. Score Fusion and Verdict Classification

**Modules**: `core/score/normalizers.py`, `core/score/fusion.py`, `core/score/file_aggregator.py`

#### Per-Detector Normalization

Each detector's raw metrics are normalized to a single `[0, 1]` score:

| Detector | Normalization Formula |
|---|---|
| **Syntax** | `0.45 * ngram_f1 + 0.55 * lcs_coverage` |
| **Fingerprint** | `0.20 * estimated_jaccard + 0.80 * exact_jaccard` |
| **Semantic** | Cosine similarity (already in `[0, 1]`) |
| **Structural** | Jaccard similarity (already in `[0, 1]`) |

#### Weighted Fusion

Normalized detector scores are fused into a single **composite score** per pair using a weighted average. If a detector did not produce a result for a pair (e.g., structural is absent for text), its weight is excluded and the remaining weights are re-normalized.

**Text weights** (default):

| Detector | Weight |
|---|---|
| Syntax | 0.20 |
| Fingerprint | 0.20 |
| Semantic | 0.60 |

**Code weights** (default):

| Detector | Weight |
|---|---|
| Fingerprint | 0.35 |
| Semantic | 0.30 |
| Structural | 0.25 |
| Syntax | 0.10 |

#### Verdict Classification

The composite score is classified against the **suspicious threshold** (default: 0.50):

| Composite Score | Verdict |
|---|---|
| >= 0.50 | `SUSPICIOUS` |
| < 0.50 | `CLEAR` |

The threshold can be overridden per request via the `RiskThreshold` option in the message payload.

#### ZIP Aggregation

For ZIP submissions, the `file_aggregator` module groups per-file pair verdicts back to their source submissions. The aggregation strategy is **max**: a submission's overall score is the highest score among any of its constituent files. If any file is flagged as `SUSPICIOUS`, the entire submission is marked as cheated. The aggregation output includes a per-file breakdown showing exactly which files were flagged and which submissions they matched against.

### 7. Report Generation

**Module**: `core/reporting/report_generator.py`

The report generator produces JSON reports scoped to individual submissions. Report versions:

- **v3.0.0** (current): Used for both single-file and ZIP submissions. ZIP reports include a `fileResults` array with per-file breakdown.

Each report includes:

| Field | Description |
|---|---|
| `submissionId` | The focal submission being reported on |
| `assignmentId` | The assignment context |
| `category` | `"Text"`, `"Code"`, or `"Mixed"` |
| `isCheated` | `true` if any match involving this submission is `SUSPICIOUS` |
| `riskScore` | Highest composite score among this submission's matches |
| `overallRiskLevel` | `"none"` / `"low"` / `"moderate"` / `"high"` / `"critical"` |
| `confidence` | Same as `riskScore` (probability confidence) |
| `matches` | Array of suspicious matches (only pairs above the threshold) |
| `configuration` | Snapshot of weights and thresholds used during analysis |


---

## Algorithms in Detail

### Syntax Detection -- N-Gram Overlap and LCS

**N-Gram Overlap** breaks each document into overlapping subsequences of `n` consecutive tokens (default n=3). For example, the token sequence `[a, b, c, d]` with n=3 yields the shingle set `{(a,b,c), (b,c,d)}`. The overlap between two documents is measured using standard set-based precision, recall, and F1:

```
precision = |shingles_A intersection shingles_B| / |shingles_A|
recall    = |shingles_A intersection shingles_B| / |shingles_B|
f1        = 2 * precision * recall / (precision + recall)
```

**Longest Common Subsequence (LCS)** finds the longest ordered sequence of tokens that appears in both documents (not necessarily contiguous). Coverage is normalized by the length of the shorter document:

```
coverage = lcs_length / min(len(tokens_A), len(tokens_B))
```

LCS captures sequential similarity that set-based n-gram overlap can miss.

### Fingerprint Detection -- MinHash and Jaccard Similarity

**Exact Jaccard** computes the standard set-based similarity:

```
jaccard = |shingles_A intersection shingles_B| / |shingles_A union shingles_B|
```

**MinHash** approximates Jaccard using a compact fixed-size signature. Each document's shingle set is compressed into 128 hash values (permutations). Two documents' Jaccard similarity is estimated by counting the fraction of matching hash slots:

```
estimated_jaccard = (number of matching slots) / (total slots = 128)
```

MinHash provides probabilistic guarantees: with 128 permutations, the estimation error is approximately 1/sqrt(128) ~ 0.088. The technique is especially valuable at scale because comparison time is O(1) per pair regardless of document size.

### Semantic Detection -- Sentence Embeddings and Cosine Similarity

Documents are encoded into dense vector representations using pre-trained transformer models:

- **Text**: `all-MiniLM-L6-v2` (384-dimensional, Sentence-BERT)
- **Code**: `flax-sentence-embeddings/st-codesearch-distilroberta-base`

Long documents are split into chunks to handle token length limits. Each chunk produces its own embedding vector. For pairwise comparison, the system computes the **maximum cosine similarity** across all chunk pairs:

```
similarity = max over all (chunk_i of A, chunk_j of B): cosine(chunk_i, chunk_j)
```

This max-chunk strategy ensures that even if a small passage was copied between two otherwise different documents, the system detects the overlap at the chunk level.

Cosine similarity measures the angle between two vectors:

```
cosine(a, b) = dot(a, b) / (||a|| * ||b||)
```

Since all vectors are unit-normalized at index construction time, cosine reduces to a simple dot product.

### Structural Detection -- AST Subtree Hashing (Code Only)

Source code is parsed into an Abstract Syntax Tree (AST) using tree-sitter. The AST is normalized:

1. **Comments** are stripped entirely.
2. **Identifiers** (variable names, function names, type names) are replaced with sequential placeholders (`VAR_0`, `VAR_1`, ...). Consistent renaming ensures that the same original identifier always maps to the same placeholder within a file.
3. **Literals** (strings, numbers, characters) are replaced with sequential placeholders (`LIT_0`, `LIT_1`, ...).

The normalized AST is then hashed at every subtree to produce a set of structural fingerprints. The Jaccard similarity of two files' subtree hash sets measures structural overlap:

```
structural_similarity = |hashes_A intersection hashes_B| / |hashes_A union hashes_B|
```

This catches plagiarism where the code logic is preserved but variable names, string constants, and formatting are changed.

### Weighted Fusion

Individual detector scores are combined using a weighted average. Weights reflect each detector's reliability for the given content type:

```
composite = sum(weight_i * score_i for each present detector) / sum(weight_i for each present detector)
```

If a detector is absent for a pair (e.g., structural detection is not applicable to text), its weight is excluded and the remaining weights are automatically re-normalized. This ensures the composite score remains in `[0, 1]` regardless of which detectors are active.

---

## Configuration Reference

All configurable parameters are defined in `config.py`. Key settings:

| Parameter | Default | Description |
|---|---|---|
| `DEFAULT_NGRAM` | 3 | N-gram size for text shingles |
| `DEFAULT_CODE_NGRAM` | 3 | N-gram size for code token shingles |
| `DEFAULT_MODEL` | `all-MiniLM-L6-v2` | Sentence embedding model for text |
| `DEFAULT_CODE_MODEL` | `st-codesearch-distilroberta-base` | Embedding model for code |
| `MIN_HASH_NUM_PERM` | 128 | Number of MinHash permutations |
| `SUSPICIOUS_THRESHOLD` | 0.50 | Composite score threshold for `SUSPICIOUS` verdict |
| `DEFAULT_TFIDF_MIN_DF` | 2 | Minimum document frequency for TF-IDF terms |
| `DEFAULT_TFIDF_MAX_DF` | 0.95 | Maximum document frequency for TF-IDF terms |
| `DEFAULT_TFIDF_MAX_FEATURES` | 50,000 | Maximum vocabulary size for TF-IDF |
| `MAX_ZIP_SIZE_BYTES` | 100 MB | Maximum total extracted size from a ZIP |
| `MAX_ZIP_FILE_COUNT` | 200 | Maximum number of files inside a ZIP |
| `MAX_SINGLE_FILE_BYTES` | 10 MB | Maximum size per individual file in a ZIP |

---

## RabbitMQ Message Format

### Request Message (Input)

Published to the `plagiarism-check-queue`:

```json
{
  "AssignmentId": "assignment-uuid",
  "SubmissionObjects": [
    {
      "SubmissionId": "submission-uuid-1",
      "Path": "relative/path/to/file1.pdf",
      "FileExtension": ".pdf"
    },
    {
      "SubmissionId": "submission-uuid-2",
      "Path": "relative/path/to/file2.pdf",
      "FileExtension": ".pdf"
    }
  ],
  "Options": {
    "Language": "en",
    "RiskThreshold": 50
  }
}
```

- `Path` is resolved relative to `SUBMISSIONS_BASE_PATH`.
- `FileExtension` is used as a fallback when the file has no extension.
- `RiskThreshold` accepts values 0--100 (automatically divided by 100 if greater than 1.0).
- `Language` controls the spaCy/NLTK language model for text preprocessing (default: `"en"`).

### Response Message (Output)

Published to the `plagiarism-result-queue`:

```json
{
  "AssignmentId": "assignment-uuid",
  "Status": "completed",
  "Error": null,
  "ProcessedAt": "2026-06-16T12:00:00+00:00",
  "DurationMs": 4523,
  "Summary": {
    "TotalSubmissions": 5,
    "TotalPairsAnalyzed": 10,
    "SuspiciousPairsCount": 2,
    "ClearPairsCount": 8,
    "HighestScore": 0.87,
    "AverageScore": 0.34
  },
  "Submissions": [
    {
      "AssignmentSubmissionId": "submission-uuid-1",
      "Confidence": 0.87,
      "Category": "Text",
      "RiskScore": 0.87,
      "ReportJson": "{ ... serialized JSON report ... }",
      "IsCheated": true
    }
  ]
}
```

---

## Running the System

### Running with Docker (Recommended)

Docker Compose provisions both RabbitMQ and the detection worker in a single command.

#### Prerequisites

- Docker Engine 20.10+
- Docker Compose v2+

#### Step 1: Configure environment variables

Create a `.env` file in the project root (or edit the existing one):

```env
RABBITMQ_HOST=localhost
RABBITMQ_PORT=5672
RABBITMQ_USER=admin
RABBITMQ_PASS=admin
RABBITMQ_VHOST=/
RABBITMQ_REQUEST_QUEUE=plagiarism-check-queue
RABBITMQ_RESPONSE_QUEUE=plagiarism-result-queue
SUBMISSIONS_BASE_PATH=/path/to/your/submissions/directory
```

The `SUBMISSIONS_BASE_PATH` must point to the directory on your host machine where submission files are stored. This directory will be bind-mounted into the worker container at `/submissions`.

#### Step 2: Build and start

```bash
docker compose up --build -d
```

This command:

1. Pulls the `rabbitmq:3-management` image.
2. Builds the worker image from the `Dockerfile`, which:
   - Installs system dependencies (`build-essential`, `python3-dev`, `git`, `p7zip-full`).
   - Installs all Python dependencies from `requirements.txt`.
   - Downloads NLTK stopword data.
   - Downloads all 8 spaCy language models (en, fr, de, es, pt, it, nl, ru).
   - Pre-downloads the two sentence-transformer models (`all-MiniLM-L6-v2` and `st-codesearch-distilroberta-base`) so they are baked into the image.
3. Starts the RabbitMQ broker on ports `5672` (AMQP) and `15672` (management UI).
4. Starts the plagiarism detection worker, which connects to RabbitMQ and begins consuming from the request queue.

#### Step 3: Verify

Check that both services are running:

```bash
docker compose ps
```

Access the RabbitMQ management dashboard at `http://localhost:15672` (login: `admin` / `admin`).

View worker logs:

```bash
docker compose logs -f worker
```

#### Step 4: Stop

```bash
docker compose down
```

To also remove persisted RabbitMQ data:

```bash
docker compose down -v
```

---

### Running without Docker

#### Prerequisites

- Python 3.11+
- A running RabbitMQ server (can be installed separately or run via Docker)
- (Optional) 7-Zip or WinRAR installed for RAR archive support

#### Step 1: Clone and set up a virtual environment

```bash
git clone <repository-url>
cd plagiarism_detection

python -m venv .venv

# On Linux/macOS:
source .venv/bin/activate

# On Windows:
.venv\Scripts\activate
```

#### Step 2: Install Python dependencies

```bash
pip install --upgrade pip
pip install -r requirements.txt
```

#### Step 3: Download NLP models and data

```bash
# NLTK stopwords
python -m nltk.downloader stopwords

# spaCy language models (install the ones you need; English is required at minimum)
python -m spacy download en_core_web_sm
python -m spacy download fr_core_news_sm
python -m spacy download de_core_news_sm
python -m spacy download es_core_news_sm
python -m spacy download pt_core_news_sm
python -m spacy download it_core_news_sm
python -m spacy download nl_core_news_sm
python -m spacy download ru_core_news_sm
```

The sentence-transformer models (`all-MiniLM-L6-v2` and `flax-sentence-embeddings/st-codesearch-distilroberta-base`) will be automatically downloaded from Hugging Face on first use and cached locally.

#### Step 4: Set up RabbitMQ

If you do not have RabbitMQ installed locally, you can run it via Docker independently:

```bash
docker run -d --name rabbitmq \
  -p 5672:5672 \
  -p 15672:15672 \
  -e RABBITMQ_DEFAULT_USER=admin \
  -e RABBITMQ_DEFAULT_PASS=admin \
  rabbitmq:3-management
```

Or install it natively following the [official RabbitMQ installation guide](https://www.rabbitmq.com/download.html).

#### Step 5: Configure environment variables

Create a `.env` file in the project root:

```env
RABBITMQ_HOST=localhost
RABBITMQ_PORT=5672
RABBITMQ_USER=admin
RABBITMQ_PASS=admin
RABBITMQ_VHOST=/
RABBITMQ_REQUEST_QUEUE=plagiarism-check-queue
RABBITMQ_RESPONSE_QUEUE=plagiarism-result-queue
SUBMISSIONS_BASE_PATH=/absolute/path/to/your/submissions/directory
```

#### Step 6: Start the worker

```bash
python api/rabbitmq_worker.py
```

The worker will connect to RabbitMQ (with up to 10 retries at 5-second intervals), declare the queues, and begin consuming messages. Output is logged to stdout.

To stop the worker, press `Ctrl+C`.

---

## Supported File Types

### Text Documents

| Extension | Format |
|---|---|
| `.pdf` | PDF (via PyMuPDF) |
| `.docx` | Microsoft Word |
| `.txt` | Plain text |
| `.md` | Markdown |

### Source Code

| Extension | Language |
|---|---|
| `.py` | Python |
| `.java` | Java |
| `.cpp` | C++ |
| `.c` | C |
| `.js` | JavaScript |
| `.ts` | TypeScript |
| `.cs` | C# |

### Archives

| Extension | Format |
|---|---|
| `.zip` | ZIP archive |
| `.rar` | RAR archive (requires 7-Zip or WinRAR) |

---

## Dependencies

| Category | Libraries |
|---|---|
| Text preprocessing | PyMuPDF, python-docx, spaCy, NLTK |
| Feature extraction | NumPy, SciPy, scikit-learn, sentence-transformers |
| Fingerprinting | datasketch (MinHash) |
| Code preprocessing | tree-sitter (>=0.23), tree-sitter-python, tree-sitter-java, tree-sitter-javascript, tree-sitter-c, tree-sitter-cpp, tree-sitter-c-sharp, tree-sitter-typescript |
| Message queue | pika (>=1.3.2) |
