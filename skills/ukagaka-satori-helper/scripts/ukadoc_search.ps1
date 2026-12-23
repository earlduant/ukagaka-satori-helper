# ukadoc_search.ps1
#
# 伺かの仕様書（UKADOC・里々の仕様書など）を、公開の検索 API で引く。
# 先頭の1件は全文、ほかの候補は題名と id だけを出す（全部の本文を出すと、読む量が増えるため）。
#
#   powershell -ExecutionPolicy Bypass -File ukadoc_search.ps1 <語> [-Source ukadoc|satori_docs]
#   powershell -ExecutionPolicy Bypass -File ukadoc_search.ps1 <候補の id>

param(
    [Parameter(Position=0)][string]$Query,
    [string]$Source
)

if (-not $Query) { [Console]::Error.WriteLine("使い方: ukadoc_search.ps1 <語 または 候補の id> [-Source ukadoc|satori_docs]"); exit 1 }

[Console]::OutputEncoding = New-Object Text.UTF8Encoding $false
$ProgressPreference = 'SilentlyContinue'

function Invoke-DocTool([string]$Name, $Arguments) {
    $body = @{ jsonrpc = '2.0'; id = 1; method = 'tools/call'; params = @{ name = $Name; arguments = $Arguments } } | ConvertTo-Json -Depth 5 -Compress
    # 送信も受信も UTF-8 を明示する。PowerShell 5.1 は、指定しないと日本語を壊す
    $res = Invoke-WebRequest 'https://ssp.shillest.net/ukadoc/mcp' -Method Post -UseBasicParsing -TimeoutSec 30 -ContentType 'application/json' -Headers @{ Accept = 'application/json, text/event-stream' } -Body ([Text.Encoding]::UTF8.GetBytes($body))
    $json = [Text.Encoding]::UTF8.GetString($res.RawContentStream.ToArray()) | ConvertFrom-Json
    $json.result.content[0].text | ConvertFrom-Json
}

try {
    $hits = @()
    $id = $Query
    if ($Query -notmatch '^[a-z_]+:.+/') {
        # 里々のシステム変数は、説明のページが先頭に出にくい。15件あれば、ほぼ候補に入る
        $arguments = @{ query = $Query; limit = 15 }
        if ($Source) { $arguments.source = $Source }
        $found = Invoke-DocTool 'search_docs' $arguments
        $hits = @($found.data | Where-Object { $_ })
        if ($hits.Count -eq 0) { "「$Query」は検索では見つからない。語を短くするか言い換える。それでも無ければ SKILL.md「ページを直接読む」で探す"; exit 0 }
        $id = $hits[0].id
    }
    $doc = (Invoke-DocTool 'get_doc' @{ id = $id }).data
    if (-not $doc) { "id「$id」の項目が無い"; exit 0 }
    $doc.rawUrl
    $doc.content
    if ($hits.Count -gt 1) {
        ""
        "--- ほかの候補（全 $($found.total) 件）"
        $hits | Select-Object -Skip 1 | ForEach-Object { "$($_.title) | $($_.id)" }
    }
} catch {
    [Console]::Error.WriteLine("検索 API を使えない: $($_.Exception.Message)。SKILL.md「ページを直接読む」で引く"); exit 1
}
