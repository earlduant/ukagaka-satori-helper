# SSP のタグ・イベント・プロパティの辞書

1行が1項目。開かずに、要る名前や日本語の言葉を `grep -hF -e` で検索する（書き方は `SKILL.md`「仕様を引く」）。
ここに無い名前は `SKILL.md`「仕様を引く」で引く（ここに無いことは、SSP に無いことを意味しない）。

## タグに共通の決まり

- `\0` `\1` `\p[N]` ── 話すキャラクター（スコープ）を切り替える。3人目以降は `\p[2]` から
- `\s[N]` `\s[-1]` ── サーフェス（立ち絵の表情）を指定する。`\s[-1]` は今のスコープのキャラクターの絵を消す（非表示・隠す）。別のキャラクターのスコープに背景や部品の絵を出したら、要らなくなった所で必ず `\s[-1]` で消す
- `\![raise,イベント名,…]` ── 別のイベントを発生させる（今のスクリプトは終わる）
- `\![embed,イベント名,…]` ── 別のスクリプトを埋め込む。列の途中に置くと、そこに到達した時点で辞書が呼ばれる。再生の途中で変数を変えるなら、呼んだイベントで `（set,…）` する → `ui_patterns.md`「時間で動かす」
- 大文字と小文字で別のタグ ── さくらスクリプトは区別する。`\c`（バルーン消去）と`\C`（先頭に置くと直前のバルーンに追記し `\0` へ戻る）、`\_v`（音の再生）と`\_V`（再生終了待ち）は別物。ほかにもあるので、大文字と小文字は仕様書の表記どおりに書く
- 効果の寿命（いつまで続くか・元に戻す） ── 既定はそのスクリプト1回（`\e` まで）。説明に「ゴースト終了まで有効」と明記された例外は続く: `\![set,sticky-window]` `\![set,zorder]` `\![set,alignmenttodesktop]` `\![set,alpha]` `\![set,scaling]` 等 → `ui_patterns.md`「終わったら戻す」

## 吹き出しの文字と画像

- `\_l[x,y]` ── 次の文字を置く位置を動かす。数値だけ=ピクセル（描画範囲の左上から）、`em`=文字の高さ、`lh`=行の高さ（`em`＋行間）、`%`=100%が `1em`、頭に `@`=今の位置から、`centerx` `centery`=バルーン画像の中央、省略=動かさない。X と Y で別の形も、小数も可。文字を並べるなら `em` `lh`、図形ならピクセル。使うと行揃えは左に戻る
- `\n` `\n[x]` ── 改行。`half`=半行、`150`=1.5行（%）、負の値=上へ戻る、`0`=縦に動かず改行扱い（同じ行で左寄せと右寄せを使い分けられる） → `display.md`「`\f[align]` ── 行揃え」
- `\_n` ── 自動改行（折り返し）を止める。次の `\_n` まで有効なので、囲んで使う。バルーンの幅からはみ出した分は表示されない。表・罫線の枠・ゲージが狭いバルーンで折り返して崩れるのを防ぐ
- `\![set,autoscroll,disable]` `\![set,autoscroll,enable]` ── バルーンの自動スクロールを止める・戻す。縦に収まらない長い表示で、先頭を見せたままにする（収まらないバルーンでは、止めないと先頭が上へ流れる）。止めても利用者は手でスクロールできる
- `\f[…]` ── 文字の見た目（フォント・色）。装飾と `color` `height` `align` `valign` `default` のほか `name` `shadowcolor` `shadowstyle` `anchor.font.color` などがある。書式は `SKILL.md`「仕様を引く」で引く。全部の名前は `https://ukatech.shillest.net/ukadoc-spec/list/sakura-script/font/index.md`
- `\f[name,<フォント名>]` `\f[name,<フォント名>,<ファイル名>]` ── フォント（書体）を変える。インストール済みのフォント名のほか、ゴーストの `ghost/master` 以下や今のバルーンのフォルダに置いたフォントファイルも指定できる。カンマで候補を並べると、書いた順に使えるものが選ばれる（SSP）。`default` か、候補がどれも無いときは、バルーンの標準のフォントに戻る。`disable` は無効表示のフォント
- `\f[color,#FF0000]` `\f[color,disable]` ── 文字色を変える（背景色は利用者が選ぶので色を固定しない → `display.md`「色を固定しない」）。`disable` は色だけの無効表示で、灰色のへこんだ見た目になる（選べない項目用）
- `\f[default]` `\f[disable]` ── 文字の見た目を全部、既定へ戻す・無効表示にする（選べない項目用）。`\f` の効果は `\f[…,default]` か `\e` まで続き、別のスクリプトには持ち越さない
- `\f[装飾,true]` ── 文字の装飾。`bold` 太字、`italic` 斜体、`underline` 下線、`strike` 取り消し線、`outline` 白抜き、`sub` 下付き、`sup` 上付き。値は `true` `false` `default`（既定に戻す）`disable`（無効表示の見た目）
- `\f[height,20]` `\f[height,+3]` `\f[height,200%]` ── 文字サイズ（大きく・小さく）
- `\f[align,left]` `\f[align,center]` `\f[align,right]` ── 行揃え（中央寄せ・右寄せ）。次の意図的な改行（`\n` `\_l`）まで効く。同じ行の既出の文字も動くので行の先頭でだけ変える。`\_l` の後の `center` は X 座標ぶんインデントした中央になり、移動していない行と合わない → `display.md`「`\f[align]` ── 行揃え」
- `\f[valign,top]` `\f[valign,center]` `\f[valign,bottom]` ── 縦の揃え。`\n` でも `\_l` でも戻らないので明示的に戻す（`\f[align]` は戻る。逆）
- `\_b[ファイル,inline]` `\_b[ファイル,x,y]` ── 画像を出す。`inline`=1文字として行の中に置きカーソルが進む（`\c[char]` で1文字、`\__q` で囲めば選択肢）。`x,y`=座標に貼りカーソルは動かず画像は文字の下。別の系統で、混同すると位置が合わない
- `\_b` の指定 ── 相対パスは `ghost/master` 基準。絶対パスも可（SSP のみ。ドロップされた画像も出せる）。透過・切り出し・拡大縮小・前面: `--option=use_self_alpha` `--clipping=左 上 右 下` `--scaling=横 縦` `--option=foreground` など。全部は id `ukadoc:list/sakura-script/balloon-text/note-1` で引く
- `\_u[0x2665]` `\_u[0x1F383]` ── Unicode の番号（16進）で1文字（記号・絵文字）を書く。辞書の文字コードで書けない文字はこれで出す。U+10000 以上も出る（UKADOC は「UCS-2 コード埋め込み」とあるが SSP は表示する）。フォントに無い文字は □ や空白になり、画面でしか確かめられない。絵文字は自分からは使わず、頼まれたら、表示されるかはバルーンのフォントで決まると伝えて使う
- `\_q` `\![quicksection,true]` `\![quicksection,false]` ── 次の `\_q` か `\e` まで（後者は開始・終了）、1文字ごとの待ちを 0 にして一気に出す。図やメニューの組み上がる過程を見せないときに使う。`\w9` `\_w[…]` では止まる
- `\_q` と里々の自動ウェイト ── 句読点の直後の `\_w[…]` は、`\_q` の中には挿入されない。止め方（`φ`、`＄自動挿入ウェイトタイプ`）は `syntax_ref.md`「ウェイトを止める」
- `\_s` `\_s[0,2,3]` ── 次の `\_s` か `\e` まで、同じメッセージを両方のバルーン（指定すればその ID のスコープ）に同時に表示する。囲んで使う。別々のことを喋らせるものではない
- `\![set,balloonwait,倍率]` ── 文字送りの速さ（遅く・速く）。`0.5` `150%` `10ms`（1文字の待ち）の3形式、0 で即時表示、省略で既定。スクリプトが終わると戻る。`\_q` は 0 にするだけなので、遅く・少し速くはこちら。範囲は UKADOC の同じタグの項
- `\![change,balloon,…]` ── バルーンを切り替える。利用者の選択を上書きする → `display.md`「大きさは実行時に決まる」
- `\b[ID]` `\b[ID1,--fallback=ID2]` ── 今のスコープの吹き出し（バルーン）を別の ID のものに替える（大きい吹き出しなど。一覧や表を出す前に使う）。使える ID は0か偶数。どの ID があり、どれが大きいかはバルーンしだい。その ID が無ければ変わらない。`--fallback` は前の ID が無いときに試す候補（SSP 2.6.34）。閉じるのは `\b[-1]`
- `\![set,balloonalign,方向]` ── 吹き出し（バルーン）を出す方向（位置）。`top` 頭の上、`left` `right` 横、`bottom` 下、`none` 既定（横。画面の端で左右が入れ替わる）。ゴースト終了まで有効 → `ui_patterns.md`「文字の場所を決める」
- `\![set,balloonoffset,x,y]` `\![lock,balloonmove]` `\![unlock,balloonmove]` `\![execute,resetballoonpos]` ── バルーンの位置をずらす（自動では戻らないので画面の土台にしない）、利用者のドラッグで動かすのを止める・解除、位置を戻す → `ui_patterns.md`「文字の場所を決める」「位置を決めただけでは固定されない」
- `\![set,balloonmarker,文字列]` `\![set,balloonnum,名前,現在,最大]` ── 吹き出しの隅の小さな欄に文字（残り回数など）を、セリフと別に出しっぱなしにする。次のトークでも残り、ゴースト終了か本来の表示（marker は SSTP 受信、num はネットワーク更新などのファイル受信）まで有効。引数を空にすると消える
- balloonmarker・balloonnum の見え方 ── 位置・字の大きさ・色はバルーンしだいでタグでは変えられず、ほとんど読めないバルーンもある。無くても遊びに困らない補助の表示に使う

