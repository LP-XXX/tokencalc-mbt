///|
pub const PROTOCOL_OPENAI_CHAT : String = "openai_chat"

///|
pub const PROTOCOL_OPENAI_RESPONSES : String = "openai_responses"

///|
pub const PROTOCOL_ANTHROPIC : String = "anthropic_messages"

///|
pub const PROTOCOL_GEMINI : String = "gemini_contents"

///|
pub const SOURCE_REPORTED_USAGE : String = "reported_usage"

///|
pub const SOURCE_LOCAL_ESTIMATE : String = "local_estimate"

///|
pub const SOURCE_MERGED : String = "merged"

///|
pub const SOURCE_UNSUPPORTED : String = "unsupported"

///|
pub(all) struct Usage {
  prompt_tokens : Int
  completion_tokens : Int
  total_tokens : Int
} derive(Eq, Debug)

///|
pub fn Usage::zero() -> Usage {
  { prompt_tokens: 0, completion_tokens: 0, total_tokens: 0 }
}

///|
pub fn Usage::has_any(self : Usage) -> Bool {
  self.prompt_tokens > 0 || self.completion_tokens > 0 || self.total_tokens > 0
}

///|
pub(all) struct PlaceholderPolicy {
  image_token_cost : Int
  audio_token_cost : Int
  file_token_cost : Int
} derive(Eq, Debug)

///|
pub fn default_placeholder_policy() -> PlaceholderPolicy {
  { image_token_cost: 256, audio_token_cost: 128, file_token_cost: 64 }
}

///|
pub(all) struct EstimateRequest {
  protocol : String
  request_model : String
  upstream_model : String
  is_stream : Bool
  request_body : String
  response_body : String
  reported_usage : Usage
  has_reported_usage : Bool
} derive(Eq, Debug)

///|
pub fn EstimateRequest::empty(protocol : String) -> EstimateRequest {
  {
    protocol,
    request_model: "",
    upstream_model: "",
    is_stream: false,
    request_body: "",
    response_body: "",
    reported_usage: Usage::zero(),
    has_reported_usage: false,
  }
}

///|
pub(all) struct EstimateResult {
  usage : Usage
  resolved_model : String
  source : String
  encoding : String
  supported : Bool
  note : String
  prompt_text_len : Int
  completion_text_len : Int
} derive(Eq, Debug)

///|
pub(all) struct ExtractResult {
  text : String
  extra_tokens : Int
  supported : Bool
  note : String
} derive(Eq, Debug)

///|
pub fn ExtractResult::empty() -> ExtractResult {
  { text: "", extra_tokens: 0, supported: true, note: "" }
}

///|
pub(all) struct CountTextRequest {
  model : String
  text : String
} derive(Eq, Debug)

///|
pub(all) struct CountTextResult {
  count : Int
  encoding : String
  ok : Bool
  error : String
} derive(Eq, Debug)
