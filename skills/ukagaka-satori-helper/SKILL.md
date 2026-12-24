---
name: ukagaka-satori-helper
description: 里々（さとり / Satori SHIORI）で動く伺か（ukagaka）のゴーストを作る・直す。satori.dll と dic*.txt があるフォルダが対象。トークやセリフを足す、選択肢やメニュー・ステータス画面を作る、なでられ・つつかれなど既存の反応を直す、里々でそれが作れるかを判断する、といったとき。さくらスクリプト、サーフェス、バルーンの扱いも含む。
---

## 入っているもの

```
references\   引く。下に「先頭」「全部」「通読」とあるものは、そのとおりに読む。ほかは、行範囲 (L開始-終了) が書いてあれば、必要な節の行範囲だけ読む
  syntax.md             里々の記法コア。辞書に触るなら通読する
  syntax_ref.md         関数・変数・壊れやすい細部の事典。必要な節だけ引く
  ssp_ref.md            SSP のタグ・イベント・プロパティの辞書（1行1項目）。開かずに検索する
  capabilities.md       作れるかどうかを判断する。先頭（前提・条件・規模・依頼から引く。L1-125）を読み、当たった節だけを行範囲で読む
  dialogue.md           利用者への提案・説明・依頼・報告
  talk.md               トークを書く手順と、触り反応の扱い
  patterns.md           直しやすく作る決まりと、データを持つ・並べる型
  ui_architecture.md    見せて操作させるもの。型の分け方と、バルーンとシェルのどちらに置くか。短いので先頭から全部読む
  ui_patterns.md        専用画面の型（重ねる・時間で動かす・掴んで並べ替える）。使う型の節だけ引く
  display.md            バルーンに出すと決めたものの書き方
  internals.md          里々が黙ってやっていること（なで・つつかれ・ランダムトーク・終了・表情の戻り・選択肢の ID・自動のウェイト）。開かずに、下の検索で引く
  testing.md            確かめ方
  testing_ref.md        確かめ方の場面別の話。必要な節だけ引く
  spec_links.md         仕様書のページの一覧。検索で足りないときに開く

scripts\      実行する（詳細・例は各ファイルの冒頭コメントにある）
  satori_dic.ps1        辞書を読み書きする。Shift_JIS を壊さない
  satori_runner.ps1     SSP を介さずにイベントを送り、応答を見る（以後「テスター」と呼ぶ）
  satori_script.ps1     返ったさくらスクリプトが壊れていないか検査する
  satori_lint.ps1       辞書を実行せずに検査する。里々の lint（ShioriLint）も付ける
  satori_log.ps1        里々の内部ログに問い合わせる
  Get-GhostInfo.ps1     動作中の SSP と里々から値を取る
  ukadoc_search.ps1     UKADOC と里々の仕様書を検索する
```

`internals.md` は、名前か症状の語で目次の行を検索し、出た行範囲だけを読む。

```
grep -hE '^( *- |\|).*(OnTalk|OnSatoriClose|サーフェス戻し)' references/internals.md
```

複数の文書の見出しをまとめて見るなら `grep -hnE '^#{1,3} ' references/<文書1>.md references/<文書2>.md`（`-h` を付け、行ごとのパスを出さない）。

### スクリプト実行チートシート

`scripts\` はこの SKILL.md からの相対パス。引数はすべて必須（空文字 `""` が必要な箇所あり）。

```powershell
# 辞書操作（Shift_JIS が混じるゴーストでは read_file/直接編集ではなく必ずこれを使う）
powershell -ExecutionPolicy Bypass -File scripts\satori_dic.ps1 list <ghost\master>
powershell -ExecutionPolicy Bypass -File scripts\satori_dic.ps1 find <ghost\master> <語>
powershell -ExecutionPolicy Bypass -File scripts\satori_dic.ps1 read <辞書ファイル> <開始行> <終了行>
powershell -ExecutionPolicy Bypass -File scripts\satori_dic.ps1 write <辞書ファイル> <内容ファイル> <開始行> <終了行>
powershell -ExecutionPolicy Bypass -File scripts\satori_dic.ps1 insert <辞書ファイル> <内容ファイル> <行番号>
powershell -ExecutionPolicy Bypass -File scripts\satori_dic.ps1 create <辞書ファイル> <内容ファイル>

