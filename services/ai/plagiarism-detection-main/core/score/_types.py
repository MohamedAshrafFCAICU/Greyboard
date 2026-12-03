from typing import NamedTuple
from enum import Enum


class Verdict(Enum):
    CLEAR = "clear"         
    SUSPICIOUS = "suspicious"    

class DetectorScore(NamedTuple):
    detector: str       # syntax | fingerprint | semantic
    raw_metrics: dict   # original metrics preserved for explainability
    score: float        # normalized raw_metrics 0-1

class PairVerdict(NamedTuple):
    query_id: str
    candidate_id: str
    composite_score: float # weighted fusion result belongs to [0, 1]
    verdict: Verdict # threshold-based classification
    detector_scores: list[DetectorScore]  # per-detector breakdown