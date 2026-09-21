///|
/// Local fallback tokenizer. MoonBit cannot yet vendor tiktoken vocab files,
/// so this port uses a stable mixed-script heuristic:
/// ASCII ~4 chars/token (o200k slightly denser), CJK ~1.5 tokens/char.
/// Protocol extraction, usage merge, and encoding maps stay aligned with the Go original.
pub fn count_tokens(encoding : String, text : String) -> Int {
  if text == "" {
    return 0
  }
  let mut ascii = 0
  let mut cjk = 0
  let mut other = 0
  for c in text {
    if c.is_ascii() {
      ascii += 1
    } else if is_cjk(c) {
      cjk += 1
    } else {
      other += 1
    }
  }
  let ascii_tokens = if encoding == "o200k_base" {
    (ascii * 2) / 9
  } else {
    ascii / 4
  }
  let tokens = ascii_tokens + (cjk * 3) / 2 + other / 2
  if tokens == 0 {
    1
  } else {
    tokens
  }
}

///|
fn is_cjk(c : Char) -> Bool {
  let code = c.to_int()
  (code >= 0x4E00 && code <= 0x9FFF) ||
  (code >= 0x3400 && code <= 0x4DBF) ||
  (code >= 0x3040 && code <= 0x30FF) ||
  (code >= 0xAC00 && code <= 0xD7AF)
}

///|
pub fn count_text(model : String, text : String) -> CountTextResult {
  let (encoding, _) = resolve_encoding(model)
  {
    count: count_tokens(encoding, text),
    encoding,
    ok: true,
    error: "",
  }
}

///|
pub fn count_texts(requests : Array[CountTextRequest]) -> Array[CountTextResult] {
  let results : Array[CountTextResult] = []
  for req in requests {
    results.push(count_text(req.model, req.text))
  }
  results
}
