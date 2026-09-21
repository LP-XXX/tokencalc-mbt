///|
test "sse event extraction skips done" {
  let events = extract_stream_events(
    "data: {\"choices\":[{\"delta\":{\"content\":\"One\"}}]}\n\ndata: [DONE]\n\n",
  )
  assert_eq(events.length(), 1)
  assert_true(events[0].contains("One"))
}

///|
test "join notes unique" {
  assert_eq(join_notes([" a ", "a", "", "b"]), "a; b")
}
