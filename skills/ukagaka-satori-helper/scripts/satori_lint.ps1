# satori_lint.ps1
#
# 辞書を実行せずに検査する。
#
#   powershell -ExecutionPolicy Bypass -File satori_lint.ps1 <ghost/master>
#
# 使い方
#   辞書を書き換えるたびに、テスターより先に通す。
#   本番の ghost/master を渡す。読むだけで、書き換えない。
#   **結果を利用者に見せない。**修正方針を決めるためだけに使う。
#   利用者が意図して書いたかどうかを判別できないので、検出したものをそのまま「誤り」として提示しない。
#
# 出力
#   1件1行で、里々の lint（ShioriLint）と同じ形。ファイルと行の順に並べる。
#
#     ファイル(行) : error/warning/notice: 説明文
#
#   自前の検査と里々の lint の結果を、同じ一覧に混ぜる。error があれば終了コード 1。
#   里々の lint が無い版は、先頭にそう出す。
#   里々の lint を実行しようとして失敗したとき（持つかの判定・一時フォルダへのコピー・テスターの実行・結果の取り出し）は、
#   先頭に「里々の lint を実行できませんでした」と、失敗した段階と理由を出す。自前の検査の結果は、そのまま続ける。
#   終了コードは 1（error の有無にかかわらず）。検査が抜けたまま成功に見えないようにするため。
#   終了コード: 0 error なし / 1 error あり、引数の誤り、里々の lint を実行できなかった
#
# 自前の検査
#   ghost/master の下の dic*.txt を、サブフォルダも含めてすべて見る。
#   [error]   if / iflist / unless / switch / nswitch / choice の枝に処理がある（両方の枝が実行される）
#             処理とみなすのは set・単語の追加・追加単語の削除・追加単語の全削除と、
#             それを含む定義を呼ぶ call / loop / vncall。値を返すだけの定義を呼ぶものは報告しない
#   [warning] 上の枝で、呼び先が判定できない call がある（動的な名前、辞書に無い名前）
#   [error]   遅延する関数の引数がカッコで区切られている（if と同じ動作になる）
#   [error]   閉じていない（ が次の ＊ ＠ の行を飲み込んでいる（間の定義が消える）
#   [warning] スコープ（： \0 \1）の直後と、トークの最初の行の行頭に半角 [ がある（タグの引数になる）
#   [warning] トークの2行目以降の行頭に半角 [ がある（ウェイトが入らないと \n[…] となり、\n の引数になる）
#   [warning] 採用条件がタブで区切られていない（条件が名前の一部になる）
#   [error]   採用条件が数値にならない文字列（常に偽で、その定義は選ばれない）
#   [warning] 同名定義に、（乱数…）を含む採用条件が丸ごと同じ記述で2回以上ある（1回しか評価されない）
#   [notice]  括弧の中の字下げがタブでない（空白が引数に残る。表示のための字下げもある）
#   [error]   行頭の ＄ ＞ の直後、タブの無い ＿ の直後が半角か全角の空白（空白込みの名前になる）
#   [error]   ＝ / = の手前が空白（代入されない）
#   [warning] タブ区切りの代入で、（名前）と数を演算子でつないでいる（式が文字列のまま入り、
#             別の計算に使うと演算の順序がずれる）
#   [error]   上のうち、自分自身を含むもの（呼ぶたびに式が伸びる）
#   [warning] 変数・単語群・トークで同じ名前を使っている（片方が読めなくなる）
#   [error]   開きカッコが末尾まで閉じていない（そこから後ろの定義が無効になる。そのファイルのほかの検査と、辞書全体を見る検査は行わない）
#   [warning] 閉じカッコが過剰。φ（ と対になる ）と、１） a） のような番号は数えない
#
#   以下は、辞書全体（定義・代入・読み出し・飛び先と呼び出し）を先に集め、括弧の構造と合わせて見る。
#   報告の重さは、error＝どんな意図でも書いたとおりに動かない / warning＝狙って書くこともある。
#   [記号と全角・半角] 行頭と行中の半角記号、半角の ()、関数名の字種、存在確認の「」、全角の番号、\（、全角の []
#   [行と定義]         最初の定義より前の行、行の途中の ＞ ＿、数字にはさまれた ：、名前付きの ： と characters.ini、
#                      ＠ の行頭記号と処理だけの行、＊ の裸の処理行と最初のセリフの ：、次の行の採用条件、行末 φ の後ろの空白、
#                      無条件の ＞ の後ろ、＞ の列
#   [名前と代入]       里々が使う名前、call で呼ぶ ＊、読まれない変数、存在確認の種類違い、Ｈn の履歴、
#                      デフォルトサーフェスと加算値、特殊変数の値、＋＝、日付の代入、初期値の無い増加
#   [条件式と計算]     里々に無い演算子、不等号の連続、括弧の無い変数名、=~ の正規表現、小数、変数だけの条件、calc の式と括弧、
#                      全角括弧のまとめ、== で比べる文字列、数の範囲
#   [返る値との比較]   現在曜日、全角で返る値と equal、Status、範囲のある値
#   [関数の書式]       equal replace の引数、空白、join、loop、loop の（Ｃ０）、call の（Ａn）、whenlist、vncall、split、値のまま渡す変数、length
#   [選択肢とタグ]     \q \__q、引数を受ける変数と On の ID、全角の []、\w の桁、\C、\e、φ と句読点
#   [決まった名前]     ＊初期化、OnSatoriLoad、OnSecondChange、OnTalk、OnChoiceSelect、当たり判定の名前、話しかけの名前と一致率
#
#   里々が読むのと同じ文字列を検査する。φ の次の1文字は文字として扱い、replace.txt は行ごとに適用する
#   （行番号を本番と合わせるため）。文字コードは里々の決まりで決める。
#     satori_bootconf.txt で UTF-8 に固定されていれば UTF-8
#     （辞書は is_utf8_dic、replace.txt は is_utf8_replace。is_utf8_all は両方に効く）
#     ACP 版（Mc1XX）: それ以外は Shift_JIS。BOM 付きのファイルは検査しない
#     Unicode 版（Mc2XX）: BOM 付きか、UTF-8 の規則に反するバイト列がなければ UTF-8。それ以外は Shift_JIS
#
# 里々の lint
#   satori.dll の中に ShioriLint の名前がある版（Mc206-1 以降）でだけ行う。
#   古い版は読み込まない。Mc162 以前は、辞書にエラーがあると OK を押すまで止まるダイアログを出すため。
#   一時フォルダに satori.dll と辞書・設定だけをコピーし、テスターで送る。本番では動かさない。
#   里々は終了のときに satori_savedata.txt を書き、読み込みと終了のときに辞書のイベントを実行するため。
#   saori\ はコピーしない（ShioriLint は SAORI の名前を ＠SAORI から知る。SAORI を動かさないため）。
#
#   見ないもの：セーブデータにしか無い変数（「見つかりません」と出る）と、＄辞書フォルダ で切り替える先の辞書。
#   切り替え先は、テスターの seq.txt で切り替えるイベントの後に [ShioriLint] を送って見る。
#   結果は応答の ErrorDescription: に、バイト値 1 で区切って並ぶ。
#
# 事前のビルドは要らない。実行時に Add-Type がコンパイルする。
#
# このファイルは BOM 付き UTF-8 で保存する。
# PowerShell 5.1 は BOM の無い UTF-8 を ANSI として読むため、
# 日本語が壊れ、C# のコンパイルも通らなくなる。

param(
    [Parameter(Position = 0)] [string] $MasterDir
)

try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false) } catch {}

# 相対パスは PowerShell の現在位置が基準。C# や .NET はプロセスの作業ディレクトリで解決し、
# Set-Location では変わらないので、食い違う前に絶対パスへ直す
function Get-AbsPath([string]$p) { [IO.Path]::GetFullPath([IO.Path]::Combine($PWD.ProviderPath, $p)) }

$usage = @'
辞書を実行せずに検査する。

  satori_lint.ps1 <ghost/master>

    結果は利用者に見せない。修正方針を決めるためだけに使う。
'@

if (-not $MasterDir) { Write-Output $usage; exit 1 }
if (-not (Test-Path $MasterDir)) { Write-Output "見つかりません: $MasterDir"; exit 1 }
if (-not (Test-Path (Join-Path $MasterDir 'satori.dll'))) { Write-Output "satori.dll がありません: $MasterDir"; exit 1 }
$MasterDir = Get-AbsPath $MasterDir

$code = @'
using System;
using System.IO;
using System.Text;
using System.Collections.Generic;
using System.Text.RegularExpressions;

public class SatoriLint
{
    // -----------------------------------------------------------------------
    // 里々の仕様。ここだけを直せば全検査に反映される
    // -----------------------------------------------------------------------

    // 引数区切り。＄引数区切り追加 は追わない（eval とグローバル変数のため追いきれない）
    static readonly char[] DELIMS = { '、', '､', '，', ',', (char)0x01 };

    // 引数の展開を遅延する関数。区切りがカッコだと遅延が効かない
    static readonly string[] LAZY = { "when", "whenlist", "for", "times", "while" };

    // 遅延しない関数。枝に副作用があると両方実行される
    static readonly string[] EAGER = { "if", "iflist", "unless", "switch", "nswitch", "choice" };

    // 枝が第1引数から始まる関数（他は第2引数から。第1引数は条件や比べる値）
    static readonly string[] ALL_ARGS_BRANCH = { "choice" };

    // それ自体が副作用を持つ関数
    static readonly Regex SIDE_EFFECT = new Regex(@"（(set|単語の追加|追加単語の削除|追加単語の全削除)[、､，,\x01（]");

    // 定義を呼ぶ関数。呼び先に副作用があるかを辿る
    static readonly Regex CALLER = new Regex(@"（(call|loop|vncall)([、､，,\x01])");

    // 呼び先の定義の本文。名前 → 本文（同名は全部）
    static Dictionary<string, List<string>> defs = new Dictionary<string, List<string>>();

    // ＄への代入の区切り
    static readonly Regex ASSIGN = new Regex(@"^＄([^\t＝=]*)([\t＝=])(.*)$");

    // 計算式とみなす演算子
    static readonly char[] OPERATORS = { '+', '-', '*', '/', '%', '＋', '－', '×', '÷', '％' };

    // 比較演算子
    static readonly Regex COMPARE = new Regex(@"==|!=|>=|<=|＝＝|！＝|＞＝|＜＝|>|<|＞|＜");

    // スコープ（：、\0、\1）の直後の半角 [
    static readonly Regex SCOPE_BRACKET = new Regex(@"：\[|(?<!\\)\\[01]\[");

    // 採用条件の中の乱数
    static readonly Regex RANDOM = new Regex(@"[（(]乱数[^（）()]*[）)]");

    // 先頭から数値として読めるか（strtol 相当）
    static readonly Regex LEADING_NUM = new Regex(@"^\s*[+-]?[0-9０-９]");

    // -----------------------------------------------------------------------

    class Node { public int Start, End; }

    // 1件1行。里々の lint と同じ形「ファイル(行) : ErrorLevel の値: 説明文」
    static List<string> issues = new List<string>();
    public static int ErrorCount = 0;

    static void Add(string file, int line, string level, string msg)
    {
        issues.Add(file + "(" + line + ") : " + level + ": " + msg);
        if (level == "error") { ErrorCount++; }
    }

    // -----------------------------------------------------------------------
    // replace.txt の適用。行ごとに置換して行番号を保つ
    // -----------------------------------------------------------------------



    // -----------------------------------------------------------------------
    // 低レベル
    // -----------------------------------------------------------------------

    // 全角＃から行末までをコメントとして除去する（文字数は保つ）
    static string StripComments(string text)
    {
        string[] lines = text.Split('\n');
        for (int i = 0; i < lines.Length; i++)
        {
            int p = lines[i].IndexOf('＃');
            if (p != -1) { lines[i] = lines[i].Substring(0, p) + new string(' ', lines[i].Length - p); }
        }
        return string.Join("\n", lines);
    }

    static List<int> BuildLineStarts(string text)
    {
        List<int> starts = new List<int>();
        starts.Add(0);
        for (int i = 0; i < text.Length; i++) { if (text[i] == '\n') { starts.Add(i + 1); } }
        return starts;
    }

    static int LineOf(List<int> starts, int pos)
    {
        int lo = 0, hi = starts.Count - 1;
        while (lo < hi) { int mid = (lo + hi + 1) / 2; if (starts[mid] <= pos) { lo = mid; } else { hi = mid - 1; } }
        return lo + 1;
    }

    // φ の次の文字の代わりに置く印（私用領域）。括弧やコメントとして数えないため
    const char ESC_OPEN = '\uE000', ESC_CLOSE = '\uE001', ESC_HASH = '\uE002', ESC_PHI = '\uE003';

    // φ の次の1文字を印に置き換える。文字数は変えない
    static string MaskEscapes(string text)
    {
        StringBuilder sb = new StringBuilder(text);
        for (int i = 0; i + 1 < sb.Length; i++)
        {
            if (sb[i] != 'φ') { continue; }
            char c = sb[i + 1];
            if (c == '（') { sb[i + 1] = ESC_OPEN; }
            else if (c == '）') { sb[i + 1] = ESC_CLOSE; }
            else if (c == '＃') { sb[i + 1] = ESC_HASH; }
            else if (c == 'φ') { sb[i + 1] = ESC_PHI; }
            i++;
        }
        return sb.ToString();
    }

    static string Visible(string s)
    {
        return s.Replace("\t", "⇥").Replace("\r", "").Replace("\n", "⏎")
            .Replace(ESC_OPEN, '（').Replace(ESC_CLOSE, '）').Replace(ESC_HASH, '＃').Replace(ESC_PHI, 'φ');
    }

    // 括弧の対応。φ（ φ） は MaskEscapes で印になっているので数えない。
    // 対応する（ の無い ） のうち、同じ行の φ（ と対になるものと、１） a） のような番号は過剰としない
    static void ScanParens(string text, List<Node> nodes, List<int> unclosed, List<int> orphan)
    {
        List<int> stack = new List<int>();
        int escapedOpen = 0;
        for (int i = 0; i < text.Length; i++)
        {
            char c = text[i];
            if (c == '\n') { escapedOpen = 0; continue; }
            if (c == ESC_OPEN) { escapedOpen++; continue; }
            if (c != '（' && c != '）') { continue; }
            if (c == '（') { stack.Add(i); }
            else
            {
                if (stack.Count == 0)
                {
                    if (escapedOpen > 0) { escapedOpen--; }
                    else if (i == 0 || !IsListMarker(text[i - 1])) { orphan.Add(i); }
                }
                else
                {
                    Node n = new Node();
                    n.Start = stack[stack.Count - 1];
                    n.End = i;
                    stack.RemoveAt(stack.Count - 1);
                    nodes.Add(n);
                }
            }
        }
        unclosed.AddRange(stack);
    }

    // 里々が読み飛ばすのは改行と、括弧の中の行頭タブだけ
    static bool IsSkip(string s, int i)
    {
        char c = s[i];
        if (c == '\r' || c == '\n') { return true; }
        if (c != '\t') { return false; }
        for (int j = i - 1; j >= 0; j--)
        {
            if (s[j] == '\n' || s[j] == '\r') { return true; }
            if (s[j] != '\t') { return false; }
        }
        return false;
    }

    static bool IsDelim(char c)
    {
        foreach (char d in DELIMS) { if (c == d) { return true; } }
        return false;
    }

