# SysPilot 0.9.6.11 beta — Dein intelligenter PC-Autopilot
<!-- bilingual-overview -->
> 🇬🇧 **Full English version:** [README_EN.md](README_EN.md)


> 🇩🇪 **Deutsch & 🇬🇧 English**
>
> 🇩🇪 **SysPilot** ist dein intelligenter PC-Autopilot für Windows: komplett kostenlos, Open Source, ohne Telemetrie und bewusst als schlankes PowerShell statt als fette Electron-App — RAM ist zum Arbeiten da, nicht zum Füttern von Chromium. Die kostenlose Alternative zu Camomile Pro (~52 €/Jahr), aber mit deutlich mehr Funktionen.
>
> 🇬🇧 **SysPilot** is your intelligent PC autopilot for Windows: completely free, open source, no telemetry, and deliberately lean PowerShell instead of a bloated Electron app — RAM is for working, not for feeding Chromium. The free alternative to Camomile Pro (~€52/year), with considerably more features.
>
> 🇩🇪 **Vorteile auf einen Blick:** ✅ Autopilot schaltet Energiepläne nach Last, App und Temperatur um (Spiel/Compiler → Leistung, Browser → Kühl, ≥80 °C → Hitze-Notbremse) · ✅ Live-Dashboard, RAM freigeben, Prioritäten für wichtige Programme, Ballast bremsen · ✅ Software-/Update-Center (winget, Chocolatey, Scoop u. v. m.) + Megastore mit 4000+ Apps · ✅ Checkup, Toolbox (63 Werkzeuge), Netzwerk-Reparatur, Bloatware-Finder · ✅ KI-Assistent „Pilot Herbert“ mit 134 Providern, Smart Budget, Voice & MCP · ✅ Backups vor Änderungen, alles lokal, schlägt dir nichts verkauft vor.
>
> 🇬🇧 **Benefits at a glance:** ✅ Autopilot switches power plans by load, app and temperature (game/compiler → performance, browser → cool, ≥80 °C → heat emergency brake) · ✅ Live dashboard, free up RAM, prioritise important programs, throttle junk · ✅ Software/update centre (winget, Chocolatey, Scoop & more) + Megastore with 4,000+ apps · ✅ Checkup, toolbox (63 tools), network repair, bloatware finder · ✅ AI assistant “Pilot Herbert” with 134 providers, smart budget, voice & MCP · ✅ Backups before changes, everything stays local, nothing is upsold to you.
>
> 💛 *Donationware statt Abo-Falle: kostenlos für alle — wer mag, spendet für Kaffee & L-Theanin. / Donationware instead of a subscription trap: free for everyone — donate for coffee & L-theanine if you like.*


Kostenlose, offene Alternative zu Camomile Pro — aber cleverer und mit mehr Funktionen.
Reines PowerShell, bewusst keine Electron-App: klein und schlank, ohne Telemetrie,
alles bleibt auf deinem PC.

---

## Warum SysPilot? — Die Geschichte dahinter

SysPilot ist mein Beitrag zur **kostenlosen Tech für alle** —
Open Source, Donateware, keine Telemetrie. Die persönliche
Story (Krankheit, KI-Arbeit als sinnvolle Beschäftigung,
Clinics-Kritik, meine anderen Projekte Cumiland/Rumbland,
Numerologie-Ecke) steht in **[MITWIRKUNG.md](MITWIRKUNG.md)** —
auch als Text für GitHub-Profil und Ko-fi nutzbar.

---

## Was ist SysPilot? — Die Übersicht

SysPilot ist **keine einzelne Funktion, sondern eine komplette
Windows-System-Suite** — und gleichzeitig ein **vollwertiges
KI-Werkzeug**. Zwei Produkte in einem: Alles, was man auf dem PC
einstellen, in Schuss halten, installieren und updaten will —
plus ein eingebauter KI-Assistent (**Pilot Herbert**), der die
Suite selbst bedient, Fehler analysiert und dich durch
Komplexes führt.

### 1. System-Wartung & Performance

- **Autopilot**: schaltet Energiepläne automatisch nach Last, Apps
  und Temperatur um — erkennt Spiele, Dev-Tools, Browser und
  Hitze-Notbremse (≥80 °C → Kühl, ≥95 °C → Ruhezustand)
- **Live-Dashboard**: CPU-Temperatur, CPU/RAM/Disk live, Top-
  Ressourcen-Fresser mit konkreten Maßnahmen
- **Prioritäten & Prozess-Steuerung**: wichtige Programme
  (VS Code, Compiler) bevorzugen, Ballast (Updater, Cloud-Sync)
  bremsen, Vordergrund-App automatisch pushen
- **RAM freigeben, Auto-Optimierung** (Ein-Klick mit Backup),
  Gaming-/Arbeits-/Nacht-Modi, Hitzeschutz, Statistiken
- **Task-Manager** mit Prozess-Analyse und portables
  Process-Explorer

### 2. Software-Lifecycle — installieren, updaten, deinstallieren

- **Softwarecenter / Update-Center**: Scan über winget,
  Chocolatey, Scoop, npm, pip, .NET, PSGallery, WSL-Paketmanager —
  mit Outdated-Listen, Silent-Updates, Fehlversuch-Retry und
  Auto-Fix für Paketmanager-Probleme
- **Megastore**: lokaler App-Index mit **4000+ Apps** aus
  Paketmanagern, Katalogen, GitHub-Releases und Web-Portalen —
  suchen, kategorisieren (KI-Kategorisierung per Herbert),
  installieren
- **Programm-Katalog** (147 Apps) + **Download-Portale**
  (17 kuratierte Quellen, Ninite vollautomatisierbar)
- **CleanSweep**: Deinstallations-Center — Silent/Normal-Modus,
  Browser-Erweiterungen, Resteverwaltung mit .reg-Backups,
  verwaiste Ordner, defekte Einträge, Windows-Apps (AppX/MSIX)
- **Paketmanager-Integration**: 14 Manager in einer Registry —
  suchen in ALLEN, fehlende installieren inkl. WSL-Distros

### 3. Pilot Herbert — der KI-Assistent (Herzstück)

**„Der eine Herbert"**: Vollbild, schwebendes Fenster und
Konsolen-Chat sind **derselbe Assistent im selben Prozess** —
gleiche Funktionen, Statusmeldungen, Denkprozesse und
Provider-Kette. Dazu:

- **134 KI-Provider** im Katalog: OpenAI, Anthropic-kompatible,
  ~60 bezahlte OpenAI-Endpunkte, ~25 Free-Router, Keyless-Provider
  ohne Account, lokale Router (Ollama, LM Studio, llama.cpp,
  PocketAI) — Auto-Erkennung, Keys DPAPI-verschlüsselt
- **Smart Routing**: Auto-Kette (Cloud → lokal-Fallback),
  Best-Model-Selection aus der `/models`-Liste, Rate-Limit-
  Modellwechsel, Modell- und Provider-Cooldowns, Smart Budget
  (sparsam/qualitaet/Monats-Limits)
- **Live-Mitlesen**: Sekunden-Counter, Provider-Trail (welcher
  Provider/Modell, Timeouts, FAILs, Cooldowns), effektive Route
  (cloud/lokal), **echtes Modell-Denken** aus Reasoning-Modellen
  — du siehst, wie Herbert zur Antwort kommt
- **Voice**: Mikrofon-Diktat (Whisper-STT), Sprachausgabe
  (offline-TTS oder Provider), Lausch-Modus (Voice-Chat mit
  Auto-Senden) — in allen Oberflächen
- **Plan/Act-Protokoll**: Herbert analysiert (`<<<DENK>>>`),
  schlägt Pläne vor (`<<<VORSCHLAG>>>`), fragt nach (`<<<FRAGE>>>`)
  und löst Aktionen per Klick aus (`<<<AKTION>>>`) — mit
  Permissions-Modi (Fragen/Auto-allow/Bypass)
- **MCP-Client**: bindet MCP-Server (desktop-commander,
  powershell, github, browseros-neo u.v.m.) automatisch aus
  vorhandenen Configs ein — Herbert kann Werkzeuge vorschlagen,
  Ausführung nur per Klick
- **Herbert-API**: OpenAI- und Anthropic-kompatibler Server
  (`127.0.0.1:8377/v1`) mit **SSE-Status-Streaming** — externe
  Tools (VS Code, Cline, Continue, Claude Code) nutzen denselben
  Herbert; Auto-Sync trägt API-Key + Endpoint in alle Configs ein
- **Kontext-Assistent in jedem Modul**: Fast jedes Werkzeug hat
  seinen eigenen Herbert-Chat mit Modul-Kontext, Log-Tail und
  „Übernehmen"-Buttons für Reparatur-Aktionen
