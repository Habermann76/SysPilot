# Microsoft PC Manager 3.23.7.0 - Analyse fuer einen eigenstaendigen Nachbau

Stand: 2026-01-02. Quelle: installierte App `Microsoft.MicrosoftPCManager_3.23.7.0_x64__8wekyb3d8bbwe`; Uptodown-Downloadseite bestaetigt Version 3.23.7.0 (MSIXBUNDLE, 18.12.2026). Es wurde nichts heruntergeladen, installiert oder ausgefuehrt; die Analyse erfolgte statisch an lokalen Kopien der App-Dateien.

## Artifacts

- `MSPCManager.exe` - SHA-256 `e439f691781f35429fadc2e511e47e37766b8e902e754e66271f3284dd8d898d`, 260.920 Bytes, x86_64, verwalteter .NET-Einstieg.
- `MSPCManager.dll` - SHA-256 `40f2da342c1c9454f22d3aed3398423824bb9fa70e1b281c2ba5f5ff5cf43626`, 7.263.584 Bytes, verwaltete .NET-8-Assembly `MSPCManager` Version 3.23.7.0.
- `MSPCManagerWidget.dll` - SHA-256 `b4ccdd4baff79ac0a594a4a352255e1681225e79fd8b02b1cf9da65fa00a9513`, 4.883.256 Bytes.

## Statisch beobachtete Funktionsbereiche

Die Assembly enthaelt 1.792 Typen, 8.431 Methoden und 3.067 verwendete String-Literale (REA-Evidenz `ev_f2ba329982970064dfca08aa79b35f6260abb92c2b8ede2b71629f760454d1cc`). Fuer die PC-Werkstatt relevant sind insbesondere:

| Bereich | Beobachtete Typen/Enums | Nutzen fuer eigenstaendigen Nachbau |
|---|---|---|
| Health Check | `HealthCheck.Abstractions.HCCheckType` mit PCInfo, NetworkCheck, TrashFiles, SmartBoost, AppStartup, AppUninstall, UsageTrace, AdBlock, RecommendedSetting, AppUsage | Statuskarten mit Scan-, Fix- und Teilfix-Zustaenden |
| Bereinigen | `CleanTrash.Abstractions.CleanTrashStatusVO`, `CleanTrash.DeepClean.DeepCommandType` | Scan/CancelScan/Clean/CancelClean/Finish/ContinueCleaning als klarer Zustandsautomat |
| Dateien | `FilesCleanup.FilesCleanupScene` (LargeFiles, DownloadedFiles, DuplicateFiles) | Grosse Dateien, Downloads und Duplikate in einem gemeinsamen Dateibereich |
| Datentraeger | `DiskAnalysis.SuggestionType` (LargeFile, DownloadFile, DuplicateFile, RecycleBin) | Empfehlungsliste statt blindem Loeschen |
| Systemstart | `StartupPageItems.ResetSettingItemType` | gezielte Ruecksetzung einzelner Start-/Taskleisten-Einstellungen |

Die Enum-Werte wurden aus der REA-Evidenz `ev_d458562bccb6309c1bd43e29b51f6693ceebbb025f13a4894879f18dee593131` und `ev_6d1faed9ccfa748448d892b40002be9cfefd4449e10ad9ea46c2a41a6b650be6` gelesen. Die vollstaendige Sitzung liegt in `microsoft-pc-manager-3.23.7.0-evidence.json`.

## Vorschlag fuer eine kompakte, eigenstaendige Integration in SysPilot

1. **Scanner:** ein Hintergrund-Scan mit Fortschritt und Abbruch, der nur lesend Groessen/Funde ermittelt.
2. **Ergebnisliste:** Kategorien mit Haken, Groesse, Empfehlung, Risiko und kurzer Erklaerung; keine automatische Vorauswahl riskanter Eintraege.
3. **Bereinigen:** erst nach ausdruecklicher Bestaetigung; jede Loeschung mit Einzelstatus, Fehlern und erneuter Analyse.
4. **Dateibereiche:** grosse Dateien, Downloads und Duplikate nur nach expliziter Dateiauswahl; Papierkorb separat.
5. **Sicherheit:** keine eigenen geschuetzten Systemdateien loeschen, keine Treiber-/Registry-Eingriffe im Basis-Cleaner, Admin nur wo noetig.
6. **Zustandsmodell:** Idle -> Scanning -> ScanCompleted -> Cleaning -> CleanCompleted/CleanPartially/CleanException analog zu den beobachteten Statusnamen.

Diese Spezifikation beschreibt beobachtbare Funktionen und ein eigenes Design; Code oder Ressourcen des Herstellers werden nicht uebernommen. Die bestehenden SysPilot-Dateibereiche (grosse Dateien, Duplikate, Registry-Backup, Wiederherstellungspunkte) sind als Grundlage fuer eine solche Erweiterung bereits vorhanden.
