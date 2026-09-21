///|
pub fn estimate(req : EstimateRequest) -> EstimateResult {
  estimate_with_policy(req, default_placeholder_policy())
}

///|
pub fn estimate_with_policy(
  req : EstimateRequest,
  policy : PlaceholderPolicy,
) -> EstimateResult {
  let (model, model_note) = resolve_model(req)
  let (encoding, encoding_source) = resolve_encoding(model)
  let encoding_note = if encoding_source == "default" && model != "" {
    "encoding fallback to \{DEFAULT_ENCODING}"
  } else {
    ""
  }
  let caller_reported = if req.has_reported_usage {
    normalize_usage(req.reported_usage)
  } else {
    Usage::zero()
  }
  if caller_reported.has_any() && !usage_needs_merge(caller_reported) {
    return {
      usage: caller_reported,
      resolved_model: model,
      source: SOURCE_REPORTED_USAGE,
      encoding,
      supported: true,
      note: join_notes([
        model_note, encoding_note, "reported usage provided by caller",
        "reported usage used directly",
      ]),
      prompt_text_len: 0,
      completion_text_len: 0,
    }
  }
  if !known_protocol(req.protocol) {
    if caller_reported.has_any() {
      return {
        usage: caller_reported,
        resolved_model: model,
        source: SOURCE_REPORTED_USAGE,
        encoding,
        supported: true,
        note: join_notes([
          model_note, encoding_note, "reported usage provided by caller",
          "protocol unsupported, reported usage returned as-is",
        ]),
        prompt_text_len: 0,
        completion_text_len: 0,
      }
    }
    return {
      usage: Usage::zero(),
      resolved_model: model,
      source: SOURCE_UNSUPPORTED,
      encoding,
      supported: false,
      note: join_notes([
        model_note, encoding_note, "unsupported protocol: \{req.protocol}",
      ]),
      prompt_text_len: 0,
      completion_text_len: 0,
    }
  }
  let (extracted, extracted_note) = extract_reported_usage(
    req.protocol,
    req.response_body,
    req.is_stream,
  )
  let mut reported = caller_reported
  if extracted.has_any() {
    reported = merge_usage(reported, extracted)
  }
  if reported.has_any() && !usage_needs_merge(reported) {
    return {
      usage: reported,
      resolved_model: model,
      source: SOURCE_REPORTED_USAGE,
      encoding,
      supported: true,
      note: join_notes([
        model_note, encoding_note,
        reported_origin_note(caller_reported, extracted, extracted_note),
        "reported usage used directly",
      ]),
      prompt_text_len: 0,
      completion_text_len: 0,
    }
  }
  let prompt = extract_prompt(req.protocol, req.request_body, policy)
  let completion = extract_completion(
    req.protocol,
    req.response_body,
    req.is_stream,
    policy,
  )
  let mut prompt_tokens = 0
  let mut completion_tokens = 0
  let mut prompt_text_len = 0
  let mut completion_text_len = 0
  if prompt.text != "" || prompt.extra_tokens > 0 {
    prompt_tokens = count_tokens(encoding, prompt.text) + prompt.extra_tokens
    prompt_text_len = prompt.text.length()
  }
  if completion.text != "" || completion.extra_tokens > 0 {
    completion_tokens = count_tokens(encoding, completion.text) +
    completion.extra_tokens
    completion_text_len = completion.text.length()
  }
  let estimated = normalize_usage({
    prompt_tokens,
    completion_tokens,
    total_tokens: 0,
  })
  if reported.has_any() && estimated.has_any() {
    {
      usage: merge_usage(reported, estimated),
      resolved_model: model,
      source: SOURCE_MERGED,
      encoding,
      supported: true,
      note: join_notes([
        model_note, encoding_note,
        reported_origin_note(caller_reported, extracted, extracted_note),
        prompt.note, completion.note,
        "reported usage incomplete, merged with local estimate",
      ]),
      prompt_text_len,
      completion_text_len,
    }
  } else if reported.has_any() {
    {
      usage: reported,
      resolved_model: model,
      source: SOURCE_REPORTED_USAGE,
      encoding,
      supported: true,
      note: join_notes([
        model_note, encoding_note,
        reported_origin_note(caller_reported, extracted, extracted_note),
        prompt.note, completion.note,
        "local estimate unavailable, reported usage returned",
      ]),
      prompt_text_len,
      completion_text_len,
    }
  } else if estimated.has_any() {
    {
      usage: estimated,
      resolved_model: model,
      source: SOURCE_LOCAL_ESTIMATE,
      encoding,
      supported: true,
      note: join_notes([
        model_note, encoding_note, prompt.note, completion.note,
        "local estimate used",
      ]),
      prompt_text_len,
      completion_text_len,
    }
  } else {
    {
      usage: Usage::zero(),
      resolved_model: model,
      source: SOURCE_UNSUPPORTED,
      encoding,
      supported: prompt.supported || completion.supported,
      note: join_notes([
        model_note, encoding_note, prompt.note, completion.note,
        "no text extracted from payload",
      ]),
      prompt_text_len,
      completion_text_len,
    }
  }
}