- **Wissensdatenbank (lokal + Team)**: Herbert lernt verifizierte
  Lösungswege in `%LOCALAPPDATA%\SysPilot\herbert-knowledge\` und
  nutzt sie automatisch im Chat. Optional per **privatem
  GitHub-Repo** mit dem Team teilen — geführter Beitritts-Assistent
  (Repo-Link → Token → Sync), keine Extra-Accounts nötig;
  `discord-bot/` im Repo ist eine optionale Discord-Brücke
  (Auto-Posts + `/wissen`-Suche) für Team-Server
- **Proaktiv**: Programm-Start-Hinweise, Bord-Ansagen,
  Log-Fehler-Watcher, KI-Suche/-News/-Intel im Provider-Menü

### 4. Multimedia, RSS & mehr

- **Media-Center-Kategorie**: Kodi, Plex, Jellyfin, Emby, Navidrome,
  Madsonic u.a. im Katalog
- **RSS/Miniflux-Stack**: kompletter Self-Host-Reader (Docker,
  Tailscale-Funnel/Cloudflare-Tunnel, Media-Proxy, 365-Tage-
  Archiv) + Client-Setup für Android/iOS/Windows mit QR-Code
- **Security-Lab**: Kali Linux in WSL + unzensierte Modell-Suche
- **Registry-Tweak-Studio** (35 reversible Tweaks) + **.reg-Galerie**
  (kuratiert, Risiko-Score, Herbert-Sicherheitsprüfung)
- **Extension-Manager** für Browser (Chrome/Edge/Firefox)
- **Hosts-Editor, Windows-Repair, Datenträger-Bereinigung,
  Speicher-Analyse, Treiber-Werkstatt, PC-Analyse** u.v.m.

### Was SysPilot besonders macht — die Alleinstellungsmerkmale

| Alleinstellungsmerkmal | Warum es einzigartig ist |
|---|---|
| **Ein Herbert, eine Wahrheit** | Derselbe Assistent mit demselben State in GUI, Vollbild, Konsole **und** als API-Server für externe Tools — plus SSE-Status-Streaming, damit externe Clients live sehen, was Herbert tut |
| **KI, die ihre eigenen Fehler visibly ausbügelt** | Provider-Trail zeigt live Versuche/FAILs/Cooldowns; bei Totalsperre Fail-Open, bei 413 Auto-Kürzung, bei Rate-Limits Modellwechsel — und Herbert **meldet sich** („Ich musste N Probleme ausbügeln") |
| **Reasoning sichtbar** | `[denkt]`-Modelle liefern ihren Denktext live mit; Ranking bevorzugt Denker — Anti-Blackbox |
| **KI kuratiert den eigenen Katalog** | Megastore-Kategorien, Provider-Intel und Security-Prüfungen von .reg-Dateien laufen über Herbert selbst |
| **Alles lokal first, Cloud optional** | ProviderMode `local`/`auto`/`cloud` — SysPilot funktioniert komplett offline mit Ollama/llama.cpp, Cloud ist nur das Upgrade |
| **Ehrlichkeit als Feature** | Alles was nicht messbar ist, steht als „geschätzt/nicht verfügbar" da; KI-Angaben sind gelabelt; nichts wird erfunden |
| **Open Source, 0 Telemetrie, keine Abo-Falle** | Was Camomile Pro für ~52 €/Jahr verkauft, ist hier kostenlos — plus Dinge, die es dort gar nicht gibt |

> **Ehrlich:** Camomile ist ein fokussiertes Kühl-Tool — für *nur*
> Energiepläne + Autopilot reicht es. SysPilot deckt das ab **und**
> ist inzwischen eine komplette Windows-Suite **mit** KI-Assistent.
> Alles, was Camomile Pro verkauft, ist hier kostenlos dabei.

### Die Releases darunter

Die Versions-Sektionen unten dokumentieren die **Entwicklung** —
neueste zuerst. Für eine Übersicht „was kann SysPilot heute" ist
diese Seite hier der richtige Einstieg; die Notes sind für alle,
die den Fortschritt von Version zu Version verfolgen wollen.

---

## Version 0.9.6.11 beta

- DeepAI Code als installierbares KI-Tool (Herbert-Katalog, KI-Clients und Chat-Aktion "installiere deepai"): offizieller Installer per fortsetzbarem Download, Signaturpruefung vor dem Start, Kosten- und Datenschutzhinweis (gratis mit Werbung, Pro 9,99 US-$ oder 89,99 US-$/Jahr).
- Preisuebersicht aller angebotenen KI-Tools (Herbert-Aktion und Menue): Preis, Stand und Anbieterlink fuer jeden Katalog-Eintrag, in US-$.
- Preis-Tags auch im SoftwareCenter-KI-Apps-Katalog (60 Eintraege) inkl. Detailansicht mit Preisquelle - neu bewertet u.a. Pieces (kein Gratis-Plan, Pro 18,99 $), Dify, Trae, Zed, Msty, Supermaven, Codex CLI und Microsoft Copilot.
- Preiszeilen im OmniRoute-Tool-Installer (Cline, Kilo Code, Copilot-Gateways, OmniRoute, Node.js) vor jeder Installation.
- Korrektur: Devin/Windsurf Teams 40 $/Seat/Monat statt 80 $.

## Version 0.9.6.10 beta

- KI-Tools mit OmniRoute stehen jetzt in Herberts Menue (Herbert-Chat und KI-Assistenz) statt als Button in der Hauptoberflaeche.
- Installationspruefung: Node.js, VS Code, OmniRoute, Claude Code und Erweiterungen - Fehlendes wird nach Rueckfrage installiert, Anbieter mit eigenen API-Keys eingetragen.
- OmniRoute: Gratis-Modelle anzeigen, Modelle automatisch abrufen und synchronisieren.
- Herberts Providerliste: Modelle abrufen, Filter "Nur kostenlose", taeglicher Auto-Sync.
- Behoben: "OmniRoute (lokal)" war in Herberts Providerliste nicht erreichbar (Key und Wartezeit).

## Version 0.9.6.9 beta

- Neu: KI-Tools mit OmniRoute pruefen, einrichten und reparieren (Cline, Kilo Code, OpenCode, Claude Code, Copilot) - als Button, im Menue, in der Toolbox und als Herbert-Chat-Aktion.

## Version 0.9.6.8 beta

### Was ist neu? (WiseCare365-Modul, PC-Werkstatt, Router-Sync)

- **WiseCare365-Modul**: Nachbau der Funktionspalette mit 6 Tabs
  (PC Checkup, System Cleaner, System Tuneup, Privacy Protector,
  System Monitor, WiseX) und 23 Untertools - Doku unter
  `docs/wisecare365/`.
- **PC-Werkstatt erweitert**: `PcSuite.psm1` um
  WiseCare365-kompatible Reinigungsdurchläufe und
  Überprüfungen ergänzt.
- **Router-Sync**: Provider in OmniRoute und FreeLLMAPI werden
  sichtbar gemacht.

## Version 0.9.6.7 beta

### Was ist neu? (MCP-Haertung, proaktive Chat-Aktionen, PC-Werkstatt)

- **MCP-Manager deutlich robuster**: „Alle Remote" lädt jetzt
  Registry, Smithery und den awesome-GitHub-Katalog parallel
  im Hintergrund — die Ansicht blockiert nicht mehr. Kataloge
  werden 12–24h gecacht, ~1.935 Server ohne Duplikate mit
  Kategorie-Filter.
- **MCP-Server wie chrome-devtools-mcp installierbar**: Auch
  Katalogeinträge ohne Direkt-Install werden jetzt über die
  offizielle Registry aufgelöst und per `npx -y` eingerichtet.
- **Chat-Fehler behoben**: Der „kein Positionsparameter
  gefunden"-Fehler kam von Leak-Objekten in Job-Outputs —
  alle Chat-Polls lesen jetzt das richtige Ergebnis, und
  Timer-Fehler werden geloggt statt still verschluckt.
- **Proaktive Aktions-Buttons**: Passt die Frage zu einer
  SysPilot-Aktion, erscheint sofort ein Übernehmen-Button unter
  der Nachricht — Herbert muss nicht erst nachfragen.
- **PC-Werkstatt**: Neue 6-Tab-Systempflege-Suite im
  WiseCare-Style (Prüfen, Bereinigen, Optimieren, Privatsphäre,
  Überwachen, Werkzeuge) — in Vollmenü, GUI und Toolbox.
- **GUI aufgeräumt**: Das verworfene CareCenter ist komplett
  entfernt inkl. Moduldateien — die benötigten
  Systempflege-Funktionen leben in der PC-Werkstatt;
  DL-Suche und App-Suche liegen jetzt im SoftwareCenter.

## Version 0.9.6.6 beta

### Was ist neu? (OneAIAPIKey + OpenCode, Windows-Tipps & HowTos)

- **OneAIAPIKey komplett eingerichtet**: Der Provider ist jetzt
  in **OpenCode**, **FreeLLMAPI**, **OmniRoute** und im
  SysPilot-Provider-Katalog drin — mit allen **8 unzensierten
  Modellen** (Qwen3.8-27B Uncensored, Qwen4-35B Abliterated,
  GLM-5.3/DeepSeek-V4.1 Uncensored, K2-Horizon-375B,
  Nemotron-3-Ultra-550B Uncensored u.a.). Kostenlose 3-Mio-
  Token/Tag-Modelle plus der stark empfohlene $5-Plan mit
  10 Mio Token/Tag für die großen Modelle — zu diesen Konditionen
  ein echtes Schnäppchen.
- **KiAction `oneai-opencode-setup`**: Herbert richtet den
  kompletten OpenCode-Provider per Klick ein — schreibt
  `opencode.json` mit allen 19 Modellen, baut den
  `reasoning:false`-Fix gegen den „Effort is not supported"-
  Fehler ein (BOM-frei!), prüft die API-Key-Umgebungsvariable
  und öffnet die Key-Seite, falls noch kein Key vorhanden ist.
  Dazu gibt es eine klare ADHS-Schritt-für-Schritt-Anleitung.
- **OpenCode im KI-Tool-Katalog**: `ki-apps` bietet OpenCode
  jetzt per winget (`Anomaly.OpenCode`) an — und direkt nach der
  Installation fragt SysPilot, ob der OneAIAPIKey-Provider
  eingerichtet werden soll.
- **Neues Wissensgebiet „Windows-Tipps & HowTos"** (33 kuratierte
  Links aus der eigenen Lesezeichen-Sammlung): Windows-Reparatur
  (DISM/sfc-Anleitungen), Treiber-Werkzeuge (Snappy Driver
  Installer, Driver Store Explorer, DDU), Tweaking-Tools
  (Simple System Tweaker, Winaero, Ultimate Windows Tweaker),
  DNS/Hosts (Zaczero DNS Changer, HostsMan), Firewall
  (simplewall, DefenderUI), Paketmanager-GUIs (UniGetUI,
  HandyWinGet), Download-Manager (Free Download Manager),
  Boot-USB/Rettung (Ventoy, Rufus, Hirens BootCD PE, MediCat USB),
  SSH/Remote (PuTTY, WinSCP, SuperPuTTY), Cloud-Laufwerke
  (RaiDrive, rclone), Passwort-Tools (kon-boot, Ophcrack),
  Sysinternals (Autoruns, Process Explorer) und mehr.
- **Herbert-Wissensblock „Windows-Tipps & HowTos"**: Der Assistent
  kennt jetzt die ADHS-gerechte Regel „Problem benennen →
  3–5 Schritte → ein Werkzeug pro Schritt" und mappt typische
  Probleme auf die **richtige Software** — inklusive Querverweis
  auf die ~20 passenden SysPilot-eigenen Module (System-Reparatur,
  Netzwerk-Reparatur mit 14 Fixes, Hosts-Editor, DNS-Manager,
  Smart Drivers, Power Plans, Cleanup, TweakStudio,
  Software-Update-Center, Paketmanager, Portable Tools,
  VirusTotal, WizTree u.v.m.). Eingebaut sind auch die
  Ehrlichkeits-Regeln: Registry-Cleaner und „PC-Boost"-
  Optimierer sind meist unnötig bis schädlich, Driver-Updater
  wie IObit sind Paywall-Bundware — lieber Herstellerseite oder
  Windows Update.
- **KiAction `windows-guides`**: Herbert bietet die Windows-
  Anleitungen per Klick-Button an. Der Wissens-Hub umfasst
  jetzt **15 Themen**.
- **Video-Tipps**: Das BuildWithAI-YouTube-Tutorial zu
  OneAIAPIKey (3 unzensierte Modelle, Free-Key, OpenCode-Setup)
  ist jetzt der gepinnte erste Eintrag in der Kategorie
  „Free API Keys".

## Version 0.9.6.5 beta

### Was ist neu? (Herbert kennt die TV-Apps: Cumiland + Rumbland)

- **Herbert-Wissensblock „TV-Apps"**: Der Assistent kennt jetzt
  die beiden eigenen Android-TV-Apps des Users — was sie sind,
  wo der Code liegt (`C:\Users\haber\Cumiland`,
  `C:\Users\haber\Rumbland`), wie gebaut (`build.ps1`,
  aapt2→javac→d8→sign), auf den Sony-Bravia deployt wird
  (adb 192.168.8.120:5555, force-stop + Neustart-Pflicht),
  wie Releases geschnitten werden (Version→README→Tag→
  `gh release create` mit APK) und dass beide Apps seit
  0.1.8/0.1.9 **Self-Update** gegen GitHub-Releases haben.
- **3 neue KiActions** (klickbar im Chat):
  - `tv-apps-status` — installierte TV-Versionen vs.
    neueste GitHub-Releases vergleichen
  - `rumbland-deploy` — Rumbland bauen + per adb auf dem TV
    installieren + neu starten
  - `cumiland-deploy` — dasselbe für Cumiland
- Verbindlicher Hinweis im Wissen: vor Änderungen an den Apps
  deren `AGENTS.md` lesen (API-Fallen, TV-Fallen, Konventionen)

## Version 0.9.6.4 beta

### Was ist neu? (Sat/DVB-S2 + Starlink, Kauf- & Test-Links)

- **Neues Wissensgebiet „Sat / DVB-S2 + Starlink"** (16 Links):
  Satellitenschüssel selbst montieren und ausrichten —
  ADHS-taugliche Schritt-für-Schritt-Anleitungen
  (satfinder.app, satking.de, meinhausshop, ASTRA-DIY,
  Digital-Fernsehen-Drehanlage-Workshop)
- **Produkt-Tests & Foren**: Wave-Frontier-Torodial
  (T90-Nachfolger, Multi-Sat), TechniSat Multytenne
  (4 Orbitalpositionen auf 45 cm), sat4all-Community,
  satellite-board-Test-Thread
- **Starlink**: offizielle deutsche Montage-Anleitungen
  (Standard + Mini als PDF), Schritt-für-Schritt-Guide,
  Hilfe-Center — klar als eigenes System neben DVB-S2
- **Preisvergleich**: idealo-Suche „satellitenschüssel"
- **Einkauf-, Test-, Preis- und Forum-Links** auch in den
  übrigen Themen ergänzt: Retro-Handhelds (Anbernic-Store,
  AliExpress, r/SBCGaming), R36S (Shops, Kompatibilität,
  Zubehör-Preise), Enigma2 (GigaBlue-Shop, Kleinanzeigen,
  satvision-Tests), Netzwerk (idealo Router/Switches,
  chip.de/pcwelt Tests), Medien (NAS, Streaming-Sticks,
  Kodi-Forum), Diablo-Cam (CI-Modul-Shops)
- **KiAction `sat-guides`** — der Assistent bietet die
  Sat-Anleitungen per Klick-Button an; der Wissens-Hub
  umfasst jetzt **14 Themen**

## Version 0.9.6.3 beta

### Was ist neu? (Wissen & Anleitungen — Guide-Links + Herbert)

- **Neuer Wissens-Hub „Anleitungen"**: 13 Wissensgebiete mit
  kuratierten Web-Links (gleiches Prinzip wie die
  Metasploit-Anleitungen): Kali Linux, Enigma2, Android-Flash,
  Sideload/Apps, Vibe-Coding, Netzwerk/Router, PowerShell,
  Git, Medien/Streaming — plus neu **Diablo Cam WiFi (CI+)**,
  **Retro-Handhelds** (muOS/KNULLI/Batocera), **R36S/R36H**
  (ArkOS/dArkOS, WiFi, SD-Tools) und **Retro-ROM-Quellen**
  (legale + Community-Quellen)
- **Drei Oberflächen**: Vollmenü, GUI und Toolbox zeigen den
  Hub — dazu Verlinkungen aus SecLab, Enigma2-, Android-Flash-
  und Mobile-Sideload-Menüs
- **Herbert weiß Bescheid**: neuer Wissensblock mit den
  wichtigsten Fakten (Firmware auf SD-Karte, R36S-Panel-Falle,
  ROM-Rechtshinweise, Cardsharing-Risiken) — und bietet die
  passenden Link-Dialoge per Klick-Button an
- **5 neue KiActions**: `anleitungen`, `retro-guides`,
  `r36s-guides`, `roms-guides`, `camci-guides`
- Quellen: eigene Browser-Bookmarks + gezielte Recherche;
  ROM-Liste bewusst legal-lastig (Homebrew, Public Domain,
  eigene Dumps, legale Shop-Sammlungen)

## Version 0.9.6.2 beta

### Was ist neu? (Team-Wissen erreichbar)

- **Direkter Einstieg**: neues Hauptmenue "HERBERT-WISSEN +
  TEAM" + KI-Menue-Eintrag in der GUI + `-Tool wissen` -
  Discord-Bot-Setup jetzt 2 Klicks entfernt

## Version 0.9.6.1 beta

### Was ist neu? (Discord-Bot-Setup)

- **Discord-Bot-Assistent**: Wissens-Menue > `[B]` oder
  KiAction `discord-bot` - legt Repo + devcontainer per
  GitHub-API an, 5-Schritte-Dialog (Codespaces + Discord
  Portal oeffnen sich automatisch), Bot läuft dann von
  selbst auf GitHub Codespaces

## Version 0.9.6.0 beta

### Was ist neu? (Stabilitaets-Release)

- **Herbert-Chat**: Buttons klickbar (beide UIs), alte Chats
  laden, UTF-8-Umlaute, Schnellfragen-Chips + Prompts-Picker
  (30 Prompts + 3268 importierte + Web-Quellen)
- **Agenten**: Pin/Modell/Rolle/Fusion editierbar, wirkt jetzt
- **KI**: Auto-Select fuer Act+Plan (intelligent, Track-Record)
- **Downloads**: Abbruch-Button, HTML-Schutz, mega.nz→Browser
- **winget**: Selbstheilung (Auto-Reparatur + msixbundle),
  Download-Fortschritt-Fix (DO-Cache), PM-Menue + KiAction
- **UI**: lesbare Combos, Konsole-Klicks repariert (ConPTY)

## Version 0.9.5.20 beta

### Was ist neu? (Auto-Fix-Alle)

- **Fehlgeschlagene Updates**: Checkbox „Auto-Fix fuer alle"
  - Queue ueber alle Eintraege, jeder mit voller
    Herbert-Behandlung; Stopp per Abhaken

## Version 0.9.5.19 beta

### Was ist neu? (VirusTotal-Vertiefung)

- **VT-Auto-Check bei jedem Download**: Konsole zeigt
  CLEAN/SUSPICIOUS/MALICIOUS mit Scanner-Zahlen - zentral in
  Invoke-SysPilotFileDownload (Updates, Tools, Treiber,
  SmartDownload, Selbstupdate)
- SHA256-Session-Cache gegen doppelte API-Calls

## Version 0.9.5.18 beta

### Was ist neu? (Fix-Release)

- **VirusTotal-Fenster**: API-Key-Eingabe, Verbindungstest,
  Datei-/URL-/Hash-Scan im Hintergrund
- Erreichbar ueber SoftwareCenter > Mehr > Virenschutz
  und Toolbox > Sicherheit & Reparatur
- Fix: Key-Erkennung in Hintergrund-Jobs (DPAPI)

## Version 0.9.5.17 beta

### Was ist neu? (Sicherheit + Newsletter)

- **MCP-Security**: IoC-Sweep (MIOU/Beretta) + npm-Supply-Chain-
  Check; Checkup-Item "KI-Sicherheit", KiActions
- **GGUF-Security-Scan**: Payload-Overlays + Template-Injection
  (Malspark), Auto-Check nach Download, alle Modelle scannbar
- **VirusTotal**: API-Key, Hash/Upload/URL-Scan, SmartDownload-
  Auto-Check, SoftwareCenter-Menue
- **Newsletter-Center**: KTN/Feedomo/LetterFeed (IMAP),
  Abo-Portale, Picks, LetterFeed-Docker-Setup

## Version 0.9.5.16 beta

### Was ist neu? (Herbert Skins + Addons)

- **Skins**: Herbert-Chat anpassen — Schrift, Farben,
  Hintergrund, Bild; `!/skin` im Chat, eigene JSON-Skins
- **Addons**: eigene `.psm1`-Dateien automatisch geladen
- **Anleitung**: `HERBERT-ADDONS.md` + `!/addonformat`,
  `!/skinformat` Prompts

## Version 0.9.5.15 beta

### Was ist neu? (Herbert-Agenten + explorer-Fix)

- **Herbert-Agenten** (PocketAI/Layla-Style): Agent-Combo +
  Agenten-Manager — eigene Profile mit Persona,
  Modell-Pin, Rolle, Fusion-Modus, Keywords; 9 eingebaute
  Agents (Auto, Schnell, Tief, Fusion, Recherche, Code,
  Schreiben, SysPilot-Experte)
- **Pro-Agent-Gedaechtnis**: `!/remember`, `!/memories`,
  `!/forget`; `!/agent` wechselt den Agenten
- **`!/browse <url>`**: Herbert-Augen — Seite via Browser-MCP
  (BrowserOS neo) lesen + per KI zusammenfassen
- **Lifecycle-Hooks**: UserPromptSubmit aus hooks.v1.json
  Dateien (Devin/Claude-kompatibel)
- **„Unbekannte Anwendung" gefixt**: Handler-Guards in
  Open-SysPilotTarget + restliche Oeffnen-Pfade umgestellt

## Version 0.9.5.14 beta

### Was ist neu? (Fixes + Prompt-Quellen)

- **„Keine App gefunden" unter Admin gefixt**: alle
  Oeffnen-Aufrufe laufen jetzt ueber `Open-SysPilotTarget`
  (explorer-Delegation) — URLs, Bilder, Ordner, UWP-Apps
- **KI-Fehlerzaehler**: zaehlt nur noch echte Fehler,
  nicht Provider-Failover-Logs
- **Externe Prompt-Datenbanken**: neue Kategorie in der
  Prompt-Bibliothek (gratis/Signup/paid Quellen)

## Version 0.9.5.13 beta

### Was ist neu? (Android-Flash + Enigma2)

- **Android-Flash-Assistent**: Smartphones + TV-Boxen flashen
  (Stock + Custom-ROMs) — SoC-Wege Samsung/Xiaomi/MTK/
  Qualcomm/SPD/Realme, Boxen mit CoreELEC/LibreELEC/EmuELEC,
  ROM-Quellen-Katalog, Treiber, Backup-Decrypt-Werkzeuge
- **Enigma2-Assistent**: Dreambox/VU+/GigaBlue — Images
  (OpenPLi/OpenATV/OpenViX/EGAMI), Flash-Anleitungen,
  EPG/tvheadend/Vavoo/Kodi, Cardsharing-Info (OSCam/CCcam/
  C-Line, Diablo-CAMs, Pay-Server) + Recht/Risiken
- Beide unter **KI-Aktionen** (android-flash, enigma2);
  10 Herbert-Wissenseintraege team-synct

## Version 0.9.5.12 beta

### Was ist neu? (Metasploit-Manager)

- **Metasploit unter Windows 11 einrichten & bedienen**:
  Status-Check (Win-Installer, Kali-WSL, Docker), drei
  Install-Wege, msfconsole-Start, msfvenom-Payload-Generator
  (Win/Linux/PHP/Android, staged/stageless), Handler-.rc-
  Generator, 8 verifizierte Anleitungen & Cheat-Sheet-PDFs,
  Uebungsziele (Metasploitable, DVWA, TryHackMe)
- Zu finden unter **Security-Lab → Metasploit-Manager**
  und in den KI-Aktionen — nur fuer autorisierte Tests
  auf eigene Systeme/Labs
- Herbert-Wissen: 4 Metasploit-Eintraege (Install,
  Workflow, Payloads, Recht/Ethik) team-synct

## Version 0.9.5.11 beta

### Was ist neu? (Prompt-Bibliothek)

- **30 fertige Prompts** aus „Die Claude AI Bibel" (Anhang A),
  geordnet in 8 Kategorien: Planung, Schreiben, Recherche,
  Meetings, Entscheidungen, Vorlagen, Qualitätskontrolle,
  Lernen
- **Herbert-Menü → `[B] Prompt-Bibliothek`**: Kategorie
  wählen, Prompt anzeigen, per Klick in die Zwischenablage
  kopieren oder direkt als Herbert-Schnellfrage stellen
  (Platzhalter mit echtem Kontext füllen)
- `PROMPT-BIBLIOTHEK.md` wird mit Installer und
  Portable-Version mitgeliefert

## Version 0.9.5.10 beta

### Was ist neu? (npm allowScripts Auto-Fix)

- **npm-Install-Skripte**: blockierte postinstall-Skripte
  (npm 12 Policy) werden automatisch in user+global .npmrc
  erlaubt und der Install wiederholt — kein manuelles
  `npm config set allow-scripts=...` mehr noetig
- Gilt fuer PM-Updates/-Installationen, OmniRoute, 9router
  und den SoftwareUpdateCenter-Katalog

## Version 0.9.5.9 beta

### Was ist neu? (Neue KI-Provider & Miniflux-Codespaces)

- **Packet AI (Token Factory)** + **100MillionSeek** +
  **CoArena** im Provider-Katalog — OpenAI-kompatibel,
  Sync zu Herbert, OmniRoute & FreeLLMAPI
- **TV-Sideload-Katalog**: Rumbland neu, APK-Links auf
  v0.1.4 (Rumbland & Cumiland)
- **Miniflux-Setup**: GitHub-Codespaces-Option exportiert
  fertige `devcontainer.json` + `docker-compose.yml`
  (Free 16 GB / 120 Core-h, Linux-Desktop im Browser)

## Version 0.9.5.8 beta

### Was ist neu? (Herbert-Wissensdatenbank, Team-Sync, Chats, Discord-Bot)

- **Wissensdatenbank**: Herbert speichert verifizierte
  Loesungswege lokal (`%LOCALAPPDATA%\SysPilot\
  herbert-knowledge\`) und nutzt sie automatisch in allen
  Chats — lernt mit jedem behobenen Problem
- **Team-Wissen per privatem GitHub-Repo**: jeder schreibt
  seine eigene Datei `knowledge/<login>-<rechner>.json` (keine
  Merge-Konflikte), Zugang ueber GitHub-Collaborators.
  Beitritts-Assistent (`Herbert-API -> [W] Wissen -> [J]`)
  fuehrt durch Repo-Link, Token, Login-Erkennung und Sync;
  Owner-Setup `[O]` legt das Repo per API an
- **Chats verwalten**: neuer Button in Herbert listet alle
  gespeicherten Chats — einzeln, nach Alter oder alle
  loeschen (vorher nur per Entf-Taste in der Vollbild-Sidebar)
- **discord-bot/** im Repo: fertiger Bot fuer Team-Server
  (Auto-Posts neuer Eintraege, `/wissen`-Suche, `/setup` pro
  Server) — self-hostbar, optional
- **Fix**: FreeLLMAPI-Sync holt sich das Session-Token jetzt
  selbst (`/api/auth/desktop-session`) — die App uebergibt es
  seit v0.16 nicht mehr per Kommandozeile

Ausfuehrliche Session-Doku: `release-notes.md`

## Version 0.9.5.7 beta

### Was ist neu? (Remote-Kataloge, Opal-Manager, Spenden-Hinweis)

- **Provider & App-Kataloge auf GitHub**: `catalog/providers.json`
  (135 KI-Provider) und `catalog/apps.json` (223 Apps) werden live
  aus dem Repo geladen — neue Provider/Apps oder Korrekturen brauchen
  **kein Release mehr**, nur ein JSON-Commit. Fallback auf den
  eingebauten Katalog bei Offline
- **Opal-Manager** (VPN-Menue): Tunnel-Status aller VPN-Tunnel,
  Config wechseln (TCP zuerst — kommt durch Freifunk),
  WLAN-Verwaltung (SSID/Passwort pro Band), Zugang einrichten
- **Cumiland im TV-Sideload-Katalog**: die eigene Android-TV-App
  (220 Tube-Sites) steht jetzt ganz oben in den TV-Apps — Repo
  ist oeffentlich, APK direkt aus dem Release ladbar
- **Spenden-Hinweis bei jedem Start**: das Ko-fi/Stripe-Fenster
  poppt nach 8s auf und bleibt bis weggeklickt —
  kein Auto-Close, stoert nur, wer ihn nicht beachtet (uebersprungen
  waehrend ein Spiel laeuft)

Ausfuehrliche Session-Doku: `release-notes.md`

## Version 0.9.5.6 beta

### Was ist neu? (VPN-Fleet, TV-VPN, Notfall-Fleet, Zubehoer-Shopping)

- **ProtonVPN Free auf dem Opal**: 9 TCP-Configs als neue Gruppe
  (group_id 87600) — unbegrenzt, kein Abo, kein Passwort-Churn;
  live getestet und laeuft im Freifunk
- **TV-VPN per ADB**: Sony Bravia hat OpenVPN for Android +
  37 Profile (Proton, vpnjantit, VPNBook, Notfall-Fleet)
- **Notfall-Fleet**: 13 oeffentliche TCP-VPN-Configs
  (telexy.net/VPNGate, untrusted — ehrlich als Notfall markiert)
  auf Opal + Laptop + TV; VPN-Menue > „Notfall-Fleet" listet,
  refreshed und verteilt automatisch
- **Opal-RPC erweitert**: Gruppen per RPC verwalten
  (`set_group`/`remove_group`/`get_config_list`)
- **Zubehoer-Shopping (Herbert)**: TV-Setup-Menue recherchiert
  Fernbedienungen (Air-Mouse/Gyro/Tastatur/BT/Akku), USB-Sticks,
  WLAN-Adapter und Opal-Deals — mit klickbaren verifizierten
  Shop-Links (idealo, HardwareSchotte, geizhals, Amazon,
  AliExpress, Temu) und Pflicht-Risiko-Hinweis
  (No-Name vs. Amazon-Dropshipping)

Ausfuehrliche Session-Doku: `release-notes.md`

## Version 0.9.5.5 beta

### Was ist neu? (An/aus statt idle, echte Diagnose, alles klickbar)

- **Herbert-API idle-tauglich**: Auto-Stopp nach 30 Min
  Funkstille + On-Demand-Wecker (`-Tool herbertwake`,
  Claude-Shortcut weckt automatisch) — kein permanenter
  Idle-Prozess mehr
- **Echte Internet-Diagnose**: KI-Chat meldet `INTERNET
  OFFLINE` bei Totalausfall (unterscheidet Netz weg von
  Provider down); VPN-Connect hat Pre-Flight-Check +
  Post-Connect-IP-Vergleich mit Erwartungs-Land
- **VPN-Profile-Tuning**: stabile `.ovpn`/`.conf`-Varianten
  (MTU 1400/mssfix/fragment, WG MTU 1280 + Keepalive),
  Batch-Tuning + In-Place-Modus für ganze Anbieter-Ordner.
  Kurz: VPN-Pakete zerbrechen auf engen Netzen (z.B. Freifunk)
  → SysPilot macht die Umschläge kleiner statt sie verloren
  gehen zu lassen. Herbert (`vpn-status`/`vpn-connect`) meldet
  automatisch, wenn ein Tunnel läuft, die IP sich aber nicht
  ändert — samt Ursache (Netz blockiert VPN-Ports, Auth,
  Provider down).
- **TV-Setup aufgewertet**: USB-Stick-Recherche per Herbert
  mit klickbaren idealo/HardwareSchotte-Links, Live-
  Download-Balken, alles per Maus klickbar (Retry-Menüs,
  WPF-Input)
- **UI-Lesbarkeit**: Menü-Selektion dunkles Grau + SemiBold,
  Toolbox-Buttons mit Main-GUI-Hover-Style

## Version 0.9.5.4 beta

### Was ist neu? (Der eine Herbert & Provider-Robustheit)

- **Ein Herbert für alles**: Vollbild läuft im GUI-Prozess,
  persistente Runspaces pro Oberfläche (kein „neuer Herbert"
  pro Nachricht mehr), geteilter State über GUI/Vollbild/
  Konsole/API — gleiche Funktionen, gleiche Statusmeldungen,
  gleiches Denken
- **Herbert-API live**: AutoStart repariert, SSE-Status-
  Streaming (Provider/Modell/Versuche live als Events),
  DPAPI-Auth repariert, Auto-Sync in Continue, Claude Code
  und MCP-Configs externer Tools
- **Herbert denkt mit**: Sekunden-Counter, Provider-Trail
  (Versuche, FAILs, Rate-Limits, Cooldowns), effektive Route
  (Provider/Modell/cloud-lokal), echtes Modell-Denken aus
  Reasoning-Modellen, `[denkt]`-Badge im Picker
- **Vollbild auf Feature-Parität**: Route-Picker, Plan/Act,
  Mic/Lausch/Spricht, kopierbarer Chat
- **Provider-Kette robuster**: persistente Fehler- und
  Health-Sperren (kein 5-Min-Timeout-Abarbeiten toter
  Provider), globales Fail-Open bei Totalsperre, 413-Payload-
  Auto-Kürzung mit Retry, Timeouts 240s, Reasoning-Bevorzugung
- **Kritische Fixes**: Event-Handler-Scope-Verlust (keine
  Antworten), ShowDialog-Ersatz durch PushFrame, leere
  Fehlermeldungen — alle drei Oberflächen antworten wieder
  zuverlässig

## Version 0.9.5.3 beta

### Was ist neu?

- **Echte Live-Scans**: Checkup und Softwarecenter füllen sich
  jetzt wirklich während des Scans — Checkup über ConcurrentQueue
  (vorher puffert `$ps.Output` alles bis zum Ende), mit
  „Prüfe: X (i/155)"-Fortschritt; Softwarecenter zeigt Heartbeat
  der laufenden PM-Quellen
- **Megastore „Sonstige" 4613 → 0**: scoop-Manifest-Beschreibungen
  + Keyword-Heuristik + Herbert-KI mit ProviderMode-awareness
  (lokal nur auf Wunsch: llama.cpp Vulkan/CUDA/ROCm oder Cloud)
- **Megastore-Icons**: 44px, höher aufgelöst, Monogramm-Fallback
- **llama.cpp-Server**: Hardware-Backend-Auto (Vulkan/CUDA/ROCm/
  SYCL), uncensored/Vision-Modell-Empfehlung, mmproj-Autoerkennung
- **Spenden-Dialog** mit QR-Codes: Ko-fi (einmalig + monatlich,
  frei wählbar) + Stripe
- **SysPilot-Icon**: klassischer Doppeldecker, auch im Installer
- **Fireflies Talk** im Voice-Menü (unlimited Dictate via
  Desktop-App)

## Version 0.9.5.2 beta

### Was ist neu? (Fixes & Docs)

- **Herbert-Ersteinrichtung**: Installations-Log ist jetzt echte
  Konsole mit Live-Fortschritt (Schritt-Status, Heartbeat,
  Progressbar) — vorher 30-60s keine Ausgabe beim Module-Import
- **Megastore**: Checkbox-Dock-Bug im App-Store gefixt
- **README**: neue Screenshots (Softwarecenter, Megastore,
  Herbert-Chat), Camomile-Vergleich aktualisiert

## Version 0.9.5.1 beta

### Was ist neu? (KI-Assistenz & Extension Manager)

- **134 KI-Provider im Katalog** (vorher 28): OmniRoute-Registry-
  Analyse — ~60 bezahlte OpenAI-kompatible Anbieter (OpenAI, xAI,
  DeepInfra, Baseten, Hetzner, cheaperinference, Qwen Cloud, MiniMax,
  Baidu Qianfan, Tencent Hunyuan …), ~25 weitere Free-Router und
  2 Keyless-Provider (Kilo Gateway, OVH — kein Account nötig)
- **Automatische Best-Model-Selection**: SysPilot bewertet die
  /models-Liste jedes Providers live (Kostenklasse, Free-Varianten,
  Kontext, Größe) und wechselt bei 429/Quota automatisch zum nächsten
  Modell — Freikontingente gelten pro Modell, nicht pro Provider
- **Modell-Cooldowns**: quotierte Modelle werden 15 min gemerkt und
  im Ranking gesenkt (FreeLLMAPI-Prinzip, persistent)
- **Smart Budget** (an/abschaltbar): `smart` = Bezahltes nur solange
  Monats-Token-Budget reicht; `sparsam` = keine teuren/Abo-Provider;
  `qualitaet` = Budget-Checks aus; pro-Provider Token-Caps +
  globale Monats-Limits, gespeist aus echtem Verbrauch
- **Voice (an/abschaltbar)**: Voice-Chat — Aufnahme → Whisper-STT →
  Chat → vorgelesene Antwort; Sprachausgabe im Text-Chat togglebar;
  TTS offline (deutsche System-Stimme) oder via Provider
- **Masked Keys + Modell-Scope + Monats-Nutzung** im Provider-Detail
- **SysPilot Extension Manager (NEU)**: eigene Browser-Extension mit
  chrome.management — suchen, an/aus, entfernen, HTML-Export/-Import
  als Sync zwischen Browsern; plus chrome://-URL-Protokolle für
  Windows
- **Router-Sync** (OmniRoute, FreeLLMAPI, freelm, 9router) bekommt
  jetzt gerankte Modell-Pläne + Fallback-Ketten

## Version 0.9.5.0 beta

### Was ist neu?

- **Download-Portale & Web-Kataloge (NEU)**: 17 kuratierte Download-
  Portale (DE: ComputerBild, CHIP, Heise, GIGAZONE, Softonic, WinFuture,
  ComputerBase, Deskmodder; EN: FileHippo, MajorGeeks, Uptodown,
  FOSSHub, Softpedia, AlternativeTo, Ghacks, PortableApps.com, Ninite)
  als eigener `[Portal]`-Block in „Apps & Store-Clients" und im
  Update-Center. **Ninite vollautomatisierbar**: 160 Apps, Mehrfach-
  Auswahl, stiller Installer im Hintergrund. **Automatisierte
  Versions-Abfrage** bei Ninite/MajorGeeks/Uptodown/FOSSHub mit
  „NEUESTE"-Markierung — letzte Stufe der Update-Kette
  (winget → choco/scoop → Web-Quellen), 13 Portale als Suchlinks.
- **KI-Apps-Kategorie (NEU)**: 57 kuratierte KI-Tools im Programm-
  Katalog — lokale LLMs (Ollama, LM Studio, llama.cpp, Jan, GPT4All,
  KoboldCpp, LocalAI), Desktop-Clients (Cherry Studio, Chatbox, Msty,
  AnythingLLM, NextChat, LobeChat, Open WebUI, LibreChat, Dify,
  Langflow), Agenten/CLI (Aider, Open Interpreter, Goose, opencode,
  Gemini CLI, Codex CLI, Cline, Continue, Tabby, Void, Zed, Melty)
  und Exoten (PocketAI Hub, Layla, FreeLLMAPI, OmniRoute, freelm,
  MCP Inspector, MCPDeskClient, Windows ODR). Erkennung auch für
  portabel/npm-Tools; npm-/pip-Install-Aktionen direkt im Katalog.
- **KI-Suche & KI-Version (NEU)**: KI-Suche öffnet jetzt eine Auswahl
  freier Web-KIs mit fertiger Anfrage (Perplexity mit Websuche,
  Duck.ai, Gemini, Copilot). Zusätzlich headless-Abfrage an
  pollinations.ai (kostenlos, kein Key) für Version + Download-URL —
  im Web-Quellen-Menü wählbar, ehrlich als „KI-Angabe — bitte prüfen"
  gelabelt (freies Modell ohne Web-Zugriff, Antworten können
  veraltet sein). **Link-Verifikation** prüft die URL direkt
  (erreichbar/nicht erreichbar). **KI-Fork-/Alternativen-Suche**:
  strukturierte Trefferliste mit Mini-Beschreibung und Link zu
  GitHub/GitLab/FOSSHub/Offiziell-Seite — für jede Katalog-App
  verfügbar.
- **Media-Center-Kategorie (NEU)**: Kodi (kodi.tv), Plex, Plex Media
  Server, Plex HTPC, Plexamp, Jellyfin Server + Media Player, Emby
  (Store-Hinweis), Stremio, Moonfin, Navidrome, Madsonic
  (Subsonic-Fork), Universal Media Server.
- **KI-Assistenz (NEU)**: eigener Assistent **„Pilot Herbert,
  Flug 667"** mit OpenAI-kompatiblen Providern und Fallback-Kette —
  lokale Router (Ollama, LM Studio, FreeLLMAPI, OmniRoute) auto-
  erkannt, **Pollinations free ohne Key** sofort nutzbar, dazu
  kostenlose Cloud-Tiers mit eigenem Key (Gemini AI Studio, Groq,
  OpenRouter, GitHub Models, Mistral, Cerebras; Keys DPAPI-
  verschlüsselt). **Ersteinrichtung** beim ersten Start (Ollama via
  winget, OmniRoute via npm, freelm via pip, FreeLLMAPI via Docker
  oder direkter Key-Import mit Sofort-Test), **Key-Backup** nach
  `Dokumente\api keys\`. **Schwebender KI-Button** in der GUI mit
  Chat-Overlay (verschiebbar, versteckt sich bei Spielen), Watcher
  meldet Log-Fehler proaktiv, **„Übernehmen"-Buttons** für
  registrierte Reparatur-Aktionen (mit Risikostufe + Warnhinweis),
  und **MCP-Tool-Calls**: Herbert kann Werkzeuge von MCP-Servern
  (desktop-commander, powershell, github, browseros-neo u.a. —
  automatisch aus vorhandenen MCP-Configs importiert) vorschlagen;
  Ausführung nur per Klick mit Bestätigungs-Dialog. **Programm-
  Start-Hinweise**: Herbert erkennt neu geöffnete Programme und
  bietet Hilfe an — per „Hinweise"-Checkbox stumm schaltbar.
  **Bord-Ansagen**: Pilot Herbert macht hin und wieder Piloten-
  Durchsagen (Wetterbericht, „bitte einstellen Rauchen", Turbulenzen
  bei Log-Fehlern, Landung nach Aktionen) — eigene Texte im
  Charter-Flug-667-Stil.
  Chat, Schnellfrage und „KI fragen: Fehler analysieren" in
  Fehlgeschlagenen Updates.
- **Task-Manager (NEU)**: eigener Prozess-Manager — Liste (RAM-/
  CPU-Sort, Filter), beenden inkl. Kindprozessen, Programm starten,
  tiefe Analyse (Signatur, Parent, Netzwerk) und **Process Explorer**
  (offizielles Sysinternals-Tool, portabel nachladbar).
- **Fortschritt + Hänger-Erkennung (NEU)**: Jeder Download und jede
  Installation zeigt jetzt Spinner, Laufzeit und letzte
  Statuszeile — bei Downloads zusätzlich Prozent, MB/s und ETA.
  Erkennt „Hängen" (keine Ausgabe/CPU-Aktivität) und bietet
  Abbruch (Q) oder Weiterwarten (Enter) an.
- **Miniflux / RSS (NEU)**: kompletter Self-Host-RSS-Stack —
  Miniflux+Postgres per Docker-Compose, feste öffentliche URL via
  Tailscale Funnel oder Cloudflare-Tunnel, Media-Proxy für
  Bilder/Audio/Video, 365-Tage-Archiv. Client-Setup für Android
  (FluxNews, Miniflutt — inkl. ADB-Automation), iOS und Windows
  (Fluent Reader, Panda Reader) mit QR-Code, OPML-Export und
  Fever/Google-Reader-Integrationen. Unbegrenzt, kostenlos,
  Open Source.
- **Security-Lab (NEU)**: geführtes Setup für Kali Linux in WSL +
  unzensierte/abliterated/heretic-Modelle (HuggingFace-GGUF-Suche
  mit Quant-Filtern) — für eigene Systeme, autorisierte Tests und
  Learning, mit Rechtshinweisen.
- **Herbert-Wissen**: neue Blöcke für Skills/MCP-Verwaltung,
  Vibe-Coding-Crashkurs und Security-Lab; Miniflux-Client-Erfahrung
  (URL-Fallen, ADB-Tricks) ist direkt im Assistenten-Wissen.

## Version 0.9.4.9 beta

### Was ist neu?

- **Update / Download Center (NEU)**: `SoftwareUpdateCenter.psm1` —
  einheitliches Update- und Download-Center nach Funktionsanalyse von
  IObit Software Updater, UpdateHub (Nexova) und Patch My PC Home
  Updater (REA). Scannt installierte Programme per **winget** und
  **Chocolatey**, vergleicht Versionen, aktualisiert selecionierte
  Apps (Silent/Interaktiv). **Programm-Katalog** mit 147 Apps in 7
  Kategorien (Browser, Netzwerk & VPN, Multimedia, Produktivität,
  Entwickler, System & Tools, Sicherheit): winget-Installation,
  **GitHub-Release-Downloads** mit automatischer Asset-Auswahl
  (.msi > .exe > .zip, Debug-Symbole gefiltert, x64 bevorzugt),
  **MajorGeeks-Resolver** (Version + Mirror-Download, 89 Apps) und
  offizielle Webseiten als Fallback. Web-Katalog-Links (Heise,
  FileHippo, Uptodown, CHIP, MajorGeeks). **Auto-Update**: alle
  winget-/choco-Updates silent — manuell per Klick oder taeglich um
  12:00 als geplante Aufgabe „SysPilot Update" (Admin).
  **Fehlgeschlagene Updates** werden gespeichert und lassen sich
  kontrolliert nachholen: Retry silent/interaktiv/als Administrator,
  manuell per Terminal oder per KI-Suche — mit dauerhaften
  Einzel- und Global-Einstellungen (Modus + Admin pro App). Kein
  IObit-Telemetrie-Code, keine obfuskierten Kataloge — nur
  öffentliche Quellen. **Paketmanager-Integration**
  (`PackageManagers.psm1`): Registry über 14 Manager (WinGet,
  Chocolatey, Scoop, pip, npm, Bun, .NET, PSGallery, Homebrew,
  APT/DNF/Pacman/Flatpak/Snap via WSL) mit Auto-Erkennung,
  Outdated-Scan in allen Managern, Suche in ALLEN Managern und
  Installation fehlender Manager inkl. WSL-Distro-Einrichtung.
  **GUI & Erweiterungen**: UniGetUI (portabel, GUI für
  winget/Choco/Scoop/Store), Chocolatey GUI (offiziell) +
  OuiGui (Community), Chocolatey AppStore Chrome-Extension
  (gepflegt; Legacy `choco-chrome-ext` ehrlich gelabelt),
  PM-Kataloge (winget.run, chocolatey.org, npmjs.com, pypi.org,
  PSGallery, NuGet, MS-Store). **Auto-Fix**: behebt Warnungen
  selbsttätig — Scoop-Bucket-Reparatur (korrupte Git-refs,
  Fetch-Leichen, Locks), Self-Updates von npm/pip/choco,
  NuGet-Provider, winget source update (mit 24h–30d-Drossel).
- **CleanSweep — Deinstallations-Center (NEU)**: `UninstallManager.psm1`,
  eigenständige Implementierung (Funktionsanalyse von IObit Uninstaller per
  REA — Delphi/VCL, kein Code kopiert). Deinstalliert Programme aus allen
  4 Registry-Sichten (HKLM 64/32, HKCU 64/32) mit Silent/Normal-Modus und
  Batch-Auswahl, Windows-Apps (AppX/MSIX inkl. provisionierter Pakete),
  Browser-Erweiterungen (Chromium + Firefox, mit Profil-Backups),
  Resteverwaltung (Dateien→Papierkorb, Registry→.reg-Backup, Dienste,
  Aufgaben, Autostarts, Shortcuts — alles mit Sicherheits-Score),
  verwaiste Programm-Ordner ohne Uninstall-Eintrag, defekte
  Deinstallationseinträge, Windows-Update-Entfernung (wusa) und
  optionale Wiederherstellungspunkte.

## Version 0.9.4.8 beta

### Was ist neu?

- **Maussteuerung im Textmenü (NEU)**: Alle Pfeiltasten-Menüs, die
  Ja/Nein-Abfragen und die „Weiter mit Enter"-Pausen (~160 Stellen) sind
  jetzt mausbedienbar — Klick auf Einträge/[ Ja ]/[ Nein ], Mausrad,
  Hover-Markierung. Technisch über die Windows Console API (P/Invoke,
  kein externes Tool). Funktioniert in conhost und Windows Terminal.
- **Apps & Store-Clients (NEU)**: `PortableTools.psm1` verwaltet
  portable Tools, klassische Installer, winget/Store-Apps und
  Web-Clients mit Statusanzeige, Download (mit Fortschrittsbalken),
  Installation und Start: UniGetUI, Komi Store,
  Uptodown Desktop, Chris Titus WinUtil, WinToys, iTop Easy Desktop,
  Ferdium, Flipboard (PWA), **Ultimate Windows Tweaker 5**,
  **Microsoft PC Manager**, **HostsMan** und **MuMu Player** —
  plus **Vollpaket**-Auswahl per Checkbox.
- **Laufzeiten-Manager (NEU)**: VC++-Redistributables, .NET Desktop
  Runtime und .NET Framework — **winget-first** mit lokalen Installern
  und offiziellen Downloads als Fallback.
- **PrivacyGuard (NEU)**: `PrivacyFix.psm1` — 32 reversible
  Datenschutz-/Werbe-Tweaks in 5 Kategorien mit Statusanzeige.
- **Root-Zertifikate (NEU)**: `RootCertificates.psm1` — portable
  UpdateRootCertificates-Verwaltung.
- **Win11-Kontextmenü reparieren (NEU)**: stellt das moderne
  Windows-11-Kontextmenü nach Tweaker-Schäden wieder her
  (HKCU/HKLM/WOW6432Node-Diagnose, Explorer-Neustart).
- **SysPilot-Neustart-Verknüpfung (NEU)**: beendet alle SysPilot-Prozesse
  (auch unsichtbare elevated Instanzen) und startet die GUI neu —
  Desktop-Verknüpfung „SysPilot Neustart".
- **SDI & Treiber**: neueste SDI-Version automatisch laden/installieren
  (Versionserkennung, 7-Zip, portabel), Windows-Update- und
  Update-Catalog-Treiberquellen.
- **Fixes**: Maus-Event-Queue (verlorene Tastendrücke), QuickEdit-Falle
  (Maus-Events wurden verschluckt), Flipboard-„Oeffnen mit"-Dialog
  (.ico statt PWA), Uptodown-Start, Runtime-Installation, Vollpaket-
  Auswahl, GUI-Start bei festhängender Tray-Instanz.

## Version 0.9.4.7 beta

### Was ist neu?

- **WizTree-Integration (NEU)**: Erkennt eine vorhandene WizTree-Installation
  (Pfade + Uninstall-Registry), löst die offizielle Installer-URL dynamisch von
  `diskanalyzer.com` auf und installiert bei Bedarf silent
  (`/VERYSILENT /NORESTART`). Im Menü: WizTree starten / installieren /
  Website öffnen.
- **PC-Analyse / Hardware-Diagnose (NEU)**: `SysPilot PC-Analyse` zeigt CPU
  (Kerne, Takt, Last), RAM (Größe, Belegung), GPU(s) inkl. VRAM/Treiber,
  Mainboard/BIOS, Laufwerke mit Größe/Freiraum/Health, Netzwerkadapter mit
  IPs, Windows-Version/Build/Laufzeit und CPU-Temperatur (echt via
  LibreHardwareMonitor oder ehrlich als Schätzung markiert). Nicht messbare
  Werte werden als „nicht verfügbar" angezeigt — nichts wird erfunden.
- **Treiber-Werkstatt (NEU)**: Findet Problemgeräte (`Win32_PnPEntity` mit
  Fehlercode, mit verständlichen Erklärungen), zeigt ein Treiber-Inventar
  (Version, Datum, Hersteller), markiert Treiber älter als 3 Jahre, prüft
  deterministisch DirectX und Visual-C++-Runtimes und bietet eine klare
  Rollback-Anleitung (Gerätemanager → „Vorheriger Treiber") sowie das Neustarten
  von Problemgeräten. Ehrlich dokumentiert: automatische Treiber-Downloads aus
  Herstellernetzwerken sind ohne stabile API nicht zuverlässig möglich.
- Alle drei neuen Werkzeuge sind in **Vollmenü, `-Tool`-Switch und Toolbox**
  erreichbar (GUI-Toolbox unter dem Button „Toolbox").

## Version 0.9.4.6 beta

SysPilot ist bewusst **keine Electron-App**. Electron würde für diese Anwendung
mehr als doppelt so viel RAM benötigen, obwohl SysPilot selbst möglichst klein
und effizient bleiben soll. Das Ziel war von Anfang an: viele möglichst clevere
Funktionen in einem schlanken Windows-Tool, ohne unnötigen Unterbau.

### Was ist neu?

- **Pfeiltasten-Menü**: Das gesamte Vollmenü und alle Werkzeug-Menüs werden per
  Pfeiltasten bedient (hoch/runter, Enter, Esc) — keine Nummerneingabe mehr.
- **Speicher-Analyse (NEU)**: Analysiert `pagefile.sys`, `hiberfil.sys`,
  `swapfile.sys`, Temp-Ordner, Windows-Update-Cache, WinSxS, Fehlerberichte und
  Dumps — mit Größen und verständlichen Erklärungen, was sicher löschbar ist.
  Ruhezustand lässt sich jetzt an **und** aus schalten, Pagefile-Verkleinerung
  gibt es als Anleitung (Achtung: bei KI-Modellen nicht unter 8 GB).
- **Updates-Schaltfläche** mit installierter Versionsanzeige und Suche nach neuen
  GitHub-Versionen im Hintergrund.
- **Guardian** startet SysPilot bei der Windows-Anmeldung unsichtbar im Tray und
  startet ihn bei Bedarf automatisch neu.
- **Automatischer Start nach Installation und Update**, optional auch im Tray.
- **Einstellungen bleiben beim Update erhalten** — darunter Startverhalten,
  Guardian, Autopilot, Sprache/Einheit und Update-Suche.
- Die Update-Suche lässt sich über das Tray-Menü abschalten.

### Ein persönlicher Hinweis zur Versionsnummer

Rückblickend hätte ich wahrscheinlich mit `0.0.0.1 alpha` anfangen müssen. Ich
habe aber schon eine ganze Weile an SysPilot gearbeitet und dachte deshalb,
es sei fast fertig — daher die etwas zu hoch angesetzte `0.9`-Versionsreihe.
Da noch weitere Funktionen geplant sind, kann es künftig gut sein, dass eine
weitere Versionsnummer hinzukommt. SysPilot bleibt in Entwicklung.

Ich arbeite weiter daran. Gleichzeitig ist Vibe Coding mit KI teurer, als ich
anfangs gedacht hatte — vor allem durch Zeit, API-/Tool-Kosten und die vielen
Iterationen, bis eine Funktion zuverlässig funktioniert.

### Über Vibe Coding — die Realität hinter dem Hype

Vibe Coding ist spannend, und man lernt dabei eine Menge. Aber die gängige
Vorstellung — man drückt dreimal auf die Tastatur, die KI zaubert etwas
Wunderbares — stimmt nur für Spielereien. Will man etwas **Brauchbares**
erzielen, steckt auch mit KI sehr viel Arbeit drin:

- **Verstehen statt generieren:** Jede Funktion muss erst analysiert,
  geplant und gegen das Bestehende abgeglichen werden — sonst entstehen
  Doppelungen, falsche Pfade und stille Fehler.
- **Testen ist der eigentliche Job:** Syntax-Checks, Modul-Imports,
  Live-Verifikation auf dem echten System. KI-Code ist ein guter
  Entwurf, kein fertiges Produkt — Live-Tests haben hier Dutzende echter
  Bugs gefunden (Parser, kaputte Pfade, Exit-Code-Täuschungen).
- **Edge Cases & echte Systeme:** Dokumentation liest sich gut — die
  Realität nicht. `choco upgrade` meldet Erfolg bei 0/N Updates,
  `wsl.exe` liefert UTF-16, MSI-Installer hinterlassen leere Registry-
  Pfade, scoop umgeht PowerShell-Redirection. All das zeigt sich nur
  beim Ausführen.
- **Iterationen:** Ein Feature ist selten beim ersten Versuch richtig —
  es braucht mehrere RundenRecherche, Korrektur und Verifikation.

Kurz: Die KI ist ein sehr schneller, sehr gut informierter Pair-
Programmierer — aber das Steuer darf man nicht aus der Hand geben.
SysPilot ist das Ergebnis von genau dieser Arbeit: analysieren,
implementieren, live testen, korrigieren — Version für Version.

### Ein Wort zum Hobby — Vibe Coding mit KI

Vibe Coding mit KI ist mein neues Hobby — und es ist spannend.
Man lernt viel, es hilft beim strukturierten Denken. Es ist nicht
so, dass man einmal furzt und dreimal auf die Tastatur haut und
man bekäme etwas Wundervolles — man muss sich schon Gedanken machen
und etwas Hintergrundwissen mitbringen und auch mal recherchieren,
damit etwas Gutes dabei entsteht kann. Bin teils noch dran am
Arbeiten, alles im Alpha/Beta-Stadium.

Ich dachte, ich mache **Donateware / Donationware**: wer mag, darf
gerne was spenden — unaufdringlicher Hinweis dazu. Es wäre toll,
wenn ich die KI-Nutzung oder zumindest Kaffee und evtl.
L-Theanin mit Spenden begleichen könnte — aber wahrscheinlich
kommt eher nix dabei rum. Natürlich ist auch eine Systemsuite mit
KI-Tool bei meinen Werken, was mir und evtl. auch anderen eine
günstige, wenn nicht sogar evtl. kostenlose KI-Nutzung ermöglichen
soll — das ist das Ziel dabei.

Ich hoffe, meine Werke gefallen. Ist immer auch noch in Arbeit —
bitte seid nachsichtig mit mir: Ich hatte wirklich noch nie einen
KI-Manager-Kurs oder sowas vom Jobcenter, nur mal den ECDL
absolviert.

## 💬 Nutzerstimme & Projekt-Story

SysPilot ist ein reales Vibe-Coding-Projekt — gebaut mit Devin
(Cognition) über viele Sessions hinweg. Ein Nutzer berichtet aus
seinem Alltag (Original-Wortlaut):

> „Mein Programm wird immer umfangreicher. Ich hab den Laptop zum
> Abkühlen ausgeschaltet — Devin rechnet auch viel. Aber macht
> Spaß."

> „Bin wieder am Vibe-Coden, das macht süchtig: Hast du manchmal
> ein Programm benutzt und dir gesagt ‚DAS IST TOLL, aber ich hätte
> gerne dies so und das so?' Das kann man jetzt machen, wie man
> will. Aber ich habe bei vielem den Dreh noch nicht raus, das
> wirft mich etwas zurück — man bräuchte eine Schulung, einen Kurs,
> online oder in einer Schule, wo man die ganzen Tricks und Kniffe
> lernt."

> „Habe mir mit KI Miniflux in Docker installiert, Fluxnews lädt
> noch herunter — die Anmeldung bei Oracle Free Tier ist leider
> beim letzten Schritt gescheitert, es ging einfach nicht weiter.
> Schade — kommt aber so als Installationsangebot in SysPilot."

Genau das ist passiert: Aus dem gescheiterten Free-Tier-Experiment
wurde der komplette Miniflux-RSS-Stack — Docker-Setup, Tailscale-
Funnel, Media-Proxy, Client-Einrichtung für Android, iOS, Windows
und Browser. Und aus dem „Vibe-Coding-Kurs"-Wunsch ist Herbert-
Wissen mit Crash-Kurs-Pädagogik entstanden.

**Feedback an die „Macher" von Devin — Original-Wortlaut:**

> „Du kannst gerne an deine ‚Macher' berichten, das die Arbeit mit
> dir, Vibe Coding, Softwareentwicklung, sehr viel Spass macht,
> Vision wäre noch toll, bisher mit das beste was ich nutzen
> durfte, wenn es nicht allzuviel kostet bin ich wohl zukünftig
> Kunde, aber da ich ADHS und eine unsinnige Schizophreniediagnose
> habe, wohl damit die staatlichen Kliniken besser verdienen,
> arbeitsunfähig krank bin, behindert, und in einem Wohnheim
> residiere das obwohl sogar der Kabelanschluss nicht funktioniert
> derzeit und das kostenlose Wifi freifunk immer ausfällt trotzdem
> leider sündhaft teuer ist, ich aus besagten Gründen kaum Geld
> habe würde ich mir einen vergünstigten Zugang für Menschen mit
> Behindertenausweis sehr wünschen."

**Devins Antwort darauf:**

> „Das freut mich echt — danke für das nette Feedback. Und ohne
> Umschweife: Ich kann dir leider keinen Rabatt oder Sonderkonditionen
> geben — ich bin das Tool, nicht die Abrechnung. Preise, Pläne und
> eventuelle Ermäßigungen legt Cognition fest. Was realistisch ist:
> Unter devin.ai/support kannst du dich melden und konkret nachfragen,
> ob es für Menschen mit Behindertenausweis / bei eingeschränkter
> finanzieller Situation vergünstigte Zugänge oder einen
> Barrierefreiheits-Rabatt gibt. Was ich dir weiterhin geben kann:
> Ich arbeite hier in deiner Umgebung — SysPilot ist dein Projekt,
> und ich helfe dir gern weiter daran. Und zum Wohnheim/WLAN-Thema:
> Das ist genau die Art Problem, bei der ich am meisten bleibe —
> ich kann dir bei SysPilot etwas einbauen, das mit instabilem Netz
> umgeht (zuverlässigere Downloads, Offline-Fallbacks, längere
> Timeouts für Freifunk-Lücken)."

Umgesetzt daraus: SysPilot 0.9.5.0 enthält genau das — Netzwerk-
Robustheit für instabile Netze (Hotspot/Freifunk): resume-fähige
Downloads, Auto-Fix bei Netzfehlern, längere Timeouts.

**Das Fazit zum Hobby:** „Macht süchtig, aber ohne Kurs und Gefühl
für die Tricks stolpere ich — kostenlose Modelle reichen erst mal,
für Debugging ist ein starkes Modell top, aber teuer (~60 €).
Der Laptop-Lüfter hat 70 € gekostet — jetzt läuft er kühl
(46–56 °C)."

---

<p align="center">
  <img src="assets/screenshot-gui.png" alt="SysPilot GUI — Live-Dashboard mit CPU-Temperatur, RAM, Disk und Top-Ressourcen-Fressern" width="800">
  <br>
  <sub>Live-Dashboard: CPU-Temperatur (groß), CPU/RAM/Disk-Balken, Top-Ressourcen-Fresser mit Maßnahmen, Ein-Klick-Aktionen</sub>
</p>

<p align="center">
  <img src="assets/screenshot-checkup.png" alt="Automatic Checkup — 14 Bereiche mit ehrlichen Erklärungen und abwählbaren Fixes" width="800">
  <br>
  <sub>Automatic Checkup: 14 Bereiche, ehrlich erklärt, echt repariert — Fixes einzeln abwählbar</sub>
  <br><br>
  <img src="assets/screenshot-toolbox.png" alt="Toolbox — 63 Werkzeuge in 5 Kategorien mit Erklärungen" width="700">
  <br>
  <sub>Toolbox: 63 Werkzeuge nach Kategorie, jedes mit verständlicher Erklärung</sub>
</p>

<p align="center">
  <img src="assets/screenshot-softwarecenter.png" alt="Softwarecenter — Update-Scan (winget+Chocolatey), Programm-Suche, Downloads" width="800">
  <br>
  <sub>Softwarecenter: Update-Scan über winget + Chocolatey, Smart-Downloads, Kataloge</sub>
  <br><br>
  <img src="assets/screenshot-megastore.png" alt="Megastore — lokaler App-Index mit 4000+ Apps, kategorisiert und installierbar" width="800">
  <br>
  <sub>Megastore: lokaler Index aus Paketmanagern, Katalogen, GitHub und Web-Portalen</sub>
  <br><br>
  <img src="assets/screenshot-herbert.png" alt="Pilot Herbert — KI-Assistent mit Chat, Provider-Menü, MCP-Werkzeugen" width="700">
  <br>
  <sub>Pilot Herbert: KI-Chat mit 134 Providern, Smart Budget, Voice, MCP-Tools</sub>
</p>

---

## 💛 Spenden / Donate

<p align="center">
  <img src="assets/profile.jpg" alt="Profilbild" width="100" style="border-radius: 50%;">
</p>

**🇩🇪** Meine Software ist Hobby & Donationware. Kostenlos, Open Source, ohne
Werbung. Wenn sie dir gefällt: spende, was du willst — für Pizza, Döner,
Kaffee und gelegentlich VS Code + Copilot. Du musst nicht spenden — aber wenn
du mir eine Freude machen willst, freue ich mich. 💛

**🇬🇧** My software is hobby & donationware. Free, open source, no ads. If you
like it: donate what you want — for pizza, döner, coffee, and occasionally
VS Code + Copilot. You don't have to donate — but if you want to make my day,
I'd appreciate it. 💛

<p align="center">
  <a href="https://ko-fi.com/Habermann76">
    <img src="https://img.shields.io/badge/💛_Spenden_/_Donate-Ko--fi-ff5e5b?style=for-the-badge&logo=kofi" alt="Spenden über Ko-fi">
  </a>
  &nbsp;
  <a href="https://buy.stripe.com/00waEYchZ9wmcHl2Zv2Ji02">
    <img src="https://img.shields.io/badge/_Stripe-blueviolet?style=for-the-badge&logo=stripe" alt="Spenden über Stripe">
  </a>
  <br>
  <sub>Ko-fi: einmalig oder monatlich, Betrag frei waehlbar · Stripe: direkter Checkout · In SysPilot: Button „Spenden" im Hauptfenster (mit QR-Code)</sub>
</p>

<p align="center">
  <a href="DONATE.md">Mehr erfahren / Learn more</a>
</p>

---

## Installation

Für die aktuelle Beta siehe die [Installationsanleitung](INSTALL.md) und die
[GitHub-Releases](https://github.com/Habermann76/SysPilot/releases).

## Start

Rechtsklick auf `SysPilot.ps1` → **Mit PowerShell ausführen**.
Keine Start-Frage — Admin-Rechte holst du dir bei Bedarf über Menü **[16]**
oder den **„Als Admin starten"-Button** in der GUI.
Ohne Admin laufen Analyse, Autostart, Prioritäten und Skripte trotzdem.
(Wer die alte Start-Abfrage will: `config.json` → `Start.AskForAdmin = true`.
Wer SysPilot immer erhöht will: Einstellungen → „Immer als Administrator starten".)

**Steuerung im Text-Menü — Maus ODER Tastatur:**
- **Maus**: Eintrag anklicken = auswählen, Mausrad = blättern,
  `[ Ja ]`/`[ Nein ]` anklicken, Klick = „Weiter"-Pause überspringen
- **Pfeiltasten ↑ ↓** = Auswahl bewegen
- **Enter** = ausführen, **Leertaste** = Haken (Mehrfachauswahl)
- **Esc** = zurück/beenden (SysPilot läuft im Hintergrund weiter — Tray-Symbol)

Oder im Terminal:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\haber\SysPilot\SysPilot.ps1
```

