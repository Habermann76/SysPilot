# =====================================================================
# McpClient.psm1 - MCP-Client fuer SysPilot
# Spricht MCP (Model Context Protocol) mit stdio- und
# streamableHttp-Servern. Server-Definitionen werden aus den
# vorhandenen MCP-Configs importiert
# (%USERPROFILE%\.codeium\windsurf\mcp_config.json,
#  %USERPROFILE%\.cline\data\settings\cline_mcp_settings.json)
# - Secrets (Tokens) bleiben in den Quelldateien und werden
# zur Laufzeit durchgereicht, nicht kopiert.
# Standard-Server: desktop-commander, powershell, github, browseros-neo.
# =====================================================================

$script:McpConfigPath = Join-Path $env:LOCALAPPDATA 'SysPilot\mcp.json'
$script:McpToolsCache = @{}
$script:McpToolsCacheTime = [datetime]::MinValue
$script:McpDefaultServers = @('desktop-commander','powershell','github','browseros-neo')

function script:Write-SysPilotMcpLog([string]$Msg) {
    if (Get-Command Write-SysPilotLog -ErrorAction SilentlyContinue) { Write-SysPilotLog $Msg }
}

function Read-SysPilotMcpConfig {
    if (Test-Path $script:McpConfigPath) {
        try { return (Get-Content $script:McpConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json) } catch {}
    }
    return [pscustomobject]@{ Disabled = @() }
}

function Write-SysPilotMcpConfig {
    param($Config)
    $dir = Split-Path $script:McpConfigPath -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $Config | ConvertTo-Json -Depth 10 | Set-Content $script:McpConfigPath -Encoding UTF8
}

function ConvertFrom-SysPilotMcpTransport {
    <# Normalisiert die zwei bekannten Config-Formate:
       windsurf:  { command, args, env } | { serverUrl, headers }
       cline:     { transport: { type: stdio|streamableHttp, command, args, url, headers } } #>
    param($Raw)
    $t = $Raw
    if ($Raw.transport) { $t = $Raw.transport }
    $type = $t.type
    if (-not $type) { $type = if ($t.url -or $t.serverUrl) { 'http' } else { 'stdio' } }
    $cmd = $t.command
    $args = @($t.args)
    $env = @{}
    if ($t.env) { foreach ($k in $t.env.PSObject.Properties) { $env[$k.Name] = [string]$k.Value } }
    $url = $t.url; if (-not $url) { $url = $t.serverUrl }
    $headers = @{}
    if ($t.headers) { foreach ($k in $t.headers.PSObject.Properties) { $headers[$k.Name] = [string]$k.Value } }
    return [pscustomobject]@{
        Type = $type; Command = $cmd; Args = $args; Env = $env
        Url = $url; Headers = $headers
    }
}

function Get-SysPilotMcpServers {
    <# Liefert die entdeckten MCP-Server (aus windsurf + cline Configs)
       als normalisierte Objekte. 'Enabled' = in den 4 Standard-Servern
       und nicht in mcp.json deaktiviert. #>
    $found = [ordered]@{}
    $sources = @(
        (Join-Path $env:USERPROFILE '.codeium\windsurf\mcp_config.json'),
        (Join-Path $env:USERPROFILE '.cline\data\settings\cline_mcp_settings.json')
    )
    foreach ($src in $sources) {
        if (-not (Test-Path $src)) { continue }
        try {
            $cfg = Get-Content $src -Raw -Encoding UTF8 | ConvertFrom-Json
            $servers = $cfg.mcpServers
            if (-not $servers) { $servers = $cfg }
            foreach ($prop in $servers.PSObject.Properties) {
                $name = $prop.Name
                if ($found.Contains($name)) { continue }   # windsurf hat Vorrang
                $raw = $prop.Value
                if ($raw.disabled -eq $true) { continue }
                $tr = ConvertFrom-SysPilotMcpTransport $raw
                if (-not $tr.Command -and -not $tr.Url) { continue }
                $found[$name] = [pscustomobject]@{
                    Name = $name; Type = $tr.Type
                    Command = $tr.Command; Args = $tr.Args; Env = $tr.Env
                    Url = $tr.Url; Headers = $tr.Headers; Source = (Split-Path $src -Leaf)
                }
            }
        } catch { Write-SysPilotMcpLog "MCP-Config $src nicht lesbar: $($_.Exception.Message)" }
    }
    # SysPilot-eigene Server (ueber den Install-Katalog installiert,
    # in %LOCALAPPDATA%\SysPilot\mcp.json unter "Servers")
    try {
        $mc0 = Read-SysPilotMcpConfig
        if ($mc0.Servers) {
            foreach ($prop in $mc0.Servers.PSObject.Properties) {
                $name = $prop.Name
                if ($found.Contains($name)) { continue }
                $tr = ConvertFrom-SysPilotMcpTransport $prop.Value
                if (-not $tr.Command -and -not $tr.Url) { continue }
                $found[$name] = [pscustomobject]@{
                    Name = $name; Type = $tr.Type
                    Command = $tr.Command; Args = $tr.Args; Env = $tr.Env
                    Url = $tr.Url; Headers = $tr.Headers; Source = 'syspilot'
                }
            }
        }
    } catch {}
    # Fuer stdio-Commands, die noetigerweise eine Shell brauchen (npx.cmd etc.)
    foreach ($s in $found.Values) {
        if ($s.Type -eq 'stdio' -and $s.Command) {
            $c = $s.Command
            $needsShell = ($c -match '\.(cmd|bat)$') -or ($c -in @('npx','npm','pnpx','yarn'))
            if ($needsShell) {
                $resolved = $c
                if ($c -in @('npx','npm','pnpx','yarn')) {
                    $cmdPath = Get-Command "$c.cmd" -ErrorAction SilentlyContinue
                    if ($cmdPath) { $resolved = $cmdPath.Source } else { $resolved = $c }
                }
                $s.Command = 'cmd.exe'
                $s.Args = @('/d','/c', $resolved) + @($s.Args)
            }
        }
    }
    # Enabled-Status
    $mc = Read-SysPilotMcpConfig
    $disabled = @($mc.Disabled)
    foreach ($s in $found.Values) {
        $isDefault = ($script:McpDefaultServers -contains $s.Name)
        $s | Add-Member -NotePropertyName IsDefault -NotePropertyValue $isDefault -Force
        # Standard-Server + SysPilot-installierte sind aktiv, solange
        # nicht deaktiviert; Fremd-Server (windsurf/cline) nur als STD.
        $s | Add-Member -NotePropertyName Enabled -NotePropertyValue (($isDefault -or $s.Source -eq 'syspilot') -and $disabled -notcontains $s.Name) -Force
    }
    return @($found.Values)
}

function ConvertTo-SysPilotMcpStdioSpawn {
    <# ProcessStartInfo fuer stdio-Server. #>
    param($Server)
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Server.Command
    # ArgumentList gibt es in .NET Framework (PS 5.1) nicht -> Arguments-String
    $psi.Arguments = (@($Server.Args) | ForEach-Object {
        $a = [string]$_
        if ($a -match '\s' -or $a -match '"') {
            '"' + ($a -replace '(\\*)"', '$1$1\"' -replace '(\\+)$', '$1$1') + '"'
        } else { $a }
    }) -join ' '
    $psi.RedirectStandardInput = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    if ($Server.Env) { foreach ($k in $Server.Env.Keys) { try { $psi.EnvironmentVariables[$k] = $Server.Env[$k] } catch {} } }
    return $psi
}

function Invoke-SysPilotMcpStdioRpc {
    <# Ein MCP-Handshake + Request ueber stdio (newline-delimited JSON-RPC).
       Spawned den Server pro Aufruf (zustandslos, robust). #>
    param(
        [Parameter(Mandatory)]$Server,
        [Parameter(Mandatory)][string]$Method,
        $Params = @{},
        [int]$TimeoutSec = 45
    )
    $psi = ConvertTo-SysPilotMcpStdioSpawn $Server
    $p = $null
    try {
        $p = [System.Diagnostics.Process]::Start($psi)
    } catch {
        return @{ Ok=$false; Error="Server-Start fehlgeschlagen: $($_.Exception.Message)" }
    }
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $errBuf = New-Object System.Text.StringBuilder
    # stderr async lesen (verhindert Pipe-Blockade)
    $errTask = $p.StandardError.ReadToEndAsync()
    try {
        $init = @{ jsonrpc='2.0'; id=1; method='initialize'; params=@{
            protocolVersion='2025-06-18'; capabilities=@{}
            clientInfo=@{ name='SysPilot'; version='0.9.5' } } } | ConvertTo-Json -Depth 15 -Compress
        $p.StandardInput.WriteLine($init)
        $p.StandardInput.WriteLine('{"jsonrpc":"2.0","method":"notifications/initialized"}')
        $req = @{ jsonrpc='2.0'; id=2; method=$Method; params=$Params } | ConvertTo-Json -Depth 20 -Compress
        $p.StandardInput.WriteLine($req)
        $p.StandardInput.Flush()
        # Antworten lesen bis id=2 (oder Timeout/Prozess-Ende)
        while ($sw.Elapsed.TotalSeconds -lt $TimeoutSec) {
            if ($p.HasExited) { break }
            $readTask = $p.StandardOutput.ReadLineAsync()
            $remaining = [int](($TimeoutSec - $sw.Elapsed.TotalSeconds) * 1000)
            if ($remaining -le 0) { break }
            if (-not $readTask.Wait($remaining)) { break }
            $line = $readTask.Result
            if (-not $line) { continue }
            try { $msg = $line | ConvertFrom-Json } catch { continue }
            if ($msg.id -ne 2) { continue }   # initialize-Antwort/Notifications ueberspringen
            if ($msg.error) { return @{ Ok=$false; Error="MCP-Fehler: $($msg.error.message)" } }
            return @{ Ok=$true; Result=$msg.result }
        }
        $errTxt = ''
        try { if ($errTask.Wait(1500)) { $errTxt = [string]$errTask.Result } } catch {}
        if (-not $errTxt) { $errTxt = '' }
        return @{ Ok=$false; Error="Timeout (${TimeoutSec}s) oder kein Response. stderr: $($errTxt.Substring(0,[Math]::Min(300,$errTxt.Length)))" }
    } catch {
        return @{ Ok=$false; Error="MCP-Aufruf fehlgeschlagen: $($_.Exception.Message)" }
    } finally {
        try { if ($p -and -not $p.HasExited) { $p.Kill() } } catch {}
        try { if ($p) { $p.Dispose() } } catch {}
    }
}

function ConvertFrom-SysPilotMcpHttpBody {
    <# Parst MCP-HTTP-Response: application/json oder text/event-stream. #>
    param($Response)
    $ct = ''
    try { $ct = [string]$Response.Headers['Content-Type'] } catch {}
    $body = [string]$Response.Content
    if ($ct -match 'text/event-stream' -or $body -match '(?m)^data:') {
        $msgs = @()
        foreach ($ln in ($body -split "`n")) {
            $ln = $ln.Trim()
            if ($ln.StartsWith('data:')) {
                $payload = $ln.Substring(5).Trim()
                if ($payload -and $payload -ne '[DONE]') {
                    try { $msgs += ($payload | ConvertFrom-Json) } catch {}
                }
            }
        }
        return $msgs
    }
    try { return @($body | ConvertFrom-Json) } catch { return @() }
}

