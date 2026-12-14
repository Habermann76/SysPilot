# SysPilot — Roadmap

## Version 0.9.6.11

- ✅ DeepAI Code als installierbares KI-Tool (Herbert-Katalog, KI-Clients, Chat-Aktion) - fortsetzbarer Installer-Download, Signaturpruefung, Kosten-/Datenschutzhinweis
- ✅ Preisuebersicht aller angebotenen KI-Tools (Herbert-Aktion/Menue) und Preis-Tags im SoftwareCenter-KI-Apps-Katalog (60 Eintraege) inkl. Detailansicht mit Preisquelle
- ✅ Preiszeilen im OmniRoute-Tool-Installer vor jeder Installation
- ✅ `version.txt` = 0.9.6.11

## Version 0.9.6.10

- ✅ KI-Tools mit OmniRoute stehen jetzt in Herberts Menue (Herbert-Chat und KI-Assistenz) statt als Button in der Hauptoberflaeche
- ✅ Installationspruefung: Node.js, VS Code, OmniRoute, Claude Code und Erweiterungen - Fehlendes wird nach Rueckfrage installiert, Anbieter mit eigenen API-Keys eingetragen
- ✅ OmniRoute: Gratis-Modelle anzeigen, Modelle automatisch abrufen und synchronisieren
- ✅ Herberts Providerliste: Modelle abrufen, Filter "Nur kostenlose", taeglicher Auto-Sync
- ✅ Behoben: "OmniRoute (lokal)" war in Herberts Providerliste nicht erreichbar (Key und Wartezeit)
- ✅ `version.txt` = 0.9.6.10

## Version 0.9.6.9

- ✅ KI-Tools mit OmniRoute pruefen, einrichten und reparieren (Cline, Kilo Code, OpenCode, Claude Code, Copilot) - als Button, im Menue, in der Toolbox und als Herbert-Chat-Aktion
- ✅ `version.txt` = 0.9.6.9

## Version 0.9.6.8

- ✅ **WiseCare365-Modul**: `modules/WiseCare365.psm1` (6 Tabs,
  23 Untertools), Doku in `docs/wisecare365/`
- ✅ **PcSuite erweitert**: WiseCare365-kompatible Reinigungsdurchläufe
- ✅ **Router-Sync**: Provider in OmniRoute + FreeLLMAPI sichtbar
- ✅ `version.txt` = 0.9.6.8

## Version 0.9.6.7

- ✅ **MCP-Haertung**: streamable-http-Timeout-Fix (HttpClient,
  frueher Abbruch), Katalog-Warmup + Disk-Cache (24h/12h),
  Dedupe ~1.935 Server, Kategorie-Filter, Tools-Cache 30min
- ✅ **MCP-Install-Fallback**: `Resolve-SysPilotMcpInstallTarget`
  — GitHub-Katalogeintraege (z.B. chrome-devtools-mcp) werden
  ueber die offizielle Registry per `npx -y` installiert
- ✅ **„Alle Remote" im Hintergrund-Job** (kein UI-Blockade
  mehr), Cache-Checks gelockert, Doppel-Klick-Guard
- ✅ **Chat-Fixes**: `-Last 1`-Runspace-Leak in 3 Polls,
  Timer-Tick try/catch + StackTrace-Logging
- ✅ **Proaktive Chat-Aktionen**: `Get-SysPilotChatActionHints`
  (~30 Regeln DE/EN) — Uebernehmen-Buttons sofort in beiden
  Chat-UIs, System-Prompt fordert AKTION-Marker
- ✅ **GUI-Cleanup**: CareCenter komplett entfernt;
  DL-Suche + App-Suche → SoftwareCenter-Toolbar
- ✅ **PC-Werkstatt**: WiseCare365-inspirierte 6-Tab-Suite
  (`PcSuite.psm1`, Key `pcsuite` in allen 3 Oberflaechen)
- ✅ **CareCenter endgueltig geloescht**: Closure-Scope-Falle in
  Helper-Funktionen (GetNewClosure captured Helper-Scope,
  nicht Caller) — `CareCenterWpf.psm1` + `CareCenter.psm1`
  entfernt, 15 benoetigte Systempflege-Funktionen in
  `PcSuite.psm1` uebernommen, Lektionen in AGENTS.md
- ✅ `version.txt` = 0.9.6.7

## Version 0.9.6.6

- ✅ **OneAIAPIKey überall**: OpenCode (19 Modelle, 8
  Uncensored, reasoning:false-Fix), FreeLLMAPI (key_id 92,
  21 Modelle), OmniRoute (provider_node + connection,
  enc:v1:-Verschlüsselung), SysPilot-Katalog aktualisiert
- ✅ **KiAction `oneai-opencode-setup`**: schreibt opencode.json
  automatisch (BOM-frei, Backup), Key-Check + Key-Seite,
  ADHS-Anleitung — live verifiziert
- ✅ **OpenCode im ki-apps-Katalog** (Anomaly.OpenCode) +
  Post-Install-Setup-Frage
- ✅ **Video-Tipps**: BuildWithAI-OneAIAPIKey-Video gepinnt
- ✅ **Windows-Tipps & HowTos**: Guide-Topic `windows`
  (33 Links aus Browser-Bookmarks), Hub = 15 Themen