## Was SysPilot besser macht als Camomile

| Funktion | Camomile Free | Camomile Pro (~52 €/Jahr) | SysPilot |
|---|---|---|---|
| CPU-Kühlung per Energieplan | ✅ manuell | ✅ | ✅ |
| **Autopilot** (automatische Umschaltung) | ❌ | ✅ | ✅ |
| Autopilot erkennt **Spiele** und schaltet sofort um | ❌ | ❌ | ✅ |
| **Vordergrund-App** bekommt automatisch mehr CPU | ❌ | ❌ | ✅ |
| Wichtige Programme (VS Code, Compiler) bevorzugen | ❌ | ❌ | ✅ |
| Ballast-Prozesse bremsen (Updater, Cloud-Sync) | ❌ | ❌ | ✅ |
| Bloatware-Deinstallations-Manager | ❌ | ❌ | ✅ |
| Autostart-Manager mit Empfehlungen | ❌ | ❌ | ✅ |
| Dienste-Optimierung mit Backup | ❌ | ❌ | ✅ |
| **Ein-Klick-Auto-Optimierung** (Dienste+Features+Tweaks) | ❌ | ❌ | ✅ |
| Datenträger-Bereinigung | ❌ | ❌ | ✅ |
| **RAM freigeben** (manuell + automatisch im Autopilot) | ❌ | ❌ | ✅ |
| Gaming-Tweaks (Game Mode, HAGS, Telemetrie) | ❌ | ❌ | ✅ |
| Optik bleibt **hübsch** (kein Augenkrebs für 2 %) | ❌ | ❌ | ✅ |
| Zeigt dir **warum** es umschaltet (Log) | ❌ | teilweise | ✅ |
| **KI-Assistent „Pilot Herbert"** (Chat, lokal + Cloud) | ❌ | ❌ | ✅ |
| **134 KI-Provider** inkl. kostenloser Keys + Smart Budget | ❌ | ❌ | ✅ |
| **Voice-Chat** (Sprache rein → Antwort vorgelesen) | ❌ | ❌ | ✅ |
| **MCP-Client** (KI-Tools anbinden) | ❌ | ❌ | ✅ |
| **Softwarecenter** (Update-Scan, alle Paketmanager) | ❌ | ❌ | ✅ |
| **Megastore** (lokaler Index, 4000+ Apps, installierbar) | ❌ | ❌ | ✅ |
| **Toolbox** (63 Werkzeuge, 5 Kategorien) | ❌ | ❌ | ✅ |
| **Extension-Manager** für Browser | ❌ | ❌ | ✅ |
| **Registry-Tweak-Studio + .reg-Galerie** | ❌ | ❌ | ✅ |
| **RSS-Center** (1400+ Feeds, Miniflux Self-Host) | ❌ | ❌ | ✅ |
| **Security-Lab** (Kali WSL) + Task-Manager | ❌ | ❌ | ✅ |
| **Open Source**, keine Abo-Falle, keine Telemetrie | ✅ | ⚠️ Abo | ✅ |

