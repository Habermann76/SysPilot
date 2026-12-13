# SysPilot - Toolbox: Alle Werkzeuge nach Kategorie, mit ehrlichen Erklaerungen.
# Vorbild Advanced SystemCare Toolbox - aber kostenlos, ohne Werbung, ohne Abo.
#Requires -Version 5.1

# ---------- Neue Mini-Werkzeuge ----------

function Get-SysPilotProfileDirs {
    <# Stack-basierte Ordner-Enumeration mit echtem Pruning: ausgeschlossene Ordner
       (.git, node_modules, AppData ...) werden gar nicht erst betreten.
       Get-ChildItem -Recurse wuerde sie trotz Filter erst komplett auflisten.
       MaxDepth begrenzt die Tiefe (OneDrive-Ordner koennen riesig sein). #>
    param([string[]]$Roots, [switch]$FilesToo, [int]$MaxDepth = 4)
    $skipDirs = @('.git', 'node_modules', '.vscode', '.cache', 'AppData', '$Recycle.Bin')
    $stack = New-Object System.Collections.Generic.Stack[PSCustomObject]
    foreach ($r in $Roots) { if (Test-Path $r) { $stack.Push([PSCustomObject]@{ Path = $r; Depth = 0 }) } }
    while ($stack.Count -gt 0) {
        $cur = $stack.Pop()
        if ($cur.Depth -ge $MaxDepth) { continue }
        $items = Get-ChildItem $cur.Path -Force -ErrorAction SilentlyContinue
        foreach ($i in $items) {
            if ($i.PSIsContainer) {
                if ($skipDirs -notcontains $i.Name) {
                    $stack.Push([PSCustomObject]@{ Path = $i.FullName; Depth = $cur.Depth + 1 })
                    $i  # Ordner selbst auch liefern
                }
            } elseif ($FilesToo) {
                $i
            }
        }
    }
}

function Find-SysPilotLargeFiles {
    <# Findet die groessten Dateien im Benutzerprofil (Downloads, Dokumente, Videos, Bilder, Desktop). #>
    param([int]$Top = 20, [int]$MinMB = 100)
    $roots = @(
        "$env:USERPROFILE\Downloads",
        [Environment]::GetFolderPath('MyDocuments'),
        [Environment]::GetFolderPath('MyVideos'),
        [Environment]::GetFolderPath('MyPictures'),
        [Environment]::GetFolderPath('Desktop')
    ) | Select-Object -Unique
    $minBytes = $MinMB * 1MB
    $files = @(Get-SysPilotProfileDirs -Roots $roots -FilesToo -MaxDepth 6 |
        Where-Object { -not $_.PSIsContainer -and $_.Length -ge $minBytes })
    return @($files | Sort-Object Length -Descending | Select-Object -First $Top | ForEach-Object {
        [PSCustomObject]@{
            Name   = $_.Name
            Pfad   = $_.FullName
            SizeMB = [math]::Round($_.Length / 1MB)
            Alter  = [math]::Round(((Get-Date) - $_.LastWriteTime).TotalDays)
        }
    })
}

function Find-SysPilotEmptyFolders {
    <# Findet leere Ordner im Benutzerprofil (Ueberreste deinstallierter Programme). #>
    param([int]$Max = 50)
    $roots = @(
        [Environment]::GetFolderPath('Desktop'),
        [Environment]::GetFolderPath('MyDocuments'),
        [Environment]::GetFolderPath('MyVideos'),
        [Environment]::GetFolderPath('MyPictures'),
        [Environment]::GetFolderPath('MyMusic'),
        "$env:USERPROFILE\Downloads"
    ) | Select-Object -Unique
    $empty = @()
    foreach ($d in (Get-SysPilotProfileDirs -Roots $roots -MaxDepth 3)) {
        if ($empty.Count -ge $Max) { break }
        $content = Get-ChildItem $d.FullName -Force -ErrorAction SilentlyContinue
        if (-not $content) { $empty += $d.FullName }
    }
    return $empty
}

function Show-SysPilotSecurityCheck {
    <# Sicherheits-Check: Defender, Firewall, UAC, SMBv1, PSv2, Neustart - mit Erklaerungen. #>
    Write-SysPilotHeader 'Sicherheits-Check'
    $sec = Get-SysPilotSecurityStatus

    Write-Host '  VIRENSCHUTZ' -ForegroundColor Cyan
    if ($sec.OtherAv.Count -gt 0) {
        Write-Host "    [OK] Aktiv: $($sec.OtherAv -join ', ')" -ForegroundColor Green
    } elseif ($sec.AvService -eq $true) {
        Write-Host '    [OK] Windows Defender ist aktiv' -ForegroundColor Green
        if ($sec.AvRealTime) {
            Write-Host '    [OK] Echtzeitschutz laeuft' -ForegroundColor Green
        } else {
            Write-Host '    [!] Echtzeitschutz ist AUS - das ist gefaehrlich!' -ForegroundColor Red
        }
        $sigColor = if ($sec.AvSignatureAgeDays -le 3) { 'Green' } else { 'Yellow' }
        Write-Host "    [i] Signaturen: $($sec.AvSignatureAgeDays) Tage alt" -ForegroundColor $sigColor
    } else {
        Write-Host '    [!] KEIN aktiver Virenschutz gefunden!' -ForegroundColor Red
    }

    Write-Host ''
    Write-Host '  FIREWALL' -ForegroundColor Cyan
    if ($sec.FirewallOff.Count -eq 0) {
        Write-Host '    [OK] Alle Profile aktiv (Privat, Oeffentlich, Domain)' -ForegroundColor Green
    } else {
        Write-Host "    [!] AUS in: $($sec.FirewallOff -join ', ')" -ForegroundColor Red
    }

    Write-Host ''
    Write-Host '  SYSTEM' -ForegroundColor Cyan
    if ($sec.UacEnabled) {
        Write-Host '    [OK] Benutzerkontensteuerung (UAC) aktiv' -ForegroundColor Green
    } else {
        Write-Host '    [!] UAC ist AUS - Programme bekommen Admin-Rechte ohne Rueckfrage!' -ForegroundColor Red
    }
    if ($sec.SmbV1 -eq $true) {
        Write-Host '    [!] SMBv1 aktiv (veraltet, Ransomware-Einfallstor)' -ForegroundColor Yellow
    } else {
        Write-Host '    [OK] SMBv1 aus' -ForegroundColor Green
    }
    if ($sec.PsV2Enabled -eq $true) {
        Write-Host '    [!] PowerShell v2 aktiv (veraltet, wird von Malware missbraucht)' -ForegroundColor Yellow
    } else {
        Write-Host '    [OK] PowerShell v2 aus' -ForegroundColor Green
    }
    if ($sec.PendingReboot) {
        Write-Host '    [i] Ausstehender Neustart - Updates warten auf Fertigstellung' -ForegroundColor Yellow
    } else {
        Write-Host '    [OK] Kein Neustart ausstehend' -ForegroundColor Green
    }

    Write-Host ''
    Write-Host '  Reparaturen laufen ueber den Automatic Checkup (Menue 24).' -ForegroundColor DarkGray
}

