"""Does the deployed gateway do what the design says? Each request costs a fraction of a cent."""

import os
import shutil
import subprocess

import pytest

from conftest import GATEWAY_URL, chat

# Every Model Alias a pay-per-token Client can use (see GLOSSARY.md).
ALIASES = [
    "bedrock/claude-haiku",
    "bedrock/claude-sonnet",
    "bedrock/claude-opus",
    "vertex/gemini-flash",
    "vertex/gemini-pro",
]
AI_STUDIO_MODEL = os.environ.get("AIGW_AI_STUDIO_MODEL", "gemini/gemini-4-hydrogen")
OPENAI_CHAT_ALIASES = ["openai/gpt-luna", "openai/gpt-terra", "openai/gpt-sol", "openai/gpt-astra"]
# No standard Client uses OpenAI; test with one that has every model (gateway_default_providers).
OPENAI_CLIENT = os.environ.get("AIGW_OPENAI_CLIENT", "jobs-kg")


def reply_text(response) -> str:
    body = response.json()
    return body["choices"][0]["message"]["content"] or ""


# --- Edge: TLS and auth ---------------------------------------------------


def test_tls_certificate_is_valid(gateway):
    # The client verifies certificates, so reaching any HTTP status proves TLS.
    response = gateway.get("/")
    assert response.http_version in ("HTTP/1.1", "HTTP/2")


def test_inference_without_virtual_key_is_refused(gateway):
    response = chat(gateway, None, ALIASES[0])
    assert response.status_code in (401, 403), response.text


def test_inference_with_unknown_virtual_key_is_refused(gateway):
    response = chat(gateway, "sk-bf-not-a-real-key", ALIASES[0])
    assert response.status_code in (401, 403), response.text


# --- Providers via Model Aliases -------------------------------------------


@pytest.mark.parametrize("model", ALIASES)
def test_model_alias_answers(gateway, virtual_keys, model):
    response = chat(gateway, virtual_keys["opencode"], model)
    assert response.status_code == 200, response.text
    assert reply_text(response).strip(), response.text


def test_ai_studio_answers_for_gemini_cli(gateway, gateway_secrets, virtual_keys):
    if "CHANGE_ME" in gateway_secrets.get("ai_studio_api_key", "CHANGE_ME"):
        pytest.skip("ai_studio_api_key is still the placeholder in secrets/gateway.yaml")
    response = chat(gateway, virtual_keys["gemini-cli"], AI_STUDIO_MODEL)
    assert response.status_code == 200, response.text
    assert reply_text(response).strip(), response.text


@pytest.fixture
def openai_key(virtual_keys):
    if OPENAI_CLIENT not in virtual_keys:
        pytest.skip(f"no Virtual Key for {OPENAI_CLIENT}; set AIGW_OPENAI_CLIENT")
    return virtual_keys[OPENAI_CLIENT]


@pytest.mark.parametrize("model", OPENAI_CHAT_ALIASES)
def test_openai_alias_answers(gateway, openai_key, model):
    response = chat(gateway, openai_key, model)
    assert response.status_code == 200, response.text
    assert reply_text(response).strip(), response.text


def test_openai_embedding_answers(gateway, openai_key):
    response = gateway.post(
        "/v1/embeddings",
        headers={"Authorization": f"Bearer {openai_key}"},
        json={"model": "openai/text-embedding-3-small", "input": "pong"},
    )
    assert response.status_code == 200, response.text
    assert len(response.json()["data"][0]["embedding"]) == 1536, response.text


# --- ElevenLabs speech, sound effects and transcription (clients/sensory-quest.md)
# Same requests and auth style as the sensory-quest app: Bearer key, /v1/audio/speech
# and /v1/audio/transcriptions.

SPEECH_MODEL = "elevenlabs/eleven_multilingual_v2"
SOUND_MODEL = "elevenlabs/eleven_text_to_sound_v3"
TRANSCRIPTION_MODEL = "elevenlabs/scribe_v2"
PREMADE_VOICE = "21m00Tcm4TlvDq8ikWAM"


def audio_speech(client, key, body):
    return client.post("/v1/audio/speech", headers={"Authorization": f"Bearer {key}"}, json=body)


def is_mp3(data: bytes) -> bool:
    # An ID3 tag or an MPEG audio frame sync.
    return data[:3] == b"ID3" or (len(data) > 1 and data[0] == 0xFF and data[1] & 0xE0 == 0xE0)


def test_elevenlabs_speech_returns_mp3(gateway, virtual_keys):
    response = audio_speech(gateway, virtual_keys["sensory-quest"], {
        "model": SPEECH_MODEL, "input": "Hello, Pip.", "voice": PREMADE_VOICE,
        "speed": 1.0, "seed": 1, "response_format": "mp3",
    })
    assert response.status_code == 200, response.text
    assert response.headers["content-type"] == "audio/mpeg"
    assert is_mp3(response.content)


def test_elevenlabs_sound_effect_returns_mp3(gateway, virtual_keys):
    response = audio_speech(gateway, virtual_keys["sensory-quest"], {
        "model": SOUND_MODEL, "input": "a single soft bell chime",
        "duration_seconds": 1.0, "response_format": "mp3",
    })
    assert response.status_code == 200, response.text
    assert response.headers["content-type"] == "audio/mpeg"
    assert is_mp3(response.content)


