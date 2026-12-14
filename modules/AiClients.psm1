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
    if (-not $test) {
        $core = @(Get-SysPilotAiPrereqs | Where-Object { $_.Core -and -not $_.Ok } | ForEach-Object { $_.Name })
        if (-not $core.Count -and (Get-AicProviderCount) -eq 0) { $core = @('Anbieter-Key') }
        if ($core.Count) {
            $root = Split-Path $PSScriptRoot
            Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $root 'SysPilot.ps1')`" -Tool aiclients"
            return "Es fehlt: $($core -join ', '). Ein Fenster ist offen - dort 'Alles einrichten' waehlen, es fragt vor jeder Installation."
        }
    }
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
    $miss = @(Get-SysPilotAiPrereqs | Where-Object { -not $_.Ok } | ForEach-Object { $_.Name })
    $log += "Installiert: $(if($miss.Count){'es fehlt ' + ($miss -join ', ')}else{'alles vorhanden'})"
    $log += "Anbieter-Keys in OmniRoute: $(Get-AicProviderCount)"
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

function Update-AicPath {
    # Nach winget/npm den PATH neu laden, ohne SysPilot neu zu starten
    $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
}
function Get-AicCode {
    foreach ($f in (Join-Path $env:ProgramFiles 'Microsoft VS Code\bin\code.cmd'), (Join-Path $env:LOCALAPPDATA 'Programs\Microsoft VS Code\bin\code.cmd')) {
        if (Test-Path -LiteralPath $f) { return $f }
    }
    $c = Get-Command code.cmd -ErrorAction SilentlyContinue
    if ($c) { return $c.Source }
    return ''
}
function Get-AicProviderCount {
    $or = Get-Command omniroute.cmd -ErrorAction SilentlyContinue
    if (-not $or) { return 0 }
    $out = & $or.Source keys list 2>$null
    return @($out | Where-Object { $_ -match 'enabled' }).Count
}
function Get-SysPilotAiPrereqs {
    <# Nur lesen: was ist vorhanden, was fehlt. -AssumeMissing nur fuer Tests. #>
    param([switch]$AssumeMissing)
    $code = Get-AicCode
    $ext = @()
    if ($code -and -not $AssumeMissing) { $ext = @(& $code --list-extensions 2>$null) }
    $have = { param($n) (-not $AssumeMissing) -and [bool](Get-Command $n -ErrorAction SilentlyContinue) }
    $list = @(
        @{ Name='Node.js'; Kind='winget'; Id='OpenJS.NodeJS.LTS'; Core=$true; Ok=(& $have 'node.exe') }
        @{ Name='VS Code'; Kind='winget'; Id='Microsoft.VisualStudioCode'; Core=$true; Ok=((-not $AssumeMissing) -and [bool]$code) }
        @{ Name='OmniRoute'; Kind='npm'; Id='omniroute'; Core=$true; Ok=(& $have 'omniroute.cmd') }
        @{ Name='Claude Code'; Kind='npm'; Id='@anthropic-ai/claude-code'; Core=$false; Ok=(& $have 'claude.cmd') -or (& $have 'claude.exe') }
    )
    foreach ($e in @(
        @('Cline','saoudrizwan.claude-dev'), @('Kilo Code','kilocode.kilo-code'), @('Claude Code (VS Code)','anthropic.claude-code'),
        @('Copilot LLM Gateway','andrewbutson.github-copilot-llm-gateway'), @('OmniCopilot','diegosouzapw.omnicopilot'))) {
        $list += @{ Name="Erweiterung $($e[0])"; Kind='ext'; Id=$e[1]; Core=$false; Ok=($ext -contains $e[1]) }
    }
    return $list
}
function Install-SysPilotAiPrereqs {
    <# Fragt je fehlendem Teil nach und installiert. -DryRun zeigt nur die Befehle. #>
    param([switch]$DryRun, [switch]$AssumeMissing)
    $missing = @(Get-SysPilotAiPrereqs -AssumeMissing:$AssumeMissing | Where-Object { -not $_.Ok })
    if (-not $missing.Count) { Write-Host '  Alles Noetige ist installiert.' -ForegroundColor Green; return }
    foreach ($m in $missing) {
        $shown = switch ($m.Kind) {
            'winget' { "winget install --id $($m.Id) -e" }
            'npm'    { "npm install -g $($m.Id)" }
            'ext'    { "code --install-extension $($m.Id)" }
        }
        if (Get-Command Get-SysPilotAiPriceLine -ErrorAction SilentlyContinue) {
            try { Write-Host "  $(Get-SysPilotAiPriceLine $m.Name)" -ForegroundColor DarkCyan } catch {}
        }
        if ($DryRun) { Write-Host "  FEHLT: $($m.Name) -> $shown"; continue }
        if (-not (Confirm-SysPilot "$($m.Name) fehlt. Installieren? ($shown)")) { continue }
        switch ($m.Kind) {
            'winget' { & winget install --id $m.Id -e --accept-source-agreements --accept-package-agreements }
            'npm'    { & npm.cmd install -g $m.Id }
            'ext'    { $code = Get-AicCode; if ($code) { & $code --install-extension $m.Id } else { Write-Host '  Erst VS Code installieren.' -ForegroundColor Yellow } }
        }
        if ($LASTEXITCODE -ne 0) { Write-Host "  $($m.Name): Installation meldet Fehler $LASTEXITCODE" -ForegroundColor Red }
        Update-AicPath
    }
}
function Add-SysPilotOmniRouteProvider {
    <# Traegt Anbieter mit den eigenen Keys des Users ein. Eingabe verdeckt,
       Uebergabe per stdin (Key steht nicht in der Befehlszeile). #>
    $or = Get-Command omniroute.cmd -ErrorAction SilentlyContinue
    if (-not $or) { Write-Host '  OmniRoute ist nicht installiert.' -ForegroundColor Yellow; return }
    $providers = @(
        @{ Id='gemini';     Name='Google Gemini (Gratis-Kontingent)'; Url='https://aistudio.google.com/apikey' }
        @{ Id='groq';       Name='Groq (Gratis-Kontingent)';          Url='https://console.groq.com/keys' }
        @{ Id='openrouter'; Name='OpenRouter (auch :free-Modelle)';   Url='https://openrouter.ai/settings/keys' }
        @{ Id='cerebras';   Name='Cerebras (Gratis-Kontingent)';      Url='https://cloud.cerebras.ai' }
        @{ Id='mistral';    Name='Mistral';                           Url='https://console.mistral.ai/api-keys' }
        @{ Id='nvidia';     Name='NVIDIA NIM';                        Url='https://build.nvidia.com' }
    )
    Write-Host "  Bereits eingetragene Anbieter-Keys: $(Get-AicProviderCount)"
    foreach ($p in $providers) {
        Write-Host ''
        Write-Host "  $($p.Name)  -  Key holen: $($p.Url)" -ForegroundColor Cyan
        $sec = Read-Host '  Key einfuegen (leer = ueberspringen)' -AsSecureString
        if ($sec.Length -eq 0) { continue }
        $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
        try { [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) | & $or.Source keys add $p.Id --stdin }
        finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr) }
    }
}

function Invoke-AicOrApi {
    <# OmniRoute-CLI mit JSON-Ausgabe. Umweg ueber Datei: grosse Ausgaben werden
       in einer Pipe abgeschnitten. #>
    param([string]$ApiArgs, [string]$Key)
    $f = Join-Path $env:TEMP ('or-' + [guid]::NewGuid().ToString('N') + '.txt')
    cmd.exe /d /c "omniroute --output json api $ApiArgs > `"$f`" 2>nul"
    $t = [IO.File]::ReadAllText($f, [Text.Encoding]::UTF8)
    Remove-Item -LiteralPath $f -ErrorAction SilentlyContinue
    $m = [regex]::Match($t, '\{\s*"' + $Key + '"')
    if (-not $m.Success) { return $null }
    return ($t.Substring($m.Index, $t.LastIndexOf('}') - $m.Index + 1) | ConvertFrom-Json)
}
function Get-SysPilotOmniRouteConnections { $r = Invoke-AicOrApi 'providers get-api-providers' 'connections'; if ($r) { @($r.connections) } }
function Get-SysPilotOmniRouteFreeModels {
    <# Der 'Kostenlos'-Filter von OmniRoute: Gratis-Modelle ohne eingestellte. #>
    $r = Invoke-AicOrApi 'free-models get-api-free-models' 'models'
    if ($r) { @($r.models | Where-Object { $_.freeType -ne 'discontinued' }) }
}
function Show-SysPilotOmniRouteFreeModels {
    <# Text: Gratis-Modelle der bei dir eingerichteten Anbieter. #>
    $mine = @(Get-SysPilotOmniRouteConnections | ForEach-Object { $_.provider } | Select-Object -Unique)
    $free = @(Get-SysPilotOmniRouteFreeModels)
    if (-not $free.Count) { return 'Keine Gratis-Liste erhalten (laeuft OmniRoute?).' }
    $hit = @($free | Where-Object { $mine -contains $_.provider })
    $log = @("Gratis-Modelle gesamt: $($free.Count), davon bei deinen Anbietern: $($hit.Count)")
    foreach ($g in ($hit | Group-Object provider | Sort-Object Name)) {
        $log += ('{0,-16} {1,3}: {2}' -f $g.Name, $g.Count, (($g.Group | Select-Object -First 3 | ForEach-Object { $_.modelId }) -join ', '))
    }
    $log += 'Route fuer nur-kostenlos: auto/best-free'
    return ($log -join "`r`n")
}
function Enable-SysPilotOmniRouteAutoSync {
    <# Schaltet je Anbieter-Verbindung 'Automatisches Abrufen von Upstream-Modellen'
       und 'Automatische Synchronisierung' ein. -Limit fuer einen Probelauf. #>
    param([int]$Limit = 0)
    $todo = @(Get-SysPilotOmniRouteConnections | Where-Object {
        $_.isActive -ne $false -and -not ($_.providerSpecificData.autoFetchModels -eq $true -and $_.providerSpecificData.autoSync -eq $true) })
    if ($Limit -gt 0) { $todo = @($todo | Select-Object -First $Limit) }
    if (-not $todo.Count) { return 'Auto-Abruf und Auto-Sync sind bereits ueberall an (oder OmniRoute laeuft nicht).' }
    $dir = (Get-AicPaths).Backup; New-Item -ItemType Directory -Force -Path $dir | Out-Null
    $bak = Join-Path $dir ('providerSpecificData-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.json')
    Write-AicJson $bak @($todo | ForEach-Object { [pscustomobject]@{ id=$_.id; provider=$_.provider; providerSpecificData=$_.providerSpecificData } })
    $ok = 0; $skip = 0; $fail = 0
    foreach ($c in $todo) {
        $psd = $c.providerSpecificData
        if (-not $psd) { $psd = New-Object psobject }
        # maskierte Werte nie zurueckschreiben - sonst waeren sie kaputt
        if (($psd | ConvertTo-Json -Depth 20 -Compress) -match '\*\*\*') { $skip++; continue }
        Set-AicProp $psd 'autoFetchModels' $true
        Set-AicProp $psd 'autoSync' $true
        $body = Join-Path $env:TEMP 'or-psd.json'
        Write-AicJson $body ([pscustomobject]@{ providerSpecificData = $psd })
        cmd.exe /d /c "omniroute api providers patch-api-providers-id- --id $($c.id) --body `"@$body`" >nul 2>nul"
        if ($LASTEXITCODE -eq 0) { $ok++ } else { $fail++ }
        Remove-Item -LiteralPath $body -ErrorAction SilentlyContinue
    }
    return "Auto-Sync eingeschaltet: $ok, uebersprungen: $skip, Fehler: $fail. Sicherung: $bak"
}

function Show-SysPilotAiClientsMenu {
    while ($true) {
        $items = @(
            @{ Label='Pruefen (nur lesen)'; Color='Cyan'; Tag='check' }
            @{ Label='Fehlendes installieren (Node.js, VS Code, OmniRoute, Erweiterungen)'; Color='Yellow'; Tag='install' }
            @{ Label='Anbieter mit eigenem API-Key hinzufuegen'; Color='Yellow'; Tag='provider' }
            @{ Label='Alles einrichten / reparieren (Cline, Kilo, OpenCode, Claude Code, Copilot)'; Color='Green'; Tag='setup' }
            @{ Label='Nur Cline umstellen (wartet bis VS Code zu ist)'; Color='Yellow'; Tag='cline' }
            @{ Label='OmniRoute-Key in Zwischenablage (fuer Copilot)'; Color='Cyan'; Tag='copy' }
            @{ Label='Gratis-Modelle anzeigen (Kostenlos-Filter)'; Color='Cyan'; Tag='free' }
            @{ Label='Modelle automatisch abrufen + synchronisieren (alle Anbieter)'; Color='Yellow'; Tag='sync' }
            @{ Label='Zurueck'; Color='Gray'; Tag='back' }
        )
        $sel = Show-SysPilotArrowMenu -Items $items -Title 'KI-Tools mit OmniRoute' -Footer 'Enter = Aktion, Esc = zurueck'
        if (-not $sel -or $sel -eq 'back') { return }
        Write-Host ''
        switch ($sel) {
            'check' { Write-Host (Test-SysPilotAiClients) }
            'install'  { Install-SysPilotAiPrereqs }
            'provider' { Add-SysPilotOmniRouteProvider }
            'setup' {
                Install-SysPilotAiPrereqs
                if ((Get-AicProviderCount) -eq 0) { Add-SysPilotOmniRouteProvider }
                if (@(Get-SysPilotAiPrereqs | Where-Object { $_.Core -and -not $_.Ok }).Count -or (Get-AicProviderCount) -eq 0) {
                    Write-Host '  Noch nicht alles vorhanden - Einrichtung ausgelassen.' -ForegroundColor Yellow
                } elseif (Confirm-SysPilot 'Einstellungen der KI-Tools aendern? (Sicherungen werden angelegt)') { Write-Host (Invoke-SysPilotAiClientSetup) }
            }
            'cline' { Write-Host (Set-SysPilotClineOmniRoute -Wait) }
            'free'  { Write-Host (Show-SysPilotOmniRouteFreeModels) }
            'sync'  { if (Confirm-SysPilot 'Auto-Abruf und Auto-Sync bei allen aktiven Anbietern einschalten?') { Write-Host (Enable-SysPilotOmniRouteAutoSync) } }
            'copy'  { Write-Host (Copy-SysPilotOmniRouteKey) }
        }
        Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
    }
}

Export-ModuleMember -Function Get-AicKey, Get-SysPilotOmniRouteConnections, Get-SysPilotOmniRouteFreeModels, Show-SysPilotOmniRouteFreeModels, Enable-SysPilotOmniRouteAutoSync, Get-SysPilotAiPrereqs, Install-SysPilotAiPrereqs, Add-SysPilotOmniRouteProvider, Show-SysPilotAiClientsMenu, Invoke-SysPilotAiClientSetup, Test-SysPilotAiClients, Set-SysPilotClineOmniRoute, Copy-SysPilotOmniRouteKey
