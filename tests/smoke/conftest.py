"""Smoke tests against the live gateway. Run with `just smoke`.

Virtual Keys are decrypted from secrets/gateway.yaml in memory and never printed.
"""

import json
import os
import subprocess
from pathlib import Path

import httpx
import pytest

REPO = Path(__file__).resolve().parents[2]
GATEWAY_URL = os.environ.get("AIGW_URL", "https://aigw.basecode.net")


class Secret(str):
    """A str whose repr is redacted, so pytest tracebacks never print it."""

    def __repr__(self) -> str:
        return "Secret('***')"


def _redact(value):
    if isinstance(value, dict):
        return {k: _redact(v) for k, v in value.items()}
    if isinstance(value, str):
        return Secret(value)
    return value


@pytest.fixture(scope="session")
def gateway_secrets() -> dict:
    out = subprocess.run(
        ["sops", "decrypt", "--output-type", "json", "secrets/gateway.yaml"],
        cwd=REPO,
        check=True,
        capture_output=True,
        text=True,
    ).stdout
    return _redact(json.loads(out))


@pytest.fixture(scope="session")
def virtual_keys(gateway_secrets) -> dict:
    return gateway_secrets["virtual_keys"]


@pytest.fixture(scope="session")
def gateway():
    # Default TLS verification: a self-signed or wrong certificate fails here.
    with httpx.Client(base_url=GATEWAY_URL, timeout=httpx.Timeout(10, read=120)) as client:
        yield client


def chat(client: httpx.Client, vk: str | None, model: str) -> httpx.Response:
    headers = {"x-bf-vk": vk} if vk else {}
    return client.post(
        "/v1/chat/completions",
        headers=headers,
        json={
            "model": model,
            "max_tokens": 1024,  # thinking models spend some before replying
            "messages": [{"role": "user", "content": "Reply with the single word: pong"}],
        },
    )