///|
pub fn estimate_batch(requests : Array[EstimateRequest]) -> Array[EstimateResult] {
  let results : Array[EstimateResult] = []
  for req in requests {
    results.push(estimate(req))
  }
  results
}

///|
fn resolve_model(req : EstimateRequest) -> (String, String) {
  let upstream = req.upstream_model.trim().to_owned()
  if upstream != "" {
    return (upstream, "")
  }
  let request_model = req.request_model.trim().to_owned()
  if request_model != "" {
    return (request_model, "")
  }
  let from_req = extract_request_model(req.protocol, req.request_body)
  if from_req != "" {
    return (from_req, "model extracted from request body")
  }
  let from_resp = extract_response_model(
    req.protocol,
    req.response_body,
    req.is_stream,
  )
  if from_resp != "" {
    return (from_resp, "model extracted from response body")
  }
  ("", "")
}

///|
fn reported_origin_note(
  caller : Usage,
  extracted : Usage,
  extracted_note : String,
) -> String {
  if caller.has_any() && extracted.has_any() {
    join_notes([
      "reported usage merged from caller and response body", extracted_note,
    ])
  } else if caller.has_any() {
    "reported usage provided by caller"
  } else if extracted.has_any() {
    extracted_note
  } else {
    ""
  }
}

///|
pub(all) struct StreamEstimateUpdate {
  result : EstimateResult
  delta : Usage
  updated : Bool
} derive(Eq, Debug)

///|
pub(all) struct StreamingCounter {
  mut req : EstimateRequest
  mut last : Usage
  collector : StreamCollector
}

///|
pub fn StreamingCounter::new(req : EstimateRequest) -> StreamingCounter {
  { req, last: Usage::zero(), collector: StreamCollector::new() }
}

///|
pub fn StreamingCounter::add_chunk(
  self : StreamingCounter,
  part : String,
) -> StreamEstimateUpdate {
  self.collector.add_chunk(part)
  let req = {
    ..self.req,
    response_body: self.collector.final_body(),
    is_stream: true,
  }
  let result = estimate(req)
  let delta = {
    prompt_tokens: result.usage.prompt_tokens - self.last.prompt_tokens,
    completion_tokens: result.usage.completion_tokens - self.last.completion_tokens,
    total_tokens: result.usage.total_tokens - self.last.total_tokens,
  }
  self.last = result.usage
  { result, delta, updated: result.usage.has_any() }
}

///|
pub fn StreamingCounter::final_result(self : StreamingCounter) -> EstimateResult {
  let req = {
    ..self.req,
    response_body: self.collector.final_body(),
    is_stream: true,
  }
  estimate(req)
}

///|
pub fn StreamingCounter::reset(
  self : StreamingCounter,
  req : EstimateRequest,
) -> Unit {
  self.req = req
  self.last = Usage::zero()
  self.collector.clear()
}
