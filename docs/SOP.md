# jtdict 操作規範（SOP）與 API 參考

`jtdict` 是 macOS「辭典」App（Dictionary.app）的命令列介面。它查詢你在「辭典」App 中啟用的辭典，並可指定查詢語言與解釋語言。

> 本文件以 macOS 26.7.3、Swift 6.4.2 為驗證環境。

## 1. 標準作業程序

### 步驟一：啟用辭典

1. 開啟「辭典」App，選單列「辭典」>「設定」。
2. 勾選要使用的辭典。清單順序就是 `jtdict` 顯示結果的順序，可拖曳調整。

### 步驟二：安裝

**方法一：Homebrew**（需等 `dict-cli` 與 `homebrew-tap` 兩個儲存庫都公開後才能使用）

```sh
brew tap jurassicteddy/tap
brew install jurassicteddy/tap/jtdict
```

更新：`brew update && brew upgrade jtdict`；移除：`brew uninstall jtdict`。

**方法二：從原始碼建置**

需要 Xcode。以下指令都在專案資料夾（原始碼所在位置）中執行。

```sh
cd dict-cli                 # 換成你的專案資料夾路徑
swift build -c release
mkdir -p ~/.local/bin && cp .build/release/jtdict ~/.local/bin/
```

`~/.local/bin` 必須在 `PATH` 中。若出現 `command not found`，執行 `rehash` 或開啟新的終端機視窗。

### 步驟三：下載翻譯語言（需要 macOS 26 以上）

當辭典沒有涵蓋某個語言方向時（例如中文→日文），`jtdict` 會使用 Apple 的裝置端翻譯。每種語言只需下載一次：

「系統設定」>「一般」>「語言與地區」>「翻譯語言」，下載需要的語言（例如英文、繁體中文、日文）。

### 步驟四：查詢可用的語言

```sh
jtdict --langs
```

輸出會列出 `--from`、`--to` 可用的語言代碼，以及每本辭典支援的方向（例如 `[ja->en, en->ja]`）。

### 步驟五：查詢單字

預設查詢**所有**已啟用的辭典，每筆結果前面標示辭典名稱。

```sh
jtdict run
jtdict 電腦
jtdict 食べる
jtdict ice cream          # 片語不需要引號
```

輸入**中文或日文**且未指定 `--to` 時，會列出你辭典中的每一種語言（繁體中文、英文、日文）。辭典查不到的部分由機器翻譯補上，標示為 `Apple Translation (machine)`：

| 輸入 | 繁體中文 | 英文 | 日文 |
|---|---|---|---|
| `jtdict 電腦` | 辭典 | 辭典 | 機器翻譯 |
| `jtdict 食べる` | 機器翻譯 | 辭典 | 辭典 |

像「勉強」這種中日文都有的詞，兩種語言的結果都會列出。

### 步驟六：指定語言

`--from` 是你輸入的字詞的語言，`--to` 是解釋所用的語言。省略任一項即代表全部（`all`）。

| 目的 | 指令 |
|---|---|
| 英翻中 | `jtdict --from en --to zh-TW run` |
| 中翻英 | `jtdict --from zh --to en 電腦` |
| 日翻英 | `jtdict --from ja --to en 勉強` |
| 英翻日 | `jtdict --from en --to ja happy` |
| 英英解釋 | `jtdict --from en --to en happy` |
| 只查臺灣中文辭典 | `jtdict --from zh-TW --to zh-TW 勉強` |
| 任何語言翻成日文 | `jtdict --to ja happy` |

| 代碼 | 意義 |
|---|---|
| `en` | 英文（含 `en-US`） |
| `zh` | 所有中文辭典 |
| `zh-TW` | 臺灣繁體中文 |
| `zh-HK` | 香港繁體中文 |
| `ja` | 日文 |
| `all` | 不限（預設） |

也可以選擇辭典以外的語言，由機器翻譯提供（完整清單見 `jtdict --langs`）：

```sh
jtdict --to fr happy              # 英文 → 法文
jtdict --to ko 電腦               # 中文 → 韓文
jtdict --from fr bonjour          # 法文 → 你辭典中的各語言
jtdict --to zh-Hans computer      # 英文 → 簡體中文
```

非中、日、韓文的外語輸入會被當作英文，查詢其他語言時請加上 `--from`。

若在「辭典」App 啟用新的辭典，`jtdict` 會自動使用，並優先於機器翻譯。

### 步驟七：互動模式

```sh
jtdict                          # 查詢所有辭典
jtdict --from ja --to en        # 啟動時就指定語言
```

操作範例（`#` 後為說明，不需輸入）：

```text
jtdict> serendipity             # 查詢
jtdict> :from en                # 只查英文字詞
jtdict[en->all]> :to ja         # 解釋用日文
jtdict[en->ja]> happy
jtdict[en->ja]> :to all
jtdict[en->all]> :from all      # 回到預設
jtdict> :quit
```

| 指令 | 功能 |
|---|---|
| `:from [代碼]` | 設定查詢語言；不加代碼則顯示目前設定 |
| `:to [代碼]` | 設定解釋語言 |
| `:langs` | 列出辭典與語言代碼 |
| `:open [字詞]` | 在「辭典」App 中開啟（預設為上一個查詢的字詞） |
| `:history` | 顯示最近查詢紀錄 |
| `:help` | 說明 |
| `:quit` | 離開（或按 Ctrl-D） |

