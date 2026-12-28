import json
import logging
import math
import re
import time
from collections.abc import Callable
from functools import lru_cache
from typing import Any

import groq
from groq import Groq

from config import GROQ_API_KEY

logger = logging.getLogger("docanalyzer.groq")

# Per-minute limits clear within this; daily limits don't, and are reported to the user instead.
MAX_RATE_LIMIT_WAIT = 60.0


class LLMUnavailableError(Exception):
    def __init__(self, message: str, status_code: int = 502):
        super().__init__(message)
        self.status_code = status_code


@lru_cache(maxsize=1)
def get_client() -> Groq:
    return Groq(api_key=GROQ_API_KEY, timeout=90.0, max_retries=1)


def _should_fall_back(err: Exception) -> bool:
    if isinstance(err, (groq.RateLimitError, groq.APIConnectionError, groq.APITimeoutError, groq.NotFoundError)):
        return True
    if isinstance(err, groq.APIStatusError):
        if err.status_code >= 500:
            return True
        # Model decommissioned / not available on this account
        text = str(err).lower()
        return "model" in text and ("not found" in text or "decommissioned" in text or "does not exist" in text)
    return False


def _unique(models: list[str]) -> list[str]:
    seen: list[str] = []
    for m in models:
        if m and m not in seen:
            seen.append(m)
    return seen


def _retry_after_seconds(err: groq.RateLimitError) -> float | None:
    try:
        return max(0.0, float(err.response.headers.get("retry-after", "")))
    except ValueError:
        return None


def _log_failure(model: str, err: Exception) -> None:
    if not isinstance(err, groq.APIStatusError):
        logger.warning("Groq call failed: model=%s %s: %s", model, type(err).__name__, err)
        return
    headers = {k: v for k, v in err.response.headers.items() if "ratelimit" in k or "retry" in k}
    logger.warning("Groq call failed: model=%s status=%s limits=%s error=%s", model, err.status_code, headers, str(err)[:600])


def _rate_limit_message(err: groq.RateLimitError, retry_after: float | None) -> str:
    # Groq names the limit in the error text, e.g. "... on tokens per minute (TPM): Limit 8000, Used ..."
    match = re.search(r"\b((?:(?:input|output) )?(?:requests|tokens) per (?:minute|day))\b", str(err), flags=re.IGNORECASE)
    limit = f" ({match.group(1).lower()})" if match else ""
    if retry_after is None:
        wait = "Please try again later."
    elif retry_after < 90:
        wait = f"Please try again in {max(1, math.ceil(retry_after))} seconds."
    elif retry_after < 5400:
        wait = f"Please try again in about {math.ceil(retry_after / 60)} minutes."
    else:
        wait = f"Please try again in about {math.ceil(retry_after / 3600)} hours."
    return f"AI rate limit reached{limit}. {wait}"


def _run_with_fallback(models: list[str], call: Callable[[str], Any]) -> tuple[Any, str]:
    """Try each model in order; if a short rate limit blocked them, wait it out once and try again.

    Raises groq.BadRequestError unchanged so callers can retry with different parameters.
    """
    for attempt in range(2):
        last_err: Exception | None = None
        limited: list[tuple[float | None, groq.RateLimitError]] = []
        for model in _unique(models):
            try:
                return call(model), model
            except Exception as err:  # noqa: BLE001
                _log_failure(model, err)
                last_err = err
                if isinstance(err, groq.RateLimitError):
                    limited.append((_retry_after_seconds(err), err))
                if not _should_fall_back(err):
                    if isinstance(err, groq.BadRequestError):
                        raise
                    break
        if not limited:
            break
        retry_after, limit_err = min(limited, key=lambda item: math.inf if item[0] is None else item[0])
        if attempt == 0 and retry_after is not None and retry_after <= MAX_RATE_LIMIT_WAIT:
            logger.info("Rate limited; retrying in %.1fs", retry_after)
            time.sleep(retry_after + 0.5)
            continue
        raise LLMUnavailableError(_rate_limit_message(limit_err, retry_after), 429) from limit_err
    raise LLMUnavailableError(f"AI service error: {last_err}", 502) from last_err


def chat_with_fallback(models: list[str], **kwargs: Any) -> tuple[Any, str]:
    """Run a chat completion, trying each model in order on rate limits or server errors.

    Returns (response, model_used).
    """
    return _run_with_fallback(models, lambda model: get_client().chat.completions.create(model=model, **kwargs))


def transcribe_with_fallback(models: list[str], filename: str, audio: bytes, language: str | None) -> tuple[str, str]:
    params: dict[str, Any] = {"file": (filename, audio), "response_format": "json"}
    if language in ("ur", "en"):
        params["language"] = language
    result, model = _run_with_fallback(models, lambda m: get_client().audio.transcriptions.create(model=m, **params))
    return (getattr(result, "text", "") or "").strip(), model


def parse_json(text: str | None) -> dict[str, Any]:
    """Extract a JSON object from a model reply, tolerating code fences and surrounding prose."""
    if not text:
        raise ValueError("Empty model response")
    cleaned = re.sub(r"<think>.*?</think>", "", text, flags=re.DOTALL).strip()
    fence = re.search(r"```(?:json)?\s*(.*?)```", cleaned, flags=re.DOTALL)
    if fence:
        cleaned = fence.group(1).strip()
    try:
        data = json.loads(cleaned)
    except json.JSONDecodeError:
        start, end = cleaned.find("{"), cleaned.rfind("}")
        if start == -1 or end <= start:
            raise ValueError("No JSON object found in model response")
        data = json.loads(cleaned[start : end + 1])
    if not isinstance(data, dict):
        raise ValueError("Model response JSON is not an object")
    return data