## 選択肢

- `\q[表示,ID]` ── 選択肢（ボタン・メニュー）。押せるのは文字列1つだけ。ID と引数の扱い → `syntax_ref.md`「選択肢」
- `\__q[ID,…]…\__q` ── 範囲（装飾、改行、`\_l` で動かした先、`\_u`、`inline` の画像など何でも）をまとめて1つの選択肢にする。`\q` と違い中も自動で折り返す。例 `\__q[On_Pick,1,赤]\f[underline,true]カード\_u[0x2665]\f[underline,default]\__q`
- `\f[cursorstyle,形状]` `\f[cursormethod,copypen]\f[cursorbrushcolor,色]` `\f[cursorpencolor,色]` `\f[cursorfontcolor,色]` ── 選択肢に乗せたとき（選択中）の見た目: 形、塗り（`copypen` を付けないと、バルーンの描画方法しだいで別の色になる）、枠・下線、文字の色。「cursor」はマウスカーソルではなく選択中の印のこと。形は `square` 矩形、`underline` 下線、`square+underline`、`none`、`default`。そのスクリプト中だけ有効。非選択の選択肢は `cursornotselect…`、アンカーは `anchor…`。ほかは UKADOC
- `\__q[ID,…]` の受け方 ── ID と引数は `\q` と同じで、ふつうの文字列は `＊その名前`、`On` で始めるとそのイベントに飛び引数は `（Ｒ０）` 以降 → `syntax_ref.md`「選択肢」。里々は ID を書き換えず `（選択ＩＤ）` などは更新されないので値は ID と引数で渡す → `internals.md`「選択肢の ID 書き換え」
- `\*` `\![set,choicetimeout,ミリ秒]` ── 選択肢の時間制限（タイムアウト）。`\*` は無効（選択肢の後ろでも効き、無ければ何も起きない。迷ったら書く）。`choicetimeout` は時間を変え、0 か -1 で無効、省略で既定。どちらもそのスクリプト中。表示が全部終わってから数える。切れると `OnChoiceTimeout`（`（Ｒ０）`=そのスクリプト）
- `OnChoiceSelect` `OnChoiceSelectEx` ── 選択肢を選んだあとの処理 → `internals.md`「選んだあとの処理」
- `\_a[ID]文字\_a` `OnAnchorSelect` `OnAnchorSelectEx` ── アンカー（文中のリンク）と、選んだ（クリックした）ときのイベント。用語の解説なら、`dicAnchor*.txt` に `＊<用語>` を書くと、里々が本文のその語を自動でアンカーにし（`＄自動アンカー`。既定で有効）、押すとその `＊` を実行する。自分でタグを書くなら ID を `On` で始め、そのイベントで受ける → 試し方は `testing.md`「選択肢・アンカーを選ぶ」

## 消す・閉じる・中断

- `\b[-1]` ── バルーンを閉じる（消す）。閉じるボタン等で即座に消したいときは `：\b[-1]` を返す。`\e` はスクリプトの終端で、即座には閉じない（タイムアウトまで残る）
- `\![set,balloontimeout,ミリ秒]` ── 喋り終わってから吹き出しが閉じるまでの時間。長文が読んでいる途中で消えないようにするなら延ばすか、0 か -1 で閉じなくする。省略で既定。そのスクリプト中だけ有効
- `\c` ── 現スコープのバルーンの文字を全部消し、カーソルを左上へ戻す。最もよく使う
- `\x` ── クリック待ち。クリックされると吹き出しの内容を消して続きを出す。スコープは `\0` に戻り、`\f` の装飾も解けるので、相方の話の途中なら `\x` の後に `\1` と装飾を書き直す。長い内容の区切り（ページ送り）に使う
- `\x[noclear]` ── 内容を消さないクリック待ち。クリック後も、吹き出しの内容・スコープ・`\f` の装飾が残る
- `\c[line,数値,開始位置]` ── カーソル手前の出ている行から後ろ向きに指定行数を消し、残りの末尾から書ける。開始位置は省略可、0始まり。行は `\_l` `\n` `\n[half]` `\n[%]` の区切り。中身の無い行は数えない（`\_l` 区切りは数える）
- `\c[char,数値,開始位置]` ── 文字数で消す（開始位置は省略可）。表示位置でなくスクリプト先頭からの出現順で、`\_b[…,inline]` も1文字。里々は自動でウェイトタグを挿入する（→ `syntax.md`）ので書いた文字の数と合わない。`\c` `\c[line]` で足りるならそちら
- `\C` ── バルーンを閉じさせない（描き直しのちらつき・点滅を防ぐ）。先頭に置くと直前の内容に追記。里々は先頭に `\1\s[10]` などを入れ本文の `\C` は無視されるので、`＄スクリプトの一番頭<TAB>\C` か `＠` で受けて先頭に → `display.md`「`\C` ── バルーンを閉じさせない」・`capabilities.md`「実行の途中には手を出せない」
- `\t` ── 割り込ませない（マウス系などのイベントを通知せず、クリックや時報で中断されない）。解除は `\e`（里々は各トーク末尾に付ける）とスクリプトブレーク（選択肢を選ぶ、バルーンのダブルクリック）だけで、再度書いても解除されない
- `\t` の使い方 ── 途中で解くなら `\![raise,イベント名]` で別のイベントに移る。里々ではトークごとに解けるので、選択肢を選んだ後などのトークにもう一度書く（`＞` の飛び先は同じトークの続き） → `display.md`「`\t` ── 割り込ませない」
- `\![enter,nouserbreakmode]` `\![leave,nouserbreakmode]` ── 利用者がバルーンのダブルクリックなどでスクリプトを中断できなくする・元に戻す
- `OnBalloonBreak` ── 利用者がスクリプトを途中で止めた（中断。バルーンのダブルクリックなど）ときに届く。止めた所より後ろは実行されないので、`\![raise]` で次へ進む作りは止まったまま（固まる）になる。画面の片付けか続け方を、遊んでいる間の印があるときだけ返す（普段のトークを止めたときにも届く）。Reference0=スクリプト、1=スコープ番号、2=中断位置
- `\-` ── ゴーストを終了する（閉じる）。メニューの「終了」の項目などで使う。`＊OnClose` や交代などのトークには書かない（里々が末尾に、`＊OnClose` なら `\-`、ほかは `\e` を自動で付ける）
- `OnBalloonTimeout` `OnBalloonClose` ── 吹き出しが閉じたときの片付け。時間切れで届くのは `OnBalloonTimeout` だけ（Reference0=表示していたスクリプト、1=残り時間）。選択肢の時間切れは `OnChoiceTimeout`。`OnBalloonClose`（Reference0=表示していたスクリプト）は閉じたときだが、時間切れと `\b[-1]` では届かない（実測 SSP 2.9.52）。利用者の中断は `OnBalloonBreak` なので、片付けはそちらにも要る

## 絵

