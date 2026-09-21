///|
pub fn extract_stream_events(body : String) -> Array[String] {
  let trimmed = body.trim().to_owned()
  if trimmed == "" {
    return []
  }
  if trimmed.contains("data:") || trimmed.contains("event:") {
    return extract_sse_data(trimmed)
  }
  let lines = extract_json_lines(trimmed)
  if lines.length() > 0 {
    return lines
  }
  [trimmed]
}

///|
fn extract_sse_data(body : String) -> Array[String] {
  let events : Array[String] = []
  for line in body.split("\n") {
    let line = line.trim()
    if !line.has_prefix("data:") {
      continue
    }
    let data = line[5:].trim().to_owned()
    if data == "" || data == "[DONE]" {
      continue
    }
    events.push(data)
  }
  events
}

///|
fn extract_json_lines(body : String) -> Array[String] {
  let lines : Array[String] = []
  for line in body.split("\n") {
    let line = line.trim()
    if line == "" {
      continue
    }
    if line.has_prefix("{") || line.has_prefix("[") {
      lines.push(line.to_owned())
    }
  }
  lines
}

///|
fn parse_event_objects(body : String) -> Array[Map[String, Json]] {
  let objects : Array[Map[String, Json]] = []
  for event in extract_stream_events(body) {
    match parse_json(event) {
      Some(Object(mapped)) => objects.push(mapped)
      _ => ()
    }
  }
  objects
}

///|
pub(all) struct StreamCollector {
  mut buf : String
}

///|
pub fn StreamCollector::new() -> StreamCollector {
  { buf: "" }
}

///|
pub fn StreamCollector::add_chunk(self : StreamCollector, part : String) -> Unit {
  self.buf = self.buf + part
}

///|
pub fn StreamCollector::final_body(self : StreamCollector) -> String {
  self.buf
}

///|
pub fn StreamCollector::clear(self : StreamCollector) -> Unit {
  self.buf = ""
}
