"""
Body photo analysis. PHOTO_ANALYSIS_PROVIDER (config.py) chooses where photos are sent:

  disabled   nowhere (disabled.py); the default
  anthropic  Claude vision (anthropic.py)
"""

from .anthropic import AnthropicAnalyzer
from .base import VALUE_KEYS, AnalysisOutcome, PhotoAnalyzer
from .disabled import DisabledAnalyzer

__all__ = ["VALUE_KEYS", "AnalysisOutcome", "PhotoAnalyzer", "get_analyzer"]

_ANALYZERS: dict[str, PhotoAnalyzer] = {
    "disabled": DisabledAnalyzer(),
    "anthropic": AnthropicAnalyzer(),
}


def get_analyzer(provider: str) -> PhotoAnalyzer:
    """The analyzer for a provider name; config.py has already refused unknown names."""
    try:
        return _ANALYZERS[provider]
    except KeyError:
        raise ValueError(f"unknown photo analysis provider {provider!r}") from None