- `\i[ID]` `\i[ID,wait]` `\__w[animation,ID]` ── 定義済みアニメーションの再生、再生して終わるまで待つ、再生中のものが終わるまで待つ。待つ書き方は、後ろに書いたものが終わってから（終わったら）実行される
- `currentghost.scope(ID).animation.num` ── どのアニメーションが再生中かを `（get_property,…）` で読む（SSP 2.8.28。読んだ瞬間の状態）
- `\![anim,offset,ID,x,y]` ── アニメーションの位置を実行時にずらす（動かす）。定義した位置からのずれで置き直す（前の値に足されない）。ずれは `\s[…]` を実行するまで保持され、アニメーションの開始や終了では変わらない → `ui_patterns.md`「核心 ── さくらスクリプトの列を、タイムラインとして使う」
- `\![anim,pause,ID]` `\![anim,resume,ID]` `\![anim,clear,ID]` ── アニメーションの一時停止、再開、終了（重ねた絵を消す・止める。絵が残って消えないときはこれ）
- `\![set,alpha,0〜100,--time=ミリ秒]` ── スコープ（キャラクター）全体の透明度（半透明・消す）。0 で透明、100 で不透明（SSP）。ゴースト終了まで有効。`--time` は省略可で、時間をかけて変える（フェード）。`--wait` で終わるまで後ろを待たせる（SSP 2.7.52 以降）
- `--alpha,0〜255` ── 部品ごとの不透明度（透明度・半透明）。0 で透明、255 で不透明。`surfaces.txt` の `element` と `animation*.pattern*` の行の末尾に `,--alpha,128` の形で足す（SSP 2.8.37）。`\![set,alpha]` と値の範囲が違う
- `\![set,scaling,横倍率,縦倍率,--time=ミリ秒]` ── 拡大縮小（大きく・小さく・反転）。単位は %、スコープ単位、-100 で反転（SSP）。ゴースト終了まで有効。`--time` は省略可で、時間をかけて変える
- `\![bind,<カテゴリ名>,<パーツ名>,1]` `\![bind-noevent,…]` ── 着せ替えの着脱。1=着ける、0=外す、省略=今と逆にする。パーツ名を空にするとカテゴリの全部。相方は `\1` の後に書く。`bind` は着脱のたびに `OnDressupChanged` が届く。`bind-noevent` は引数が同じで、イベントを発生させない（SSP 2.8.23）
- `OnDressupChanged` `OnNotifyDressupInfo` ── 着せ替えが変わった通知。利用者がメニューから着替えても届く。`OnDressupChanged` は Reference0=キャラクター番号、1=パーツ名、2=着けた 1／外した 0、3=カテゴリ、4=`script`（タグから）`user`（メニューから）。複数が一度に変わると1件ずつ届き、返したセリフが再生されるのは最後の1件だけ。今の格好は `OnNotifyDressupInfo`（起動時と利用者の操作で届く。各 Reference が「キャラクター番号、カテゴリ、パーツ、オプション、1/0、サムネイル」のバイト値1区切り）。辞書から着せ替えるなら `\![bind-noevent,…]` で届かなくする（着せ替えで画面を作ると、描き替えのたびに届いて作りが複雑になる）
- `\![lock,repaint]` `\![unlock,repaint]` ── 立ち絵の描き替えを止め、解除でまとめて見せる。着替えや表情替えの途中の中途半端な格好が一瞬見えるのを防ぐ。スクリプト終端で自動解除（`\![lock,repaint,manual]` は `unlock` まで止まったまま）
- `\![lock,balloonrepaint]` `\![unlock,balloonrepaint]` ── 吹き出しの描き替えを止め、解除でまとめて見せる。文字を書き換える途中が見えるのを防ぐ。スクリプト終端で自動解除（`\![lock,balloonrepaint,manual]` は `unlock` まで止まったまま）
- `\![change,shell,シェル名]` `\![change,ghost,ゴースト名]` ── シェル（立ち絵一式。パジャマなど）を替える・別のゴーストに交代する。該当が無ければ何も起きない。`--option=raise-event` を付けないと `OnShellChanging` `OnGhostChanging` が届かない（切り替え前のセリフが出ない）
- キャラクターの絵に数字を表示（着せ替え） ── 0〜9 の絵をパーツ名 0〜9 にし、桁ごとに1カテゴリ。`\![bind,カテゴリ,数字,1]` で着けると前の数字は自動で外れる。上の桁を出さないなら `\![bind,カテゴリ,,0]`（パーツ名が空=そのカテゴリを外す）。表情を変えても残る（全表情のサーフェスに同じ ID の bind を定義する。定義の書き方は、辞書を `着せ替えの定義`・`interval,bind` で検索）
- キャラクターの絵に数字を表示（アニメーション） ── 0〜9 の絵を桁と数字の組ごとに定義し、`\![anim,clear,ID]` で前を消してから `\i[ID]`（`\i` だけでは重なる）。`\s` で表情を変えると消える
- `sakura.tooltips` ── 当たり判定ごとのツールチップ（マウスを乗せたときの表示）。`surfaces.txt` に `sakura.tooltips` の `{` `}` を置き、中に `<判定名>,<表示する文>` を1行ずつ書く（SSP）。相方は `kero.tooltips`
- `\![set,property,currentghost.seriko.tooltip.scope(ID).textlist(当たり判定名).text,文字列]` ── ツールチップの文字を実行時に変える（SSP）。起動し直すと `surfaces.txt` の値に戻るので、起動時にも書き換える
- サーフェス（立ち絵）に文字を出す ── 文字を描き込んだサーフェスを `\s[ID]` で出すか、`overlay` のアニメーションにして `\i[ID]` で重ねる。立ち絵の外なら別のスコープに出す → `ui_patterns.md`「surfaces.txt 側とクリック受け」「重ねて見せる」
- `\![anim,add,text,x,y,…]` ── 仕様の「サーフェス上にテキストを表示する」は CROW 専用で、SSP では動かない。SSP では文字を描き込んだ画像を使う
- `surface*.png` `element` に GIF・APNG・WebP ── アニメ画像（動く絵）を使えば、SERIKO（`surfaces.txt` のアニメーション定義）を書かずに動く（SSP 2.7.38）
- `\![execute,dumpsurface,ディレクトリ,スコープID,サーフェス番号,prefix,イベントID]` ── 今の着せ替え状態で合成した立ち絵を画像ファイルに書き出す（記念写真・撮影・保存）。出力先は SSP の管理下だけで（ゴーストのフォルダ以下が無難）、外だと何も出ない。ファイル名は prefix（省略時 `surface`）＋サーフェス番号。イベントIDを指定すると、止まらずに続きへ進み、書き終わりにそのイベントが届く。指定しないと書き終わるまでスクリプトが止まる

## 絵の定義（surfaces.txt・descript.txt）

