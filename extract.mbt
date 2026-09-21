///|
fn usage_from_map(
  mapped : Map[String, Json],
  prompt_key : String,
  completion_key : String,
  total_key : String,
) -> Usage {
  match mapped.get("usage") {
    Some(Object(usage_map)) =>
      normalize_usage({
        prompt_tokens: json_int_at(usage_map, prompt_key),
        completion_tokens: json_int_at(usage_map, completion_key),
        total_tokens: json_int_at(usage_map, total_key),
      })
    _ => Usage::zero()
  }
}

///|
fn gemini_usage(mapped : Map[String, Json]) -> Usage {
  match mapped.get("usageMetadata") {
    Some(Object(usage_map)) =>
      normalize_usage({
        prompt_tokens: json_int_at(usage_map, "promptTokenCount"),
        completion_tokens: json_int_at(usage_map, "candidatesTokenCount"),
        total_tokens: json_int_at(usage_map, "totalTokenCount"),
      })
    _ => Usage::zero()
  }
}

///|
fn extract_prompt(
  protocol : String,
  body : String,
  policy : PlaceholderPolicy,
) -> ExtractResult {
  match parse_json(body) {
    None => { ..ExtractResult::empty(), note: "invalid request json" }
    Some(Object(mapped)) => {
      if mapped.length() == 0 {
        return { ..ExtractResult::empty(), note: "request body missing" }
      }
      let builder = TextBuilder::new()
      match protocol {
        "openai_chat" => {
          match mapped.get("messages") {
            Some(messages) => append_generic(builder, messages, policy)
            None => builder.add_note("messages missing")
          }
          match mapped.get("system") {
            Some(system) => append_generic(builder, system, policy)
            None => ()
          }
          match mapped.get("tools") {
            Some(tools) => builder.add_json(tools)
            None => ()
          }
          match mapped.get("response_format") {
            Some(fmt) => builder.add_json(fmt)
            None => ()
          }
        }
        "openai_responses" => {
          match mapped.get("instructions") {
            Some(v) => append_generic(builder, v, policy)
            None => ()
          }
          match mapped.get("input") {
            Some(v) => append_generic(builder, v, policy)
            None => builder.add_note("input missing")
          }
          match mapped.get("tools") {
            Some(tools) => builder.add_json(tools)
            None => ()
          }
        }
        "anthropic_messages" => {
          match mapped.get("system") {
            Some(v) => append_generic(builder, v, policy)
            None => ()
          }
          match mapped.get("messages") {
            Some(v) => append_generic(builder, v, policy)
            None => builder.add_note("messages missing")
          }
          match mapped.get("tools") {
            Some(tools) => builder.add_json(tools)
            None => ()
          }
        }
        "gemini_contents" => {
          match mapped.get("systemInstruction") {
            Some(v) => append_generic(builder, v, policy)
            None => ()
          }
          match mapped.get("contents") {
            Some(v) => append_generic(builder, v, policy)
            None => builder.add_note("contents missing")
          }
          match mapped.get("tools") {
            Some(tools) => builder.add_json(tools)
            None => ()
          }
        }
        _ => builder.add_note("unsupported protocol")
      }
      builder.finish()
    }
    Some(_) => { ..ExtractResult::empty(), note: "expected request object" }
  }
}

///|
fn extract_completion(
  protocol : String,
  body : String,
  is_stream : Bool,
  policy : PlaceholderPolicy,
) -> ExtractResult {
  if is_stream {
    return extract_stream_completion(protocol, body, policy)
  }
  match parse_json(body) {
    None => { ..ExtractResult::empty(), note: "invalid response json" }
    Some(Object(mapped)) => {
      if mapped.length() == 0 {
        return {
          ..ExtractResult::empty(),
          note: "response body missing, only prompt estimated",
        }
      }
      let builder = TextBuilder::new()
      match protocol {
        "openai_chat" => {
          match mapped.get("choices") {
            Some(v) => append_generic(builder, v, policy)
            None =>
              match mapped.get("message") {
                Some(v) => append_generic(builder, v, policy)
                None => builder.add_note("choices missing")
              }
          }
        }
        "openai_responses" => {
          match mapped.get("output") {
            Some(v) => append_generic(builder, v, policy)
            None =>
              match mapped.get("output_text") {
                Some(v) => append_generic(builder, v, policy)
                None => builder.add_note("output missing")
              }
          }
        }
        "anthropic_messages" => {
          match mapped.get("content") {
            Some(v) => append_generic(builder, v, policy)
            None => builder.add_note("content missing")
          }
        }
        "gemini_contents" => {
          match mapped.get("candidates") {
            Some(v) => append_generic(builder, v, policy)
            None => builder.add_note("candidates missing")
          }
        }
        _ => builder.add_note("unsupported protocol")
      }
      builder.finish()
    }
    Some(_) => { ..ExtractResult::empty(), note: "expected response object" }
  }
}

