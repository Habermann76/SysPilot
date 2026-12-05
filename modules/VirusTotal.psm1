# ============================================================
# SysPilot - VirusTotal-Integration (Optionale 2. Meinungs-Instanz)
# Hash-Lookup (SHA256) ist kostenlos und sofort; Upload nur <32MB.
# Key: config.json -> Security.VirusTotalKeyCipher (DPAPI 'D1:').
# Rate-Limit Free-Tier: 4 Requests/Min, 500/Tag - wird respektiert.
# ============================================================

Add-Type -AssemblyName System.Security -ErrorAction SilentlyContinue
$script:VtBase = 'https://www.virustotal.com/api/v3'
$script:VtConfigPath = Join-Path $env:LOCALAPPDATA 'SysPilot\virustotal.json'

function script:Protect-VtSecret([string]$Plain) {
    $bytes = [Text.Encoding]::UTF8.GetBytes($Plain)
    $enc = [Security.Cryptography.ProtectedData]::Protect($bytes, $null, [Security.Cryptography.DataProtectionScope]::CurrentUser)
    return ('D1:' + [Convert]::ToBase64String($enc))
}
function script:Unprotect-VtSecret([string]$Cipher) {
    if (-not $Cipher) { return $null }
    if ($Cipher.StartsWith('D1:')) {
        try {
            $enc = [Convert]::FromBase64String($Cipher.Substring(3))
            $bytes = [Security.Cryptography.ProtectedData]::Unprotect($enc, $null, [Security.Cryptography.DataProtectionScope]::CurrentUser)
            return [Text.Encoding]::UTF8.GetString($bytes)
        } catch { return $null }
    }
    return $Cipher   # Altbestand: Klartext
}

function Get-SysPilotVirusTotalKey {
    <# Liefert den VT-API-Key (DPAPI-entschuesselt) oder $null. #>
    try {
        $cfg = Get-SysPilotConfig
        if ($cfg.Security -and $cfg.Security.PSObject.Properties['VirusTotalKeyCipher']) {
            return (Unprotect-VtSecret ([string]$cfg.Security.VirusTotalKeyCipher))
        }
    } catch {}
    # Fallback: lokale Datei (falls Config-Sektion fehlt)
    if (Test-Path $script:VtConfigPath) {
        try { $j = Get-Content $script:VtConfigPath -Raw | ConvertFrom-Json; return (Unprotect-VtSecret ([string]$j.KeyCipher)) } catch {}
    }
    return $null
}

function Set-SysPilotVirusTotalKey {
    <# Speichert den API-Key DPAPI-verschluesselt in config.json. #>
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Key)
    try {
        if (Get-Command Set-SysPilotConfigValue -ErrorAction SilentlyContinue) {
            Set-SysPilotConfigValue -Section 'Security' -Key 'VirusTotalKeyCipher' -Value $(if($Key){Protect-VtSecret $Key}else{$null})
            return @{ Ok=$true; Message=$(if($Key){'VirusTotal-Key gespeichert (DPAPI).'}else{'VirusTotal-Key entfernt.'}) }
        }
    } catch {}
    # Fallback ohne Common-Funktionen
    $j = @{ KeyCipher = $(if($Key){Protect-VtSecret $Key}else{$null}) }
    $j | ConvertTo-Json | Set-Content $script:VtConfigPath -Encoding UTF8
    return @{ Ok=$true; Message='VirusTotal-Key gespeichert (lokal, DPAPI).' }
}

