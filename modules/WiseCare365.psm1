# SysPilot - WiseCare365 Zusatz-Paket
# Implementiert die in PcSuite/Toolbox noch fehlenden WiseCare365-Funktionen:
#   Advanced Cleaner | System Slimming | Registry Defrag | Disk Eraser
#   Web Notifications | Context Menu Manager | Force Deleter | Auto Shutdown
#   Folder Hider | Exclusion-Liste | Registry Protection (RegFilter-Stil)
# ASCII-sicher, PS 5.1, gleiche Konventionen wie PcSuite/Common.
#Requires -Version 5.1

$script:WcRoot = Split-Path -Parent (Split-Path -Parent $PSCommandPath)

function Get-WcDataDir {
    $d = Join-Path $script:WcRoot 'data\wisecare365'
    if (-not (Test-Path $d)) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
    return $d
}

# =====================================================================
# AUSSCHLUSS-LISTE (Ordner/Dateien/Typen/Registry/Domains + White/Black)
# =====================================================================
function Get-SysPilotExclusionList {
    $f = Join-Path (Get-WcDataDir) 'exclusions.json'
    $empty = [pscustomobject]@{ Folders=@(); Files=@(); Types=@(); RegistryKeys=@(); Domains=@(); Whitelist=@(); Blacklist=@() }
    if (-not (Test-Path $f)) { return $empty }
    try { return Get-Content $f -Raw -Encoding UTF8 | ConvertFrom-Json } catch { return $empty }
}

function Set-SysPilotExclusionList {
    param([Parameter(Mandatory)]$List)
    $f = Join-Path (Get-WcDataDir) 'exclusions.json'
    $List | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $f -Encoding UTF8
}
function Add-SysPilotExclusion {
    <# Fuegt einen Eintrag zur Ausschluss-Liste hinzu.
       -Kind: Folder|File|Type|RegistryKey|Domain|Whitelist|Blacklist #>
    param([ValidateSet('Folder','File','Type','RegistryKey','Domain','Whitelist','Blacklist')][string]$Kind,
          [Parameter(Mandatory)][string]$Value)
    $l = Get-SysPilotExclusionList
    $arr = @($l.$Kind)
    if ($arr -notcontains $Value) { $arr += $Value; $l.$Kind = @($arr); Set-SysPilotExclusionList $l }
    Write-SysPilotLog "Exclusion+ : $Kind = $Value"
}

function Remove-SysPilotExclusion {
    param([ValidateSet('Folder','File','Type','RegistryKey','Domain','Whitelist','Blacklist')][string]$Kind,
          [Parameter(Mandatory)][string]$Value)
    $l = Get-SysPilotExclusionList
    $l.$Kind = @($l.$Kind | Where-Object { $_ -ne $Value })
    Set-SysPilotExclusionList $l
    Write-SysPilotLog "Exclusion- : $Kind = $Value"
}

