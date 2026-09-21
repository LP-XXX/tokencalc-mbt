///|
priv struct TextBuilder {
  parts : Array[String]
  mut extra_tokens : Int
  notes : Array[String]
}

///|
fn TextBuilder::new() -> TextBuilder {
  { parts: [], extra_tokens: 0, notes: [] }
}

///|
fn TextBuilder::add_text(self : TextBuilder, value : String) -> Unit {
  let value = value.trim().to_owned()
  if value == "" {
    return
  }
  self.parts.push(value)
}

///|
fn TextBuilder::add_placeholder(self : TextBuilder, kind : String, tokens : Int) -> Unit {
  if tokens <= 0 {
    return
  }
  self.extra_tokens += tokens
  match kind {
    "image" => self.add_note("image parts counted by placeholder policy")
    "audio" => self.add_note("audio parts counted by placeholder policy")
    "file" => self.add_note("file parts counted by placeholder policy")
    _ => ()
  }
}

///|
fn TextBuilder::add_note(self : TextBuilder, note : String) -> Unit {
  let note = note.trim().to_owned()
  if note == "" {
    return
  }
  for existing in self.notes {
    if existing == note {
      return
    }
  }
  self.notes.push(note)
}

///|
fn TextBuilder::add_json(self : TextBuilder, value : Json) -> Unit {
  self.add_text(value.stringify())
}

///|
fn TextBuilder::finish(self : TextBuilder) -> ExtractResult {
  {
    text: self.parts.join("\n"),
    extra_tokens: self.extra_tokens,
    supported: true,
    note: self.notes.join("; "),
  }
}

///|
fn append_generic(builder : TextBuilder, value : Json, policy : PlaceholderPolicy) -> Unit {
  match value {
    Null => ()
    String(s) => builder.add_text(s)
    Array(items) => {
      for item in items {
        append_generic(builder, item, policy)
      }
    }
    Object(mapped) => append_generic_map(builder, mapped, policy)
    _ => builder.add_json(value)
  }
}

///|
fn append_generic_map(
  builder : TextBuilder,
  mapped : Map[String, Json],
  policy : PlaceholderPolicy,
) -> Unit {
  let kind = first_string(mapped, ["type"]).to_lower()
  match kind {
    "image" | "input_image" | "image_url" =>
      builder.add_placeholder("image", policy.image_token_cost)
    "audio" | "input_audio" => builder.add_placeholder("audio", policy.audio_token_cost)
    "file" | "input_file" => builder.add_placeholder("file", policy.file_token_cost)
    _ => ()
  }
  let text_value = first_string(mapped, [
    "text", "input_text", "output_text", "value", "delta",
  ])
  if text_value != "" {
    builder.add_text(text_value)
  }
  let nested_keys = [
    "instructions", "message", "messages", "delta", "content", "content_block",
    "parts", "contents", "input", "output", "output_text", "response", "choices",
    "candidates", "candidate", "item", "tool_calls", "function_call", "function",
    "tool_call", "tool_result", "refusal",
  ]
  for key in nested_keys {
    match mapped.get(key) {
      Some(child) => append_generic(builder, child, policy)
      None => ()
    }
  }
  match mapped.get("arguments") {
    Some(args) => {
      let raw = json_string(args)
      if raw != "" {
        builder.add_text(raw)
      } else {
        builder.add_json(args)
      }
    }
    None => ()
  }
  let name = first_string(mapped, ["name"])
  if name != "" {
    builder.add_text(name)
  }
  if mapped.get("image_url") is Some(_) ||
     mapped.get("inlineData") is Some(_) ||
     mapped.get("inline_data") is Some(_) {
    builder.add_placeholder("image", policy.image_token_cost)
  }
  if mapped.get("audio") is Some(_) {
    builder.add_placeholder("audio", policy.audio_token_cost)
  }
  if mapped.get("fileData") is Some(_) || mapped.get("file_data") is Some(_) {
    builder.add_placeholder("file", policy.file_token_cost)
  }
}