function Update-SysPilotWindows {
    <# Startet die Windows-Update-Suche und oeffnet die Update-Einstellungen. #>
    Write-SysPilotHeader 'Windows Update'
    Write-Host '  Starte Update-Suche im Hintergrund ...' -ForegroundColor Cyan
    try {
        Start-Process 'UsoClient.exe' -ArgumentList 'StartInteractiveScan' -ErrorAction SilentlyContinue
    } catch { }
    Open-SysPilotTarget 'ms-settings:windowsupdate'
    Write-Host '  [OK] Update-Suche gestartet, Einstellungen geoeffnet.' -ForegroundColor Green
    Write-Host '  Die Suche dauert ein paar Minuten - Ergebnisse siehst du im Einstellungen-Fenster.' -ForegroundColor DarkGray
}

function Show-SysPilotShortcutFixer {
    <# Findet tote Verknuepfungen (Ziel existiert nicht mehr) und loescht sie auf Wunsch. #>
    Write-SysPilotHeader 'Shortcut-Fixer'
    $broken = @(Find-SysPilotBrokenShortcuts)
    if ($broken.Count -eq 0) { Write-Host '  [OK] Keine toten Verknuepfungen gefunden.' -ForegroundColor Green }
    else {
        $broken | Format-Table -AutoSize
        if (Confirm-SysPilot "$($broken.Count) tote Verknuepfungen loeschen?") {
            foreach ($b in $broken) { Remove-Item $b.Link -Force -ErrorAction SilentlyContinue }
            Write-Host '  [OK] Geloescht.' -ForegroundColor Green
            Write-SysPilotLog "Shortcut-Fixer: $($broken.Count) tote Verknuepfungen geloescht"
        }
    }
}

function Show-SysPilotLargeFiles {
    <# Zeigt die groessten Dateien im Benutzerprofil - Platzfresser selbst loeschen. #>
    Write-SysPilotHeader 'Grosse Dateien (Top 20, ab 100 MB)'
    $big = @(Find-SysPilotLargeFiles)
    if ($big.Count -eq 0) { Write-Host '  [OK] Keine grossen Dateien gefunden.' -ForegroundColor Green }
    else {
        $big | Format-Table -AutoSize
        Write-Host '  Tipp: Pfad kopieren, im Explorer oeffnen, selbst entscheiden.' -ForegroundColor DarkGray
    }
}

function Show-SysPilotEmptyFolders {
    <# Findet leere Ordner im Benutzerprofil (Ueberreste) und loescht sie auf Wunsch. #>
    Write-SysPilotHeader 'Leere Ordner'
    $empty = @(Find-SysPilotEmptyFolders)
    if ($empty.Count -eq 0) { Write-Host '  [OK] Keine leeren Ordner gefunden.' -ForegroundColor Green }
    else {
        $empty | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkGray }
        if (Confirm-SysPilot "$($empty.Count) leere Ordner loeschen?") {
            foreach ($e in $empty) { Remove-Item $e -Force -Recurse -ErrorAction SilentlyContinue }
            Write-Host '  [OK] Geloescht.' -ForegroundColor Green
            Write-SysPilotLog "Leere Ordner: $($empty.Count) geloescht"
        }
    }
}

function Show-SysPilotSystemInfo {
    <# Kompakte System-Info: CPU, RAM, GPU, Platten, Windows. #>
    Write-SysPilotHeader 'System-Info'
    $os = Get-CimInstance Win32_OperatingSystem
    $cpu = Get-CimInstance Win32_Processor
    $gpu = Get-CimInstance Win32_VideoController
    $bios = Get-CimInstance Win32_BIOS
    Write-Host "  Computer:  $env:COMPUTERNAME"
    Write-Host "  Windows:   $($os.Caption) (Build $($os.BuildNumber))"
    Write-Host "  CPU:       $($cpu.Name.Trim())"
    Write-Host "             $($cpu.NumberOfCores) Kerne / $($cpu.NumberOfLogicalProcessors) Threads, max $($cpu.MaxClockSpeed) MHz"
    Write-Host "  RAM:       $([math]::Round($os.TotalVisibleMemorySize / 1MB, 1)) GB"
    foreach ($g in $gpu) {
        Write-Host "  GPU:       $($g.Name) ($([math]::Round($g.AdapterRAM / 1GB, 1)) GB)"
    }
    Write-Host "  BIOS:      $($bios.SMBIOSBIOSVersion)"
    Write-Host ''
    Write-Host '  Datentraeger:' -ForegroundColor Cyan
    Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | ForEach-Object {
        $totalGB = [math]::Round($_.Size / 1GB, 1)
        $freeGB = [math]::Round($_.FreeSpace / 1GB, 1)
        $pct = if ($_.Size -gt 0) { [math]::Round(100 * $_.FreeSpace / $_.Size) } else { 0 }
        Write-Host ("    {0}  {1} GB frei von {2} GB ({3}% frei)" -f $_.DeviceID, $freeGB, $totalGB, $pct)
    }
    $up = (Get-Date) - $os.LastBootUpTime
    Write-Host ''
    Write-Host ("  Laufzeit seit Start: {0} Tage {1} Std {2} Min" -f $up.Days, $up.Hours, $up.Minutes)
}

