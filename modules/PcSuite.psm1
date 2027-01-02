# SysPilot - PcSuite: "PC-Werkstatt" - komplette Systempflege-Suite
# (Konzept angelehnt an WiseCare365, komplett eigenimplementiert):
#   Pruefen / Bereinigen / Optimieren / Privatsphaere / Ueberwachen / Werkzeuge
# ASCII-sicher, PS 5.1, WPF im Code (kein XAML noetig).
#Requires -Version 5.1

$script:PcSuiteRoot = Split-Path -Parent (Split-Path -Parent $PSCommandPath)

# =====================================================================
# HILFSFUNKTIONEN
# =====================================================================

function Get-PcSuiteSizeMB {
    param([string]$Path, [string]$Filter = '', [int]$OlderThanDays = 0)
    if (-not (Test-Path $Path)) { return 0 }
    $files = Get-ChildItem $Path -Recurse -Force -File -ErrorAction SilentlyContinue
    if ($Filter) { $files = $files | Where-Object { $_.Name -like $Filter } }
    if ($OlderThanDays -gt 0) {
        $cut = (Get-Date).AddDays(-$OlderThanDays)
        $files = $files | Where-Object { $_.LastWriteTime -lt $cut }
    }
    $sum = ($files | Measure-Object Length -Sum).Sum
    if (-not $sum) { return 0 }
    # Eine Nachkommastelle: auch kleine, aber reale Caches duerfen nicht als 0 MB verschwinden.
    return [math]::Round($sum / 1MB, 1)
}

function Open-PcSuiteTool {
    <# Startet ein Konsolen-Werkzeug in eigenem Fenster (wie GUI-Buttons). #>
    param([Parameter(Mandatory)][string]$Tool)
    $argList = @('-NoProfile','-ExecutionPolicy','Bypass','-File', (Join-Path $script:PcSuiteRoot 'SysPilot.ps1'), '-Tool', $Tool)
    try { Start-Process powershell.exe -ArgumentList $argList } catch {}
}

function Get-PcSuiteDriveList {
    Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue |
        Where-Object { $_.Used -and $_.Root -match '^[A-Za-z]:\\$' } |
        ForEach-Object { $_.Root }
}

# =====================================================================
# 1) BEREINIGUNG (Clean-Targets, WiseCare-Stil)
# =====================================================================

function Get-SysPilotPcSuiteCleanTargets {
    <# Bereinigungskategorien mit Pfaden. Kind: 'files' (loeschen),
       'action' (Sonderaktion wie DNS/Papierkorb).
       Rec = empfohlen (WiseCare-Style "Empfohlen"). #>
    $targets = @()
    $add = { param($id,$label,$paths,$opts=@{})
        $script:_pcCleanTmp += [pscustomobject]@{
            Id=$id; Label=$label; Kind=($(if($opts.Action){'action'}else{'files'}))
            Paths=@($paths); Filter=[string]$opts.Filter; Admin=[bool]$opts.Admin
            StopService=[string]$opts.StopService; OlderThanDays=[int]$opts.OlderThanDays
            Action=[string]$opts.Action; Notes=[string]$opts.Notes; Rec=[bool]$opts.Rec
        }
    }
    $script:_pcCleanTmp = @()
    & $add 'userTemp'    'Benutzer-Temp (%TEMP%)'          @($env:TEMP) @{ Rec=$true; Notes='Von Anwendungen erstellte temporaere Dateien' }
    & $add 'winTemp'     'Windows-Temp'                     @('C:\Windows\Temp') @{ Admin=$true; Rec=$true }
    & $add 'wuCache'     'Windows-Update-Cache'             @('C:\Windows\SoftwareDistribution\Download') @{ Admin=$true; StopService='wuauserv'; Rec=$true; Notes='Download-Cache veralteter Updates' }
    & $add 'doCache'     'Delivery-Optimization-Cache'      @('C:\Windows\SoftwareDistribution\DeliveryOptimization') @{ Admin=$true; Notes='P2P-Update-Verteilung' }
    & $add 'thumb'       'Miniatur-/Icon-Cache'             @("$env:LOCALAPPDATA\Microsoft\Windows\Explorer") @{ Filter='thumbcache_*.db'; Rec=$true; Notes='Vorschaubilder - werden neu erstellt' }
    & $add 'icon'        'Icon-Cache'                       @("$env:LOCALAPPDATA\Microsoft\Windows\Explorer") @{ Filter='iconcache_*.db'; Rec=$true }
    & $add 'shaderAMD'   'DirectX-Shader-Cache (AMD)'       @("$env:LOCALAPPDATA\AMD\DxCache","$env:LOCALAPPDATA\AMD\GLCache") @{ Notes='Wird automatisch neu aufgebaut' }
    & $add 'shaderNVIDIA' 'DirectX-Shader-Cache (NVIDIA)'   @("$env:LOCALAPPDATA\NVIDIA\DXCache","$env:LOCALAPPDATA\NVIDIA\GLCache") @{ Notes='Wird automatisch neu aufgebaut' }
    & $add 'shaderD3D'   'DirectX-Shader-Cache (D3DSC)'     @("$env:LOCALAPPDATA\D3DSCache") @{ Notes='Wird automatisch neu aufgebaut' }
    & $add 'errRep'      'Windows-Fehlerberichte'           @('C:\ProgramData\Microsoft\Windows\WER',"$env:LOCALAPPDATA\Microsoft\Windows\WER") @{ Admin=$true; Notes='ProgramData-Teil braucht Admin' }
    & $add 'chromeCache' 'Chrome-Cache'                     @("$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Cache","$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Code Cache","$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Service Worker\CacheStorage") @{ Notes='Chrome sollte geschlossen sein' }
    & $add 'edgeCache'   'Edge-Cache'                       @("$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache","$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Code Cache") @{ Notes='Edge sollte geschlossen sein' }
    & $add 'braveCache'  'Brave-Cache'                      @("$env:LOCALAPPDATA\BraveSoftware\Brave-Browser\User Data\Default\Cache") @{ Notes='Brave sollte geschlossen sein' }
    & $add 'ffCache'     'Firefox-Cache'                    @("$env:LOCALAPPDATA\Mozilla\Firefox\Profiles") @{ Notes='Cache-Verzeichnisse in allen Profilen' }
    & $add 'oldLogs'     'Alte Windows-Logs (>30 Tage)'     @('C:\Windows\Logs','C:\Windows\Panther','C:\Windows\INF') @{ Admin=$true; OlderThanDays=30; Notes='Setup-/Installations-Logs' }
    & $add 'cbsLogs'     'CBS-Logs (>30 Tage)'              @('C:\Windows\Logs\CBS') @{ Admin=$true; OlderThanDays=30 }
    & $add 'prefetch'    'Alte Prefetch-Daten (>7 Tage)'    @('C:\Windows\Prefetch') @{ Admin=$true; Filter='*.pf'; OlderThanDays=7; Notes='Windows-Vorlade-Cache - leichtes Reaktivieren' }
    & $add 'dumps'       'Speicherabbilder/Abstuerze'       @('C:\Windows\Minidump','C:\Windows\MEMORY.DMP',"$env:LOCALAPPDATA\CrashDumps") @{ Admin=$true; Notes='Minidumps + Kernel-Dumps' }
    & $add 'recentDocs'  'Zuletzt verwendete Dokumente'     @("$env:APPDATA\Microsoft\Windows\Recent") @{ Rec=$true; Notes='MRU-Listen + Sprunglisten' }
    & $add 'jumpLists'   'Sprunglisten (Taskleiste)'        @("$env:APPDATA\Microsoft\Windows\Recent\AutomaticDestinations","$env:APPDATA\Microsoft\Windows\Recent\CustomDestinations") @{ Rec=$true; Notes='Angepinnte Taskleisten-Elemente bleiben' }
    & $add 'searchHist'  'Windows-Suchverlauf'              @("$env:APPDATA\Microsoft\Windows\Search","$env:LOCALAPPDATA\Microsoft\Windows\Explorer") @{ Filter='*.lnk'; Notes='Such-Index-MRUs' }
    & $add 'notifDb'     'Benachrichtigungs-Verlauf'        @("$env:LOCALAPPDATA\Microsoft\Windows\Notifications\wpndatabase.db") @{ Notes='Benachrichtigungs-Verlauf wird zurueckgesetzt' }
    & $add 'fontCache'   'Font-Cache'                       @("$env:LOCALAPPDATA\Microsoft\FontCache") @{ Notes='Schriftarten-Cache' }
    & $add 'deliveryTemp' 'Windows-Zustellungs-Temp'         @('C:\Windows\ServiceProfiles\NetworkService\AppData\Local\Microsoft\Windows\DeliveryOptimization') @{ Notes='' }
    & $add 'recycle'     'Papierkorb leeren'                @() @{ Action='recycle'; Rec=$true }
    & $add 'dnsCache'    'DNS-Client-Cache leeren'          @() @{ Action='dns'; Rec=$true }
    & $add 'clipboard'   'Zwischenablage-Verlauf leeren'    @() @{ Action='clipboard'; Notes='Clipboard History (Win+V)' }
    return @($script:_pcCleanTmp)
}

function Get-SysPilotPcSuiteCleanAnalysis {
    <# Berechnet Groesse pro Ziel (files-Kind). #>
    $res = @()
    foreach ($t in (Get-SysPilotPcSuiteCleanTargets)) {
        if ($t.Kind -ne 'files') { $res += [pscustomobject]@{ Target=$t; SizeMB=0; SkipReason='' }; continue }
        $skip = ''
        if ($t.Admin -and -not (Test-SysPilotAdmin)) { $skip = 'Admin noetig' }
        if (-not $skip -and $t.Filter -eq 'thumbcache_*.db' -and -not (Test-Path "$env:LOCALAPPDATA\Microsoft\Windows\Explorer")) { $skip = 'nicht vorhanden' }
        $size = 0
        if (-not $skip) {
            foreach ($p in $t.Paths) { $size += Get-PcSuiteSizeMB -Path $p -Filter $t.Filter -OlderThanDays $t.OlderThanDays }
        }
        $res += [pscustomobject]@{ Target=$t; SizeMB=$size; SkipReason=$skip }
    }
    return $res
}

function Invoke-SysPilotPcSuiteCleanItem {
    <# Fuehrt EIN Clean-Target aus. Gibt @{FreedMB;Msg;Ok;Errors} zurueck.
       Delete-Fehler werden nicht mehr als Erfolg gemeldet. #>
    param([Parameter(Mandatory)]$Target)
    $t = $Target.Target
    if ($Target.SkipReason) { return @{ FreedMB=0.0; Msg="uebersprungen ($($Target.SkipReason))"; Ok=$false; Errors=@($Target.SkipReason) } }
    if ($t.Kind -eq 'action') {
        switch ($t.Action) {
            'recycle'  { try { Clear-RecycleBin -Force -ErrorAction Stop; return @{FreedMB=0.0;Msg='Papierkorb geleert';Ok=$true;Errors=@()} } catch { return @{FreedMB=0.0;Msg="Fehler: $($_.Exception.Message)";Ok=$false;Errors=@($_.Exception.Message)} } }
            'dns'      { try { Clear-DnsClientCache -ErrorAction Stop; return @{FreedMB=0.0;Msg='DNS-Cache geleert';Ok=$true;Errors=@()} } catch { return @{FreedMB=0.0;Msg="Fehler: $($_.Exception.Message)";Ok=$false;Errors=@($_.Exception.Message)} } }
            'clipboard'{ try { Set-Clipboard -Value '' -ErrorAction Stop; return @{FreedMB=0.0;Msg='Zwischenablage geleert';Ok=$true;Errors=@()} } catch { return @{FreedMB=0.0;Msg="Fehler: $($_.Exception.Message)";Ok=$false;Errors=@($_.Exception.Message)} } }
        }
        return @{ FreedMB=0.0; Msg='unbekannte Aktion'; Ok=$false; Errors=@('unbekannte Aktion') }
    }
    # files
    if ($t.Admin -and -not (Test-SysPilotAdmin)) { return @{ FreedMB=0.0; Msg='Admin noetig'; Ok=$false; Errors=@('Admin noetig') } }
    $errors = @()
    $serviceStopped = $false
    if ($t.StopService) {
        try { Stop-Service -Name $t.StopService -Force -ErrorAction Stop; $serviceStopped = $true }
        catch { $errors += "Dienst $($t.StopService) konnte nicht gestoppt werden: $($_.Exception.Message)" }
    }
    try {
        $before = 0.0
        foreach ($p in $t.Paths) { $before += Get-PcSuiteSizeMB -Path $p -Filter $t.Filter -OlderThanDays $t.OlderThanDays }
        foreach ($p in $t.Paths) {
            if (-not (Test-Path $p)) { continue }
            # Firefox-Sonderfall: nur Cache-Verzeichnisse in Profilen
            if ($t.Id -eq 'ffCache' -and (Test-Path $p -PathType Container)) {
                Get-ChildItem $p -Directory -ErrorAction SilentlyContinue | ForEach-Object {
                    foreach ($cacheDir in (Get-ChildItem $_.FullName -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -in @('cache2','startupCache') })) {
                        try { Remove-Item $cacheDir.FullName -Recurse -Force -ErrorAction Stop }
                        catch { $errors += "$($cacheDir.FullName): $($_.Exception.Message)" }
                    }
                }
                continue
            }
            # Dateien zuerst, Verzeichnisse danach (tiefste zuerst): sonst blockiert
            # ein zuvor geloeschter Elternordner die eigentlichen Datei-Loeschungen.
            $items = @(Get-ChildItem $p -Recurse -Force -ErrorAction SilentlyContinue)
            if ($t.Filter) {
                # Bei Cache-Filtern ausschliesslich passende Dateien loeschen. Das
                # zuvor allgemeine -Recurse auf Verzeichnissen konnte unzugehoerige
                # Explorer-/Profildateien mitentfernen.
                $items = @($items | Where-Object { -not $_.PSIsContainer -and $_.Name -like $t.Filter })
            } else {
                # Ohne Filter nur unmittelbare Kinder des Zielpfads entfernen, nie
                # den Zielordner selbst. Sortierung: tiefe Pfade zuerst.
                $items = @(Get-ChildItem -LiteralPath $p -Force -ErrorAction SilentlyContinue)
            }
            if ($t.OlderThanDays -gt 0) {
                $cut = (Get-Date).AddDays(-$t.OlderThanDays)
                $items = @($items | Where-Object { $_.LastWriteTime -lt $cut })
            }
            $items = @($items | Sort-Object { $_.FullName.Length } -Descending)
            foreach ($f in $items) {
                try { Remove-Item -LiteralPath $f.FullName -Recurse -Force -ErrorAction Stop }
                catch { $errors += "$($f.FullName): $($_.Exception.Message)" }
            }
        }
        $after = 0.0
        foreach ($p in $t.Paths) { $after += Get-PcSuiteSizeMB -Path $p -Filter $t.Filter -OlderThanDays $t.OlderThanDays }
        # 0.0 erzwingt die Double-Ueberladung; mit Integer-0 wurde 0.4 MB zu 0 gerundet.
        $freed = [math]::Max(0.0, $before - $after)
        $ok = ($errors.Count -eq 0)
        $msg = if ($ok) { "OK ($([math]::Round($freed,1)) MB)" } else { "$($errors.Count) Fehler, $([math]::Round($freed,1)) MB freigegeben" }
        return @{ FreedMB=[math]::Round($freed,1); Msg=$msg; Ok=$ok; Errors=$errors }
    } finally {
        if ($serviceStopped) { Start-Service -Name $t.StopService -ErrorAction SilentlyContinue }
    }
}