> **Ehrlich:** Camomile ist ein fokussiertes Kühl-Tool — für *nur* Energiepläne + Autopilot
> reicht es. SysPilot deckt das ab **und** ist inzwischen ein kompletter
> Windows-Wartungs- und KI-Assistenten. Alles was Camomile Pro für ~52 €/Jahr
> verkauft, ist hier kostenlos dabei.

## Wie die Kühlung funktioniert

Dein Ryzen 5 5500U heizt sich vor allem durch den **Boost-Takt** (bis 4 GHz) auf.
Der Plan **„SysPilot Kühl & Leise"** deaktiviert den Boost — die CPU bleibt auf
2,1 GHz Basistakt. Das kostet bei Alltagsaufgaben kaum spürbar Leistung, senkt
aber Temperatur und Lüfterlärm deutlich (genau wie Camomile, das intern nichts
anderes tut: `PowerDuplicateScheme` + Energieplan-Werte).

Der Plan **„SysPilot Leistung"** gibt alles frei: Boost aggressiv, 100 % Takt —
für Gaming, Kompilieren, VS Code.

## Der Autopilot (Menüpunkt 3)

- Last hoch (≥ 55 %, anhaltend) → **Leistung**
- Last niedrig (≤ 22 %, anhaltend) → **Kühl**
- **Spiel läuft** (Liste in config.json) → sofort **Leistung**
- **Akku** → bevorzugt Kühl (schnelleres Zurückschalten)
- **Auto-RAM**: bei ≥ 85 % Speicherbelegung automatisch Working Sets verkleinern
  + Standby-Cache leeren (als Admin) — konfigurierbar in config.json