# ---------- Toolbox-Registry ----------

function Get-SysPilotToolbox {
    <# Alle Werkzeuge: Kategorie, Name, Beschreibung, Action (Scriptblock), NeedsAdmin. #>
    $tools = @()

    # --- System optimieren ---
    $tools += @{ Category = 'System optimieren'; Key = 'autooptimize'; Name = 'VOLLAUTOMATIK (Auto-Optimierung)'
        Desc = 'Alles in einem Rutsch: Backup, Dienste, sicher unnoetige Features aus, Tweaks (Game Mode, Werbung aus), Prioritaeten.'
        NeedsAdmin = $true; Action = { Invoke-SysPilotAutoOptimize; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'System optimieren'; Key = 'plans'; Name = 'Energieplaene einrichten'
        Desc = 'Installiert die SysPilot-Plaene "Kuehl & Leise" und "Leistung" - die Basis fuer alles andere.'
        NeedsAdmin = $true; Action = { Install-SysPilotPlans; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'System optimieren'; Key = 'autopilot'; Name = 'Autopilot starten'
        Desc = 'Live-Umschaltung der Energieplaene + Prozess-Prioritaeten, erkennt Spiele/Entwicklung/Browser, Hitzeschutz.'
        NeedsAdmin = $false; Action = { Start-SysPilotAutopilot } }
    $tools += @{ Category = 'System optimieren'; Key = 'autopilottask'; Name = 'Autopilot bei Anmeldung'
        Desc = 'Startet den Autopilot automatisch bei jeder Windows-Anmeldung (oder entfernt den Autostart wieder).'
        NeedsAdmin = $true; Action = {
            $t = Get-ScheduledTask -TaskName 'SysPilot Autopilot' -ErrorAction SilentlyContinue
            if ($t) { Remove-SysPilotAutopilotTask } else { Install-SysPilotAutopilotTask }
            Read-SysPilotChoice 'Weiter' | Out-Null
        } }
    $tools += @{ Category = 'System optimieren'; Key = 'smartboost'; Name = 'Smart Boost an/aus'
        Desc = 'Der Autopilot gibt RAM automatisch frei, sobald er knapp wird (ueber 85% belegt). Einmal einschalten, nie wieder dran denken.'
        NeedsAdmin = $false; Action = {
            $cur = [bool](Get-SysPilotConfig).Autopilot.AutoFreeRam
            Set-SysPilotConfigValue -Section 'Autopilot' -Key 'AutoFreeRam' -Value (-not $cur)
            Write-Host ('  Smart Boost: ' + $(if (-not $cur) { 'AN' } else { 'AUS' })) -ForegroundColor $(if (-not $cur) { 'Green' } else { 'Yellow' })
            Read-SysPilotChoice 'Weiter' | Out-Null
        } }
    $tools += @{ Category = 'System optimieren'; Key = 'checkupschedule'; Name = 'Checkup-Zeitplan'
        Desc = 'Checkup automatisch laufen lassen: taeglich oder an einem Wochentag, zu einer Uhrzeit, mit automatischem Beheben.'
        NeedsAdmin = $true; Action = { Show-SysPilotCheckupScheduleMenu } }
    $tools += @{ Category = 'System optimieren'; Key = 'guardian'; Name = 'SysPilot Guardian'
        Desc = 'Wacht ueber SysPilot: startet es automatisch neu, falls es nicht laeuft. Waehlbar: GUI offen oder nur im Tray.'
        NeedsAdmin = $true; Action = { Show-SysPilotGuardianMenu } }
    $tools += @{ Category = 'System optimieren'; Key = 'startup'; Name = 'Autostart-Manager'
        Desc = 'Zeigt alle Autostart-Eintraege, deaktiviert ohne zu loeschen (rueckgaengig moeglich). Mit Backup/Wiederherstellung.'
        NeedsAdmin = $false; Action = { Show-SysPilotStartupManager } }
    $tools += @{ Category = 'System optimieren'; Key = 'sysrepair'; Name = 'System-Reparatur'
        Desc = 'Gezielte Reparaturen: Proxy/Firewall/Spooler, Infektions-Richtlinien, Dateizuordnungen, MSI, UAC, WMI, Windows Update.'
        NeedsAdmin = $true; Action = { Show-SysPilotSystemRepair } }
    $tools += @{ Category = 'System optimieren'; Key = 'systune'; Name = 'System-Tuning'
        Desc = 'Performance-Tweaks: TCP Auto-Tuning/Timestamps, DNS-TTL, Kernel-Cache, schnelleres Herunterfahren, Explorer-Tweaks.'
        NeedsAdmin = $false; Action = { Show-SysPilotSystemTuning } }
    $tools += @{ Category = 'System optimieren'; Key = 'win11ui'; Name = 'Win11-UI reparieren (Taskbar + Kontextmenue)'
        Desc = 'Taskbar auf Standard zuruecksetzen, Kontextmenue Windows 11/klassisch umschalten, Admin-Kontextmenue-Eintraege.'
        NeedsAdmin = $false; Action = { Show-SysPilotWin11UiMenu } }
    $tools += @{ Category = 'System optimieren'; Key = 'win11taskbar'; Name = 'Win11-Taskbar-Standard'
        Desc = 'Stellt Taskbar-Ausrichtung, Widgets, Chat, Suche u.a. auf Windows-11-Standard zurueck und startet den Explorer neu.'
        NeedsAdmin = $false; Action = { Reset-SysPilotWin11Taskbar; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'System optimieren'; Key = 'win11ctx'; Name = 'Win11-Kontextmenue-Modus'
        Desc = 'Schaltet zwischen dem Windows-11-Kontextmenue und dem klassischen vollstaendigen Menue um.'
        NeedsAdmin = $false; Action = { Set-SysPilotContextMenuMode -Mode Toggle; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'System optimieren'; Key = 'win11ctxrestore'; Name = 'Win11-Kontextmenue reparieren (modern)'
        Desc = 'Stellt das moderne Windows-11-Kontextmenue mit Befehlsleiste wieder her - entfernt Tweaker-CLSIDs (HKCU+HKLM), blockierte Erweiterungen, startet Explorer neu.'
        NeedsAdmin = $false; Action = { Restore-SysPilotWin11ContextMenu } }
    $tools += @{ Category = 'System optimieren'; Key = 'win11ctxadmin'; Name = 'Admin-Kontextmenue-Eintraege'
        Desc = 'Fuegt "Terminal (Admin) oeffnen" (Ordner/Laufwerk) und "Mit PowerShell (Admin) oeffnen" (.ps1) hinzu oder entfernt sie.'
        NeedsAdmin = $false; Action = { Show-SysPilotAdminContextMenuManager } }
    $tools += @{ Category = 'System optimieren'; Key = 'runtimes'; Name = 'Laufzeiten (Runtimes)'
        Desc = 'VC++ Redistributables, .NET Desktop Runtime, .NET Framework, All in One Runtimes - Status, lokale Installer nutzen oder offiziell herunterladen.'
        NeedsAdmin = $true; Action = { Show-SysPilotRuntimesMenu } }
    $tools += @{ Category = 'System optimieren'; Key = 'papps'; Name = 'Apps & Store-Clients'
        Desc = 'UniGetUI, Komi Store (ehem. GitHub Store), Uptodown Desktop (offizieller Installer, SHA256-geprueft), Chris Titus WinUtil, Ultimate Windows Tweaker 5, Microsoft PC Manager (Store-App, regionsbeschraenkt), WinToys (winget/Store), iTop Easy Desktop (winget), Ferdium (winget), MuMu Player (Android-Emulator), Flipboard (Web) - herunterladen, installieren, starten.'
        NeedsAdmin = $false; Action = { Show-SysPilotPortableAppsMenu } }
    $tools += @{ Category = 'System optimieren'; Key = 'updates'; Name = 'Softwarecenter'
        Desc = 'Softwarecenter: winget + Chocolatey-Scan installierter Programme, Programm-Suche/Store (winget remote), kuratierter Programm-Katalog, GitHub-Release-Downloads, MajorGeeks-Resolver, Web-Kataloge (Heise, FileHippo, Uptodown, CHIP).'
        NeedsAdmin = $false; Action = { Show-SysPilotUpdateCenter } }
    $tools += @{ Category = 'System optimieren'; Key = 'dlfind'; Name = 'Download-Suche (KI)'
        Desc = 'KI-Pseudo-Paketmanager: findet fehlende Download-Links ueber Paketmanager (choco/scoop), Web-Kataloge (Ninite, Uptodown, FileHorse, MajorGeeks), Suchmaschinen (DuckDuckGo, Bing) und Herbert-KI-Bewertung - mit Live-Protokoll und Direktlinks.'
        NeedsAdmin = $false; Action = { Show-SysPilotDownloadFinder } }
    $tools += @{ Category = 'System optimieren'; Key = 'appsearch'; Name = 'Programm-Suche (alle PMs + KI)'
        Desc = 'Sucht Programme/Apps in ALLEN Paketmanagern (winget, choco, scoop, npm, pip, dotnet, PSGallery) - Treffer direkt installierbar - plus SmartDownload (Web-Kataloge, Suchmaschinen, Herbert-KI) mit klickbaren Links.'
        NeedsAdmin = $false; Action = { Show-SysPilotAppSearchWindow } }
    $tools += @{ Category = 'System optimieren'; Key = 'appstore'; Name = 'App-Store / Megastore'
        Desc = 'Lokaler App-Index (Inhaltsverzeichnis) aus Paketmanagern, Web-Katalogen, GitHub und GitLab - als kategorisierter Store mit Icons, Beschreibungen und Install-Buttons. Woechentlich per geplanter Aufgabe aktualisierbar.'
        NeedsAdmin = $false; Action = { Show-SysPilotAppStoreWindow } }
    $tools += @{ Category = 'System optimieren'; Key = 'kiassist'; Name = 'KI-Assistenz'
        Desc = 'Chat-Assistent mit kostenlosen Providern: lokale Router (Ollama, LM Studio, FreeLLMAPI, OmniRoute), Pollinations (free, kein Key) + Cloud-Tiers mit eigenem Key (Gemini, Groq, OpenRouter, GitHub Models, Mistral, Cerebras). Fehleranalyse, Einstellungshilfe, Download-/Install-Beratung.'
        NeedsAdmin = $false; Action = { Show-SysPilotAiAssist } }
    $tools += @{ Category = 'System optimieren'; Key = 'privacyfix'; Name = 'Datenschutz & Werbe-Fix'
        Desc = 'PrivacyGuard: Werbe-ID, Telemetrie, Copilot, Recall, Werbe-Flags, Edge-Tweaks, GameDVR, Taskbar - mit Status und Batch-Fix.'
        NeedsAdmin = $false; Action = { Show-SysPilotPrivacyFix } }
    $tools += @{ Category = 'System optimieren'; Key = 'hosts'; Name = 'Hosts-Editor'
        Desc = 'HOSTS-Datei anzeigen, Eintraege hinzufuegen/entfernen, Datei sperren, DNS-Cache leeren. Mit Backup.'
        NeedsAdmin = $true; Action = { Show-SysPilotHostsEditor } }
    $tools += @{ Category = 'System optimieren'; Key = 'services'; Name = 'Dienste-Tuner'
        Desc = 'Deaktiviert gepruefte, unnoetige Windows-Dienste. Nur Empfehlungen, die Ressourcen sparen.'
        NeedsAdmin = $true; Action = { Show-SysPilotServiceTuner; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'System optimieren'; Key = 'freemem'; Name = 'RAM freigeben'
        Desc = 'Leert Working Sets und Standby-Cache. Sofort mehr freier RAM, ehrlich gemessen.'
        NeedsAdmin = $false; Action = { Invoke-SysPilotFreeRam; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'System optimieren'; Key = 'priorities'; Name = 'Prozess-Prioritaeten'
        Desc = 'Wichtige Programme hoeher, Ballast niedriger priorisieren. Wirkt sofort.'
        NeedsAdmin = $false; Action = { Set-SysPilotPriorities; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'System optimieren'; Key = 'procs'; Name = 'Task-Manager (Prozesse)'
        Desc = 'Prozesse auflisten, beenden, starten, Details, analysieren - inkl. Process-Explorer-Integration.'
        NeedsAdmin = $false; Action = { Show-SysPilotProcessMenu; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'System optimieren'; Key = 'features'; Name = 'Windows-Funktionen & Gaming-Tweaks'
        Desc = 'Game Mode, HAGS, Werbung an/aus, visuelle Effekte huebsch oder schnell.'
        NeedsAdmin = $false; Action = { Show-SysPilotFeaturesMenu } }
    $tools += @{ Category = 'System optimieren'; Key = 'scripts'; Name = 'Skripte (Gaming/Arbeit/Kuehl/Nacht)'
        Desc = 'Fertige Modus-Pakete - ein Klick stellt alles auf Gaming, Arbeit, kuehlen Betrieb oder Nacht.'
        NeedsAdmin = $false; Action = { Show-SysPilotScriptsMenu } }

    # --- Sicherheit & Reparatur ---
    $tools += @{ Category = 'Sicherheit & Reparatur'; Key = 'security'; Name = 'Sicherheits-Check'
        Desc = 'Prueft Virenschutz, Firewall, UAC, veraltete Protokolle - mit Erklaerungen.'
        NeedsAdmin = $false; Action = { Show-SysPilotSecurityCheck; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'Sicherheit & Reparatur'; Key = 'virustotal'; Name = 'Virenschutz (VirusTotal)'
        Desc = 'API-Key eintragen, Downloads per SHA256/Upload/URL gegen 70+ Scanner pruefen (2. Meinung zu Defender).'
        NeedsAdmin = $false; Action = {
            if (-not (Get-Command Show-SysPilotVirusTotalWindow -ErrorAction SilentlyContinue)) { Import-SysPilotModule -Name 'VirusTotal' -ErrorAction SilentlyContinue }
            if (Get-Command Show-SysPilotVirusTotalWindow -ErrorAction SilentlyContinue) { Show-SysPilotVirusTotalWindow } else { Show-SysPilotVirusTotalMenu }
        } }
    $tools += @{ Category = 'Sicherheit & Reparatur'; Key = 'netrepair'; Name = 'Netzwerk / Internet reparieren'
        Desc = '14 bewaehrte Reparaturen: Winsock, DNS, IP-Reset, Proxy-Reset u.v.m. (wie Complete Internet Repair).'
        NeedsAdmin = $true; Action = { Show-SysPilotNetworkRepair } }
    $tools += @{ Category = 'Sicherheit & Reparatur'; Key = 'adapters'; Name = 'Netzwerkadapter identifizieren'
        Desc = 'Was ist vgate0, TAP-Windows & Co.? Findet das zugehoerige Programm, bietet Deinstallation an.'
        NeedsAdmin = $false; Action = { Show-SysPilotNetworkAdapters } }
    $tools += @{ Category = 'Sicherheit & Reparatur'; Key = 'winupdate'; Name = 'Windows Update suchen'
        Desc = 'Startet die Update-Suche und oeffnet die Update-Einstellungen.'
        NeedsAdmin = $false; Action = { Update-SysPilotWindows; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'Sicherheit & Reparatur'; Key = 'dns'; Name = 'DNS-Manager (Advanced)'
        Desc = 'DNS-Adapter verwalten, Provider testen, DNS setzen, Cache pruefen, Reverse-Lookup.'
        NeedsAdmin = $false; Action = { Show-SysPilotDnsWindow; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'Hardware-Gesundheit'; Key = 'health'; Name = 'Smart Health Monitor'
        Desc = 'CPU, GPU, SSD, Luefter, Temperatur ueberwachen; Warnungen, Ursachen, Reparatur-Howtos, Ersatzteil-Empfehlungen.'
        NeedsAdmin = $false; Action = { Show-SysPilotHealthDashboard; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'Sicherheit & Reparatur'; Key = 'backup'; Name = 'Backup erstellen / wiederherstellen'
        Desc = 'Sichert Dienste, Autostart und Energieplaene - der Sicherheitsgurt vor jeder Optimierung.'
        NeedsAdmin = $true; Action = {
            $b = New-SysPilotBackup -Label 'toolbox'
            Write-Host "  Backup erstellt: $b" -ForegroundColor Green
            Read-SysPilotChoice 'Weiter' | Out-Null
        } }

    # --- System bereinigen ---
    $tools += @{ Category = 'System bereinigen'; Key = 'storage'; Name = 'Speicher-Analyse'
        Desc = 'pagefile.sys, hiberfil.sys, Temp, Update-Cache, Dumps - Groessen mit Erklaerungen, sichere Bereinigung.'
        NeedsAdmin = $false; Action = { Show-SysPilotStorageMenu } }
    $tools += @{ Category = 'System bereinigen'; Key = 'cleanup'; Name = 'Datentraeger bereinigen'
        Desc = 'Temp, Update-Cache, Miniaturbilder, Shader-Cache, Papierkorb - mit Analyse vorher.'
        NeedsAdmin = $false; Action = { Show-SysPilotCleanupMenu; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'System bereinigen'; Key = 'bloat'; Name = 'Bloatware-Finder'
        Desc = 'Findet bekannte Werbe-Apps und Ressourcenfresser, deinstalliert und entfernt Datei-Reste.'
        NeedsAdmin = $false; Action = { Show-SysPilotBloatManager } }
    $tools += @{ Category = 'System bereinigen'; Key = 'uninstall'; Name = 'CleanSweep (Deinstallations-Center)'
        Desc = 'Programme, Windows-Apps, Browser-Erweiterungen deinstallieren; Reste, verwaiste Programme und defekte Eintraege bereinigen.'
        NeedsAdmin = $false; Action = { Show-SysPilotUninstallMenu } }
    $tools += @{ Category = 'System bereinigen'; Key = 'uwp'; Name = 'UWP-Apps ausmisten'
        Desc = 'Vorinstallierte Windows-Apps (Facebook, TikTok, Spiele-Werbung) entfernen.'
        NeedsAdmin = $false; Action = { Show-SysPilotUwpManager } }
    $tools += @{ Category = 'System bereinigen'; Key = 'shortcuts'; Name = 'Shortcut-Fixer'
        Desc = 'Findet tote Verknuepfungen auf Desktop/Startmenue (Ziel existiert nicht mehr) und loescht sie.'
        NeedsAdmin = $false; Action = { Show-SysPilotShortcutFixer; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'System bereinigen'; Key = 'largefiles'; Name = 'Grosse Dateien finden'
        Desc = 'Zeigt die groessten Dateien in Downloads/Dokumente/Videos - Platzfresser selbst loeschen.'
        NeedsAdmin = $false; Action = { Show-SysPilotLargeFiles; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'System bereinigen'; Key = 'emptyfolders'; Name = 'Leere Ordner finden'
        Desc = 'Findet leere Ordner im Benutzerprofil - Ueberreste deinstallierter Programme.'
        NeedsAdmin = $false; Action = { Show-SysPilotEmptyFolders; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'System bereinigen'; Key = 'extensions'; Name = 'Browser-Erweiterungen pruefen'
        Desc = 'Findet doppelte KI-/Coupon-/Cleaner-Erweiterungen in Chrome, Edge, Brave, Opera, Firefox.'
        NeedsAdmin = $false; Action = { Show-SysPilotExtensionManager } }

    # --- Analyse & Info ---
    $tools += @{ Category = 'Analyse & Info'; Key = 'report'; Name = 'System-Analyse'
        Desc = 'Was bremst meinen PC? Top RAM-Verbraucher, Warnungen, Empfehlungen.'
        NeedsAdmin = $false; Action = { Show-SysPilotReport; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'Analyse & Info'; Key = 'hogs'; Name = 'Ressourcen-Fresser & Massnahmen'
        Desc = 'Die groessten Verbraucher mit konkreten Massnahmen, Howto-Links und Direkt-Aktionen.'
        NeedsAdmin = $false; Action = { Show-SysPilotHogs; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'Analyse & Info'; Key = 'stats'; Name = 'Statistiken (Verlauf)'
        Desc = 'CPU/RAM/Temperatur-Verlauf aus den Autopilot-Messungen.'
        NeedsAdmin = $false; Action = { Show-SysPilotStats; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'Analyse & Info'; Key = 'sysinfo'; Name = 'System-Info'
        Desc = 'CPU, RAM, GPU, Platten, Windows-Version, Laufzeit - kompakt auf einen Blick.'
        NeedsAdmin = $false; Action = { Show-SysPilotSystemInfo; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'Analyse & Info'; Key = 'hardware'; Name = 'PC-Analyse (Hardware-Diagnose)'
        Desc = 'CPU, RAM, GPU, Mainboard/BIOS, Laufwerke, Netzwerk, Windows-Infos, Temperatur - als Report.'
        NeedsAdmin = $false; Action = { Show-SysPilotHardwareMenu } }
    $tools += @{ Category = 'Analyse & Info'; Key = 'wiztree'; Name = 'WizTree-Integration'
        Desc = 'Festplatten-/Ordneranalyse: vorhandene Installation erkennen, silent installieren, starten.'
        NeedsAdmin = $false; Action = { Show-SysPilotWizTreeMenu } }
    $tools += @{ Category = 'Sicherheit & Reparatur'; Key = 'rootcerts'; Name = 'Stammzertifikate aktualisieren'
        Desc = 'Laedt das portable UpdateRootCertificates-Tool (GitHub) nach PortableApps und aktualisiert Windows-Root-Zertifikate.'
        NeedsAdmin = $true; Action = { Show-SysPilotRootCertMenu } }
    $tools += @{ Category = 'Sicherheit & Reparatur'; Key = 'drivers'; Name = 'Treiber-Werkstatt'
        Desc = 'Problemgeraete finden, Treiber-Inventar, veraltete Treiber, fehlende Komponenten, Rollback-Anleitung.'
        NeedsAdmin = $true; Action = { Show-SysPilotDriverMenu } }
    $tools += @{ Category = 'Sicherheit & Reparatur'; Key = 'drvstudio'; Name = 'SmartDriver Studio (Treiber-Werkstatt)'
        Desc = 'Hardware-Analyse, Multi-Select-Treiberinstallation (WU, MS-Catalog .cab, Web-Installer), Treiber-Backup/Wiederherstellung, Webkatalog, Herbert Auto-Install.'
        NeedsAdmin = $true; Action = { Show-SysPilotDriverStudioWindow; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'System optimieren'; Key = 'herbertset'; Name = 'Herbert-Einstellungen (KI-Assistent)'
        Desc = 'Herbert analysiert dein System und empfiehlt die besten Datenschutz-/System-Tweaks - sortiert, pro Klick anwendbar und rueckgaengig.'
        NeedsAdmin = $false; Action = { Invoke-SysPilotSettingsAssistant } }
    $tools += @{ Category = 'System optimieren'; Key = 'herbertapimenu'; Name = 'Herbert-API + MCP (externe KI-Tools)'
        Desc = 'Stellt Herbert als OpenAI-kompatiblen Provider (127.0.0.1:8377/v1) fuer VS Code/Cline/Continue bereit und als MCP-Server (stdio) fuer MCP-Clients einreibbar.'
        NeedsAdmin = $false; Action = { Start-Process powershell.exe -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path (Split-Path $PSScriptRoot) 'SysPilot.ps1'),'-Tool','herbertapimenu') } }
    $tools += @{ Category = 'System optimieren'; Key = 'herbert'; Name = 'Pilot Herbert (schwebender Assistent)'
        Desc = 'KI-Bordassistent als schwebendes Fenster - Rechtspositionierung, Kontext pro Tool, Schnellfragen, SysPilot-Aktionen per Uebernehmen-Button.'
        NeedsAdmin = $false; Action = { Show-SysPilotHerbertAssistant -Context 'SysPilot Toolbox'; Read-SysPilotChoice 'Weiter' | Out-Null } }
    $tools += @{ Category = 'System optimieren'; Key = 'aiclients'; Name = 'KI-Tools mit OmniRoute einrichten'
        Desc = 'Cline, Kilo Code, OpenCode, Claude Code und Copilot pruefen, einrichten und reparieren (401, models blocked, API-Key-Konflikt).'
        NeedsAdmin = $false; Action = { Start-Process powershell.exe -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path (Split-Path $PSScriptRoot) 'SysPilot.ps1'),'-Tool','aiclients') } }
    $tools += @{ Category = 'System optimieren'; Key = 'pcsuite'; Name = 'PC-Werkstatt (WiseCare-Style Suite)'
        Desc = '6-Tab-Hauptfenster: Pruefen (Score + Checkup), Bereinigen (25+ Bereiche mit Groessen-Analyse), Optimieren (Game-Boost, chkdsk, Autostart), Privatsphaere (Spuren-Purge, Freiraum-Wipe, Shredder), Ueberwachen (Prozesse, Hardware), Werkzeuge (Grosse Dateien, Duplikate, Registry-Backup, Wiederherstellungspunkte).'
        NeedsAdmin = $false; Action = { Start-Process powershell.exe -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path (Split-Path $PSScriptRoot) 'SysPilot.ps1'),'-Tool','pcsuite') } }
    $tools += @{ Category = 'System optimieren'; Key = 'tweakstudio'; Name = 'Tweak-Studio (Registry-/Dienst-Tweaks)'
        Desc = 'Eigener Tweak-Katalog: Kontextmenue (PowerShell/Terminal hier), Explorer, Taskleiste, Leistung, Datenschutz, Dienste - mit Status, .reg-Backup vor Aenderung, Favoriten und Rueckgaengigmachung.'
        NeedsAdmin = $false; Action = { Start-Process powershell.exe -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path (Split-Path $PSScriptRoot) 'SysPilot.ps1'),'-Tool','tweakstudio') } }
    $tools += @{ Category = 'System optimieren'; Key = 'reggallery'; Name = 'Registry-Galerie (.reg-Dateien)'
        Desc = 'Kuratierte .reg-Sammlung nach Themen, Import/URL-Download, heuristischer Risiko-Scan, optionale KI-Sicherheitspruefung, .reg-Backup vor dem Anwenden und Wiederherstellung.'
        NeedsAdmin = $false; Action = { Start-Process powershell.exe -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path (Split-Path $PSScriptRoot) 'SysPilot.ps1'),'-Tool','reggallery') } }
    $tools += @{ Category = 'System optimieren'; Key = 'cloudflare'; Name = 'Cloudflare-Manager (WARP, Tunnel, CF-Downloads)'
        Desc = 'WARP 1.1.1.1 (Install/Connect/Modi), cloudflared-Tunnel (quick/named/delete), CF-geschuetzte Downloads via curl_cffi-Chrome-Impersion.'
        NeedsAdmin = $false; Action = { Start-Process powershell.exe -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path (Split-Path $PSScriptRoot) 'SysPilot.ps1'),'-Tool','cloudflare') } }
    $tools += @{ Category = 'System optimieren'; Key = 'herbertonboard'; Name = 'Herbert-Ersteinrichtung (Extras)'
        Desc = 'Einmalige Auswahl optionaler Erweiterungen (PowerShell 7, Bun, .NET SDK, WSL Ubuntu) + Ueberblick was Herbert kann - jederzeit wieder aufrufbar.'
        NeedsAdmin = $false; Action = { Start-Process powershell.exe -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path (Split-Path $PSScriptRoot) 'SysPilot.ps1'),'-Tool','herbertonboard') } }
    $tools += @{ Category = 'System optimieren'; Key = 'tvsetup'; Name = 'TV/Mobil-Setup (Android TV/Fire TV/Smartphone)'
        Desc = 'ADB-Verbindung (IP/Pairing/Port 5555), CleanYourTV-artiger Debloat via pm disable-user (reversibel), APK-Sideload, Launcher-Vergleich, Fire-TV-Downloader-Codes. Funktioniert fuer TV UND Android-Phone/Tablet.'
        NeedsAdmin = $false; Action = { Start-Process powershell.exe -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path (Split-Path $PSScriptRoot) 'SysPilot.ps1'),'-Tool','tvsetup') } }
    $tools += @{ Category = 'System optimieren'; Key = 'mobilesideload'; Name = 'Mobil-Sideload (Smartphone/Tablet)'
        Desc = 'Apps per ADB auf Android-Smartphones/Tablets sideloaden - QR-Code/Pairing, APK-Install, Paket-Hinweise. iOS ehrlich: nur AltStore PAL moeglich.'
        NeedsAdmin = $false; Action = { Start-Process powershell.exe -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path (Split-Path $PSScriptRoot) 'SysPilot.ps1'),'-Tool','mobilesideload') } }
    $tools += @{ Category = 'System optimieren'; Key = 'seclab'; Name = 'Security-Lab (Kali WSL + unzensierte Modelle)'
        Desc = 'Gefuehrtes Setup fuer Kali Linux in WSL + unzensierte/abliterated/heretic-Modelle (HuggingFace-GGUF-Suche mit Quant-Filtern) - fuer eigene Systeme, autorisierte Tests und Learning.'
        NeedsAdmin = $false; Action = { Start-Process powershell.exe -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path (Split-Path $PSScriptRoot) 'SysPilot.ps1'),'-Tool','seclab') } }
    $tools += @{ Category = 'Wissen & Anleitungen'; Key = 'anleitungen'; Name = 'Wissen & Anleitungen (Kali, Enigma2, Flash, Sideload, Vibe-Coding, Netz, PS, Git, Medien)'
        Desc = 'Kuratierte Anleitungs- und Cheat-Sheet-Sammlung (Web + PDF) fuer Kali Linux, Enigma2, Android-Flashen, Sideload, Vibe-Coding, Netzwerk/Router, PowerShell, Git und Medien-Server - gleiches Prinzip wie die Metasploit-Links.'
        NeedsAdmin = $false; Action = { Start-Process powershell.exe -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path (Split-Path $PSScriptRoot) 'SysPilot.ps1'),'-Tool','anleitungen') } }
    $tools += @{ Category = 'System optimieren'; Key = 'rsscenter'; Name = 'RSS-Center (Miniflux Self-Host)'
        Desc = 'Kompletter Self-Host-RSS-Stack: Miniflux+Postgres per Docker-Compose, Tailscale-Funnel/Cloudflare-Tunnel, Media-Proxy, Client-Setup fuer Android/iOS/Windows mit QR-Code.'
        NeedsAdmin = $false; Action = { Start-Process powershell.exe -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path (Split-Path $PSScriptRoot) 'SysPilot.ps1'),'-Tool','rsscenter') } }

    # Als Objekte zurueckgeben: Group-Object Category funktioniert nur
    # mit echten Eigenschaften, nicht mit Hashtable-Keys (PS 5.1).
    return @($tools | ForEach-Object { [pscustomobject]$_ })
}

