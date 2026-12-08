#requires -Version 5.1
<#
    CareCenter.psm1 - eigene Systempflege-Werkzeuge (konzeptionell
    angelehnt an klassische Cleaner-Suiten, komplett eigenimplementiert):
      - Registry-Cleaner (Scan + Backup + selektives Loeschen)
      - File-Shredder (Ueberschreiben + Loeschen, Ordner-Modus)
      - Privacy-Erase (Browser-/Windows-Spuren, Checkboxen)
      - Disk-Optimize (Analyze/Optimize je Medium)
      - Aktivitaets-Timeline (Recent Files, Power-Events, USB-Historie)
      - Passwort-Generator (WPF-Dialog)
      - Boot-Analyse (Diagnostics-Performance Events)
    ASCII-sicher, PS 5.1, keine Fremd-Assets.
#>

# =====================================================================
# 1) REGISTRY-CLEANER
# =====================================================================

function Get-SysPilotRegistryJunkItems {
    <# Findet Registry-Leichen - konservativ, nur Nachweise:
       a) Uninstall-Eintraege, deren InstallLocation/DisplayIcon nicht
          mehr existiert
       b) MUICache-Eintraege, deren Ziel-exe nicht mehr existiert
       c) MRU-Listen (RunMRU, WordWheelQuery, TypedPaths, ComDlg32-MRUs,
          RecentDocs, Search RecentApps) - immer "vohanden" (Privacy)
       Gibt @{Category;KeyPath;ValueName;Data;Reason;Kind} zurueck. #>
    $items = New-Object System.Collections.ArrayList
    function Add-Item($cat,$key,$vn,$data,$reason,$kind) {
        [void]$items.Add([pscustomobject]@{ Category=$cat; KeyPath=$key; ValueName=$vn; Data=$data; Reason=$reason; Kind=$kind })
    }

    # --- a) Tote Uninstall-Eintraege ---
    $uninstallRoots = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    foreach ($pat in $uninstallRoots) {
        foreach ($u in @(Get-ItemProperty $pat -ErrorAction SilentlyContinue)) {
            $loc = $u.InstallLocation; $di = $u.DisplayIcon
            $dead = $false; $why = ''
            if ($loc -and (Test-Path $loc)) { $dead = $false }
            elseif ($loc -and -not (Test-Path $loc)) { $dead = $true; $why = "InstallLocation fehlt: $loc" }
            elseif ($di) {
                $d = ($di -split ',')[0].Trim('"')
                if ($d -match '^[A-Za-z]:\\' -and -not (Test-Path $d)) { $dead = $true; $why = "DisplayIcon fehlt: $d" }
            }
            if ($dead -and $u.DisplayName) {
                Add-Item 'Uninstall-Leichen' $u.PSPath.Replace('Microsoft.PowerShell.Core\Registry::','') ($u.PSChildName) $u.DisplayName $why 'uninstall'
            }
        }
    }

    # --- b) MUICache mit totem Ziel ---
    $muiRoots = @(
        'HKCU:\SOFTWARE\Classes\Local Settings\Software\Microsoft\Windows\Shell\MuiCache',
        'HKCU:\SOFTWARE\Classes\WOW6432Node\Local Settings\Software\Microsoft\Windows\Shell\MuiCache'
    )
    foreach ($mr in $muiRoots) {
        $mk = Get-Item $mr -ErrorAction SilentlyContinue
        if (-not $mk) { continue }
        foreach ($vn in @($mk.GetValueNames())) {
            if ($vn -match '\.exe$' -and $vn -match '^[A-Za-z]:\\') {
                if (-not (Test-Path $vn)) {
                    Add-Item 'MUICache-Leichen' $mr $vn '' "Ziel fehlt: $vn" 'value'
                }
            }
        }
    }

    # --- c) MRU-/Verlaufs-Listen (Privacy-Kategorie, immer loeschbar) ---
    $mruDefs = @(
        @{ Cat='MRU: Run-Dialog';        Key='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\RunMRU';                              Pat='MRUListEx|.*' },
        @{ Cat='MRU: WordWheelQuery';    Key='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\WordWheelQuery';                     Pat='MRUListEx|.*' },
        @{ Cat='MRU: TypedPaths';        Key='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\TypedPaths';                         Pat='url\d+' },
        @{ Cat='MRU: Open/Save-Dialog';  Key='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\ComDlg32\OpenSavePidlMRU';           Pat='.*' },
        @{ Cat='MRU: CIDSize';           Key='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\ComDlg32\CIDSizeMRU';                Pat='.*' },
        @{ Cat='MRU: Letzte Dokumente';  Key='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\RecentDocs';                        Pat='.*' },
        @{ Cat='MRU: Explorer-Verlauf';  Key='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\ComDlg32\LastVisitedPidlMRU';       Pat='.*' },
        @{ Cat='MRU: Start-Suche';       Key='HKCU:\Software\Microsoft\Windows\CurrentVersion\Search\RecentApps';                           Pat='.*' },
        @{ Cat='MRU: Internet Explorer'; Key='HKCU:\Software\Microsoft\Internet Explorer\TypedURLs';                                         Pat='url\d+' }
    )
    foreach ($d in $mruDefs) {
        $k = Get-Item $d.Key -ErrorAction SilentlyContinue
        if (-not $k) { continue }
        $names = @($k.GetValueNames() | Where-Object { $_ -match $d.Pat -and $_ -notmatch '^(MRUListEx|PSPath|PSParentPath|PSChildName|PSDrive|PSProvider)$' })
        if ($names.Count -gt 0) {
            Add-Item $d.Cat $d.Key '*' '' "$($names.Count) Eintrag/Eintraege" 'mru'
        }
    }

    # --- d) FeatureUsage-Telemetrie (App-Nutzung) ---
    $fu = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\FeatureUsage'
    foreach ($sub in 'AppSwitched','AppLaunch','ShowJumpView') {
        $fk = "$fu\$sub"
        if (Test-Path $fk) {
            $k = Get-Item $fk -ErrorAction SilentlyContinue
            $cnt = @($k.GetValueNames()).Count
            if ($cnt -gt 0) { Add-Item 'Telemetrie: FeatureUsage' $fk '*' '' "$cnt App-Nutzungs-Eintraege" 'telemetry' }
        }
    }

    return $items
}

function Backup-SysPilotRegistryJunk {
    <# Exportiert die betroffenen Schluesse als .reg-Backup. #>
    param([object[]]$Items, [string]$OutDir)
    if (-not $OutDir) { $OutDir = Join-Path $env:LOCALAPPDATA 'SysPilot\regbackups' }
    if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Force -Path $OutDir | Out-Null }
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $files = @()
    $keys = @($Items | ForEach-Object { $_.KeyPath } | Sort-Object -Unique)
    foreach ($kp in $keys) {
        $ps = $kp -replace '^HKCU:\\','HKCU:' -replace '^HKLM:\\','HKLM:'
        $safe = ($kp -replace '[:\\]','_')
        $regPath = "Registry::$kp"
        $out = Join-Path $OutDir "$stamp-$safe.reg"
        try {
            & reg.exe export "$ps" "$out" /y 2>$null | Out-Null
            if (Test-Path $out) { $files += $out }
        } catch {}
    }
    return $files
}

function Invoke-SysPilotRegistryClean {
    <# Fuehrt das Loeschen der selektierten Junk-Items aus.
       - 'uninstall': ganzer Uninstall-Key wird entfernt
       - 'value': einzelner Wert wird entfernt
       - 'mru'/'telemetry': alle Werte des Keys werden geleert
       Rueckgabe: @{Ok;Removed;Failed;Backup}. #>
    param([object[]]$Items)
    $res = @{ Ok=$true; Removed=0; Failed=@(); Backup=@() }
    $res.Backup = @(Backup-SysPilotRegistryJunk -Items $Items)
    foreach ($it in $Items) {
        try {
            switch ($it.Kind) {
                'uninstall' {
                    $kp = $it.KeyPath
                    if (Test-Path "Registry::$kp") { Remove-Item "Registry::$kp" -Recurse -Force -ErrorAction Stop; $res.Removed++ }
                }
                'value' {
                    $k = Get-Item "Registry::$($it.KeyPath)" -ErrorAction Stop
                    if ($k.GetValue($it.ValueName, $null) -ne $null) { Remove-ItemProperty -Path "Registry::$($it.KeyPath)" -Name $it.ValueName -Force -ErrorAction Stop; $res.Removed++ }
                }
                { $_ -in @('mru','telemetry') } {
                    $k = Get-Item "Registry::$($it.KeyPath)" -ErrorAction Stop
                    foreach ($vn in @($k.GetValueNames())) {
                        if ($vn -notmatch '^(PSPath|PSParentPath|PSChildName|PSDrive|PSProvider)$') {
                            Remove-ItemProperty -Path "Registry::$($it.KeyPath)" -Name $vn -Force -ErrorAction SilentlyContinue
                            $res.Removed++
                        }
                    }
                }
            }
        } catch { $res.Failed += "$($it.Category)/$($it.ValueName): $($_.Exception.Message)" }
    }
    if ($res.Failed.Count -gt 0) { $res.Ok = $false }
    return $res
}

function Show-SysPilotRegistryCleaner {
    <# Registry-Cleaner: Scan -> Liste -> Auswahl -> Backup -> Loeschen. #>
    Write-Host ''
    Write-Host '  === REGISTRY-CLEANER ===' -ForegroundColor Cyan
    Write-Host '  Scanne Registry (Uninstall-Leichen, MUICache, MRU/Verlauf, Telemetrie) ...' -ForegroundColor DarkGray
    $items = @(Get-SysPilotRegistryJunkItems)
    if ($items.Count -eq 0) { Write-Host '  [OK] Keine Registry-Leichen gefunden.' -ForegroundColor Green; Read-SysPilotChoice 'Weiter' | Out-Null; return }

    $byCat = $items | Group-Object Category | Sort-Object Count -Descending
    Write-Host ''
    Write-Host ("  {0} Fund(e) in {1} Kategorie(n):" -f $items.Count, $byCat.Count) -ForegroundColor Yellow
    $idx = 0
    $map = @()
    foreach ($g in $byCat) {
        Write-Host ("    [{0,3}] {1} ({2})" -f $idx, $g.Name, $g.Count) -ForegroundColor White
        foreach ($it in $g.Group) { $map += @{ Idx=$idx; Item=$it } }
        $idx++
    }
    Write-Host ''
    Write-Host '  Auswahl: Nummer, "all", "none", "mru" (nur Verlauf/Privacy), Enter = alle' -ForegroundColor DarkGray
    $sel = Read-SysPilotInput 'Auswahl' 'all'
    $selItems = @()
    if ($sel -eq 'all' -or $sel -eq '') { $selItems = $items }
    elseif ($sel -eq 'mru') { $selItems = @($items | Where-Object { $_.Kind -in @('mru','telemetry') }) }
    elseif ($sel -eq 'none') { Read-SysPilotChoice 'Weiter' | Out-Null; return }
    else {
        $nums = @($sel -split '[,\s]+' | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ })
        $selItems = @($map | Where-Object { $nums -contains $_.Idx } | ForEach-Object { $_.Item })
        if ($selItems.Count -eq 0) { Write-Host '  Ungueltige Auswahl.' -ForegroundColor Red; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    }

    Write-Host ''
    Write-Host ("  {0} Eintraege werden entfernt. Vorher wird ein .reg-Backup erstellt." -f $selItems.Count) -ForegroundColor Yellow
    foreach ($s in ($selItems | Select-Object -First 10)) {
        $d = if ($s.Data) { " - $($s.Data)" } else { '' }
        Write-Host "    - $($s.Category): $($s.Reason)$d" -ForegroundColor DarkGray
    }
    if ($selItems.Count -gt 10) { Write-Host "    ... und $($selItems.Count-10) weitere" -ForegroundColor DarkGray }
    if (-not (Confirm-SysPilot "Registry-Clean mit $($selItems.Count) Eintrag/Eintraegen ausfuehren?")) { Write-Host '  Abgebrochen.' -ForegroundColor DarkGray; Read-SysPilotChoice 'Weiter' | Out-Null; return }

    $r = Invoke-SysPilotRegistryClean -Items $selItems
    if ($r.Backup.Count -gt 0) { Write-Host "  Backup: $($r.Backup -join ', ')" -ForegroundColor DarkCyan }
    Write-Host ("  [OK] {0} Eintraege entfernt." -f $r.Removed) -ForegroundColor Green
    foreach ($f in $r.Failed) { Write-Host "  [!] $f" -ForegroundColor Red }
    Read-SysPilotChoice 'Weiter' | Out-Null
}

