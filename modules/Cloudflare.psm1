#requires -Version 5.1
<#
    Cloudflare.psm1 - Cloudflare-Integration fuer SysPilot:
      A) CF-geschuetzte Downloads: Challenge-Erkennung + Browser-Impersion
         via Python curl_cffi (TLS-Fingerprint wie Chrome)
      B) Cloudflare WARP (1.1.1.1): Install, Status, Connect/Disconnect, Modi
      D) cloudflared-Tunnel: Uebersicht, Quick-Tunnel, Named-Tunnel, Loeschen
    Alles idempotent, ASCII-sicher, PS 5.1-kompatibel.
#>

function Get-SysPilotCloudflaredExe {
    <# cloudflared.exe finden (PATH, WinGet-Links, Standardpfade). #>
    $c = (Get-Command cloudflared -ErrorAction SilentlyContinue).Source
    if ($c -and (Test-Path $c)) { return $c }
    foreach ($p in "$env:ProgramFiles (x86)\cloudflared\cloudflared.exe",
                    "$env:ProgramFiles\cloudflared\cloudflared.exe",
                    "$env:LOCALAPPDATA\Microsoft\WinGet\Links\cloudflared.exe") {
        if (Test-Path $p) { return $p }
    }
    return $null
}

function Install-SysPilotCloudflared {
    <# cloudflared ueber winget installieren. #>
    $res = @{ Ok=$false; Via=''; Error='' }
    $w = $null
    try { $w = Get-SysPilotWingetExe } catch {}
    if (-not $w) { try { $w = (Get-Command winget.exe -ErrorAction Stop).Source } catch { $w = $null } }
    if (-not $w) { $res.Error = 'winget nicht gefunden'; return $res }
    $log = Join-Path $env:TEMP 'syspilot-cloudflared-install.log'
    try {
        & $w install --id 'Cloudflare.cloudflared' --exact --accept-package-agreements --accept-source-agreements --disable-interactivity 2>&1 | Out-File $log -Encoding utf8
        Start-Sleep -Seconds 2
        $cf = Get-SysPilotCloudflaredExe
        if ($cf) { $res.Ok = $true; $res.Via = 'winget' }
        else { $res.Error = "installiert, aber cloudflared nicht gefunden (Log: $log)" }
    } catch { $res.Error = $_.Exception.Message }
    return $res
}

# =====================================================================
# A) Cloudflare-geschuetzte Downloads
# =====================================================================

function Test-SysPilotCfChallenge {
    <# Probe-GET (liest nur den Anfang der Antwort): erkennt
       Cloudflare-Challenge-Seiten (403/503 + challenge-Markierungen).
       Rueckgabe: @{IsChallenge;Status;Reason} oder $null bei Netzfehler. #>
    param(
        [Parameter(Mandatory)][string]$Uri,
        [int]$ProbeBytes = 65536
    )
    try {
        $req = [Net.HttpWebRequest]::Create($Uri)
        $req.Method = 'GET'
        $req.UserAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36'
        $req.AllowAutoRedirect = $true
        $req.Timeout = 20000
        $req.ReadWriteTimeout = 15000
        $req.AutomaticDecompression = [Net.DecompressionMethods]::GZip -bor [Net.DecompressionMethods]::Deflate
        $resp = $req.GetResponse()
        try {
            $status = [int]$resp.StatusCode
            $hdrs = @{}
            foreach ($k in @($resp.Headers.AllKeys)) { $hdrs[[string]$k.ToLower()] = ([string]$resp.Headers[$k]) }
            $ms = New-Object IO.MemoryStream
            $rs = $resp.GetResponseStream()
            $buf = New-Object byte[] 8192
            $total = 0
            while ($total -lt $ProbeBytes) {
                $want = [Math]::Min(8192, $ProbeBytes - $total)
                $n = $rs.Read($buf, 0, $want)
                if ($n -le 0) { break }
                $ms.Write($buf, 0, $n); $total += $n
            }
            try { $rs.Close() } catch {}
            $ms.Position = 0
            $body = [Text.Encoding]::UTF8.GetString($ms.ToArray())
            $head = $body.Substring(0, [Math]::Min(8192, $body.Length))
            $isCfEdge = ($hdrs['server'] -match 'cloudflare') -or $hdrs.ContainsKey('cf-ray') -or $hdrs.ContainsKey('cf-mitigated')
            $markers = 'challenge-platform|cdn-cgi/challenge|Just a moment|cf-chl-|Attention Required|_cf_chl_opt'
            $challenge = ($hdrs['cf-mitigated'] -eq 'challenge') -or ($head -match $markers)
            $isHtml = ($hdrs['content-type'] -match 'text/html')
            if ($challenge -and ($isHtml -or $status -in @(401,403,503))) {
                return @{ IsChallenge=$true; Status=$status; Reason='Cloudflare-Challenge' }
            }
            if ($isCfEdge -and $status -in @(403,503) -and -not $challenge) {
                return @{ IsChallenge=$false; Status=$status; Reason='CF-Edge-Fehler (kein Challenge)' }
            }
            return @{ IsChallenge=$false; Status=$status }
        } finally { try { $resp.Close() } catch {} }
    } catch {
        return @{ IsChallenge=$false; Status=0; Reason="Probe-Fehler: $($_.Exception.Message)" }
    }
}

function Install-SysPilotCurlCffi {
    <# Installiert curl_cffi (Python, Chrome-TLS-Impersion) via pip. #>
    $res = @{ Ok=$false; Via=''; Error='' }
    $py = $null
    try { if (Get-Command Get-SysPilotPythonExeForPip -ErrorAction SilentlyContinue) { $py = Get-SysPilotPythonExeForPip } } catch {}
    if (-not $py) { $py = (Get-Command python.exe -ErrorAction SilentlyContinue).Source }
    if (-not $py) { $res.Error = 'python.exe nicht gefunden (pip/Python noetig)'; return $res }
    # Bereits vorhanden?
    try {
        & $py -c "import curl_cffi" 2>$null
        if ($LASTEXITCODE -eq 0) { $res.Ok = $true; $res.Via = 'vorhanden'; return $res }
    } catch {}
    Write-Host "  Installiere curl_cffi via pip ..." -ForegroundColor Cyan
    try {
        & $py -m pip install --quiet --disable-pip-version-check curl_cffi 2>&1 | Out-Null
        & $py -c "import curl_cffi" 2>$null
        if ($LASTEXITCODE -eq 0) { $res.Ok = $true; $res.Via = 'pip' }
        else { $res.Error = 'pip-Install lief, aber Import-Test schlug fehl' }
    } catch { $res.Error = $_.Exception.Message }
    return $res
}

function Invoke-SysPilotCfDownload {
    <# Download ueber curl_cffi (Chrome-Impersion) - schlaegt Cloudflare-
       Challenges oft fehl, die aria2/segments nicht loesen koennen.
       Progress ueber Datei-Wachstum. Rueckgabe @{Ok;Path;Error}. #>
    param(
        [Parameter(Mandatory)][string]$Uri,
        [Parameter(Mandatory)][string]$OutFile,
        [string]$Label = 'Download',
        [int]$TimeoutSec = 900,
        [object]$ProgressQueue = $null
    )
    $res = @{ Ok=$false; Path=$null; Error='' }
    $py = $null
    try { if (Get-Command Get-SysPilotPythonExeForPip -ErrorAction SilentlyContinue) { $py = Get-SysPilotPythonExeForPip } } catch {}
    if (-not $py) { $py = (Get-Command python.exe -ErrorAction SilentlyContinue).Source }
    if (-not $py) { $res.Error = 'python.exe nicht gefunden'; return $res }
    try { & $py -c "import curl_cffi" 2>$null; if ($LASTEXITCODE -ne 0) { $res.Error = 'curl_cffi fehlt'; return $res } } catch {}

    $outDir = Split-Path $OutFile -Parent
    if (-not $outDir) { $outDir = '.' }
    if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Force -Path $outDir | Out-Null }
    if (Test-Path $OutFile) { Remove-Item $OutFile -Force -ErrorAction SilentlyContinue }

    $pyFile = Join-Path $env:TEMP ("syspilot-cf-dl-{0}.py" -f [Guid]::NewGuid().ToString('N'))
    $resFile = "$pyFile.json"
    $script = @'
import sys, json
url, out, resf = sys.argv[1], sys.argv[2], sys.argv[3]
def done(**kw):
    with open(resf, "w", encoding="utf-8") as f:
        json.dump(kw, f)
    sys.exit(kw.get("code", 0))
try:
    from curl_cffi import requests
except Exception as e:
    done(ok=False, err="curl_cffi import: %s" % e, code=2)
try:
    r = requests.get(url, impersonate="chrome", stream=True,
                     timeout=(20, 120), allow_redirects=True)
    code = r.status_code
    hdrs = {k.lower(): v for k, v in r.headers.items()}
    first = next(r.iter_content(65536), b"")
    head = first[:8192].lower()
    challenge = (hdrs.get("cf-mitigated", "") == "challenge") or \
        (b"challenge-platform" in head) or (b"cdn-cgi/challenge" in head) or \
        (b"just a moment" in head) or (b"cf-chl" in head) or (b"_cf_chl_opt" in head)
    ctype = hdrs.get("content-type", "")
    if challenge and (("html" in ctype) or code in (401, 403, 503)):
        done(ok=False, err="cf_challenge", status=code, code=3)
    if code >= 400:
        done(ok=False, err="http_%d" % code, status=code, code=4)
    n = 0
    with open(out, "wb") as f:
        if first:
            f.write(first); n += len(first)
        for chunk in r.iter_content(1 << 16):
            if chunk:
                f.write(chunk); n += len(chunk)
    done(ok=True, size=n, status=code, url=str(r.url), code=0)
except Exception as e:
    done(ok=False, err=str(e)[:300], code=5)
'@
    try { [IO.File]::WriteAllText($pyFile, $script, (New-Object Text.UTF8Encoding $false)) } catch { $res.Error = "Skript schreiben: $($_.Exception.Message)"; return $res }

    Write-Host "  curl_cffi: $Label (Chrome-Impersion) ..." -ForegroundColor Magenta
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $py
    $psi.Arguments = "`"$pyFile`" `"$Uri`" `"$OutFile`" `"$resFile`""
    $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
    $proc = New-Object Diagnostics.Process
    $proc.StartInfo = $psi
    try { [void]$proc.Start() } catch { $res.Error = "Start: $($_.Exception.Message)"; Remove-Item $pyFile,$resFile -Force -ErrorAction SilentlyContinue; return $res }

    $sw = [Diagnostics.Stopwatch]::StartNew(); $lastUi = [datetime]::MinValue; $lastGrow = Get-Date
    try {
        while (-not $proc.HasExited) {
            Start-Sleep -Milliseconds 500
            if ($sw.Elapsed.TotalSeconds -gt $TimeoutSec) { try { $proc.Kill() } catch {}; throw "curl_cffi-Timeout nach ${TimeoutSec}s" }
            $sz = 0L
            if (Test-Path $OutFile) { try { $sz = (Get-Item $OutFile).Length } catch {} }
            if ($sz -gt 0) { $lastGrow = Get-Date }
            if (((Get-Date) - $lastUi).TotalMilliseconds -gt 500) {
                $lastUi = Get-Date
                $mb = [math]::Round($sz/1MB,1)
                Write-Host ("`r  $Label : $mb MB (curl_cffi)   ") -NoNewline
                if ($ProgressQueue -and $mb -gt 0) {
                    $ProgressQueue.Enqueue(@{ Pct=-1; Recv=$sz; Total=0; MBR=$mb; MBT=0; MBS=0; Label=$Label; Note='curl_cffi Chrome-Impersion' })
                }
            }
        }
        $proc.WaitForExit(5000) | Out-Null
    } catch {
        $res.Error = $_.Exception.Message
        try { $proc.Kill() } catch {}
        Remove-Item $pyFile,$resFile -Force -ErrorAction SilentlyContinue
        return $res
    }
    Remove-Item $pyFile -Force -ErrorAction SilentlyContinue
    $out = ''
    if (Test-Path $resFile) { try { $out = (Get-Content $resFile -Raw -ErrorAction Stop) } catch {}; Remove-Item $resFile -Force -ErrorAction SilentlyContinue }
    try {
        $j = $out | ConvertFrom-Json
        if ($j.ok -and (Test-Path $OutFile) -and ((Get-Item $OutFile).Length -gt 0)) {
            $res.Ok = $true; $res.Path = $OutFile
            Write-Host "`r  $Label : OK ($([math]::Round((Get-Item $OutFile).Length/1MB,1)) MB)                    " -ForegroundColor Green
            if ($ProgressQueue) { $ProgressQueue.Enqueue(@{ Pct=100; Recv=(Get-Item $OutFile).Length; Total=(Get-Item $OutFile).Length; MBR=0; MBT=0; MBS=0; Label=$Label; Note='fertig' }) }
        } else {
            $res.Error = "curl_cffi: $($j.err)$(if($j.status){" (HTTP $($j.status))"})"
            if ($j.err -eq 'cf_challenge') { $res.Error = 'Cloudflare-Challenge auch per Impersion nicht geloest (evtl. interaktive Pruefung noetig)' }
            Write-Host "`r  [!] $($res.Error)" -ForegroundColor Red
        }
    } catch { $res.Error = "Kein Ergebnis: $out" }
    return $res
}

# =====================================================================
# B) Cloudflare WARP (1.1.1.1)
# =====================================================================

function Get-SysPilotWarpCli {
    <# warp-cli.exe finden. #>
    $c = (Get-Command warp-cli.exe -ErrorAction SilentlyContinue).Source
    if ($c -and (Test-Path $c)) { return $c }
    foreach ($p in "$env:ProgramFiles\Cloudflare\Cloudflare WARP\warp-cli.exe",
                    "${env:ProgramFiles(x86)}\Cloudflare\Cloudflare WARP\warp-cli.exe") {
        if (Test-Path $p) { return $p }
    }
    return $null
}

function Invoke-SysPilotWarpCli {
    param([Parameter(Mandatory)][string[]]$Args, [int]$TimeoutSec = 30)
    $cli = Get-SysPilotWarpCli
    if (-not $cli) { return @{ Ok=$false; Out=''; Error='warp-cli nicht gefunden' } }
    try {
        $out = & $cli @Args 2>&1 | Out-String
        return @{ Ok=($LASTEXITCODE -eq 0); Out=$out.Trim(); Error=$(if($LASTEXITCODE -ne 0){$out.Trim()}else{''}) }
    } catch { return @{ Ok=$false; Out=''; Error=$_.Exception.Message } }
}

function Get-SysPilotWarpStatus {
    <# Status-Objekt: Installed/Service/Registered/Connected/Mode. #>
    $cli = Get-SysPilotWarpCli
    $svc = Get-Service -Name 'CloudflareWARP' -ErrorAction SilentlyContinue
    $st = @{ Installed=[bool]$cli; Service=($svc.Status -eq 'Running'); Registered=$false; Connected=$false; Mode=''; Account=''; Error='' }
    if (-not $cli) { return $st }
    $reg = Invoke-SysPilotWarpCli -Args @('registration','show')
    if ($reg.Ok -and $reg.Out -notmatch 'Not Registered|No') { $st.Registered = $true; if ($reg.Out -match 'Account type:\s*(\S+)') { $st.Account = $Matches[1] } }
    $s = Invoke-SysPilotWarpCli -Args @('status')
    if ($s.Ok -and $s.Out -match 'Connected') { $st.Connected = $true }
    $m = Invoke-SysPilotWarpCli -Args @('settings')
    if ($m.Ok -and $m.Out -match '(?im)^\s*mode\s*[:=]\s*(\S+)') { $st.Mode = $Matches[1] }
    return $st
}

function Install-SysPilotWarp {
    <# Cloudflare WARP per winget installieren. #>
    $res = @{ Ok=$false; Via=''; Error='' }
    $w = $null
    try { $w = Get-SysPilotWingetExe } catch {}
    if (-not $w) { $w = (Get-Command winget.exe -ErrorAction SilentlyContinue).Source }
    if (-not $w) { $res.Error = 'winget nicht gefunden'; return $res }
    try {
        & $w install --id 'Cloudflare.Warp' --exact --accept-package-agreements --accept-source-agreements --disable-interactivity 2>&1 | Out-Null
        Start-Sleep -Seconds 3
        if (Get-SysPilotWarpCli) { $res.Ok = $true; $res.Via = 'winget' }
        else { $res.Error = 'winget-Install lief, aber warp-cli nicht gefunden' }
    } catch { $res.Error = $_.Exception.Message }
    return $res
}

