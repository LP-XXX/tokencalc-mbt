///|
pub const DEFAULT_ENCODING : String = "cl100k_base"

///|
pub fn resolve_encoding(model : String) -> (String, String) {
  let model = model.trim().to_lower().to_owned()
  if model == "" {
    return (DEFAULT_ENCODING, "default")
  }
  match exact_encoding(model) {
    Some(encoding) => return (encoding, "exact")
    None => ()
  }
  match prefix_encoding(model) {
    Some(encoding) => (encoding, "prefix")
    None => (DEFAULT_ENCODING, "default")
  }
}

///|
fn exact_encoding(model : String) -> String? {
  match model {
    "gpt-4o"
    | "gpt-4o-mini"
    | "gpt-4.1"
    | "gpt-4.1-mini"
    | "gpt-4.1-nano"
    | "gpt-5"
    | "gpt-5-mini"
    | "gpt-5-nano"
    | "o1"
    | "o1-mini"
    | "o3"
    | "o3-mini"
    | "o4-mini"
    | "chatgpt-4o-latest" => Some("o200k_base")
    _ => None
  }
}

///|
fn prefix_encoding(model : String) -> String? {
  let prefixes = [
    ("gpt-5", "o200k_base"),
    ("gpt-4o", "o200k_base"),
    ("gpt-4.1", "o200k_base"),
    ("o1", "o200k_base"),
    ("o3", "o200k_base"),
    ("o4", "o200k_base"),
    ("qwen", "o200k_base"),
    ("gpt-4", "cl100k_base"),
    ("gpt-3.5", "cl100k_base"),
    ("text-embedding-3", "cl100k_base"),
    ("claude", "cl100k_base"),
    ("gemini", "cl100k_base"),
  ]
  for item in prefixes {
    let (prefix, encoding) = item
    if model.has_prefix(prefix) {
      return Some(encoding)
    }
  }
  None
}
