#requires -Version 5.1
<#
    CareCenterWpf.psm1 - SysPilot CareCenter (WiseCare365-Nachbau, WPF).
    5 Kategorien, ~33 Werkzeuge, komplett eigenimplementiert:
      - PC-Check: Checkup, Zeitplan, Clean Record, Schutz, Utilities
      - System-Reiniger: Registry, Common, Advanced, Slimming, BigFiles
      - System-Tuning: Optimierer, Disk, Registry-Defrag, Autostart,
        Kontextmenue, Spiel-Booster, Laufwerk-Reparatur
      - Datenschutz: Privatsphaere, Datentraeger, Shredder, Passwort,
        Benachrichtigungen
      - System-Monitor: Prozesse, Info, Hardware, Timeline, Boot, Score
    ASCII-sicher, PS 5.1, dunkles Theme.
#>

if (-not ('System.Windows.Markup.XamlReader' -as [type])) {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase -ErrorAction SilentlyContinue
}
if (-not ('System.Windows.Forms.FolderBrowserDialog' -as [type])) {
    try { Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop } catch {}
}

# =====================================================================
# HILFSFUNKTIONEN
# =====================================================================

function New-CcCard {
    <# Feature-Karte: Titel + Beschreibung, gibt StackPanel zurueck. #>
    param([string]$Title, [string]$Desc = '')
    $border = New-Object System.Windows.Controls.Border
    $border.Background = '#FF26262F'; $border.CornerRadius = 6
    $border.Padding = '12,10'; $border.Margin = '0,0,0,8'
    $sp = New-Object System.Windows.Controls.StackPanel
    $t = New-Object System.Windows.Controls.TextBlock
    $t.Text = $Title; $t.FontWeight = 'Bold'; $t.FontSize = 13; $t.Foreground = '#FF4FC3F7'
    $sp.Children.Add($t) | Out-Null
    if ($Desc) {
        $d = New-Object System.Windows.Controls.TextBlock
        $d.Text = $Desc; $d.FontSize = 11; $d.Foreground = '#FF9A9AB0'; $d.TextWrapping = 'Wrap'; $d.Margin = '0,2,0,8'
        $sp.Children.Add($d) | Out-Null
    } else { $sp.Children.Add((New-Object System.Windows.Controls.Border)) | Out-Null }
    $border.Child = $sp
    return $border
}

function Add-CcButton {
    param($Panel, [string]$Text, [scriptblock]$OnClick, [string]$Color = '#FF3D3D55')
    $b = New-Object System.Windows.Controls.Button
    $b.Content = $Text; $b.Padding = '14,6'; $b.Margin = '0,0,8,0'
    $b.Background = [System.Windows.Media.BrushConverter]::new().ConvertFrom($Color)
    $b.Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFrom('#FFE8E8F2')
    $b.BorderBrush = [System.Windows.Media.BrushConverter]::new().ConvertFrom('#FF55556A')
    $b.Cursor = [System.Windows.Input.Cursors]::Hand
    if ($OnClick) {
        # GetNewClosure in DIESEM Scope sieht die Page-Locals ($st,$lv,..)
        # NICHT - deshalb Caller-Variablen (Scope 1) in den Closure injizieren.
        $ccState = @{}
        Get-Variable -Scope 1 -ErrorAction SilentlyContinue | ForEach-Object {
            if ($_.Name -notmatch '^(args|input|this|PSItem|inputObject|MyInvocation|PSBoundParameters|PSCmdlet|ccState|ccOnClick|Matches|\?|\^|\$|_)[\w]*$' -and $_.Name -notin @('ccState','ccOnClick')) {
                try { $ccState[$_.Name] = $_.Value } catch {}
            }
        }
        $ccOnClick = $OnClick
        $wrapped = {
            foreach ($kv in $ccState.GetEnumerator()) {
                Set-Variable -Name $kv.Key -Value $kv.Value -Scope Local -ErrorAction SilentlyContinue
            }
            & $ccOnClick
        }.GetNewClosure()
        $b.Add_Click($wrapped)
    }
    $Panel.Children.Add($b) | Out-Null
    return $b
}

function Add-CcStatus {
    param($Panel, [string]$Name = 'status')
    $tb = New-Object System.Windows.Controls.TextBlock
    $tb.Name = $Name; $tb.FontSize = 11; $tb.Foreground = '#FF9CCC65'; $tb.TextWrapping = 'Wrap'; $tb.Margin = '0,4,0,0'
    $Panel.Children.Add($tb) | Out-Null
    return $tb
}

function Set-CcStatus {
    param($Tb, [string]$Text, [string]$Color = '#FF9CCC65')
    if ($Tb) { $Tb.Text = $Text; $Tb.Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFrom($Color) }
}

function New-CcResultList {
    param([int]$Height = 160)
    $lv = New-Object System.Windows.Controls.ListView
    $lv.Height = $Height; $lv.Margin = '0,6,0,0'
    $lv.Background = '#FF1A1A22'; $lv.Foreground = '#FFE8E8F2'
    $lv.BorderBrush = '#FF3A3A4A'
    $lv.View = New-Object System.Windows.Controls.GridView
    return $lv
}

function Add-CcListCol {
    param($ListView, [string]$Header, [string]$Binding, [double]$Width = 200)
    $col = New-Object System.Windows.Controls.GridViewColumn
    $col.Header = $Header; $col.Width = $Width
    $col.DisplayMemberBinding = [System.Windows.Data.Binding]::new($Binding)
    $ListView.View.Columns.Add($col)
}

function Read-CcFolder {
    param([string]$Title = 'Ordner waehlen', [string]$Initial = '')
    try {
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
        $d = New-Object System.Windows.Forms.FolderBrowserDialog
        $d.Description = $Title; $d.ShowNewFolderButton = $false
        if ($Initial -and (Test-Path $Initial)) { $d.SelectedPath = $Initial }
        if ($d.ShowDialog() -eq 'OK') { return $d.SelectedPath }
        return $null
    } catch { return $null }
}

function Read-CcFile {
    param([string]$Title = 'Datei(en) waehlen', [string]$Filter = 'Alle Dateien|*.*')
    try {
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
        $d = New-Object System.Windows.Forms.OpenFileDialog
        $d.Title = $Title; $d.Filter = $Filter; $d.Multiselect = $true
        if ($d.ShowDialog() -eq 'OK') { return @($d.FileNames) }
        return @()
    } catch { return @() }
}

function Show-CcConfirm {
    param([string]$Msg, [string]$Title = 'SysPilot CareCenter')
    $r = [System.Windows.MessageBox]::Show($Msg, $Title, 'YesNo', 'Warning')
    return ($r -eq 'Yes')
}

function Show-CcInfo {
    param([string]$Msg, [string]$Title = 'SysPilot CareCenter')
    [System.Windows.MessageBox]::Show($Msg, $Title, 'OK', 'Information') | Out-Null
}

function New-CcGridLength {
    <# RowDefinition/ColumnDefinition: Height/Width sind GridLength/GridUnit -
       New-Object -Parameter geht nicht, daher Create + Zuweisung. #>
    param([string]$Size = '*', [switch]$IsColumn)
    if ($IsColumn) {
        $d = New-Object System.Windows.Controls.ColumnDefinition
        $d.Width = $Size
        return $d
    }
    $d = New-Object System.Windows.Controls.RowDefinition
    $d.Height = $Size
    return $d
}

function Invoke-CcBusy {
    <# Fuehrt $Action aus, zeigt Warte-Cursor, liefert Result. #>
    param([scriptblock]$Action, $Win)
    try {
        if ($Win) { $Win.Cursor = [System.Windows.Input.Cursors]::Wait }
        & $Action
    } finally {
        if ($Win) { $Win.Cursor = [System.Windows.Input.Cursors]::Arrow }
    }
}

# =====================================================================
# DATEN-LAYER (scans/actions - werden von den WPF-Pages genutzt)
# =====================================================================

function Get-CcSystemSnapshot {
    <# Schnappschuss fuer Checkup/Score. #>
    $os = Get-CimInstance Win32_OperatingSystem
    $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
    $ramGB = [math]::Round($os.TotalVisibleMemorySize/1MB,1)
    $freeGB = [math]::Round($os.FreePhysicalMemory/1MB,1)
    $vols = @(Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter -and $_.DriveType -eq 'Fixed' })
    $diskFreeGB = [math]::Round((($vols | Measure-Object SizeRemaining -Sum).Sum)/1GB,1)
    $diskSizeGB = [math]::Round((($vols | Measure-Object Size -Sum).Sum)/1GB,1)
    $startupCount = 0
    try {
        $startupCount += @(Get-ItemProperty 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue).PSObject.Properties.Count
        $startupCount += @(Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue).PSObject.Properties.Count
        $startupCount += @(Get-ChildItem "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup" -ErrorAction SilentlyContinue).Count
        $startupCount += @(Get-ChildItem 'C:\ProgramData\Microsoft\Windows\Start Menu\Programs\Startup' -ErrorAction SilentlyContinue).Count
    } catch {}
    $tempMB = 0
    try { $tempMB = [math]::Round(((Get-ChildItem $env:TEMP -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum)/1MB,0) } catch {}
    $mp = $null; try { $mp = Get-MpComputerStatus -ErrorAction Stop } catch {}
    return [pscustomobject]@{
        OsCaption=$os.Caption; OsBuild=$os.BuildNumber; OsVersion=$os.Version
        CpuName=$cpu.Name; CpuCores=$cpu.NumberOfCores; CpuThreads=$cpu.NumberOfLogicalProcessors
        RamGB=$ramGB; RamFreeGB=$freeGB; RamUsedPct=[math]::Round(100*($ramGB-$freeGB)/$ramGB,0)
        DiskSizeGB=$diskSizeGB; DiskFreeGB=$diskFreeGB; DiskFreePct=if($diskSizeGB){[math]::Round(100*$diskFreeGB/$diskSizeGB,0)}else{0}
        StartupCount=$startupCount; TempMB=$tempMB
        DefenderOn=($mp -and $mp.RealTimeProtectionEnabled)
        UptimeDays=[math]::Round(((Get-Date)-$os.LastBootUpTime).TotalDays,1)
        LastBoot=$os.LastBootUpTime
    }
}

function Get-CcCheckupItems {
    <# Checkup-Items: Status + Detail + Empfehlung. #>
    $snap = Get-CcSystemSnapshot
    $items = @()
    # RAM
    $ramStatus = if ($snap.RamUsedPct -gt 90) { 'kritisch' } elseif ($snap.RamUsedPct -gt 75) { 'warnung' } else { 'ok' }
    $items += [pscustomobject]@{ Bereich='Arbeitsspeicher'; Status=$ramStatus; Detail="{0} GB von {1} GB belegt ({2}%)" -f ($snap.RamGB-$snap.RamFreeGB), $snap.RamGB, $snap.RamUsedPct; Tipp='Speicher-Optimierer oder Autostart pruefen' }
    # Disk
    $diskStatus = if ($snap.DiskFreePct -lt 10) { 'kritisch' } elseif ($snap.DiskFreePct -lt 20) { 'warnung' } else { 'ok' }
    $items += [pscustomobject]@{ Bereich='Festplattenplatz'; Status=$diskStatus; Detail="{0} GB frei von {1} GB ({2}%)" -f $snap.DiskFreeGB, $snap.DiskSizeGB, $snap.DiskFreePct; Tipp='System-Reiniger oder Gross-Dateien-Manager' }
    # Temp
    $tmpStatus = if ($snap.TempMB -gt 2000) { 'warnung' } elseif ($snap.TempMB -gt 500) { 'info' } else { 'ok' }
    $items += [pscustomobject]@{ Bereich='Temp-Dateien'; Status=$tmpStatus; Detail="{0} MB in %TEMP%" -f $snap.TempMB; Tipp='Allzweck-Cleaner' }
    # Startup
    $stStatus = if ($snap.StartupCount -gt 20) { 'warnung' } elseif ($snap.StartupCount -gt 12) { 'info' } else { 'ok' }
    $items += [pscustomobject]@{ Bereich='Autostart-Programme'; Status=$stStatus; Detail="{0} Eintraege" -f $snap.StartupCount; Tipp='Autostart-Manager' }
    # Defender
    $defStatus = if ($snap.DefenderOn) { 'ok' } else { 'kritisch' }
    $items += [pscustomobject]@{ Bereich='Windows Defender'; Status=$defStatus; Detail=$(if($snap.DefenderOn){'Echtzeit-Schutz aktiv'}else{'Echtzeit-Schutz INAKTIV'}); Tipp='SysPilot-Schutz pruefen' }
    # Uptime
    $upStatus = if ($snap.UptimeDays -gt 30) { 'info' } elseif ($snap.UptimeDays -gt 14) { 'warnung' } else { 'ok' }
    $items += [pscustomobject]@{ Bereich='System-Laufzeit'; Status=$upStatus; Detail="{0} Tage seit letztem Boot" -f $snap.UptimeDays; Tipp='Neustart bei Gelegenheit' }
    # OS
    $items += [pscustomobject]@{ Bereich='Betriebssystem'; Status='info'; Detail="$($snap.OsCaption) (Build $($snap.OsBuild))"; Tipp='' }
    return $items
}

