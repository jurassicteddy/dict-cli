# dict

An interactive command-line front end for macOS Dictionary.app.

![Demo: looking up English, Japanese and Chinese words with dict](docs/media/demo.gif)

[MP4 version](docs/media/demo.mp4). Definitions are shortened; their text belongs
to the dictionary publishers.

完整操作說明與 API 參考（繁體中文）：[docs/SOP.md](docs/SOP.md)

## Requirements

macOS 13 or later. Building from source needs Xcode.

## Install

From a release archive (download it and its `.sha256` file):

```sh
shasum -a 256 -c dict-*-macos-universal.tar.gz.sha256
tar -xzf dict-*-macos-universal.tar.gz
mkdir -p ~/.local/bin && cp dict-*-macos-universal/dict ~/.local/bin/
```

The binary is not notarized by Apple. If macOS blocks a downloaded copy, and
you trust it, remove the quarantine flag:
`xattr -d com.apple.quarantine ~/.local/bin/dict`

From source:

```sh
swift build -c release
mkdir -p ~/.local/bin && cp .build/release/dict ~/.local/bin/
```

`~/.local/bin` must be on your `PATH`.

## Use

```sh
dict serendipity     # every matching dictionary, then exit
dict --from ja --to en 勉強
dict --langs         # your dictionaries and language codes
dict --to fr happy   # no French dictionary: machine translation
dict 食べる
dict ice cream
dict                 # interactive prompt
```

| At the prompt | Does |
|---|---|
| any word or phrase | look it up |
| `:from [lang]`, `:to [lang]` | choose languages (`all` to reset) |
| `:langs` | list dictionaries and language codes |
| `:open [term]` | show it in Dictionary.app |
| `:history` | list recent lookups (saved in `~/.dict_history`) |
| `:help`, `:quit` | help; leave (also Ctrl-D) |
| Tab | complete English words and commands |

Long entries open in `less`; press `q` to return. Set `NO_COLOR` to disable bold.

## Languages

By default `dict` searches every dictionary enabled in Dictionary.app >
Settings, in that order. `--from` and `--to` narrow the list.

Where no dictionary covers a language, `dict` uses Apple's on-device
translation (macOS 26 or later). Download the languages once in System Settings >
General > Language & Region > Translation Languages. Chinese or Japanese input
without `--to` shows every language your dictionaries use.

## Limitations

- Choosing dictionaries uses **private, undocumented** Dictionary Services
  functions that a macOS update could break. Without them, plain lookups fall
  back to the public `DCSCopyTextDefinition`.
- Filtering is per dictionary: a two-way dictionary can answer in either
  direction.
- Spelling suggestions and Tab completion are English only.
- Entries arrive as unstructured text; line breaks are a best-effort guess.

## Test

```sh
swift test
```

## Package

```sh
scripts/package.sh      # writes dist/dict-<version>-macos-universal.tar.gz
```

Publishing steps: [docs/PUBLISHING.md](docs/PUBLISHING.md).

## License

[MIT](LICENSE). Dictionary content belongs to its respective publishers and is
not part of this project.