function Invoke-SysPilotVtRequest {
    <# Interner VT-API-Call mit Key-Header + 429-Retry (1x, 65s). #>
    param([string]$Method='GET', [string]$Path, $Body=$null, [string]$OutFile=$null, [hashtable]$Form=$null)
    $key = Get-SysPilotVirusTotalKey
    if (-not $key) { return @{ Ok=$false; Status=0; Data=$null; Error='Kein VirusTotal-Key konfiguriert' } }
    $headers = @{ 'x-apikey' = $key }
    $uri = "$script:VtBase$Path"
    for ($try=0; $try -lt 2; $try++) {
        try {
            if ($Form) {
                # Multipart-Upload (Datei-Scan)
                $boundary = [guid]::NewGuid().ToString('N')
                $enc = [Text.Encoding]::UTF8
                $fileBytes = [IO.File]::ReadAllBytes($Form.FilePath)
                $fileName = Split-Path $Form.FilePath -Leaf
                $ms = New-Object IO.MemoryStream
                $w = New-Object IO.StreamWriter($ms)
                $w.Write("--$boundary`r`nContent-Disposition: form-data; name=`"file`"; filename=`"$fileName`"`r`nContent-Type: application/octet-stream`r`n`r`n")
                $w.Flush()
                $ms.Write($fileBytes, 0, $fileBytes.Length)
                $w.Write("`r`n--$boundary--`r`n"); $w.Flush()
                $bodyBytes = $ms.ToArray(); $ms.Close()
                $r = Invoke-WebRequest $uri -Method POST -Headers $headers -ContentType "multipart/form-data; boundary=$boundary" -Body $bodyBytes -UseBasicParsing -TimeoutSec 300
            } elseif ($OutFile) {
                Invoke-WebRequest $uri -Method $Method -Headers $headers -OutFile $OutFile -UseBasicParsing -TimeoutSec 60 | Out-Null
                return @{ Ok=$true; Status=200; Data=$null; Error='' }
            } elseif ($Body) {
                $r = Invoke-WebRequest $uri -Method $Method -Headers $headers -ContentType 'application/json' -Body ($Body | ConvertTo-Json -Depth 6 -Compress) -UseBasicParsing -TimeoutSec 60
            } else {
                $r = Invoke-WebRequest $uri -Method $Method -Headers $headers -UseBasicParsing -TimeoutSec 60
            }
            $data = $null
            if ($r.Content) { try { $data = $r.Content | ConvertFrom-Json } catch { $data = $r.Content } }
            return @{ Ok=$true; Status=[int]$r.StatusCode; Data=$data; Error='' }
        } catch {
            $code = 0
            if ($_.Exception.Response) { try { $code = [int]$_.Exception.Response.StatusCode } catch {} }
            if ($code -eq 429 -and $try -eq 0) { Start-Sleep -Seconds 65; continue }
            $msg = $_.Exception.Message
            if ($code -eq 404) { return @{ Ok=$false; Status=404; Data=$null; Error='not found' } }
            return @{ Ok=$false; Status=$code; Data=$null; Error=$msg }
        }
    }
    return @{ Ok=$false; Status=429; Data=$null; Error='Rate-Limit (4/min Free-Tier) - spaeter erneut versuchen' }
}

function Get-SysPilotFileSha256 {
    param([Parameter(Mandatory)][string]$Path)
    return (Get-FileHash $Path -Algorithm SHA256).Hash.ToLower()
}

function Get-SysPilotVirusTotalFileReport {
    <# Hash-Lookup: liefert Stats, falls die Datei VT bereits kennt. #>
    param([Parameter(Mandatory)][string]$Path)
    $hash = Get-SysPilotFileSha256 -Path $Path
    $r = Invoke-SysPilotVtRequest -Path "/files/$hash"
    if (-not $r.Ok) {
        if ($r.Status -eq 404) { return @{ Known=$false; Hash=$hash; Verdict='UNKNOWN'; Stats=$null; Permalink='' } }
        return @{ Known=$false; Hash=$hash; Verdict='ERROR'; Stats=$null; Permalink=''; Error=$r.Error }
    }
    $a = $r.Data.data.attributes
    $st = $a.last_analysis_stats
    $mal = [int]$st.malicious; $susp = [int]$st.suspicious; $harmless = [int]$st.harmless
    $verdict = if ($mal -gt 0) { 'MALICIOUS' } elseif ($susp -gt 0) { 'SUSPICIOUS' } else { 'CLEAN' }
    return @{ Known=$true; Hash=$hash; Verdict=$verdict; Stats=$st; Permalink=[string]$a.last_analysis_stats.PSObject.Properties['malicious'].Value; PermalinkUrl=[string]$a.permalink; MeaningfulName=[string]$a.meaningful_name; Error='' }
}

function Invoke-SysPilotVirusTotalFileScan {
    <# Voller Scan: Hash-Lookup, sonst Upload (nur <32MB) + Poll. #>
    param([Parameter(Mandatory)][string]$Path, [int]$PollSeconds=90)
    $rep = Get-SysPilotVirusTotalFileReport -Path $Path
    if ($rep.Known -or $rep.Verdict -eq 'ERROR') { return $rep }
    $sizeMB = [math]::Round((Get-Item $Path).Length/1MB,1)
    if ($sizeMB -gt 32) {
        return @{ Known=$false; Hash=$rep.Hash; Verdict='UNKNOWN'; Stats=$null; Permalink=''; Error="Datei zu gross fuer VT-Upload ($sizeMB MB > 32 MB) - Hash unbekannt" }
    }
    $up = Invoke-SysPilotVtRequest -Method POST -Path '/files' -Form @{ FilePath=$Path }
    if (-not $up.Ok) { return @{ Known=$false; Hash=$rep.Hash; Verdict='ERROR'; Stats=$null; Permalink=''; Error="Upload fehlgeschlagen: $($up.Error)" } }
    $aid = [string]$up.Data.data.id
    # Poll bis abgeschlossen (max $PollSeconds)
    $deadline = (Get-Date).AddSeconds($PollSeconds)
    while ((Get-Date) -lt $deadline) {
        Start-Sleep -Seconds 10
        $an = Invoke-SysPilotVtRequest -Path "/analyses/$aid"
        if ($an.Ok -and $an.Data.data.attributes.status -eq 'completed') {
            $st = $an.Data.data.attributes.stats
            $mal = [int]$st.malicious; $susp = [int]$st.suspicious
            $verdict = if ($mal -gt 0) { 'MALICIOUS' } elseif ($susp -gt 0) { 'SUSPICIOUS' } else { 'CLEAN' }
            return @{ Known=$true; Hash=$rep.Hash; Verdict=$verdict; Stats=$st; Permalink=[string]$an.Data.data.attributes.permalink; MeaningfulName=''; Error='' }
        }
    }
    return @{ Known=$false; Hash=$rep.Hash; Verdict='PENDING'; Stats=$null; Permalink=''; Error='Analyse noch nicht abgeschlossen (VT braucht ~1-2 Min) - spaeter per Hash erneut pruefen' }
}

function Invoke-SysPilotVirusTotalUrlScan {
    <# URL-Scan (VT laedt die Datei selbst - auch >32MB). #>
    param([Parameter(Mandatory)][string]$Url)
    $post = Invoke-SysPilotVtRequest -Method POST -Path '/urls' -Body @{ url=$Url }
    if (-not $post.Ok) { return @{ Ok=$false; Verdict='ERROR'; Error=$post.Error } }
    $aid = [string]$post.Data.data.id
    Start-Sleep -Seconds 15
    $an = Invoke-SysPilotVtRequest -Path "/analyses/$aid"
    if ($an.Ok -and $an.Data.data.attributes.status -eq 'completed') {
        $st = $an.Data.data.attributes.stats
        $mal = [int]$st.malicious; $susp = [int]$st.suspicious
        $verdict = if ($mal -gt 0) { 'MALICIOUS' } elseif ($susp -gt 0) { 'SUSPICIOUS' } else { 'CLEAN' }
        return @{ Ok=$true; Verdict=$verdict; Stats=$st; Permalink=[string]$an.Data.data.attributes.permalink }
    }
    return @{ Ok=$false; Verdict='PENDING'; Error='URL-Analyse laeuft noch - VT-Seite im Browser pruefen' }
}

function Show-SysPilotVirusTotalResult {
    param($Report, [string]$Label='Datei')
    $v = [string]$Report.Verdict
    $col = switch ($v) { 'CLEAN' {'Green'} 'SUSPICIOUS' {'Yellow'} 'MALICIOUS' {'Red'} 'PENDING' {'DarkYellow'} default {'DarkGray'} }
    Write-Host "`n  === VirusTotal: $Label ===" -ForegroundColor Cyan
    Write-Host "  Verdict: $v" -ForegroundColor $col
    if ($Report.Stats) {
        Write-Host ("  Scanner: {0} malicious / {1} suspicious / {2} harmless / {3} benign" -f $Report.Stats.malicious, $Report.Stats.suspicious, $Report.Stats.harmless, $Report.Stats.undetected) -ForegroundColor White
    }
    if ($Report.Hash) { Write-Host "  SHA256: $($Report.Hash)" -ForegroundColor DarkGray }
    if ($Report.PermalinkUrl) { Write-Host "  Report: $($Report.PermalinkUrl)" -ForegroundColor DarkCyan }
    if ($Report.Error) { Write-Host "  Hinweis: $($Report.Error)" -ForegroundColor DarkYellow }
    if ($v -eq 'MALICIOUS') {
        Write-Host "`n  NICHT VERWENDEN - VirusTotal meldet Malware." -ForegroundColor Red
        Write-Host '  Defender-Scan (MpCmdRun) zusaetzlich empfohlen.' -ForegroundColor Red
    }
}

function Show-SysPilotVirusTotalMenu {
    <# VirusTotal-Manager: Key-Setup, Status, Datei-/URL-Scan, Quick-Check. #>
    while ($true) {
        $key = Get-SysPilotVirusTotalKey
        Write-Host "`n  ========================================================" -ForegroundColor Cyan
        Write-Host "           SYSPilot VIRUSTOTAL" -ForegroundColor Cyan
        Write-Host "  ========================================================" -ForegroundColor Cyan
        Write-Host "  API-Key: $(if($key){'konfiguriert'}else{'NICHT konfiguriert'})" -ForegroundColor $(if($key){'Green'}else{'Yellow'})
        Write-Host "  Free-Tier: 4 Req/Min, 500/Tag | Hash-Lookup gratis, Upload <32MB" -ForegroundColor DarkGray
        $items = @(
            @{ Label='[*] API-Key eintragen/aendern'; Color='Yellow'; Tag='key' }
            @{ Label='[T] Verbindung testen'; Color='Cyan'; Tag='test' }
            @{ Label='[D] Datei scannen (Hash + Upload <32MB)'; Color='Green'; Tag='file' }
            @{ Label='[U] URL scannen (VT laedt selbst, auch >32MB)'; Color='Green'; Tag='url' }
            @{ Label='[H] Hash-Lookup (nur SHA256-Abgleich, kein Upload)'; Color='White'; Tag='hash' }
            @{ Label='[?] Info: was VT kann / was nicht'; Color='DarkGray'; Tag='info' }
            @{ Label='Zurueck'; Color='DarkGray'; Tag=$null }
        )
        $sel = Show-SysPilotArrowMenu -Items $items -Title 'VirusTotal' -Footer 'Enter = auswaehlen, Esc = zurueck'
        if ($null -eq $sel) { return }
        switch ($sel.Tag) {
            'key' {
                $k = Read-SysPilotInput 'VirusTotal API-Key (vt-Apartment -> API Key; leer = entfernen)'
                if ($null -ne $k) {
                    $r = Set-SysPilotVirusTotalKey -Key $k.Trim()
                    Write-Host "  $($r.Message)" -ForegroundColor Green
                    Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
                }
            }
            'test' {
                $r = Invoke-SysPilotVtRequest -Path '/users/current'
                if ($r.Ok) { Write-Host "  [OK] VT erreichbar - User: $($r.Data.data.attributes.username)" -ForegroundColor Green }
                else { Write-Host "  [!] $($r.Error)" -ForegroundColor Red }
                Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
            }
            'file' {
                $p = Read-SysPilotInput 'Pfad zur Datei (z.B. C:\Downloads\setup.exe)'
                if ($p -and (Test-Path $p)) {
                    Write-Host '  Scanne ...' -ForegroundColor DarkGray
                    $rep = Invoke-SysPilotVirusTotalFileScan -Path $p
                    Show-SysPilotVirusTotalResult -Report $rep -Label (Split-Path $p -Leaf)
                } else { Write-Host '  Datei nicht gefunden.' -ForegroundColor Red }
                Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
            }
            'url' {
                $u = Read-SysPilotInput 'URL (Download-Link)'
                if ($u) {
                    Write-Host '  URL-Scan laeuft (VT laedt + scannt, ~1-2 Min) ...' -ForegroundColor DarkGray
                    $rep = Invoke-SysPilotVirusTotalUrlScan -Url $u.Trim()
                    Show-SysPilotVirusTotalResult -Report $rep -Label $u
                }
                Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
            }
            'hash' {
                $p = Read-SysPilotInput 'Pfad zur Datei (nur SHA256-Abgleich)'
                if ($p -and (Test-Path $p)) {
                    $rep = Get-SysPilotVirusTotalFileReport -Path $p
                    Show-SysPilotVirusTotalResult -Report $rep -Label (Split-Path $p -Leaf)
                }
                Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
            }
            'info' {
                Write-Host "`n  VirusTotal = 70+ Antivirus-Engines auf einem Hash/Upload." -ForegroundColor White
                Write-Host '  HASH-LOOKUP: SHA256 gegen VT-DB - gratis, sofort, kein Upload noetig.' -ForegroundColor White
                Write-Host '  UPLOAD: nur <32MB (API-Limit). Groesse Dateien -> URL-Scan.' -ForegroundColor White
                Write-Host '  URL-SCAN: VT laedt die Datei selbst - funktioniert auch >32MB.' -ForegroundColor White
                Write-Host '  DECKUNG: nicht jede Datei ist in der VT-DB - UNKNOWN heisst nicht sauber.' -ForegroundColor Yellow
                Write-Host '  VERDECKT: Windows Defender scannt real-time - VT ist die 2. Meinung' -ForegroundColor White
                Write-Host '  + Scan von Dateien, die Defender nicht erkennt (0-day).' -ForegroundColor White
                Write-Host '  KEY: virustotal.com -> Registrieren -> API Key (kostenlos).' -ForegroundColor DarkCyan
                Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
            }
        }
    }
}

function Show-SysPilotVirusTotalWindow {
    <# WPF-Frontend: API-Key-Eingabe, Status, Datei-/URL-/Hash-Scan.
       Laeuft in jedem STA-Kontext (GUI, powershell.exe). #>
    param($Owner)
    Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,Microsoft.VisualBasic -ErrorAction SilentlyContinue
    $vxaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="SysPilot - VirusTotal" Width="680" Height="560" MinWidth="560" MinHeight="440"
        WindowStartupLocation="CenterOwner" ResizeMode="CanResizeWithGrip"
        Background="#FF1E1E2E" Foreground="#FFE0E0E0">
  <Window.Resources>
    <Style TargetType="Button"><Setter Property="Background" Value="#FF2D2D44"/><Setter Property="Foreground" Value="#FFE0E0E0"/><Setter Property="BorderBrush" Value="#FF4A4A6A"/><Setter Property="Padding" Value="10,4"/><Setter Property="Margin" Value="3"/><Setter Property="Cursor" Value="Hand"/></Style>
    <Style TargetType="TextBox"><Setter Property="Background" Value="#FF252538"/><Setter Property="Foreground" Value="#FFEAEAF2"/><Setter Property="BorderBrush" Value="#FF4A4A6A"/><Setter Property="Padding" Value="6,4"/></Style>
    <Style TargetType="TextBlock"><Setter Property="Foreground" Value="#FFE0E0E0"/></Style>
  </Window.Resources>
  <DockPanel Margin="14">
    <StackPanel DockPanel.Dock="Top">
      <TextBlock Text="VirusTotal - 2. Meinung fuer Downloads" FontSize="17" FontWeight="Bold" Foreground="#FF4FC3F7"/>
      <TextBlock Text="70+ Scanner pro Hash/Upload. Hash-Lookup gratis &amp; sofort, Upload nur &lt;32MB, URL-Scan laedt VT selbst. Free-Tier: 4 Req/Min, 500/Tag." FontSize="11" Foreground="#FF9E9E9E" TextWrapping="Wrap" Margin="0,2,0,10"/>
      <DockPanel Margin="0,0,0,8">
        <TextBlock Text="API-Key:" VerticalAlignment="Center" Margin="0,0,8,0" Foreground="#FF9E9E9E"/>
        <PasswordBox x:Name="KeyBox" Width="380" VerticalAlignment="Center" ToolTip="Key wird DPAPI-verschluesselt gespeichert, nie angezeigt"/>
        <Button x:Name="BtnSaveKey" Content="Speichern" Margin="8,0,3,0"/>
        <Button x:Name="BtnRemoveKey" Content="Entfernen" Margin="3,0,0,0"/>
      </DockPanel>
      <TextBlock x:Name="KeyStatus" FontSize="11" Margin="0,0,0,8"/>
      <StackPanel Orientation="Horizontal" Margin="0,0,0,10">
        <Button x:Name="BtnTest" Content="Verbindung testen" ToolTip="GET /users/current - Prueft Key + Erreichbarkeit"/>
        <Button x:Name="BtnFile" Content="Datei scannen..." ToolTip="SHA256-Lookup, sonst Upload &lt;32MB + VT-Analyse"/>
        <Button x:Name="BtnUrl" Content="URL scannen..." ToolTip="VT laedt die Datei selbst - auch >32MB"/>
        <Button x:Name="BtnHash" Content="Hash-Lookup..." ToolTip="Nur SHA256-Abgleich, kein Upload"/>
        <Button x:Name="BtnInfo" Content="Info" HorizontalAlignment="Right"/>
      </StackPanel>
    </StackPanel>
    <TextBox x:Name="ResultBox" IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto"
             Background="#FF16161F" Foreground="#FFD7E3F4" BorderThickness="1" BorderBrush="#FF4A4A6A"
             FontFamily="Consolas" FontSize="12" Padding="8"/>
    <TextBlock x:Name="StatusText" DockPanel.Dock="Bottom" FontSize="11" Foreground="#FF9E9E9E" Margin="0,8,0,0" TextWrapping="Wrap"/>
  </DockPanel>
</Window>
"@
    $vwin = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader ([xml]$vxaml)))
    if ($Owner) { $vwin.Owner = $Owner } else { $vwin.WindowStartupLocation = 'CenterScreen' }
    $vc = @{}
    foreach ($n in 'KeyBox','KeyStatus','ResultBox','StatusText','BtnSaveKey','BtnRemoveKey','BtnTest','BtnFile','BtnUrl','BtnHash','BtnInfo') {
        $vc[$n] = $vwin.FindName($n)
    }
    $modPath = (Get-Module VirusTotal).Path
    $modDir = Split-Path $modPath -Parent
    $script:_vtJob = $null
    $setStatus = { param($t,$col) $vc.StatusText.Text = $t; try { $vc.StatusText.Foreground = [Windows.Media.BrushConverter]::new().ConvertFrom($col) } catch {} }
    $setResult = { param($t,$col) $vc.ResultBox.Text = $t; try { $vc.ResultBox.Foreground = [Windows.Media.BrushConverter]::new().ConvertFrom($col) } catch {} }

    $refreshKeyStatus = {
        if (Get-SysPilotVirusTotalKey) {
            $vc.KeyStatus.Text = 'Status: API-Key konfiguriert (DPAPI-verschluesselt)'
            $vc.KeyStatus.Foreground = [Windows.Media.BrushConverter]::new().ConvertFrom('#FF81C784')
        } else {
            $vc.KeyStatus.Text = 'Status: KEIN API-Key - Virenschutz inaktiv. Key: virustotal.com -> Registrieren -> API Key'
            $vc.KeyStatus.Foreground = [Windows.Media.BrushConverter]::new().ConvertFrom('#FFFFB74D')
        }
    }
    & $refreshKeyStatus

    $fmtReport = {
        param($rep, [string]$label)
        $v = [string]$rep.Verdict
        $col = switch ($v) { 'CLEAN' {'#FF81C784'} 'SUSPICIOUS' {'#FFFFB74D'} 'MALICIOUS' {'#FFE57373'} 'PENDING' {'#FFFFD54F'} default {'#FF9E9E9E'} }
        $sb = New-Object Text.StringBuilder
        [void]$sb.AppendLine("=== VirusTotal: $label ===")
        [void]$sb.AppendLine("Verdict: $v")
        if ($rep.Stats) { [void]$sb.AppendLine(("Scanner: {0} malicious / {1} suspicious / {2} harmless / {3} benign" -f $rep.Stats.malicious, $rep.Stats.suspicious, $rep.Stats.harmless, $rep.Stats.undetected)) }
        if ($rep.Hash) { [void]$sb.AppendLine("SHA256: $($rep.Hash)") }
        if ($rep.PermalinkUrl) { [void]$sb.AppendLine("Report: $($rep.PermalinkUrl)") }
        if ($rep.Error) { [void]$sb.AppendLine("Hinweis: $($rep.Error)") }
        if ($v -eq 'MALICIOUS') { [void]$sb.AppendLine("`nNICHT VERWENDEN - VirusTotal meldet Malware. Defender-Scan empfohlen.") }
        return @{ Text=$sb.ToString(); Color=$col }
    }

    $startJob = {
        param([string]$kind, [string]$arg1)
        if ($script:_vtJob -and $script:_vtJob.State -eq 'Running') { & $setStatus 'Ein Scan laeuft bereits...' '#FFFFB74D'; return }
        $body = switch ($kind) {
            'test'   { "`$r = Invoke-SysPilotVtRequest -Path '/users/current'; if (`$r.Ok) { 'OK|'+`$r.Data.data.attributes.username } else { 'ERR|'+`$r.Error }" }
            'file'   { "`$r = Invoke-SysPilotVirusTotalFileScan -Path '$($arg1 -replace "'","''")'; `$r | ConvertTo-Json -Depth 6 -Compress" }
            'url'    { "`$r = Invoke-SysPilotVirusTotalUrlScan -Url '$($arg1 -replace "'","''")'; if (`$r.Ok) { `$r | ConvertTo-Json -Depth 6 -Compress } else { 'ERR|'+`$r.Error }" }
            'hash'   { "`$r = Get-SysPilotVirusTotalFileReport -Path '$($arg1 -replace "'","''")'; `$r | ConvertTo-Json -Depth 6 -Compress" }
        }
        $script:_vtJob = Start-Job -ScriptBlock ([scriptblock]::Create("Import-Module '$modDir\Common.psm1' -Force -ErrorAction SilentlyContinue -WarningAction SilentlyContinue; Import-Module '$modPath' -Force -ErrorAction Stop; $body"))
        & $setStatus "Scan laeuft im Hintergrund ($kind) - kein Blockieren der Oberflaeche..." '#FF9E9E9E'
        $script:_vtKind = $kind
        $script:_vtTimer = New-Object System.Windows.Threading.DispatcherTimer
        $script:_vtTimer.Interval = [TimeSpan]::FromSeconds(1)
        $script:_vtTimer.Add_Tick({
            if ($script:_vtJob.State -ne 'Running') {
                $script:_vtTimer.Stop()
                $out = Receive-Job $script:_vtJob -ErrorAction SilentlyContinue
                Remove-Job $script:_vtJob -Force -ErrorAction SilentlyContinue
                $script:_vtJob = $null
                if (-not $out) { & $setStatus 'Scan ohne Ergebnis beendet.' '#FFFFB74D'; return }
                $line = [string]($out | Select-Object -First 1)
                if ($script:_vtKind -eq 'test') {
                    if ($line.StartsWith('OK|')) { & $setResult "Verbindung OK - VT-User: $($line.Substring(3))" '#FF81C784'; & $setStatus 'Verbindung getestet.' '#FF81C784' }
                    else { & $setResult "Verbindung fehlgeschlagen: $line" '#FFE57373'; & $setStatus 'Test fehlgeschlagen.' '#FFE57373' }
                } else {
                    $rep = $null; try { $rep = $line | ConvertFrom-Json } catch {}
                    if ($line.StartsWith('ERR|')) { & $setResult $line '#FFE57373'; & $setStatus 'Scan-Fehler.' '#FFE57373' }
                    elseif ($rep) { $f = & $fmtReport $rep $(if($script:_vtKind -eq 'url'){'URL'}else{'Datei'}); & $setResult $f.Text $f.Color; & $setStatus "Fertig: $($rep.Verdict)" $f.Color }
                    else { & $setResult $line '#FFD7E3F4'; & $setStatus 'Fertig.' '#FF81C784' }
                }
            }
        })
        $script:_vtTimer.Start()
    }

    $pickFile = {
        $dlg = New-Object Microsoft.Win32.OpenFileDialog
        $dlg.Title = 'Datei fuer VirusTotal-Scan waehlen'
        $dlg.Filter = 'Alle Dateien (*.*)|*.*'
        if ($dlg.ShowDialog() -eq 'OK') { return $dlg.FileName }
        return $null
    }

    $vc.BtnSaveKey.Add_Click({
        $k = $vc.KeyBox.Password
        if (-not $k.Trim()) { & $setStatus 'Key-Feld leer - nichts gespeichert.' '#FFFFB74D'; return }
        $r = Set-SysPilotVirusTotalKey -Key $k.Trim()
        $vc.KeyBox.Password = ''
        & $setStatus $r.Message '#FF81C784'
        & $refreshKeyStatus
    })
    $vc.BtnRemoveKey.Add_Click({
        $r = Set-SysPilotVirusTotalKey -Key ''
        & $setStatus $r.Message '#FFFFB74D'
        & $refreshKeyStatus
    })
    $vc.BtnTest.Add_Click({ & $startJob 'test' '' })
    $vc.BtnFile.Add_Click({ $p = & $pickFile; if ($p) { & $startJob 'file' $p } })
    $vc.BtnHash.Add_Click({ $p = & $pickFile; if ($p) { & $startJob 'hash' $p } })
    $vc.BtnUrl.Add_Click({
        $u = [Microsoft.VisualBasic.Interaction]::InputBox('URL fuer VirusTotal-Scan eingeben:', 'VirusTotal URL-Scan', '')
        if ($u) { & $startJob 'url' $u.Trim() }
    })
    $vc.BtnInfo.Add_Click({
        & $setResult "VirusTotal buendelt 70+ Antivirus-Engines.`n`nHASH-LOOKUP: SHA256 gegen VT-Datenbank - gratis, sofort, kein Upload noetig.`nUPLOAD: nur <32MB (API-Limit). Groesse Dateien -> URL-Scan.`nURL-SCAN: VT laedt die Datei selbst - funktioniert auch >32MB.`n`nWichtig: UNKNOWN heisst nicht sauber - nicht jede Datei ist in der VT-DB.`nDefender scannt real-time; VT ist die zweite Meinung + 0-day-Abdeckung.`n`nKEY: virustotal.com -> kostenlos registrieren -> API Key." '#FFD7E3F4'
    })
    $vwin.Add_Closed({ try { if ($script:_vtJob -and $script:_vtJob.State -eq 'Running') { Stop-Job $script:_vtJob -ErrorAction SilentlyContinue; Remove-Job $script:_vtJob -Force -ErrorAction SilentlyContinue } } catch {} })
    $vwin.ShowDialog() | Out-Null
}