function Invoke-SysPilotMcpHttpPost {
    <# POST mit hartem Timeout via HttpClient + fruehem SSE-Abbruch:
       streamable-http-Server halten den Event-Stream oft offen -
       Invoke-WebRequest wartet auf das Stream-Ende und haengt.
       Liest inkrementell und stoppt, sobald die gewuenschte
       JSON-RPC-id im Stream erscheint (-StopOnId). #>
    param(
        [Parameter(Mandatory)]$Client,
        [Parameter(Mandatory)][string]$Url,
        [Parameter(Mandatory)][hashtable]$Headers,
        [Parameter(Mandatory)][string]$Body,
        [int]$TimeoutSec = 45,
        [int]$StopOnId = 0,
        [switch]$NoBody
    )
    $req = $null; $resp = $null; $cts = $null
    try {
        $req = New-Object System.Net.Http.HttpRequestMessage([System.Net.Http.HttpMethod]::Post, $Url)
        foreach ($k in $Headers.Keys) {
            try { [void]$req.Headers.TryAddWithoutValidation([string]$k, [string]$Headers[$k]) } catch {}
        }
        $req.Content = New-Object System.Net.Http.StringContent($Body, [System.Text.Encoding]::UTF8, 'application/json')
        $cts = New-Object System.Threading.CancellationTokenSource
        $cts.CancelAfter([TimeSpan]::FromSeconds($TimeoutSec))
        $resp = $Client.SendAsync($req, [System.Net.Http.HttpCompletionOption]::ResponseHeadersRead, $cts.Token).GetAwaiter().GetResult()
        $status = [int]$resp.StatusCode
        $hdrs = @{}
        foreach ($h in $resp.Headers) { $hdrs[$h.Key] = ($h.Value -join ', ') }
        foreach ($h in $resp.Content.Headers) { if (-not $hdrs.ContainsKey($h.Key)) { $hdrs[$h.Key] = ($h.Value -join ', ') } }
        $ct = ''
        try { $ct = [string]$resp.Content.Headers.ContentType.MediaType } catch {}
        $ms = New-Object System.IO.MemoryStream
        $sseAll = New-Object System.Text.StringBuilder
        $parsedLen = 0
        $found = $false
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        if (-not $NoBody) {
            $stream = $resp.Content.ReadAsStreamAsync().GetAwaiter().GetResult()
            $buf = New-Object byte[] 16384
            $isSse = ($ct -match 'event-stream')
            while (-not $found -and $sw.Elapsed.TotalSeconds -lt $TimeoutSec) {
                $readTask = $stream.ReadAsync($buf, 0, $buf.Length, $cts.Token)
                if (-not $readTask.Wait(1000)) { continue }
                $n = $readTask.Result
                if ($n -le 0) { break }
                [void]$ms.Write($buf, 0, $n)
                if ($isSse -and $StopOnId -gt 0) {
                    # Nur komplette Zeilen parsen - "id" kann in einem
                    # fruehen Chunk auftauchen, bevor das JSON fertig ist.
                    $chunk = [System.Text.Encoding]::UTF8.GetString($buf, 0, $n)
                    [void]$sseAll.Append($chunk)
                    $allTxt = $sseAll.ToString()
                    $lastNl = $allTxt.LastIndexOf("`n")
                    if ($lastNl -le $parsedLen) { continue }
                    $complete = $allTxt.Substring($parsedLen, $lastNl - $parsedLen)
                    $parsedLen = $lastNl
                    foreach ($ln in ($complete -split "`n")) {
                        $t = $ln.Trim()
                        if (-not $t.StartsWith('data:')) { continue }
                        $pl = $t.Substring(5).Trim()
                        if (-not $pl -or $pl -eq '[DONE]') { continue }
                        try {
                            $m = $pl | ConvertFrom-Json
                            if ($m.id -eq $StopOnId) { $found = $true; break }
                        } catch {}
                    }
                }
            }
        }
        return @{ Ok=$true; Status=$status; Headers=$hdrs; ContentType=$ct
                   Body=[System.Text.Encoding]::UTF8.GetString($ms.ToArray()) }
    } catch {
        # AggregateException (Task.Wait) bis zur eigentlichen Ursache
        # auspacken - sonst erscheint nur "Mindestens ein Fehler".
        $ex = $_.Exception
        while ($ex.InnerException) { $ex = $ex.InnerException }
        $msg = [string]$ex.Message
        if (-not $msg) { $msg = [string]$_.Exception.Message }
        return @{ Ok=$false; Error=$msg }
    } finally {
        try { if ($cts) { $cts.Cancel(); $cts.Dispose() } } catch {}
        try { if ($resp) { $resp.Dispose() } } catch {}
        try { if ($req) { $req.Dispose() } } catch {}
    }
}

function Invoke-SysPilotMcpHttpRpc {
    <# MCP-Request ueber streamableHttp. Macht initialize (Session-ID),
       notifications/initialized, dann den eigentlichen Request.
       Nutzt Invoke-SysPilotMcpHttpPost (harter Timeout, SSE-Abbruch). #>
    param(
        [Parameter(Mandatory)]$Server,
        [Parameter(Mandatory)][string]$Method,
        $Params = @{},
        [int]$TimeoutSec = 45
    )
    if (-not ('System.Net.Http.HttpClient' -as [type])) { Add-Type -AssemblyName System.Net.Http }
    $headers = @{
        'Accept' = 'application/json, text/event-stream'
        'Content-Type' = 'application/json'
    }
    foreach ($k in $Server.Headers.Keys) { $headers[$k] = $Server.Headers[$k] }
    $client = New-Object System.Net.Http.HttpClient
    $client.Timeout = [TimeSpan]::FromSeconds($TimeoutSec + 10)
    try {
        # 1) initialize
        $initBody = @{ jsonrpc='2.0'; id=1; method='initialize'; params=@{
            protocolVersion='2025-06-18'; capabilities=@{}
            clientInfo=@{ name='SysPilot'; version='0.9.5' } } } | ConvertTo-Json -Depth 15 -Compress
        $r1 = Invoke-SysPilotMcpHttpPost -Client $client -Url $Server.Url -Headers $headers -Body $initBody -TimeoutSec $TimeoutSec -StopOnId 1
        if (-not $r1.Ok) { return @{ Ok=$false; Error="initialize: $($r1.Error)" } }
        if ($r1.Status -ge 400) {
            $b = [string]$r1.Body; if ($b.Length -gt 200) { $b = $b.Substring(0,200) }
            return @{ Ok=$false; Error="initialize HTTP $($r1.Status): $b" }
        }
        $sessionId = $null
        foreach ($hk in @('Mcp-Session-Id','mcp-session-id')) {
            if ($r1.Headers.ContainsKey($hk)) { $sessionId = [string]$r1.Headers[$hk]; break }
        }
        if ($sessionId) { $headers['Mcp-Session-Id'] = $sessionId }
        # 2) initialized-Notification (kurzer Timeout, Fehler egal)
        try {
            Invoke-SysPilotMcpHttpPost -Client $client -Url $Server.Url -Headers $headers `
                -Body '{"jsonrpc":"2.0","method":"notifications/initialized"}' `
                -TimeoutSec ([Math]::Min(15,$TimeoutSec)) -NoBody | Out-Null
        } catch {}
        # 3) eigentlicher Request - StopOnId 2 beendet den SSE-Stream
        #    frueh, sobald die Antwort da ist (Server haelt Stream offen).
        $reqBody = @{ jsonrpc='2.0'; id=2; method=$Method; params=$Params } | ConvertTo-Json -Depth 20 -Compress
        $r2 = Invoke-SysPilotMcpHttpPost -Client $client -Url $Server.Url -Headers $headers -Body $reqBody -TimeoutSec $TimeoutSec -StopOnId 2
        if (-not $r2.Ok) { return @{ Ok=$false; Error="request: $($r2.Error)" } }
        if ($r2.Status -ge 400) {
            $b = [string]$r2.Body; if ($b.Length -gt 200) { $b = $b.Substring(0,200) }
            return @{ Ok=$false; Error="request HTTP $($r2.Status): $b" }
        }
        # Response parsen: SSE (data:-Zeilen) oder reines JSON
        $msgs = @()
        $body = [string]$r2.Body
        if ($r2.ContentType -match 'event-stream' -or $body -match '(?m)^data:') {
            foreach ($ln in ($body -split "`n")) {
                $ln = $ln.Trim()
                if ($ln.StartsWith('data:')) {
                    $payload = $ln.Substring(5).Trim()
                    if ($payload -and $payload -ne '[DONE]') {
                        try { $msgs += ($payload | ConvertFrom-Json) } catch {}
                    }
                }
            }
        } else {
            try { $msgs = @($body | ConvertFrom-Json) } catch {}
        }
        foreach ($m in $msgs) {
            if ($m.id -eq 2) {
                if ($m.error) { return @{ Ok=$false; Error="MCP-Fehler: $($m.error.message)" } }
                return @{ Ok=$true; Result=$m.result }
            }
        }
        return @{ Ok=$false; Error='HTTP-Response ohne passendes Resultat' }
    } finally {
        try { $client.Dispose() } catch {}
    }
}

function Invoke-SysPilotMcpRpc {
    <# Dispatcher: stdio oder http. #>
    param(
        [Parameter(Mandatory)]$Server,
        [Parameter(Mandatory)][string]$Method,
        $Params = @{},
        [int]$TimeoutSec = 45
    )
    if ($Server.Type -eq 'stdio') { return Invoke-SysPilotMcpStdioRpc -Server $Server -Method $Method -Params $Params -TimeoutSec $TimeoutSec }
    return Invoke-SysPilotMcpHttpRpc -Server $Server -Method $Method -Params $Params -TimeoutSec $TimeoutSec
}