    // 括弧の中身から関数名を取り出す
    static string FuncName(string body)
    {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < body.Length && sb.Length < 32; i++)
        {
            char ch = body[i];
            if (IsDelim(ch) || ch == '（' || ch == '）' || ch == '\\') { break; }
            if (IsSkip(body, i)) { continue; }
            sb.Append(ch);
        }
        return sb.ToString();
    }

    static bool In(string[] set, string name)
    {
        foreach (string s in set) { if (s == name) { return true; } }
        return false;
    }

    // 先頭から数値として読めるか
    static bool LooksNumeric(string s)
    {
        return LEADING_NUM.IsMatch(s);
    }

    static bool HasOperator(string s)
    {
        foreach (char c in OPERATORS) { if (s.IndexOf(c) >= 0) { return true; } }
        return false;
    }

    static bool IsDigitChar(char c)
    {
        return (c >= '0' && c <= '9') || (c >= '０' && c <= '９');
    }

    static bool IsListMarker(char c)
    {
        return IsDigitChar(c) || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
            || (c >= 'ａ' && c <= 'ｚ') || (c >= 'Ａ' && c <= 'Ｚ');
    }

    // 括弧の外（地の文）に、計算のつもりの演算子があるか。
    // 演算子の片側が数、反対側が全角括弧の参照のときだけ真（（カウンタ）＋１ の形）。
    static bool HasCalcOperator(string val)
    {
        int depth = 0;
        for (int i = 0; i < val.Length; i++)
        {
            char c = val[i];
            if (c == '（') { depth++; continue; }
            if (c == '）') { depth--; continue; }
            if (depth > 0 || Array.IndexOf(OPERATORS, c) < 0) { continue; }

            int l = i - 1; while (l >= 0 && IsSpace(val[l])) { l--; }
            int r = i + 1; while (r < val.Length && IsSpace(val[r])) { r++; }
            if (l < 0 || r >= val.Length) { continue; }
            char p = val[l], n = val[r];
            if ((p == '）' && IsDigitChar(n)) || (IsDigitChar(p) && n == '（')) { return true; }
        }
        return false;
    }

    // 括弧の中身を引数に分ける。区切りは関数名の直後に最初に出た区切り文字に固定される
    static List<string> SplitArgs(string body, string fn)
    {
        List<string> args = new List<string>();
        string rest = body.Substring(fn.Length);
        char delim = '\0';
        int depth = 0;
        for (int i = 0; i < rest.Length; i++)
        {
            char c = rest[i];
            if (i > 0 && rest[i - 1] == 'φ') { continue; }
            if (c == '（') { depth++; }
            else if (c == '）') { depth--; }
            else if (depth == 0 && IsDelim(c)) { delim = c; break; }
        }
        if (delim == '\0') { return args; }

        StringBuilder cur = null;
        depth = 0;
        for (int i = 0; i < rest.Length; i++)
        {
            char c = rest[i];
            bool esc = (i > 0 && rest[i - 1] == 'φ');
            if (!esc && c == '（') { depth++; }
            else if (!esc && c == '）') { depth--; }
            if (depth == 0 && c == delim && !esc)
            {
                if (cur != null) { args.Add(cur.ToString()); }
                cur = new StringBuilder();
                continue;
            }
            if (cur != null) { cur.Append(c); }
        }
        if (cur != null) { args.Add(cur.ToString()); }
        return args;
    }

    // 文字列の中に副作用があるか。
    // 0 なし / 1 あり / 2 判定できない。what に何が見つかったかを入れる
    static int FindEffect(string s, int level, HashSet<string> visiting, out string what)
    {
        what = null;
        Match m = SIDE_EFFECT.Match(s);
        if (m.Success) { what = m.Groups[1].Value; return 1; }

        int unknown = 0;
        string unknownWhat = null;
        foreach (Match c in CALLER.Matches(s))
        {
            int p = c.Index + c.Length;
            if (p < s.Length && s[p] == '（')
            {
                unknown = 2; unknownWhat = c.Groups[1].Value + "（名前が動的）";
                continue;
            }
            StringBuilder nm = new StringBuilder();
            while (p < s.Length && !IsDelim(s[p]) && s[p] != '）' && s[p] != '（') { nm.Append(s[p]); p++; }
            string name = nm.ToString().Trim();
            if (name.Length == 0) { continue; }

            List<string> bodies;
            if (!defs.TryGetValue(name, out bodies))
            {
                unknown = 2; unknownWhat = c.Groups[1].Value + " " + name + "（辞書に無い）";
                continue;
            }
            if (level >= 8 || visiting.Contains(name)) { continue; }
            visiting.Add(name);
            foreach (string b in bodies)
            {
                string inner;
                // 呼び先の ＄ の行は代入
                if (Regex.IsMatch(b, @"(^|\n)＄")) { what = c.Groups[1].Value + " " + name + " の中の ＄"; visiting.Remove(name); return 1; }
                int r = FindEffect(b, level + 1, visiting, out inner);
                if (r == 1) { what = c.Groups[1].Value + " " + name + " の中の " + inner; visiting.Remove(name); return 1; }
                if (r == 2 && unknown == 0) { unknown = 2; unknownWhat = c.Groups[1].Value + " " + name + " の中の " + inner; }
            }
            visiting.Remove(name);
        }
        if (unknown == 2) { what = unknownWhat; }
        return unknown;
    }

    // 定義の本文を集める（call の呼び先を辿るため）
    static void CollectDefs(string[] lines)
    {
        string name = null;
        StringBuilder body = null;
        for (int i = 0; i <= lines.Length; i++)
        {
            string line = (i < lines.Length) ? lines[i].TrimEnd('\r') : null;
            bool head = (line == null) || (line.Length > 0 && (line[0] == '＊' || line[0] == '＠'));
            if (!head) { if (body != null) { body.Append(line).Append('\n'); } continue; }
            if (name != null)
            {
                if (!defs.ContainsKey(name)) { defs[name] = new List<string>(); }
                defs[name].Add(body.ToString());
            }
            if (line == null) { break; }
            int tab = line.IndexOf('\t');
            name = (tab < 0 ? line.Substring(1) : line.Substring(1, tab - 1)).Trim();
            body = new StringBuilder();
        }
    }

    static bool IsSpace(char c)
    {
        return c == ' ' || c == '　' || c == '\t';
    }

    // -----------------------------------------------------------------------
    // 検査
    // -----------------------------------------------------------------------

    static void CheckParens(string name, string text, string[] lines, List<int> lineStarts,
                            List<int> unclosed, List<int> orphan)
    {
        foreach (int pos in unclosed)
        {
            Add(name, LineOf(lineStarts, pos), "error",
                "開きカッコ「（」に対応する「）」がありません。この定義からファイルの末尾までが無効になります。このファイルのほかの検査は行っていません。");
        }
        foreach (int pos in orphan)
        {
            Add(name, LineOf(lineStarts, pos), "warning",
                "対応する「（」のない閉じカッコ「）」があります。里々は影響を受けませんが、入れ子の書き間違いの疑いがあります。");
        }
    }

    // 括弧が ＊ ＠ の行をまたいでいる。閉じ忘れが、後ろの別の「）」と対になった形。
    // 里々は報告せず、間の定義が台詞として飲み込まれる
    static void CheckSwallow(string name, string text, List<int> lineStarts, List<Node> nodes)
    {
        List<Node> spans = new List<Node>();
        foreach (Node n in nodes)
        {
            string inner = text.Substring(n.Start, n.End - n.Start);
            if (inner.IndexOf("\n＊") >= 0 || inner.IndexOf("\n＠") >= 0) { spans.Add(n); }
        }
        spans.Sort(delegate(Node a, Node b) { return a.Start.CompareTo(b.Start); });
        int lastEnd = -1;
        foreach (Node n in spans)
        {
            if (n.Start < lastEnd) { continue; }
            lastEnd = n.End;
            Add(name, LineOf(lineStarts, n.Start), "error",
                "閉じていない「（」が、" + LineOf(lineStarts, n.End) + "行目の「）」まで続いています。"
                + "間にある ＊ ＠ の定義は読まれず、台詞として表示されます。里々は報告しません。");
        }
    }

    // 1 枝の副作用 / 2 カッコ区切り / 6 字下げ
    static void CheckNodes(string name, string text, List<int> lineStarts, List<Node> nodes)
    {
        foreach (Node node in nodes)
        {
            string body = text.Substring(node.Start + 1, node.End - node.Start - 1);
            string fn = FuncName(body);
            int line = LineOf(lineStarts, node.Start);

            // 1 枝の副作用
            if (In(EAGER, fn))
            {
                List<string> args = SplitArgs(body, fn);
                int from = In(ALL_ARGS_BRANCH, fn) ? 0 : 1;
                int found = 0;
                string what = null;
                for (int a = from; a < args.Count && found != 1; a++)
                {
                    string w;
                    int r = FindEffect(args[a], 0, new HashSet<string>(), out w);
                    if (r == 1 || (r == 2 && found == 0)) { found = r; what = w; }
                }
                if (found == 1)
                {
                    Add(name, line, "error",
                        fn + " の枝に処理（" + what + "）があります。" + fn
                        + " は選ばれなかった枝も実行するので、when / whenlist を使ってください。");
                }
                else if (found == 2)
                {
                    Add(name, line, "warning",
                        fn + " の枝に、呼び先を判定できない呼び出し（" + what + "）があります。"
                        + "呼び先に処理があれば、選ばれなかった枝でも実行されます。");
                }
            }

            // 2 カッコ区切り
            if (In(LAZY, fn))
            {
                string rest = body.Substring(fn.Length);
                int h = 0;
                while (h < rest.Length && IsSkip(rest, h)) { h++; }
                bool hasDelim = false;
                int depth = 0;
                for (int i = 0; i < rest.Length; i++)
                {
                    char c = rest[i];
                    if (i > 0 && rest[i - 1] == 'φ') { continue; }
                    if (c == '（') { depth++; }
                    else if (c == '）') { depth--; }
                    else if (depth == 0 && IsDelim(c)) { hasDelim = true; break; }
                }
                if (!hasDelim && h < rest.Length && rest[h] == '（')
                {
                    Add(name, line, "error",
                        fn + " の引数がカッコで区切られています。区切りが展開後に決まるため遅延が効かず、if と同じ動作になります。");
                }
            }

            // 6 字下げ（括弧の中で、改行の直後にタブ以外の空白）
            for (int i = 1; i < body.Length; i++)
            {
                if (body[i - 1] != '\n') { continue; }
                if (body[i] == ' ' || body[i] == '　')
                {
                    Add(name, LineOf(lineStarts, node.Start + 1 + i), "notice",
                        "括弧の中の字下げにタブ以外の空白が使われています。里々が読み飛ばすのは行頭タブだけなので、空白が引数に残ります。");
                    break;
                }
            }
        }
    }

    // 3 条件の区切り / 4 文字列条件 / 7 記号の直後 / 8 ＝の手前 / 9 タブ代入の式 / 12 スコープ直後の[ / 13 行頭の[
    static void CheckLines(string name, string[] lines)
    {
        bool inTalk = false;
        bool bodyStarted = false;   // トークの本文で、文字を出す行がもう現れたか
        int depth = 0;
        for (int i = 0; i < lines.Length; i++)
        {
            string line = lines[i].TrimEnd('\r');
            int depthAtStart = depth;
            foreach (char c in line)
            {
                if (c == '（') { depth++; }
                else if (c == '）' && depth > 0) { depth--; }
            }
            if (line.Length == 0) { continue; }
            char head = line[0];
            int ln = i + 1;

            bool isHeader = (head == '＊' || head == '＠');
            if (head == '＊') { inTalk = true; bodyStarted = false; }
            else if (head == '＠') { inTalk = false; }

            // 12 スコープの直後の半角 [。トークの最初の行の [ も、里々が前に \0 \1 を入れるので同じになる
            bool firstBracket = (head == '[' && inTalk && !bodyStarted && depthAtStart == 0);
            if ((head != '＄' && !isHeader && SCOPE_BRACKET.IsMatch(line)) || firstBracket)
            {
                Add(name, ln, "warning",
                    "スコープ（： \\0 \\1）の直後に半角 [ があります。トークの最初の行の [ も、里々が前にスコープを入れるので同じです。"
                    + "里々がタグの引数として扱い、ほかに文字が無いと応答が 204 になります。全角の括弧にしてください。");
            }

            // 13 トークの2行目以降の行頭の半角 [。括弧の中の行は前の行とつながるので数えない
            if (head == '[' && inTalk && bodyStarted && depthAtStart == 0)
            {
                Add(name, ln, "warning",
                    "トークの本文の行頭に半角 [ があります。里々はこの行の前に改行（\\n）を入れます。"
                    + "間に自動ウェイトが入らないとき（ウェイトを止めている、古い里々）は \\n[…] となり、"
                    + "[ から ] までが \\n の引数として読まれて表示されません。全角の括弧にしてください。");
            }

            // 文字を出す行。＄ の代入と ＞ ≫ ≧ のジャンプは出さない
            if (inTalk && !isHeader && depthAtStart == 0 && head != '＄' && head != '＞' && head != '≫' && head != '≧') { bodyStarted = true; }

            // 7 記号の直後が空白。タブは区切り（＞【タブ】条件 は名前の無いトークへのジャンプ）。
            // ＿ はタブが無いときだけ。タブがあれば ＿ の後は表示する文字で、名前にならない
            if (head == '＄' || head == '＞' || (head == '＿' && line.IndexOf('\t') < 0))
            {
                if (line.Length > 1 && (line[1] == ' ' || line[1] == '　'))
                {
                    Add(name, ln, "error",
                        head + " の直後が空白です。空白込みの名前になるので、空白なしの名前では読めません。");
                    continue;
                }
            }

            // ＄行の解析
            if (head == '＄')
            {
                Match m = ASSIGN.Match(line);
                if (m.Success)
                {
                    string vname = m.Groups[1].Value;
                    char sep = m.Groups[2].Value[0];
                    string val = m.Groups[3].Value;

                    // 8 ＝の手前が空白
                    if ((sep == '＝' || sep == '=') && vname.Length > 0 && IsSpace(vname[vname.Length - 1]))
                    {
                        Add(name, ln, "error",
                            "＝ の手前に空白があります。里々は代入しません。");
                    }

                    // 9 タブ区切りの代入に式
                    if (sep == '\t' && HasCalcOperator(val))
                    {
                        string self = "（" + vname + "）";
                        if (val.Contains(self) || val.Contains("(" + vname + ")"))
                        {
                            Add(name, ln, "error",
                                "タブ代入の自己参照に計算されない演算子があります。数式が文字列として際限なく伸びます。＝ を使ってください。");
                        }
                        else
                        {
                            Add(name, ln, "warning",
                                "タブ区切りの代入に計算されない演算子があります。数式が文字列として格納されます。＝ か calc を使ってください。");
                        }
                    }
                }
                continue;
            }

            // ＊ ＠ ＞ 行
            if (head == '＊' || head == '＠' || head == '＞')
            {
                int tab = line.IndexOf('\t');

                // 3 条件の区切り
                if (tab < 0)
                {
                    // 比較演算子があれば、条件を書いたつもりで区切れていない
                    bool hit = COMPARE.IsMatch(line.Substring(1));
                    if (!hit)
                    {
                        // 空白の後に括弧があれば、条件のつもりの疑い
                        for (int k = 1; k < line.Length; k++)
                        {
                            if (line[k] == ' ' || line[k] == '　')
                            {
                                if (line.Substring(k).IndexOf('（') >= 0) { hit = true; }
                                break;
                            }
                        }
                    }
                    if (hit)
                    {
                        Add(name, ln, "warning",
                            "採用条件がタブで区切られていません。条件が名前の一部として扱われます。");
                    }
                    continue;
                }

                // 4 文字列条件（＊ ＠ のみ）
                if (head == '＊' || head == '＠')
                {
                    string cond = line.Substring(tab + 1).Trim();
                    if (cond.Length > 0
                        && cond.IndexOf('（') < 0
                        && !HasOperator(cond)
                        && !COMPARE.IsMatch(cond)
                        && !LooksNumeric(cond))
                    {
                        Add(name, ln, "error",
                            "採用条件が数値になりません。0 とみなされ、常に偽になります。");
                    }
                }
            }
        }
    }

    // 5 乱数の共有。採用条件の記述が丸ごと同じものだけが1回の評価を共有する
    static void CheckRandom(string name, string[] lines)
    {
        Dictionary<string, Dictionary<string, List<int>>> byName =
            new Dictionary<string, Dictionary<string, List<int>>>();

        for (int i = 0; i < lines.Length; i++)
        {
            string line = lines[i].TrimEnd('\r');
            if (line.Length == 0) { continue; }
            if (line[0] != '＊' && line[0] != '＠') { continue; }
            int tab = line.IndexOf('\t');
            if (tab < 0) { continue; }

            string defName = line.Substring(0, tab);
            string cond = line.Substring(tab + 1);
            if (!RANDOM.IsMatch(cond)) { continue; }
            if (!byName.ContainsKey(defName)) { byName[defName] = new Dictionary<string, List<int>>(); }
            if (!byName[defName].ContainsKey(cond)) { byName[defName][cond] = new List<int>(); }
            byName[defName][cond].Add(i + 1);
        }

        foreach (KeyValuePair<string, Dictionary<string, List<int>>> d in byName)
        {
            foreach (KeyValuePair<string, List<int>> r in d.Value)
            {
                if (r.Value.Count < 2) { continue; }
                foreach (int ln in r.Value)
                {
                    Add(name, ln, "warning",
                        d.Key + " の採用条件「" + Visible(r.Key) + "」は、同じ記述が " + r.Value.Count + " 回あるので1回しか評価されません。"
                        + "（乱数…）が全候補で同じ値になり、抽選になりません。");
                }
            }
        }
    }

    // 11 名前の重複
    static void CollectNames(string file, string[] lines,
                             Dictionary<string, Dictionary<string, List<string>>> names)
    {
        for (int i = 0; i < lines.Length; i++)
        {
            string line = lines[i].TrimEnd('\r');
            if (line.Length == 0) { continue; }
            string kind = null, nm = null;
            if (line[0] == '＊') { kind = "トーク"; }
            else if (line[0] == '＠') { kind = "単語群"; }
            else if (line[0] == '＄') { kind = "変数"; }

            if (kind != null)
            {
                if (line[0] == '＄')
                {
                    Match m = ASSIGN.Match(line);
                    if (!m.Success) { continue; }
                    nm = m.Groups[1].Value.Trim();
                }
                else
                {
                    int tab = line.IndexOf('\t');
                    nm = (tab < 0) ? line.Substring(1) : line.Substring(1, tab - 1);
                    nm = nm.Trim();
                }
                if (nm.Length == 0) { continue; }
                if (!names.ContainsKey(nm)) { names[nm] = new Dictionary<string, List<string>>(); }
                if (!names[nm].ContainsKey(kind)) { names[nm][kind] = new List<string>(); }
                names[nm][kind].Add(file + ":" + (i + 1));
            }

            // （set,名前,…）。名前が静的なときだけ
            foreach (Match m in Regex.Matches(line, @"[（(]set[、､，,]([^（）(),、､，]+)[、､，,]"))
            {
                string sn = m.Groups[1].Value.Trim();
                if (sn.Length == 0) { continue; }
                if (!names.ContainsKey(sn)) { names[sn] = new Dictionary<string, List<string>>(); }
                if (!names[sn].ContainsKey("変数")) { names[sn]["変数"] = new List<string>(); }
                names[sn]["変数"].Add(file + ":" + (i + 1));
            }
        }
    }

    static void CheckDuplicateNames(Dictionary<string, Dictionary<string, List<string>>> names)
    {
        foreach (KeyValuePair<string, Dictionary<string, List<string>>> n in names)
        {
            if (n.Value.Count < 2) { continue; }
            List<string> kinds = new List<string>(n.Value.Keys);
            kinds.Sort(StringComparer.Ordinal);
            foreach (KeyValuePair<string, List<string>> k in n.Value)
            {
                foreach (string loc in k.Value)
                {
                    int colon = loc.LastIndexOf(':');
                    Add(loc.Substring(0, colon), int.Parse(loc.Substring(colon + 1)), "warning",
                        "「" + n.Key + "」が " + string.Join(" と ", kinds.ToArray())
                        + " の両方で使われています。片方が読めなくなりますが、存在確認では両方 1 を返します。");
                }
            }
        }
    }

    // -----------------------------------------------------------------------
    // 辞書全体の情報。検査はここだけを見る
    // -----------------------------------------------------------------------

    // 関数として数える名前（里々内蔵と ssu）。名前が関数なら引数に分けて読む
    static readonly HashSet<string> BUILTIN = new HashSet<string>(new string[] {
        "set", "call", "vncall", "loop", "equal", "nop", "sync", "remember", "変数の一括削除", "変数の一括コピー", "変数の列挙", "split_to",
        "when", "whenlist", "times", "while", "for", "バイト値", "合成単語群", "文の数", "単語の追加", "追加単語の削除", "追加単語の全削除",
        "get_property", "set_property", "execute_sstp", "load_saori",
        "calc", "calc_float", "if", "unless", "nswitch", "switch", "iflist", "substr", "at", "split", "split_string", "join", "reverse",
        "replace", "replace_first", "erase", "erase_first", "count", "regex_match", "regex_find", "regex_findall", "regex_count",
        "regex_replace", "regex_replace_first", "regex_erase", "regex_erase_first", "regex_split", "regex_escape",
        "compare", "compare_case", "compare_head", "compare_head_case", "compare_tail", "compare_tail_case",
        "length", "is_empty", "is_digit", "is_alpha", "zen2han", "han2zen", "hira2kata", "kata2hira", "sprintf", "choice", "lsimg", "mkdir" });

    // 全角の数字で返る組み込み名（equal で半角と比べると一致しない）
    static readonly Regex FULLWIDTH_NAME = new Regex(
        @"^(現在(年|月|日|時|分|秒)|(単純)?(OS|ＯＳ)?(起動|累計)(時|分|秒)|最終トークからの経過秒|time_t|起動回数|予約トーク数|起動しているゴースト数)$");

    // 返る値の上限（これを超える数と比べると常に同じ結果になる）
    static readonly Dictionary<string, int> NAME_MAX = MakeNameMax();
    static Dictionary<string, int> MakeNameMax()
    {
        Dictionary<string, int> d = new Dictionary<string, int>();
        foreach (string p in new string[] { "", "OS", "ＯＳ" })
        {
            foreach (string k in new string[] { "起動", "累計" })
            {
                d[p + k + "分"] = 59; d[p + k + "秒"] = 59;
            }
        }
        d["現在分"] = 59; d["現在秒"] = 59; d["現在時"] = 23; d["現在月"] = 12; d["現在日"] = 31;
        return d;
    }

    // 特殊変数（代入した瞬間に里々の動作が変わる名前）。system/vars-*.md の全量
    static readonly HashSet<string> SPECIAL = new HashSet<string>(new string[] {
        "喋り間隔", "喋り間隔誤差", "見切れてても喋る", "今回は喋らない", "次のトーク", "トーク予約のキャンセル", "教わること",
        "スコープ切り換え時", "さくらスクリプトによるスコープ切り換え時", "トーク開始時", "トーク終了時", "選択肢開始時", "選択肢終了時", "スクリプトの一番頭",
        "会話時サーフェス戻し", "会話時サーフィス戻し", "自動アンカー", "自動改行挿入", "自動挿入ウェイトの倍率", "自動挿入ウエイトの倍率",
        "自動挿入ウェイトタイプ", "自動挿入ウエイトタイプ", "セーブデータ暗号化", "タイマ変数はセーブしない", "自動セーブ間隔", "手動セーブ",
        "辞書リロード", "辞書フォルダ", "辞書拡張子", "辞書接頭辞", "全タイマ解除", "セーブデータ読み込み", "SAORI引数の計算",
        "引数区切り追加", "引数区切り削除", "コミュニケートの検索方法", "NOTIFYの自動保存", "外部から実行可能なイベントの接頭辞",
        "呼び出し回数制限", "呼び出し総数制限", "ジャンプ回数制限", "括弧展開サイズ制限", "デバッグ", "Log", "RequestLog", "OperationLog",
        "ResponseLog", "れしば送信", "れしばログ一時保存件数", "なでられ反応回数", "なでられ持続秒数", "トーク中のなでられ反応",
        "なでられ時実行イベント", "起動回数", "ゴースト起動時間累計秒" });

    // 名前の形で決まる特殊変数
    static readonly Regex SPECIAL_PAT = new Regex(
        @"^(今回は.+|次から.+回目のトーク|.*タイマ|(文|単語群)「.*」の重複回避|(デフォルトサーフェス|デフォルトサーフィス|サーフェス加算値|サーフィス加算値)[0-9０-９]+|BalloonOffset[0-9]+|Value[0-9]+|返信ヘッダ「.*」|[ＲＳRS][0-9０-９]+)$");

    static bool IsSpecialVar(string name)
    {
        return SPECIAL.Contains(name) || SPECIAL_PAT.IsMatch(name);
    }

    // 里々が使う名前（Ｒ０ Ａ０ Ｓ０ Ｈ１ Ｃ０ と裸の数字）
    static readonly Regex RESERVED_NAME = new Regex(@"^([ＲＡＳＨＣRASHC][0-9０-９]+|[0-9０-９]+)$");
    static readonly Regex REF_NAME = new Regex(@"^[ＲＡＳＨＣRASHC]([0-9０-９]+)$");

    static readonly Regex ASSIGN2 = new Regex(@"^＄([^\t＝=]*)([\t＝=])(.*)$", RegexOptions.Singleline);

    class FileData
    {
        public string Name;
        public string Text;
        public string[] Lines;
        public List<int> LineStarts;
        public int[] DepthAt;          // 行頭での括弧の深さ
        public List<Call> Calls = new List<Call>();
        public List<Def> Defs = new List<Def>();
    }

    // 論理行。括弧が閉じるまでと、行末の φ でつながる行を1行とする
    class LL
    {
        public int Idx;                // 最初の行（0 から）
        public string Text;
    }

    class Def
    {
        public FileData F;
        public char Kind;
        public string Name;
        public string Cond;            // タブの後ろ。タブが無ければ null
        public int HeadIdx;
        public int EndIdx;             // 次の定義の行（含まない）
        public List<LL> Body = new List<LL>();
        public List<Call> Calls = new List<Call>();
    }

    class Call
    {
        public FileData F;
        public Def D;
        public int Start, End, Line;   // Line は 1 から
        public string Body, Fn;
        public bool Func;
        public char Delim;
        public List<string> Args = new List<string>();
        public Call Parent;
    }

    class Assign
    {
        public string File;
        public int Line;
        public Def D;
        public FileData F;
        public string Name;
        public bool Dyn;               // 名前に括弧がある
        public string Kind;            // tab / eq / set / prefix / conf-tab / conf-eq
        public string Val;
    }

    class RefInfo
    {
        public string Kind;            // jump / choice / q / call / loop / vncall / search
        public string Target;
        public int Args;
        public FileData F;
        public int Line;
        public Def D;
    }

    static List<FileData> fdata = new List<FileData>();
    static List<Def> allDefs = new List<Def>();
    static Dictionary<string, List<Def>> defIdx = new Dictionary<string, List<Def>>();
    static List<Assign> assigns = new List<Assign>();
    static Dictionary<string, List<Assign>> assignBy = new Dictionary<string, List<Assign>>();
    static List<Assign> assignDyn = new List<Assign>();
    static HashSet<string> readNames = new HashSet<string>();
    static List<string[]> readPat = new List<string[]>();
    static List<RefInfo> refs = new List<RefInfo>();
    static bool hasChars;
    static Dictionary<string, HashSet<int>> claimed = new Dictionary<string, HashSet<int>>();

    // 同じ番号の同じ行は1件にする
    static void Rep(int num, string file, int line, string level, string msg)
    {
        string key = file + ":" + line;
        HashSet<int> set;
        if (!claimed.TryGetValue(key, out set)) { set = new HashSet<int>(); claimed[key] = set; }
        if (!set.Add(num)) { return; }
        Add(file, line, level, msg);
    }

    static bool Claimed(string file, int line, params int[] nums)
    {
        HashSet<int> set;
        if (!claimed.TryGetValue(file + ":" + line, out set)) { return false; }
        foreach (int n in nums) { if (set.Contains(n)) { return true; } }
        return false;
    }

    static string FullToHalfDigits(string s)
    {
        StringBuilder sb = new StringBuilder(s.Length);
        foreach (char c in s) { sb.Append((c >= '０' && c <= '９') ? (char)('0' + (c - '０')) : c); }
        return sb.ToString();
    }

    static bool IsPlainName(string s)
    {
        return s.Length > 0 && s.IndexOf('（') < 0 && s.IndexOf('）') < 0 && s.IndexOf('「') < 0;
    }

    static List<Def> DefsOf(string name)
    {
        List<Def> l;
        return defIdx.TryGetValue(name, out l) ? l : null;
    }

    static bool HasDefKind(string name, char kind)
    {
        List<Def> l = DefsOf(name);
        if (l == null) { return false; }
        foreach (Def d in l) { if (d.Kind == kind) { return true; } }
        return false;
    }

    // 名前の動的な一部（括弧の前後の文字）。前後が合う名前を指す
    static string[] PatternOf(string name)
    {
        int a = name.IndexOf('（');
        int b = name.LastIndexOf('）');
        if (a < 0 || b < a) { return null; }
        return new string[] { name.Substring(0, a), name.Substring(b + 1) };
    }

    static bool PatMatch(string[] p, string name)
    {
        return name.Length >= p[0].Length + p[1].Length && name.StartsWith(p[0], StringComparison.Ordinal) && name.EndsWith(p[1], StringComparison.Ordinal);
    }

    // 読み出しの書き間違い（半角の括弧、前後の空白、大文字小文字、名前の一部）として、名前が出てくるか
    static HashSet<string> mentionKeys = new HashSet<string>();

    static string NormKey(string s)
    {
        return s.Trim().TrimStart('＄', '$').Trim().Normalize(NormalizationForm.FormKC).ToLowerInvariant();
    }

    static bool IsMentioned(string name)
    {
        string key = NormKey(name);
        if (mentionKeys.Contains(key)) { return true; }
        if (key.Length >= 1)
        {
            foreach (string m in mentionKeys) { if (m.Length > key.Length && m.IndexOf(key, StringComparison.Ordinal) >= 0) { return true; } }
        }
        return false;
    }

    // ＞ か選択肢の行き先か
    static bool IsTarget(string name)
    {
        foreach (RefInfo r in refs) { if (r.Target == name && (r.Kind == "jump" || r.Kind == "choice" || r.Kind == "q")) { return true; } }
        return false;
    }

    static bool IsCalled(string name)
    {
        foreach (RefInfo r in refs) { if (r.Target == name && (r.Kind == "call" || r.Kind == "loop" || r.Kind == "vncall")) { return true; } }
        return false;
    }

    static bool IsRead(string name)
    {
        if (readNames.Contains(name)) { return true; }
        foreach (string[] p in readPat) { if (PatMatch(p, name)) { return true; } }
        return false;
    }

    // その名前に当たりうる、名前が動的な代入があるか
    static bool DynAssignMayHit(string name)
    {
        foreach (Assign a in assignDyn)
        {
            if (a.Kind == "prefix")
            {
                if (name.StartsWith(a.Name, StringComparison.Ordinal)) { return true; }
                continue;
            }
            string[] p = PatternOf(a.Name);
            if (p != null && PatMatch(p, name)) { return true; }
        }
        return false;
    }

    static List<Assign> AssignsOf(string name)
    {
        List<Assign> l;
        return assignBy.TryGetValue(name, out l) ? l : new List<Assign>();
    }

    static bool EndsWithPhi(string t)
    {
        return t.Length > 0 && t[t.Length - 1] == 'φ';
    }

    // 括弧の深さ（行頭ごと）
    static int[] ComputeDepth(string[] lines)
    {
        int[] depth = new int[lines.Length + 1];
        int d = 0;
        for (int i = 0; i < lines.Length; i++)
        {
            depth[i] = d;
            foreach (char c in lines[i])
            {
                if (c == '（') { d++; }
                else if (c == '）' && d > 0) { d--; }
            }
        }
        depth[lines.Length] = d;
        return depth;
    }

    static FileData MakeFile(string name, string text, List<Node> nodes)
    {
        FileData f = new FileData();
        f.Name = name; f.Text = text;
        f.Lines = text.Split('\n');
        f.LineStarts = BuildLineStarts(text);
        f.DepthAt = ComputeDepth(f.Lines);

        // 定義
        int n = f.Lines.Length;
        int[] defOf = new int[n];
        for (int i = 0; i < n; i++) { defOf[i] = -1; }
        for (int i = 0; i < n; i++)
        {
            string line = f.Lines[i].TrimEnd('\r');
            if (f.DepthAt[i] != 0 || line.Length == 0 || (line[0] != '＊' && line[0] != '＠')) { continue; }
            Def d = new Def();
            d.F = f; d.Kind = line[0]; d.HeadIdx = i;
            int tab = line.IndexOf('\t');
            d.Name = (tab < 0 ? line.Substring(1) : line.Substring(1, tab - 1)).Trim();
            d.Cond = tab < 0 ? null : line.Substring(tab + 1);
            f.Defs.Add(d);
        }
        for (int k = 0; k < f.Defs.Count; k++)
        {
            Def d = f.Defs[k];
            d.EndIdx = (k + 1 < f.Defs.Count) ? f.Defs[k + 1].HeadIdx : n;
            for (int i = d.HeadIdx; i < d.EndIdx; i++) { defOf[i] = k; }
            // 論理行
            int idx = d.HeadIdx + 1;
            while (idx < d.EndIdx)
            {
                LL ll = new LL();
                ll.Idx = idx;
                string t = f.Lines[idx].TrimEnd('\r');
                idx++;
                while (idx < d.EndIdx && (f.DepthAt[idx] > 0 || EndsWithPhi(t)))
                {
                    t = t + "\n" + f.Lines[idx].TrimEnd('\r');
                    idx++;
                }
                ll.Text = t;
                d.Body.Add(ll);
            }
        }

        // 括弧
        List<Node> sorted = new List<Node>(nodes);
        sorted.Sort(delegate(Node a, Node b) { return a.Start.CompareTo(b.Start); });
        List<Call> stack = new List<Call>();
        foreach (Node nd in sorted)
        {
            Call c = new Call();
            c.F = f; c.Start = nd.Start; c.End = nd.End;
            c.Line = LineOf(f.LineStarts, nd.Start);
            c.Body = text.Substring(nd.Start + 1, nd.End - nd.Start - 1);
            c.Fn = FuncName(c.Body);
            c.Func = c.Fn.Length > 0 && c.Fn.Length < c.Body.Length && IsDelim(c.Body[c.Fn.Length]) && BUILTIN.Contains(c.Fn);
            if (c.Func)
            {
                c.Args = SplitArgs(c.Body, c.Fn);
                c.Delim = c.Body[c.Fn.Length];
            }
            while (stack.Count > 0 && stack[stack.Count - 1].End < c.Start) { stack.RemoveAt(stack.Count - 1); }
            c.Parent = stack.Count > 0 ? stack[stack.Count - 1] : null;
            stack.Add(c);
            int li = c.Line - 1;
            if (li >= 0 && li < n && defOf[li] >= 0) { c.D = f.Defs[defOf[li]]; c.D.Calls.Add(c); }
            f.Calls.Add(c);
        }
        return f;
    }

    static void AddAssign(string file, int line, Def d, FileData f, string name, string kind, string val)
    {
        Assign a = new Assign();
        a.File = file; a.Line = line; a.D = d; a.F = f; a.Name = name; a.Kind = kind; a.Val = val;
        a.Dyn = name.IndexOf('（') >= 0 || kind == "prefix";
        assigns.Add(a);
        if (a.Dyn) { assignDyn.Add(a); return; }
        List<Assign> l;
        if (!assignBy.TryGetValue(name, out l)) { l = new List<Assign>(); assignBy[name] = l; }
        l.Add(a);
    }

    static void AddRead(string name)
    {
        if (name.IndexOf('（') >= 0)
        {
            string[] p = PatternOf(name);
            if (p != null) { readPat.Add(p); }
            return;
        }
        readNames.Add(name);
    }

    static void AddRef(string kind, string target, int args, FileData f, int line, Def d)
    {
        RefInfo r = new RefInfo();
        r.Kind = kind; r.Target = target; r.Args = args; r.F = f; r.Line = line; r.D = d;
        refs.Add(r);
    }

    static string StaticName(string s)
    {
        string t = s.Trim();
        return (t.Length > 0 && t.IndexOf('（') < 0) ? t : null;
    }

    static void BuildModel(string dir, string confText)
    {
        foreach (FileData f in fdata)
        {
            foreach (Def d in f.Defs)
            {
                List<Def> l;
                if (!defIdx.TryGetValue(d.Name, out l)) { l = new List<Def>(); defIdx[d.Name] = l; }
                l.Add(d);
                allDefs.Add(d);
            }
        }

        foreach (FileData f in fdata)
        {
            foreach (Def d in f.Defs)
            {
                foreach (LL ll in d.Body)
                {
                    string t = ll.Text;
                    if (t.Length == 0) { continue; }
                    int line = ll.Idx + 1;
                    char h = t[0];
                    if (h == '＄')
                    {
                        Match m = ASSIGN2.Match(t);
                        if (m.Success && m.Groups[1].Value.Trim().Length > 0)
                        {
                            AddAssign(f.Name, line, d, f, m.Groups[1].Value.Trim(), m.Groups[2].Value[0] == '\t' ? "tab" : "eq", m.Groups[3].Value);
                        }
                    }
                    else if (h == '＞')
                    {
                        string[] cols = t.Split('\t');
                        string nm = StaticName(cols[0].Substring(1));
                        AddRef("jump", nm, 0, f, line, d);
                    }
                    else if (h == '≫')
                    {
                        AddRef("search", null, 0, f, line, d);
                    }
                    else if (h == '＿')
                    {
                        string[] cols = t.Split('\t');
                        string id = cols.Length >= 2 && cols[1].Trim().Length > 0 ? cols[1] : cols[0].Substring(1);
                        int args = 0;
                        for (int c = 2; c < cols.Length; c++) { if (cols[c].Length > 0) { args++; } }
                        AddRef("choice", StaticName(id), args, f, line, d);
                    }
                    // \q[文字,ID,引数…] と \__q[ID,引数…]
                    foreach (Match q in Regex.Matches(t, @"\\(__q|q)\[([^\[\]]*)\]"))
                    {
                        string inner = q.Groups[2].Value;
                        if (inner.IndexOf('（') >= 0 && inner.IndexOf(',') < 0) { continue; }
                        string[] parts = SplitTop(inner);
                        int idPos = q.Groups[1].Value == "q" ? 1 : 0;
                        if (parts.Length <= idPos) { continue; }
                        AddRef("q", StaticName(parts[idPos]), parts.Length - idPos - 1, f, LineOfLL(f, ll, q.Index), d);
                    }
                }
            }

            foreach (Call c in f.Calls)
            {
                if (c.Func)
                {
                    string a0 = c.Args.Count > 0 ? c.Args[0] : "";
                    switch (c.Fn)
                    {
                        case "set":
                            if (a0.Trim().Length > 0)
                            {
                                string[] rest = new string[Math.Max(0, c.Args.Count - 1)];
                                for (int i = 1; i < c.Args.Count; i++) { rest[i - 1] = c.Args[i]; }
                                AddAssign(f.Name, c.Line, c.D, f, a0.Trim(), "set", string.Join(c.Delim.ToString(), rest));
                            }
                            break;
                        case "split_to":
                            if (a0.Trim().Length > 0) { AddAssign(f.Name, c.Line, c.D, f, a0.Trim(), "prefix", ""); }
                            break;
                        case "call":
                            AddRef("call", StaticName(a0), Math.Max(0, c.Args.Count - 1), f, c.Line, c.D);
                            break;
                        case "loop":
                            AddRef("loop", StaticName(a0), 0, f, c.Line, c.D);
                            if (StaticName(a0) != null) { readNames.Add(a0.Trim() + "カウンタ"); }
                            break;
                        case "vncall":
                            AddRef("vncall", c.Args.Count > 0 ? StaticName(c.Args[0]) : null, Math.Max(0, c.Args.Count - 1), f, c.Line, c.D);
                            for (int i = 1; i < c.Args.Count; i++) { AddRead(c.Args[i].Trim()); }
                            break;
                        case "変数の一括削除":
                        case "変数の一括コピー":
                        case "変数の列挙":
                            for (int i = 0; i < c.Args.Count; i++) { readPat.Add(new string[] { c.Args[i].Trim(), "" }); }
                            break;
                    }
                    continue;
                }
                // 括弧の中が名前だけのもの（変数・単語群・文の読み出し）
                string body = c.Body;
                Match mk = Regex.Match(body, @"^(文|単語群|変数)「(.*)」(の存在|の数|か０|か空文字列|の重複回避枯渇)$");
                if (mk.Success) { AddRead(mk.Groups[2].Value); continue; }
                AddRead(body);
            }
        }

        // φ（名前） と書いて文字として見せている名前は、読まれているものとして数える
        foreach (FileData f in fdata)
        {
            foreach (Match m in Regex.Matches(f.Text, "\uE000([^（）\uE000-\uE003\n]+)）")) { readNames.Add(m.Groups[1].Value); }
        }

        foreach (FileData f in fdata)
        {
            foreach (Match m in Regex.Matches(f.Text, @"[(（]([^()（）\n]{1,40}?)[)）]")) { mentionKeys.Add(NormKey(m.Groups[1].Value)); }
            foreach (Match m in Regex.Matches(f.Text, @"変数[「""'“]([^「」""'“”]+)[」""'”]の存在")) { mentionKeys.Add(NormKey(m.Groups[1].Value)); }
        }

        // satori_conf.txt の代入は初期値として数える
        if (confText != null)
        {
            foreach (string l in confText.Replace("\r\n", "\n").Split('\n'))
            {
                if (l.Length == 0 || l[0] != '＄') { continue; }
                Match m = ASSIGN2.Match(l);
                if (m.Success && m.Groups[1].Value.Trim().Length > 0)
                {
                    AddAssign("satori_conf.txt", 0, null, null, m.Groups[1].Value.Trim(), m.Groups[2].Value[0] == '\t' ? "conf-tab" : "conf-eq", m.Groups[3].Value);
                }
            }
        }

        hasChars = File.Exists(Path.Combine(dir, "characters.ini"));
    }

    // 角括弧の中身を、括弧の外のカンマと 0x01 で分ける
    static string[] SplitTop(string s)
    {
        List<string> parts = new List<string>();
        StringBuilder cur = new StringBuilder();
        int depth = 0;
        foreach (char c in s)
        {
            if (c == '（') { depth++; }
            else if (c == '）') { depth--; }
            if (depth == 0 && (c == ',' || c == (char)1)) { parts.Add(cur.ToString()); cur = new StringBuilder(); continue; }
            cur.Append(c);
        }
        parts.Add(cur.ToString());
        return parts.ToArray();
    }

    // 論理行の中の位置から、物理行の番号（1 から）を求める
    static int LineOfLL(FileData f, LL ll, int index)
    {
        int line = ll.Idx + 1;
        for (int i = 0; i < index && i < ll.Text.Length; i++) { if (ll.Text[i] == '\n') { line++; } }
        return line;
    }

    // -----------------------------------------------------------------------
    // 式の読み取り。括弧の中は引数に分けるときと同じく、深さで数える
    // -----------------------------------------------------------------------

    class Sk
    {
        public string S;                       // 最上位の （…） を § に置き換えた式（空白は残す）
        public List<string> G = new List<string>();   // § の中身（括弧は含まない）
    }

    static Sk Skeleton(string s)
    {
        Sk r = new Sk();
        StringBuilder sb = new StringBuilder();
        int depth = 0, st = 0;
        for (int i = 0; i < s.Length; i++)
        {
            char c = s[i];
            if (c == '\n' || c == '\r' || c == '\t') { continue; }
            if (c == '（')
            {
                if (depth == 0) { st = i; }
                depth++;
                continue;
            }
            if (c == '）' && depth > 0)
            {
                depth--;
                if (depth == 0) { sb.Append('§'); r.G.Add(s.Substring(st + 1, i - st - 1)); }
                continue;
            }
            if (depth == 0) { sb.Append(c); }
        }
        r.S = sb.ToString();
        return r;
    }

    // 比較・論理の演算子に使う字を半角にそろえる。その他の字はそのまま
    static char OpChar(char c)
    {
        switch (c)
        {
            case '＝': return '=';
            case '！': return '!';
            case '＜': return '<';
            case '＞': return '>';
            case '＆': return '&';
            case '｜': return '|';
            case '～': return '~';
        }
        return c;
    }

    static bool IsOpChar(char c)
    {
        char n = OpChar(c);
        return n == '=' || n == '!' || n == '<' || n == '>' || n == '&' || n == '|' || c == '≧' || c == '≦' || c == '≠';
    }

    static readonly string[] OP_TOKENS = { "==", "!=", ">=", "<=", "=~", "!~", "&&", "||", "<", ">", "!" };

    class Cond
    {
        public List<string> Operands = new List<string>();   // 前後の空白を除いた式の断片
        public List<string> Ops = new List<string>();        // Operands[i] と Operands[i+1] の間。里々に無い形は「?」
        public List<string> Bad = new List<string>();        // 里々に無い演算子
        public Sk K;
    }

    // 演算子の字の並びを、里々の演算子に分ける。分けられなければ null
    static List<string> Decompose(string r)
    {
        List<string> res = new List<string>();
        int p = 0;
        while (p < r.Length)
        {
            string hit = null;
            foreach (string t in OP_TOKENS)
            {
                if (string.CompareOrdinal(r, p, t, 0, t.Length) == 0 && (hit == null || t.Length > hit.Length)) { hit = t; }
            }
            if (hit == null) { return null; }
            res.Add(hit);
            p += hit.Length;
        }
        return res;
    }

    static Cond ParseCond(string expr)
    {
        Cond c = new Cond();
        c.K = Skeleton(expr);
        string s = c.K.S;
        StringBuilder cur = new StringBuilder();
        int i = 0;
        while (i < s.Length)
        {
            char ch = s[i];
            if (!IsOpChar(ch))
            {
                cur.Append(ch); i++; continue;
            }
            int j = i;
            StringBuilder run = new StringBuilder();
            while (j < s.Length && (IsOpChar(s[j]) || (OpChar(s[j]) == '~' && run.Length > 0 && (run[run.Length - 1] == '=' || run[run.Length - 1] == '!'))))
            {
                if (s[j] == '≧' || s[j] == '≦' || s[j] == '≠') { run.Append(s[j]); }
                else { run.Append(OpChar(s[j])); }
                j++;
            }
            string r = run.ToString();
            List<string> toks = Decompose(r);
            if (toks == null)
            {
                c.Bad.Add(r);
                c.Operands.Add(cur.ToString().Trim());
                c.Ops.Add("?");
                cur = new StringBuilder();
            }
            else
            {
                foreach (string t in toks)
                {
                    if (t == "!") { cur.Append('!'); continue; }
                    c.Operands.Add(cur.ToString().Trim());
                    c.Ops.Add(t);
                    cur = new StringBuilder();
                }
            }
            i = j;
        }
        c.Operands.Add(cur.ToString().Trim());
        return c;
    }

    // 条件式の中の § が、全体で何番目の グループ かを求めるため、断片ごとに § の数を数えて並べる
    static List<List<string>> OperandGroups(Cond c)
    {
        List<List<string>> res = new List<List<string>>();
        int gi = 0;
        // 演算子の字を挟んでも § の出現順は変わらないので、断片の § の数だけ順に割り当てる
        foreach (string o in c.Operands)
        {
            List<string> gs = new List<string>();
            foreach (char ch in o) { if (ch == '§') { if (gi < c.K.G.Count) { gs.Add(c.K.G[gi]); } gi++; } }
            res.Add(gs);
        }
        return res;
    }

    // 条件を評価する場所
    class Site
    {
        public FileData F;
        public int Line;
        public string Expr;
        public string Kind;
        public Def D;
    }

    static List<Site> sites = new List<Site>();

    static void AddSite(FileData f, int line, string expr, string kind, Def d)
    {
        if (expr == null || expr.Trim().Length == 0) { return; }
        Site s = new Site();
        s.F = f; s.Line = line; s.Expr = expr; s.Kind = kind; s.D = d;
        sites.Add(s);
    }

    static void BuildSites()
    {
        foreach (FileData f in fdata)
        {
            foreach (Def d in f.Defs)
            {
                if (d.Cond != null) { AddSite(f, d.HeadIdx + 1, d.Cond, "head", d); }
                foreach (LL ll in d.Body)
                {
                    if (ll.Text.Length > 0 && ll.Text[0] == '＞')
                    {
                        string[] cols = ll.Text.Split('\t');
                        if (cols.Length >= 2) { AddSite(f, ll.Idx + 1, cols[1], "jump", d); }
                    }
                }
            }
            foreach (Call c in f.Calls)
            {
                if (!c.Func) { continue; }
                List<string> a = c.Args;
                switch (c.Fn)
                {
                    case "when":
                    case "if":
                    case "unless":
                    case "while":
                        if (a.Count > 0) { AddSite(f, c.Line, a[0], c.Fn, c.D); }
                        break;
                    case "iflist":
                        for (int i = 0; i + 1 < a.Count; i += 2) { AddSite(f, c.Line, a[i], c.Fn, c.D); }
                        break;
                    case "whenlist":
                        for (int i = 1; i + 1 < a.Count; i += 2) { AddSite(f, c.Line, a[0] + a[i], c.Fn, c.D); }
                        break;
                }
            }
        }
    }

    static readonly Regex DECIMAL = new Regex(@"(?<![\p{L}0-9０-９.．_])[0-9０-９]+[.．][0-9０-９]+(?![\p{L}0-9０-９_]|[.．][0-9０-９])");

    static bool HasArith(string s)
    {
        foreach (char ch in s) { if ("+-*/%＋－×÷％／".IndexOf(ch) >= 0) { return true; } }
        return false;
    }

    // 数として読める文字列（符号・全角を含む）
    static bool IsNumLiteral(string s)
    {
        return Regex.IsMatch(FullToHalfDigits(s.Trim()), @"^[+-]?[0-9]+$");
    }

    // 64bit 符号付き整数に入らない数字の並びか
    static bool OverInt(string digits, string limit)
    {
        string d = FullToHalfDigits(digits).TrimStart('0');
        if (d.Length != limit.Length) { return d.Length > limit.Length; }
        return string.CompareOrdinal(d, limit) > 0;
    }

    // -----------------------------------------------------------------------
    // 辞書全体を見る検査。番号は、同じ行への同じ報告を1件にまとめるための通し番号
    // -----------------------------------------------------------------------

    static bool IsTalkHead(char h)
    {
        return h == '＄' || h == '＞' || h == '＿' || h == '≫' || h == '→' || h == '＊' || h == '＠';
    }

    static readonly HashSet<string> PROC = new HashSet<string>(new string[] { "nop", "set", "単語の追加", "追加単語の削除", "追加単語の全削除" });

    // 行全体が、値を返さない処理の括弧だけでできているか
    static bool ProcOnly(string t)
    {
        int i = 0, count = 0;
        while (true)
        {
            while (i < t.Length && (IsSpace(t[i]) || t[i] == '\n' || t[i] == '\r')) { i++; }
            if (i >= t.Length) { break; }
            if (t[i] != '（') { return false; }
            int depth = 0, j = i;
            for (; j < t.Length; j++)
            {
                if (t[j] == '（') { depth++; }
                else if (t[j] == '）') { depth--; if (depth == 0) { break; } }
            }
            if (j >= t.Length) { return false; }
            string fn = FuncName(t.Substring(i + 1, j - i - 1));
            if (!PROC.Contains(fn)) { return false; }
            count++;
            i = j + 1;
        }
        return count > 0;
    }

    // 括弧の外か。位置 idx より前の（ ）を数える
    static int DepthBefore(string t, int idx)
    {
        int d = 0;
        for (int i = 0; i < idx && i < t.Length; i++)
        {
            if (t[i] == '（') { d++; }
            else if (t[i] == '）' && d > 0) { d--; }
        }
        return d;
    }

    // 角括弧の中か
    static bool InBracket(string t, int idx)
    {
        int d = 0;
        for (int i = 0; i < idx && i < t.Length; i++)
        {
            if (t[i] == '[') { d++; }
            else if (t[i] == ']' && d > 0) { d--; }
        }
        return d > 0;
    }

    static bool IsKnownName(string name)
    {
        if (name.Length == 0 || Regex.IsMatch(name, @"^[0-9０-９]+$")) { return false; }
        if (defIdx.ContainsKey(name) || assignBy.ContainsKey(name) || IsSpecialVar(name)) { return true; }
        if (REF_NAME.IsMatch(name) || FULLWIDTH_NAME.IsMatch(name)) { return true; }
        if (Regex.IsMatch(name, @"^乱数[-0-9０-９]+[～〜][-0-9０-９]+$")) { return true; }
        return name == "現在曜日" || name == "Status" || name == "選択ＩＤ" || name == "選択ラベル" || name == "選択番号" || name == "ID";
    }

    // 1 行頭が半角の記号なら、全角の記号を返す
    static string HalfHead(string file, int line, string t)
    {
        string full = null;
        char h = t[0];
        if (h == '*') { full = "＊"; }
        else if (h == '@') { full = "＠"; }
        else if (h == '$') { full = "＄"; }
        else if (h == '>') { full = (t.Length > 1 && t[1] == '>') ? "≫" : "＞"; }
        else if (h == '_') { full = "＿"; }
        else if (h == ':') { full = "："; }
        else if (h == '#') { full = "＃"; }
        if (full != null)
        {
            Rep(1, file, line, "warning", "行頭が半角の「" + (full == "≫" ? ">>" : h.ToString()) + "」です。行頭の記号は全角だけが働くので、記号にならず文字として扱われます。"
                + "「" + full + "」にするつもりなら直します。文字として見せるなら、このままで構いません。");
        }
        return full;
    }

    static void CheckSymbols()
    {
        HashSet<string> talks = new HashSet<string>();
        foreach (Def d in allDefs) { if (d.Kind == '＊') { talks.Add(d.Name); } }

        foreach (FileData f in fdata)
        {
            int firstDef = f.Defs.Count > 0 ? f.Defs[0].HeadIdx : f.Lines.Length;
            for (int i = 0; i < firstDef; i++)
            {
                if (f.Lines[i].Length > 0 && f.DepthAt[i] == 0) { HalfHead(f.Name, i + 1, f.Lines[i]); }
            }
            foreach (Def d in f.Defs)
            {
                foreach (LL ll in d.Body)
                {
                    string t = ll.Text;
                    if (t.Length == 0) { continue; }
                    int line = ll.Idx + 1;
                    char h = t[0];

                    // 1 行頭の半角記号
                    string full = HalfHead(f.Name, line, t);

                    // 2 行の途中の半角 #
                    if (!IsTalkHead(h) && full == null)
                    {
                        for (int i = 1; i < t.Length; i++)
                        {
                            if (t[i] != '#') { continue; }
                            char prev = t[i - 1];
                            if ((prev < 128 && char.IsLetterOrDigit(prev)) || prev == '/') { continue; }
                            if (InBracket(t, i) || DepthBefore(t, i) > 0) { continue; }
                            if (Regex.IsMatch(t.Substring(i), @"^#([0-9A-Fa-f]{6}|[0-9])")) { continue; }
                            Rep(2, f.Name, LineOfLL(f, ll, i), "warning", "セリフの途中の半角「#」は、コメントになりません。後ろまで表示されます。"
                                + "コメントにするなら全角の「＃」にします。「#」を文字として見せるなら、このままで構いません。");
                            break;
                        }
                    }

                    // 3 半角の ()
                    foreach (Match m in Regex.Matches(t, @"\(([^()（）\s,、，､]{1,30})\)"))
                    {
                        if (IsKnownName(m.Groups[1].Value))
                        {
                            Rep(3, f.Name, LineOfLL(f, ll, m.Index), "warning", "「(" + m.Groups[1].Value + ")」は半角の括弧です。里々が展開するのは全角の「（）」だけなので、展開されず文字として表示されます。"
                                + "展開するなら「（" + m.Groups[1].Value + "）」にします。文字として見せるなら、このままで構いません。");
                            break;
                        }
                    }
                    foreach (Match m in Regex.Matches(t, @"\(([A-Za-z_0-9]+)[,、，､]"))
                    {
                        if (BUILTIN.Contains(m.Groups[1].Value))
                        {
                            Rep(3, f.Name, LineOfLL(f, ll, m.Index), "warning", "「(" + m.Groups[1].Value + ",…)」は半角の括弧です。里々が展開するのは全角の「（）」だけなので、関数として働きません。"
                                + "展開するなら全角の括弧にします。文字として見せるなら、このままで構いません。");
                            break;
                        }
                    }

                    // 7 \（
                    for (int i = 1; i < t.Length; i++)
                    {
                        if (t[i] != '（' || t[i - 1] != '\\') { continue; }
                        if (i >= 2 && (t[i - 2] == '\\' || (t[i - 2] < 128 && char.IsLetterOrDigit(t[i - 2])))) { continue; }
                        if (DepthBefore(t, i - 1) > 0) { continue; }
                        Rep(7, f.Name, LineOfLL(f, ll, i), "warning", "「\\（」では展開が止まりません。「（…）」は展開され、「\\」だけが残ります。展開を止めるのは「φ」だけで、「φ（」と書きます。"
                            + "「\\」を文字として出すなど、狙って書いたならそのままで構いません。");
                        break;
                    }

                    // 9 行の途中の ＞ ＿
                    if (d.Kind == '＊' && !IsTalkHead(h))
                    {
                        for (int i = 1; i < t.Length; i++)
                        {
                            if (t[i] != '＞' && t[i] != '＿') { continue; }
                            if (DepthBefore(t, i) > 0) { continue; }
                            int e = i + 1;
                            while (e < t.Length && t[e] != '＞' && t[e] != '＿' && t[e] != '\t' && t[e] != '\n') { e++; }
                            string nm = t.Substring(i + 1, e - i - 1).Trim();
                            if (nm.Length > 0 && talks.Contains(nm))
                            {
                                Rep(9, f.Name, LineOfLL(f, ll, i), "warning", "行の途中の「" + t[i] + "」は、" + (t[i] == '＞' ? "ジャンプ" : "選択肢") + "になりません。行頭でだけ働くので、「" + nm
                                    + "」は文字として表示されます。" + (t[i] == '＞' ? "移動するなら行を分けて「＞" : "選択肢にするなら行を分けて「＿") + nm + "」と書きます。文字として見せるなら、このままで構いません。");
                                break;
                            }
                        }
                    }

                    if (d.Kind == '＊')
                    {
                        // 10 数字にはさまれた ：
                        Match m10 = Regex.Match(t, @"[0-9０-９]：[0-9０-９]");
                        if (m10.Success)
                        {
                            Rep(10, f.Name, LineOfLL(f, ll, m10.Index), "warning", "数字にはさまれた全角の「：」は、時刻の区切りではなく話者の切り替えになります。時刻なら半角の「:」にします。話者を切り替えるつもりなら、このままで構いません。");
                        }

                        // 11 名前付きの ：
                        int colon = t.IndexOf('：');
                        if (!hasChars && colon >= 1 && colon <= 8)
                        {
                            string name = t.Substring(0, colon);
                            bool ok = true;
                            foreach (char ch in name) { if (!char.IsLetterOrDigit(ch)) { ok = false; break; } }
                            if (ok && name.IndexOf('φ') < 0 && !Regex.IsMatch(name, @"^[0-9０-９]+$"))
                            {
                                Rep(11, f.Name, line, "warning", "「" + name + "：」は、characters.ini が無いので名前として働きません。「：」と同じ話者の切り替えになり、「" + name
                                    + "」は表示されません。名前で切り替えたいなら characters.ini を用意します。「：」だけで足りるなら「：」にします。");
                            }
                        }
                    }
                }
            }

            // 4 5 6 括弧の中身
            foreach (Call c in f.Calls)
            {
                string body = c.Body;
                if (c.Fn.Length > 0 && c.Fn.Length < body.Length && IsDelim(body[c.Fn.Length]) && !c.Func)
                {
                    string norm = c.Fn.Normalize(NormalizationForm.FormKC).ToLowerInvariant();
                    if (norm != c.Fn && BUILTIN.Contains(norm) && !defIdx.ContainsKey(c.Fn) && !assignBy.ContainsKey(c.Fn))
                    {
                        Rep(4, f.Name, c.Line, "error", "関数名「" + c.Fn + "」は、半角の小文字でないので関数として働きません。「（" + c.Fn + "…）」が文字のまま残ります。「" + norm + "」にします。");
                    }
                }
                if (c.Func) { continue; }
                Match m5 = Regex.Match(body, @"^(変数|文|単語群)(?!「)(.+)の存在$");
                if (m5.Success && !IsKnownName(body) && body.IndexOf('（') < 0)
                {
                    Rep(5, f.Name, c.Line, "error", "「（" + body + "）」は存在の確認として働きません。名前を全角の「」で囲んだ形でないと、エラーも出ずに、文字のまま残ります。「（"
                        + m5.Groups[1].Value + "「" + m5.Groups[2].Value.Trim('"', '\'', '“', '”') + "」の存在）」にします。");
                }
                Match m6 = Regex.Match(body, @"^(サーフェス|前回終了時サーフェス|ウィンドウハンドル)([０-９]+)$");
                if (m6.Success && !IsKnownName(body))
                {
                    Rep(6, f.Name, c.Line, "error", "「（" + body + "）」は、番号が全角なので組み込みの名前として読まれず、文字のまま残ります。この名前の番号は半角の「"
                        + FullToHalfDigits(m6.Groups[2].Value) + "」にします。");
                }
            }
        }
    }

    // 8 最初の定義より前の行、15 の前に報告する検査（14 16 17 18 19）、12 13
    static void CheckLayout()
    {
        foreach (FileData f in fdata)
        {
            // 8 最初の ＊ ＠ より前
            int first = f.Defs.Count > 0 ? f.Defs[0].HeadIdx : f.Lines.Length;
            for (int i = 0; i < first; i++)
            {
                if (f.Lines[i].Trim().Length == 0) { continue; }
                if (Claimed(f.Name, i + 1, 1)) { break; }
                Rep(8, f.Name, i + 1, "error", "最初の「＊」「＠」の行より前にある行は、里々が読まずに無視します。ここに書いた「" + Visible(f.Lines[i].Trim().Length > 12 ? f.Lines[i].Trim().Substring(0, 12) + "…" : f.Lines[i].Trim())
                    + "」は実行されません。＊OnSatoriBoot などの定義の中に書きます。");
                break;
            }

            // 17 行末の φ の後ろの空白
            for (int i = 0; i < f.Lines.Length; i++)
            {
                if (Regex.IsMatch(f.Lines[i].TrimEnd('\r'), @"φ[ 　\t]+$"))
                {
                    Rep(17, f.Name, i + 1, "error", "行末の「φ」の後ろに空白があります。次の行とつながるのは、「φ」が行の最後にあるときだけです。空白を消します。");
                }
            }

            foreach (Def d in f.Defs)
            {
                int procCount = 0;
                if (d.Kind == '＠')
                {
                    foreach (LL ll in d.Body) { if (ProcOnly(ll.Text)) { procCount++; } }
                }
                for (int k = 0; k < d.Body.Count; k++)
                {
                    LL ll = d.Body[k];
                    string t = ll.Text;
                    if (t.Length == 0) { continue; }
                    int line = ll.Idx + 1;
                    char h = t[0];

                    // 12 ＠ の行頭記号
                    if (d.Kind == '＠' && (h == '：' || h == '＞' || h == '＿'))
                    {
                        Rep(12, f.Name, line, "warning", "＠ の中の行頭の「" + h + "」は働かず、文字として表示されます（＠ では行頭の記号と「：」は無効です）。"
                            + (h == '：' ? "候補の文字だけを書きます。" : h == '＞' ? "別の名前を呼ぶなら「（名前）」にします。" : "選択肢にするなら「\\q[表示,ID]」にします。") + "文字として見せるなら、このままで構いません。");
                    }

                    // 13 14 処理だけの行
                    if (ProcOnly(t))
                    {
                        if (d.Kind == '＠' && procCount >= 2)
                        {
                            Rep(13, f.Name, line, "warning", "＠ は1行しか実行されません。処理だけの行が " + procCount + " 行あるので、選ばれた1行以外の処理は実行されません。"
                                + "全部実行するなら、1つの「（nop,…）」の中にまとめます。");
                        }
                        else if (d.Kind == '＊')
                        {
                            Rep(14, f.Name, line, "warning", "＊ の中に、処理だけの行が裸で書かれています。本文の1行と数えられて、応答に「\\1」と改行が混ざります。"
                                + "「＄_捨て<TAB>（nop,…）」の形にします。混ぜるつもりなら、このままで構いません。");
                        }
                    }

                    // 18 無条件の ＞ の後ろ
                    if (h == '＞')
                    {
                        string[] cols = t.Split('\t');
                        string nm = cols[0].Substring(1).Trim();
                        string cond = cols.Length >= 2 ? cols[1].Trim() : "";
                        if (cond.Length == 0 && nm.Length > 0 && nm.IndexOf('（') < 0 && HasDefKind(nm, '＊'))
                        {
                            for (int j = k + 1; j < d.Body.Count; j++)
                            {
                                if (d.Body[j].Text.Trim().Length == 0) { continue; }
                                Rep(18, f.Name, d.Body[j].Idx + 1, "error", "この行の前の「＞" + nm + "」は条件が無いので必ず移動し、この行は実行されません。この行のセリフは、移動先の「＊" + nm + "」に書きます。");
                                break;
                            }
                        }

                        // 19 ＞ の列
                        Cond pc = ParseCond(cols[0].Substring(1));
                        bool condLike = false;
                        foreach (string op in pc.Ops) { if (op != "&&" && op != "||") { condLike = true; } }
                        bool three = cols.Length >= 3 && cols[1].Trim().Length > 0 && cols[2].Trim().Length > 0;
                        if ((condLike && cols.Length >= 2) || three)
                        {
                            Rep(19, f.Name, line, "error", condLike
                                ? "「＞」の1列目は移動先の名前で、条件は2列目です。1列目に条件式が書かれているので、条件式が名前として扱われ、移動できません。「＞移動先<TAB>条件」の順にします。"
                                : "「＞」の列は「＞移動先<TAB>条件」の2つだけです。3列目は読まれません。偽のときの行き先は、別の「＞」の行に書きます。");
                        }
                    }
                }

                // 16 採用条件が次の行
                if (d.Kind == '＊' && d.HeadIdx + 1 < d.EndIdx)
                {
                    string nl = f.Lines[d.HeadIdx + 1].TrimEnd('\r').Trim();
                    if (nl.Length > 0 && nl[0] == '（')
                    {
                        Cond c = ParseCond(nl);
                        bool cmp = false;
                        foreach (string op in c.Ops) { if (op != "&&" && op != "||" && op != "?") { cmp = true; } }
                        if (cmp && c.K.G.Count > 0 && Regex.IsMatch(Regex.Replace(c.K.S, @"[§\s0-9０-９=!<>~＝！＜＞～&|＆｜()+\-*/%＋－×÷％]", ""), "^$"))
                        {
                            Rep(16, f.Name, d.HeadIdx + 2, "error", "採用条件は、定義名の行の後ろにタブで区切って書きます。次の行に書くと、条件ではなく本文の1行になり、定義の条件は無いものとして選ばれます。「"
                                + Visible(d.Kind + d.Name) + "<TAB>" + Visible(nl.Length > 20 ? nl.Substring(0, 20) + "…" : nl) + "」の形にします。");
                        }
                    }
                }

                // 15 最初のセリフに ： が無い
                // 展開や call で使う ＊ と、SSP がリソースとして読む名前（homeurl、sakura.portalsites など、英小文字の名前）は、セリフではなく文字列を返す
                if (d.Kind == '＊' && !Regex.IsMatch(d.Name, @"^[a-z][a-z0-9._]*$") && !readNames.Contains(d.Name) && !IsCalled(d.Name))
                {
                    foreach (LL ll in d.Body)
                    {
                        string t = ll.Text;
                        if (t.Trim().Length == 0) { continue; }
                        char h = t[0];
                        if (h == '＄' || h == '＞' || h == '＿' || h == '≫' || h == '→') { continue; }
                        int line = ll.Idx + 1;
                        string lead = t.TrimStart(' ', '　');
                        if (lead.Length > 0 && IsTalkHead(lead[0])) { break; }
                        if (h != '：' && h != '\\' && h != '（' && h != '[' && !IsTalkHead(h) && !Claimed(f.Name, line, 1, 11, 14, 16))
                        {
                            int colon = t.IndexOf('：');
                            bool named = false;
                            if (colon >= 1 && colon <= 8)
                            {
                                named = true;
                                foreach (char ch in t.Substring(0, colon)) { if (!char.IsLetterOrDigit(ch)) { named = false; } }
                            }
                            if (!named)
                            {
                                Rep(15, f.Name, line, "warning", "＊ の本文は、里々が先頭に相方側（\\1）を付けて始めます。最初のセリフに「：」も「\\0」も無いので、本体側ではなく相方側が話します。"
                                    + "本体側が話すなら、行頭に「：」を付けます。相方側に話させるなら、このままで構いません。");
                            }
                        }
                        break;
                    }
                }
            }
        }
    }

    // 20-26 名前と代入
    static void CheckNames()
    {
        foreach (Def d in allDefs)
        {
            if (d.Kind == '＠' && RESERVED_NAME.IsMatch(d.Name))
            {
                Rep(20, d.F.Name, d.HeadIdx + 1, "warning", "＠ の名前「" + d.Name + "」は、里々が使う名前の形です。（" + d.Name
                    + "）が単語群として読まれず、サーフェスの指定や参照値になります。別の名前にします。");
            }
        }

        foreach (Assign a in assigns)
        {
            if (a.F == null || a.Dyn || (a.Kind != "tab" && a.Kind != "eq" && a.Kind != "set")) { continue; }
            string name = a.Name;
            if (RESERVED_NAME.IsMatch(name))
            {
                Rep(20, a.File, a.Line, "warning", "変数の名前「" + name + "」は、里々が使う名前の形です。（" + name
                    + "）は参照値などとして読まれるので、この変数は読めません。別の名前にします。里々の値を書き換えるつもりなら、このままで構いません。");
                continue;
            }

            // 42 ＄回数＋＝１
            if (a.Kind == "eq" && name.Length > 1 && "＋－×÷％+-*/%".IndexOf(name[name.Length - 1]) >= 0 && a.D != null)
            {
                Rep(42, a.File, a.Line, "error", "里々に「＋＝」のような代入はありません。「" + name + "」という名前の変数に代入されるだけで、「"
                    + name.Substring(0, name.Length - 1) + "」は増えません。「＄" + name.Substring(0, name.Length - 1) + "＝（" + name.Substring(0, name.Length - 1) + "）＋…」の形にします。");
                continue;
            }

            // 22 読まれない変数（＄ の行だけ。set の対象は、ほかの仕組みが読むことがある）
            if (a.Kind == "set") { continue; }
            if (name.StartsWith("_", StringComparison.Ordinal) || IsSpecialVar(name) || IsRead(name) || IsMentioned(name)) { continue; }
            if (name.IndexOf('「') >= 0 || HasDefKind(name, '＊') || HasDefKind(name, '＠')) { continue; }
            Rep(22, a.File, a.Line, "warning", "変数「" + name + "」は、辞書のどこからも読まれず、里々の特殊変数の名前でもありません。代入しても何も起きません。"
                + "特殊変数の名前の書き間違いでないかを確かめます。外から読むなど、狙って書いたならそのままで構いません。");
        }

        // 23 存在確認の種類
        foreach (FileData f in fdata)
        {
            foreach (Call c in f.Calls)
            {
                if (c.Func) { continue; }
                Match m = Regex.Match(c.Body, @"^(文|単語群|変数)「([^「」（）]+)」の存在$");
                if (!m.Success) { continue; }
                string kind = m.Groups[1].Value, nm = m.Groups[2].Value;
                bool isTalk = HasDefKind(nm, '＊'), isWords = HasDefKind(nm, '＠');
                bool isVar = assignBy.ContainsKey(nm) || DynAssignMayHit(nm) || IsSpecialVar(nm);
                if (!isTalk && !isWords && !isVar) { continue; }
                bool match = (kind == "文" && isTalk) || (kind == "単語群" && isWords) || (kind == "変数" && isVar);
                if (match) { continue; }
                List<string> kinds = new List<string>();
                if (isTalk) { kinds.Add("文"); }
                if (isWords) { kinds.Add("単語群"); }
                if (isVar) { kinds.Add("変数"); }
                Rep(23, f.Name, c.Line, "error", "「" + nm + "」は " + string.Join("・", kinds.ToArray()) + " として定義されていて、" + kind + " としては定義されていないので、「（" + c.Body + "）」は常に 0 です。"
                    + "「（" + kinds[0] + "「" + nm + "」の存在）」にします。");
            }
        }

        // 25 デフォルトサーフェスと加算値
        foreach (Assign a in assigns)
        {
            if (a.D == null || a.Dyn) { continue; }
            Match m = Regex.Match(a.Name, @"^(デフォルトサーフェス|デフォルトサーフィス)([0-9０-９]+)$");
            if (!m.Success) { continue; }
            string n = FullToHalfDigits(m.Groups[2].Value);
            foreach (Assign b in assigns)
            {
                if (b.D != a.D || b.Dyn || b.Line <= a.Line) { continue; }
                Match mb = Regex.Match(b.Name, @"^(サーフェス加算値|サーフィス加算値)([0-9０-９]+)$");
                if (!mb.Success || FullToHalfDigits(mb.Groups[2].Value) != n) { continue; }
                string msg = "＄" + a.Name + " の後に ＄" + b.Name + " を代入すると、加算値がデフォルトサーフェスも同じ値に上書きするので、足し算にはなりません（"
                    + a.File + " の " + a.Line + " 行目と " + b.Line + " 行目）。足した値を、加算値より後に ＄" + a.Name + " へ代入します。";
                Rep(25, a.File, a.Line, "warning", msg);
                Rep(25, b.File, b.Line, "warning", msg);
            }
        }

        // 26 特殊変数に使えない値
        foreach (Assign a in assigns)
        {
            if (a.F == null || a.Dyn || (a.Kind != "tab" && a.Kind != "eq")) { continue; }
            string v = a.Val.Trim();
            if (v.Length == 0 || v.IndexOf('（') >= 0) { continue; }
            Match mw = Regex.Match(a.Name, @"^自動挿入(ウェイト|ウエイト)タイプ$");
            if (mw.Success && v != "里々" && v != "一般" && v != "無効")
            {
                Rep(26, a.File, a.Line, "error", "＄" + a.Name + " の値「" + v + "」は決められた値ではありません。使えるのは「里々」「一般」「無効」で、ほかの値は「里々」になります。ウェイトを入れないなら「無効」です。");
                continue;
            }
            if (Regex.IsMatch(a.Name, @"^(デフォルトサーフェス|デフォルトサーフィス|サーフェス加算値|サーフィス加算値)[0-9０-９]+$"))
            {
                bool bad = a.Kind == "tab" ? !Regex.IsMatch(v, @"^-?[0-9０-９]+$") : (v.IndexOf('\\') >= 0 || v.IndexOf('[') >= 0);
                if (bad)
                {
                    Rep(26, a.File, a.Line, "error", "＄" + a.Name + " の値「" + v + "」は番号ではありません。サーフェスの番号（整数）だけを書きます。「\\s[5]」のようなタグは書けません。");
                    continue;
                }
            }
            if (a.Name == "辞書フォルダ")
            {
                foreach (string part in v.Split(','))
                {
                    if (Regex.IsMatch(part.Trim(), @"^([A-Za-z]:|[\\/])"))
                    {
                        Rep(26, a.File, a.Line, "error", "＄辞書フォルダ の値「" + part.Trim() + "」は絶対パスです。ゴーストのフォルダからの相対パス（「other」など）で書きます。");
                        break;
                    }
                }
            }
        }

        // 21 call で ＊ を呼んでいる
        foreach (RefInfo r in refs)
        {
            if (r.Kind != "call" || r.Target == null) { continue; }
            if (HasDefKind(r.Target, '＊') && !HasDefKind(r.Target, '＠'))
            {
                foreach (Def d in DefsOf(r.Target))
                {
                    Rep(21, d.F.Name, d.HeadIdx + 1, "warning", "「＊" + r.Target + "」は、" + r.F.Name + " の " + r.Line + " 行目で（call," + r.Target + "…）と呼ばれています。＊ には自動で改行やスコープが入るので、戻り値に混ざります。"
                        + "呼ばれる側は ＠ にします。トークとして使うつもりなら、このままで構いません。");
                }
            }
        }

        // 44 初期値の無い変数を set / calc で増やしている
        Dictionary<string, bool> done = new Dictionary<string, bool>();
        foreach (Assign a in assigns)
        {
            if (a.Dyn || a.F == null || done.ContainsKey(a.Name)) { continue; }
            done[a.Name] = true;
            List<Assign> all = AssignsOf(a.Name);
            if (DynAssignMayHit(a.Name) || IsSpecialVar(a.Name) || HasDefKind(a.Name, '＊') || HasDefKind(a.Name, '＠')) { continue; }
            bool allSelf = all.Count > 0;
            foreach (Assign x in all)
            {
                bool self = x.F != null && x.Val.Contains("（" + a.Name + "）")
                    && (x.Kind == "set" || (x.Kind == "tab" && x.Val.Contains("（calc")));
                if (!self) { allSelf = false; break; }
            }
            if (!allSelf) { continue; }
            foreach (Assign x in all)
            {
                Rep(44, x.File, x.Line, "error", "変数「" + a.Name + "」は、初期値が無いまま、自分自身（" + a.Name + "）を使って増やしています。未定義の（" + a.Name
                    + "）は 0 にならず文字のまま計算に入るので、増えません。初めての代入を「＄" + a.Name + "＝（" + a.Name + "）＋１」の形にするか、先に「＄" + a.Name + "＝０」で初期化します。");
            }
        }

        // 43 日付を計算する代入で入れている
        foreach (Assign a in assigns)
        {
            if (a.F == null || (a.Kind != "eq" && a.Kind != "set")) { continue; }
            if (Regex.IsMatch(a.Val.Trim(), @"^[0-9０-９]{1,4}([-/－／])[0-9０-９]{1,2}\1[0-9０-９]{1,4}$"))
            {
                Rep(43, a.File, a.Line, "warning", "日付の形の値「" + a.Val.Trim() + "」を、数字で始まる値を計算する代入（" + (a.Kind == "eq" ? "＝" : "set") + "）で入れています。引き算として計算され、日付の文字列になりません。"
                    + "文字列として入れるなら「＄" + a.Name + "<TAB>" + a.Val.Trim() + "」にします。計算するつもりなら、このままで構いません。");
            }
        }
    }

    // 条件を評価する場所の検査 27-32、39-41、45、47、48
    static void CheckConds()
    {
        foreach (Site s in sites)
        {
            Cond c = ParseCond(s.Expr);
            string file = s.F.Name;
            string sk = c.K.S;
            List<List<string>> og = OperandGroups(c);

            // 27 里々に無い演算子
            string andor = null;
            Match mw = Regex.Match(sk.Normalize(NormalizationForm.FormKC), @"(?<=[\s§　])(and|or|AND|OR)(?=[\s§　])");
            if (mw.Success) { andor = mw.Value; }
            if (c.Bad.Count > 0 || andor != null)
            {
                string bad = c.Bad.Count > 0 ? c.Bad[0] : andor;
                string fix;
                if (bad == "=") { fix = "等しいかは「==」で比べます"; }
                else if (bad == "=>" || bad == "≧" || bad == "=<" || bad == "≦") { fix = "以上は「>=」、以下は「<=」と書きます"; }
                else if (bad == "&" || bad == "and" || bad == "AND") { fix = "「かつ」は「&&」と書きます"; }
                else if (bad == "|" || bad == "or" || bad == "OR") { fix = "「または」は「||」と書きます"; }
                else if (bad == "≠" || bad == "<>") { fix = "等しくないは「!=」と書きます"; }
                else { fix = "使える比較は == != < > <= >= =~ !~、論理は && || です"; }
                Rep(27, file, s.Line, "error", "条件式の「" + bad + "」は里々の演算子ではありません。式として読めず、条件が思ったとおりに働きません。" + fix + "。");
            }

            // 28 不等号を続けている（里々に無い演算子が混ざる式は、27 が報告する）
            bool lastRel = false;
            foreach (string op in (c.Bad.Count > 0 || andor != null) ? new List<string>() : c.Ops)
            {
                if (op == "<" || op == ">" || op == "<=" || op == ">=")
                {
                    if (lastRel)
                    {
                        Rep(28, file, s.Line, "error", "1つの式で不等号を続けています（「1＜（体力）＜5」など）。左から順に計算するので、最初の比較の結果（0 か 1）を次と比べることになります。"
                            + "範囲は「1＜（体力）&&（体力）＜5」のように、比較を「&&」でつなぎます。");
                        break;
                    }
                    lastRel = true;
                }
                else { lastRel = false; }
            }

            // 31 小数
            if (DECIMAL.IsMatch(sk))
            {
                Rep(31, file, s.Line, "error", "通常の条件式は小数を扱えません。小数の比較は「（calc_float,(左)>右）」の形で、式を半角の「(」で始めて書きます。");
            }

            // 41 範囲を超える数
            foreach (Match mn in Regex.Matches(sk, @"[0-9０-９]{19,}"))
            {
                if (OverInt(mn.Value, "9223372036854775807"))
                {
                    Rep(41, file, s.Line, "error", "条件式の数「" + mn.Value + "」は 64bit の範囲（約 922京）を超えています。エラーも出ずに壊れた値になります。範囲内の数にします。");
                    break;
                }
            }

            // 32 変数そのままの条件
            if (sk.Trim() == "§" && c.K.G.Count == 1 && IsPlainName(c.K.G[0]) && s.Kind != "whenlist")
            {
                string vn = c.K.G[0];
                List<Assign> all = AssignsOf(vn);
                if (all.Count > 0 && !DynAssignMayHit(vn) && !IsSpecialVar(vn) && !RESERVED_NAME.IsMatch(vn) && !HasDefKind(vn, '＠') && !HasDefKind(vn, '＊'))
                {
                    bool allStr = true;
                    foreach (Assign x in all)
                    {
                        string v = x.Val.Trim();
                        bool strVal = (x.Kind == "tab" || x.Kind == "conf-tab" || (x.Kind == "set" && v.Length > 0 && !LooksNumeric(v) && v[0] != '+' && v[0] != '-'))
                            && v.IndexOf('（') < 0
                            && (!LooksNumeric(v) || Regex.IsMatch(FullToHalfDigits(v), @"^[+-]?0*[.][0-9]+$"));
                        if (!strVal) { allStr = false; break; }
                    }
                    if (allStr)
                    {
                        Rep(32, file, s.Line, "error", "条件に変数（" + vn + "）だけを書いていますが、代入された値は数値として読めない文字列か、0 から始まる小数です。里々は先頭から数値として読み、読めなければ 0（偽）にするので、いつも偽になります。"
                            + "値があるかは「（変数「" + vn + "」の存在）」、小数の比較は「（calc_float,(（" + vn + "）)>0）」のように書きます。");
                    }
                }
            }

            // 比較ごとの検査
            for (int i = 0; i < c.Ops.Count; i++)
            {
                string op = c.Ops[i];
                if (op == "&&" || op == "||" || op == "?") { continue; }
                string L = c.Operands[i], R = c.Operands[i + 1];
                List<string> lg = og[i], rg = og[i + 1];
                bool eq = op == "==" || op == "!=";
                bool rel = op == "<" || op == ">" || op == "<=" || op == ">=";

                // 29 括弧の無い変数名
                if ((eq || rel) && L.Length > 0 && L.IndexOf('§') < 0 && IsPlainName(L) && !IsNumLiteral(L) && assignBy.ContainsKey(L) && !HasDefKind(L, '＠') && !HasDefKind(L, '＊'))
                {
                    Rep(29, file, s.Line, "error", "条件式の「" + L + "」は括弧で囲まれていないので、変数の値ではなく、文字「" + L + "」として比べられます。変数の値を使うなら「（" + L + "）」にします。");
                }

                // 30 =~ の右の正規表現
                if (op == "=~" || op == "!~")
                {
                    if (Regex.IsMatch(R, @"\[[^\]]+\]|\.[*+?]|\.\.|\\[dwsDWS.]|^\^|\$$|\|"))
                    {
                        Rep(30, file, s.Line, "warning", "「" + op + "」は「含む」を調べるもので、右の「" + R + "」は正規表現として読まれず、文字そのものとして探されます。"
                            + "正規表現が要るなら regex_match などを使います。文字そのものを探すつもりなら、このままで構いません。");
                    }
                }

                if (eq)
                {
                // 40 == で比べる文字列に演算子の字
                bool handled40 = false;
                foreach (string side in new string[] { L, R })
                {
                    string other = (side == L) ? R : L;
                    if (side.IndexOf('§') < 0 && other.IndexOf('§') >= 0 && HasLetter(side) && HasArith(side))
                    {
                        Rep(40, file, s.Line, "error", "「==」で比べる文字列「" + side + "」に、演算子の字（- + * / %）が入っています。式として計算されるので、文字列として比べられません。"
                            + "文字列は「（equal,左,右）」で比べます。");
                        handled40 = true;
                        break;
                    }
                }

                // 39 イベントの値などを文字列と比べている
                if (!handled40)
                {
                    for (int sd = 0; sd < 2; sd++)
                    {
                        string lit = sd == 0 ? R : L;
                        List<string> g = sd == 0 ? lg : rg;
                        string other = sd == 0 ? L : R;
                        if (lit.IndexOf('§') >= 0 || !HasLetter(lit) || HasArith(lit) || other != "§" || g.Count != 1) { continue; }
                        if (RiskyValue(g[0]))
                        {
                            Rep(39, file, s.Line, "warning", "（" + g[0] + "）は外から来る値や記号を含みうる値で、「" + op + "」で文字列「" + lit + "」と比べています。値に「-」などが入ると式として計算されて壊れます。"
                                + "文字列は「（equal,（" + g[0] + "）," + lit + "）」で比べます。値が決まった形なら、このままで構いません。");
                            break;
                        }
                    }
                }

                // 45 現在曜日
                for (int sd = 0; sd < 2; sd++)
                {
                    string lit = sd == 0 ? R : L;
                    List<string> g = sd == 0 ? lg : rg;
                    string other = sd == 0 ? L : R;
                    if (other == "§" && g.Count == 1 && g[0] == "現在曜日" && Regex.IsMatch(lit, @"^[日月火水木金土]曜日?$"))
                    {
                        Rep(45, file, s.Line, "error", "（現在曜日）は「日」「月」…の1文字を返します。「" + lit + "」とは一致しないので、いつも偽になります。「" + lit.Substring(0, 1) + "」と比べます。");
                    }
                }

                // 47 Status
                if ((L == "§" && lg.Count == 1 && lg[0] == "Status") || (R == "§" && rg.Count == 1 && rg[0] == "Status"))
                {
                    Rep(47, file, s.Line, "warning", "（Status）は、状態が複数あるとカンマでつながった文字列になります（「talking,choosing」など）。「" + op + "」では一致しないことがあります。"
                        + "「（count、（Status）、talking）＞０」のように、含むかを調べます。1つだけのときしか来ない場面なら、このままで構いません。");
                }

                }

                // 48 範囲のある値
                for (int sd = 0; sd < 2; sd++)
                {
                    string num = sd == 0 ? R : L;
                    List<string> g = sd == 0 ? lg : rg;
                    string other = sd == 0 ? L : R;
                    int max;
                    if (other == "§" && g.Count == 1 && NAME_MAX.TryGetValue(g[0], out max) && IsNumLiteral(num))
                    {
                        long v;
                        if (!long.TryParse(FullToHalfDigits(num.Trim()), out v)) { continue; }
                        string o = op;
                        if (sd == 1) { o = op == "<" ? ">" : op == ">" ? "<" : op == "<=" ? ">=" : op == ">=" ? "<=" : op; }
                        bool always = v > max || (o == ">" && v >= max);
                        if (always)
                        {
                            Rep(48, file, s.Line, "error", "（" + g[0] + "）は 0～" + max + " の範囲しか返しません。" + v + " と比べる条件は、いつも同じ結果になります。"
                                + (g[0].IndexOf("起動") >= 0 || g[0].IndexOf("累計") >= 0 ? "合計の時間は「単純" + g[0] + "」です。" : "範囲に収まる数と比べます。"));
                        }
                    }
                }
            }
        }
    }

    static bool HasLetter(string s)
    {
        foreach (char ch in s) { if (char.IsLetter(ch)) { return true; } }
        return false;
    }

    // イベントの値、またはそれを入れた変数、記号を含む値を持つ変数か
    static bool RiskyValue(string name)
    {
        if (REF_NAME.IsMatch(name) && (name[0] == 'Ｒ' || name[0] == 'R')) { return true; }
        List<Assign> all = AssignsOf(name);
        foreach (Assign a in all)
        {
            string v = a.Val.Trim();
            if (a.Kind == "tab" || a.Kind == "conf-tab")
            {
                if (Regex.IsMatch(v, @"^（[ＲR][0-9０-９]+）$")) { return true; }
                if (v.IndexOf('（') < 0 && HasLetter(v) && HasArith(v)) { return true; }
            }
        }
        return false;
    }

    static string JoinArgs(Call c)
    {
        return string.Join(c.Delim.ToString(), c.Args.ToArray());
    }

    // calc の中では、（（甲）＋（乙）） も計算をまとめる括弧として働く
    static bool InsideCalc(Call c)
    {
        for (Call p = c.Parent; p != null; p = p.Parent) { if (p.Func && (p.Fn == "calc" || p.Fn == "calc_float")) { return true; } }
        return false;
    }

    static void CheckFunctions()
    {
        foreach (FileData f in fdata)
        {
            foreach (Call c in f.Calls)
            {
                string file = f.Name;
                if (!c.Func)
                {
                    // 38 全角括弧で式をまとめている
                    if (c.Fn.Length == 0 && c.Body.Length > 0 && c.Body[0] == '（' && !InsideCalc(c))
                    {
                        Sk bs = Skeleton(c.Body);
                        if (Regex.IsMatch(bs.S, @"^\s*§\s*[+\-*/%×÷＋－％]\s*[§0-9０-９]"))
                        {
                            Rep(38, file, c.Line, "warning", "「（" + Visible(c.Body.Length > 20 ? c.Body.Substring(0, 20) + "…" : c.Body) + "）」は、計算をまとめる括弧ではありません。全角の括弧は名前として引かれるので、計算になりません。"
                                + "計算は「（calc,式）」の中に書きます。");
                        }
                    }
                    // 41 乱数の範囲
                    Match mr = Regex.Match(c.Body, @"^乱数(-?)([0-9０-９]+)[～〜](-?)([0-9０-９]+)$");
                    if (mr.Success && (OverInt(mr.Groups[2].Value, "2147483647") || OverInt(mr.Groups[4].Value, "2147483647")))
                    {
                        Rep(41, file, c.Line, "error", "（" + c.Body + "）の範囲は 32bit の範囲（約 21億）を超えています。エラーも出ずに壊れた値になります。範囲内の数にします。");
                    }
                    continue;
                }

                string fn = c.Fn;
                List<string> a = c.Args;

                if (fn == "calc" || fn == "calc_float")
                {
                    string expr = JoinArgs(c);
                    Sk k = Skeleton(expr);
                    CheckExpr(file, c.Line, k, fn, expr);
                }

                if (fn == "equal" || fn == "replace")
                {
                    int need = fn == "equal" ? 2 : 3;
                    if (a.Count < need)
                    {
                        Rep(49, file, c.Line, "error", "（" + fn + "…）の引数が足りません（" + a.Count + "個）。書式は「" + (fn == "equal" ? "（equal,A,B）" : "（replace,文,前,後）")
                            + "」です。引数が足りないと、結果がエラー文になります。");
                    }
                    if (fn == "equal")
                    {
                        foreach (string arg in a)
                        {
                            string tr = arg.Trim('\n', '\r', '\t');
                            if (tr.Length > 0 && (tr[0] == ' ' || tr[0] == '　' || tr[tr.Length - 1] == ' ' || tr[tr.Length - 1] == '　'))
                            {
                                Rep(50, file, c.Line, "warning", "（equal…）の引数の端に空白があります。条件式の外では空白は引数の一部になるので、比べる文字列が一致しなくなります。空白を消します。空白も含めて比べるつもりなら、このままで構いません。");
                                break;
                            }
                        }
                        if (a.Count >= 2)
                        {
                            for (int sd = 0; sd < 2; sd++)
                            {
                                string A = a[sd].Trim(), B = a[1 - sd].Trim();
                                Match mg = Regex.Match(A, @"^（([^（）]+)）$");
                                if (!mg.Success) { continue; }
                                string g = mg.Groups[1].Value;
                                if (g == "現在曜日" && Regex.IsMatch(B, @"^[日月火水木金土]曜日?$"))
                                {
                                    Rep(45, file, c.Line, "error", "（現在曜日）は「日」「月」…の1文字を返します。「" + B + "」とは一致しないので、いつも偽になります。「" + B.Substring(0, 1) + "」と比べます。");
                                }
                                if (Regex.IsMatch(B, @"^[0-9]+$") && ReturnsFullWidth(g))
                                {
                                    Rep(46, file, c.Line, "error", "（" + g + "）は全角の数字で返りますが、「" + B + "」は半角です。equal は全角と半角を区別するので、いつも偽になります。"
                                        + "数値の比較は「（" + g + "）==" + B + "」と書きます。");
                                }
                            }
                        }
                    }
                }

                if (fn == "loop" && a.Count >= 1)
                {
                    Sk s0 = Skeleton(a[0]);
                    if (s0.S.Trim() == "§" && s0.G.Count == 1)
                    {
                        Rep(52, file, c.Line, "error", "loop の第1引数「" + a[0].Trim() + "」に括弧が付いています。括弧が先に展開され、その結果が名前になるので、呼びたい定義が呼ばれません。括弧を付けずに名前だけ書きます。");
                    }
                    else if (a.Count >= 2 && a[1].Trim().Length > 0 && a[1].IndexOf('（') < 0 && !Regex.IsMatch(a[1], @"[0-9０-９]"))
                    {
                        Rep(53, file, c.Line, "error", "loop の回数「" + a[1].Trim() + "」が数ではないので、繰り返されません。書式は「（loop,名前,回数）」です。回数に変数の値を使うなら「（" + a[1].Trim() + "）」と括弧で囲みます。");
                    }
                }

                if (fn == "vncall")
                {
                    for (int i = 1; i < a.Count; i++)
                    {
                        Sk vs = Skeleton(a[i]);
                        if (vs.S.Trim() == "§" && vs.G.Count == 1)
                        {
                            Rep(57, file, c.Line, "error", "vncall の引数「" + a[i].Trim() + "」に括弧が付いています。vncall には値ではなく変数名を渡すので、括弧を付けずに名前だけ書きます。");
                            break;
                        }
                    }
                }

                if (fn == "whenlist" && a.Count >= 3)
                {
                    bool leftOp = HasOpText(Skeleton(a[0]).S);
                    bool anyRightOp = false;
                    for (int i = 1; i + 1 < a.Count; i += 2)
                    {
                        Sk rs = Skeleton(a[i]);
                        if (rs.G.Count > 0 || HasOpText(rs.S)) { anyRightOp = true; }
                    }
                    if (!leftOp && !anyRightOp)
                    {
                        Rep(56, file, c.Line, "error", "whenlist は、左辺と右辺をつなげて条件式にします。左にも右にも演算子が無いので、条件になりません。右辺に「==1」のように演算子を付けます。");
                    }
                }

                if (fn == "split" && a.Count >= 2)
                {
                    string dl = a[1].Trim();
                    bool symbols = dl.Length >= 2 && dl.IndexOf('（') < 0;
                    if (symbols)
                    {
                        bool ascii = true;
                        foreach (char ch in dl) { if (ch >= 128 || char.IsLetterOrDigit(ch)) { ascii = false; } }
                        if (ascii || a[0].IndexOf(dl, StringComparison.Ordinal) >= 0)
                        {
                            Rep(58, file, c.Line, "warning", "split の区切り「" + dl + "」は、1文字ずつがそれぞれ区切りになります。まとまった文字列で分けるなら split_string を使います。1文字ずつの区切りのつもりなら、このままで構いません。");
                        }
                    }
                }

                if (fn == "join" && a.Count == 2)
                {
                    string es = Skeleton(a[1]).S;
                    foreach (char ch in es)
                    {
                        if (IsDelim(ch) && ch != c.Delim)
                        {
                            Rep(51, file, c.Line, "warning", "join の引数の区切りが混ざっています。区切りは最初に出た「" + c.Delim + "」に決まるので、要素の「" + a[1].Trim()
                                + "」は1つの要素になります。区切りを「" + c.Delim + "」にそろえます。");
                            break;
                        }
                    }
                }

                if (fn == "length")
                {
                    foreach (string arg in a)
                    {
                        if (Regex.IsMatch(arg, @"\\[A-Za-z0-9_!&]"))
                        {
                            Rep(60, file, c.Line, "warning", "length の中のさくらスクリプトのタグは、評価中はただの文字なので、タグの文字数まで数えます。表示される文字の数にはなりません。タグを除いた文字を数えます。");
                            break;
                        }
                    }
                }

                // 59 値のまま渡すと割れる・計算される
                if (!In(LAZY, fn) && fn != "vncall" && fn != "nop")
                {
                    foreach (string arg in a)
                    {
                        Sk s = Skeleton(arg);
                        if (s.S.Trim() != "§" || s.G.Count != 1 || !IsPlainName(s.G[0])) { continue; }
                        string vn = s.G[0];
                        List<Assign> all = AssignsOf(vn);
                        if (all.Count == 0 || DynAssignMayHit(vn) || IsSpecialVar(vn) || HasDefKind(vn, '＊') || HasDefKind(vn, '＠')) { continue; }
                        bool allDelim = true, allDate = true;
                        foreach (Assign x in all)
                        {
                            bool tab = x.Kind == "tab" || x.Kind == "conf-tab";
                            if (!tab || x.Val.IndexOf('（') >= 0) { allDelim = false; allDate = false; break; }
                            if (x.Val.IndexOf(c.Delim) < 0) { allDelim = false; }
                            if (!Regex.IsMatch(x.Val.Trim(), @"^[0-9０-９]+[-/－／][0-9０-９]+")) { allDate = false; }
                        }
                        if (allDelim)
                        {
                            Rep(59, file, c.Line, "warning", "（" + vn + "）の値に引数の区切り「" + c.Delim + "」が入っています。値のまま渡すと、展開した後に区切りで割れて、引数の数が変わります。"
                                + "区切りを「、」などの値に入っていない文字にします（「（" + fn + "、…）」の形）。");
                        }
                        else if (allDate)
                        {
                            Rep(59, file, c.Line, "warning", "（" + vn + "）の値は日付の形です。値のまま関数に渡すと、数字で始まる引数として計算され、日付の文字列になりません。vncall で変数名を渡すか、先に区切り文字を変数に入れます。");
                        }
                    }
                }
            }
        }
    }

    static bool ReturnsFullWidth(string name)
    {
        if (FULLWIDTH_NAME.IsMatch(name)) { return true; }
        List<Assign> all = AssignsOf(name);
        if (all.Count == 0 || DynAssignMayHit(name) || HasDefKind(name, '＊') || HasDefKind(name, '＠')) { return false; }
        foreach (Assign x in all) { if (x.Kind != "eq") { return false; } }
        return true;
    }

    static bool HasOpText(string s)
    {
        foreach (char ch in s) { if ("=!<>＝！＜＞~～".IndexOf(ch) >= 0) { return true; } }
        return false;
    }

    // calc / calc_float / ＝ の式
    static void CheckExpr(string file, int line, Sk k, string fn, string expr)
    {
        string s = k.S;
        if (fn == "calc" && DECIMAL.IsMatch(s))
        {
            Rep(34, file, line, "error", "calc は整数だけを計算します。小数が入ると、小数部分が正しく扱われません。小数の計算は「calc_float」の中に書きます。");
        }
        if (fn == "calc_float")
        {
            Cond pc = ParseCond(expr);
            bool cmp = false;
            foreach (string op in pc.Ops) { if (op != "&&" && op != "||" && op != "?") { cmp = true; } }
            if (cmp && !expr.TrimStart().StartsWith("(", StringComparison.Ordinal))
            {
                Rep(33, file, line, "error", "calc_float の中の比較は、式を半角の「(」で始めないと比較として働きません。「（calc_float,(左)>右）」のように、式の先頭に「(」を付けます。");
            }
            foreach (Match m in Regex.Matches(s, @"(?<![0-9０-９.．\p{L}_])([0-9０-９]+)\s*[/÷／]\s*([0-9０-９]+)(?![0-9０-９]|\s*[.．])"))
            {
                long a, b;
                if (long.TryParse(FullToHalfDigits(m.Groups[1].Value), out a) && long.TryParse(FullToHalfDigits(m.Groups[2].Value), out b) && b != 0 && a % b != 0)
                {
                    Rep(35, file, line, "warning", "calc_float の中の「" + m.Value.Trim() + "」は整数同士の割り算なので、小数にならず切り捨てられます。小数にするなら「" + m.Groups[1].Value + ".0/" + m.Groups[2].Value
                        + "」のように書きます。切り捨てるつもりなら、このままで構いません。");
                    break;
                }
            }
        }
        if (Regex.IsMatch(s, @"(?:^|[(+\-*/%×÷＋－^＾=,])\s*[-－]\s*(?:[0-9０-９.]+|§|\([^()]*\))\s*[\^＾]"))
        {
            Rep(36, file, line, "warning", "「-2^2」のように、べき乗の前に単項の「-」があると、「-」が先に付いて「(-2)^2」になり、結果は 4 です。「-4」にしたいなら「0-2^2」と書きます。4 のつもりなら、このままで構いません。");
        }
        int open = 0, close = 0;
        foreach (char ch in s) { if (ch == '(') { open++; } else if (ch == ')') { close++; } }
        if (open != close)
        {
            Rep(37, file, line, "error", "式の半角の「(」と「)」の数が合いません（「(」" + open + "個、「)」" + close + "個）。式として読めず、計算されません。括弧を対にします。");
        }
        foreach (Match mn in Regex.Matches(s, @"[0-9０-９]{19,}"))
        {
            if (OverInt(mn.Value, "9223372036854775807"))
            {
                Rep(41, file, line, "error", "式の数「" + mn.Value + "」は 64bit の範囲（約 922京）を超えています。エラーも出ずに壊れた値になります。範囲内の数にします。");
                break;
            }
        }
    }

    // ＝ の代入の式
    static void CheckAssignExprs()
    {
        foreach (Assign a in assigns)
        {
            if (a.F == null || a.Kind != "eq" || a.Dyn) { continue; }
            CheckExpr(a.File, a.Line, Skeleton(a.Val), "eq", a.Val);
        }
    }

    // 54 55 loop と call の呼び先
    static void CheckCalls()
    {
        HashSet<string> loopTargets = new HashSet<string>(), callTargets = new HashSet<string>();
        bool dynCall = false;
        foreach (RefInfo r in refs)
        {
            if (r.Kind == "loop" && r.Target != null) { loopTargets.Add(r.Target); }
            if (r.Kind == "call") { if (r.Target != null) { callTargets.Add(r.Target); } else { dynCall = true; } }
        }

        foreach (string t in loopTargets)
        {
            bool other = IsRead(t);
            foreach (RefInfo r in refs) { if (r.Target == t && r.Kind != "loop") { other = true; } }
            List<Def> ds = DefsOf(t);
            if (other || ds == null) { continue; }
            foreach (Def d in ds)
            {
                bool inner = false;
                foreach (Call c in d.Calls) { if (c.Func && (c.Fn == "times" || c.Fn == "for" || c.Fn == "while")) { inner = true; } }
                if (inner) { continue; }
                foreach (Call c in d.Calls)
                {
                    if (!c.Func && Regex.IsMatch(c.Body, @"^[ＣC][0-9０-９]+$"))
                    {
                        Rep(54, d.F.Name, c.Line, "error", "「" + t + "」は loop から呼ばれていますが、loop のカウンタは（Ｃ０）ではなく「（" + t + "カウンタ）」です。（" + c.Body + "）は loop の中では空になります。（Ｃ０）は times for while のカウンタです。");
                        break;
                    }
                }
            }
        }

        if (dynCall) { return; }
        foreach (string t in callTargets)
        {
            List<Def> ds = DefsOf(t);
            if (ds == null || IsRead(t)) { continue; }
            bool other = false;
            foreach (RefInfo r in refs)
            {
                if (r.Target != t) { continue; }
                if (r.Kind != "call") { other = true; }
            }
            int maxArgs = 0;
            foreach (RefInfo r in refs) { if (r.Kind == "call" && r.Target == t) { maxArgs = Math.Max(maxArgs, r.Args); } }
            if (other) { continue; }
            foreach (Def d in ds)
            {
                bool usesCount = false;
                foreach (Call c in d.Calls) { if (!c.Func && Regex.IsMatch(c.Body, @"^[ＡA]の数$")) { usesCount = true; } }
                if (usesCount) { continue; }
                foreach (Call c in d.Calls)
                {
                    Match m = Regex.Match(c.Body, @"^[ＡA]([0-9０-９]+)$");
                    if (!m.Success) { continue; }
                    int kth;
                    if (!int.TryParse(FullToHalfDigits(m.Groups[1].Value), out kth)) { continue; }
                    if (maxArgs <= kth)
                    {
                        Rep(55, d.F.Name, c.Line, "warning", "（" + c.Body + "）は " + (kth + 1) + " 番目の引数ですが、（call," + t + "…）は最大 " + maxArgs + " 個しか渡していません。引数の番号は 0 から数えます。"
                            + "最初の引数は（Ａ０）です。");
                    }
                }
            }
        }
    }

    // 24 61-69 さくらスクリプトと選択肢
    static void CheckScript()
    {
        int dangling = 0;
        Dictionary<Def, int> unmatched = new Dictionary<Def, int>();

        foreach (FileData f in fdata)
        {
            foreach (Def d in f.Defs)
            {
                // 24 （Ｈn）
                if (d.Kind == '＊')
                {
                    foreach (Call c in d.Calls)
                    {
                        Match m = Regex.Match(c.Body, @"^[ＨH]([0-9０-９]+)$");
                        if (c.Func || !m.Success) { continue; }
                        int n;
                        if (!int.TryParse(FullToHalfDigits(m.Groups[1].Value), out n)) { continue; }
                        int before = 0;
                        bool unknown = false;
                        foreach (Call p in d.Calls)
                        {
                            if (p == c || p.End >= c.Start) { continue; }
                            before++;
                            if (p.Func ? (p.Fn == "call" || p.Fn == "loop" || p.Fn == "vncall" || p.Fn == "times" || p.Fn == "for" || p.Fn == "while" || p.Fn == "when" || p.Fn == "whenlist")
                                       : (defIdx.ContainsKey(p.Body) || PatternOf(p.Body) != null)) { unknown = true; }
                        }
                        if (!unknown && before < n)
                        {
                            Rep(24, f.Name, c.Line, "error", "（" + c.Body + "）は、このトークで展開された " + n + " 番目の（）の結果ですが、ここまでに展開された（）は " + before
                                + " 個しかありません。「＞」で別のトークへ移ると履歴は消えます。前のトークの値を使うなら、変数に入れて渡します。");
                        }
                    }
                }

                int depth = 0;
                int lastOpen = 0;
                string before67 = "";
                bool endSeen = false;
                foreach (LL ll in d.Body)
                {
                    string t = ll.Text;
                    if (t.Length == 0) { continue; }
                    char h = t[0];
                    int line = ll.Idx + 1;

                    // 61 \q[表示] に ID が無い
                    foreach (Match m in Regex.Matches(t, @"\\q\[([^\[\]]*)\](?!\[)"))
                    {
                        string inner = m.Groups[1].Value;
                        if (inner.Trim().Length > 0 && inner.IndexOf(',') < 0 && inner.IndexOf((char)1) < 0 && inner.IndexOf('（') < 0)
                        {
                            Rep(61, f.Name, LineOfLL(f, ll, m.Index), "error", "「" + m.Value + "」には ID がありません。書式は「\\q[表示する文字,ID]」で、ID が無いと、選んでも飛び先が決まりません。「\\q[" + inner + "," + inner + "]」のように ID を書きます。");
                            break;
                        }
                    }

                    // 62 \__q の閉じ忘れ
                    foreach (Match m in Regex.Matches(t, @"\\__q(\[[^\[\]]*\])?"))
                    {
                        if (m.Groups[1].Success) { depth++; lastOpen = LineOfLL(f, ll, m.Index); }
                        else if (depth > 0) { depth--; }
                        else { dangling++; }
                    }

                    // 65 全角の角括弧
                    // \__q と \_a は、閉じる側の後ろなら全角の角括弧が続いてよい
                    Match m65 = Regex.Match(t, @"\\(?:[sbipfjq!]|_[wbluvm]|__[wq]|_a)［");
                    string tag65 = m65.Success ? m65.Value.TrimEnd('［') : "";
                    bool closing = (tag65 == "\\__q" || tag65 == "\\_a") && Regex.Matches(t.Substring(0, m65.Index), Regex.Escape(tag65)).Count % 2 == 1;
                    if (m65.Success && !closing)
                    {
                        Rep(65, f.Name, LineOfLL(f, ll, m65.Index), "error", "タグ「" + m65.Value + "…」の角括弧が全角です。さくらスクリプトのタグの括弧は半角の「[ ]」だけで、全角ではタグとして働かず、文字のまま表示されます。半角にします。");
                    }

                    // 66 \w に2桁以上
                    Match m66 = Regex.Match(t, @"(?<!\\)\\w[0-9０-９]{2,}");
                    if (m66.Success)
                    {
                        Rep(66, f.Name, LineOfLL(f, ll, m66.Index), "error", "「" + m66.Value + "」は、「\\w5」に続く数字が文字として表示されます。\\w は 1～9 だけ（50ms 単位）です。ミリ秒で待つなら「\\_w[" + m66.Value.Substring(2) + "]」と書きます。");
                    }

                    // 69 φ と句読点
                    Match m69a = Regex.Match(t, @"[、。，．！？…‥]φ(?![、。，．！？…‥\uE000-\uE003]|[ 　\t]*(\n|$))");
                    Match m69b = Regex.Match(t, @"φ[、。，．！？…‥]{2,}");
                    if (m69a.Success || m69b.Success)
                    {
                        Match m = m69a.Success ? m69a : m69b;
                        Rep(69, f.Name, LineOfLL(f, ll, m.Index), "warning", m69a.Success
                            ? "句読点の後ろの「φ」は、句読点ではなくその次の1文字を止めます。句読点の自動ウェイトを止めるなら、句読点の前に置いて「φ、」と書きます。次の文字を止めるつもりなら、このままで構いません。"
                            : "「φ」が止めるのは直後の1文字だけです。「φ」の後ろに句読点が続くと、2つ目からは自動ウェイトが入ります。句読点ごとに「φ」を付けます（「φ、φ、」）。");
                    }

                    if (d.Kind != '＊') { continue; }

                    // 67 行の途中の \C
                    if (h != '＄' && h != '＞' && h != '＿' && h != '≫' && h != '→')
                    {
                        foreach (Match m in Regex.Matches(t, @"(?<!\\)\\C"))
                        {
                            if (DepthBefore(t, m.Index) > 0) { continue; }
                            string pre = before67 + t.Substring(0, m.Index);
                            pre = Regex.Replace(pre, @"：|\\[01]|\\s\[[^\]]*\]|\\_?w(\[[0-9]+\]|[0-9])?|\\n|\\x|\s", "");
                            if (pre.Length > 0)
                            {
                                Rep(67, f.Name, LineOfLL(f, ll, m.Index), "warning", "「\\C」は、前の文字を消さずに続きに表示する指定で、トークの先頭に置くものです。行の途中にあるので、バルーンの文字は消えません。"
                                    + "バルーンを消すのは「\\c」です。続きに表示するつもりなら、このままで構いません。");
                                break;
                            }
                        }
                        before67 += t + "\n";
                    }

                    // 68 \e の後ろ
                    if (!endSeen)
                    {
                        foreach (Match m in Regex.Matches(t, @"(?<!\\)\\e(?![A-Za-z])"))
                        {
                            if (DepthBefore(t, m.Index) > 0 || InBracket(t, m.Index)) { continue; }
                            // 代入と処理だけの行は、\e の後ろでも実行される
                            string rest = t.Substring(m.Index + m.Length);
                            bool more = rest.Trim().Length > 0 && !ProcOnly(rest);
                            foreach (LL later in d.Body)
                            {
                                if (later.Idx > ll.Idx && later.Text.Trim().Length > 0 && later.Text[0] != '＄' && !ProcOnly(later.Text)) { more = true; break; }
                            }
                            if (more)
                            {
                                Rep(68, f.Name, LineOfLL(f, ll, m.Index), "error", "「\\e」はスクリプトの終わりです。この後ろに続く行や文字は、表示されません。続きも話すなら「\\e」を消します（里々が最後に自動で付けます）。");
                                endSeen = true;
                                break;
                            }
                        }
                    }
                }
                if (depth > 0) { unmatched[d] = lastOpen; }
            }
        }

        // 62 閉じていない \__q。ほかの定義に閉じだけがある辞書は、そちらで閉じている可能性があるので見ない
        if (dangling == 0)
        {
            foreach (KeyValuePair<Def, int> kv in unmatched)
            {
                Rep(62, kv.Key.F.Name, kv.Value, "error", "「\\__q[…]」が閉じられていません。書式は「\\__q[ID,引数…]選択肢の文字\\__q」で、閉じないと、後ろの文字まで選択肢になります。選択肢の後ろに「\\__q」を書きます。");
            }
        }

        // 63 64 選択肢の引数の受け方
        foreach (RefInfo r in refs)
        {
            if ((r.Kind != "choice" && r.Kind != "q") || r.Target == null) { continue; }
            List<Def> ds = DefsOf(r.Target);
            if (ds == null) { continue; }
            bool isOn = r.Target.StartsWith("On", StringComparison.Ordinal);
            bool byCall = false;
            foreach (RefInfo x in refs) { if (x.Kind != "choice" && x.Kind != "q" && x.Target == r.Target) { byCall = true; } }
            // \![raise,ID,…] などでも呼ばれるなら、引数は Ｒ から入る呼び方もあるので、どちらが正しいとは言えない
            Regex viaRaise = new Regex(@"\\!\[\s*(?:raise|timerraise|embed|notify)\s*,\s*" + Regex.Escape(r.Target) + @"\s*[,\]]");
            foreach (FileData fx in fdata) { if (viaRaise.IsMatch(fx.Text)) { byCall = true; break; } }
            foreach (Def d in ds)
            {
                if (d.Kind != '＊') { continue; }
                Call useA = null, useR = null, useId = null;
                foreach (Call c in d.Calls)
                {
                    if (c.Func) { continue; }
                    if (Regex.IsMatch(c.Body, @"^[ＡA][0-9０-９]+$") && useA == null) { useA = c; }
                    if (Regex.IsMatch(c.Body, @"^[ＲR][0-9０-９]+$") && useR == null) { useR = c; }
                    if ((c.Body == "選択ＩＤ" || c.Body == "選択ID" || c.Body == "選択ラベル") && useId == null) { useId = c; }
                }
                if (isOn && useId != null)
                {
                    Rep(64, r.F.Name, r.Line, "error", "選択肢の ID「" + r.Target + "」は On で始まるので、里々は選択肢の変数を更新しません。「" + r.Target + "」の中の（" + useId.Body
                        + "）は、前に選んだ選択肢の値のままです。ID を On で始まらない名前にします。");
                }
                if (r.Args >= 1 && !byCall)
                {
                    if (isOn && useA != null)
                    {
                        Rep(63, d.F.Name, useA.Line, "error", "「" + r.Target + "」は On で始まる ID の選択肢から呼ばれるので、渡した引数は（Ａ０）ではなく（Ｒ０）から入ります。（" + useA.Body + "）は空になります。");
                    }
                    else if (!isOn && useR != null && useA == null)
                    {
                        Rep(63, d.F.Name, useR.Line, "error", "「" + r.Target + "」はふつうの ID の選択肢から呼ばれるので、渡した引数は（Ｒ０）ではなく（Ａ０）から入ります。（" + useR.Body + "）は空になります。");
                    }
                }
            }
        }
    }

    // 70-77 決まった名前の定義
    static void CheckEvents()
    {
        foreach (Def d in allDefs)
        {
            string file = d.F.Name;
            int line = d.HeadIdx + 1;
            if (d.Kind != '＊') { continue; }
            if (d.Name == "初期化")
            {
                Rep(70, file, line, "error", "「＊初期化」は satori_conf.txt にだけ書けます。辞書（dic*.txt）に書いても、呼ばれず無視されます。辞書の起動時の処理は「＊OnSatoriBoot」などに書きます。");
            }

            bool talk = false, uncondTalk = false;
            foreach (LL ll in d.Body)
            {
                string t = ll.Text;
                if (t.Length == 0) { continue; }
                if (t[0] == '：' || t.StartsWith("\\0", StringComparison.Ordinal) || t.StartsWith("\\1", StringComparison.Ordinal)) { talk = true; uncondTalk = true; }
            }

            if (d.Name == "OnSatoriLoad" || d.Name == "OnSatoriUnload")
            {
                if (talk)
                {
                    Rep(71, file, line, "error", "＊" + d.Name + " が返すトークは使われません。ここのセリフは表示されません。"
                        + (d.Name == "OnSatoriLoad" ? "起動時に話すなら「＊OnSatoriBoot」" : "終了時に話すなら「＊OnSatoriClose」") + "に書きます。");
                }
            }

            if (d.Name == "OnSecondChange" && d.Cond == null)
            {
                bool say = uncondTalk;
                foreach (LL ll in d.Body)
                {
                    string t = ll.Text;
                    if (t.Length == 0 || t[0] != '＞') { continue; }
                    string[] cols = t.Split('\t');
                    string nm = cols[0].Substring(1).Trim();
                    if ((cols.Length >= 2 && cols[1].Trim().Length > 0) || nm.Length == 0 || nm.IndexOf('（') >= 0) { continue; }
                    List<Def> tg = DefsOf(nm);
                    if (tg == null) { continue; }
                    foreach (Def x in tg)
                    {
                        foreach (LL l2 in x.Body) { if (x.Kind == '＊' && l2.Text.Length > 0 && l2.Text[0] == '：') { say = true; } }
                    }
                }
                if (say)
                {
                    Rep(72, file, line, "warning", "＊OnSecondChange がセリフを返すと、里々内蔵のランダムトークとタイマが止まります。毎秒の処理だけなら、セリフを書かない形にします。"
                        + "秒ごとの処理は「＊OnSatoriSecondChange」に書きます。ランダムトークを使わないなら、このままで構いません。");
                }
            }

            // 73 74 戻る行
            if (d.Name == "OnTalk" || d.Name == "OnChoiceSelect" || d.Name == "OnChoiceSelectEx")
            {
                bool first = true;
                foreach (Def x in DefsOf(d.Name)) { if (x.Kind == '＊') { first = (x == d); break; } }
                if (!first) { continue; }
                bool has = false, wrongNum = false;
                int wrongLine = 0;
                string wrongFile = null;
                string needN = d.Name == "OnChoiceSelectEx" ? "1" : "0";
                foreach (Def x in DefsOf(d.Name))
                {
                    foreach (LL ll in x.Body)
                    {
                        string t = ll.Text;
                        if (t.Length == 0 || t[0] != '＞') { continue; }
                        string[] cols = t.Split('\t');
                        string c0 = NormRef(cols[0].Substring(1));
                        string c1 = cols.Length >= 2 ? NormRef(cols[1]) : "";
                        if (d.Name == "OnTalk")
                        {
                            if (c0 == "（R1）" && c1 == "（R0）") { has = true; }
                        }
                        else if (c0 == "（R" + needN + "）") { has = true; }
                        else if (c0 == "（R0）" || c0 == "（R1）") { wrongNum = true; wrongLine = ll.Idx + 1; wrongFile = x.F.Name; }
                    }
                }
                if (!has)
                {
                    if (d.Name == "OnTalk")
                    {
                        Rep(73, file, line, "warning", "＊OnTalk に「＞（Ｒ１）<TAB>（Ｒ０）」の行がありません。予約したトーク（＄次のトーク）へ移る処理が里々内蔵のものから外れ、予約が話されません。"
                            + "予約を使わないなら、このままで構いません。");
                    }
                    else
                    {
                        Rep(74, wrongNum ? wrongFile : file, wrongNum ? wrongLine : line, "warning", "＊" + d.Name + " に、選ばれた ID のトークへ進む行「＞（Ｒ" + needN + "）」がありません" + (wrongNum ? "（番号が違います）" : "")
                            + "。里々内蔵の、選ばれた選択肢のトークへ進む処理が外れ、選択肢を選んでも先へ進みません。ID は" + (d.Name == "OnChoiceSelect" ? "（Ｒ０）" : "（Ｒ１）") + "です。");
                    }
                }
            }

            // 75 当たり判定のトーク名
            if (Regex.IsMatch(d.Name, @"^[^0-9０-９「].*(なでられ|つつかれ|ころころ)$") && !d.Name.StartsWith("On", StringComparison.Ordinal)
                && !IsTarget(d.Name) && !IsCalled(d.Name) && !readNames.Contains(d.Name))
            {
                Rep(75, file, line, "error", "「＊" + d.Name + "」は、先頭にスコープの番号が無いので、里々が呼ぶ名前になりません。「＊0" + d.Name + "」のように、番号（0 が本体側）から始めます。");
            }

            // 76 77 話しかけへの返事
            int q = d.Name.IndexOf('「');
            if (q >= 0 && d.Name.IndexOf('」') < 0)
            {
                string rest = d.Name.Substring(q + 1);
                string why = null;
                if (!rest.StartsWith("　", StringComparison.Ordinal)) { why = "「の後ろが全角空白ではありません"; }
                else if (Regex.IsMatch(rest, @"[ ,，、､/]")) { why = "単語の区切りが全角空白ではありません"; }
                if (why != null)
                {
                    Rep(76, file, line, "error", "トーク名「" + d.Name + "」は、" + why + "。≫ のあいまい検索に拾われません。「＊ユーザ「　単語　単語」のように、「の後ろと単語の間を全角空白にします。");
                    continue;
                }
                bool sum = false;
                foreach (Assign a in assigns) { if (a.Name == "コミュニケートの検索方法" && a.Val.Trim() == "合計文字数") { sum = true; } }
                string[] words = rest.Split('　');
                int n = 0;
                double best = -1;
                foreach (string w in words)
                {
                    if (w.Length == 0) { continue; }
                    n++;
                    double len = 0;
                    foreach (char ch in w) { len += (ch < 0x80 || (ch >= 0xFF61 && ch <= 0xFF9F)) ? 1 : 2; }
                    best = Math.Max(best, 10 + len / 4);
                }
                if (!sum && n >= 2 && best - (n - 1) < 5)
                {
                    Rep(77, file, line, "warning", "トーク名の単語が " + n + " 個あり、1つ当たっても点が基準の 5 点に届きません（一致 10 点＋長さ÷4 から、不一致の単語 1 つにつき 1 点引かれます）。"
                        + "「＄コミュニケートの検索方法<TAB>合計文字数」にするか、単語を減らします。");
                }
            }
        }
    }

    // （Ｒ１）や（R1）の表記をそろえる
    static string NormRef(string s)
    {
        return FullToHalfDigits(s.Trim().Replace('Ｒ', 'R'));
    }

    static void RunNew()
    {
        BuildSites();
        CheckSymbols();
        CheckLayout();
        CheckNames();
        CheckAssignExprs();
        CheckConds();
        CheckFunctions();
        CheckCalls();
        CheckScript();
        CheckEvents();
    }

    static void ResetNew()
    {
        fdata.Clear(); allDefs.Clear(); defIdx.Clear(); assigns.Clear(); assignBy.Clear(); assignDyn.Clear();
        readNames.Clear(); mentionKeys.Clear(); readPat.Clear(); refs.Clear(); claimed.Clear(); sites.Clear();
        hasChars = false;
    }

    // -----------------------------------------------------------------------
    // 入口
    // -----------------------------------------------------------------------

    // Unicode 版（Mc2XX）は文字列を UTF-16 で持つ
    static bool IsUnicode(string dir)
    {
        return DllHas(dir, "satori_bootconf.txt");
    }

    // ShioriLint を受け付ける里々（Mc206-1 以降）は、イベント名を UTF-16 で持つ
    public static bool HasShioriLint(string dir)
    {
        return DllHas(dir, "ShioriLint");
    }

    static bool DllHas(string dir, string s)
    {
        Encoding latin1 = Encoding.GetEncoding(28591);
        return latin1.GetString(File.ReadAllBytes(Path.Combine(dir, "satori.dll")))
            .Contains(latin1.GetString(Encoding.Unicode.GetBytes(s)));
    }

    static bool IsValidUtf8(byte[] b)
    {
        try { new UTF8Encoding(false, true).GetString(b); return true; }
        catch (DecoderFallbackException) { return false; }
    }

    // 里々がこのファイルを読む文字コードで読む。読まないファイルは null
    static string ReadSatoriText(string path, bool unicode, bool fixedUtf8)
    {
        byte[] b = File.ReadAllBytes(path);
        bool bom = b.Length >= 3 && b[0] == 0xEF && b[1] == 0xBB && b[2] == 0xBF;
        if (fixedUtf8 || (unicode && (bom || IsValidUtf8(b)))) { return new UTF8Encoding(false).GetString(b, bom ? 3 : 0, b.Length - (bom ? 3 : 0)); }
        return bom ? null : Encoding.GetEncoding(932).GetString(b);
    }

    // 1行の先頭「ファイル(行) : 」
    static readonly Regex LOCATION = new Regex(@"^(.+)\((\d+)\) : ");

    // satori は里々の lint の結果（ErrorDescription の各要素）。同じ形なので、そのまま一緒に並べる
    public static string[] Run(string dir, bool dicUtf8, string replacePath, bool repUtf8, string[] satori)
    {
        issues.Clear();
        ErrorCount = 0;
        ResetNew();
        bool unicode = IsUnicode(dir);

        List<string[]> rules = new List<string[]>();
        string repText = File.Exists(replacePath) ? ReadSatoriText(replacePath, unicode, repUtf8) : null;
        if (repText != null)
        {
            foreach (string line in repText.Replace("\r\n", "\n").Split('\n'))
            {
                if (line.Length == 0 || line[0] == '＃') { continue; }
                int tab = line.IndexOf('\t');
                if (tab > 0) { rules.Add(new string[] { line.Substring(0, tab), line.Substring(tab + 1) }); }
            }
        }

        string[] paths = Directory.GetFiles(dir, "dic*.txt", SearchOption.AllDirectories);
        Array.Sort(paths, StringComparer.Ordinal);

        List<string> output = new List<string>();
        if (paths.Length == 0)
        {
            output.Add("dic*.txt が見つかりません: " + dir);
            ErrorCount = 1;
            return output.ToArray();
        }

        Dictionary<string, Dictionary<string, List<string>>> names =
            new Dictionary<string, Dictionary<string, List<string>>>();

        // 1周目: 読み込みと、呼び先を辿るための定義の収集
        defs.Clear();
        List<string[]> loaded = new List<string[]>();
        foreach (string path in paths)
        {
            // 里々の lint と同じく、master からの相対パスを / で区切る
            string fname = path.Substring(dir.Length).TrimStart('\\', '/').Replace('\\', '/');
            string raw;
            try { raw = ReadSatoriText(path, unicode, dicUtf8); }
            catch (Exception ex) { output.Add("読み込み失敗: " + fname + " (" + ex.Message + ")"); continue; }
            if (raw == null) { output.Add("検査しない: " + fname + " (この satori.dll は BOM 付きのファイルを読めません)"); continue; }
            raw = raw.Replace("\r\n", "\n");

            string text = StripComments(MaskEscapes(raw));
            string[] lines = text.Split('\n');

            if (rules.Count > 0)
            {
                for (int i = 0; i < lines.Length; i++)
                {
                    foreach (string[] r in rules) { lines[i] = lines[i].Replace(r[0], r[1]); }
                }
                text = string.Join("\n", lines);
            }

            CollectDefs(lines);
            loaded.Add(new string[] { fname, text });
        }

        // 2周目: 検査
        bool complete = loaded.Count == paths.Length;
        foreach (string[] item in loaded)
        {
            string fname = item[0];
            string text = item[1];
            string[] lines = text.Split('\n');

            List<int> lineStarts = BuildLineStarts(text);

            List<Node> nodes = new List<Node>();
            List<int> unclosed = new List<int>();
            List<int> orphan = new List<int>();
            ScanParens(text, nodes, unclosed, orphan);

            CheckParens(fname, text, lines, lineStarts, unclosed, orphan);

            // 未閉じがあると括弧の範囲を取り違えるので、このファイルは打ち切る
            if (unclosed.Count > 0) { complete = false; continue; }

            CheckSwallow(fname, text, lineStarts, nodes);
            CheckNodes(fname, text, lineStarts, nodes);
            CheckLines(fname, lines);
            CheckRandom(fname, lines);
            CollectNames(fname, lines, names);
            fdata.Add(MakeFile(fname, text, nodes));
        }

        string confPath = Path.Combine(dir, "satori_conf.txt");
        string confText = File.Exists(confPath) ? ReadSatoriText(confPath, unicode, dicUtf8) : null;
        // 読めないファイルや途中で打ち切ったファイルがあると、「どこにも無い」と言えないので、辞書全体を見る検査はしない
        if (complete)
        {
            BuildModel(dir, confText);
            RunNew();
        }
        else { output.Add("括弧が閉じていないか、読めないファイルがあるため、辞書全体を見る検査をしていません。直してから、もう一度通してください。"); }

        CheckDuplicateNames(names);

        // ファイルと行の順に並べる。先頭が「ファイル(行) : 」でない行（件数を省略したという知らせなど）は最後。
        // 同じ位置は元の順（自前が先）を保つ
        issues.AddRange(satori);
        List<KeyValuePair<int, string>> order = new List<KeyValuePair<int, string>>();
        for (int k = 0; k < issues.Count; k++) { order.Add(new KeyValuePair<int, string>(k, issues[k])); }
        order.Sort(delegate(KeyValuePair<int, string> a, KeyValuePair<int, string> b)
        {
            Match ma = LOCATION.Match(a.Value), mb = LOCATION.Match(b.Value);
            if (ma.Success != mb.Success) { return ma.Success ? -1 : 1; }
            int c = 0;
            if (ma.Success)
            {
                c = string.CompareOrdinal(ma.Groups[1].Value, mb.Groups[1].Value);
                if (c == 0) { c = long.Parse(ma.Groups[2].Value).CompareTo(long.Parse(mb.Groups[2].Value)); }
            }
            return (c != 0) ? c : a.Key.CompareTo(b.Key);
        });
        foreach (KeyValuePair<int, string> e in order) { output.Add(e.Value); }
        return output.ToArray();
    }
}
'@