$script:VtHashCache = @{}

function Invoke-SysPilotVirusTotalAutoCheck {
    <# Auto-Check nach jedem Download: SHA256-Lookup (Session-Cache),
       eine Konsole-Zeile fuer JEdes VT-Ergebnis, Report zurueck.
       Nur aktiv wenn API-Key konfiguriert. #>
    param([Parameter(Mandatory)][string]$Path, [string]$Label='')
    if (-not (Get-SysPilotVirusTotalKey)) { return $null }
    try {
        $hash = Get-SysPilotFileSha256 -Path $Path
        if ($script:VtHashCache.ContainsKey($hash)) { $rep = $script:VtHashCache[$hash] }
        else {
            $rep = Get-SysPilotVirusTotalFileReport -Path $Path
            if ($script:VtHashCache.Count -gt 500) { $script:VtHashCache.Clear() }
            $script:VtHashCache[$hash] = $rep
        }
        if (-not $rep -or $rep.Verdict -notin @('CLEAN','SUSPICIOUS','MALICIOUS')) { return $rep }
        $st = $rep.Stats
        $total = 0; $mal = 0
        if ($st) { $mal = [int]$st.malicious; $total = $mal + [int]$st.suspicious + [int]$st.harmless + [int]$st.undetected }
        $cnt = if ($total -gt 0) { "$mal/$total" } else { '?' }
        $name = if ($Label) { $Label } else { Split-Path $Path -Leaf }
        $line = $null; $col = 'DarkGray'
        switch ($rep.Verdict) {
            'MALICIOUS'  { $line = "[VT] MALICIOUS ($cnt Scanner) - $name : DATEI NICHT AUSFUEHREN!"; $col = 'Red' }
            'SUSPICIOUS' { $line = "[VT] SUSPICIOUS ($cnt Scanner) - $name : bitte pruefen"; $col = 'Yellow' }
            'CLEAN'      { $line = "[VT] CLEAN ($cnt Scanner) - $name" }
        }
        if ($line) {
            Write-Host "  $line" -ForegroundColor $col
            # Auch ins Aktivitaets-Log der offenen Fenster (WPF-Panels)
            try { if (Get-Command Write-SysPilotPanelLog -ErrorAction SilentlyContinue) { Write-SysPilotPanelLog $line } } catch {}
        }
        return $rep
    } catch { return $null }
}

