# SysPilot 0.9.6.8 beta

## WiseCare365-Modul, PC-Werkstatt-Erweiterungen, Router-Sync

### Neues Modul: WiseCare365

- Nachbau der WiseCare365-Funktionspalette als PowerShell-Modul (`modules/WiseCare365.psm1`)
- 6 Haupt-Tabs: PC Checkup, System Cleaner, System Tuneup, Privacy Protector, System Monitor, WiseX
- 23 Untertools u. a. Registry-Cleaner, Junk-Dateien, Privatsphäre-Schutz, System-Tuning, Startup-Manager, Toolbox
- Ausschlusslisten, Registry-Filterschutz, Zeitplan, ca. 130 Bereinigungs-Bereiche, Löschdurchgänge 1/3/7/35
- Dokumentiert unter `docs/wisecare365/` (Feature-Inventar als CSV + Rebuild-README)

### PC-Werkstatt (PcSuite) erweitert

- `modules/PcSuite.psm1` um WiseCare365-kompatible Reinigungsdurchläufe und Überprüfungen ergänzt

### Router-Sync

- Provider in OmniRoute und FreeLLMAPI werden jetzt sichtbar gemacht

### Downloads

- `SysPilot-Setup-0.9.6.8-x64.exe` (Installer)
- `SysPilot-0.9.6.8-beta-portable.zip` (portabel)