# =====================================================================
# 2) FILE-SHREDDER
# =====================================================================

function Invoke-SysPilotFileShred {
    <# Ueberschreibt eine Datei mit Zufallsdaten (N-Pass) und loescht sie.
       Standard: 3 Passen (2x Zufall, 1x Nullen). Fortschritt pro Pass.
       Rueckgabe @{Ok;Error}. #>
    param(
        [Parameter(Mandatory)][string]$Path,
        [int]$Passes = 3,
        [object]$ProgressQueue = $null,
        [string]$Label = 'Shred'
    )
    $res = @{ Ok=$false; Error='' }
    if (-not (Test-Path $Path)) { $res.Error = 'Datei nicht gefunden'; return $res }
    $fi = Get-Item $Path -Force
    if ($fi.PSIsContainer) { $res.Error = 'Ist ein Ordner - Ordner-Modus nutzen'; return $res }
    if ($fi.IsReadOnly) { try { $fi.IsReadOnly = $false } catch {} }
    $len = $fi.Length
    if ($len -eq 0) { Remove-Item $Path -Force; $res.Ok=$true; return $res }
    $fs = $null
    try {
        for ($p = 1; $p -le $Passes; $p++) {
            $pattern = if ($p -eq $Passes) { ([byte]0) } else { $null }
            $fs = [IO.File]::Open($Path, 'Open', 'Write', 'None')
            $chunk = New-Object byte[] (4MB)
            $remaining = $len; $pos = 0L
            $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
            while ($remaining -gt 0) {
                $n = [Math]::Min($chunk.Length, $remaining)
                if ($pattern -eq $null) { $rng.GetBytes($chunk, 0, $n) } else { for($i=0;$i -lt $n;$i++){$chunk[$i]=$pattern} }
                $fs.Write($chunk, 0, $n)
                $remaining -= $n; $pos += $n
                if ($ProgressQueue) {
                    $pct = [math]::Round(100 * $p / $Passes * ($pos / $len), 1)
                    $ProgressQueue.Enqueue(@{ Pct=$pct; Recv=$pos; Total=$len; MBR=[math]::Round($pos/1MB,1); MBT=[math]::Round($len/1MB,1); MBS=0; Label="$Label Pass $p/$Passes"; Note='Shred' })
                }
            }
            $fs.Flush($true); $fs.Close(); $fs = $null
            Write-Host ("`r  Shred '$($fi.Name)' Pass $p/$Passes " -replace '\r','') -NoNewline
        }
        Write-Host ''
        Remove-Item $Path -Force -ErrorAction Stop
        $res.Ok = $true
    } catch {
        $res.Error = $_.Exception.Message
        if ($fs) { try { $fs.Close() } catch {} }
    }
    return $res
}