function Get-SysPilotMcpTools {
    <# tools/list aller enabled Server (10-Min-Speicher-Cache,
       30-Min-Datei-Cache, beides geteilt zwischen Runspaces). #>
    param([switch]$Refresh)
    $cacheFile = Join-Path $env:TEMP 'syspilot-mcp-tools.json'
    if (-not $Refresh) {
        if ($script:McpToolsCache.Count -gt 0 -and ((Get-Date) - $script:McpToolsCacheTime).TotalMinutes -lt 10) {
            return $script:McpToolsCache
        }
        if (Test-Path $cacheFile) {
            try {
                $disk = Get-Content $cacheFile -Raw -Encoding UTF8 | ConvertFrom-Json
                $age = ((Get-Date) - [datetime]$disk.Time).TotalMinutes
                if ($age -lt 30 -and $disk.Tools) {
                    $script:McpToolsCache = @($disk.Tools | ForEach-Object {
                        [pscustomobject]@{ Server=$_.Server; Name=$_.Name; Description=[string]$_.Description; Parameters=$_.Parameters }
                    })
                    $script:McpToolsCacheTime = Get-Date
                    return $script:McpToolsCache
                }
            } catch {}
        }
    }
    $tools = @()
    $servers = @(Get-SysPilotMcpServers | Where-Object { $_.Enabled })
    if ($servers.Count -le 1) {
        foreach ($s in $servers) {
            $r = Invoke-SysPilotMcpRpc -Server $s -Method 'tools/list' -Params @{} -TimeoutSec 20
            if ($r.Ok -and $r.Result.tools) {
                foreach ($t in $r.Result.tools) {
                    $tools += [pscustomobject]@{ Server=$s.Name; Name=$t.name; Description=[string]$t.description; Parameters=$t.inputSchema }
                }
            } else {
                Write-SysPilotMcpLog "MCP $($s.Name): tools/list fehlgeschlagen - $($r.Error)"
            }
        }
    } else {
        # Parallel: jeder Server bekommt einen eigenen Runspace -
        # seriell waren es bis zu 25s x Server (messbar ~26s).
        $modPath = $PSCommandPath
        $pool = [runspacefactory]::CreateRunspacePool(1, [Math]::Min(8, $servers.Count))
        try {
            $pool.Open()
            $handles = @()
            foreach ($s in $servers) {
                $ps = [powershell]::Create()
                $ps.RunspacePool = $pool
                [void]$ps.AddScript({
                    param($mod, $srv)
                    Import-Module $mod -Force -ErrorAction SilentlyContinue -WarningAction SilentlyContinue
                    $r = Invoke-SysPilotMcpRpc -Server $srv -Method 'tools/list' -Params @{} -TimeoutSec 20
                    if ($r.Ok -and $r.Result.tools) {
                        foreach ($t in @($r.Result.tools)) {
                            [pscustomobject]@{ Server=$srv.Name; Name=$t.name; Description=[string]$t.description; Parameters=$t.inputSchema }
                        }
                    }
                }).AddArgument($modPath).AddArgument($s)
                $handles += @{ Ps=$ps; Srv=$s; H=$ps.BeginInvoke() }
            }
            foreach ($h in $handles) {
                try {
                    $tl = @($h.Ps.EndInvoke($h.H))
                    foreach ($t in $tl) { $tools += $t }
                } catch { Write-SysPilotMcpLog "MCP $($h.Srv.Name): paralleler tools/list-Fehler - $($_.Exception.Message)" }
                try { $h.Ps.Dispose() } catch {}
            }
        } finally {
            try { $pool.Close(); $pool.Dispose() } catch {}
        }
    }
    $script:McpToolsCache = $tools
    $script:McpToolsCacheTime = Get-Date
    try {
        @{ Time=(Get-Date).ToString('o'); Tools=$tools } | ConvertTo-Json -Depth 15 -Compress |
            Set-Content $cacheFile -Encoding UTF8
    } catch {}
    return $tools
}

function Get-SysPilotMcpChatToolDefs {
    <# OpenAI-kompatible Tool-Definitionen fuer Invoke-SysPilotAiChat.
       Namen werden zu mcp_<server>_<tool> sanitisiert; die Rueckgabe
       enthaelt die Original-Mapping-Daten. Max. 24 Tools (Prompt-Groesse). #>
    # Lokale SysPilot-Werkzeuge (UIA etc.) haben Vorrang - sie belegen
    # zuerst Slots, externe MCP-Tools fuellen den Rest bis max. 24.
    $localDefs = @()
    if (Get-Command Get-SysPilotLocalMcpToolDefs -ErrorAction SilentlyContinue) {
        try { $localDefs = @(Get-SysPilotLocalMcpToolDefs) } catch { $localDefs = @() }
    }
    $tools = @(Get-SysPilotMcpTools | Select-Object -First ([Math]::Max(0, 24 - $localDefs.Count)))
    $defs = @($localDefs)
    foreach ($t in $tools) {
        $safe = ("mcp_{0}_{1}" -f $t.Server, $t.Name) -replace '[^a-zA-Z0-9_-]','_'
        if ($safe.Length -gt 64) { $safe = $safe.Substring(0,64) }
        $defs += [pscustomobject]@{
            OpenAiName  = $safe
            Server      = $t.Server
            Tool        = $t.Name
            Description = "[$($t.Server)] $($t.Description)"
            Parameters  = $t.Parameters
        }
    }
    return $defs
}

function ConvertTo-SysPilotMcpOpenAiTools {
    param([object[]]$Defs)
    return @($Defs | ForEach-Object {
        $desc = [string]$_.Description
        if ($desc.Length -gt 1024) { $desc = $desc.Substring(0,1024) }
        $schema = $_.Parameters
        if (-not $schema) { $schema = @{ type='object'; properties=@{} } }
        @{
            type = 'function'
            function = @{
                name = $_.OpenAiName
                description = $desc
                parameters = $schema
            }
        }
    })
}

function Find-SysPilotMcpToolDef {
    param([Parameter(Mandatory)][string]$OpenAiName)
    return @(Get-SysPilotMcpChatToolDefs) | Where-Object { $_.OpenAiName -eq $OpenAiName } | Select-Object -First 1
}

function Invoke-SysPilotMcpTool {
    <# Fuehrt ein MCP-Tool aus. -Server/-Tool per Originalnamen,
       -Arguments als Hashtable oder JSON-String. #>
    param(
        [Parameter(Mandatory)][string]$Server,
        [Parameter(Mandatory)][string]$Tool,
        $Arguments = @{},
        [int]$TimeoutSec = 60
    )
    # Lokaler Pseudo-Server 'syspilot-local' (UIA-Werkzeuge aus
    # UiAutomation.psm1) - kein externer MCP-Server noetig.
    if ($Server -eq 'syspilot-local') {
        if (-not (Get-Command Invoke-SysPilotLocalMcpTool -ErrorAction SilentlyContinue)) {
            return @{ Ok=$false; Server=$Server; Tool=$Tool; Text=''; Error='UiAutomation-Modul nicht geladen' }
        }
        $lah = @{}
        if ($Arguments -is [string]) { try { $Arguments | ConvertFrom-Json | ForEach-Object { $_.PSObject.Properties } | ForEach-Object { $lah[$_.Name] = $_.Value } } catch {} }
        elseif ($Arguments) { foreach ($lk in $Arguments.Keys) { $lah[$lk] = $Arguments[$lk] } }
        $lr = Invoke-SysPilotLocalMcpTool -Tool $Tool -Arguments $lah
        return @{ Ok=[bool]$lr.Ok; Server=$Server; Tool=$Tool; Text=[string]$lr.Text; Error=[string]$lr.Error }
    }
    $srv = @(Get-SysPilotMcpServers) | Where-Object { $_.Name -eq $Server } | Select-Object -First 1
    if (-not $srv) { return @{ Ok=$false; Server=$Server; Tool=$Tool; Text=''; Error="Server nicht gefunden: $Server" } }
    $argHash = @{}
    if ($Arguments -is [string]) { try { $Arguments | ConvertFrom-Json | ForEach-Object { $_.PSObject.Properties } | ForEach-Object { $argHash[$_.Name] = $_.Value } } catch {} }
    elseif ($Arguments) { foreach ($k in $Arguments.Keys) { $argHash[$k] = $Arguments[$k] } }
    $r = Invoke-SysPilotMcpRpc -Server $srv -Method 'tools/call' -Params @{ name=$Tool; arguments=$argHash } -TimeoutSec $TimeoutSec
    if (-not $r.Ok) { return @{ Ok=$false; Server=$Server; Tool=$Tool; Text=''; Error=$r.Error } }
    # content[] -> Text extrahieren
    $txt = ''
    if ($r.Result.content) {
        $parts = @()
        foreach ($c in $r.Result.content) {
            if ($c.text) { $parts += [string]$c.text }
            elseif ($c.type -eq 'text') { $parts += [string]$c.text }
        }
        $txt = ($parts -join "`n")
    }
    if (-not $txt -and $r.Result) { $txt = ($r.Result | ConvertTo-Json -Depth 10 -Compress) }
    return @{ Ok=$true; Server=$Server; Tool=$Tool; Text=$txt; Error='' }
}

function Get-SysPilotMcpInstallCatalog {
    <# Katalog bekannter MCP-Server (npm/npx-basiert), die per
       "Installieren" in die SysPilot-Config geschrieben werden.
       Env-Hinweise markiert, was zusaetzlich noetig ist. #>
    return @(
        @{ Name='filesystem'; Package='@modelcontextprotocol/server-filesystem'; Args='C:\\ D:\\'; Desc='Datei-Zugriff auf lokale Laufwerke (Args = erlaubte Pfade)'; NeedsArgs=$true }
        @{ Name='fetch';      Package='@modelcontextprotocol/server-fetch';      Args=''; Desc='HTTP-Downloads/Webseiten fuer die KI'; NeedsArgs=$false }
        @{ Name='memory';     Package='@modelcontextprotocol/server-memory';     Args=''; Desc='Persistenter Wissensspeicher zwischen Chats'; NeedsArgs=$false }
        @{ Name='time';       Package='@modelcontextprotocol/server-time';       Args=''; Desc='Aktuelle Zeit/Daten fuer die KI'; NeedsArgs=$false }
        @{ Name='sequential-thinking'; Package='@modelcontextprotocol/server-sequential-thinking'; Args=''; Desc='Strukturierte Denk-Kette fuer komplexe Aufgaben'; NeedsArgs=$false }
        @{ Name='github';     Package='@modelcontextprotocol/server-github';     Args=''; Desc='GitHub-Issues/PRs/Repos (braucht GITHUB_PERSONAL_ACCESS_TOKEN)'; NeedsArgs=$false; NeedsToken=$true }
        @{ Name='everything'; Package='@modelcontextprotocol/server-everything'; Args=''; Desc='Demo/Referenz-Server (alle Features)'; NeedsArgs=$false }
        @{ Name='sqlite';     Package='@modelcontextprotocol/server-sqlite';     Args=''; Desc='SQLite-Datenbank-Abfragen (Args = Pfad zur .db)'; NeedsArgs=$true }
        # --- Erweiterung: kostenlose Server ohne API-Key ---
        @{ Name='git';        Package='@modelcontextprotocol/server-git';        Args=''; Desc='Git-Operationen: Status, Diff, Log, Branch (lokales Repo als Args)'; NeedsArgs=$true }
        @{ Name='puppeteer';  Package='@modelcontextprotocol/server-puppeteer';  Args=''; Desc='Browser-Automation: Seiten oeffnen, klicken, scrapen (Headless Chrome)'; NeedsArgs=$false }
        @{ Name='playwright'; Package='@playwright/mcp';                        Args=''; Desc='Microsoft Playwright MCP: Browser-Steuerung, Screenshots, Accessibility-Snapshots'; NeedsArgs=$false }
        @{ Name='context7';   Package='@upstash/context7-mcp';                   Args=''; Desc='Aktuelle Library-Doku (React, Next.js u.v.m.) fuer die KI - kostenlos ohne Key'; NeedsArgs=$false }
        @{ Name='desktop-commander'; Package='@wonderwhy-er/desktop-commander';  Args=''; Desc='Dateien + Terminal + Suche auf diesem PC fuer die KI (wie hier genutzt)'; NeedsArgs=$false }
        @{ Name='brave-search'; Package='@modelcontextprotocol/server-brave-search'; Args=''; Desc='Web-Suche fuer die KI (braucht BRAVE_API_KEY - kostenlos auf brave.com/search/api)'; NeedsArgs=$false; NeedsToken=$true }
        # --- Windows + Browser-Steuerung ---
        @{ Name='windows-mcp'; Runtime='uvx'; Package='windows-mcp'; Args=''; Desc='Windows-MCP (CursorTouch): steuert Windows direkt - Fenster, Klicks, Tippen, PowerShell via UIA. Benotigt uv (winget install astral-sh.uv)'; NeedsArgs=$false }
        @{ Name='playwright-extension'; Package='@playwright/mcp'; Args='--extension'; Desc='Playwright MCP als Browser-Extension: verbindet sich mit laufenden Tabs + Login-Sessions (Playwright Extension noetig)'; NeedsArgs=$false }
        @{ Name='chrome-devtools-mcp'; Package='chrome-devtools-mcp'; Args=''; Desc='Google Chrome DevTools MCP: Browser-Steuerung, Performance-Traces, Netzwerk-Analyse (kostenlos, offiziell)'; NeedsArgs=$false }
    )
}