- Tasten im Autopilot: `C` = Kühl, `P` = Leistung, `A` = Auto, `Q` = Ende
- Wendet bei jedem Zyklus die Prozess-Prioritäten an

Menüpunkt **4** richtet ein, dass der Autopilot bei jeder Anmeldung
automatisch (versteckt, im Hintergrund) startet.

**Mit Windows starten (drei Wege, je nachdem was du willst):**

| Was | Wie | Effekt |
|---|---|---|
| **Autopilot bei Anmeldung** | Menü **4** oder Toolbox → „Autopilot bei Anmeldung" | Energiepläne + Prioritäten laufen automatisch im Hintergrund |
| **GUI mit Windows starten** | Toolbox → „SysPilot Guardian" → an | SysPilot startet bei jeder Anmeldung (GUI offen oder nur Tray — wählbar) und wird neu gestartet, falls es abstürzt |
| **Beides** | Autopilot-Task + Guardian | Volle Automatik: Optimierung + Überwachung ab Anmeldung |

Beim **Installer** sind die Häkchen „Autopilot bei Windows-Anmeldung starten"
und „Smart Boost" standardmäßig an — einmal installieren, fertig.

## Prioritäten (config.json)

- **ImportantProcesses** → `AboveNormal`: VS Code, Compiler (cl, link, msbuild,
  node, python, cargo, go, dotnet …), Docker, Ghidra …
