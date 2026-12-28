"""
PHOTO_ANALYSIS_PROVIDER=disabled: photos stay on the server and are sent nowhere.

The photos are not even opened; every analysis is stored with status 'disabled' and no values.
"""

from .base import AnalysisOutcome

DETAIL = "photo analysis is turned off on this server"


class DisabledAnalyzer:
    async def analyze(self, file_paths: list[str]) -> AnalysisOutcome:
        return AnalysisOutcome(status="disabled", detail=DETAIL)