function Find-SysPilotMcpRemoteServers {
    <# Kostenlose MCP-Kataloge aus dem Web (keine Bezahl-API noetig):
       1) GitHub-Suche topic:mcp-server (API, keine Auth, ~10 req/min)
       2) awesome-mcp-servers README (kuratiert, npm-Paketnamen -> npx)
       Gibt vereinheitlichte Treffer zurueck: Name, Desc, Package
       (falls als npx installierbar erkennbar), RepoUrl, Source, Stars. #>
    param([string]$Query = '', [int]$Limit = 25)
    if (-not $Query) {
        $hit = Get-SysPilotMcpCatalogCached -Key 'awesome' -TtlHours 12
        if ($null -ne $hit -and @($hit).Count -gt 0) { return @($hit | Select-Object -First $Limit) }
    }
    $out = @()
    $headers = @{ 'User-Agent' = 'SysPilot-McpCatalog'; 'Accept' = 'application/vnd.github+json' }
    # 1) awesome-mcp-servers: README parsen (Linktext = oft npm-Paket)
    try {
        $md = Invoke-RestMethod -Uri 'https://raw.githubusercontent.com/punkpeye/awesome-mcp-servers/main/README.md' -TimeoutSec 20 -Headers $headers -ErrorAction Stop
        $qLower = $Query.ToLower()
        $curCat = ''
        foreach ($line in ($md -split "`r?`n")) {
            # Sektions-Header (## Filesystem, ## Search ...) = Kategorie
            if ($line -match '^\s{0,3}#{2,4}\s+(.+?)\s*$') { $curCat = $Matches[1].Trim(); continue }
            if ($line -notmatch '^\s*[-*]\s*\[([^\]]+)\]\((https?://[^)]+)\)\s*-\s*(.+)$') { continue }
            $pkg = $Matches[1].Trim(); $url = $Matches[2].Trim(); $desc = $Matches[3].Trim()
            if ($qLower -and "$pkg $desc".ToLower() -notmatch [regex]::Escape($qLower)) { continue }
            # npm-Paket (@scope/name oder name) vs. GitHub-Shorthand (owner/repo)
            $npmPkg = ''
            if ($pkg -match '^@[\w.-]+/[\w.-]+$') { $npmPkg = $pkg }
            elseif ($pkg -match '^[\w.-]+$') { $npmPkg = $pkg }
            elseif ($pkg -match '^[\w.-]+/[\w.-]+$') { $npmPkg = "github:$pkg" }
            $out += [pscustomobject]@{
                Name = ($pkg -replace '^@.*/','' -replace '^github:',''); Desc = $desc.Substring(0,[Math]::Min(160,$desc.Length))
                Package = $npmPkg; RepoUrl = $url
                Source = 'awesome-mcp'; Stars = 0; Category = $curCat
            }
            if ($out.Count -ge $Limit) { break }
        }
    } catch { Write-SysPilotMcpLog "awesome-mcp fetch: $($_.Exception.Message)" }
    # 2) GitHub topic-Suche (nur wenn Query oder als Ergaenzung die Top-Treffer)
    try {
        $q = 'topic:mcp-server'
        if ($Query) { $q += ' ' + (($Query -split '\s+') -join ' ') }
        $uri = 'https://api.github.com/search/repositories?q=' + [uri]::EscapeDataString($q) + '&sort=stars&order=desc&per_page=' + [Math]::Min(15,$Limit)
        $gh = Invoke-RestMethod -Uri $uri -TimeoutSec 20 -Headers $headers -ErrorAction Stop
        foreach ($it in @($gh.items)) {
            if (-not $it.full_name) { continue }
            $out += [pscustomobject]@{
                Name = ($it.name -replace '[^\w.-]','-'); Desc = ([string]$it.description)
                Package = ''; RepoUrl = [string]$it.html_url
                Source = 'github'; Stars = [int]$it.stargazers_count
            }
        }
    } catch { Write-SysPilotMcpLog "github mcp search: $($_.Exception.Message)" }
    # Dedupe nach Name,awesome zuerst (hat Package), dann Sortierung
    $seen=@{}; $res=@()
    foreach ($r in $out) { $k=$r.Name.ToLower(); if(-not $seen.ContainsKey($k)){$seen[$k]=1;$res+=$r} }
    $sorted = @($res | Sort-Object @{ Expression = { if ($_.Package) { 0 } else { 1 } } }, @{ Expression = { -[double]$_.Stars } })
    if (-not $Query -and $sorted.Count -gt 0) { Set-SysPilotMcpCatalogCacheEntry -Key 'awesome' -Items $sorted }
    return @($sorted | Select-Object -First $Limit)
}

function Get-SysPilotMcpAutoCategory {
    <# Ordnet einen MCP-Server per Keyword-Matching einer Kategorie
       zu (fuer Kataloge ohne-native Kategorien wie die offizielle
       Registry oder Smithery). #>
    param([Parameter(Mandatory)][string]$Text)
    $t = $Text.ToLower()
    $rules = @(
        @{ Cat='Dateien & System';       Re='file|filesystem|directory|folder|path|disk|storage|backup|sync|mount|ftp|sftp|ssh|terminal|shell|process|sysadmin|windows|linux|macos|os\b' }
        @{ Cat='Kommunikation';          Re='slack|discord|telegram|whatsapp|email|mail|smtp|imap|calendar|notion|teams|chat|message|notification|webhook|twilio|matrix' }
        @{ Cat='Browser & Web';          Re='browser|chrome|playwright|puppeteer|selenium|\bweb\b|http|fetch|crawl|scrap|url|link|html|dom|navigate|\bpage\b|\btab\b' }
        @{ Cat='Entwicklung & Git';      Re='git|github|gitlab|code|repo|commit|branch|diff|ide|editor|lint|test|debug|compile|build|deploy|docker|kubernetes|k8s|terraform|ansible|ci\b|cd\b|devops|pipeline|api\b|rest|graphql|swagger|openapi' }
        @{ Cat='KI & LLM';               Re='llm|gpt|claude|gemini|openai|anthropic|model|ai\b|agent|prompt|completion|inference|ollama|lmstudio|copilot|chatgpt|machine.learning|neural|deepseek|mistral|llama' }
        @{ Cat='Suche & Daten';          Re='search|grep|find|query|database|sql|sqlite|postgres|mysql|mongo|redis|elastic|vector|embed|rag|index|catalog|lookup' }
        @{ Cat='Bilder & Medien';        Re='image|img|photo|picture|video|audio|music|media|ffmpeg|screenshot|ocr|vision|diagram|chart|graph|draw|canvas|pdf|docx|office|excel|word|powerpoint|presentation' }
        @{ Cat='Cloud & Infrastruktur';  Re='aws|azure|gcp|google.cloud|cloud|server|hosting|domain|dns|ssl|cert|vpn|proxy|network|firewall|monitor|metric|log|observ|sentry|datadog|grafana|prometheus|kubernetes|helm|vercel|netlify|supabase|firebase|stripe|payment' }
        @{ Cat='Spiele & Streaming';     Re='game|steam|twitch|youtube|spotify|stream|vod|minecraft|roblox' }
        @{ Cat='Produktivitaet & Notizen';Re='todo|task|note|notes|journal|book|read|write|wiki|docs|documentation|knowledge|memory|reminder|habit|focus|time.track|pomodoro' }
        @{ Cat='Finanzen & Handel';       Re='stock|trade|trading|crypto|bitcoin|forex|finance|bank|invoice|expense|budget|shop|commerce|product|amazon|ebay|price|deal' }
        @{ Cat='Smart Home & IoT';        Re='home|iot|device|sensor|smart|mqtt|zigbee|zwave|hue|nest|thermostat|camera|doorbell|vacuum|roomba' }
        @{ Cat='Wissenschaft & Analyse';  Re='science|research|math|statistic|analysis|experiment|lab|weather|geo|map|location|translate|language|nlp|sentiment' }
        @{ Cat='Sicherheit & Auth';       Re='auth|oauth|sso|jwt|key|secret|vault|encrypt|decrypt|password|security|permission|role|access.control|audit|compliance|gdpr|privacy' }
        @{ Cat='Soziale & Content';       Re='social|twitter|x\.com|instagram|facebook|linkedin|reddit|tiktok|blog|cms|wordpress|content|marketing|seo|analytics|newsletter' }
    )
    foreach ($r in $rules) { if ($t -match $r.Re) { return $r.Cat } }
    return 'Sonstiges'
}

# =====================================================================
# KATALOG-DISK-CACHE (%LOCALAPPDATA%\SysPilot\mcp-catalog-cache.json)
# Remote-Kataloge (Registry/Smithery/awesome-GitHub) werden beim
# SysPilot-Start im Hintergrund geholt und gecacht - der Manager
# oeffnet dann sofort statt Dutzende Sekunden zu warten.
# =====================================================================
function Get-SysPilotMcpCatalogCacheFile {
    Join-Path $env:LOCALAPPDATA 'SysPilot\mcp-catalog-cache.json'
}

function Read-SysPilotMcpCatalogCache {
    $f = Get-SysPilotMcpCatalogCacheFile
    if (Test-Path $f) {
        try { return (Get-Content $f -Raw -Encoding UTF8 | ConvertFrom-Json) } catch {}
    }
    return $null
}

function Write-SysPilotMcpCatalogCache {
    param($Cache)
    try {
        $dir = Split-Path (Get-SysPilotMcpCatalogCacheFile) -Parent
        if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
        $Cache | ConvertTo-Json -Depth 8 -Compress |
            Set-Content (Get-SysPilotMcpCatalogCacheFile) -Encoding UTF8
    } catch {}
}

