# SysPilot – verbindliche Arbeitsregeln für alle KI-Modelle

Diese Datei ist vor Änderungen am Projekt zu lesen.

## Arbeitsweise
- **Analyse → Plan → Umsetzung → Korrektur:** Bei jeder Aufgabe zuerst analysieren (Code, Logs, echte Zustände prüfen — nicht raten), dann einen Plan formulieren, umsetzen und bei Fehlschlag gezielt korrigieren; wenn der Ansatz nicht funktioniert, betroffene Teile gezielt umschreiben statt weiter anzupassen. Immer den echten Fehler finden (z.B. HTTP-Body, Statuscodes, Logs), nicht nur Symptome.
- **OneDrive-Documents**: `Documents` ist OneDrive-umgeleitet → immer `[Environment]::GetFolderPath('MyDocuments')`, nie `$env:USERPROFILE\Documents` (verwaister Ordner). Betrifft `SysPilot\Models`, `api keys`, Exporte.
- **GGUF-Modelle**: Verteilung per Hardlink in Ollama/LM Studio/PocketAI/LlamaApp-Ordner + Registrierung (PocketAI `installed-models.json`, LlamaApp `ModelFolders`); llama.cpp-Server via `Start-SysPilotLlamaServer` (Vulkan/CUDA/ROCm Auto-Backend, Port 8390).
- **PATH**: `Repair-SysPilotPath` (Common.psm1) ergänzt fehlende Tool-Pfade im User-PATH automatisch beim Modul-Import; manuell via Provider-Menü `[PATH]`.
- **Kaggle**: `Get-SysPilotKaggleStatus`/`Invoke-SysPilotKaggleKernelPush`/`Show-SysPilotKaggleMenu` (AiAssist) — CLI-Kernels pushen umgeht „Notebook failed"; kernel-metadata.json ohne BOM.
- Bestehende installierte und lokale Version prüfen; sinnvolle Änderungen übernehmen, nichts blind überschreiben.
- Elegante, wartbare und möglichst automatische Lösungen bevorzugen.
- **Automatik vor manuellem Aufwand (verbindlich):** Der User soll nicht mit Einstellungen belastet werden, die SysPilot/Herbert selbst klug regeln kann. Beispiele: Provider-Ketten, Modellwahl, Quota/Rate-Limits (Modell-Rotation + Cooldowns statt Fehlermeldung), Fresser-Maßnahmen (Hintergrund-Lernen), Update-Checks. Nur echte Entscheidungen (Risiko, Kosten, persönliche Daten) bleiben dem User.
- Wichtige, potenziell riskante Schritte bleiben als feste Auswahl mit Rückfrage sichtbar.
- GUI zuerst: Funktionen sollen über die WPF-GUI und Toolbox sauber per Klick erreichbar sein.
- Informative Anzeigen, verständliche Tooltips und Status-/Fehlermeldungen ergänzen.
- KI-/Web-Suche nur anbieten, wenn sie für die konkrete Information sinnvoll ist; keine erfundenen Ergebnisse.
- Nach mehreren zusammenhängenden Änderungen selbst testen (PowerShell-Syntax, Pfade, Startargumente, GUI-relevante Funktionen).
- Keine neue Versionsnummer und kein Release automatisch anbieten oder ausführen, bevor der Benutzer ausdrücklich zustimmt.
- Erst nach erfolgreichem Test eine neue Versionsnummer vorschlagen; Release auf GitHub nur nach expliziter Anweisung.

## Installation und Versionen
- Entwicklungsordner: `C:\Users\haber\SysPilot`.
- Installierte Version: `C:\Program Files\SysPilot`.
- Änderungen der installierten Version prüfen und sinnvoll in die Entwicklung übernehmen.
- `version.txt`, README, ROADMAP, INSTALL, release-notes.md und `.clinerules` synchron halten. Installer und Portable werden von `build.ps1` automatisch mit der Version aus `version.txt` benannt.

## Neue Module und Tools integrieren (verbindliche Vorgehensweise)

Jedes neue Modul / Werkzeug muss **gleichzeitig** in allen drei Oberflächen
erreichtbar sein. Die folgende Reihenfolge ist verbindlich:

### 1. Modul-Datei erstellen
- Datei unter `modules/<Name>.psm1` anlegen
- Alle Funktionen mit `Export-ModuleMember` exportieren
- Modul testen (Syntax-Check, Funktionsaufruf)

### 2. Vollmenü (`SysPilot.ps1`)
- **`Invoke-SysPilotTool`-Switch**: Case für den Key hinzufügen (z.B. `'storage' { Show-SysPilotStorageMenu; return }`)
- **`Show-SysPilotMenu`**: Eintrag im `$items`-Array ergänzen: `@{ Label='...'; Color='White'; Tag='<key>' }`
  - **Key-Konsistenz prüfen**: Jeder `Tag` im Menü braucht einen Case in `Invoke-SysPilotTool` (und umgekehrt nur die im Menü verwendeten).
- **Auswahl per Pfeiltasten**: Menüs nutzen `Show-SysPilotArrowMenu` (Common.psm1) – keine Nummerneingabe. `Read-SysPilotChoice` nur noch für Text-/Parameter-Eingaben und "Weiter mit Enter"-Pausen.

### 3. GUI (`SysPilot-GUI.ps1`)
- **Button** erstellen: `$ctrl.Btn<Name>.Add_Click({ Show-SysPilot<Name>Window })`
- **Tastaturnavigation**: Button in das `$buttons = @(...)`-Array aufnehmen
- **Wrapper-Funktion** `Show-SysPilot<Name>Window` hinzufügen, die aufruft:
  ```
  & (Join-Path $script:GuiRoot 'SysPilot.ps1') -Tool '<key>'
  ```
  **Wichtig:** `Join-Path` verwenden, nicht `Join-Pfad`!
- **XAML-Button** im WPF-Layout definieren (`<Button x:Name="Btn<Name>" ...>`)

### 4. Toolbox (`modules/Toolbox.psm1`)
In `Get-SysPilotToolbox` einen Eintrag hinzufügen:
```
$tools += @{ Category = '<Kategorie>'; Key = '<key>'; Name = '<Anzeigename>'
    Desc = '<Beschreibung>'; NeedsAdmin = $true/$false; Action = { Show-SysPilot<Name>Window; Read-SysPilotChoice 'Weiter' | Out-Null } }
```

### 5. Validierung
- **Syntax-Check** aller betroffenen Dateien:
  ```
  [void][scriptblock]::Create((Get-Content $f -Raw -Encoding UTF8))
  ```
- **Konsistenzprüfung**: Key in `$Tool`-Switch, Menüpunkt, GUI-Button und Toolbox-Eintrag müssen übereinstimmen
- **Funktionsprüfung**: Tool über `-Tool '<key>'` aufrufen und prüfen, ob die richtige Funktion startet

### 6. Installierte Version aktualisieren
Geänderte Dateien nach `C:\Program Files\SysPilot` kopieren:
```
Copy-Item -Path 'C:\Users\haber\SysPilot\<Datei>' -Destination 'C:\Program Files\SysPilot\<Datei>' -Force
```

### Fehlerquellen, die bei früheren Integrationen auftraten
- **`Join-Pfad` statt `Join-Path`**: Nicht existierendes Cmdlet → GUI-Button funktioniert nicht. Immer `Join-Path` verwenden.
- **Fehlender `$Tool`-Case**: Wenn `Show-SysPilot<Name>Window` `SysPilot.ps1 -Tool '<key>'` aufruft, aber der Switch-Case fehlt → Aufruf bewirkt nichts.
- **Encoding-Probleme**: PowerShell-Dateien mit UTF-8 speichern; beim Syntax-Check `-Encoding UTF8` angeben.
- `0.9.4.5` ist die letzte **funktionsreife** Version. Alle Features stehen zur Verfügung.
- version.txt, README, ROADMAP und Release-Notizen immer synchron halten.

## Pfeiler-Fehlerbehandlung (für 0.9.4.5)
| Fehler | Vergangenheits-Ursache | Lokale Lösung |
|--------|----------------------|---------------|
| Nicht-ASCII im String -> Syntax-Fehler | PowerShell unterstützt keine Nicht-ASCII-Module | Alle PS-Dateien ASCII-sicher; Tools/Texte extrahieren |
| $win.Show() vor ShowDialog() -> Crash | Doppeltes Anzeigen | Nur $win.ShowDialog() verwenden |
| $Tool-Case fehlt -> Methode ignoriert | Switch vor Funktion | Case nach Funktionen |
| Read-Host in GUI -> Blockiert UI | Konsole blockiert UI-Thread | InputBox, MessageBox, XAML-Textfelder |
| $args doppelt befüllt -> doppelte Parameter | Doppelter $args += in Start-SysPilotToolFromGui | Einmal befüllen |
| **GUI-Buttons trotz Klick kein Tool starten** | Start-SysPilotToolFromGui hatte kein -FromGui-Switch | -FromGui an alle GUI-Handler weitergeben |
| **Path-Fehler Join-Pfad** | Falsches Cmdlet | Verwende Join-Path (existiert; Join-Pfad ist falsch) |

## Start-SysPilotToolFromGui (0.9.4.5 Fix)
- Neuer [switch]$FromGui Parameter in param-Block
- GUI-Handler: Start-SysPilotToolFromGui -Tool '<key>' -FromGui
- Toolbox-Handler: Start-SysPilotToolFromGui -Tool '<key>' -FromGui -VisibleConsole
- Nicht verwenden: Simultanes $args +=-Füllen

