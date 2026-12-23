# SSP のタグ・イベント・プロパティの辞書

1行が1項目。開かずに、要る名前や日本語の言葉を `grep -hF -e` で検索する（書き方は `SKILL.md`「仕様を引く」）。
ここに無い名前は `SKILL.md`「仕様を引く」で引く（ここに無いことは、SSP に無いことを意味しない）。

## タグに共通の決まり

- `\0` `\1` `\p[N]` ── 話すキャラクター（スコープ）を切り替える。3人目以降は `\p[2]` から
- `\s[N]` ── サーフェス（立ち絵の表情）を指定する
- `\![raise,イベント名,…]` ── 別のイベントを発生させる（今のスクリプトは終わる）
- `\![embed,イベント名,…]` ── 別のスクリプトを埋め込む。列の途中に置くと、そこに到達した時点で辞書が呼ばれる。再生の途中で変数を変えるなら、呼んだイベントで `（set,…）` する → `ui_patterns.md`「時間で動かす」
- 大文字と小文字で別のタグ ── さくらスクリプトは区別する。`\c`（バルーン消去）と`\C`（先頭に置くと直前のバルーンに追記し `\0` へ戻る）、`\_v`（音の再生）と`\_V`（再生終了待ち）は別物。ほかにもあるので、大文字と小文字は仕様書の表記どおりに書く
- 効果の寿命（いつまで続くか・元に戻す） ── 既定はそのスクリプト1回（`\e` まで）。説明に「ゴースト終了まで有効」と明記された例外は続く: `\![set,sticky-window]` `\![set,zorder]` `\![set,alignmenttodesktop]` `\![set,alpha]` `\![set,scaling]` 等 → `ui_patterns.md`「終わったら戻す」

## 吹き出しの文字と画像

