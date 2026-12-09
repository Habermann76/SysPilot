# WiseCare365 → SysPilot Feature-Inventar & Roadmap

**Stand:** 09.12.2026 · **Quelle:** WiseCare365 **v8.0.8** (installiert, `C:\Program Files (x86)\Wise\Wise Care 365`) · **Zerlegt aus:** `Languages\English.ini` (2649 Strings), `tools\toolsv6.ini`, Binärnamen (`WiseCare365.exe`, `WiseDefrag.dll`, `WiseEraser.dll`, `WiseTurbo.exe`, `WiseBootBooster.exe`).

**Ziel:** Den Funktionsumfang von WiseCare365 vollständig (alle Tabs, Menüpunkte, Funktionen, Unterfunktionen) **1:1** in SysPilot abbilden — eigenständige Implementierung, Look/Namen dürfen abweichen. Übersichtlichkeit und Konfigurierbarkeit bleiben erhalten. Einbettung über die **GUI-Toolbox** („PC-Werkstatt" / PcSuite + Einzelmodule).

> Das Inventar in dieser Datei ist die Roadmap. Die strukturierte Version liegt in **`WiseCare365-Feature-Inventar.csv`** (Status: `vorhanden` / `partiell` / `fehlend`).

---

## 1. Hauptnavigation (FrmWPMain — 6 Tabs)

| # | Tab (WiseCare) | SysPilot-Ziel | Status |
|---|---|---|---|
| 1 | **PC Checkup** | `Checkup.psm1` | vorhanden |
| 2 | **System Cleaner** | `PcSuite.psm1` | vorhanden (Lücken: Advanced Cleaner, Admin-Teile) |
| 3 | **System Tuneup** | `SystemTuning.psm1` | vorhanden (Lücke: Registry Defrag) |
| 4 | **Privacy Protector** | `PcSuite.psm1` | vorhanden (Lücke: Disk Eraser komplett, Web Notifications) |
| 5 | **System Monitor** | `HardwareCheck.psm1` + `ProcessManager.psm1` | vorhanden |
| 6 | **WiseX (KI)** | `AiAssist.psm1` | partiell (KI-Assistenz, nicht WiseX-spezifisch) |

---

## 2. System Cleaner (5 Untertools)

| Untertool | WiseCare-Name | Funktion | Status |
|---|---|---|---|
| Registry Cleaner | Registry Cleaner | Scan/Löschen ungültiger Registry-Einträge, Backup | vorhanden |
| Common Cleaner | Common Cleaner | Häufige Bereinigung (Temp, Cache, Logs, Papierkorb …) | vorhanden |
| **Advanced Cleaner** | Advanced Cleaner | Tiefe Bereiche (Browser-Caches aller Browser, App-Traces) | **fehlend** → Hoch |
| **System Slimming** | System Slimming | Windows-Dateien abspecken (Update-Reste, IMEs, Beispiele, Wallpaper) | **partiell** → Hoch |
| Big Files Manager | Big Files Manager | Größte Dateien finden/löschen/öffnen/exportieren | vorhanden |

### Referenz: System-Slimming-Einträge (aus `[SysClean]`)
Windows Installer-Reste · Update-Rollback · Update-Cache · Patch-Cache · Update-Backups · japanische/koreanische/traditionelle-chinesische/Pinyin-IME · Windows-Hilfedateien · Beispielbilder/-audio/-videos/-medien · Standard-Wallpaper · Win10-Upgrade-Dateien.

---

## 3. System Tuneup (7 Untertools)

| Untertool | Funktion | Status |
|---|---|---|
| System Optimizer | 6 Gruppen (s. u.) | vorhanden |
| Disk Optimizer | Defragmentieren / Optimieren / TRIM / Smart-Optimize | vorhanden |
| **Registry Defrag** | Registry kompaktieren/defragmentieren | **fehlend** → Hoch |
| Startup Manager | Startup / Task / Services / Records / Speedup (5 Tabs) | vorhanden (Task, Records, Speedup fehlen) |
| Context Menu | Shell-Kontextmenü-Einträge bearbeiten/löschen | partiell (TweakStudio/RegGallery) |
| Game Booster | Gaming-Optimierung (Prozesse/Services/Energieplan) | vorhanden |
| Disk Repair | Chkdsk-Analyse + Reparatur planen | vorhanden |

### System Optimizer — Untergruppen (aus `[Tuneup]`)
- **Boot & Shutdown:** Wartezeit für nicht reagierende Programme verkürzen, PagingFile leeren, Boot-Dateien optimieren, Check-Countdown verkürzen, Prefetch, Superfetch, IDE-Check.
- **System Stability:** Insider-Builds, Aero Shake, BSOD-Autorestart, Remote-Registry, Explorer als eigener Prozess, Explorer-Autorestart, Auto-Kill hängender Tasks.
- **System Speedup:** „– Verknüpfung"-Suffix, Explorer-Autorestart, Listen-/Menü-Optik, Ordner-Laden, Taskbar-Vorschau, Aero Snap, Display-Reaktivität, Icon-Cache, Vordergrund-CPU, Aero Peek, PagingExecutive, Prozessor-Scheduling, Animationen aus, Autoplay aus, Datenträger-/Dateisystem-/Speicher-Optimierung, Debugger, Fehlerberichte, Energiesparplan (High/Low/Smart), Leerlauf-Disk.
- **Network Speedup:** LAN-Puffer, Netzwerk-Drosselung, LAN, DNS, Ethernet, Routing, WINS, MTU, TTL, IE-Verbindungen.
- **SSD Optimization:** Hibernation aus, Boot-Defrag aus, Idle-Defrag aus, Prefetch aus, TRIM an, Superfetest aus.
- **System Security:** WMP-Freigabe, Telemetrie aus, Sticky-Keys, LockScreen-Benachrichtigungen, Delivery-Optimierung aus, Remote-Assistance aus.
- **Zusatz:** Memory Optimization (FreeRAM, EmptyStandby), Index-Optimierung, Game Mode, High-Performance-Plan, Service-Optimierung, Cloud-Drive-Optimierung.

---
## 4. Privacy Protector (5 Untertools)

| Untertool | Funktion | Status |
|---|---|---|
| Privacy Eraser | Browser-/System-Spuren löschen (Verlauf, Cache, Cookies, MRU) | vorhanden |
| **Disk Eraser** | Freien Speicherplatz überschreiben — Passes: 1 / 3 / 7 / **35 (Gutmann)** | **partiell** (nur Free-Space-Wipe; Pass-Auswahl fehlt) → Hoch |
| File Shredder | Dateien/Ordner mehrfach überschreiben, ungelöschbar | vorhanden |
| Password Generator | Zufalls-Passwörter mit Stärke-Bewertung (Weak/OK/Strong) | vorhanden |
| **Web Notifications** | Benachrichtigungen je Webseite verwalten (blockieren/erlauben) | **fehlend** → Mittel |

**Referenz Privacy Scan (`[PrivacyScan]`):** Verlauf angesehener Bilder · angesehener Videos · zugegriffener Dateien · besuchter Webseiten.
**Referenz Datei-Shredder (`[FileErase]`):** Netzwerkpfade ablehnen, Systempfade ablehnen, „In Benutzung" melden, Status Crushing/Shredded/Aborted.

---

## 5. System Monitor (Untertools + Ansichten)

| Untertool | Enthaltene Ansichten | Status |
|---|---|---|
| Process Monitor | Prozesse: Details, Ende-Task, Netz-Block/-Erlauben, nur Netz/Sys zeigen | vorhanden |
| Hardware Overview | **Overview · Operating System · Motherboard · Processor · Memory · Graphic Card · Hard Drive · Network Adapter · Sound Card · Hardware Monitor** (Temperatur, Spannung, Lüfter) | vorhanden |
| Activity Timeline | Boot · Normal-Shutdown · Unerwartet · Sleep · Reboot · Turn-on (+ Datei-Änderungen, USN-Journal) | vorhanden |

**Referenz OS-Details (`[Sysmon]`):** Edition, Build, Install-Datum, Produkt-ID/-Key, Sprache/Region, Zeitzone/UTC, Umgebungsvariablen, Benutzer, Organisation, Datums-/Währungsformate.

---

## 6. PC Checkup (Kategorien, aus `[PCExam]`)

| Kategorie | Prüfung | Status |
|---|---|---|
| Junk-Dateien | Useless files (Cache, Logs, Temp) | vorhanden |
| Registry | Invalid registry entries | vorhanden |
| Privacy-Spuren | Computer Traces & Browsing History | vorhanden |
| System Tuneup | Optimierbare Punkte zählen | vorhanden |
| **Security Projects** | Firewall (Privat/Öffentlich), Antivirus, Registry-Editor, Task-Manager, Remote Desktop, Auto-Update, Ordneroptionen, **IE-Shell** | partiell (AV/Firewall/UAC da; Rest → ergänzen) |
| Disk Defrag | Systemlaufwerk-Fragmentierung (SSD → übersprungen) | vorhanden |
| Gesamtpunktzahl | Checkup-Score + „Fix" (Auto-Reparatur) | partiell (Score/One-Click-Fix ausbauen) |

---

## 7. Menüleiste, Einstellungen, Startup, Schutz

**Menüleiste (`[MenuBar]`):** Support Center · Custom · Restore · Themes · Menu · Backup · Messages.
**Einstellungen (`FrmGobleSettings`):**
- **General** (vorhanden/partiell) · **Cleaner** (fehlend) · **Exclusion** (fehlend → Hoch: Ordner, Dateien, Dateitypen, Registry-Keys, **Domänen**, Whitelist, Blacklist) · **Custom Checkup** (fehlend).
- **Schedule:** Täglich · Wöchentlich · Monatlich · Bei Leerlauf · Bei Anmeldung · Auto-Scan · Auto-Clean.
**Startup Manager (`FrmStartupMgr`):** Startup (vorhanden) · Task (fehlend) · Services (partiell) · Records (fehlend) · Speedup (fehlend). Boot-Rating (Sekunden-Einsparung, Publisher, „Safe to Disable"/„Must Enable").

**Schutz / Registry Protection (neu, → Hoch):**
- RegFilter-Schutzbereiche: **Default-Browser · Startup · Treiber/Dienst · IFEO-Hijack · LSP (Netzwerk-Protokoll) · IE-Homepage · Kontextmenü · Explorer-Icon (Namespace)** — mit Allow/Forbid pro Programm.
- Reg-Protector: Allowed Apps · Blocked Apps · Protected Keys · Log (Datum, Datei, Aktion, ALLOW/BLOCKED) · Blocked AD.

---

## 8. Toolbox (12 externe Wise-Tools → SysPilot-Pendants)

| Wise-Tool | Zweck | SysPilot-Ziel | Status |
|---|---|---|---|
| Duplicate Finder | Duplikate finden/löschen | `PcSuite.psm1` (Duplikate) | vorhanden |
| Game Booster | Gaming optimieren | `PcSuite.psm1` (GameBoost) | vorhanden |
| Program Uninstaller (Clearly Uninstaller) | Programme + Reste restlos deinstallieren | `UninstallManager.psm1` | vorhanden |
| Memory Optimizer | RAM freigeben, Standby leeren | `Memory.psm1` | partiell |
| JetSearch | Lokale Dateien superschnell suchen | `AISearch.psm1` / `WizTree.psm1` | partiell |
| Auto Shutdown | PC automatisch herunterfahren/planen | neu | fehlend |
| Force Deleter | Gesperrte Dateien lösen+löschen | neu | fehlend |
| Folder & File Hider | Ordner/Dateien ausblenden | neu | fehlend |
| ImageX | Bilder bearbeiten/enhancen | extern | fehlend |
| Data Recovery | Gelöschte Dateien wiederherstellen | extern | fehlend |
| Wise Note | Notizen + Erinnerungen | extern | fehlend |
| Reminder | Aufgaben-Reminder | extern | fehlend |

---

## 9. Gap-Analyse (was 1:1 noch fehlt / auszubauen ist)

**→ Hoch (Kern-Neubauten):**
1. **Advanced Cleaner** — vollständige Bereichs-Definitionen (Referenz-Liste [Area], s. Anhang) als Clean-Targets mit Analyse/Löschung.
2. **System Slimming** — Windows-Dateien abspecken (Update-Reste, IMEs, Beispiele, Wallpaper) mit Warnhinweisen.
3. **Registry Defrag** — Registry kompaktieren (Backup vorab, Neustart-Hinweis).
4. **Disk Eraser** — Pass-Auswahl 1/3/7/35 (Gutmann), Recovery-Risiko-Anzeige.
5. **Exclusion-Einstellungen** — Ordner/Dateien/Typen/Registry-Keys/Domänen + Whitelist/Blacklist als globale Ausnahmeliste.
6. **Registry Protection (RegFilter)** — Schutzbereiche + Allow/Forbid pro Programm, Logs.

**→ Mittel:**
7. **Web Notifications Manager**, 8. **Startup-Manager Task/Records/Speedup**, 9. **Context Menu Manager** (dediziert), 10. **PC-Checkup Security-Erweiterung** (Ordneroptionen, IE-Shell, Score+Fix), 11. **Network Speedup** (TCP/IP-Feintuning), 12. **Cleaner-/Custom-Checkup-Einstellungen**, 13. **Force Deleter**, 14. **Memory Optimizer** ausbauen.

**→ Niedrig:** Auto Shutdown, Folder Hider, WiseX-Spezifika, externe Downloads (ImageX, Data Recovery, Note, Reminder).

---

## 10. Roadmap (Umsetzungsreihenfolge)

**Phase 1 — Inventar festigen & Gerüst (dieser Stand):**
- [x] WiseCare365 v8.0.8 zerlegt (6 Tabs, alle Untertools, Menüs, Einstellungen, Toolbox, Schutz)
- [x] Feature-Inventar erstellt (`README` + `CSV`)
- [x] Gap-Analyse gegen bestehende Module (PcSuite, Checkup, Startup, SystemTuning, TweakStudio, StorageCleanup, HardwareCheck, ProcessManager …)

**Phase 2 — Kern-Lücken bauen (HOCH):**
- [ ] `1. Advanced Cleaner`: Bereichs-Katalog als erweiterte Clean-Targets + WPF/Console
- [ ] `2. System Slimming`: WinSxS-DiskCleanup-Ebene + IME/Samples/Wallpaper mit Warnung
- [ ] `3. Registry Defrag`: kompakte Registry-Rebuild-Funktion (Backup + Neustart)
- [ ] `4. Disk Eraser`: Pass-Wahl (1/3/7/35) für Free-Space-Wipe
- [ ] `5. Exclusion`: globale Ausnahmeliste (Setter/Reader + In-Scan-Check)
- [ ] `6. Registry Protection`: RegFilter-Kern (Schutzbereiche, Allow/Forbid, Log)

**Phase 3 — Mittel-Paket:**
- [ ] Web Notifications Manager · Startup Task/Records/Speedup · Context Menu Manager · Security-Erweiterung Checkup · Network Speedup · Cleaner/Custom-Checkup-Einstellungen · Force Deleter · Memory Optimizer

**Phase 4 — Feinschliff & GUI:**
- [ ] Alle Module in die GUI-Toolbox integrieren (Toolbox-/PcSuite-Metadaten, ggf. neue Tabs)
- [ ] Einstellungen zentral bündeln, Konfiguration persistieren (JSON), Wiederherstellung (Backup/Restore)
- [ ] Wiederverwendbare Infrastruktur: Analyse→Vorschau→Bestätigen→Ausführen→Log (ehrlicher Fortschritt)

---

## Anhang A — Bereinigungsbereiche ([Area], schwerpunktmäßig)

**System:** Netzwerk-Datennutzung · DirectX-Shader-Cache · Delivery-Optimierung · DNS-Cache · Windows-Systemcache · Papierkorb · System-Logs · Fehlerberichte · Memory-Dumps · Prefetch · Thumbnails · Font-Cache · Notification-Icon-Cache · Benutzer-Temp · Windows-Temp · Windows-Installer-Reste · WinSxS-Backup · Remote-Desktop-Cache/-Verlauf · Netzlaufwerk-Zuordnung · Explorer-MRU · Run im Startmenü · Suchverlauf · Zuletzt verwendet · Sprunglisten · ungültige Verknüpfungen/Startmenü-/Task-Einträge · IISLog · MES-Cache · Metro-Cache.

**Browser (je: Cache · Cookies · Verlauf · Formulare · Passwörter · Sitzungen · Lesezeichen-Backup · LocalStorage):** Chrome, Edge, Firefox, IE, Opera, Opera GX, Vivaldi, Brave, Yandex, Safari, Pale Moon, Comodo Dragon, RockMelt, CentBrowser, Chromium, Torch, Sogou, WaterFox, CocCoc, Avast, AOL, Quark, Sonstige.

**Office/Adobe:** Office 97–2016 (Recent, Picture Manager, Search) · Outlook-Suchverlauf · Adobe Reader/Acrobat (5–XI), Photoshop (6–CS6), Illustrator, Dreamweaver, Premiere, Flash, Air.

**Apps/Media:** Nero (Burning ROM, Video, BackItUp) · RealPlayer · KMPlayer · Windows Media Player/-Center · VLC · MediaMonkey · Winamp · Spotify? (nicht gelistet) · IM (Skype, Yahoo, Messenger, Miranda, Pidgin, ooVoo, TeamSpeak, Ventrilo) · Downloader (IDM, FDM, GetRight, FlashGet, Orbit) · Torrent (uTorrent, BitTorrent, Vuze, FrostWire, eMule) · Archive (WinRAR, 7-Zip, WinZip, PowerArchiver) · FTP (FileZilla, CuteFTP, Core FTP) · VM/Dev (VMware, VS, Eclipse) · Antivirus-Logs (AVG, Malwarebytes, Norton) · Sonstige (Steam, Skype, Google Earth, Acronis, Daemon Tools, TeamSpeak …).

## Anhang B — Bereinigungstypen ([Type])
Temporäre Dateien (Win/Apps) · Logdateien · Fehlerdateien · Speicherdumps · Backup-Dateien · Index-Dateien · Zwischen-/Installationsdateien · Wiederhergestellte Dateien · alte Dateien · veraltete Dateien · Update-Quellen · Newsgroup-Cache.

## Anhang C — Toolbox-Sätze (tooleigene Unterfunktionen)
Defragmentieren/Analysieren/Optimieren/TRIM/Smart-Optimize · Erase-Passes 1/3/7/35 · Shred-Passes · Boot-Rating · Schedule (täglich/wöchentlich/monatlich/Idle/Login).