- `animationN.pattern0,描画メソッド,サーフェス番号,ウェイト,X,Y` ── `surfaces.txt` のアニメーションの1コマ（絵を重ねる・動かす）。`surface<番号>` の `{` `}` の中に書く。N はアニメーション ID、pattern の番号は0からの通し。ウェイトはそのコマを出すまでのミリ秒、X,Y はずらす位置。次のコマが出ると前のコマは消え、最後のコマは残る。残さないなら、最後をサーフェス番号 `-1` のコマにする（消える）。書式には `version,1` が要る（→ 辞書を `version,1` で検索）
- `surfaces.txt` の書式の版（`version,1`）と重なり順（`animation-sort`） ── `animationN.…` の形で書くには、`descript` の `{` `}` の中に `version,1` を書く（ファイルごと。`{` `}` と中身は行を分ける）。今あるファイルに `version,1` が無く `0interval,…` の形なら旧書式なので、混ぜずにそちらへ合わせ、`Npattern0,サーフェス番号,ウェイト（10ミリ秒単位）,描画メソッド,X,Y` で書く。アニメーション同士の重なり順は、既定では N の大きいほうが手前で、`descript` に `animation-sort,ascend` と書くと逆になる
- 描画メソッド（画像の合成。`animation*.pattern*` と `element*` に書く） ── `base` 全体を置き換え（element・着せ替えでは最初の番号だけ）、`overlay` 重ねる（着せ替えの `bind` `add` も同じ）、`replace` 透明部分も含めて上書き、`asis` 透過を無視して重ねる、`interpolate` 下が透明な所ほど濃く重ねる（下が不透明な所は重ねない）、`overlay-fast` 下が不透明な所ほど濃く重ねる（下が透明な所は重ねない。SSP 2.8.36）、`reduce` 上の絵の不透明度で下を切り抜く
- 描画メソッド（絵の合成でないもの。`animation*.pattern*` に書く） ── `move` 位置をずらす、`start,ID` `stop,ID` 別のアニメーションを動かす・止める（`animation0.pattern0,start,1` で終わり、後ろに番号・ウェイト・座標を付けない。次の2つも同じ）、`alternativestart,(ID1,ID2)` どれか1つを動かす、`parallelstart,(ID1,ID2)` 全部を動かす。ここまでは element・着せ替え（`interval,bind`）では使えない。`insert,ID` は着せ替え専用で、別の着せ替え（アニメーション ID）をその重なり位置に挟む（表示するかは挟まれる側の着脱しだい）。ほかは UKADOC
- 描画メソッド（色の合成） ── `blend-multiply` 乗算、`blend-screen` スクリーン、`blend-add` 加算など、`blend-` に画像編集ソフトの合成モードの英語名を続ける（加算合成・オーバーレイ合成。SSP 2.8.36 から順に追加）。`animation*.pattern*` でも `element*`・着せ替えでも使える。シェルの `descript.txt` は `seriko.use_self_alpha,full` が勧められている。名前の一覧は UKADOC の「描画メソッド」
- `animationN.interval,タイミング` ── アニメーションがいつ動くか。そのアニメーションの定義の最初に書く。`never` 自動では動かない（`\i[ID]` などで呼ぶ）、`runonce` サーフェスが切り替わった時に1回、`always` 繰り返し、`random,N` 毎秒 1/N の確率（瞬き・まばたきなど）、`periodic,N` N 秒ごと、`talk,N` 喋って N 文字ごと（口パク）、`bind` 着せ替えにする。ほかは UKADOC。`+` での組み合わせ → `ui_architecture.md`「シェルに出す」
- `elementN,描画メソッド,ファイル名,X,Y` ── `surfaces.txt` で、複数の画像を合成して1枚のサーフェスを作る（背景と部品を組んだ専用画面など）。N は0からの通し番号で、番号順に上へ重ねる。`element0` を書くと、同じ番号の `surface*.png` は使われない。描画メソッドは辞書を `描画メソッド` で検索
- `seriko.use_self_alpha,1` ── シェルの `descript.txt` に書くと、PNG の半透明（アルファチャンネル）が有効になる。既定は無効で、画像の左上の色を透過色にする。書かなくても絵は出るので誤りに気づきにくい。半透明の絵を使うなら書く。`full` はアルファチャンネルの無い画像も全面不透明にする
- 着せ替えの定義（衣装・服・小物。`descript.txt`） ── シェルの `descript.txt` に `sakura.bindgroupN.name,<カテゴリ名>,<パーツ名>`、最初から着けるなら `sakura.bindgroupN.default,1`。N は `surfaces.txt` の `animationN` の番号と揃える。`name` が無いと `\![bind]` で着脱できない。カテゴリごとの指定は `sakura.bindoptionN.group,<カテゴリ名>,mustselect`（必ず1つ）か `multiple`（複数可）で、こちらの N は0からの通し。右クリックの着せ替えメニューには、`sakura.menuitemM,N`（M は0からの並び順）が1つも無ければ全部並び、あれば書いたものだけ並ぶ（`sakura.menu,auto` があると、`menuitem` に関わらず全部並ぶ）。相方は `kero.`
- `animationN.interval,bind` ── 着せ替えのパーツを `surfaces.txt` で定義する。続けて `animationN.pattern0,overlay,<パーツのサーフェス番号>,0,X,Y`（この書式には、同じファイルの `descript` に `version,1` が要る）。N は `descript.txt` の `sakura.bindgroupN.name` の番号と揃える。着せた状態を保つサーフェスの全部に要るので、`surface.append0-9,20` の `{` `}` の中にまとめて書く（`-` は範囲、`,` は列挙。すでにある番号にだけ足される。`surface0-9` と書くと無い番号まで作られる。`surface<番号>` の定義より後ろに置く） → 着脱は `\![bind,…]`

## ウィンドウ

- `\![move,--X=…,--Y=…,--time=ミリ秒,--base=…,--base-offset=…,--move-offset=…]` `\![moveasync,…]` ── ウインドウ（スコープ）の移動。`--X` `--Y`=基準から右・下へのピクセル（負も可。省略か `fix` は変えない）。`--time`=かける時間（省略か 0 は瞬時）。`--base`=`screen`（省略時。今いるモニタの、タスクバーを除いた範囲）、`global`（メインモニタの左上が原点）、`me`（`--base=me` で今の位置からの相対移動）、スコープ番号など。`--base-offset` `--move-offset`=基準側・動かす側の位置（`left.top` の形。省略時 `left.top`）
- `\![move]` `\![moveasync]` の使い方 ── SSP が時間をかけて動かし、辞書が呼ばれるのは最初の1回だけ。`move` は移動が終わるまで後ろを待たせ、`moveasync` は待たせない。既定ではウインドウが画面の下端に吸着していて縦に動かない（落ちてこない）ので、縦に動かすなら、動かすスコープで先に `\![set,alignmenttodesktop,free]` を通す（ゴースト終了まで残るので、終わったら `default` で戻す）。そろえて置く → `ui_patterns.md`「位置を合わせる」、ほかの動かし方との比較 → `capabilities.md`「動きの作り方」
- `\![moveasync,cancel]` と `\![move]` `\![moveasync]` の完了通知 ── `cancel` は移動を途中で止める。移動の終わりと中止の通知（SSP 2.9.45 以降）は `--async=On_<名前>` を付けたときだけ、その名前のイベントに届く（`On` で始めない名前なら `OnMoveComplete`）。Reference0=その名前、1=スコープ番号、2=`complete`（着いた）`canceled`（中止・別の移動に置き換え）、5・6=残りの移動量 X・Y。`\![move]` の通知では変数は変えられるが返したセリフは再生されない（`\![moveasync]` なら再生される）
- `currentghost.scope(ID).x` `currentghost.scope(ID).y` ── ウインドウの位置を読む（SSP）。値はサーフェスの基準点（通常は中央下）の画面座標で、プライマリモニタの左上から数える（マルチモニタでも同じ）
- `currentghost.scope(ID).rect` `currentghost.scope(ID).currentmonitor.work` ── キャラクターのウインドウの四辺と、そのモニタで使える範囲（タスクバーを除く。SSP 2.8.16）。どちらも `左,上,右,下` の形。ゴーストが動いている間に `（get_property,currentghost.scope(0).rect）` のように読み、画面の端で止める・はみ出さない位置に出すのに使う（画面の広さは利用者ごとに違う）。値はメインモニタの左上から数えるので、`\![move]` に渡すなら `--base=global` を付ける。端へ寄せるだけなら読まずに `\![move,--X=0,--base-offset=right.top,--move-offset=right.top]`（右端）
- `\![set,sticky-window,0,1]` `\![reset,sticky-window]` ── ウインドウを束ねる・解く。束ねるスコープの番号を2つ以上並べる。利用者のドラッグでも `\![move]` でも一緒に動く。1つだけ動かすなら `\![move]` の新しい書式で `--option=ignore-sticky-window`。束ねる数の勧め → `capabilities.md`「ウィンドウ」
- `\![set,zorder,1,0]` `\![reset,zorder]` ── ウインドウの前後（手前・奥）の並べ方を決める・解除する。先に書いたスコープほど手前 → `ui_patterns.md`「重ねて見せる」「掴んで並べ替える」「終わったら戻す」
- `\![set,alignmenttodesktop,free]` ── デスクトップへの吸着を外し、自由に動かせるようにする。ゴースト終了まで有効 → `ui_patterns.md`「重ねて見せる」
- `\![set,alignmenttodesktop,osuwari,…]` ── お座り。メモ帳など他のウインドウの縁や隅に座らせる（腰かける・貼り付ける・ぶら下げる）。窓を動かすとついてくる（SSP 2.9.33）。別の吸着指定かシェル切り替えで止まり、`default` で元の設定に戻す
- お座りの縁の指定 ── 既定は対象の中央に重なるので、上の縁に腰かけるなら `\![set,alignmenttodesktop,osuwari,--origin=osuwari,--target-origin=center.top,--side=bottom]`（SSP 2.9.34）。`--side=bottom` が無いと、窓が最大化されているときなどに画面の外に出る
- `\![execute,resetwindowpos]` ── ウインドウ（キャラクター）の位置を戻す → `testing_ref.md`「利用者の側に残るもの」
- `OnOverlap` ── 自分のキャラクターのウインドウの重なり方が変わると届く。`OnOtherOverlap` は、起動中のほかのゴーストも含む → `ui_patterns.md`「ウインドウを掴んで動かしたときのイベントの飛び方」
- `\![set,windowstate,stayontop]` `\![set,windowstate,!stayontop]` `\![set,windowstate,minimize]` ── 常に手前（最前面）に出す・やめる、最小化する。手前の指定はゴースト終了まで有効
- `\![set,trayballoon,--text=本文,--title=題,--icon=info]` ── Windows の通知（トースト、お知らせ）を出す。出せない環境では、タスクトレイの吹き出しになる。`--text` は必須で、並べた数だけ行になる。クリックで `OnTrayBalloonClick`、時間切れや閉じるボタンで `OnTrayBalloonTimeout`
- `\![set,tasktrayicon,ファイル名,テキスト]` ── タスクトレイ（通知領域）のアイコンを変える。`.ico` のほか、アニメーション画像も使え、画像の待ち時間のとおりに動く（SSP 2.9.40）。テキストは、マウスを重ねたときの表示
- `\![set,wallpaper,ファイル名,配置]` `\![save,wallpaper]` `\![restore,wallpaper]` ── デスクトップの壁紙を変える・今の壁紙を控える・控えた壁紙に戻す（SSP 2.8.11）。変える前に `save` しておかないと戻せない。配置は `center`（既定）`tile` `stretch` `fit` `fill` など。ファイル名を空にすると壁紙が外れる。ウインドウモード中は、OS の壁紙でなくそのウインドウの背景が変わる（SSP 2.8.93）