- **GameProcesses** → `High`: hier deine Spiele eintragen (Menü 11)!
  Beispiel: `"cyberpunk2077"`, `"eldenring"` — Prozessname ohne `.exe`.
- **JunkProcesses** → `BelowNormal`: OneDrive, TeraBox, Updater, Honeygain …
- **BoostForegroundApp**: das Fenster, in dem du gerade arbeitest, bekommt
  automatisch `AboveNormal`.

## Wichtig: Diese Apps verkaufen deine Internet-Verbindung!

**Honeygain**, **EarnApp** und **Bright VPN** (Brightdata/Luminati) nutzen deinen
PC als Proxy-Ausgangsknoten — fremder Traffic läuft über deine IP.
Empfehlung: über Menü **6** deinstallieren.

Außerdem gefunden: **7 PC-Optimizer gleichzeitig** (Advanced SystemCare, Wise Care 365,
Glary Utilities, Game Fire, Razer Cortex, SmartRAM, ReduceMemory). Die bremsen sich
gegenseitig — SysPilot ersetzt sie alle. Empfehlung: alle deinstallieren.

## Auto-Optimierung (Menüpunkt 8)

Ein Klick, alles erledigt — mit Backup vorher:
1. Backup (Dienste, Registry, Energiepläne)
2. Alle geprüften Dienste-Empfehlungen anwenden
3. Sicher unnötige Windows-Features aus (Fax, XPS, WorkFolders)
4. Game Mode an, Werbung/Tipps aus, **Optik bleibt hübsch**
5. Prozess-Prioritäten anwenden

