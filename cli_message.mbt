///|
fn cli_message(message : String) -> String {
  if @env.get_env_var("TOKENCALC_LANG") == Some("zh") {
    let catalog = try! @moonmo.Catalog::from_bytes(cli_zh_mo)
    catalog.gettext(message)
  } else {
    message
  }
}
