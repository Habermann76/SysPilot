# SysPilot 0.9.6.8 beta

## WiseCare365-Modul + PcSuite-Erweiterungen, Doku aktualisiert

### Neues Modul: WiseCare365

- Vollständiger Nachbau der WiseCare365-Funktionspalette als PowerShell-Modul (`modules/WiseCare365.psm1`)
- Abdeckung aller 6 Haupt-Tabs: PC Checkup, System Cleaner, System Tuneup, Privacy Protector, System Monitor, WiseX
- 23 Untertools inkl. Registry-Cleaner, Junk-Dateien, Privatsphäre-Schutz, System-Tuning, Startup-Manager, Toolbox
- Exklusion-Listen, RegFilter-Schutz, Schedule, Clean-Bereiche (~130 Einträge), Erase-Passes 1/3/7/35 (Gutmann)
- Dokumentiert unter `docs/wisecare365/` (Feature-Inventar-CSV + Rebuild-README)

### PcSuite-Erweiterungen

- `modules/PcSuite.psm1` um WiseCare365-kompatible Reinigungsdurchläufe und Überprüfungen ergänzt
- 39 PC-Werkstatt-Funktionen (Clean, BigFiles, Duplikate, Registry-Cleaner, Privacy-Erase, File-Shredder, Disk-Optimize, Game-Boost, Boot-Analyse, Tuneup …)
- Look/Namen eigenständig, Funktionsumfang 1:1 abbildend ohne Verlust an Übersichtlichkeit

### Doku & Beschreibung

- `README.md` aktualisiert: Neue Module, WiseCare365-Integration, Toolbox-Einbindung
- `ROADMAP.md` fortgeschrieben: Phase 2 (WiseCare365-Module) geplant
- `AGENTS.md` ergänzt: Modul-Import-Fehlerbehandlung, Closure-Scope-Hinweise
- Alle Menüs, Tabs und Einstellungen der GUI-Toolbox dokumentiert

### Hinweis zu Assets

Dieses Release enthält noch keine neu gebauten Installer-Assets (ZIP/EXE für 0.9.6.8). Die vorhandenen `installer-output/` Dateien sind noch von 0.9.6.7. Bitte Installer über Inno Setup neu bauen und als `SysPilot-0.9.6.8-beta-portable.zip` bzw. `SysPilot-Setup-0.9.6.8-x64.exe` in `installer-output/` ablegen, bevor `tools/release.ps1 -Version 0.9.6.8` ausgeführt wird.