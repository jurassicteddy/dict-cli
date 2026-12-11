# dict

An interactive command-line front end for macOS Dictionary.app.

## Install

```sh
swift build -c release
mkdir -p ~/.local/bin && cp .build/release/dict ~/.local/bin/
```

`~/.local/bin` must be on your `PATH`.

## Use

```sh
dict serendipity     # one definition, then exit
dict 食べる
dict ice cream
dict                 # interactive prompt
```

| At the prompt | Does |
|---|---|
| any word or phrase | look it up |
| `:open [term]` | show it in Dictionary.app |
| `:history` | list recent lookups (saved in `~/.dict_history`) |
| `:help`, `:quit` | help; leave (also Ctrl-D) |
| Tab | complete English words and commands |

Long entries open in `less`; press `q` to return. Set `NO_COLOR` to disable bold.

## Languages

`dict` searches the dictionaries enabled in Dictionary.app > Settings. To add a
language, enable its dictionary there. To change which one wins, drag it higher
in that list.

## Limitations

- Only the first matching dictionary's entry is returned (public API,
  `DCSCopyTextDefinition`). Use `:open` to see all of them. For example, with a
  Chinese dictionary ranked above an English one, `run` matches pinyin *rùn*.
- Spelling suggestions and Tab completion are English only.
- Entries arrive as unstructured text; line breaks are a best-effort guess.

## Test

```sh
swift test
```