## 時間と割り込み

- `\_w[ms]` `\w1`〜`\w9` `\__w[ミリ秒]` ── 待つ。`\_w` `\w` は書いた位置で待つ。`\__w` は再生の開始（または `\__w[clear]`。0 から数え直す）から指定の時間になるまで待つ → `display.md`「ウェイトも2種類ある」・`ui_patterns.md`「骨格と経過の計測」
- `\![embedrestart,On_<イベント>]` ── `\![embed]` の結果を新しいスクリプトにして1文字目から実行し直し、実行済みの部分も残りも捨てるので長く動かしても膨らまない（SSP 2.9.43。非対応なら `\![embed]` として動き、`\__w` の基準時刻は引き継がれる） → `ui_patterns.md`「骨格と経過の計測」
- `\![timerraise,ミリ秒,0か1,イベント名,引数…]` ── ミリ秒後にイベントを起こす（タイマー、SSP）。0=繰り返し、1=1回だけ（回数の指定ではない）。取り消しは同じイベント名で時間 0。同じイベント名で掛け直すと前の予約は上書きされ（重ならない）、別の名前のタイマーは並行して動く。短い間隔では作りが破綻する → `capabilities.md`「時間」
- `OnMinuteChange` `OnHourTimeSignal` ── 決まった時刻に喋らせる（毎分、毎正時の時報）。`＊` に採用条件を付けて時刻を選ぶ。`OnMinuteChange` は、トークを再生できない間（Reference3=0）は返しても無視される。`OnHourTimeSignal`（SSP）は、再生できるまで待ってから届く。`＊OnSecondChange` に喋らせると、里々のランダムトークとタイマが止まる → `internals.md`「里々が内蔵処理を持つイベント」
- `（sync、関数名、引数…）` ── イベントを作らず、再生の途中で関数を1つ実行する。例 `\w9（sync、set、好感度、10）`。`\![raise,OnDirectSaoriCall,…]` を返して再生がそこに達した時点で動くので、`SecurityLevel` が `local` のときだけ
- 終わったら知らせる（完了の通知） ── 通信は `--async=On_<名前>`、ウインドウの移動は、`\![move]` なら後ろに続きを書き、`\![moveasync]` なら `--async=On_<名前>`（SSP 2.9.45 以降）、音は `OnSoundStop`、アニメーションは `\i[ID,wait]` の後ろに `\![raise,On_<名前>]`
- `\![execute,schedule-add,--summary=題,--start=20261224T1900]` ── SSP のカレンダーに予定を入れる（リマインダー・アラーム。SSP 2.8.91）。`--start` は日付だけなら終日。`--rrule=FREQ=WEEKLY;BYDAY=MO` で繰り返し、`--notify=分` で何分前に知らせるか、`--script=` で知らせるときに実行するさくらスクリプト、`--uid=ID` で同じ予定の置き換え。成功は `OnExecuteScheduleComplete`、失敗は `OnExecuteScheduleFailure`。すべてのゴーストで共有され、利用者は見られるが編集できない。削除は `schedule-delete`、読むのは `schedule-get`
- `OnSchedule5MinutesToGo` `OnScheduleTodayNotify` ── SSP のカレンダーの予定の5分前（Reference1=内容）・今日の予定が変わった（通知。Reference0 から予定1件ずつ、中はバイト値1区切り。SSP 2.8.90）

## マウス

- `collisionN,始点X,始点Y,終点X,終点Y,<判定名>` `collisionexN,<判定名>,タイプ,座標…` ── クリックを受ける当たり判定の領域を `surfaces.txt` で絵の上に決める。判定名の位置は `collision` が最後、`collisionex` が先。`collisionex` のタイプは `rect` `ellipse`（始点と終点の4値）、`circle`（中心X,Y,半径）、`polygon`（頂点の X,Y を並べる）、`region`（`ファイル名,R,G,B`。画像のその色の領域。SSP 2.5.19）
- 当たり判定を動かす ── サーフェスに付けた判定は位置が固定（ボタンや盤面のマスはこれで足りる）。アニメーションに付けた判定（`animationN.collisionM,始点X,始点Y,終点X,終点Y,<判定名>`）は、`\![anim,offset]` で動かすと一緒に動く
- `sakura.cursor` の `mouseupN,<判定名>,system:hand` ── 当たり判定にマウスを乗せたときのカーソルを変える（`surfaces.txt`。`{` `}` と中身は行を分ける。N は判定ごとに別の番号）。書かなくても判定の上では指差しになる（判定名が `bust` なら手）ので、掴める所など別の形にしたいときに書く。押している間は `mousedownN,…`。相方は `kero.cursor`。`system:hand` 手、`system:grip` つかんだ手、`system:no` 禁止、`system:arrow` 矢印など。カーソルファイル（cur/ani）も指定できる
- `OnMouseClick` `OnMouseDown` `OnMouseUp` `OnMouseDoubleClick` ── クリック・押した・離した・ダブルクリック。Reference0・1=位置、3=スコープ番号、4=当たり判定、5=ボタン（0 左、1 右、2 中。ダブルクリックは左右だけ）
- `OnMouseDown` `OnMouseUp` ── 押した・離した（長押し）。Reference4=当たり判定。押したままウインドウが動くと、離しても `OnMouseUp` は来ず `OnMouseDragEnd` が来る（`nodrag` の判定なら `OnMouseUp` が来る）
- `OnMouseEnter` `OnMouseLeave` ── マウスが当たり判定に入った・出たときに届く（乗せた・外れた、ホバー）。Reference3=スコープ番号、4=当たり判定。乗せたことを `OnMouseMove` で作ると繰り返し届き、里々内蔵のなでられも止まるので、こちらを使う
- つまみ・スライダー（絵の一部を掴んで動かす） ── `surfaces.txt` に `sakura.collisionoption` の `{` `}` を置き、中に `nodragN,<判定名>`（N は判定ごとに別の番号。SSP 2.9.38。窓が動かない。相方は `kero.`）。`OnMouseDown`（Reference4=判定名）で掴んだ印→`OnMouseMove`（Reference0・1=位置）で `\![anim,offset]`→`OnMouseUp`（Reference0・1=離した所）で決めて印を消す
- つまみ・スライダーの注意（`nodrag`） ── `OnMouseMove` は押さなくても届き判定外は Reference4 が空なので印で見分ける。`OnMouseDragStart` `OnMouseDragEnd` は来ない。一部が届かず飛び飛びになる（実測: 1.5〜4割）ので、付き方は利用者の画面で見てもらう。立ち絵に戻されないよう専用サーフェスに置く → `ui_architecture.md`「シェルに出す」のコストの2
- つまみ・スライダーと里々（`nodrag`） ── `＊OnMouseMove` を定義すると内蔵のなでられが止まるので印が無いときは `internals.md`「なでられ ── OnMouseMove」の再現を書く。`＊OnMouseUp` は印があるときだけ返す（返すと `OnMouseClick` が届かず他のボタンが反応しない）
- `OnMouseDragStart` `OnMouseDragEnd` ── ウインドウを掴んで動かすドラッグの始まりと終わりが、ウインドウごとに届く（SSP。Reference4=当たり判定）
- `OnMouseClick` ── ボタンの当たり判定をクリックで受ける → `ui_architecture.md`「2つの類型」

