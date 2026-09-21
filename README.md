# tokencalc-mbt

MoonBit 移植版 [tokencalc](https://github.com/xy200303/tokencalc)：统一估算 OpenAI Chat Completions、OpenAI Responses、Anthropic Messages、Gemini Contents 的 token 用量。

本仓库为 **MoonBit 2026 九月黑客松** 参赛项目。主语言是 MoonBit，协议解析、usage 归一/合并、编码映射与原 Go 库对齐；本地 tokenizer 因无法内嵌 tiktoken 词表，采用可复现的启发式计数，并在 [docs/PORT.md](docs/PORT.md) 写明差异。

## 功能

- `count_text` / `count_texts`：按模型解析编码后估算纯文本 token
- `estimate` / `estimate_batch`：从请求/响应 JSON 抽取 prompt/completion，并优先使用 reported usage
- 不完整的 reported usage 会与本地估算合并
- 流式 SSE / JSONL 聚合：`StreamCollector`、`StreamingCounter`
- 图片 / 音频 / 文件用占位 token（默认 256 / 128 / 64）

## 快速开始

需要 [MoonBit toolchain](https://www.moonbitlang.com/download/)（`moon` 在 PATH 中）。

```bash
moon check
moon test
moon build
moon run cmd/main -- demo
moon run cmd/main -- count-text --model gpt-4o-mini --text "hello world"
```

示例输出（本地启发式计数，不是 tiktoken 精确值）：

```text
demo openai_chat local estimate
source=local_estimate
model=gpt-4o-mini
encoding=o200k_base
supported=true
prompt_tokens=...
completion_tokens=...
total_tokens=...
```

## 库 API

```moonbit
let result = estimate({
  ..EstimateRequest::empty(PROTOCOL_OPENAI_CHAT),
  request_body: "{\"model\":\"gpt-4o-mini\",\"messages\":[{\"role\":\"user\",\"content\":\"Hi\"}]}",
  response_body: "{\"choices\":[{\"message\":{\"content\":\"Hello\"}}]}",
})
```

支持的 `protocol`：

| 常量 | 值 |
| --- | --- |
| `PROTOCOL_OPENAI_CHAT` | `openai_chat` |
| `PROTOCOL_OPENAI_RESPONSES` | `openai_responses` |
| `PROTOCOL_ANTHROPIC` | `anthropic_messages` |
| `PROTOCOL_GEMINI` | `gemini_contents` |

`source` 可能是 `reported_usage`、`local_estimate`、`merged`、`unsupported`。

## 验收对照

| 黑客松要求 | 本仓库 |
| --- | --- |
| MoonBit 主语言 | `.mbt` 库 + `cmd/main` CLI |
| 可运行示例 | `moon run cmd/main -- demo` |
| 测试 | `moon test`（14 项） |
| OSI 许可证 | Apache-2.0 |
| 移植说明 | [docs/PORT.md](docs/PORT.md) |
| 公开仓库 | 见 `moon.mod` 的 `repository` |

## 许可证

Apache-2.0。原项目 [xy200303/tokencalc](https://github.com/xy200303/tokencalc) 同样为 Apache-2.0。
