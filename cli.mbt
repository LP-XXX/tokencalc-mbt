///|
pub fn run_cli(argv : Array[String]) -> Int {
  let args = if argv.length() > 1 { argv[1:] } else { [] }
  if args.length() == 0 || args[0] == "-h" || args[0] == "--help" {
    print_help()
    return 0
  }
  match args[0] {
    "count-text" => run_count_text(args[1:])
    "estimate" => run_estimate(args[1:])
    "demo" => run_demo()
    _ => {
      println("unknown command: \{args[0]}")
      print_help()
      2
    }
  }
}

///|
fn print_help() -> Unit {
  println(cli_message("tokencalc-mbt — LLM token estimate CLI"))
  println("usage:")
  println("  moon run cmd/main -- demo")
  println("  moon run cmd/main -- count-text --model gpt-4o-mini --text \"hello\"")
  println(
    "  moon run cmd/main -- estimate --protocol openai_chat --request '{...}' --response '{...}'",
  )
  println("flags for estimate: --protocol --model --request --response --stream")
}

///|
fn run_count_text(args : ArrayView[String]) -> Int {
  let flags = parse_flags(args)
  let model = flags.get("model").unwrap_or("gpt-4o-mini")
  let text = flags.get("text").unwrap_or("")
  if text == "" {
    println(cli_message("missing --text"))
    return 2
  }
  let result = count_text(model, text)
  println("count=\{result.count}")
  println("encoding=\{result.encoding}")
  0
}

///|
fn run_estimate(args : ArrayView[String]) -> Int {
  let flags = parse_flags(args)
  let protocol = flags.get("protocol").unwrap_or(PROTOCOL_OPENAI_CHAT)
  let req = {
    ..EstimateRequest::empty(protocol),
    request_model: flags.get("model").unwrap_or(""),
    request_body: flags.get("request").unwrap_or(""),
    response_body: flags.get("response").unwrap_or(""),
    is_stream: flags.get("stream").unwrap_or("") == "true",
  }
  let result = estimate(req)
  print_result(result)
  0
}

///|
fn run_demo() -> Int {
  let req = {
    ..EstimateRequest::empty(PROTOCOL_OPENAI_CHAT),
    request_body: "{\"model\":\"gpt-4o-mini\",\"messages\":[{\"role\":\"system\",\"content\":\"You are helpful.\"},{\"role\":\"user\",\"content\":\"Count to three.\"}]}",
    response_body: "{\"choices\":[{\"message\":{\"role\":\"assistant\",\"content\":\"One, two, three.\"}}]}",
  }
  let result = estimate(req)
  println("demo openai_chat local estimate")
  print_result(result)
  0
}

///|
fn print_result(result : EstimateResult) -> Unit {
  println("source=\{result.source}")
  println("model=\{result.resolved_model}")
  println("encoding=\{result.encoding}")
  println("supported=\{result.supported}")
  println("prompt_tokens=\{result.usage.prompt_tokens}")
  println("completion_tokens=\{result.usage.completion_tokens}")
  println("total_tokens=\{result.usage.total_tokens}")
  println("note=\{result.note}")
}

///|
fn parse_flags(args : ArrayView[String]) -> Map[String, String] {
  let flags : Map[String, String] = Map([])
  let mut i = 0
  while i < args.length() {
    let item = args[i]
    if item.has_prefix("--") && i + 1 < args.length() {
      flags[item[2:].to_owned()] = args[i + 1]
      i += 2
    } else {
      i += 1
    }
  }
  flags
}