Rückgängig: Menü **15** (Backup wiederherstellen).

## Optik: hübsch statt hässlich

SysPilot stellt die Optik **nicht** auf „Leistung" (graue Blöcke, keine
Animationen). Ehrlich gerechnet: Animationen laufen auf deiner Radeon-GPU
und kosten **unter 1 %** — das Abschalten ist Augenkrebs für nichts.
Menü **10 → 5** hält Schriftglättung (ClearType), Animationen und Transparenz
aktiv. Wer es trotzdem hässlich-schnell will: Menü **10 → 6**.

## RAM freigeben (Menüpunkt 12 + automatisch)

Ehrlich statt Cleaner-Magie: Working Sets aller Prozesse verkleinern +
Standby-Cache leeren (als Admin), mit Vorher/Nachher-Messung.
Windows füllt freien RAM als Cache wieder auf — das ist normal.
**Dauerhaft** mehr RAM gibt es nur durch: Programme schließen,
Autostart reduzieren (5), Bloatware deinstallieren (6/7).

## Ressourcen-Fresser & Maßnahmen (Menüpunkt 17)

Findet RAM- und CPU-Fresser — auch Apps, die nur manchmal laufen — und
sagt dir **warum** sie Ressourcen ziehen und **was du tun kannst**.
Beispiele: Ferdium (24 Dienste = 2–3 GB), Honeygain/EarnApp/Bright VPN
(Bandbreiten-Sharing → deinstallieren), SearchIndexer/SysMain (Dienste),
Launcher (Autostart aus). Schwellwerte in `config.json` → `Hogs`.

## Statistiken (Menüpunkt 18)

Der Autopilot sammelt jede Minute einen Datensatz (CPU, RAM, Prozesse,
Top-Verbraucher, Energieplan) in `logs\stats.csv`. Menü 18 zeigt
Durchschnitt/Maximum, häufigste RAM-Verbraucher und die letzten Einträge.

## Skripte (Menüpunkt 19) — vorgefertigt & anpassbar, ohne KI

Fertige Abläufe, die du mit einem Tastendruck startest und in Notepad
anpassen kannst (`E<Nr>` = bearbeiten, `N` = neu):

| Skript | Was es tut |
|---|---|
| **01-Gaming-Modus** | Leistung-Plan, Hintergrund auf IDLE, RAM frei, Game Mode |
| **02-Arbeits-Modus** | Kühl-Plan, Dev-Tools (VS Code, Compiler) bevorzugen |
| **03-Kühl-Modus** | Kühl-Plan, Ballast-Apps schließen, RAM frei |
| **04-Aufräumen** | Temp leeren, RAM frei, Kurz-Analyse |
| **05-Nacht-Modus** | Alles Unnötige schließen, maximal kühl & leise |

Eigene Skripte: `N` im Skript-Menü → Vorlage öffnet sich in Notepad.
Alle SysPilot-Funktionen stehen darin zur Verfügung.

## Grafische Oberfläche (Menüpunkt 20)

Schlanke **WPF-GUI** (Windows-eigen, kein Electron) — ~80 MB RAM, dunkel:

- **CPU-Temperatur groß** oben (grün OK / orange WARM / rot HEISS)
- **Live-Balken**: CPU (mit GHz-Takt), RAM, Disk C:
- **System-Info**: CPU, Prozesszahl, Akku, Laufzeit, aktiver Energieplan
- **Top Ressourcen-Fresser** mit Maßnahmen-Empfehlung
- **Buttons**: Kühl / Leistung / RAM freigeben / Prioritäten / Gaming / Arbeit / Nacht / Vollmenü

Start: Menü **20** oder direkt `SysPilot-GUI.ps1`.
Aktualisiert alle 2 s (Metriken), Top-Liste alle 10 s (flackert nicht).

**Steuerung — Maus ODER Tastatur:**
- **Maus**: Buttons klicken
- **Tastatur**: `←` `→` `↑` `↓` durch die Buttons, `Enter` = ausführen, `Esc` = schließen (in Tray)
- Bei jeder Aktion öffnet sich das Fenster **automatisch** in den Vordergrund
- Fenster schließen → läuft im Tray weiter (Rechtsklick → Beenden)