- `\_l[x,y]` ── 次の文字を置く位置を動かす。数値だけ=ピクセル（描画範囲の左上から）、`em`=文字の高さ、`lh`=行の高さ（`em`＋行間）、`%`=100%が `1em`、頭に `@`=今の位置から、`centerx` `centery`=バルーン画像の中央、省略=動かさない。X と Y で別の形も、小数も可。文字を並べるなら `em` `lh`、図形ならピクセル。使うと行揃えは左に戻る
- `\n` `\n[x]` ── 改行。`half`=半行、`150`=1.5行（%）、負の値=上へ戻る、`0`=縦に動かず改行扱い（同じ行で左寄せと右寄せを使い分けられる） → `display.md`「`\f[align]` ── 行揃え」
- `\f[…]` ── 文字の見た目（フォント・色）。装飾と `color` `height` `align` `valign` `default` のほか `name` `shadowcolor` `shadowstyle` `anchor.font.color` などがある（`name` も値に `disable` を取る）。書式は `SKILL.md`「仕様を引く」で引く。全部の名前は `https://ukatech.shillest.net/ukadoc-spec/list/sakura-script/font/index.md`
- `\f[color,#FF0000]` `\f[color,disable]` ── 文字色を変える（背景色は利用者が選ぶので色を固定しない → `display.md`「色を固定しない」）。`disable` は色だけの無効表示で、灰色のへこんだ見た目になる（選べない項目用）
- `\f[default]` `\f[disable]` ── 文字の見た目を全部、既定へ戻す・無効表示にする（選べない項目用）。`\f` の効果は `\f[…,default]` か `\e` まで続き、別のスクリプトには持ち越さない
- `\f[装飾,true]` ── 文字の装飾。`bold` 太字、`italic` 斜体、`underline` 下線、`strike` 取り消し線、`outline` 白抜き、`sub` 下付き、`sup` 上付き。値は `true` `false` `default`（既定に戻す）`disable`（無効表示の見た目）
- `\f[height,20]` `\f[height,+3]` `\f[height,200%]` ── 文字サイズ（大きく・小さく）
- `\f[align,left]` `\f[align,center]` `\f[align,right]` ── 行揃え（中央寄せ・右寄せ）。次の意図的な改行（`\n` `\_l`）まで効く。同じ行の既出の文字も動くので行の先頭でだけ変える。`\_l` の後の `center` は X 座標ぶんインデントした中央になり、移動していない行と合わない → `display.md`「`\f[align]` ── 行揃え」
- `\f[valign,top]` `\f[valign,center]` `\f[valign,bottom]` ── 縦の揃え。`\n` でも `\_l` でも戻らないので明示的に戻す（`\f[align]` は戻る。逆）
- `\_b[ファイル,inline]` `\_b[ファイル,x,y]` ── 画像を出す。`inline`=1文字として行の中に置きカーソルが進む（`\c[char]` で1文字、`\__q` で囲めば選択肢）。`x,y`=座標に貼りカーソルは動かず画像は文字の下。別の系統で、混同すると位置が合わない
- `\_b` の指定 ── 相対パスは `ghost/master` 基準。絶対パスも可（SSP のみ。ドロップされた画像も出せる）。透過・切り出し・拡大縮小・前面: `--option=use_self_alpha` `--clipping=左 上 右 下` `--scaling=横 縦` `--option=foreground` など。全部は id `ukadoc:list/sakura-script/balloon-text/note-1` で引く
- `\_u[0x2665]` `\_u[0x1F383]` ── Unicode の番号（16進）で1文字（記号・絵文字）を書く。辞書の文字コードで書けない文字はこれで出す。U+10000 以上も出る（UKADOC は「UCS-2 コード埋め込み」とあるが SSP は表示する）。フォントに無い文字は □ や空白になり、画面でしか確かめられない
- `\_q` `\![quicksection,true]` `\![quicksection,false]` ── 次の `\_q` か `\e` まで（後者は開始・終了）、1文字ごとの待ちを 0 にして一気に出す。図やメニューの組み上がる過程を見せないときに使う。`\w9` `\_w[…]` では止まる
- `\_q` と里々の自動ウェイト ── 句読点の直後の `\_w[…]` は、`\_q` の中には挿入されない。止め方（`φ`、`＄自動挿入ウェイトタイプ`）は `syntax_ref.md`「ウェイトを止める」
- `\_s` `\_s[0,2,3]` ── 次の `\_s` か `\e` まで、同じメッセージを両方のバルーン（指定すればその ID のスコープ）に同時に表示する。囲んで使う。別々のことを喋らせるものではない
- `\![set,balloonwait,倍率]` ── 文字送りの速さ（遅く・速く）。`0.5` `150%` `10ms`（1文字の待ち）の3形式、0 で即時表示、省略で既定。スクリプトが終わると戻る。`\_q` は 0 にするだけなので、遅く・少し速くはこちら。範囲は UKADOC の同じタグの項
- `\![change,balloon,…]` ── バルーンを切り替える。利用者の選択を上書きする → `display.md`「大きさは実行時に決まる」
- `\![set,balloonalign,方向]` ── 吹き出し（バルーン）を出す方向（位置）。`top` 頭の上、`left` `right` 横、`bottom` 下、`none` 既定（横。画面の端で左右が入れ替わる）。ゴースト終了まで有効 → `ui_patterns.md`「文字の場所を決める」
- `\![set,balloonoffset,x,y]` `\![lock,balloonmove]` `\![unlock,balloonmove]` `\![execute,resetballoonpos]` ── バルーンの位置をずらす（自動では戻らないので画面の土台にしない）、利用者のドラッグで動かすのを止める・解除、位置を戻す → `ui_patterns.md`「文字の場所を決める」「位置を決めただけでは固定されない」

## 選択肢

- `\q[表示,ID]` ── 選択肢（ボタン・メニュー）。押せるのは文字列1つだけ。ID と引数の扱い → `syntax_ref.md`「選択肢」
- `\__q[ID,…]…\__q` ── 範囲（装飾、改行、`\_l` で動かした先、`\_u`、`inline` の画像など何でも）をまとめて1つの選択肢にする。`\q` と違い中も自動で折り返す。例 `\__q[On_Pick,1,赤]\f[underline,true]カード\_u[0x2665]\f[underline,default]\__q`
- `\__q[ID,…]` の受け方 ── ID と引数は `\q` と同じで、ふつうの文字列は `＊その名前`、`On` で始めるとそのイベントに飛び引数は `（Ｒ０）` 以降 → `syntax_ref.md`「選択肢」。里々は ID を書き換えず `（選択ＩＤ）` などは更新されないので値は ID と引数で渡す → `internals.md`「選択肢の ID 書き換え」
- `\*` `\![set,choicetimeout,ミリ秒]` ── 選択肢の時間制限（タイムアウト）。`\*` は無効（選択肢の後ろでも効き、無ければ何も起きない。迷ったら書く）。`choicetimeout` は時間を変え、0 か -1 で無効、省略で既定。どちらもそのスクリプト中。表示が全部終わってから数える。切れると `OnChoiceTimeout`（`（Ｒ０）`=そのスクリプト）
- `OnChoiceSelect` `OnChoiceSelectEx` ── 選択肢を選んだあとの処理 → `internals.md`「選んだあとの処理」
- `\_a[ID]文字\_a` `OnAnchorSelect` `OnAnchorSelectEx` ── アンカー（文中のリンク）と、選んだ（クリックした）ときのイベント。用語の解説なら、`dicAnchor*.txt` に `＊<用語>` を書くと、里々が本文のその語を自動でアンカーにし（`＄自動アンカー`。既定で有効）、押すとその `＊` を実行する。自分でタグを書くなら ID を `On` で始め、そのイベントで受ける → 試し方は `testing.md`「選択肢・アンカーを選ぶ」

