# AiClients.psm1 - OmniRoute in allen KI-Coding-Tools einrichten und reparieren
# (Cline, Kilo Code, OpenCode, Claude Code, Copilot). ASCII-sicher, PS 5.1.
$script:OrRoot = 'http://127.0.0.1:20128'
$script:OrModel = 'auto/best-free'

function Get-AicPaths {
    param([string]$HomeDir = $env:USERPROFILE, [string]$AppDataDir = $env:APPDATA)
    @{
        Providers = Join-Path $HomeDir '.cline\data\settings\providers.json'
        State     = Join-Path $HomeDir '.cline\data\globalState.json'
        Secrets   = Join-Path $HomeDir '.cline\data\secrets.json'
        Kilo      = Join-Path $HomeDir '.config\kilo\kilo.jsonc'
        OpenCode  = Join-Path $HomeDir '.config\opencode\opencode.json'
        Claude    = Join-Path $HomeDir '.claude\settings.json'
        ClaudeApp = Join-Path $HomeDir '.claude.json'
        VsCode    = Join-Path $AppDataDir 'Code\User\settings.json'
        Backup    = Join-Path $HomeDir '.omniroute\syspilot-backup'
    }
}
function Read-AicJson([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json
}
function Write-AicText([string]$Path, [string]$Text) {
    [IO.File]::WriteAllText($Path, $Text, (New-Object Text.UTF8Encoding($false)))
}
function Write-AicJson([string]$Path, $Object) { Write-AicText $Path ($Object | ConvertTo-Json -Depth 32) }
function Set-AicProp($Object, [string]$Name, $Value) {
    $Object | Add-Member -NotePropertyName $Name -NotePropertyValue $Value -Force
}
function Backup-AicFile([string]$Path, [string]$Dir) {
    if (-not (Test-Path -LiteralPath $Path)) { return }
    New-Item -ItemType Directory -Force -Path $Dir | Out-Null
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    Copy-Item -LiteralPath $Path -Destination (Join-Path $Dir ((Split-Path $Path -Leaf) + ".$stamp.bak")) -Force
}

function Test-AicServer {
    try {
        $c = New-Object Net.Sockets.TcpClient
        $ok = $c.ConnectAsync('127.0.0.1', 20128).Wait(1500)
        $c.Close(); return $ok
    } catch { return $false }
}
function Start-AicServer {
    if (Test-AicServer) { return $true }
    $cmd = Get-Command omniroute.cmd -ErrorAction SilentlyContinue
    if (-not $cmd) { return $false }
    Start-Process -FilePath $cmd.Source -ArgumentList 'serve','--daemon' -WindowStyle Hidden
    foreach ($i in 1..30) { Start-Sleep -Seconds 2; if (Test-AicServer) { return $true } }
    return $false
}
function Get-AicModelCount([string]$Key) {
    if (-not $Key) { return 0 }
    try {
        $r = Invoke-RestMethod -Uri "$script:OrRoot/v1/models" -Headers @{ Authorization = "Bearer $Key" } -TimeoutSec 30
        return @($r.data).Count
    } catch { return 0 }
}
function Get-AicKey {
    <# Vorhandenen Key mit vollem Modellzugriff nehmen, sonst neuen anlegen.
       Keys mit nur 1 Modell (eingeschraenkt) zaehlen nicht. #>
    param([hashtable]$Paths = (Get-AicPaths))
    $found = @()
    try { $k = Read-AicJson $Paths.Kilo; $found += [string]$k.provider.omniroute.options.apiKey } catch {}
    try { $s = Read-AicJson $Paths.Claude; $found += [string]$s.env.ANTHROPIC_AUTH_TOKEN } catch {}
    try { $p = Read-AicJson $Paths.Providers; $found += [string]$p.providers.'openai-compatible'.settings.apiKey } catch {}
    foreach ($key in ($found | Where-Object { $_ -like 'sk-*' } | Select-Object -Unique)) {
        if ((Get-AicModelCount $key) -gt 1) { return $key }
    }
    $cmd = Get-Command omniroute.cmd -ErrorAction SilentlyContinue
    if (-not $cmd) { return '' }
    $body = Join-Path $env:TEMP 'syspilot-orkey.json'
    Write-AicText $body ('{"name":"SysPilot-' + (Get-Date -Format 'yyyyMMdd-HHmm') + '"}')
    $out = (& $cmd.Source api api-keys post-api-keys --body "@$body" 2>$null) | Out-String
    Remove-Item -LiteralPath $body -ErrorAction SilentlyContinue
    if ($out -match 'sk-[A-Za-z0-9_\-]{10,}') { return $Matches[0] }
    return ''
}

function Set-SysPilotClineOmniRoute {
    <# Cline schreibt seine Einstellungen aus dem laufenden VS Code zurueck,
       deshalb nur bei geschlossenem VS Code aendern (-Wait wartet darauf). #>
    param([switch]$Wait, [string]$Key, [hashtable]$Paths = (Get-AicPaths), [switch]$Test)
    if (-not (Test-Path -LiteralPath $Paths.State)) { return 'Cline: nicht gefunden.' }
    if (-not $Test -and (Get-Process -Name Code -ErrorAction SilentlyContinue)) {
        if (-not $Wait) { return 'Cline: VS Code laeuft - noch nicht geaendert.' }
        Write-Host 'Bitte VS Code komplett schliessen (alle Fenster). Ich warte ...' -ForegroundColor Yellow
        while (Get-Process -Name Code -ErrorAction SilentlyContinue) { Start-Sleep -Seconds 3 }
    }
    if (-not $Key) { $Key = Get-AicKey -Paths $Paths }
    if (-not $Key) { return 'Cline: kein OmniRoute-Key verfuegbar.' }
    foreach ($f in $Paths.Providers, $Paths.State, $Paths.Secrets) { Backup-AicFile $f $Paths.Backup }
    $url = "$script:OrRoot/v1"
    $p = Read-AicJson $Paths.Providers
    if ($p) {
        Set-AicProp $p 'lastUsedProvider' 'openai-compatible'
        $set = [pscustomobject]@{ provider='openai-compatible'; apiKey=$Key; model=$script:OrModel; baseUrl=$url }
        $entry = $p.providers.'openai-compatible'
        if ($entry) { Set-AicProp $entry 'settings' $set }
        else { Set-AicProp $p.providers 'openai-compatible' ([pscustomobject]@{ settings=$set; updatedAt=(Get-Date).ToUniversalTime().ToString('o'); tokenSource='manual' }) }
        Write-AicJson $Paths.Providers $p
    }
    $g = Read-AicJson $Paths.State
    foreach ($n in 'planModeApiProvider','actModeApiProvider') { Set-AicProp $g $n 'openai' }
    foreach ($n in 'planModeOpenAiModelId','actModeOpenAiModelId') { Set-AicProp $g $n $script:OrModel }
    Set-AicProp $g 'openAiBaseUrl' $url
    Write-AicJson $Paths.State $g
    $s = Read-AicJson $Paths.Secrets
    if (-not $s) { $s = New-Object psobject }
    Set-AicProp $s 'openAiApiKey' $Key
    Write-AicJson $Paths.Secrets $s
    return "Cline: auf OmniRoute ($script:OrModel) umgestellt."
}

function Set-AicVsSetting([string]$Text, [string]$Name, [string]$JsonValue) {
    $re = New-Object Text.RegularExpressions.Regex(('("' + [regex]::Escape($Name) + '"\s*:\s*)("(?:[^"\\]|\\.)*"|true|false|\d+)'))
    if ($re.IsMatch($Text)) { return $re.Replace($Text, ('${1}' + $JsonValue.Replace('$','$$')), 1) }
    $i = $Text.IndexOf('{')
    if ($i -lt 0) { return $Text }
    return $Text.Insert($i + 1, "`r`n    `"$Name`": $JsonValue,")
}

function Invoke-SysPilotAiClientSetup {
    <# Richtet alle Tools ein. Nicht interaktiv (laeuft auch als Chat-Aktion).
       -TestHome/-TestAppData/-TestKey: Trockenlauf auf Kopien, ohne Systemaenderung. #>
    param([string]$TestHome, [string]$TestAppData, [string]$TestKey)
    $test = [bool]$TestHome
    if ($test) { $paths = Get-AicPaths -HomeDir $TestHome -AppDataDir $TestAppData } else { $paths = Get-AicPaths }
    $log = @()
    if ($test) { $key = $TestKey } else {
        if (-not (Start-AicServer)) { return 'OmniRoute laeuft nicht und liess sich nicht starten. Installation: npm install -g omniroute' }
        $key = Get-AicKey -Paths $paths
    }
    if (-not $key) { return 'Kein OmniRoute-Key: Dashboard http://127.0.0.1:20128/dashboard > API Keys pruefen.' }
    $url = "$script:OrRoot/v1"
    $prov = [pscustomobject]@{ npm='@ai-sdk/openai-compatible'; name='OmniRoute'
        options=[pscustomobject]@{ baseURL=$url; apiKey=$key }
        models=[pscustomobject]@{ $script:OrModel=[pscustomobject]@{ name='OmniRoute Best Free'; tool_call=$true; limit=[pscustomobject]@{ context=64000; output=8000 } } } }
    foreach ($t in @(@{ N='Kilo Code'; F=$paths.Kilo }, @{ N='OpenCode'; F=$paths.OpenCode })) {
        try {
            $o = Read-AicJson $t.F
            if (-not $o) { $log += "$($t.N): nicht gefunden."; continue }
            Backup-AicFile $t.F $paths.Backup
            if (-not $o.provider) { Set-AicProp $o 'provider' (New-Object psobject) }
            Set-AicProp $o.provider 'omniroute' $prov
            Set-AicProp $o 'model' "omniroute/$script:OrModel"
            Write-AicJson $t.F $o
            $log += "$($t.N): eingerichtet."
        } catch { $log += "$($t.N): Datei nicht lesbar, unveraendert. $($_.Exception.Message)" }
    }
    try {
        if (Test-Path -LiteralPath (Split-Path $paths.Claude)) {
            $c = Read-AicJson $paths.Claude
            if (-not $c) { $c = New-Object psobject }
            Backup-AicFile $paths.Claude $paths.Backup
            if (-not $c.env) { Set-AicProp $c 'env' (New-Object psobject) }
            Set-AicProp $c.env 'ANTHROPIC_BASE_URL' $script:OrRoot
            Set-AicProp $c.env 'ANTHROPIC_AUTH_TOKEN' $key
            foreach ($n in 'ANTHROPIC_MODEL','ANTHROPIC_DEFAULT_OPUS_MODEL','ANTHROPIC_DEFAULT_SONNET_MODEL','ANTHROPIC_DEFAULT_HAIKU_MODEL','CLAUDE_CODE_SUBAGENT_MODEL') { Set-AicProp $c.env $n $script:OrModel }
            Set-AicProp $c.env 'CLAUDE_CODE_MAX_OUTPUT_TOKENS' '8000'
            Set-AicProp $c.env 'CLAUDE_CODE_MAX_CONTEXT_TOKENS' '128000'
            Write-AicJson $paths.Claude $c
            $log += 'Claude Code: eingerichtet.'
        } else { $log += 'Claude Code: nicht gefunden.' }
        # Konflikt Auth-Token + API-Key aufloesen
        if (Test-Path -LiteralPath $paths.ClaudeApp) {
            $raw = Get-Content -LiteralPath $paths.ClaudeApp -Raw -Encoding UTF8
            $new = [regex]::Replace($raw, '"primaryApiKey"\s*:\s*"[^"]*"\s*,\s*', '')
            $new = [regex]::Replace($new, ',\s*"primaryApiKey"\s*:\s*"[^"]*"', '')
            if ($new -ne $raw) { Backup-AicFile $paths.ClaudeApp $paths.Backup; Write-AicText $paths.ClaudeApp $new; $log += 'Claude Code: gespeicherten Login-Key entfernt.' }
        }
        if (-not $test) {
            $envKey = [Environment]::GetEnvironmentVariable('ANTHROPIC_API_KEY','User')
            if ($envKey) {
                [Environment]::SetEnvironmentVariable('ANTHROPIC_API_KEY_gesichert', $envKey, 'User')
                [Environment]::SetEnvironmentVariable('ANTHROPIC_API_KEY', $null, 'User')
                $log += 'Claude Code: Variable ANTHROPIC_API_KEY umbenannt in ..._gesichert.'
            }
            Remove-Item Env:\ANTHROPIC_API_KEY -ErrorAction SilentlyContinue
        }
    } catch { $log += "Claude Code: Fehler - $($_.Exception.Message)" }
    try {
        if (Test-Path -LiteralPath $paths.VsCode) {
            Backup-AicFile $paths.VsCode $paths.Backup
            $v = Get-Content -LiteralPath $paths.VsCode -Raw -Encoding UTF8
            $v = Set-AicVsSetting $v 'github.copilot.llm-gateway.serverUrl' "`"$script:OrRoot`""
            $v = Set-AicVsSetting $v 'omnicopilot.baseUrl' "`"$script:OrRoot`""
            $v = Set-AicVsSetting $v 'omnicopilot.modelFilter' '"auto"'
            $v = Set-AicVsSetting $v 'claudeCode.disableLoginPrompt' 'true'
            Write-AicText $paths.VsCode $v
            $log += 'VS Code: Copilot-Erweiterungen auf OmniRoute gestellt.'
        }
    } catch { $log += "VS Code: Fehler - $($_.Exception.Message)" }
    try {
        $r = Set-SysPilotClineOmniRoute -Key $key -Paths $paths -Test:$test
        if ($r -like '*VS Code laeuft*') {
            $mod = Join-Path $PSScriptRoot 'AiClients.psm1'
            Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -NoExit -Command `"Import-Module '$mod' -Force; Set-SysPilotClineOmniRoute -Wait`""
            $r = 'Cline: eigenes Fenster wartet - bitte VS Code schliessen, dann wird Cline umgestellt.'
        }
        $log += $r
    } catch { $log += "Cline: Fehler - $($_.Exception.Message)" }
    if (-not $test) { $log += Copy-SysPilotOmniRouteKey -Key $key }
    return ($log -join "`r`n")
}

