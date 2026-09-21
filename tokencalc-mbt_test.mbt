///|
test "resolve encoding exact and prefix" {
  let (enc, src) = resolve_encoding("gpt-4o-mini")
  assert_eq(enc, "o200k_base")
  assert_eq(src, "exact")
  let (enc2, src2) = resolve_encoding("claude-3-5-sonnet")
  assert_eq(enc2, "cl100k_base")
  assert_eq(src2, "prefix")
  let (enc3, src3) = resolve_encoding("")
  assert_eq(enc3, DEFAULT_ENCODING)
  assert_eq(src3, "default")
}

///|
test "normalize and merge usage" {
  assert_eq(
    normalize_usage({ prompt_tokens: 3, completion_tokens: 2, total_tokens: 0 }),
    { prompt_tokens: 3, completion_tokens: 2, total_tokens: 5 },
  )
  let merged = merge_usage(
    { prompt_tokens: 50, completion_tokens: 0, total_tokens: 0 },
    { prompt_tokens: 10, completion_tokens: 7, total_tokens: 17 },
  )
  assert_eq(merged.prompt_tokens, 50)
  assert_eq(merged.completion_tokens, 7)
  assert_eq(merged.total_tokens, 57)
  assert_true(usage_needs_merge({ prompt_tokens: 50, completion_tokens: 0, total_tokens: 50 }))
}

///|
test "count text returns encoding and positive count" {
  let result = count_text("gpt-4o-mini", "hello world")
  assert_true(result.ok)
  assert_eq(result.encoding, "o200k_base")
  assert_true(result.count > 0)
  assert_eq(count_text("gpt-4o-mini", "").count, 0)
}

///|
test "openai chat reported usage is used directly" {
  let result = estimate({
    ..EstimateRequest::empty(PROTOCOL_OPENAI_CHAT),
    request_model: "gpt-4o-mini",
    request_body: "{\"messages\":[{\"role\":\"user\",\"content\":\"hello\"}]}",
    response_body: "{\"usage\":{\"prompt_tokens\":111,\"completion_tokens\":222,\"total_tokens\":333},\"choices\":[{\"message\":{\"role\":\"assistant\",\"content\":\"hi\"}}]}",
  })
  assert_eq(result.source, SOURCE_REPORTED_USAGE)
  assert_eq(result.usage, { prompt_tokens: 111, completion_tokens: 222, total_tokens: 333 })
}

///|
test "openai chat local estimate extracts prompt and completion" {
  let result = estimate({
    ..EstimateRequest::empty(PROTOCOL_OPENAI_CHAT),
    request_body: "{\"model\":\"gpt-4o-mini\",\"messages\":[{\"role\":\"system\",\"content\":\"You are helpful.\"},{\"role\":\"user\",\"content\":\"Count to three.\"}]}",
    response_body: "{\"choices\":[{\"message\":{\"role\":\"assistant\",\"content\":\"One, two, three.\"}}]}",
  })
  assert_eq(result.source, SOURCE_LOCAL_ESTIMATE)
  assert_eq(result.resolved_model, "gpt-4o-mini")
  assert_true(result.usage.prompt_tokens > 0)
  assert_true(result.usage.completion_tokens > 0)
  assert_eq(result.usage.total_tokens, result.usage.prompt_tokens + result.usage.completion_tokens)
}

///|
test "partial usage merges with local estimate" {
  let result = estimate({
    ..EstimateRequest::empty(PROTOCOL_OPENAI_RESPONSES),
    request_model: "gpt-4.1-mini",
    request_body: "{\"input\":[{\"role\":\"user\",\"content\":[{\"type\":\"input_text\",\"text\":\"Explain gravity in one sentence.\"}]}]}",
    response_body: "{\"output\":[{\"content\":[{\"type\":\"output_text\",\"text\":\"Gravity pulls objects together.\"}]}]}",
    reported_usage: { prompt_tokens: 50, completion_tokens: 0, total_tokens: 0 },
    has_reported_usage: true,
  })
  assert_eq(result.source, SOURCE_MERGED)
  assert_eq(result.usage.prompt_tokens, 50)
  assert_true(result.usage.completion_tokens > 0)
}