## 消す・閉じる・中断

- `\b[-1]` ── バルーンを閉じる（消す）。閉じるボタン等で即座に消したいときは `：\b[-1]` を返す。`\e` はスクリプトの終端で、即座には閉じない（タイムアウトまで残る）
- `\c` ── 現スコープのバルーンの文字を全部消し、カーソルを左上へ戻す。最もよく使う
- `\c[line,数値,開始位置]` ── カーソル手前の出ている行から後ろ向きに指定行数を消し、残りの末尾から書ける。開始位置は省略可、0始まり。行は `\_l` `\n` `\n[half]` `\n[%]` の区切り。中身の無い行は数えない（`\_l` 区切りは数える）
- `\c[char,数値,開始位置]` ── 文字数で消す（開始位置は省略可）。表示位置でなくスクリプト先頭からの出現順で、`\_b[…,inline]` も1文字。里々は自動でウェイトタグを挿入する（→ `syntax.md`）ので書いた文字の数と合わない。`\c` `\c[line]` で足りるならそちら
- `\C` ── バルーンを閉じさせない（描き直しのちらつき・点滅を防ぐ）。先頭に置くと直前の内容に追記。里々は先頭に `\1\s[10]` などを入れ本文の `\C` は無視されるので、`＄スクリプトの一番頭<TAB>\C` か `＠` で受けて先頭に → `display.md`「`\C` ── バルーンを閉じさせない」・`capabilities.md`「実行の途中には手を出せない」
- `\t` ── 割り込ませない（マウス系などのイベントを通知せず、クリックや時報で中断されない）。解除は `\e`（里々は各トーク末尾に付ける）とスクリプトブレーク（選択肢を選ぶ、バルーンのダブルクリック）だけで、再度書いても解除されない
- `\t` の使い方 ── 途中で解くなら `\![raise,イベント名]` で別のイベントに移る。里々ではトークごとに解けるので、選択肢を選んだ後などのトークにもう一度書く（`＞` の飛び先は同じトークの続き） → `display.md`「`\t` ── 割り込ませない」
- `\![enter,nouserbreakmode]` `\![leave,nouserbreakmode]` ── 利用者がバルーンのダブルクリックなどでスクリプトを中断できなくする・元に戻す
- `OnBalloonBreak` ── 利用者がスクリプトを途中で止めた（中断。バルーンのダブルクリックなど）ときに届く。止めた所より後ろは実行されないので、`\![raise]` で次へ進む作りは止まったまま（固まる）になる。画面の片付けか続け方を、遊んでいる間の印があるときだけ返す（普段のトークを止めたときにも届く）。Reference0=スクリプト、1=スコープ番号、2=中断位置

## 絵