Add-Type -TypeDefinition $code -Language CSharp

$dicUtf8 = $false
$repUtf8 = $false
$bootconf = Join-Path $MasterDir 'satori_bootconf.txt'
if (Test-Path $bootconf) {
    $conf = [IO.File]::ReadAllText($bootconf, [Text.Encoding]::ASCII)
    if ($conf -match 'is_utf8_dic\s*,\s*true'     -or $conf -match 'is_utf8_all\s*,\s*true') { $dicUtf8 = $true }
    if ($conf -match 'is_utf8_replace\s*,\s*true' -or $conf -match 'is_utf8_all\s*,\s*true') { $repUtf8 = $true }
}

# 里々の lint。一時フォルダのコピーで、テスターから送る。
# テスターは別のプロセスで動かす。同じプロセスだと satori.dll が読み込まれたまま残り、一時フォルダを消せない
# ShioriLint を持たない里々は読み込まない
# 段階の失敗を握りつぶすと、検査が抜けたまま成功に見える。段階と理由を $lintFailure に残し、最後に終了コード 1 にする
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('satori_lint_' + [Guid]::NewGuid().ToString('N'))
$copy = Join-Path $tmp 'master'
$res = ''
$hasLint = $null
$lintFailure = $null
$stage = 'ShioriLint を持つかの判定'
$ErrorActionPreference = 'Stop'
try {
    $hasLint = [SatoriLint]::HasShioriLint($MasterDir)
    if ($hasLint) {
        $stage = '一時フォルダへのコピー'
        New-Item -ItemType Directory -Force $copy | Out-Null
        foreach ($n in 'satori.dll', 'satori_bootconf.txt', 'satori_conf.txt', 'replace.txt', 'replace_after.txt') {
            $src = Join-Path $MasterDir $n
            if (Test-Path $src) { Copy-Item $src $copy }
        }
        $full = (Resolve-Path $MasterDir).ProviderPath.TrimEnd('\')
        Get-ChildItem $full -Filter 'dic*.txt' -Recurse -File | ForEach-Object {
            $rel = $_.FullName.Substring($full.Length).TrimStart('\')
            if ($rel -like 'saori\*') { return }
            $dest = Join-Path $copy $rel
            New-Item -ItemType Directory -Force (Split-Path $dest -Parent) | Out-Null
            Copy-Item $_.FullName $dest
        }
        $seq = Join-Path $tmp 'seq.txt'
        [IO.File]::WriteAllText($seq, "[ShioriLint]`r`n", (New-Object System.Text.UTF8Encoding($false)))
        $stage = 'テスターの実行'
        $res = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'satori_runner.ps1') $seq $copy $tmp) -join "`n"
        if ($LASTEXITCODE -ne 0) { throw "テスターが終了コード $LASTEXITCODE で終了しました" }
    }
}
catch { $lintFailure = $stage + ': ' + $_.Exception.Message }
finally {
    $ErrorActionPreference = 'Continue'
    Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
}