function Show-SysPilotToolbox {
    <# Toolbox-Hauptmenue: Kategorie waehlen -> Werkzeug waehlen -> laeuft. #>
    $tools = Get-SysPilotToolbox
    $categories = @($tools | Group-Object Category | ForEach-Object { $_.Name })

    while ($true) {
        $catItems = @()
        foreach ($c in $categories) {
            $count = @($tools | Where-Object { $_.Category -eq $c }).Count
            $catItems += @{ Label = "$c  ($count Werkzeuge)"; Color = 'White'; Tag = $c }
        }
        $catItems += @{ Label = 'Zurueck'; Color = 'DarkGray'; Tag = $null }
        $cat = Show-SysPilotArrowMenu -Items $catItems -Title 'TOOLBOX - Kategorie waehlen'
        if ($null -eq $cat) { return }

        while ($true) {
            $toolItems = @()
            foreach ($t in ($tools | Where-Object { $_.Category -eq $cat })) {
                $adminTag = if ($t.NeedsAdmin -and -not (Test-SysPilotAdmin)) { ' [Admin]' } else { '' }
                $toolItems += @{ Label = "$($t.Name)$adminTag"; Color = 'White'; Tag = $t.Name }
            }
            $toolItems += @{ Label = 'Zurueck'; Color = 'DarkGray'; Tag = $null }
            $pick = Show-SysPilotArrowMenu -Items $toolItems -Title "$cat - Werkzeug waehlen"
            if ($null -eq $pick) { break }

            $tool = $tools | Where-Object { $_.Category -eq $cat -and $_.Name -eq $pick } | Select-Object -First 1
            Write-SysPilotHeader $tool.Name
            Write-Host "  $($tool.Desc)" -ForegroundColor DarkGray
            Write-Host ''
            if ($tool.NeedsAdmin -and -not (Test-SysPilotAdmin)) {
                Write-Host '  [!] Dieses Werkzeug braucht Admin-Rechte (Hauptmenue 16).' -ForegroundColor Yellow
                Read-SysPilotChoice 'Weiter' | Out-Null
                continue
            }
            & $tool.Action
        }
    }
}

Export-ModuleMember -Function Get-SysPilotToolbox, Show-SysPilotToolbox,
    Find-SysPilotLargeFiles, Find-SysPilotEmptyFolders, Show-SysPilotSecurityCheck,
    Update-SysPilotWindows, Show-SysPilotSystemInfo,
    Show-SysPilotShortcutFixer, Show-SysPilotLargeFiles, Show-SysPilotEmptyFolders