- `\i[ID]` `\i[ID,wait]` `\__w[animation,ID]` ── 定義済みアニメーションの再生、再生して終わるまで待つ、再生中のものが終わるまで待つ。待つ書き方は、後ろに書いたものが終わってから（終わったら）実行される
- `currentghost.scope(ID).animation.num` ── どのアニメーションが再生中かを `（get_property,…）` で読む（SSP 2.8.28。読んだ瞬間の状態）
- `\![anim,offset,ID,x,y]` ── アニメーションの位置を実行時にずらす（動かす）。定義した位置からのずれで置き直す（前の値に足されない）。ずれは `\s[…]` を実行するまで保持され、アニメーションの開始や終了では変わらない → `ui_patterns.md`「核心 ── さくらスクリプトの列を、タイムラインとして使う」
- `\![anim,pause,ID]` `\![anim,resume,ID]` `\![anim,clear,ID]` ── アニメーションの一時停止、再開、終了（重ねた絵を消す・止める。絵が残って消えないときはこれ）
- `\![set,alpha,0〜100,--time=ミリ秒]` ── スコープ（キャラクター）全体の透明度（半透明・消す）。0 で透明、100 で不透明（SSP）。ゴースト終了まで有効。`--time` は省略可で、時間をかけて変える（フェード）。`--wait` で終わるまで後ろを待たせる（SSP 2.7.52 以降）
- `--alpha,0〜255` ── 部品ごとの不透明度（透明度・半透明）。0 で透明、255 で不透明。`surfaces.txt` の `element` と `animation*.pattern*` の定義に書く（SSP 2.8.37）。`\![set,alpha]` と値の範囲が違う
- `\![set,scaling,横倍率,縦倍率,--time=ミリ秒]` ── 拡大縮小（大きく・小さく・反転）。単位は %、スコープ単位、-100 で反転（SSP）。ゴースト終了まで有効。`--time` は省略可で、時間をかけて変える
- `\![bind,…]` `\![bind-noevent,…]` ── 着せ替えの着脱。`bind` は着脱のたびに `OnDressupChanged` が届く（反応するトークがあると、数字表示の更新のたびに走る）。`bind-noevent` は引数が同じで、イベントを発生させない（SSP 2.8.23）
- キャラクターの絵に数字を表示（着せ替え） ── 0〜9 の絵をパーツ名 0〜9 にし、桁ごとに1カテゴリ。`\![bind,カテゴリ,数字,1]` で着けると前の数字は自動で外れる。上の桁を出さないなら `\![bind,カテゴリ,,0]`（パーツ名が空=そのカテゴリを外す）。表情を変えても残る（全表情のサーフェスに同じ ID の bind を定義する）
- キャラクターの絵に数字を表示（アニメーション） ── 0〜9 の絵を桁と数字の組ごとに定義し、`\![anim,clear,ID]` で前を消してから `\i[ID]`（`\i` だけでは重なる）。`\s` で表情を変えると消える
- `sakura.tooltips` ── 当たり判定ごとのツールチップ（マウスを乗せたときの表示）を `surfaces.txt` に書く（SSP）
- `\![set,property,currentghost.seriko.tooltip.scope(ID).textlist(当たり判定名).text,文字列]` ── ツールチップの文字を実行時に変える（SSP）。起動し直すと `surfaces.txt` の値に戻るので、起動時にも書き換える
- サーフェス（立ち絵）に文字を出す ── 文字を描き込んだサーフェスを `\s[ID]` で出すか、`overlay` のアニメーションにして `\i[ID]` で重ねる。立ち絵の外なら別のスコープに出す → `ui_patterns.md`「surfaces.txt 側とクリック受け」「重ねて見せる」
- `\![anim,add,text,x,y,…]` ── 仕様の「サーフェス上にテキストを表示する」は CROW 専用で、SSP では動かない。SSP では文字を描き込んだ画像を使う
- `surface*.png` `element` に GIF・APNG・WebP ── アニメ画像（動く絵）を使えば、SERIKO（`surfaces.txt` のアニメーション定義）を書かずに動く（SSP 2.7.38）

## ウィンドウ

- `\![move,--X=…,--Y=…,--time=ミリ秒,--base=…,--base-offset=…,--move-offset=…]` `\![moveasync,…]` ── ウインドウ（スコープ）の移動。`--X` `--Y`=基準から右・下へのピクセル（負も可。省略か `fix` は変えない）。`--time`=かける時間（省略か 0 は瞬時）。`--base`=`screen`（省略時。今いるモニタ）かスコープ番号など。`--base-offset` `--move-offset`=基準側・動かす側の位置（`left.top` の形。省略時 `left.top`）
- `\![move]` `\![moveasync]` の使い方 ── SSP が時間をかけて動かし、辞書が呼ばれるのは最初の1回だけ。`move` は移動が終わるまで後ろを待たせ、`moveasync` は待たせない。既定ではウインドウが画面の下端に吸着していて縦に動かない（落ちてこない）ので、縦に動かすなら、動かすスコープで先に `\![set,alignmenttodesktop,free]` を通す（ゴースト終了まで残るので、終わったら `default` で戻す）。`--async=On_<名前>` で終わったら通知（SSP 2.9.45 以降）。そろえて置く → `ui_patterns.md`「位置を合わせる」、ほかの動かし方との比較 → `capabilities.md`「動きの作り方」
- `currentghost.scope(ID).x` `currentghost.scope(ID).y` ── ウインドウの位置を読む（SSP）。値はサーフェスの基準点（通常は中央下）の画面座標で、プライマリモニタの左上から数える（マルチモニタでも同じ）
- `\![set,sticky-window]` `\![reset,sticky-window]` ── ウインドウを束ねる・解く。利用者のドラッグでも `\![move]` でも一緒に動く。1つだけ動かすなら `\![move]` の新しい書式で `--option=ignore-sticky-window`。束ねる数の勧め → `capabilities.md`「ウィンドウ」
- `\![set,zorder]` `\![reset,zorder]` ── ウインドウの前後（手前・奥）の並べ方を決める・解除する → `ui_patterns.md`「重ねて見せる」「掴んで並べ替える」「終わったら戻す」
- `\![set,alignmenttodesktop,free]` ── デスクトップへの吸着を外し、自由に動かせるようにする。ゴースト終了まで有効 → `ui_patterns.md`「重ねて見せる」
- `\![execute,resetwindowpos]` ── ウインドウ（キャラクター）の位置を戻す → `testing_ref.md`「利用者の側に残るもの」
- `OnOverlap` ── 自分のキャラクターのウインドウの重なり方が変わると届く。`OnOtherOverlap` は、起動中のほかのゴーストも含む → `ui_patterns.md`「ウインドウを掴んで動かしたときのイベントの飛び方」

