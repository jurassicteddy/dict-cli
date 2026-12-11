# jtdict

**Select your translation languages in macOS System Settings, and `jtdict` makes
them available in your terminal**, alongside the dictionaries you've enabled in
Dictionary.app.

Set them up under System Settings > General > Language & Region > Translation
Languages (translation requires macOS 26 or later).

*Machine translation has been tested between English, Japanese and Traditional
Chinese. Other languages have not been tested yet.*

> [!IMPORTANT]
> **macOS only.** `jtdict` is built on Apple's Dictionary Services, so it does not
> run on Linux or Windows.

![Demo: looking up English, Japanese and Chinese words with jtdict](docs/media/demo.gif)

[MP4 version](docs/media/demo.mp4). Definitions are shortened; their text belongs
to the dictionary publishers.

完整操作說明與 API 參考（繁體中文）：[docs/SOP.md](docs/SOP.md)

## Install (macOS only)

### Requirements

- **macOS 13 or later**, on Apple Silicon or Intel
- At least one dictionary enabled in Dictionary.app > Settings
- Xcode, to build from source
- Optional: macOS 26 or later for machine translation

### Option 1: Homebrew

```sh
brew install jurassicteddy/tap/jtdict
```

Update with `brew update && brew upgrade jtdict`, and remove with
`brew uninstall jtdict`.

If you also copied a build to `~/.local/bin`, that copy may take precedence;
delete it with `rm ~/.local/bin/jtdict`.

### Option 2: build from source

```sh
git clone https://github.com/jurassicteddy/dict-cli.git
cd dict-cli
swift build -c release
mkdir -p ~/.local/bin && cp .build/release/jtdict ~/.local/bin/
```

### Option 3: download a release

Download the archive and its `.sha256` file from the
[Releases page](https://github.com/jurassicteddy/dict-cli/releases), then:

```sh
shasum -a 256 -c jtdict-*-macos-universal.tar.gz.sha256
tar -xzf jtdict-*-macos-universal.tar.gz
mkdir -p ~/.local/bin && cp jtdict-*-macos-universal/jtdict ~/.local/bin/
```

The binary is not notarized by Apple. If macOS blocks a downloaded copy, and
you trust it, remove the quarantine flag:
`xattr -d com.apple.quarantine ~/.local/bin/jtdict`

### Check the installation

`~/.local/bin` must be on your `PATH`. If `jtdict` is not found, run:

```sh
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc && source ~/.zshrc
```

Then:

```sh
jtdict --version
jtdict serendipity
```

### Uninstall

```sh
rm ~/.local/bin/jtdict ~/.jtdict_history
```

## Use

```sh
jtdict serendipity     # every matching dictionary, then exit
jtdict --from ja --to en 勉強
jtdict --langs         # your dictionaries and language codes
jtdict --to fr happy   # no French dictionary: machine translation
jtdict 食べる
jtdict ice cream
jtdict The weather is nice today   # a sentence: machine translation
jtdict                 # interactive prompt
```

| At the prompt | Does |
|---|---|
| any word or phrase | look it up |
| `:from [lang]`, `:to [lang]` | choose languages (`all` to reset) |
| `:langs` | list dictionaries and language codes |
| `:open [term]` | show it in Dictionary.app |
| `:history` | list recent lookups (saved in `~/.jtdict_history`) |
| `:help`, `:quit` | help; leave (also Ctrl-D) |
| Tab | complete English words and commands |

Long entries open in `less`; press `q` to return. Set `NO_COLOR` to disable bold.

## Languages

By default `jtdict` searches every dictionary enabled in Dictionary.app >
Settings, in that order. `--from` and `--to` narrow the list.

Where no dictionary covers a language, `jtdict` uses Apple's on-device
translation (macOS 26 or later). Download the languages once in System Settings >
General > Language & Region > Translation Languages. Chinese or Japanese input
without `--to` shows every language your dictionaries use. So does an English
phrase of two or more words that no dictionary has; a single unknown word gets
spelling suggestions instead.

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
jtdict intelligence
```

## Package

```sh
scripts/package.sh      # writes dist/jtdict-<version>-macos-universal.tar.gz
```

Publishing steps: [docs/PUBLISHING.md](docs/PUBLISHING.md).

## Contributors

- [@jurassicteddy](https://github.com/jurassicteddy): author and maintainer
- [Claude](https://github.com/claude) (Anthropic's AI model): co-wrote the code
  and documentation

## License

[MIT](LICENSE). Dictionary content belongs to its respective publishers and is
not part of this project.