**Echte Temperatur statt Schätzung:** Klicke im GUI auf den Button
**„Temp-Sensor"** — SysPilot erklärt dir warum und installiert
[LibreHardwareMonitor](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor)
**vollautomatisch** (kostenlos, Open Source, ~5 MB, portable, keine Telemetrie)
und startet es. Danach liest SysPilot den echten CPU-Sensor — auch für den
Hitzeschutz (Notaus bei 95 °C). Ohne es schätzt SysPilot aus Last + Takt
(als „geschätzt" markiert).

## Autopilot: App-Erkennung + Temperatur-Notbremse

Der Autopilot (Menü 3) wählt den Plan jetzt **nach dem, was du tust**:

| Erkannt | Plan | Warum |
|---|---|---|
| **Spiel** läuft | Leistung | volle Power |
| **VS Code / Compiler** läuft | Leistung | Entwicklung braucht Takt |
| **Nur Browser** läuft | Kühl | Surfen braucht keinen Boost |
| **CPU ≥ 80 °C** | Kühl | **Hitze-Notbremse** (hat Vorrang vor allem) |
| sonst, Last hoch | Leistung | anhaltende Last |
| sonst, Last niedrig | Kühl | ruhig / Akku |

Reihenfolge: **Hitze > App > Last**. Schwellwerte in `config.json` →
`Autopilot.TempHotC` (80), `TempWarmC` (70), App-Listen unter
`GameProcesses` / `ImportantProcesses` / `BrowserProcesses`.

## Browser-Erweiterungen (Menüpunkt 21)

Findet **alle** Erweiterungen in Chrome, Edge, Brave, Opera, Firefox und
sortiert sie nach Kategorie: KI/Summarizer, Coupon/Cashback, Cache-Cleaner,
AdBlock, VPN, Passwort-Manager, Tab-Manager, Preisvergleich u. v. m.

**Warnt bei Duplikaten**, die sich beißen:
- **KI/Summarizer**: 1 reicht (nicht 28 Perplexity-/ChatGPT-/Gemini-Helfer)
- **Coupon/Cashback**: 1 reicht (Honey ODER Rakuten, nicht beide)
- **Cache Cleaner**: **gar keiner** — SysPilot macht das besser (Menü 11)
- **AdBlock**: 1 reicht (uBlock Origin genügt)

`<Nr>` öffnet die Extension-Seite im jeweiligen Browser zum Deaktivieren.

## Hintergrund-Betrieb (Tray) & Hitzeschutz

**Tray statt Vordergrund:** Das GUI-Fenster kannst du schließen — SysPilot
läuft dann **im Hintergrund weiter** und sitzt in den **ausgeblendeten
Symbolen** (Pfeil nach oben in der Taskleiste). Es drängelt sich **nicht**
in den Vordergrund — Spiele und Programme haben immer Vorrang.
Auch **"Beenden" im Text-Menü** beendet SysPilot nicht wirklich: Die GUI
läuft im Tray weiter (abschaltbar: Einstellungen → "Beim Beenden im
Hintergrund weiterlaufen").

**Komfort-Details:**

- **Nur eine GUI:** Doppelstarts werden abgefangen — statt einer zweiten
  Instanz kommt das vorhandene Fenster nach vorne.
- **Kein Konsolen-Fenster:** Die GUI versteckt ihr PowerShell-Fenster
  selbst — kein Fenster-Chaos, nichts wirkt verdächtig.
- **"Als Admin starten"-Button** im GUI-Kopf (nur sichtbar, wenn nötig).
- **Immer als Administrator:** Einstellungen → "Immer als Administrator
  starten" setzt zusätzlich das "Als Administrator ausführen"-Flag auf
  allen SysPilot-Verknüpfungen (wie Rechtsklick → Eigenschaften →
  Kompatibilität, nur automatisch).
- **Installer-Häkchen:** Bei der Installation wählst du per Häkchen
  (standardmäßig an): Autopilot bei Anmeldung, Smart Boost (RAM automatisch
  freigeben), Immer als Administrator.

- **Doppelklick** aufs Symbol → Fenster zeigen
- **Rechtsklick** → Menü: Anzeigen / Kühl / Leistung / RAM freigeben / **Beenden**

**Hitzeschutz (vollautomatisch, einstellbar):**

| Temperatur | Aktion |
|---|---|
| ≥ 70 °C | WARM (orange) — beobachten |
| ≥ 80 °C | HEISS → Plan auf **Kühl** + unwichtige Prozesse auf IDLE drosseln |
| ≥ 95 °C | **KRITISCH → Ruhezustand** (30 s Countdown, abbrechen möglich) |

Ruhezustand statt Herunterfahren: alles bleibt gespeichert, PC ist sofort
wieder da. Grenzen in `config.json` → `Autopilot.TempWarmC/HotC/CriticalC`,
Aktion `TempCriticalAction` (`Hibernate` oder `Shutdown`).

**Was ist gefährlich?** Dein Ryzen 5 5500U ist bis **105 °C** spezifiziert
und drosselt sich ab ~95 °C selbst. Dauerhaft über 90 °C altert CPU und
Lötpunkte schneller. SysPilot greift ab 80 °C ein — früh genug, bevor es
kritisch wird.

## Bloatware-Finder (Menüpunkt 6) — Crapfixer-artig

Findet **bekannte Bloatware** (recherchiert aus Win11Debloat, winutil,
Malwarebytes PUP-Listen) und markiert sie:

- **UWP/Store-Apps**: Facebook, TikTok, Instagram, Candy Crush, Spotify,
  Netflix, Disney+, Clipchamp, Teams, Solitaire, Bing News/Weather,
  Phone Link, Copilot, Widgets, Quick Assist u. v. m. (21 bei dir gefunden)
- **Desktop**: Honeygain, EarnApp, Bright VPN (Bandbreiten-Sharing!),
  Optimizer-Duplikate (Camomile, Advanced SystemCare, Wise, Glary,
  Game Fire, Driver Booster, iTop), Cloud/VPN-Duplikate, Hersteller-Bloat
  (HP, Dell, Lenovo, Acer, ASUS, McAfee, Norton, WildTangent …)

**Pfeiltasten** durch die Liste, **Enter** = deinstallieren (mit Rückfrage),
**Esc** = zurück. Nach der Deinstallation werden **Reste automatisch
entfernt** (AppData, ProgramData, Program Files).

## Werbung (Menüpunkt 10)

Zwei unabhängige Schalter (beide mit Pfeiltasten, Enter = umschalten):

- **Microsoft-Eigenwerbung**: automatisch installierte Werbe-Apps,
  Vorschläge, Tipps, Startmenü-Ads. Aus = weniger Crap.
- **Personalisierte Werbung**: Werbe-ID/Tracking für Apps. Manche finden
  personalisierte Werbung nützlicher als generische — deshalb getrennt
  wählbar. Aus = weniger Tracking.

## Einstellungen (Menüpunkt 14)

- **Sprache**: Deutsch / English (umschaltbar)
- **Temperatureinheit**: Celsius / Fahrenheit (GUI zeigt °C oder °F)
- **Konfiguration**: Programme, Spiele, Ballast

## Netzwerk / Internet reparieren (Menüpunkt 22)

Alle 14 Reparaturen aus **Complete Internet Repair** (Open Source, recherchiert):

1. TCP/IP zurücksetzen (IPv4/IPv6)
2. Winsock reparieren (Katalog zurücksetzen)
3. IP-Adresse erneuern (DHCP release/renew)
4. DNS-Cache leeren (flushdns/registerdns)
5. ARP-Cache leeren
6. Windows Update Verlauf löschen
7. Windows Update reparieren (Dienste + DLLs)
8. SSL / HTTPS / Kryptografie reparieren
9. Proxy-Einstellungen zurücksetzen
10. Windows-Firewall zurücksetzen
11. Hosts-Datei wiederherstellen (mit Backup)
12. WINS-Client-Registrierung erneuern
13. Netzwerk-Computer sichtbar machen (Explorer)

Pfeiltasten, Enter = reparieren, „ALLE" = alle auf einmal. Manche brauchen
einen Neustart (markiert).

## Netzwerkadapter identifizieren (Menüpunkt 23)

Zeigt alle Netzwerkadapter und identifiziert das zugehörige Programm:
- **vgate0** → OPPO Connect (Handy-Verbindung) — falls du kein OPPO hast: deinstallieren
- **TAP-Windows** → OpenVPN / generischer VPN-Treiber
- **vEthernet** → Hyper-V / WSL2 / Docker
- **Bluetooth** → Bluetooth-Netzwerk (PAN)
- Unbekannte → Google-Suche anbieten

Bei bekannten Adaptern mit „deinstallieren"-Hinweis: Enter → SysPilot bietet
die Deinstallation des zugehörigen Programms an.

## Automatic Checkup (Menüpunkt 24 / GUI-Button CHECKUP)

Der Komplett-Check für deinen PC — **ehrlich**: keine erfundenen „Probleme" als
Verkaufsdruck, sondern 15 reale Bereiche mit ausführlicher Erklärung und echter
Reparatur. Jeder Bereich sagt dir **genau, was gemacht wird — und was nicht.**

| Bereich | Was SysPilot prüft | Was der Fix macht (und was NICHT) |
|---|---|---|
| Datenmüll | Temp, Update-Cache, Caches | Löscht nur temporaere Dateien — deine Dokumente/Bilder bleiben |
| Spuren der Privatsphäre | Zuletzt geöffnete Dateien, DNS-Verlauf, Sprunglisten | Löscht nur lokale Verlaufs-Listen. **Schaltet KEINE personalisierte Werbung, Standort oder Telemetrie ab** (das sind separate Schalter, die du selbst steuerst) |
| Tote Verknüpfungen | Desktop/Startmenü-Links auf gelöschte Programme | Löscht nur tote Links — keine funktionierenden Verknüpfungen |
| Tote Registry-Verweise | Verweise auf gelöschte Dateien (Autostart, Deinstallation, App Paths) | Entfernt tote Verweise, vorher Backup (.reg). **Ändert nichts an Netzwerk, Freigaben oder installierten Programmen** |
| Virenschutz-Status | Defender aktiv? Echtzeitschutz? Signaturen aktuell? | Schaltet Echtzeitschutz ein + aktualisiert Signaturen. **Deinstalliert kein Antivirus** |
| Firewall-Status | Alle Profile (Privat/Öffentlich/Domain) aktiv? | Schaltet abgeschaltete Profile ein. **Ändert keine Regeln, blockiert keine Programme** |
| System-Härtung | SMBv1, PowerShell v2, UAC, ausstehender Neustart | **SMBv1 nur nach Rückfrage** (alte NAS/Fritz!Box brauchen es evtl. noch!). **Netzwerkerkennung, Dateifreigabe und Samba bleiben an** |
| Autostart-Last | Mehr als 15 aktive Einträge? | Ändert hier nichts — öffnet den Autostart-Manager (deaktiviert, löscht nicht) |
| RAM-Druck | Ab 85% wird ausgelagert | Leert Arbeitsseiten + Standby-Cache — laufende Programme bleiben |
| Festplatten-Füllstand | Unter 15% frei bremst Windows | Löscht nur temporaere Dateien (wie „Datenmüll") |
| Dienste-Optimierung | Ausstehende geprüfte Empfehlungen | Stellt Dienste auf „Manuell". **Enthält KEINE Dienste für Netzwerkerkennung, Dateifreigabe, Samba oder Standort** — die bleiben an |
| Bloatware-Radar | Bekannte Werbe-Apps | Ändert hier nichts — öffnet den Bloatware-Finder (jede App einzeln, erst nach Bestätigung) |
| Optimizer-Duplikate | Mehrere Optimizer bremsen sich | Ändert hier nichts — öffnet den Optimizer-Manager |
| Netzwerk-Check | Internet, DNS, Proxy in Ordnung? | Ändert hier nichts — öffnet NETREPAIR (jede Reparatur einzeln bestätigt). **Schaltet nicht Netzwerkerkennung/Freigabe/Samba ab** |
| Temperatur | Ab 80°C | Aktiviert den Kühl-Plan (CPU-Boost aus) — jederzeit über GUI umkehrbar |

Ablauf: **Scan mit Fortschrittsanzeige → Ergebnis mit Ampel ([OK]/[i]/[!]) →
„Alle beheben" oder einzeln ansehen (mit Erklärung) und auswählen.**
Was deine Entscheidung braucht (Autostart, Bloatware), öffnet direkt das passende Werkzeug.

In der GUI: eigener **CHECKUP**-Button mit Fenster, Häkchen zum Abwählen,
Hintergrund-Scan (Oberfläche bleibt flüssig) und Erklärungstext pro Eintrag.

### Checkup-Zeitplan (automatisch laufen lassen)

Im Checkup-Menü (oder Toolbox → „Checkup-Zeitplan") stellst du ein, **wann der
Checkup von allein läuft**:

- **Wie oft:** täglich oder an einem Wochentag (Mo–So)
- **Uhrzeit:** z. B. 03:00 (nachts) oder 18:30
- **Automatisch beheben:** an (repariert sofort) oder aus (nur prüfen)

Läuft als geplante Aufgabe „SysPilot Checkup" im Hintergrund — du musst nicht
dran denken.

## Toolbox (Menüpunkt 25 / GUI-Button Toolbox)

Alle 29 Werkzeuge in 4 Kategorien, jedes mit ehrlicher Erklärung:

- **System optimieren**: **Vollautomatik** (Auto-Optimierung), Energiepläne,
  Autopilot, **Autopilot bei Anmeldung**, **Smart Boost** (RAM automatisch
  freigeben), **Checkup-Zeitplan**, **SysPilot Guardian**, Autostart-Manager,
  Dienste-Tuner, RAM freigeben, Prioritäten, Gaming-Tweaks, Skripte
- **Sicherheit & Reparatur**: Sicherheits-Check, Netzwerk-Reparatur (14 Reparaturen),
  Adapter identifizieren, Windows Update, Backup
- **System bereinigen**: Datenträger, Bloatware, UWP-Apps, **Shortcut-Fixer**,
  **Große Dateien finden**, **Leere Ordner finden**, Browser-Erweiterungen
- **Analyse & Info**: System-Analyse, Ressourcen-Fresser, Statistiken, System-Info

In der GUI öffnet die Toolbox ein eigenes Fenster mit Kategorien — jeder Klick
startet das Werkzeug in einem eigenen Fenster (mit Admin-Rechten, falls nötig).

## SysPilot Guardian (läuft SysPilot nicht mehr?)

Der **Guardian** (Toolbox → „SysPilot Guardian") wacht über SysPilot: Eine
geplante Aufgabe prüft **alle 2 Minuten**, ob die GUI läuft — und startet sie
automatisch neu, falls nicht. Du wählst den Start-Modus:

- **GUI offen (Standard):** Fenster wird gezeigt
- **Nur im Tray (versteckt):** startet im Hintergrund, nur das Tray-Symbol

So läuft SysPilot immer weiter, ohne dass du dich kümmern musst.

## Sicherheit

- **Backup** vor jeder Dienste-Änderung (Menü 12 erstellt manuell eins)
- Energiepläne, Dienste, Autostart und Registry werden exportiert nach `backup\`
- Nichts wird gelöscht, was nicht wiederherstellbar ist
- Autostart-Einträge werden **deaktiviert**, nicht gelöscht
- Alle Aktionen werden in `logs\` protokolliert

## Dateien

```
SysPilot.ps1        Hauptprogramm (Menü, 25 Einträge)
SysPilot-GUI.ps1    Grafische Oberfläche (Dashboard, Checkup, Toolbox, Tray)
config.json         Alle Regeln und Empfehlungen
modules\            PowerPlans, Priorities, Startup, Bloatware, Services,
                    Features, Cleanup, Memory, Insights, Extensions, Scripts,
                    Temperature, Localization, AutoOptimize, NetworkRepair,
                    NetworkAdapters, Checkup, Toolbox, Common
backup\             Automatische Sicherungen
logs\               Protokoll aller Aktionen
```

---

**Über den Autor** → [PERSONAL.md](PERSONAL.md)