## 時間と割り込み

- `\_w[ms]` `\w1`〜`\w9` `\__w[ミリ秒]` ── 待つ。`\_w` `\w` は書いた位置で待つ。`\__w` は再生の開始（または `\__w[clear]`。0 から数え直す）から指定の時間になるまで待つ → `display.md`「ウェイトも2種類ある」・`ui_patterns.md`「骨格と経過の計測」
- `\![embedrestart,On_<イベント>]` ── `\![embed]` の結果を新しいスクリプトにして1文字目から実行し直し、実行済みの部分も残りも捨てるので長く動かしても膨らまない（SSP 2.9.43。非対応なら `\![embed]` として動き、`\__w` の基準時刻は引き継がれる） → `ui_patterns.md`「骨格と経過の計測」
- `\![timerraise,ミリ秒,回数,イベント名,引数…]` ── ミリ秒後にイベントを起こす（タイマー、SSP）。回数 0=繰り返し、1以上=1回だけ。取り消しは同じイベント名で時間 0。短い間隔では作りが破綻する → `capabilities.md`「時間」
- `OnMinuteChange` `OnHourTimeSignal` ── 決まった時刻に喋らせる（毎分、毎正時の時報）。`＊` に採用条件を付けて時刻を選ぶ。`OnMinuteChange` は、トークを再生できない間（Reference3=0）は返しても無視される。`OnHourTimeSignal`（SSP）は、再生できるまで待ってから届く。`＊OnSecondChange` に喋らせると、里々のランダムトークとタイマが止まる → `internals.md`「里々が内蔵処理を持つイベント」
- `（sync、関数名、引数…）` ── イベントを作らず、再生の途中で関数を1つ実行する。例 `\w9（sync、set、好感度、10）`。`\![raise,OnDirectSaoriCall,…]` を返して再生がそこに達した時点で動くので、`SecurityLevel` が `local` のときだけ
- 終わったら知らせる（完了の通知） ── 通信は `--async=On_<名前>`、ウインドウの移動は `\![move]` `\![moveasync]` の `--async=On_<名前>`（SSP 2.9.45 以降）、音は `OnSoundStop`、アニメーションは `\i[ID,wait]` の後ろに `\![raise,On_<名前>]`

## マウス