## Aktuelle Version
- **0.9.6.11** ist der aktuelle Stand (DeepAI Code als installierbares KI-Tool + Preisuebersicht/Preis-Tags aller angebotenen KI-Tools inkl. SoftwareCenter-KI-Apps-Katalog).
- **0.9.6.10** war der Stand davor (Herbert-Menue, Installationspruefung, Modell-Abruf/Gratis-Filter/Auto-Sync; Zustand in herbert-models.json).
- **0.9.6.9** war der Stand davor (KI-Tools mit OmniRoute, modules/AiClients.psm1).
- **0.9.6.8** ist der vorherige Stand (WiseCare365-Modul, PcSuite-Erweiterungen, Router-Sync). Vorheriger Stand:
- **0.9.6.7** (Release: **MCP-Haertung**
  — streamable-http-Timeout-Fix via HttpClient+fruehem Abbruch,
  Katalog-Warmup im Hintergrund-Job statt UI-Blockade,
  Registry/Smithery/awesome-Disk-Cache (24h/12h), Katalog-Dedupe
  ~1.935 Server, Kategorie-Filter mit Zehlern,
  `Resolve-SysPilotMcpInstallTarget`-Registry-Fallback fuer
  GitHub-Katalog-Installationen, Tools-Cache 30min; **Chat-Fixes**
  — `-Last 1`-Runspace-Leak-Fix in 3 Polls (Herbert-Fenster,
  Herbert-API, GUI), Timer-Tick try/catch + ScriptStackTrace-
  Logging; **Proaktive Chat-Aktionen** —
  `Get-SysPilotChatActionHints` (~30 Keyword-Regeln DE/EN)
  zeigt Uebernehmen-Buttons SOFORT unter der Nachricht in
  beiden Chat-UIs, System-Prompt fordert AKTION-Marker;
  **GUI-Cleanup** — CareCenter komplett entfernt (BtnCare,
  Toolbox, Menue, Tool-Case), DL-Suche + App-Suche aus der
  Haupt-GUI ins SoftwareCenter (eigene Toolbar-Buttons
  `BtnDlFind`/`BtnAppSearch`); **PC-Werkstatt** —
  WiseCare365-inspirierte 6-Tab-Suite `modules/PcSuite.psm1`,
  Tool-Key `pcsuite` in allen 3 Oberflaechen; **CareCenter
  endgueltig geloescht** — Moduldateien entfernt, 15
  benoetigte Funktionen in PcSuite.psm1 uebernommen,
  siehe „CareCenter: ENDFEUTIG GELOESCHT" unten);
- **PC-Werkstatt (0.9.6.7)** — `modules/PcSuite.psm1`:
  WiseCare365-inspirierte 6-Tab-Suite (Pruefen mit Score, Bereinigen
  mit 27 Zielen + Groessen-Analyse, Optimieren mit Game-Boost/chkdsk,
  Privatsphaere mit Freiraum-Wipe, Ueberwachen mit Live-Prozessen,
  Werkzeuge mit BigFile-Finder + Duplikatsucher + Registry-Backup +
  Wiederherstellungspunkte). Tool-Key `pcsuite` in allen 3 Oberflaechen
  (Menu `-Tool pcsuite`, GUI-Button `BtnPcSuite`, Toolbox-Eintrag).
  WPF-Fenster komplett in Code (3 XAML-Hierarchiestrings).
  **Fallen (verbindlich):** `TrimEnd(':','\\')` crasht PS5.1 →
  `TrimEnd([char[]]@(':','\'))`; XAML: kein `&` unescaped, kein
  `Width`-Attribut auf `<Setter>`, ListView braucht
  `</ListView.View>`-Close-Tag (nicht `</GridView.View>`),
  `View="Details"` als Attribut ist ungueltig → Child-GridView reicht;
  `Get-SysPilotPrivacyEraseTargets` gibt Hashtables → `$t['Id']`
  nicht `$t.Id`. **Systempflege-Funktionen (0.9.6.7)**: die 15
  CareCenter-Funktionen (Registry-Cleaner, File-Shredder,
  Privacy-Erase, Disk-Optimize, Activity-Timeline,
  Passwort-Generator, Boot-Analyse + Helper
  Get/Invoke/Backup-SysPilot*) leben seit der CareCenter-
  Loeschung am Dateiende von PcSuite.psm1 (vor
  Export-ModuleMember) — nicht mehr in CareCenter.psm1.
  Skills-Katalog: `Get-SysPilotSkillsCatalogAll` lädt
  19.999 Skills aus skills.sh-Sitemap (7-Tage-Cache);
  `Get-SysPilotMcpAutoCategory` klassifiziert MCP-Server
  (15 Kategorien) — beides in AiAssist/McpClient.
- **CareCenter: ENDFEUTIG GELOESCHT (0.9.6.7)** —
  `modules/CareCenter.psm1` + `modules/CareCenterWpf.psm1`
  sind geloescht. Alle Einstiegspunkte waren bereits entfernt
  (GUI-Button `BtnCare`, Toolbox-Eintrag, Konsolen-Menuepunkt,
  `-Tool carecenter`-Case). Die 15 noch benoetigten
  Systempflege-Funktionen (Registry-Cleaner, File-Shredder,
  Privacy-Erase, Disk-Optimize, Activity-Timeline,
  Passwort-Generator, Boot-Analyse + Helper) wurden in
  `modules/PcSuite.psm1` uebernommen (Sektion
  „SYSTEMPFLEGE-FUNKTIONEN" vor Export-ModuleMember) — PcSuite
  ist damit der alleinige Systempflege-Ort. Querverweise in
  `Get-SysPilotModuleLinks` (Common.psm1) zeigen jetzt auf
  `pcsuite` statt `carecenter`. PcSuite-Fallbacks
  `Open-PcSuiteTool 'carecenter'` → `'pcsuite'`.
  Grund des Scheiterns: **CareCenter war ein WPF-in-Code-
  Page-Rebuild** (5 Kategorien, ~40 Karten) — die Klick-Handler
  haben nie funktioniert. Siehe „CareCenter-Fallen" unten.
  **CareCenter-Fallen (verbindlich, 0.9.6.7):**
  - **GetNewClosure in Helper-Funktionen ist kaputt:**
    `Add-CcButton` (Helper) rief `.GetNewClosure()` auf — die
    Closure captured den Scope der HELPER-Funktion, nicht den
    der aufrufenden Page-Funktion → alle `$lv`/`$st`-Locals in
    Handlern waren `$null`. Selbst `Get-Variable -Scope 1`-
    Injection half nicht: `& $sb` UND `. $sb` sehen Caller-
    Locals NICHT ueber die Session-State-Grenze (Closure lebt
    in dynamischem Modul). **Regel: GetNewClosure IMMER in
    der Scope aufrufen, die die Variablen besitzt** — bei
    Helper-basiertem UI-Code heisst das: Closures am Call-Site
    erzeugen (`{...}.GetNewClosure()` als Argument), nie im
    Helper. Der PC-Werkstatt-Ansatz (XAML-Hierarchiestringe +
    `$fc`-Hashtable-State) funktioniert, weil er genau das
    macht.
  - WPF-Closures: Variablen die Button-Scriptbloecke nutzen muessen
    VOR dem Add_CcButton-Aufruf existieren (GetNewClosure bindet den
    Scope zum Erstellungszeitpunkt — z.B. `$lv3` vor Buttons).
  - `Registry::HKCR` existiert nicht als PSDrive → Pfade als
    `HKEY_CLASSES_ROOT\...` mit `Registry::`-Praefix aufrufen;
    `(Get-Item "Registry::$p").GetValue('')` fuer Default-Wert.
  - `HKEY_CLASSES_ROOT\*\shell` als Get-ChildItem-Pfad enumeriert
    ZEHNTAUSENDE HKCR-Keys → CareCenter haengt ewig. Nur explizite
    Unterbaeume (Directory/Folder/Drive/AllFilesystemObjects/lnkfile
    etc.) scannen.
  - `-replace 'a','b'` in Hashtables braucht `$(...)`-Klammern
    (Komma parsed sonst als Hashtabellen-Trenner).
  - **Return-Pollution (verbindlich):** PowerShell-Funktionen geben
    ALLE uncaptured Outputs zurueck. Ein WPF-Content-Control zeigt
    bei `Object[]` den Text „Object Array" — Therefore Builder-Outputs
    IMMER mit `| Out-Null` unterdruecken (`Build-CcXPage ... | Out-Null`),
    nie das Roh-Array an `.Content` zuweisen. Gleiches gilt fuer
    Helper wie `Add-CcButton`, die Controls zurueckgeben.
  - Autostart-Deaktivierung: JSON-Store `%LOCALAPPDATA%\SysPilot\
    cc-disabled-startup.json` via Get-CcDisabledStartupStore
    (add/remove/read); Startup-Ordner via `.disabled`-Rename.
    (Beide Mechanismen starben mit CareCenterWpf.psm1 — nur
    dokumentarisch, kein aktiver Code mehr.)
- **0.9.6.6** ist der bisherige Stand (neu: **OneAIAPIKey +
  OpenCode** — KiAction 'oneai-opencode-setup' schreibt
  opencode.json mit 19 Modellen (8 Uncensored), reasoning:false-
  Fix, Key-Seiten-Öffnung; OpenCode im ki-apps-Katalog +
  Post-Install-Setup-Frage; Video-Tipp gepinnt; Provider in
  FreeLLMAPI + OmniRoute eingetragen. Neu: **Windows-Tipps &
  HowTos** — Guide-Topic 'windows' (33 Links: Repair, Treiber,
  Tweaks, DNS/Hosts, Firewall, winget-GUIs, Boot-USB, SSH,
  Cloud-Mounts, Passwort-Tools, Sysinternals), KiAction
  'windows-guides', Herbert-Wissensblock mit Problem->Tool-
  Mapping + SysPilot-Modul-Querverweisen);
- **0.9.6.5** ist der bisherige Stand (neu: **Herbert-Wissen
  TV-Apps** — Cumiland/Rumbland Build+Deploy+Release+Self-
  Update, KiActions tv-apps-status/rumbland-deploy/
  cumiland-deploy);
- **0.9.6.4** ist der bisherige Stand (neu: **Sat/DVB-S2 +
  Starlink**-Thema, EINKAUF/TEST/PREIS/FORUM-Links in
  allen Guide-Themen, KiAction 'sat-guides');
- **0.9.6.3** ist der bisherige Stand (Wissen &
  Anleitungen — Guide-Links-System + Hub in allen 3
  Oberflächen, 13 Themen inkl. camci/retro/r36s/roms,
  Herbert-Wissensblock + 5 KiActions);
- **0.9.6.2** ist der bisherige Stand (Team-Wissen/Discord-Bot
  direkt erreichbar: Hauptmenue + KI-Menue + `-Tool wissen`);
- **0.9.6.1** ist der bisherige Stand (neu: **Discord-Bot-
  Setup-Assistent** — Repo+devcontainer per GitHub-API,
  5-Schritte-Dialog, Codespaces/Discord-Portal Auto-Open,
  Wiki-Embeds + /wissen im Discord);
- **0.9.6.0** ist der aktuelle Stand (Stabilitaets-Release:
  Herbert-Chat-Buttons/alte Chats/UTF-8, Agenten editierbar,
  Auto-Select Act+Plan, Prompt-Import, Download-Abbruch +
  HTML-Schutz + mega.nz, winget-Selbstheilung + DO-Fortschritt,
  Konsole-Klickzonen ConPTY, dunkle Combos);
- **0.9.5.20** ist der bisherige Stand (neu: **Auto-Fix fuer
  alle fehlgeschlagenen Updates** — Checkbox-Queue im
  Failed-Updates-Fenster, Stopp per Abhaken);
- **0.9.5.19** ist der bisherige Stand (neu: **VT-Auto-Check
  bei jedem Download** — Invoke-SysPilotFileDownload zeigt
  [VT] CLEAN/SUSPICIOUS/MALICIOUS in der Konsole, SHA256-Cache);
- **0.9.5.18** ist der bisherige Stand (Fix-Release: **VirusTotal-
  Fenster** — WPF-API-Key-Eingabe, Scans als Hintergrund-Job,
  SoftwareCenter > Mehr + Toolbox; DPAPI-Fix im Job-Kontext);
- **0.9.5.17** ist der bisherige Stand (neu: **MCP-Security**
  — IoC-Sweep + npm-Supply-Chain-Check, **GGUF-Security-Scan**
  — Payload-Overlays + Template-Injection, **VirusTotal-Integration**
  — Hash/Upload/URL-Scan + SmartDownload-Check,
  **Newsletter-Center** — E-Mail->RSS-Bruecken + Abo-Portale +
  LetterFeed-Docker-Setup);
- **0.9.5.16** ist der bisherige Stand (neu: **Herbert-Skins**
  + **Addons** — anpassbares Aussehen, .psm1-Erweiterungen,
  HERBERT-ADDONS.md);
- **0.9.5.15** ist der bisherige Stand (neu: **Herbert-Agenten**
  — Agent-Profile/Manager, pro-Agent-Gedaechtnis, Fusion,
  !/browse Browser-Augen, Lifecycle-Hooks; Open-SysPilotTarget
  Handler-Guards gegen "unbekannte Anwendung");
- **0.9.5.14** ist der bisherige Stand (neu: **Open-SysPilotTarget**
  — explorer-Delegation fuer Shell-Opens unter Admin,
  ~140 Aufrufe; KI-Fehlerzaehler ohne INFO-Rauschen;
  Prompt-Quellen [EXTERN]);
- **0.9.5.13** ist der bisherige Stand (neu: **Android-Flash-
  Assistent** + **Enigma2-Assistent** — KiActions
  `android-flash`/`enigma2`, ROM-/Image-Quellen, Tools,
  Cardsharing-Info inkl. Rechtshinweise; 10 Herbert-
  Wissenseintraege);
- **Guide-Links-System** (`Get-SysPilotGuideLinks` /
  `Show-SysPilotGuideLinks` / `Show-SysPilotAnleitungenMenu`):
  kuratierte Web+PDF-Anleitungen pro Thema (kali, enigma2,
  androidflash, sideload, vibecoding, netzwerk, powershell,
  git, medien, camci, retro, r36s, roms, sat, windows) — gleiches Prinzip
  wie Metasploit-'links'. EINKAUF/TEST/PREIS/FORUM-Links sind
  mit Label-Praefix markiert; idealo nur als /Suche/Preise/
  -URL (Kategorie-IDs veralten).
  wie Metasploit-'links'.
  camci/retro/r36s/roms aus User-Bookmarks + Web-Recherche
  (Stand 2026-12); ROM-Liste bewusst legal-lastig.
  Neue Links NUR in `Get-SysPilotGuideLinks` ergaenzen.
  Herbert: Wissensblock in Get-SysPilotHerbertKnowledge +
  KiActions 'anleitungen'/'retro-guides'/'r36s-guides'/
  'roms-guides'/'camci-guides'/'sat-guides'/'windows-guides'
  (öffnen die Link-Dialoge).
  Verlinkt in SecLab (kalilinks), Enigma2Menu, AndroidFlashMenu,
  MobileSideload + eigener Hub `anleitungen` (3 Oberflaechen).
- **0.9.5.12** ist der bisherige Stand (neu: **Metasploit-
  Manager** — `Show-SysPilotMetasploitMenu` mit Install
  (Win-Installer/Kali-WSL/Docker), msfconsole-Start,
  msfvenom-Generator, handler.rc-Generator, Guides,
  Lab-Ziele, Ethik-Hinweis; KiActions + SecLab);
- **0.9.5.11** ist der bisherige Stand (neu: **Prompt-
  Bibliothek** — `PROMPT-BIBLIOTHEK.md` mit 30 Prompts in
  8 Kategorien aus „Die Claude AI Bibel" Anhang A,
  Menuepunkt `[B]` im Herbert-API-Menue: anzeigen,
  kopieren, als Herbert-Schnellfrage oeffnen);
- **0.9.5.10** ist der bisherige Stand (neu: **npm-
  allowScripts-Auto-Fix** — `Invoke-SysPilotNpmInstallGlobal`
  erkennt blockierte Install-Skripte, merged in user+global
  .npmrc, retrytet; in allen npm-Pfaden);
- **0.9.5.9** ist der bisherige Stand (neu: **Provider-
  Katalog** — Packet AI Token Factory (Free bis 16.12.2026),
  100MillionSeek, CoArena; **TV-Sideload-Katalog** —
  Rumbland + APK-Links v0.1.4; **Miniflux-Setup** —
  GitHub-Codespaces-Menuepunkt mit devcontainer.json +
  docker-compose.yml-Export);
- **0.9.5.8** ist der bisherige Stand (neu: **Herbert-
  Wissensdatenbank** — lokaler Store `%LOCALAPPDATA%\SysPilot\
  herbert-knowledge\` (verified-Flag, Auto-Injection in den
  System-Prompt aller Chat-Pfade), **Team-Sync** via privatem
  GitHub-Repo `knowledge/<login>-<rechner>.json` pro Geraet,
  Beitritts-Assistent `[W] Wissen -> [J]` + Owner-Setup `[O]`
  im Herbert-API-Menue, PAT DPAPI (`KnowledgeRepo`/
  `KnowledgeAuthor`/`KnowledgePat`); **Chats verwalten** —
  `Show-SysPilotHerbertChatsWindow` (Einzellöschung, älter-
  als-X-Tage, alle) + Toolbar-Button in beiden Ansichten;
  **discord-bot/** im Repo (discord.py, /setup pro Guild,
  Auto-Sync-Embeds, /wissen-Suche, self-hostbar); **Fixes** —
  FreeLLMAPI-Token via `/api/auth/desktop-session` (kein
  cmdline-Token mehr), PS5.1-JSON-Array-Falle in
  `Invoke-SysPilotGithubApi` (sha 3er-Konstrukt → 422),
  `$Input`-Automatikvariablen-Falle);
- **0.9.5.7** (Vorversion; neu: **Remote-Kataloge** —
  `catalog/providers.json` (135) + `catalog/apps.json` (223) werden
  live aus dem oeffentlichen GitHub-Repo geladen, TTL-Cache +
  Fallback; Provider/Apps ohne Release pflegbar;
  **Opal-Manager** `Show-SysPilotOpalMenu` im VPN-Menue —
  Tunnel-Status, Config wechseln TCP-first, WLAN-Verwaltung mit
  verifiziertem `wifi.set_config`-Schema; **Cumiland** im
  TV-Sideload-Katalog (Repo public, APK im Release);
  **Spenden-Dialog** bei jedem Start (8s Delay, bleibt bis
  Schliessen, Skip bei Gaming));
- **0.9.5.6** (Vorversion; neu: **VPN-Fleet** —
  ProtonVPN-Free-Gruppe 87600 (9 TCP-Configs, unlimited, kein
  Churn), Notfall-Fleet-Gruppe 93959 (13 oeffentliche
  TCP-Configs von telexy.net/VPNGate, untrusted — nur Notfall),
  neue RPC-Funktionen `ovpn-client.get_group_list /
  get_config_list / set_group / set_config / remove_group`,
  `Get-SysPilotPublicVpnServers` + `Save-SysPilotPublicVpnFleet`
  + `Show-SysPilotPublicVpnFleetMenu` (VPN-Menue > Notfall-Fleet);
  **TV-VPN per ADB** — OpenVPN for Android auf Bravia,
  MediaStore-Import-Intent `application/x-openvpn-profile`
  + `-f 0x1` (FLAG_GRANT_READ_URI_PERMISSION Pflicht);
  **Zubehoer-Shopping** — `Show-SysPilotZubehoerMenu` im
  TV-Setup-Menue (Fernbedienung Air-Mouse/Gyro/Tastatur/BT/Akku,
  USB-Stick, WLAN-Adapter, Opal-Zubehoer/Deals, eigene Suche),
  `Invoke-SysPilotShopResearch` mit verifizierten
  Shop-SUCHlinks (idealo, HardwareSchotte, geizhals, Amazon,
  AliExpress, Temu — keine Deep-Links) + Pflicht-Risiko-Hinweis
  (No-Name vs. Amazon-Dropshipping); **Herbert-Wissen** um
  VPN/Opal/ADB/Shopping ergaenzt);
- **0.9.5.5** (Vorversion; neu: **Herbert-API
  Idle-Lifecycle** — Auto-Stopp nach `ApiIdleMinutes` (Default
  30, ai-assist.json, 0=aus), `-Tool herbertwake` als
  On-Demand-Wecker, Claude-Shortcut enthält Wake-Aufruf;
  **Internet-Diagnose** — `Invoke-SysPilotAiChat` markiert
  Totalausfall mit `INTERNET OFFLINE` wenn
  `Test-SysPilotInternet` offline ist; **VPN-Diagnose** —
  Pre-Flight-Check vor Connect, Post-Connect-IP-Vergleich
  (25s), `Get-SysPilotOpenVpnExpectedCountry` (~60 Profile →
  ISO, warnt bei Exit-IP-Land-Mismatch), Herberts
  `vpn-status`/`vpn-connect` prüfen beides; **VPN-Tuning** —
  `New-SysPilotOpenVpnStableProfile` (tun-mtu 1400, mssfix,
  fragment 1300, DNS 1.1.1.1, persist), Batch-Tuning +
  `-InPlace`-Modus (.orig-Backup) für .ovpn UND WireGuard
  (.conf: MTU 1280 + PersistentKeepalive 25); **TV-Setup** —
  USB-Stick-Recherche via Herbert (`Show-SysPilotTvUsbAdvice`,
  ADB-Modell-Erkennung, nur verifizierte
  idealo/HardwareSchotte/geizhals-Such-URLs, klickbare Links),
  Live-Download-Balken (`Invoke-SysPilotTvDownloadWithProgress`,
  `\r`-Überschreiben), klickbare Retry/Abbruch-Pfeilmenüs,
  WPF-Input für IP/Pairing, `INSUFFICIENT_STORAGE`-Hinweis;
  **UI** — Menü-Selektion `#FF3A3A55`+SemiBold (Farben bleiben),
  Toolbox-Buttons 1:1 Main-GUI-Style, Unapproved-Verb-Warnungen
  unterdrückt); **WICHTIG: PS 5.1 liest .psm1 ohne BOM als
  ANSI → Umlaute in Quelltext = Mojibake, IMMER ASCII-sicher
  schreiben (`Geraet` nicht `Gerät`)**;
- **0.9.5.4** (Vorversion; neu: **Der eine Herbert** —
  Vollbild im GUI-Prozess, persistente Runspaces pro Oberfläche,
  geteilter State über alle Oberflächen; **Herbert-API** mit
  AutoStart, SSE-Status-Streaming, DPAPI-Auth (`D1:`-Format,
  `System.Security.ProtectedData` — `ConvertTo-SecureString`
  scheitert im versteckten Serverprozess) und Auto-Sync in
  externe Tools; **Live-Mitlesen**: Sekunden-Counter,
  Provider-Trail, effektive Route, `reasoning_content`-Anzeige,
  Reasoning-Ranking-Bonus + `[denkt]`-Badge; **Vollbild**
  Feature-Parität: Route-Picker, Plan/Act, Mic/Lausch/Spricht;
  **Provider-Kette**: `ai-provider-failures.json` (15min TTL,
  datei-übergreifend), Health-Tote-Skip, globales Fail-Open,
  413-Payload-Retry mit Kontext-Kürzung, Timeouts 240s,
  adaptive Deckel 180/210s; **Kritische Fixes**: PS-Event-
  Handler verlieren Scope-Zuweisungen → Window-State in
  `$st`-Hashtable, `Show()+return` → `[Dispatcher]::PushFrame`
  (statisch!), Copybar via Read-only-TextBox + Kopieren-Button);
- **0.9.5.3** (Vorversion; neu: **echte Live-Scans** —
  Checkup scannt jetzt über ConcurrentQueue in den
  Output-Stream, weil `$ps.Output` auf dem Runspace-Pfad alles
  bis `EndInvoke` puffert (der "progressive" Drain war wirkungs-
  los); `-Stream` emittiert `Prog`-Marker `Pruefe: X (i/n)` +
  bestimmte Progressbar; Softwarecenter-Scan zeigt Heartbeat
  alle 8s (PM-Jobs liefern Rows prinzipbedingt gebündelt);
  **Update-Scan-Fixes**: `$_`-Scope-Bug in `$uniq` ("Scan fertig:
  0 Updates"), String-Müll-Filter (nur Objekte mit `Id` als Rows);
  **Megastore-Sortierung**: `Update-SysPilotIndexSonstige` lässt
  Keyword-Heuristik vor KI laufen, `Get-SysPilotScoopManifestMap`
  liest echte Beschreibungen aus `~/scoop/buckets` (~4971 Pakete) —
  „Sonstige" 4613 → 0; **`Add-SysPilotAiIndexCategories`** komplett
  umgebaut: ProviderMode-aware (`local`=nur lokal, llama.cpp 8390
  Vulkan/CUDA/ROCm vor Ollama; `auto`=Cloud zuerst/lokal Fallback;
  `cloud`=nur Cloud), Round-Robin ≤12 Provider, toleranter Parser,
  Fail-Streak 3; **llama.cpp**: Backend-Auto Vulkan/CUDA/ROCm/SYCL,
  `[E]` Modell-Empfehlung (`Get-SysPilotLlamaHardwareProfile` +
  `Get-SysPilotLlamaModelSuggestions`, uncensored/abliterated/
  heretic, Vision-markiert), mmproj-Autoerkennung → `--mmproj`;
  **Megastore-Icons** 44px + Monogramm-Fallback; **Spenden-Dialog**
  im GUI-Header (QR: Ko-fi ko-fi.com/Habermann76 einmalig+monatlich
  frei wählbar + Stripe); **SysPilot-Icon** Doppeldecker
  `assets/syspilot.png/.ico` (GUI/Tray/`SetupIconFile`/Portable);
  **Fireflies Talk** `[F]` im Voice-Menü).
- **0.9.5.2** ist der vorherige Stand (Fix-Release: **Herbert-
  Ersteinrichtung** = echtes Live-Installations-Log — schwarze
  Konsole, `PgbInstall`-Progressbar, Schritt-Status + Heartbeat
  „laeuft seit Xs" in `Show-SysPilotHerbertOnboarding`; **Megastore**
  Checkbox-Dock-Fix (`DockPanel.Dock` ist attached property →
  `SetValue(DockPanel::DockProperty,...)` in AppStore.psm1);
  README-Screenshots + Camomile-Tabelle aktualisiert).
- **0.9.5.1** (neu: **KI-Provider-
  Revolution** — Katalog 134 Einträge via OmniRoute-Registry-
  Analyse (~60 Bezahl-Provider OpenAI-kompatibel + Free-Router +
  Keyless Kilo/OVH); **`Get-SysPilotAiRankedModels`** = automatische
  Best-Model-Selection (Kostenklasse/:free/Kontext) +
  Rate-Limit-Modell-Fallback; **Modell-Cooldowns**
  (`ai-model-cooldowns.json`, 15min, 429/Quota);
  **Smart Budget** `Get/Set-SysPilotAiBudgetMode`
  (smart/sparsam/qualitaet/aus) + `MonthlyTokenBudget` global +
  `TokenCapMonthly` pro Provider, gespeist aus `ai-usage.json`
  (Requests+Tokens/Monat); **Modell-Scope** `AllowedModels`
  (Prefix-Match in RankedModels); **Masked-Key** `Key:…wxyz` +
  Reveal-Aktion; **Voice** an/abschaltbar (`VoiceMode`
  off/speak/chat, `VoiceTts` system/provider — ffmpeg-dshow Aufnahme
  → `/audio/transcriptions` → Chat → `/audio/speech` oder
  `System.Speech` offline-DE; `Get-SysPilotAiFfmpeg` hat eigenen
  Fallback ohne Common-Import); **`/audio/speech`**-Endpoint;
  **SysPilot Extension Manager** `extension-manager/` (MV3,
  `chrome.management` — Liste/Suche/Enable-Disable/Remove,
  HTML-Export/-Import, Pfad `%LOCALAPPDATA%\SysPilot\extension-
  manager` wegen Chrome-Ordnerdialog-Falle OneDrive\Documents);
  **Browser-URL-Protokolle** `Register-SysPilotBrowserUrlSchemes`
  (HKCU, chrome://edge://brave://chromium://); **Router-Sync
  Modell-Plan** `Get-SysPilotProviderModelPlan` +
  `Save-SysPilotUsableProvidersArtifact` → `usable-providers.json`
  mit model+models-Fallback-Kette in allen 4 Syncs;
  **Router-Sync Provider-Sichtbarkeit (0.9.6.8-Baustelle)**:
  OmniRoute-custom-nodes (`openai-compatible-chat-syspilot-*`)
  bekommen von OmniRoute selbst KEINE Modelle —
  `Sync-SysPilotOmniRouteModelSeeds` (AiAssist.psm1) seedet
  `syncedAvailableModels` in `~/.omniroute/storage.sqlite`
  direkt via better-sqlite3 (createRequire aus dem
  omniroute-npm-Paket, Script `%LOCALAPPDATA%\SysPilot\
  omniroute-model-seed.mjs`, Payload UTF8-ohne-BOM!);
  Modell-Filter: chat-only, `^code-`, `^auto(:|$)`,
  search/fetch/audio etc. raus. Slug-/Prefix-Aliase in
  `Sync-SysPilotOmniRouteProviders`: `OneAIAPIKey`→Slug
  `syspilot-oneaiapikey`, Prefix `oneaiapi` (sonst
  `syspilot-oneaiapikeykey`) → /v1-IDs `oneaiapi/<modell>`.
  FreeLLMAPI: `display_name` steuert die /v1-ID — Sync setzt
  `<Provider> / <modell>` für alle `syspilot-sync:`-custom-Keys
  (PATCH `/api/models/<id>` `{displayName}`), sonst erscheinen
  Bare-Model-IDs ohne Providerbezug. `/api/keys` kann nach
  vielen Writes eine verschachtelte Antwort liefern →
  Flatten+Retry nötig. OmniRoute `/api/providers/<id>/sync-
  models` ist für externen Zugriff unbrauchbar (401 — nur
  interner Scheduler/CLI-Token).
  **0.9.5.0**: **Task-Manager**
  `ProcessManager.psm1` Key `procs` + Process-Explorer portabel;
  **Pilot Herbert (Flug 667)** = KI-Branding + Programm-Start-
  Watcher (stumm schaltbar via `ChkKiHints`);
  **MCP-Client** `McpClient.psm1` Key `mcp` — Server-Import aus
  windsurf/cline-Configs, stdio+streamableHttp, defaults
  desktop-commander/powershell/github/browseros-neo, MCP-Tool-Calls
  im Chat mit Übernehmen-Buttons; **KI-Apps-Kategorie** –
  57 Tools in `Get-SysPilotUpdateCatalog` (Cat='KI-Apps'): lokale
  LLMs, Desktop-Clients, Agenten/CLI, Exoten (PocketAI Hub,
  Layla=PapaKoftes/Layla, FreeLLMAPI=tashfeenahmed/freellmapi,
  OmniRoute=cheaper-inference/OmniRoute `npm i -g omniroute`,
  freelm=shihabshahrier/freelm pip/npm, MCP Inspector/Desktop/ODR);
  `Find-SysPilotCatalogInstalled` erkennt zusätzlich
  `DetectPaths`/`DetectCmds` (portabel/npm/manuell); Detail-Ansicht
  bietet `NpmPkg`/`PipPkg`-Install-Aktionen (`Invoke-SysPilotCatalog-
  Npm/Pip`, pip via `python -m pip`) und `Note`-Hinweise;
  winget-IDs verifiziert: LMStudio=ElementLabs.LMStudio,
  Gemini=Google.GeminiDesktop, Devin=Codeium.Windsurf(!),
  GPT4All=nomic-ai/gpt4all (kein oeffentliches Repo-Fork);
  Msty/Witsy/Pieces haben KEIN oeffentliches GitHub-Repo → Page-only;
  **`Desc`-Feld**: Kurzbeschreibung aller 59 KI-Apps (Liste + Detail);
  **`WingetSource='msstore'`**: Warnhinweis (nie elevated) +
  Confirm vor Install + `aisearch`-Aktion (Win32/Fork-Suche) —
  Perplexity Desktop existiert NUR als MSIX (Web-Installer nutzt
  auch Store-System), Comet Browser = Win32-Alternative;
  Download-Portale &
  Web-Kataloge in PortableTools.psm1 + SoftwareUpdateCenter.psm1 –
  17 Portale als `[Portal]`-Apps + Update-Center-Liste, Ninite
  vollautomatisierbar (Katalog 160 Apps, `_xsrf`+`apps` POST →
  `/slug/ninite.exe`), `Get-SysPilotWebSourceVersions` mit
  automatisierten Versionen (Ninite/MajorGeeks/Uptodown/FOSSHub)
  + 13 manuellen Portalen, `Get-SysPilotAiPortalHint` = headless
  pollinations.ai-Abfrage (kostenlos, kein Key, kein Web-Zugriff
  → „KI-Angabe"-Label Pflicht), `Start-SysPilotAiSearch` =
  Engine-Auswahl Perplexity/Duck.ai/Gemini/Copilot; Headless-
  Scraping der meisten Portale blockiert: FileHippo/Softonic 412,
  Softpedia/Ghacks/AlternativeTo 403, Deskmodder/PortableApps/
  CHIP/WinFuture JS- oder Timeout → manuell lassen);
  **0.9.5.0-Fixes**: GetNewClosure/$script:-Modul-Falle im Update-
  Center behoben (geteilter State laeuft ueber `$fc`-Hashtable,
  Job-Codes als Closure-Locals), `Invoke-SysPilotMonitoredProcess`
  dekodiert Tool-Output strikte-UTF-8 mit ANSI-Fallback
  (winget-Mojibake `verfÃ¼gbar` weg), Scoop-Bucket-Auto-Fix
  stampft 24h-Drossel nur noch bei nachweislich behobenem WARN +
  hartnaeckiger WARN loest Repo-Reparatur aus, PM-Outdated-Scan
  deckt jetzt zusaetzlich bun + dotnet-Tools ab (NuGet-Flatcontainer),
  SmartDownload-Katalog-Suche durchsucht den lokalen Megastore-Index
  (appindex.json), Megastore-Kategorien: normalisierte Keyword-
  Substring-Heuristik + `Add-SysPilotAiIndexCategories` =
  Herbert-KI-Passage fuer 'Sonstige' mit Cache
  (appindex-aicat.json, inkrementell pro Rebuild);
  **0.9.5.3-Nachtrag**: `Update-SysPilotIndexSonstige` restauriert
  vor der KI echte scoop-Manifest-Beschreibungen
  (`Get-SysPilotScoopManifestMap`, Name = JSON-Dateiname!) und
  laesst die Keyword-Heuristik ueber den Bestandsindex laufen;
  KI-Pool ist ProviderMode-aware ('local' = nur lokal mit
  llama.cpp-Server 8390 (Vulkan/CUDA/ROCm) vor Ollama, 'auto' =
  Cloud zuerst/lokal nur Fallback, 'cloud' = nur Cloud),
  Round-Robin ueber bis zu 12 Provider, toleranter Antwort-Parser,
  Fail-Streak 3 statt Abbruch nach Einzelfehler;
  **0.9.4.9** (UninstallManager.psm1 –
  „CleanSweep" Deinstallations-Center nach REA-Funktionsanalyse von
  IObit Uninstaller; Key `uninstall`; **SoftwareUpdateCenter.psm1 –
  Update/Download-Center, Key `updates`**: winget+Chocolatey-Scan,
  147-App-Katalog in 7 Kategorien, GitHub-Releases, MajorGeeks-Resolver
  (89 Apps), Web-Kataloge; nach Analyse von IObit Software Updater,
  UpdateHub=Nexova (winget-Engine) und Patch My PC Home Updater;
  **PackageManagers.psm1 – Paketmanager-Integration** (Registry über
  14 Manager: WinGet, Chocolatey, Scoop, pip, npm, Bun, .NET Tool,
  PSGallery, Homebrew, APT/DNF/Pacman/Flatpak/Snap via WSL;
  Auto-Erkennung, Outdated-Scan merged in Update-Scan + Auto-Update,
  Suche in ALLEN Managern, Install fehlender Manager inkl.
  WSL-Distro-Einrichtung, `Show-SysPilotWslMenu` mit Live-Distro-
  Picker (`wsl --list --online`, 25 Distros), WSL-Manager
  (Bostrot.WSLManager), `.wslconfig`-GUI-Apps, `Show-SysPilotPm-
  CompanionsMenu` „GUI & Erweiterungen": UniGetUI portabel,
  Chocolatey GUI offiziell, OuiGui Chocolatey Community,
  Chocolatey AppStore Chrome-Ext (gepflegt), Legacy choco-chrome-ext
  (2016, ehrlich gelabelt), PM-Katalog-Links);
  **Update-Robustheit**: `Invoke-SysPilotWingetUpdateAuto` =
  winget → elevated-`--force`-Retry → Chocolatey/Scoop-Fallback
  (nur wenn der Manager das Paket wirklich installiert hat,
  exakter Match gegen gecachte `choco list`/`scoop list`);
  `Show-SysPilotAltManagerInstallMenu` = Remote-Suche in choco/scoop
  wenn winget-Download unmöglich (Katalog-Install + Failed-Retry,
  `-Adopt` für choco-Übernahme bestehender Apps);
  **Auto-Fix-Framework** (Common.psm1 Stamps): Scoop-Bucket-Git-
  Reparatur (packed-refs/tmp_leichen/locks), Self-Updates von
  npm/pip/choco, NuGet-Provider, winget source update — alles
  gedrosselt 24h–30d);
  0.9.4.8 (neu: Runtimes.psm1 – VC++/.NET/.NET
  Framework/AIO-Manager; RootCertificates.psm1 – portable
  UpdateRootCertificates-Tool-Verwaltung; PortableTools.psm1 –
  UniGetUI/Komi-Store/Uptodown-Desktop/WinUtil portable Apps + WinToys
  (App-Typ 'winget': winget install, Start via shell:AppsFolder
  oder EXE-Pfad aus Uninstall-Registry/.lnk; Source-Feld
  'msstore'|'winget'); iTop Easy Desktop, Ferdium (winget);
  Flipboard (nur Web — offizieller Client eingestellt);
  **Ultimate Windows Tweaker 5** (DownloadMode='majorgeeks':
  `Get-SysPilotMajorGeeksAsset` parst Version+Mirror-URL von der
  Detailseite, `Save-SysPilotMajorGeeksFile` lädt ueber
  WebRequestSession — Cookie von getmirror-Seite, dann
  `index.php?ct=files&action=download` → 302 auf files*.majorgeeks.com;
  thewindowsclub.com selbst blockiert per Cloudflare mit 403);
  **Microsoft PC Manager = Type 'storeapp'** (Erkennung+Start via
  Get-StartApps/shell:AppsFolder, `MatchName` für abweichende
  Startmenü-Namen; Installation regionsbeschränkt → öffnet
  Uptodown-Downloadseite; aka.ms-Links abgelaufen, Turnstile);
  **Uptodown Desktop = Type 'installer'** (`Install-SysPilotInstallerApp`:
  `download.uptodown.app/windows-client` liefert aktuellen Installer
  ohne Cloudflare-Block; SHA256-Feld = offizielle Prüfsumme; Inno
  `/VERYSILENT`; Erkennung+Start ueber Uninstall-Registry —
  DisplayIcon/InstallLocation werden getrimmt, weil sie quotiert sind;
  winget-Paket `Uptodown.UptodownClient` ist VERALTET (0.6.0 vs. 1.1.1));
  EXE-Fallback in Find-SysPilotPortableApp sucht bei Bedarf
  rekursiv (UWT entpackt in Versions-Unterordner `UWT 5.2\`);
  PrivacyFix.psm1 – 32 Datenschutz-/Werbe-Tweaks (Eigenname
  „PrivacyGuard", eigene Registry-Engine); PortableApps-Konvention;
  Runtimes jetzt **winget-first** (`Install-SysPilotRuntimeWinget`:
  Microsoft.VCRedist.2015+.x64/.x86, Microsoft.DotNet.DesktopRuntime.8/9/10/11,
  Microsoft.DotNet.Framework.Runtime = .NET FX 4.8.1), lokale Installer und
  offizielle Downloads als Fallback; Exit-Code 1638 = Erfolg; .NET-Framework-
  Installer brauchen `/q` nicht `/S`; Menüs leeren Tastenpuffer via
  `Clear-SysPilotPendingKeys` (Common.psm1); PortableApps-Scan cached
  `Get-StartApps` 20s (`$script:_startAppsCache` in PortableTools.psm1);
  0.9.4.7: WizTree, HardwareCheck, Drivers, SystemRepair, SystemTuning,
  HostsEditor, Win11-UI)
- **Tweak-Studio + Registry-Galerie (0.9.5.0)**: `TweakStudio.psm1`
  (Key `tweakstudio`) = eigener Tweak-Katalog (35 Tweaks, Ops-Engine
  NewKey/SetDefault/SetValue/DeleteValue/DeleteKey + Service-Art),
  Kontextmenue PowerShell/Terminal/Admin unter
  `HKCU\Software\Classes` (kein Admin), .reg-Backup vor jeder
  Aenderung, Favoriten, Status AN/aus/custom.
  `RegGallery.psm1` (Key `reggallery`) = kuratierte .reg-Galerie:
  Parse, 12 Kategorien, Heuristik-Risiko-Score (0-100), `reg export`-
  Backup vor `reg import`, KI-Sicherheitspruefung via Herbert,
  StepGuide-Ersteinrichtung. **Registry-Pfade mit `*` IMMER
  `-LiteralPath`** (sonst enumeriert Test-Path den ganzen
  Classes-Hive). Seed-Dateien in `reggallery/` (UTF-16LE+BOM).
- **KI-Provider-Intel & News (0.9.5.0)**: `Get-SysPilotAiProviderIntel`
  (AiAssist) = kuratierte `Cost`/`Content`-Metadaten pro Anbieter;
  `Invoke-SysPilotAiIntelCurate` = Herbert-KI-Kuration → Overlay
  `%LOCALAPPDATA%\SysPilot\ai-intel-extra.json` (Vorrang vor 'unbekannt');
  `Get-SysPilotAiNewsDigest` = News-Quellen Reddit/HN/HF-Blog/arXiv mit
  6h-Cache, `Get-SysPilotAiYoutubeSearch` via yt-dlp,
  `Show-SysPilotAiNewsItem` (öffnen/YouTube/KI-Summary),
  `Show-SysPilotAiNewsIntelMenu` = `[N]` im Provider-Menü (>120h `*`-Hinweis).
- **RSS/Miniflux-Clients (0.9.5.0)**: `Get-SysPilotRssMobileClients` =
  14 kuratierte Reader (Capy/FluxNews/Fleuron/FeedMe/ReadYou/Miniflutt,
  NetNewsWire/Unread/Reeder, Fluent Reader/RSS Guard) mit Store-Search-URLs;
  `Show-SysPilotRssClientSetup` = geführtes Setup (URL aus Config,
  Plattformen, API-Hinweise Fever/Google-Reader), `Show-SysPilotQrCode`
  (api.qrserver.com), `Show-SysPilotAdbRssAssist` (adb + market://search-
  Intents). Aufruf: `[C]` im Miniflux-Setup, `[Clients]` im RSS-Feeds-Menü,
  KiAction `rss-clients`.
- **TV-Setup (0.9.5.0)**: `Show-SysPilotTvSetup` (AiAssist) = Android-TV/
  Fire-TV-Assistent: ADB (`Connect-SysPilotTvAdb`: IP→5555, Android-TV-
  Pairing), Debloat via `pm disable-user` (reversibel, Backups in
  `%LOCALAPPDATA%\SysPilot\tv-debloat`), APK-Sideload (`Install-SysPilotTvApk`),
  App-Katalog (KodiRoll, VYPN, SquiffNet, StreamFlix, OTT, Downloader,
  FlixVision+Warnung, TechDoctorUK/DocSquiffy/XMedia), Launcher,
  Fire-TV-Downloader-Codes. KiSetupWizard + KiAction `tv-setup`.
  SoftwareCenter Media-Center: KodiRoll Build + VYPN.
- **Security-Lab (0.9.5.0)**: `Show-SysPilotSecLabSetup` (AiAssist) =
  geführtes Security-Lab: Kali Linux in WSL (`Install-SysPilotWslDistroByName
  'kali-linux'`, Start via `wsl -d kali-linux`/Windows-Terminal), unzensierte
  Modelle via `Show-SysPilotAiModelFinder` (HF-Presets abliterated/heretic/
  uncensored/dolphin), 5-Schritte-Einfuehrung + Rechtshinweise (§202a/b,
  §303a/b, NIS2 — nur eigene Systeme). KiAction `seclab`.
- **Bordansagen stumm schaltbar**: `Get/Set-SysPilotHerbertAnnouncementsEnabled`
  (Default = ProcessHints), GUI `ChkKiAnn`, Konsole `kiannouncements`.
- Alle GUI-Tools im Vollmenü, in der WPF-GUI und in der Toolbox
- **Installierte Version IMMER synchron halten**: nach Änderungen
  `powershell -File _sync_installed.ps1` elevated ausführen
  (`Start-Process powershell -Verb RunAs -ArgumentList ... -Wait`),
  danach `_sync_check.ps1` (Hash-Vergleich). Program Files braucht Admin.

## Fehlerquellen & Arbeitsweise (Stand 0.9.4.7)

### 0.9.4.7-Falle: KI-generierte Module können komplett unbrauchbar sein
- `HardwareCheck.psm1` und `Drivers.psm1` wurden von Cline mit massiven Syntaxfehlern
  geliefert (unmatched try/catch, `[datetime]::Parse(...) -ErrorAction`, `};` in
  switch-Case, `foreach ($g in $g)`-Shadowing, `$(if...)`-Subexpressions).
  `Import-Module` schlägt fehl → Funktionen fehlen → Menüs zeigen „Unbekanntes
  Werkzeug". **Immer Parser-Check + Modul-Import-Test + Funktions-Smoketest
  durchführen, bevor gebaut wird.**
- `pnputil /enum-drivers` hat kein `/fo csv` und lokalisierte Ausgabe → Inventar
  lieber über `Win32_PnPSignedDriver` (Version/Datum/Hersteller).
- `Win32_PnPSignedDriver`/Inventar braucht **Administratorrechte**, sonst leer.
- `Get-PSDrive`-Size kann ohne Admin 0 liefern → `Win32_LogicalDisk` verwenden.
- `Win32_NetworkAdapter.NetConnectionStatus`: 2 = connected (nicht 1!).
- `LastBootUpTime` ist CIM-Datum → `[Management.ManagementDateTimeConverter]::ToDateTime()`.
- WizTree-Download: offizielle Installer-URL dynamisch von
  `https://diskanalyzer.com/download` auflösen (Pattern `files/wiztree_X_YY_setup.exe`).

### Treiber-Quellen (SDI-Analyse, 0.9.4.7)
- SDI (Snappy Driver Installer, SamLab) wurde per REA/Strings analysiert:
  DriverPacks = proprietäre .7z-Repack-Archive, Download via integrierter
  libtorrent-Instanz + HTTP-Updates von sdi.com.ru-Torrents. **Nicht
  nachgebaut** (Lizenz/Quellen unklar). Ghidra-Vollanalyse (`binary_overview`)
  lief in REA-Timeout – PE-Imports/Strings genügten für die Bewertung.
- Stattdessen legitime Quellen in `modules/Drivers.psm1`:
  `Get-SysPilotWUDriverUpdates`/`Install-SysPilotWUDriverUpdate`
  (Windows-Update-COM-API, `Type='Driver'`),
  `Find-SysPilotCatalogDrivers` (MS Update Catalog per Hardware-ID,
  Katalog listet gleiche Treiber in Sprachvarianten → Dedupe nach
  Titel+Version), `Get-SysPilotDeviceHardwareIds`
  (`Get-PnpDeviceProperty DEVPKEY_Device_HardwareIds`),
  `Get-SysPilotSdiExe` (erkennt SDI-Installation, Desktop liegt oft unter
  `OneDrive\Desktop`, nicht `Desktop` → `[Environment]::GetFolderPath`).
- Katalog-Download selbst läuft bewusst über den Browser (Katalog-Mechanismus
  mit dynamischen Tokens) – keine Fake-Automatik.
- SDI-Installation: `Get-SysPilotSdiLatestRelease` parst `sdi-tool.org/download`
  nach `SDI_R<n>.7z|zip` (Link `DriverOff.net/sdi/SDI_R<n>.7z`, Versionslabel
  `x.y.z (R<n>)`); `Install-SysPilotSdiLatest` lädt, entpackt per 7-Zip
  (`Get-SysPilot7ZipExe`, Fallback tar) nach `%LOCALAPPDATA%\Programs\SDI`
  (alte Installation → `.old-<ts>`). SDI ist portabel → kein Inno-Installer;
  SDI Full nur per Torrent → nicht anbieten. 7z-Inhalt ist das komplette
  Paket (drivers/, indexes/, tools/, SDI*_drv.exe).

### DriversCloud-Analyse (0.9.4.7)
- `DriversCloud.exe` = Tauri/Rust-Client; Treiber-API unter
  `driverscloud.com/api/` (JWT-Auth, `RecevoirConfigurationApiCrypte`,
  DCCrypt.dll, Kernel-Treiber `DriversCloud_amd64.sys`, WebSocket-Kanal).
  Proprietär + verschlüsselt → **nicht nachgebaut** (gleiche Kategorie wie
  Driver-Booster-API). Ghidra-Timeout wie bei SDI → PE-Imports/Strings
  reichten.
- Stattdessen `Find-SysPilotDriversCloudManufacturer` (Drivers.psm1):
  parst `driverscloud.com/en/drivers` (manufacturer/<id>/<slug>), Alias-
  Tabelle + Token-Overlap; **Slug-Match exakt bevorzugen** ("intel" darf
  nicht „intellon" treffen). Öffnet Herstellerseite im Browser.
- REA: `search_strings`/`list_strings` brauchen geöffnetes Target
  (`open_binary`); `document` = Pfad. Ghidra-Import timeoutet bei >5 MB
  oft → lokale String-Extraktion per PowerShell genügt für URLs/APIs.

### Hosts-Editor + Autostart-Sicherung (Optimizer-Analyse, 0.9.4.7)
- `Optimizer_16.7.exe` (deadmoon) = .NET-App; Strings zeigen Cleaner,
  DNS, Hosts-Editor, Startup-Manager, Dienst-Tweaks — keine proprietäre
  API. Nützliche Lücken in SysPilot geschlossen:
  `modules/HostsEditor.psm1` (Key `hosts`) + `Backup-SysPilotStartup`/
  `Restore-SysPilotStartup` in Startup.psm1 (Menü-Pseudo-Einträge
  BACKUP/RESTORE; `Show-SysPilotArrowMenu` gibt den **Tag** zurück,
  nicht das Hashtable-Item — Tag-Vergleiche nutzen!).
- `Get-SysPilotBackupDir` liegt in Common.psm1 (jedes Modul braucht
  eigenen `$script:SysPilotRoot` oder die Funktion aus Common).

### Windows Repair + Simple System Tweaker (0.9.4.7)
- `Repair_Windows.exe` (Tweaking.com 4.14): Funktionsliste komplett in
  `repairs_info/*.txt` + `repairs_presets/*.ini` lesbar (kein RE noetig).
  Nachgebaut als `modules/SystemRepair.psm1` (Key `sysrepair`, 11
  Reparaturen). NICHT nachgebaut: COM-Unmarshaller, MDAC/Jet, CD/DVD,
  Safe-Mode-Fix, Permissions-Reset (zu riskant ohne PRuefung).
- `Simple_System_Tweaker.exe` (Tweaking.com 2.2, VB6): Klassische
  Registry-Tweaks → `modules/SystemTuning.psm1` (Key `systune`, 9 Tweaks).
- **netsh-Ausgaben sind lokalisiert** (deutsche Windows: „Autom.
  Abstimmungsgrad..."!) → TCP-Settings IMMER via `Get/Set-NetTCPSetting`
  (`AutoTuningLevelLocal`, `Timestamps`), nie per netsh-Text parsen.
- PowerShell-String-Falle: `"$ext:"` in double-quotes = Variablenverweis
  mit Doppelpunkt → `${ext}:` schreiben.
- **PortableApps-Konvention (0.9.4.8)**: NIEMALS hartcodierte Pfade wie
  `C:\Users\haber\...` oder `$env:LOCALAPPDATA\Programs` für portable
  Tools verwenden. `Get-SysPilotPortableAppsDir` (Common.psm1) löst das
  Benutzer-PortableApps-Verzeichnis auf (OneDrive-Desktop falls
  umgeleitet), `Get-SysPilotLocalSearchDirs` = Downloads + PortableApps
  für Installer-Suchen. Portable Tools (SDI, LibreHardwareMonitor,
  Runtime-Installer) gehören dorthin; Erkennungs-Pfade müssen den Helper
  nutzen.
- Win11-UI-Funktionen in SystemTuning.psm1: `Reset-SysPilotWin11Taskbar`
  (HKCU Taskbar-Keys + Explorer-Neustart), `Set-SysPilotContextMenuMode`
  (klassisch = CLSID `{86ca1aa0-…}` InprocServer32 anlegen, Win11 =
  löschen), `Add/Remove-SysPilotAdminContextMenus` (HKCU\Classes
  Directory\Background|Directory|Drive|Folder\shell\TerminalAdmin +
  SystemFileAssociations\.ps1\shell\PSAdmin — `%V` für Background,
  `%1` sonst; wt.exe für Terminal). Alles HKCU → kein Admin nötig;
  neue Win11-Menü zeigt Background-Verben direkt, Ordner/Datei-Verben
  ggf. unter „Weitere anzeigen".

### Bewährte Methoden (verbindlich für alle neuen Features)
- **Erfolgreiche Methoden dokumentieren (verbindlich, 0.9.6.7):**
  Jede Methode/Technik, die im Projekt **nachweislich funktioniert**
  (verifiziert durch Test oder reale Nutzung — z.B. Docx-via-ZipArchive,
  headless-Edge-PDF, CRX-Extraktion, Cursor-Pagination-API, Windows-API-
  Tricks, ConPTY-Fixes), MUSS als Regel in **AGENTS.md** (detailliert,
  mit Datei/Funktion) UND in **.clinerules** (kurz, verbindlich)
  vermerkt werden — inklusive der Fallen, die dabei aufgetreten sind.
  Ziel: Wissen überlebensfähig machen, damit KI-Modelle dieselben
  erprobten Wege nehmen statt sie neu zu erraten. Gleiches gilt für
  als falsch erkannte Ansätze („NIEMALS X"-Regeln).
- **GUI-Toolbox-Buttons**: `Get-SysPilotToolbox` (Toolbox.psm1) ist die
  EINZIGE Quelle für GUI-Toolbox-Buttons — `SysPilot-GUI.ps1` generiert
  sie automatisch nach Kategorie. Ein neuer Toolbox-Eintrag mit `Key`
  erzeugt den Button; der Key MUSS einen Case in `Invoke-SysPilotTool`
  haben (GUI startet `SysPilot.ps1 -Tool '<key>'` in einer eigenen
  Konsole). `Action`-Scriptblock = Fallback für die Konsolen-Toolbox.
- **Pfeiltasten-Menüs**: Jedes Auswahlmenü (Hauptmenü, Tool-Untermenüs,
  Kategorie-Wahl) nutzt `Show-SysPilotArrowMenu`. `Tag` ist der Rückgabe-
  wert — Vergleiche auf Tag-Ebene, nicht auf Item-Ebene. `Esc`/`$null` =
  zurück/zur. Kein `Read-Host` für Menüs.
- **Freie Texteingaben (0.9.5.0, verbindlich)**: NIEMALS `Read-SysPilotChoice`
  für freie Texteingaben (Namen, URLs, IPs, Keys, Pfade, Suchbegriffe) —
  immer `Read-SysPilotInput` (Common.psm1) verwenden: öffnet einen
  WPF-Dialog (Rechtsklick = Einfügen, Enter = OK, Esc = Abbruch,
  `-Default`, `-Multiline`, `-BrowseFile`, `-BrowseFolder`), fällt bei
  nicht-verfügbarem WPF automatisch auf Read-Host zurück. Rückgabe:
  String ('' bei leerem OK) oder `$null` bei Abbruch — für
  `if (-not $x)`-Prüfungen kompatibel. Einfache ja/nein-Fragen und
  Menü-Auswahlen bleiben `Confirm-SysPilot`/`Show-SysPilotArrowMenu`.
  Komplexere Verwaltungs-UI gehört in WPF-Fenster **im Modul**
  (Beispiel: `Show-SysPilotAiProvidersWindow`/`...EditDialog`/
  `...SuggestionsWindow` in AiAssist.psm1, `-Owner`-Parameter optional,
  `Add-Type -AssemblyName PresentationFramework,...` am Funktionsanfang,
  Console-Fallback vorsehen).
- **KI-Kuration wo moeglich (verbindlich)**: Metadaten, Klassifizierungen
  und Anreicherungen, die sich aendern (Provider-Kosten, Inhaltsfilter,
  Kategorien, Beschreibungen, Sortierungen) NICHT rein hardcoden — das
  Muster **kuratierte Basis-Tabelle + Herbert-KI-Overlay** verwenden:
  Vorbild `Get-SysPilotAiProviderIntel` (Basis) + `Invoke-SysPilotAiIntelCurate`
  → `ai-intel-extra.json` (Overlay mit Vorrang vor 'unbekannt'); ebenso
  `Add-SysPilotAiIndexCategories` + `appindex-aicat.json`-Cache im
  Megastore. KI-Antworten IMMER validieren (JSON-Array-Regex,
  Schema-Check, nur bekannte Enum-Werte) und bei Fehlschlag auf die
  heuristische Basis zurueckfallen — ein KI-Ausfall darf nie
  Datenverlust, leere Ergebnisse oder ungueltige Kategorien erzeugen.
  Modell-Level-Hinweise (unzensiert/abliterated/heretic) via
  `Get-SysPilotModelContentHint` — Keyword-Heuristik, keine Garantie.
- **Erfolgreiche Methoden (verbindlich, ab 0.9.5.3)**:
  (1) **Progressives Scan-Streaming**: `$ps.Output` auf dem
  `[powershell]::Create()`-Runspace-Pfad puffert ALLE Objekte bis
  `EndInvoke()` — ein Drain darueber ist wirkungslos. Drain IMMER
  ueber `ConcurrentQueue` (Vorbild: Checkup-Scan, `Prog`-Marker
  `Pruefe: <Name> (i/n)` vor jedem Schritt, GUI filtert per `Prog`).
  (2) **Batch-KI-Klassifizierung** (Megastore-Muster, erfolgreich
  6137 Apps in ~20 Min): Round-Robin ueber ALLE Provider — erster
  Erfolg pro Batch gewinnt, dann rotiert weiter; Parser TOLERANT
  (Markdown, `**`, Kategorie-Namen — nicht nur `n|token`); Abbruch
  erst nach 3er-Fail-Streak, nie bei Einzel-Timeout; lokales Modell
  nur wenn ProviderMode='local' (sonst Cloud zuerst, lokal nur
  Fallback); groesste Modell-Pin ≤9B fuer lokale Batches; Ergebnis
  in Cache (`appindex-aicat.json`) — Rebuilds fragen nur NEUE Namen.
  (3) **Echtdaten vor KI**: `Get-SysPilotScoopManifestMap` liest echte
  Beschreibungen aus scoop-Bucket-Manifests — 'Scoop (extras)'-
  Placeholder sind fuer Heuristik+KI nutzlos.
  (4) **Update-Scan**: Zeilen ohne `.Id` sind String-Muell — als
  Rows filtern; `$_`-Scope in innerer Where-Object-Klausel auf die
  aussere Variable verlieren (Id-Key vorher in Variable).
- **Selbsttaetige intelligente Automatik (verbindlich, Design-Prinzip)**:
  Wo immer sinnvoll, soll SysPilot Schritte von selbst erkennen und
  ausfuehren, statt den User zum manuellen Klick/Datei-Start zu
  zwingen — z.B. Update-Manager (ein Klick = Programme + SysPilot-
  Selbstupdate + Auto-Neustart), Auto-Fix-Stamps, Heartbeats bei
  Langlaeufern, Cache statt Wiederholung. Faustregel: Wenn ein
  Schritt zu 100% vorhersehbar und risikoarm ist, automatisch
  laufen lassen und das Ergebnis nur berichten; riskante Schritte
  (Loeschen, Registry, Services, Broadcasts) bleiben mit Bestaetigung
  sichtbar. Authentifizierungsdaten, UAC-Pflicht und echte
  Entscheidungen des Users sind die einzigen legitimen Grenzen.
- **GetNewClosure + `$script:` in Modulen = FALLE (0.9.5.0, verbindlich):**
  In **Modul-Context** sehen `.GetNewClosure()`-Scriptblöcke (WPF-Click-
  Handler, Timer-Ticks) die Modul-`$script:`-Variablen **nicht** — der
  Closure bekommt einen eigenen, leeren Script-Scope. Geteilter State
  (Job-Code-Strings, Queues, Busy-Flags, Listen) MUSS über ein lokales
  **Hashtable** laufen, das per Referenz in allen Closures geteilt wird
  (Pattern: `$fc = @{ Control=...; ucState=... }`, Zugriff `$fc.ucX`).
  Reine Funktions-/Plain-Scriptblock-Aufrufe (`& $helper` ohne
  GetNewClosure) sehen Modul-`$script:` dagegen korrekt. Der Fehler ist
  tückisch: `BeginInvoke` liefert ok, aber `AddScript('')`/leere Variablen
  produzieren **null** Output ohne jede Exception. Debuggen: suspect
  Scope zuerst prüfen (Mini-Modul-Test), nicht den Runspace.
- **Native-Tool-Output-Encoding (verbindlich für Downloads/Treiber/etc.):**
  `Invoke-SysPilotMonitoredProcess` (Common.psm1) leitet Tool-Output in
  eine Temp-Datei um und dekodiert sie jetzt **strikt-UTF-8 mit
  ANSI-Fallback** (`[Text.UTF8Encoding]::new($false,$true)`, bei
  DecoderFallback auf `[Text.Encoding]::Default`). Grund: winget
  emittiert UTF-8, aeltere Konsolen-Tools (choco/scoop/installer)
  ANSI/OEM — `Get-Content` ohne `-Encoding` las BOM-lose Dateien als
  ANSI → Mojibake (`verfügbar` → `verfÃ¼gbar`). Dieselbe Falle gilt für
  JEDE Stellen, die Native-Output aus Dateien/Streams lesen
  (Treiber-Tools, Download-Checks, `Read-SysPilotFileTailLine`).
- **Guided-Setup-Pattern (verbindlich für Installations-/Einrichtungs-
  Features, 0.9.5.0):** Neue Setup-/Installations-Flows (Server,
  Cloud, Self-Host, externe Dienste) müssen diesem Dreiklang folgen:
  1. **Maximal automatisch:** SysPilot führt alle technisch möglichen
     Schritte selbst aus (Downloads, Configs, Services, Diagnosen) —
     nur dort fragen, wo es wirklich nötig ist (Rechte, Accounts,
     Browser-Logins, kostenpflichtige Aktionen).
  2. **Doctor-Funktion:** ein Diagnose-Menüpunkt, der Zustand prüft
     (Daemon/Container/Port/Service/Config) und **Ein-Klick-Fixes**
     per Confirm anbietet — Muster: `Show-SysPilotMinifluxDoctor`.
  3. **ADHS-Howto für User-Aktionen:** Was der User tun muss, läuft
     über `Show-SysPilotStepGuide` (Common.psm1) — EIN Schritt
     gleichzeitig, `Enter`=weiter, `u`=URL öffnen, `v`=YouTube-Suche
     (`Yt`-Feld pro Schritt), `z`=Abbruch. Nie mehrschichtige
     Anleitungs-Wände oder Nummernlisten ohne Interaktion.
  Referenz-Implementierung: Miniflux-Setup in `AiAssist.psm1`
  (`Show-SysPilotMinifluxSetup` + `...Doctor` + `...OracleGuide` +
  `Show-SysPilotCfNamedTunnel`).
- **Miniflux lokal via Docker (getestet 2026)**: `Show-SysPilotMinifluxSetup`
  Tag `'docker'` legt Stack in `%LOCALAPPDATA%\SysPilot\miniflux`
  an (postgres:17-alpine + miniflux/miniflux:2.3.5, Healthchecks,
  `depends_on: service_healthy`, Access via `http://localhost:<port>`,
  Login admin + Passwort in `ZUGANG.txt`). **Auto-Port-Fallback:**
  Setup probe't localhost:8080 — antwortet dort ein Fremd-Service
  (kein Miniflux-OK), wird `8081:8080` geschrieben; Quick-Tunnel,
  Doctor und Tailscale-Funnel lesen den Port aus der Compose-Date.
  API: Basic-Auth, POST `/v1/feeds` (PUT→405). Docker-Desktop-NAT +
  Hotspot ⇒ Feed-Adds können 500er (Fetcher-Timeouts) werfen —
  Retry hilft, Netzwerk-Sache. **Feste URL:** `Show-SysPilotTailscaleFunnel`
  (KiAction `ts-funnel`, Menü-Tag `tsfunnel`) = Tailscale Funnel
  `https://<pc>.<tailnet>.ts.net` — KOSTENLOS, kein Domain nötig,
  funktioniert hinter NAT/Hotspot, Service überlebt Reboot.
  Cloudflare named tunnel braucht Zone (Domain) — ohne Domain
  nur Quick-Tunnel mit Zufalls-URL. no-ip/ddns braucht Port-Forwarding
  → am Mobilfunk-Hotspot nutzlos. **Reddit hat anonyme `.rss`-
  Endpoints eingestellt (404/429)** — `Get-SysPilotRssFeedSuggestions`
  markiert Reddit- + GOG-Feeds automatisch `HtmlOnly`,
  `Export-SysPilotRssOpml` filtert sie raus (bleiben als HTML-Links
  im Menü).
- **Maussteuerung in Konsolen-Menüs (0.9.4.8)**: `Show-SysPilotArrowMenu`
  und `Show-SysPilotMultiSelectMenu` lesen Eingaben über
  `Read-SysPilotMenuEvent` (Common.psm1) statt `ReadKey` — das puffert
  Tastatur- UND Maus-Events aus `ReadConsoleInput` (P/Invoke
  `SysPilotConsoleInput`, ENABLE_MOUSE_INPUT). **Wichtig:**
  `ReadConsoleInput` liefert bis zu 32 Records pro Call — ALLE müssen
  in `$script:_menuEventQueue` (`System.Collections.Queue`) gepuffert
  werden (`ConvertTo-SysPilotMenuEventRecord`); nur das erste Event
  zurückzugeben verschluckt den Rest (Pfeiltasten/Klicks gingen in
  echten Tests „manchmal" verloren). Move-Events bei voller Queue
  (>100) verwerfen. Queue wird in `Clear-SysPilotConsoleInputBuffer`
  geleert. Linksklick = auswählen
  (Single) / Haken umschalten (Multi), Mausrad = blättern, Hover =
  Markierung (nur bei Zeilenwechsel wird neu gezeichnet, `$needDraw`).
  Eintragsposition wird live via `CursorPosition.Y` als `$itemStartRow`
  erfasst (deckt umbrochene/laengere Titel ab).
  `WaitForSingleObject`-Timeout als `[uint32]::MaxValue` übergeben
  (0xFFFFFFFF wird von PS als -1 geparst → uint32-Konvertierungsfehler).
  **`CursorPosition` ist `Coordinates` mit NUR `.X`/`.Y` — `.Top`
  gibt $null** (Maus-Klicks landen dann auf keiner Zeile).
  Modus wird im `finally` via `Restore-SysPilotConsoleInput` restauriert
  (sonst bleibt QuickEdit-Markierung in conhost deaktiviert). Ohne echte
  Konsole (ISE, Remoting, Pipes) liefert `Initialize-` `$false` →
  Fallback auf `ReadKey` = Tastatur-only. Nie `ReadKey` UND
  `ReadConsoleInput` parallel mischen — die Menüs nutzen ausschließlich
  `Read-SysPilotMenuEvent`.
- **Maus-Ja/Nein-Dialog (0.9.4.8)**: `Confirm-SysPilot` nutzt jetzt
  `Read-SysPilotYesNo` (Common.psm1) — `[ Ja ]`/`[ Nein ]` per Klick
  (Zones: col 3-10 = Ja, 11-18 = Nein auf der Optionszeile `$optRow`),
  Mausrad = umschalten, j/y/n-Tasten, Pfeile+Enter, Esc = Nein.
  Default = Nein (sicher). **Clear-Host + komplettes Neuzeichnen pro
  Redraw** (0.9.5.0-geaendert): frueher wurde die Optionszeile per
  `CursorPosition = Coordinates(0, $optRow)` partiell ueberschrieben -
  unter ConPTY/Windows Terminal schlug das fehl und jede Bewegung haenge
  eine neue `[ Ja ] [ Nein ]`-Zeile an (Klicks ins Leere, "Endlosschleife").
  `$optRow` wird jetzt nach JEDEM Draw frisch via `CursorPosition.Y`
  gelesen (Fragen mit Newlines/Wrap sind abgedeckt). Ohne Console-API
  Fallback auf altes `Read-Host`-j/n.
- **„Weiter mit Enter" pausieren (0.9.4.8)**: `Read-SysPilotChoice`
  erkennt Prompts mit `^weiter` und wartet dann mausfaehig auf
  Klick/beliebige Taste (statt Read-Host); gibt `''` zurueck wie
  bloßes Enter. Echte Texteingabe-Prompts (z.B. `... (j/n)`,
  IP-Adresse, Suchbegriff) bleiben unveraendert auf Read-Host.
  `$hadApi` muss VOR `Initialize-SysPilotConsoleInput` gesichert
  werden, sonst wird der Console-Modus nie restauriert (QuickEdit
  bliebe dauerhaft aus!).
- **QuickEdit-Falle (0.9.4.8, kritisch)**: `ENABLE_QUICK_EDIT_MODE`
  (0x40) muss beim Aktivieren der Maus unbedingt deaktiviert werden —
  conhost behandelt die Maus sonst selbst (Textauswahl) und liefert
  NULL Mouse-Records an die App (Klicks/Rad wirkungslos, ohne
  Fehlermeldung). `Initialize-SysPilotConsoleInput` setzt daher
  `(mode -bor 0x10) -band (-bnot 0x40)`; Original-Modus wird in
  `Restore-SysPilotConsoleInput` zurückgesetzt. MAUSRAD-Flag ist
  `dwEventFlags=0x0004` (MOUSE_WHEELED), NICHT 0x0002 (Double-Click);
  Delta steckt im HIWORD von dwButtonState (vorzeichenbehaftet).
  Live-Test: injizierte Events in Conhost — ohne QuickEdit-Fix 0
  Records, danach Move/Click/Wheel korrekt; `Show-SysPilotArrowMenu`
  per Mausklick → TAG_C.
- **Launchable-Pfad-Filter (0.9.4.8)**: `Test-SysPilotLaunchablePath`
  (Common.psm1, exportiert) erlaubt nur `.exe/.bat/.cmd/.com/.ps1/.lnk/
  .url/.msc/.reg` — wird in `Find-SysPilotStoreApp`,
  `Find-SysPilotPortableApp` (PortableTools), `Get-SysPilotSdiExe`
  (Drivers) und WizTree-Erkennung genutzt. **Ohne Filter** nahm
  `(Get-Item $cand) -is [IO.FileInfo]` jede Datei — z.B. Flipboards
  alter Store-Eintrag zeigte auf `...\Web Applications\...\Flipboard.ico`
  → `Start-Process` auf .ico → Windows-„Oeffnen mit"-Dialog.
  `Type='web'`-Apps (Flipboard): `Find-SysPilotPortableApp` gibt $null
  (kein lokales Install), `Start-SysPilotPortableApp` sucht zuerst per
  `Find-SysPilotStoreApp`/`Get-StartApps` nach Browser-PWA
  (`shell:AppsFolder\<AppId>`, z.B. `Brave._crx_...`), sonst Web-URL.
- **SysPilot-Neustart (0.9.4.8)**: `Restart-SysPilot.ps1` (Repo-Wurzel,
  wird installiert + als „SysPilot Neustart"-Verknüpfung auf dem
  Desktop und im Startmenü bereitgestellt) beendet alle SysPilot-
  Prozesse und startet die GUI neu. **Wichtig**: elevated Instanzen
  (z.B. GUI im Tray) liefern ohne Adminrechte `CommandLine=$null` und
  sind per `Win32_Process`-Match unsichtbar — deshalb prüft das Skript
  zusätzlich den Single-Instance-Mutex `Local\SysPilotGUI-SingleInstance`
  (`Mutex.WaitOne(0)`); ist er belegt oder bleiben sichtbare Prozesse
  übrig, wird das Skript elevated neu gestartet (UAC) und tötet dann
  alles. `stop-syspilot.ps1` (Installer-Helfer) nutzt denselben
  CommandLine-Filter — beide schließen sich per `-notmatch` selbst aus.
- **Direkt-Tool-Keys**: Für Tools, die per Button DIREKT eine Funktion
  aufrufen sollen (nicht nur ein Untermenü), zusätzlich eigene Keys im
  `Invoke-SysPilotTool`-Switch anlegen (Beispiel 0.9.4.7:
  `win11ui`/`win11taskbar`/`win11ctx`/`win11ctxadmin`/`win11ctxrestore`
  → je eigener Case).
  Ein „Alles-in-einem"-Key (`win11ui`) öffnet das Untermenü; die
  Einzel-Keys ermöglichen One-Click-Aktionen aus der Toolbox.
- **Registry-UI-Tweaks (Win11 Taskbar/Kontextmenü)**: Bevorzugt HKCU
  (`HKCU:\SOFTWARE\Classes`, `Explorer\Advanced`) → kein Admin nötig.
  Vor Änderungen Backup via `New-SysPilotBackup` oder Registry-Export;
  Explorer-Neustart immer ankündigen und nur nach Bestätigung.
  Admin-Verben im Kontextmenü: HKCU-Classes-Einträge mit `command`-Key,
  `%V` für Ordner-Hintergrund, `%1` für Ordner/Laufwerk/Datei;
  Windows-Terminal via `wt.exe`, PowerShell via `powershell.exe`.
- **Kontextmenü-Modus Win11↔klassisch**: CLSID-Override
  `{86ca1aa0-34aa-4e8b-a509-960fe4311b46}` unter `HKCU:\SOFTWARE\Classes`;
  `InprocServer32` anlegen = klassisch, löschen = Win11.
- **Win11-Kontextmenue-Reparatur (0.9.4.8)**: `Restore-SysPilotWin11ContextMenu`
  (SystemTuning.psm1, Key `win11ctxrestore`) diagnostiziert und entfernt
  Tweaker-Schaeden: CLSID-Override in HKCU **und** HKLM/WOW6432Node,
  blockierte Shell-Erweiterungen (`Shell Extensions\Blocked`), prueft
  FileExplorer-DLLs (`FileExplorerExtensions.dll`/
  `FileExplorerManaged.dll` in `MicrosoftWindows.Client.FileExp_*` —
  NICHT `Windows.UI.FileExplorer.dll`, das existiert nicht), startet
  Explorer neu. HKLM-Befunde loesen Admin-Neustart-Angebot aus.
  Live getestet: Override anlegen → Classic, Funktion → Win11.
- **CleanSweep / UninstallManager.psm1 (0.9.4.9)**: eigenstaendige
  SysPilot-Implementierung nach REA-Funktionsanalyse von
  `IObitUninstaler.exe` (Delphi/VCL, ~10,6 MB, x86; Ghidra-Timeout wie
  bei SDI → PE-Resources + ~116k Strings genuegten; kein Code kopiert).
  Key `uninstall` (Vollmenue, -Tool, Toolbox „System bereinigen").
  WICHTIGE Fallen aus der Implementierung:
  - **Unquotierte UninstallStrings**: viele Eintraege sind
    `C:\PF\App\uninst.exe /x` OHNE Anfuehrungszeichen trotz Leerzeichen
    im Pfad. Parser muss bis zum ersten `.exe`-Token scannen, sonst
    faelschlich „defekter Eintrag" (9 Fehlalarme → Parser gefixt → 0).
  - **4 Registry-Sichten**: HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\
    Uninstall, HKLM\SOFTWARE\WOW6432Node\...\Uninstall, HKCU-Varianten.
  - **Verwaiste Programme**: Ordner-Match per normalisiertem Namen gegen
    das komplette Programm-Inventar; Windows-Inbox-/Systemordner
    (Microsoft.*, Windows*, Intel, NVIDIA, Common Files, Servicing,
    Fonts, Microsoft.NET) IMMER ausblenden — sonst ~30 Fehlalarme.
  - **Leftover-Scanner**: Security-Score 0-100 pro Fund. Dateien→
    Papierkorb, Registry→`.reg`-Export-Backup unter
    `backup\leftovers\<ts>`, nie hart loeschen ohne Bestaetigung.
    Eigener SysPilot-Installationsordner darf nicht pauschal als Rest
    gelten — nur explizit gescannt.
  - **Browser-Extensions**: Chromium via `Secure Preferences`/`Preferences`
    (JSON — `extensions.settings.<id>` + `extensions.alerts.<id>`
    entfernen, `Extensions\<id>`-Ordner + Local/Sync Extension Settings
    in Papierkorb; Backup unter `backup\extensions`). Firefox via
    `extensions.json`. Laufende Browser warnen (Profil-Lock).
  - **Destruktive Aktionen**: IMMER `Confirm-SysPilot` + Log via
    `Write-SysPilotLog`; Restore-Point nur auf expliziten Wunsch
    (Checkpoint-Computer braucht Admin); wusa nur mit Bestaetigung.
  - **Edge/Secure-Preferences-Falle (0.9.4.9)**: Edge-Dateien enthalten
    DUPLIKATE JSON-Schluessel (`macroEnabled.12`/`macroenabled.12`,
    Filetype-MIME-Types in Extension-Eintraegen) → `ConvertFrom-Json`
    wirft komplett → Edge lieferte 0 Extensions. Loesung in Common.psm1:
    `Get-SysPilotJsonChildProperties` (Scanner fuer direkte Kind-Keys),
    `Get-SysPilotChromiumExtensionSettings` (Fallback baut minimal-
    objets manifest.name/version/type+state), `Remove-SysPilotPref-
    ExtensionEntry` (roh-Text-Edit von settings+alerts inkl. Komma —
    NIE ConvertTo-Json-Rewrite, der wuerde die Datei zerstoeren).
    Live: Edge 0 → 248 Extensions, Gesamt 425 → 674.
  - **Tor Browser**: Firefox-basiert, portabel → `Get-SysPilotBrowser-
    Profiles` sucht `TorBrowser\Data\Browser\profile*` auf Desktop
    (OneDrive-sicher via GetFolderPath), LOCALAPPDATA, Program Files;
    Engine='firefox' (extensions.json), Browser-Label 'Tor'.
  - **Multiselect-Fenster (0.9.4.9)**: `Show-SysPilotMultiSelectMenu`
    zeichnet bei >25 Eintraegen nur ein Scroll-Fenster ($viewTop/
    $viewEnd, Maus-Row→Index via $viewTop-Offset, Footer zeigt
    „Eintrag x/y") — vorher flackerte die Anzeige bei jedem Hover
    (Clear-Host + 400+ Zeilen). Key 'A' (65) = alle abhaecken.
  - **Extension-Removal-Loop**: `Show-SysPilotExtensionRemoval` lädt
    nach jeder Entfernung das Inventar neu → erlaubt Batch (mehrere
    markieren + Enter) UND einzeln-nach-und-nach; Filter bleibt aktiv.

### Paketmanager & Update-Center (0.9.4.9, verbindlich)
- **PackageManagers.psm1**: Registry in `Get-SysPilotPackageManagerDefs`
  (Id/Name/Kind/Exe/UpgradeHint); `Get-SysPilotPackageManagers` merged
  Windows- und WSL-PMs (Linux-PMs laufen über `wsl -d <distro> -- <cmd>`,
  `docker-desktop` wird als Infrastruktur-Distro ausgeschlossen).
  Outdated-Quellen: scoop (`Invoke-SysPilotScoopRaw` — scoop.cmd
  umgeht PS-Redirection, WARNs nur via `cmd /c` sichtbar),
  npm (`npm outdated -g --json`), pip (PyPI-JSON pro Paket),
  dotnet (`dotnet tool list -g`), PSGallery (`Find-Module` +
  `Get-InstalledModule`; NuGet-Provider >= 2.8.5.208 nötig).
- **WSL-Falle**: `wsl.exe` gibt UTF-16 mit Null-Bytes aus → IMMER
  `[regex]::Replace($out,"`0",'')` vor dem Parsen (`Get-SysPilotWslStatus`,
  `Get-SysPilotWslOnlineDistros`). Distro-Install: `wsl --install <name>`
  (WSL 3.x), Fallback `-d <name>`; PM-Einrichtung via
  `wsl -u root -d <distro> -- <pm>` + `command -v`-Verify;
  `apt-get update` kann beim ersten Mal >60s brauchen → Timeout 300.
- **choco-Fallen (live verifiziert)**:
  - `choco outdated` listet Pakete mit **identischer Version**
    (chocolatey.server 0.3.0|0.3.0) → Phantom-Updates; IMMER
    Versionsvergleich (`ConvertTo-SysPilotVerObj`) vor dem Row-Bau.
  - `choco upgrade` **exit 0 bei 0/N aktualisiert** + Warning
    „was not found with the source(s)" → NIE auf $LASTEXITCODE
    vertrauen; `Invoke-SysPilotChocoUpgradeAuto` parst
    `Chocolatey upgraded X/Y` + Source-Warnings.
  - `choco list --local-only` ist langsam (~10-20s) → 10-Min-Cache
    ($script:_chocoNamesCache); Package-Erkennung sonst über lib-Ordner
    (`$env:ProgramData\chocolatey\lib\<pkg>` UND
    `$env:LOCALAPPDATA\UniGetUI\Chocolatey\lib\<pkg>` — UniGetUI bringt
    eine EIGENE Chocolatey-Installation mit!).
  - MSI-Pakete (chocolateygui) hinterlassen leere `InstallLocation`/
    `DisplayIcon` im Uninstall-Key → Install-Pfad zusätzlich aus
    `C:\Program Files (x86)\<Name>` + lib-Rekursivscan prüfen.
  - `choco search <begriff> --limit-output` → `id|version`-Zeilen;
    Ergebnisse für Remote-Kandidaten (`Find-SysPilotChocoRemoteCandidates`).
- **pip-Falle**: `pip.exe install --upgrade pip` schlägt IMMER fehl
  (pip verlangt `python -m pip ...`) → `Get-SysPilotPythonExeForPip`
  löst python.exe aus `Scripts\pip.exe`-Umgebung auf, Fallback `python`.
- **winget-Fallen**: `Invoke-SysPilotWingetRaw` nutzt
  `System.Diagnostics.Process` + `ReadToEndAsync` + echten Timeout
  (kein `| Out-String` — puffert ewig). Fehler-Klassen via
  `Get-SysPilotUpdateFailKind`: `not-applicable` (exit 43/andere
  Quelle/Architektur — z.B. aus MS Store oder manuell installiert,
  winget kann prinzipiell nicht), `publisher` („kann nicht mit
  WinGet aktualisiert werden"), `admin` (MSI 1603 → elevated retry
  mit `--force`), `timeout`. `not-applicable`/`publisher` werden nach
  2 Fehlversuchen im Auto-Update übersprungen (Stamp in
  `%LOCALAPPDATA%\SysPilot\update-center.json`, KEIN Program Files —
  ohne Admin nicht beschreibbar!).
- **Fallback-Kette**: `Invoke-SysPilotWingetUpdateAuto` =
  winget → elevated `--force` → `Invoke-SysPilotAltManagerUpgrade`
  (choco/scoop NUR wenn Paket dort installiert — exakter Match,
  `openvpn` ≠ `openvpn-connect`). `Show-SysPilotAltManagerInstallMenu`
  = Remote-Suche für Neuinstallation/Adoption (Katalog-Install-Fail
  + Failed-Retry-Aktion „Anderer Paketmanager"). Live: FACEIT→Faceit,
  SteamArtManager→steam-art-manager, MEGAsync→megasync,
  OnionShare→onionshare in Chocolatey Community; TeraBox nicht.
- **GUI & Erweiterungen ehrlich labeln**: Chocolatey GUI = offiziell
  (`chocolateygui`); OuiGuiChocolatey = Community; Chocolatey
  AppStore (`chocolatey-appstore-chrome`) = gepflegte Chrome-Ext;
  `choco-chrome-ext` = 2016 inoffiziell/unlisted → nur mit
  expliziter Risiko-Bestätigung. Es gibt KEINE offizielle
  Chocolatey-Browser-Extension — nicht erfinden.
- **UniGetUI** ist die „GUI für alle" (winget/choco/scoop/msstore),
  portabel als ZIP in PortableTools; kein eigener GUI-Bau nötig.
- **Download-Portale & Web-Quellen (0.9.4.9)**: 17 Portale in
  `$script:PortablePortalDefs` (PortableTools.psm1, DE+EN inkl.
  portableapps.com) — werden im Apps-Menü als `[Portal]`-Block
  (`$allApps` = PortableAppDefs + Portal-Pseudo-Apps Type='web')
  und in Update-Center → `Show-SysPilotWebCatalogs` (Ninite IMMER
  zuerst, Label „[automatisierbar]") gelistet. **Ninite-Mechanismus
  (live verifiziert)**: GET ninite.com → `_xsrf`-Token +
  `name="apps" value="<slug>"`-Checkboxen (160 Apps, Titel+Version
  im `label-title`), POST `_xsrf`+`apps=slug&...` → Antwort enthält
  `href="/<slug-pfad>/ninite.exe"` → Download+Start; Installer
  läuft still im Hintergrund, überspringt aktuelle Apps.
  **`Get-SysPilotWebSourceVersions`** (SoftwareUpdateCenter):
  Auto-Quellen Ninite/MajorGeeks/Uptodown/FOSSHub via Slug-Raten +
  Verifikation — FÄLLE: (a) Query-Wörter length>=1 behalten
  (`7-Zip` → slug `7-zip`, nicht `zip` → falsche Seite),
  (b) MajorGeeks-Version = `itemprop="softwareVersion" content=`,
  Uptodown = erstes `version">X` (neueste zuerst), FOSSHub =
  `"softwareVersion"` im JSON-LD (Seite hat dutzende SVG-`<title>`
  → NICHT `<title>`-Check, sondern `"name": "...<wort>`),
  (c) Ninite-Titel sind Marketing-Namen („Great Video Player"
  für vlc) → Slug steht in haystack, Needles: Phrase+kompakt+
  erste Wort-Matching mit `\b`-Grenze für 3-Zeichen (`zip` trifft
  sonst peazip), (d) FileHippo = 412 Bot-Schutz → ehrlich „manuell".
  Liste sortiert per `ConvertTo-SysPilotVerObj`, „NEUESTE" markiert.
  Update-Kette-Ende: Alt-Manager-Menü ohne PM-Treffer → automatisch
  WebSourceVersionsMenu; Failed-Item-Aktion „websrc".
- **Fortschritt/Hänger-Erkennung (0.9.5.0, verbindlich)**:
  `Invoke-SysPilotMonitoredProcess` (Common.psm1) ist DER Standard
  für alle externen Prozesse mit potentiellem Langlauf (winget,
  choco, scoop, npm, pip): läuft über `cmd /c ... > tempfile 2>&1`,
  pollt Output-Größe + CPU-Zeit; Stall = keine Output- UND
  CPU-Aktivität > StallWarnSec → Warnung + `[Q] Abbruch /
  `[Enter] weiter` (nur bei Console-Input, sonst silent).
  `Save-SysPilotUrlToFile` (Common) = Standard-Downloader mit
  %/MB-s/ETA + Stall-Abbruch (`-AllowAbort`). `Save-SysPilotDownload`
  (SUC) und Updater/Temperature delegieren dorthin. elevated-Pfade
  (Start-Process -Verb RunAs) können keinen Output liefern →
  nur_elapsed_-Spinner, kein Stall-Check (ehrlich).
- **KI-Suche (0.9.5.0)**: `Get-SysPilotAiPortalHint` (Version+URL,
  mit `Test-SysPilotUrlReachable`-Link-Check → `LinkOk`),
  `Get-SysPilotAiAlternatives`/`Show-SysPilotAiAlternativesMenu`
  (Forks/Alternativen, `NAME | Desc | URL`-Parsing, Kind=github/
  gitlab/fosshub/web). pollinations.ai = kostenlos aber ~3
  Requests/Min Rate-Limit + kein Web-Zugriff → IMMER als
  „KI-Vorschlag" labeln; Browser-Engines (Perplexity etc.) bleiben
  der verlässliche Weg. `aisearch`-Aktion im Katalog für ALLE Apps.
- **KI-Assistenz-Modul (0.9.5.0, `AiAssist.psm1`, Key `kiassist`)**:
  `Invoke-SysPilotAiChat` = OpenAI-kompatibler Client mit
  Fallback-Kette über `Get-SysPilotAiProviders` (lokale Router
  Ollama:11434/LMStudio:1234/FreeLLMAPI:3001/OmniRoute:20128 per
  Port-Probe+30s-Cache, dann konfigurierte Cloud-Provider, dann
  Pollinations `text.pollinations.ai/openai` — KOSTENLOS, kein
  Key, OpenAI-kompatibel, ~1-3 req Rate-Limit). Config in
  `%LOCALAPPDATA%\SysPilot\ai-assist.json`, Keys DPAPI-verschlüsselt
  (Protect/Unprotect-SysPilotSecret). `Show-SysPilotAiQuickAsk
  -Prompt -System` = Einmal-Frage für Modul-Integrationen.
  **Cline-Antwort**: Cline-Free-Modelle sind an die VS-Code-
  Extension gebunden (OAuth/Account) → NICHT headless nutzbar.
  Kostenlose Alternativen: Gemini AI Studio (grosszügig), Groq,
  OpenRouter :free, GitHub Models (PAT), Mistral, Cerebras —
  Liste in `Get-SysPilotAiFreeTierSuggestions`.
  **Ersteinrichtung**: `Show-SysPilotAiOnboarding` (Onboarded-Flag in
  Config; SysPilot.ps1 zeigt prominenten Menü-Eintrag bis gesetzt).
  Install-Hilfe: Ollama=winget `Ollama.Ollama`, OmniRoute=
  `npm i -g omniroute` (:20128), freelm=`pip install freelm`,
  FreeLLMAPI=Docker (:3001). `Show-SysPilotAiQuickKeySetup` =
  Key direkt einfügen + Sofort-Test. `Save-SysPilotAiKeyBackup`
  exportiert Provider+Keys nach `Dokumente\api keys\` (plaintext!).
  **GUI-Overlay (0.9.5.0)**: `SysPilot-GUI.ps1` hat schwebenden
  KI-Button `BtnKiFloat` + `KiChatPanel` (Canvas `KiOverlay`,
  oberste Grid-Ebene). `Add-SysPilotKiDrag` = generischer
  Drag&Drop-Helper (KiChatHeader bewegt Panel). Chat via
  eigenem Runspace (`$script:kiPs`/`kiAsync`/`kiPoll`-Muster wie
  `updPs`), History max 24. `$kiWatch`-Timer (12s):
  `Test-SysPilotGamingActive` => `KiOverlay.Visibility=Collapsed`;
  alle ~60s Log-Tail auf neue Fehler -> Chat-Nachricht oder
  `!`-Badge auf BtnKiFloat. `-History` ist `[object[]]` (nicht
  `[string[]]` - Hashtables sonst zu Strings konvertiert!).
  **Aktionen (0.9.5.0)**: `Get-SysPilotKiActions` (AiAssist.psm1)
  = Registry mit `Id/Label/Risk(low|medium|high)/NeedsAdmin/Desc/
  Run-Scriptblock`. `Get-SysPilotKiActionProtocol` wird automatisch
  an jeden System-Prompt angehaengt; Marker-Syntax
  `<<<AKTION:id>>>` (max 2). GUI parst Marker in kiPoll-Completion,
  `Show-SysPilotKiActionButtons` rendert Buttons,
  `Start-SysPilotKiAction` = Bestaetigung (medium/high, MessageBox
  „NO RISK NO FUN") + async Runspace mit ALLEN Modulen
  ($kiMode='action' im selben kiPoll). `Invoke-SysPilotKiAction`
  faengt Streams via `*>&1|Out-String` und importiert bei
  CommandNotFound automatisch alle Module nach. **Regel**: Run-
  Scriptblocks duerfen KEIN Confirm/Read-Host enthalten (haengt
  im Runspace) - nur nicht-interaktive Funktionen nutzen.
  **Pilot Herbert (0.9.5.0)**: Branding „PILOT HERBERT - FLUG 667"
  (GUI-Header Z.236 + Konsolen-Chat in AiAssist). Prozess-Watcher
  im `$kiWatch`-Tick (SysPilot-GUI.ps1 ~Z.696): neue interaktive
  Programme (MainWindowTitle + gleiche Session, `$script:herbertExclude`
  Ausschlussliste) -> Balloon-Tip/Tooltip oder Chat-Nachricht,
  90s-Dedupe (`herbertLastAlert`), `herbertRecent` (6) geht in den
  System-Prompt. Stumm schaltbar: `ChkKiHints`-Checkbox ->
  `Get/Set-SysPilotAiProcessHintsEnabled` (AiAssist.psm1,
  persistiert in ai-assist.json). Default = AN.
  **Bord-Ansagen**: `Get-SysPilotHerbertAnnouncements` (AiAssist.psm1)
  = 37 Durchsagen in 9 Kategorien (welcome/wetter/sicherheit/nacht/
  song/flieger/hotshots/turbulenz/landung, ASCII-sicher).
  flieger = Fliegerlied F.P.1 (1932), hotshots = Hot-Shots!
  Zitate 1991 (nur IMDb-verifizierte, uebersetzt); Rest eigenes
  Material (Krupps-Vibes, keine geschuetzten Lyrics).
  `Get-SysPilotHerbertAnnouncement -Category <string[]>` = Zufalls-
  pick. GUI `Show-SysPilotHerbertAnnouncement`: Panel offen ->
  Add-SysPilotKiMsg 'sys' („ANSAGE: ..."), sonst Balloon-Tip
  (max 1/4 Min via `herbertLastBalloon`) + BtnKiFloat-Tooltip.
  Trigger: welcome beim ersten Show-SysPilotKiPanel, periodisch
  ~alle 5 Min (kiWatchTick%25==24, 25% Chance, nur
  wetter/sicherheit/nacht/song), turbulenz bei Log-Fehlern,
  landung nach Aktion/MCP-Erfolg (je 50%). Alles respektiert
  ChkKiHints.
  **MCP (0.9.5.0, `McpClient.psm1`, Key `mcp`)**:
  `Get-SysPilotMcpServers` importiert Server aus windsurf
  `mcp_config.json` + cline `cline_mcp_settings.json` (Secrets bleiben
  in Quelldateien), SysPilot-Config `%LOCALAPPDATA%\SysPilot\mcp.json`
  (Disabled-Liste). Defaults: desktop-commander/powershell/github/
  browseros-neo. `Invoke-SysPilotMcpRpc` = Dispatcher stdio
  (`Invoke-SysPilotMcpStdioRpc`, Server pro Aufruf) vs. alles andere
  = streamableHttp (`Invoke-SysPilotMcpHttpRpc`, initialize->session-
  id->Request, JSON+SSE). **HTTP-Fix (0.9.6.7)**: IWR hat bei
  streamable-http gehaengt (SSE-Stream bleibt offen) ->
  `Invoke-SysPilotMcpHttpPost` (HttpClient, harter Timeout,
  inkrementelles Lesen, frueher Abbruch sobald die gewuenschte
  JSON-RPC-id als komplette `data:`-Zeile geparst ist;
  `-NoBody` fuer Notifications). **Katalog-Cache (0.9.6.7)**:
  `%LOCALAPPDATA%\SysPilot\mcp-catalog-cache.json` — pro Key
  (registry/smithery/awesome/registryAll) Items+Fetched+Category;
  `Get/Set-SysPilotMcpCatalogCached/Entry`, TTL 12h (registryAll
  24h), nur leere Queries cachen (Suchen bleiben live).
  `Get-SysPilotMcpRegistryAll` = komplette Registry-Pagination
  (~1900 Server, ~3min) — wird vom GUI-Warmup-Job beim Start
  (15s verzoegert, `SysPilot-GUI.ps1` vor ShowDialog) sowie vom
  'Alle Remote'-Button genutzt; **'Alle Remote'-Button (0.9.6.7)**
  laedt Registry+Smithery+awesome jetzt komplett im Hintergrund-Job
  (vorher nacheinander auf dem UI-Thread → GUI-Optik haengt),
  Cache-Checks gelockert auf `Count -gt 0` (Teil-Caches OK statt
  Live-Fetch), Doppel-Klick-Guard. **Install-Fallback (0.9.6.7)**:
  `Resolve-SysPilotMcpInstallTarget` — Katalog-Eintraege ohne
  Direkt-Install (`Package`-Feld, z.B. GitHub-Repo-Eintraege wie
  chrome-devtools-mcp) werden ueber die offizielle Registry
  namentlich aufgeloest (`npx -y <pkg>`) statt „Kein Direkt-Install"
  zu zeigen; bei Registry-Treffern wird der Package-Name fuer den
  npx-Start verwendet. Manager-Fenster
  `applyMcpView` hat Reentrancy-Guard + Kategorie-Signatur
  (ItemsSource-Reset feuerte sonst SelectionChanged-Endlosschleife
  = Dauer-Ladekreis). Dedupe in `mergeMcpRemote` per
  RemoteUrl/Package/RepoUrl (Registry-Kurznamen kollidieren:
  'mcp','server' u.ae.). **PS5.1-Falle**: `ProcessStartInfo.
  ArgumentList` existiert in .NET Framework NICHT -> `Arguments`-
  String mit eigenem Quoting verwenden. `Get-SysPilotMcpTools` =
  tools/list mit 10-Min-Cache (Datei `%TEMP%\syspilot-mcp-tools.json`,
  geteilt zwischen Runspaces). `Get-SysPilotMcpChatToolDefs` liefert
  max 24 OpenAI-Tool-Defs (`mcp_<server>_<tool>`-Namen),
  `Find-SysPilotMcpToolDef` mappt zurueck, `Invoke-SysPilotMcpTool`
  = tools/call. `Write-SysPilotMcpLog` = Guard wenn Common fehlt.
  **MCP im Chat**: `Invoke-SysPilotAiChat -McpToolDefs` sendet
  `tools`+`tool_choice=auto` (Fallback: Retry ohne tools bei Fehler),
  Antwort `tool_calls` -> `Show-SysPilotKiMcpButtons` -> Klick =
  MessageBox-Bestaetigung (NO RISK NO FUN) -> `Start-SysPilotKiMcpTool`
  async (`$kiMode='mcp'`) -> Ergebnis + Auto-Followup-Chat an Herbert.
  **Task-Manager (0.9.5.0, `ProcessManager.psm1`, Key `procs`)**:
  `Get-SysPilotProcesses` (Top/Filter/Sort ram|cpu|name, Objekte mit
  RamMB!), `Show-SysPilotProcessTable`, `Stop-SysPilotProcessTree`
  (Kindprozesse via Win32_Process), `Start-SysPilotProcessPick`,
  `Show-SysPilotProcessDetails` (Signatur/Parent/Kinder/Netzwerk),
  `Get-SysPilotProcessExplorer` (procexp64.exe von live.sysinternals.com
  -> PortableApps\ProcessExplorer, `Save-SysPilotUrlToFile`),
  `Invoke-SysPilotProcessExplorerForPid /e <pid>`,
  `Show-SysPilotProcessMenu` (Show-SysPilotArrowMenu).
  GUI: `BtnProcs` in $buttons-Array + `Show-SysPilotToolFromGui`-
  Wrapper. Toolbox-Eintrag unter „System optimieren".
- **Offene Punkte / Ausblick**: TeraBox u.ä. ohne PM-Pendant bleiben
  manuell (App-eigene Updater nicht automatisierbar); OpenVPN MSI
  1603 trotz `--force` ungelöst (TAP-Treiber/Running-Service —
  ggf. Services stoppen als Smart-Fix nachrüsten); scoop
  „bucket(s) out of date" wird automatisch repariert, weitere
  Manager-Warnungen (npm audit, pip deprecated) noch nicht
  automatisiert; Hash-Pinning für choco/scoop-Installationen fehlt;
  FOSSHub-Slugs nicht immer ableitbar (nur Best-Effort),
  FileHippo-412 = Bot-Schutz (manuell).

### Menü-System (0.9.4.6)

### Menü-System (0.9.4.6)
- **Alle Auswahlmenüs per Pfeiltasten** über `Show-SysPilotArrowMenu -Items @(@{Label;Color;Tag})`:
  Hauptmenü (`Show-SysPilotMenu`), Speicher-Menü, Skripte-Menü, Dienste-Tuner, Einstellungen, Konfiguration.
  `Tag` wird zurückgegeben; `Esc`/`$null` = zurück.
- **Keine Nummerneingabe** mehr für Menüauswahl – nur noch für Parameter (z.B. Prozessname, Uhrzeit, Backup-Name).
- **Menü-Aktionen laufen über `Invoke-SysPilotTool -Name '<key>'`** – neue Menüpunkte brauchen einen Case dort.
- Historischer Fehler (behoben): Menü rief `Start-SysPilotCoolMode`, `Start-SysPilotPerfMode`, `Show-SysPilotSettingsMenu`, `Close-SysPilotToTray` auf, die nicht existierten → "Die Benennung wurde nicht erkannt". Energieplan-Kurzwahl läuft jetzt über `Invoke-SysPilotPlanSwitch` → `Set-SysPilotPlan` (mit Admin-/Plan-Fehlerbehandlung).

### PowerShell-Module
- **Nur genehmigte Verben** in exportierten Funktionsnamen (Get/Set/Invoke/Show/Write/Test/Start/Stop/New/Remove/Clear/Install/Update/Save/Restore/Import/Export/Format/Measure/Compare/Convert/Read/Hire/Undo/Watch/Backup/Checkpoint/Resume/Suspend/Debug/Trace/Connect/Disconnect/Enter/Exit/Pop/Push/Redo/StepInto/StepOver).
  Unzulässig z.B. `Toggle-` → Warnung "Namen enthalten nicht genehmigte Verben" bei jedem Start.
- Alle `.ps1`/`.psm1` **ASCII-sicher** schreiben (ae/oe/ue/ss statt Umlaute, keine Grad-Symbole) – sonst Mojibake ohne BOM. **Wichtig (0.9.5.0-Fix)**: UTF-8-Dateien **ohne BOM** werden von Windows PowerShell 5.1 als ANSI gelesen → Umlaute/€/° werden zu Mojibake und koennen die Datei komplett unparsebar machen (`Import-Module`-Fehler beim SysPilot-Start). Vor dem Commit: alle Module auf `[^\x00-\x7F]` pruefen.

### KI-Werkzeuge (Cline & Co.)
- **Grosse Dateien nie als ein String schreiben**: Cline hat `SysPilot.ps1` mit `[... truncated, this is a large file ...]` überschrieben → Skript unbrauchbar. Nach jeder KI-Änderung Dateigröße/Inhalt prüfen; bei Verdacht `git diff`/`git show HEAD:<file>` zum Restore nutzen.
- **PowerShell.MCP**: Proxy-Pfad in `C:\Users\haber\.cline\data\settings\cline_mcp_settings.json` muss zur installierten Modulversion passen (`C:\Users\haber\OneDrive\Documents\PowerShell\Modules\PowerShell.MCP\<Version>\bin\win-x64\PowerShell.MCP.Proxy.exe`). Stand 0.9.4.6: 1.17.1.
- **Group-Object auf Hashtables**: `Get-SysPilotToolbox` liefert
  `[pscustomobject]`e — `Group-Object Category` sieht Hashtable-Keys
  in PS 5.1 NICHT als Eigenschaften (alle landeten in einer
  namenlosen Gruppe → Toolbox zeigte keine Kategorien). Nie
  `Group-Object` auf Hashtable-Arrays anwenden; Module geben
  pscustomobject zurück.
- **Inline-PowerShell vermeiden**: komplexe Skripte als `.ps1`-Datei schreiben und per `powershell -NoProfile -ExecutionPolicy Bypass -File <skript>.ps1` ausführen.

## Herbert-, Status- & Verzahnungs-Integration (verbindlich, alle Module)

Jedes Modul / Werkzeug in SysPilot muss die folgenden sechs Punkte
erfüllen — nicht nur bei neuen Modulen, sondern als Maßstab bei jeder
Erweiterung bestehender Module:

### 1. Herbert-Chat pro Modul (Kontext-Assistenz)
- Jedes interaktive Fenster / Menü bietet einen **„Herbert fragen"**-
  Zugang mit modul-spezifischem Kontext (z.B. `Add-SysPilotAssistantToWindow
  -Context 'Show-SysPilot<X>Window'` bei WPF, `-Context`-Parameter beim
  Konsolen-Assistenten). Herbert kennt damit, in welchem Modul der User
  gerade ist.
- Der Kontext enthält: Modulname, aktuelle Auswahl/Ergebnisse (z.B.
  „Registry-Cleaner: 8 Funde in 3 Kategorien"), erlaubte Aktionen —
  nie generische Phrasen.

### 2. Ausführliche Statuskonsole (Pflicht für alle Langläufer)
- Jede Operation, die >2 s dauern kann, zeigt **live**: was gerade
  gemacht wird (Schritt/Phase), Fortschritt in % **und** Balken wo
  sinnvoll, bereits Overhead (`i/n`, ETA falls verfügbar), Status-
  meldungen UND Fehler in Klartext — nicht nur „läuft...".
- Pflicht-Helpers: `Invoke-SysPilotMonitoredProcess` (Externe),
  `-ProgressQueue`-Objekte für eigene Worker (`Pct/Recv/Total/MBR/MBT/
  Label/Note`), `Read-SysPilotFileTailLine` für Log-Tails. Kein stiller
  `Out-Null` bei sichtbaren Prozessen.
- Fehler landen IMMER im Log/Status — nie still schlucken.

### 3. Verzahnung zwischen Modulen (Querverweise)
- Jedes Modul listet seine **verwandten Module** und bietet Übergänge
  an (z.B. Registry-Cleaner → PrivacyFix, Privacy-Erase → Cleanup,
  Disk-Optimize → StorageCleanup, Boot-Analyse → Startup-Manager).
- Implementierung: `Get-SysPilotModuleLinks -Module <key>` (Common) →
  generische „Verwandte Tools"-Sektion in Menüs + `<<<VORSCHLAG>>>`-
  Chips im Herbert-Chat. Neue Module tragen `Related=@('key1','key2')`
  im Modul-Header/Export.

### 4. Herbert-Vorschläge, Anmerkungen, „Senf"
- Herbert darf und soll proaktiv **Vorschläge** aussprechen
  (`<<<VORSCHLAG:...>>>` → klickbarer Chip), **Anmerkungen** machen
  (`<<<DENK:...>>>` → gedimmte Nachricht) und bei Unsicherheit
  **fragen** (`<<<FRAGE:frage|opt1|opt2>>>` → Antwort-Buttons).
- Inhalt muss modulspezifisch sein: was der Scan fand → was Herbert
  empfiehlt → welche Aktion er anbieten kann (`<<<AKTION:id>>>` →
  Übernehmen-Button). Generische Smalltalk-Antworten sind ein Defekt.

### 5. ADHS-HOWTO für User-Aktionen
- Alles, was der **User** selbst tun muss (Browser-Login, UAC,
  Neustart, manuelle Klicks), läuft über `Show-SysPilotStepGuide`
  (Common.psm1): EIN Schritt gleichzeitig, Enter=weiter, u=URL,
  v=YouTube-Suche, z=Abbruch. Nie Anleitungs-Wände oder nummerierte
  Listen ohne Interaktion. Pflicht bei jedem Setup/Onboarding-Flow.

### 6. Anklickbare Herbert-Aktionen (modulspezifisch)
- Jeder Modul-Chat registriert seine Aktionen über
  `Get-SysPilotKiActions`/Action-Protokoll: sinnvolle Next-Steps als
  `<<<AKTION:id>>>`-Marker → UI rendert Übernehmen-Buttons.
- Aktionen müssen **im Kontext des Moduls** passen (z.B. im
  Registry-Cleaner: „Backup erstellen", „Nur MRU/Verlauf löschen",
  „Privacy-Erase öffnen"; im Disk-Optimize: „Analyse nur",
  „Startup-Manager prüfen"). Risk-Einstufung low/medium/high wie
  bestehend; interaktiver Code NIE in Run-Scriptblocks.
- Permission-Modi (ask/auto/bypass) aus `Get-SysPilotHerbertPermissionMode`
  bleiben aktiv — bypass darf keine Bestätigungs-Buttons umgehen,
  die der User explizit angefordert hat.

**Checkliste pro Modul-Änderung:** Kontext-Assistenz verdrahtet?
Statuskonsole live? Modul-Links hinterlegt? Herbert-Vorschläge
modulspezifisch? User-Schritte via StepGuide? Aktionen anklickbar?
Wenn nein → Lücke schließen, bevor als fertig gilt.

### 7. Herbert-Chat-UI (0.9.6.7, verbindlich)
- **Rechtsklick auf ChatBox** = minimales Kontextmenü: „Kopieren"
  (Auswahl, sonst ganzer Chat) + „Alles kopieren" — bewusst KEIN
  Ausschneiden/Einfügen (read-only RichTextBox, Buttons werden über
  `_herbChatBtns`-Bounds-Test geklickt).
- **Utility-Buttons** unten in der Eingabezeile: `BtnCopyLast`
  (letzte Antwort → `$script:_herbLastAnswer` → Clipboard),
  `BtnSaveChat` (SaveFileDialog → ganzer Dokument-Text via
  `TextRange(ContentStart,ContentEnd)` → UTF-8-Datei).
- **Antwort-Aktionsleiste** (`$addAnswerActions`, Devin-Style): unter
  jeder Herbert-Antwort ein WrapPanel mit Kopieren / Wiederholen
  (`$script:_lastQ` → `$send`) / Zitieren (Antwort als `>`-Block in
  `TxtInput`). Buttons IMMER in `$script:_herbChatBtns` registrieren,
  sonst sind sie im read-only ChatBox nicht klickbar.

### 8. Chat-Organisation & Prompt-Ketten (AI-Toolbox-Style, 0.9.6.7)
- **Metadaten-Store** `herbert-chat-meta.json` (chatId → folder/tags/
  bookmark) via `Get/Set-SysPilotHerbertChatMeta`,
  `Get-SysPilotHerbertChatFolders`. Set räumt Meta-Einträge toter
  Chat-IDs automatisch auf — NIEMALS Meta für nicht-existente Chats
  setzen (wird sofort gelöscht).
- **`Show-SysPilotHerbertChatsWindow`**: Volltextsuche (Titel +
  komplette Nachrichten via `$chatHaystack`), Ansicht-Filter
  (Alle/Ohne Ordner/Nur Lesezeichen/je Ordner), Checkbox-Massen-
  auswahl (`$checkedIds`/`$targetIds`), Export MD/TXT/JSON (einzeln
  via SaveFileDialog, Massen via FolderBrowserDialog —
  `System.Windows.Forms` in Add-Type nicht vergessen), Ordner-
  Zuweisung per InputBox, Lesezeichen-Toggle, Meta-Cleanup nach
  Löschen. Dunkle ComboBox-Template (ComboDarkToggle) ist Pflicht,
  sonst unlesbares Dropdown.
- **Prompt-Ketten** `herbert-prompt-chains.json` via
  `Get/Save/Remove-SysPilotHerbertPromptChain` +
  `Show-SysPilotHerbertPromptChainsWindow` (Editor = Name +
  ein Prompt pro Zeile, `-OnRun`-Callback). Button `BtnChains` im
  Assistant; `$st.chain` (Hashtable in `$st` — referenziert über
  Handler-Scopes hinweg) steuert Queue: Poll-Handler sendet nach
  jeder erfolgreichen Antwort automatisch den nächsten Schritt
  (`& $send` mit `TxtInput.Text`), bei Fehler Abbruch + System-msg.
  Chain-State wird in `$newChat`/`$loadChat` zurückgesetzt.
- **Eingabe-Leiste (unter TxtInput):** `BtnAttach` (+, ContextMenu:
  Bild Datei/Clipboard via `$addImageMsg`+`pendingImages`, Textdatei
  ≤150KB + Ordner-Dateiliste ≤300 Dateien werden als `[Datei:]`/
  `[Ordner:]`-Block ins Eingabefeld eingefügt), `BtnCmds` (Befehle =
  `!/`-Shortcuts als ContextMenu ins Feld), `BtnSkills` (= BtnManager).
  `Prompts`/`Ketten` sitzen seit 0.9.6.7 direkt LINKS vom Eingabefeld
  (DockPanel im Bottom-StackPanel) — Button-Namen unverändert,
  `$fc`-FindName-Liste um BtnAttach/BtnCmds/BtnSkills ergänzt.
- **Prompt-Speicher + Refiner im Chat (0.9.6.7):** eigene Prompts in
  `%LOCALAPPDATA%\SysPilot\herbert-user-prompts.json` (`Get-/Save-/
  Remove-SysPilotUserPrompt`, Category='__user:<name>' → Picker zeigt
  'Meine: <name>' als eigene Kategorie, Upsert per Id). Rechtsklick:
  Prompt-Picker → 'In Kategorie speichern...' (Dialog
  `Show-SysPilotPromptSaveDialog`, editierbare Kategorie);
  Herbert-Eingabefeld → 'Markierten Text...' (SelectedText)
  / 'Gesamte Eingabe...' / 'Eingabe verbessern (KI-Refiner)...'
  (`Show-SysPilotPromptRefiner`, Markierung hat Vorrang, Ergebnis
  wird als Markierung zurueckgeschrieben); Herbert-Chat →
  'Markierten Text...' (`ChatBox.Selection.Text`, Rollen-Praefix
  gestrippt) / 'Nachricht unter Cursor...' (Paragraph via
  InputHitTest) / 'Letzte Herbert-Antwort...'. Menues enthalten
  zusaetzlich Kopieren/Einfuegen (Bild-Clipboard haengt an wie
  Strg+V) und 'Prompt aus Bibliothek einfuegen...' (Picker,
  SelectedText ersetzt Markierung). Gleiches Kontextmenue am
  Hauptfenster-KI-Input (`KiChatInput` in SysPilot-GUI.ps1).
  **MCP-Tool-Calls im Herbert-Fenster:** `$runMcpTool` (Permission
  via Test-SysPilotKiPermission, ask->MessageBox, deny->Block) +
  Start-Job der alle Module importiert + DispatcherTimer; Buttons
  als WrapPanel/BlockUIContainer (Mapping ueber
  Find-SysPilotMcpToolDef -OpenAiName). **+ Menue** hat zusaetzlich
  'Beliebige Datei...' (kind 'any'): Pfad+Groesse als
  [Datei:]-Block, bei Archiven (zip/apk/jar/docx/xlsx/...) die
  ersten 40 Zip-Eintraege als Inhaltliste.
  **PS5.1-Falle (verbindlich):** `ConvertFrom-Json` gibt JSON-Arrays
  in Pipeline-Position als EIN Objekt aus — `@(pipeline|ConvertFrom-
  Json)` liefert ein Element das selbst Object[] ist (serialisiert
  als {"value":[...],"Count":N}); `| Where-Object` dahinter filtert
  das Array als Ganzes. Fix: erst `@((...|ConvertFrom-Json))`
  materialisieren, dann filtern. Und: `$list | ConvertTo-Json` mit
  1 Element schreibt OBJECT statt Array — Leser muessen beides
  akzeptieren.
- **Settings-Fenster (0.9.6.7):** `Show-SysPilotSettingsWindow`
  (BtnSettings in der Herbert-Leiste) — Tabs Skins (live anwenden
  via Apply-SysPilotHerbertSkin -HerbertWin, Ordner), Addons
  (.psm1-Liste/Loeschen/Ordner, 'neuer Chat noetig'), Hilfe&KI
  (HERBERT-ADDONS.md oeffnen + Skin-/Addon-Generierungs-Prompts
  kopieren). **SysPilot-Skin:** `Get-SysPilotThemeMap` (Hex->Hex-
  Map aus aktivem Skin) wird in SysPilot-GUI.ps1 VOR
  XamlReader.Load per String.Replace auf das XAML angewendet —
  EIN Skin fuer Herbert + Hauptfenster; Statusfarben bleiben.
- **Vollbild-Fix (0.9.6.7):** `WindowState='Maximized'` VOR `Show()`
  griff auf manchen Setups (Owner/Topmost/Manual-Position) nicht —
  fsMode setzt es jetzt im `Add_Loaded`-Handler (Handle existiert),
  BtnFs-Toggle hat Win32-Fallback `SysPilotWin32::ShowWindow(hwnd,3)`.
  NIE `Stop-Process` auf Browser-/Fensternamen als Fallback.
- **Chat-Export** (Chats-Fenster, `CmbFmt`): Markdown (YAML-
  Frontmatter + Rollen), Text, HTML (`ConvertTo-SysPilotChatHtml` —
  5 Presets minimal/student/developer/research/professional,
  druckfertig), PDF (`Export-SysPilotChatToPdf` — headless
  Edge/Chrome `--print-to-pdf`, Start-Process + Polling bis ~15s,
  NICHT `& $exe` (GPT-Prozess detached, Datei kommt async);
  KEIN Stop-Process auf Browser-Namen — würde User-Edge killen!),
  DOCX (`Export-SysPilotChatToDocx` — echtes OOXML ohne Word:
  ZipArchive baut [Content_Types].xml + _rels/.rels +
  word/document.xml; Titel=Title-Style, Rollen=fetter cyan-Label,
  ```-Blöcke=Consolas. FALLE: Add-Type braucht
  System.IO.Compression UND .FileSystem — ohne erstere fehlt
  ZipArchiveMode), JSON. Massen-Export fängt Fehler pro Chat ab.
  PDF-Fallback: HTML mit .html-Endung + Fehlermeldung.
- **Smart-Tags + Notizen + #tag-Suche (0.9.6.7):**
  `Get-SysPilotChatSmartTags` (lokaler Keyword-Klassifikator,
  DE/EN, max. 3 Tags: code/write/recherche/media/sys/business/
  lernen/planung/uebersetzen/daten — kein Upload, kein KI-Call),
  gecacht in `$script:_smartTagCache` pro Chat-Mtime über
  `$getChatTags`-Scriptblock (zeigt manuelle Meta-Tags + Smart-
  Tags als `#tag` im Listeneintrag). `#<tag>` in der Suche
  filtert auf Smart+manuelle Tags statt Volltext. `Note`-Feld in
  `herbert-chat-meta.json` (Get/Set-Meta), BtnNote im Chats-
  Fenster (Massen-Notiz für selektierte Chats), ✎-Anzeige.
- **@@-Kontext-Erwähnungen (0.9.6.7):** `@@<chatId>` im
  Eingabefeld → `Expand-SysPilotChatMentions` ersetzt es für den
  Prompt durch `[KONTEXT-CHAT: ...]`-Blöcke (max. 40 Nachrichten,
  je 2500 Zeichen); Anzeige bleibt der saubere Resttext ($qDisp),
  gesendet wird $qSend. `Show-SysPilotChatContextPicker` =
  Mini-Dialog zum Chat-Suchen/Einfügen (Sender-Id ≥6 Zeichen).
- **Audio-Benachrichtigung (0.9.6.7):** `SystemSounds.Asterisk`
  nach jeder Herbert-Antwort (Config `NotifySound` in
  ai-assist.json, `!/ton an|aus` schaltet um).
- **Prompt-Nutzungsstatistik (0.9.6.7):** eigene Prompts
  (`herbert-user-prompts.json`) bekommen `uses`/`lastused` via
  `Register-SysPilotUserPromptUse` (beim 'Verwenden' im Picker,
  `$p.UserId`); `Get-SysPilotUserPrompts` liefert Uses/LastUsed
  und hängt ` [xN]` an den Title (ACHTUNG: Title landet so im
  Picker — beim Speichern unter neuem Titel nicht übernehmen).
- **'Springe zu'-Navigation (0.9.6.7):** `$cmbJump` ComboBox
  über dem Eingabefeld (äußere WrapPanel, Insert(1,...)) —
  sammelt eigene ('Du')-Nachrichten als ComboBoxItem mit
  `Tag=Block-Index` ($st.jumpMsgs parallel, Reset in
  $loadChat/$newChat); SelectionChanged → `Blocks[idx].
  BringIntoView()`. FALLE: $cmbJump wird NACH $addMsg definiert —
  in $addMsg-Tracking `if ($cmbJump)`-Guard Pflicht (sonst
  StrictMode-Abbruch).

### 9. Prompt-Bibliothek: Extension-Ernte & Refiner (0.9.6.7)
- **`EXT-PROMPTS.json`** (Repo-Wurzel, ~3MB): statisch gebündelte
  Prompts aus Chrome-Extensions. Gruppen: `promptstorm` (337),
  `piprompts` (94), `awesomeprompts` (8), `promptlyweb` (940 unique
  aus promptly.fyi `/api/prompts-s3` Cursor-Pagination geerntet —
  Felder title/text/src; Titel = Kategorie + erster Satz-Anfang,
  Dedup nach lowercase-Titel, längerer Text gewinnt),
  `bananagm` (401 = 304 CRX-Katalog aus `scripts/catalog/prompts-0X-*.js`
  + `default-prompts.js` via Node-Extraktor mit Bracket-Matching,
  `locales.en/de.title/prompt` + 63 Put!-Galerie via Supabase-Edge-
  Function `make-server-a3aabc1b/gallery` anon-key + 34 KONMARI via
  `konmari-prog.github.io/konmariprompt/prompts.json`; HTML-Strip +
  Dedup). Importer
  `Get-SysPilotImportedPrompts` (~Zeile 20995) mappt Gruppen auf
  Kategorien `__promptstorm`/`__piprompts`/`__awesomeprompts`/
  `__promptlyweb`/`__bananagm`/`__prompttrove` (4.119 unique aus
  PromptTrove Public-API geerntet, Felder title/text/category) —
  neue Gruppen MÜSSEN auch in den
  `$catLabels`/`$special`/`$ordered`-Listen des Pickers
  (~Zeile 11859) eingetragen werden, sonst unsichtbar.
  **Stand: 10.700+ Prompts in 10 Gruppen.**
- **Prompt-Refiner** `Show-SysPilotPromptRefiner` (Pretty-Prompt-
  Style): WPF-Fenster, Job-basiert (`Start-Job` + DispatcherTimer,
  UI bleibt frei), nutzt `Invoke-SysPilotAiChat` mit festem
  Prompt-Engineer-Systemprompt. Gibt verbesserten Prompt als
  Rückgabewert zurück (`ShowDialog` + `$script:_refinerResult`).
  Button `BtnRefine` im Prompt-Picker; KiAction `prompt-refine`.
- **Prompt-Variablen** (AIPRM-Style): `{{var}}` und
  `{{var:opt1|opt2}}` in eigenen Prompts; beim Einfügen
  (Picker/Bibliothek, Rechtsklick-Einfügen, Ketten-Queue) fragt
  `Resolve-SysPilotPromptVarsInteractive` die Lücken per Mini-Dialog
  ab ($null = Abbruch). Helper: `Get-SysPilotPromptTemplateVars`,
  `Resolve-SysPilotPromptVars` (~Zeile 9726).
- **`!/score`** Prompt-Bewertung (Klarheit/Kontext/Format) als
  KI-Job im Chat; generischer `Start-Job`-Runner für `!/`-Befehle.
- **Schreib-Profile** (PromptDC-Style): `Get-SysPilotTextProfiles`
  (8 Profile: E-Mail/Kurz/Erklären/Code/Social…), Rechtsklick-
  Submenü im Eingabefeld → Text umschreiben lassen.
- **Eigene Prompt-Verwaltung**: `herbert-user-prompts.json` hat
  `fav`/`uses`/`lastused`-Felder; Picker-Rechtsklick: Favorit
  toggeln, Export (JSON/MD/CSV via `Export-SysPilotUserPrompts`),
  Import (`Import-SysPilotUserPrompts`); `Set-SysPilotUserPromptFav`.
- **Proaktive Aktions-Hinweise** `Get-SysPilotChatActionHints`
  (~Zeile 9734): Keyword-Match der Nutzernachricht gegen den
  Aktions-Katalog (~30 Regex-Regeln, DE/EN, max. 2 Treffer,
  nur bekannte `Get-SysPilotKiActions`-IDs). Im Herbert-Chat UND
  GUI-Ki-Chat werden passende „Uebernehmen"-Buttons SOFORT unter
  der Nachricht gerendert — der User muss nicht erst nachfragen
  oder auf `<<<AKTION:>>>`-Marker schwacher Modelle warten.
  Zusätzlich fordert der `Get-SysPilotKiActionProtocol`-Prompt
  das Modell explizit auf, passende Aktionen proaktiv zu bieten.
- **Nicht erntebar** (User-Daten/Cloud-only, kein Bundle):
  SpacePrompts (API Pro-only), Prompt Book (Supabase-Projekt tot),
  Snack Prompt, Prompt Generator, AI-Prompt-Assistent, RCP,
  Gemini Folders, Toolbox for Claude, MagicPrompt, AutoGPT,
  AI Workspace Pro — allesamt persönliche Bibliotheken/Optimizer,
  SysPilot-Refiner + Bibliothek deckt die Funktion ab.

## Netzwerk-Robustheit & TV/Mobil-Sideload (0.9.5.0, verbindlich)

### Instabile Netze (Hotspot/Mobilfunk)
- **`Test-SysPilotInternet`** (Common.psm1): Online-Check OHNE HTTP —
  DNS + TCP 443 zu 1.1.1.1, 2s Timeout, 20s Cache (`$script:_netOkCache`).
- **`Wait-SysPilotInternet`**: wartet bis max 90s (Poll 5s) auf
  Wiederkehr — für Hotspot-Aussetzer. Gibt $true/$false zurück.
- **`Invoke-SysPilotHttpRequest`**: HTTP-Wrapper mit 3 Versuchen +
  exponentiellem Backoff (2s/4s/8s); `-OnRetry`-Scriptblock für
  eigene Logzeilen. Für kleine API-Calls (GitHub etc.) — NICHT für
  große Downloads (dafür SmartFileDownload-Kette).
- **Verdrahtet**: `Invoke-SysPilotSmartFileDownload` wartet VOR dem
  Download (`Wait-SysPilotInternet -MaxSec 90`), `Get-SysPilotGithubLatest`
  nutzt den Retry-Wrapper, `Invoke-SysPilotAiChat` wartet 45s wenn
  Cloud-Provider in der Kette und offline. Downloads sind ohnehin
  resume-fähig (aria2 `--continue` + Segmente mit 6 Resume-Retries).

### TV/Mobil-Sideload (`AiAssist.psm1`)
- **`Get-SysPilotTvApps`**: kuratierter Katalog — KodiRoll, VYPN,
  SquiffNet, StreamFlix, OTT, Downloader, FlixVision (mit
  VirusTotal-Warnung), TechDoctorUK/DocSquiffy, **SmartTube**
  (direkter APK `releases/download/latest/smarttube_stable.apk`),
  **Amazon_SYTV_Bridge.apk** (Fire TV) + **ATV_SYTV_Bridge.apk**
  (Android TV) — beide aus demselben `latest`-Tag, URLs dauerhaft
  gültig, **TroyPoint** als page-Quelle.
- **SmartTube-Reihenfolge ist KRITISCH** (in Guide + Herbert-Wissen
  dokumentiert): 1) Original-YouTube-App deinstallieren
  (Paket-Konflikt), 2) SmartTube installieren, 3) Bridge installieren.
  Bridge ist unsichtbar, routet nur YouTube-Intents/Alexa/Voice.
- **`Get-SysPilotTvLaunchers`**: Vergleich mit Preis/Optik — Monet
  (~10 EUR, Netflix-Look), Projectivy (~3 EUR), Wolf (kostenlos),
  App Starter Pro, ATV Launcher, FLauncher (FOSS). **Fire OS erlaubt
  KEIN Drittanbieter-Home** — Monet & Co. nur auf Android TV/Google TV.
- **`Show-SysPilotMobileSideload`**: Smartphone/Tablet-Guide —
  Android via ADB identisch zum TV; iOS ehrlich: nur AltStore PAL
  (App Store, kostenlos) → SideStore, Signaturen 7 Tage, kein direktes
  APK möglich. App-Quellen-Katalog mit QR-Code pro Quelle.
- **ADB-Funktionen sind geräteagnostisch**: `Connect-SysPilotTvAdb`
  (IP:5555, Android-TV-11+-Pairing, **`scan`** = `Find-SysPilotAdbDevices`:
  `adb mdns services` für Wireless Debugging + paralleler TCP-Scan
  Port 5555 im LAN-/24 auf dem Default-Route-Interface; klassifiziert
  per `Get-SysPilotAdbDeviceKind` → Fire TV/-Stick, Android TV/Box,
  Tablet, Smartphone), `Install-SysPilotTvApk` (3 Versuche +
  TV-Bestätigungs-Hint — `adb install` wartet auf den Dialog am TV),
  `Invoke-SysPilotTvDebloat` funktionieren für TV UND Android-Phone/
  Tablet unverändert.
- **Quellen-Katalog**: F-Droid (`f-droid.org/F-Droid.apk`, nur FOSS),
  Obtainium (GitHub-APK + Auto-Updates), Aurora Store (Play Store
  ohne Google-Account), APKMirror (signatur-geprüft), APKPure,
  Aptoide, TroyPoint (`troypoint.com` auch als Portal in
  `PortablePortalDefs`, Auto=$false).
- **`Find-SysPilotApkCandidates`** (TV-Setup-Menü `store`): echte
  APK-Downloads ohne Scraper — F-Droid (`search.f-droid.org` HTML →
  `/en/packages/<pkg>` → `api/v1/packages/<pkg>` →
  `f-droid.org/repo/<pkg>_<suggestedVersionCode>.apk`) + GitHub
  Releases (`search/repositories` → `releases/latest` → `.apk`-
  Asset) **+ Aptoide (`ws75.aptoide.com/api/7/apps/search`,
  `file.path`=direkte APK, Malware-Rank + Downloads) + TroyPoint
  (WP-JSON `wp/v2/posts?search=` → `.apk`-Links aus
  `content.rendered` extrahieren)** + TechDoctorUK (`techdoctoruk.com/api/apps`, 122 Apps,
  `url`=direkte APK) und DocSquiffy (`docsquiffy.com/api/downloads`,
  218 Einträge, `fileUrl`=direkte APK, `squiffixCode` im Desc) —
  beides echte JSON-APIs, 10min-Cache, nur `*.apk`-URLs (mediafire
  & Co. werden gefiltert)**. APKMirror/APKPure/APKCombo sind
  Cloudflare/JS-gekapselt und werden bewusst NICHT gescrapt —
  stattdessen `apkurl`
  (direkte URL → adb install) und `apkfile` (`Get-SysPilotTvLocalApks`
  scannt Downloads/Desktop/Dokumente nach *.apk).

### Herbert-Wissen (`Get-SysPilotHerbertKnowledge`)
- Kuratierte Wissens-Blöcke (TV/Mobil-Sideload, SmartTube-Reihenfolge,
  Launcher-Vergleich, Miniflux/RSS, KI-Provider, ADHS-Erklärstil),
  werden in den Chat-System-Prompt gehängt — Herbert erklärt
  Setup-Schritte proaktiv ADHS-gerecht (nummerierte Schritte, ein
  Schritt = eine Aktion, keine erfundenen Preise/Links).
- KiActions: `tv-setup` (Label/Desc um Smartphone/Tablet + Quellen +
  iOS-Hinweis erweitert), `mobile-sideload` (eigener Guide-Aufruf).
- Onboarding-„Was Herbert kann" um TV/Mobil-Sideload ergänzt.

### Weitere 0.9.5.0-Änderungen
- **WPF-Auswahl-Kontrast (verbindlich)**: markierte Items = milchig
  `#CCE4EAF2` + dunkle Schrift `#FF1E1E2E`. `ListViewItem`/
  `ListBoxItem`-Styles in ALLEN Fenstern; Zellen NIEMALS hardcodierte
  helle Foregrounds (vererben lassen); farbige Icons bei Bedarf
  vertiefen. `WpfMenu`/`WpfMultiSelect` in Common.psm1: Auswahl
  dunkle Schrift `#FF101018` auf Accent.
- **SoftwareCenter-Setup-Feld**: Katalog-Einträge haben `Setup` +
  `SetupLabel` (z.B. `omniroute`/`freellmapi`/`freelm`/`9router` →
  eigene Assistenten `Show-SysPilotOmniRouteSetup` etc.,
  `routersync` = Gesamtmenü-Fallback). Detail-Ansicht mappt Key →
  Assistent; unbekannte Keys = saubere Fehlermeldung.
- **SoftwareCenter-Toolbar (0.9.6.7)**: `BtnDlFind` + `BtnAppSearch`
  in `Show-SysPilotUpdateCenterWindow` (SoftwareUpdateCenter.psm1,
  XAML-Toolbar neben `BtnMore`, `$fc`-FindName-Liste, Click-Handler
  ~Z.5046). Rufen `Show-SysPilotDownloadFinder`/`Show-SysPilotAppSearchWindow`
  mit demselben Kontext wie die „Mehr"-Menue-Eintraege auf
  (SmartDownload lazy-import, `-Owner $ucw`). DL-Suche/App-Suche
  wurden aus der Haupt-GUI entfernt (Buttons, Handler,
  Tastatur-Navigation) — leben jetzt NUR im SoftwareCenter +
  Konsolen-Vollmenue.
- **Bordansagen separat**: `Get/Set-SysPilotHerbertAnnouncementsEnabled`
  (Default = ProcessHints-Status), GUI `ChkKiAnn`, Konsole
  `kiannouncements`, KI-Menü `ansagen`. Branding `PILOT HERBERT -
  FLUG 667` bleibt.
- **GUI Top-Ressourcenfresser**: sortierbar (RAM/CPU%/Name-Chips),
  RAM-% + echte CPU-% (Delta ÷ Kerne), rotierende Tipps, Fenster
  780px + Button-Leiste in ScrollViewer (Auto-Zeile fraß vorher
  den Platz), Item-Limit 15.

## Release-Checkliste (0.9.4.7 & nachfolgend)
1. **Syntax-Check** aller betroffenen Dateien (`[void][scriptblock]::Create((Get-Content $f -Raw -Encoding UTF8))`)
2. **Konsistenzprüfung**: Menü-Tags ↔ `Invoke-SysPilotTool`-Cases ↔ Toolbox-Keys ↔ GUI-Buttons
3. **Funktionsprüfung**: `SysPilot.ps1 -Tool '<key>'` für geänderte Tools
4. **Build**: `powershell -NoProfile -ExecutionPolicy Bypass -File build.ps1` → `installer-output\SysPilot-Setup-<Version>-x64.exe` + `SysPilot-<Version>-beta-portable.zip` (Version kommt aus `version.txt`)
5. **Artefakte verifizieren**: ZIP-Inhalt (SysPilot.ps1 nicht trivial klein, StorageCleanup.psm1 enthalten), Version korrekt
6. **Docs synchron**: version.txt, README, ROADMAP, INSTALL, release-notes.md, .clinerules, AGENTS.md
7. **Erst dann** (nach ausdrücklicher Freigabe): Commit → Push → `gh release create` mit Artefakten + GitHub-Beschreibung/README aktualisieren
8. Version nicht erhöhen, bevor Tests fehlschlagen

## Workflow beim Wiederstart auf stabile Version
- Vor jedem neuen Release prüfen: `git log`, `git tag`, `gh release list` → keine Dopplungen.

## Workflow beim Wiederstart auf stabile Version
1. `git reset --hard <Tag>`
2. Untracked Hindernisse löschen: `git clean -fd` (beachte Installer/Assets im installer-output!).
3. Dokumentation + AGENTS.md anpassen
4. Commit + Push

## Experimentelle Features
DNS-Manager und Smart Health Monitor sind nun in allen Oberflächen (Vollmenü, GUI, Toolbox) integriert und stehen zur Verfügung.

## GitHub-Fallback
Wenn GitHub MCP nicht funktioniert, nicht abbrechen: `scripts\github-fallback.ps1` für Commit und Push über PowerShell verwenden. Niemals force-pushen oder ohne Benutzerfreigabe releasen.

## Extensions-Manager: geloeste Probleme (Stand 0.9.5.0, verbindlich)

- **Chromium-Extension entfernen**: NIEMALS `ConvertTo-Json`-Rewrite auf
  `Secure Preferences`/`Preferences` - Edge-Dateien enthalten doppelte
  JSON-Schluessel (macroEnabled.12/macroenabled.12) und der Rewrite
  zerstoert zusaetzlich die protection.macs. Immer
  `Remove-SysPilotJsonPropertyText` (Common.psm1) fuer ROHE
  Text-Entfernung von `"<id>":<wert>` inkl. protection.macs-Reste,
  in BEIDEN Pref-Dateien. Backup `.syspilot-bak-<ts>` zuerst.
- **Laufender Browser ueberschreibt Removal**: Secure Preferences
  liegen im Browser-Speicher und werden beim Beenden
  zurueckgeschrieben. Vor dem Entfernen Browser-Prozesse schliessen
  (CloseMainWindow + Warten), sonst ist die Aenderung wirkungslos.
- **Store-IDs sind browser-spezifisch**: dieselbe Extension hat in
  Chrome/Edge/Firefox UNTERSCHIEDLICHE IDs (MetaMask: nkbihfbeo... vs
  ejbalbako...). Duplikat-Erkennung IMMER per normalisiertem Namen
  (`$normName` in Extensions.psm1) zusaetzlich zur ID.
- **Account-Sync-Schutz**: `Add-SysPilotExtensionInstallBlock`
  schreibt die ID in `HKCU\SOFTWARE\Policies\<Vendor>\<Browser>\
  ExtensionInstallBlocklist` (Werte 1..n) - verhindert Neuinstallation
  via Sync/Store. HKCU = kein Admin noetig. Firefox braucht eigene
  policies.json (nicht implementiert).
- **Benutzer-Blocklist**: `%LOCALAPPDATA%\SysPilot\ext-user-blocklist.txt`
  (IDs oder Namensfragmente) -> Get-SysPilotExtRisk flagged +80 KRITISCH.
- **WPF-Async-Muster** (verbindlich): Jobs in Runspace + EIN
  DispatcherTimer im FENSTER-Funktionsscope ($poll + $asyncJobs
  ArrayList). NIEMALS Timer/State in einer untergeordneten
  Scriptblock-Funktion ($runAsync) anlegen - dessen Scope stirbt beim
  Return, der Tick sieht $state nicht mehr -> stiller Haenger.
  GetNewClosure nur wenn noetig; $script:-Variablen in Closures
  divergieren (DrvStudio-Bug) -> Shared-State in Hashtable.
- **Add-SysPilotAssistantToWindow**: SetValue fuer DockProperty braucht
  ENUM ([Windows.Controls.Dock]::Bottom), keine Strings - sonst
  wirft die Funktion still $null (Panel erscheint nie!). Handler
  duerfen keine Funktions-Lokalen nutzen (Function returned) ->
  Kontext ueber $Win.Tag['_assistant'] (enthält Context, Suggestions,
  HerbertOpened). -AutoHerbert oeffnet Assistenten rechts automatisch.
- **Window-Lifetime**: WPF-Fenster IMMER mit ShowDialog() oeffnen;
  Show() ohne laufende Owner-Pump-Schleife = Fenster stirbt beim
  Prozess-Ende. Show-SysPilotHerbertAssistant oeffnet modal wenn kein
  sichtbarer Owner.

### Umbenennungen & Anzeigenamen (verbindlich)
- Code-Identifiers (Funktionsnamen, Tool-Keys, Dateinamen) duerfen bei
  Umbenennungen bestehen bleiben - sie sind unsichtbar.
- ANZEIGENAMEN muessen synchron umbenannt werden ueberall dort, wo sie
  nutzersichtig werden: Konsolen-Menue-Labels, WPF `Title=`/`Content=`/
  `ToolTip=`/`Desc=`, Toolbox-Eintraege, Fenster-Titel und die
  System-Prompts von KI-Assistenten (Herbert) - sonst "erzaehlt" der
  Assistent dem Nutzer alte Namen.
- `check-syntax.ps1` prueft automatisch auf veraltete Anzeigenamen in
  UI-Strings (`$retiredNames`-Liste dort pflegen). NAMEN-Befund =
  Check schlaegt fehl wie ein Syntaxfehler.

## Konsolen-UI-Fehlersuche & bekannte Baustellen (Stand 0.9.5.0, verbindlich)

### Windows-Terminal/ConPTY-Fallen (verbindlich)
- **Cursor-Positionierung zum Ueberschreiben ist UNZUVERLAESSIG**: Unter
  Windows Terminal/ConPTY kann der RawUI-Setter "erfolgreich" laufen, ohne
  die Position anzuwenden; selbst kernel32 `SetConsoleCursorPosition` wird
  von der PowerShell ConsoleHost beim naechsten Write-Host ueberschrieben
  (ConsoleHost cached den Cursor intern). Write-Host landet dann am alten
  Ort -> Inline-Redraws haengen Zeilen an (Duplikat-Spam, Klicks ins
  Leere). **Loesung: NIEMALS Cursor-Setzen + Write-Host fuer Redraws** -
  stattdessen `Clear-Host` + komplettes Neuzeichnen (Muster:
  Show-SysPilotArrowMenu/MultiSelect/Read-SysPilotYesNo); `$optRow` wird
  nach jedem Draw frisch gelesen.
- **`WriteConsoleOutput` (CHAR_INFO/Attribute) liefert unter ConPTY
  ERROR_INVALID_PARAMETER (87)** - nicht nutzbar. `WriteConsoleOutput-
  Character` (reiner Text) funktioniert, kann aber keine Attribute setzen.
- **`GetConsoleCursorPosition` (kernel32) liefert unter ConPTY FALSCH**
  (z.B. 0,0) - zur Verifikation nur `GetConsoleScreenBufferInfo`
  (`dwCursorPosition`) benutzen; der ist korrekt (externer Beweis:
  ReadConsoleOutputCharacter auf fremde Konsolen per AttachConsole+CONOUT$).
  Achtung: CSBI kann die GESETZTE Position melden, ohne dass Write-Host
  ihr folgt - als Verify ebenfalls nicht narrensicher.
- **`WriteConsoleInput`-Injection erreicht ConPTY-Apps oft NICHT**:
  synthetische Records werden von Windows Terminal nicht an die App
  durchgereicht. Fuer Live-Tests echte Maus/Tastatur benutzen
  (SetCursorPos erzeugt echte MOUSE_MOVEs), nicht auf Injection vertrauen.
- **Maus-Event-Koordinaten = Buffer-Koordinaten**: `$ev.Row/-Col` in
  Read-SysPilotMenuEvent sind absolute Screen-Buffer-Zellen, identisch zu
  CursorPosition.Y/X - nie Viewport-relative Werte annehmen.
- **Sichtbare Fenster finden**: `EnumWindows`+`GetWindowText` zeigt
  minimierte Fenster als RECT=-25600,-25600; `ShowWindow(hwnd,9)` +
  `SetForegroundWindow` stellt sie wieder her. UIA (`wins3.ps1`-Stil)
  liefert BoundingRectangle nur fuer sichtbare Fenster.

### Konsole live auslesen (Debug-Werkzeuge, Muster in %TEMP%)
- **Buffertext einer fremden Konsole**: `AttachConsole(pid)` +
  `CreateFile('CONOUT$')` + `ReadConsoleOutputCharacter` - liest exakte
  Buffer-Zeilen (Cursor-Position inklusive). Funktioniert auch wenn das
  Fenster minimiert ist.
- **Fensterinhalt visuell**: `PrintWindow(hwnd, hdc, 2)` -> PNG ->
  Windows.Media.Ocr (WinRT, -STA noetig) -> Text. Unabhaengig vom
  Buffer-Zustand, zeigt was der User wirklich sieht.
- **Prozess-Startzeiten pruefen, bevor man Bugs einer Codeversion
  zuordnet**: Module werden beim Prozessstart geladen - ein Langlaeufer
  kann monatelang ALTEN Code im Speicher haben (Fix wirkt erst nach
  Neustart des Tool-Prozesses, nicht nach Deploy).
- **Lange Scans/Inventare brauchen Statuszeilen**: `Get-SysPilotBrowserExtensionInventory`
  dauert ~15-20 s; ohne `[..] wird gescannt ...`-Zeile wirkt der
  Rescan-Loop wie ein Haenger (User-Beschwerde 0.9.5.0). Regel: jeder
  Block >3 s ohne UI-Feedback braucht eine Statusausgabe.
- **`Get-SysPilotBackupDir` (Common.psm1)** prueft Schreibbarkeit und
  faellt bei nicht-elevated Tool-Prozessen auf
  `%LOCALAPPDATA%\SysPilot\backup` zurueck - niemals hardcodiert nach
  `SysPilotRoot\backup` schreiben (Program Files = UnauthorizedAccessException).

### Aehnliche-Fehler-regel (verbindlich)
- Bei jedem Bug in einem Console-/UI-Mechanismus: **repo-weit nach demselben
  Muster suchen** (`git grep` nach CursorPosition, ReadConsoleInput,
  WaitForSingleObject, Write-Host-Redraws, GetNewClosure) und alle
  betroffenen Stellen ANPASSUNGSGERECHT mitfixen - nicht nur die eine
  gemeldete Stelle. Beispiel 0.9.5.0: `$((if`-Klammer-Bug und
  Array-im-Array-Return waren Einzelpunkte; CursorPosition-Falle war
  nur an einer Stelle, wurde aber als Systemic-Risk dokumentiert.
- **Module-Import-Warnung** "nicht genehmigte Verben" ist KOSMETISCH
  (PowerShell-Verbliste) - kein Handlungsbedarf, nicht mit Bugs verwechseln.
- **Runspace/Async-Ergebnisse (`EndInvoke`, `Receive-Job`)**: Die
  Output-Pipeline kann LECK-Objekte enthalten - jeder Helper-Aufruf in
  `try { Func } catch {}` OHNE Zuweisung gibt dessen Return-Wert an den
  Stream weiter (z.B. Usage-/Latency-/Cooldown-Helper in
  `Invoke-SysPilotAiChat`). Ergebnis-Hashtables daher IMMER filtern und
  das LETZTE nehmen: `$o | ?{$_ -is [hashtable]} | Select-Object -Last 1`.
  `-First 1` griff frueher den Leak an und zeigte dessen `Error`-Feld als
  "Fehler:" im Chat (Beobachtung 2026-12-08, "kein Positionsparameter
  gefunden ... Herbert"). Gefixt in Herbert-Poll (AiAssist.psm1) +
  Herbert-API `$finishChatAsync`; GUI-KiPoll nutzte bereits `-Last 1`.
  Zusaetzlich wurde der gesamte GUI-`$kiPoll`-Tick-Body (Ergebnis-
  Verarbeitung) in try/catch + `Write-SysPilotLog` mit
  ScriptStackTrace gehaertet — vorher konnte ein Leak/Exception den
  Tick still toeten.
- **DispatcherTimer-Tick-Handler**: Der GESAMTE Tick-Body gehoert in
  try/catch mit `Write-SysPilotLog "...: $($_.Exception.Message) |
  $($_.ScriptStackTrace)"` - Tick-Exceptions werden vom WPF-Dispatcher
  geschluckt (kein Crash, keine Fehlermeldung, nur fehlende Aktion).
  Standard: Helper im try-Block aufrufen, Catch loggt + optional eine
  sanfte Chat-/Status-Meldung. Nachruestung 2026-12-08: Herbert
  `$poll`-Tick (AiAssist.psm1) + GUI `$kiPoll`-Tick (SysPilot-GUI.ps1).
- **Deploy nach `C:\Program Files\SysPilot`** braucht Admin:
  `_sync_installed.ps1` oder einzelne `Copy-Item`; bei Devin-Sessions
  ohne Admin Rechte ueber `Start-Process -Verb RunAs` eskalieren
  (UAC-Prompt) - oder Devin selbst elevated starten.

## VPN / Opal-Router / Freifunk (verbindlich, Stand 0.9.5.5)
- **BEFUND (real beobachtet, 2026-02)**: Freifunk-Knoten (Gluon) koennen
  saemtliches VPN-UDP blockieren — OpenVPN UDP 1194 und WireGuard UDP
  51820 zeigen `rx_bytes=0` bei wachsendem `tx_bytes`. Kein MTU-, kein
  Auth-Problem: Pakete bekommen schlicht keine Antwort. Cloudflare WARP
  (WG, UDP 2408) ebenfalls tot. **TCP 443 kommt fast immer durch.**
- **Loesung**: VPNBook (kostenlos, kein Account) OpenVPN TCP 443, auf
  dem GL.iNet Opal als Gruppe `VPNBook` (group_id 11824) importiert;
  Tunnel `Primary Tunnel` (tunnel_id 10) via `vpn-client.set_tunnel`
  umgeschaltet — funktionierende Minimalform:
  `{enabled:true,tunnel_id:10,via:{type:'openvpn',client_id:X,
  group_id:Y}}` (via-Form kommt aus dem UI-Chunk
  gl-sdk4-ui-ovpnclient.common.js; `via.via` wie 'ovpnclient1' setzt
  der Server selbst).
  Gruppenzugang via `ovpn-client.set_group {group_id,group_name,
  username,password}` — die Parameternamen sind exakt so, sonst
  "parameter missing".
- **VPNBook-Fleet**: 20 TCP-Configs in Gruppe 11824 — je 10x TCP 443
  UND TCP 80 fuer de20/de220, fr200/fr231, uk205/uk68, us16/us178,
  ca149/ca196 (Download: vpnbook.com/api/openvpn?hostname=<host>&
  protocol=tcp443|tcp80&ip=<ip>).
  `ovpn-client.add_config` hat kein stabiles Params-Schema → Import
  zuverlaessig nur ueber UI-Upload (Browser-Injection via DataTransfer
  funktioniert, siehe BrowserOS-neo run + input[type=file]).
  `Get-SysPilotOpenVpnExpectedCountry` mappt vpnbook-<cc><nr> auf ISO
  (de→DE, uk→GB, us→US, fr→FR, ca→CA, ...).
- **VPNBook-Passwort rotiert ~woechentlich** — niemals raten:
  `Get-SysPilotVpnBookCredentials` scraped das aktuelle Passwort live
  von vpnbook.com/freevpn/openvpn; `Update-SysPilotOpalVpnBookAuth
  -Reconnect` updatet die Opal-Gruppe und verbindet den Tunnel neu.
- **Watchdog** `Watch-SysPilotOpalVpnFailover` (Cloudflare.psm1):
  prueft rx_bytes + Exit-IP-Land; bei Block rotiert
  `Get-SysPilotOpalVpnCandidates` automatisch — TCP-Configs ZUERST
  (proto-Feld aus ovpn-client.get_config_list, DE-Namen zuerst), dann
  UDP; nach erschoepfter Rotation einmal Passwort-Refresh, dann Tunnel
  aus. Zugang DPAPI in `%LOCALAPPDATA%\SysPilot\opal-auth.json`.
- **Opal-Fakten**: JSON-RPC `http://<opal>/rpc` (challenge → openssl
  passwd → sha256 → sid; `Invoke-SysPilotOpalRpc` kapselt das).
  `ovpn-client.get_group_list` liefert username/password IM KLARTEXT.
  Freifunk-Knoten ist NICHT remote rebootbar (Gluon-Design, kein
  Client-Admin). `repeater.connect` wechselt den Uplink-SSID.
- **Diagnose-Schnelltest**: `rx=0` + `tx>0` = UDP blockiert → TCP-
  Transport waehlen, nicht an MTU/Passwort schrauben. WireGuard-Apps
  sind UDP → im Freifunk nutzlos; **SquiffNet UND VYPN.net sind laut
  eigener Doku NUR WireGuard** (kein OpenVPN, keine exportierbaren
  Configs) → beide fuer TCP-Umgehung unbrauchbar, APK-RE ergaebig.
  **APK-Analyse liteapks/apktime (2026-12)**: SnapVPN + VPN Proxy
  Master = identische `co.allconnected`/ServerGuard-Engine —
  Serverliste/Configs verschluesselt + nur per `/mms/*`-API mit
  Device-OAuth (`*.nexovatica.com`), Protokolle ipsec/issr/xray →
  kein exportierbares OpenVPN-Material, APK-RE zwecklos. TurboVPN/
  HolaVPN Free ebenso geschlossen ohne Config-Export.
- **VPNJantit (NEU, 2026-12)**: DE-OpenVPN-TCP auf vpnjantit.com —
  Account `haber667` (Opan-Login) / OpenVPN-User
  `haber667-vpnjantit.com`, Gruppe `VPNJantit` (group_id 9014) auf dem
  Opal. Importierte Configs: `gr7.vpnjantit-tcp-992-fixed`
  (client_id 88522, LAEUFT, Tunnel-IP 192.168.7.217) und
  `gr7.vpnjantit-tcp-443-fixed` (88523, Port 443 wird vom Freifunk-
  Knoten DPI-gekappt → "Bad encapsulated packet length", nur Fallback
  fuer andere Netze). **WICHTIG: vpnjantit-Configs brauchen
  `data-ciphers AES-128-CBC` + `data-ciphers-fallback AES-128-CBC` im
  .ovpn** — OpenVPN 2.6 ignoriert `cipher` bei der Verhandlung, sonst
  "failed to negotiate cipher". Download-URL:
  `vpnjantit.com/download-openvpn.php?server=gr7` (ZIP mit allen
  Protokollen). **Free-Account laeuft nur 7 Tage** (hier bis
  2026-12-08), dann churned der Server → Account+Config muessen neu.
  Points-System: max 60 Free-Points/User (~30 Tage Premium), 360 Tage
  nur gegen Bezahlung. Username-Regel: letters+numbers, ≤14 Zeichen,
  domain-Suffix `-vpnjantit.com` wird automatisch angehaengt.
- **Herbert**: KiActions `vpn-fix` (Watchdog -Once) und
  `vpnbook-refresh` (Passwort + Reconnect, Risk=medium); Wissensblock
  „VPN / OPAL-ROUTER / FREIFUNK" in `Get-SysPilotHerbertKnowledge`.
- **Opal-Manager (0.9.5.7+)**: `Show-SysPilotOpalMenu` im
  VPN-Provider-Menue — Zugang einrichten/aendern (DPAPI),
  Tunnel-Status aller Tunnels, Config wechseln
  (`Get-SysPilotOpalVpnCandidates` TCP-first, `Set-SysPilotOpalVpnPeer
  -TunnelId`), WLAN-Verwaltung (`Get/Set-SysPilotOpalWifi`).
  **wifi.set_config-Schema (verifiziert gegen
  terraform-provider-glinet / glinet-client-go)**: `iface_name` =
  `default_radio0` (2G) / `default_radio1` (5G) — NICHT ra0/rax0;
  Passwort-Feld heisst `key` (nicht `password`); `encryption`
  (psk2), `hidden`, und bei Nicht-Gast-Ifaces MUESSEN `device`
  (radio0/1), `hwmode`, `txpower`, `random_bssid` aus
  `wifi.get_config → res[].{device,hwmode,txpower,random_bssid}`
  unveraendert mitgeschickt werden. `get_config`-Struktur:
  `res[]` = Radios mit `band` ("2G"/"5G"), `ifaces[]` (name, ssid,
  key, encryption, enabled, guest, hidden), `channels[]`.
- **Remote-Kataloge (0.9.5.7+, KEIN Release noetig)**:
  `Get-SysPilotRemoteCatalog` (Common.psm1) lädt
  `catalog/providers.json` + `catalog/apps.json` aus
  `raw.githubusercontent.com/Habermann76/SysPilot/main/catalog/`
  mit TTL-Cache in `%LOCALAPPDATA%\SysPilot\catalog-cache` und
  Fallback auf den eingebauten Katalog. `Get-SysPilotAiProvider-
  Catalog` und `Get-SysPilotUpdateCatalog` mergen Remote-Eintraege:
  bekannte Namen ueberschreiben Felder (Korrekturen ohne Release),
  neue werden angehaengt. **Neue Provider/Apps NUR noch in die
  catalog/*.json auf GitHub eintragen** — der eingebaute Katalog ist
  Fallback. Beim Aendern der Katalog-Struktur: Feldnamen =
  Property-Namen der Katalog-Objekte (providers: Name/BaseUrl/Model/
  Signup/Note/Kind; apps: Cat/Name/Desc/WingetId/Gh/Page/Url/NpmPkg/
  PipPkg/Setup/SetupLabel/Note/WingetSource/DetectPaths/DetectCmds).
- **Cumiland-Repo ist PUBLIC** (github.com/Habermann76/Cumiland) —
  Release-APK direkt sideloadbar; steht als erster Eintrag in
  `Get-SysPilotTvApps` (AiAssist, TV-Menue > Apps). Ko-fi-QR liegt
  in README + Profil-README (Habermann76/Habermann76).
- **Update-Persistenz**: Herbert-Chats + alle User-Daten liegen in
  `%LOCALAPPDATA%\SysPilot\` (herbert-chats, catalog-cache,
  opal-auth.json DPAPI, ai-assist.json, provider-Keys DPAPI) —
  Updates/Neuinstallationen ins Programmverzeichnis ueberschreiben
  nichts davon. Beim Hinzufuegen von Features NIEMALS User-Daten
  ins Installationsverzeichnis schreiben.
- **Chat-Verwaltung**: `Show-SysPilotHerbertChatsWindow` — Mouse-
  Dialog (Button „Chats" in Herbert, beide Modi): Einzellöschung,
  „älter als 7/30/90/365 Tage", „alle löschen" mit Confirm.
  Vollbild-Modus hat zusaetzlich LstChats-Selektion + Entf.
  Aktuell geoeffneter Chat ist markiert (offen).
- **Herbert-Wissensdatenbank (0.9.5.8-dev, `bc64a35`)**: lokaler
  Store `%LOCALAPPDATA%\SysPilot\herbert-knowledge\` (local.json +
  remote\*.json), Einträge topic/question/answer/tags/verified/
  author. **Team-Sync via privatem GitHub-Repo**: Layout
  `knowledge/<github-login>-<rechner>.json` pro Gerät — jeder
  schreibt nur die eigene Datei (keine Merge-Konflikte),
  GitHub-Collaborators = Zugangskontrolle, PAT DPAPI in
  ai-assist.json (KnowledgeRepo/KnowledgePatCipher/KnowledgeAuthor).
  `Sync-SysPilotKnowledge` = pull+push via REST (Contents-API,
  sha-Update). **Join-Wizard** `Show-SysPilotKnowledgeJoinWizard`:
  Repo-Link parsen → PAT-Seite öffnen → /user-Login als Autor →
  Repo-Zugriff mit Retry → erster Sync. **Owner-Setup**
  `Show-SysPilotKnowledgeOwnerSetup`: Repo per API anlegen +
  Collaborator-Anleitung. `Get-SysPilotHerbertKnowledge` hängt
  `Get-SysPilotKnowledgePromptBlock` an (12 neueste, gekürzt) —
  alle Chat-Pfade nutzen es automatisch. Menu: Herbert-API > [W]
  Wissen; KiActions wissen-sync/wissen-menu. Repo: privates
  `Habermann76/herbert-wiki` (knowledge/<login>-<rechner>.json).
  **Discord-Bot** `discord-bot/` (discord.py+aiohttp, self-hosted):
  /setup repo+channel mappen, Auto-Sync Embeds, /wissen-Suche,
  /status; config data/guilds.json, PAT pro Guild.
  **Falle:** `param
  $Input` ist die PS-Automatik-Variable — nie als Paramnamen
  verwenden (ConvertTo-SysPilotGithubRepo-Bug, gefixt);
  Invoke-RestMethod JSON-Arrays kommen als EIN Object[]-Element —
  in Invoke-SysPilotGithubApi explizit enumeriert (422-Fix).


## OmniRoute-Client-Setup (0.9.6.9, modules/AiClients.psm1, Key aiclients)
- Cline schreibt globalState.json aus laufendem VS Code zurueck: nur bei geschlossenem VS Code aendern.
- Kilo/OpenCode: Provider in kilo.jsonc bzw. opencode.json; auth.json allein reicht NICHT.
- Claude Code: ~/.claude/settings.json env (ANTHROPIC_BASE_URL ohne /v1 + AUTH_TOKEN); ANTHROPIC_API_KEY entfernen (Konflikt).
- Key mit nur 1 sichtbaren Modell ist eingeschraenkt (403 / models blocked) -> neuen anlegen: omniroute api api-keys post-api-keys.
- NIEMALS Platzhalter-Keys (sk_omniroute) eintragen; jede Einrichtung mit Testanfrage pruefen.