///|
test "anthropic and gemini local paths work" {
  let anthropic = estimate({
    ..EstimateRequest::empty(PROTOCOL_ANTHROPIC),
    request_model: "claude-3-5-sonnet",
    request_body: "{\"system\":\"You are Claude.\",\"messages\":[{\"role\":\"user\",\"content\":[{\"type\":\"text\",\"text\":\"Say hi.\"}]}]}",
    response_body: "{\"content\":[{\"type\":\"text\",\"text\":\"Hi there.\"}]}",
  })
  assert_eq(anthropic.source, SOURCE_LOCAL_ESTIMATE)
  assert_true(anthropic.usage.total_tokens > 0)
  let gemini = estimate({
    ..EstimateRequest::empty(PROTOCOL_GEMINI),
    request_model: "gemini-2.0-flash",
    request_body: "{\"contents\":[{\"role\":\"user\",\"parts\":[{\"text\":\"Summarize stars.\"}]}],\"systemInstruction\":{\"parts\":[{\"text\":\"Keep it short.\"}]}}",
    response_body: "{\"candidates\":[{\"content\":{\"parts\":[{\"text\":\"Stars are hot balls of gas.\"}]}}]}",
  })
  assert_eq(gemini.source, SOURCE_LOCAL_ESTIMATE)
  assert_true(gemini.usage.total_tokens > 0)
}

///|
test "anthropic image placeholder adds extra tokens" {
  let result = estimate({
    ..EstimateRequest::empty(PROTOCOL_ANTHROPIC),
    request_model: "claude-3-5-sonnet",
    request_body: "{\"messages\":[{\"role\":\"user\",\"content\":[{\"type\":\"image\"},{\"type\":\"text\",\"text\":\"describe\"}]}]}",
  })
  assert_true(result.usage.prompt_tokens >= 256)
  assert_true(result.note.contains("image parts counted by placeholder policy"))
}

///|
test "openai stream collector and counter" {
  let counter = StreamingCounter::new({
    ..EstimateRequest::empty(PROTOCOL_OPENAI_CHAT),
    request_model: "gpt-4o-mini",
    request_body: "{\"messages\":[{\"role\":\"user\",\"content\":\"Count to three.\"}]}",
  })
  let _ = counter.add_chunk("data: {\"choices\":[{\"delta\":{\"content\":\"One\"}}]}\n\n")
  let update = counter.add_chunk("data: {\"choices\":[{\"delta\":{\"content\":\" two\"}}]}\n\n")
  assert_true(update.updated)
  assert_true(update.result.usage.completion_tokens > 0)
  let final = counter.final_result()
  assert_eq(final.source, SOURCE_LOCAL_ESTIMATE)
}

///|
test "unsupported protocol without usage" {
  let result = estimate(EstimateRequest::empty("unknown"))
  assert_eq(result.source, SOURCE_UNSUPPORTED)
  assert_false(result.supported)
}

///|
test "batch helpers" {
  let counts = count_texts([
    { model: "gpt-4o-mini", text: "hello" },
    { model: "claude-3-5-sonnet", text: "world" },
  ])
  assert_eq(counts.length(), 2)
  assert_true(counts[0].count > 0)
  let estimates = estimate_batch([
    {
      ..EstimateRequest::empty(PROTOCOL_OPENAI_CHAT),
      request_body: "{\"model\":\"gpt-4o-mini\",\"messages\":[{\"role\":\"user\",\"content\":\"Hello\"}]}",
      response_body: "{\"choices\":[{\"message\":{\"content\":\"Hi!\"}}]}",
    },
  ])
  assert_eq(estimates.length(), 1)
  assert_eq(estimates[0].source, SOURCE_LOCAL_ESTIMATE)
}

///|
test "version marker" {
  assert_eq(version(), "0.1.0")
}