- `collision` `collisionex` ── クリックを受ける当たり判定の領域を絵の上に決める。四角のほか、`collisionex` で円・楕円・多角形、`region`（別に用意した画像の色で示した領域。SSP 2.5.19）にできる
- 当たり判定を動かす ── サーフェスに付けた判定は位置が固定（ボタンや盤面のマスはこれで足りる）。アニメーションに付けた判定は、`\![anim,offset]` で動かすと一緒に動く
- `OnMouseClick` `OnMouseDown` `OnMouseUp` `OnMouseDoubleClick` ── クリック・押した・離した・ダブルクリック。Reference0・1=位置、3=スコープ番号、4=当たり判定、5=ボタン（0 左、1 右、2 中。ダブルクリックは左右だけ）
- `OnMouseDown` `OnMouseUp` ── 押した・離した（長押し）。Reference4=当たり判定。押したままウインドウが動くと、離しても `OnMouseUp` は来ず `OnMouseDragEnd` が来る（`nodrag` の判定なら `OnMouseUp` が来る）
- つまみ・スライダー（絵の一部を掴んで動かす） ── `surfaces.txt` の `collisionoption` に `nodrag*,<判定名>`（SSP 2.9.38。窓が動かない）。`OnMouseDown`（Reference4=判定名）で掴んだ印→`OnMouseMove`（Reference0・1=位置）で `\![anim,offset]`→`OnMouseUp`（位置=離した所）で決めて印を消す
- つまみ・スライダーの注意（`nodrag`） ── `OnMouseMove` は押さなくても届き判定外は Reference4 が空なので印で見分ける。`OnMouseDragStart` `OnMouseDragEnd` は来ない。一部が届かず飛び飛びになる（割合は `capabilities.md`「ドラッグ」）。立ち絵に戻されないよう専用サーフェスに置く → `ui_architecture.md`「シェルに出す」のコストの2
- つまみ・スライダーと里々（`nodrag`） ── `＊OnMouseMove` を定義すると内蔵のなでられが止まるので印が無いときは `internals.md`「なでられ ── OnMouseMove」の再現を書く。`＊OnMouseUp` は印があるときだけ返す（返すと `OnMouseClick` が届かず他のボタンが反応しない）
- `OnMouseDragStart` `OnMouseDragEnd` ── ウインドウを掴んで動かすドラッグの始まりと終わりが、ウインドウごとに届く（SSP。Reference4=当たり判定）
- `OnMouseClick` ── ボタンの当たり判定をクリックで受ける → `ui_architecture.md`「2つの類型」

## キーとゲームパッド

- `\![gamepad,keyassign,キー名,割り当て先]` ── キーボードのキーを仮想ゲームパッドのボタンや軸にする（SSP 2.9.45 以降）。押した瞬間と離した瞬間が `OnGamepadButtonDown` `OnGamepadButtonUp` で1回ずつ届き、同時押しも分かる。例: `\![gamepad,keyassign,space,A]` `\![gamepad,keyassign,w,LeftStickY+]`（軸は `OnGamepadAxisMove`）
- `\![gamepad,keyassign]` の制限 ── 割り当てたキーは `OnKeyPress` に届かなくなり、選択肢の Enter なども効かなくなる。日本語入力がオンの間、文字キーは届かない。ゴーストの窓が前面のときだけ届く。`alt` `f10` `f11` は不可。保存されず、終了・リロードで消える
- `\![gamepad,keyunassign,キー名]` `\![gamepad,keyclear]` ── 割り当てを1つ外す・全部外す。遊ぶ間だけ割り当て、終わったら外すと、ふだんのキー操作を妨げない
- `OnKeyPress` ── キー入力。Reference0=文字、1=仮想キーコード、2=押しっぱなしの回数（1から）、3=受けたウィンドウの ID、4=修飾キー（`ctrl,alt` の形。ショートカットに先に取られ届かないことがある）。長押し中は繰り返し届くが間隔は OS 設定で秒に直せない。離したことは届かない（要るなら `\![gamepad,keyassign]`）
- `OnGamepadButtonDown` `OnGamepadButtonUp` ── ゲームパッドのボタンを押した・離した瞬間（ボタンごとに別イベント。SSP 2.7.54、XInput 対応機のみ最大4台）。Reference0=パッド番号（実機 0〜3、キー割り当て 4）、1=ボタン名、2=`xinput`/`keyboard`（SSP 2.9.45 以降）
- `OnGamepadAxisMove` ── ゲームパッドのスティックとトリガー。Reference1=軸名、3=-1.0〜1.0（キー割り当てでは -1・0・1）。高頻度で届きうるので、1回ごとの処理を軽くする → `capabilities.md`「規模で破綻する」

## 入力ボックス

- `\![open,inputbox,ID,表示時間,初期値,…]` ── 1行の文字を入力させる。表示時間はミリ秒で、0 は無制限。初期値の半角カンマは引数の区切りになるので、全角にしてから渡す。決定で `OnUserInput`（Reference0=ID、1=入力）、ID が `On` で始まればその名前のイベント（Reference0=入力）。閉じた・時間切れは ID にかかわらず `OnUserInputCancel`（Reference0=ID）
- `\![open,sliderinput,…]` `\![open,dateinput,…]` `\![open,timeinput,…]` `\![open,passwordinput,…]` `\![open,textareabox,…]` ── 入力ボックスの種類: スライダー、日付、時刻、パスワード、複数行の入力。ほかにもあり、全部は UKADOC の「オープンコマンド」
- `\![open,inputbox]` などの入力ボックスで受けた文字列 ── 外から来た文字列である → `syntax_ref.md`「外部から来た文字列は、関数に渡した時点で展開される」
- `\![open,dialog,…]` `OnSystemDialog` ── ファイルやフォルダ、色を選ばせる（選択）。結果は `OnSystemDialog`（Reference の並びは UKADOC のページを引く）