- ✅ **KiAction `windows-guides`** + Herbert-Wissensblock
  (Problem→Tool-Mapping, SysPilot-Modul-Querverweise,
  Ehrlichkeits-Regeln)
- ✅ `version.txt` = 0.9.6.6

## Version 0.9.6.5

- ✅ **Herbert-Wissen „TV-Apps"**: Cumiland + Rumbland komplett
  bekannt (Pfade, Build, Deploy, Release-Flow, Self-Update,
  AGENTS.md-Pflicht)
- ✅ **KiActions**: `tv-apps-status`, `rumbland-deploy`,
  `cumiland-deploy` (Build+Install+Neustart per adb)
- ✅ `tv-apps-status` live verifiziert
- ✅ `version.txt` = 0.9.6.5

## Version 0.9.6.4

- ✅ **Sat/DVB-S2 + Starlink**: neues Guide-Links-Thema
  (16 Links): Montage/Ausrichtung (ADHS-Anleitungen),
  T90/Torodial- + Multytenne-Tests, Starlink DE-PDFs,
  sat4all-Forum, idealo-Preis
- ✅ **EINKAUF/TEST/PREIS/FORUM-Links** in allen Themen
  (retro, r36s, enigma2, netzwerk, medien, camci)
- ✅ KiAction `sat-guides`, Hub = 14 Themen
- ✅ Herbert-Wissen: Sat-Montage-Reihenfolge + Starlink
- ✅ `version.txt` = 0.9.6.4

## Version 0.9.6.3

- ✅ **Wissen & Anleitungen**: Guide-Links-System
  (`Get-SysPilotGuideLinks`/`Show-SysPilotGuideLinks`) +
  Hub `Show-SysPilotAnleitungenMenu` in allen 3 Oberflächen
- ✅ 13 Themen: Bestands-Links (kali, enigma2, androidflash,
  sideload, netzwerk, powershell, git, medien) + neu
  vibecoding, camci (Diablo Cam WiFi), retro, r36s, roms
- ✅ Herbert-Wissensblock (Retro/R36S/ROMs/Diablo-Cam) +
  5 KiActions (anleitungen, retro-guides, r36s-guides,
  roms-guides, camci-guides)
- ✅ Quellen: Browser-Bookmarks + Web-Recherche
- ✅ `version.txt` = 0.9.6.3

## Version 0.9.6.2

- ✅ **Team-Wissen direkt erreichbar**: Hauptmenuepunkt
  "HERBERT-WISSEN + TEAM", KI-Menue-Eintrag in der GUI,
  `-Tool wissen`-Case in SysPilot.ps1
- ✅ `version.txt` = 0.9.6.2

## Version 0.9.6.1

- ✅ **Discord-Bot-Setup-Assistent**: `Show-SysPilotDiscordBotSetup`
  legt `herbert-discord-bot`-Repo per GitHub-API an
  (bot.py + devcontainer.json + .gitignore), 5-Schritte-
  Dialog mit Auto-Oeffnen von Codespaces/Discord-Portal,
  Ja/Nein-Mausbestaetigung, jederzeit fortsetzbar;
  Wiki-Eintraege im Discord-Channel als Embeds + /wissen
- ✅ Menu `[B]` im Wissen-Menue + KiAction `discord-bot`
- ✅ `version.txt` = 0.9.6.1

## Version 0.9.6.0

- ✅ **Stabilitaets-Release**: Herbert-Chat-Buttons + alte Chats
  + UTF-8, Agenten editierbar (Pins/Fusion), Auto-Select fuer
  Act+Plan, Prompt-Import (3268), Download-Abbruch + HTML-Schutz
  + mega.nz-Handling, winget-Selbstheilung + DO-Fortschritt-Fix,
  Konsole-Klickzonen (ConPTY), dunkle Combos
- ✅ `version.txt` = 0.9.6.0

## Version 0.9.5.20

- ✅ **Auto-Fix fuer alle fehlgeschlagenen Updates**: Checkbox
  startet Queue - jeder Eintrag mit voller Herbert-Behandlung
  (KI-Analyse, PM-Fallback, Befehle, SmartDownload), Stopp per
  Abhaken
- ✅ `version.txt` = 0.9.5.20

## Version 0.9.5.19

- ✅ **VT-Auto-Check bei jedem Download**: Invoke-SysPilotFileDownload
  zeigt [VT] CLEAN/SUSPICIOUS/MALICIOUS (x/y Scanner) in der
  Konsole - deckt Updates, Tools, Treiber, SmartDownload,
  Selbstupdate ab; SHA256-Session-Cache
- ✅ `version.txt` = 0.9.5.19

## Version 0.9.5.18

- ✅ **VirusTotal-Fenster (WPF)**: API-Key-Eingabe (PasswordBox,
  DPAPI), Verbindungstest, Datei-/URL-/Hash-Scan als
  Hintergrund-Job; SoftwareCenter > Mehr > Virenschutz +
  Toolbox-Eintrag
- ✅ **Fix**: DPAPI-System.Security auf Modulebene + Common.psm1
  im Scan-Job (Key-Erkennung repariert)
- ✅ `version.txt` = 0.9.5.18