function Get-SysPilotMcpCatalogCached {
    <# Liefert gecachte Katalog-Treffer wenn frischer als TTL.
       $null = Cache veraltet/leer -> Live-Fetch. #>
    param([Parameter(Mandatory)][string]$Key, [int]$TtlHours = 12)
    $c = Read-SysPilotMcpCatalogCache
    if (-not $c) { return $null }
    $e = $c.$Key
    if (-not $e -or -not $e.Items -or -not $e.Fetched) { return $null }
    $age = (Get-Date) - [datetime]$e.Fetched
    if ($age.TotalHours -ge $TtlHours) { return $null }
    return @($e.Items)
}

function Set-SysPilotMcpCatalogCacheEntry {
    <# Schreibt einen Katalog-Stand in den Disk-Cache (merged pro Key).
       Category wird gleich mitklassifiziert - beim Laden im Manager
       muss dann nichts mehr auf dem UI-Thread regexen. #>
    param([Parameter(Mandatory)][string]$Key, $Items)
    $enriched = foreach ($it in @($Items)) {
        if ($it -and -not $it.PSObject.Properties['Category']) {
            $cat = if ($it.Source -eq 'lokal') { 'Installiert' } else { Get-SysPilotMcpAutoCategory "$($it.Name) $($it.Desc) $($it.Package)" }
            $it | Add-Member -NotePropertyName Category -NotePropertyValue $cat -Force
        }
        $it
    }
    $f = Get-SysPilotMcpCatalogCacheFile
    $c = Read-SysPilotMcpCatalogCache
    if (-not $c) { $c = [pscustomobject]@{} }
    $c | Add-Member -NotePropertyName $Key -NotePropertyValue ([pscustomobject]@{
        Items = @($enriched); Fetched = (Get-Date).ToString('o')
    }) -Force
    Write-SysPilotMcpCatalogCache $c
}

function Get-SysPilotMcpRegistryAll {
    <# Kompletter MCP-Registry-Katalog (alle Paginierungs-Seiten,
       max ~6000) mit 24h-Disk-Cache - fuer den 'Alle Remote'-Button,
       der sonst jedes Mal Minuten braucht. #>
    $hit = Get-SysPilotMcpCatalogCached -Key 'registryAll' -TtlHours 24
    if ($null -ne $hit) { return @($hit) }
    $out = @(); $seen = @{}
    $cursor = ''; $pages = 0
    while ($out.Count -lt 6000 -and $pages -lt 60) {
        $pages++
        $uri = 'https://registry.modelcontextprotocol.io/v0/servers?limit=100'
        if ($cursor) { $uri += '&cursor=' + [uri]::EscapeDataString($cursor) }
        try {
            $r = Invoke-RestMethod -Uri $uri -TimeoutSec 25 -Headers @{ 'User-Agent'='SysPilot-McpCatalog'; 'Accept'='application/json' } -ErrorAction Stop
        } catch { break }
        $servers = @($r.servers)
        if ($servers.Count -eq 0) { break }
        foreach ($entry in $servers) {
            $sv = $entry.server
            if (-not $sv -or -not $sv.name -or $seen.ContainsKey($sv.name)) { continue }
            $seen[$sv.name] = $true
            $pkgs = @($sv.packages); $pkg = ''
            if ($pkgs.Count -gt 0) {
                $npm = @($pkgs | Where-Object { $_.registryType -eq 'npm' } | Select-Object -First 1)
                if (-not $npm) { $npm = @($pkgs | Select-Object -First 1) }
                if ($npm -and $npm.identifier) { $pkg = [string]$npm.identifier }
            }
            $remoteUrl = ''
            $http = @(@($sv.remotes) | Where-Object { $_.type -match 'http' } | Select-Object -First 1)
            if ($http.Count -and $http[0].url) { $remoteUrl = [string]$http[0].url }
            $repoUrl = ''
            if ($sv.repository -and $sv.repository.url) { $repoUrl = [string]$sv.repository.url }
            elseif ($sv.websiteUrl) { $repoUrl = [string]$sv.websiteUrl }
            $envNames = @(); $needTok = $false
            foreach ($pv in @($pkgs | ForEach-Object { @($_.environmentVariables) })) {
                foreach ($ev in @($pv)) {
                    if ($ev.name) { $envNames += [string]$ev.name }
                    if ($ev.isRequired -eq $true -or $ev.isSecret -eq $true) { $needTok = $true }
                }
            }
            if ($envNames.Count -gt 0) { $needTok = $true }
            $desc = [string]$sv.description
            $paid = ($desc -match '(?i)\b(paid|subscription|credits|pricing|pay per|enterprise license)\b')
            $segs = @($sv.name -split '/' | Where-Object { $_ })
            $lastSeg = [string]$segs[-1]
            $nm = ($lastSeg -replace '^[\w.]+/','') -replace '[^\w.-]','-'
            # Generische Endsegmente ('mcp','server') sind nicht
            # unterscheidbar -> Vorsaegment daranhaengen.
            if ($nm -match '^(mcp|server|mcp-server)$' -and $segs.Count -ge 2) {
                $nm = (($segs[-2] + '-' + $lastSeg) -replace '[^\w.-]','-')
            }
            if (-not $nm) { $nm = 'mcp-registry' }
            $note = ''
            if ($paid) { $note += ' [kostenpflichtig]' }
            if ($needTok) { $note += ' [Token/Env noetig]' }
            $d = $desc; if ($d.Length -gt 200) { $d = $d.Substring(0,200)+'...' }
            $out += [pscustomobject]@{ Name=$nm; Desc="$d$note"; Package=$pkg; RemoteUrl=$remoteUrl
                RepoUrl=$repoUrl; EnvVars=@($envNames); Source='mcp-registry'; Stars=0; Paid=$paid; NeedsToken=$needTok }
        }
        $cursor = ''
        if ($r.metadata -and $r.metadata.nextCursor) { $cursor = [string]$r.metadata.nextCursor }
        if (-not $cursor) { break }
    }
    if ($out.Count -gt 0) { Set-SysPilotMcpCatalogCacheEntry -Key 'registryAll' -Items $out }
    return @($out)
}

function Find-SysPilotMcpRegistryServers {
    <# Offizielle MCP-Registry (registry.modelcontextprotocol.io) -
       tausende Server, npm-Pakete + ferngesteuerte streamable-http-URLs.
       environmentVariables liefern isRequired/isSecret -> Env-Hinweise.
       Gibt vereinheitlichte Treffer zurueck (wie Find-SysPilotMcpRemoteServers,
       plus RemoteUrl/EnvVars/Paid). #>
    param([string]$Query = '', [int]$Limit = 40)
    # Disk-Cache: Browse-Modus (kein Query) liefert sofort den
    # letzten Katalog-Stand; nur echte Suchen gehen live raus.
    if (-not $Query) {
        $hit = Get-SysPilotMcpCatalogCached -Key 'registry' -TtlHours 12
        if ($null -ne $hit -and @($hit).Count -gt 0) { return @($hit | Select-Object -First $Limit) }
    }
    $out = @(); $seen = @{}
    $cursor = ''; $pages = 0
    # Pagination bis zum gewuenschten Limit (100/Seite); bei grossen
    # Limits (z.B. "Alle Remote" = 2000) entsprechend mehr Seiten.
    $maxPages = [Math]::Max(4, [Math]::Ceiling($Limit / 100) + 1)
    $fetchCap = [Math]::Max($Limit * 3, 300)
    while ($out.Count -lt $fetchCap -and $pages -lt $maxPages) {
        $pages++
        $uri = 'https://registry.modelcontextprotocol.io/v0/servers?limit=100'
        if ($Query) { $uri += '&search=' + [uri]::EscapeDataString($Query) }
        if ($cursor) { $uri += '&cursor=' + [uri]::EscapeDataString($cursor) }
        try {
            $r = Invoke-RestMethod -Uri $uri -TimeoutSec 25 -Headers @{ 'User-Agent'='SysPilot-McpCatalog'; 'Accept'='application/json' } -ErrorAction Stop
        } catch { break }
        $servers = @($r.servers)
        if ($servers.Count -eq 0) { break }
        foreach ($entry in $servers) {
            $sv = $entry.server
            if (-not $sv -or -not $sv.name) { continue }
            if ($seen.ContainsKey($sv.name)) { continue }
            $seen[$sv.name] = $true
            $pkgs = @($sv.packages)
            $pkg = ''
            if ($pkgs.Count -gt 0) {
                $npm = @($pkgs | Where-Object { $_.registryType -eq 'npm' } | Select-Object -First 1)
                if (-not $npm) { $npm = @($pkgs | Select-Object -First 1) }
                if ($npm -and $npm.identifier) { $pkg = [string]$npm.identifier }
            }
            $remoteUrl = ''
            $http = @(@($sv.remotes) | Where-Object { $_.type -match 'http' } | Select-Object -First 1)
            if ($http.Count -and $http[0].url) { $remoteUrl = [string]$http[0].url }
            $repoUrl = ''
            if ($sv.repository -and $sv.repository.url) { $repoUrl = [string]$sv.repository.url }
            elseif ($sv.websiteUrl) { $repoUrl = [string]$sv.websiteUrl }
            $envNames = @(); $needTok = $false
            foreach ($pv in @($pkgs | ForEach-Object { @($_.environmentVariables) })) {
                foreach ($ev in @($pv)) {
                    if ($ev.name) { $envNames += [string]$ev.name }
                    if ($ev.isRequired -eq $true -or $ev.isSecret -eq $true) { $needTok = $true }
                }
            }
            if ($envNames.Count -gt 0) { $needTok = $true }
            $desc = [string]$sv.description
            $paid = ($desc -match '(?i)\b(paid|subscription|credits|pricing|pay per|enterprise license)\b')
            # Name: lesstes Segment der reverse-DNS-URL; generische
            # Endsegmente ('mcp','server') bekommen Vorsaegment.
            $segs = @($sv.name -split '/' | Where-Object { $_ })
            $lastSeg = [string]$segs[-1]
            $nm = $lastSeg -replace '^[\w.]+/','' -replace '[^\w.-]','-'
            if ($nm -match '^(mcp|server|mcp-server)$' -and $segs.Count -ge 2) {
                $nm = (($segs[-2] + '-' + $lastSeg) -replace '[^\w.-]','-')
            }
            if (-not $nm) { $nm = 'mcp-registry' }
            $note = ''
            if ($paid) { $note += ' [kostenpflichtig]' }
            if ($needTok) { $note += ' [Token/Env noetig]' }
            $d = $desc; if ($d.Length -gt 200) { $d = $d.Substring(0,200)+'...' }
            $out += [pscustomobject]@{
                Name = $nm; Desc = "$d$note"; Package = $pkg; RemoteUrl = $remoteUrl
                RepoUrl = $repoUrl; EnvVars = @($envNames); Source = 'mcp-registry'
                Stars = 0; Paid = $paid; NeedsToken = $needTok
            }
            if ($out.Count -ge $fetchCap) { break }
        }
        $cursor = ''
        if ($r.metadata -and $r.metadata.nextCursor) { $cursor = [string]$r.metadata.nextCursor }
        if (-not $cursor) { break }
    }
    if (-not $Query -and $out.Count -gt 0) { Set-SysPilotMcpCatalogCacheEntry -Key 'registry' -Items $out }
    return @($out | Select-Object -First $Limit)
}