## 音

- `\![sound,play,ファイル名]` `\_v[ファイル名]` ── 音（効果音・曲）を鳴らす。ループは `\![sound,loop,ファイル名]`
- `\![sound,stop,ファイル名]` `\![sound,pause,ファイル名]` `\![sound,resume,ファイル名]` ── 音を止める・一時停止・再開
- `\_V` `\![sound,wait]` ── `\_v` や `\![sound,play]` の音が鳴り終わるまで待つ（`\![sound,loop]` は対象外）
- `OnSoundStop` ── 鳴り終わり（再生の完了）の通知。Reference0=ファイル名、Reference1=理由（`end` 最後まで鳴った、`close` 再生ウィンドウが閉じられた）
- `currentghost.sound(ファイル名).position` `.duration` ── 再生位置と長さ（ミリ秒）を `（get_property,…）` で読み、`\![sound,option,ファイル名,--seektime=ミリ秒]` で移動する（どちらも SSP 2.8.72 以降）。読めない形式は `-1`。ファイル名は `\![sound,play]` に渡したものと同じ文字列（`\_v` の音が対象かは仕様に無い）
- `\![sound,play,ファイル名,--spectrum=間隔]` ── 再生中、間隔ごとに `OnSoundSpectrum`（音量と帯域。SSP 2.9.18 以降）。`--spectrum-bands=0` は位置と全体音量だけで曲に合わせる用（2.9.19）、`--spectrum-skipbusy=true` は実行中の通知を間引く（2.9.33）。返すスクリプトは先頭が `\C` でないと実行中のを中断。Reference は UKADOC
- 曲（音）に合わせる ── SSP 2.8.72 以降はイベントのたびに `currentghost.sound(ファイル名).position` を読み次の時間を決め直す（読めるのは辞書が呼ばれたときだけで、間隔を詰めると破綻） → `capabilities.md`「時間」。それより前は開始と同時に時間を決め打ちし、開始時のズレは残る → `capabilities.md`「音声」

## 通信

- `\![execute,http-get,URL,--async=On_<名前>,--nofile]` ── Web から取る（取得）。完了したら（終わったら）`＊On_<名前>` に通知（Reference3=本文、4=結果コード）、失敗は `＊On_<名前>Failure`（4=理由）。ID が `On` で始まらないか `--async` が無ければ `OnExecuteHTTPComplete` `OnExecuteHTTPFailure`（1=ID）。`--async` が無いと終わるまでスクリプトが止まる
- `\![execute,http-post,URL,--async=On_<名前>]` ── Web へ送る（送信）。結果の受け方は `http-get` と同じ。結果コードは `200` `404` `timeout` など、失敗の理由は存在しないホストで `error`
- `\![execute,rss-get,URL,--async=On_<名前>]` ── RSS を読む。成功は `＊On_<名前>`、失敗は `＊On_<名前>Failure`（4=理由）。`On` で始めない ID は `OnExecuteRSSComplete` `OnExecuteRSSFailure`（1=ID）。項目は Reference0 から1件ずつで「タイトル、URL、更新日時、作者、本文」をバイト値1区切り
- `\![execute,http-get]` `http-post` の指定 ── 送る内容 `--param`、任意ヘッダ `--header`（SSP 2.6.40 以降）、`--content-type`（post のみ）。引数に半角カンマを入れる書き方は UKADOC → `syntax_ref.md`「壊れるのは第2段階」。http・rss・websocket のオプション一覧は UKADOC の「http/rss/ical/websocket オプション」
- `\![execute,http-get]` の本文（`--nofile`） ── 付けると Reference3 に入る（SSP 2.5.77 以降。改行はバイト値1、128KB まで）。無いと `ghost\master\var` に保存されパスだけが入り、里々は読めない
- `\![execute,http-get]` の `--streaming` ── 本文を届いた分から受ける（SSP 2.8.14 以降）。`<ID>Streaming`（`On` で始めないと `OnExecuteHTTPStreaming`）の Reference4。`--streaming=sse` で Server-Sent Events
- `\![execute,websocket,URL,--async=On_<名前>]` `\![send,websocket,URL,データ…]` ── WebSocket でつなぐ・送る。受信のたびに `＊On_<名前>` の Reference3（SSP 2.8.05 以降）。接続・切断・失敗は名前の後ろに `Open` `Close` `Failure` が付く。`On` で始めないと `OnExecuteWebSocketReceive` など
- RSS の項目を位置で取り出す（`OnExecuteRSSComplete`） ── 作者や本文は空のことがあり、`split_string` は既定で空の要素を捨てるので、空を残す指定にする → `syntax_ref.md`「よく使う関数」の「分割」
- 通信で受け取った文字列（http・RSS・WebSocket）を関数に渡す ── 外部の文字列。区切りがバイト値1なので「引数の区切りを 0x01 にする」守り方は使えず、`vncall` で変数名を渡すか `＄引数区切り追加` → `syntax_ref.md`「外部から来た文字列は、関数に渡した時点で展開される」・`internals.md`「区切り文字に何を使うか」
- 通信で受け取った JSON（http） ── 里々に JSON を読む関数は無く、文字列の関数か `regex_` 系で取り出す。配列は `split_string` で `"<キー>":[` の後ろを切り、`]` の前を `,` で分ける（本文は `,` を含むので変数に入れ `vncall`）。`split` は1文字ずつで不可 → `syntax_ref.md`「vncall ── 引数を名前で渡す」「よく使う関数」