function Invoke-SysPilotVirusTotalQuickCheck {
    <# Schneller Hash-Check fuer Auto-Pfade (SmartDownload):
       nur wenn Key konfiguriert, nur Hash-Lookup (1 Request). #>
    param([Parameter(Mandatory)][string]$Path)
    if (-not (Get-SysPilotVirusTotalKey)) { return $null }
    try {
        $hash = Get-SysPilotFileSha256 -Path $Path
        if ($script:VtHashCache.ContainsKey($hash)) { $rep = $script:VtHashCache[$hash] }
        else { $rep = Get-SysPilotVirusTotalFileReport -Path $Path }
        if ($rep.Verdict -eq 'MALICIOUS' -or $rep.Verdict -eq 'SUSPICIOUS') {
            return $rep
        }
    } catch {}
    return $null
}

Export-ModuleMember -Function `
    Get-SysPilotVirusTotalKey, Set-SysPilotVirusTotalKey, `
    Invoke-SysPilotVtRequest, Get-SysPilotFileSha256, `
    Get-SysPilotVirusTotalFileReport, Invoke-SysPilotVirusTotalFileScan, `
    Invoke-SysPilotVirusTotalUrlScan, Show-SysPilotVirusTotalResult, `
    Show-SysPilotVirusTotalMenu, Invoke-SysPilotVirusTotalQuickCheck, `
    Show-SysPilotVirusTotalWindow, Invoke-SysPilotVirusTotalAutoCheck
