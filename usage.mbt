///|
pub fn normalize_usage(usage : Usage) -> Usage {
  let prompt = if usage.prompt_tokens < 0 { 0 } else { usage.prompt_tokens }
  let completion = if usage.completion_tokens < 0 { 0 } else { usage.completion_tokens }
  let mut total = if usage.total_tokens < 0 { 0 } else { usage.total_tokens }
  let sum = prompt + completion
  if total == 0 && sum > 0 {
    total = sum
  }
  if total > 0 && total < sum {
    total = sum
  }
  { prompt_tokens: prompt, completion_tokens: completion, total_tokens: total }
}

///|
pub fn merge_usage(reported : Usage, estimated : Usage) -> Usage {
  let reported = normalize_usage(reported)
  let estimated = normalize_usage(estimated)
  let prompt = if reported.prompt_tokens == 0 {
    estimated.prompt_tokens
  } else {
    reported.prompt_tokens
  }
  let completion = if reported.completion_tokens == 0 {
    estimated.completion_tokens
  } else {
    reported.completion_tokens
  }
  let total = if reported.total_tokens == 0 {
    prompt + completion
  } else {
    reported.total_tokens
  }
  normalize_usage({
    prompt_tokens: prompt,
    completion_tokens: completion,
    total_tokens: total,
  })
}

///|
pub fn usage_needs_merge(usage : Usage) -> Bool {
  if !usage.has_any() {
    true
  } else {
    usage.prompt_tokens == 0 || usage.completion_tokens == 0 || usage.total_tokens ==
    0
  }
}

///|
pub fn merge_reported_max(current : Usage, next : Usage) -> Usage {
  {
    prompt_tokens: if next.prompt_tokens > current.prompt_tokens {
      next.prompt_tokens
    } else {
      current.prompt_tokens
    },
    completion_tokens: if next.completion_tokens > current.completion_tokens {
      next.completion_tokens
    } else {
      current.completion_tokens
    },
    total_tokens: if next.total_tokens > current.total_tokens {
      next.total_tokens
    } else {
      current.total_tokens
    },
  }
}

///|
pub fn join_notes(notes : Array[String]) -> String {
  let seen : Map[String, Bool] = Map([])
  let kept : Array[String] = []
  for note in notes {
    let trimmed = note.trim().to_owned()
    if trimmed == "" {
      continue
    }
    if seen.get(trimmed) is Some(_) {
      continue
    }
    seen[trimmed] = true
    kept.push(trimmed)
  }
  kept.join("; ")
}