# 検査・テスト・情報取得
powershell -ExecutionPolicy Bypass -File scripts\satori_lint.ps1 <ghost\master>
powershell -ExecutionPolicy Bypass -File scripts\satori_runner.ps1 <seq.txt> <ghost\master> <作業フォルダ> <savedata|"">
powershell -ExecutionPolicy Bypass -File scripts\satori_script.ps1 <runner出力ファイル>
powershell -ExecutionPolicy Bypass -File scripts\satori_log.ps1 <internal.log> <problems|event|trace> <語|"">
powershell -ExecutionPolicy Bypass -File scripts\Get-GhostInfo.ps1 <ghost\master> -Name <名前>
```

---

## 里々と SSP は別のものである

里々は SHIORI である。イベントを受け取り、さくらスクリプトの文字列を組み立てて返す。行うのはそれだけ。

SSP はベースウェアである。その文字列を解釈して実行する。画面・音・入力・時間を持っているのは、すべて SSP の側。

```
里々   文字列を作る
SSP    その文字列が何を意味するかを決め、実行する
```

ここから6つが決まる。**個別の機能を調べる前に、これで切り分ける。**

1. **辞書に書けるのは文字列までである。** 出したものがどう見えるか、どう鳴るか、いつ起きるかは SSP が決める。辞書が正しくても、意図したとおりになるとは限らない。
2. **SSP が持つ情報は、辞書の変数のようには読めない。** 問い合わせ（`（get_property,…）` など）で答えを受け取る形でしか手に入らず、返るのは SSP が動いているときだけ。
3. **さくらスクリプトの仕様は、里々の仕様ではない。** 「里々で書けるか」と「SSP が解釈するか」は別の問いで、版の変化も連動しない。
4. **確かめられるのは、里々が返した文字列までである。** SSP で何を起こすかは実行環境でしか分からない。
5. **辞書は自分から動き出せない。** イベントが来たときだけ動く。常時監視は成立しない。
6. **さくらスクリプトの実行の途中には手を出せない。** 実行中に 200 で返すと、実行中のものは破棄され、返したものが先頭から再生される。どこまで実行されたかを知る手段も無い（続ける返し方は → `capabilities.md`「実行の途中には手を出せない」）。

---

## 用語

### 作業フォルダ

`satori_runner.ps1` だけが受け取る使い捨ての一時フォルダ。エージェントが一時領域を持っているならそれを使い、無ければ OS の一時領域の下に専用フォルダを作る。使い捨てなので控えの置き場所にはならない。

スクリプトがこの中でファイルを作り消すため、**次の2つは絶対に渡さない**：

- 本番のゴーストフォルダ（`ghost\master` とその親）
- いま作業しているディレクトリ

---

## ghost\master の下は、すべて作業対象

- サブフォルダの `dic*.txt` も `＄辞書フォルダ` で読まれ、検査もサブフォルダまで走る。退避やコピーを `ghost\master` の中に置かない
- `satori.dll` の差し替え等で控えを取るときは `ghost\master_backup` のように `master` の外へ置く（→ `testing_ref.md`「satori.dll が古くて動かないとき」）

---

## 必ず守る不変条件と依頼別の進め方

### 不変条件（すべての依頼で厳守）

1. **編集前に文字コードと里々の版を確かめる**: `satori_dic.ps1 list <ghost\master>` を実行し、「Shift_JIS が混じります」が返ったら**以後の読み書きはすべて `satori_dic.ps1` を通す**（直接編集で文字化けすると戻せない）。「UTF-8 です」なら直接編集可。出力の `里々: phase Mc…` と `references\` の版条件を比べ、満たさない書き方は避ける。
2. **作業領域の境界を守る**: `ghost\master` に一時ファイルや退避を置かない。
3. **未知の仕様を推測で書かない**: 書き方に確信が無い関数・タグ・イベント名は、「仕様を引く」の手順で確かめる。
4. **辞書に触れたら検証を通す**: 里々は誤りがあっても止まらない。セリフを書いただけでも `satori_lint.ps1` を通し、処理や画面を触ったらテスター（`satori_runner.ps1`）と `satori_script.ps1` まで通す（→ `testing.md`）。
5. **確かめた範囲を超えて「動いた」と報告しない**: 画面の見え方など実機確認が要る部分は具体的に依頼する（→ `dialogue.md`「報告する」）。

### 依頼タイプ別の進め方

依頼の性質に応じて必要な段階だけ踏む（既にあるものを直すだけなら、相談・提案を挟まず調査と修正へ進んでよい）。

| 依頼のタイプ | 進め方の要点と理由 |
|---|---|
| **作れるかの相談・可否判断** | `capabilities.md` の先頭で依頼を要素に割って条件を当て、「依頼から引く」で当たった節を引いて可否と境界を切り分け、できない部分は同じ場で代案を添えて答える（`dialogue.md`） |
| **原因調査・バグ修正** | 辞書（動きをシェルに書いてあるなら `surfaces.txt` も）で、使っているタグと処理を見る → 見え方や動きの不具合なら `ssp_ref.md` をタグ名と困った言葉（「落ちてこない」「消えない」など）で、覚えのない動きや、書いたのに反応しないものなら `internals.md` を逆引きで調べ、原因と利用箇所（`satori_dic.ps1 find`）を特定する → 直して検証を通す（`testing.md`）→ 画面で見てもらう所を添えて報告（`dialogue.md`） |
| **トーク・セリフの追加** | `syntax.md` を読み、既存辞書の構成・口調・題材を掴んでから `talk.md` の手順で別辞書へ書き、`satori_lint.ps1` を通す |
| **機能・専用画面の新規作成**（一覧・メニュー・ボタン・ステータスなど見せて操作させるものを含む） | `capabilities.md` の先頭で依頼を要素に割って条件を当て、「依頼から引く」で当たった節を引いて可否確認 → 既存辞書（口調・構成）を見る → 置き場を選ぶ（下記）→ `dialogue.md` に沿って、置き場を含めた形の案を提示（答えを持たない相手に細部の判断を投げないため。`dialogue.md` は案を出す前に読む）→ `syntax.md` と下の逆引きで設計・実装（調整値は `＠` で先頭に置く。`patterns.md`「直しやすく作る」）→ `testing.md` で全検証と一周（「利用者になって一周する」） → 報告 |

置き場を選ぶ: 見せて操作させるもの（トークの流れで返事を選ばせる選択肢は除く）は、案を出す前に `ui_architecture.md` で、バルーン・シェル・その組み合わせ（「両方を使う」）から選ぶ。利用者が置き場を指定していなければ、バルーンでもシェルでも成り立つものは、バルーンに置く形とシェルに置く形（組み合わせが向くならその形も）を、それぞれに要る絵（何の絵が何枚か、どちらが用意するか）と、バルーンは利用者の設定で崩れうることを書き添えて並べ、1回で示す。

---

## 目的・症状別の逆引き

複数に当てはまる場合は上から順に引く（どこに置くかが決まらないと、データの持ち方や表示も決まらない）。

| やりたいこと・起きた症状 | 最初に引くファイル |
|---|---|
| 里々で作れるか判断したい、できる範囲・限界を知りたい | `capabilities.md` |
| 一覧・メニュー・ボタン・ステータス画面・ミニゲームなど見せて操作させるもの（トークの流れで返事を選ばせる選択肢は除く → `syntax_ref.md`「選択肢」。バルーンとシェルのどちらに置くか）、絵を動かす、ウィンドウを掴んで動かさせる | `ui_architecture.md`（重ねる・時間で動かす・掴んで並べ替える型は `ui_patterns.md` の使う節） |
| 複数のデータを持って並べる（一覧・メニュー・図鑑）、件数が増える記録、調整値の設定化 | `patterns.md` |
| バルーンに出すと決めたものの組み立て：行揃え・枠・メニューを組む、ちらつかせずに描き直す（`\C`）、割り込ませないトーク（文字や画像のタグは辞書を検索） | `display.md` |
| シェルに出すと決めたものの組み立て：サーフェスの切り替え、当たり判定のクリックの受け方、文字画像・数字の出し方 | `ui_architecture.md`「2つの類型」「シェルに出す」、数字は辞書（`ssp_ref.md`）を `数字` で検索（`surfaces.txt` の記法はまず辞書を検索し、無ければ仕様を引く） |
| トークやセリフを書き足したい、触り反応を頼まれた | `talk.md` |
| 書いた覚えのない動きをする、書いたのに反応しない、内蔵処理（なで・戻し等）を変えたい | `internals.md` |
| 絵・ウインドウ・バルーンが、書いたとおりに見えない・動かない・消えない | 辞書（`ssp_ref.md`）を、タグ名と困った言葉（「落ちてこない」など）で検索 |
| 関数・変数・条件式・エスケープなどの詳細仕様を引きたい | `syntax_ref.md` |
| SSP のタグ・イベントの使い方を引きたい | 「仕様を引く」の辞書を検索する |
| `satori_lint` / テスター / `Get-GhostInfo` の使い方や結果の読み方 | `testing.md`（状態を作る、ランダムトーク、SSP や起動中の里々の値、`satori.dll` の差し替えは `testing_ref.md`） |

---

## 仕様を引く

### SSP のタグ・イベント・プロパティは、まず辞書を検索する

`references/ssp_ref.md` は、1行が1項目の辞書である。開かずに、要る名前をまとめて検索する。名前を知らなければ、日本語の言葉で引く。

```
grep -hF -e 'timerraise' -e '\_l' -e '透明度' references/ssp_ref.md
```

`-F`（文字どおりの検索）で引く。正規表現だと `\s` `\b` `\t` などが別の意味になり、全行が返る。

| 状況 | すること |
|---|---|
| 書き方に確信がある | 引かずに書く |
| 辞書の行に、要る引数や Reference まで書いてある | その行で書く。UKADOC で確かめ直さない。行の `→` の先も読まない（書いたとおりに動かない原因を調べるときは読む） |
| 辞書の行に書き方が無く、`→` で文書の節を指している | その節を読む（里々の側の動きは UKADOC に無い） |
| 辞書に無い、または行に要る引数や Reference が無い | 足りない語だけを、次の「検索で引く」で引く |

名前や書式が分からないものを、推測で書かない。どの手段でも確かめられなければ、何が確かめられなかったかを利用者に伝える。

### 検索で引く

辞書で足りなかった SSP の語と、`syntax_ref.md` に無い里々の語を引く。UKADOC と里々の仕様書の、どの分類にあるか分からない項目も1回で引ける。

```powershell
powershell -ExecutionPolicy Bypass -File scripts\ukadoc_search.ps1 <語> -Source ukadoc
powershell -ExecutionPolicy Bypass -File scripts\ukadoc_search.ps1 <語> -Source satori_docs
powershell -ExecutionPolicy Bypass -File scripts\ukadoc_search.ps1 <候補の id>
```

- 先頭の1件の全文と、ほかの候補の題名・id が出る。先頭が目当ての項目でなければ、候補の id を渡して引き直す
- `-Source` は、SSP とさくらスクリプトなら `ukadoc`、里々なら `satori_docs`。省くと、YAYA など里々以外の SHIORI の資料も混ざる
- 語全体の部分一致なので、**スペースを含まない単語1つ**で引く（`OnSurfaceRestore` `\_l` `サーフェス戻し` 等）
- **0件は「存在しない」ではない**。複合語は分解し、日本語の説明語・英語のタグ名・上位概念の3方向から引く。それでも無ければ、`spec_links.md` のページを直接読む（検索できるのは週1回の写しで、新しい項目が無いことがあるため）
- **大文字と小文字は区別されない**。`\C` で引くと `\c` も出るため、大文字小文字だけが違うタグは題名で見分ける
- PowerShell を動かせない環境では、同じ検索を提供する MCP（`search_docs` / `get_doc`）があれば使い、無ければ `spec_links.md` のページを直接読む

### ページを直接読む

検索で出ないときは、`references/spec_links.md` の一覧からページを開く。