## ファイル

- `OnFileDrop2` ── ドロップされたファイルのパスを受け取る。Reference0=パス（複数ならバイト値1区切り）。画像なら `\_b[パス,…]` で吹き出しに出せる（SSP のみ。絶対パスも渡せる）
- `\![execute,filewatch,パス,…]` `OnExecuteFileWatchChange` ── ファイルやフォルダの変化（更新）を SSP に監視させる（SSP 2.8.91）。変化があると `OnExecuteFileWatchChange` が届く

## SSP からの通知

- `OnMusicPlayEx` `OnVideoPlayEx` ── 利用者が再生中の曲・動画。Reference0=タイトル、Reference1=アーティスト名（曲は SSP 2.7.55、動画は 2.7.59）。ブラウザの動画と音楽はどちらも `OnVideoPlayEx`。`OnMusicPlayEx` に応答しないと `OnMusicPlay` が届く（Reference0・1 は同じ）
- `OnBatteryLow` `OnCPULoadHigh` `OnSessionLock` `OnDarkTheme` `OnNetworkStatusChange` `OnVoiceRecognitionWord` ── OS の状態（電池、CPU、画面ロック、ダークテーマ、ネットワーク）と音声認識の通知の例で、一覧ではない。ほかは UKADOC の SHIORI イベントの一覧（URL は `spec_links.md`）の分類名（「OS状態イベント」など）から引く
- `OnSecondChange` `OnMouseMove` `OnMouseDoubleClick` `OnMouseWheel` `OnCommunicate` `OnSurfaceRestore` ── 里々が内蔵処理を持つイベント → `internals.md`「里々が内蔵処理を持つイベント」
- `OnBoot` `OnClose` `OnFirstBoot` `OnGhostChanged` `OnGhostChanging` `OnVanishSelecting` `OnVanishCancel` `OnVanishSelected` `OnVanishButtonHold` ── 里々が日本語のトーク名へ読み替える → `internals.md`「イベント名は日本語のトーク名へ読み替えられる」
- `OnTranslate` ── 返したスクリプトの加工 → `internals.md`「OnTranslate の処理」

## プロパティ

- `（get_property,…）` ── イベントでなく聞けば分かる値（カーソル位置、モニタ、電源、CPU、ダークテーマの設定など）をプロパティシステムから読む（取得）。SSP が動いているときだけ返る。読めるものの一覧は UKADOC のプロパティシステム
- `currentghost.balloon.scope(ID).lines` `.lines.initial` `.char_width` ── バルーンに収まる行数と半角文字の幅。`ID` はスコープ番号（`\0` は 0）。`.initial` は文字描画開始点を考慮
- `currentghost.balloon.scope(ID).validwidth` `.validheight` `.vertical` ── 文字描画に使える幅・高さ（1行の長さ。`.initial` 付きは開始点考慮）。1行に何文字入るかは先に `vertical`（縦書きなら 1）を見て、横書きは `validwidth`、縦書きは `validheight`
- `currentghost.balloon.scope(ID).basepos.x` `.basepos.y` `.scaling` `.background.color` `.num` ── 文字描画開始点（`\_l` のピクセル原点）、実効拡大率（`100,100` の形、小数も）、背景色 `R,G,B`、バルーン ID