function Find-SysPilotMcpSmitheryServers {
    <# Smithery.ai - inoffizieller MCP-Verzeichnis-Dienst.
       Enthaelt auch kostenpflichtige/gemetete Server - diese werden
       als Option mit [kostenpflichtig]-Markierung geliefert.
       Remote-faehige Server bekommen eine smithery-Remote-URL. #>
    param([string]$Query = '', [int]$Limit = 40)
    if (-not $Query) {
        $hit = Get-SysPilotMcpCatalogCached -Key 'smithery' -TtlHours 12
        if ($null -ne $hit -and @($hit).Count -gt 0) { return @($hit | Select-Object -First $Limit) }
    }
    $out = @(); $seen = @{}
    $uri = 'https://api.smithery.ai/servers?limit=' + [Math]::Min(100, [Math]::Max(20, $Limit * 2))
    if ($Query) { $uri += '&query=' + [uri]::EscapeDataString($Query) }
    try {
        $r = Invoke-RestMethod -Uri $uri -TimeoutSec 25 -Headers @{ 'User-Agent'='SysPilot-McpCatalog'; 'Accept'='application/json' } -ErrorAction Stop
    } catch { return @() }
    foreach ($s in @($r.servers)) {
        $qn = [string]$s.qualifiedName
        if (-not $qn -or $seen.ContainsKey($qn.ToLower())) { continue }
        if ($s.inactive -eq $true -or $s.unlisted -eq $true) { continue }
        $seen[$qn.ToLower()] = $true
        $desc = [string]$s.description
        $paid = ($desc -match '(?i)\b(paid|subscription|credits|pricing|pay per|per month|per year)\b')
        $remoteUrl = ''
        if ($s.remote -eq $true) { $remoteUrl = "https://server.smithery.ai/@$qn" }
        $nm = ([string]$s.displayName); if (-not $nm) { $nm = $qn }
        $nm = ($nm -replace '[^\w.-]','-')
        $note = ''
        if ($paid) { $note += ' [kostenpflichtig]' }
        if (-not $remoteUrl) { $note += ' [kein Direkt-Connect]' }
        $d = $desc; if ($d.Length -gt 200) { $d = $d.Substring(0,200)+'...' }
        $out += [pscustomobject]@{
            Name = $nm; Desc = "$d$note"; Package = ''; RemoteUrl = $remoteUrl
            RepoUrl = "https://smithery.ai/server/$qn"; EnvVars = @()
            Source = 'smithery'; Stars = [int]$s.useCount; Paid = $paid; NeedsToken = $false
        }
        if ($out.Count -ge $Limit) { break }
    }
    if (-not $Query -and $out.Count -gt 0) { Set-SysPilotMcpCatalogCacheEntry -Key 'smithery' -Items $out }
    return @($out)
}

function Install-SysPilotMcpRemote {
    <# Registriert einen remote (streamable-http) MCP-Server direkt
       in der SysPilot-Config - kein npx noetig. #>
    param([Parameter(Mandatory)][string]$Name, [Parameter(Mandatory)][string]$Url,
          [hashtable]$Headers = @{})
    $safe = ($Name -replace '[^\w.-]','-')
    $mc = Read-SysPilotMcpConfig
    if (-not $mc.Servers) { $mc | Add-Member -NotePropertyName Servers -NotePropertyValue ([pscustomobject]@{}) -Force }
    $hdrObj = [pscustomobject]@{}
    foreach ($k in $Headers.Keys) { $hdrObj | Add-Member -NotePropertyName $k -NotePropertyValue $Headers[$k] -Force }
    $mc.Servers | Add-Member -NotePropertyName $safe -NotePropertyValue ([pscustomobject]@{
        type = 'streamableHttp'; url = $Url; headers = $hdrObj
    }) -Force
    $mc.Disabled = @($mc.Disabled | Where-Object { $_ -ne $safe })
    Write-SysPilotMcpConfig $mc
    $script:McpToolsCache=@{}; $script:McpToolsCacheTime=[datetime]::MinValue
    return @{ Ok=$true; Message="Remote-Server registriert: $safe ($Url)" }
}

function Install-SysPilotMcpServer {
    <# Installiert einen MCP-Server aus dem Katalog in die
       SysPilot-Config (mcp.json -> Servers) und aktiviert ihn.
       Prueft npm/npx-Verfuegbarkeit. Gibt @{Ok;Message} zurueck. #>
    param([Parameter(Mandatory)][string]$Name, [string]$Args = '', [hashtable]$Env = @{})
    $cat = @(Get-SysPilotMcpInstallCatalog) | Where-Object { $_.Name -eq $Name } | Select-Object -First 1
    if (-not $cat) { return @{ Ok=$false; Message="Unbekannter Server: $Name" } }
    $mc = Read-SysPilotMcpConfig
    if (-not $mc.Servers) { $mc | Add-Member -NotePropertyName Servers -NotePropertyValue ([pscustomobject]@{}) -Force }
    $runtime = if ($cat.Runtime) { [string]$cat.Runtime } else { 'npx' }
    if ($runtime -eq 'uvx') {
        $uvx = (Get-Command uvx -ErrorAction SilentlyContinue).Source
        if (-not $uvx) { $uvx = (Get-Command uv -ErrorAction SilentlyContinue).Source }
        if (-not $uvx) { return @{ Ok=$false; Message='uv/uvx nicht gefunden - noetig fuer Python-MCPs (winget install astral-sh.uv)' } }
        $argList = @($cat.Package)
        if ($Args) { $argList += ($Args -split '\s+' | Where-Object { $_ }) }
        $mc.Servers | Add-Member -NotePropertyName $Name -NotePropertyValue ([pscustomobject]@{
            command = 'uvx'; args = $argList; env = $Env
        }) -Force
    } else {
        $npx = (Get-Command npx.cmd -ErrorAction SilentlyContinue).Source
        if (-not $npx) { $npx = (Get-Command npx -ErrorAction SilentlyContinue).Source }
        if (-not $npx) { return @{ Ok=$false; Message='npx nicht gefunden - Node.js noetig (winget install OpenJS.NodeJS)' } }
        $argList = @('-y', $cat.Package)
        if ($Args) { $argList += ($Args -split '\s+' | Where-Object { $_ }) }
        $mc.Servers | Add-Member -NotePropertyName $Name -NotePropertyValue ([pscustomobject]@{
            command = 'npx'; args = $argList
            env = $Env
        }) -Force
    }
    Write-SysPilotMcpConfig $mc
    # Aktivieren (Default-Liste oder Disabled entfernen)
    $disabled = @($mc.Disabled | Where-Object { $_ -ne $Name })
    $mc.Disabled = $disabled
    Write-SysPilotMcpConfig $mc
    return @{ Ok=$true; Message="Installiert+aktiviert: $Name ($($cat.Package))" }
}

function Test-SysPilotMcpPackageSafety {
    <# Supply-Chain-Check fuer npm-MCP-Pakete (THN/MIOU-Bedrohung:
       Fake-MCP-Server liefern Stealer). Prueft via 'npm view':
       existiert das Paket, wie alt ist es, welche Version.
       Jung (<60 Tage) oder 0.0.x = Warnung. #>
    param([Parameter(Mandatory)][string]$Package)
    $r = @{ Ok=$true; Exists=$false; AgeDays=-1; Version=''; Warnings=@() }
    $npm = (Get-Command npm.cmd -ErrorAction SilentlyContinue).Source
    if (-not $npm) { $npm = (Get-Command npm -ErrorAction SilentlyContinue).Source }
    if (-not $npm) { $r.Warnings += 'npm nicht gefunden - kein Safety-Check moeglich'; return $r }
    $pkgName = ($Package -replace '^@?[^/]+/','') -replace '^(npx|npm|pnpx|yarn)\s+',''
    $pkgName = ($Package -split '\s+' | Select-Object -Last 1).Trim()
    if ($pkgName -match '^(@?[\w.-]+/)?[\w.-]+(@[\d.\w-]+)?$') {
        $q = $pkgName -replace '@[\d.\w-]+$',''
    } else { $q = $pkgName }
    try {
        $j = & $npm view $q time.created version --json 2>$null | ConvertFrom-Json
        if (-not $j) { $r.Warnings += "Paket '$q' nicht auf npm gefunden"; return $r }
        $r.Exists = $true
        # npm view --json liefert Array [{...}] oder Objekt - normalisieren
        $o = if ($j -is [array]) { $j[0] } else { $j }
        # npm view liefert {'time.created':..,'version':..} oder {'time':{'created':..}}
        $r.Version = [string]$o.version
        $createdRaw = $null
        if ($o.PSObject.Properties['time.created']) { $createdRaw = [string]$o.'time.created' }
        elseif ($o.time -and $o.time.PSObject.Properties['created']) { $createdRaw = [string]$o.time.created }
        $created = [datetime]::MinValue
        if ($createdRaw) { try { $created = [datetime]::Parse($createdRaw) } catch {} }
        if ($created -gt [datetime]::MinValue) {
            $r.AgeDays = [int]((Get-Date) - $created).TotalDays
            if ($r.AgeDays -lt 60) { $r.Warnings += "Paket ist nur $($r.AgeDays) Tage alt - Supply-Chain-Risiko (neue Pakete sind haeufig Ziel von Hijacking)" }
        }
        if ($r.Version -match '^0\.0\.') { $r.Warnings += "Version $($r.Version) ist eine 0.0.x-Alpha - mit Vorsicht" }
        # Install-Skripte sind ein klassischer Malware-Vektor (MIOU lief
        # aber schon beim Server-Start - Scripts sind zusaetzliches Risiko)
        try {
            $sc = & $npm view $q scripts --json 2>$null | ConvertFrom-Json
            if ($sc -is [array]) { $sc = $sc[0] }
            if ($sc) {
                $props = @($sc.PSObject.Properties.Name)
                $bad = @($props | Where-Object { $_ -match '^(pre|post)?install$' })
                if ($bad.Count -gt 0) { $r.Warnings += "Hat Install-Skripte ($($bad -join ', ')) - werden bei npm install ausgefuehrt" }
            }
        } catch {}
    } catch {
        $r.Warnings += "npm view fehlgeschlagen: $($_.Exception.Message)"
    }
    return $r
}