## Version 0.9.5.17

- ✅ **MCP-Security**: IoC-Sweep (MIOU/Beretta) + npm-Supply-Chain-
  Check (Alter, Install-Skripte); Checkup-Item "KI-Sicherheit",
  KiActions mcp-security + gguf-scan
- ✅ **GGUF-Security-Scan**: Payload-Overlays (PE/ELF/Mach-O/ZIP)
  + Chat-Template-Injection (Malspark); Auto-Check nach HF-Download,
  Scan aller Modelle
- ✅ **VirusTotal-Integration**: API-Key DPAPI, Hash-Lookup,
  Upload <32MB, URL-Scan; SmartDownload-Auto-Check,
  SoftwareCenter > Mehr > Virenschutz
- ✅ **Newsletter-Center**: E-Mail->RSS-Bruecken (KTN, Feedomo,
  LetterFeed/IMAP), Abo-Portale (einnews, USER.ID,
  Bundesregierung u.a.), Picks DE+EN, LetterFeed-Docker-Setup
- ✅ `version.txt` = 0.9.5.17

## Version 0.9.5.16

- ✅ **Herbert-Skins**: Schriftart/-groesse/-stil, alle Farben,
  Hintergrund, Bild — 5 Presets + JSON-Skins, live wechselbar
  (!/skin, !/skinformat)
- ✅ **Herbert-Addons**: .psm1-Dateien in herbert-addons\ werden
  automatisch in den Runspace geladen (!/addons, !/addonformat)
- ✅ **HERBERT-ADDONS.md**: Anleitung + KI-Prompts
- ✅ `version.txt` = 0.9.5.16

## Version 0.9.5.15

- ✅ **Herbert-Agenten**: Agent-Profile (Persona, Provider/
  Modell-Pin, Rolle act/plan, Fusion, Keywords) — 9 eingebaute
  + eigene via herbert-agents.json; Agenten-Manager-Fenster
  Show-SysPilotHerbertAgentsWindow + Chat-Button
- ✅ **Pro-Agent-Gedaechtnis**: !/remember, !/memories,
  !/forget, !/agent, !/agents
- ✅ **Fusion-Agent**: guenstiger Entwurf (Plan-Route) +
  staerkere Pruefung (2-stufig, Devin-Style)
- ✅ **`!/browse <url>`**: Browser-MCP (neo) Seiten lesen +
  KI-Zusammenfassung ins Chat
- ✅ **Lifecycle-Hooks**: UserPromptSubmit aus
  hooks.v1.json (Devin/Claude-kompatibel), 4s-Timeout
- ✅ **Open-SysPilotTarget-Guards**: URI-Schemes ohne Handler
  + fehlende AppX-Pakete blockieren den "unbekannte
  Anwendung"-Dialog; ~10 restliche Start-Process-URLs
  umgestellt
- ✅ `version.txt` = 0.9.5.15

## Version 0.9.5.14

- ✅ `Open-SysPilotTarget` (Common.psm1): explorer-Delegation
  fuer Shell-Opens unter Admin — ~140 Aufrufe umgestellt
- ✅ KI-Fehlerzaehler: nur [ERROR]/[WARN]/Exception, kein
  INFO-Failover-Rauschen
- ✅ Prompt-Quellen [EXTERN] in Show-SysPilotPromptBibliothek
- ✅ `version.txt` = 0.9.5.14

## Version 0.9.5.13

- ✅ **Android-Flash-Assistent**: `Show-SysPilotAndroidFlashMenu`
  + `Get-SysPilotAndroidFlashTools` — Bootloader/fastboot,
  SoC-Wege (Odin, Mi Unlock, BROM/mtkclient, EDL 9008, SPD,
  Realme), TV-Boxen (Amlogic/AllWinner/Rockchip,
  CoreELEC/LibreELEC/EmuELEC), ROM-/Firmware-Katalog,
  Treiber, Platform-Tools, Backup-Decrypt-Guide
- ✅ **Enigma2-Assistent**: `Show-SysPilotEnigma2Menu` —
  Image-Quellen (OpenPLi/OpenATV/OpenViX/EGAMI), Flash-Wege
  (USB/Online/Rescue/Multiboot), EPG (EPGshare/tvheadend/
  Vavoo), Kodi, Tools/Foren, Cardsharing (OSCam/CCcam/C-Line,
  Diablo Wireless/WiFi, Pay-Server) + Recht/Risiken
- ✅ KiActions `android-flash` + `enigma2`
- ✅ 10 Herbert-Wissenseintraege (team-synct)
- ✅ `version.txt` = 0.9.5.13

## Version 0.9.5.12

- ✅ **Metasploit-Manager**: `Show-SysPilotMetasploitMenu` +
  `Get-SysPilotMetasploitStatus` — Install (Win-Installer/
  Kali-WSL/Docker), msfconsole-Start, msfvenom-Generator,
  handler.rc-Generator, 8 Guides, Lab-Ziele, Ethik-Hinweis
- ✅ KiActions-Eintrag `metasploit` + SecLab-Menuepunkt
- ✅ 4 Herbert-Wissenseintraege (team-synct)
- ✅ `version.txt` = 0.9.5.12

## Version 0.9.5.11