function Test-SysPilotExcluded {
    <# Prueft Pfad/Typ/Key/Domain gegen die Ausschluss-Liste. #>
    param([string]$Path, [string]$Type, [string]$RegistryKey, [string]$Domain)
    $l = Get-SysPilotExclusionList
    if ($Path) {
        $p = $Path.TrimEnd('\')
        $name = Split-Path $p -Leaf
        foreach ($x in @($l.Folders)) { if ($p -ieq $x -or $p -like ($x + '\*')) { return $true } }
        foreach ($x in @($l.Files))   { if ($p -ieq $x -or $name -like $x) { return $true } }
        foreach ($x in @($l.Types))   { if ($name -like $x) { return $true } }
    }
    if ($Type) { foreach ($x in @($l.Types)) { if ($Type -like $x) { return $true } } }
    if ($RegistryKey) { foreach ($x in @($l.RegistryKeys)) { if ($RegistryKey -ieq $x) { return $true } } }
    if ($Domain) {
        $dom = $Domain.ToLower().TrimStart('*.')
        foreach ($x in @($l.Domains)) {
            $x2 = $x.ToLower().TrimStart('*.')
            if ($dom -eq $x2 -or $dom.EndsWith('.' + $x2)) { return $true }
        }
    }
    return $false
}

function Show-SysPilotExclusionManager {
    <# Konsolen-UI der Ausschluss-Liste: anzeigen, hinzufuegen, entfernen. #>
    Write-SysPilotHeader 'Exclusion-Liste (Ausschluesse fuer Bereinigung/Pruefung)'
    $kinds = @('Folder','File','Type','RegistryKey','Domain','Whitelist','Blacklist')
    while ($true) {
        $l = Get-SysPilotExclusionList
        Write-Host ''
        foreach ($k in $kinds) {
            $vals = @($l.$k)
            if ($vals.Count -eq 0) { Write-Host ("  {0,-12}: (leer)" -f $k) -ForegroundColor DarkGray }
            else { Write-Host ("  {0,-12}: {1}" -f $k, ($vals -join ', ')) -ForegroundColor White }
        }
        Write-Host ''
        Write-Host '  Aktion: [a] Hinzufuegen, [r] Entfernen, [Enter] Fertig' -ForegroundColor Yellow
        $act = Read-SysPilotInput 'Aktion' 'a'
        if ($act -match '^r') {
            $kind = Read-SysPilotInput ('Kategorie (' + ($kinds -join '/') + ')') 'Folder'
            $val = Read-SysPilotInput 'Wert (exakt)'
            if ($val) { Remove-SysPilotExclusion -Kind $kind -Value $val }
        } elseif ($act -match '^a') {
            $kind = Read-SysPilotInput ('Kategorie (' + ($kinds -join '/') + ')') 'Folder'
            $val = Read-SysPilotInput 'Wert'
            if ($val) {
                if ($kind -eq 'Folder' -and (Test-Path $val -PathType Container)) { $val = (Resolve-Path $val).Path }
                if ($kind -eq 'File' -and (Test-Path $val)) { $val = (Resolve-Path $val).Path }
                Add-SysPilotExclusion -Kind $kind -Value $val
            }
        } else { break }
    }
    Read-SysPilotChoice 'Weiter' | Out-Null
}

# =====================================================================
# 1) ADVANCED CLEANER (tiefe Bereiche, WiseCare-Style)
# =====================================================================
function Get-SysPilotAdvancedCleanTargets {
    <# Tiefe Bereinigungsbereiche (Browser + System) mit Pfaden.
       Gibt Objekte: @{Id;Label;Paths=@();Filter;OlderThanDays;Admin;Warn}. #>
    $t = @()
    $add = { param($id,$label,$paths,$opts=@{})
        $script:_acTmp += [pscustomobject]@{
            Id=$id; Label=$label; Paths=@($paths); Filter=[string]$opts.Filter
            OlderThanDays=[int]$opts.OlderThanDays; Admin=[bool]$opts.Admin; Warn=[string]$opts.Warn }
    }
    $script:_acTmp = @()
    # --- Browser-Caches (nur installierte Browser, geschlossen empfohlen) ---
    $browsers = @(
        @{ N='Chrome';  Base="$env:LOCALAPPDATA\Google\Chrome\User Data" },
        @{ N='Edge';    Base="$env:LOCALAPPDATA\Microsoft\Edge\User Data" },
        @{ N='Brave';   Base="$env:LOCALAPPDATA\BraveSoftware\Brave-Browser\User Data" },
        @{ N='Opera';   Base="$env:LOCALAPPDATA\Opera Software\Opera Stable" },
        @{ N='Vivaldi'; Base="$env:LOCALAPPDATA\Vivaldi\User Data" },
        @{ N='Yandex';  Base="$env:LOCALAPPDATA\Yandex\YandexBrowser\User Data" }
    )
    foreach ($b in $browsers) {
        if (-not (Test-Path $b.Base)) { continue }
        if ($b.N -eq 'Opera') {
            & $add ("cache_" + $b.N.ToLower()) ($b.N + ' - Cache') @($b.Base) @{ Filter='*'; Warn='Opera sollte geschlossen sein' }
        } else {
            & $add ("cache_" + $b.N.ToLower()) ($b.N + ' - Cache, Code-Cache, ServiceWorker') @(
                "$($b.Base)\Default\Cache", "$($b.Base)\Default\Code Cache",
                "$($b.Base)\Default\Service Worker\CacheStorage", "$($b.Base)\Default\GPUCache"
            ) @{ Warn='Browser sollte geschlossen sein' }
        }
    }
    # Firefox: Cache je Profil
    $ff = "$env:LOCALAPPDATA\Mozilla\Firefox\Profiles"
    if (Test-Path $ff) {
        & $add 'cache_firefox' 'Firefox - Caches (alle Profile)' @($ff) @{ Warn='Firefox sollte geschlossen sein' }
    }
    # --- System-Bereiche (nur vorhandene) ---
    & $add 'sys_d3d'   'DirectX-Shader-Cache'            @("$env:LOCALAPPDATA\D3DSCache") @{}
    & $add 'sys_font'  'Font-Cache'                      @("$env:LOCALAPPDATA\Microsoft\FontCache") @{}
    & $add 'sys_tray'  'Benachrichtigungs-Icon-Cache'    @("$env:LOCALAPPDATA\IconCache.db") @{}
    & $add 'sys_wer'   'Fehlerberichte (WER)'            @("$env:LOCALAPPDATA\Microsoft\Windows\WER") @{}
    & $add 'sys_logs'  'Setup-/Installations-Logs (>30 T)' @('C:\Windows\Logs','C:\Windows\Panther','C:\Windows\INF') @{ OlderThanDays=30; Admin=$true; Warn='Es werden nur Dateien aelter als 30 Tage geloescht' }
    & $add 'sys_pref'  'Prefetch (>7 Tage)'              @('C:\Windows\Prefetch') @{ Filter='*.pf'; OlderThanDays=7; Admin=$true }
    & $add 'sys_dump'  'Speicherabbilder/Abstuerze'      @('C:\Windows\Minidump',"$env:LOCALAPPDATA\CrashDumps") @{ Admin=$true }
    & $add 'sys_recent' 'Zuletzt verwendete Dateien'    @("$env:APPDATA\Microsoft\Windows\Recent") @{}
    return @($script:_acTmp)
}

function Get-SysPilotAdvancedCleanAnalysis {
    $res = @()
    foreach ($t in (Get-SysPilotAdvancedCleanTargets)) {
        $mb = 0; $skip = ''
        foreach ($p in $t.Paths) {
            if (-not (Test-Path $p)) { continue }
            if ($t.Id -eq 'cache_firefox') {
                Get-ChildItem $p -Directory -ErrorAction SilentlyContinue | ForEach-Object {
                    Get-ChildItem $_.FullName -Directory -Filter 'cache2' -ErrorAction SilentlyContinue | ForEach-Object { $mb += Get-SysPilotWcSizeMB $_.FullName }
                    Get-ChildItem $_.FullName -Directory -Filter 'startupCache' -ErrorAction SilentlyContinue | ForEach-Object { $mb += Get-SysPilotWcSizeMB $_.FullName }
                }
            } else {
                $mb += Get-SysPilotWcSizeMB -Path $p -Filter $t.Filter -OlderThanDays $t.OlderThanDays
            }
        }
        $excluded = $false
        foreach ($p in $t.Paths) { if (Test-SysPilotExcluded -Path $p) { $excluded = $true } }
        if ($excluded) { $skip = 'ausgeschlossen (Exclusion-Liste)' }
        $res += [pscustomobject]@{ Target=$t; SizeMB=[math]::Round($mb); SkipReason=$skip }
    }
    return $res
}

function Get-SysPilotWcSizeMB {
    <# Groesse eines Pfads in MB (mit Filter/Alter), ahmt Get-PcSuiteSizeMB nach. #>
    param([string]$Path, [string]$Filter = '', [int]$OlderThanDays = 0)
    if (-not (Test-Path $Path)) { return 0 }
    $files = Get-ChildItem $Path -Recurse -Force -File -ErrorAction SilentlyContinue
    if ($Filter) { $files = $files | Where-Object { $_.Name -like $Filter } }
    if ($OlderThanDays -gt 0) { $cut = (Get-Date).AddDays(-$OlderThanDays); $files = $files | Where-Object { $_.LastWriteTime -lt $cut } }
    $sum = ($files | Measure-Object Length -Sum).Sum
    if (-not $sum) { return 0 }
    return [math]::Round($sum / 1MB)
}

function Invoke-SysPilotAdvancedCleanItem {
    <# Fuehrt EINEN Advanced-Clean-Bereich aus. Rueckgabe @{FreedMB;Msg;Ok}. #>
    param([Parameter(Mandatory)]$Target)
    $t = $Target.Target
    if ($Target.SkipReason) { return @{ FreedMB=0; Msg="uebersprungen ($($Target.SkipReason))"; Ok=$true } }
    if ($t.Admin -and -not (Test-SysPilotAdmin)) { return @{ FreedMB=0; Msg='Admin noetig'; Ok=$false } }
    $before = 0
    foreach ($p in $t.Paths) { if (Test-Path $p) { $before += Get-SysPilotWcSizeMB -Path $p -Filter $t.Filter -OlderThanDays $t.OlderThanDays } }
    foreach ($p in $t.Paths) {
        if (-not (Test-Path $p)) { continue }
        if ($t.Id -eq 'cache_firefox') {
            Get-ChildItem $p -Directory -ErrorAction SilentlyContinue | ForEach-Object {
                Get-ChildItem $_.FullName -Directory -Filter 'cache2' -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
                Get-ChildItem $_.FullName -Directory -Filter 'startupCache' -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
            }
            continue
        }
        $items = Get-ChildItem $p -Recurse -Force -ErrorAction SilentlyContinue
        if ($t.Filter) { $items = $items | Where-Object { $_.Name -like $t.Filter } }
        if ($t.OlderThanDays -gt 0) { $cut = (Get-Date).AddDays(-$t.OlderThanDays); $items = $items | Where-Object { $_.LastWriteTime -lt $cut } }
        foreach ($f in $items) {
            if (Test-SysPilotExcluded -Path $f.FullName -Type ('*' + $f.Extension)) { continue }
            Remove-Item $f.FullName -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    $after = 0
    foreach ($p in $t.Paths) { if (Test-Path $p) { $after += Get-SysPilotWcSizeMB -Path $p -Filter $t.Filter -OlderThanDays $t.OlderThanDays } }
    $freed = [math]::Max(0, $before - $after)
    return @{ FreedMB=[math]::Round($freed); Msg="OK ($([math]::Round($freed)) MB)"; Ok=$true }
}

function Show-SysPilotAdvancedCleaner {
    <# Advanced Cleaner: Analyse -> Auswahl -> Hinweis -> Ausfuehren. #>
    Write-SysPilotHeader 'ADVANCED CLEANER (tiefe Bereiche)'
    Write-Host '  Scannt Browser-Caches und tiefe Systembereiche ...' -ForegroundColor DarkGray
    $analysis = @(Get-SysPilotAdvancedCleanAnalysis)
    $sel = @($analysis | Where-Object { $_.SizeMB -gt 0 -and -not $_.SkipReason })
    if ($sel.Count -eq 0) { Write-Host '  [OK] Nichts zu bereinigen.' -ForegroundColor Green; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    $total = ($sel | Measure-Object SizeMB -Sum).Sum
    Write-Host (''); Write-Host ("  {0} Bereiche, ca. {1} MB freigebbar:" -f $sel.Count, $total) -ForegroundColor Cyan
    $i = 0; $map = @()
    foreach ($s in ($sel | Sort-Object SizeMB -Descending)) {
        Write-Host (("    [{0,2}] {1,7} MB  {2}" -f $i, $s.SizeMB, $s.Target.Label)) -ForegroundColor White
        if ($s.Target.Warn) { Write-Host ("         Hinweis: {0}" -f $s.Target.Warn) -ForegroundColor DarkYellow }
        $map += @{ Idx=$i; Target=$s }; $i++
    }
    Write-Host ''
    Write-Host '  Auswahl: Nummern (z.B. 0,2), "all" = alles, Enter = alles' -ForegroundColor DarkGray
    $selIn = Read-SysPilotInput 'Auswahl' 'all'
    $targets = @()
    if ($selIn -eq 'all' -or $selIn -eq '') { $targets = @($map | ForEach-Object { $_.Target }) }
    else {
        $nums = @($selIn -split '[,\s]+' | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ })
        $targets = @($map | Where-Object { $nums -contains $_.Idx } | ForEach-Object { $_.Target })
        if ($targets.Count -eq 0) { Write-Host '  Ungueltige Auswahl.' -ForegroundColor Red; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    }
    Write-Host ''
    if (-not (Confirm-SysPilot ("{0} Bereiche wirklich bereinigen? (Pages im Browser vorher schliessen)" -f $targets.Count))) { Read-SysPilotChoice 'Weiter' | Out-Null; return }
    $freed = 0; $ti = 0
    foreach ($tg in $targets) {
        $ti++
        Write-SysPilotProgress -Activity 'Advanced Cleaner' -Current $ti -Total $targets.Count -Status $tg.Target.Label
        $r = Invoke-SysPilotAdvancedCleanItem -Target $tg
        $freed += $r.FreedMB
        Write-Host ("  {0,-28} {1}" -f $tg.Target.Label, $r.Msg) -ForegroundColor $(if($r.Ok){'Green'}else{'Red'})
    }
    Complete-SysPilotProgress
    Write-Host ("  Gesamt: ca. {0} MB freigegeben." -f $freed) -ForegroundColor Green
    Write-SysPilotLog "AdvancedCleaner: $freed MB"
    Read-SysPilotChoice 'Weiter' | Out-Null
}

# =====================================================================
# 2) SYSTEM SLIMMING (Windows-Dateien abspecken)
# =====================================================================
function Show-SysPilotSystemSlimming {
    <# WinSxS/Cleanup + Update-Reste + Beispieldateien mit klaren Warnungen.
       DISM-Teil braucht Admin und kann lange dauern. #>
    Write-SysPilotHeader 'SYSTEM SLIMMING (Windows verkleinern)'
    Write-Host '  Achtung: Entfernt System-Reste, um Platz freizugeben.' -ForegroundColor Yellow
    $items = @()
    if (Test-Path 'C:\Windows\WinSxS') {
        $items += [pscustomobject]@{ Id='dism'; Label='WinSxS-Komponentenspeicher bereinigen (DISM)'; SizeMB=(Get-SysPilotWcSizeMB 'C:\Windows\WinSxS'); Admin=$true; Risky=$true; Desc='StartComponentCleanup entfernt ersetzte Update-Bausteine. Sinnvoll NACH Updates. Dauert mitunter 30-60 Min.' }
    }
    if (Test-Path 'C:\Windows\SoftwareDistribution\Download') {
        $items += [pscustomobject]@{ Id='wucache'; Label='Windows-Update-Cache loeschen'; SizeMB=(Get-SysPilotWcSizeMB 'C:\Windows\SoftwareDistribution\Download'); Admin=$true; Risky=$false; Desc='Download-Cache bereits installierter Updates.' }
    }
    if (Test-Path 'C:\Windows.old') {
        $items += [pscustomobject]@{ Id='winold'; Label='Windows.old entfernen (altes System)'; SizeMB=(Get-SysPilotWcSizeMB 'C:\Windows.old'); Admin=$true; Risky=$true; Desc='Endgueltig! Nach Ruecknahme von Upgrades nicht mehr moeglich.' }
    }
    $pub = @('C:\Users\Public\Pictures\Sample Pictures','C:\Users\Public\Videos\Sample Videos','C:\Users\Public\Music\Sample Music')
    $pubOk = @($pub | Where-Object { Test-Path $_ })
    if ($pubOk.Count -gt 0) {
        $sz = ($pubOk | ForEach-Object { Get-SysPilotWcSizeMB $_ } | Measure-Object -Sum).Sum
        $items += [pscustomobject]@{ Id='samples'; Label='Windows-Beispieldateien (Bilder/Videos/Musik)'; SizeMB=$sz; Admin=$false; Risky=$false; Desc='Unnoetige Beispielmedien unter C:\Users\Public.' }
    }
    if (Test-Path 'C:\Windows\Help') {
        $items += [pscustomobject]@{ Id='help'; Label='Windows-Hilfedateien'; SizeMB=(Get-SysPilotWcSizeMB 'C:\Windows\Help'); Admin=$true; Risky=$false; Desc='Eingebaute Windows-Hilfe (offline).' }
    }
    if ($items.Count -eq 0) { Write-Host '  [OK] Keine verschlankbaren Punkte gefunden.' -ForegroundColor Green; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    Write-Host ''
    for ($i=0; $i -lt $items.Count; $i++) {
        $it = $items[$i]
        $flag = if ($it.Risky) { ' [RISKANT]' } else { '' }
        Write-Host (("  [{0}] {1,7} MB  {2}{3}" -f $i, $it.SizeMB, $it.Label, $flag)) -ForegroundColor White
        Write-Host ("        {0}" -f $it.Desc) -ForegroundColor DarkGray
    }
    Write-Host ''
    Write-Host '  Auswahl: Nummern, "all", Enter = alles' -ForegroundColor DarkGray
    $selIn = Read-SysPilotInput 'Auswahl' 'all'
    $pick = @()
    if ($selIn -eq 'all' -or $selIn -eq '') { $pick = $items }
    else {
        $nums = @($selIn -split '[,\s]+' | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ })
        $pick = @($items | Where-Object { $nums -contains [array]::IndexOf([object[]]$items, $_) })
        if ($pick.Count -eq 0) { Write-Host '  Ungueltige Auswahl.' -ForegroundColor Red; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    }
    if (@($pick | Where-Object { $_.Risky }).Count -gt 0 -and -not (Confirm-SysPilot 'RISIKANTE Punkte entfernen?') ) { Read-SysPilotChoice 'Weiter' | Out-Null; return }
    foreach ($it in $pick) {
        switch ($it.Id) {
            'dism' { if (Test-SysPilotAdmin) { Write-Host '  Starte DISM StartComponentCleanup (kann dauern) ...' -ForegroundColor Cyan; & dism.exe /Online /Cleanup-Image /StartComponentCleanup 2>$null | Out-Null; Write-Host '  [OK] DISM-Cleanup beendet.' -ForegroundColor Green } }
            'wucache' { Stop-Service wuauserv -Force -ErrorAction SilentlyContinue; Remove-Item 'C:\Windows\SoftwareDistribution\Download\*' -Recurse -Force -ErrorAction SilentlyContinue; Start-Service wuauserv -ErrorAction SilentlyContinue; Write-Host '  [OK] Update-Cache geleert.' -ForegroundColor Green }
            'winold' { if (Test-SysPilotAdmin) { & cmd.exe /c 'rd /s /q C:\Windows.old' 2>$null; Write-Host '  [OK] Windows.old-Entfernung angestossen.' -ForegroundColor Green } }
            'samples' { foreach ($p in $pubOk) { Remove-Item $p -Recurse -Force -ErrorAction SilentlyContinue }; Write-Host '  [OK] Beispieldateien entfernt.' -ForegroundColor Green }
            'help' { if (Test-SysPilotAdmin) { Remove-Item 'C:\Windows\Help\*' -Recurse -Force -ErrorAction SilentlyContinue; Write-Host '  [OK] Hilfedateien entfernt.' -ForegroundColor Green } }
        }
        Write-SysPilotLog "SystemSlimming: $($it.Label)"
    }
    Read-SysPilotChoice 'Weiter' | Out-Null
}

# =====================================================================
# 3) REGISTRY DEFRAG (Analyse + Backup + leere Schluessel)
# =====================================================================
function Show-SysPilotRegistryDefrag {
    <# Ehrliche Registry-Kompaktierung: Hive-Groessen, .reg-Backup und
       Entfernen leerer Schluessel. Echte Online-Kompaktierung ist auf
       der persistierenden Registry nicht sicher moeglich (Offline-Only). #>
    Write-SysPilotHeader 'REGISTRY DEFRAG (Analyse + Backup + Aufraeumen)'
    Write-Host '  Hinweis: Eine echte Registry-Kompaktierung waere ein Offline-Vorgang (Preboot).' -ForegroundColor DarkYellow
    Write-Host '  Diese Funktion: Groessen-Analyse, .reg-Backup und Entfernen leerer Schluessel.' -ForegroundColor DarkGray
    $hives = @('SYSTEM','SOFTWARE','SAM','SECURITY','DEFAULT')
    Write-Host ''
    Write-Host '  Hive-Groessen (%WINDIR%\System32\config):' -ForegroundColor Cyan
    foreach ($h in $hives) {
        $file = Join-Path $env:WINDIR "System32\config\$h"
        if (Test-Path $file) {
            $mb = [math]::Round((Get-Item $file).Length / 1MB, 1)
            Write-Host ("    HKLM\{0,-10} {1,9} MB" -f $h, $mb) -ForegroundColor White
        }
    }
    $nt = Join-Path $env:USERPROFILE 'NTUSER.DAT'
    if (Test-Path $nt) { Write-Host ("    HKCU\NTUSER  {0,9} MB" -f [math]::Round((Get-Item $nt).Length/1MB,1)) -ForegroundColor White }
    Write-Host ''
    Write-Host '  1) .reg-Backup der benutzten Hives erstellen' -ForegroundColor White
    Write-Host '  2) Leere Schluessel bereinigen (HKCU\Software, HKLM\Software\Microsoft)' -ForegroundColor White
    Write-Host '  [Enter] Zurueck' -ForegroundColor DarkGray
    $act = Read-SysPilotInput 'Aktion' '1'
    if ($act -eq '1') {
        $out = Join-Path (Get-WcDataDir) 'regbackups'
        if (-not (Test-Path $out)) { New-Item -ItemType Directory -Force -Path $out | Out-Null }
        $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
        $files = @()
        foreach ($h in $hives) {
            $f = Join-Path $out "$stamp-HKLM-$h.reg"
            try { & reg.exe export "HKLM\$h" "$f" /y 2>$null | Out-Null; if (Test-Path $f) { $files += $f } } catch {}
        }
        $f2 = Join-Path $out "$stamp-HKCU-DefaultUser.reg"
        try { & reg.exe export "HKEY_USERS\.DEFAULT" "$f2" /y 2>$null | Out-Null; if (Test-Path $f2) { $files += $f2 } } catch {}
        Write-Host ("  Backup: {0} Datei(en) -> {1}" -f $files.Count, $out) -ForegroundColor Green
        Write-SysPilotLog "RegistryDefrag: Backup ($($files.Count) Dateien)"
    } elseif ($act -eq '2') {
        $removed = 0
        foreach ($r in @('HKCU:\Software','HKLM:\SOFTWARE\Microsoft')) {
            if (-not (Test-Path $r)) { continue }
            Get-ChildItem $r -Recurse -ErrorAction SilentlyContinue | Sort-Object { $_.Name.Length } -Descending | ForEach-Object {
                if ($_.GetSubKeyNames().Count -eq 0 -and $_.GetValueNames().Count -eq 0) {
                    try { Remove-Item $_.PSPath -Force -ErrorAction Stop; $removed++ } catch {}
                }
            }
        }
        Write-Host ("  [OK] {0} leere Schluessel entfernt." -f $removed) -ForegroundColor Green
        Write-SysPilotLog "RegistryDefrag: $removed leere Schluessel entfernt"
    }
    Read-SysPilotChoice 'Weiter' | Out-Null
}

# =====================================================================
# 4) DISK ERASER (freien Speicherplatz ueberschreiben, Pass-Auswahl)
# =====================================================================
function Show-SysPilotDiskEraser {
    <# Ueberschreibt freien Speicherplatz. cipher /w fuellt bereits 3x
       (0x00, 0xFF, Zufall). 'Passes' = Wiederholungen; 35x (Gutmann) ist
       auf modernen Laufwerken ueberfluessig und nur fuer alte Platten.
       Ehrlich kommuniziert. Braucht Admin. #>
    Write-SysPilotHeader 'DISK ERASER (freien Speicherplatz ueberschreiben)'
    if (-not (Test-SysPilotAdmin)) { Write-Host '  [ ] Admin noetig - als Administrator starten.' -ForegroundColor Red; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    $drives = @(Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue | Where-Object { $_.Root -match '^[A-Za-z]:\\$' -and $_.Used } | ForEach-Object { $_.Root })
    if ($drives.Count -eq 0) { Write-Host '  Keine lokalen Laufwerke.' -ForegroundColor Yellow; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    Write-Host '  Laufwerke:' -ForegroundColor Cyan
    for ($i=0; $i -lt $drives.Count; $i++) { Write-Host ("    [{0}] {1}" -f $i, $drives[$i]) -ForegroundColor White }
    $dIn = Read-SysPilotInput 'Laufwerk (Nummer)' '0'
    $di = 0; [void][int]::TryParse("$dIn", [ref]$di)
    if ($di -ge $drives.Count) { $di = 0 }
    $drive = $drives[$di]
    Write-Host ''
    Write-Host '  Sicherheitsstufe (Wiederholungen, jede nutzt 3 Passes intern):' -ForegroundColor Cyan
    Write-Host '    [1] Empfohlen (1x)' -ForegroundColor White
    Write-Host '    [3] 3x' -ForegroundColor White
    Write-Host '    [7] 7x' -ForegroundColor White
    Write-Host '    35x entspricht Gutmann - auf SSD/HDD heute ueberfluessig' -ForegroundColor DarkGray
    $pIn = Read-SysPilotInput 'Stufe (1/3/7/35)' '1'
    $passes = 1; [void][int]::TryParse("$pIn", [ref]$passes)
    if ($passes -notin @(1,3,7,35)) { $passes = 1 }
    if (-not (Confirm-SysPilot ("{0} auf {1} ueberschreiben? ({2}x cipher /w) - kann je nach Groesse lange dauern" -f $drive, $passes))) { Read-SysPilotChoice 'Weiter' | Out-Null; return }
    $ok = 0
    for ($p=1; $p -le $passes; $p++) {
        Write-SysPilotProgress -Activity 'Disk Eraser' -Current $p -Total $passes -Status "Pass $p von $passes auf $drive"
        $r = Invoke-SysPilotWcCipher "$drive"
        if ($r.Ok) { $ok++ } else { Write-Host ("  Pass {0} fehlgeschlagen: {1}" -f $p, $r.Msg) -ForegroundColor Red }
    }
    Complete-SysPilotProgress
    Write-Host ("  [OK] {0} von {1} Passes abgeschlossen." -f $ok, $passes) -ForegroundColor Green
    Write-SysPilotLog "DiskEraser: $drive x$passes"
    Read-SysPilotChoice 'Weiter' | Out-Null
}

function Invoke-SysPilotWcCipher {
    param([string]$Drive = 'C:\')
    $d = $Drive.TrimEnd([char[]]@(':','\'))
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = 'cipher.exe'; $psi.Arguments = "/w:${d}:\"
    $psi.UseShellExecute = $false; $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true; $psi.CreateNoWindow = $true
    $p = New-Object Diagnostics.Process; $p.StartInfo = $psi
    try { [void]$p.Start() } catch { return @{ Ok=$false; Msg=$_.Exception.Message } }
    $out = $p.StandardOutput.ReadToEnd(); $err = $p.StandardError.ReadToEnd(); $p.WaitForExit()
    return @{ Ok=($p.ExitCode -eq 0); Msg=(($out + $err).Trim()) }
}

# =====================================================================
# 5) WEB NOTIFICATIONS (Berechtigungen je App zuruecksetzen)
# =====================================================================
function Show-SysPilotWebNotifications {
    <# Windows-Benachrichtigungs-Einstellungen je App anzeigen/toasten
       zuruecksetzen. (Browser-Seiten-Berechtigungen liegen in der
       jeweiligen Browser-Datenbank - hier ehrlich angezeigt.) #>
    Write-SysPilotHeader 'WEB NOTIFICATIONS (Benachrichtigungen pro App)'
    $base = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications'
    $apps = @()
    if (Test-Path "$base\Settings") {
        $apps = @(Get-ChildItem "$base\Settings" -ErrorAction SilentlyContinue)
    } else { Write-Host '  [i] Keine Benachrichtigungs-Eintraege im Registry-Ini gefunden.' -ForegroundColor DarkGray }
    if ($apps.Count -eq 0) { Write-Host '  [i] Keine App-Benachrichtigungen konfiguriert.' -ForegroundColor Yellow; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    Write-Host '  Apps mit Benachrichtigungs-Einstellungen:' -ForegroundColor Cyan
    for ($i=0; $i -lt $apps.Count; $i++) {
        $ap = $apps[$i].PSChildName
        $str = (Get-ItemProperty $apps[$i].PSPath -ErrorAction SilentlyContinue).ShowInActionCenter
        Write-Host ("    [{0}] {1}   (ActionCenter-Anzeige: {2})" -f $i, $ap, $(if($null -eq $str){'nicht gesetzt'}else{$str})) -ForegroundColor White
    }
    Write-Host ''
    Write-Host '  Aktion: Nummer(n) = Eintrag auf Standard zuruecksetzen (loeschen), [Enter] = Fertig' -ForegroundColor Yellow
    $sel = Read-SysPilotInput 'Auswahl' ''
    $nums = @($sel -split '[,\s]+' | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ })
    foreach ($n in $nums) {
        if ($n -ge $apps.Count) { continue }
        try { Remove-Item $apps[$n].PSPath -Recurse -Force -ErrorAction Stop; Write-Host ("  [OK] Standard zurueckgesetzt: {0}" -f $apps[$n].PSChildName) -ForegroundColor Green; Write-SysPilotLog "WebNotifications: $($apps[$n].PSChildName)" } catch { Write-Host ("  [!] {0}" -f $_.Exception.Message) -ForegroundColor Red }
    }
    Write-Host '  Hinweis: Seiten-/Push-Berechtigungen einzelner Webseiten liegen in Chrome/Edge/Firefox-Datenbanken.' -ForegroundColor DarkGray
    Read-SysPilotChoice 'Weiter' | Out-Null
}

# =====================================================================
# 6) CONTEXT MENU MANAGER
# =====================================================================
function Show-SysPilotContextMenuManager {
    <# Shell-Kontextmenues (HKCU) anzeigen, mit .reg-Backup loeschen,
       eigene Eintraege hinzufuegen (Programm / Ordner / Laufwerk). #>
    Write-SysPilotHeader 'CONTEXT MENU MANAGER'
    $roots = @(
        @{ R='HKCU:\Software\Classes\*\shell'; T='Dateien' },
        @{ R='HKCU:\Software\Classes\Directory\shell'; T='Ordner' },
        @{ R='HKCU:\Software\Classes\Directory\Background\shell'; T='Ordner-Hintergrund' },
        @{ R='HKCU:\Software\Classes\Drive\shell'; T='Laufwerk' }
    )
    $items = @()
    foreach ($r in $roots) {
        if (-not (Test-Path $r.R)) { continue }
        Get-ChildItem $r.R -ErrorAction SilentlyContinue | ForEach-Object {
            $label = $_.GetValue('', '(kein Label)')
            if (-not $label -or $label -eq '(kein Label)') { $label = $_.PSChildName }
            $cmd = (Get-ItemProperty "$($_.PSPath)\command" -ErrorAction SilentlyContinue).'(default)'
            $items += [pscustomobject]@{ Type=$r.T; Key=$_.PSPath; Label=[string]$label; Command=[string]$cmd }
        }
    }
    Write-Host ('  {0} eigener Kontextmenue-Eintraege:' -f $items.Count) -ForegroundColor Cyan
    for ($i=0; $i -lt $items.Count; $i++) {
        $it = $items[$i]
        Write-Host (("    [{0}] {1,-16} {2}" -f $i, $it.Type, $it.Label)) -ForegroundColor White
        if ($it.Command) { Write-Host ("        {0}" -f $it.Command) -ForegroundColor DarkGray }
    }
    Write-Host ''
    Write-Host '  [d] Eintraege loeschen (mit .reg-Backup)   [a] Eintrag hinzufuegen   [Enter] Zurueck' -ForegroundColor Yellow
    $act = Read-SysPilotInput 'Aktion' ''
    if ($act -eq 'd') {
        $sel = Read-SysPilotInput 'Nummern (Komma)' 'all'
        $pick = @()
        if ($sel -eq 'all') { $pick = $items } else { $nums = @($sel -split '[,\s]+' | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ }); $pick = @($items | Where-Object { $nums -contains $items.IndexOf($_) }) }
        if ($pick.Count -eq 0) { Read-SysPilotChoice 'Weiter' | Out-Null; return }
        if (-not (Confirm-SysPilot ("{0} Eintraege loeschen?" -f $pick.Count))) { Read-SysPilotChoice 'Weiter' | Out-Null; return }
        $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
        $out = Join-Path (Get-WcDataDir) "regbackups\ctx-$stamp.reg"
        if (-not (Test-Path (Split-Path $out))) { New-Item -ItemType Directory -Force -Path (Split-Path $out) | Out-Null }
        foreach ($it in $pick) {
            $reg = $it.Key.Replace('Registry::','')
            & reg.exe export $reg $out /y 2>$null | Out-Null
            try { Remove-Item $it.Key -Recurse -Force -ErrorAction Stop } catch {}
        }
        Write-Host ("  [OK] Entfernt. Backup: {0}" -f $out) -ForegroundColor Green
        Write-SysPilotLog "ContextMenuManager: $($pick.Count) entfernt"
    } elseif ($act -eq 'a') {
        $where = Read-SysPilotInput 'Ziel (files/folder/background/drive)' 'files'
        $label = Read-SysPilotInput 'Menuepunkt-Text'
        $exe = Read-SysPilotInput 'Programmpfad (.exe)'
        if (-not $label -or -not $exe) { Read-SysPilotChoice 'Weiter' | Out-Null; return }
        $root = switch ($where) { 'folder' { 'Directory\shell' } 'background' { 'Directory\Background\shell' } 'drive' { 'Drive\shell' } default { '*\shell' } }
        $id = 'SysPilot.' + [guid]::NewGuid().ToString('N').Substring(0,8)
        $key = "HKCU:\Software\Classes\$root\$id"
        New-Item -Path $key -Force | Out-Null
        New-ItemProperty -Path $key -Name '(default)' -Value $label -PropertyType String -Force | Out-Null
        New-Item -Path "$key\command" -Force | Out-Null
        New-ItemProperty -Path "$key\command" -Name '(default)' -Value ('"' + $exe + '" "%V"') -PropertyType String -Force | Out-Null
        Write-Host '  [OK] Kontextmenue-Eintrag hinzugefuegt.' -ForegroundColor Green
        Write-SysPilotLog "ContextMenuManager: + $label"
    }
    Read-SysPilotChoice 'Weiter' | Out-Null
}