# 里々の lint が無いときと、実行できなかったときは、そのことを先頭に出す。出さないと、誤りが無いと読める
$levels = @(); $descs = @()
if (-not $lintFailure) {
    if (-not $hasLint) {
        Write-Output 'この satori.dll は古い版のため、公式の lint（ShioriLint）がありません。存在しない飛び先や引数の個数の誤りは、テスターで見てください。'
    }
    else {
        $section = $res.Substring([Math]::Max(0, $res.IndexOf('========== ShioriLint ==========')))
        if ($section -match '(?m)^SHIORI/3\.0 200') {
            if ($section -match '(?m)^ErrorLevel: (.*)$')       { $levels = $Matches[1] -split [char]1 }
            if ($section -match '(?m)^ErrorDescription: (.*)$') { $descs  = $Matches[1] -split [char]1 }
        }
        else { $lintFailure = '結果の取り出し: 応答に SHIORI/3.0 200 がありません' }
    }
}
if ($lintFailure) {
    Write-Output '里々の lint を実行できませんでした。この検査が抜けています。'
    Write-Output "  $lintFailure"
    if ($res) {
        Write-Output 'テスターの出力:'
        $res -split "`n" | Select-Object -First 20 | ForEach-Object { Write-Output "  $_" }
    }
}

[SatoriLint]::Run($MasterDir, $dicUtf8, (Join-Path $MasterDir 'replace.txt'), $repUtf8, [string[]]$descs) | ForEach-Object { Write-Output $_ }
if ($lintFailure -or [SatoriLint]::ErrorCount -gt 0 -or $levels -contains 'error') { exit 1 } else { exit 0 }