- ✅ **Prompt-Bibliothek**: `PROMPT-BIBLIOTHEK.md` (30
  Prompts, 8 Kategorien, aus „Die Claude AI Bibel"
  Anhang A) + Menuepunkt `[B]` im Herbert-API-Menue —
  anzeigen, kopieren, als Herbert-Schnellfrage oeffnen
- ✅ Parser `Get-SysPilotPromptBibliothek` +
  `Show-SysPilotPromptBibliothek` (Arrow-Menues,
  Clipboard, Invoke-SysPilotAiChat-Integration)
- ✅ `version.txt` = 0.9.5.11

## Version 0.9.5.10

- ✅ **npm allowScripts Auto-Fix**:
  `Invoke-SysPilotNpmInstallGlobal` erkennt blockierte
  Install-Skripte, merged in user+global .npmrc, retrytet —
  in allen npm-Pfaden (PM-Upgrade/-Install, OmniRoute,
  9router, Katalog)
- ✅ `version.txt` = 0.9.5.10

## Version 0.9.5.9

- ✅ **Provider-Katalog**: Packet AI (Token Factory,
  Free bis 16.12.2026), 100MillionSeek (DeepSeek V4.1 Flash
  free), CoArena — lokal kuratiert + Remote-Katalog
  providers.json (138), Sync Herbert/OmniRoute/FreeLLMAPI
- ✅ **TV-Katalog**: Rumbland neu; APK-Links v0.1.4
- ✅ **Miniflux-Codespaces**: Menuepunkt exportiert
  devcontainer.json + docker-compose.yml
- ✅ `version.txt` = 0.9.5.9

## Version 0.9.5.8

- ✅ **Herbert-Wissensdatenbank**: lokaler Store
  `%LOCALAPPDATA%\SysPilot\herbert-knowledge\` mit
  verified-Flag; `Get-SysPilotHerbertKnowledge` injiziert die
  neuesten Eintraege in den System-Prompt (alle Chat-Pfade)
- ✅ **Team-Sync via GitHub**: privates Repo,
  `knowledge/<login>-<rechner>.json` pro Geraet (keine
  Merge-Konflikte), PAT DPAPI, REST-API pull/push;
  Beitritts-Assistent + Owner-Setup im Wissen-Menue
  (`KiActions wissen-sync/wissen-menu`)
- ✅ **Chats verwalten**: `Show-SysPilotHerbertChatsWindow`
  — Einzellöschung, älter-als-X-Tage, alle; Button in der
  Herbert-Toolbar (beide Ansichten)
- ✅ **discord-bot/**: discord.py-Bot fuer Team-Server
  (`/setup`, Auto-Sync-Embeds, `/wissen`-Suche) — im Repo,
  self-hostbar
- ✅ **Fixes**: FreeLLMAPI Session-Token via
  `/api/auth/desktop-session` (kein cmdline-Token mehr);
  PS5.1-JSON-Array-Sha-Fix in `Invoke-SysPilotGithubApi`;
  `$Input`-Automatikvariablen-Falle
- ✅ `version.txt` = 0.9.5.8

## Version 0.9.5.7

- ✅ **Remote-Kataloge**: `catalog/providers.json` (135) +
  `catalog/apps.json` (223) auf GitHub — Provider/Apps ohne
  Release pflegbar (`Get-SysPilotRemoteCatalog`, TTL-Cache,
  Fallback eingebaut)
- ✅ **Opal-Manager**: `Show-SysPilotOpalMenu` im VPN-Menue —
  Tunnel-Status, Config wechseln (TCP-first), WLAN-Verwaltung
  (`wifi.set_config`-Schema verifiziert)
- ✅ **Cumiland-Sideload**: eigener APK-Release in
  `Get-SysPilotTvApps`; Repo public
- ✅ **Spenden-Dialog**: bei jedem Start (8s Delay,
  kein Auto-Close, Skip bei Gaming)
- ✅ `version.txt` = 0.9.5.7

## Version 0.9.5.6

- ✅ **VPN-Fleet ausgebaut**: ProtonVPN Free (Opal-Gruppe 87600,
  9 TCP-Configs, unlimited, live getestet); Notfall-Fleet
  (Gruppe 93959, 13 oeffentliche telexy.net-TCP-Configs,
  untrusted — Notfall-only); VPN-Recherche (Free-TCP-Optionen
  erschoepft, FastestVPN-Lifetime-Deal notiert)
- ✅ **TV-VPN per ADB**: OpenVPN for Android auf Sony Bravia
  installiert + 24 Profile importiert; ADB-Fallen dokumentiert
  (Push-Limit, Sleep-Drops, MediaStore-Import-Intent)
- ✅ **Laptop-Configs**: 24+13 .ovpn in OpenVPN-GUI-Ordner,
  28 Proton-WireGuard-Configs generiert
- ✅ **Opal-RPC**: `ovpn-client.get_group_list / get_config_list
  / set_group / set_config / remove_group` — Gruppenverwaltung
  ohne UI-Upload
- ✅ **Notfall-Fleet-Automation**: `Get-SysPilotPublicVpnServers`
  (telexy-API), `Save-SysPilotPublicVpnFleet` (Download + Laptop
  + TV-ADB), `Show-SysPilotPublicVpnFleetMenu` im VPN-Menue
- ✅ **Zubehoer-Shopping**: `Invoke-SysPilotShopResearch` +
  `Show-SysPilotZubehoerMenu` (TV-Setup-Menue) — Fernbedienung
  (Air-Mouse/Gyro/Tastatur/BT/Akku), USB-Stick, WLAN-Adapter,
  Opal-Zubehoer/Deals, eigene Suche; verifizierte Shop-SUCHlinks
  (idealo, HardwareSchotte, geizhals, Amazon, AliExpress, Temu)
  + Pflicht-Risiko-Hinweis
- ✅ Herbert-Wissen: kompletter VPN/Opal/ADB/Shopping-Block
- ✅ `version.txt` = 0.9.5.6

## Version 0.9.5.5

- ✅ **Herbert-API Idle-Lifecycle**: Auto-Stopp nach
  `ApiIdleMinutes` (Default 30, 0=aus), `-Tool herbertwake`
  als On-Demand-Wecker, Claude-Shortcut mit Wake-Aufruf —
  kein permanenter Idle-Prozess
- ✅ **Internet-Diagnose**: `Invoke-SysPilotAiChat` markiert
  Totalausfall mit `INTERNET OFFLINE` (Test-SysPilotInternet)
  — Netz weg vs. Provider down unterscheidbar
- ✅ **VPN-Diagnose**: Pre-Flight-Internet-Check vor Connect,
  Post-Connect-IP-Vergleich (25s), `Get-SysPilotOpenVpnExpectedCountry`
  (~60 Profile → ISO, Exit-IP-Land-Mismatch-Warnung in
  `vpn-status`/`vpn-connect`)
- ✅ **VPN-Profil-Tuning**: `New-SysPilotOpenVpnStableProfile`
  (.ovpn: tun-mtu 1400, mssfix, fragment, DNS 1.1.1.1, persist),
  Batch-Tuning + `-InPlace` (.orig-Backup) für .ovpn +
  WireGuard .conf (MTU 1280, PersistentKeepalive 25)
- ✅ **TV-Setup**: USB-Stick-Recherche via Herbert
  (`Show-SysPilotTvUsbAdvice`, ADB-Modell-Erkennung, nur
  verifizierte idealo/HardwareSchotte/geizhals-Such-URLs,
  klickbare Links), Live-Download-Balken (`\r`-Überschreiben),
  klickbare Retry/Abbruch-Pfeilmenüs, WPF-Input für IP/Pairing,
  `INSUFFICIENT_STORAGE`-Hinweis
- ✅ **UI**: Menü-Selektion `#FF3A3A55`+SemiBold (Cyan/Blau-
  Varianten unleserlich), Toolbox-Buttons 1:1 Main-GUI-Style,
  Unapproved-Verb-Warnungen unterdrückt