function Get-CcScore {
    <# System-Score 0-100 (WiseX-Analog). #>
    $snap = Get-CcSystemSnapshot
    $score = 100
    if ($snap.RamUsedPct -gt 90) { $score -= 20 } elseif ($snap.RamUsedPct -gt 75) { $score -= 10 }
    if ($snap.DiskFreePct -lt 10) { $score -= 25 } elseif ($snap.DiskFreePct -lt 20) { $score -= 12 }
    if ($snap.StartupCount -gt 20) { $score -= 15 } elseif ($snap.StartupCount -gt 12) { $score -= 8 }
    if (-not $snap.DefenderOn) { $score -= 20 }
    if ($snap.TempMB -gt 2000) { $score -= 8 } elseif ($snap.TempMB -gt 500) { $score -= 4 }
    if ($snap.UptimeDays -gt 30) { $score -= 5 }
    return [Math]::Max(0, $score)
}

function Get-CcDisabledStartupStore {
    param([string]$Mode = 'read', $Entry = $null)
    $f = Join-Path $env:LOCALAPPDATA 'SysPilot\cc-disabled-startup.json'
    $list = @()
    if (Test-Path $f) { try { $list = @(Get-Content $f -Raw -Encoding UTF8 | ConvertFrom-Json) } catch { $list = @() } }
    if ($Mode -eq 'add' -and $Entry) { $list += $Entry; $list | ConvertTo-Json -Depth 4 | Set-Content $f -Encoding UTF8 }
    if ($Mode -eq 'remove' -and $Entry) { $list = @($list | Where-Object { -not ($_.KeyPath -eq $Entry.KeyPath -and $_.Name -eq $Entry.Name) }); if ($list.Count -eq 0) { Remove-Item $f -Force -ErrorAction SilentlyContinue } else { $list | ConvertTo-Json -Depth 4 | Set-Content $f -Encoding UTF8 } }
    return $list
}

function Get-CcStartupItems {
    <# Autostart-Eintraege: Registry Run-Keys + Startup-Ordner +
       per CareCenter deaktivierte (JSON-Store + .disabled-Dateien). #>
    $items = @()
    foreach ($rk in @(
        @{ Path='HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'; Scope='Benutzer' },
        @{ Path='HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'; Scope='System' },
        @{ Path='HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run'; Scope='System32' }
    )) {
        try {
            $p = Get-ItemProperty $rk.Path -ErrorAction Stop
            foreach ($prop in $p.PSObject.Properties) {
                if ($prop.Name -match '^(PSPath|PSParentPath|PSChildName|PSDrive|PSProvider)$') { continue }
                $items += [pscustomobject]@{ Name=$prop.Name; Command=[string]$prop.Value; Scope=$rk.Scope; Source='Registry'; KeyPath=$rk.Path; Enabled=$true }
            }
        } catch {}
    }
    foreach ($sf in @(
        @{ Path="$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup"; Scope='Benutzer' },
        @{ Path='C:\ProgramData\Microsoft\Windows\Start Menu\Programs\Startup'; Scope='System' }
    )) {
        Get-ChildItem $sf.Path -Filter '*.lnk' -ErrorAction SilentlyContinue | ForEach-Object {
            $items += [pscustomobject]@{ Name=$_.BaseName; Command=$_.FullName; Scope=$sf.Scope; Source='StartupFolder'; KeyPath=$_.FullName; Enabled=$true }
        }
        Get-ChildItem $sf.Path -Filter '*.disabled' -ErrorAction SilentlyContinue | ForEach-Object {
            $orig = $_.FullName -replace '\.disabled$',''
            $items += [pscustomobject]@{ Name=$_.BaseName -replace '\.disabled$',''; Command=$orig; Scope=$sf.Scope; Source='StartupFolder'; KeyPath=$orig; Enabled=$false }
        }
    }
    # Per CareCenter deaktivierte Registry-Eintraege
    foreach ($d in @(Get-CcDisabledStartupStore)) {
        $items += [pscustomobject]@{ Name=$d.Name; Command=[string]$d.Value; Scope=$d.Scope; Source='Registry'; KeyPath=$d.KeyPath; Enabled=$false }
    }
    return $items
}

function Get-CcContextMenuItems {
    <# Kontextmenue-Eintraege (Explorer-Shell-Erweiterungen). #>
    $items = @()
    $roots = @(
        'HKEY_CLASSES_ROOT\AllFilesystemObjects\shell', 'HKEY_CLASSES_ROOT\Directory\shell',
        'HKEY_CLASSES_ROOT\Directory\Background\shell', 'HKEY_CLASSES_ROOT\Drive\shell',
        'HKEY_CLASSES_ROOT\Folder\shell', 'HKEY_CLASSES_ROOT\Unknown\shell',
        'HKEY_CLASSES_ROOT\lnkfile\shell', 'HKEY_CLASSES_ROOT\exefile\shell',
        'HKEY_CURRENT_USER\Software\Classes\Directory\shell',
        'HKEY_CURRENT_USER\Software\Classes\Directory\Background\shell',
        'HKEY_CURRENT_USER\Software\Classes\Folder\shell'
    )
    foreach ($root in $roots) {
        try {
            Get-ChildItem "Registry::$root" -ErrorAction Stop | ForEach-Object {
                $cmd = "$root\$($_.PSChildName)\command"
                $cmdItem = Get-Item "Registry::$cmd" -ErrorAction SilentlyContinue
                $cmdVal = if ($cmdItem) { $cmdItem.GetValue('') } else { $null }
                $items += [pscustomobject]@{ Location=$root; Name=$_.PSChildName; Command=[string]$cmdVal; KeyPath="Registry::$root\$($_.PSChildName)" }
            }
        } catch {}
    }
    return $items
}

function Get-CcProcesses {
    <# Prozess-Liste fuer Monitor. #>
    return @(Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 100 |
        ForEach-Object { [pscustomobject]@{ Name=$_.ProcessName; Id=$_.Id; MemMB=[math]::Round($_.WorkingSet64/1MB,0); CPU=[math]::Round($_.CPU,1); Path=$_.Path } })
}

function Get-CcHardwareInfo {
    <# Hardware-Uebersicht. #>
    $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
    $gpu = Get-CimInstance Win32_VideoController | Select-Object -First 1
    $os = Get-CimInstance Win32_OperatingSystem
    $ram = Get-CimInstance Win32_PhysicalMemory | Measure-Object Capacity -Sum
    $disks = @(Get-PhysicalDisk | ForEach-Object { [pscustomobject]@{ Name=$_.FriendlyName; SizeGB=[math]::Round($_.Size/1GB,0); MediaType=$_.MediaType; BusType=$_.BusType; Health=$_.HealthStatus } })
    $mb = Get-CimInstance Win32_BaseBoard
    $bios = Get-CimInstance Win32_BIOS
    return [pscustomobject]@{
        CpuName=$cpu.Name; CpuCores=$cpu.NumberOfCores; CpuThreads=$cpu.NumberOfLogicalProcessors; CpuMaxClock=$cpu.MaxClockSpeed
        GpuName=$gpu.Name; GpuVRAMGB=[math]::Round($gpu.AdapterRAM/1GB,1)
        RamGB=[math]::Round($ram.Sum/1GB,1); RamSlots=(Get-CimInstance Win32_PhysicalMemory).Count
        OsCaption=$os.Caption; OsBuild=$os.BuildNumber
        Motherboard="$($mb.Manufacturer) $($mb.Product)"; Bios="$($bios.Manufacturer) $($bios.SMBIOSBIOSVersion)"
        Disks=$disks
    }
}

function Get-CcTimelineEvents {
    <# Aktivitaets-Timeline: Recent Files, Power-Events, USB. #>
    $events = New-Object System.Collections.ArrayList
    $recentDir = "$env:APPDATA\Microsoft\Windows\Recent"
    Get-ChildItem $recentDir -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 30 | ForEach-Object {
        [void]$events.Add([pscustomobject]@{ Zeit=$_.LastWriteTime; Art='Datei'; Was=($_.Name -replace '\.lnk$',''); Detail='Zuletzt verwendet' })
    }
    try {
        Get-WinEvent -FilterHashtable @{ LogName='System'; StartTime=(Get-Date).AddDays(-14) } -MaxEvents 1000 -ErrorAction SilentlyContinue | Where-Object { $_.ProviderName -match 'Kernel-Power|Power-Troubleshooter' -and $_.Id -in 1,42,107,506,507 } | Select-Object -First 30 | ForEach-Object {
            $art = switch ($_.Id) { 1 {'Wake'} 42 {'Sleep'} 107 {'Resume'} 506 {'ModernStandby'} 507 {'ExitModernStandby'} default {'Power'} }
            [void]$events.Add([pscustomobject]@{ Zeit=$_.TimeCreated; Art="Power:$art"; Was=$_.ProviderName; Detail=(($_.Message -split "`n")[0]) })
        }
    } catch {}
    return @($events | Sort-Object Zeit -Descending | Select-Object -First 60)
}

function Get-CcBootEvents {
    <# Boot-Analyse: Diagnostics-Performance-Events. #>
    try {
        $evts = Get-WinEvent -FilterHashtable @{ LogName='Microsoft-Windows-Diagnostics-Performance/Operational'; Id=100 } -MaxEvents 15 -ErrorAction Stop
    } catch { return @() }
    $out = @()
    foreach ($e in $evts) {
        try {
            $xml = [xml]$e.ToXml()
            $data = @{}
            foreach ($d in $xml.Event.EventData.Data) { $data[$d.Name] = $d.'#text' }
            $out += [pscustomobject]@{
                Zeit=$e.TimeCreated
                BootMs=if($data['BootTime']){[int64]$data['BootTime']}else{0}
                MainMs=if($data['MainPathBootTime']){[int64]$data['MainPathBootTime']}else{0}
                DegrMs=if($data['BootDegradationTime']){[int64]$data['BootDegradationTime']}else{0}
            }
        } catch {}
    }
    return $out
}

# =====================================================================
# WPF-FENSTER
# =====================================================================

function Show-SysPilotCareCenterWindow {
    <# SysPilot CareCenter - WiseCare365-Nachbau als WPF.
       5 Kategorien, ~33 Werkzeuge, dunkles Theme. #>
    if ([Threading.Thread]::CurrentThread.ApartmentState -ne 'STA') {
        Write-Warning 'CareCenter braucht STA-Thread (powershell.exe).'
        return $false
    }
    $window = New-Object System.Windows.Window
    if (Test-SysPilotWindowAlreadyOpen -Key 'syspilot-carecenter' -Win $window) { return }
    if (Get-Command Set-SysPilotWpfDarkTheme -ErrorAction SilentlyContinue) { Set-SysPilotWpfDarkTheme -Win $window }
    $window.Title = 'SysPilot CareCenter'
    $window.Width = 1200; $window.Height = 780
    $window.WindowStartupLocation = 'CenterScreen'
    $window.MinWidth = 900; $window.MinHeight = 600

    # Layout: links Navigation, rechts Inhalt, unten Status
    $root = New-Object System.Windows.Controls.Grid
    $root.RowDefinitions.Add((New-CcGridLength '*')) | Out-Null
    $root.RowDefinitions.Add((New-CcGridLength 'Auto')) | Out-Null
    $root.ColumnDefinitions.Add((New-CcGridLength '200' -IsColumn)) | Out-Null
    $root.ColumnDefinitions.Add((New-CcGridLength '*' -IsColumn)) | Out-Null

    # Linke Navigation
    $nav = New-Object System.Windows.Controls.ListBox
    $nav.Background = '#FF1A1A22'; $nav.Foreground = '#FFE8E8F2'
    $nav.BorderThickness = '0,0,1,0'; $nav.BorderBrush = '#FF3A3A4A'
    $nav.FontSize = 13; $nav.Padding = '8'
    [System.Windows.Controls.Grid]::SetRow($nav,0); [System.Windows.Controls.Grid]::SetColumn($nav,0)
    $root.Children.Add($nav) | Out-Null

    # Rechte Seite: Content + Status
    $right = New-Object System.Windows.Controls.Grid
    $right.RowDefinitions.Add((New-CcGridLength '*')) | Out-Null
    $right.RowDefinitions.Add((New-CcGridLength 'Auto')) | Out-Null
    [System.Windows.Controls.Grid]::SetRow($right,0); [System.Windows.Controls.Grid]::SetColumn($right,1)
    $root.Children.Add($right) | Out-Null

    $content = New-Object System.Windows.Controls.ScrollViewer
    $content.VerticalScrollBarVisibility = 'Auto'; $content.Padding = '16'
    $contentHost = New-Object System.Windows.Controls.ContentControl
    $contentHost.Content = $content
    $right.Children.Add($contentHost) | Out-Null

    # Statuszeile
    $statusBar = New-Object System.Windows.Controls.Border
    $statusBar.Background = '#FF1A1A22'; $statusBar.BorderBrush = '#FF3A3A4A'; $statusBar.BorderThickness = '0,1,0,0'
    $statusTb = New-Object System.Windows.Controls.TextBlock
    $statusTb.Text = 'SysPilot CareCenter - WiseCare365-Nachbau'; $statusTb.FontSize = 11; $statusTb.Foreground = '#FF9CCC65'; $statusTb.Padding = '12,6'
    $statusBar.Child = $statusTb
    [System.Windows.Controls.Grid]::SetRow($statusBar,1); [System.Windows.Controls.Grid]::SetColumnSpan($statusBar,2)
    $root.Children.Add($statusBar) | Out-Null

    $window.Content = $root

    # Kategorien
    $cats = @(
        @{ Id='checkup';  Label='PC-Check';        Icon='[i]' },
        @{ Id='cleaner';  Label='System-Reiniger'; Icon='[C]' },
        @{ Id='tuneup';   Label='System-Tuning';   Icon='[T]' },
        @{ Id='privacy';  Label='Datenschutz';     Icon='[P]' },
        @{ Id='monitor';  Label='System-Monitor';  Icon='[M]' }
    )
    foreach ($c in $cats) { $nav.Items.Add("$($c.Icon)  $($c.Label)") | Out-Null }

    # Page-Builder Dispatch
    # WICHTIG: Build-Cc*Page emittiert Nebenoutput (Buttons etc.) -
    # alles ausnullen, sonst wird $page zu Object[] und WPF zeigt
    # "Object Array" statt der Seite.
    $buildPage = {
        param($catId)
        $sp = New-Object System.Windows.Controls.StackPanel
        switch ($catId) {
            'checkup' { Build-CcCheckupPage $sp $window $statusTb | Out-Null }
            'cleaner' { Build-CcCleanerPage $sp $window $statusTb | Out-Null }
            'tuneup'  { Build-CcTuneupPage  $sp $window $statusTb | Out-Null }
            'privacy' { Build-CcPrivacyPage $sp $window $statusTb | Out-Null }
            'monitor' { Build-CcMonitorPage $sp $window $statusTb | Out-Null }
        }
        return $sp
    }

    $nav.Add_SelectionChanged({
        param($s,$e)
        try {
            $idx = $nav.SelectedIndex
            if ($idx -lt 0) { return }
            $catId = $cats[$idx].Id
            $page = & $buildPage $catId
            if (-not $page -or $page.Children.Count -eq 0) {
                $page = New-Object System.Windows.Controls.StackPanel
                $tb = New-Object System.Windows.Controls.TextBlock
                $tb.Text = "Seite '$catId' ist leer."; $tb.Foreground = '#FFEF5350'; $tb.FontSize = 14; $tb.Margin = '20'
                $page.Children.Add($tb) | Out-Null
            }
            $content.Content = $page
            Set-CcStatus $statusTb "Kategorie: $($cats[$idx].Label)"
        } catch {
            $err = New-Object System.Windows.Controls.StackPanel
            $tb = New-Object System.Windows.Controls.TextBlock
            $tb.Text = "FEHLER beim Laden der Kategorie:`n$($_.Exception.Message)`n`n$($_.ScriptStackTrace)"
            $tb.Foreground = '#FFEF5350'; $tb.FontSize = 12; $tb.TextWrapping = 'Wrap'; $tb.Margin = '20'
            $err.Children.Add($tb) | Out-Null
            $content.Content = $err
            Set-CcStatus $statusTb "FEHLER: $($_.Exception.Message)" '#FFEF5350'
        }
    }.GetNewClosure())

    $nav.SelectedIndex = 0
    $window.Add_Closed({ param($s,$e) })
    $window.ShowDialog() | Out-Null
    return $true
}

