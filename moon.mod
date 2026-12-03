// Learn more about moon.mod configuration:
// https://docs.moonbitlang.com/en/latest/toolchain/moon/module.html
//
// To add a dependency, run this command in your terminal:
//   moon add moonbitlang/x
//
// Or manually declare it in `import`, for example:
// import {
//   "moonbitlang/x@0.4.6",
// }

name = "xy200303/tokencalc-mbt"

version = "0.1.0"

readme = "README.mbt.md"

repository = "https://github.com/xy200303/tokencalc-mbt"

license = "Apache-2.0"

keywords = ["llm", "token", "openai", "anthropic", "gemini", "moonbit"]

preferred_target = "wasm-gc"

description = "MoonBit port of tokencalc: unify LLM token counting across OpenAI, Anthropic, and Gemini payloads."

import {
  "LP-XXX/moonmo@0.1.0",
}