- ✅ `version.txt` = 0.9.5.5

## Version 0.9.5.4

- ✅ **Der eine Herbert**: Vollbild im GUI-Prozess (kein
  separater `herbertfull`-Prozess), persistente Runspaces pro
  Oberfläche (Modul-State bleibt zwischen Nachrichten),
  geteilter State in `%LOCALAPPDATA%\SysPilot\*.json` —
  GUI/Vollbild/Konsole/API sehen denselben Stand
- ✅ **Herbert-API**: AutoStart-Pfad-Quoting gefixt, SSE-
  Status-Streaming (`syspilot_status`-Events + `syspilot_result`
  in `/v1/chat/completions` und `/v1/messages`), Secret-Storage
  auf DPAPI (`System.Security.ProtectedData`, `D1:`) —
  `ConvertTo-SecureString` scheiterte im versteckten Prozess,
  26 Secrets migriert; `Sync-SysPilotHerbertApiToTools` trägt
  Key + Endpoint in Continue/Claude-Shortcut/MCP-Configs ein
- ✅ **Live-Mitlesen**: Sekunden-Counter im „Denke nach"-Trail,
  Provider/Modell/Timeout/Fallbacks live, effektive Route
  (cloud/lokal), `reasoning_content`-Extraktion, Reasoning-
  Ranking (+25/+10) + `[denkt]`-Badge/Filter, TTS-Modelle demotet
- ✅ **Vollbild-Parität**: Route-Picker, Plan/Act-Reihe
  (geteilt), Mic/Lausch/Spricht, copybare Nachrichten
- ✅ **Provider-Kette**: `ai-provider-failures.json` (15min,
  datei-übergreifend), Health-Tot-Skip (<6h), globales
  Fail-Open, 413-Payload-Retry (System ≤8KB, History opfern,
  <48KB), Timeouts 240s, adaptive Deckel 180/210s,
  Herbert-react-Notiz bei Provider-Umwegen
- ✅ **Kritische Fixes**: Event-Handler-Scope-Verlust →
  `$st`-Hashtable-State, `Show()+return` → `PushFrame`,
  Vollbild `$modDir`/`BtnFs`-Crash, Copybar via TextBox +
  Kopieren-Button, ComboBox-Lesbarkeit im dunklen Theme
- ✅ `version.txt` = 0.9.5.4

## Version 0.9.5.3