function Show-SysPilotPcSuiteCleanConsole {
    <# Konsolen-Variante der Bereinigung (Pfeilmenue). #>
    $analysis = @(Get-SysPilotPcSuiteCleanAnalysis)
    $sel = @($analysis | Where-Object { -not $_.SkipReason -and ($_.Target.Kind -eq 'action' -or $_.SizeMB -gt 0) })
    if ($sel.Count -eq 0) { Write-Host '  Nichts zu bereinigen.' -ForegroundColor Green; Read-SysPilotChoice 'Weiter' | Out-Null; return }
    $total = ($sel | Measure-Object SizeMB -Sum).Sum
    Write-Host "  $($sel.Count) Bereiche, ca. $total MB freigebbar:" -ForegroundColor Cyan
    foreach ($s in ($sel | Sort-Object SizeMB -Descending)) {
        $rec = if ($s.Target.Rec) { ' [empfohlen]' } else { '' }
        Write-Host ("   {0,8} MB  {1}{2}" -f $s.SizeMB, $s.Target.Label, $rec) -ForegroundColor White
    }
    if (-not (Confirm-SysPilot "Alle $($sel.Count) Bereiche bereinigen?")) { return }
    $freed = 0
    $ti = 0
    foreach ($s in $sel) {
        $ti++
        Write-SysPilotProgress -Activity 'PC-Werkstatt bereinigt' -Current $ti -Total $sel.Count -Status $s.Target.Label
        $r = Invoke-SysPilotPcSuiteCleanItem -Target $s
        $freed += $r.FreedMB
        Write-Host "  $($r.Msg.PadRight(30)) $($s.Target.Label)" -ForegroundColor $(if($r.Ok){'Green'}else{'Red'})
    }
    Complete-SysPilotProgress
    Write-Host "  Gesamt: ca. $freed MB freigegeben." -ForegroundColor Green
    Write-SysPilotLog "PcSuite Clean: $freed MB"
    Read-SysPilotChoice 'Weiter' | Out-Null
}

# =====================================================================
# 2) GROSSE DATEIEN (BigFile-Finder)
# =====================================================================

function Get-SysPilotBigFiles {
    <# Findet die groessten Dateien auf den Laufwerken.
       Gibt Objekte zurueck (Pfad, GroesseMB, Geaendert). #>
    param([int]$MinMB = 50, [int]$Top = 300, [string[]]$Drives = @())
    if (-not $Drives -or $Drives.Count -eq 0) { $Drives = @(Get-PcSuiteDriveList) }
    $minBytes = $MinMB * 1MB
    $out = @()
    foreach ($d in $Drives) {
        $root = "$d\"
        Get-ChildItem $root -Recurse -Force -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Length -ge $minBytes -and $_.FullName -notmatch '\\(\$Recycle\.Bin|System Volume Information|Windows\\WinSxS|Windows\\Installer)\\' } |
            ForEach-Object {
                $out += [pscustomobject]@{
                    Path=$_.FullName; SizeMB=[math]::Round($_.Length/1MB,1)
                    SizeGB=[math]::Round($_.Length/1GB,2); Modified=$_.LastWriteTime
                }
            }
    }
    return @($out | Sort-Object SizeMB -Descending | Select-Object -First $Top)
}

function Show-SysPilotBigFileWindow {
    <# WPF: Laufwerke waehlen, Min-Groesse, Scan (Hintergrund-Job),
       Ergebnisliste, loeschen/offnen/exportieren. #>
    Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Windows.Forms -ErrorAction SilentlyContinue
    if ([Threading.Thread]::CurrentThread.ApartmentState -ne 'STA') { Write-Warning 'Braucht STA.'; return }
    $xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="PC-Werkstatt - Grosse Dateien" Width="900" Height="560"
        WindowStartupLocation="CenterScreen" Background="#FF1E1E2E" Foreground="#FFEAEAF2" FontFamily="Segoe UI">
  <Window.Resources>
    <Style TargetType="Button"><Setter Property="Background" Value="#FF2D2D44"/><Setter Property="Foreground" Value="#FFEAEAF2"/><Setter Property="BorderBrush" Value="#FF4A4A6A"/><Setter Property="Padding" Value="10,4"/><Setter Property="Margin" Value="4,0,0,0"/><Setter Property="Cursor" Value="Hand"/></Style>
    <Style TargetType="TextBox"><Setter Property="Background" Value="#FF252538"/><Setter Property="Foreground" Value="#FFEAEAF2"/><Setter Property="BorderBrush" Value="#FF4A4A6A"/><Setter Property="Padding" Value="6,3"/></Style>
    <Style TargetType="ComboBox"><Setter Property="Background" Value="#FF252538"/><Setter Property="Foreground" Value="#FFEAEAF2"/><Setter Property="BorderBrush" Value="#FF4A4A6A"/><Setter Property="Padding" Value="6,3"/></Style>
    <Style TargetType="ListView"><Setter Property="Background" Value="#FF14141E"/><Setter Property="Foreground" Value="#FFEAEAF2"/><Setter Property="BorderBrush" Value="#FF4A4A6A"/></Style>
    <Style TargetType="TextBlock"><Setter Property="Foreground" Value="#FF9E9E9E"/><Setter Property="FontSize" Value="11"/></Style>
  </Window.Resources>
  <Grid Margin="14">
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
    <DockPanel>
      <TextBlock Text="Grosse Dateien finden" FontSize="17" FontWeight="Bold" Foreground="#FF4FC3F7" VerticalAlignment="Center"/>
      <Button x:Name="BtnClose" Content="Schliessen" HorizontalAlignment="Right"/>
    </DockPanel>
    <StackPanel Grid.Row="1" Orientation="Horizontal" Margin="0,8,0,8">
      <TextBlock Text="Min. Groesse (MB):" VerticalAlignment="Center"/>
      <TextBox x:Name="TxtMin" Text="50" Margin="6,0,10,0"/>
      <TextBlock Text="Laufwerk:" VerticalAlignment="Center"/>
      <ComboBox x:Name="CmbDrive" Width="70" Margin="6,0,10,0"/>
      <Button x:Name="BtnScan" Content="Suchen"/>
      <Button x:Name="BtnStop" Content="Stopp" IsEnabled="False"/>
      <TextBlock x:Name="TxtStatus" VerticalAlignment="Center" Margin="14,0,0,0"/>
    </StackPanel>
    <ListView x:Name="Lst" Grid.Row="2" Background="#FF14141E" BorderBrush="#FF4A4A6A" Foreground="#FFEAEAF2">
      <ListView.View><GridView>
        <GridViewColumn Header="Datei" Width="520" DisplayMemberBinding="{Binding Path}"/>
        <GridViewColumn Header="Groesse (MB)" Width="110" DisplayMemberBinding="{Binding SizeMB}"/>
        <GridViewColumn Header="Geaendert" Width="140" DisplayMemberBinding="{Binding Modified}"/>
      </GridView></ListView.View>
    </ListView>
    <StackPanel Grid.Row="3" Orientation="Horizontal" HorizontalAlignment="Center" Margin="0,10,0,0">
      <Button x:Name="BtnDel" Content="Ausgewaehlte loeschen" ToolTip="Verschiebt in den Papierkorb wo moeglich, sonst endgueltig"/>
      <Button x:Name="BtnOpen" Content="Ordner oeffnen"/>
      <Button x:Name="BtnExport" Content="Export CSV"/>
      <TextBlock x:Name="TxtSum" VerticalAlignment="Center" Margin="14,0,0,0" FontWeight="Bold" Foreground="#FF9CCC65"/>
    </StackPanel>
  </Grid>
</Window>
"@
    $win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader ([xml]$xaml)))
    if (Get-Command Set-SysPilotWpfDarkTheme -ErrorAction SilentlyContinue) { try { Set-SysPilotWpfDarkTheme -Win $win } catch {} }
    $lst=$win.FindName('Lst'); $cmb=$win.FindName('CmbDrive'); $txtMin=$win.FindName('TxtMin')
    $txtSt=$win.FindName('TxtStatus'); $txtSum=$win.FindName('TxtSum')
    $btnScan=$win.FindName('BtnScan'); $btnStop=$win.FindName('BtnStop')
    $btnDel=$win.FindName('BtnDel'); $btnOpen=$win.FindName('BtnOpen'); $btnExp=$win.FindName('BtnExport'); $btnClose=$win.FindName('BtnClose')
    $cmb.ItemsSource = @('Alle') + @(Get-PcSuiteDriveList)
    $cmb.SelectedIndex = 0
    $script:_bfJob = $null; $script:_bfRes = @()

    $updateSum = {
        $tot = ($script:_bfRes | Measure-Object SizeMB -Sum).Sum
        $txtSum.Text = "$($script:_bfRes.Count) Dateien, $([math]::Round($tot)) MB gesamt"
        $txtSt.Text = ''
    }

    $btnScan.Add_Click({
        $min = 50; [void][int]::TryParse("$($txtMin.Text)", [ref]$min)
        $drives = @()
        if ($cmb.SelectedItem -ne 'Alle') { $drives = @("$($cmb.SelectedItem)\") }
        & $txtSt.Text = 'Suche laeuft (kann bei grossen Laufwerken dauern) ...'
        $btnScan.IsEnabled=$false; $btnStop.IsEnabled=$true
        $lst.ItemsSource = @()
        $script:_bfJob = Start-Job -ScriptBlock {
            param($minMB,$drv)
            $minB = $minMB*1MB; $out=@()
            if (-not $drv -or $drv.Count -eq 0) {
                $drv = Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Used -and $_.Root -match '^[A-Za-z]:\\$' } | ForEach-Object { $_.Root }
            }
            foreach ($d in $drv) {
                Get-ChildItem "$d\" -Recurse -Force -File -ErrorAction SilentlyContinue |
                    Where-Object { $_.Length -ge $minB -and $_.FullName -notmatch '\\(\$Recycle\.Bin|System Volume Information|Windows\\WinSxS|Windows\\Installer)\\' } |
                    ForEach-Object { $out += [pscustomobject]@{ Path=$_.FullName; SizeMB=[math]::Round($_.Length/1MB,1); Modified=$_.LastWriteTime } }
            }
            ,($out | Sort-Object SizeMB -Descending | Select-Object -First 500)
        } -ArgumentList $min,$drives
        $script:_bfTimer = New-Object Windows.Threading.DispatcherTimer
        $script:_bfTimer.Interval = [TimeSpan]::FromMilliseconds(800)
        $script:_bfTimer.Add_Tick({
            if ($script:_bfJob.State -eq 'Running') { return }
            $script:_bfTimer.Stop()
            try {
                $script:_bfRes = @(Receive-Job $script:_bfJob -ErrorAction Stop)
                $lst.ItemsSource = $script:_bfRes
                & $updateSum
                & $txtSt.Text = "$($script:_bfRes.Count) Treffer >= $($txtMin.Text) MB"
            } catch { & $txtSt.Text = "Fehler: $($_.Exception.Message)" }
            Remove-Job $script:_bfJob -Force -ErrorAction SilentlyContinue
            $btnScan.IsEnabled=$true; $btnStop.IsEnabled=$false
        })
        $script:_bfTimer.Start()
    })
    $btnStop.Add_Click({
        if ($script:_bfJob) { Stop-Job $script:_bfJob -ErrorAction SilentlyContinue; Remove-Job $script:_bfJob -Force -ErrorAction SilentlyContinue }
        $script:_bfTimer.Stop(); $btnScan.IsEnabled=$true; $btnStop.IsEnabled=$false
        & $txtSt.Text = 'Abgebrochen.'
    })
    $btnDel.Add_Click({
        $sel = @($lst.SelectedItems)
        if ($sel.Count -eq 0) { return }
        $wr = [Windows.MessageBox]::Show("$($sel.Count) Datei(en) endgueltig loeschen?",'PC-Werkstatt','YesNo','Warning')
        if ($wr -ne 'Yes') { return }
        $ok=0; $fail=0
        foreach ($f in $sel) {
            try {
                # Papierkorb wenn moeglich (Shell), sonst direkt
                try {
                    Add-Type -AssemblyName Microsoft.VisualBasic -ErrorAction SilentlyContinue
                    [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($f.Path,'OnlyErrorDialogs','SendToRecycleBin')
                } catch { Remove-Item $f.Path -Force -ErrorAction Stop }
                $ok++
            } catch { $fail++ }
        }
        $script:_bfRes = @($script:_bfRes | Where-Object { $sel.Path -notcontains $_.Path })
        $lst.ItemsSource = $script:_bfRes
        & $updateSum
        [Windows.MessageBox]::Show("$ok geloescht, $fail Fehler.",'PC-Werkstatt','OK','Information') | Out-Null
    })
    $btnOpen.Add_Click({
        $sel = $lst.SelectedItem; if ($sel) { try { Open-SysPilotTarget (Split-Path $sel.Path -Parent) } catch {} }
    })
    $btnExp.Add_Click({
        if ($script:_bfRes.Count -eq 0) { return }
        $fd = New-Object Windows.Forms.SaveFileDialog
        $fd.Filter='CSV (*.csv)|*.csv'; $fd.FileName='grosse-dateien.csv'
        if ($fd.ShowDialog() -eq 'OK') {
            $script:_bfRes | Export-Csv -Path $fd.FileName -NoTypeInformation -Encoding UTF8
        }
    })
    $btnClose.Add_Click({ $win.Close() })
    [void]$win.ShowDialog()
    if ($script:_bfJob) { Stop-Job $script:_bfJob -ErrorAction SilentlyContinue; Remove-Job $script:_bfJob -Force -ErrorAction SilentlyContinue }
    if ($script:_bfTimer) { $script:_bfTimer.Stop() }
}

# =====================================================================
# 3) DUPLIKATE (Duplikatsucher)
# =====================================================================

function Get-SysPilotDuplicateFiles {
    <# Findet doppelte Dateien in einem Ordner (Groessen-Gruppe -> Hash).
       Gibt Gruppen zurueck: @{Files=@(pfade);SizeMB}. #>
    param([Parameter(Mandatory)][string]$Path, [int]$MinMB = 5, [int]$MaxFiles = 4000)
    if (-not (Test-Path $Path)) { return @() }
    $files = @(Get-ChildItem $Path -Recurse -Force -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Length -ge ($MinMB*1MB) -and $_.FullName -notmatch '\\(\$Recycle\.Bin|node_modules|\.git)\\' } |
        Select-Object -First $MaxFiles)
    $groups = @{}
    foreach ($f in $files) {
        $k = "$($f.Length)"
        if (-not $groups.ContainsKey($k)) { $groups[$k] = @() }
        $groups[$k] += $f.FullName
    }
    $dups = @()
    foreach ($k in $groups.Keys) {
        $paths = @($groups[$k])
        if ($paths.Count -lt 2) { continue }
        # Hash nur fuer die Kollisions-Gruppe (max. 20 Dateien)
        $hashGroups = @{}
        foreach ($p in ($paths | Select-Object -First 20)) {
            try { $h = (Get-FileHash $p -Algorithm SHA256 -ErrorAction Stop).Hash } catch { continue }
            if (-not $hashGroups.ContainsKey($h)) { $hashGroups[$h] = @() }
            $hashGroups[$h] += $p
        }
        foreach ($h in $hashGroups.Keys) {
            $hp = @($hashGroups[$h])
            if ($hp.Count -gt 1) {
                $sz = (Get-Item $hp[0] -ErrorAction SilentlyContinue).Length
                $dups += [pscustomobject]@{ Files=$hp; SizeMB=[math]::Round($sz/1MB,1); WastedMB=[math]::Round(($hp.Count-1)*$sz/1MB,1) }
            }
        }
    }
    return @($dups | Sort-Object WastedMB -Descending)
}