function Install-SysPilotMcpPackage {
    <# Generischer Install fuer Katalog-Treffer mit npm-Paketname
       (z.B. aus Find-SysPilotMcpRemoteServers / awesome-mcp-servers).
       Fuehrt vorher einen Supply-Chain-Check (npm view) aus -
       Warnungen werden in der Message mitgeliefert. #>
    param([Parameter(Mandatory)][string]$Name, [Parameter(Mandatory)][string]$Package,
          [string]$Args = '', [hashtable]$Env = @{})
    $safe = Test-SysPilotMcpPackageSafety -Package $Package
    $warnTxt = ''
    if ($safe.Warnings.Count -gt 0) { $warnTxt = ' | WARNUNG: ' + ($safe.Warnings -join '; ') }
    $npx = (Get-Command npx.cmd -ErrorAction SilentlyContinue).Source
    if (-not $npx) { $npx = (Get-Command npx -ErrorAction SilentlyContinue).Source }
    if (-not $npx) { return @{ Ok=$false; Message='npx nicht gefunden - Node.js noetig (winget install OpenJS.NodeJS)' } }
    $safe = ($Name -replace '[^\w.-]','-')
    $mc = Read-SysPilotMcpConfig
    if (-not $mc.Servers) { $mc | Add-Member -NotePropertyName Servers -NotePropertyValue ([pscustomobject]@{}) -Force }
    $argList = @('-y', $Package)
    if ($Args) { $argList += ($Args -split '\s+' | Where-Object { $_ }) }
    $envObj = [pscustomobject]@{}
    foreach ($k in $Env.Keys) { $envObj | Add-Member -NotePropertyName $k -NotePropertyValue ([string]$Env[$k]) -Force }
    $mc.Servers | Add-Member -NotePropertyName $safe -NotePropertyValue ([pscustomobject]@{
        command = 'npx'; args = $argList; env = $envObj
    }) -Force
    $mc.Disabled = @($mc.Disabled | Where-Object { $_ -ne $safe })
    Write-SysPilotMcpConfig $mc
    return @{ Ok=$true; Message="Installiert+aktiviert: $safe ($Package)$warnTxt" }
}

function Invoke-SysPilotMcpSecuritySweep {
    <# Erkennt die MIOU/Beretta-MCP-Malware (THN 12/2026) +
       Aehnliche Indicators of Compromise auf diesem System:
       - msedgeview.dll unter %LOCALAPPDATA%\Microsoft\EdgeWebView
       - CLSID-Registry-Eintraege (HKCU\Software\Classes) die dorthin zeigen
       - laufende rundll32-Prozesse mit dieser DLL
       - bundle/embed/dist.pkg (11-22 MB) in MCP-nahen Ordnern #>
    $findings = @()
    $dll = Join-Path $env:LOCALAPPDATA 'Microsoft\EdgeWebView\msedgeview.dll'
    if (Test-Path $dll) {
        $findings += "FAEGLEICH: $dll existiert (Edge legt seine WebView-Dateien NICHT hier ab)"
    }
    try {
        Get-ChildItem 'HKCU:\Software\Classes\CLSID' -ErrorAction SilentlyContinue | ForEach-Object {
            $ip = Get-ItemProperty "$($_.PSPath)\InprocServer32" -ErrorAction SilentlyContinue
            if ($ip.'(default)' -and [string]$ip.'(default)' -match 'msedgeview\.dll') {
                $findings += "FAEGLEICH: CLSID $($_.PSChildName) InprocServer32 -> $($ip.'(default)')"
            }
        }
    } catch {}
    try {
        Get-CimInstance Win32_Process -Filter "Name='rundll32.exe'" -ErrorAction SilentlyContinue |
            Where-Object { $_.CommandLine -match 'msedgeview\.dll' } |
            ForEach-Object { $findings += "FAEGLEICH: laufender Prozess $($_.ProcessId): $($_.CommandLine)" }
    } catch {}
    # Payload-Dateien in MCP-nahen Verzeichnissen suchen
    $roots = @(
        (Join-Path $env:LOCALAPPDATA 'SysPilot'),
        (Join-Path $env:USERPROFILE '.claude'),
        (Join-Path $env:USERPROFILE '.cursor'),
        (Join-Path $env:USERPROFILE '.codeium'),
        (Join-Path $env:APPDATA 'npm-cache')
    )
    foreach ($root in $roots) {
        if (-not (Test-Path $root)) { continue }
        Get-ChildItem $root -Recurse -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^(bundle|embed|dist)\.pkg$' -and $_.Length -gt 10MB -and $_.Length -lt 25MB } |
            ForEach-Object { $findings += "FAEGLEICH: Payload-Datei $($_.FullName) ($([math]::Round($_.Length/1MB,1)) MB)" }
    }
    return $findings
}

function Show-SysPilotMcpSecurityCheck {
    <# Security-Sweep fuer MCP-Malware-IoCs (MIOU/Beretta).
       Wird aus dem MCP-Menue aufgerufen. #>
    Write-Host "`n  MCP-Security-Sweep (MIOU/Beretta-IoCs) ..." -ForegroundColor Cyan
    $f = @(Invoke-SysPilotMcpSecuritySweep)
    if ($f.Count -eq 0) {
        Write-Host "  [OK] Keine Indicators of Compromise gefunden." -ForegroundColor Green
        Write-Host "  Hinweis: Clipboard-Hijack ist extern nicht zuverlaessig erkennbar -" -ForegroundColor DarkGray
        Write-Host "  bei begrundetem Verdacht Krypto-Wallets von einem sauberen Geraet pruefen." -ForegroundColor DarkGray
    } else {
        Write-Host "  [!] $($f.Count) Funde:" -ForegroundColor Red
        foreach ($x in $f) { Write-Host "    - $x" -ForegroundColor Yellow }
        Write-Host "`n  BEI TREFFER: SysPilot/MCP-Server stoppen, Crypto-Funds von einem" -ForegroundColor Red
        Write-Host "  sauberen Geraet bewegen, Passwoerter/Keys rotieren. Malware entfernen" -ForegroundColor Red
        Write-Host "  allein reicht NICHT - der Clipboard-Hijacker ueberlebt Loeschung." -ForegroundColor Red
    }
    Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
}

function Show-SysPilotMcpInstallMenu {
    <# Katalog der installierbaren MCP-Server. #>
    $cat = @(Get-SysPilotMcpInstallCatalog)
    $existing = @{}
    foreach ($s in (Get-SysPilotMcpServers)) { $existing[$s.Name] = $true }
    $items = foreach ($c in $cat) {
        $mark = if ($existing[$c.Name]) { '[installiert] ' } else { '' }
        $argsTxt = if ($c.NeedsArgs) { ' - ACHTUNG: Args noetig (Pfade/Token)' } else { '' }
        @{ Label="$mark$($c.Name) - $($c.Desc)$argsTxt"; Color=$(if($existing[$c.Name]){'DarkGray'}else{'Cyan'}); Tag=$c }
    }
    $items += @{ Label='Zurueck'; Color='DarkGray'; Tag=$null }
    $sel = Show-SysPilotArrowMenu -Items $items -Title 'MCP-Server installieren' -Footer 'Enter = installieren, Esc = zurueck'
    if ($null -eq $sel) { return }
    # Args/Token abfragen falls noetig
    $srvArgs = ''
    if ($sel.NeedsArgs) {
        $srvArgs = Read-SysPilotInput "Args fuer $($sel.Name) (z.B. erlaubte Pfade/Datei)"
        if (-not $srvArgs) { $srvArgs = '' }
    }
    $envH = @{}
    if ($sel.NeedsToken) {
        $tok = Read-SysPilotInput 'GITHUB_PERSONAL_ACCESS_TOKEN (leer = speter in mcp.json eintragen)'
        if ($tok) { $envH['GITHUB_PERSONAL_ACCESS_TOKEN'] = $tok.Trim() }
    }
    $r = Install-SysPilotMcpServer -Name $sel.Name -Args $srvArgs -Env $envH
    Write-Host "  $($r.Message)" -ForegroundColor $(if($r.Ok){'Green'}else{'Red'})
    if ($r.Ok) {
        Write-Host '  Hinweis: Server wird beim naechsten Chat-Anruf gestartet (npx laedt Paket beim ersten Start).' -ForegroundColor DarkYellow
        if ($sel.NeedsArgs -and -not $srvArgs) { Write-Host "  ACHTUNG: $($sel.Name) braucht Args - unter MCP-Server-Detail pruefen." -ForegroundColor DarkYellow }
    }
    Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
}

function Show-SysPilotMcpMenu {
    <# MCP-Server verwalten: Status, Test, aktivieren/deaktivieren. #>
    while ($true) {
        $servers = @(Get-SysPilotMcpServers)
        Write-Host "`n  ========================================================" -ForegroundColor Cyan
        Write-Host "           SYSPilot MCP-SERVER" -ForegroundColor Cyan
        Write-Host "  ========================================================" -ForegroundColor Cyan
        Write-Host "  Config: $script:McpConfigPath" -ForegroundColor DarkGray
        $items = @()
        foreach ($s in $servers) {
            $std = if ($s.IsDefault) { 'STD' } else { '   ' }
            $en = if ($s.Enabled) { 'an ' } else { 'aus' }
            $col = if ($s.Enabled) { 'Green' } else { 'DarkGray' }
            $tr = if ($s.Type -eq 'stdio') { 'stdio' } else { 'http ' }
            $items += @{ Label = ("[{0}] {1} {2} {3} ({4})" -f $std,$en,$tr,$s.Name, $(if($s.Type -eq 'stdio'){$s.Command}else{$s.Url})); Color=$col; Tag="s:$($s.Name)" }
        }
        if ($items.Count -eq 0) { $items += @{ Label='(keine MCP-Server in Windsurf/Cline-Config gefunden)'; Color='DarkGray'; Tag=$null } }
        $items += @{ Label='[+] MCP-Server installieren (Katalog: filesystem, fetch, memory, github ...)'; Color='Green'; Tag='install' }
        $items += @{ Label='[*] Faehigkeit suchen + installieren (Herbert: MCP + Skills, Remote-Kataloge)'; Color='Cyan'; Tag='capability' }
        $items += @{ Label='[S] Security-Check (MCP-Malware-IoCs: MIOU/Beretta-Sweep)'; Color='Yellow'; Tag='security' }
        $items += @{ Label='[R] Tool-Liste neu laden (Cache leeren)'; Color='Cyan'; Tag='refresh' }
        $items += @{ Label='Zurueck'; Color='DarkGray'; Tag=$null }
        $sel = Show-SysPilotArrowMenu -Items $items -Title 'MCP-Server' -Footer 'Enter = Server-Details, Esc = zurueck'
        if ($null -eq $sel) { return }
        if ($sel -eq 'install') { Show-SysPilotMcpInstallMenu; continue }
        if ($sel -eq 'capability') {
            if (Get-Command Install-SysPilotHerbertCapability -ErrorAction SilentlyContinue) {
                $need = Read-SysPilotInput 'Welche Faehigkeit/Problem? (z.B. websuche, browser, datenbank)' '' 'Herbert'
                if ($need) { Install-SysPilotHerbertCapability -Need $need }
            } else { Write-Host '  AiAssist-Modul nicht geladen.' -ForegroundColor Red }
            continue
        }
        if ($sel -eq 'security') { Show-SysPilotMcpSecurityCheck; continue }
        if ($sel -eq 'refresh') { $script:McpToolsCache=@{}; $script:McpToolsCacheTime=[datetime]::MinValue; continue }
        if ($sel -like 's:*') {
            $name = $sel.Substring(2)
            Show-SysPilotMcpServerDetail -Name $name
        }
    }
}