## キーとゲームパッド

- `\![gamepad,keyassign,キー名,割り当て先]` ── キーボードのキーを仮想ゲームパッドのボタンや軸にする（SSP 2.9.45 以降）。押した瞬間と離した瞬間が `OnGamepadButtonDown` `OnGamepadButtonUp` で1回ずつ届き、同時押しも分かる。例: `\![gamepad,keyassign,space,A]` `\![gamepad,keyassign,w,LeftStickY+]`（軸は `OnGamepadAxisMove`）
- ゲームパッドのボタン名と軸名（`\![gamepad,keyassign]` の割り当て先、`OnGamepadButtonDown` `OnGamepadButtonUp` `OnGamepadAxisMove` の Reference1） ── ボタン: `A`（下）`B`（右）`X`（左）`Y`（上）`LB` `RB` `LSB` `RSB`（スティック押し込み）`Start` `Back` `DPadUp` `DPadDown` `DPadLeft` `DPadRight`。軸: `LeftStickX` `LeftStickY` `RightStickX` `RightStickY`（右と上が正）`LeftTrigger` `RightTrigger`。割り当て先にするときは、スティックは向きの `+` `-` が必須（`LeftStickY+`）、トリガーは名前だけ
- `\![gamepad,keyassign]` の制限 ── 割り当てたキーは `OnKeyPress` に届かなくなり、選択肢の Enter なども効かなくなる。日本語入力がオンの間、文字キーは届かない。ゴーストの窓が前面のときだけ届く。`alt` `f10` `f11` は不可。保存されず、終了・リロードで消える
- `\![gamepad,keyunassign,キー名]` `\![gamepad,keyclear]` ── 割り当てを1つ外す・全部外す。遊ぶ間だけ割り当て、終わったら外すと、ふだんのキー操作を妨げない
- `OnKeyPress` ── キー入力。離したことは届かない。ゲームの操作（押している間だけ動かすなど）は `\![gamepad,keyassign]` で受ける。ゴーストが前面のときだけ届く。Reference0=キー名（`a` `1` 方向キー `left` `up` `right` `down`、`space` `return` `escape` `f5` など小文字。`\![gamepad,keyassign]` のキー名と同じ表）、1=仮想キーコード、2=押しっぱなしの回数（1から）、3=受けたウィンドウの ID、4=修飾キー（`ctrl,alt` の形。ショートカットに先に取られ届かないことがある）。長押し中は繰り返し届くが間隔は OS 設定で秒に直せない
- `OnGamepadButtonDown` `OnGamepadButtonUp` ── ゲームパッドのボタンを押した・離した瞬間（ボタンごとに別イベント。SSP 2.7.54、XInput 対応機のみ最大4台）。Reference0=パッド番号（実機 0〜3、キー割り当て 4）、1=ボタン名、2=`xinput`/`keyboard`（SSP 2.9.45 以降）
- `OnGamepadAxisMove` ── ゲームパッドのスティックとトリガー。Reference1=軸名、3=-1.0〜1.0（キー割り当てでは -1・0・1）。高頻度で届きうるので、1回ごとの処理を軽くする → `capabilities.md`「規模で破綻する」

## 入力ボックス

- `\![open,inputbox,ID,表示時間,初期値,…]` ── 1行の文字を入力させる。表示時間はミリ秒で、0 は無制限。初期値の半角カンマは引数の区切りになるので、全角にしてから渡す。決定で `OnUserInput`（Reference0=ID、1=入力）、ID が `On` で始まればその名前のイベント（Reference0=入力）。閉じた・時間切れは ID にかかわらず `OnUserInputCancel`（Reference0=ID）
- `\![open,textareabox,ID,表示時間,初期値]` `OnTextAreaInput` `OnTextAreaInputCancel` ── 複数行の入力ボックス（SSP 2.9.10）。決定は `OnUserInput` ではなく `OnTextAreaInput` に届く（Reference0=ID、1=入力。改行はバイト値1なので、吹き出しに出すなら `\n` に替える）。ID が `On` で始まればその名前のイベント（Reference0=入力）。閉じた・時間切れは `OnTextAreaInputCancel`（Reference0=ID、1=`close` `timeout`、2=そこまでの入力）
- 入力ボックス共通の指定と閉じ方 ── `--limit=文字数`（入力の上限）、`--placeholder=案内文`（空欄に薄く出す説明。SSP 2.9.10。文字を打つ欄の inputbox・passwordinput・textareabox）、`--reference=追加情報`（受けるイベントの後ろの Reference に付く。`OnUserInput` なら Reference3 から、`On` で始まる ID のイベントなら Reference2 から）、`--option=noclose`（決定しても閉じない）。辞書から閉じるのは `\![close,inputbox,ID]`（複数行は `\![close,textareabox,ID]`）
- `\![open,communicatebox]` ── 利用者に自由に話しかけてもらう入力欄。入力は `＊OnCommunicate` に届く（`（Ｒ０）`=`user`、`（Ｒ１）`=発言）。里々が内蔵の応答を持ち、`＊OnCommunicate` を定義するとそれは呼ばれなくなる → `internals.md`「OnCommunicate の処理」。閉じると `OnCommunicateInputCancel`。用途ごとに ID を付けて値を1つ聞くなら `\![open,inputbox,ID,…]`（`OnUserInput`）
- `\![open,teachbox]` ── 利用者に言葉を教えてもらう入力欄。決定で `OnTeach` に、これまでの入力が Reference0 から順に全部並ぶ（最新は末尾）。閉じると `OnTeachInputCancel`。値を1つ聞くだけなら `\![open,inputbox,ID,…]`（`OnUserInput`）
- `\![open,sliderinput,ID,表示時間,現在値,最小,最大]` `\![open,dateinput,ID,表示時間,年,月,日]` `\![open,timeinput,ID,表示時間,時,分,秒]` ── 入力ボックスの種類: スライダー、日付、時刻（年月日・時分秒は初期値）。受け方は inputbox と同じで、日付は `年,月,日`、時刻は `時,分,秒` の1つの値で届く。ほかに `\![open,passwordinput,…]`（伏せ字）`\![open,textareabox,…]`（複数行）などがあり、全部は UKADOC の「オープンコマンド」
- `\![open,inputbox]` などの入力ボックスで受けた文字列 ── 外から来た文字列である → `syntax_ref.md`「外部から来た文字列は、関数に渡した時点で展開される」
- `\![open,dialog,種類,--id=ID]` `OnSystemDialog` `OnSystemDialogCancel` ── ファイルやフォルダ、色を選ばせる（選択）。種類は `open`（開くファイル）`save`（保存先）`folder` `color`。指定は `--title=` `--filter=名前|*.png` などをカンマで並べる。決定は `OnSystemDialog`（Reference0=種類、1=ID、2=パスか `R,G,B`）、取り消しは別の `OnSystemDialogCancel`（Reference0=種類、1=ID）。ID を `On` で始めると、決定はその名前のイベントに同じ並びで届く（inputbox と違ってずれず、パスは `（Ｒ２）`）。選ばせるだけで、開く・保存するはしない

## 音

