# 仕様書のページ

検索で足りないときに、直接読むページの一覧。検索のしかたは `SKILL.md`「仕様を引く」。

**UKADOC** ── SSP とさくらスクリプトの仕様書

| | |
|---|---|
| 全体の案内 | `https://ukatech.shillest.net/ukadoc-spec/llms.txt` |
| さくらスクリプト | `https://ukatech.shillest.net/ukadoc-spec/list/sakura-script/index.md` |
| SSP が内蔵する SAORI（`internal_*`） | `https://ukatech.shillest.net/ukadoc-spec/spec/saori-ex/index.md` |
| SHIORI イベント | `https://ukatech.shillest.net/ukadoc-spec/list/shiori-event/index.md` |
| SHIORI リソース | `https://ukatech.shillest.net/ukadoc-spec/list/shiori-resource/index.md` |
| プロパティシステム | `https://ukatech.shillest.net/ukadoc-spec/list/propertysystem/property-system/index.md` |
| ゴーストの `descript.txt` | `https://ukatech.shillest.net/ukadoc-spec/descript/ghost/index.md` |
| シェルの `descript.txt` | `https://ukatech.shillest.net/ukadoc-spec/descript/shell/descript-txt/index.md` |
| `surfaces.txt` | `https://ukatech.shillest.net/ukadoc-spec/descript/shell-surfaces/index.md` |
| シェルの作り方、着せ替えの設定 | `https://ukatech.shillest.net/ukadoc-spec/dev/shell.md` `https://ukatech.shillest.net/ukadoc-spec/dev/bind.md` |
| バルーンの `descript.txt` | `https://ukatech.shillest.net/ukadoc-spec/descript/balloon/index.md` |

**里々の仕様書** ── 里々の関数と変数

| | |
|---|---|
| 全体の案内 | `https://ukatech.shillest.net/satori-docs/llms.txt` |
| 内蔵関数（`set` `when` など） | `https://ukatech.shillest.net/satori-docs/functions/index.md` |
| ssu の関数（`calc` `substr` など） | `https://ukatech.shillest.net/satori-docs/ssu/index.md` |
| システム変数・組み込み名 | `https://ukatech.shillest.net/satori-docs/system/index.md` |
| SAORI の呼び出し（戻り値の受け方、内蔵 SAORI の版と非同期） | `https://ukatech.shillest.net/satori-docs/other/saori.md` |
| エラーメッセージ | `https://ukatech.shillest.net/satori-docs/other/error-messages.md` |
| ACP 版（`Mc1XX`）との違い | `https://ukatech.shillest.net/satori-docs/other/unicode-changes.md` |

- どれも1項目1ファイルの Markdown。`index.md` は分類一覧で、相対リンクを辿って項目ファイルを開く
- **UKADOC のさくらスクリプトは、ファイル名からは引けない**（`\![execute,filewatch]` → `bang-execute-filewatch.md`）。一覧に並ぶタグ名で探す
- 里々の仕様書は、英字の関数はファイル名が関数名（`functions/set.md` `ssu/calc.md`）。日本語名の関数（`単語の追加` → `add-word.md` など）は一覧から辿る。`functions/`（内蔵関数）と `ssu/` の2か所に分かれ、取り違えると 404 になる（`lsimg` `mkdir` `calc` `substr` などは `ssu/`）。どちらか分からなければ両方の一覧を見る
- **里々の仕様書は新しい Unicode 版（`Mc2XX`）のもの**。古い `satori.dll` では動かない関数もあるためテスターで確かめる（→ `testing_ref.md`「satori.dll が古くて動かないとき」）
- 開けなければ「全体の案内」から辿り直すか Web 検索する（`site:ukatech.shillest.net` や `里々 <関数名>`）。そこで止まらない