其他按鍵：Tab 補全英文單字與指令；上、下方向鍵叫出歷史紀錄；長篇結果以 `less` 分頁顯示，按 `q` 返回。

語言設定只在當次執行中有效。

### 步驟八：在腳本中使用

```sh
jtdict --from en --to zh-TW apple > apple.txt    # 輸出為純文字
printf 'apple\nbanana\n' | jtdict                # 逐行查詢
```

| 結束代碼 | 意義（單次查詢） |
|---|---|
| 0 | 找到 |
| 1 | 找不到 |
| 2 | 參數錯誤，或沒有符合指定語言的辭典 |

### 步驟九：更新與移除

```sh
# 修改程式後：在專案資料夾中測試、重新建置、覆蓋安裝
swift test && swift build -c release && cp .build/release/jtdict ~/.local/bin/

# 移除程式與查詢紀錄
rm ~/.local/bin/jtdict ~/.jtdict_history
```

### 疑難排解

| 狀況 | 處理方式 |
|---|---|
| `No dictionary or translation covers …` | 執行 `jtdict --langs` 確認代碼 |
| `Not downloaded yet: …` | 依步驟三下載翻譯語言 |
| `No definition found …` | 檢查拼字；簡體字需先啟用簡體中文辭典 |
| `Language selection is unavailable …` | macOS 更新可能移除了私有函式；不加 `--from`、`--to` 仍可查詢 |
| 剛啟用的辭典沒有出現 | 重新啟動 `jtdict` |

## 2. API 參考

### 2.1 公開 API

| API | 框架 | 在 `jtdict` 中的用途 | 文件 |
|---|---|---|---|
| `DCSCopyTextDefinition` | CoreServices（Dictionary Services） | 取得純文字解釋（後備查詢路徑） | [Apple][def] |
| `DCSDictionaryRef` | CoreServices | 代表一本辭典的不透明物件 | [Apple][ref] |
| `LanguageAvailability`、`TranslationSession` | Translation（macOS 26+） | 辭典未涵蓋語言時的裝置端翻譯 | [Apple][translation] |
| `NSSpellChecker` | AppKit | 拼字建議、Tab 補全（僅英文） | [Apple][spell] |
| `NSWorkspace.open(_:)` | AppKit | 以 `dict://` 網址開啟「辭典」App | [Apple][workspace] |
| `readline`、`add_history` | libedit | 行編輯與歷史紀錄 | `man 3 editline` |

函式原型：

```c
CFStringRef DCSCopyTextDefinition(DCSDictionaryRef dictionary,
                                  CFStringRef textString,
                                  CFRange range);
```

SDK 標頭檔註明 `dictionary` 參數一律傳入 `NULL`。標頭檔位置：

```sh
echo "$(xcrun --show-sdk-path)/System/Library/Frameworks/CoreServices.framework/Frameworks/DictionaryServices.framework/Headers/DictionaryServices.h"
```

### 2.2 私有 API（未公開）

語言選擇功能需要下列函式。Apple **沒有提供文件，也不保證相容性**。`jtdict` 以 `dlsym` 在執行時載入；若載入失敗，會退回公開 API。使用私有 API 的程式無法上架 Mac App Store。

| 函式 | 用途 |
|---|---|
| `DCSCopyAvailableDictionaries` | 列出系統中的辭典 |
| `DCSDictionaryGetIdentifier` | 辭典識別碼，用來比對已啟用清單 |
| `DCSDictionaryGetName` | 辭典顯示名稱 |
| `DCSDictionaryGetLanguages` | 辭典的語言方向 |
| `DCSCopyTextDefinition`（傳入特定辭典） | 查詢指定辭典；函式本身公開，但傳入非 `NULL` 的辭典屬未公開用法 |

已啟用的辭典及順序讀自偏好設定 `com.apple.DictionaryServices` 的 `DCSActiveDictionaries`（同樣未公開）：

```sh
defaults read com.apple.DictionaryServices DCSActiveDictionaries
```

參考資料（第三方）：Mattt, “Dictionary Services,” [NSHipster][nshipster]。該文介紹上述部分私有函式。

以上資料皆為線上文件，沒有 DOI 或 ISBN。

## 3. 限制

- **機器翻譯不是辭典**：通常只給一個詞或短句，沒有詞性、例句或多重詞義，單字翻譯也可能選錯意思。
- **語言標示修正**：雙語辭典回報的其中一個方向是「A → A」（例如譯典通回報中文→中文，實際以英文解釋）。當同一本辭典同時有 A → A 與 B → A 時，`jtdict` 會將前者視為 A → B。這是依實測推斷的規則。
- **以整本辭典為單位篩選**：雙向辭典被選中後，兩個方向的詞條都可能出現。
- **不含線上來源清單**：維基百科不會出現在 `--langs`，只有在不指定語言且其他辭典都查不到時，才可能透過公開 API 查到。
- 拼字建議與 Tab 補全僅支援英文。
- 辭典內容是未結構化的純文字，換行排版為推測結果。

[def]: https://developer.apple.com/documentation/coreservices/1446842-dcscopytextdefinition
[ref]: https://developer.apple.com/documentation/coreservices/dcsdictionary
[translation]: https://developer.apple.com/documentation/translation/translationsession
[spell]: https://developer.apple.com/documentation/appkit/nsspellchecker
[workspace]: https://developer.apple.com/documentation/appkit/nsworkspace
[nshipster]: https://nshipster.com/dictionary-services/
