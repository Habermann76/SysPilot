# SysPilot 0.9.5.15 beta

## Herbert-Agenten (PocketAI/Layla-Style)

Neue Agent-Profile im Herbert-Chat — pro Aufgabe eigene Persona,
eigenes Gedaechtnis und Modell-Rolle:

- **Agent-Combo** im Chat-Header + **Agenten-Manager**
  (`Show-SysPilotHerbertAgentsWindow`, Button „Agenten"):
  eigene Profile mit Persona/System-Prompt, Provider- und
  Modell-Pin, Rolle (act/plan), Fusion-Modus und Keywords
  anlegen, bearbeiten, loeschen. Eingebaute Agents
  schreibgeschuetzt (`%LOCALAPPDATA%\SysPilot\herbert-agents.json`).
- **9 eingebaute Agents**: Herbert, Auto (Adaptive/Smart Budget),
  Schnell (Plan-Route/guenstig), Tief (Reasoning), Fusion
  (guenstiger Entwurf + staerkere Pruefung, 2-stufig),
  Recherche, Code, Schreiben, SysPilot-Experte.
- **Pro-Agent-Gedaechtnis**: `!/remember`, `!/memories`,
  `!/forget` — getrennt pro Agent, wird in dessen
  System-Prompt injiziert.
- **`!/agent <name>` / `!/agents`** — Agenten live wechseln.
- **`!/browse <url>`** — Herbert-Augen: Seite ueber
  Browser-MCP (BrowserOS neo u.ae.) oeffnen, Inhalt lesen
  und per KI zusammenfassen; Ergebnis landet im Chat.
- **Lifecycle-Hooks**: `UserPromptSubmit` aus
  `.devin/hooks.v1.json`, `~/.devin/`, `%APPDATA%\devin\`
  und `SysPilot\herbert-hooks.json` — stdout wird als
  Kontext injiziert, 4s-Timeout je Hook.

## explorer.exe „unbekannte Anwendung" — Fix vertieft

- `Open-SysPilotTarget` (Common.psm1): **Handler-Guards** —
  URI-Schemes ohne Registry-Handler und nicht installierte
  AppX-Pakete (`shell:AppsFolder`) werden nicht mehr an
  ShellExecute gegeben; der kryptische Windows-Dialog
  erscheint nicht mehr, SysPilot loggt sauber (WARN).
- ~10 verbliebene rohe `Start-Process`-URL-Aufrufe
  umgestellt (AISearch, SmartDownload, SoftwareUpdateCenter,
  SmartDrivers, SysPilot.ps1, AiAssist TTS/AltStore).

## Zuvor (0.9.5.14)

- `Open-SysPilotTarget`: explorer-Delegation unter Admin (~140 Aufrufe)
- KI-Fehlerzaehler: nur echte Errors, kein INFO-Failover-Rauschen
- Prompt-Quellen [EXTERN] in der Prompt-Bibliothek