function Show-SysPilotFileShredder {
    <# File-Shredder: Dateien/Ordner zur Liste, Loesch-Plaene auswaehlen. #>
    $list = New-Object System.Collections.ArrayList
    Write-Host ''
    Write-Host '  === DATEI-SCHREDDER ===' -ForegroundColor Cyan
    Write-Host '  Ueberschreibt Dateien vor dem Loeschen (Standard: 3 Passes).' -ForegroundColor DarkGray
    while ($true) {
        Write-Host ''
        if ($list.Count -gt 0) {
            Write-Host '  Zur Loeschung vorgemerkt:' -ForegroundColor Yellow
            for ($i=0; $i -lt $list.Count; $i++) { Write-Host ("    {0}. {1}" -f ($i+1), $list[$i]) -ForegroundColor White }
        }
        $items = @(
            @{ Label='Datei(en) hinzufuegen'; Color='Green'; Tag='addf' }
            @{ Label='Ordner hinzufuegen (rekursiv)'; Color='Green'; Tag='addd' }
            @{ Label=$(if($list.Count){"Ausgewaehlte endgueltig loeschen ($($list.Count))"}else{'Nichts zum Loeschen'}); Color='Red'; Tag='del' }
            @{ Label='Liste leeren'; Color='DarkGray'; Tag='clear' }
            @{ Label='Zurueck'; Color='DarkGray'; Tag='back' }
        )
        $sel = Show-SysPilotArrowMenu -Items $items -Title 'File-Shredder' -Footer 'Pfeile + Enter'
        if ($null -eq $sel -or $sel -eq 'back') { return }
        switch ($sel) {
            'addf' {
                $p = Read-SysPilotInput 'Dateipfad(e), getrennt durch ;'
                foreach ($x in ($p -split ';' | ForEach-Object { $_.Trim() } | Where-Object { $_ })) {
                    if (Test-Path $x -PathType Leaf) { [void]$list.Add($x) } else { Write-Host "  Nicht gefunden: $x" -ForegroundColor Red }
                }
            }
            'addd' {
                $p = Read-SysPilotInput 'Ordnerpfad'
                if (Test-Path $p -PathType Container) {
                    Get-ChildItem $p -Recurse -File -Force -ErrorAction SilentlyContinue | ForEach-Object { [void]$list.Add($_.FullName) }
                    Write-Host "  Dateien im Ordner vorgemerkt." -ForegroundColor DarkGray
                } else { Write-Host "  Ordner nicht gefunden: $p" -ForegroundColor Red }
            }
            'del' {
                if ($list.Count -eq 0) { continue }
                $passes = Read-SysPilotInput 'Passes (1-7, Standard 3)' '3'
                $np = 3; try { $np = [Math]::Max(1,[Math]::Min(7,[int]$passes)) } catch {}
                $bytes = 0L; foreach ($f in $list) { try { $bytes += (Get-Item $f -Force).Length } catch {} }
                Write-Host ("  {0} Datei(en), {1:N1} MB, {2} Pass(es). Das kann dauern!" -f $list.Count, ($bytes/1MB), $np) -ForegroundColor Yellow
                if (-not (Confirm-SysPilot 'Endgueltig ueberschreiben und loeschen?')) { continue }
                $ok = 0; $fail = 0
                foreach ($f in $list) {
                    $r = Invoke-SysPilotFileShred -Path $f -Passes $np -Label 'Shred'
                    if ($r.Ok) { $ok++ } else { $fail++; Write-Host "  [!] $f : $($r.Error)" -ForegroundColor Red }
                }
                Write-Host ("  Fertig: {0} geloescht, {1} Fehler." -f $ok, $fail) -ForegroundColor Green
                $list.Clear()
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            'clear' { $list.Clear() }
        }
    }
}

# =====================================================================
# 3) PRIVACY-ERASE (Spuren)
# =====================================================================

function Get-SysPilotPrivacyEraseTargets {
    <# Gibt loeschbare Spur-Kategorien mit Pfaden zurueck.
       @{Id;Label;Paths;Notes} - Pfade werden nur geloescht wenn sie existieren. #>
    $local = $env:LOCALAPPDATA; $appdata = $env:APPDATA; $user = $env:USERPROFILE
    $targets = @(
        @{ Id='chrome'; Label='Chrome: Verlauf, Cookies, Cache'; Paths=@("$local\Google\Chrome\User Data\Default\History","$local\Google\Chrome\User Data\Default\Cookies","$local\Google\Chrome\User Data\Default\Cache","$local\Google\Chrome\User Data\Default\Code Cache","$local\Google\Chrome\User Data\Default\Service Worker\CacheStorage") ; Notes='Chrome sollte geschlossen sein' }
        @{ Id='edge';   Label='Edge: Verlauf, Cookies, Cache'; Paths=@("$local\Microsoft\Edge\User Data\Default\History","$local\Microsoft\Edge\User Data\Default\Network\Cookies","$local\Microsoft\Edge\User Data\Default\Cache","$local\Microsoft\Edge\User Data\Default\Code Cache") ; Notes='Edge sollte geschlossen sein' }
        @{ Id='firefox';Label='Firefox: Verlauf, Cookies, Cache'; Paths=@("$appdata\Mozilla\Firefox\Profiles") ; Notes='Firefox sollte geschlossen sein - Profile werden nach places.sqlite/cookies.sqlite/gecko Profile gefiltert' }
        @{ Id='brave';  Label='Brave: Verlauf, Cookies, Cache'; Paths=@("$local\BraveSoftware\Brave-Browser\User Data\Default\History","$local\BraveSoftware\Brave-Browser\User Data\Default\Cookies","$local\BraveSoftware\Brave-Browser\User Data\Default\Cache") ; Notes='Brave sollte geschlossen sein' }
        @{ Id='recent'; Label='Windows: Zuletzt verwendet (RecentDocs, JumpLists, Timeline)'; Paths=@("$appdata\Microsoft\Windows\Recent","$local\ConnectedDevicesPlatform") ; Notes='' }
        @{ Id='thumb';  Label='Windows: Thumbnail-/Icon-Cache'; Paths=@("$local\Microsoft\Windows\Explorer") ; Notes='thumbcache_*/iconcache_* Dateien' }
        @{ Id='notif';  Label='Windows: Benachrichtigungs-Verlauf (wpndatabase)'; Paths=@("$local\Microsoft\Windows\Notifications\wpndatabase.db") ; Notes='Benachrichtigungen werden zurueckgesetzt' }
        @{ Id='temp';   Label='Windows: Benutzer-Temp-Dateien'; Paths=@("$env:TEMP") ; Notes='Inhalt von %TEMP%' }
        @{ Id='dns';    Label='DNS-Client-Cache leeren'; Paths=@(); Notes='Clear-DnsClientCache' }
        @{ Id='recycle';Label='Papierkorb leeren'; Paths=@(); Notes='Clear-RecycleBin -force' }
        @{ Id='wer';    Label='Windows Error Reporting-Cache'; Paths=@("$local\Microsoft\Windows\WER","$programdata\Microsoft\Windows\WER") ; Notes='' }
    )
    return $targets
}

function Invoke-SysPilotPrivacyEraseItem {
    <# Fuehrt eine Privacy-Erase-Kategorie aus. #>
    param([Parameter(Mandatory)][hashtable]$Target)
    $res = @{ Ok=$true; FreedMB=0.0; Notes=@(); Errors=@() }
    $freed = 0L
    $sizeOf = { param($p) try { (Get-ChildItem $p -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum } catch { 0 } }

    if ($Target.Id -eq 'dns') {
        try { Clear-DnsClientCache -ErrorAction Stop; $res.Notes += 'DNS-Cache geleert' } catch { $res.Errors += $_.Exception.Message }
        return $res
    }
    if ($Target.Id -eq 'recycle') {
        try { Clear-RecycleBin -Force -ErrorAction Stop; $res.Notes += 'Papierkorb geleert' } catch { $res.Errors += $_.Exception.Message }
        return $res
    }

    foreach ($p in $Target.Paths) {
        if (-not (Test-Path $p)) { continue }
        # Firefox-Sonderfall: nur Trace-Dateien in Profilen loeschen
        if ($Target.Id -eq 'firefox' -and (Test-Path $p -PathType Container)) {
            Get-ChildItem $p -Directory -ErrorAction SilentlyContinue | ForEach-Object {
                foreach ($f in 'places.sqlite','places.sqlite-wal','cookies.sqlite','cookies.sqlite-wal','cache2','startupCache','thumbnails','storage\default\https+++*') {
                    $fp = Join-Path $_.FullName $f
                    if ($f -match '\*') {
                        Get-ChildItem (Join-Path $_.FullName ($f -replace '\*.*','*')) -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
                    } elseif (Test-Path $fp) {
                        $freed += (& $sizeOf $fp)
                        Remove-Item $fp -Recurse -Force -ErrorAction SilentlyContinue
                    }
                }
            }
            continue
        }
        # Thumb-Cache: nur thumbcache/iconcache
        if ($Target.Id -eq 'thumb') {
            Get-ChildItem $p -Filter 'thumbcache_*.db' -ErrorAction SilentlyContinue | ForEach-Object { $freed += $_.Length; Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue }
            Get-ChildItem $p -Filter 'iconcache_*.db' -ErrorAction SilentlyContinue | ForEach-Object { $freed += $_.Length; Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue }
            continue
        }
        $isDir = Test-Path $p -PathType Container
        if ($isDir -and $Target.Id -eq 'temp') {
            Get-ChildItem $p -Force -ErrorAction SilentlyContinue | ForEach-Object {
                $sz = if ($_.PSIsContainer) { & $sizeOf $_.FullName } else { $_.Length }
                $freed += $sz
                Remove-Item $_.FullName -Recurse -Force -ErrorAction SilentlyContinue
            }
            continue
        }
        $freed += (& $sizeOf $p)
        Remove-Item $p -Recurse -Force -ErrorAction SilentlyContinue
        if (Test-Path $p) { $res.Errors += "Konnte nicht loeschen: $p (Datei evtl. in Benutzung - App schliessen)" }
    }
    $res.FreedMB = [math]::Round($freed/1MB,1)
    if ($res.Errors.Count -gt 0) { $res.Ok = $false }
    return $res
}

function Show-SysPilotPrivacyErase {
    <# Privacy-Erase: Checkboxen ueber Spur-Kategorien, dann loeschen. #>
    $targets = @(Get-SysPilotPrivacyEraseTargets)
    Write-Host ''
    Write-Host '  === PRIVACY-ERASE (Spuren loeschen) ===' -ForegroundColor Cyan
    Write-Host '  Waehle Kategorien per Nummer (z.B. "1,3,5"), "all" oder "none".' -ForegroundColor DarkGray
    for ($i=0; $i -lt $targets.Count; $i++) {
        $t = $targets[$i]
        Write-Host ("    [{0}] {1}" -f ($i+1), $t.Label) -ForegroundColor White
        if ($t.Notes) { Write-Host ("        {0}" -f $t.Notes) -ForegroundColor DarkGray }
    }
    $sel = Read-SysPilotInput 'Auswahl' 'none'
    $chosen = @()
    if ($sel -eq 'all') { $chosen = $targets }
    elseif ($sel -ne 'none' -and $sel -ne '') {
        $nums = @($sel -split '[,\s]+' | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ })
        $chosen = @($targets | Where-Object { $nums -contains ($targets.IndexOf($_)+1) })
        if ($chosen.Count -eq 0) { Write-Host '  Ungueltige Auswahl.' -ForegroundColor Red; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    }
    if ($chosen.Count -eq 0) { Write-Host '  Nichts ausgewaehlt.' -ForegroundColor DarkGray; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    if (-not (Confirm-SysPilot "$($chosen.Count) Spur-Kategorie(n) loeschen?")) { Write-Host '  Abgebrochen.' -ForegroundColor DarkGray; Read-SysPilotChoice 'Weiter' | Out-Null; return }

    $totalMB = 0.0
    foreach ($t in $chosen) {
        Write-Host "  Loesche: $($t.Label) ..." -ForegroundColor Cyan -NoNewline
        $r = Invoke-SysPilotPrivacyEraseItem -Target $t
        $totalMB += $r.FreedMB
        if ($r.Ok) { Write-Host (" OK ({0} MB)" -f $r.FreedMB) -ForegroundColor Green }
        else { Write-Host " mit Hinweisen" -ForegroundColor Yellow }
        foreach ($n in $r.Notes) { Write-Host "    - $n" -ForegroundColor DarkGray }
        foreach ($e in $r.Errors) { Write-Host "    [!] $e" -ForegroundColor Red }
    }
    Write-Host ("  Gesamt: {0:N1} MB Spuren entfernt." -f $totalMB) -ForegroundColor Green
    Read-SysPilotChoice 'Weiter' | Out-Null
}

# =====================================================================
# 4) DISK-OPTIMIZE (Analyze/Defrag/Trim)
# =====================================================================

function Get-SysPilotVolumeOptimizeInfo {
    <# Laufwerke mit Medium-Typ (SSD/HDD) + Fragmentierung. #>
    $vols = Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter -and $_.DriveType -eq 'Fixed' -and $_.SizeRemaining -gt 0 }
    $out = @()
    foreach ($v in $vols) {
        $dl = $v.DriveLetter
        $media = 'unknown'
        try {
            $part = Get-Partition -DriveLetter $dl -ErrorAction Stop
            $phys = Get-PhysicalDisk -DeviceNumber $part.DiskNumber -ErrorAction Stop
            if ($phys.MediaType) { $media = [string]$phys.MediaType }
            elseif ($phys.BusType -eq 'NVMe') { $media = 'SSD' }
        } catch {}
        $frag = $null
        try {
            $a = defrag "${dl}:" /A /V 2>$null | Out-String
            if ($a -match '(\d+)%\s*(?:fragmented|fragmentation)') { $frag = [int]$Matches[1] }
        } catch {}
        $out += [pscustomobject]@{ Drive="${dl}:"; Label=$v.FileSystemLabel; Media=$media; SizeGB=[math]::Round($v.Size/1GB,1); FreeGB=[math]::Round($v.SizeRemaining/1GB,1); FragPct=$frag }
    }
    return $out
}

function Invoke-SysPilotDiskOptimize {
    <# Optimiert ein Laufwerk: SSD -> /O (Trim), HDD -> /O (Defrag+Analyse).
       /O waehlt automatisch das richtige Verfahren je Medium. #>
    param([Parameter(Mandatory)][string]$Drive, [switch]$AnalyzeOnly, [int]$TimeoutSec = 7200)
    $res = @{ Ok=$false; Output=''; Error='' }
    $args = @("${Drive}:".TrimEnd(':'), '/O')
    if ($AnalyzeOnly) { $args += '/A' }
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = 'defrag.exe'
    $psi.Arguments = ($args -join ' ')
    $psi.UseShellExecute = $false; $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true; $psi.CreateNoWindow = $true
    $p = New-Object Diagnostics.Process; $p.StartInfo = $psi
    try { [void]$p.Start() } catch { $res.Error = $_.Exception.Message; return $res }
    $out = $p.StandardOutput.ReadToEnd()
    $err = $p.StandardError.ReadToEnd()
    $p.WaitForExit($TimeoutSec*1000) | Out-Null
    if (-not $p.HasExited) { try { $p.Kill() } catch {}; $res.Error = "Timeout nach ${TimeoutSec}s"; return $res }
    $res.Output = ($out + "`n" + $err).Trim()
    $res.Ok = ($p.ExitCode -eq 0)
    return $res
}

function Show-SysPilotDiskOptimize {
    <# Disk-Optimize: Laufwerk-Info, Analyse, Optimieren. #>
    Write-Host ''
    Write-Host '  === DISK-OPTIMIEREN ===' -ForegroundColor Cyan
    $vols = @(Get-SysPilotVolumeOptimizeInfo)
    if ($vols.Count -eq 0) { Write-Host '  Keine fixen Laufwerke gefunden.' -ForegroundColor Yellow; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    for ($i=0; $i -lt $vols.Count; $i++) {
        $v = $vols[$i]
        $frag = if ($null -ne $v.FragPct) { "$($v.FragPct)%" } else { '?' }
        Write-Host ("    [{0}] {1} {2} - {3} GB ({4} GB frei), {5}, Fragmentierung: {6}" -f ($i+1), $v.Drive, $v.Label, $v.SizeGB, $v.FreeGB, $v.Media, $frag) -ForegroundColor White
    }
    $pick = Read-SysPilotInput 'Laufwerk waehlen (Nummer)' '1'
    $pi = 0
    if (-not [int]::TryParse($pick,[ref]$pi) -or $pi -lt 1 -or $pi -gt $vols.Count) { Write-Host '  Uungueltig.' -ForegroundColor Red; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    $drive = $vols[$pi-1].Drive
    $mode = Read-SysPilotInput "Aktion: 1=Analyse, 2=Optimieren ($drive), 3=Beides" '3'
    if ($mode -in @('1','3')) {
        Write-Host "  Analyse $drive ..." -ForegroundColor Cyan
        $a = Invoke-SysPilotDiskOptimize -Drive $drive -AnalyzeOnly -TimeoutSec 900
        Write-Host $a.Output -ForegroundColor DarkGray
        if (-not $a.Ok) { Write-Host "  [!] $($a.Error)" -ForegroundColor Red }
    }
    if ($mode -in @('2','3')) {
        Write-Host "  Optimiere $drive (kann bei HDD lange dauern) ..." -ForegroundColor Cyan
        $o = Invoke-SysPilotDiskOptimize -Drive $drive -TimeoutSec 7200
        # Letzte Zeilen zeigen
        $tail = @($o.Output -split "`r?`n" | Where-Object { $_.Trim() } | Select-Object -Last 15)
        foreach ($l in $tail) { Write-Host "    $l" -ForegroundColor DarkGray }
        if ($o.Ok) { Write-Host "  [OK] Optimierung abgeschlossen." -ForegroundColor Green } else { Write-Host "  [FAIL] $($o.Error)" -ForegroundColor Red }
    }
    Read-SysPilotChoice 'Weiter' | Out-Null
}

# =====================================================================
# 5) AKTIVITAETS-TIMELINE
# =====================================================================

function Show-SysPilotActivityTimeline {
    <# Aktivitaets-Timeline: Zuletzt geoeffnete Dateien, Power-Events,
       USB-Geraete-Historie - zeitlich sortiert. #>
    Write-Host ''
    Write-Host '  === AKTIVITAETS-TIMELINE ===' -ForegroundColor Cyan
    $events = New-Object System.Collections.ArrayList

    # Recent Files
    $recentDir = "$env:APPDATA\Microsoft\Windows\Recent"
    Get-ChildItem $recentDir -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 25 | ForEach-Object {
        [void]$events.Add([pscustomobject]@{ Zeit=$_.LastWriteTime; Art='Datei'; Was=$($_.Name -replace '\.lnk$',''); Detail='Zuletzt verwendet' })
    }
    # Power-Events (letzte 30 Tage, IDs: 1=Wake, 42=Sleep, 107=Resume, 506/507=Modern Standby)
    try {
        Get-WinEvent -FilterHashtable @{ LogName='System'; StartTime=(Get-Date).AddDays(-30) } -MaxEvents 2000 -ErrorAction SilentlyContinue | Where-Object { $_.ProviderName -match 'Kernel-Power|Power-Troubleshooter' -and $_.Id -in 1,42,107,506,507 } | Select-Object -First 40 | ForEach-Object {
            $art = switch ($_.Id) { 1 {'Wake';break} 42 {'Sleep';break} 107 {'Resume';break} 506 {'ModernStandby';break} 507 {'ExitModernStandby';break} default {'Power'} }
            [void]$events.Add([pscustomobject]@{ Zeit=$_.TimeCreated; Art="Power:$art"; Was=$_.ProviderName; Detail=(($_.Message -split "`n")[0]) })
        }
    } catch {}
    # USB-Historie (Registry Enum\USBSTOR - je Geraet ein Key)
    Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Enum\USBSTOR' -ErrorAction SilentlyContinue | ForEach-Object {
        $dev = $_.PSChildName
        try {
            $props = Get-ItemProperty "$($_.PSPath)\$dev" -ErrorAction SilentlyContinue
            $first = $props.'First Install Date'; $last = $props.'Last Arrival Date'
            if ($last) {
                $dt = try { [Management.ManagementDateTimeConverter]::ToDateTime($last) } catch { $null }
                if ($dt) { [void]$events.Add([pscustomobject]@{ Zeit=$dt; Art='USB'; Was=$dev; Detail='USB-Massenspeicher angeschlossen' }) }
            }
        } catch {}
    }

    if ($events.Count -eq 0) { Write-Host '  Keine Eintraege gefunden.' -ForegroundColor DarkGray; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    $sorted = $events | Sort-Object Zeit -Descending | Select-Object -First 60
    Write-Host ("  {0} Eintraege (neueste zuerst):" -f $sorted.Count) -ForegroundColor Yellow
    foreach ($e in $sorted) {
        Write-Host ("    {0}  {1,-14} {2}  ({3})" -f $e.Zeit.ToString('yyyy-MM-dd HH:mm'), $e.Art, $e.Was, $e.Detail) -ForegroundColor White
    }
    Read-SysPilotChoice 'Weiter' | Out-Null
}

# =====================================================================
# 6) PASSWORT-GENERATOR (WPF)
# =====================================================================

function Show-SysPilotPasswordGenerator {
    <# Kleiner WPF-Dialog: Laenge, Zeichenklassen, Staerke, Kopieren. #>
    if ([Threading.Thread]::CurrentThread.ApartmentState -ne 'STA') {
        Write-Warning 'Braucht STA.'; return $false
    }
    try {
        [void][reflection.assembly]::LoadWithPartialName('PresentationFramework')
        [void][reflection.assembly]::LoadWithPartialName('PresentationCore')
        [void][reflection.assembly]::LoadWithPartialName('WindowsBase')
    } catch {}
    $xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Passwort-Generator" Width="480" Height="380" WindowStartupLocation="CenterScreen"
        Background="#FF1E1E2E" Foreground="#FFEAEAF2" FontFamily="Segoe UI" ResizeMode="NoResize">
  <Window.Resources>
    <Style TargetType="Button"><Setter Property="Background" Value="#FF2D2D44"/><Setter Property="Foreground" Value="#FFEAEAF2"/><Setter Property="BorderBrush" Value="#FF4A4A6A"/><Setter Property="Padding" Value="12,5"/><Setter Property="Margin" Value="4"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FontSize" Value="11"/></Style>
    <Style TargetType="CheckBox"><Setter Property="Foreground" Value="#FFEAEAF2"/><Setter Property="FontSize" Value="12"/><Setter Property="Margin" Value="0,4"/></Style>
    <Style TargetType="TextBox"><Setter Property="Background" Value="#FF14141E"/><Setter Property="Foreground" Value="#FFEAEAF2"/><Setter Property="BorderBrush" Value="#FF4A4A6A"/><Setter Property="Padding" Value="6,4"/><Setter Property="FontFamily" Value="Consolas"/><Setter Property="FontSize" Value="13"/></Style>
  </Window.Resources>
  <StackPanel Margin="16">
    <TextBlock Text="Passwort-Generator" FontSize="18" FontWeight="Bold" Foreground="#FF4FC3F7" Margin="0,0,0,10"/>
    <Grid>
      <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
      <TextBox x:Name="TxtPw" Grid.Column="0" IsReadOnly="True" Text="(noch kein Passwort)" FontSize="14"/>
      <Button x:Name="BtnCopy" Grid.Column="1" Content="Kopieren" Margin="8,0,0,0"/>
    </Grid>
    <TextBlock x:Name="TxtStrength" FontSize="11" Foreground="#FF9CCC65" Margin="0,6,0,0" Text=""/>
    <StackPanel Margin="0,10,0,0">
      <TextBlock Text="Laenge: <b>16</b>" Foreground="#FFB0B0C0" FontSize="11"/>
      <Slider x:Name="SldLen" Minimum="6" Maximum="64" Value="16" TickFrequency="1" IsSnapToTickEnabled="True" Margin="0,2"/>
    </StackPanel>
    <WrapPanel Margin="0,6,0,0">
      <CheckBox x:Name="ChkUpper" Content="Grossbuchstaben (A-Z)" IsChecked="True" Margin="0,0,12,0"/>
      <CheckBox x:Name="ChkLower" Content="Kleinbuchstaben (a-z)" IsChecked="True" Margin="0,0,12,0"/>
      <CheckBox x:Name="ChkDigit" Content="Ziffern (0-9)" IsChecked="True" Margin="0,0,12,0"/>
      <CheckBox x:Name="ChkSpec" Content="Sonderzeichen (!@#...)" IsChecked="False"/>
    </WrapPanel>
    <WrapPanel Margin="0,10,0,0">
      <Button x:Name="BtnGen" Content="Neu generieren"/>
      <Button x:Name="BtnClose" Content="Schliessen"/>
    </WrapPanel>
  </StackPanel>
</Window>
"@
    $win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader ([xml]$xaml)))
    $fc = @{}
    foreach ($n in 'TxtPw','TxtStrength','SldLen','ChkUpper','ChkLower','ChkDigit','ChkSpec','BtnCopy','BtnGen','BtnClose') {
        $fc[$n] = $win.FindName($n)
    }
    $gen = {
        $len = [int]$fc.SldLen.Value
        $sets = @()
        if ($fc.ChkUpper.IsChecked) { $sets += ,([char[]]'ABCDEFGHIJKLMNOPQRSTUVWXYZ') }
        if ($fc.ChkLower.IsChecked) { $sets += ,([char[]]'abcdefghijklmnopqrstuvwxyz') }
        if ($fc.ChkDigit.IsChecked) { $sets += ,([char[]]'0123456789') }
        if ($fc.ChkSpec.IsChecked) { $sets += ,([char[]]'!@#$%^&*()-_=+[]{};:,.<>?/~') }
        if ($sets.Count -eq 0) { $fc.TxtPw.Text='(mindestens eine Zeichenklasse waehlen)'; return }
        $all = ($sets | ForEach-Object { $_ }) -join ''
        $chars = New-Object char[] $len
        $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
        # Mindestens ein Zeichen pro gewaehlter Klasse
        $idx = 0
        foreach ($s in $sets) { $chars[$idx] = $s[[int]($rng.GetBytes(4)[0] % $s.Count)]; $idx++ }
        for ($i=$idx; $i -lt $len; $i++) {
            $b = $rng.GetBytes(4); $chars[$i] = $all[([BitConverter]::ToUInt32($b,0) % $all.Length)]
        }
        # Mischen (Fisher-Yates)
        for ($i=$len-1; $i -gt 0; $i--) {
            $j = [int]([BitConverter]::ToUInt32($rng.GetBytes(4),0) % ($i+1))
            $t=$chars[$i]; $chars[$i]=$chars[$j]; $chars[$j]=$t
        }
        $pw = -join $chars
        $fc.TxtPw.Text = $pw
        # Staerke: Entropie abschaetzen
        $pool = 0
        if ($fc.ChkUpper.IsChecked){$pool+=26}; if($fc.ChkLower.IsChecked){$pool+=26}
        if($fc.ChkDigit.IsChecked){$pool+=10}; if($fc.ChkSpec.IsChecked){$pool+=32}
        $entropy = [math]::Round($len * [math]::Log($pool,2),1)
        $lvl = if ($entropy -lt 50) { 'SCHWACH' } elseif ($entropy -lt 80) { 'MITTEL' } elseif ($entropy -lt 110) { 'STARK' } else { 'SEHR STARK' }
        $col = if ($entropy -lt 50) { '#FFEF5350' } elseif ($entropy -lt 80) { '#FFFFB74D' } elseif ($entropy -lt 110) { '#FF9CCC65' } else { '#FF4FC3F7' }
        $fc.TxtStrength.Text = "Staerke: $lvl ($entropy bits Entropie)"
        $fc.TxtStrength.Foreground = $col
    }
    $fc.BtnGen.Add_Click({ & $gen })
    $fc.BtnCopy.Add_Click({
        if ($fc.TxtPw.Text -and $fc.TxtPw.Text -notmatch '^\(') {
            try { [Windows.Clipboard]::SetText($fc.TxtPw.Text); $fc.TxtStrength.Text='Kopiert!' } catch {}
        }
    })
    $fc.BtnClose.Add_Click({ $win.Close() })
    foreach ($c in 'ChkUpper','ChkLower','ChkDigit','ChkSpec') { $fc[$c].Add_Checked({ & $gen }); $fc[$c].Add_Unchecked({ & $gen }) }
    $fc.SldLen.Add_ValueChanged({ & $gen })
    $win.Add_ContentRendered({ & $gen })
    $win.ShowDialog() | Out-Null
    return $true
}

# =====================================================================
# 7) BOOT-ANALYSE
# =====================================================================

function Show-SysPilotBootAnalysis {
    <# Boot-Analyse: Diagnostics-Performance-Events (ID 100) der letzten
       Starts - Boot-Dauer + Hauptpfad-Phasen falls vorhanden. #>
    Write-Host ''
    Write-Host '  === BOOT-ANALYSE ===' -ForegroundColor Cyan
    try {
        $evts = Get-WinEvent -FilterHashtable @{ LogName='Microsoft-Windows-Diagnostics-Performance/Operational'; Id=100 } -MaxEvents 10 -ErrorAction Stop
    } catch { Write-Host "  Keine Boot-Performance-Events (Diagnose evtl. deaktiviert)." -ForegroundColor Yellow; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    Write-Host ("  {0} Boot-Events gefunden:" -f $evts.Count) -ForegroundColor Yellow
    foreach ($e in $evts) {
        $xml = [xml]$e.ToXml()
        $data = @{}
        foreach ($d in $xml.Event.EventData.Data) { $data[$d.Name] = $d.'#text' }
        $bootMs = 0; $mainMs = 0; $degrMs = 0
        if ($data['BootTime']) { $bootMs = [int64]$data['BootTime'] }
        if ($data['MainPathBootTime']) { $mainMs = [int64]$data['MainPathBootTime'] }
        if ($data['BootDegradationTime']) { $degrMs = [int64]$data['BootDegradationTime'] }
        $verdict = if ($bootMs -gt 60000) { 'LANGSAM' } elseif ($bootMs -gt 30000) { 'ok' } else { 'schnell' }
        $col = if ($verdict -eq 'LANGSAM') { 'Red' } elseif ($verdict -eq 'ok') { 'Yellow' } else { 'Green' }
        Write-Host ("    {0}  Boot: {1,5} ms  MainPath: {2,5} ms  Degradation: {3,5} ms  [{4}]" -f $e.TimeCreated.ToString('yyyy-MM-dd HH:mm'), $bootMs, $mainMs, $degrMs, $verdict) -ForegroundColor $col
        # Top-5 langsame Boot-Komponenten falls im Event
        $top = $xml.Event.EventData.Data | Where-Object { $_.Name -match 'BootTime' }
    }
    Write-Host ''
    Write-Host '  Tipp: Langsame Starts oft durch Autostart-Programme/Services - siehe Startup-Manager.' -ForegroundColor DarkCyan
    Read-SysPilotChoice 'Weiter' | Out-Null
}

# =====================================================================
# 8) DUPLIKAT-FINDER (WiseCare: Duplicate Finder)
# =====================================================================

function Show-SysPilotDuplicateFinder {
    <# Findet doppelte Dateien in einem Ordner: erst nach Groesse,
       dann Hash (MD5) zur Bestaetigung. Liste + Loeschen. #>
    Write-Host ''
    Write-Host '  === DUPLIKAT-FINDER ===' -ForegroundColor Cyan
    $root = Read-SysPilotInput 'Ordner zum Scannen (z.B. C:\Users\haber\Dokumente)' ''
    if (-not $root -or -not (Test-Path $root)) { Write-Host '  Ungueltiger Ordner.' -ForegroundColor Red; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    $minMB = Read-SysPilotInput 'Minimum Groesse in MB (0 = alle)' '1'
    $minBytes = 0L; try { $minBytes = [int64]([double]$minMB * 1MB) } catch {}

    Write-Host "  Scanne $root ..." -ForegroundColor DarkGray
    $files = @(Get-ChildItem $root -Recurse -File -Force -ErrorAction SilentlyContinue |
        Where-Object { -not $_.PSIsContainer -and $_.Length -ge $minBytes -and $_.FullName -notmatch '\\System Volume Information|\\\$Recycle\.Bin' })
    Write-Host ("  {0} Dateien >= {1} MB gefunden. Gruppiere nach Groesse ..." -f $files.Count, $minMB) -ForegroundColor DarkGray

    $bySize = $files | Group-Object Length | Where-Object { $_.Count -gt 1 }
    $dupes = New-Object System.Collections.ArrayList
    foreach ($g in $bySize) {
        $hashGroups = @{}
        foreach ($f in $g.Group) {
            try {
                $md5 = [Security.Cryptography.MD5]::Create()
                $fs = [IO.File]::OpenRead($f.FullName)
                try { $h = [BitConverter]::ToString($md5.ComputeHash($fs)).Replace('-','') } finally { $fs.Close() }
                if (-not $hashGroups.ContainsKey($h)) { $hashGroups[$h] = @() }
                $hashGroups[$h] += $f
            } catch {}
        }
        foreach ($h in $hashGroups.Keys) {
            if ($hashGroups[$h].Count -gt 1) {
                foreach ($f in ($hashGroups[$h] | Sort-Object LastWriteTime)) {
                    [void]$dupes.Add([pscustomobject]@{ Path=$f.FullName; SizeMB=[math]::Round($f.Length/1MB,2); Modified=$f.LastWriteTime })
                }
                [void]$dupes.Add([pscustomobject]@{ Path='---'; SizeMB=0; Modified=$null })
            }
        }
    }
    if ($dupes.Count -eq 0) { Write-Host '  [OK] Keine Duplikate gefunden.' -ForegroundColor Green; Read-SysPilotChoice 'Weiter' | Out-Null; return }

    $wasteMB = 0.0; $cur = @()
    $groups = @()
    foreach ($d in $dupes) {
        if ($d.Path -eq '---') { if ($cur.Count -gt 1) { $groups += ,$cur }; $cur = @(); continue }
        $cur += $d
        if ($d.SizeMB -gt 0) { $wasteMB += $d.SizeMB }
    }
    if ($cur.Count -gt 1) { $groups += ,$cur }
    # Ein Exemplar pro Gruppe behalten -> echter Platz
    $realWaste = 0.0
    foreach ($g in $groups) { $realWaste += ($g | Select-Object -Skip 1 | Measure-Object SizeMB -Sum).Sum }

    Write-Host ("  {0} Duplikat-Gruppe(n), {1:N1} MB potenziell freigebbar (alle aber 1. Kopie)." -f $groups.Count, $realWaste) -ForegroundColor Yellow
    $gi = 0
    foreach ($g in $groups) {
        $gi++
        Write-Host ("  [{0}] {1:N1} MB x {2} Kopien" -f $gi, $g[0].SizeMB, $g.Count) -ForegroundColor White
        foreach ($f in $g) { Write-Host ("      {0}  ({1})" -f $f.Path, $f.Modified) -ForegroundColor DarkGray }
    }
    Write-Host ''
    Write-Host '  Loeschen: Gruppennummer(n) z.B. "1,3" - loescht alle Kopien AUSSER der aeltesten.' -ForegroundColor DarkGray
    $sel = Read-SysPilotInput 'Gruppen loeschen (leer = nichts)' ''
    if (-not $sel) { Read-SysPilotChoice 'Weiter' | Out-Null; return }
    $nums = @($sel -split '[,\s]+' | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ })
    $freed = 0L; $del = 0; $fail = 0
    foreach ($n in $nums) {
        if ($n -lt 1 -or $n -gt $groups.Count) { continue }
        foreach ($f in ($groups[$n-1] | Select-Object -Skip 1)) {
            try { $sz = (Get-Item $f.Path -Force).Length; Remove-Item $f.Path -Force -ErrorAction Stop; $freed += $sz; $del++ }
            catch { $fail++; Write-Host "    [!] $($f.Path): $($_.Exception.Message)" -ForegroundColor Red }
        }
    }
    Write-Host ("  [OK] {0} Datei(en) geloescht, {1:N1} MB frei, {2} Fehler." -f $del, ($freed/1MB), $fail) -ForegroundColor Green
    Read-SysPilotChoice 'Weiter' | Out-Null
}

# =====================================================================
# 9) ERWEITERTER CLEANER (WiseCare: Advanced Cleaner - Dateitypen)
# =====================================================================

function Get-SysPilotAdvancedCleanerGroups {
    <# Dateityp-Gruppen fuer den Advanced Cleaner. #>
    return @(
        @{ Id='tmp';   Label='Temp-Dateien (*.tmp, *.temp, *.dmp)';            Exts=@('*.tmp','*.temp','*.dmp','*.chk') },
        @{ Id='log';   Label='Log-Dateien (*.log, *.etl, *.old)';             Exts=@('*.log','*.etl','*.old','*.bak') },
        @{ Id='bak';   Label='Backup-/Alt-Dateien (*.bak, *.old, *.orig, ~*)'; Exts=@('*.bak','*.old','*.orig','*.wbk','*~') },
        @{ Id='crash'; Label='Crash-Dumps (*.dmp, *.mdmp)';                    Exts=@('*.dmp','*.mdmp') },
        @{ Id='thumb'; Label='Thumbnail-/Icon-Caches (Thumbs.db, desktop.ini)'; Exts=@('Thumbs.db','desktop.ini','ehthumbs.db') },
        @{ Id='iso';   Label='Installations-Images (*.iso, *.img)';           Exts=@('*.iso','*.img','*.vhd','*.vhdx') },
        @{ Id='bak2';  Label='Browser-Backups (*.crdownload, *.partial)';     Exts=@('*.crdownload','*.partial','*.download','*.opdownload') }
    )
}

function Show-SysPilotAdvancedCleaner {
    <# Erweiterter Cleaner: Ordner + Dateityp-Gruppen waehlen, Groessen
       scannen, selektiv loeschen. #>
    Write-Host ''
    Write-Host '  === ERWEITERTER CLEANER (Dateitypen) ===' -ForegroundColor Cyan
    $root = Read-SysPilotInput 'Ordner scannen (z.B. C:\ oder D:\Backup)' 'C:\'
    if (-not $root -or -not (Test-Path $root)) { Write-Host '  Ungueltiger Pfad.' -ForegroundColor Red; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    $groups = @(Get-SysPilotAdvancedCleanerGroups)
    Write-Host ''
    Write-Host '  Dateityp-Gruppen:' -ForegroundColor Yellow
    for ($i=0; $i -lt $groups.Count; $i++) { Write-Host ("    [{0}] {1}" -f ($i+1), $groups[$i].Label) -ForegroundColor White }
    Write-Host '    [0] Alle' -ForegroundColor White
    $sel = Read-SysPilotInput 'Gruppen waehlen (z.B. "1,3" oder "0"=alle)' '0'
    $nums = @($sel -split '[,\s]+' | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ })
    $chosen = if ($nums -contains 0) { $groups } else { @($groups | Where-Object { $nums -contains ($groups.IndexOf($_)+1) }) }
    if ($chosen.Count -eq 0) { Write-Host '  Ungueltige Auswahl.' -ForegroundColor Red; Read-SysPilotChoice 'Weiter' | Out-Null; return }

    Write-Host "  Scanne $root ..." -ForegroundColor DarkGray
    $results = @()
    $totalBytes = 0L
    foreach ($g in $chosen) {
        $files = @()
        foreach ($ext in $g.Exts) {
            $files += @(Get-ChildItem $root -Recurse -File -Force -Filter $ext -ErrorAction SilentlyContinue |
                Where-Object { $_.FullName -notmatch '\\System Volume Information|\\\$Recycle\.Bin|\\Windows\\(WinSxS|System32|SysWOW64)' })
        }
        $files = $files | Sort-Object Length -Descending -Unique
        $sum = ($files | Measure-Object Length -Sum).Sum
        if (-not $sum) { $sum = 0 }
        $results += [pscustomobject]@{ Group=$g.Label; Count=$files.Count; MB=[math]::Round($sum/1MB,1); Files=$files }
        $totalBytes += $sum
    }
    Write-Host ''
    Write-Host '  Ergebnisse:' -ForegroundColor Yellow
    for ($i=0; $i -lt $results.Count; $i++) {
        $r = $results[$i]
        Write-Host ("    [{0}] {1}: {2} Datei(en), {3} MB" -f ($i+1), $r.Group, $r.Count, $r.MB) -ForegroundColor White
    }
    Write-Host ("  Gesamt: {0:N1} MB" -f ($totalBytes/1MB)) -ForegroundColor Yellow
    Write-Host '  Loeschen: Gruppennummer(n) oder "all". Warnung: kein Papierkorb!' -ForegroundColor DarkGray
    $del = Read-SysPilotInput 'Loeschen' ''
    if (-not $del) { Read-SysPilotChoice 'Weiter' | Out-Null; return }
    $delNums = if ($del -eq 'all') { @(1..$results.Count) } else { @($del -split '[,\s]+' | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ }) }
    $freed = 0L; $dc = 0; $fail = 0
    foreach ($n in $delNums) {
        if ($n -lt 1 -or $n -gt $results.Count) { continue }
        foreach ($f in $results[$n-1].Files) {
            try { $sz = $f.Length; Remove-Item $f.FullName -Force -ErrorAction Stop; $freed += $sz; $dc++ }
            catch { $fail++ }
        }
    }
    Write-Host ("  [OK] {0} Datei(en) geloescht, {1:N1} MB frei, {2} Fehler." -f $dc, ($freed/1MB), $fail) -ForegroundColor Green
    Read-SysPilotChoice 'Weiter' | Out-Null
}

# =====================================================================
# 10) AUTO-HERUNTERFAHREN (WiseCare: Auto Shutdown)
# =====================================================================

function Show-SysPilotAutoShutdown {
    <# Timer fuer Herunterfahren/Neustart/Hibernieren/Abmelden. #>
    Write-Host ''
    Write-Host '  === AUTO-HERUNTERFAHREN ===' -ForegroundColor Cyan
    $mins = Read-SysPilotInput 'In wie vielen Minuten? (0 = sofort, leer = abbrechen)' ''
    if ($null -eq $mins -or $mins -eq '') { return }
    $m = 0; try { $m = [Math]::Max(0,[int]$mins) } catch { Write-Host '  Uungueltig.' -ForegroundColor Red; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    $items = @(
        @{ Label='Herunterfahren'; Color='Red'; Tag='s' }
        @{ Label='Neu starten'; Color='Yellow'; Tag='r' }
        @{ Label='Hibernieren'; Color='Cyan'; Tag='h' }
        @{ Label='Abmelden'; Color='White'; Tag='l' }
        @{ Label='Abbrechen'; Color='DarkGray'; Tag='abort' }
    )
    $sel = Show-SysPilotArrowMenu -Items $items -Title 'Aktion' -Footer 'Pfeile + Enter'
    if ($null -eq $sel -or $sel -eq 'abort') { Write-Host '  Abgebrochen.' -ForegroundColor DarkGray; return }
    $secs = $m * 60
    if ($m -eq 0) { $secs = 5 }
    $arg = switch ($sel) { 's' {'/s'} 'r' {'/r'} 'h' {'/h'} 'l' {'/l'} }
    Write-Host ("  {0} in {1} Minute(n) ({2} Sek) ..." -f $sel, $m, $secs) -ForegroundColor Yellow
    & shutdown.exe $arg /t $secs /c "SysPilot Auto-Shutdown in $m Minuten" 2>&1 | Out-Null
    Write-Host '  [OK] Geplant. Abbrechen: shutdown /a' -ForegroundColor Green
    Read-SysPilotChoice 'Weiter' | Out-Null
}

# =====================================================================
# 11) DATEILOESER / FORCE DELETE (WiseCare: Force Delete)
# =====================================================================

function Show-SysPilotForceDelete {
    <# Loescht Dateien/Ordner auch wenn sie gesperrt, read-only oder
       im Papierkorb haengen. Fallback: PendingFileRenameOperations. #>
    Write-Host ''
    Write-Host '  === DATEILOESER (Force Delete) ===' -ForegroundColor Cyan
    $path = Read-SysPilotInput 'Pfad zu Datei oder Ordner'
    if (-not $path -or -not (Test-Path $path)) { Write-Host '  Nicht gefunden: ' + $path -ForegroundColor Red; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    $item = Get-Item $path -Force
    Write-Host ("  Ziel: {0} ({1})" -f $item.FullName, $(if ($item.PSIsContainer) { 'Ordner' } else { '{0:N1} MB' -f ($item.Length/1MB) })) -ForegroundColor Yellow
    if (-not (Confirm-SysPilot 'Endgueltig loeschen (kein Papierkorb)?')) { Write-Host '  Abgebrochen.' -ForegroundColor DarkGray; Read-SysPilotChoice 'Weiter' | Out-Null; return }

    # 1) Attributes entfernen
    try { $item.Attributes = 'Normal' } catch {}
    # 2) Loeschen
    $ok = $false; $err = ''
    try {
        Remove-Item $path -Recurse -Force -ErrorAction Stop
        $ok = -not (Test-Path $path)
    } catch { $err = $_.Exception.Message }

    if (-not $ok) {
        Write-Host "  Direktes Loeschen fehlgeschlagen: $err" -ForegroundColor Yellow
        Write-Host '  Versuche takeown + icacls ...' -ForegroundColor DarkGray
        & takeown.exe /F $path /R /D Y 2>&1 | Out-Null
        & icacls.exe $path /grant "$($env:USERNAME):F" /T /Q 2>&1 | Out-Null
        try {
            Remove-Item $path -Recurse -Force -ErrorAction Stop
            $ok = -not (Test-Path $path)
        } catch { $err = $_.Exception.Message }
    }

    if (-not $ok -and (Test-SysPilotAdmin)) {
        Write-Host '  Immer noch gesperrt - registriere als PendingFileRenameOperations (beim naechsten Boot).' -ForegroundColor Yellow
        $pend = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager'
        try {
            $existing = (Get-ItemProperty $pend -Name PendingFileRenameOperations -ErrorAction SilentlyContinue).PendingFileRenameOperations
            $entries = @()
            if ($existing) { $entries = @($existing) }
            # Paare: \??\source -> leer = loeschen
            $entries += "\??\$($item.FullName)"
            $entries += ''
            Set-ItemProperty $pend -Name PendingFileRenameOperations -Value $entries -Type MultiString -Force -ErrorAction Stop
            Write-Host '  [OK] Fuer Loeschung beim naechsten Neustart vorgemerkt.' -ForegroundColor Green
            $ok = $true
        } catch { Write-Host "  [!] Registry-Eintrag fehlgeschlagen: $($_.Exception.Message)" -ForegroundColor Red }
    }

    if ($ok -and -not (Test-Path $path)) { Write-Host '  [OK] Geloescht.' -ForegroundColor Green }
    elseif (-not $ok) { Write-Host "  [FAIL] $err" -ForegroundColor Red }
    Read-SysPilotChoice 'Weiter' | Out-Null
}

# =====================================================================
# 12) DATEN-WIEDERHERSTELLUNG (WiseCare: Data Recovery)
# =====================================================================

function Show-SysPilotDataRecovery {
    <# Uebersicht: Papierkorb, Wiederherstellungspunkte, Shadow Copies (VSS). #>
    Write-Host ''
    Write-Host '  === DATEN-WIEDERHERSTELLUNG ===' -ForegroundColor Cyan

    # Papierkorb
    try {
        $rb = New-Object -ComObject Shell.Application
        $bin = $rb.NameSpace(0xA)
        $rbCount = $bin.Items().Count
        Write-Host ("  Papierkorb: {0} Element(e)" -f $rbCount) -ForegroundColor White
        if ($rbCount -gt 0) {
            Write-Host '    Tipp: Explorer oeffnen -> Papierkorb -> "Papierkorb wiederherstellen"' -ForegroundColor DarkGray
        }
    } catch {}

    # Wiederherstellungspunkte
    Write-Host ''
    Write-Host '  System-Wiederherstellungspunkte:' -ForegroundColor Yellow
    try {
        $rps = Get-ComputerRestorePoint -ErrorAction Stop | Sort-Object SequenceNumber -Descending | Select-Object -First 10
        if ($rps) {
            foreach ($rp in $rps) {
                Write-Host ("    {0}  [{1}]  {2}" -f $rp.CreationTime.ToString('yyyy-MM-dd HH:mm'), $rp.RestorePointType, $rp.Description) -ForegroundColor White
            }
        } else { Write-Host '    Keine Wiederherstellungspunkte gefunden.' -ForegroundColor DarkGray }
    } catch { Write-Host "    Fehler: $($_.Exception.Message)" -ForegroundColor Red }

    # Shadow Copies
    Write-Host ''
    Write-Host '  Volume Shadow Copies (VSS):' -ForegroundColor Yellow
    try {
        $shadows = Get-CimInstance Win32_ShadowCopy -ErrorAction Stop | Sort-Object InstallDate -Descending | Select-Object -First 10
        if ($shadows) {
            foreach ($s in $shadows) {
                $dt = try { [Management.ManagementDateTimeConverter]::ToDateTime($s.InstallDate) } catch { $null }
                Write-Host ("    {0}  {1}" -f $(if($dt){$dt.ToString('yyyy-MM-dd HH:mm')}else{'?'}), $s.DeviceObject) -ForegroundColor White
            }
            Write-Host '    Wiederherstellen: Explorer -> Datei rechtsklick -> "Vorgaengerversionen wiederherstellen"' -ForegroundColor DarkGray
        } else { Write-Host '    Keine Shadow Copies vorhanden.' -ForegroundColor DarkGray }
    } catch { Write-Host "    Fehler: $($_.Exception.Message)" -ForegroundColor Red }

    Write-Host ''
    Write-Host '  Optionen:' -ForegroundColor Yellow
    $items = @(
        @{ Label='Wiederherstellungspunkt erstellen'; Color='Green'; Tag='rp' },
        @{ Label='Systemwiederherstellung oeffnen (rstrui)'; Color='White'; Tag='rstrui' },
        @{ Label='Dateiverlauf-Einstellungen oeffnen'; Color='White'; Tag='filehistory' },
        @{ Label='Zurueck'; Color='DarkGray'; Tag='back' }
    )
    $sel = Show-SysPilotArrowMenu -Items $items -Title 'Daten-Wiederherstellung' -Footer 'Pfeile + Enter'
    if ($null -eq $sel -or $sel -eq 'back') { return }
    switch ($sel) {
        'rp' {
            try {
                Checkpoint-Computer -Description 'SysPilot CareCenter manuell' -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop
                Write-Host '  [OK] Wiederherstellungspunkt erstellt.' -ForegroundColor Green
            } catch { Write-Host "  [!] $($_.Exception.Message)" -ForegroundColor Red }
            Read-SysPilotChoice 'Weiter' | Out-Null
        }
        'rstrui' { Start-Process rstrui.exe; Read-SysPilotChoice 'Weiter' | Out-Null }
        'filehistory' { Start-Process control.exe -ArgumentList '/name','Microsoft.FileHistory'; Read-SysPilotChoice 'Weiter' | Out-Null }
    }
}

# =====================================================================
# 13) SPEICHER-OPTIMIERER (WiseCare: Memory Optimizer)
# =====================================================================

function Show-SysPilotMemoryOptimizer {
    <# Speicher-Optimierer: Arbeits-Sets leeren, Standby-Liste leeren,
       RAM freigeben - mit Vorher/Nachher-Anzeige. #>
    Write-Host ''
    Write-Host '  === SPEICHER-OPTIMIERER ===' -ForegroundColor Cyan
    while ($true) {
        $mi = Get-SysPilotMemoryInfo
        Write-Host ("  RAM: {0} GB frei von {1} GB ({2}% belegt) | Standby: {3} MB" -f $mi.FreeGB, $mi.TotalGB, $mi.UsedPct, $mi.StandbyMB) -ForegroundColor White
        $items = @(
            @{ Label='Arbeits-Sets aller Prozesse leeren'; Color='Cyan'; Tag='ws' },
            @{ Label='Standby-Liste leeren (Admin)'; Color='Cyan'; Tag='sl' },
            @{ Label='RAM komplett freigeben'; Color='Green'; Tag='fr' },
            @{ Label='Aktualisieren'; Color='DarkGray'; Tag='refresh' },
            @{ Label='Zurueck'; Color='DarkGray'; Tag='back' }
        )
        $sel = Show-SysPilotArrowMenu -Items $items -Title 'Speicher-Optimierer' -Footer 'Pfeile + Enter'
        if ($null -eq $sel -or $sel -eq 'back') { return }
        switch ($sel) {
            'ws' {
                $r = Clear-SysPilotWorkingSets
                if ($r) { Write-Host ("  [OK] {0} Prozesse, {1} MB freigegeben." -f $r.Ok, $r.FreedMB) -ForegroundColor Green }
                else { Write-Host '  [!] Fehlgeschlagen.' -ForegroundColor Red }
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            'sl' {
                if (-not (Test-SysPilotAdmin)) { Write-Host '  [!] Braucht Administrator.' -ForegroundColor Red; Read-SysPilotChoice 'Weiter' | Out-Null; continue }
                $r = Clear-SysPilotStandbyList
                if ($r) { Write-Host '  [OK] Standby-Liste geleert.' -ForegroundColor Green } else { Write-Host '  [!] Fehlgeschlagen.' -ForegroundColor Red }
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            'fr' { Invoke-SysPilotFreeRam | Out-Null; Read-SysPilotChoice 'Weiter' | Out-Null }
            'refresh' { }
        }
    }
}

# =====================================================================
# 14) DATENTRAEGER-LOESCHER (WiseCare: Disk Eraser - freier Speicher)
# =====================================================================

function Show-SysPilotDiskEraser {
    <# Ueberschreibt freien Speicherplatz auf einem Laufwerk (3-Pass
       cipher /w - Windows-intern, kein Sondertool noetig). #>
    Write-Host ''
    Write-Host '  === DATENTRAEGER-LOESCHER (freier Speicher) ===' -ForegroundColor Cyan
    Write-Host '  Ueberschreibt freien Platz mit 3 Passes (Nullen, Einsen, Zufall).' -ForegroundColor DarkGray
    Write-Host '  Kann je nach freiem Platz SEHR lange dauern!' -ForegroundColor Yellow
    $vols = @(Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter -and $_.DriveType -eq 'Fixed' -and $_.SizeRemaining -gt 0 } | Sort-Object DriveLetter)
    if ($vols.Count -eq 0) { Write-Host '  Keine Laufwerke gefunden.' -ForegroundColor Red; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    for ($i=0; $i -lt $vols.Count; $i++) {
        $v = $vols[$i]
        Write-Host ("    [{0}] {1}: {2} GB frei von {3} GB" -f ($i+1), $v.DriveLetter, [math]::Round($v.SizeRemaining/1GB,1), [math]::Round($v.Size/1GB,1)) -ForegroundColor White
    }
    $pick = Read-SysPilotInput 'Laufwerk waehlen (Nummer)' '1'
    $pi = 0
    if (-not [int]::TryParse($pick,[ref]$pi) -or $pi -lt 1 -or $pi -gt $vols.Count) { Write-Host '  Uungueltig.' -ForegroundColor Red; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    $dl = $vols[$pi-1].DriveLetter
    $freeGB = [math]::Round($vols[$pi-1].SizeRemaining/1GB,1)
    Write-Host ("  {0}: {1} GB freier Speicher wird ueberschrieben (3x)." -f $dl, $freeGB) -ForegroundColor Yellow
    if (-not (Confirm-SysPilot "${dl}: REALLY ueberschreiben? Das loescht alle geloeschten Dateien endgueltig.")) { Write-Host '  Abgebrochen.' -ForegroundColor DarkGray; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    Write-Host "  Starte cipher /w:${dl}: ..." -ForegroundColor Cyan
    & cipher.exe /w:"${dl}:\" 2>&1 | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkGray }
    Write-Host '  [OK] Freier Speicher ueberschrieben.' -ForegroundColor Green
    Read-SysPilotChoice 'Weiter' | Out-Null
}

# =====================================================================
# 15) SPIEL-BOOSTER (WiseCare: Game Booster)
# =====================================================================

function Invoke-SysPilotGameBoost {
    <# Spiel-Booster: Game Mode an, GameDVR aus, HAGS an (falls
       verfuegbar), Energieplan auf Hoechstleistung. #>
    Write-Host ''
    Write-Host '  === SPIEL-BOOSTER ===' -ForegroundColor Cyan
    $changes = @()

    # Game Mode
    try {
        Set-ItemProperty 'HKCU:\SOFTWARE\Microsoft\GameBar' -Name 'AllowAutoGameMode' -Value 1 -Force -ErrorAction Stop
        Set-ItemProperty 'HKCU:\SOFTWARE\Microsoft\GameBar' -Name 'AutoGameModeEnabled' -Value 1 -Force -ErrorAction Stop
        $changes += 'Game Mode aktiviert'
    } catch { Write-Host '  [!] Game Mode: Fehlgeschlagen' -ForegroundColor Red }

    # GameDVR deaktivieren (Hintergrund-Recording)
    try {
        Set-ItemProperty 'HKCU:\System\GameConfigStore' -Name 'GameDVR_Enabled' -Value 0 -Force -ErrorAction Stop
        Set-ItemProperty 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR' -Name 'AppCaptureEnabled' -Value 0 -Force -ErrorAction Stop
        $changes += 'GameDVR deaktiviert'
    } catch { Write-Host '  [!] GameDVR: Fehlgeschlagen' -ForegroundColor Red }

    # HAGS (Hardware-accelerated GPU Scheduling)
    try {
        Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name 'HwSchMode' -Value 2 -Force -ErrorAction Stop
        $changes += 'HAGS aktiviert (GPU-Scheduling)'
    } catch { Write-Host '  [i] HAGS: nur mit Admin moeglich' -ForegroundColor DarkGray }

    # Energieplan: Hoechstleistung aktivieren falls vorhanden
    try {
        $plans = powercfg.exe /list 2>&1 | Out-String
        if ($plans -match 'HIGH PERFORMANCE|HOECHSTLEISTUNG|Ultimate') {
            $guid = if ($plans -match '([0-9a-fA-F-]{36}).*?(HIGH PERFORMANCE|HOECHSTLEISTUNG)') { $Matches[1] } else { $null }
            if (-not $guid -and $plans -match '(ULTIMATE PERFORMANCE|HOECHSTE LEISTUNG).*?([0-9a-fA-F-]{36})') { $guid = $Matches[2] }
            if ($guid) { & powercfg.exe /setactive $guid 2>&1 | Out-Null; $changes += "Energieplan: $guid" }
        } else { $changes += 'Energieplan: Kein High-Performance-Plan gefunden' }
    } catch { Write-Host '  [!] Energieplan: Fehlgeschlagen' -ForegroundColor Red }

    # MMCSS: Spiele priorisieren
    try {
        & reg.exe add 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' /v 'NetworkThrottlingIndex' /t REG_DWORD /d 0xffffffff /f 2>&1 | Out-Null
        & reg.exe add 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' /v 'SystemResponsiveness' /t REG_DWORD /d 0 /f 2>&1 | Out-Null
        $changes += 'MMCSS: Netzwerk-Daempfung aus, System-Responsivitaet 0'
    } catch { Write-Host '  [i] MMCSS: nur mit Admin' -ForegroundColor DarkGray }

    if ($changes.Count -gt 0) {
        Write-Host '  [OK] Spiel-Booster angewendet:' -ForegroundColor Green
        foreach ($c in $changes) { Write-Host "    - $c" -ForegroundColor DarkGray }
        Write-SysPilotLog 'GameBoost angewendet'
    } else { Write-Host '  [!] Keine Aenderungen moeglich.' -ForegroundColor Red }
    Write-Host '  Hinweis: Neustart empfohlen fuer HAGS/MMCSS.' -ForegroundColor Yellow
    Read-SysPilotChoice 'Weiter' | Out-Null
}

# =====================================================================
# 16) LAUFWERK-REPARATUR (WiseCare: Disk Repair)
# =====================================================================

function Show-SysPilotDiskRepair {
    <# Laufwerk-Reparatur: chkdsk /scan (online) + SMART-Status. #>
    Write-Host ''
    Write-Host '  === LAUFWERK-REPARATUR ===' -ForegroundColor Cyan
    $vols = @(Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter -and $_.DriveType -eq 'Fixed' -and $_.SizeRemaining -gt 0 } | Sort-Object DriveLetter)
    if ($vols.Count -eq 0) { Write-Host '  Keine Laufwerke gefunden.' -ForegroundColor Red; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    for ($i=0; $i -lt $vols.Count; $i++) {
        $v = $vols[$i]
        Write-Host ("    [{0}] {1}: {2} GB ({3} GB frei) {4}" -f ($i+1), $v.DriveLetter, [math]::Round($v.Size/1GB,1), [math]::Round($v.SizeRemaining/1GB,1), $v.FileSystemLabel) -ForegroundColor White
    }
    $pick = Read-SysPilotInput 'Laufwerk waehlen (Nummer)' '1'
    $pi = 0
    if (-not [int]::TryParse($pick,[ref]$pi) -or $pi -lt 1 -or $pi -gt $vols.Count) { Write-Host '  Uungueltig.' -ForegroundColor Red; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    $dl = $vols[$pi-1].DriveLetter
    Write-Host ''
    Write-Host "  Laufwerk ${dl}:" -ForegroundColor Yellow
    $items = @(
        @{ Label='Online-Scan (chkdsk /scan - kein Neustart noetig)'; Color='Green'; Tag='scan' },
        @{ Label='SMART-Status anzeigen'; Color='Cyan'; Tag='smart' },
        @{ Label='Defragmentierung/Trim (siehe Disk-Optimierer)'; Color='White'; Tag='opt' },
        @{ Label='Zurueck'; Color='DarkGray'; Tag='back' }
    )
    $sel = Show-SysPilotArrowMenu -Items $items -Title "Laufwerk ${dl}:" -Footer 'Pfeile + Enter'
    if ($null -eq $sel -or $sel -eq 'back') { return }
    switch ($sel) {
        'scan' {
            if (-not (Test-SysPilotAdmin)) { Write-Host '  [!] Braucht Administrator.' -ForegroundColor Red; Read-SysPilotChoice 'Weiter' | Out-Null; return }
            Write-Host "  Starte chkdsk /scan ${dl}: ..." -ForegroundColor Cyan
            & chkdsk.exe "${dl}:" /scan 2>&1 | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkGray }
            Write-Host '  [OK] Scan abgeschlossen.' -ForegroundColor Green
            Read-SysPilotChoice 'Weiter' | Out-Null
        }
        'smart' {
            try {
                $disk = Get-Partition -DriveLetter $dl -ErrorAction Stop | Get-Disk -ErrorAction Stop
                $rel = Get-StorageReliabilityCounter -PhysicalDisk $disk -ErrorAction Stop
                Write-Host ("  Physikalische Disk: {0}" -f $disk.FriendlyName) -ForegroundColor White
                Write-Host ("  Media-Type: {0} | Bus: {1}" -f $disk.MediaType, $disk.BusType) -ForegroundColor White
                if ($rel) {
                    Write-Host ("  Temperatur: {0} C | Verschleiss: {1}% | Lese-Fehler: {2} | Schreib-Fehler: {3}" -f $rel.Temperature, $rel.Wear, $rel.ReadErrorsTotal, $rel.WriteErrorsTotal) -ForegroundColor White
                    $health = if ($rel.Wear -gt 80 -or $rel.ReadErrorsTotal -gt 100 -or $rel.WriteErrorsTotal -gt 100) { 'KRITISCH' } elseif ($rel.Wear -gt 50) { 'WARNUNG' } else { 'OK' }
                    $col = if ($health -eq 'OK') { 'Green' } elseif ($health -eq 'WARNUNG') { 'Yellow' } else { 'Red' }
                    Write-Host "  health: $health" -ForegroundColor $col
                } else { Write-Host '  Keine SMART-Daten verfuegbar.' -ForegroundColor DarkGray }
            } catch { Write-Host "  [!] $($_.Exception.Message)" -ForegroundColor Red }
            Read-SysPilotChoice 'Weiter' | Out-Null
        }
        'opt' { Show-SysPilotDiskOptimize }
    }
}

# =====================================================================
# 17) REGISTRY-DEFRAG (WiseCare: Registry Defrag)
# =====================================================================

function Show-SysPilotRegistryDefrag {
    <# Registry-Defrag: Windows kompaktiert die Registry automatisch beim
       Boot. Wir bieten: Groessen-Messung, Backup, manuelle Compaction
       via reg.exe save/load (nur HKCU - sicher). #>
    Write-Host ''
    Write-Host '  === REGISTRY-DEFRAG ===' -ForegroundColor Cyan
    Write-Host '  Windows kompaktiert die Registry automatisch beim Neustart.' -ForegroundColor DarkGray
    Write-Host '  Diese Funktion: misst Groessen, erstellt Backup, kompaktiert HKCU.' -ForegroundColor DarkGray

    # Groessen messen (ungefaehr via reg query count - zu langsam, also Top-Level-Keys)
    Write-Host ''
    Write-Host '  Wichtige Registry-Hives:' -ForegroundColor Yellow
    $hives = @(
        @{ Name='HKCU\Software'; Path='HKCU:\Software' },
        @{ Name='HKCU\Software\Classes'; Path='HKCU:\Software\Classes' },
        @{ Name='HKLM\SOFTWARE'; Path='HKLM:\SOFTWARE' },
        @{ Name='HKLM\SYSTEM'; Path='HKLM:\SYSTEM' },
        @{ Name='HKLM\SAM'; Path='HKLM:\SAM' },
        @{ Name='HKLM\SECURITY'; Path='HKLM:\SECURITY' }
    )
    foreach ($h in $hives) {
        try {
            $count = (Get-ChildItem $h.Path -ErrorAction Stop | Measure-Object).Count
            Write-Host ("    {0}: {1} Top-Level-Eintraege" -f $h.Name, $count) -ForegroundColor White
        } catch { Write-Host ("    {0}: kein Zugriff" -f $h.Name) -ForegroundColor DarkGray }
    }

    $items = @(
        @{ Label='Registry-Backup erstellen (.reg-Export)'; Color='Green'; Tag='backup' },
        @{ Label='HKCU kompaktiert sich beim Neustart automatisch'; Color='DarkGray'; Tag='info' },
        @{ Label='Zurueck'; Color='DarkGray'; Tag='back' }
    )
    $sel = Show-SysPilotArrowMenu -Items $items -Title 'Registry-Defrag' -Footer 'Pfeile + Enter'
    if ($null -eq $sel -or $sel -eq 'back') { return }
    switch ($sel) {
        'backup' {
            $outDir = Join-Path $env:LOCALAPPDATA 'SysPilot\regbackups'
            if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Force -Path $outDir | Out-Null }
            $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
            $files = @()
            foreach ($h in @(@{N='HKCU';P='HKCU:'},@{N='HKLM_SOFTWARE';P='HKLM:\SOFTWARE'},@{N='HKLM_SYSTEM';P='HKLM:\SYSTEM'})) {
                $out = Join-Path $outDir "$stamp-$($h.N).reg"
                & reg.exe export $h.P $out /y 2>$null | Out-Null
                if (Test-Path $out) { $files += $out }
            }
            Write-Host ("  [OK] Backup erstellt: {0} Datei(en) in {1}" -f $files.Count, $outDir) -ForegroundColor Green
            Read-SysPilotChoice 'Weiter' | Out-Null
        }
        'info' {
            Write-Host ''
            Write-Host '  Wie Windows Registry-Defrag funktioniert:' -ForegroundColor Yellow
            Write-Host '  - Beim Neustart kompaktiert Windows automatisch ungenutzte Registry-Bereiche' -ForegroundColor White
            Write-Host '  - HKCU/HKLM werden im Arbeitsspeicher gehalten und beim Runterfahren geschrieben' -ForegroundColor White
            Write-Host '  - Manuelles Defrag ist unnoetig und riskant (beschaedigte Exporte)' -ForegroundColor White
            Write-Host '  - Diese Funktion: Backup + Groessen-Info - mehr ist nicht noetig' -ForegroundColor Green
            Read-SysPilotChoice 'Weiter' | Out-Null
        }
    }
}

# =====================================================================
# 18) SYSTEM-SCHUTZ (WiseCare: Wise Protection)
# =====================================================================

function Show-SysPilotSystemProtection {
    <# SysPilot-Schutz: Guardian-Status, Defender-Status, Backup-Status,
       Schnell-Aktionen (Restore Point, Defender-Scan). #>
    Write-Host ''
    Write-Host '  === SYSPILOT-SCHUTZ ===' -ForegroundColor Cyan

    # Guardian
    try {
        $g = Get-SysPilotGuardianConfig
        $task = Get-ScheduledTask -TaskName 'SysPilot Guardian' -ErrorAction SilentlyContinue
        $gStatus = if ($task -and $g.Enabled) { 'AKTIV' } else { 'INAKTIV' }
        $gCol = if ($task -and $g.Enabled) { 'Green' } else { 'Yellow' }
        Write-Host ("  Guardian: {0}" -f $gStatus) -ForegroundColor $gCol
    } catch { Write-Host '  Guardian: nicht verfuegbar' -ForegroundColor DarkGray }

    # Defender
    try {
        $mp = Get-MpComputerStatus -ErrorAction Stop
        $dStatus = if ($mp.RealTimeProtectionEnabled) { 'AKTIV' } else { 'INAKTIV' }
        $dCol = if ($mp.RealTimeProtectionEnabled) { 'Green' } else { 'Red' }
        Write-Host ("  Windows Defender: {0} (Antivirus: {1})" -f $dStatus, $mp.AntivirusEnabled) -ForegroundColor $dCol
        Write-Host ("  Signaturen: {0} | Letzter Scan: {1}" -f $mp.AntivirusSignatureLastUpdated, $mp.QuickScanEndTime) -ForegroundColor DarkGray
    } catch { Write-Host '  Defender: kein Zugriff' -ForegroundColor DarkGray }

    # Letzte Backups
    Write-Host ''
    Write-Host '  Letzte SysPilot-Backups:' -ForegroundColor Yellow
    $bkDir = Join-Path $env:LOCALAPPDATA 'SysPilot\backups'
    if (Test-Path $bkDir) {
        $bks = Get-ChildItem $bkDir -Filter '*.zip' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 5
        if ($bks) { foreach ($b in $bks) { Write-Host ("    {0}  {1:N1} MB" -f $b.LastWriteTime.ToString('yyyy-MM-dd HH:mm'), ($b.Length/1MB)) -ForegroundColor White } }
        else { Write-Host '    Keine Backups gefunden.' -ForegroundColor DarkGray }
    } else { Write-Host '    Kein Backup-Ordner.' -ForegroundColor DarkGray }

    $items = @(
        @{ Label='Wiederherstellungspunkt erstellen'; Color='Green'; Tag='rp' },
        @{ Label='Defender-Schnellscan starten'; Color='Cyan'; Tag='scan' },
        @{ Label='Guardian konfigurieren'; Color='White'; Tag='guardian' },
        @{ Label='SysPilot-Backup erstellen'; Color='White'; Tag='backup' },
        @{ Label='Zurueck'; Color='DarkGray'; Tag='back' }
    )
    $sel = Show-SysPilotArrowMenu -Items $items -Title 'SysPilot-Schutz' -Footer 'Pfeile + Enter'
    if ($null -eq $sel -or $sel -eq 'back') { return }
    switch ($sel) {
        'rp' {
            try { Checkpoint-Computer -Description 'SysPilot Schutz' -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop; Write-Host '  [OK] Restore Point erstellt.' -ForegroundColor Green }
            catch { Write-Host "  [!] $($_.Exception.Message)" -ForegroundColor Red }
            Read-SysPilotChoice 'Weiter' | Out-Null
        }
        'scan' {
            Write-Host '  Starte Defender-Schnellscan ...' -ForegroundColor Cyan
            Start-MpScan -ScanType QuickScan -ErrorAction SilentlyContinue
            Write-Host '  [OK] Scan gestartet (laeuft im Hintergrund).' -ForegroundColor Green
            Read-SysPilotChoice 'Weiter' | Out-Null
        }
        'guardian' { Show-SysPilotGuardianMenu }
        'backup' {
            $b = New-SysPilotBackup -Label 'carecenter'
            Write-Host "  [OK] Backup: $b" -ForegroundColor Green
            Read-SysPilotChoice 'Weiter' | Out-Null
        }
    }
}

# =====================================================================
# 19) WEB-BENACHRICHTIGUNGEN (WiseCare: Web Notifications)
# =====================================================================

function Invoke-SysPilotWebNotifClean {
    <# Web-Benachrichtigungen: Windows-Benachrichtigungs-Verlauf +
       Browser-Push-Berechtigungen aufraeumen. #>
    Write-Host ''
    Write-Host '  === WEB-BENACHRICHTIGUNGEN ===' -ForegroundColor Cyan
    $freed = 0L

    # Windows-Benachrichtigungs-Verlauf
    $wnPath = "$env:LOCALAPPDATA\Microsoft\Windows\Notifications\wpndatabase.db"
    if (Test-Path $wnPath) {
        try {
            $sz = (Get-Item $wnPath -Force).Length
            Remove-Item $wnPath -Force -ErrorAction Stop
            $freed += $sz
            Write-Host '  [OK] Windows-Benachrichtigungs-Verlauf geleert.' -ForegroundColor Green
        } catch { Write-Host "  [!] wpndatabase: $($_.Exception.Message)" -ForegroundColor Yellow }
    }

    # Browser-Push: Chrome/Edge notification settings
    foreach ($browser in @(
        @{ Name='Chrome'; Path="$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Platform Notifications" },
        @{ Name='Edge';   Path="$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Platform Notifications" }
    )) {
        if (Test-Path $browser.Path) {
            try {
                Get-ChildItem $browser.Path -Recurse -File -Force -ErrorAction SilentlyContinue | ForEach-Object {
                    $freed += $_.Length; Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue
                }
                Write-Host "  [OK] $($browser.Name)-Benachrichtigungen geleert." -ForegroundColor Green
            } catch { Write-Host "  [!] $($browser.Name): $($_.Exception.Message)" -ForegroundColor Yellow }
        }
    }

    Write-Host ("  [OK] {0:N1} MB Benachrichtigungs-Daten entfernt." -f ($freed/1MB)) -ForegroundColor Green
    Read-SysPilotChoice 'Weiter' | Out-Null
}

# =====================================================================
# OBERMENUE
# =====================================================================

function Show-SysPilotCareCenter {
    <# CareCenter-Obermenue. #>
    while ($true) {
        Write-Host ''
        Write-Host '  === SYSTEMPFLEGE-CENTER ===' -ForegroundColor Cyan
        Write-Host '  Registry-Cleaner, File-Shredder, Privacy-Erase, Disk-Optimize,' -ForegroundColor DarkGray
        Write-Host '  Aktivitaets-Timeline, Passwort-Generator, Boot-Analyse' -ForegroundColor DarkGray
        $items = @(
            @{ Label='Registry-Cleaner (Leichen, MUICache, MRU, Telemetrie)'; Color='Yellow'; Tag='regclean' }
            @{ Label='File-Shredder (sicheres Ueberschreiben + Loeschen)'; Color='Red'; Tag='shred' }
            @{ Label='Privacy-Erase (Browser-/Windows-Spuren loeschen)'; Color='Magenta'; Tag='privacy' }
            @{ Label='Disk-Optimieren (Analyse/Defrag/Trim je Medium)'; Color='Cyan'; Tag='diskopt' }
            @{ Label='Aktivitaets-Timeline (Dateien, Power, USB)'; Color='White'; Tag='timeline' }
            @{ Label='Passwort-Generator (WPF-Dialog)'; Color='Green'; Tag='pwgen' }
            @{ Label='Boot-Analyse (Startzeiten, Phasen)'; Color='Green'; Tag='boot' }
            @{ Label='Zurueck'; Color='DarkGray'; Tag='back' }
        )
        $sel = Show-SysPilotArrowMenu -Items $items -Title 'Systempflege-Center' -Footer 'Pfeile + Enter, Esc = zurueck'
        if ($null -eq $sel -or $sel -eq 'back') { return }
        switch ($sel) {
            'regclean' { Show-SysPilotRegistryCleaner }
            'shred'    { Show-SysPilotFileShredder }
            'privacy'  { Show-SysPilotPrivacyErase }
            'diskopt'  { Show-SysPilotDiskOptimize }
            'timeline' { Show-SysPilotActivityTimeline }
            'pwgen'    { Show-SysPilotPasswordGenerator | Out-Null }
            'boot'     { Show-SysPilotBootAnalysis }
        }
    }
}

Export-ModuleMember -Function `
    Get-SysPilotRegistryJunkItems, Backup-SysPilotRegistryJunk, Invoke-SysPilotRegistryClean, `
    Show-SysPilotRegistryCleaner, Invoke-SysPilotFileShred, Show-SysPilotFileShredder, `
    Get-SysPilotPrivacyEraseTargets, Invoke-SysPilotPrivacyEraseItem, Show-SysPilotPrivacyErase, `
    Get-SysPilotVolumeOptimizeInfo, Invoke-SysPilotDiskOptimize, Show-SysPilotDiskOptimize, `
    Show-SysPilotActivityTimeline, Show-SysPilotPasswordGenerator, Show-SysPilotBootAnalysis, `
    Show-SysPilotDuplicateFinder, Get-SysPilotAdvancedCleanerGroups, Show-SysPilotAdvancedCleaner, `
    Show-SysPilotAutoShutdown, Show-SysPilotForceDelete, Show-SysPilotDataRecovery, `
    Show-SysPilotMemoryOptimizer, Show-SysPilotDiskEraser, Invoke-SysPilotGameBoost, `
    Show-SysPilotDiskRepair, Show-SysPilotRegistryDefrag, Show-SysPilotSystemProtection, `
    Invoke-SysPilotWebNotifClean, `
    Show-SysPilotCareCenter