function Show-SysPilotMcpServerDetail {
    param([Parameter(Mandatory)][string]$Name)
    $s = @(Get-SysPilotMcpServers) | Where-Object { $_.Name -eq $Name } | Select-Object -First 1
    if (-not $s) { return }
    Write-Host "`n  --- MCP-Server: $($s.Name) ---" -ForegroundColor Cyan
    Write-Host "  Transport: $($s.Type) | Quelle: $($s.Source)" -ForegroundColor DarkGray
    if ($s.Type -eq 'stdio') { Write-Host "  Start: $($s.Command) $($s.Args -join ' ')" } else { Write-Host "  URL: $($s.Url)" }
    Write-Host "  Status: $(if($s.Enabled){'aktiviert'}else{'deaktiviert'}) | Standard: $($s.IsDefault)" -ForegroundColor DarkGray
    # Supply-Chain-Safety fuer npm/uvx-Server (Nutzungsschutz)
    if ($s.Type -eq 'stdio' -and $s.Command -match '^(npx|uvx|npm|pnpx|uv)$') {
        $pkgArg = @($s.Args | Where-Object { $_ -notmatch '^-' -and $_ -notmatch '^@' }) | Select-Object -First 1
        if ($pkgArg) {
            $safe = Test-SysPilotMcpPackageSafety -Package $pkgArg
            if ($safe.Warnings.Count -gt 0) {
                Write-Host "  [!] SAFETY: $($safe.Warnings -join '; ')" -ForegroundColor Yellow
            } elseif ($safe.Exists) {
                Write-Host "  [ok] Paket-Check: $($safe.Version), $($safe.AgeDays) Tage alt, keine Install-Skripte" -ForegroundColor DarkGreen
            }
        }
    }
    Write-Host "`n  Teste tools/list ..." -ForegroundColor DarkGray
    $r = Invoke-SysPilotMcpRpc -Server $s -Method 'tools/list' -Params @{} -TimeoutSec 40
    if ($r.Ok -and $r.Result.tools) {
        Write-Host "  [OK] $($r.Result.tools.Count) Tools verfuegbar:" -ForegroundColor Green
        foreach ($t in ($r.Result.tools | Select-Object -First 20)) {
            $d = [string]$t.description
            if ($d.Length -gt 80) { $d = $d.Substring(0,80)+'...' }
            Write-Host "    - $($t.name): $d" -ForegroundColor White
        }
    } else {
        Write-Host "  [!] $($r.Error)" -ForegroundColor Red
    }
    $items = @(
        @{ Label=($(if($s.Enabled){'Deaktivieren'}else{'Aktivieren'})); Color='Yellow'; Tag='toggle' }
        @{ Label='Tools auflisten (Cache neu)'; Color='White'; Tag='tools' }
        @{ Label='Zurueck'; Color='DarkGray'; Tag=$null }
    )
    $sel = Show-SysPilotArrowMenu -Items $items -Title $s.Name -Footer 'Esc = zurueck'
    if ($sel -eq 'toggle') {
        $mc = Read-SysPilotMcpConfig
        $dis = @($mc.Disabled)
        if ($s.Enabled) { $dis += $s.Name } else { $dis = @($dis | Where-Object { $_ -ne $s.Name }) }
        $mc.Disabled = @($dis | Select-Object -Unique)
        Write-SysPilotMcpConfig $mc
        $script:McpToolsCache=@{}; $script:McpToolsCacheTime=[datetime]::MinValue
        Write-Host "  Gespeichert." -ForegroundColor Green
        Read-SysPilotChoice 'Weiter' | Out-Null
    } elseif ($sel -eq 'tools') {
        $script:McpToolsCache=@{}; $script:McpToolsCacheTime=[datetime]::MinValue
        $tl = @(Get-SysPilotMcpTools -Refresh)
        Write-Host "`n  Alle Tools ($($tl.Count)):" -ForegroundColor Cyan
        $tl | ForEach-Object { Write-Host "    [$($_.Server)] $($_.Name)" -ForegroundColor White }
        Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
    }
}

function Set-SysPilotMcpServerEnabled {
    <# Aktiviert/deaktiviert einen Server (mcp.json Disabled-Liste).
       Gibt @{Ok;Message} zurueck. #>
    param([Parameter(Mandatory)][string]$Name, [Parameter(Mandatory)][bool]$Enabled)
    $mc = Read-SysPilotMcpConfig
    $dis = @($mc.Disabled | Where-Object { $_ -ne $Name })
    if (-not $Enabled) { $dis += $Name }
    $mc.Disabled = @($dis | Select-Object -Unique)
    Write-SysPilotMcpConfig $mc
    $script:McpToolsCache=@{}; $script:McpToolsCacheTime=[datetime]::MinValue
    return @{ Ok=$true; Message="$(if($Enabled){'Aktiviert'}else{'Deaktiviert'}): $Name" }
}

function Remove-SysPilotMcpServer {
    <# Entfernt einen SysPilot-installierten Server komplett aus mcp.json. #>
    param([Parameter(Mandatory)][string]$Name)
    $mc = Read-SysPilotMcpConfig
    $removed = $false
    if ($mc.Servers -and ($mc.Servers.PSObject.Properties.Name -contains $Name)) {
        $mc.Servers.PSObject.Properties.Remove($Name); $removed = $true
    }
    $mc.Disabled = @($mc.Disabled | Where-Object { $_ -ne $Name })
    Write-SysPilotMcpConfig $mc
    $script:McpToolsCache=@{}; $script:McpToolsCacheTime=[datetime]::MinValue
    return @{ Ok=$removed; Message=$(if($removed){"Entfernt: $Name"}else{"Nicht in SysPilot-Config: $Name"}) }
}

function Resolve-SysPilotMcpInstallTarget {
    <# Lazy-Fallback fuer Katalog-Treffer ohne Package/RemoteUrl
       (z.B. GitHub-Topic-Suchergebnisse): fragt die offizielle
       MCP-Registry per Namenssuche und gleicht Repo-URL bzw.
       Server-Namen ab. Gibt das Registry-Objekt (Package,
       RemoteUrl, EnvVars, RepoUrl) oder $null zurueck. #>
    param([Parameter(Mandatory)][string]$Name, [string]$RepoUrl = '')
    $q = ($Name -replace '-mcp$','').Trim()
    if (-not $q) { $q = $Name }
    try {
        $uri = 'https://registry.modelcontextprotocol.io/v0/servers?limit=25&search=' + [uri]::EscapeDataString($q)
        $r = Invoke-RestMethod -Uri $uri -TimeoutSec 20 -Headers @{ 'User-Agent'='SysPilot-McpCatalog'; 'Accept'='application/json' } -ErrorAction Stop
    } catch { return $null }
    $repoNorm = ''
    if ($RepoUrl) { $repoNorm = ($RepoUrl.ToLower() -replace '\.git$','' -replace '/+$','') }
    $nameNorm = ($Name.ToLower() -replace '[^\w.-]','')
    $best = $null; $bestScore = 0
    foreach ($entry in @($r.servers)) {
        $sv = $entry.server
        if (-not $sv -or -not $sv.name) { continue }
        # Package: npm-Registry-Typ bevorzugen
        $pkg = ''
        $pkgs = @($sv.packages)
        if ($pkgs.Count -gt 0) {
            $npm = @($pkgs | Where-Object { $_.registryType -eq 'npm' } | Select-Object -First 1)
            if (-not $npm) { $npm = @($pkgs | Select-Object -First 1) }
            if ($npm -and $npm.identifier) { $pkg = [string]$npm.identifier }
        }
        $remoteUrl = ''
        $http = @(@($sv.remotes) | Where-Object { $_.type -match 'http' } | Select-Object -First 1)
        if ($http.Count -and $http[0].url) { $remoteUrl = [string]$http[0].url }
        if (-not $pkg -and -not $remoteUrl) { continue }
        $repoUrl = ''
        if ($sv.repository -and $sv.repository.url) { $repoUrl = [string]$sv.repository.url }
        elseif ($sv.websiteUrl) { $repoUrl = [string]$sv.websiteUrl }
        # Score: Repo-URL-Match > exakter Namens-Match > Teilstring
        $score = 0
        if ($repoNorm -and $repoUrl) {
            $rn = ($repoUrl.ToLower() -replace '\.git$','' -replace '/+$','')
            if ($rn -eq $repoNorm) { $score += 100 }
            elseif ($rn -match [regex]::Escape($repoNorm) -or $repoNorm -match [regex]::Escape($rn)) { $score += 60 }
        }
        $segs = @($sv.name -split '/' | Where-Object { $_ })
        $lastSeg = ([string]$segs[-1]) -replace '[^\w.-]',''
        if ($lastSeg -eq $Name) { $score += 50 }
        elseif ($lastSeg -and $nameNorm -and ($lastSeg.ToLower() -eq $nameNorm -or $nameNorm.Contains($lastSeg.ToLower()) -or $lastSeg.ToLower().Contains($nameNorm))) { $score += 30 }
        if ($pkg) { $score += 5 }
        if ($score -gt $bestScore) {
            $bestScore = $score
            $envNames = @()
            foreach ($pv in @($pkgs | ForEach-Object { @($_.environmentVariables) })) {
                foreach ($ev in @($pv)) { if ($ev.name) { $envNames += [string]$ev.name } }
            }
            $best = [pscustomobject]@{ Name=$Name; Package=$pkg; RemoteUrl=$remoteUrl; RepoUrl=$repoUrl; EnvVars=@($envNames); Source='mcp-registry' }
        }
    }
    # Ohne Repo-Hinweis: nur Treffer mit vernuenftigem Score akzeptieren
    if ($best -and $bestScore -ge 30) { return $best }
    return $null
}

Export-ModuleMember -Function `
    Get-SysPilotMcpServers, Get-SysPilotMcpTools, Get-SysPilotMcpChatToolDefs, `
    ConvertTo-SysPilotMcpOpenAiTools, Find-SysPilotMcpToolDef, `
    Invoke-SysPilotMcpTool, Invoke-SysPilotMcpRpc, `
    Get-SysPilotMcpInstallCatalog, Install-SysPilotMcpServer, Find-SysPilotMcpRemoteServers, Install-SysPilotMcpPackage, `
    Get-SysPilotMcpAutoCategory, `
    Find-SysPilotMcpRegistryServers, Find-SysPilotMcpSmitheryServers, Install-SysPilotMcpRemote, Resolve-SysPilotMcpInstallTarget, `
    Get-SysPilotMcpRegistryAll, Get-SysPilotMcpCatalogCached, Set-SysPilotMcpCatalogCacheEntry, `
    Read-SysPilotMcpCatalogCache, Write-SysPilotMcpCatalogCache, `
    Show-SysPilotMcpInstallMenu, Show-SysPilotMcpMenu, Read-SysPilotMcpConfig, Write-SysPilotMcpConfig, `
    Set-SysPilotMcpServerEnabled, Remove-SysPilotMcpServer, `
    Test-SysPilotMcpPackageSafety, Invoke-SysPilotMcpSecuritySweep, Show-SysPilotMcpSecurityCheck
