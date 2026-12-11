# Changelog

## 0.1.1 (2026-12-11)

- English phrases that no dictionary has are now machine-translated; before,
  they gave "No definition found".
- Machine translation tested between English, Japanese and Traditional Chinese.
- The repository is renamed from `dict-cli` to `jtdict`.

## 0.1.0 (2026-12-11)

First version.

- One-shot and interactive lookup using the dictionaries enabled in Dictionary.app.
- Language selection with `--from`, `--to`, `:from`, `:to` and `--langs`.
- Spelling suggestions and Tab completion (English), history, paging.
- `--version`.
- The command is `jtdict`.
- Homebrew formula `jtdict` in `jurassicteddy/homebrew-tap`.
- Apple Translation fills in languages no dictionary covers (macOS 26+), so
  Chinese and Japanese input shows every configured language.
- Traditional Chinese usage guide in `docs/SOP.md`.