- `\![sound,play,ファイル名]` `\_v[ファイル名]` ── 音（効果音・曲・BGM）を鳴らす。`\![sound,play]` は動画も流せる（シークバー付きの別の窓に出る。`--noclose=true` で終わっても閉じない）。ループは `\![sound,loop,ファイル名]`。ファイル名は `ghost/master` からの相対パス（`\_v` は絶対パスも可）で、ファイルが無いと何も言わず無視される
- `\![sound,stop,ファイル名]` `\![sound,pause,ファイル名]` `\![sound,resume,ファイル名]` ── 音を止める・一時停止・再開
- `--volume=0〜100` `\![sound,option,ファイル名,--volume=…]` ── 音量（大きく・小さく）。100 が最大で省略時は 100、OS の音量は変えない。`\![sound,play,ファイル名,--volume=…]` の形で付け、再生中の音は `\![sound,option]` で変える
- `\_V` `\![sound,wait]` ── `\_v` や `\![sound,play]` の音が鳴り終わるまで待つ（`\![sound,loop]` は対象外）
- `OnSoundStop` ── 鳴り終わり（再生の完了）の通知。Reference0=ファイル名、Reference1=理由（`end` 最後まで鳴った、`close` 再生ウィンドウが閉じられた）
- `currentghost.sound(ファイル名).position` `.duration` ── 再生位置と長さ（ミリ秒）を `（get_property,…）` で読み、`\![sound,option,ファイル名,--seektime=ミリ秒]` で移動する（どちらも SSP 2.8.72 以降）。読めない形式は `-1`。ファイル名は `\![sound,play]` に渡したものと同じ文字列（`\_v` の音が対象かは仕様に無い）
- `\![sound,play,ファイル名,--spectrum=間隔]` ── 再生中、間隔ごとに `OnSoundSpectrum`（音量と帯域。SSP 2.9.18 以降）。`--spectrum-bands=0` は位置と全体音量だけで曲に合わせる用（2.9.19）、`--spectrum-skipbusy=true` は実行中の通知を間引く（2.9.33）。返すスクリプトは先頭が `\C` でないと実行中のを中断。Reference は UKADOC
- 曲（音）に合わせる ── SSP 2.8.72 以降はイベントのたびに `currentghost.sound(ファイル名).position` を読み次の時間を決め直す（読めるのは辞書が呼ばれたときだけで、間隔を詰めると破綻）。それより前は開始と同時に時間を決め打ちし、開始時のズレは残る → `capabilities.md`「音声」
- `\__v[disable]` `\__v[alternate,よみかた]` … `\__v` ── セリフの読み上げ（音声合成）で、囲んだ区間を読ませない・読み方を指定する。読み上げるかどうかと声は、利用者の SSP の設定で決まる

## 通信

- `\![execute,http-get,URL,--async=On_<名前>,--nofile]` ── Web から取る（取得）。完了したら（終わったら）`＊On_<名前>` に通知（Reference3=本文、4=結果コード）、失敗は `＊On_<名前>Failure`（4=理由）。ID が `On` で始まらないか `--async` が無ければ `OnExecuteHTTPComplete` `OnExecuteHTTPFailure`（1=ID）。`--async` が無いと終わるまでスクリプトが止まる
- `\![execute,http-post,URL,--async=On_<名前>,--nofile]` ── Web へ送る（送信）。結果の受け方は `http-get` と同じで、応答の本文を読むなら `--nofile` が要る。`404` やタイムアウト、存在しないホスト（`error`）は `＊On_<名前>Failure` に届く
- `\![execute,http-get]` `http-post` の失敗理由（`Failure` の Reference4） ── `timeout`、HTTP のステータス番号（`404` `500` など）、`downloading`、`error` など（ほかは UKADOC の「失敗理由」）。`downloading` は同じ URL を取得中で、後から出した方は実行されない（SSP 2.8.90。連打や定期取得で出る）。応答を待つ時間は `--timeout=秒`（省略は10秒、最大300）。4xx・5xx の応答の本文は `--keep-error-body`（SSP 2.9.47）を付けないと受け取れない
- `\![execute,rss-get,URL,--async=On_<名前>]` ── RSS を読む。成功は `＊On_<名前>`、失敗は `＊On_<名前>Failure`（4=理由）。`On` で始めない ID は `OnExecuteRSSComplete` `OnExecuteRSSFailure`（1=ID）。`--limit=件数` で新しい順に上から N 件に絞る（SSP 2.8.92。無いと全件）。項目は Reference0 から1件ずつで「タイトル、URL、更新日時、作者、本文」をバイト値1区切り
- `\![execute,http-get]` `http-post` の指定 ── 送る内容 `--param`（文字コードは `--param-charset=Shift_JIS` の形。省略は UTF-8）、任意ヘッダ `--header`（SSP 2.6.40 以降）、`--content-type`（post のみ）。引数に半角カンマを入れる書き方は UKADOC → `syntax_ref.md`「壊れるのは第2段階」。http・rss・websocket のオプション一覧は UKADOC の「http/rss/ical/websocket オプション」。鍵（API キー）が要るサービスを使うなら、組む前に利用者に伝える（鍵は辞書かセーブデータに書くので、ゴーストを配ると一緒に渡る）
- `\![execute,http-get]` の本文（`--nofile`） ── 付けると Reference3 に入る（SSP 2.5.77 以降。改行はバイト値1、128KB まで）。無いと `ghost\master\var` に保存されパスだけが入り、里々は読めない。受け取る文字コードは `--nofile=Shift_JIS` の形で指定し、省略は UTF-8（違っていてもタグは通り、本文が文字化けする）
- `\![execute,http-get]` の `--streaming` ── 本文を届いた分から受ける（SSP 2.8.14 以降）。`<ID>Streaming`（`On` で始めないと `OnExecuteHTTPStreaming`）の Reference4。`--streaming=sse` で Server-Sent Events
- `\![execute,websocket,URL,--async=On_<名前>]` `\![send,websocket,URL,データ…]` `\![close,websocket,URL]` ── WebSocket でつなぐ・送る・切る（切断は、つないだときと同じ URL）。受信のたびに `＊On_<名前>` の Reference3（SSP 2.8.05 以降）。接続・切断・失敗は名前の後ろに `Open` `Close` `Failure` が付く。`On` で始めないと `OnExecuteWebSocketReceive` など
- RSS の項目を位置で取り出す（`OnExecuteRSSComplete`） ── 作者や本文は空のことがあり、`split_string` は既定で空の要素を捨てるので、空を残す指定にする → `syntax_ref.md`「よく使う関数」の「分割」
- 通信で受け取った文字列（http・RSS・WebSocket）を関数に渡す ── 外部の文字列。区切りがバイト値1なので「引数の区切りを 0x01 にする」守り方は使えず、`vncall` で変数名を渡すか `＄引数区切り追加` → `syntax_ref.md`「外部から来た文字列は、関数に渡した時点で展開される」・`internals.md`「区切り文字に何を使うか」
- 通信で受け取った JSON（http） ── 里々に JSON を読む関数は無く、文字列の関数か `regex_` 系で取り出す。配列は `split_string` で `"<キー>":[` の後ろを切り、`]` の前を `,` で分ける（本文は `,` を含むので変数に入れ `vncall`）。`split` は1文字ずつで不可 → `syntax_ref.md`「vncall ── 引数を名前で渡す」「よく使う関数」
- `\![open,browser,URL]` `\j[URL]` ── ブラウザでサイト（ホームページ）を開く（飛ぶ）。`open,browser` は SSP の本体設定で指定したブラウザ。`\j` は `file:///` でファイルを関連付けたアプリで開き、`mailto:` でメール作成（SSP）もできる
- `\![updatebymyself]` ── ゴーストを最新版にする（ネットワーク更新の確認を始める）。メニューの「更新」の項目に使う。利用者は右クリックメニューからもできる。更新先の URL（末尾は `/`）を `＠homeurl` に書き、そこにゴーストのファイルと更新定義ファイル（`updates2.dau` など。SSP の「更新ファイル作成」で作る）を置いておく。成功で `OnUpdateComplete`（Reference0=`none` なら更新なし）、失敗で `OnUpdateFailure`（Reference0=理由）
- `\![execute,ical-get,URL,--async=On_<名前>,--expand=日数]` ── iCal 形式（`.ics`）の URL があるカレンダーから、今日から指定した日数ぶんの予定を読む（SSP 2.8.90）。`＊On_<名前>` に届く。Reference0=カレンダーの情報、1以降=予定1件ずつ（中はバイト値1区切りで、UID、開始、終了、題、説明、場所…の順）。失敗は `＊On_<名前>Failure`。非公開の予定の URL を辞書に書くと、ゴーストと一緒に配られる
- `→<ゴースト名>「…」` ── ほかのゴーストに話しかける（掛け合い・コミュニケート）。文の1行目に書く。名前を書かないか見つからなければ、起動中の最初のゴーストに届く。話しかけられたときは `＊OnCommunicate`（Reference0=相手の本体側の名前、1=内容）か、里々の内蔵の応答 → `internals.md`「OnCommunicate の処理」。返す文も `→` で始めないと会話は終わり、同じ内容が繰り返されると打ち切られる
- `\![raiseother,ゴースト名,イベント名,r0,…]` ── 起動しているほかのゴーストのイベントを起こす。`__SYSTEM_ALL_GHOST__` で全員
- `\![set,otherghosttalk,true]` `OnOtherGhostTalk` ── ほかのゴーストが喋り終わるたびに届くようにする（`before` なら喋る前）。Reference0=ゴースト名、4=喋ったスクリプト。初期値は届かない。ゴースト終了まで有効
- SSTP の `SEND`（外部のプログラム・自作アプリからゴーストに喋らせる、イベントを起こす） ── `localhost:9801` に、1行目 `SEND SSTP/1.4`、続けて `Charset: UTF-8` `Sender: <名前>` と、`Script: <さくらスクリプト>` か `Event: <イベント名>` `Reference0: <値>` を送る。HTTP なら `http://localhost:9801/api/sstp/v1` に、同じ中身を `text/plain` で POST（SSP 2.6.32）