function Show-SysPilotDuplicateWindow {
    <# WPF: Ordner waehlen, Duplikate finden (Job), Gruppen anzeigen,
       alle-aber-eine loeschen. #>
    Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Windows.Forms -ErrorAction SilentlyContinue
    $xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="PC-Werkstatt - Duplikate" Width="860" Height="540"
        WindowStartupLocation="CenterScreen" Background="#FF1E1E2E" Foreground="#FFEAEAF2" FontFamily="Segoe UI">
  <Window.Resources>
    <Style TargetType="Button"><Setter Property="Background" Value="#FF2D2D44"/><Setter Property="Foreground" Value="#FFEAEAF2"/><Setter Property="BorderBrush" Value="#FF4A4A6A"/><Setter Property="Padding" Value="10,4"/><Setter Property="Margin" Value="4,0,0,0"/><Setter Property="Cursor" Value="Hand"/></Style>
    <Style TargetType="TextBox"><Setter Property="Background" Value="#FF252538"/><Setter Property="Foreground" Value="#FFEAEAF2"/><Setter Property="BorderBrush" Value="#FF4A4A6A"/><Setter Property="Padding" Value="6,3"/></Style>
    <Style TargetType="ListView"><Setter Property="Background" Value="#FF14141E"/><Setter Property="Foreground" Value="#FFEAEAF2"/><Setter Property="BorderBrush" Value="#FF4A4A6A"/></Style>
    <Style TargetType="TextBlock"><Setter Property="Foreground" Value="#FF9E9E9E"/><Setter Property="FontSize" Value="11"/></Style>
  </Window.Resources>
  <Grid Margin="14">
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
    <DockPanel>
      <TextBlock Text="Duplikatsucher" FontSize="17" FontWeight="Bold" Foreground="#FF4FC3F7" VerticalAlignment="Center"/>
      <Button x:Name="BtnClose" Content="Schliessen" HorizontalAlignment="Right"/>
    </DockPanel>
    <StackPanel Grid.Row="1" Orientation="Horizontal" Margin="0,8,0,8">
      <TextBlock Text="Ordner:" VerticalAlignment="Center"/>
      <TextBox x:Name="TxtPath" Width="380" Margin="6,0,6,0"/>
      <Button x:Name="BtnPick" Content="..." Width="34"/>
      <TextBlock Text="Min. MB:" VerticalAlignment="Center" Margin="10,0,4,0"/>
      <TextBox x:Name="TxtMin" Text="5" Width="50"/>
      <Button x:Name="BtnScan" Content="Suchen" Margin="10,0,0,0"/>
      <Button x:Name="BtnStop" Content="Stopp" IsEnabled="False"/>
      <TextBlock x:Name="TxtStatus" VerticalAlignment="Center" Margin="14,0,0,0"/>
    </StackPanel>
    <ListView x:Name="Lst" Grid.Row="2" Background="#FF14141E" BorderBrush="#FF4A4A6A" Foreground="#FFEAEAF2">
      <ListView.View><GridView>
        <GridViewColumn Header="Duplikat-Gruppe" Width="560" DisplayMemberBinding="{Binding Label}"/>
        <GridViewColumn Header="Datei-Groesse MB" Width="120" DisplayMemberBinding="{Binding SizeMB}"/>
        <GridViewColumn Header="Ersparnis MB" Width="120" DisplayMemberBinding="{Binding WastedMB}"/>
      </GridView></ListView.View>
    </ListView>
    <StackPanel Grid.Row="3" Orientation="Horizontal" HorizontalAlignment="Center" Margin="0,10,0,0">
      <Button x:Name="BtnDelDups" Content="Duplikate der Auswahl loeschen (behaelt erste Datei)"/>
      <TextBlock x:Name="TxtSum" VerticalAlignment="Center" Margin="14,0,0,0" FontWeight="Bold" Foreground="#FF9CCC65"/>
    </StackPanel>
  </Grid>
</Window>
"@
    $win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader ([xml]$xaml)))
    if (Get-Command Set-SysPilotWpfDarkTheme -ErrorAction SilentlyContinue) { try { Set-SysPilotWpfDarkTheme -Win $win } catch {} }
    $lst=$win.FindName('Lst'); $txtPath=$win.FindName('TxtPath'); $txtMin=$win.FindName('TxtMin')
    $txtSt=$win.FindName('TxtStatus'); $txtSum=$win.FindName('TxtSum')
    $btnScan=$win.FindName('BtnScan'); $btnStop=$win.FindName('BtnStop'); $btnPick=$win.FindName('BtnPick')
    $btnDel=$win.FindName('BtnDelDups'); $btnClose=$win.FindName('BtnClose')
    $script:_dupGroups = @(); $script:_dupJob=$null

    $btnPick.Add_Click({
        $fb = New-Object Windows.Forms.FolderBrowserDialog
        $fb.Description = 'Ordner fuer Duplikatsuche waehlen'
        if ($fb.ShowDialog() -eq 'OK') { $txtPath.Text = $fb.SelectedPath }
    })
    $btnScan.Add_Click({
        $path = "$($txtPath.Text)".Trim()
        if (-not $path -or -not (Test-Path $path)) { $txtSt.Text='Bitte gueltigen Ordner angeben.'; return }
        $min = 5; [void][int]::TryParse("$($txtMin.Text)",[ref]$min)
        $txtSt.Text='Suche laeuft ...'
        $btnScan.IsEnabled=$false; $btnStop.IsEnabled=$true
        $lst.ItemsSource=@()
        $script:_dupJob = Start-Job -ScriptBlock {
            param($p,$minMB)
            $minB=$minMB*1MB; $files=@(Get-ChildItem $p -Recurse -Force -File -ErrorAction SilentlyContinue |
                Where-Object { $_.Length -ge $minB -and $_.FullName -notmatch '\\(\$Recycle\.Bin|node_modules|\.git)\\' } |
                Select-Object -First 6000)
            $groups=@{}
            foreach($f in $files){ $k="$($f.Length)"; if(-not $groups.ContainsKey($k)){$groups[$k]=@()}; $groups[$k]+=$f.FullName }
            $dups=@()
            foreach($k in $groups.Keys){
                $paths=@($groups[$k]); if($paths.Count -lt 2){continue}
                $hg=@{}
                foreach($pp in ($paths|Select-Object -First 20)){
                    try{$h=(Get-FileHash $pp -Algorithm SHA256 -ErrorAction Stop).Hash}catch{continue}
                    if(-not $hg.ContainsKey($h)){$hg[$h]=@()}; $hg[$h]+=$pp
                }
                foreach($h in $hg.Keys){
                    $hp=@($hg[$h]); if($hp.Count -gt 1){
                        $sz=(Get-Item $hp[0] -ErrorAction SilentlyContinue).Length
                        $dups+=[pscustomobject]@{Files=$hp;SizeMB=[math]::Round($sz/1MB,1);WastedMB=[math]::Round(($hp.Count-1)*$sz/1MB,1)}
                    }
                }
            }
            ,($dups|Sort-Object WastedMB -Descending)
        } -ArgumentList $path,$min
        $script:_dupTimer = New-Object Windows.Threading.DispatcherTimer
        $script:_dupTimer.Interval=[TimeSpan]::FromMilliseconds(900)
        $script:_dupTimer.Add_Tick({
            if($script:_dupJob.State -eq 'Running'){return}
            $script:_dupTimer.Stop()
            try{
                $script:_dupGroups=@(Receive-Job $script:_dupJob -ErrorAction Stop)
                $rows=@()
                foreach($g in $script:_dupGroups){
                    $lbl = ($g.Files | ForEach-Object { Split-Path $_ -Leaf }) -join "`n  + "
                    $rows += [pscustomobject]@{ Label="$lbl`n  ($($g.Files.Count)x $($g.SizeMB) MB)"; SizeMB=$g.SizeMB; WastedMB=$g.WastedMB; Group=$g }
                }
                $lst.ItemsSource=$rows
                $w=($script:_dupGroups|Measure-Object WastedMB -Sum).Sum
                $txtSum.Text="$($script:_dupGroups.Count) Gruppen, $([math]::Round($w)) MB Einsparpotenzial"
                $txtSt.Text='Fertig.'
            }catch{ $txtSt.Text="Fehler: $($_.Exception.Message)" }
            Remove-Job $script:_dupJob -Force -ErrorAction SilentlyContinue
            $btnScan.IsEnabled=$true; $btnStop.IsEnabled=$false
        })
        $script:_dupTimer.Start()
    })
    $btnStop.Add_Click({
        if($script:_dupJob){Stop-Job $script:_dupJob -ErrorAction SilentlyContinue;Remove-Job $script:_dupJob -Force -ErrorAction SilentlyContinue}
        $script:_dupTimer.Stop();$btnScan.IsEnabled=$true;$btnStop.IsEnabled=$false
        $txtSt.Text='Abgebrochen.'
    })
    $btnDel.Add_Click({
        $sel=@($lst.SelectedItems); if($sel.Count -eq 0){return}
        $files=@()
        foreach($r in $sel){ $files += @($r.Group.Files | Select-Object -Skip 1) }  # erste behalten
        $wr=[Windows.MessageBox]::Show("$($files.Count) Duplikat-Datei(en) loeschen? (je Gruppe bleibt die erste)",'PC-Werkstatt','YesNo','Warning')
        if($wr -ne 'Yes'){return}
        $ok=0;$fail=0
        foreach($f in $files){ try{ Remove-Item $f -Force -ErrorAction Stop; $ok++ }catch{ $fail++ } }
        [Windows.MessageBox]::Show("$ok geloescht, $fail Fehler.",'PC-Werkstatt','OK','Information')|Out-Null
    })
    $btnClose.Add_Click({$win.Close()})
    [void]$win.ShowDialog()
    if($script:_dupJob){Stop-Job $script:_dupJob -ErrorAction SilentlyContinue;Remove-Job $script:_dupJob -Force -ErrorAction SilentlyContinue}
    if($script:_dupTimer){$script:_dupTimer.Stop()}
}

# =====================================================================
# 4) PRIVATSPHAERE-EXTRAS
# =====================================================================

