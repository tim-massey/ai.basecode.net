# sensory-quest

The audio story app (`~/Code/sensory-quest`). Its agents use Vertex and Bedrock chat models, and every spoken line, sound effect and ambient bed goes to ElevenLabs through `POST /v1/audio/speech`. Each spoken line is then transcribed through `POST /v1/audio/transcriptions` to check its words and time them. All of it runs on the `sensory-quest` Virtual Key ($30/month).

## Setup

In the app's `.env`:

```bash
BIFROST_URL=https://ai.basecode.net
BIFROST_API_KEY=<sensory-quest Virtual Key>   # just client-show sensory-quest
```

The app keeps its own `ELEVENLABS_API_KEY` for listing voices only. The gateway's ElevenLabs Provider Key is separate (`elevenlabs_api_key` in `secrets/gateway.yaml`).

## Models

| Model | What it does |
|---|---|
| `elevenlabs/eleven_multilingual_v2` | Text-to-speech. `voice` is a raw ElevenLabs voice ID and is passed through unchanged. |
| `elevenlabs/eleven_v4` | Text-to-speech that performs audio tags such as `[warmly]` (checked by ear). Same price as multilingual v2. **Use this one.** |
| `elevenlabs/eleven_text_to_sound_v3` | Sound effects. Bifrost sends any `eleven_text_to_sound*` model to ElevenLabs' sound-generation API. `duration_seconds` is honoured and clamped to 0.5–30. |
| `elevenlabs/scribe_v2` | Transcription. `POST /v1/audio/transcriptions` as a multipart form with `model` and an mp3 `file`. The reply has `text` and `words`, each with `start` and `end` in seconds. |
| `music_v2_5` | Music. Not on `/v1/audio/speech`: `POST /elevenlabs_passthrough/v1/music` with the ElevenLabs request body, which names the model in `model_id`. |
| `vertex/*`, `bedrock/*` | Any model id, not only the Model Aliases. |

`response_format: "mp3"` returns raw `audio/mpeg` bytes. When ElevenLabs still fails after Bifrost's 3 retries, the response is an HTTP error status.

## Cost

Bifrost prices TTS per input character from its catalog ($0.08 per 1k characters, audio tags included), and those requests appear in `GET /api/logs` with a cost.

**Sound effects are logged with no cost (`null`).** They are not in the catalog, so `bifrost.yml` has a pricing override at $0.002 per requested second. But Bifrost v2.7.0 and v2.8.0 drop the sound response's duration before pricing (`speechUsageToBifrostUsage` in `framework/modelcatalog/datasheet/cost.go`), so the override never applies. Until Bifrost fixes this, the app's money cost from Bifrost leaves out sound effects and ambient beds (list price $0.002/s, so a 20 s bed costs about $0.04).

## Known gaps (Bifrost v2.7.0, same in v2.8.0)

- **Nested `voice_settings` is dropped.** Bifrost reads only top-level `stability`, `style`, `similarity_boost` and `use_speaker_boost`. Confirmed from the upstream request on 2026-12-09: the app's request reached ElevenLabs as `"voice_settings":{"stability":0,"use_speaker_boost":false,"similarity_boost":0,"style":0,"speed":1}`, while the same request with top-level fields arrived as `{"stability":0.5,"use_speaker_boost":true,"similarity_boost":0.75,"style":0,"speed":1}`. `seed`, the text with its `[tag]`, and the sound request's `duration_seconds` arrived unchanged.
- **`speed` alone zeroes the other voice settings.** Whenever `speed` or any one setting is sent, Bifrost sends all five, with zero/false for the ones not given. The app should send `stability`, `style`, `similarity_boost` (ElevenLabs' default is 0.75) and `use_speaker_boost` (default true) as top-level fields.
- **`seed` is lost on retries.** The speech converter deletes `seed` (and the flat voice settings) from the request it shares with later attempts, so a retried line is rendered without them.
- **Audio tags need `eleven_v4`.** Bifrost passes the text through unchanged. Listened to on 2026-12-09: `eleven_multilingual_v2` reads `[warmly]` aloud, while `eleven_v4` performs it (no tag spoken, warm delivery). Use `tts_model = "elevenlabs/eleven_v4"`.
- **Timeouts**: each attempt may take up to 120 s, the same as the app's HTTP timeout. A slow attempt that times out leaves no time for a retry before the app gives up.
- **Log size**: the generated audio is stored in the gateway's `logs.db` for 90 days.

## Escape hatch

Point `BIFROST_URL` at a local Bifrost (`npx -y @maximhq/bifrost`, see the app's README) that has its own ElevenLabs, Vertex and Bedrock credentials.