function Copy-SysPilotOmniRouteKey {
    param([string]$Key)
    if (-not $Key) { $Key = Get-AicKey }
    if (-not $Key) { return 'Kein OmniRoute-Key verfuegbar.' }
    $Key | clip.exe
    return 'Copilot: Key liegt in der Zwischenablage. In VS Code Strg+Umschalt+P > OmniCopilot > API-Key setzen > Strg+V.'
}

function Test-SysPilotAiClients {
    <# Nur lesen: zeigt je Tool den Stand und testet OmniRoute. #>
    $p = Get-AicPaths
    $log = @()
    $up = Test-AicServer
    $log += "OmniRoute: $(if($up){'laeuft'}else{'AUS - starten mit: omniroute serve --daemon'})"
    $key = ''
    try { $key = [string](Read-AicJson $p.Kilo).provider.omniroute.options.apiKey } catch {}
    if ($up) {
        $n = Get-AicModelCount $key
        $log += "Key: $(if($n -gt 1){"gueltig, $n Modelle"}elseif($n -eq 1){'eingeschraenkt auf 1 Modell (Meldung: models blocked)'}else{'fehlt oder ungueltig (401)'})"
        if ($n -gt 1) {
            try {
                $body = @{ model=$script:OrModel; stream=$false; max_tokens=500; messages=@(@{ role='user'; content='Antworte nur mit OK' }) } | ConvertTo-Json -Depth 6
                $r = Invoke-RestMethod -Uri "$script:OrRoot/v1/chat/completions" -Method Post -Headers @{ Authorization="Bearer $key" } -ContentType 'application/json' -Body $body -TimeoutSec 90
                $log += "Testfrage: beantwortet von $($r.model)"
            } catch { $log += "Testfrage: fehlgeschlagen - $($_.Exception.Message)" }
        }
    }
    try { $g = Read-AicJson $p.State; $log += "Cline: $($g.actModeApiProvider) / $($g.actModeOpenAiModelId)" } catch { $log += 'Cline: nicht lesbar' }
    try { $log += "Kilo Code: $((Read-AicJson $p.Kilo).model)" } catch { $log += 'Kilo Code: nicht lesbar' }
    try {
        $c = Read-AicJson $p.Claude
        $log += "Claude Code: $($c.env.ANTHROPIC_BASE_URL) / $($c.env.ANTHROPIC_MODEL)"
        if ([Environment]::GetEnvironmentVariable('ANTHROPIC_API_KEY','User')) { $log += 'WARNUNG: ANTHROPIC_API_KEY gesetzt (Konflikt mit Auth-Token).' }
        $deny = @($c.permissions.deny | Where-Object { $_ -match '^(Bash|PowerShell)$' })
        if ($deny.Count) { $log += "HINWEIS: Claude Code darf nicht ausfuehren: $($deny -join ', ')" }
    } catch { $log += 'Claude Code: nicht lesbar' }
    $log += 'Copilot: Key wird von VS Code verschluesselt gespeichert, nicht pruefbar. Meldet Copilot "128 tools", im Chat unter Configure Tools Werkzeuge abwaehlen.'
    return ($log -join "`r`n")
}