///|
fn extract_stream_completion(
  protocol : String,
  body : String,
  policy : PlaceholderPolicy,
) -> ExtractResult {
  let events = parse_event_objects(body)
  if events.length() == 0 {
    return {
      ..ExtractResult::empty(),
      note: "response body missing, only prompt estimated",
    }
  }
  let builder = TextBuilder::new()
  for event in events {
    match protocol {
      "openai_chat" => {
        match event.get("choices") {
          Some(choices) => append_generic(builder, choices, policy)
          None => ()
        }
      }
      "anthropic_messages" => {
        let event_type = first_string(event, ["type"]).to_lower()
        match event_type {
          "content_block_delta" => {
            match event.get("delta") {
              Some(delta) => append_generic(builder, delta, policy)
              None => ()
            }
          }
          "content_block_start" => {
            match event.get("content_block") {
              Some(block) => append_generic(builder, block, policy)
              None => ()
            }
          }
          _ => append_generic(builder, Json::object(event), policy)
        }
      }
      _ => append_generic(builder, Json::object(event), policy)
    }
  }
  let result = builder.finish()
  if result.text == "" && result.extra_tokens == 0 {
    {
      ..result,
      note: join_notes([result.note, "stream contained no extractable deltas"]),
    }
  } else {
    result
  }
}

///|
fn extract_reported_usage(
  protocol : String,
  body : String,
  is_stream : Bool,
) -> (Usage, String) {
  if is_stream {
    let mut usage = Usage::zero()
    for event in parse_event_objects(body) {
      usage = merge_reported_max(usage, protocol_usage(protocol, event))
      match event.get("message") {
        Some(Object(message)) =>
          usage = merge_reported_max(usage, protocol_usage(protocol, message))
        _ => ()
      }
    }
    usage = normalize_usage(usage)
    if usage.has_any() {
      (usage, "reported usage extracted from stream events")
    } else {
      (Usage::zero(), "")
    }
  } else {
    match parse_json(body) {
      Some(Object(mapped)) => {
        let usage = normalize_usage(protocol_usage(protocol, mapped))
        if usage.has_any() {
          (usage, "reported usage extracted from response body")
        } else {
          (Usage::zero(), "")
        }
      }
      _ => (Usage::zero(), "")
    }
  }
}

///|
fn protocol_usage(protocol : String, mapped : Map[String, Json]) -> Usage {
  match protocol {
    "anthropic_messages" =>
      usage_from_map(mapped, "input_tokens", "output_tokens", "total_tokens")
    "gemini_contents" => gemini_usage(mapped)
    _ =>
      usage_from_map(
        mapped, "prompt_tokens", "completion_tokens", "total_tokens",
      )
  }
}

///|
fn extract_request_model(_protocol : String, body : String) -> String {
  match parse_json(body) {
    Some(json) => find_model(json, [["model"]])
    None => ""
  }
}

///|
fn extract_response_model(
  protocol : String,
  body : String,
  is_stream : Bool,
) -> String {
  let paths = match protocol {
    "anthropic_messages" => [["model"], ["message", "model"]]
    "gemini_contents" => [
      ["model"], ["modelVersion"], ["model_version"], ["response", "model"],
    ]
    _ => [["model"]]
  }
  if is_stream {
    for event in parse_event_objects(body) {
      let model = find_model(Json::object(event), paths)
      if model != "" {
        return model
      }
    }
    ""
  } else {
    match parse_json(body) {
      Some(json) => find_model(json, paths)
      None => ""
    }
  }
}

///|
fn known_protocol(protocol : String) -> Bool {
  protocol == PROTOCOL_OPENAI_CHAT ||
  protocol == PROTOCOL_OPENAI_RESPONSES ||
  protocol == PROTOCOL_ANTHROPIC ||
  protocol == PROTOCOL_GEMINI
}