function Show-SysPilotWarpMenu {
    <# WARP-Menue: Status, Install, Connect/Disconnect, Modi. #>
    while ($true) {
        $st = Get-SysPilotWarpStatus
        Write-Host ''
        Write-Host '  === CLOUDFLARE WARP (1.1.1.1) ===' -ForegroundColor Cyan
        if (-not $st.Installed) { Write-Host '  WARP ist nicht installiert.' -ForegroundColor Yellow }
        else {
            Write-Host ("  Installiert: ja | Service: {0} | Registriert: {1} | Verbunden: {2} | Modus: {3} {4}" -f `
                $(if($st.Service){'laeuft'}else{'gestoppt'}), $(if($st.Registered){'ja'}else{'nein'}), `
                $(if($st.Connected){'JA'}else{'nein'}), $(if($st.Mode){$st.Mode}else{'?'}) , $(if($st.Account){"($($st.Account))"}else{''})) -ForegroundColor Green
        }
        $items = @()
        if (-not $st.Installed) {
            $items += @{ Label='WARP installieren (winget Cloudflare.Warp)'; Color='Green'; Tag='install' }
        } else {
            if (-not $st.Registered) { $items += @{ Label='Registrieren (warp-cli registration new)'; Color='Green'; Tag='reg' } }
            $items += @{ Label=$(if($st.Connected){'Trennen (warp-cli disconnect)'}else{'Verbinden (warp-cli connect)'}); Color='Yellow'; Tag=$(if($st.Connected){'disc'}else{'conn'}) }
            $items += @{ Label='Modus: Warp+Doh (Empfehlung)'; Color='White'; Tag='m-warpdoh' }
            $items += @{ Label='Modus: Nur DNS (Dot)'; Color='White'; Tag='m-dot' }
            $items += @{ Label='Modus: Warp (nur VPN, kein DNS)'; Color='White'; Tag='m-warp' }
            $items += @{ Label='Modus: Aus (warp-cli mode dot + disconnect)'; Color='White'; Tag='m-off' }
            $items += @{ Label='Service neustarten'; Color='DarkGray'; Tag='svc' }
        }
        $items += @{ Label='Zurueck'; Color='DarkGray'; Tag='back' }
        $sel = Show-SysPilotArrowMenu -Items $items -Title 'WARP-Menue' -Footer 'Pfeile + Enter, Esc = zurueck'
        if ($null -eq $sel -or $sel -eq 'back') { return }
        switch ($sel) {
            'install' {
                $r = Install-SysPilotWarp
                if ($r.Ok) { Write-Host "  [OK] WARP installiert." -ForegroundColor Green } else { Write-Host "  [FAIL] $($r.Error)" -ForegroundColor Red }
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            'reg' {
                $r = Invoke-SysPilotWarpCli -Args @('registration','new')
                if ($r.Ok) { Write-Host "  [OK] Registriert." -ForegroundColor Green } else { Write-Host "  [FAIL] $($r.Error)" -ForegroundColor Red }
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            'conn' {
                $r = Invoke-SysPilotWarpCli -Args @('connect') -TimeoutSec 60
                if ($r.Ok -or $r.Out -match 'Connecting|Success') { Write-Host "  [OK] Verbinde ..." -ForegroundColor Green; Start-Sleep 3; $s2=Invoke-SysPilotWarpCli -Args @('status'); Write-Host "  Status: $($s2.Out)" -ForegroundColor DarkGray }
                else { Write-Host "  [FAIL] $($r.Error)" -ForegroundColor Red }
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            'disc' {
                $r = Invoke-SysPilotWarpCli -Args @('disconnect')
                Write-Host "  $($r.Out)" -ForegroundColor DarkGray
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            { $_ -like 'm-*' } {
                $modeMap = @{ 'm-warpdoh'='warp+doh'; 'm-dot'='dot'; 'm-warp'='warp'; 'm-off'='dot' }
                $mode = $modeMap[$sel]
                if ($sel -eq 'm-off') { [void](Invoke-SysPilotWarpCli -Args @('disconnect')); $mode='dot' }
                $r = Invoke-SysPilotWarpCli -Args @('mode', $mode)
                if ($r.Ok) { Write-Host "  [OK] Modus = $mode" -ForegroundColor Green; if ($sel -ne 'm-off') { [void](Invoke-SysPilotWarpCli -Args @('connect')) } }
                else { Write-Host "  [FAIL] $($r.Error)" -ForegroundColor Red }
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            'svc' {
                if (Test-SysPilotAdmin) { try { Restart-Service CloudflareWARP -Force -ErrorAction Stop; Write-Host '  [OK] Service neu gestartet.' -ForegroundColor Green } catch { Write-Host "  [FAIL] $($_.Exception.Message)" -ForegroundColor Red } }
                else { Write-Host '  Admin noetig fuer Service-Steuerung.' -ForegroundColor Yellow }
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
        }
    }
}

# =====================================================================
# C2) VPN-Provider: oeffentliche IP, Windscribe Free (UK/US-Wahl),
#     guenstige Alternativen
# =====================================================================

function Get-SysPilotPublicIpInfo {
    <# Oeffentliche IP + Geo/ISP via ip-api.com (kostenlos, kein Key). #>
    try {
        return Invoke-RestMethod 'http://ip-api.com/json/?fields=status,country,countryCode,regionName,city,query,isp,org,proxy,hosting' -TimeoutSec 10
    } catch { return $null }
}

function Get-SysPilotWindscribeStatus {
    <# Windscribe-Status: installiert (Program Files), Prozess,
       Netzwerk-Adapter. CLI gibt es unter Windows nicht offiziell -
       Login + Laenderwahl laufen in der App. #>
    $dir = "$env:ProgramFiles\Windscribe"
    $exes = @("$dir\Windscribe2.exe", "$dir\Windscribe.exe") | Where-Object { Test-Path $_ }
    $installed = [bool]$exes
    $running = [bool](Get-Process -Name 'Windscribe2','Windscribe' -ErrorAction SilentlyContinue)
    $adapter = Get-NetAdapter -ErrorAction SilentlyContinue |
        Where-Object { $_.InterfaceDescription -match '(?i)windscribe|wireguard' -or $_.Name -match '(?i)windscribe' } |
        Select-Object -First 1
    return @{ Installed=$installed; Exe=($exes | Select-Object -First 1); Running=$running
              Adapter=($adapter.Name); AdapterUp=($adapter.Status -eq 'Up') }
}

function Install-SysPilotWindscribe {
    <# Windscribe Free per winget installieren. #>
    $res = @{ Ok=$false; Via=''; Error='' }
    $w = $null
    try { $w = Get-SysPilotWingetExe } catch {}
    if (-not $w) { $w = (Get-Command winget.exe -ErrorAction SilentlyContinue).Source }
    if (-not $w) { $res.Error = 'winget nicht gefunden'; return $res }
    try {
        & $w install --id 'Windscribe.Windscribe' --exact --accept-package-agreements --accept-source-agreements --disable-interactivity 2>&1 | Out-Null
        Start-Sleep -Seconds 3
        if ((Get-SysPilotWindscribeStatus).Installed) { $res.Ok = $true; $res.Via = 'winget' }
        else { $res.Error = 'winget-Install lief, aber Windscribe nicht gefunden' }
    } catch { $res.Error = $_.Exception.Message }
    return $res
}

function Show-SysPilotCheapVpnInfo {
    <# Uebersicht guenstiger VPN-Alternativen (Stand: Recherche
       11/2026 - Preise ca.-Angaben, ggf. Aktionen). #>
    Write-Host ''
    Write-Host '  === GUENSTIGE VPN-ALTERNATIVEN (bezahlte Plaene) ===' -ForegroundColor Cyan
    $rows = @(
        @{ Name='Mullvad';        Price='5 EUR/Monat (flach, kein Abo-Staffel)'; Note='Top-Privacy: nur Nummer, kein Account, 40+ Laender, WireGuard. Echte 30-Tage-Geld-zurueck.' },
        @{ Name='Proton VPN Plus'; Price='ab ~3-4 EUR/Monat (Jahresabo)';        Note='Unbegrenzt, Serverwahl inkl. Streaming/P2P, Strong Security (Secure Core). Free-Plan existiert, aber Land ist random.' },
        @{ Name='Windscribe Pro / Build-a-Plan'; Price='ab ~3 EUR/Monat (Build-a-Plan)'; Note='Mehr Laender + mehr Daten; Free-Plan: 10 GB/Monat, 10 Laender (UK+US dabei).' },
        @{ Name='PrivadoVPN';     Price='ab ~2 EUR/Monat (Promo)';               Note='Free-Plan 10 GB/Monat; viele Server, Guenstig bei langen Abos.' },
        @{ Name='Surfshark';      Price='ab ~2-3 EUR/Monat (Promo)';             Note='Unbegrenzte Geraete, guenstige Langzeit-Promos; Free-Plan existiert nicht.' }
    )
    foreach ($r in $rows) {
        Write-Host "  $($r.Name)" -ForegroundColor Green
        Write-Host "    $($r.Price)" -ForegroundColor White
        Write-Host "    $($r.Note)" -ForegroundColor DarkGray
    }
    Write-Host ''
    Write-Host '  Tipp: Fuer reinen Datenschutz reicht WARP (oben) komplett kostenlos + unbegrenzt.' -ForegroundColor DarkGray
    Write-Host '  Fuer UK/US-Laenderwahl: Windscribe Free (10 GB/Monat) oder Mullvad (5 EUR, anonym).' -ForegroundColor DarkGray
    Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
}

function Show-SysPilotVpnMenu {
    <# VPN-Provider-Menue: oeffentliche IP, WARP-Shortcut,
       Windscribe Free (UK/US), guenstige Alternativen. #>
    while ($true) {
        $ip = Get-SysPilotPublicIpInfo
        $ws = Get-SysPilotWindscribeStatus
        Write-Host ''
        Write-Host '  === VPN-PROVIDER ===' -ForegroundColor Cyan
        if ($ip -and $ip.status -eq 'success') {
            $loc = "$($ip.city), $($ip.country) ($($ip.countryCode))"
            Write-Host "  Aktuelle IP: $($ip.query) - $loc" -ForegroundColor $(if($ip.proxy -or $ip.hosting){'Yellow'}else{'Green'})
            Write-Host "  ISP: $($ip.isp)" -ForegroundColor DarkGray
        } else { Write-Host '  IP-Info nicht abrufbar.' -ForegroundColor DarkYellow }
        Write-Host ("  Windscribe: {0}" -f $(if($ws.Installed){"installiert, App $(if($ws.Running){'laeuft'}else{'aus'}), Adapter $(if($ws.AdapterUp){'UP'}else{'--'})"}else{'nicht installiert'})) -ForegroundColor DarkGray
        $items = @(
            @{ Label='Meine oeffentliche IP pruefen (Land/ISP)' ; Color='Green'; Tag='ip' }
            @{ Label='WARP-Menue (1.1.1.1: kostenlos, unbegrenzt, Sicherheit)' ; Color='Green'; Tag='warp' }
            @{ Label=$(if($ws.Installed){'Windscribe-App oeffnen (Free: UK/US/10 Laender wahlbar)'}else{'Windscribe Free installieren (UK/US-IP, 10 GB/Monat)'}); Color='Cyan'; Tag='ws' }
            @{ Label='Opal-Manager (Router: Tunnel, WLAN, Status)'   ; Color='Cyan';  Tag='opal' }
            @{ Label='OpenVPN-Tunnel (.ovpn-Profile: FastestVPN, NordVPN, Surfshark, ...)'; Color='Green'; Tag='ovpn' }
            @{ Label='Notfall-Fleet (oeffentliche TCP-VPNs: Opal + Laptop + TV)'; Color='Yellow'; Tag='fleet' }
            @{ Label='Speedtest durch Opal-Tunnel (Ookla, Interface-Metrik-Trick)'; Color='Cyan'; Tag='speedtest' }
            @{ Label='VPN-Deals (StackSocial: Lifetime-Guenstig)'; Color='Yellow'; Tag='deals' }
            @{ Label='Guenstige VPN-Alternativen (Mullvad, Proton, ...)' ; Color='Yellow'; Tag='cheap' }
            @{ Label='Zurueck'; Color='DarkGray'; Tag='back' }
        )
        $sel = Show-SysPilotArrowMenu -Items $items -Title 'VPN-Provider' -Footer 'Pfeile + Enter, Esc = zurueck'
        if ($null -eq $sel -or $sel -eq 'back') { return }
        switch ($sel) {
            'ip' {
                $ip2 = Get-SysPilotPublicIpInfo
                if ($ip2 -and $ip2.status -eq 'success') {
                    Write-Host "`n  IP: $($ip2.query)" -ForegroundColor Cyan
                    Write-Host "  Ort: $($ip2.city), $($ip2.regionName), $($ip2.country) ($($ip2.countryCode))" -ForegroundColor White
                    Write-Host "  ISP: $($ip2.isp) | Org: $($ip2.org)" -ForegroundColor DarkGray
                    if ($ip2.proxy -or $ip2.hosting) { Write-Host '  Hinweis: IP wirkt wie Proxy/Rechenzentrum (VPN?)' -ForegroundColor Yellow }
                } else { Write-Host '  Abfrage fehlgeschlagen.' -ForegroundColor Red }
                Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
            }
            'warp' { Show-SysPilotWarpMenu }
            'ws' {
                if (-not $ws.Installed) {
                    $r = Install-SysPilotWindscribe
                    if ($r.Ok) { Write-Host '  [OK] Windscribe installiert.' -ForegroundColor Green }
                    else { Write-Host "  [FAIL] $($r.Error)" -ForegroundColor Red }
                    Write-Host ''
                    Write-Host '  Naechste Schritte (in der App):' -ForegroundColor Cyan
                    Write-Host '   1) Kostenloses Windscribe-Konto erstellen (E-Mail -> 10 GB/Monat)' -ForegroundColor White
                    Write-Host '   2) Einloggen > Standort waehlen: UK, US, DE, CH, FR, NL, NO, RO, CA, HK' -ForegroundColor White
                    Write-Host '   3) Verbinden - SysPilot zeigt hier Adapter-Status + IP-Land' -ForegroundColor White
                    Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
                } else {
                    if ($ws.Exe) { Open-SysPilotTarget $ws.Exe}
                    Write-Host '  Windscribe-App geoeffnet - Login + Standort (UK/US/...) in der App.' -ForegroundColor DarkGray
                    Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
                }
            }
            'cheap' { Show-SysPilotCheapVpnInfo }
            'opal' { Show-SysPilotOpalMenu }
            'ovpn'  { Show-SysPilotOpenVpnMenu }
            'fleet' { Show-SysPilotPublicVpnFleetMenu }
            'speedtest' {
                Write-Host '  Speedtest laeuft - Interface-Metrik wird kurz umgeleitet ...' -ForegroundColor DarkCyan
                $st = Invoke-SysPilotOpalSpeedtest
                Write-Host ''
                if ($st.Ok) {
                    Write-Host '  === SPEEDTEST DURCH OPAL-TUNNEL ===' -ForegroundColor Cyan
                    if ($st.Server) { Write-Host "  Server: $($st.Server)" -ForegroundColor White }
                    Write-Host ("  Ping: {0} ms | Down: {1} Mbps | Up: {2} Mbps | Loss: {3}%" -f $st.PingMs,$st.DownMbps,$st.UpMbps,$st.Loss) -ForegroundColor Green
                    if ($st.Detail) { Write-Host "  ($($st.Detail))" -ForegroundColor DarkGray }
                } else {
                    Write-Host "  Speedtest fehlgeschlagen: $($st.Detail)" -ForegroundColor Red
                }
                Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
            }
            'deals' { Show-SysPilotVpnDealsInfo }
        }
    }
}

# =====================================================================
# C3) OpenVPN-Client (Community) + VPN-Deals (StackSocial)
# =====================================================================

function Get-SysPilotOpenVpnExe {
    <# openvpn.exe (Community-Client) finden. #>
    $c = Get-Command openvpn.exe -ErrorAction SilentlyContinue
    if ($c -and $c.Source -match 'openvpn') { return $c.Source }
    foreach ($p in "$env:ProgramFiles\OpenVPN\bin\openvpn.exe",
                    "${env:ProgramFiles(x86)}\OpenVPN\bin\openvpn.exe",
                    "$env:LOCALAPPDATA\Programs\OpenVPN\bin\openvpn.exe") {
        if (Test-Path $p) { return $p }
    }
    return $null
}

function Get-SysPilotOpenVpnProfileDir {
    $d = Join-Path $env:LOCALAPPDATA 'SysPilot\openvpn-profiles'
    if (-not (Test-Path $d)) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
    return $d
}

function Get-SysPilotOpenVpnProfiles {
    <# .ovpn-Profile: SysPilot-Ordner + OpenVPN-Standardordner. #>
    $dirs = @($(Get-SysPilotOpenVpnProfileDir),
              "$env:USERPROFILE\OpenVPN\config",
              "$([Environment]::GetFolderPath('MyDocuments'))\OpenVPN\config")
    $out = @()
    foreach ($d in $dirs) {
        if (Test-Path $d) {
            $out += Get-ChildItem $d -Filter '*.ovpn' -ErrorAction SilentlyContinue |
                ForEach-Object { [pscustomobject]@{ Name=$_.BaseName; Path=$_.FullName; Source=$d } }
        }
    }
    return @($out | Sort-Object Name -Unique)
}

function Install-SysPilotOpenVpn {
    <# OpenVPN Community-Client per winget installieren. #>
    $res = @{ Ok=$false; Via=''; Error='' }
    $w = $null
    try { $w = Get-SysPilotWingetExe } catch {}
    if (-not $w) { $w = (Get-Command winget.exe -ErrorAction SilentlyContinue).Source }
    if (-not $w) { $res.Error = 'winget nicht gefunden'; return $res }
    try {
        & $w install --id 'OpenVPNTechnologies.OpenVPN' --exact --accept-package-agreements --accept-source-agreements --disable-interactivity 2>&1 | Out-Null
        Start-Sleep -Seconds 3
        if (Get-SysPilotOpenVpnExe) { $res.Ok = $true; $res.Via = 'winget' }
        else { $res.Error = 'winget-Install lief, aber openvpn.exe nicht gefunden' }
    } catch { $res.Error = $_.Exception.Message }
    return $res
}

function Get-SysPilotOpenVpnTunnelState {
    <# Laufender Tunnel aus State-File (%LOCALAPPDATA%\SysPilot\openvpn-active.json). #>
    $f = Join-Path $env:LOCALAPPDATA 'SysPilot\openvpn-active.json'
    if (-not (Test-Path $f)) { return $null }
    try { return (Get-Content $f -Raw | ConvertFrom-Json) } catch { return $null }
}

function Get-SysPilotOpenVpnExpectedCountry {
    <# Leitet aus dem Profilnamen (z.B. 'Grossbritannien-10', 'USA-8',
       'Schweiz-2') den erwarteten ISO-Laendercode ab. Gibt $null
       zurueck wenn kein Land erkannt wird. #>
    param([string]$ProfileName)
    if (-not $ProfileName) { return $null }
    $n = $ProfileName.ToLower()
    # Laendername -> ISO-Code (laengere Namen zuerst fuer korrekte Treffer)
    $map = [ordered]@{
        'grossbritannien'='GB'; 'vereinigte staaten'='US'; 'vereinigte-staaten'='US'
        'suedafrika'='ZA'; 'neuseeland'='NZ'; 'saudi-arabien'='SA'; 'vereinigte arabische emirate'='AE'
        'niederlande'='NL'; 'oesterreich'='AT'; 'schweiz'='CH'; 'schweden'='SE'
        'norwegen'='NO'; 'daenemark'='DK'; 'finnland'='FI'; 'irland'='IE'
        'portugal'='PT'; 'ungarn'='HU'; 'rumaenien'='RO'; 'bulgarien'='BG'
        'serbien'='RS'; 'ukraine'='UA'; 'russland'='RU'; 'tuerkei'='TR'
        'israel'='IL'; 'aegypten'='EG'; 'nigeria'='NG'; 'kenia'='KE'
        'marokko'='MA'; 'albanien'='AL'; 'moldau'='MD'; 'letland'='LV'
        'litauen'='LT'; 'estland'='EE'; 'georgien'='GE'; 'armenien'='AM'
        'aserbaidschan'='AZ'; 'kasachstan'='KZ'; 'usbekistan'='UZ'
        'suedkorea'='KR'; 'hongkong'='HK'; 'singapur'='SG'; 'malaysien'='MY'
        'philippinen'='PH'; 'indonesien'='ID'; 'thailand'='TH'; 'vietnames'='VN'
        'sri lanka'='LK'; 'pakistan'='PK'; 'bangladesch'='BD'
        'argentinien'='AR'; 'kolumbien'='CO'; 'venezuelanisch'='VE'; 'venezuala'='VE'
        'griechenland'='GR'; 'italien'='IT'; 'spanien'='ES'
        'polen'='PL'; 'tschechien'='CZ'; 'slowakei'='SK'; 'kroatien'='HR'
        'slowenien'='SI'; 'bosnien'='BA'; 'mazedonien'='MK'; 'weissrussland'='BY'
        'brasilien'='BR'; 'chile'='CL'; 'mexiko'='MX'; 'kanada'='CA'
        'australien'='AU'; 'japan'='JP'; 'china'='CN'; 'indien'='IN'; 'laos'='LA'
        'belgien'='BE'; 'frankreich'='FR'; 'deutschland'='DE'; 'uk'='GB'; 'usa'='US'
    }
    # VPNBook-Namensschema: vpnbook-<cc><nr>-tcp443 (cc = ISO-Kuerzel)
    if ($n -match 'vpnbook-([a-z]{2})\d') {
        $cc = @{ de='DE'; uk='GB'; us='US'; fr='FR'; ca='CA'; nl='NL'; es='ES'
                 it='IT'; pl='PL'; ch='CH'; at='AT'; se='SE'; no='NO' }
        if ($cc.ContainsKey($Matches[1])) { return $cc[$Matches[1]] }
    }
    # VPNJantit-Namensschema: <server>.vpnjantit-<proto>-<port> (gr*=Deutschland)
    if ($n -match '^(gr|de)\d.*vpnjantit') { return 'DE' }
    foreach ($k in $map.Keys) {
        if ($n -match [regex]::Escape($k)) { return $map[$k] }
    }
    return $null
}

# --- OpenVPN-Zugangsdaten (DPAPI, nur dieses Benutzerkonto) ---
function Get-SysPilotOpenVpnCredsFile {
    return (Join-Path $env:LOCALAPPDATA 'SysPilot\openvpn-creds.json')
}

function _Protect-SysPilotLocalSecret {
    param([Parameter(Mandatory)][string]$Plain)
    try {
        Add-Type -AssemblyName System.Security -ErrorAction Stop
        $bytes = [Text.Encoding]::UTF8.GetBytes($Plain)
        $enc = [Security.Cryptography.ProtectedData]::Protect($bytes, $null, [Security.Cryptography.DataProtectionScope]::CurrentUser)
        return ('D1:' + [Convert]::ToBase64String($enc))
    } catch { return $Plain }
}

function _Unprotect-SysPilotLocalSecret {
    param([string]$Cipher)
    if ([string]::IsNullOrEmpty($Cipher)) { return '' }
    if ($Cipher.StartsWith('D1:')) {
        try {
            Add-Type -AssemblyName System.Security -ErrorAction Stop
            $enc = [Convert]::FromBase64String($Cipher.Substring(3))
            $bytes = [Security.Cryptography.ProtectedData]::Unprotect($enc, $null, [Security.Cryptography.DataProtectionScope]::CurrentUser)
            return [Text.Encoding]::UTF8.GetString($bytes)
        } catch { return '' }
    }
    return $Cipher
}

function Save-SysPilotOpenVpnCreds {
    <# Speichert OpenVPN-Login DPAPI-verschluesselt (CurrentUser).
       Enthaelt User/Pass + zuletzt genutztes Profil. #>
    param([Parameter(Mandatory)][string]$User,
          [Parameter(Mandatory)][string]$Pass,
          [string]$Profile = '', [string]$ProfileName = '')
    $obj = [ordered]@{
        User       = _Protect-SysPilotLocalSecret $User
        Pass       = _Protect-SysPilotLocalSecret $Pass
        UserName   = $User
        Profile    = $Profile
        ProfileName= $ProfileName
        Saved      = (Get-Date).ToString('s')
    }
    $obj | ConvertTo-Json | Set-Content (Get-SysPilotOpenVpnCredsFile) -Encoding UTF8
    return @{ Ok=$true }
}

function Get-SysPilotOpenVpnCreds {
    <# Liest gespeicherte Zugangsdaten (entschluesselt). $null wenn keine. #>
    $f = Get-SysPilotOpenVpnCredsFile
    if (-not (Test-Path $f)) { return $null }
    try {
        $j = Get-Content $f -Raw | ConvertFrom-Json
        return @{ User=(_Unprotect-SysPilotLocalSecret $j.User)
                  Pass=(_Unprotect-SysPilotLocalSecret $j.Pass)
                  UserName=[string]$j.UserName
                  Profile=[string]$j.Profile
                  ProfileName=[string]$j.ProfileName }
    } catch { return $null }
}

function Remove-SysPilotOpenVpnCreds {
    $f = Get-SysPilotOpenVpnCredsFile
    if (Test-Path $f) { Remove-Item $f -Force }
    return @{ Ok=$true }
}

function New-SysPilotOpenVpnStableProfile {
    <# Erstellt eine stabilisierte Variante eines .ovpn-Profils:
       - stripped: alte tun-mtu/mssfix/fragment/DNS/pull-filter-Zeilen
       - neu:     persist-key/-tun, tun-mtu, mssfix, fragment (UDP),
                  DNS 1.1.1.1/1.0.0.1 erzwungen (pull-filter ignore DNS)
       - optional -Tcp: proto udp -> tcp-client (nur wenn der Provider
         einen TCP-Listener hat - sonst Verbindung unmöglich!)
       Schreibt <name>-stable[.ovpn] in den SysPilot-Profilordner. #>
    param([Parameter(Mandatory)][string]$ProfilePath,
          [int]$Mtu = 1400,
          [switch]$Tcp)
    if (-not (Test-Path $ProfilePath)) { return @{ Ok=$false; Error='Profil nicht gefunden' } }
    $lines = Get-Content $ProfilePath
    $stripRe = '^(\s*(tun-mtu|mssfix|fragment|sndbuf|rcvbuf|explicit-exit-notify|dhcp-option\s+DNS|pull-filter)\b|\s*proto\s+udp\b|\s*proto\s+tcp)'
    $kept = @($lines | Where-Object { $_ -notmatch $stripRe })
    if ($Tcp) {
        # TCP-Variante: proto tcp-client ergaenzen (Server muss TCP haben!)
        $kept += 'proto tcp-client'
    } else {
        $kept += 'proto udp'
    }
    $kept += @(
        'persist-key',
        'persist-tun',
        "tun-mtu $Mtu",
        "mssfix $($Mtu - 40)",
        'auth-nocache'
    )
    if (-not $Tcp) { $kept += 'fragment 1300' }
    $kept += @(
        'pull-filter ignore "dhcp-option DNS"',
        'dhcp-option DNS 1.1.1.1',
        'dhcp-option DNS 1.0.0.1'
    )
    $base = [IO.Path]::GetFileNameWithoutExtension($ProfilePath)
    $suffix = if ($Tcp) { '-stable-tcp' } else { '-stable' }
    $out = Join-Path (Get-SysPilotOpenVpnProfileDir) ($base + $suffix + '.ovpn')
    Set-Content -Path $out -Value ($kept -join "`r`n") -Encoding ASCII
    return @{ Ok=$true; Path=$out; Tcp=[bool]$Tcp }
}

function New-SysPilotWireGuardStableConfig {
    <# Stabilisiert eine WireGuard-.conf: MTU im [Interface] senken
       (Default 1280 - WG fragmentiert nicht, MTU ist DER Fix),
       PersistentKeepalive=25 in jedem [Peer] (haelt NAT/Stateful-
       Firewalls offen -> weniger stille Abbrueche). #>
    param([Parameter(Mandatory)][string]$ConfigPath, [int]$Mtu = 1280)
    if (-not (Test-Path $ConfigPath)) { return @{ Ok=$false; Error='Config nicht gefunden' } }
    $lines = Get-Content $ConfigPath
    if (-not ($lines -match '^\s*\[Interface\]' -and ($lines -match 'PrivateKey'))) {
        return @{ Ok=$false; Error='Keine WireGuard-Config ([Interface]+PrivateKey fehlt)' }
    }
    $out = New-Object System.Collections.Generic.List[string]
    $section = ''
    $ifaceDone = $false; $peerDone = @{}
    foreach ($ln in $lines) {
        $t = $ln.Trim()
        if ($t -match '^\[(.+)\]') {
            $section = $Matches[1].ToLower()
            $out.Add($ln)
            if ($section -eq 'interface' -and -not $ifaceDone) { $out.Add("MTU = $Mtu"); $ifaceDone = $true }
            if ($section -eq 'peer') {
                $idx = $out.Count - 1
                if (-not $peerDone.ContainsKey($idx)) { $out.Add('PersistentKeepalive = 25'); $peerDone[$idx] = $true }
            }
            continue
        }
        # vorhandene MTU/PersistentKeepalive-Zeilen ueberspringen
        if ($section -eq 'interface' -and $t -match '^MTU\s*=') { continue }
        if ($t -match '^PersistentKeepalive\s*=') { continue }
        $out.Add($ln)
    }
    $base = [IO.Path]::GetFileNameWithoutExtension($ConfigPath)
    $dest = Join-Path (Split-Path $ConfigPath -Parent) ($base + '-stable.conf')
    Set-Content -Path $dest -Value ($out -join "`r`n") -Encoding ASCII
    return @{ Ok=$true; Path=$dest }
}

function Convert-SysPilotVpnProfilesStable {
    <# Batch-Tuning fuer einen Ordner: alle *.ovpn und WireGuard-*.conf
       bekommen stabile Varianten. Default: <Ordner>\stable\ (Originale
       bleiben). -InPlace: Originaldateien werden direkt ueberschrieben
       (einmalig .orig-Backup daneben). Rekursiv, stable-Ordner wird
       uebersprungen. #>
    param([Parameter(Mandatory)][string]$Folder,
          [int]$Mtu = 1400, [int]$WgMtu = 1280,
          [switch]$InPlace)
    if (-not (Test-Path $Folder)) { return @{ Ok=$false; Error='Ordner nicht gefunden'; Ovpn=0; Wg=0; Errors=@() } }
    $destDir = Join-Path $Folder 'stable'
    if (-not (Test-Path $destDir)) { New-Item -ItemType Directory -Force -Path $destDir | Out-Null }
    $res = @{ Ok=$true; Ovpn=0; Wg=0; Errors=@() }
    # rekursiv, aber den stable-Ausgabeordner selbst auslassen
    $all = @(Get-ChildItem $Folder -Recurse -File -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -notlike "$destDir*" })
    $used = @{}
    $uniqName = {
        param([string]$fn)
        if (-not $used.ContainsKey($fn)) { $used[$fn] = 1; return $fn }
        $used[$fn]++
        $n = $used[$fn] - 1
        return ([IO.Path]::GetFileNameWithoutExtension($fn) + '-' + $n + [IO.Path]::GetExtension($fn))
    }
    foreach ($f in @($all | Where-Object Extension -eq '.ovpn')) {
        try {
            $r = New-SysPilotOpenVpnStableProfile -ProfilePath $f.FullName -Mtu $Mtu
            if ($r.Ok) {
                if ($InPlace) {
                    $bak = "$($f.FullName).orig"
                    if (-not (Test-Path $bak)) { Copy-Item $f.FullName $bak }
                    Copy-Item $r.Path $f.FullName -Force
                    Remove-Item $r.Path -Force -ErrorAction SilentlyContinue
                } else {
                    Copy-Item $r.Path (Join-Path $destDir (& $uniqName ([IO.Path]::GetFileName($r.Path)))) -Force
                }
                $res.Ovpn++
            } else { $res.Errors += "$($f.Name): $($r.Error)" }
        } catch { $res.Errors += "$($f.Name): $($_.Exception.Message)" }
    }
    foreach ($f in @($all | Where-Object Extension -eq '.conf')) {
        try {
            $head = Get-Content $f.FullName -TotalCount 15 -ErrorAction SilentlyContinue
            if (-not (($head -match '^\s*\[Interface\]') -and ($head -match 'PrivateKey'))) { continue }
            $r = New-SysPilotWireGuardStableConfig -ConfigPath $f.FullName -Mtu $WgMtu
            if ($r.Ok) {
                if ($InPlace) {
                    $bak = "$($f.FullName).orig"
                    if (-not (Test-Path $bak)) { Copy-Item $f.FullName $bak }
                    Copy-Item $r.Path $f.FullName -Force
                    Remove-Item $r.Path -Force -ErrorAction SilentlyContinue
                } else {
                    Copy-Item $r.Path (Join-Path $destDir (& $uniqName ([IO.Path]::GetFileName($r.Path)))) -Force
                }
                $res.Wg++
            } else { $res.Errors += "$($f.Name): $($r.Error)" }
        } catch { $res.Errors += "$($f.Name): $($_.Exception.Message)" }
    }
    return $res
}

# =====================================================================
# C3) GL.iNet Opal (Router-VPN) - RPC, Status, Failover-Watchdog
# =====================================================================

function Get-SysPilotOpalAuthFile {
    return (Join-Path $env:LOCALAPPDATA 'SysPilot\opal-auth.json')
}

function Save-SysPilotOpalAuth {
    <# Speichert Opal-Login DPAPI-verschluesselt (CurrentUser). #>
    param([string]$Host = '192.168.8.1', [string]$User = 'root',
          [Parameter(Mandatory)][string]$Pass)
    @{ Host=$Host; User=$User; Pass=(_Protect-SysPilotLocalSecret $Pass)
       Saved=(Get-Date).ToString('s') } |
        ConvertTo-Json | Set-Content (Get-SysPilotOpalAuthFile) -Encoding UTF8
    return @{ Ok=$true }
}

function Get-SysPilotOpalAuth {
    $f = Get-SysPilotOpalAuthFile
    if (-not (Test-Path $f)) { return $null }
    try {
        $j = Get-Content $f -Raw | ConvertFrom-Json
        return @{ Host=[string]$j.Host; User=[string]$j.User
                  Pass=(_Unprotect-SysPilotLocalSecret ([string]$j.Pass)) }
    } catch { return $null }
}

function _Get-SysPilotOpalSid {
    <# Login-Handshake: challenge -> openssl-crypt -> sha256 -> sid. #>
    param([Parameter(Mandatory)][string]$Router,
          [string]$User = 'root', [Parameter(Mandatory)][string]$Pass)
    $uri = "http://$Router/rpc"
    $chBody = (@{ jsonrpc='2.0'; id=1; method='challenge'
                 params=@{ username=$User } } | ConvertTo-Json -Compress)
    $ch = Invoke-RestMethod -Uri $uri -Method Post -Body $chBody -ContentType 'application/json' -TimeoutSec 10
    $res = $ch.result
    if (-not $res -or -not $res.nonce) { throw 'Opal: challenge fehlgeschlagen' }
    $alg = [int]$res.alg
    $flag = switch ($alg) { 1 {'-1'} 5 {'-5'} 6 {'-6'} default { throw "Opal: unbekannter alg $alg" } }
    $crypted = ($Pass | openssl passwd $flag -salt $res.salt -stdin 2>$null | Out-String).Trim()
    if (-not $crypted) { throw 'Opal: openssl passwd fehlgeschlagen' }
    $sha = [Security.Cryptography.SHA256]::Create()
    $str = "$User`:$crypted`:$($res.nonce)"
    $hash = ([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($str))) -replace '-','').ToLower()
    $lgBody = (@{ jsonrpc='2.0'; id=2; method='login'
                  params=@{ username=$User; hash=$hash } } | ConvertTo-Json -Compress)
    $lr = Invoke-RestMethod -Uri $uri -Method Post -Body $lgBody -ContentType 'application/json' -TimeoutSec 10
    if (-not $lr.result.sid) { throw 'Opal: Login fehlgeschlagen (Passwort?)' }
    return $lr.result.sid
}

function Invoke-SysPilotOpalRpc {
    <# JSON-RPC-Call an den Opal. params = [sid, namespace, func, args]. #>
    param([Parameter(Mandatory)][string]$Namespace,
          [Parameter(Mandatory)][string]$Func,
          [hashtable]$Args = @{},
          [string]$Router = '', [string]$Method = 'call')
    $auth = Get-SysPilotOpalAuth
    if (-not $auth) { throw 'Opal-Zugang nicht konfiguriert (erst im VPN-Menue einrichten)' }
    if (-not $Router) { $Router = $auth.Host }
    if (-not $script:_opalSid) {
        $script:_opalSid = _Get-SysPilotOpalSid -Router $Router -User $auth.User -Pass $auth.Pass
    }
    $p = @($script:_opalSid)
    if ($Method -eq 'call') { $p += $Namespace; $p += $Func; $p += $Args }
    $body = (@{ jsonrpc='2.0'; id=3; method=$Method; params=$p } | ConvertTo-Json -Compress -Depth 10)
    $r = Invoke-RestMethod -Uri "http://$Router/rpc" -Method Post -Body $body -ContentType 'application/json' -TimeoutSec 30
    if ($r.error) { throw "Opal-RPC $Namespace.$Func : $($r.error.message)" }
    return $r.result
}

function Get-SysPilotOpalVpnStatus {
    <# Tunnel-Status des Opal (vpn-client.get_status). #>
    try {
        $st = Invoke-SysPilotOpalRpc -Namespace 'vpn-client' -Func 'get_status' -Args @{}
        return $st.status_list
    } catch { return @() }
}

function Get-SysPilotOpalOvpnGroups {
    <# Alle OpenVPN-Gruppen auf dem Opal (ovpn-client.get_group_list). #>
    try {
        $l = Invoke-SysPilotOpalRpc -Namespace 'ovpn-client' -Func 'get_group_list' -Args @{}
        return @($l.groups)
    } catch { return @() }
}

function Get-SysPilotOpalWifiConfig {
    <# WLAN-Konfiguration beider Baender (wifi.get_config). #>
    try { return Invoke-SysPilotOpalRpc -Namespace 'wifi' -Func 'get_config' -Args @{} }
    catch { return $null }
}

function Set-SysPilotOpalWifi {
    <# Setzt SSID+Passwort des Haupt-WLANs eines Bands.
       Schema verifiziert gegen GL.iNet-Firmware (terraform-provider-
       glinet / glinet-client-go): wifi.set_config nimmt
       iface_name='default_radio0' (2G) bzw. 'default_radio1' (5G) -
       NICHT ra0/rax0 -, Passwort-Feld heisst 'key', und bei
       Nicht-Gast-Ifaces muessen die Radio-Werte (device, hwmode,
       txpower, random_bssid) unveraendert mitgeschickt werden,
       sonst kann der Write fehlschlagen. #>
    param([Parameter(Mandatory)][ValidateSet('2g','5g')][string]$Band,
          [Parameter(Mandatory)][string]$Ssid,
          [Parameter(Mandatory)][string]$Password)
    $iface = if ($Band -eq '5g') { 'default_radio1' } else { 'default_radio0' }
    $w = Get-SysPilotOpalWifiConfig
    $radio = $null; $cur = $null
    foreach ($r in @($w.res)) {
        foreach ($f in @($r.ifaces)) {
            if ($f.name -eq $iface) { $radio = $r; $cur = $f; break }
        }
    }
    if (-not $cur) { throw "Opal-WLAN-Interface '$iface' nicht gefunden" }
    $a = @{ iface_name=$iface; ssid=$Ssid; key=$Password
            encryption=[string]$cur.encryption; hidden=[bool]$cur.hidden }
    if (-not $cur.guest -and $radio) {
        $a.device = [string]$radio.device
        $a.hwmode = [string]$radio.hwmode
        $a.txpower = [string]$radio.txpower
        $a.random_bssid = [bool]$radio.random_bssid
    }
    return Invoke-SysPilotOpalRpc -Namespace 'wifi' -Func 'set_config' -Args $a
}

function Get-SysPilotOpalTunnelList {
    <# Alle VPN-Tunnel des Opal mit Status (vpn-client.get_status). #>
    return @(Get-SysPilotOpalVpnStatus)
}

function Show-SysPilotOpalMenu {
    <# Opal-Manager: Login-Status, Tunnel-Ueberblick, WLAN-Verwaltung,
       oeffentliche Exit-IP. Aehnlich dem Opal-Manager in Cumiland. #>
    while ($true) {
        $auth = Get-SysPilotOpalAuth
        Write-Host ''
        Write-Host '  === OPAL-MANAGER (GL.iNet Router) ===' -ForegroundColor Cyan
        if (-not $auth) {
            Write-Host '  Kein Opal-Zugang konfiguriert.' -ForegroundColor Yellow
            Write-Host '  Einmalig: Zugang eintragen (wird DPAPI-verschluesselt gespeichert)' -ForegroundColor DarkGray
        } else {
            Write-Host "  Zugang: $($auth.User)@$($auth.Host) (DPAPI)" -ForegroundColor DarkGray
        }
        $items = @(
            @{ Label='Zugang einrichten/aendern (Host/User/Passwort)'; Color='Green'; Tag='auth' }
            @{ Label='Tunnel-Status (alle VPN-Tunnel + Exit-IP)'     ; Color='Cyan';  Tag='status' }
            @{ Label='VPN-Config wechseln (TCP zuerst - Freifunk!)'  ; Color='Yellow';Tag='switch' }
            @{ Label='WLAN-Verwaltung (SSID + Passwort pro Band)'   ; Color='Magenta';Tag='wifi' }
            @{ Label='Zurueck'; Color='DarkGray'; Tag='back' }
        )
        $sel = Show-SysPilotArrowMenu -Items $items -Title 'Opal-Manager' -Footer 'Pfeile + Enter, Esc = zurueck'
        if ($null -eq $sel -or $sel -eq 'back') { return }
        switch ($sel) {
            'auth' {
                $hIn = Read-SysPilotChoice 'Opal-Adresse (Enter = 192.168.8.1)'
                $uIn = Read-SysPilotChoice 'Opal-User (Enter = root)'
                $pIn = Read-SysPilotChoice 'Opal-Passwort'
                if (-not $pIn) { Write-Host '  Abgebrochen.' -ForegroundColor Yellow; continue }
                $cur = Get-SysPilotOpalAuth
                $h = if ($hIn -and "$hIn".Trim()) { "$hIn".Trim() } elseif ($cur) { $cur.Host } else { '192.168.8.1' }
                $u = if ($uIn -and "$uIn".Trim()) { "$uIn".Trim() } elseif ($cur) { $cur.User } else { 'root' }
                [void](Save-SysPilotOpalAuth -Host $h -User $u -Pass "$pIn")
                $script:_opalSid = $null   # naechster RPC loggt neu ein
                Write-Host '  Zugang gespeichert (DPAPI).' -ForegroundColor Green
                Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
            }
            'status' {
                if (-not $auth) { Write-Host '  Erst Zugang einrichten.' -ForegroundColor Yellow; Read-SysPilotChoice 'Weiter' | Out-Null; continue }
                $tunnels = @(Get-SysPilotOpalTunnelList)
                if (-not $tunnels) { Write-Host '  Keine Tunnel-Meldung vom Opal.' -ForegroundColor Yellow }
                foreach ($t in $tunnels) {
                    $tid  = $t.tunnel_id
                    $ena  = $t.enabled
                    $st   = $t.status
                    $rx   = $t.rx_bytes; $tx = $t.tx_bytes
                    $peer = if ($t.peer_name) { [string]$t.peer_name } else { '-' }
                    $viaTxt = "$($t.type) g$($t.group_id)/c$($t.client_id)$($t.peer_id) via=$($t.via)"
                    Write-Host ("  Tunnel {0} '{1}': {2} | status={3} | rx={4} tx={5} | {6} | {7}" -f $tid, $t.name, $(if($ena){'an'}else{'aus'}), $st, $rx, $tx, $peer, $viaTxt) -ForegroundColor White
                }
                $ip = Get-SysPilotPublicIpInfo
                if ($ip -and $ip.status -eq 'success') {
                    Write-Host "  Exit-IP: $($ip.query) - $($ip.city), $($ip.country) ($($ip.countryCode))" -ForegroundColor Cyan
                }
                Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
            }
            'switch' {
                if (-not $auth) { Write-Host '  Erst Zugang einrichten.' -ForegroundColor Yellow; Read-SysPilotChoice 'Weiter' | Out-Null; continue }
                $tunnels = @(Get-SysPilotOpalTunnelList)
                if (-not $tunnels) { Write-Host '  Opal nicht erreichbar.' -ForegroundColor Red; Read-SysPilotChoice 'Weiter' | Out-Null; continue }
                $tun = $tunnels | Where-Object { [int]$_.tunnel_id -eq 10 } | Select-Object -First 1
                if (-not $tun) { $tun = $tunnels[0] }
                if (-not $tun) { Write-Host '  Kein Tunnel gefunden.' -ForegroundColor Yellow; Read-SysPilotChoice 'Weiter' | Out-Null; continue }
                $cands = @(Get-SysPilotOpalVpnCandidates -Tunnel $tun)
                if (-not $cands) { Write-Host '  Keine Alternativen gefunden.' -ForegroundColor Yellow; Read-SysPilotChoice 'Weiter' | Out-Null; continue }
                Write-Host "  Tunnel $($tun.tunnel_id): $($cands.Count) Kandidaten (TCP zuerst - kommt durch Freifunk)" -ForegroundColor Cyan
                $items = @()
                $i = 0
                foreach ($c in ($cands | Select-Object -First 25)) {
                    $i++
                    $mark = if ($c.Proto -eq 'tcp') { '[TCP]' } else { '[udp]' }
                    $items += @{ Label=("{0} {1} {2} (g{3})" -f $mark, $c.Name, $c.Kind, $c.GroupId); Color= $(if($c.Proto -eq 'tcp'){'Green'}else{'DarkGray'}); Tag=[string]$i }
                }
                $items += @{ Label='Abbrechen'; Color='DarkGray'; Tag='back' }
                $sel2 = Show-SysPilotArrowMenu -Items $items -Title "Tunnel $($tun.tunnel_id) wechseln" -Footer 'TCP = zuverlaessig (Freifunk blockiert VPN-UDP)'
                if ($null -eq $sel2 -or $sel2 -eq 'back') { continue }
                $pick = $cands[[int]$sel2 - 1]
                try {
                    [void](Set-SysPilotOpalVpnPeer -Cand $pick -TunnelId ([int]$tun.tunnel_id))
                    Write-Host "  [OK] Tunnel auf $($pick.Name) ($($pick.Kind), $($pick.Proto)) geschaltet." -ForegroundColor Green
                } catch { Write-Host "  [FAIL] $($_.Exception.Message)" -ForegroundColor Red }
                Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
            }
            'wifi' {
                if (-not $auth) { Write-Host '  Erst Zugang einrichten.' -ForegroundColor Yellow; Read-SysPilotChoice 'Weiter' | Out-Null; continue }
                $w = Get-SysPilotOpalWifiConfig
                if ($w -and $w.res) {
                    Write-Host '  Aktuelle WLAN-Konfig:' -ForegroundColor Cyan
                    foreach ($r in @($w.res)) {
                        foreach ($f in @($r.ifaces)) {
                            $gs = if ($f.guest) { ' [Gast]' } else { '' }
                            $en = if ($f.enabled) { 'an' } else { 'aus' }
                            Write-Host ("   {0} {1}{2}: SSID='{3}' ({4})" -f $r.band, $f.name, $gs, $f.ssid, $en) -ForegroundColor White
                        }
                    }
                } else { Write-Host '  wifi.get_config lieferte nichts.' -ForegroundColor Yellow }
                Write-Host ''
                Write-Host '  SSID/Passwort pro Band setzen (Achtung: Clients muessen neu verbinden!)' -ForegroundColor Yellow
                $bandIn = Read-SysPilotChoice 'Band (2g / 5g / Enter = nur anzeigen)'
                if ("$bandIn" -match '^(2g|5g)$') {
                    $ssid = Read-SysPilotChoice 'Neue SSID'
                    $pw   = Read-SysPilotChoice 'Neues Passwort'
                    if ($ssid -and $pw) {
                        try {
                            [void](Set-SysPilotOpalWifi -Band $bandIn -Ssid "$ssid" -Password "$pw")
                            Write-Host "  [OK] $($bandIn.ToUpper()) -> SSID '$ssid' gesetzt." -ForegroundColor Green
                            Write-Host '  WLAN-Clients (TV etc.) muessen sich mit dem neuen Passwort verbinden.' -ForegroundColor Yellow
                        } catch { Write-Host "  [FAIL] $($_.Exception.Message)" -ForegroundColor Red }
                    }
                }
                Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
            }
        }
    }
}

function Get-SysPilotVpnBookCredentials {
    <# Scraped die aktuellen VPNBook-Zugangsdaten von vpnbook.com.
       Kostenloser Dienst - das Passwort wechselt alle ~1-2 Wochen,
       deshalb nicht hardcoden sondern live aus der Seite ziehen.
       HTML-Muster: <label ...>Password</label> ... <code ...>PW</code> #>
    $urls = @('https://www.vpnbook.com/freevpn/openvpn',
              'https://www.vpnbook.com/freevpn')
    foreach ($u in $urls) {
        try {
            $html = (Invoke-WebRequest -Uri $u -UseBasicParsing -TimeoutSec 20).Content
            if ($html -match '(?s)>Password</label>.*?<code[^>]*>([^<]+)</code>') {
                $pw = "$($Matches[1])".Trim()
                if ($pw -and $pw -notmatch '\s') {
                    return @{ Ok=$true; User='vpnbook'; Password=$pw; Source=$u }
                }
            }
        } catch {}
    }
    return @{ Ok=$false; Error='VPNBook-Passwort nicht auf vpnbook.com gefunden' }
}

function Update-SysPilotOpalVpnBookAuth {
    <# Aktualisiert Username/Passwort der VPNBook-Gruppe auf dem Opal
       (scraped live von vpnbook.com - das Passwort rotiert ~woechentlich).
       -Reconnect: laeuft der Tunnel ueber diese Gruppe, wird er danach
       neu verbunden, damit die neuen Creds sofort greifen. #>
    param([switch]$Reconnect)
    $cred = Get-SysPilotVpnBookCredentials
    if (-not $cred.Ok) { return @{ Ok=$false; Error=$cred.Error } }
    $g = @(Get-SysPilotOpalOvpnGroups | Where-Object { "$($_.group_name)" -match 'vpnbook' } | Select-Object -First 1)
    if (-not $g) { return @{ Ok=$false; Error='Keine VPNBook-Gruppe auf dem Opal (erst .ovpn-Config importieren)' } }
    [void](Invoke-SysPilotOpalRpc -Namespace 'ovpn-client' -Func 'set_group' -Args @{
        group_id=[int]$g.group_id; group_name=[string]$g.group_name
        username=$cred.User; password=$cred.Password })
    $recon = $false
    if ($Reconnect) {
        try {
            $tun = @((Get-SysPilotOpalVpnStatus) | Where-Object { $_.enabled }) | Select-Object -First 1
            if ($tun -and [int]$tun.group_id -eq [int]$g.group_id -and $tun.client_id) {
                [void](Set-SysPilotOpalVpnPeer -Cand @{ Kind='openvpn'; GroupId=[int]$g.group_id
                    ClientId=[int]$tun.client_id; PeerId=0; Name=[string]$tun.peer_name })
                $recon = $true
            }
        } catch {}
    }
    return @{ Ok=$true; Group=[string]$g.group_name; GroupId=[int]$g.group_id
              User=$cred.User; Reconnect=$recon }
}

function Get-SysPilotVpnJantitAccountFile {
    return (Join-Path $env:LOCALAPPDATA 'SysPilot\vpnjantit-account.json')
}

function Save-SysPilotVpnJantitAccount {
    <# Speichert den vpnjantit-Account (Free-Account laeuft nur ~7 Tage,
       Server churned dann - laeuft ueber Expiry-Warnung im Watchdog).
       Passwort DPAPI-verschluesselt. #>
    param([Parameter(Mandatory)][datetime]$Expires,
          [string]$Server = 'gr7', [int]$GroupId = 9014,
          [Parameter(Mandatory)][string]$User,
          [Parameter(Mandatory)][string]$Pass)
    @{ Server=$Server; GroupId=$GroupId; User=$User
       Pass=(_Protect-SysPilotLocalSecret $Pass)
       Expires=$Expires.ToString('s'); Saved=(Get-Date).ToString('s') } |
        ConvertTo-Json | Set-Content (Get-SysPilotVpnJantitAccountFile) -Encoding UTF8
    return @{ Ok=$true }
}

function Get-SysPilotVpnJantitAccount {
    $f = Get-SysPilotVpnJantitAccountFile
    if (-not (Test-Path $f)) { return $null }
    try {
        $j = Get-Content $f -Raw | ConvertFrom-Json
        $exp = [datetime]::MinValue
        [void][datetime]::TryParse([string]$j.Expires, [ref]$exp)
        if ($exp -eq [datetime]::MinValue) { $exp = $null }
        return @{ Server=[string]$j.Server; GroupId=[int]$j.GroupId
                  User=[string]$j.User
                  Pass=(_Unprotect-SysPilotLocalSecret ([string]$j.Pass))
                  Expires=$exp }
    } catch { return $null }
}

function Get-SysPilotVpnJantitStatus {
    <# Account-Status + Restlaufzeit. Expiring=$true ab <=3 Tagen. #>
    $a = Get-SysPilotVpnJantitAccount
    if (-not $a) { return @{ Ok=$false; Error='Kein VPNJantit-Account gespeichert (Save-SysPilotVpnJantitAccount)' } }
    $days = $null
    if ($a.Expires) { $days = [math]::Floor(($a.Expires - (Get-Date)).TotalDays) }
    return @{ Ok=$true; Server=$a.Server; GroupId=$a.GroupId; User=$a.User
              Expires=$a.Expires; DaysLeft=$days
              Expiring=($null -ne $days -and $days -le 3 -and $days -ge -30) }
}

function Get-SysPilotOpalVpnCandidates {
    <# Alle Configs derselben Art/Land-Klasse wie der aktive Tunnel,
       sortiert: aktueller zuerst, dann Rest des Landes. #>
    param([Parameter(Mandatory)]$Tunnel)
    $expected = Get-SysPilotOpenVpnExpectedCountry ([string]$Tunnel.peer_name)
    $cands = @()
    try {
        if ($Tunnel.type -eq 'openvpn') {
            $list = Invoke-SysPilotOpalRpc -Namespace 'ovpn-client' -Func 'get_config_list' `
                    -Args @{ group_id=[int]$Tunnel.group_id }
            foreach ($c in @($list.clients)) {
                if ((Get-SysPilotOpenVpnExpectedCountry ([string]$c.name)) -eq $expected) {
                    $cands += @{ Kind='openvpn'; GroupId=[int]$Tunnel.group_id
                                ClientId=[int]$c.client_id; PeerId=0; Name=[string]$c.name
                                Proto=[string]$c.proto }
                }
            }
        } elseif ($Tunnel.type -eq 'wireguard') {
            $list = Invoke-SysPilotOpalRpc -Namespace 'wg-client' -Func 'get_config_list' `
                    -Args @{ group_id=[int]$Tunnel.group_id }
            foreach ($p in @($list.peers)) {
                if ((Get-SysPilotOpenVpnExpectedCountry ([string]$p.name)) -eq $expected) {
                    $cands += @{ Kind='wireguard'; GroupId=[int]$Tunnel.group_id
                                ClientId=0; PeerId=[int]$p.peer_id; Name=[string]$p.name
                                Proto='udp' }
                }
            }
        }
    } catch {}
    # Fallback-Stufe: OpenVPN-TCP-Configs aus ALLEN Gruppen. TCP 443
    # kommt durch restriktive Netze (z.B. Freifunk-Knoten blockiert
    # saemtliches VPN-UDP - real beobachtet 2026-02). DE-Namen zuerst.
    $tcpAll = @()
    try {
        $have = @{}
        foreach ($c in $cands) { $have["$($c.Kind)|$($c.GroupId)|$($c.ClientId)|$($c.PeerId)"] = $true }
        foreach ($g in @(Get-SysPilotOpalOvpnGroups)) {
            try {
                $gl = Invoke-SysPilotOpalRpc -Namespace 'ovpn-client' -Func 'get_config_list' `
                        -Args @{ group_id=[int]$g.group_id }
                foreach ($c in @($gl.clients)) {
                    if ([string]$c.proto -ne 'tcp') { continue }
                    $key = "openvpn|$($g.group_id)|$($c.client_id)|0"
                    if ($have.ContainsKey($key)) { continue }
                    $have[$key] = $true
                    $nm = [string]$c.name
                    $de = ($nm -match '(^|[^a-z])(de|germany|deutschland)([^a-z]|$)')
                    $tcpAll += @{ Kind='openvpn'; GroupId=[int]$g.group_id
                                ClientId=[int]$c.client_id; PeerId=0; Name=$nm
                                Proto='tcp'; DeRank=$(if($de){0}else{1}) }
                }
            } catch {}
        }
        $tcpAll = @($tcpAll | Sort-Object DeRank, Name | ForEach-Object {
            @{ Kind='openvpn'; GroupId=$_.GroupId; ClientId=$_.ClientId; PeerId=0; Name=$_.Name; Proto='tcp' } })
    } catch {}
    # Reihenfolge: TCP (kommt durch fast alles) -> UDP (schneller, wenn Netz es lässt)
    $udpCands = @($cands | Where-Object { $_.Proto -ne 'tcp' })
    $cands = @(@($cands | Where-Object { $_.Proto -eq 'tcp' }) + $tcpAll + $udpCands)
    # aktuellen an den Anfang (Sort-Object ist stabil -> TCP-first bleibt)
    $curId = if ($Tunnel.type -eq 'openvpn') { [int]$Tunnel.client_id } else { [int]$Tunnel.peer_id }
    $cands = @($cands | Sort-Object { if ($_.ClientId -eq $curId -or $_.PeerId -eq $curId) {0} else {1} })
    return $cands
}

function Set-SysPilotOpalVpnPeer {
    <# Schaltet einen Tunnel auf eine andere Config
       (Default: Tunnel 10 = Primary Tunnel). #>
    param([Parameter(Mandatory)]$Cand, [int]$TunnelId = 10)
    $via = @{ type=$Cand.Kind; group_id=$Cand.GroupId }
    if ($Cand.Kind -eq 'openvpn') { $via.client_id = $Cand.ClientId } else { $via.peer_id = $Cand.PeerId }
    return Invoke-SysPilotOpalRpc -Namespace 'vpn-client' -Func 'set_tunnel' `
           -Args @{ tunnel_id=$TunnelId; enabled=$true; via=$via }
}

function Watch-SysPilotOpalVpnFailover {
    <# Watchdog: prueft alle $IntervalSec ob der Opal-Tunnel wirklich
       Daten zieht (rx_bytes>0) UND die Exit-IP zum erwarteten Land
       passt. Bei Block (z.B. Freifunk-Knoten filtert VPN-UDP)
       rotiert er automatisch durch die Configs desselben Landes.
       -Once: eine einzelne Pruefung (fuer Herbert). #>
    param([int]$IntervalSec = 45, [int]$GraceSec = 100,
          [int]$MaxRotations = 12, [switch]$Once, [string]$Router = '')
    $res = @{ Ok=$false; Action=''; Detail=''; Rotations=0 }
    try {
        $list = Get-SysPilotOpalVpnStatus
        $tun = @($list | Where-Object { $_.enabled }) | Select-Object -First 1
        if (-not $tun) { $res.Detail = 'Kein aktiver Tunnel auf dem Opal.'; return $res }
        $res.Detail = "Tunnel: $($tun.peer_name) ($($tun.type))"
        # VPNJantit-Expiry-Warnung (Free-Account churned nach ~7 Tagen)
        $vjWarn = ''
        try {
            if ("$($tun.peer_name)" -match 'vpnjantit') {
                $vj = Get-SysPilotVpnJantitStatus
                if ($vj.Ok -and $vj.Expiring) {
                    $vjWarn = " | ACHTUNG: VPNJantit-Account laeuft in $($vj.DaysLeft) Tag(en) ab ($($vj.Expires.ToString('yyyy-MM-dd'))) - neuen Account auf vpnjantit.com anlegen!"
                    Write-Host "  [!] VPNJantit-Account laeuft in $($vj.DaysLeft) Tag(en) ab - Erneuerung noetig!" -ForegroundColor Magenta
                }
            }
        } catch {}
        $cands = @(Get-SysPilotOpalVpnCandidates -Tunnel $tun)
        # <2 Kandidaten = keine Alternativen - Watchdog laeuft trotzdem
        # weiter (Health-Check), Rotations-Zweig behandelt den
        # Single-Config-Fall (VPNBook-Passwort-Refresh als einzige
        # sinnvolle "Alternative").
        $canRotate = ($cands.Count -ge 2)
        $expected = Get-SysPilotOpenVpnExpectedCountry ([string]$tun.peer_name)
        $idx = 0
        # -Once (Herbert): Grace umgehen - sofort rotieren wenn tot
        $lastSwitch = if ($Once) { (Get-Date).AddSeconds(-9999) } else { Get-Date }
        $rot = 0; $announced = $false; $okN = 0; $pwRetried = $false
        while ($true) {
            if (-not $Once -and [Console]::KeyAvailable) {
                $k = [Console]::ReadKey($true)
                if ($k.Key -eq 'Escape') { $res.Action='user'; $res.Detail='Durch Benutzer beendet.'; return $res }
            }
            if (-not $Once) { Start-Sleep -Seconds $IntervalSec }
            try { $list = Get-SysPilotOpalVpnStatus } catch { $res.Detail = "Opal nicht erreichbar: $($_.Exception.Message)"; if($Once){return $res}; Start-Sleep -Seconds $IntervalSec; continue }
            $tun = @($list | Where-Object { $_.enabled }) | Select-Object -First 1
            if (-not $tun) { $res.Action='stopped'; $res.Detail='Tunnel wurde deaktiviert.'; return $res }
            $rx = [int64]$tun.rx_bytes
            $age = ((Get-Date) - $lastSwitch).TotalSeconds
            $healthy = ($rx -gt 0)
            # Exit-IP-Land pruefen (nur wenn rx>0 - sonst eh tot)
            if ($healthy -and $expected) {
                try {
                    $ip = Get-SysPilotPublicIpInfo
                    if ($ip -and $ip.countryCode -and $ip.countryCode -ne $expected) {
                        $healthy = $false
                        $res.Detail = "Exit-IP $($ip.countryCode) statt $expected - Traffic umgeht Tunnel?"
                    }
                } catch {}
            }
            if ($healthy) {
                $res.Ok = $true; $res.Action = 'healthy'; $okN++
                $pwRetried = $false  #healthy -> Refresh-Budget zuruecksetzen
                if (-not $announced) { $res.Detail = "OK: $($tun.peer_name), rx=$rx B" + $(if($expected){", Land $expected"}) + $vjWarn ; $announced=$true }
                if ($okN % 10 -eq 0) { Write-Host "  [OK] Tunnel gesund: $($tun.peer_name) (rx=$rx B)" -ForegroundColor Green }
                if ($Once) { return $res }
                continue
            }
            if ($age -lt $GraceSec) {
                if ($Once) { $res.Detail = "Verbindet noch (rx=$rx, Grace ${GraceSec}s)$vjWarn"; return $res }
                continue
            }
            # tot -> rotieren (oder bei Einzel-Config: Passwort-Refresh)
            if (-not $canRotate) {
                if (-not $pwRetried) {
                    $pwRetried = $true
                    Write-Host '  [*] Keine Alternativen - versuche VPNBook-Passwort-Refresh ...' -ForegroundColor Cyan
                    try {
                        $pw = Update-SysPilotOpalVpnBookAuth -Reconnect
                        if ($pw.Ok) {
                            Write-Host "  [OK] VPNBook-Credentials aktualisiert ($($pw.User)) - Tunnel neu verbunden." -ForegroundColor Green
                            $lastSwitch = Get-Date
                            continue
                        }
                        Write-Host "  [i] Passwort-Refresh nicht moeglich: $($pw.Error)" -ForegroundColor DarkYellow
                    } catch { Write-Host "  [i] Passwort-Refresh fehlgeschlagen: $($_.Exception.Message)" -ForegroundColor DarkYellow }
                }
                if ($Once) { $res.Detail = "Tunnel tot, keine Alternativen, Passwort-Refresh bereits versucht.$vjWarn"; return $res }
                continue
            }
            $idx = ($idx + 1) % $cands.Count
            $next = $cands[$idx]
            $rot++
            Write-Host "  [!] Tunnel $($tun.peer_name) zieht keinen Traffic (rx=$rx) - wechsle zu $($next.Name) ($($rot)/$MaxRotations)" -ForegroundColor Yellow
            try { [void](Set-SysPilotOpalVpnPeer -Cand $next) } catch { $res.Detail = "Rotate fehlgeschlagen: $($_.Exception.Message)"; if($Once){return $res} }
            $lastSwitch = Get-Date
            if ($rot -ge $MaxRotations) {
                # Ein letzter Rettungsversuch: VPNBook-Passwort rotiert
                # ~woechentlich - live von vpnbook.com scrapen, Gruppe
                # updaten, Tunnel neu verbinden, Rotation neu starten.
                if (-not $pwRetried) {
                    $pwRetried = $true
                    Write-Host '  [*] Alle Configs durch - versuche VPNBook-Passwort-Refresh ...' -ForegroundColor Cyan
                    try {
                        $pw = Update-SysPilotOpalVpnBookAuth -Reconnect
                        if ($pw.Ok) {
                            Write-Host "  [OK] VPNBook-Credentials aktualisiert ($($pw.Group), User $($pw.User)) - Rotation geht weiter." -ForegroundColor Green
                            $rot = 0; $lastSwitch = Get-Date
                            continue
                        }
                        Write-Host "  [i] Passwort-Refresh nicht moeglich: $($pw.Error)" -ForegroundColor DarkYellow
                    } catch { Write-Host "  [i] Passwort-Refresh fehlgeschlagen: $($_.Exception.Message)" -ForegroundColor DarkYellow }
                }
                Write-Host '  [FAIL] Alle Configs durch - Tunnel wird deaktiviert (Netz blockiert vermutlich VPN-Ports).' -ForegroundColor Red
                try { Invoke-SysPilotOpalRpc -Namespace 'vpn-client' -Func 'set_tunnel' -Args @{ tunnel_id=10; enabled=$false } | Out-Null } catch {}
                $res.Action='exhausted'; $res.Rotations=$rot; $res.Detail="Alle Kandidaten ohne Traffic - Tunnel aus.$vjWarn"; return $res
            }
            if ($Once) { $res.Rotations=$rot; $res.Detail="rotiert zu $($next.Name)"; return $res }
        }
    } catch {
        $res.Detail = "Fehler: $($_.Exception.Message)"
        return $res
    }
}

function Resolve-SysPilotOpenVpnProfile {
    <# Loest ein gespeichertes Profil (Pfad oder Name) gegen die
       gefundene Profilliste auf. Gibt @{Path;Name} oder $null. #>
    param([string]$Profile, [string]$ProfileName)
    $profs = @(Get-SysPilotOpenVpnProfiles)
    foreach ($cand in @($Profile, $ProfileName)) {
        if (-not $cand) { continue }
        $hit = $profs | Where-Object { $_.Path -eq $cand -or $_.Name -eq $cand } | Select-Object -First 1
        if (-not $hit) { $hit = $profs | Where-Object { $_.Path -like "*$cand*" -or $_.Name -like "*$cand*" } | Select-Object -First 1 }
        if ($hit) { return @{ Path=$hit.Path; Name=$hit.Name } }
    }
    return $null
}

function Start-SysPilotOpenVpnTunnel {
    <# Startet openvpn.exe mit .ovpn-Profil + Auth-File (Temp, wird beim
       Disconnect geloescht). Admin noetig (TAP-Adapter) - ohne Admin
       nur mit laufendem OpenVPNServiceInteractive. #>
    param([Parameter(Mandatory)][string]$ProfilePath,
          [Parameter(Mandatory)][string]$User,
          [Parameter(Mandatory)][string]$Pass,
          [string]$Name = '')
    $exe = Get-SysPilotOpenVpnExe
    if (-not $exe) { return @{ Ok=$false; Error='openvpn.exe nicht gefunden' } }
    if (-not (Test-SysPilotAdmin)) {
        $svc = Get-Service 'OpenVPNServiceInteractive' -ErrorAction SilentlyContinue
        if (-not $svc -or $svc.Status -ne 'Running') {
            return @{ Ok=$false; Error='Kein Admin - OpenVPNServiceInteractive laeuft nicht. Einmalig als Admin: openvpn.exe --install interactive service, oder SysPilot als Admin starten.' }
        }
    }
    $st = Get-SysPilotOpenVpnTunnelState
    if ($st -and (Get-Process -Id $st.Pid -ErrorAction SilentlyContinue)) {
        return @{ Ok=$false; Error="Tunnel laeuft bereits ($($st.Name)) - erst trennen" }
    }
    $profDir = Get-SysPilotOpenVpnProfileDir
    $authFile = Join-Path $profDir ('.auth-' + [Guid]::NewGuid().ToString('N') + '.txt')
    Set-Content -Path $authFile -Value "$User`n$Pass" -Encoding ASCII
    $logFile = Join-Path $env:TEMP ("syspilot-openvpn-{0}.log" -f [Guid]::NewGuid().ToString('N'))
    $args = @('--config', "`"$ProfilePath`"", '--auth-user-pass', "`"$authFile`"", '--log', "`"$logFile`"")
    try {
        $p = Start-Process -FilePath $exe -ArgumentList ($args -join ' ') -WindowStyle Hidden -PassThru
        Start-Sleep -Seconds 6
        if ($p.HasExited) {
            $tail = ''
            if (Test-Path $logFile) { $tail = (Get-Content $logFile -Tail 5 -ErrorAction SilentlyContinue) -join ' | ' }
            Remove-Item $authFile -Force -ErrorAction SilentlyContinue
            return @{ Ok=$false; Error="openvpn beendet: $tail" }
        }
        $nm = if ($Name) { $Name } else { [IO.Path]::GetFileNameWithoutExtension($ProfilePath) }
        @{ Pid=$p.Id; Profile=$ProfilePath; Name=$nm; AuthFile=$authFile; Log=$logFile; Started=(Get-Date).ToString('s') } |
            ConvertTo-Json | Set-Content (Join-Path $env:LOCALAPPDATA 'SysPilot\openvpn-active.json') -Encoding UTF8
        return @{ Ok=$true; Pid=$p.Id; Log=$logFile; Name=$nm }
    } catch { Remove-Item $authFile -Force -ErrorAction SilentlyContinue; return @{ Ok=$false; Error=$_.Exception.Message } }
}

function Stop-SysPilotOpenVpnTunnel {
    <# Tunnel beenden: Prozess killen + Auth-File + State aufraeumen. #>
    $st = Get-SysPilotOpenVpnTunnelState
    if (-not $st) { return @{ Ok=$false; Error='Kein aktiver Tunnel' } }
    if ($st.Pid) { Stop-Process -Id ([int]$st.Pid) -Force -ErrorAction SilentlyContinue }
    Start-Sleep -Milliseconds 800
    # openvpn.exe ggf. nachspaet exits - zusaetzlich alle openvpn-Prozesse
    # mit unserem Logfile-Namen pruefen
    Get-Process openvpn -ErrorAction SilentlyContinue | ForEach-Object {
        try { $cl=(Get-CimInstance Win32_Process -Filter "ProcessId=$($_.Id)" -ErrorAction SilentlyContinue).CommandLine
              if ($cl -match [regex]::Escape([IO.Path]::GetFileName($st.Log))) { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue } } catch {}
    }
    if ($st.AuthFile) { Remove-Item $st.AuthFile -Force -ErrorAction SilentlyContinue }
    Remove-Item (Join-Path $env:LOCALAPPDATA 'SysPilot\openvpn-active.json') -Force -ErrorAction SilentlyContinue
    return @{ Ok=$true }
}

function Get-SysPilotPublicVpnServers {
    <# Oeffentliche TCP-VPN-Server von telexy.net (VPNGate-Daten,
       untrusted Volunteer-Server - nur als Notfall-Fleet).
       API: /api/v1/vpn?limit=N&sort=best|ping|speed|uptime&transport=tcp
       Config-Download: /api/v1/vpn/{id}/config (rohe .ovpn). #>
    param([int]$Limit = 100, [string]$Country = '', [string]$Sort = 'best')
    $url = "https://telexy.net/api/v1/vpn?limit=$Limit&sort=$Sort&transport=tcp"
    if ($Country) { $url += "&country=$Country" }
    try {
        $j = Invoke-RestMethod -Uri $url -TimeoutSec 20 -UseBasicParsing
        return @($j.data | ForEach-Object {
            $e = @($_.endpoints) | Select-Object -First 1
            [pscustomobject]@{
                Id = "$($_.id)"; Name = "$($_.serverName)"; Country = "$($_.country)"
                CC = "$($_.countryCode)"; Host = "$($e.host)"; Port = [int]$e.port
                Latency = [int]$e.latencyMs; Health = [math]::Round([double]$_.healthScore,1)
                Uptime = [math]::Round([double]$_.uptime,1); ConfigUrl = "$($_.configUrl)"
            }
        })
    } catch { Write-Warning "telexy.net nicht erreichbar: $($_.Exception.Message)"; return @() }
}

function Save-SysPilotPublicVpnFleet {
    <# 'Notfall-Fleet': Top-N oeffentliche TCP-.ovpn-Configs von telexy.net
       laden und auf Laptop-OpenVPN-Config-Ordner + Sony-Bravia-TV
       (ADB: /sdcard/Download/OpenVPN + MediaStore-Import) verteilen.
       Opal-Import geht nur per Web-UI (Gruppe 'Notfall Fleet', id 93959)
       - der Upload akzeptiert ein .zip mit allen Configs. #>
    param(
        [int]$Count = 15,
        [string]$OutDir = '',
        [string]$LaptopConfigDir = "$env:USERPROFILE\OpenVPN\config",
        [string]$TvIp = '192.168.8.120',
        [switch]$NoTv, [switch]$NoLaptop, [switch]$Quiet
    )
    $res = @{ Ok=$false; Downloaded=0; Laptop=0; Tv=0; Files=@(); Errors=@(); Zip='' }
    if (-not $OutDir) { $OutDir = Join-Path $env:LOCALAPPDATA 'SysPilot\public-vpn' }
    New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
    $all = Get-SysPilotPublicVpnServers -Limit 200
    if (-not $all.Count) { $res.Errors += 'Keine Server von telexy.net'; return $res }
    $best = @($all | Group-Object CC | ForEach-Object { $_.Group | Sort-Object Health -Descending | Select-Object -First 1 })
    $pick = @($best | Sort-Object Health -Descending | Select-Object -First $Count)
    $i = 0
    foreach ($s in $pick) {
        $i++
        $fn = "$($s.CC)-$i.ovpn"
        $dst = Join-Path $OutDir $fn
        try {
            Invoke-WebRequest -Uri $s.ConfigUrl -OutFile $dst -UseBasicParsing -TimeoutSec 30
            $head = Get-Content $dst -TotalCount 3 -ErrorAction SilentlyContinue
            if (-not ($head -match 'proto tcp')) { Remove-Item $dst -Force; $res.Errors += "$fn kein TCP-Config"; continue }
            $res.Files += (Get-Item $dst); $res.Downloaded++
            if (-not $Quiet) { Write-Host "  + $fn ($($s.Country), $($s.Host):$($s.Port), score $($s.Health))" -ForegroundColor DarkGray }
        } catch { $res.Errors += "$fn Download fehlgeschlagen" }
    }
    if (-not $res.Downloaded) { $res.Errors += 'Keine Configs geladen'; return $res }
    $res.Ok = $true
    if (-not $NoLaptop -and (Test-Path $LaptopConfigDir)) {
        Get-ChildItem $LaptopConfigDir -Filter '*.ovpn' -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^[a-z]{2}-\d+\.ovpn$' } | Remove-Item -Force -ErrorAction SilentlyContinue
        foreach ($f in $res.Files) { Copy-Item $f.FullName $LaptopConfigDir -Force; $res.Laptop++ }
    }
    if (-not $NoTv) {
        $adb = Get-Command adb.exe -ErrorAction SilentlyContinue
        if (-not $adb) { $adb = Get-Command adb -ErrorAction SilentlyContinue }
        if ($adb) {
            try {
                & $adb.Source connect "${TvIp}:5555" 2>$null | Out-Null
                & $adb.Source -s "${TvIp}:5555" shell 'input keyevent KEYCODE_WAKEUP' 2>$null | Out-Null
                & $adb.Source -s "${TvIp}:5555" shell 'mkdir -p /sdcard/Download/OpenVPN' 2>$null | Out-Null
                foreach ($f in $res.Files) {
                    & $adb.Source -s "${TvIp}:5555" push $f.FullName "/sdcard/Download/OpenVPN/$($f.Name)" 2>$null | Out-Null
                    if ($LASTEXITCODE -eq 0) {
                        & $adb.Source -s "${TvIp}:5555" shell "am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file:///sdcard/Download/OpenVPN/$($f.Name)" 2>$null | Out-Null
                        $res.Tv++
                    }
                }
                Start-Sleep -Seconds 3
                $q = & $adb.Source -s "${TvIp}:5555" shell "content query --uri content://media/external/file --projection _id:_data --where `"_data LIKE '%OpenVPN/%'`"" 2>$null
                $ids = @{}
                foreach ($line in $q) {
                    if ($line -match '_id=(\d+), _data=\S*OpenVPN/([^\s]+\.ovpn)') { $ids[$Matches[2]] = [int]$Matches[1] }
                }
                & $adb.Source -s "${TvIp}:5555" shell 'monkey -p de.blinkt.openvpn -c android.intent.category.LAUNCHER 1' 2>$null | Out-Null
                Start-Sleep -Seconds 3
                foreach ($f in $res.Files) {
                    $id = $ids[$f.Name]; if (-not $id) { continue }
                    & $adb.Source -s "${TvIp}:5555" shell 'input keyevent 4' 2>$null | Out-Null
                    Start-Sleep -Milliseconds 500
                    & $adb.Source -s "${TvIp}:5555" shell "am start -a android.intent.action.VIEW -d content://media/external/file/$id -t 'application/x-openvpn-profile' -f 0x1 de.blinkt.openvpn" 2>$null | Out-Null
                    Start-Sleep -Seconds 2
                    & $adb.Source -s "${TvIp}:5555" shell 'input tap 1872 48' 2>$null | Out-Null
                    Start-Sleep -Milliseconds 800
                }
            } catch { $res.Errors += "TV-ADB: $($_.Exception.Message)" }
        } else { $res.Errors += 'adb nicht gefunden - TV-Import uebersprungen' }
    }
    $zip = Join-Path $OutDir 'notfall-fleet.zip'
    try {
        if (Test-Path $zip) { Remove-Item $zip -Force }
        Compress-Archive -Path ($res.Files | ForEach-Object { $_.FullName }) -DestinationPath $zip -Force
        $res.Zip = $zip
    } catch {}
    return $res
}

function Show-SysPilotPublicVpnFleetMenu {
    <# 'Notfall-Fleet' oeffentlicher TCP-VPN-Server (telexy.net/VPNGate).
       Untrusted - nur Notfall, nicht fuer Banking/Logins. #>
    while ($true) {
        Write-Host ''
        Write-Host '  === NOTFALL-FLEET (oeffentliche TCP-VPNs) ===' -ForegroundColor Cyan
        Write-Host '  Quelle: telexy.net API (VPNGate-Daten, untrusted Volunteer-Server).' -ForegroundColor DarkGray
        Write-Host '  WARNUNG: KEINE No-Logs-Garantie, Server churned staendig - nur Notfall,' -ForegroundColor Yellow
        Write-Host '  nicht fuer Banking/Logins. Opal-Gruppe: "Notfall Fleet" (id 93959).' -ForegroundColor DarkGray
        $g = @(Get-SysPilotOpalOvpnGroups | Where-Object { $_.group_name -eq 'Notfall Fleet' })
        if ($g.Count) { Write-Host "  Opal: Notfall Fleet = $($g[0].client_count) Configs (group_id $($g[0].group_id))" -ForegroundColor Green }
        else { Write-Host '  Opal: Notfall-Fleet-Gruppe nicht gefunden.' -ForegroundColor DarkYellow }
        $fleetDir = Join-Path $env:LOCALAPPDATA 'SysPilot\public-vpn'
        $n = 0
        if (Test-Path $fleetDir) { $n = @(Get-ChildItem $fleetDir -Filter '*.ovpn' -ErrorAction SilentlyContinue).Count }
        Write-Host "  Lokal: $n Configs in $fleetDir" -ForegroundColor DarkGray
        $items = @(
            @{ Label='Top-Server auflisten (Land/Score/Ping/Port)' ; Color='Green'; Tag='list' }
            @{ Label='Fleet aktualisieren (Download + Laptop + TV-ADB)' ; Color='Green'; Tag='refresh' }
            @{ Label='Serverliste eines Landes' ; Color='Cyan'; Tag='country' }
            @{ Label='Zurueck'; Color='DarkGray'; Tag='back' }
        )
        $sel = Show-SysPilotArrowMenu -Items $items -Title 'Notfall-Fleet' -Footer 'Pfeile + Enter, Esc = zurueck'
        if ($null -eq $sel -or $sel -eq 'back') { return }
        switch ($sel) {
            'list' {
                $sv = Get-SysPilotPublicVpnServers -Limit 60
                $best = @($sv | Group-Object CC | ForEach-Object { $_.Group | Sort-Object Health -Descending | Select-Object -First 1 } | Sort-Object Health -Descending)
                Write-Host ''
                foreach ($s in $best) {
                    Write-Host ("  {0,-3} {1,-14} {2,-20} {3}:{4}  ping {5}ms  score {6}  up {7}%" -f $s.CC,$s.Country,$s.Name,$s.Host,$s.Port,$s.Latency,$s.Health,$s.Uptime) -ForegroundColor White
                }
                Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
            }
            'country' {
                $cc = Read-SysPilotChoice 'Laendercode (z.B. DE, US, NL) oder Enter = alle'
                $sv = Get-SysPilotPublicVpnServers -Limit 20 -Country $cc
                Write-Host ''
                foreach ($s in $sv) {
                    Write-Host ("  {0} {1}:{2} ping {3}ms score {4} up {5}%" -f $s.Name,$s.Host,$s.Port,$s.Latency,$s.Health,$s.Uptime) -ForegroundColor White
                }
                Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
            }
            'refresh' {
                $yn = Read-SysPilotChoice 'Fleet aktualisieren? Download + Laptop + TV (ADB noetig). (Enter = ja, n = nein)'
                if ($yn -match '^[nN]') { continue }
                $r = Save-SysPilotPublicVpnFleet
                Write-Host ''
                if ($r.Ok) {
                    Write-Host "  OK: $($r.Downloaded) Configs geladen, $($r.Laptop) auf Laptop, $($r.Tv) auf TV." -ForegroundColor Green
                    if ($r.Zip) { Write-Host "  Opal-Upload: $($r.Zip) per Web-UI in Gruppe 'Notfall Fleet'." -ForegroundColor Cyan }
                    foreach ($e in $r.Errors) { Write-Host "  ! $e" -ForegroundColor Yellow }
                } else {
                    Write-Host "  Fehlgeschlagen: $($r.Errors -join '; ')" -ForegroundColor Red
                }
                Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
            }
        }
    }
}

function Get-SysPilotSpeedtestCli {
    <# Ookla speedtest.exe finden (winget-Links, Program Files, scoop). #>
    $c = Get-Command speedtest.exe -ErrorAction SilentlyContinue
    if ($c) { return $c.Source }
    foreach ($p in "$env:LOCALAPPDATA\Microsoft\WinGet\Links\speedtest.exe",
                    'C:\Program Files\speedtest\speedtest.exe',
                    "$env:USERPROFILE\scoop\shims\speedtest.exe") {
        if (Test-Path $p) { return $p }
    }
    return $null
}

function Install-SysPilotSpeedtest {
    <# Ookla Speedtest CLI per winget installieren. #>
    $wg = Get-Command winget.exe -ErrorAction SilentlyContinue
    if (-not $wg) { return @{ Ok=$false; Exe=''; Error='winget nicht gefunden' } }
    & $wg.Source install --id Ookla.Speedtest.CLI --accept-package-agreements --accept-source-agreements -h --silent 2>&1 | Out-Null
    $exe = Get-SysPilotSpeedtestCli
    return @{ Ok=[bool]$exe; Exe=$exe; Error=$(if (-not $exe) { 'Installation fehlgeschlagen' } else { '' }) }
}

function Invoke-SysPilotOpalSpeedtest {
    <# Speedtest durch den Opal-Tunnel: misst den kompletten Pfad
       LAN -> Opal -> VPN-Tunnel -> Internet statt nur der direkten
       WLAN-Route. Dazu wird temporär die Interface-Metrik des
       Opal-Zugangs (Route zu <Opal-IP>) auf 10 gesetzt und die
       übrigen Default-Route-Interfaces auf 50 — IMMER in finally
       zurückgesetzt. Braucht Admin-Rechte. #>
    param([string]$Router = '')
    $res = @{ Ok=$false; PingMs=$null; DownMbps=$null; UpMbps=$null; Loss=$null; Server=''; Detail='' }
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) { $res.Detail = 'Admin-Rechte noetig (Interface-Metrik)'; return $res }
    if (-not $Router) {
        $auth = Get-SysPilotOpalAuth
        $Router = if ($auth -and $auth.Host) { $auth.Host } else { '192.168.8.1' }
    }
    $routes = @(Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue |
               Where-Object { $_.NextHop -and $_.State -eq 'Alive' })
    if (-not $routes.Count) { $res.Detail = 'Keine Default-Routen gefunden'; return $res }
    $opalRoute = @($routes | Where-Object { $_.NextHop -eq $Router } | Select-Object -First 1)
    if (-not $opalRoute.Count) { $res.Detail = "Keine Route zum Opal ($Router) - Opal-Uplink aktiv?"; return $res }
    $opalIdx = [int]$opalRoute[0].InterfaceIndex
    $others = @($routes | Where-Object { $_.InterfaceIndex -ne $opalIdx } | Select-Object -ExpandProperty InterfaceIndex -Unique)
    $saved = @{}
    try {
        foreach ($i in (@($opalIdx) + $others)) {
            $m = Get-NetIPInterface -InterfaceIndex $i -AddressFamily IPv4 -ErrorAction SilentlyContinue
            if ($m) { $saved[$i] = $m.InterfaceMetric }
        }
        Set-NetIPInterface -InterfaceIndex $opalIdx -InterfaceMetric 10 -ErrorAction Stop
        foreach ($i in $others) { Set-NetIPInterface -InterfaceIndex $i -InterfaceMetric 50 -ErrorAction SilentlyContinue }
        Start-Sleep -Seconds 2
        try {
            $tun = @(Get-SysPilotOpalVpnStatus | Where-Object { $_.enabled }) | Select-Object -First 1
            if ($tun) { $res.Detail = "Tunnel: $($tun.peer_name) (group $($tun.group_id))" }
        } catch {}
        $exe = Get-SysPilotSpeedtestCli
        if (-not $exe) {
            $inst = Install-SysPilotSpeedtest
            $exe = $inst.Exe
            if (-not $exe) { $res.Detail = "speedtest.exe nicht installationsbar ($($inst.Error))"; return $res }
        }
        $json = & $exe --format=json --accept-license --accept-gdpr 2>$null | Out-String
        $j = $json | ConvertFrom-Json
        if ($j.download -and $j.upload) {
            $res.Ok = $true
            $res.DownMbps = [math]::Round($j.download.bandwidth * 8 / 1e6, 2)
            $res.UpMbps = [math]::Round($j.upload.bandwidth * 8 / 1e6, 2)
            $res.PingMs = [math]::Round($j.ping.latency, 1)
            $res.Loss = [math]::Round($j.packetLoss, 2)
            if ($j.server) { $res.Server = "$($j.server.name) - $($j.server.sponsor) ($($j.server.country))" }
        } else { $res.Detail = 'speedtest lieferte kein JSON' }
    } catch { $res.Detail = "Fehler: $($_.Exception.Message)" }
    finally {
        foreach ($k in $saved.Keys) {
            try { Set-NetIPInterface -InterfaceIndex $k -InterfaceMetric $saved[$k] -ErrorAction SilentlyContinue } catch {}
        }
    }
    return $res
}

function Show-SysPilotVpnDealsInfo {
    <# Aktuelle guenstige VPN-Deals auf StackSocial (Stand 11/2026 -
       Preise/Angebote aendern sich, Link zeigt Live-Auswahl). #>
    Write-Host ''
    Write-Host '  === VPN-DEALS (StackSocial, Stand 11/2026) ===' -ForegroundColor Cyan
    $rows = @(
        @{ Name='FastestVPN Lifetime (10 Geraete)';  Price='~25 USD einmalig (statt 360 USD/10J)'; Note='LIFETIME - giunstigster echter Deal; OpenVPN-Configs im Account.' },
        @{ Name='BelkaVPN Lifetime';                  Price='~40 USD einmalig (statt 719 USD)';      Note='LIFETIME, viele Server; menos bekannt,Bewertungen pruefen.' },
        @{ Name='AdGuard VPN/Lifetime';               Price='~11-40 USD';                            Note='Lifetime/Guenstig, Adblock inklusive; Serverzahl kleiner.' },
        @{ Name='Surfshark 3-Jahre';                  Price='~84 USD (~2,30 USD/Monat)';             Note='Top-Provider, unbegrenzt Geraete, UK/US/80+ Laender; nur NEW-User.' },
        @{ Name='NordVPN 2-Jahre';                    Price='~89 USD (~3,70 USD/Monat)';             Note='Marktfuehrer, OpenVPN + Threat Protection; nur NEW-User.' },
        @{ Name='Seed4.Me Lifetime';                  Price='~120 USD einmalig';                     Note='LIFETIME, viele Laender; nur wenntrusted noetig.' }
    )
    foreach ($r in $rows) {
        Write-Host "  $($r.Name)" -ForegroundColor Green
        Write-Host "    $($r.Price)" -ForegroundColor White
        Write-Host "    $($r.Note)" -ForegroundColor DarkGray
    }
    Write-Host ''
    Write-Host '  StackSocial VPN-Uebersicht: stacksocial.com/collections/digital-security-vpns-2' -ForegroundColor Cyan
    Write-Host '  Tipp: Lifetime-Deals = einmalig zahlen,yearslang nutzen. OpenVPN-Config laedt man' -ForegroundColor DarkGray
    Write-Host '  nach dem Kauf im Provider-Account (OpenVPN-Section) herunter.' -ForegroundColor DarkGray
    Read-SysPilotChoice 'Weiter mit Enter' | Out-Null
}

function Show-SysPilotOpenVpnMenu {
    <# OpenVPN-Client-Menue: Install, Profile, Connect/Disconnect,
       Log. Braucht .ovpn vom Provider-Account + Login-Daten. #>
    while ($true) {
        $exe = Get-SysPilotOpenVpnExe
        $tun = Get-SysPilotOpenVpnTunnelState
        $tRunning = $false
        if ($tun -and $tun.Pid) { $tRunning = [bool](Get-Process -Id ([int]$tun.Pid) -ErrorAction SilentlyContinue) }
        Write-Host ''
        Write-Host '  === OPENVPN-CLIENT (Community 2.7) ===' -ForegroundColor Cyan
        Write-Host ("  openvpn.exe: {0} | Tunnel: {1} {2}" -f $(if($exe){'installiert'}else{'FEHLT'}), $(if($tRunning){"LAEUFT ($($tun.Name))"}else{'getrennt'}), $(if(-not (Test-SysPilotAdmin)){'| ACHTUNG: kein Admin'}else{''})) -ForegroundColor $(if($exe -and $tRunning){'Green'}else{'Yellow'})
        $profs = @(Get-SysPilotOpenVpnProfiles)
        Write-Host "  Profile (.ovpn): $($profs.Count) gefunden" -ForegroundColor DarkGray
        $items = @()
        if (-not $exe) { $items += @{ Label='OpenVPN installieren (winget)'; Color='Green'; Tag='install' } }
        if ($exe) {
            $items += @{ Label='Profile importieren (.ovpn vom Provider-Account)'; Color='Cyan'; Tag='import' }
            if ($tRunning) { $items += @{ Label="Tunnel trennen ($($tun.Name))"; Color='Red'; Tag='stop' } }
            elseif ($profs.Count) {
                $items += @{ Label='Tunnel verbinden (Profil + Login waehlen)'; Color='Green'; Tag='conn' }
            } else { $items += @{ Label='(kein .ovpn-Profil - erst eines importieren)'; Color='DarkGray'; Tag=$null } }
            $items += @{ Label='Tunnel-Log anzeigen'; Color='DarkGray'; Tag='log' }
            $items += @{ Label='Profil-Tuning: stabile Variante (MTU/MSS/DNS-Fix bei Abbruechen)'; Color='Yellow'; Tag='tune' }
            if (Get-SysPilotOpenVpnCreds) { $items += @{ Label='Gespeicherte Zugangsdaten loeschen'; Color='DarkYellow'; Tag='cred-del' } }
        }
        $items += @{ Label='Batch-Tuning: Ordner stable machen (.ovpn + WireGuard .conf, Ordner oder Originale ersetzen)'; Color='Yellow'; Tag='batch' }
        $items += @{ Label='Opal-Watchdog: Router-VPN automatisch reparieren (TCP-Fallback + Config-Rotation)'; Color='Magenta'; Tag='opalwd' }
        $items += @{ Label='VPNBook-Passwort aktualisieren (Opal, scraped von vpnbook.com - rotiert ~woechentlich)'; Color='Cyan'; Tag='vbpw' }
        $items += @{ Label='Zurueck'; Color='DarkGray'; Tag='back' }
        $sel = Show-SysPilotArrowMenu -Items $items -Title 'OpenVPN' -Footer 'Pfeile + Enter, Esc = zurueck'
        if ($null -eq $sel -or $sel -eq 'back') { return }
        switch ($sel) {
            'install' {
                $r = Install-SysPilotOpenVpn
                if ($r.Ok) { Write-Host '  [OK] OpenVPN installiert.' -ForegroundColor Green } else { Write-Host "  [FAIL] $($r.Error)" -ForegroundColor Red }
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            'import' {
                $p = Read-SysPilotChoice 'Pfad zur .ovpn-Datei (Provider-Download-Ordner)'
                if ($p -and (Test-Path $p)) {
                    $dest = Join-Path (Get-SysPilotOpenVpnProfileDir) ([IO.Path]::GetFileName($p))
                    Copy-Item $p $dest -Force
                    Write-Host "  [OK] Profil importiert: $dest" -ForegroundColor Green
                } else { Write-Host '  Datei nicht gefunden.' -ForegroundColor Red }
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            'conn' {
                $profs = @(Get-SysPilotOpenVpnProfiles)
                $mi = @($profs | ForEach-Object { @{ Label="$($_.Name) [$($_.Source -replace [regex]::Escape($env:USERPROFILE),'~')]"; Color='White'; Tag=$_.Path } }) + @{ Label='Abbrechen'; Color='DarkGray'; Tag=$null }
                $pp = Show-SysPilotArrowMenu -Items $mi -Title 'VPN-Standort (.ovpn)' -Footer 'Enter = Profil'
                if (-not $pp) { continue }
                # Pre-Flight: ohne Internet waere ein Connect sinnlos -
                # kurz warten (Hotspot-Aussetzer), dann abbrechen.
                if (Get-Command Test-SysPilotInternet -ErrorAction SilentlyContinue) {
                    if (-not (Test-SysPilotInternet)) {
                        Write-Host '  [!] Keine Internetverbindung - warte kurz auf Wiederkehr ...' -ForegroundColor Yellow
                        if (Get-Command Wait-SysPilotInternet -ErrorAction SilentlyContinue) {
                            [void](Wait-SysPilotInternet -MaxSec 25 -PollSec 4 -Label 'VPN-Connect')
                        }
                        $script:_netOkCache = $null
                        if (-not (Test-SysPilotInternet)) {
                            Write-Host '  [FAIL] Immer noch offline - Connect abgebrochen. Netz pruefen (WLAN/Hotspot).' -ForegroundColor Red
                            Read-SysPilotChoice 'Weiter' | Out-Null
                            continue
                        }
                    }
                }
                $user = $null; $pass = $null; $wantSave = $false
                $creds = Get-SysPilotOpenVpnCreds
                $useSaved = $false
                if ($creds -and $creds.User -and $creds.Pass) {
                    $yn = Read-SysPilotChoice "Gespeicherte Zugangsdaten ($($creds.UserName)) nutzen? (Enter = ja, 'n' = neu eingeben)"
                    $useSaved = ("$yn".Trim() -ne 'n')
                }
                if ($useSaved) { $user = $creds.User; $pass = $creds.Pass }
                else {
                    $user = Read-SysPilotChoice 'OpenVPN-Username (Provider-Account)'
                    $pass = Read-SysPilotChoice 'OpenVPN-Passwort'
                    if (-not $user -or -not $pass) { Write-Host '  Abgebrochen.' -ForegroundColor Yellow; continue }
                    $sv = Read-SysPilotChoice "Zugangsdaten speichern (DPAPI, nur dein Konto - enables 'vpn-connect')? (Enter = ja, 'n' = nein)"
                    $wantSave = ("$sv".Trim() -ne 'n')
                }
                # Referenz-IP VOR dem Connect (direkte Leitung), um nach
                # ~25s zu erkennen ob der Tunnel wirklich Traffic zieht.
                $ipBefore = $null
                if (Get-Command Get-SysPilotPublicIpInfo -ErrorAction SilentlyContinue) {
                    try { $ipBefore = (Get-SysPilotPublicIpInfo).query } catch {}
                }
                $r = Start-SysPilotOpenVpnTunnel -ProfilePath $pp -User $user -Pass $pass
                if ($r.Ok) {
                    Write-Host "  [OK] Tunnel startet: $($r.Name)" -ForegroundColor Green
                    Write-Host '  Initialisierung laeuft ~10-30s - Status oben pruefen, IP-Check im VPN-Menue.' -ForegroundColor DarkGray
                    Write-Host "  Log: $($r.Log)" -ForegroundColor DarkGray
                    # Post-Check: oeffentliche IP vergleichen - unveraendert
                    # = Tunnel zieht keinen Traffic (Auth-Fehler, Provider
                    # down, oder Netz blockiert VPN-Ports).
                    Start-Sleep -Seconds 25
                    $t2 = Get-SysPilotOpenVpnTunnelState
                    if ($t2 -and $t2.Pid -and (Get-Process -Id ([int]$t2.Pid) -ErrorAction SilentlyContinue)) {
                        try {
                            $ipAfter = (Get-SysPilotPublicIpInfo).query
                            if ($ipBefore -and $ipAfter -and $ipAfter -eq $ipBefore) {
                                Write-Host "  [!] Tunnel-Prozess laeuft, aber oeffentliche IP unveraendert ($ipAfter)." -ForegroundColor Yellow
                                Write-Host '      -> Auth fehlgeschlagen? Provider-Server down? Oder Netz blockiert VPN-Ports (z.B. Freifunk-Knoten).' -ForegroundColor Yellow
                                Write-Host '      -> Log pruefen: VPN-Provider > OpenVPN-Tunnel > Log' -ForegroundColor DarkGray
                            } elseif ($ipAfter) {
                                Write-Host "  [OK] Neue oeffentliche IP: $ipAfter - VPN aktiv." -ForegroundColor Green
                            }
                        } catch {}
                    } else {
                        Write-Host '  [!] Tunnel-Prozess nicht mehr aktiv - Connect fehlgeschlagen. Log pruefen.' -ForegroundColor Red
                    }
                    if ($wantSave) {
                        $pn = [IO.Path]::GetFileNameWithoutExtension($pp)
                        [void](Save-SysPilotOpenVpnCreds -User $user -Pass $pass -Profile $pp -ProfileName $pn)
                        Write-Host "  Zugangsdaten gespeichert (DPAPI) - Herbert kann jetzt 'vpn-connect'." -ForegroundColor Green
                    }
                } else { Write-Host "  [FAIL] $($r.Error)" -ForegroundColor Red }
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            'stop' {
                $r = Stop-SysPilotOpenVpnTunnel
                if ($r.Ok) { Write-Host '  [OK] Tunnel getrennt.' -ForegroundColor Green } else { Write-Host "  [FAIL] $($r.Error)" -ForegroundColor Red }
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            'log' {
                $tun2 = Get-SysPilotOpenVpnTunnelState
                $lf = if ($tun2 -and $tun2.Log) { $tun2.Log } else { (Get-ChildItem $env:TEMP -Filter 'syspilot-openvpn-*.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName }
                if ($lf -and (Test-Path $lf)) {
                    Write-Host "`n--- $lf ---" -ForegroundColor DarkGray
                    Get-Content $lf -Tail 15 | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray }
                } else { Write-Host '  Kein Log vorhanden.' -ForegroundColor DarkGray }
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            'cred-del' {
                Remove-SysPilotOpenVpnCreds | Out-Null
                Write-Host '  Zugangsdaten geloescht.' -ForegroundColor Green
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            'tune' {
                $profs = @(Get-SysPilotOpenVpnProfiles)
                if (-not $profs.Count) { Write-Host '  Keine .ovpn-Profile gefunden.' -ForegroundColor Yellow; Read-SysPilotChoice 'Weiter' | Out-Null; continue }
                $mi = @($profs | ForEach-Object { @{ Label="$($_.Name) [$($_.Source -replace [regex]::Escape($env:USERPROFILE),'~')]"; Color='White'; Tag=$_.Path } }) + @{ Label='Abbrechen'; Color='DarkGray'; Tag=$null }
                $pp = Show-SysPilotArrowMenu -Items $mi -Title 'Profil zum Tunen' -Footer 'Enter = Profil'
                if (-not $pp) { continue }
                Write-Host ''
                Write-Host '  MTU senken hilft bei fragmentierten/abgebrochenen Paketen' -ForegroundColor DarkGray
                Write-Host '  (klassisch auf instabilen Strecken/Freifunk+VPN). Standard 1400.' -ForegroundColor DarkGray
                $mtuIn = Read-SysPilotChoice 'MTU (Enter = 1400, z.B. 1280 bei extremen Problemen)'
                $mtu = 1400; if ("$mtuIn".Trim() -match '^\d+$') { $mtu = [int]$mtuIn }
                $tcpIn = Read-SysPilotChoice "TCP statt UDP? (langsamer, stabiler - NUR wenn Provider TCP-Server hat; Enter = nein, 'j' = ja)"
                $useTcp = ("$tcpIn".Trim() -match '^(j|ja|y|yes)$')
                if ($useTcp) { Write-Host '  ACHTUNG: TCP nur wenn der Provider TCP-Listener anbietet!' -ForegroundColor Yellow }
                $r = New-SysPilotOpenVpnStableProfile -ProfilePath $pp -Mtu $mtu -Tcp:$useTcp
                if ($r.Ok) {
                    Write-Host "  [OK] Stabile Variante: $($r.Path)" -ForegroundColor Green
                    Write-Host '  -> bei Verbinden dieses Profil waehlen (endet auf -stable). TCP-Variante nur mit Provider-TCP-Server.' -ForegroundColor DarkGray
                } else { Write-Host "  [FAIL] $($r.Error)" -ForegroundColor Red }
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            'batch' {
                $def = 'C:\Users\haber\OneDrive\Downsuck\belkavpn'
                $alt = "$env:USERPROFILE\OpenVPN\config"
                $hint = if (Test-Path $def) { " (Enter = $def)" } elseif (Test-Path $alt) { " (Enter = $alt - OpenVPN-GUI-Profile)" } else { '' }
                $folder = Read-SysPilotChoice "Ordner mit .ovpn/.conf Profilen$hint"
                if (-not $folder -or -not "$folder".Trim()) { $folder = $(if(Test-Path $def){$def}else{$alt}) }
                $folder = "$folder".Trim().Trim('"')
                if (-not (Test-Path $folder)) { Write-Host "  Ordner nicht gefunden: $folder" -ForegroundColor Red; Read-SysPilotChoice 'Weiter' | Out-Null; continue }
                $cntO = @(Get-ChildItem $folder -Recurse -Filter '*.ovpn' -File -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notlike '*\stable\*' }).Count
                $cntW = @(Get-ChildItem $folder -Recurse -Filter '*.conf' -File -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notlike '*\stable\*' -and ((Get-Content $_.FullName -TotalCount 15 -ErrorAction SilentlyContinue) -match 'PrivateKey') }).Count
                if (-not $cntO -and -not $cntW) { Write-Host "  Keine .ovpn/WireGuard-Profile in $folder" -ForegroundColor Yellow; Read-SysPilotChoice 'Weiter' | Out-Null; continue }
                Write-Host "  Gefunden: $cntO .ovpn + $cntW WireGuard-Configs" -ForegroundColor Cyan
                Write-Host '  Modus: Enter = stable-Ordner erstellen | "e" = Originale direkt ersetzen (.orig-Backup)' -ForegroundColor DarkGray
                $modeIn = Read-SysPilotChoice 'Modus'
                $inPlace = ("$modeIn".Trim() -match '^(e|ersetzen|inplace)$')
                if ($inPlace) { Write-Host '  Originale werden ueberschrieben - .orig-Backups werden angelegt.' -ForegroundColor Yellow }
                $r = Convert-SysPilotVpnProfilesStable -Folder $folder -InPlace:$inPlace
                if ($inPlace) {
                    Write-Host "  [OK] $($r.Ovpn) .ovpn + $($r.Wg) .conf IN-PLACE stabilisiert ($folder)" -ForegroundColor Green
                    Write-Host '  Backups: <name>.orig liegen daneben - loeschen sobald alles stabil laeuft.' -ForegroundColor DarkGray
                } else {
                    Write-Host "  [OK] $($r.Ovpn) OpenVPN + $($r.Wg) WireGuard stable -> $folder\stable\" -ForegroundColor Green
                    Write-Host '  In OpenVPN Connect / WireGuard die Dateien aus dem stable-Ordner importieren.' -ForegroundColor DarkGray
                }
                if ($r.Errors.Count) { $r.Errors | Select-Object -First 5 | ForEach-Object { Write-Host "    ! $_" -ForegroundColor DarkYellow } }
                Write-Host '  HINWEIS WireGuard-App: Tunnel-Configs dort sind DPAPI-verschluesselt - einmalig stable-.conf importieren.' -ForegroundColor DarkYellow
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            'opalwd' {
                if (-not (Get-SysPilotOpalAuth)) {
                    Write-Host '  Ersteinrichtung Opal-Zugang (wird DPAPI-verschluesselt gespeichert)' -ForegroundColor Cyan
                    $hIn = Read-SysPilotChoice 'Opal-Adresse (Enter = 192.168.8.1)'
                    $uIn = Read-SysPilotChoice 'Opal-User (Enter = root)'
                    $pIn = Read-SysPilotChoice 'Opal-Passwort'
                    if (-not $pIn) { Write-Host '  Abgebrochen.' -ForegroundColor Yellow; continue }
                    [void](Save-SysPilotOpalAuth -Host ($(if($hIn){"$hIn".Trim()}else{'192.168.8.1'})) -User ($(if($uIn){"$uIn".Trim()}else{'root'})) -Pass "$pIn")
                    Write-Host '  Zugang gespeichert.' -ForegroundColor Green
                }
                Write-Host '  Watchdog laeuft - prueft alle 45s ob der Tunnel Daten zieht.' -ForegroundColor Cyan
                Write-Host '  Bei Block (z.B. Freifunk filtert VPN-UDP) rotiert er automatisch: erst' -ForegroundColor DarkGray
                Write-Host '  TCP-Configs (Port 443 kommt fast immer durch), dann UDP. Nach erschoepfter' -ForegroundColor DarkGray
                Write-Host '  Rotation versucht er einmal das VPNBook-Passwort zu erneuern ( scraped' -ForegroundColor DarkGray
                Write-Host '  live von vpnbook.com). Esc = beenden.' -ForegroundColor DarkGray
                $r = Watch-SysPilotOpalVpnFailover -IntervalSec 45 -GraceSec 100 -MaxRotations 12
                Write-Host "  [$((Get-Date).ToString('HH:mm:ss'))] $($r.Action) - $($r.Detail)" -ForegroundColor DarkGray
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            'vbpw' {
                if (-not (Get-SysPilotOpalAuth)) {
                    Write-Host '  Kein Opal-Zugang konfiguriert - erst Opal-Watchdog einrichten.' -ForegroundColor Yellow
                    Read-SysPilotChoice 'Weiter' | Out-Null; continue
                }
                Write-Host '  Lade aktuelles VPNBook-Passwort von vpnbook.com ...' -ForegroundColor Cyan
                $r = Update-SysPilotOpalVpnBookAuth -Reconnect
                if ($r.Ok) {
                    Write-Host "  [OK] $($r.Group) aktualisiert (User $($r.User))" -ForegroundColor Green
                    if ($r.Reconnect) { Write-Host '  Tunnel wird neu verbunden - neue Creds greifen.' -ForegroundColor DarkGray }
                } else { Write-Host "  [FAIL] $($r.Error)" -ForegroundColor Red }
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
        }
    }
}

# =====================================================================
# D) cloudflared-Tunnel
# =====================================================================

function Get-SysPilotCfTunnels {
    <# Listet vorhandene named tunnels (cloudflared tunnel list). #>
    $cf = Get-SysPilotCloudflaredExe
    if (-not $cf) { return @() }
    $out = & $cf tunnel list 2>&1 | Out-String
    $tunnels = @()
    foreach ($line in ($out -split "`r?`n")) {
        if ($line -match '^\s*([0-9a-f\-]{36})\s+(\S+)\s+(\d{4}-\d{2}-\d{2})') {
            $tunnels += [pscustomobject]@{ Id=$Matches[1]; Name=$Matches[2]; Created=$Matches[3] }
        }
    }
    return $tunnels
}

function Start-SysPilotCfQuickTunnel {
    <# Quick-Tunnel: oeffentliche trycloudflare-URL auf lokalen Port.
       Startet cloudflared als Hintergrundprozess, wartet auf die URL.
       Rueckgabe: @{Ok;Url;Process} - Prozess laeuft bis SysPilot endet. #>
    param([int]$LocalPort = 8080, [int]$WaitSec = 30)
    $res = @{ Ok=$false; Url=''; Process=$null; Error='' }
    $cf = Get-SysPilotCloudflaredExe
    if (-not $cf) { $res.Error = 'cloudflared nicht gefunden'; return $res }
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $cf
    $psi.Arguments = "tunnel --url http://localhost:$LocalPort --no-autoupdate"
    $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
    $proc = New-Object Diagnostics.Process
    $proc.StartInfo = $psi
    try { [void]$proc.Start() } catch { $res.Error = "Start: $($_.Exception.Message)"; return $res }
    $sb = New-Object Text.StringBuilder
    $deadline = (Get-Date).AddSeconds($WaitSec)
    try {
        while ((Get-Date) -lt $deadline -and -not $proc.HasExited) {
            # stdout+stderr non-blocking auslesen
            while ($proc.StandardOutput.Peek() -ge 0) { [void]$sb.Append([char]$proc.StandardOutput.Read()) }
            while ($proc.StandardError.Peek() -ge 0) { [void]$sb.Append([char]$proc.StandardError.Read()) }
            $txt = $sb.ToString()
            if ($txt -match '(https://[a-z0-9\-]+\.trycloudflare\.com)') {
                $res.Ok = $true; $res.Url = $Matches[1]; $res.Process = $proc
                return $res
            }
            Start-Sleep -Milliseconds 300
        }
        $res.Error = 'Keine trycloudflare-URL in ' + $WaitSec + 's erhalten'
        try { $proc.Kill() } catch {}
    } catch { $res.Error = $_.Exception.Message; try { $proc.Kill() } catch {} }
    return $res
}

function Show-SysPilotCfTunnelMenu {
    <# Tunnel-Menue: Uebersicht, Quick-Tunnel, Named-Tunnel, Loeschen. #>
    while ($true) {
        $cf = Get-SysPilotCloudflaredExe
        Write-Host ''
        Write-Host '  === CLOUDFLARED TUNNEL ===' -ForegroundColor Cyan
        if (-not $cf) { Write-Host '  cloudflared nicht installiert.' -ForegroundColor Yellow }
        else {
            $t = Get-SysPilotCfTunnels
            Write-Host "  Installiert: ja | Named Tunnels: $($t.Count)" -ForegroundColor Green
            foreach ($x in $t) { Write-Host "    - $($x.Name) ($($x.Id.Substring(0,8))...) erstellt $($x.Created)" -ForegroundColor DarkGray }
            $q = Get-Process cloudflared -ErrorAction SilentlyContinue
            if ($q) { Write-Host "  Quick-Tunnel-Prozess laeuft (PID $($q[0].Id))" -ForegroundColor DarkCyan }
        }
        $items = @()
        if (-not $cf) {
            $items += @{ Label='cloudflared installieren (winget)'; Color='Green'; Tag='install' }
        } else {
            $items += @{ Label='Tunnel-Uebersicht (cloudflared tunnel list)'; Color='White'; Tag='list' }
            $items += @{ Label='Quick-Tunnel starten (lokaler Port -> oeffentliche URL)'; Color='Green'; Tag='quick' }
            if (Get-Command Show-SysPilotCfNamedTunnel -ErrorAction SilentlyContinue) {
                $items += @{ Label='Named Tunnel einrichten (gefuehrtes Setup, fester Hostname)'; Color='Green'; Tag='named' }
            }
            $items += @{ Label='Tunnel loeschen'; Color='Red'; Tag='del' }
        }
        $items += @{ Label='Zurueck'; Color='DarkGray'; Tag='back' }
        $sel = Show-SysPilotArrowMenu -Items $items -Title 'Tunnel-Menue' -Footer 'Pfeile + Enter, Esc = zurueck'
        if ($null -eq $sel -or $sel -eq 'back') { return }
        switch ($sel) {
            'install' {
                $r = Install-SysPilotCloudflared
                if ($r.Ok) { Write-Host '  [OK] cloudflared installiert.' -ForegroundColor Green } else { Write-Host "  [FAIL] $($r.Error)" -ForegroundColor Red }
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            'list' {
                $cf = Get-SysPilotCloudflaredExe
                Write-Host ''
                & $cf tunnel list 2>&1 | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray }
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            'quick' {
                $port = Read-SysPilotInput 'Lokaler Port (z.B. 8080)' '8080'
                $pi = 0; if (-not [int]::TryParse($port, [ref]$pi) -or $pi -lt 1 -or $pi -gt 65535) { Write-Host '  Uungueltiger Port.' -ForegroundColor Red; Read-SysPilotChoice 'Weiter' | Out-Null; continue }
                Write-Host "  Starte Quick-Tunnel auf Port $pi ..." -ForegroundColor Cyan
                $r = Start-SysPilotCfQuickTunnel -LocalPort $pi -WaitSec 40
                if ($r.Ok) {
                    Write-Host ''
                    Write-Host "  [OK] Oeffentliche URL: $($r.Url)" -ForegroundColor Green
                    Write-Host "  Leitet auf http://localhost:$pi um. Laeuft bis SysPilot beendet wird." -ForegroundColor DarkGray
                } else { Write-Host "  [FAIL] $($r.Error)" -ForegroundColor Red }
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            'named' {
                if (Get-Command Show-SysPilotCfNamedTunnel -ErrorAction SilentlyContinue) {
                    try { Show-SysPilotCfNamedTunnel } catch { Write-Host "  [FAIL] $($_.Exception.Message)" -ForegroundColor Red }
                }
            }
            'del' {
                $cf = Get-SysPilotCloudflaredExe
                $t = @(Get-SysPilotCfTunnels)
                if ($t.Count -eq 0) { Write-Host '  Keine Tunnels vorhanden.' -ForegroundColor DarkGray; Read-SysPilotChoice 'Weiter' | Out-Null; continue }
                $names = @($t | ForEach-Object { $_.Name })
                Write-Host '  Verfuegbare Tunnels:' -ForegroundColor Cyan
                for ($i=0; $i -lt $names.Count; $i++) { Write-Host "    $($i+1). $($names[$i])" -ForegroundColor White }
                $pick = Read-SysPilotInput "Nummer waehlen (1-$($names.Count))"
                $pi = 0
                if ([int]::TryParse($pick, [ref]$pi) -and $pi -ge 1 -and $pi -le $names.Count) {
                    $tn = $names[$pi-1]
                    if (Confirm-SysPilot "Tunnel '$tn' wirklich loeschen? (DNS-Eintrag ggf. separat im CF-Dashboard entfernen)") {
                        & $cf tunnel cleanup $tn 2>&1 | Out-Null
                        & $cf tunnel delete -f $tn 2>&1 | ForEach-Object { Write-Host "  $_" -ForegroundColor DarkGray }
                        Write-Host "  [OK] Tunnel '$tn' geloescht." -ForegroundColor Green
                    }
                }
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
        }
    }
}

# =====================================================================
# Obermenue + CF-Download-Test
# =====================================================================

function Show-SysPilotCfDownloadTest {
    <# Testet eine URL: Probe -> Challenge? -> curl_cffi-Versuch. #>
    $url = Read-SysPilotInput 'URL zum Testen (z.B. CF-geschuetzter Download)'
    if (-not $url) { return }
    Write-Host "  Probe: $url ..." -ForegroundColor Cyan
    $probe = Test-SysPilotCfChallenge -Uri $url
    if ($probe) {
        Write-Host ("  Status: {0} | Challenge: {1} | {2}" -f $probe.Status, $probe.IsChallenge, $probe.Reason) -ForegroundColor DarkGray
        if ($probe.IsChallenge) {
            $inst = Install-SysPilotCurlCffi
            if (-not $inst.Ok) { Write-Host "  [!] curl_cffi nicht installierbar: $($inst.Error)" -ForegroundColor Red; Read-SysPilotChoice 'Weiter' | Out-Null; return }
            if ($inst.Via -ne 'vorhanden') { Write-Host "  [OK] curl_cffi installiert via $($inst.Via)" -ForegroundColor Green }
            $out = Join-Path $env:TEMP ("cf-test-" + [IO.Path]::GetFileName(([Uri]$url).AbsolutePath))
            $r = Invoke-SysPilotCfDownload -Uri $url -OutFile $out -Label 'CF-Test' -TimeoutSec 300
            if ($r.Ok) { Write-Host "  [OK] Download erfolgreich: $($r.Path) ($([math]::Round((Get-Item $r.Path).Length/1MB,2)) MB)" -ForegroundColor Green }
            else { Write-Host "  [FAIL] $($r.Error)" -ForegroundColor Red }
        } else {
            Write-Host '  Keine Challenge - normaler Download (aria2/Segmente) funktioniert vermutlich.' -ForegroundColor Green
        }
    }
    Read-SysPilotChoice 'Weiter' | Out-Null
}

function Show-SysPilotCloudflareMenu {
    <# Obermenue: WARP / Tunnel / CF-Downloads. #>
    while ($true) {
        $warp = Get-SysPilotWarpStatus
        $cf = Get-SysPilotCloudflaredExe
        $ws = Get-SysPilotWindscribeStatus
        Write-Host ''
        Write-Host '  === CLOUDFLARE-/VPN-MANAGER ===' -ForegroundColor Cyan
        Write-Host ("  WARP: {0} | Windscribe: {1} | cloudflared: {2}" -f $(if($warp.Installed){"installiert, $(if($warp.Connected){'VERBUNDEN'}else{'getrennt'})"}else{'nicht installiert'}), $(if($ws.Installed){"installiert, $(if($ws.Running){'laeuft'}else{'aus'})"}else{'nicht installiert'}), $(if($cf){'installiert'}else{'nicht installiert'})) -ForegroundColor DarkGray
        $items = @(
            @{ Label='VPN-Provider (IP-Check, Windscribe UK/US, guenstige Alternativen)'; Color='Green'; Tag='vpn' }
            @{ Label='WARP (1.1.1.1): Status, Install, Connect, Modi'; Color='Green'; Tag='warp' }
            @{ Label='Tunnel: Uebersicht, Quick-Tunnel, Named-Tunnel, Loeschen'; Color='Green'; Tag='tunnel' }
            @{ Label='CF-Download-Test (Challenge erkennen + curl_cffi-Bypass)'; Color='Yellow'; Tag='dltest' }
            @{ Label='curl_cffi installieren (Browser-Impersion fuer CF-Downloads)'; Color='White'; Tag='curlcffi' }
            @{ Label='Zurueck'; Color='DarkGray'; Tag='back' }
        )
        $sel = Show-SysPilotArrowMenu -Items $items -Title 'Cloudflare-Manager' -Footer 'Pfeile + Enter, Esc = zurueck'
        if ($null -eq $sel -or $sel -eq 'back') { return }
        switch ($sel) {
            'vpn'     { Show-SysPilotVpnMenu }
            'warp'    { Show-SysPilotWarpMenu }
            'tunnel'  { Show-SysPilotCfTunnelMenu }
            'dltest'  { Show-SysPilotCfDownloadTest }
            'curlcffi' {
                $r = Install-SysPilotCurlCffi
                if ($r.Ok) { Write-Host "  [OK] curl_cffi ($($r.Via))" -ForegroundColor Green } else { Write-Host "  [FAIL] $($r.Error)" -ForegroundColor Red }
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
        }
    }
}

Export-ModuleMember -Function `
    Get-SysPilotCloudflaredExe, Install-SysPilotCloudflared, `
    Test-SysPilotCfChallenge, Install-SysPilotCurlCffi, Invoke-SysPilotCfDownload, `
    Get-SysPilotWarpCli, Invoke-SysPilotWarpCli, Get-SysPilotWarpStatus, Install-SysPilotWarp, `
    Show-SysPilotWarpMenu, Get-SysPilotCfTunnels, Start-SysPilotCfQuickTunnel, `
    Show-SysPilotCfTunnelMenu, Show-SysPilotCfDownloadTest, Show-SysPilotCloudflareMenu, `
    Get-SysPilotPublicIpInfo, Get-SysPilotWindscribeStatus, Install-SysPilotWindscribe, `
    Show-SysPilotCheapVpnInfo, Show-SysPilotVpnMenu, `
    Get-SysPilotOpenVpnExe, Get-SysPilotOpenVpnProfiles, Install-SysPilotOpenVpn, `
    Get-SysPilotOpenVpnTunnelState, Get-SysPilotOpenVpnExpectedCountry, `
    Start-SysPilotOpenVpnTunnel, Stop-SysPilotOpenVpnTunnel, `
    Save-SysPilotOpenVpnCreds, Get-SysPilotOpenVpnCreds, Remove-SysPilotOpenVpnCreds, `
    Resolve-SysPilotOpenVpnProfile, New-SysPilotOpenVpnStableProfile, `
    New-SysPilotWireGuardStableConfig, Convert-SysPilotVpnProfilesStable, `
    Get-SysPilotOpalAuthFile, Save-SysPilotOpalAuth, Get-SysPilotOpalAuth, `
    Invoke-SysPilotOpalRpc, Get-SysPilotOpalVpnStatus, Get-SysPilotOpalVpnCandidates, `
    Get-SysPilotOpalOvpnGroups, Get-SysPilotVpnBookCredentials, `
    Get-SysPilotOpalWifiConfig, Set-SysPilotOpalWifi, `
    Get-SysPilotOpalTunnelList, Show-SysPilotOpalMenu, `
    Update-SysPilotOpalVpnBookAuth, `
    Get-SysPilotVpnJantitAccountFile, Save-SysPilotVpnJantitAccount, `
    Get-SysPilotVpnJantitAccount, Get-SysPilotVpnJantitStatus, `
    Set-SysPilotOpalVpnPeer, Watch-SysPilotOpalVpnFailover, `
    Show-SysPilotVpnDealsInfo, Show-SysPilotOpenVpnMenu, `
    Get-SysPilotPublicVpnServers, Save-SysPilotPublicVpnFleet, `
    Show-SysPilotPublicVpnFleetMenu, Get-SysPilotSpeedtestCli, `
    Install-SysPilotSpeedtest, Invoke-SysPilotOpalSpeedtest