- ✅ **Live-Scan-Streaming**: Checkup über ConcurrentQueue
  (`$ps.Output` puffert komplett — echter Bug), Fortschritts-
  Marker „Pruefe X (i/n)" + bestimmter Balken; Softwarecenter-
  Heartbeat für PM-Job-Laufzeiten
- ✅ **Update-Scan-Fixes**: „0 Updates insgesamt"-Scope-Bug,
  String-Müll-Filter (nur Objekte mit Id als Rows)
- ✅ **Megastore-Sortierung**: „Sonstige" 4613 → 0 — scoop-
  Manifest-Beschreibungen (`Get-SysPilotScoopManifestMap`,
  4971 Pakete), Keyword-Heuristik über Bestandsindex,
  Herbert-KI ProviderMode-aware (`local`/`auto`/`cloud`),
  llama.cpp 8390 (Vulkan/CUDA/ROCm) vor Ollama, Round-Robin
  ≤12 Provider, toleranter Parser, Fail-Streak 3
- ✅ **Megastore-Icons**: 44px, `size=128`/`sz=128`-Quellen,
  Monogramm-Fallback
- ✅ **llama.cpp**: Backend-Auto (Vulkan/CUDA/ROCm/SYCL/OpenVINO/
  CPU, `-ngl 99`), `Get-SysPilotLlamaHardwareProfile` +
  `Get-SysPilotLlamaModelSuggestions` (uncensored/abliterated/
  heretic, Vision-markiert), mmproj-Autoerkennung + `--mmproj`
- ✅ **Spenden-Dialog** (GUI-Header): QR Ko-fi
  (ko-fi.com/Habermann76, einmalig+monatlich) + Stripe;
  DONATE.md/README Ko-fi-Sektion
- ✅ **SysPilot-Icon**: Doppeldecker `assets/syspilot.png/.ico`,
  GUI/Tray/Installer (`SetupIconFile`)/Portable
- ✅ **Fireflies Talk** `[F]` im Voice-Menü (Desktop-App-
  Dictate, ehrlich vs. API gekennzeichnet)
- ✅ `version.txt` = 0.9.5.3

## Version 0.9.5.2

- ✅ **Herbert-Ersteinrichtung**: echtes Installations-Log (schwarze
  Konsole, gruener Consolas-Text), Indeterminate-Progressbar,
  Schritt-Status + Heartbeat bei stillen Installern, sofortige
  Modul-Bereitschaftsmeldung
- ✅ **Megastore**: Checkbox-Dock-Bug gefixt (attached property
  `DockPanel.Dock` via `SetValue`)
- ✅ **README/Docs**: neue Screenshots (Softwarecenter, Megastore,
  Herbert-Chat), Camomile-Tabelle +12 Zeilen, `version.txt` = 0.9.5.2

## Version 0.9.5.1

- ✅ **Provider-Katalog 134 Eintraege**: OmniRoute-Registry-Portierung
  (~60 Bezahl-Provider OpenAI-kompatibel + Free-Router + Keyless:
  Kilo Gateway, OVH)
- ✅ **Best-Model-Selection** (`Get-SysPilotAiRankedModels`):
  Live-Ranking der /models-Listen (Kostenklasse, :free-Varianten,
  Kontext, Groesse) + Rate-Limit-Modell-Fallback vor Provider-Wechsel
- ✅ **Modell-Cooldowns** (ai-model-cooldowns.json, 15min, 429/Quota)
- ✅ **Smart Budget** (`Get/Set-SysPilotAiBudgetMode`, smart/sparsam/
  qualitaet/aus) + globales Monats-Token-Budget + TokenCapMonthly pro
  Provider; Nutzung aus ai-usage.json
- ✅ **Modell-Scope** (AllowedModels, Prefix-Match) + Masked-Key-
  Anzeige/Reveal + Monats-Nutzungsanzeige im Provider-Detail
- ✅ **Voice** (an/ausschaltbar): Voice-Chat (ffmpeg-Aufnahme →
  /audio/transcriptions → Chat → /audio/speech oder System.Speech),
  Sprachausgabe-Toggle im Text-Chat, TTS-Engine-Wahl
- ✅ **Non-Chat-Endpoints**: + /audio/speech; Key-Dateien-Filter
  für TTS/Search-APIs
- ✅ **SysPilot Extension Manager** (extension-manager/, MV3 +
  chrome.management): Liste/Suche/Enable-Disable/Remove, HTML-
  Export/Import, SysPilot-Button + CleanSweep-Eintrag + KiAction