# =====================================================================
# SEITE 1: PC-CHECK
# =====================================================================

function Build-CcCheckupPage {
    param($Panel, $Win, $Status)

    # Checkup-Scan
    $card = New-CcCard 'System-Checkup' 'Schnelltest: RAM, Disk, Temp, Autostart, Defender, Laufzeit'
    $Panel.Children.Add($card) | Out-Null
    $sp = $card.Child
    $st = Add-CcStatus $sp 'status1'
    $lv = New-CcResultList 180
    Add-CcListCol $lv 'Bereich' 'Bereich' 140
    Add-CcListCol $lv 'Status' 'Status' 80
    Add-CcListCol $lv 'Details' 'Detail' 280
    Add-CcListCol $lv 'Tipp' 'Tipp' 200
    $sp.Children.Add($lv) | Out-Null
    $btnRow = New-Object System.Windows.Controls.StackPanel
    $btnRow.Orientation = 'Horizontal'; $btnRow.Margin = '0,8,0,0'
    $sp.Children.Add($btnRow) | Out-Null
    Add-CcButton $btnRow 'Checkup starten' {
        Set-CcStatus $st 'Scanne ...' '#FF4FC3F7'
        $items = Invoke-CcBusy { Get-CcCheckupItems } $Win
        $lv.ItemsSource = $items
        $ok = @($items | Where-Object Status -eq 'ok').Count
        $warn = @($items | Where-Object Status -eq 'warnung').Count
        $crit = @($items | Where-Object Status -eq 'kritisch').Count
        Set-CcStatus $st "Checkup: $ok OK, $warn Warnung, $crit kritisch" $(if($crit){'#FFEF5350'}elseif($warn){'#FFFFB74D'}else{'#FF9CCC65'})
    } -Color '#FF2E7D32'
    Add-CcButton $btnRow 'Checkup-Zeitplan' {
        $r = Show-CcConfirm "Woechentlichen Checkup als geplante Aufgabe einrichten?"
        if (-not $r) { return }
        try {
            $modPath = Join-Path $PSScriptRoot 'CareCenterWpf.psm1'
            $logPath = Join-Path $env:LOCALAPPDATA 'SysPilot\checkup-last.txt'
            $cmd = "Import-Module '$modPath' -Force; Get-CcCheckupItems | Format-Table -AutoSize | Out-File '$logPath' -Encoding UTF8"
            $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -Command `"$cmd`""
            $trigger = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Sunday -At '10:00'
            Register-ScheduledTask -TaskName 'SysPilot CareCenter Checkup' -Action $action -Trigger $trigger -Force -ErrorAction Stop | Out-Null
            Set-CcStatus $st "Checkup-Zeitplan erstellt (So 10:00, Log: $logPath)" '#FF9CCC65'
        } catch { Set-CcStatus $st "Fehler: $($_.Exception.Message)" '#FFEF5350' }
    }

    # Clean Record
    $card2 = New-CcCard 'Clean Record' 'Letzte Dateien, Sprunglisten, Suchverlauf, Zwischenablage loeschen'
    $Panel.Children.Add($card2) | Out-Null
    $sp2 = $card2.Child
    $st2 = Add-CcStatus $sp2 'status2'
    Add-CcButton $sp2 'Verlauf bereinigen' {
        $r = Show-CcConfirm "Letzte Dateien, Sprunglisten, Suchverlauf und Clipboard loeschen?"
        if (-not $r) { return }
        $freed = 0; $err = @()
        # Recent Docs
        try { Get-ChildItem "$env:APPDATA\Microsoft\Windows\Recent" -File -Force -ErrorAction SilentlyContinue | ForEach-Object { $freed += $_.Length; Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue } } catch {}
        # Jump Lists
        try { Get-ChildItem "$env:APPDATA\Microsoft\Windows\Recent\AutomaticDestinations" -File -Force -ErrorAction SilentlyContinue | ForEach-Object { $freed += $_.Length; Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue } } catch {}
        # TypedPaths
        try { Remove-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\TypedPaths' -Name 'url*' -Force -ErrorAction SilentlyContinue } catch {}
        # Search history
        try { Remove-Item 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\WordWheelQuery' -Recurse -Force -ErrorAction SilentlyContinue } catch {}
        # Clipboard
        try { Set-Clipboard -Value '' -ErrorAction SilentlyContinue } catch {}
        Set-CcStatus $st2 "Clean Record: $([math]::Round($freed/1KB,0)) KB entfernt" '#FF9CCC65'
    } -Color '#FF6A1B9A'

    # SysPilot-Schutz (Wise Protection)
    $card3 = New-CcCard 'SysPilot-Schutz' 'Guardian-Status, Defender, Backup, Restore Point, Schnellscan'
    $Panel.Children.Add($card3) | Out-Null
    $sp3 = $card3.Child
    $st3 = Add-CcStatus $sp3 'status3'
    $btnRow3 = New-Object System.Windows.Controls.StackPanel
    $btnRow3.Orientation = 'Horizontal'; $btnRow3.Margin = '0,8,0,0'
    $sp3.Children.Add($btnRow3) | Out-Null
    Add-CcButton $btnRow3 'Status' {
        $g = Get-SysPilotGuardianConfig -ErrorAction SilentlyContinue
        $task = Get-ScheduledTask -TaskName 'SysPilot Guardian' -ErrorAction SilentlyContinue
        $gStat = if ($task -and $g.Enabled) { 'AKTIV' } else { 'INAKTIV' }
        $mp = Get-MpComputerStatus -ErrorAction SilentlyContinue
        $dStat = if ($mp.RealTimeProtectionEnabled) { 'AKTIV' } else { 'INAKTIV' }
        Set-CcStatus $st3 "Guardian: $gStat | Defender: $dStat" $(if($gStat -eq 'AKTIV' -and $dStat -eq 'AKTIV'){'#FF9CCC65'}else{'#FFEF5350'})
    }
    Add-CcButton $btnRow3 'Restore Point' {
        try { Checkpoint-Computer -Description 'SysPilot CareCenter' -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop; Set-CcStatus $st3 'Restore Point erstellt' '#FF9CCC65' }
        catch { Set-CcStatus $st3 "Fehler: $($_.Exception.Message)" '#FFEF5350' }
    }
    Add-CcButton $btnRow3 'Defender-Scan' {
        Start-MpScan -ScanType QuickScan -ErrorAction SilentlyContinue
        Set-CcStatus $st3 'Defender-Schnellscan gestartet' '#FF4FC3F7'
    }
    Add-CcButton $btnRow3 'Guardian-Menue' { Show-SysPilotGuardianMenu }

    # Utilities
    $card4 = New-CcCard 'Utilities' 'Uninstaller, Speicher-Optimierer, Auto-Herunterfahren, Daten-Wiederherstellung, Duplikat-Finder, Datei-Loeser'
    $Panel.Children.Add($card4) | Out-Null
    $sp4 = $card4.Child
    $st4 = Add-CcStatus $sp4 'status4'
    $utilGrid = New-Object System.Windows.Controls.WrapPanel
    $utilGrid.Margin = '0,8,0,0'
    $sp4.Children.Add($utilGrid) | Out-Null
    Add-CcButton $utilGrid 'Programme' { Show-SysPilotUninstallMenu } -Color '#FF37474F'
    Add-CcButton $utilGrid 'Speicher' { Show-SysPilotMemoryOptimizer } -Color '#FF37474F'
    Add-CcButton $utilGrid 'Auto-Shutdown' { Show-SysPilotAutoShutdown } -Color '#FF37474F'
    Add-CcButton $utilGrid 'Wiederherstellung' { Show-SysPilotDataRecovery } -Color '#FF37474F'
    Add-CcButton $utilGrid 'Duplikate' { Show-SysPilotDuplicateFinder } -Color '#FF37474F'
    Add-CcButton $utilGrid 'Force Delete' { Show-SysPilotForceDelete } -Color '#FF37474F'
}

# =====================================================================
# SEITE 2: SYSTEM-REINIGER
# =====================================================================

function Build-CcCleanerPage {
    param($Panel, $Win, $Status)

    # Registry-Cleaner
    $card = New-CcCard 'Registry-Cleaner' 'Scannt Uninstall-Leichen, MUICache, MRU, Telemetrie - mit Backup'
    $Panel.Children.Add($card) | Out-Null
    $sp = $card.Child
    $st = Add-CcStatus $sp 'status1'
    $lv = New-CcResultList 160
    Add-CcListCol $lv 'Kategorie' 'Category' 160
    Add-CcListCol $lv 'Eintraege' 'Count' 80
    Add-CcListCol $lv 'Details' 'Reason' 300
    $sp.Children.Add($lv) | Out-Null
    $btnRow = New-Object System.Windows.Controls.StackPanel
    $btnRow.Orientation = 'Horizontal'; $btnRow.Margin = '0,8,0,0'
    $sp.Children.Add($btnRow) | Out-Null
    $script:ccRegItems = @()
    Add-CcButton $btnRow 'Scannen' {
        Set-CcStatus $st 'Scanne Registry ...' '#FF4FC3F7'
        $items = Invoke-CcBusy { Get-SysPilotRegistryJunkItems } $Win
        $groups = $items | Group-Object Category | ForEach-Object { [pscustomobject]@{ Category=$_.Name; Count=$_.Count; Reason=($_.Group | Select-Object -First 1).Reason } }
        $lv.ItemsSource = $groups
        $script:ccRegItems = $items
        Set-CcStatus $st "$($items.Count) Eintraege in $($groups.Count) Kategorien" '#FF9CCC65'
    }
    Add-CcButton $btnRow 'Alle loeschen' {
        if (-not $script:ccRegItems -or $script:ccRegItems.Count -eq 0) { Set-CcStatus $st 'Erst scannen!' '#FFEF5350'; return }
        if (-not (Show-CcConfirm "$($script:ccRegItems.Count) Registry-Eintraege loeschen? Backup wird erstellt.")) { return }
        $r = Invoke-CcBusy { Invoke-SysPilotRegistryClean -Items $script:ccRegItems } $Win
        Set-CcStatus $st "[OK] $($r.Removed) entfernt, $($r.Failed.Count) Fehler" $(if($r.Failed.Count){'#FFEF5350'}else{'#FF9CCC65'})
        if ($r.Backup.Count -gt 0) { Set-CcStatus $st "$($r.Backup.Count) Backups in $($r.Backup[0] | Split-Path)" '#FF4FC3F7' }
    } -Color '#FFB71C1C'

    # Allzweck-Cleaner (Common)
    $card2 = New-CcCard 'Allzweck-Cleaner' 'Temp, Windows-Temp, Update-Cache, Thumbnail-Cache, Shader-Cache, Fehlerberichte, Browser-Cache'
    $Panel.Children.Add($card2) | Out-Null
    $sp2 = $card2.Child
    $st2 = Add-CcStatus $sp2 'status2'
    $lv2 = New-CcResultList 160
    Add-CcListCol $lv2 'Ziel' 'Name' 200
    Add-CcListCol $lv2 'Groesse (MB)' 'SizeMB' 100
    Add-CcListCol $lv2 'Admin' 'Admin' 60
    $sp2.Children.Add($lv2) | Out-Null
    $btnRow2 = New-Object System.Windows.Controls.StackPanel
    $btnRow2.Orientation = 'Horizontal'; $btnRow2.Margin = '0,8,0,0'
    $sp2.Children.Add($btnRow2) | Out-Null
    $script:ccCleanTargets = @()
    Add-CcButton $btnRow2 'Groessen scannen' {
        Set-CcStatus $st2 'Scanne Groessen ...' '#FF4FC3F7'
        $targets = Get-SysPilotCleanupTargets
        $results = foreach ($t in $targets) {
            $mb = Get-FolderSizeMB -Path $t.Path -Filter $t.Filter -OlderThanDays $t.OlderThanDays
            [pscustomobject]@{ Name=$t.Name; SizeMB=$mb; Admin=$t.Admin; Path=$t.Path; Filter=$t.Filter; OlderThanDays=$t.OlderThanDays; ProcessCheck=$t.ProcessCheck; StopService=$t.StopService }
        }
        $lv2.ItemsSource = $results | Sort-Object SizeMB -Descending
        $script:ccCleanTargets = $results
        $total = ($results | Measure-Object SizeMB -Sum).Sum
        Set-CcStatus $st2 "Total: $([math]::Round($total,0)) MB in $($results.Count) Zielen" '#FF9CCC65'
    }
    Add-CcButton $btnRow2 'Ausgewaehlte loeschen' {
        $sel = @($lv2.SelectedItems)
        if ($sel.Count -eq 0) { Set-CcStatus $st2 'Nichts ausgewaehlt!' '#FFEF5350'; return }
        if (-not (Show-CcConfirm "$($sel.Count) Ziel(e) loeschen?")) { return }
        $freed = 0; $err = 0
        foreach ($s in $sel) {
            try {
                if ($s.ProcessCheck -and (Get-Process -Name $s.ProcessCheck -ErrorAction SilentlyContinue)) { continue }
                if ($s.StopService) { Stop-Service $s.StopService -Force -ErrorAction SilentlyContinue }
                Get-ChildItem $s.Path -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object { -not $s.Filter -or $_.Name -like $s.Filter } | ForEach-Object {
                    if ($s.OlderThanDays -gt 0 -and $_.LastWriteTime -gt (Get-Date).AddDays(-$s.OlderThanDays)) { return }
                    $freed += $_.Length; Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue
                }
                if ($s.StopService) { Start-Service $s.StopService -ErrorAction SilentlyContinue }
            } catch { $err++ }
        }
        Set-CcStatus $st2 "[OK] $([math]::Round($freed/1MB,1)) MB frei, $err Fehler" '#FF9CCC65'
    } -Color '#FFB71C1C'

    # Erweiterter Cleaner
    $card3 = New-CcCard 'Erweiterter Cleaner' 'Dateityp-Gruppen: tmp, log, bak, crash, thumb, iso, browser-backups'
    $Panel.Children.Add($card3) | Out-Null
    $sp3 = $card3.Child
    $st3 = Add-CcStatus $sp3 'status3'
    $lv3 = New-CcResultList 140
    Add-CcListCol $lv3 'Gruppe' 'Group' 250
    Add-CcListCol $lv3 'Dateien' 'Count' 80
    Add-CcListCol $lv3 'MB' 'MB' 80
    $sp3.Children.Add($lv3) | Out-Null
    $btnRow3 = New-Object System.Windows.Controls.StackPanel
    $btnRow3.Orientation = 'Horizontal'; $btnRow3.Margin = '0,8,0,0'
    $sp3.Children.Add($btnRow3) | Out-Null
    Add-CcButton $btnRow3 'Ordner + Typen scannen' {
        $folder = Read-CcFolder 'Ordner fuer Advanced Cleaner' 'C:\'
        if (-not $folder) { return }
        $groups = Get-SysPilotAdvancedCleanerGroups
        $items = @()
        foreach ($g in $groups) {
            $files = @()
            foreach ($ext in $g.Exts) {
                $files += @(Get-ChildItem $folder -Recurse -File -Force -Filter $ext -ErrorAction SilentlyContinue |
                    Where-Object { $_.FullName -notmatch '\\System Volume Information|\\\$Recycle\.Bin|\\Windows\\(WinSxS|System32|SysWOW64)' })
            }
            $files = $files | Sort-Object Length -Descending -Unique
            $sum = ($files | Measure-Object Length -Sum).Sum
            if (-not $sum) { $sum = 0 }
            $items += [pscustomobject]@{ Group=$g.Label; Count=$files.Count; MB=[math]::Round($sum/1MB,1); Files=$files }
        }
        $lv3.ItemsSource = $items | Where-Object Count -gt 0 | Sort-Object MB -Descending
        $script:ccAdvResults = $items
        $total = ($items | Measure-Object MB -Sum).Sum
        Set-CcStatus $st3 "Total: $([math]::Round($total,1)) MB" '#FF9CCC65'
    }
    Add-CcButton $btnRow3 'Ausgewaehlte loeschen' {
        $sel = @($lv3.SelectedItems)
        if ($sel.Count -eq 0) { Set-CcStatus $st3 'Nichts ausgewaehlt!' '#FFEF5350'; return }
        if (-not (Show-CcConfirm "$($sel.Count) Gruppe(n) loeschen? Kein Papierkorb!")) { return }
        $freed = 0L; $dc = 0; $fail = 0
        foreach ($s in $sel) {
            foreach ($f in $s.Files) {
                try { $sz = $f.Length; Remove-Item $f.FullName -Force -ErrorAction Stop; $freed += $sz; $dc++ }
                catch { $fail++ }
            }
        }
        Set-CcStatus $st3 "[OK] $dc Datei(en), $([math]::Round($freed/1MB,1)) MB frei, $fail Fehler" '#FF9CCC65'
    } -Color '#FFB71C1C'

    # System-Verschlankung
    $card4 = New-CcCard 'System-Verschlankung' 'DISM Component Cleanup, Windows-Features, Bloatware'
    $Panel.Children.Add($card4) | Out-Null
    $sp4 = $card4.Child
    $st4 = Add-CcStatus $sp4 'status4'
    $btnRow4 = New-Object System.Windows.Controls.StackPanel
    $btnRow4.Orientation = 'Horizontal'; $btnRow4.Margin = '0,8,0,0'
    $sp4.Children.Add($btnRow4) | Out-Null
    Add-CcButton $btnRow4 'DISM Cleanup' {
        if (-not (Show-CcConfirm 'DISM Component Cleanup starten? Dauert 10-30 Minuten.')) { return }
        Set-CcStatus $st4 'DISM laeuft ...' '#FF4FC3F7'
        & Dism.exe /Online /Cleanup-Image /StartComponentCleanup /ResetBase 2>&1 | ForEach-Object { Write-Host $_ }
        Set-CcStatus $st4 'DISM abgeschlossen' '#FF9CCC65'
    } -Color '#FF6A1B9A'
    Add-CcButton $btnRow4 'Bloatware-Manager' { Show-SysPilotBloatManager }
    Add-CcButton $btnRow4 'UWP-Manager' { Show-SysPilotUwpManager }

    # Grosse-Dateien-Manager
    $card5 = New-CcCard 'Grosse-Dateien-Manager' 'Findet die groessten Dateien im Benutzerprofil'
    $Panel.Children.Add($card5) | Out-Null
    $sp5 = $card5.Child
    $st5 = Add-CcStatus $sp5 'status5'
    $lv5 = New-CcResultList 160
    Add-CcListCol $lv5 'Datei' 'Name' 300
    Add-CcListCol $lv5 'MB' 'SizeMB' 80
    Add-CcListCol $lv5 'Pfad' 'Path' 250
    $sp5.Children.Add($lv5) | Out-Null
    $btnRow5 = New-Object System.Windows.Controls.StackPanel
    $btnRow5.Orientation = 'Horizontal'; $btnRow5.Margin = '0,8,0,0'
    $sp5.Children.Add($btnRow5) | Out-Null
    Add-CcButton $btnRow5 'Scannen' {
        Set-CcStatus $st5 'Scanne grosse Dateien ...' '#FF4FC3F7'
        $files = @(Find-SysPilotLargeFiles -Top 50 -MinMB 50 -ErrorAction SilentlyContinue)
        $lv5.ItemsSource = $files
        Set-CcStatus $st5 "$($files.Count) grosse Dateien gefunden" '#FF9CCC65'
    }
    Add-CcButton $btnRow5 'Ausgewaehlte oeffnen' {
        $sel = @($lv5.SelectedItems)
        if ($sel.Count -eq 0) { Set-CcStatus $st5 'Nichts ausgewaehlt!' '#FFEF5350'; return }
        foreach ($s in $sel) { try { Start-Process explorer.exe "/select,`"$($s.Pfad)`"" } catch {} }
    }

    # Leere Ordner
    $card6 = New-CcCard 'Leere-Ordner-Finder' 'Findet verwaiste leere Ordner im Benutzerprofil'
    $Panel.Children.Add($card6) | Out-Null
    $sp6 = $card6.Child
    $st6 = Add-CcStatus $sp6 'status6'
    $lv6 = New-CcResultList 140
    Add-CcListCol $lv6 'Ordner' 'Path' 400
    $sp6.Children.Add($lv6) | Out-Null
    $btnRow6 = New-Object System.Windows.Controls.StackPanel
    $btnRow6.Orientation = 'Horizontal'; $btnRow6.Margin = '0,8,0,0'
    $sp6.Children.Add($btnRow6) | Out-Null
    Add-CcButton $btnRow6 'Scannen' {
        Set-CcStatus $st6 'Scanne leere Ordner ...' '#FF4FC3F7'
        $dirs = @(Find-SysPilotEmptyFolders -Max 200 -ErrorAction SilentlyContinue)
        $lv6.ItemsSource = @($dirs | ForEach-Object { [pscustomobject]@{ Path=$_ } })
        Set-CcStatus $st6 "$($dirs.Count) leere Ordner gefunden" '#FF9CCC65'
    }
    Add-CcButton $btnRow6 'Ausgewaehlte loeschen' {
        $sel = @($lv6.SelectedItems)
        if ($sel.Count -eq 0) { Set-CcStatus $st6 'Nichts ausgewaehlt!' '#FFEF5350'; return }
        $ok = 0; $err = 0
        foreach ($s in $sel) { try { Remove-Item $s.Path -Recurse -Force -ErrorAction Stop; $ok++ } catch { $err++ } }
        Set-CcStatus $st6 "[OK] $ok Ordner geloescht, $err Fehler" '#FF9CCC65'
    } -Color '#FFB71C1C'

    # Datei-Wiederherstellung
    $card7 = New-CcCard 'Datei-Wiederherstellung' 'Verlorene/ geloeschte Dateien wiederfinden'
    $Panel.Children.Add($card7) | Out-Null
    $sp7 = $card7.Child
    $st7 = Add-CcStatus $sp7 'status7'
    Add-CcButton $sp7 'Wiederherstellungs-Assistent oeffnen' {
        Show-SysPilotDataRecovery
    } -Color '#FF37474F'
}

# =====================================================================
# SEITE 3: SYSTEM-TUNING
# =====================================================================

function Build-CcTuneupPage {
    param($Panel, $Win, $Status)

    # System-Optimierer
    $card = New-CcCard 'System-Optimierer' 'Visuelle Effekte, CPU-Prioritaet, Energiespar-Optionen, Hintergrund-Apps'
    $Panel.Children.Add($card) | Out-Null
    $sp = $card.Child
    $st = Add-CcStatus $sp 'status1'
    $toggles = @(
        @{ Name='Visuelle Effekte optimieren'; Reg='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' ; Val='VisualFXSetting'; On=2; Off=0; Desc='0=adjust, 1=best look, 2=best performance, 3=custom' },
        @{ Name='Hintergrund-Apps einschronoen'; Reg='HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' ; Val='GlobalUserDisabled'; On=1; Off=0; Desc='1=disabled, 0=enabled' },
        @{ Name='Transparenz-Effekte aus'; Reg='HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' ; Val='EnableTransparency'; On=0; Off=1; Desc='0=off, 1=on' },
        @{ Name='Animationen aus'; Reg='HKCU:\Control Panel\Desktop\WindowMetrics' ; Val='MinAnimate'; On='0'; Off='1'; Desc='0=off, 1=on' },
        @{ Name='Menueverzoegerung reduzieren'; Reg='HKCU:\Control Panel\Desktop' ; Val='MenuShowDelay'; On='0'; Off='400'; Desc='ms' },
        @{ Name='Fenster-Drachen ohne Inhalt'; Reg='HKCU:\Control Panel\Desktop' ; Val='DragFullWindows'; On='0'; Off='1'; Desc='0=off, 1=on' }
    )
    foreach ($tg in $toggles) {
        $row = New-Object System.Windows.Controls.StackPanel
        $row.Orientation = 'Horizontal'; $row.Margin = '0,4,0,0'
        $sp.Children.Add($row) | Out-Null
        $cb = New-Object System.Windows.Controls.CheckBox
        $cb.Content = "$($tg.Name)"; $cb.FontSize = 12; $cb.Foreground = '#FFE8E8F2'; $cb.Margin = '0,0,8,0'
        $row.Children.Add($cb) | Out-Null
        $desc = New-Object System.Windows.Controls.TextBlock
        $desc.Text = $tg.Desc; $desc.FontSize = 10; $desc.Foreground = '#FF666680'; $desc.VerticalAlignment = 'Center'
        $row.Children.Add($desc) | Out-Null
        # Initial state
        try {
            $cur = (Get-ItemProperty $tg.Reg -Name $tg.Val -ErrorAction SilentlyContinue).$tg.Val
            if ($null -ne $cur) { $cb.IsChecked = ($cur -eq $tg.On) }
        } catch {}
        $cb.Add_Checked({
            try { Set-ItemProperty $tg.Reg -Name $tg.Val -Value $tg.On -Force -ErrorAction Stop; Set-CcStatus $st "$($tg.Name): AN" '#FF9CCC65' }
            catch { Set-CcStatus $st "Fehler: $($_.Exception.Message)" '#FFEF5350' }
        }.GetNewClosure())
        $cb.Add_Unchecked({
            try { Set-ItemProperty $tg.Reg -Name $tg.Val -Value $tg.Off -Force -ErrorAction Stop; Set-CcStatus $st "$($tg.Name): AUS" '#FF9CCC65' }
            catch { Set-CcStatus $st "Fehler: $($_.Exception.Message)" '#FFEF5350' }
        }.GetNewClosure())
    }
    Add-CcButton $sp 'System-Optimierer oeffnen' { Show-SysPilotSystemTuning } -Color '#FF37474F'

    # Disk-Optimierer
    $card2 = New-CcCard 'Disk-Optimierer' 'Analyse/Defrag/Trim je Medium (SSD vs HDD)'
    $Panel.Children.Add($card2) | Out-Null
    $sp2 = $card2.Child
    $st2 = Add-CcStatus $sp2 'status2'
    $lv2 = New-CcResultList 140
    Add-CcListCol $lv2 'Laufwerk' 'Drive' 80
    Add-CcListCol $lv2 'Label' 'Label' 100
    Add-CcListCol $lv2 'Groesse GB' 'SizeGB' 80
    Add-CcListCol $lv2 'Frei GB' 'FreeGB' 80
    Add-CcListCol $lv2 'Medium' 'Media' 80
    Add-CcListCol $lv2 'Fragment%' 'FragPct' 80
    $sp2.Children.Add($lv2) | Out-Null
    $btnRow2 = New-Object System.Windows.Controls.StackPanel
    $btnRow2.Orientation = 'Horizontal'; $btnRow2.Margin = '0,8,0,0'
    $sp2.Children.Add($btnRow2) | Out-Null
    Add-CcButton $btnRow2 'Laufwerke scannen' {
        Set-CcStatus $st2 'Scanne Laufwerke ...' '#FF4FC3F7'
        $vols = Invoke-CcBusy { Get-SysPilotVolumeOptimizeInfo } $Win
        $lv2.ItemsSource = $vols
        Set-CcStatus $st2 "$($vols.Count) Laufwerke" '#FF9CCC65'
    }
    Add-CcButton $btnRow2 'Ausgewaehltes optimieren' {
        $sel = @($lv2.SelectedItems)
        if ($sel.Count -eq 0) { Set-CcStatus $st2 'Nichts ausgewaehlt!' '#FFEF5350'; return }
        $drive = $sel[0].Drive
        if (-not (Show-CcConfirm "$drive optimieren? (SSD=Trim, HDD=Defrag)")) { return }
        Set-CcStatus $st2 "Optimiere $drive ..." '#FF4FC3F7'
        $r = Invoke-CcBusy { Invoke-SysPilotDiskOptimize -Drive $drive -TimeoutSec 7200 } $Win
        if ($r.Ok) { Set-CcStatus $st2 "$drive optimiert" '#FF9CCC65' } else { Set-CcStatus $st2 "Fehler: $($r.Error)" '#FFEF5350' }
    } -Color '#FF1565C0'

    # Registry-Defrag
    $card3 = New-CcCard 'Registry-Defrag' 'Backup + Groessen-Info (Windows kompaktiert automatisch)'
    $Panel.Children.Add($card3) | Out-Null
    $sp3 = $card3.Child
    $st3 = Add-CcStatus $sp3 'status3'
    $btnRow3 = New-Object System.Windows.Controls.StackPanel
    $btnRow3.Orientation = 'Horizontal'; $btnRow3.Margin = '0,8,0,0'
    $sp3.Children.Add($btnRow3) | Out-Null
    Add-CcButton $btnRow3 'Hives messen' {
        $hives = @('HKCU:\Software','HKLM:\SOFTWARE','HKLM:\SYSTEM','HKLM:\SAM','HKLM:\SECURITY')
        $txt = "Hives:`n"
        foreach ($h in $hives) {
            try { $c = (Get-ChildItem $h -ErrorAction Stop | Measure-Object).Count; $txt += "  $h : $c`n" }
            catch { $txt += "  $h : kein Zugriff`n" }
        }
        Set-CcStatus $st3 $txt '#FF9CCC65'
    }
    Add-CcButton $btnRow3 'Backup erstellen' {
        $outDir = Join-Path $env:LOCALAPPDATA 'SysPilot\regbackups'
        if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Force -Path $outDir | Out-Null }
        $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
        $files = @()
        foreach ($h in @(@{N='HKCU';P='HKCU:'},@{N='HKLM_SOFTWARE';P='HKLM:\SOFTWARE'},@{N='HKLM_SYSTEM';P='HKLM:\SYSTEM'})) {
            $out = Join-Path $outDir "$stamp-$($h.N).reg"
            & reg.exe export $h.P $out /y 2>$null | Out-Null
            if (Test-Path $out) { $files += $out }
        }
        Set-CcStatus $st3 "Backup: $($files.Count) Datei(en) in $outDir" '#FF9CCC65'
    } -Color '#FF2E7D32'

    # Autostart-Manager
    $card4 = New-CcCard 'Autostart-Manager' 'Registry Run-Keys + Startup-Ordner - aktivieren/deaktivieren'
    $Panel.Children.Add($card4) | Out-Null
    $sp4 = $card4.Child
    $st4 = Add-CcStatus $sp4 'status4'
    $lv4 = New-CcResultList 160
    Add-CcListCol $lv4 'Name' 'Name' 150
    Add-CcListCol $lv4 'Befehl' 'Command' 250
    Add-CcListCol $lv4 'Bereich' 'Scope' 80
    Add-CcListCol $lv4 'Quelle' 'Source' 100
    Add-CcListCol $lv4 'Aktiv' 'Enabled' 60
    $sp4.Children.Add($lv4) | Out-Null
    $btnRow4 = New-Object System.Windows.Controls.StackPanel
    $btnRow4.Orientation = 'Horizontal'; $btnRow4.Margin = '0,8,0,0'
    $sp4.Children.Add($btnRow4) | Out-Null
    Add-CcButton $btnRow4 'Laden' {
        Set-CcStatus $st4 'Lade Autostart ...' '#FF4FC3F7'
        $items = Invoke-CcBusy { Get-CcStartupItems } $Win
        $lv4.ItemsSource = $items
        Set-CcStatus $st4 "$($items.Count) Eintraege" '#FF9CCC65'
    }
    Add-CcButton $btnRow4 'Deaktivieren' {
        $sel = @($lv4.SelectedItems | Where-Object { $_.Enabled })
        if ($sel.Count -eq 0) { Set-CcStatus $st4 'Keine aktiven Eintraege ausgewaehlt!' '#FFEF5350'; return }
        $ok = 0; $err = 0
        foreach ($s in $sel) {
            try {
                if ($s.Source -eq 'Registry') {
                    $val = (Get-ItemProperty $s.KeyPath -Name $s.Name -ErrorAction Stop).$($s.Name)
                    if ($null -eq $val) { $val = (Get-Item $s.KeyPath).GetValue($s.Name) }
                    [void](Get-CcDisabledStartupStore -Mode 'add' -Entry ([pscustomobject]@{ Name=$s.Name; KeyPath=$s.KeyPath; Value=$val; Scope=$s.Scope }))
                    Remove-ItemProperty $s.KeyPath -Name $s.Name -Force -ErrorAction Stop
                } else {
                    Rename-Item $s.KeyPath "$($s.KeyPath).disabled" -Force -ErrorAction Stop
                }
                $s.Enabled = $false; $ok++
            } catch { $err++ }
        }
        $lv4.Items.Refresh()
        Set-CcStatus $st4 "[OK] $ok deaktiviert, $err Fehler" '#FF9CCC65'
    } -Color '#FFB71C1C'
    Add-CcButton $btnRow4 'Aktivieren' {
        $sel = @($lv4.SelectedItems | Where-Object { -not $_.Enabled })
        if ($sel.Count -eq 0) { Set-CcStatus $st4 'Keine deaktivierten Eintraege ausgewaehlt!' '#FFEF5350'; return }
        $ok = 0; $err = 0
        foreach ($s in $sel) {
            try {
                if ($s.Source -eq 'Registry') {
                    Set-ItemProperty $s.KeyPath -Name $s.Name -Value ([string]$s.Command) -Force -ErrorAction Stop
                    [void](Get-CcDisabledStartupStore -Mode 'remove' -Entry $s)
                } else {
                    Rename-Item "$($s.KeyPath).disabled" $s.KeyPath -Force -ErrorAction Stop
                }
                $s.Enabled = $true; $ok++
            } catch { $err++ }
        }
        $lv4.Items.Refresh()
        Set-CcStatus $st4 "[OK] $ok aktiviert, $err Fehler" '#FF9CCC65'
    } -Color '#FF2E7D32'

    # Kontextmenue-Manager
    $card5 = New-CcCard 'Kontextmenue-Manager' 'Explorer-Shell-Erweiterungen anzeigen und verwalten'
    $Panel.Children.Add($card5) | Out-Null
    $sp5 = $card5.Child
    $st5 = Add-CcStatus $sp5 'status5'
    $lv5 = New-CcResultList 140
    Add-CcListCol $lv5 'Ort' 'Location' 140
    Add-CcListCol $lv5 'Name' 'Name' 120
    Add-CcListCol $lv5 'Befehl' 'Command' 280
    $sp5.Children.Add($lv5) | Out-Null
    $btnRow5 = New-Object System.Windows.Controls.StackPanel
    $btnRow5.Orientation = 'Horizontal'; $btnRow5.Margin = '0,8,0,0'
    $sp5.Children.Add($btnRow5) | Out-Null
    Add-CcButton $btnRow5 'Laden' {
        Set-CcStatus $st5 'Lade Kontextmenue ...' '#FF4FC3F7'
        $items = Invoke-CcBusy { Get-CcContextMenuItems } $Win
        $lv5.ItemsSource = $items | Sort-Object Location, Name
        Set-CcStatus $st5 "$($items.Count) Eintraege" '#FF9CCC65'
    }
    Add-CcButton $btnRow5 'Ausgewaehltes loeschen' {
        $sel = @($lv5.SelectedItems)
        if ($sel.Count -eq 0) { Set-CcStatus $st5 'Nichts ausgewaehlt!' '#FFEF5350'; return }
        if (-not (Show-CcConfirm "$($sel.Count) Kontextmenue-Eintrag/Eintraege loeschen?")) { return }
        $err = 0
        foreach ($s in $sel) {
            try { Remove-Item $s.KeyPath -Recurse -Force -ErrorAction Stop }
            catch { $err++ }
        }
        Set-CcStatus $st5 "[OK] $($sel.Count-$err) geloescht, $err Fehler" '#FF9CCC65'
    } -Color '#FFB71C1C'

    # Spiel-Booster
    $card6 = New-CcCard 'Spiel-Booster' 'Game Mode, GameDVR aus, HAGS, Energieplan, MMCSS'
    $Panel.Children.Add($card6) | Out-Null
    $sp6 = $card6.Child
    $st6 = Add-CcStatus $sp6 'status6'
    $btnRow6 = New-Object System.Windows.Controls.StackPanel
    $btnRow6.Orientation = 'Horizontal'; $btnRow6.Margin = '0,8,0,0'
    $sp6.Children.Add($btnRow6) | Out-Null
    Add-CcButton $btnRow6 'Boost anwenden' {
        Set-CcStatus $st6 'Wende Spiel-Boost an ...' '#FF4FC3F7'
        $changes = @()
        try { Set-ItemProperty 'HKCU:\SOFTWARE\Microsoft\GameBar' -Name 'AllowAutoGameMode' -Value 1 -Force -ErrorAction Stop; Set-ItemProperty 'HKCU:\SOFTWARE\Microsoft\GameBar' -Name 'AutoGameModeEnabled' -Value 1 -Force -ErrorAction Stop; $changes += 'Game Mode' } catch {}
        try { Set-ItemProperty 'HKCU:\System\GameConfigStore' -Name 'GameDVR_Enabled' -Value 0 -Force -ErrorAction Stop; Set-ItemProperty 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR' -Name 'AppCaptureEnabled' -Value 0 -Force -ErrorAction Stop; $changes += 'GameDVR aus' } catch {}
        try { Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name 'HwSchMode' -Value 2 -Force -ErrorAction Stop; $changes += 'HAGS' } catch {}
        try {
            $plans = powercfg.exe /list 2>&1 | Out-String
            if ($plans -match '([0-9a-fA-F-]{36}).*?(HIGH PERFORMANCE|HOECHSTLEISTUNG)') { & powercfg.exe /setactive $Matches[1] 2>&1 | Out-Null; $changes += 'Energieplan' }
        } catch {}
        try { & reg.exe add 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' /v 'NetworkThrottlingIndex' /t REG_DWORD /d 0xffffffff /f 2>&1 | Out-Null; & reg.exe add 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' /v 'SystemResponsiveness' /t REG_DWORD /d 0 /f 2>&1 | Out-Null; $changes += 'MMCSS' } catch {}
        Set-CcStatus $st6 "[OK] $($changes.Count) Aenderungen: $($changes -join ', ')" '#FF9CCC65'
    } -Color '#FF2E7D32'
    Add-CcButton $btnRow6 'Reset' {
        try { Set-ItemProperty 'HKCU:\SOFTWARE\Microsoft\GameBar' -Name 'AllowAutoGameMode' -Value 0 -Force -ErrorAction Stop; Set-ItemProperty 'HKCU:\System\GameConfigStore' -Name 'GameDVR_Enabled' -Value 1 -Force -ErrorAction Stop; Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name 'HwSchMode' -Value 1 -Force -ErrorAction Stop; Set-CcStatus $st6 'Spiel-Boost zurueckgesetzt' '#FF9CCC65' }
        catch { Set-CcStatus $st6 "Fehler: $($_.Exception.Message)" '#FFEF5350' }
    } -Color '#FFB71C1C'

    # Laufwerk-Reparatur
    $card7 = New-CcCard 'Laufwerk-Reparatur' 'chkdsk /scan (online), SMART-Status, Defrag/Trim'
    $Panel.Children.Add($card7) | Out-Null
    $sp7 = $card7.Child
    $st7 = Add-CcStatus $sp7 'status7'
    $lv7 = New-CcResultList 120
    Add-CcListCol $lv7 'Laufwerk' 'Drive' 80
    Add-CcListCol $lv7 'Groesse GB' 'SizeGB' 80
    Add-CcListCol $lv7 'Frei GB' 'FreeGB' 80
    Add-CcListCol $lv7 'Label' 'Label' 100
    $sp7.Children.Add($lv7) | Out-Null
    $btnRow7 = New-Object System.Windows.Controls.StackPanel
    $btnRow7.Orientation = 'Horizontal'; $btnRow7.Margin = '0,8,0,0'
    $sp7.Children.Add($btnRow7) | Out-Null
    Add-CcButton $btnRow7 'Laufwerke' {
        $vols = @(Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter -and $_.DriveType -eq 'Fixed' -and $_.SizeRemaining -gt 0 } | Sort-Object DriveLetter | ForEach-Object { [pscustomobject]@{ Drive="${($_.DriveLetter)}:"; SizeGB=[math]::Round($_.Size/1GB,1); FreeGB=[math]::Round($_.SizeRemaining/1GB,1); Label=$_.FileSystemLabel } })
        $lv7.ItemsSource = $vols
        Set-CcStatus $st7 "$($vols.Count) Laufwerke" '#FF9CCC65'
    }
    Add-CcButton $btnRow7 'chkdsk /scan' {
        $sel = @($lv7.SelectedItems)
        if ($sel.Count -eq 0) { Set-CcStatus $st7 'Nichts ausgewaehlt!' '#FFEF5350'; return }
        if (-not (Show-CcConfirm "chkdsk /scan $($sel[0].Drive) starten?")) { return }
        Set-CcStatus $st7 "chkdsk $($sel[0].Drive) ..." '#FF4FC3F7'
        & chkdsk.exe $sel[0].Drive /scan 2>&1 | ForEach-Object { Write-Host $_ }
        Set-CcStatus $st7 'chkdsk abgeschlossen' '#FF9CCC65'
    } -Color '#FF6A1B9A'
    Add-CcButton $btnRow7 'SMART' {
        $sel = @($lv7.SelectedItems)
        if ($sel.Count -eq 0) { Set-CcStatus $st7 'Nichts ausgewaehlt!' '#FFEF5350'; return }
        try {
            $dl = $sel[0].Drive.TrimEnd(':')
            $part = Get-Partition -DriveLetter $dl -ErrorAction Stop
            $disk = Get-Disk -Number $part.DiskNumber -ErrorAction Stop
            $rel = Get-StorageReliabilityCounter -PhysicalDisk $disk -ErrorAction Stop
            Set-CcStatus $st7 "Disk: $($disk.FriendlyName) | Temp: $($rel.Temperature)C | Wear: $($rel.Wear)% | ReadErr: $($rel.ReadErrorsTotal) | WriteErr: $($rel.WriteErrorsTotal)" '#FF9CCC65'
        } catch { Set-CcStatus $st7 "Fehler: $($_.Exception.Message)" '#FFEF5350' }
    }

    # Treiber-Manager
    $card8 = New-CcCard 'Treiber-Manager' 'Problemgeraete, Windows-Update-Treiber, Katalog-Suche'
    $Panel.Children.Add($card8) | Out-Null
    $sp8 = $card8.Child
    $st8 = Add-CcStatus $sp8 'status8'
    $lv8 = New-CcResultList 140
    Add-CcListCol $lv8 'Geraet' 'Name' 250
    Add-CcListCol $lv8 'Klasse' 'Class' 120
    Add-CcListCol $lv8 'Code' 'ErrorCode' 60
    Add-CcListCol $lv8 'Bedeutung' 'Meaning' 280
    $sp8.Children.Add($lv8) | Out-Null
    $btnRow8 = New-Object System.Windows.Controls.StackPanel
    $btnRow8.Orientation = 'Horizontal'; $btnRow8.Margin = '0,8,0,0'
    $sp8.Children.Add($btnRow8) | Out-Null
    Add-CcButton $btnRow8 'Problemgeraete scannen' {
        Set-CcStatus $st8 'Scanne Geraete ...' '#FF4FC3F7'
        $devs = @(Invoke-CcBusy { Get-SysPilotDriverProblemDevices } $Win)
        $lv8.ItemsSource = $devs
        Set-CcStatus $st8 "$($devs.Count) Problemgeraete" '#FF9CCC65'
    }
    Add-CcButton $btnRow8 'Treiber-Menue oeffnen' { Show-SysPilotDriverMenu } -Color '#FF37474F'

    # Boot-Zeit-Manager
    $card9 = New-CcCard 'Boot-Zeit-Manager' 'Startdauer, Phasen, Autostart-Auswirkung'
    $Panel.Children.Add($card9) | Out-Null
    $sp9 = $card9.Child
    $st9 = Add-CcStatus $sp9 'status9'
    $lv9 = New-CcResultList 160
    Add-CcListCol $lv9 'Zeitpunkt' 'Zeit' 140
    Add-CcListCol $lv9 'Boot ms' 'BootMs' 90
    Add-CcListCol $lv9 'Main ms' 'MainMs' 90
    Add-CcListCol $lv9 'Degr ms' 'DegrMs' 90
    $sp9.Children.Add($lv9) | Out-Null
    $btnRow9 = New-Object System.Windows.Controls.StackPanel
    $btnRow9.Orientation = 'Horizontal'; $btnRow9.Margin = '0,8,0,0'
    $sp9.Children.Add($btnRow9) | Out-Null
    Add-CcButton $btnRow9 'Boot-Analyse laden' {
        Set-CcStatus $st9 'Lade Boot-Ereignisse ...' '#FF4FC3F7'
        $evts = @(Invoke-CcBusy { Get-CcBootEvents } $Win)
        $lv9.ItemsSource = $evts | ForEach-Object { [pscustomobject]@{ Zeit=$_.Zeit.ToString('yyyy-MM-dd HH:mm'); BootMs=$_.BootMs; MainMs=$_.MainMs; DegrMs=$_.DegrMs } }
        Set-CcStatus $st9 "$($evts.Count) Boot-Ereignisse" '#FF9CCC65'
    }
    Add-CcButton $btnRow9 'Detaillierte Analyse' { Show-SysPilotBootAnalysis } -Color '#FF37474F'

    # Win-Doctor
    $card10 = New-CcCard 'Win-Doctor' 'Schnelldiagnose: Checkup-Werte + System-Info auf einen Blick'
    $Panel.Children.Add($card10) | Out-Null
    $sp10 = $card10.Child
    $st10 = Add-CcStatus $sp10 'status10'
    $lv10 = New-CcResultList 200
    Add-CcListCol $lv10 'Pruefung' 'Name' 200
    Add-CcListCol $lv10 'Wert' 'Value' 250
    Add-CcListCol $lv10 'Status' 'Status' 100
    $sp10.Children.Add($lv10) | Out-Null
    Add-CcButton $sp10 'Diagnose starten' {
        Set-CcStatus $st10 'Diagnostiziere ...' '#FF4FC3F7'
        $snap = Invoke-CcBusy { Get-CcSystemSnapshot } $Win
        $rows = @()
        $rows += [pscustomobject]@{ Name='Betriebssystem'; Value=$snap.OsCaption; Status='Info' }
        $rows += [pscustomobject]@{ Name='Arbeitsspeicher'; Value="$($snap.RamGB-$snap.RamFreeGB)/$($snap.RamGB) GB belegt"; Status=($(if ($snap.RamUsedPct -gt 85) {'Warnung'} else {'OK'})) }
        $rows += [pscustomobject]@{ Name='Festplattenplatz'; Value="$($snap.DiskFreeGB)/$($snap.DiskSizeGB) GB frei"; Status=($(if ($snap.DiskFreePct -lt 15) {'Warnung'} else {'OK'})) }
        $rows += [pscustomobject]@{ Name='Autostart-Eintraege'; Value="$($snap.StartupCount)"; Status=($(if ($snap.StartupCount -gt 15) {'Warnung'} else {'OK'})) }
        $rows += [pscustomobject]@{ Name='Defender'; Value=$(if ($snap.DefenderOn) {'Echtzeit-Schutz aktiv'} else {'INAKTIV'}); Status=($(if ($snap.DefenderOn) {'OK'} else {'Warnung'})) }
        $rows += [pscustomobject]@{ Name='Letzter Boot'; Value="$($snap.UptimeDays) Tage"; Status='Info' }
        $lv10.ItemsSource = $rows
        Set-CcStatus $st10 'Diagnose abgeschlossen' '#FF9CCC65'
    } -Color '#FF1565C0'
}

# =====================================================================
# SEITE 4: DATENSCHUTZ
# =====================================================================

function Build-CcPrivacyPage {
    param($Panel, $Win, $Status)

    # Privatsphaere-Radierer
    $card = New-CcCard 'Privatsphaere-Radierer' 'Browser-Verlaeufe, Cookies, Caches, Windows-Spuren, Telemetrie'
    $Panel.Children.Add($card) | Out-Null
    $sp = $card.Child
    $st = Add-CcStatus $sp 'status1'
    $lv = New-CcResultList 200
    Add-CcListCol $lv 'Bereich' 'Label' 300
    Add-CcListCol $lv 'Notizen' 'Notes' 200
    $lv.SelectionMode = 'Multiple'
    $sp.Children.Add($lv) | Out-Null
    $btnRow = New-Object System.Windows.Controls.StackPanel
    $btnRow.Orientation = 'Horizontal'; $btnRow.Margin = '0,8,0,0'
    $sp.Children.Add($btnRow) | Out-Null
    $script:ccPrivTargets = @()
    Add-CcButton $btnRow 'Kategorien laden' {
        $targets = Get-SysPilotPrivacyEraseTargets
        $script:ccPrivTargets = $targets
        $lv.ItemsSource = $targets | ForEach-Object { [pscustomobject]@{ Label=$_.Label; Notes=$_.Notes; Target=$_ } }
        Set-CcStatus $st "$($targets.Count) Kategorien" '#FF9CCC65'
    }
    Add-CcButton $btnRow 'Ausgewaehlte loeschen' {
        $sel = @($lv.SelectedItems)
        if ($sel.Count -eq 0) { Set-CcStatus $st 'Nichts ausgewaehlt!' '#FFEF5350'; return }
        if (-not (Show-CcConfirm "$($sel.Count) Kategorie(n) loeschen?")) { return }
        $totalMB = 0.0; $err = 0
        foreach ($s in $sel) {
            $r = Invoke-SysPilotPrivacyEraseItem -Target $s.Target
            $totalMB += $r.FreedMB
            if (-not $r.Ok) { $err++ }
        }
        Set-CcStatus $st "[OK] $([math]::Round($totalMB,1)) MB entfernt, $err mit Hinweisen" '#FF9CCC65'
    } -Color '#FFB71C1C'
    Add-CcButton $btnRow 'Alle loeschen' {
        if (-not $script:ccPrivTargets -or $script:ccPrivTargets.Count -eq 0) { Set-CcStatus $st 'Erst laden!' '#FFEF5350'; return }
        if (-not (Show-CcConfirm "Alle $($script:ccPrivTargets.Count) Kategorien loeschen?")) { return }
        $totalMB = 0.0; $err = 0
        foreach ($t in $script:ccPrivTargets) {
            $r = Invoke-SysPilotPrivacyEraseItem -Target $t
            $totalMB += $r.FreedMB
            if (-not $r.Ok) { $err++ }
        }
        Set-CcStatus $st "[OK] $([math]::Round($totalMB,1)) MB entfernt, $err mit Hinweisen" '#FF9CCC65'
    } -Color '#FF880E4F'

    # Datentraeger-Loescher
    $card2 = New-CcCard 'Datentraeger-Loescher' 'Ueberschreibt freien Speicherplatz (3-Pass cipher /w)'
    $Panel.Children.Add($card2) | Out-Null
    $sp2 = $card2.Child
    $st2 = Add-CcStatus $sp2 'status2'
    $lv2 = New-CcResultList 100
    Add-CcListCol $lv2 'Laufwerk' 'Drive' 80
    Add-CcListCol $lv2 'Frei GB' 'FreeGB' 100
    Add-CcListCol $lv2 'Gesamt GB' 'SizeGB' 100
    $sp2.Children.Add($lv2) | Out-Null
    $btnRow2 = New-Object System.Windows.Controls.StackPanel
    $btnRow2.Orientation = 'Horizontal'; $btnRow2.Margin = '0,8,0,0'
    $sp2.Children.Add($btnRow2) | Out-Null
    Add-CcButton $btnRow2 'Laufwerke' {
        $vols = @(Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter -and $_.DriveType -eq 'Fixed' -and $_.SizeRemaining -gt 0 } | Sort-Object DriveLetter | ForEach-Object { [pscustomobject]@{ Drive="${($_.DriveLetter)}:"; FreeGB=[math]::Round($_.SizeRemaining/1GB,1); SizeGB=[math]::Round($_.Size/1GB,1) } })
        $lv2.ItemsSource = $vols
        Set-CcStatus $st2 "$($vols.Count) Laufwerke" '#FF9CCC65'
    }
    Add-CcButton $btnRow2 'Freien Speicher ueberschreiben' {
        $sel = @($lv2.SelectedItems)
        if ($sel.Count -eq 0) { Set-CcStatus $st2 'Nichts ausgewaehlt!' '#FFEF5350'; return }
        $dl = $sel[0].Drive.TrimEnd(':')
        if (-not (Show-CcConfirm "$dl : $($sel[0].FreeGB) GB freier Speicher mit 3 Passes ueberschreiben? Das kann SEHR lange dauern!" 'Datentraeger-Loescher')) { return }
        Set-CcStatus $st2 "cipher /w:${dl}: laeuft ..." '#FF4FC3F7'
        & cipher.exe /w:"${dl}:\" 2>&1 | ForEach-Object { Write-Host $_ }
        Set-CcStatus $st2 'Fertig' '#FF9CCC65'
    } -Color '#FFB71C1C'

    # Datei-Schredder
    $card3 = New-CcCard 'Datei-Schredder' 'Ueberschreibt Dateien vor dem Loeschen (1-7 Passes)'
    $Panel.Children.Add($card3) | Out-Null
    $sp3 = $card3.Child
    $st3 = Add-CcStatus $sp3 'status3'
    $fileList = New-Object System.Collections.ArrayList
    $lv3 = New-CcResultList 120
    Add-CcListCol $lv3 'Datei' 'Name' 350
    Add-CcListCol $lv3 'Groesse MB' 'SizeMB' 100
    $sp3.Children.Add($lv3) | Out-Null
    $btnRow3 = New-Object System.Windows.Controls.StackPanel
    $btnRow3.Orientation = 'Horizontal'; $btnRow3.Margin = '0,8,0,0'
    $sp3.Children.Add($btnRow3) | Out-Null
    Add-CcButton $btnRow3 'Dateien hinzufuegen' {
        $files = Read-CcFile 'Dateien waehlen' 'Alle Dateien|*.*'
        foreach ($f in $files) {
            $fi = Get-Item $f -Force -ErrorAction SilentlyContinue
            if ($fi -and -not $fi.PSIsContainer) {
                [void]$fileList.Add([pscustomobject]@{ Path=$f; Name=$fi.Name; SizeMB=[math]::Round($fi.Length/1MB,2) })
            }
        }
        $lv3.ItemsSource = @($fileList)
        Set-CcStatus $st3 "$($fileList.Count) Dateien vorgemerkt" '#FF9CCC65'
    }
    Add-CcButton $btnRow3 'Ordner hinzufuegen' {
        $folder = Read-CcFolder 'Ordner waehlen'
        if (-not $folder) { return }
        Get-ChildItem $folder -Recurse -File -Force -ErrorAction SilentlyContinue | ForEach-Object {
            [void]$fileList.Add([pscustomobject]@{ Path=$_.FullName; Name=$_.FullName.Replace($folder,''); SizeMB=[math]::Round($_.Length/1MB,2) })
        }
        $lv3.ItemsSource = @($fileList)
        Set-CcStatus $st3 "$($fileList.Count) Dateien vorgemerkt" '#FF9CCC65'
    }
    Add-CcButton $btnRow3 'Liste leeren' { $fileList.Clear(); $lv3.ItemsSource = @(); Set-CcStatus $st3 'Liste geleert' '#FF9CCC65' }
    Add-CcButton $btnRow3 'Shredden (3 Passes)' {
        if ($fileList.Count -eq 0) { Set-CcStatus $st3 'Nichts zum Shredden!' '#FFEF5350'; return }
        if (-not (Show-CcConfirm "$($fileList.Count) Datei(en) endgueltig ueberschreiben und loeschen?" 'Datei-Schredder')) { return }
        $ok = 0; $fail = 0
        foreach ($f in $fileList) {
            $r = Invoke-SysPilotFileShred -Path $f.Path -Passes 3 -Label 'Shred'
            if ($r.Ok) { $ok++ } else { $fail++ }
        }
        $fileList.Clear(); $lv3.ItemsSource = @()
        Set-CcStatus $st3 "[OK] $ok geloescht, $fail Fehler" '#FF9CCC65'
    } -Color '#FFB71C1C'

    # Passwort-Generator
    $card4 = New-CcCard 'Passwort-Generator' 'Sichere Passwoerter mit Staerkeanzeige'
    $Panel.Children.Add($card4) | Out-Null
    $sp4 = $card4.Child
    $st4 = Add-CcStatus $sp4 'status4'
    Add-CcButton $sp4 'Generator oeffnen' { Show-SysPilotPasswordGenerator | Out-Null }

    # Web-Benachrichtigungen
    $card5 = New-CcCard 'Web-Benachrichtigungen' 'Windows-Benachrichtigungs-Verlauf + Browser-Push-Berechtigungen'
    $Panel.Children.Add($card5) | Out-Null
    $sp5 = $card5.Child
    $st5 = Add-CcStatus $sp5 'status5'
    Add-CcButton $sp5 'Benachrichtigungen bereinigen' {
        $freed = 0
        $wnPath = "$env:LOCALAPPDATA\Microsoft\Windows\Notifications\wpndatabase.db"
        if (Test-Path $wnPath) {
            try { $sz = (Get-Item $wnPath -Force).Length; Remove-Item $wnPath -Force -ErrorAction Stop; $freed += $sz } catch {}
        }
        foreach ($bp in @("$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Platform Notifications","$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Platform Notifications")) {
            if (Test-Path $bp) {
                Get-ChildItem $bp -Recurse -File -Force -ErrorAction SilentlyContinue | ForEach-Object { $freed += $_.Length; Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue }
            }
        }
        Set-CcStatus $st5 "[OK] $([math]::Round($freed/1KB,0)) KB Benachrichtigungs-Daten entfernt" '#FF9CCC65'
    } -Color '#FF6A1B9A'

    # Speicher-Optimierer (WiseCare: System Memory Clean + Memory Optimizer)
    $card6 = New-CcCard 'Speicher-Optimierer' 'Working-Sets trimmen, Standby-Liste leeren, RAM freigeben'
    $Panel.Children.Add($card6) | Out-Null
    $sp6 = $card6.Child
    $st6 = Add-CcStatus $sp6 'status6'
    Add-CcButton $sp6 'RAM jetzt freigeben' {
        if (-not (Show-CcConfirm 'Working Sets trimmen + Standby-Cache leeren?')) { return }
        $r = Clear-SysPilotWorkingSets
        $sb = if (Test-SysPilotAdmin) { Clear-SysPilotStandbyList } else { $false }
        Set-CcStatus $st6 ("[OK] {0} Prozesse getrimmt, {1} MB freigegeben{2}" -f $r.Trimmed, $r.FreedMB, $(if ($sb) {' + Standby geleert'} else {''})) '#FF9CCC65'
    } -Color '#FF1565C0'
    Add-CcButton $sp6 'Erweiterter Speicher-Manager' { Show-SysPilotMemoryOptimizer } -Color '#FF37474F'

    # Netzwerk-Bereinigung (WiseCare: Network Settings Clean)
    $card7 = New-CcCard 'Netzwerk-Bereinigung' 'DNS-Cache, Winsock-Katalog, TCP/IP-Stack zuruecksetzen'
    $Panel.Children.Add($card7) | Out-Null
    $sp7 = $card7.Child
    $st7 = Add-CcStatus $sp7 'status7'
    Add-CcButton $sp7 'DNS-Cache leeren' {
        & ipconfig.exe /flushdns 2>&1 | Out-Null
        Set-CcStatus $st7 'DNS-Resolver-Cache geleert' '#FF9CCC65'
    }
    Add-CcButton $sp7 'Winsock + TCP/IP Reset' {
        if (-not (Show-CcConfirm 'netsh winsock reset + int ip reset? Erfordert Neustart!')) { return }
        try {
            & netsh.exe winsock reset 2>&1 | Out-Null
            & netsh.exe int ip reset 2>&1 | Out-Null
            Set-CcStatus $st7 'Stack zurueckgesetzt - NEUSTART noetig' '#FF9CCC65'
        } catch { Set-CcStatus $st7 "Fehler: $($_.Exception.Message)" '#FFEF5350' }
    } -Color '#FFB71C1C'

    # Soziale-App-Daten (WiseCare: Windows Social Cleanup)
    $card8 = New-CcCard 'Soziale-App-Daten' 'People-, Skype-, Teams-, WhatsApp-Desktop-Reste entfernen'
    $Panel.Children.Add($card8) | Out-Null
    $sp8 = $card8.Child
    $st8 = Add-CcStatus $sp8 'status8'
    Add-CcButton $sp8 'Soziale Daten bereinigen' {
        $freed = 0L; $rm = 0
        $targets = @(
            "$env:LOCALAPPDATA\Packages\Microsoft.People*",
            "$env:LOCALAPPDATA\Packages\Microsoft.SkypeApp*",
            "$env:LOCALAPPDATA\Microsoft\Teams",
            "$env:APPDATA\Microsoft\Teams",
            "$env:LOCALAPPDATA\WhatsApp",
            "$env:APPDATA\WhatsApp"
        )
        foreach ($pat in $targets) {
            Get-ChildItem $pat -Force -ErrorAction SilentlyContinue | ForEach-Object {
                try {
                    $sz = 0L
                    if ($_.PSIsContainer) { $sz = (Get-ChildItem $_.FullName -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum } else { $sz = $_.Length }
                    Remove-Item $_.FullName -Recurse -Force -ErrorAction Stop
                    $freed += $sz; $rm++
                } catch {}
            }
        }
        Set-CcStatus $st8 "[OK] $rm Eintraege, $([math]::Round($freed/1MB,1)) MB entfernt" '#FF9CCC65'
    } -Color '#FF6A1B9A'
}

# =====================================================================
# SEITE 5: SYSTEM-MONITOR
# =====================================================================

function Build-CcMonitorPage {
    param($Panel, $Win, $Status)

    # Prozess-Monitor
    $card = New-CcCard 'Prozess-Monitor' 'Top 100 Prozesse nach RAM - beenden, Details'
    $Panel.Children.Add($card) | Out-Null
    $sp = $card.Child
    $st = Add-CcStatus $sp 'status1'
    $lv = New-CcResultList 200
    Add-CcListCol $lv 'Name' 'Name' 150
    Add-CcListCol $lv 'PID' 'Id' 70
    Add-CcListCol $lv 'RAM MB' 'MemMB' 100
    Add-CcListCol $lv 'CPU s' 'CPU' 80
    Add-CcListCol $lv 'Pfad' 'Path' 300
    $lv.SelectionMode = 'Extended'
    $sp.Children.Add($lv) | Out-Null
    $btnRow = New-Object System.Windows.Controls.StackPanel
    $btnRow.Orientation = 'Horizontal'; $btnRow.Margin = '0,8,0,0'
    $sp.Children.Add($btnRow) | Out-Null
    Add-CcButton $btnRow 'Laden' {
        Set-CcStatus $st 'Lade Prozesse ...' '#FF4FC3F7'
        $procs = Invoke-CcBusy { Get-CcProcesses } $Win
        $lv.ItemsSource = $procs
        Set-CcStatus $st "$($procs.Count) Prozesse" '#FF9CCC65'
    }
    Add-CcButton $btnRow 'Beenden' {
        $sel = @($lv.SelectedItems)
        if ($sel.Count -eq 0) { Set-CcStatus $st 'Nichts ausgewaehlt!' '#FFEF5350'; return }
        if (-not (Show-CcConfirm "$($sel.Count) Prozess(e) beenden?" 'Prozess-Monitor')) { return }
        $err = 0
        foreach ($p in $sel) {
            try { Stop-Process -Id $p.Id -Force -ErrorAction Stop } catch { $err++ }
        }
        Set-CcStatus $st "[OK] $($sel.Count-$err) beendet, $err Fehler" '#FF9CCC65'
    } -Color '#FFB71C1C'
    Add-CcButton $btnRow 'Aktualisieren' {
        $procs = Invoke-CcBusy { Get-CcProcesses } $Win
        $lv.ItemsSource = $procs
        Set-CcStatus $st "$($procs.Count) Prozesse" '#FF9CCC65'
    }

    # System-Info
    $card2 = New-CcCard 'System-Info' 'OS, CPU, RAM, GPU, Motherboard, BIOS'
    $Panel.Children.Add($card2) | Out-Null
    $sp2 = $card2.Child
    $st2 = Add-CcStatus $sp2 'status2'
    $infoText = New-Object System.Windows.Controls.TextBlock
    $infoText.FontFamily = 'Consolas'; $infoText.FontSize = 11; $infoText.Foreground = '#FFE8E8F2'; $infoText.TextWrapping = 'Wrap'; $infoText.Margin = '0,6,0,0'
    $sp2.Children.Add($infoText) | Out-Null
    Add-CcButton $sp2 'Anzeigen' {
        $h = Get-CcHardwareInfo
        $snap = Get-CcSystemSnapshot
        $diskLines = foreach($d in $h.Disks){ "  $($d.Name) - $($d.SizeGB) GB ($($d.MediaType), $($d.BusType), $($d.Health))" }
        $infoText.Text = "Computer: $env:COMPUTERNAME`nOS: $($h.OsCaption) (Build $($h.OsBuild))`nCPU: $($h.CpuName) ($($h.CpuCores) Kerne, $($h.CpuThreads) Threads, $($h.CpuMaxClock) MHz)`nGPU: $($h.GpuName) ($($h.GpuVRAMGB) GB VRAM)`nRAM: $($h.RamGB) GB ($($h.RamSlots) Slots)`nMainboard: $($h.Motherboard)`nBIOS: $($h.Bios)`n`nLaufwerke:`n$($diskLines -join "`n")`n`nRAM: $($snap.RamFreeGB) GB frei von $($snap.RamGB) GB ($($snap.RamUsedPct)% belegt)`nDisk: $($snap.DiskFreeGB) GB frei von $($snap.DiskSizeGB) GB`nAutostart: $($snap.StartupCount) Eintraege`nTemp: $($snap.TempMB) MB`nUptime: $($snap.UptimeDays) Tage`nDefender: $(if($snap.DefenderOn){'AKTIV'}else{'INAKTIV'})"
        Set-CcStatus $st2 'System-Info geladen' '#FF9CCC65'
    }

    # Hardware-Uebersicht
    $card3 = New-CcCard 'Hardware-Uebersicht' 'Detaillierte Hardware-Informationen'
    $Panel.Children.Add($card3) | Out-Null
    $sp3 = $card3.Child
    $st3 = Add-CcStatus $sp3 'status3'
    $lv3 = New-CcResultList 180
    Add-CcListCol $lv3 'Komponente' 'Komponente' 150
    Add-CcListCol $lv3 'Details' 'Details' 400
    $sp3.Children.Add($lv3) | Out-Null
    Add-CcButton $sp3 'Hardware scannen' {
        Set-CcStatus $st3 'Scanne Hardware ...' '#FF4FC3F7'
        $h = Invoke-CcBusy { Get-CcHardwareInfo } $Win
        $items = @(
            [pscustomobject]@{ Komponente='CPU'; Details="$($h.CpuName) | $($h.CpuCores) Kerne | $($h.CpuThreads) Threads | $($h.CpuMaxClock) MHz" },
            [pscustomobject]@{ Komponente='GPU'; Details="$($h.GpuName) | $($h.GpuVRAMGB) GB VRAM" },
            [pscustomobject]@{ Komponente='RAM'; Details="$($h.RamGB) GB | $($h.RamSlots) Slots" },
            [pscustomobject]@{ Komponente='Mainboard'; Details=$h.Motherboard },
            [pscustomobject]@{ Komponente='BIOS'; Details=$h.Bios },
            [pscustomobject]@{ Komponente='OS'; Details="$($h.OsCaption) (Build $($h.OsBuild))" }
        )
        foreach ($d in $h.Disks) {
            $items += [pscustomobject]@{ Komponente="Disk: $($d.Name)"; Details="$($d.SizeGB) GB | $($d.MediaType) | $($d.BusType) | $($d.Health)" }
        }
        $lv3.ItemsSource = $items
        Set-CcStatus $st3 'Hardware-Info geladen' '#FF9CCC65'
    }

    # Aktivitaets-Timeline
    $card4 = New-CcCard 'Aktivitaets-Timeline' 'Letzte Dateien, Power-Events, USB-Historie'
    $Panel.Children.Add($card4) | Out-Null
    $sp4 = $card4.Child
    $st4 = Add-CcStatus $sp4 'status4'
    $lv4 = New-CcResultList 180
    Add-CcListCol $lv4 'Zeit' 'Zeit' 130
    Add-CcListCol $lv4 'Art' 'Art' 100
    Add-CcListCol $lv4 'Was' 'Was' 200
    Add-CcListCol $lv4 'Details' 'Detail' 250
    $sp4.Children.Add($lv4) | Out-Null
    Add-CcButton $sp4 'Timeline laden' {
        Set-CcStatus $st4 'Lade Timeline ...' '#FF4FC3F7'
        $events = Invoke-CcBusy { Get-CcTimelineEvents } $Win
        $lv4.ItemsSource = $events | ForEach-Object { [pscustomobject]@{ Zeit=$_.Zeit.ToString('yyyy-MM-dd HH:mm'); Art=$_.Art; Was=$_.Was; Detail=$_.Detail } }
        Set-CcStatus $st4 "$($events.Count) Eintraege" '#FF9CCC65'
    }

    # Boot-Analyse
    $card5 = New-CcCard 'Boot-Analyse' 'Startzeiten und Phasen der letzten Boots'
    $Panel.Children.Add($card5) | Out-Null
    $sp5 = $card5.Child
    $st5 = Add-CcStatus $sp5 'status5'
    $lv5 = New-CcResultList 160
    Add-CcListCol $lv5 'Zeit' 'Zeit' 130
    Add-CcListCol $lv5 'Boot ms' 'BootMs' 100
    Add-CcListCol $lv5 'Main ms' 'MainMs' 100
    Add-CcListCol $lv5 'Degr ms' 'DegrMs' 100
    $sp5.Children.Add($lv5) | Out-Null
    Add-CcButton $sp5 'Boot-Events laden' {
        Set-CcStatus $st5 'Lade Boot-Events ...' '#FF4FC3F7'
        $boots = Invoke-CcBusy { Get-CcBootEvents } $Win
        $lv5.ItemsSource = $boots | ForEach-Object { [pscustomobject]@{ Zeit=$_.Zeit.ToString('yyyy-MM-dd HH:mm'); BootMs=$_.BootMs; MainMs=$_.MainMs; DegrMs=$_.DegrMs } }
        Set-CcStatus $st5 "$($boots.Count) Boot-Events" '#FF9CCC65'
    }

    # Gesundheits-Score (WiseX)
    $card6 = New-CcCard 'Gesundheits-Score' 'System-Score 0-100 basierend auf Checkup-Werten'
    $Panel.Children.Add($card6) | Out-Null
    $sp6 = $card6.Child
    $st6 = Add-CcStatus $sp6 'status6'
    $scoreText = New-Object System.Windows.Controls.TextBlock
    $scoreText.FontSize = 48; $scoreText.FontWeight = 'Bold'; $scoreText.HorizontalAlignment = 'Center'; $scoreText.Margin = '0,10,0,10'
    $sp6.Children.Add($scoreText) | Out-Null
    Add-CcButton $sp6 'Score berechnen' {
        $score = Invoke-CcBusy { Get-CcScore } $Win
        $color = if ($score -ge 80) { '#FF9CCC65' } elseif ($score -ge 60) { '#FFFFB74D' } else { '#FFEF5350' }
        $scoreText.Text = "$score / 100"
        $scoreText.Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFrom($color)
        Set-CcStatus $st6 "Score: $score/100" $color
    } -Color '#FF2E7D32'

    # Disk-Monitor (WiseCare: Disk Monitor - physische Datentraeger + SMART)
    $card7 = New-CcCard 'Disk-Monitor' 'Physische Laufwerke, Medien-Typ, Geschaetzte Lebensdauer, Temperature'
    $Panel.Children.Add($card7) | Out-Null
    $sp7 = $card7.Child
    $st7 = Add-CcStatus $sp7 'status7'
    $lv7 = New-CcResultList 140
    Add-CcListCol $lv7 'Name' 'Name' 250
    Add-CcListCol $lv7 'Groesse GB' 'SizeGB' 90
    Add-CcListCol $lv7 'Typ' 'MediaType' 80
    Add-CcListCol $lv7 'Bus' 'BusType' 80
    Add-CcListCol $lv7 'Temp C' 'TempC' 70
    Add-CcListCol $lv7 'Wear %' 'WearPct' 70
    Add-CcListCol $lv7 'Gesundheit' 'Health' 100
    $sp7.Children.Add($lv7) | Out-Null
    Add-CcButton $sp7 'Disks scannen' {
        Set-CcStatus $st7 'Scanne physische Datentraeger ...' '#FF4FC3F7'
        $disks = @(Get-PhysicalDisk -ErrorAction SilentlyContinue | ForEach-Object {
            $rel = $null
            try { $rel = Get-StorageReliabilityCounter -PhysicalDisk $_ -ErrorAction Stop } catch {}
            [pscustomobject]@{
                Name=$_.FriendlyName; SizeGB=[math]::Round($_.Size/1GB,0)
                MediaType=$_.MediaType; BusType=$_.BusType; Health=$_.HealthStatus
                TempC=$(if ($rel) { $rel.Temperature } else { '-' })
                WearPct=$(if ($rel -and $rel.Wear) { $rel.Wear } else { '-' })
            }
        })
        $lv7.ItemsSource = $disks
        Set-CcStatus $st7 "$($disks.Count) Datentraeger" '#FF9CCC65'
    } -Color '#FF1565C0'

    # Temperatur-Monitor (WiseCare: Temperature Monitor)
    $card8 = New-CcCard 'Temperatur-Monitor' 'CPU-Temperatur (echt via Sensor oder geschaetzt)'
    $Panel.Children.Add($card8) | Out-Null
    $sp8 = $card8.Child
    $st8 = Add-CcStatus $sp8 'status8'
    $tempText = New-Object System.Windows.Controls.TextBlock
    $tempText.FontSize = 40; $tempText.FontWeight = 'Bold'; $tempText.HorizontalAlignment = 'Center'; $tempText.Margin = '0,10,0,10'
    $sp8.Children.Add($tempText) | Out-Null
    Add-CcButton $sp8 'Temperatur lesen' {
        try {
            $t = Get-SysPilotHardwareTemperature
            $tempText.Text = "$($t.Celsius) C"
            $color = if ($t.Celsius -ge 85) { '#FFEF5350' } elseif ($t.Celsius -ge 70) { '#FFFFB74D' } else { '#FF9CCC65' }
            $tempText.Foreground = [System.Windows.Media.BrushConverter]::new().ConvertFrom($color)
            Set-CcStatus $st8 "Quelle: $($t.Quelle)$(if ($t.Geschaetzt) {' (geschaetzt)'} else {''})" '#FF9CCC65'
        } catch { Set-CcStatus $st8 "Fehler: $($_.Exception.Message)" '#FFEF5350' }
    } -Color '#FF6A1B9A'
}

Export-ModuleMember -Function New-CcCard, Add-CcButton, Add-CcStatus, Set-CcStatus, New-CcResultList, Add-CcListCol, New-CcGridLength, Read-CcFolder, Read-CcFile, Show-CcConfirm, Show-CcInfo, Invoke-CcBusy, Get-CcDisabledStartupStore, Get-CcSystemSnapshot, Get-CcCheckupItems, Get-CcScore, Get-CcStartupItems, Get-CcContextMenuItems, Get-CcProcesses, Get-CcHardwareInfo, Get-CcTimelineEvents, Get-CcBootEvents, Build-CcCheckupPage, Build-CcCleanerPage, Build-CcTuneupPage, Build-CcPrivacyPage, Build-CcMonitorPage, Show-SysPilotCareCenterWindow
