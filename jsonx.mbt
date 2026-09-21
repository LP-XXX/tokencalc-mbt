///|
fn parse_json(body : String) -> Json? {
  let trimmed = body.trim()
  if trimmed == "" {
    return Some(Json::empty_object())
  }
  try {
    Some(@json.parse(trimmed))
  } catch {
    _ => None
  }
}

///|
fn as_object(value : Json) -> Map[String, Json]? {
  match value {
    Object(m) => Some(m)
    _ => None
  }
}

///|
fn json_string(value : Json) -> String {
  match value {
    String(s) => s
    Number(n, ..) => n.to_string()
    True => "true"
    False => "false"
    Null => ""
    _ => ""
  }
}

///|
fn first_string(mapped : Map[String, Json], keys : Array[String]) -> String {
  for key in keys {
    match mapped.get(key) {
      Some(value) => {
        let text = json_string(value).trim().to_owned()
        if text != "" {
          return text
        }
      }
      None => ()
    }
  }
  ""
}

///|
fn json_int(value : Json) -> Int {
  match value {
    Number(n, ..) => n.to_int()
    String(s) =>
      try {
        @string.parse_int(s.trim())
      } catch {
        _ => 0
      }
    _ => 0
  }
}

///|
fn json_int_at(mapped : Map[String, Json], key : String) -> Int {
  match mapped.get(key) {
    Some(value) => json_int(value)
    None => 0
  }
}

///|
fn string_at_path(current : Json, path : Array[String]) -> String {
  if path.length() == 0 {
    return json_string(current).trim().to_owned()
  }
  match as_object(current) {
    None => ""
    Some(mapped) => {
      match mapped.get(path[0]) {
        None => ""
        Some(next) => {
          let rest : Array[String] = []
          let mut i = 1
          while i < path.length() {
            rest.push(path[i])
            i += 1
          }
          string_at_path(next, rest)
        }
      }
    }
  }
}

///|
fn find_model(current : Json, paths : Array[Array[String]]) -> String {
  for path in paths {
    let model = string_at_path(current, path)
    if model != "" {
      return model
    }
  }
  ""
}