- ✅ **Browser-URL-Protokolle** (chrome://, edge://, brave://,
  chromium://) als HKCU-Handler
- ✅ **Router-Sync Modell-Plan**: usable-providers.json mit
  model+models-Fallback-Kette in allen 4 Syncs
- ✅ `version.txt` = 0.9.5.1

## Version 0.9.5.0

- ✅ **Download-Portale & Web-Kataloge**: 17 Portale (DE+EN) als
  `[Portal]`-Apps + Update-Center-Liste; Ninite vollautomatisierbar
  (160 Apps, stiller Installer); `Get-SysPilotWebSourceVersions` mit
  automatisierten Versionen (Ninite/MajorGeeks/Uptodown/FOSSHub) +
  13 manuellen Portalen, letzte Update-Ketten-Stufe
- ✅ **KI-Suche & KI-Version**: `Start-SysPilotAiSearch` Engine-Menü
  (Perplexity/Duck.ai/Gemini/Copilot), `Get-SysPilotAiPortalHint`
  headless pollinations.ai (kostenlos, kein Key) — „KI-Angabe"-Label
- ✅ **KI-Apps-Kategorie**: 57 Tools im Katalog (lokale LLMs,
  Desktop-Clients, Agenten/CLI, Exoten: PocketAI Hub, Layla,
  FreeLLMAPI, OmniRoute, freelm, MCP); `DetectPaths`/`DetectCmds`-
  Erkennung + `NpmPkg`/`PipPkg`-Install-Aktionen
- ✅ `version.txt` = 0.9.5.0

## Version 0.9.4.9

- ✅ **CleanSweep / UninstallManager.psm1**: Deinstallations-Center nach
  REA-Funktionsanalyse von IObit Uninstaller (Delphi/VCL — unabhängig
  nachgebaut, kein Code/UI kopiert)
- ✅ **Programme**: 4 Registry-Sichten (HKLM64/32, HKCU64/32),
  UninstallString/QuietUninstallString, MSI `/x /qn`, Silent-Heuristik
  (Inno/NSIS/InstallShield), Batch mit Nummern+Filter, Reboot-Erkennung
  (3010/1641), optionaler Wiederherstellungspunkt
- ✅ **Windows-Apps**: AppX/MSIX-Inventar (NonRemovable/IsFramework/
  IsResourcePackage gefiltert), Remove-AppxPackage, provisionierte
  Pakete für neue Nutzer
- ✅ **Browser-Erweiterungen**: Chromium (Secure/Preferences-JSON +
  Extensions-Ordner + Local/Sync Settings, Backup vor Edit) und
  Firefox (extensions.json + XPI-Dateien) — echter Entfernen-Flow
- ✅ **Reste-Scanner**: Dateien, Registry (Software/Run/AppPaths/
  MUICache), Dienste, geplante Aufgaben, Autostarts, Shortcuts —
  Sicherheits-Score 0-100, Papierkorb für Dateien, .reg-Export-Backup
- ✅ **Verwaiste Programme**: Ordner ohne Uninstall-Eintrag in
  Program Files/LocalAppData\Programs/ProgramData (normalisierter
  Namensabgleich, Windows-Inbox ausgeblendet)
- ✅ **Defekte Einträge**: Uninstall-Keys mit fehlendem Exe oder ohne
  UninstallString — Registry-Entfernung mit Backup oder Force-Uninstall
- ✅ **Force-Uninstall**: manueller Pfad → Ziel + alle passenden Reste
- ✅ **Windows-Updates**: KB-Liste (Win32_QuickFixEngineering),
  wusa /uninstall /kb: mit Bestätigung
- ✅ **Update / Download Center** (`SoftwareUpdateCenter.psm1`,
  Key `updates`): winget+Chocolatey-Scan, 147-App-Katalog in 7
  Kategorien, GitHub-Releases, MajorGeeks-Resolver, Web-Kataloge
  (site:-Suche via Ecosia/Brave/Google), Auto-Update + Fehlerspeicher
  mit Retry-Modi, Paketmanager-Integration (`PackageManagers.psm1`:
  14 Manager, WSL-PMs, Unified-Search, Manager-Install inkl.
  WSL-Distros), GUI & Erweiterungen (UniGetUI portabel, Chocolatey
  GUI, OuiGui, AppStore-Ext), WSL-Verwaltung (Distro-Picker,
  WSL Manager, .wslconfig-GUI-Apps), Cross-Manager-Fallbacks +
  Alt-Manager-Installation, Auto-Fix-Framework für Warnungen
- ✅ Integration: Vollmenü (`uninstall`, `updates`), `-Tool uninstall`/`updates`,
  Toolbox-Einträge „CleanSweep" + „Update / Download Center";
  `version.txt` = 0.9.4.9

## Version 0.9.4.8 (NEU)

- ✅ **Maussteuerung im Textmenü**: Console-API (P/Invoke) — Klick, Mausrad,
  Hover in allen Arrow-/Multiselect-Menüs + Ja/Nein-Dialoge + „Weiter"-Pausen;
  Event-Queue gegen verlorene Tastendrücke; QuickEdit-Falle behoben
- ✅ **PortableTools.psm1**: 10 Apps (UniGetUI, Komi Store, Uptodown Desktop,
  WinUtil, WinToys, iTop, Ferdium, Flipboard, UWT5, PC Manager) mit
  Download-Fortschritt, SHA256-Check, App-Typen zip/script/winget/web/
  installer/majorgeeks/storeapp, Vollpaket-Checkbox-Auswahl
- ✅ **Runtimes.psm1**: Laufzeiten-Manager winget-first (VC++/.NET/.NET FX)
- ✅ **PrivacyFix.psm1**: PrivacyGuard — 32 reversible Tweaks
- ✅ **RootCertificates.psm1**: portable Zertifikats-Verwaltung
- ✅ **Win11-Kontextmenü-Reparatur** (`win11ctxrestore`)
- ✅ **Restart-SysPilot.ps1** + Desktop-Verknüpfung „SysPilot Neustart"
- ✅ **Treiber**: SDI-Download/Versionserkennung, WU + Update-Catalog-Quellen
- ✅ Build: Inno-Setup-Installer + portables ZIP aus version.txt

## Version 0.9.4.7 (NEU)

- ✅ **WizTree-Integration**: Neues Modul `WizTree.psm1` – Festplattenplatz-Analyse via WizTree, stille Installation von `diskanalyzer.com`
- ✅ **SysPilot PC-Analyse**: Neues Modul `HardwareCheck.psm1` – Hardware-Check für CPU, RAM, GPU, Mainboard/BIOS, Laufwerke mit S.M.A.R.T., Netzwerk, Temperatur
- ✅ **Treiber-Werkstatt**: Neues Modul `Drivers.psm1` – Problemgeräte finden, Treiber-Inventar, Rollback, fehlende Komponenten-Check
- ✅ **Vollmenue-Integration**: Alle drei neuen Module in Vollmenue, `-Tool`-Switch und Toolbox (Keys: `wiztree`, `hardware`, `drivers`)
- ✅ **Build‑Verbesserungen**: `build.ps1` erstellt Installer und Portable ZIP automatisch aus `version.txt`
- ✅ **Version‑Quelle**: `version.txt` ist die einzige Versionsquelle

---

## Version 0.9.4.6 beta (aktuell)

- ✅ PowerShell-Kern (Text-Menü mit Pfeiltasten)
- ✅ WPF-GUI (schlank, ~80 MB RAM, Tray, dunkel)
- ✅ Autopilot (App-Erkennung: Gaming/Entwicklung/Browser, Hitze-Notbremse)
- ✅ Prozess-Prioritäten (wichtige Apps bevorzugen, Ballast drosseln)
- ✅ RAM freigeben (manuell + automatisch)
- ✅ Bloatware-Finder (Crapfixer-artig, recherchierte Liste, Reste-Entfernung)
- ✅ Autostart-Manager, Dienste-Tuning, Windows-Features, Cleanup
- ✅ Browser-Extension-Analyzer (Duplikate finden)
- ✅ Werbe-Schalter (Microsoft-Eigenwerbung + personalisierte Werbung)
- ✅ Sprachen (Deutsch/English), Einheiten (°C/°F)
- ✅ Statistiken, Ressourcen-Fresser, Skripte (anpassbar)
- ✅ Hitzeschutz (Notaus bei 95 °C, Ruhezustand)
- ✅ Installer (x64 EXE) + portable ZIP
- ✅ Automatic Checkup (15 Bereiche, ehrlich erklärt, Fixes abwählbar) — Konsole + GUI
- ✅ Toolbox (27 Werkzeuge in 4 Kategorien, mit Erklärungen) — Konsole + GUI
- ✅ Netzwerk-Reparatur (NETREPAIR, 14 Reparaturen) + Adapter-Identifikation
- ✅ Vollautomatik (Auto-Optimierung) in Menü, Toolbox und GUI
- ✅ Smart Boost (RAM automatisch freigeben), Autopilot-Autostart per Installer-Häkchen
- ✅ GUI: Single-Instance, versteckte Konsole, "Als Admin starten"-Button, DPI-scharf
- ✅ "Beenden" = weiter im Hintergrund (Tray), abschaltbar in den Einstellungen
- ✅ Option "Immer als Administrator starten" (Config + Verknüpfungs-Flag)

## Geplant (nach Beta)

### Version 1.0

- ⬜ **Electron-Version** (komplett grafisch, mehr RAM ~150-200 MB, aber
  hübscher + plattformübergreifend) — *vorgemerkt auf Nutzerwunsch*
- ⬜ **Windows-Dienst** (SysPilot dauerhaft im Hintergrund, auch ohne Anmeldung) —
  *vorgemerkt auf Nutzerwunsch, verschoben: Aufwand aktuell zu hoch*
- ⬜ Installer für **ARM64** und **x86 (32-bit)**
- ⬜ **MSI-Installer** (für Unternehmen/Gruppenrichtlinien)
- ⬜ **Auto-Update** (SysPilot aktualisiert sich selbst)
- ⬜ **Mehr Sprachen** (Französisch, Spanisch, …)
- ⬜ **GPU-Temperatur** + Lüftersteuerung (mit LibreHardwareMonitor)
- ⬜ **Profile** (Gaming, Arbeit, Nacht als speicherbare Presets)
- ⬜ **Zeitpläne** (z. B. nachts automatisch Nacht-Modus)
- ⬜ **Netzwerk-Monitor** (welche App saugt Bandbreite?)
- ⬜ **Signierte Installer** (Code-Signing-Zertifikat)

### Ideen (noch nicht geplant)

- Browser-Extension-**Verwaltung** direkt aus SysPilot (deaktivieren ohne Browser zu öffnen)
- **Benchmark** (vorher/nachher Vergleich)
- **Cloud-Backup** der Konfiguration
- **Multi-PC** (mehrere Rechner zentral verwalten)

## Mitmachen

Fehler gefunden? Idee? → [Issues](https://github.com/Habermann76/SysPilot/issues)