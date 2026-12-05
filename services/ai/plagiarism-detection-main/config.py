import os
from pathlib import Path
from dotenv import load_dotenv

SUPPORTED_CODE_EXTENSIONS = {".py", ".java", ".cpp", ".c", ".js", ".ts", ".cs"}
SUPPORTED_DOCUMENT_EXTENSIONS = {".pdf", ".docx", ".txt", ".md"}
SUPPORTED_ARCHIVE_EXTENSIONS = {".zip", ".rar"}

MAX_ZIP_SIZE_BYTES = 100 * 1024 * 1024      # 100 MB total extracted size
MAX_ZIP_FILE_COUNT = 200                     # max files inside a ZIP
MAX_SINGLE_FILE_BYTES = 10 * 1024 * 1024    # 10 MB per individual file

SKIP_DIRECTORIES = {
    ".git", "__pycache__", ".venv", "node_modules",
    ".idea", ".vs", ".vscode",               # IDE configs
    "bin", "obj", "out", "build", "dist",    # build output (.NET / Java / C++ / JS)
    "target",                                 # Maven / Gradle
    ".gradle", ".mvn",                        # build tool caches
    "packages", ".nuget",                     # NuGet / .NET
}
SKIP_FILE_PATTERNS = {"*.class", "*.dll", "*.exe", "*.o", "*.pyc", "*.pyo", "*.so", "*.pdb"}

SPACY_MODELS: dict[str, str] = {
    "en": "en_core_web_sm",
    "fr": "fr_core_news_sm",
    "de": "de_core_news_sm",
    "es": "es_core_news_sm",
    "pt": "pt_core_news_sm",
    "it": "it_core_news_sm",
    "nl": "nl_core_news_sm",
    "ru": "ru_core_news_sm",
}
NLTK_STOPWORDS: dict[str, str] = {
    "en": "english",    "fr": "french",     "de": "german",
    "es": "spanish",    "pt": "portuguese", "it": "italian",
    "nl": "dutch",      "ru": "russian",
}
DEFAULT_LANG = "en"
MIN_TOKEN_LEN = 2

DEFAULT_NGRAM = 3
DEFAULT_MODEL = "all-MiniLM-L6-v2" 

DEFAULT_TFIDF_MIN_DF = 2
DEFAULT_TFIDF_MAX_DF = 0.95
DEFAULT_TFIDF_MAX_FEATURES = 50_000
DEFAULT_TFIDF_SUBLINEAR_TF = True

MIN_HASH_NUM_PERM = 128

DEFAULT_CODE_NGRAM = 3
DEFAULT_CODE_MODEL = "flax-sentence-embeddings/st-codesearch-distilroberta-base"
DEFAULT_AST_MIN_DEPTH = 1

TEXT_WEIGHTS: dict[str, float] = {
    "syntax": 0.20,
    "fingerprint": 0.20,
    "semantic": 0.60,
}

CODE_WEIGHTS: dict[str, float] = {
    "fingerprint": 0.35,  
    "semantic": 0.30,
    "structural": 0.25,
    "syntax": 0.10,
}

DEFAULT_SUSPICIOUS_THRESHOLD = 0.50
SUSPICIOUS_THRESHOLD = DEFAULT_SUSPICIOUS_THRESHOLD

SYNTAX_METRIC_WEIGHTS: dict[str, float] = {
    "ngram_f1": 0.45,
    "lcs_coverage": 0.55,
}
FINGERPRINT_METRIC_WEIGHTS: dict[str, float] = {
    "estimated_jaccard": 0.20,
    "exact_jaccard": 0.80,
}

load_dotenv()
RABBITMQ_HOST = os.getenv("RABBITMQ_HOST", "localhost")
RABBITMQ_PORT = int(os.getenv("RABBITMQ_PORT") or "5672")
RABBITMQ_USER = os.getenv("RABBITMQ_USER", "admin")
RABBITMQ_PASS = os.getenv("RABBITMQ_PASS", "admin")
RABBITMQ_VHOST = os.getenv("RABBITMQ_VHOST", "/")
RABBITMQ_REQUEST_QUEUE = os.getenv("RABBITMQ_REQUEST_QUEUE", "plagiarism-check-queue")
RABBITMQ_RESPONSE_QUEUE = os.getenv("RABBITMQ_RESPONSE_QUEUE", "plagiarism-result-queue")
SUBMISSIONS_BASE_PATH = os.getenv("SUBMISSIONS_BASE_PATH", "")
PLAGIARISM_API_KEY = os.getenv("PLAGIARISM_API_KEY", "")
ALLOWED_CALLBACK_ORIGINS = [
    origin.strip().rstrip("/").lower()
    for origin in os.getenv("ALLOWED_CALLBACK_ORIGINS", "").split(",")
    if origin.strip()
]
WEBHOOK_MAX_RETRIES = int(os.getenv("WEBHOOK_MAX_RETRIES") or "5")
WEBHOOK_TIMEOUT_SECONDS = int(os.getenv("WEBHOOK_TIMEOUT_SECONDS") or "60")

# Embedding provider: "auto" | "local" | "hf_inference" | "lightweight"
# - "local": local PyTorch + sentence-transformers (requires ~1.5-2 GB RAM)
# - "hf_inference": Hugging Face Inference Router API (~150 MB RAM, ideal for Render 512 MB free tier)
# - "lightweight": pure scikit-learn 384-dim hashed n-gram cosine vectors (~120 MB RAM, zero external calls)
EMBEDDING_PROVIDER = os.getenv("EMBEDDING_PROVIDER", "auto").strip().lower()
HF_API_TOKEN = os.getenv("HF_API_TOKEN", "").strip()
HF_INFERENCE_MODEL = os.getenv("HF_INFERENCE_MODEL", "sentence-transformers/all-MiniLM-L6-v2").strip()
HF_INFERENCE_TIMEOUT_SECONDS = int(os.getenv("HF_INFERENCE_TIMEOUT_SECONDS") or "30")
