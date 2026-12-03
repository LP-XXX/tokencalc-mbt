# tokencalc-mbt CLI language reproduction

从空目录开始，确保 PATH 中有 MoonBit、Python 和 GNU msgfmt。

```sh
git -c http.sslBackend=openssl clone --branch round8/cli-language https://github.com/LP-XXX/tokencalc-mbt.git tokencalc-mbt
moon -C tokencalc-mbt add LP-XXX/moonmo@0.1.0
python -X utf8 tokencalc-mbt/scripts/check-cli-language.py
```

2026-12-03 在 Moon 0.1.20261126、Python 3.13.5、GNU gettext-tools 1.0 下实测。三条命令分别用时 2.21、4.91、4.61 秒，发布包由 Mooncakes 缓存命中。项目原有 14 项测试全通过。

| 输入 | 原版与默认英文 | 中文 |
| --- | --- | --- |
| --help 的首行 | tokencalc-mbt — LLM token estimate CLI | tokencalc-mbt — 大语言模型词元估算命令行工具 |
| count-text 漏写 --text | missing --text | 缺少 --text 参数 |
| README 中的 hello world 示例 | count=2 / encoding=o200k_base | count=2 / encoding=o200k_base |

帮助正文和正常计数输出逐字节一致。通过 TOKENCALC_LANG=zh 可选择两个中文提示。

上游提交 6e6da55d03be2b5be67465658113c5ee66d89dd7。迁移提交 dd29d592fc7132733958435aa7c67ec339cdc5e8。排除生成目录后的迁移 diff 为新增 54 行、删除 2 行。