function Show-SysPilotAiClientsMenu {
    while ($true) {
        $items = @(
            @{ Label='Pruefen (nur lesen)'; Color='Cyan'; Tag='check' }
            @{ Label='Alles einrichten / reparieren (Cline, Kilo, OpenCode, Claude Code, Copilot)'; Color='Green'; Tag='setup' }
            @{ Label='Nur Cline umstellen (wartet bis VS Code zu ist)'; Color='Yellow'; Tag='cline' }
            @{ Label='OmniRoute-Key in Zwischenablage (fuer Copilot)'; Color='Cyan'; Tag='copy' }
            @{ Label='Zurueck'; Color='Gray'; Tag='back' }
        )
        $sel = Show-SysPilotArrowMenu -Items $items -Title 'KI-Tools mit OmniRoute' -Footer 'Enter = Aktion, Esc = zurueck'
        if (-not $sel -or $sel -eq 'back') { return }
        Write-Host ''
        switch ($sel) {
            'check' { Write-Host (Test-SysPilotAiClients) }
            'setup' { if (Confirm-SysPilot 'Einstellungen der KI-Tools aendern? (Sicherungen werden angelegt)') { Write-Host (Invoke-SysPilotAiClientSetup) } }
            'cline' { Write-Host (Set-SysPilotClineOmniRoute -Wait) }
            'copy'  { Write-Host (Copy-SysPilotOmniRouteKey) }
        }
        Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
    }
}

Export-ModuleMember -Function Show-SysPilotAiClientsMenu, Invoke-SysPilotAiClientSetup, Test-SysPilotAiClients, Set-SysPilotClineOmniRoute, Copy-SysPilotOmniRouteKey
