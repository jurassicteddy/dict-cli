# dict

**Select your translation languages in macOS System Settings, and `dict` makes
them available in your terminal**, alongside the dictionaries you've enabled in
Dictionary.app.

Set them up under System Settings > General > Language & Region > Translation
Languages (translation requires macOS 26 or later).

> [!IMPORTANT]
> **macOS only.** `dict` is built on Apple's Dictionary Services, so it does not
> run on Linux or Windows.

![Demo: looking up English, Japanese and Chinese words with dict](docs/media/demo.gif)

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

> This works only once this repository and
> [homebrew-tap](https://github.com/jurassicteddy/homebrew-tap) are public.
> While they are private, build from source (option 2).

```sh
brew tap jurassicteddy/tap
brew install jurassicteddy/tap/jtdict
```

The package is called `jtdict`; the command is `dict`. It cannot be installed
together with Homebrew's own `dict` formula. Update with
`brew update && brew upgrade jtdict`, and remove with `brew uninstall jtdict`.

If you also copied a build to `~/.local/bin`, that copy may take precedence;
delete it with `rm ~/.local/bin/dict`.

### Option 2: build from source

```sh
git clone https://github.com/jurassicteddy/dict-cli.git
cd dict-cli
swift build -c release
mkdir -p ~/.local/bin && cp .build/release/dict ~/.local/bin/
```

### Option 3: download a release

Available once a release has been published. Download the archive and its
`.sha256` file from the Releases page, then:

```sh
shasum -a 256 -c dict-*-macos-universal.tar.gz.sha256
tar -xzf dict-*-macos-universal.tar.gz
mkdir -p ~/.local/bin && cp dict-*-macos-universal/dict ~/.local/bin/
```

The binary is not notarized by Apple. If macOS blocks a downloaded copy, and
you trust it, remove the quarantine flag:
`xattr -d com.apple.quarantine ~/.local/bin/dict`

### Check the installation

`~/.local/bin` must be on your `PATH`. If `dict` is not found, run:

```sh
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc && source ~/.zshrc
```

Then:

```sh
dict --version
dict serendipity
```

### Uninstall

```sh
rm ~/.local/bin/dict ~/.dict_history
```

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