def test_elevenlabs_transcription_returns_timed_words(gateway, virtual_keys):
    key = virtual_keys["sensory-quest"]
    speech = audio_speech(gateway, key, {
        "model": SPEECH_MODEL, "input": "Hello, Pip.", "voice": PREMADE_VOICE,
        "seed": 1, "response_format": "mp3",
    })
    assert speech.status_code == 200, speech.text
    response = gateway.post(
        "/v1/audio/transcriptions",
        headers={"Authorization": f"Bearer {key}"},
        data={"model": TRANSCRIPTION_MODEL},
        files={"file": ("line.mp3", speech.content, "audio/mpeg")},
    )
    assert response.status_code == 200, response.text
    body = response.json()
    assert "pip" in body["text"].lower(), body
    words = [w for w in body["words"] if w.get("type", "word") == "word"]
    assert words, body
    assert all(0 <= w["start"] <= w["end"] for w in words), words


def test_elevenlabs_upstream_error_is_an_http_error(gateway, virtual_keys):
    response = audio_speech(gateway, virtual_keys["sensory-quest"], {
        "model": SPEECH_MODEL, "input": "Hello.", "voice": "doesnotexist", "response_format": "mp3",
    })
    assert 400 <= response.status_code < 600, response.text


def test_elevenlabs_music_is_allowed_through_the_passthrough(gateway, virtual_keys):
    # 1 ms is below ElevenLabs' minimum, so it is refused there and nothing is billed.
    response = gateway.post(
        "/elevenlabs_passthrough/v1/music",
        headers={"Authorization": f"Bearer {virtual_keys['sensory-quest']}"},
        json={"model_id": "music_v2_5", "prompt": "a soft melody", "music_length_ms": 1},
    )
    assert response.status_code in (400, 422), response.text


# --- Virtual Key scoping ----------------------------------------------------


def test_pay_per_token_client_cannot_use_ai_studio(gateway, virtual_keys):
    response = chat(gateway, virtual_keys["opencode"], AI_STUDIO_MODEL)
    assert 400 <= response.status_code < 500, response.text


def test_pay_per_token_client_cannot_use_openai(gateway, virtual_keys):
    response = chat(gateway, virtual_keys["opencode"], "openai/gpt-luna")
    assert 400 <= response.status_code < 500, response.text


def test_other_clients_cannot_use_elevenlabs(gateway, virtual_keys):
    response = audio_speech(gateway, virtual_keys["opencode"], {
        "model": SOUND_MODEL, "input": "a bell", "duration_seconds": 1.0, "response_format": "mp3",
    })
    assert 400 <= response.status_code < 500, response.text


def test_free_tier_client_cannot_use_bedrock(gateway, virtual_keys):
    response = chat(gateway, virtual_keys["gemini-cli"], "bedrock/claude-haiku")
    assert 400 <= response.status_code < 500, response.text


# --- Subscription Passthrough (ADR 0002) ------------------------------------


@pytest.mark.skipif(shutil.which("claude") is None, reason="Claude Code is not installed")
def test_claude_code_subscription_passthrough(virtual_keys):
    env = {
        **os.environ,
        "ANTHROPIC_BASE_URL": f"{GATEWAY_URL}/anthropic",
        "ANTHROPIC_CUSTOM_HEADERS": f"x-bf-vk: {virtual_keys['claude-code']}",
    }
    result = subprocess.run(
        ["claude", "-p", "Reply with the single word: pong"],
        stdin=subprocess.DEVNULL,
        env=env,
        capture_output=True,
        text=True,
        timeout=180,
    )
    assert result.returncode == 0, result.stderr
    assert "pong" in result.stdout.lower(), result.stdout


# --- Each Client's own route and auth style (clients/) ----------------------


def test_openai_route_accepts_bearer_key(gateway, virtual_keys):
    # OpenCode and Aider send the Virtual Key as a Bearer token.
    response = gateway.post(
        "/v1/chat/completions",
        headers={"Authorization": f"Bearer {virtual_keys['opencode']}"},
        json={
            "model": "bedrock/claude-haiku",
            "max_tokens": 1024,
            "messages": [{"role": "user", "content": "Reply with the single word: pong"}],
        },
    )
    assert response.status_code == 200, response.text
    assert reply_text(response).strip(), response.text


def test_models_list_shows_exactly_the_keys_aliases(gateway, virtual_keys):
    response = gateway.get(
        "/v1/models", headers={"Authorization": f"Bearer {virtual_keys['opencode']}"}
    )
    assert response.status_code == 200, response.text
    assert sorted(m["id"] for m in response.json()["data"]) == sorted(ALIASES)


def genai(client, key, model):
    # gemini-cli and agy speak the Gemini API and send the key as x-goog-api-key.
    return client.post(
        f"/genai/v1beta/models/{model}:generateContent",
        headers={"x-goog-api-key": key},
        json={"contents": [{"role": "user", "parts": [{"text": "Reply with the single word: pong"}]}]},
    )


def test_genai_route_answers(gateway, virtual_keys):
    response = genai(gateway, virtual_keys["opencode"], "vertex/gemini-flash")
    assert response.status_code == 200, response.text
    parts = response.json()["candidates"][0]["content"]["parts"]
    assert any(p.get("text", "").strip() for p in parts), response.text


@pytest.mark.parametrize("client", ["gemini-cli", "agy"])
def test_free_tier_clients_answer_on_genai(gateway, gateway_secrets, virtual_keys, client):
    if "CHANGE_ME" in gateway_secrets.get("ai_studio_api_key", "CHANGE_ME"):
        pytest.skip("ai_studio_api_key is still the placeholder in secrets/gateway.yaml")
    response = genai(gateway, virtual_keys[client], AI_STUDIO_MODEL)
    assert response.status_code == 200, response.text