function Invoke-SysPilotFreeSpaceWipe {
    <# Ueberschreibt freien Speicherplatz auf einem Laufwerk (cipher /w).
       Loescht keine Dateien - ueberschreibt nur freien Platz, damit
       geloeschte Daten nicht wiederherstellbar sind. #>
    param([Parameter(Mandatory)][string]$Drive='C:')
    if (-not (Test-SysPilotAdmin)) { return @{Ok=$false;Msg='Admin noetig'} }
    $d = $Drive.TrimEnd([char[]]@(':','\'))
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName='cipher.exe'; $psi.Arguments="/w:${d}:\"
    $psi.UseShellExecute=$false;$psi.RedirectStandardOutput=$true;$psi.RedirectStandardError=$true;$psi.CreateNoWindow=$true
    $p=New-Object Diagnostics.Process;$p.StartInfo=$psi
    try{[void]$p.Start()}catch{return @{Ok=$false;Msg=$_.Exception.Message}}
    $out=$p.StandardOutput.ReadToEnd();$err=$p.StandardError.ReadToEnd()
    $p.WaitForExit()
    return @{Ok=($p.ExitCode -eq 0);Msg=(($out+$err).Trim())}
}

function Clear-SysPilotPrivacyTraces {
    <# Snelltiefe: DNS-Cache, Zwischenablage, MRU-Listen, Thumbnail-Neuaufbau. #>
    $res=@()
    try { Clear-DnsClientCache -ErrorAction Stop; $res+='DNS-Cache geleert' } catch {}
    try { Set-Clipboard -Value '' -ErrorAction Stop; $res+='Zwischenablage geleert' } catch {}
    foreach ($k in @(
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\RunMRU',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\TypedPaths',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\WordWheelQuery',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\ComDlg32\OpenSavePidlMRU',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\ComDlg32\LastVisitedPidlMRU'
    )) {
        try {
            if (Test-Path $k) {
                $props = (Get-Item $k).Property | Where-Object { $_ -notmatch '^PS' }
                foreach ($pn in $props) { Remove-ItemProperty -Path $k -Name $pn -Force -ErrorAction SilentlyContinue }
            }
        } catch {}
    }
    $res+='MRU-Listen geleert'
    # Explorer-Neustart fuer Icon/Thumb-Neuaufbau
    try { Stop-Process -Name explorer -Force -ErrorAction Stop; Start-Process explorer.exe -ErrorAction SilentlyContinue; $res+='Explorer neu gestartet (Caches werden neu aufgebaut)' } catch {}
    return $res
}

# =====================================================================
# 5) OPTIMIERUNG / WERKZEUGE
# =====================================================================

function Get-SysPilotChkdskStatus {
    <# Dirty-Bit-Status aller Fixed-Laufwerke (fsutil dirty query). #>
    $out=@()
    foreach ($d in (Get-PcSuiteDriveList)) {
        $dl = $d.TrimEnd([char[]]@(':','\'))
        $dirty = $false
        try {
            $r = & fsutil.exe dirty query "${dl}:" 2>&1 | Out-String
            $dirty = ($r -match 'Dirty Bit is Set|ist festgelegt|festgelegt')
        } catch {}
        $out += [pscustomobject]@{ Drive="${dl}:"; Dirty=$dirty }
    }
    return $out
}

function Invoke-SysPilotChkdskSchedule {
    <# Markiert ein Laufwerk fuer chkdsk /f beim naechsten Neustart
       (setzt das Dirty-Bit - Windows prueft dann automatisch). #>
    param([Parameter(Mandatory)][string]$Drive)
    if (-not (Test-SysPilotAdmin)) { return @{Ok=$false;Msg='Admin noetig'} }
    $dl = $Drive.TrimEnd([char[]]@(':','\'))
    & fsutil.exe dirty set "${dl}:" 2>&1 | Out-Null
    $st = Get-SysPilotChkdskStatus | Where-Object { $_.Drive -eq "${dl}:" }
    return @{Ok=($st.Dirty);Msg="Dirty-Bit ${dl}: = $(if($st.Dirty){'gesetzt - Pruefung beim naechsten Neustart'}else{'FEHLER'})"}
}

function Backup-SysPilotRegistryQuick {
    <# Schnelles Registry-Backup: CurrentVersion-Roots beider Hives
       + Optional vollstaendiges HKCU\Software. reg export. #>
    param([switch]$Full)
    $dir = Join-Path $env:LOCALAPPDATA "SysPilot\backups\registry\$(Get-Date -Format 'yyyyMMdd-HHmmss')"
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    $roots = @(
        @{ Hive='HKCU'; Path='HKCU\Software\Microsoft\Windows\CurrentVersion'; Name='hkcu-currentversion.reg' },
        @{ Hive='HKLM'; Path='HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion'; Name='hklm-currentversion.reg' },
        @{ Hive='HKLM'; Path='HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion'; Name='hklm-wow64-currentversion.reg' }
    )
    if ($Full) { $roots += @{ Hive='HKCU'; Path='HKCU\Software'; Name='hkcu-software-voll.reg' } }
    $ok=0;$fail=@()
    foreach ($r in $roots) {
        $out = Join-Path $dir $r.Name
        & reg.exe export $r.Path $out /y 2>&1 | Out-Null
        if (Test-Path $out) { $ok++ } else { $fail += $r.Name }
    }
    return @{ Ok=($fail.Count -eq 0); Dir=$dir; Count=$ok; Failed=$fail }
}

function Get-SysPilotRestorePoints {
    try { return @(Get-ComputerRestorePoint -ErrorAction Stop | Sort-Object SequenceNumber -Descending | Select-Object -First 15) } catch { return @() }
}

function New-SysPilotRestorePoint {
    param([Parameter(Mandatory)][string]$Description='SysPilot PC-Werkstatt')
    if (-not (Test-SysPilotAdmin)) { return @{Ok=$false;Msg='Admin noetig'} }
    try {
        Enable-ComputerRestore -Drive 'C:\' -ErrorAction SilentlyContinue
        Checkpoint-Computer -Description $Description -RestorePointType MODIFY_SETTINGS -ErrorAction Stop
        return @{Ok=$true;Msg="Wiederherstellungspunkt '$Description' erstellt."}
    } catch { return @{Ok=$false;Msg="Fehler: $($_.Exception.Message)"} }
}

function Invoke-SysPilotGameBoost {
    <# TEMPORAERER Spiel-Booster: High-Performance-Plan + Gaming-Tweaks
       aktivieren; 'Stop' stellt den Zustand vor dem Boost wieder her.
       Zustand in %LOCALAPPDATA%\SysPilot\gameboost-state.json #>
    param([Parameter(Mandatory)][ValidateSet('on','off','status')][string]$Mode)
    $stateFile = Join-Path $env:LOCALAPPDATA 'SysPilot\gameboost-state.json'
    $hpGuid = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'  # High performance
    if ($Mode -eq 'status') {
        $on = Test-Path $stateFile
        return @{Active=$on;Msg=$(if($on){'Game-Boost AKTIV'}else{'Game-Boost aus'})}
    }
    if ($Mode -eq 'on') {
        if (Test-Path $stateFile) { return @{Ok=$true;Msg='Bereits aktiv.'} }
        $state = @{ Plan=(powercfg /getactivescheme 2>$null | Out-String).Trim(); Time=(Get-Date -Format 'o') }
        # Gaming-Tweaks merken (fuer Restore)
        $nt = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -ErrorAction SilentlyContinue
        $state.NetThrottle = $nt.NetworkThrottlingIndex; $state.SysResp = $nt.SystemResponsiveness
        @{ state=$state } | ConvertTo-Json -Depth 4 | Set-Content $stateFile -Encoding UTF8
        # Anwenden
        & powercfg.exe /setactive $hpGuid 2>$null | Out-Null
        try {
            Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name NetworkThrottlingIndex -Value 0xFFFFFFFF -Type DWord -Force -ErrorAction Stop
            Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name SystemResponsiveness -Value 0 -Type DWord -Force -ErrorAction Stop
        } catch {}
        try { Set-ItemProperty 'HKCU:\System\GameConfigStore' -Name GameDVR_Enabled -Value 0 -Type DWord -Force -ErrorAction Stop } catch {}
        try { Set-ItemProperty 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR' -Name AppCaptureEnabled -Value 0 -Type DWord -Force -ErrorAction Stop } catch {}
        return @{Ok=$true;Msg='Game-Boost AN: High-Performance-Plan, Netzwerk-Drosselung aus, GameDVR aus. "Boost aus" stellt alles wieder her.'}
    }
    # off
    if (-not (Test-Path $stateFile)) { return @{Ok=$true;Msg='War nicht aktiv.'} }
    try {
        $j = Get-Content $stateFile -Raw -Encoding UTF8 | ConvertFrom-Json
        # Energieplan zurueck
        $planGuid = ''
        if ($j.state.Plan -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') { $planGuid = $Matches[1] }
        if ($planGuid) { & powercfg.exe /setactive $planGuid 2>$null | Out-Null }
        try {
            Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name NetworkThrottlingIndex -Value ([int]$j.state.NetThrottle) -Type DWord -Force -ErrorAction Stop
            Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' -Name SystemResponsiveness -Value ([int]$j.state.SysResp) -Type DWord -Force -ErrorAction Stop
        } catch {}
        try { Set-ItemProperty 'HKCU:\System\GameConfigStore' -Name GameDVR_Enabled -Value 1 -Type DWord -Force -ErrorAction Stop } catch {}
        try { Set-ItemProperty 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR' -Name AppCaptureEnabled -Value 1 -Type DWord -Force -ErrorAction Stop } catch {}
        Remove-Item $stateFile -Force -ErrorAction SilentlyContinue
        return @{Ok=$true;Msg='Game-Boost aus - vorheriger Zustand wiederhergestellt.'}
    } catch { return @{Ok=$false;Msg="Fehler: $($_.Exception.Message)"} }
}

# =====================================================================
# 6) HAUPTFENSTER (Tabs wie WiseCare365)
# =====================================================================

function Show-SysPilotPcSuiteWindow {
    <# PC-Werkstatt-Hauptfenster: 6 Tabs (Pruefen, Bereinigen,
       Optimieren, Privatsphaere, Ueberwachen, Werkzeuge). #>
    Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Windows.Forms -ErrorAction SilentlyContinue
    if ([Threading.Thread]::CurrentThread.ApartmentState -ne 'STA') { Write-Warning 'Braucht STA.'; return }
    $xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="SysPilot - PC-Werkstatt" Width="980" Height="640"
        WindowStartupLocation="CenterScreen" Background="#FF1E1E2E" Foreground="#FFEAEAF2" FontFamily="Segoe UI">
  <Window.Resources>
    <Style TargetType="Button"><Setter Property="Background" Value="#FF2D2D44"/><Setter Property="Foreground" Value="#FFEAEAF2"/><Setter Property="BorderBrush" Value="#FF4A4A6A"/><Setter Property="Padding" Value="10,5"/><Setter Property="Margin" Value="4,0,0,0"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FontSize" Value="11"/></Style>
    <Style TargetType="TextBlock"><Setter Property="Foreground" Value="#FF9E9E9E"/><Setter Property="FontSize" Value="11"/></Style>
    <Style TargetType="TabItem"><Setter Property="Foreground" Value="#FF9E9E9E"/><Setter Property="FontSize" Value="13"/><Setter Property="Padding" Value="16,8"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TabItem">
        <Border x:Name="Bd" Background="#FF252538" BorderBrush="#FF4A4A6A" BorderThickness="0,0,0,2" Padding="{TemplateBinding Padding}">
          <ContentPresenter ContentSource="Header" HorizontalAlignment="Center" VerticalAlignment="Center"/>
        </Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsSelected" Value="True"><Setter Property="Background" Value="#FF2D2D44" TargetName="Bd"/><Setter Property="BorderBrush" Value="#FF4FC3F7" TargetName="Bd"/><Setter Property="Foreground" Value="#FF4FC3F7"/></Trigger>
          <Trigger Property="IsMouseOver" Value="True"><Setter Property="Foreground" Value="#FFEAEAF2"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="CheckBox"><Setter Property="Foreground" Value="#FFEAEAF2"/><Setter Property="FontSize" Value="12"/><Setter Property="Margin" Value="0,2"/></Style>
    <Style TargetType="ListBox"><Setter Property="Background" Value="#FF14141E"/><Setter Property="Foreground" Value="#FFEAEAF2"/><Setter Property="BorderBrush" Value="#FF4A4A6A"/></Style>
    <Style TargetType="ListBoxItem"><Setter Property="Padding" Value="6,3"/><Setter Property="Margin" Value="0,1"/></Style>
    <Style TargetType="DataGrid"><Setter Property="Background" Value="#FF14141E"/><Setter Property="Foreground" Value="#FFEAEAF2"/><Setter Property="BorderBrush" Value="#FF4A4A6A"/><Setter Property="GridLinesVisibility" Value="Horizontal"/><Setter Property="HorizontalGridLinesBrush" Value="#FF2A2A3A"/><Setter Property="RowBackground" Value="#FF1A1A26"/><Setter Property="AlternatingRowBackground" Value="#FF20202E"/><Setter Property="AutoGenerateColumns" Value="False"/></Style>
    <Style TargetType="DataGridColumnHeader"><Setter Property="Background" Value="#FF252538"/><Setter Property="Foreground" Value="#FF4FC3F7"/><Setter Property="FontWeight" Value="Bold"/><Setter Property="Padding" Value="6,4"/></Style>
    <Style TargetType="DataGridCell"><Setter Property="BorderThickness" Value="0"/><Setter Property="Padding" Value="4,2"/></Style>
  </Window.Resources>
  <Grid Margin="14">
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
    <DockPanel>
      <TextBlock Text="PC-Werkstatt" FontSize="18" FontWeight="Bold" Foreground="#FF4FC3F7" VerticalAlignment="Center"/>
      <TextBlock Text="Systempflege-Suite: Pruefen, Bereinigen, Optimieren, Privatsphaere, Ueberwachen, Werkzeuge" FontSize="11" VerticalAlignment="Center" Margin="14,0,0,0"/>
      <Button x:Name="BtnHelp" Content="?" Width="30" HorizontalAlignment="Right" ToolTip="Ueber PC-Werkstatt"/>
    </DockPanel>
    <TabControl Grid.Row="1" Margin="0,10,0,0">
      <!-- ============ TAB: PRUEFEN ============ -->
      <TabItem Header="Pruefen">
        <Grid Margin="10">
          <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
          <StackPanel Orientation="Horizontal">
            <Button x:Name="BtnScanSys" Content="System-Check starten" ToolTip="Schneller Gesamt-Check: Temp, Autostart, RAM, Festplatte, Broken Links, Registry-Leichen"/>
            <Button x:Name="BtnFullCheckup" Content="Vollstaendiger Checkup" ToolTip="Oeffnet den Automatic Checkup (15 Bereiche mit Erklaerungen)"/>
            <TextBlock x:Name="TxtScanStatus" VerticalAlignment="Center" Margin="14,0,0,0"/>
          </StackPanel>
          <TextBlock Grid.Row="1" x:Name="TxtScore" FontSize="20" FontWeight="Bold" Foreground="#FF9CCC65" Margin="0,10,0,4" Text="Noch kein Scan"/>
          <ListBox x:Name="LstIssues" Grid.Row="2" Background="#FF14141E" BorderBrush="#FF4A4A6A"/>
          <StackPanel Grid.Row="3" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,10,0,0">
            <Button x:Name="BtnFixSel" Content="Ausgewaehlte beheben" ToolTip="Behebt das ausgewaehlte Problem (wo automatisch moeglich)"/>
            <Button x:Name="BtnRefreshHw" Content="Hardware-Status"/>
          </StackPanel>
        </Grid>
      </TabItem>
      <!-- ============ TAB: BEREINIGEN ============ -->
      <TabItem Header="Bereinigen">
        <Grid Margin="10">
          <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
          <StackPanel Orientation="Horizontal">
            <Button x:Name="BtnAnalyze" Content="Analysieren" ToolTip="Berechnet die Groesse jedes Bereichs"/>
            <Button x:Name="BtnCleanRec" Content="Empfohlene bereinigen" ToolTip="Alle verfuegbaren als empfohlen markierten Bereiche (unabhaengig vom Haken)"/>
            <Button x:Name="BtnCleanAll" Content="Alle bereinigen" ToolTip="Alle verfuegbaren Bereiche (unabhaengig vom Haken)"/>
            <Button x:Name="BtnCleanSel" Content="Ausgewaehlte bereinigen" ToolTip="Nur Bereiche mit Haken"/>
            <TextBlock x:Name="TxtCleanStatus" VerticalAlignment="Center" Margin="14,0,0,0"/>
          </StackPanel>
          <TextBlock Grid.Row="1" FontSize="10" Foreground="#FF666688" Margin="0,4,0,4" Text="Haken = bereinigen. 'Empfohlen' = sicher und wirksam. Browser sollten geschlossen sein."/>
          <DataGrid x:Name="LstClean" Grid.Row="2" IsReadOnly="False" AutoGenerateColumns="False">
            <DataGrid.Columns>
              <DataGridTemplateColumn Header="" Width="36">
                <DataGridTemplateColumn.CellTemplate>
                  <DataTemplate><CheckBox IsChecked="{Binding An, Mode=TwoWay, UpdateSourceTrigger=PropertyChanged}" HorizontalAlignment="Center" VerticalAlignment="Center" ToolTip="Bereich bereinigen"/></DataTemplate>
                </DataGridTemplateColumn.CellTemplate>
              </DataGridTemplateColumn>
              <DataGridTextColumn Header="Bereich" Binding="{Binding Bereich}" Width="*"/>
              <DataGridTextColumn Header="Groesse" Binding="{Binding GroesseMB}" Width="110"/>
              <DataGridTextColumn Header="Empfohlen" Binding="{Binding Empfohlen}" Width="80"/>
              <DataGridTextColumn Header="Info" Binding="{Binding Info}" Width="220"/>
            </DataGrid.Columns>
          </DataGrid>
          <TextBlock Grid.Row="3" x:Name="TxtCleanSum" FontWeight="Bold" Foreground="#FF9CCC65" HorizontalAlignment="Right" Margin="0,8,0,0"/>
        </Grid>
      </TabItem>
      <!-- ============ TAB: OPTIMIEREN ============ -->
      <TabItem Header="Optimieren">
        <Grid Margin="10">
          <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
          <WrapPanel>
            <Button x:Name="BtnGameBoost" Content="Game-Boost an/aus" ToolTip="High-Performance-Plan + Netzwerk-Drosselung aus + GameDVR aus (temporaer, 'aus' stellt wieder her)"/>
            <Button x:Name="BtnAutoOpt" Content="Auto-Optimierung" ToolTip="Dienste + Features + Tweaks mit Backup (Konsolen-Tool)"/>
            <Button x:Name="BtnServices" Content="Dienste" ToolTip="Dienst-Optimierer (Konsolen-Tool)"/>
            <Button x:Name="BtnFeatures" Content="Windows-Features und Gaming" ToolTip="Game Mode, Visual Effects, Power Throttling (Konsolen-Tool)"/>
            <Button x:Name="BtnContextMenu" Content="Kontextmenue" ToolTip="Admin-Kontextmenue + Win11-UI (Konsolen-Tool)"/>
            <Button x:Name="BtnPowerPlan" Content="Energieplan" ToolTip="Energieplan-Menue (Konsolen-Tool)"/>
            <Button x:Name="BtnChkdsk" Content="Datentraeger-Pruefung" ToolTip="chkdsk Dirty-Bit setzen - Pruefung beim naechsten Neustart"/>
            <Button x:Name="BtnStartupMgr" Content="Autostart-Manager" ToolTip="Autostart-Programme (Konsolen-Tool)"/>
          </WrapPanel>
          <TextBlock Grid.Row="1" Margin="0,10,0,0" TextWrapping="Wrap" Foreground="#FFB0B0C0"
            Text="Optimierungen werden ueber bewaehrte SysPilot-Module ausgefuehrt (mit Backup wo verfuegbar). Riskante Registry-Eingriffe bleiben den dedizierten Tools (Tweak-Studio, Registry-Galerie) vorbehalten."/>
          <TextBlock Grid.Row="2" x:Name="TxtOptStatus" Foreground="#FF9CCC65" Margin="0,8,0,0"/>
        </Grid>
      </TabItem>
      <!-- ============ TAB: PRIVATSPHAERE ============ -->
      <TabItem Header="Privatsphaere">
        <Grid Margin="10">
          <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
          <WrapPanel>
            <Button x:Name="BtnPrivErase" Content="Spuren loeschen..." ToolTip="Browser-Verlaeufe, Cookies, Caches, MRU, Timeline (auswahlbar)"/>
            <Button x:Name="BtnPrivTraces" Content="Schnell-Purge" ToolTip="DNS-Cache, Zwischenablage, MRU-Listen, Explorer-Neustart"/>
            <Button x:Name="BtnFreeWipe" Content="Freien Speicher ueberschreiben" ToolTip="cipher /w - ueberschreibt freien Platz (Admin, dauert)"/>
            <Button x:Name="BtnShredder" Content="Datei vernichten" ToolTip="Sicheres Ueberschreiben + Loeschen (PC-Werkstatt)"/>
            <Button x:Name="BtnPwGen" Content="Passwort-Generator" ToolTip="Sicheres Passwort erstellen (PC-Werkstatt)"/>
            <Button x:Name="BtnPrivacyFix" Content="Datenschutz-Tweaks" ToolTip="Werbung/Telemetrie/Edge abstellen (PrivacyGuard)"/>
          </WrapPanel>
          <TextBlock Grid.Row="1" Margin="0,8,0,8" TextWrapping="Wrap" Foreground="#FFB0B0C0"
            Text="'Freien Speicher ueberschreiben' macht geloeschte Dateien unlesbar (DSGVO-Loeschung). Es werden KEINE vorhandenen Dateien angefasst - nur freier Platz."/>
          <DataGrid x:Name="LstPriv" Grid.Row="2" IsReadOnly="False" AutoGenerateColumns="False">
            <DataGrid.Columns>
              <DataGridTemplateColumn Header="" Width="36">
                <DataGridTemplateColumn.CellTemplate>
                  <DataTemplate><CheckBox IsChecked="{Binding An, Mode=TwoWay, UpdateSourceTrigger=PropertyChanged}" HorizontalAlignment="Center" VerticalAlignment="Center" ToolTip="Spur-Kategorie loeschen"/></DataTemplate>
                </DataGridTemplateColumn.CellTemplate>
              </DataGridTemplateColumn>
              <DataGridTextColumn Header="Bereich" Binding="{Binding Bereich}" Width="*"/>
              <DataGridTextColumn Header="Info" Binding="{Binding Info}" Width="*"/>
            </DataGrid.Columns>
          </DataGrid>
          <TextBlock Grid.Row="3" x:Name="TxtPrivStatus" Foreground="#FF9CCC65" Margin="0,8,0,0"/>
        </Grid>
      </TabItem>
      <!-- ============ TAB: UEBERWACHEN ============ -->
      <TabItem Header="Ueberwachen">
        <Grid Margin="10">
          <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
          <WrapPanel>
            <Button x:Name="BtnProcRefresh" Content="Aktualisieren"/>
            <Button x:Name="BtnProcKill" Content="Ausgewaehlten beenden" ToolTip="Prozess + Unterprozesse beenden"/>
            <Button x:Name="BtnProcDetails" Content="Details"/>
            <TextBlock x:Name="TxtMonStatus" VerticalAlignment="Center" Margin="14,0,0,0"/>
          </WrapPanel>
          <DataGrid x:Name="GridProc" Grid.Row="1" Margin="0,8,0,8" IsReadOnly="True">
            <DataGrid.Columns>
              <DataGridTextColumn Header="PID" Binding="{Binding Id}" Width="60"/>
              <DataGridTextColumn Header="Name" Binding="{Binding Name}" Width="180"/>
              <DataGridTextColumn Header="RAM (MB)" Binding="{Binding RamMB}" Width="90"/>
              <DataGridTextColumn Header="CPU (s)" Binding="{Binding CPU}" Width="80"/>
              <DataGridTextColumn Header="Pfad" Binding="{Binding Path}" Width="*"/>
            </DataGrid.Columns>
          </DataGrid>
          <TextBlock Grid.Row="2" x:Name="TxtHwInfo" FontSize="11" Foreground="#FFB0B0C0" TextWrapping="Wrap"/>
        </Grid>
      </TabItem>
      <!-- ============ TAB: WERKZEUGE ============ -->
      <TabItem Header="Werkzeuge">
        <ScrollViewer VerticalScrollBarVisibility="Auto">
          <WrapPanel Margin="10">
            <Button x:Name="BtnBigFiles" Content="Grosse Dateien" ToolTip="Groesste Dateien der Laufwerke finden + loeschen"/>
            <Button x:Name="BtnDupes" Content="Duplikate" ToolTip="Doppelte Dateien per Hash finden"/>
            <Button x:Name="BtnRegBackup" Content="Registry-Backup" ToolTip="HKCU/HKLM CurrentVersion exportieren (.reg)"/>
            <Button x:Name="BtnRestorePt" Content="Wiederherstellungspunkt" ToolTip="System-Wiederherstellungspunkt erstellen"/>
            <Button x:Name="BtnRestoreList" Content="Wiederherstellungspunkte" ToolTip="Letzte 15 Wiederherstellungspunkte anzeigen"/>
            <Button x:Name="BtnDiskOpt" Content="Datentraeger optimieren" ToolTip="Analyse/Defrag/Trim je Medium (PC-Werkstatt)"/>
            <Button x:Name="BtnRegClean" Content="Registry-Leichen" ToolTip="Tote Uninstall-Eintraege, MUICache, MRU (PC-Werkstatt)"/>
            <Button x:Name="BtnTimeline" Content="Aktivitaets-Timeline" ToolTip="Zuletzt verwendete Dateien, Power-Events, USB (PC-Werkstatt)"/>
            <Button x:Name="BtnBoot" Content="Boot-Analyse" ToolTip="Startzeiten + Phasen (PC-Werkstatt)"/>
            <Button x:Name="BtnCheckup" Content="Automatic Checkup" ToolTip="15-Bereiche-Scan mit Erklaerungen"/>
            <Button x:Name="BtnBloat" Content="Bloatware" ToolTip="Programme + WinApps deinstallieren"/>
            <Button x:Name="BtnHerbert" Content="Herbert (WiseX)" ToolTip="KI-Assistent - das 'WiseX' der Suite"/>
          </WrapPanel>
        </ScrollViewer>
      </TabItem>
    </TabControl>
  </Grid>
</Window>
"@
    $win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader ([xml]$xaml)))
    if (Get-Command Set-SysPilotWpfDarkTheme -ErrorAction SilentlyContinue) { try { Set-SysPilotWpfDarkTheme -Win $win } catch {} }
    if (Get-Command Test-SysPilotWindowAlreadyOpen -ErrorAction SilentlyContinue) { if (Test-SysPilotWindowAlreadyOpen -Key 'syspilot-pcsuite' -Win $win) { return } }
    $fc=@{}
    foreach($n in 'BtnHelp','BtnScanSys','BtnFullCheckup','TxtScanStatus','TxtScore','LstIssues','BtnFixSel','BtnRefreshHw','BtnAnalyze','BtnCleanRec','BtnCleanAll','BtnCleanSel','TxtCleanStatus','LstClean','TxtCleanSum','BtnGameBoost','BtnAutoOpt','BtnServices','BtnFeatures','BtnContextMenu','BtnPowerPlan','BtnChkdsk','BtnStartupMgr','TxtOptStatus','BtnPrivErase','BtnPrivTraces','BtnFreeWipe','BtnShredder','BtnPwGen','BtnPrivacyFix','LstPriv','TxtPrivStatus','BtnProcRefresh','BtnProcKill','BtnProcDetails','TxtMonStatus','GridProc','TxtHwInfo','BtnBigFiles','BtnDupes','BtnRegBackup','BtnRestorePt','BtnRestoreList','BtnDiskOpt','BtnRegClean','BtnTimeline','BtnBoot','BtnCheckup','BtnBloat','BtnHerbert'){
        try{$fc[$n]=$win.FindName($n)}catch{$fc[$n]=$null}
    }
    $say = { param($t,$c='#FF9CCC65') if($fc.TxtScanStatus){$fc.TxtScanStatus.Text=$t}; if($fc.TxtOptStatus){$fc.TxtOptStatus.Text=$t}; if($fc.TxtPrivStatus){$fc.TxtPrivStatus.Text=$t} }

    # ---------- TAB PRUEFEN ----------
    $script:_pcsIssues = @()
    $fc.BtnHelp.Add_Click({ [Windows.MessageBox]::Show("PC-Werkstatt: Systempflege-Suite.`n`nPruefen = schneller Check + Voll-Checkup.`nBereinigen = Temp/Caches/Spuren mit Groessen-Analyse.`nOptimieren = Tweaks, Autostart, chkdsk, Game-Boost.`nPrivatsphaere = Browser-Spuren, Freiraum-Wipe, Shredder, Passwort.`nUeberwachen = Prozesse + Hardware.`nWerkzeuge = BigFiles, Duplikate, Backups, Disk-Opt.",'PC-Werkstatt','OK','Information')|Out-Null })
    $fc.BtnFullCheckup.Add_Click({ try { Show-SysPilotCheckupWindow } catch { Open-PcSuiteTool 'checkup' } })
    $fc.BtnScanSys.Add_Click({
        $fc.TxtScanStatus.Text='Scan laeuft ...'
        $fc.LstIssues.ItemsSource=@()
        try {
            # Schneller eigener Check (parallel-freundlich, ohne Checkup-Schwerlast)
            $issues=@()
            $score=100
            # 1) Temp-Groesse
            $tempMB = Get-PcSuiteSizeMB -Path $env:TEMP
            if ($tempMB -gt 500) { $score-=15; $issues+=[pscustomobject]@{Level='WARN';Text="Benutzer-Temp: $tempMB MB - Bereinigen empfohlen";Fix='clean'} }
            # 2) Autostart-Items
            try {
                $su = @(Get-SysPilotStartupItems | Where-Object { $_.Aktiv })
                if ($su.Count -gt 15) { $score-=10; $issues+=[pscustomobject]@{Level='WARN';Text="Autostart: $($su.Count) aktive Eintraege - pruefen";Fix='startup'} }
            } catch {}
            # 3) RAM
            try {
                $os = Get-CimInstance Win32_OperatingSystem
                $freeGB = [math]::Round($os.FreePhysicalMemory/1MB,1)
                if ($freeGB -lt 1.5) { $score-=15; $issues+=[pscustomobject]@{Level='CRIT';Text="RAM: nur $freeGB GB frei - RAM freigeben oder Autostart pruefen";Fix='freemem'} }
            } catch {}
            # 4) Festplatte
            foreach ($d in (Get-PcSuiteDriveList)) {
                try {
                    $dl=$d.TrimEnd([char[]]@(':','\')); $drv=Get-PSDrive $dl
                    $freePct=[math]::Round(100*$drv.Free/$drv.Used,0)
                    if($drv.Free -lt 10GB){$score-=15;$issues+=[pscustomobject]@{Level='CRIT';Text="${dl}: nur $([math]::Round($drv.Free/1GB,1)) GB frei - aufraeumen";Fix='clean'}}
                } catch{}
            }
            # 5) Papierkorb
            try {
                $rb=(New-Object -ComObject Shell.Application).NameSpace(0xA).Items()|Measure-Object -Property Size -Sum
                if($rb.Sum -gt 500MB){$score-=5;$issues+=[pscustomobject]@{Level='INFO';Text="Papierkorb: $([math]::Round($rb.Sum/1MB)) MB";Fix='clean'}}
            } catch{}
            # 6) Registry-Leichen
            try {
                $junk=@(Get-SysPilotRegistryJunkItems)
                if($junk.Count -gt 20){$score-=10;$issues+=[pscustomobject]@{Level='WARN';Text="Registry: $($junk.Count) Leichen gefunden";Fix='regclean'}}
            } catch{}
            # 7) chkdsk Dirty-Bit
            try {
                $dirty=@(Get-SysPilotChkdskStatus | Where-Object {$_.Dirty})
                if($dirty.Count){$score-=10;$issues+=[pscustomobject]@{Level='WARN';Text="Datentraeger-Pruefung ausstehend: $($dirty.Drive -join ', ')";Fix='chkdsk'}}
            } catch{}
            # 8) Game-Boost aktiv?
            $gb=(Invoke-SysPilotGameBoost -Mode status)
            if($gb.Active){$issues+=[pscustomobject]@{Level='INFO';Text='Game-Boost ist AKTIV (High-Performance)';Fix='boost'}}
            $score=[Math]::Max(0,$score)
            $script:_pcsIssues=$issues
            $col = if($score -ge 80){'#FF9CCC65'}elseif($score -ge 50){'#FFFFB74D'}else{'#FFF44336'}
            $fc.TxtScore.Text="System-Score: $score/100"
            $fc.TxtScore.Foreground=[Windows.Media.BrushConverter]::new().ConvertFromString($col)
            $rows=@()
            foreach($i in $issues){$rows+=[pscustomobject]@{Ebene=$i.Level;Problem=$i.Text;Aktion=$i.Fix}}
            $fc.LstIssues.ItemsSource=$rows
            $fc.TxtScanStatus.Text=$(if($issues.Count){"$($issues.Count) Hinweise"}else{'Alles OK!'})
        } catch { $fc.TxtScanStatus.Text="Scan-Fehler: $($_.Exception.Message)" }
    })
    $fc.BtnFixSel.Add_Click({
        $sel=$fc.LstIssues.SelectedItem; if(-not $sel){return}
        switch($sel.Aktion){
            'clean'    { Open-PcSuiteTool 'cleanup' }
            'startup'  { Open-PcSuiteTool 'startup' }
            'freemem'  { Open-PcSuiteTool 'freemem' }
            'regclean' { try{Show-SysPilotRegistryCleaner}catch{Open-PcSuiteTool 'pcsuite'} }
            'chkdsk'   { $d=$sel.Problem -replace '.*:',''; Invoke-SysPilotChkdskSchedule -Drive 'C:' | Out-Null; $fc.TxtScanStatus.Text='chkdsk beim naechsten Neustart geplant' }
            'boost'    { Invoke-SysPilotGameBoost -Mode off | Out-Null; $fc.TxtScanStatus.Text='Game-Boost deaktiviert' }
        }
    })
    $fc.BtnRefreshHw.Add_Click({
        try {
            $cpu=Get-CimInstance Win32_Processor | Select-Object -First 1
            $os=Get-CimInstance Win32_OperatingSystem
            $gpu=(Get-CimInstance Win32_VideoController | Select-Object -First 1)
            $bios=Get-CimInstance Win32_BIOS | Select-Object -First 1
            $mb=Get-CimInstance Win32_BaseBoard | Select-Object -First 1
            $ram=(Get-CimInstance Win32_PhysicalMemory | Measure-Object Capacity -Sum).Sum/1GB
            $fc.TxtHwInfo.Text="CPU: $($cpu.Name)`nGPU: $($gpu.Name)`nRAM: $([math]::Round($ram,1)) GB | Frei: $([math]::Round($os.FreePhysicalMemory/1MB,1)) GB`nMainboard: $($mb.Manufacturer) $($mb.Product)`nBIOS: $($bios.SMBIOSBIOSVersion)"
        } catch { $fc.TxtHwInfo.Text="Hardware-Info nicht verfuegbar." }
    })

    # ---------- TAB BEREINIGEN ----------
    $script:_pcsCleanRows=@()
    $analyzeClean = {
        $fc.TxtCleanStatus.Text='Analysiere Groessen ...'
        foreach($b in @($fc.BtnCleanRec,$fc.BtnCleanAll,$fc.BtnCleanSel)){if($b){$b.IsEnabled=$false}}
        try {
            $analysis=@(Get-SysPilotPcSuiteCleanAnalysis)
            $rows=@()
            foreach($a in $analysis){
                $t=$a.Target
                $available = (-not $a.SkipReason -and ($t.Kind -eq 'action' -or $a.SizeMB -gt 0))
                $checked = ($available -and $t.Rec)
                $rows+=[pscustomobject]@{
                    An=$checked; ID=$t.Id; Bereich=$t.Label
                    GroesseMB=$(if($a.SkipReason){"-$($a.SkipReason)"}elseif($t.Kind -eq 'action'){'Aktion'}else{"$($a.SizeMB) MB"})
                    Empfohlen=($(if($t.Rec){'ja'}else{''}))
                    Info=$t.Notes
                    Row=$a
                    Available=$available
                }
            }
            $script:_pcsCleanRows=$rows
            $fc.LstClean.ItemsSource=$rows
            $tot=($analysis|Where-Object{$_.SizeMB -gt 0}|Measure-Object SizeMB -Sum).Sum
            $fc.TxtCleanSum.Text="Gesamt: ca. $([math]::Round($tot,1)) MB freigebar"
            $fc.TxtCleanStatus.Text="$($rows.Count) Bereiche analysiert. Haken = Auswahl."
            foreach($b in @($fc.BtnCleanRec,$fc.BtnCleanAll,$fc.BtnCleanSel)){if($b){$b.IsEnabled=$true}}
        } catch {
            $fc.TxtCleanStatus.Text="Analyse-Fehler: $($_.Exception.Message)"
            $fc.LstClean.ItemsSource=@()
        }
    }
    $fc.BtnAnalyze.Add_Click({ & $analyzeClean })
    # Beim Oeffnen nicht mit einer leeren Liste und scheinbar wirkungslosen Buttons starten.
    $win.Add_Loaded({ & $analyzeClean })
    $runCleanSel = {
        param([object[]]$rows,[string]$mode)
        if(-not $rows -or $rows.Count -eq 0){$fc.TxtCleanStatus.Text='Nichts ausgewaehlt.';return}
        $wr=[Windows.MessageBox]::Show("$($rows.Count) Bereich(e) jetzt bereinigen?`n`nModus: $mode`nBrowser bitte vorher schliessen. Nicht loeschbare Dateien werden als Fehler gemeldet.",'PC-Werkstatt','YesNo','Question')
        if($wr -ne 'Yes'){return}
        foreach($b in @($fc.BtnAnalyze,$fc.BtnCleanRec,$fc.BtnCleanAll,$fc.BtnCleanSel)){if($b){$b.IsEnabled=$false}}
        $fc.TxtCleanStatus.Text="Bereinige $($rows.Count) Bereiche ..."
        $freed=0.0;$ti=0;$failed=0;$messages=@()
        foreach($r in $rows){
            $ti++
            try { $res=Invoke-SysPilotPcSuiteCleanItem -Target $r.Row }
            catch { $res=@{FreedMB=0.0;Msg=$_.Exception.Message;Ok=$false;Errors=@($_.Exception.Message)} }
            $freed+=[double]$res.FreedMB
            if(-not $res.Ok){$failed++}
            $fc.TxtCleanStatus.Text="[$ti/$($rows.Count)] $($r.Bereich) - $($res.Msg)"
            if($res.Errors){$messages += "$($r.Bereich): $($res.Errors -join '; ')"}
            [System.Windows.Forms.Application]::DoEvents()
        }
        $fc.TxtCleanSum.Text="Zuletzt freigegeben: $([math]::Round($freed,1)) MB | Fehler: $failed"
        $fc.TxtCleanStatus.Text="Fertig: $([math]::Round($freed,1)) MB freigegeben, $failed Bereich(e) mit Fehlern. Analyse wird aktualisiert ..."
        if($messages.count -gt 0){
            $preview=$messages|Select-Object -First 8
            [Windows.MessageBox]::Show(($preview -join "`n"),"Bereinigung: $failed Bereich(e) mit Fehlern",'OK','Warning') | Out-Null
        }
        & $analyzeClean
        $fc.TxtCleanStatus.Text="Fertig: $([math]::Round($freed,1)) MB freigegeben, $failed Bereich(e) mit Fehlern."
    }
    $getCleanRows = {
        if($fc.LstClean){[void]$fc.LstClean.CommitEdit();[void]$fc.LstClean.CommitEdit([Windows.Controls.DataGridEditingUnit]::Row,$true)}
        @($fc.LstClean.ItemsSource)
    }
    $fc.BtnCleanSel.Add_Click({
        $sel=@(& $getCleanRows|Where-Object{$_.An})
        if($sel.Count -eq 0){$fc.TxtCleanStatus.Text='Bitte Bereiche per Haken auswaehlen.';return}
        & $runCleanSel $sel 'Nur angehaakte Bereiche'
    })
    $fc.BtnCleanRec.Add_Click({
        $sel=@(& $getCleanRows|Where-Object{$_.Available -and $_.Empfohlen -eq 'ja'})
        if($sel.Count -eq 0){$fc.TxtCleanStatus.Text='Keine verfuegbaren empfohlenen Bereiche.';return}
        & $runCleanSel $sel 'Alle verfuegbaren Empfehlungen'
    })
    $fc.BtnCleanAll.Add_Click({
        $sel=@(& $getCleanRows|Where-Object{$_.Available})
        if($sel.Count -eq 0){$fc.TxtCleanStatus.Text='Keine verfuegbaren Bereiche.';return}
        & $runCleanSel $sel 'Alle verfuegbaren Bereiche'
    })
    # ---------- TAB OPTIMIEREN ----------
    $fc.BtnGameBoost.Add_Click({
        $st=Invoke-SysPilotGameBoost -Mode status
        $mode=if($st.Active){'off'}else{'on'}
        $r=Invoke-SysPilotGameBoost -Mode $mode
        $fc.TxtOptStatus.Text=$r.Msg
    })
    $fc.BtnAutoOpt.Add_Click({ Open-PcSuiteTool 'autooptimize' })
    $fc.BtnServices.Add_Click({ Open-PcSuiteTool 'services' })
    $fc.BtnFeatures.Add_Click({ Open-PcSuiteTool 'features' })
    $fc.BtnContextMenu.Add_Click({ Open-PcSuiteTool 'win11ui' })
    $fc.BtnPowerPlan.Add_Click({ try { Open-SysPilotTarget 'powercfg.cpl' } catch {} })
    $fc.BtnChkdsk.Add_Click({
        $wr=[Windows.MessageBox]::Show("chkdsk-Pruefung fuer C: beim naechsten Neustart einplanen?`n`nWindows prueft das Dateisystem automatisch beim Booten.",'PC-Werkstatt','YesNo','Question')
        if($wr -eq 'Yes'){ $r=Invoke-SysPilotChkdskSchedule -Drive 'C:'; $fc.TxtOptStatus.Text=$r.Msg }
    })
    $fc.BtnStartupMgr.Add_Click({ Open-PcSuiteTool 'startup' })

    # ---------- TAB PRIVATSPHAERE ----------
    # Privacy-Erase-Liste (PC-Werkstatt)
    try {
        $targets=@(Get-SysPilotPrivacyEraseTargets)
        $rows=@()
        foreach($t in $targets){
            $rows+=[pscustomobject]@{ An=$true; ID=$t['Id']; Bereich=$t['Label']; Info=[string]$t['Notes']; Row=$t }
        }
        $script:_pcsPrivRows=$rows
        $fc.LstPriv.ItemsSource=$rows
    } catch { $script:_pcsPrivRows=@() }
    $fc.BtnPrivErase.Add_Click({
        [void]$fc.LstPriv.CommitEdit()
        [void]$fc.LstPriv.CommitEdit([Windows.Controls.DataGridEditingUnit]::Row,$true)
        $sel=@($fc.LstPriv.ItemsSource|Where-Object{$_.An})
        if($sel.Count -eq 0){$fc.TxtPrivStatus.Text='Bitte Spuren-Kategorien per Haken auswaehlen.';return}
        $wr=[Windows.MessageBox]::Show("$($sel.Count) Spur-Kategorie(n) loeschen?","PC-Werkstatt",'YesNo','Question')
        if($wr -ne 'Yes'){return}
        $total=0.0;$ti=0;$failed=0;$errors=@()
        foreach($r in $sel){
            $ti++
            $res=Invoke-SysPilotPrivacyEraseItem -Target $r.Row
            $total+=$res.FreedMB
            if(-not $res.Ok){$failed++;$errors += "$($r.Bereich): $($res.Errors -join '; ')"}
            $fc.TxtPrivStatus.Text="[$ti/$($sel.Count)] $($r.Bereich)"
            [System.Windows.Forms.Application]::DoEvents()
        }
        $fc.TxtPrivStatus.Text="Fertig: $([math]::Round($total,1)) MB Spuren entfernt, $failed Kategorie(n) mit Fehlern."
        if($errors.Count -gt 0){[Windows.MessageBox]::Show((($errors|Select-Object -First 8) -join "`n"),'Privacy: Fehler','OK','Warning') | Out-Null}
    })
    $fc.BtnPrivTraces.Add_Click({
        $r=Clear-SysPilotPrivacyTraces
        $fc.TxtPrivStatus.Text=($r -join ' | ')
    })
    $fc.BtnFreeWipe.Add_Click({
        $wr=[Windows.MessageBox]::Show("Freien Speicher auf C: endgueltig ueberschreiben (cipher /w)?`n`nDauert je nach freiem Platz einige Minuten. Es werden nur freie Bloecke ueberschrieben.`n`nWARNUNG: Backups auf demselben Laufwerk werden unlesbar!",'PC-Werkstatt','YesNo','Warning')
        if($wr -ne 'Yes'){return}
        $fc.TxtPrivStatus.Text='Ueberschreibe freien Speicher (kann dauern) ...'
        $job=Start-Job -ScriptBlock { param($root) Set-Location $root; & cipher.exe /w:C:\ 2>&1 | Out-String } -ArgumentList $env:SystemRoot
        $timer=New-Object Windows.Threading.DispatcherTimer
        $timer.Interval=[TimeSpan]::FromSeconds(3)
        $timer.Add_Tick({
            if($job.State -ne 'Running'){
                $timer.Stop()
                $out=Receive-Job $job -ErrorAction SilentlyContinue
                Remove-Job $job -Force -ErrorAction SilentlyContinue
                $fc.TxtPrivStatus.Text="Freier Speicher ueberschrieben. $(if($out -match 'completed|abgeschlossen'){'OK'}else{''})"
            }
        })
        $timer.Start()
        $script:_wipeTimer=$timer;$script:_wipeJob=$job
    })
    $fc.BtnShredder.Add_Click({ try { Show-SysPilotFileShredder } catch { Open-PcSuiteTool 'pcsuite' } })
    $fc.BtnPwGen.Add_Click({ try { Show-SysPilotPasswordGenerator | Out-Null } catch {} })
    $fc.BtnPrivacyFix.Add_Click({ Open-PcSuiteTool 'privacyfix' })

    # ---------- TAB UEBERWACHEN ----------
    $script:_procItems=@()
    $refreshProcs = {
        try {
            $procs=Get-SysPilotProcesses -Top 80 -Sort ram
            $script:_procItems=$procs
            $rows=@($procs|ForEach-Object{[pscustomobject]@{Id=$_.Id;Name=$_.Name;RamMB=$_.RamMB;CPU=$_.CPU;Path=$_.Path}})
            $fc.GridProc.ItemsSource=$rows
            $os=Get-CimInstance Win32_OperatingSystem
            $cpu=(Get-CimInstance Win32_Processor|Select-Object -First 1).LoadPercentage
            $fc.TxtMonStatus.Text="CPU: $cpu% | RAM frei: $([math]::Round($os.FreePhysicalMemory/1MB,1)) GB | $($procs.Count) Prozesse"
            $fc.TxtHwInfo.Text="CPU: $((Get-CimInstance Win32_Processor|Select-Object -First 1).Name)`nRAM: $([math]::Round(((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory)/1GB,1)) GB`
OS: $((Get-CimInstance Win32_OperatingSystem).Caption)"
        } catch { $fc.TxtMonStatus.Text="Fehler: $($_.Exception.Message)" }
    }
    $fc.BtnProcRefresh.Add_Click({ & $refreshProcs })
    $fc.BtnProcKill.Add_Click({
        $sel=$fc.GridProc.SelectedItem; if(-not $sel){return}
        $wr=[Windows.MessageBox]::Show("Prozess '$($sel.Name)' (PID $($sel.Id)) beenden?",'PC-Werkstatt','YesNo','Question')
        if($wr -eq 'Yes'){ try{Stop-SysPilotProcessTree -ProcessId $sel.Id -ErrorAction Stop;$fc.TxtMonStatus.Text="Beendet: $($sel.Name)"}catch{$fc.TxtMonStatus.Text="Fehler: $($_.Exception.Message)"}; & $refreshProcs }
    })
    $fc.BtnProcDetails.Add_Click({
        $sel=$fc.GridProc.SelectedItem; if(-not $sel){return}
        try{ Show-SysPilotProcessDetails -ProcessId $sel.Id }catch{ $fc.TxtMonStatus.Text="Details nicht verfuegbar." }
    })
    # Auto-refresh alle 5s
    $script:_procTimer=New-Object Windows.Threading.DispatcherTimer
    $script:_procTimer.Interval=[TimeSpan]::FromSeconds(5)
    $script:_procTimer.Add_Tick({ & $refreshProcs })
    $script:_procTimer.Start()
    & $refreshProcs

    # ---------- TAB WERKZEUGE ----------
    $fc.BtnBigFiles.Add_Click({ try{Show-SysPilotBigFileWindow}catch{$fc.TxtOptStatus.Text="BigFile-Fehler: $($_.Exception.Message)"} })
    $fc.BtnDupes.Add_Click({ try{Show-SysPilotDuplicateWindow}catch{$fc.TxtOptStatus.Text="Duplikat-Fehler: $($_.Exception.Message)"} })
    $fc.BtnRegBackup.Add_Click({
        $wr=[Windows.MessageBox]::Show("Registry-Backup erstellen?`n`nExportiert HKCU+HKLM CurrentVersion (.reg-Dateien).","PC-Werkstatt",'YesNo','Question')
        if($wr -eq 'Yes'){ $r=Backup-SysPilotRegistryQuick; $fc.TxtOptStatus.Text="Backup: $($r.Count) Dateien -> $($r.Dir)" }
    })
    $fc.BtnRestorePt.Add_Click({
        $wr=[Windows.MessageBox]::Show("Wiederherstellungspunkt erstellen? (braucht Admin)",'PC-Werkstatt','YesNo','Question')
        if($wr -eq 'Yes'){ $r=New-SysPilotRestorePoint; $fc.TxtOptStatus.Text=$r.Msg }
    })
    $fc.BtnRestoreList.Add_Click({
        $rps=@(Get-SysPilotRestorePoints)
        if($rps.Count -eq 0){$fc.TxtOptStatus.Text='Keine Wiederherstellungspunkte gefunden.';return}
        $txt=($rps|ForEach-Object{"$($_.SequenceNumber). $($_.Description) ($($_.CreationTime))"}) -join "`n"
        [Windows.MessageBox]::Show("Letzte $($rps.Count) Wiederherstellungspunkte:`n`n$txt",'PC-Werkstatt','OK','Information')|Out-Null
    })
    $fc.BtnDiskOpt.Add_Click({ try{Show-SysPilotDiskOptimize}catch{Open-PcSuiteTool 'pcsuite'} })
    $fc.BtnRegClean.Add_Click({ try{Show-SysPilotRegistryCleaner}catch{Open-PcSuiteTool 'pcsuite'} })
    $fc.BtnTimeline.Add_Click({ try{Show-SysPilotActivityTimeline}catch{Open-PcSuiteTool 'pcsuite'} })
    $fc.BtnBoot.Add_Click({ try{Show-SysPilotBootAnalysis}catch{Open-PcSuiteTool 'pcsuite'} })
    $fc.BtnCheckup.Add_Click({ try{Show-SysPilotCheckupWindow}catch{Open-PcSuiteTool 'checkup'} })
    $fc.BtnBloat.Add_Click({ Open-PcSuiteTool 'bloat' })
    $fc.BtnHerbert.Add_Click({ try{Show-SysPilotHerbertAssistant -Context 'PC-Werkstatt'}catch{Open-PcSuiteTool 'herbertfull'} })

    # Fenster schliessen -> Timer/Wipe aufraeumen
    $win.Add_Closed({
        try{$script:_procTimer.Stop()}catch{}
        if($script:_wipeTimer){$script:_wipeTimer.Stop()}
        if($script:_wipeJob){Stop-Job $script:_wipeJob -ErrorAction SilentlyContinue;Remove-Job $script:_wipeJob -Force -ErrorAction SilentlyContinue}
        if($script:_bfJob){Stop-Job $script:_bfJob -ErrorAction SilentlyContinue;Remove-Job $script:_bfJob -Force -ErrorAction SilentlyContinue}
        if($script:_dupJob){Stop-Job $script:_dupJob -ErrorAction SilentlyContinue;Remove-Job $script:_dupJob -Force -ErrorAction SilentlyContinue}
    })
    try { Set-SysPilotWindowForeground -Win $win } catch {}
    [void]$win.ShowDialog()
}

function Show-SysPilotPcSuite {
    <# Konsolen-Menue (Fallback ohne GUI). #>
    while ($true) {
        Write-Host ''
        Write-Host '  === PC-WERKSTATT ===' -ForegroundColor Cyan
        Write-Host '  Pruefen, Bereinigen, Optimieren, Privatsphaere, Ueberwachen, Werkzeuge' -ForegroundColor DarkGray
        $items = @(
            @{ Label='System-Check (schnell)'; Color='Green'; Tag='check' }
            @{ Label='Vollstaendiger Checkup'; Color='Green'; Tag='checkup' }
            @{ Label='Bereinigung (Temp, Caches, Spuren)'; Color='Yellow'; Tag='clean' }
            @{ Label='Grosse Dateien finden'; Color='Cyan'; Tag='bigfiles' }
            @{ Label='Duplikate finden'; Color='Cyan'; Tag='dupes' }
            @{ Label='Privatsphaere-Spuren loeschen'; Color='Magenta'; Tag='privacy' }
            @{ Label='Freien Speicher ueberschreiben'; Color='Magenta'; Tag='wipe' }
            @{ Label='Registry-Backup'; Color='Green'; Tag='regbackup' }
            @{ Label='Wiederherstellungspunkt'; Color='Green'; Tag='restorept' }
            @{ Label='Game-Boost an/aus'; Color='Yellow'; Tag='boost' }
            @{ Label='chkdsk-Planung'; Color='Yellow'; Tag='chkdsk' }
            @{ Label='Autostart-Manager'; Color='White'; Tag='startup' }
            @{ Label='Datentraeger-Optimierung'; Color='Cyan'; Tag='diskopt' }
            @{ Label='Registry-Leichen'; Color='Yellow'; Tag='regclean' }
            @{ Label='Boot-Analyse'; Color='Green'; Tag='boot' }
            @{ Label='Aktivitaets-Timeline'; Color='White'; Tag='timeline' }
            @{ Label='Passwort-Generator'; Color='Green'; Tag='pwgen' }
            @{ Label='Datei-vernichten (Shredder)'; Color='Red'; Tag='shred' }
            @{ Label='Zurueck'; Color='DarkGray'; Tag='back' }
        )
        $sel = Show-SysPilotArrowMenu -Items $items -Title 'PC-Werkstatt' -Footer 'Pfeile + Enter, Esc = zurueck'
        if ($null -eq $sel -or $sel -eq 'back') { return }
        switch ($sel) {
            'check'      { Show-SysPilotPcSuiteWindow; return }
            'checkup'    { Show-SysPilotCheckup }
            'clean'      { Show-SysPilotPcSuiteCleanConsole }
            'bigfiles'   { Show-SysPilotBigFileWindow }
            'dupes'      { Show-SysPilotDuplicateWindow }
            'privacy'    { try { Show-SysPilotPrivacyErase } catch { Open-PcSuiteTool 'pcsuite' } }
            'wipe'       {
                if (Confirm-SysPilot "Freien Speicher auf C: ueberschreiben? (cipher /w, dauert)") {
                    $r = Invoke-SysPilotFreeSpaceWipe -Drive 'C:'
                    Write-Host "  $($r.Msg)" -ForegroundColor $(if($r.Ok){'Green'}else{'Red'})
                    Read-SysPilotChoice 'Weiter' | Out-Null
                }
            }
            'regbackup'  {
                $r = Backup-SysPilotRegistryQuick
                Write-Host "  Backup: $($r.Count) Dateien -> $($r.Dir)" -ForegroundColor Green
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            'restorept'  { $r = New-SysPilotRestorePoint; Write-Host "  $($r.Msg)" -ForegroundColor $(if($r.Ok){'Green'}else{'Red'}); Read-SysPilotChoice 'Weiter' | Out-Null }
            'boost'      { $gbst = Invoke-SysPilotGameBoost -Mode status; $nxt = if ($gbst.Active) { 'off' } else { 'on' }; $r = Invoke-SysPilotGameBoost -Mode $nxt; Write-Host "  $($r.Msg)" -ForegroundColor Green; Read-SysPilotChoice 'Weiter' | Out-Null }
            'chkdsk'     {
                $wr = Confirm-SysPilot "chkdsk fuer C: beim naechsten Neustart einplanen?"
                if ($wr) { $r = Invoke-SysPilotChkdskSchedule -Drive 'C:'; Write-Host "  $($r.Msg)" -ForegroundColor Green }
                Read-SysPilotChoice 'Weiter' | Out-Null
            }
            'startup'    { Show-SysPilotStartupManager }
            'diskopt'    { Show-SysPilotDiskOptimize }
            'regclean'   { Show-SysPilotRegistryCleaner }
            'boot'       { Show-SysPilotBootAnalysis }
            'timeline'   { Show-SysPilotActivityTimeline }
            'pwgen'      { Show-SysPilotPasswordGenerator | Out-Null }
            'shred'      { Show-SysPilotFileShredder }
        }
    }
}

# =====================================================================
# SYSTEMPFLEGE-FUNKTIONEN (aus CareCenter.psm1 uebernommen, 0.9.6.7)
# =====================================================================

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
# 4) SYSTEM TUNEUP (WiseCare365-Struktur)
# =====================================================================

function Get-SysPilotPcSuiteTuneupTargets {
    <# System-Tuneup-Kategorien aus WiseCare365: SystemSpeedup, NetworkSpeedup, SSDSpeedup, Systemsecurity.
       Gibt konfigurierbare Optimierungsoptionen zurueck (EIN/AUS). #>
    $targets = @()
    $add = { param($id,$cat,$label,$desc,$opts=@{})
        $script:_tuneTmp += [pscustomobject]@{
            Id=$id; Category=$cat; Label=$label; Description=$desc
            Kind=[string]$opts.Kind; Key=[string]$opts.Key; Value=[string]$opts.Value
            NeedsReboot=[bool]$opts.NeedsReboot; RequiresAdmin=[bool]$opts.RequiresAdmin
            Enabled=[bool]$opts.Enabled; Notes=[string]$opts.Notes
        }
    }
    $script:_tuneTmp = @()
    
    # === SystemSpeedup ===
    & $add 'disable_animations' 'SystemSpeedup' 'Fenster-Animationen deaktivieren' 'Deaktiviert Fenster-Maximierungs-/Minimierungs-Animationen fuer sofortige Reaktion' @{ Kind='registry'; Key='HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects\VisualFXSetting'; Value='2'; RequiresAdmin=$false; Enabled=$true }
    & $add 'icon_cache_expand' 'SystemSpeedup' 'Icon-Cache erweitern' 'Erweitert Icon-Cache fuer schnelleres Desktop-/Ordner-Laden' @{ Kind='registry'; Key='HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Max Cached Icons'; Value='8192'; RequiresAdmin=$true; Enabled=$true }
    & $add 'cpu_prio_active' 'SystemSpeedup' 'CPU-Priorisierung fuer aktive Apps' 'Priorisiert CPU fuer aktive Anwendungen und Spiele' @{ Kind='registry'; Key='HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl\Win32PrioritySeparation'; Value='38'; RequiresAdmin=$true; Enabled=$true }
    & $add 'disable_autoplay' 'SystemSpeedup' 'Autoplay deaktivieren' 'Deaktiviert Laufwerks-Autoplay zur Blockierung von Malware' @{ Kind='registry'; Key='HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer\NoDriveTypeAutoRun'; Value='0xDD'; RequiresAdmin=$false; Enabled=$true }
    & $add 'paging_executive' 'SystemSpeedup' 'Paging Executive' 'Haelt Systemtreiber im RAM fuer schnellere Antwort (benoetigt >1GB RAM)' @{ Kind='registry'; Key='HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\LargeSystemCache'; Value='1'; RequiresAdmin=$true; Enabled=$false; Notes='Benoetigt viel RAM' }
    & $add 'disable_debugger' 'SystemSpeedup' 'Debugger deaktivieren' 'Stoppt Hintergrund-Debugging' @{ Kind='registry'; Key='HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AeDebug\Auto'; Value='0'; RequiresAdmin=$true; Enabled=$true }
    & $add 'disable_error_reporting' 'SystemSpeedup' 'Fehlerberichte deaktivieren' 'Deaktiviert Fehlerberichte nach Abstuerzen' @{ Kind='registry'; Key='HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting\Disabled'; Value='1'; RequiresAdmin=$true; Enabled=$true }
    
    # === NetworkSpeedup ===
    & $add 'network_throttling_disable' 'NetworkSpeedup' 'Netzwerk-Drosselung deaktivieren' 'Entfernt Netzwerk-Geschwindigkeitslimit fuer Multimedia/Gaming' @{ Kind='registry'; Key='HKLM:\SOFTWARE\Policies\Microsoft\Windows\Psched\NetworkThrottlingIndex'; Value='0xFFFFFFFF'; RequiresAdmin=$true; Enabled=$true }
    & $add 'lanman_buf' 'NetworkSpeedup' 'LAN-Buffer erweitern' 'Beschleunigt lokales Netzwerk-Sharing' @{ Kind='registry'; Key='HKLM:\SYSTEM\CurrentControlSet\Services\LanmanServer\Parameters\Size'; Value='3'; RequiresAdmin=$true; Enabled=$true }
    & $add 'dns_optimization' 'NetworkSpeedup' 'DNS-Cache erweitern' 'Erweitert DNS-Cache fuer schnellere Web-Adressen-Aufloesung' @{ Kind='registry'; Key='HKLM:\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters\MaxCacheTtl'; Value='86400'; RequiresAdmin=$true; Enabled=$true }
    & $add 'mtu_auto' 'NetworkSpeedup' 'MTU-Autoerkennung' 'Erkennt optimale Paketgroesse' @{ Kind='action'; RequiresAdmin=$true; Enabled=$true; Notes='Benachrichtigung: Router-Reset erforderlich' }
    
    # === SSDSpeedup ===
    & $add 'disable_hibernate' 'SSDSpeedup' 'Hibernate deaktivieren' 'Deaktiviert Hibernate fuer Speicherplatz und SSD-Lebensdauer (deaktiviert auch Fast Startup)' @{ Kind='registry'; Key='HKLM:\SYSTEM\CurrentControlSet\Control\Power\HibernateEnabled'; Value='0'; RequiresAdmin=$true; Enabled=$false; NeedsReboot=$true }
    & $add 'disable_prefetch' 'SSDSpeedup' 'Prefetch deaktivieren' 'Reduziert Hintergrund-Schreibzugriffe auf SSD' @{ Kind='registry'; Key='HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters\EnablePrefetcher'; Value='0'; RequiresAdmin=$true; Enabled=$true }
    & $add 'disable_superfetch' 'SSDSpeedup' 'Superfetch deaktivieren' 'Minimiert SSD-Aktivitaet' @{ Kind='registry'; Key='HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters\EnableSuperfetch'; Value='0'; RequiresAdmin=$true; Enabled=$true }
    & $add 'enable_trim' 'SSDSpeedup' 'TRIM aktivieren' 'Aktiviert TRIM fuer Spitzen-SSD-Leistung' @{ Kind='registry'; Key='HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem\EnableTrim'; Value='1'; RequiresAdmin=$true; Enabled=$true }
    & $add 'disable_boot_defrag' 'SSDSpeedup' 'Boot-Defrag deaktivieren' 'Stoppt Boot-Time-Defragmentation fuer SSD-Lebensdauer' @{ Kind='registry'; Key='HKLM:\SOFTWARE\Microsoft\Dfrg\BootOptimizeFunction\Enable'; Value='N'; RequiresAdmin=$true; Enabled=$true }
    
    # === Systemsecurity ===
    & $add 'disable_telemetry' 'Systemsecurity' 'Telemetrie deaktivieren' 'Stoppt Senden von Diagnosedaten an Microsoft' @{ Kind='registry'; Key='HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection\AllowTelemetry'; Value='0'; RequiresAdmin=$true; Enabled=$true }
    & $add 'disable_sticky_keys' 'Systemsecurity' 'Sticky-Tasten deaktivieren' 'Deaktiviert Sticky-Keys (Shift 5x druecken)' @{ Kind='registry'; Key='HKCU:\Control Panel\Accessibility\StickyKeys\Flags'; Value='506'; RequiresAdmin=$false; Enabled=$true }
    & $add 'disable_lockscreen_notif' 'Systemsecurity' 'Lockscreen-Benachrichtigungen ausblenden' 'Schuetzt Privatsphaere' @{ Kind='registry'; Key='HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent\DisableWindowsConsumerFeatures'; Value='1'; RequiresAdmin=$true; Enabled=$true }
    & $add 'disable_delivery_optimization' 'Systemsecurity' 'Delivery Optimization deaktivieren' 'Stoppt P2P-Update-Sharing' @{ Kind='registry'; Key='HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization\DODownloadMode'; Value='99'; RequiresAdmin=$true; Enabled=$true }
    & $add 'disable_remote_assistance' 'Systemsecurity' 'Remote Assistance deaktivieren' 'Verhindert unbefugten Zugriff' @{ Kind='registry'; Key='HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance\fAllowToGetHelp'; Value='0'; RequiresAdmin=$true; Enabled=$true }
    
    return @($script:_tuneTmp)
}

function Get-SysPilotPcSuiteTuneupStatus {
    <# Prueft aktuellen Status aller Tuneup-Targets. #>
    $res = @()
    foreach ($t in (Get-SysPilotPcSuiteTuneupTargets)) {
        $current = $false
        $skip = ''
        if ($t.Kind -eq 'registry') {
            if ($t.RequiresAdmin -and -not (Test-SysPilotAdmin)) { $skip = 'Admin noetig' }
            else {
                try {
                    $v = Get-ItemProperty -Path $t.Key -ErrorAction SilentlyContinue
                    if ($v) {
                        $name = ($t.Key -split '\\')[-1]
                        $val = $v.$name
                        if ("$val" -eq "$($t.Value)") { $current = $true }
                    }
                } catch { $skip = 'Registry-Zugriff fehlgeschlagen' }
            }
        }
        $res += [pscustomobject]@{ Target=$t; IsEnabled=$current; SkipReason=$skip }
    }
    return $res
}

function Invoke-SysPilotPcSuiteTuneupApply {
    <# Wendet Tuneup-Optimierungen an (einzeln oder alle). #>
    param([string[]]$TargetIds = @(), [switch]$ApplyAll, [switch]$RestoreDefaults)
    $status = Get-SysPilotPcSuiteTuneupStatus
    $targets = if ($ApplyAll) { $status.Target } else { $status | Where-Object { $TargetIds -contains $_.Target.Id } | Select-Object -ExpandProperty Target }
    $applied = 0; $failed = 0; $skipped = 0
    foreach ($t in $targets) {
        if ($t.Kind -ne 'registry') { $skipped++; continue }
        if ($t.RequiresAdmin -and -not (Test-SysPilotAdmin)) { $skipped++; continue }
        try {
            $name = ($t.Key -split '\\')[-1]
            $val = if ($RestoreDefaults) { Get-ItemProperty -Path $t.Key -ErrorAction SilentlyContinue | ForEach-Object { $_.$name } } else { $t.Value }
            if ($null -eq $val) { $val = $t.Value }
            Set-ItemProperty -Path $t.Key -Name $name -Value $val -Force -ErrorAction Stop
            $applied++
        } catch { $failed++ }
    }
    [pscustomobject]@{ Applied=$applied; Failed=$failed; Skipped=$skipped; NeedsReboot=(Get-SysPilotPcSuiteTuneupTargets | Where-Object { $_.NeedsReboot -and $TargetIds -contains $_.Id }).Count }
}

Export-ModuleMember -Function `
    Get-PcSuiteSizeMB, Get-PcSuiteDriveList, Open-PcSuiteTool, `
    Get-SysPilotPcSuiteCleanTargets, Get-SysPilotPcSuiteCleanAnalysis, `
    Invoke-SysPilotPcSuiteCleanItem, Show-SysPilotPcSuiteCleanConsole, `
    Get-SysPilotBigFiles, Show-SysPilotBigFileWindow, `
    Get-SysPilotDuplicateFiles, Show-SysPilotDuplicateWindow, `
    Invoke-SysPilotFreeSpaceWipe, Clear-SysPilotPrivacyTraces, `
    Get-SysPilotChkdskStatus, Invoke-SysPilotChkdskSchedule, `
    Backup-SysPilotRegistryQuick, Get-SysPilotRestorePoints, New-SysPilotRestorePoint, `
    Invoke-SysPilotGameBoost, Show-SysPilotPcSuiteWindow, Show-SysPilotPcSuite, `
    Get-SysPilotRegistryJunkItems, Backup-SysPilotRegistryJunk, Invoke-SysPilotRegistryClean, `
    Show-SysPilotRegistryCleaner, Invoke-SysPilotFileShred, Show-SysPilotFileShredder, `
    Get-SysPilotPrivacyEraseTargets, Invoke-SysPilotPrivacyEraseItem, Show-SysPilotPrivacyErase, `
    Get-SysPilotVolumeOptimizeInfo, Invoke-SysPilotDiskOptimize, Show-SysPilotDiskOptimize, `
    Show-SysPilotActivityTimeline, Show-SysPilotPasswordGenerator, Show-SysPilotBootAnalysis, `
    Get-SysPilotPcSuiteTuneupTargets, Get-SysPilotPcSuiteTuneupStatus, Invoke-SysPilotPcSuiteTuneupApply
