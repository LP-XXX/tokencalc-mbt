# Port notes: tokencalc → tokencalc-mbt

## Source

- Original: https://github.com/xy200303/tokencalc (Go)
- This repo: MoonBit library + CLI under `xy200303/tokencalc-mbt`
- License kept as Apache-2.0

## What was ported 1:1 in behavior

- Protocol names: `openai_chat`, `openai_responses`, `anthropic_messages`, `gemini_contents`
- Result sources: `reported_usage`, `local_estimate`, `merged`, `unsupported`
- Usage normalize: clamp negatives, fill `total = prompt + completion` when missing, never let total fall below the sum
- Usage merge: keep reported non-zero fields, fill zeros from local estimate
- Encoding map: exact models (`gpt-4o-mini`, `o3`, …) → `o200k_base`; prefixes (`gpt-4o`, `claude`, `gemini`, …) → `o200k_base` / `cl100k_base`; otherwise `cl100k_base`
- Payload extraction: messages / input / contents / tools / systemInstruction, plus image/audio/file placeholders
- Stream: SSE `data:` lines (skip `[DONE]`), JSONL fallback, `StreamCollector` + `StreamingCounter`

## Intentional difference

MoonBit cannot vendor tiktoken BPE vocab files in this hackathon window, so `count_tokens` is a **stable mixed-script heuristic**:

- ASCII: ~4 chars/token (`cl100k_base`); `o200k_base` is slightly denser (`(ascii * 2) / 9`)
- CJK (CJK Unified + Hiragana/Katakana + Hangul): ~1.5 tokens/char
- Other non-ASCII: ~2 chars/token
- Empty text → 0; non-empty text that would round to 0 → 1

This is enough to exercise protocol parsing, merge policy, streaming aggregation, and CLI. It is **not** a drop-in replacement for OpenAI tiktoken counts.

Placeholder costs stay at image=256, audio=128, file=64 unless the caller passes `estimate_with_policy`.

## Layout

| File | Role |
| --- | --- |
| `types.mbt` | Public structs and protocol constants |
| `encoding.mbt` | Model → encoding |
| `codec.mbt` | Heuristic tokenizer + `count_text` |
| `usage.mbt` | Normalize / merge |
| `jsonx.mbt` / `flatten.mbt` / `extract.mbt` | JSON walk and protocol extract |
| `stream.mbt` | SSE / JSONL |
| `service.mbt` | `estimate`, `StreamingCounter` |
| `cli.mbt` | `demo` / `count-text` / `estimate` |
| `cmd/main` | Executable entry |
