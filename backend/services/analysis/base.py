"""
What every photo analyzer returns, and the interface the photos router calls.

An analyzer never raises for expected failures: it returns an AnalysisOutcome, which
photo_service.create_analysis_record stores in body_analyses.
"""

from dataclasses import dataclass, field
from typing import Protocol

from services.storage import PhotoStorage

VALUE_KEYS = ("shoulder_width_norm", "waist_norm", "hip_norm", "limb_proportion_norm")


@dataclass(frozen=True)
class AnalysisOutcome:
    status: str                                   # 'ok' | 'unavailable' | 'failed' | 'disabled'
    model: str | None = None
    values: dict[str, float | None] = field(default_factory=lambda: dict.fromkeys(VALUE_KEYS))
    detail: str | None = None


class PhotoAnalyzer(Protocol):
    async def analyze(self, keys: list[str], storage: PhotoStorage) -> AnalysisOutcome:
        """Estimate body proportions from the photos stored under keys."""
        ...
