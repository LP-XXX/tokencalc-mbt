import os
from pathlib import Path
import subprocess

os.chdir(Path(__file__).resolve().parents[1])
mo = subprocess.check_output(["msgfmt", "-o", "-", "locale/cli.zh.po"])
generated = "".join(f"\\x{byte:02x}" for byte in mo)
assert f'b"{generated}"' in Path("cli_catalog.mbt").read_text()
subprocess.run(["moon", "build", "--target", "wasm-gc"], check=True)

def run(lang, *args):
    return subprocess.check_output(
        ["moon", "run", "cmd/main", "--", *args],
        env={**os.environ, "TOKENCALC_LANG": lang},
    ).splitlines(keepends=True)

en_help, zh_help = (run(lang, "--help") for lang in ("en", "zh"))
assert en_help[0].decode().strip() == "tokencalc-mbt — LLM token estimate CLI"
assert zh_help[0].decode().strip() == "tokencalc-mbt — 大语言模型词元估算命令行工具"
assert en_help[1:] == zh_help[1:]
for lang, expected in [("en", "missing --text"), ("zh", "缺少 --text 参数")]:
    missing = run(lang, "count-text")
    assert [line.decode().strip() for line in missing] == [expected]
    print(lang, (en_help if lang == "en" else zh_help)[0].decode().strip(), expected)
en, zh = (run(lang, "count-text", "--model", "gpt-4o-mini", "--text", "hello world") for lang in ("en", "zh"))
assert en == zh and [line.decode().strip() for line in en] == ["count=2", "encoding=o200k_base"]
print("Counting output:", *(line.decode().strip() for line in en))