## ファイル

- `OnFileDrop2` ── ドロップされたファイルのパスを受け取る。Reference0=パス（複数ならバイト値1区切り）。何か返すと本体の既定の処理（画像・音声・動画・書庫をビューアーやプレーヤーで開く）が止まるので、続けるなら返すスクリプトに `\![execute,dropdefault,file,（Ｒ０）]`（SSP 2.9.10）。画像なら `\_b[パス,…]` で吹き出しに出せる（SSP のみ。絶対パスも渡せる）。届くのはパスだけで、中身は里々から読めない（拡張子で反応を分けることはできる）
- `OnURLQuery` ── URL がキャラクターにドロップされた。Reference0=URL、3=本体がこの後する予定の処理。何か返すとダウンロードなどの既定の処理が止まるので、続けるなら `\![execute,dropdefault,url,（Ｒ０）,（Ｒ３）]`（SSP 2.9.10）。扱わないときは返さない
- `\![execute,filewatch,パス,…]` `OnExecuteFileWatchChange` ── ファイルやフォルダの変化（更新）を SSP に監視させる（SSP 2.8.91）。変化があると `OnExecuteFileWatchChange` が届く（Reference1=指定したパス、2=`modified` 更新、`created` 作成、`deleted` 削除。フォルダなら `changed` で、どのファイルかは届かない）。監視をやめるのは `\![cancel,filewatch,パス]`（始めたときと同じ場所を指すパス）
- `\![open,file,ファイル名]` ── 別のアプリやファイルを開く（起動・ランチャー）。`ghost\master` からの相対パスか絶対パス。実行ファイルは名前だけでも、パスを探して起動する

## SSP からの通知

- `OnMusicPlayEx` `OnVideoPlayEx` ── 利用者が再生中の曲・動画。Reference0=タイトル、Reference1=アーティスト名（曲は SSP 2.7.55、動画は 2.7.59）。ブラウザの動画と音楽はどちらも `OnVideoPlayEx`。`OnMusicPlayEx` に応答しないと `OnMusicPlay` が届く（Reference0・1 は同じ）
- `OnNotifyUserInfo` `%username` ── 利用者の名前（ユーザー名・呼び方）。SSP の本体設定に入れた値が、起動時と変更時に `＊OnNotifyUserInfo` へ届くので、`＄<変数名><TAB>（Ｒ０）` で変数に入れて使う（返したセリフは再生されない通知）。Reference0=呼び方、2=誕生日（`2003,5,5` の形。未設定なら空で、そのまま出すと変数の名前が表示される）。`%username` は SSP が表示するときに置き換わるので、里々では比較も保存もできない
- `OnBatteryLow` `OnCPULoadHigh` `OnSessionLock` `OnDarkTheme` `OnNetworkStatusChange` `OnVoiceRecognitionWord` ── OS の状態（電池、CPU、画面ロック、ダークテーマ、ネットワーク）と音声認識の通知の例で、一覧ではない。ほかは UKADOC の SHIORI イベントの一覧（URL は `spec_links.md`）の分類名（「OS状態イベント」など）から引く。音声認識は、利用者が SSP で有効にしているときに認識した言葉が届くので、反応する言葉ごとにセリフを書く
- `OnSessionLock` `OnSessionUnlock` `OnSysSuspend` `OnSysResume` ── 画面のロックと解除、スリープ（休止状態）に入る・復帰。ロック中の返事は利用者に見えず、`OnSysSuspend` は通知だけなので、喋るなら戻ったときの `OnSessionUnlock` `OnSysResume`
- `OnNotifyHolidayInfo` `system.holiday.name` ── 今日の祝日の名前（元日、振替休日など。SSP 2.9.11）。起動時に、祝日の日だけ `＊OnNotifyHolidayInfo` に届く（通知。Reference0=祝日名）。いつでも `（get_property,system.holiday.name）` で読め、祝日でなければ空
- `OnRecycleBinStatusUpdate` ── ごみ箱にファイルが入った・空になった。起動時にも届く。Reference0=今のファイル数、1=大きさ（バイト）
- `OnFullScreenAppMinimize` `OnFullScreenAppRestore` `system.dnd.mode` ── 全画面のアプリ（ゲーム・動画）が始まって SSP が最小化した・終わって戻った。`（get_property,system.dnd.mode）` は、OS のおやすみモード（邪魔しない）が有効なら `quiet`、無効なら `normal`（SSP 2.8.17）
- `OnTextDrop` ── 選んだ文章（テキスト）がキャラクターにドロップされた。Reference0=内容（改行はバイト値1）、1=落とされたキャラクターの番号。関数に渡すときは → `syntax_ref.md`「外部から来た文字列は、関数に渡した時点で展開される」
- `＊sakura.recommendsites`（相方は `kero.`） ── 右クリックメニューのおすすめの欄に独自の項目を足す。同じ名前の文1つが1項目で、1行目=項目名、2行目=URL、3行目=バナー画像（無ければ空行）、4行目から=選んだときのセリフ。2行目を `script:\![raise,On_<名前>]` にすると、ページを開かずに辞書のイベントを呼ぶ
- `OnSecondChange` `OnMouseMove` `OnMouseDoubleClick` `OnMouseWheel` `OnCommunicate` `OnSurfaceRestore` ── 里々が内蔵処理を持つイベント → `internals.md`「里々が内蔵処理を持つイベント」
- `OnBoot` `OnClose` `OnFirstBoot` `OnGhostChanged` `OnGhostChanging` `OnVanishSelecting` `OnVanishCancel` `OnVanishSelected` `OnVanishButtonHold` ── 里々が日本語のトーク名へ読み替える → `internals.md`「イベント名は日本語のトーク名へ読み替えられる」
- `OnTranslate` ── 返したスクリプトの加工 → `internals.md`「OnTranslate の処理」

## プロパティ

- `（get_property,プロパティ名）` ── SSP のプロパティシステム（SSP が起動中に保持している値を、名前で読み書きする仕組み）の値を取得する、里々の内蔵関数。読める値の例: ゴースト名、表示中のサーフェス、カーソル位置、モニタ、電源、CPU、ダークテーマの設定。SSP が動いているときだけ返る。プロパティ名の一覧は UKADOC のプロパティシステム
- `\![set,property,currentghost.shelllist(シェル名).menu,hidden]` ── シェル（衣装一式）を右クリックメニューから隠す。利用者が手で選べなくなる（ご褒美の衣装など）。値を空にすると再び出る。隠れていても `\![change,shell,シェル名]` では着せられる。SSP を起動し直すと、シェルの `descript.txt` の指定に戻る。解禁まで隠すなら `descript.txt` に `menu,hidden` と書き、解禁したかを変数で持って、解禁後は起動のたびに値を空にする
- `currentghost.balloon.scope(ID).lines` `.lines.initial` `.char_width` ── バルーンに収まる行数と半角文字の幅。`ID` はスコープ番号（`\0` は 0）。`.initial` は文字描画開始点を考慮
- `currentghost.balloon.scope(ID).validwidth` `.validheight` `.vertical` ── 文字描画に使える幅・高さ（1行の長さ。`.initial` 付きは開始点考慮）。1行に何文字入るかは先に `vertical`（縦書きなら 1）を見て、横書きは `validwidth`、縦書きは `validheight`
- `currentghost.balloon.scope(ID).basepos.x` `.basepos.y` `.scaling` `.background.color` `.num` ── 文字描画開始点（`\_l` のピクセル原点）、実効拡大率（`100,100` の形、小数も）、背景色 `R,G,B`、バルーン ID
