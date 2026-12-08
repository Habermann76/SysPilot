# Herbert Addons & Skins — Anleitung

> So erweiterst du **Pilot Herbert** (SysPilot-KI-Assistent) um eigene
> Funktionen und änderst sein Aussehen — ohne SysPilot-Update.

---

## 1. Addons (`.psm1`-Dateien)

### Ordner

```
%LOCALAPPDATA%\SysPilot\herbert-addons\
```

Jede `*.psm1`-Datei dort wird automatisch in Herberts
Hintergrund-Runspace geladen — mit denselben Rechten wie SysPilot.
**Nur Code verwenden, dem du vertraust.**

### Minimal-Template

```powershell
# MeinAddons.psm1
function Get-MeinStatus { 'Addon bereit.' }
function Invoke-MeinAktion { param([string]$Text='') "Verarbeitung: $Text" }
Export-ModuleMember -Function Get-MeinStatus, Invoke-MeinAktion
```

Speichern als `herbert-addons\mein-addons.psm1` → **neuer Chat**
(notwendig, der Runspace lädt Addons beim Start).

###.chat-Befehle

| Befehl | Was er tut |
|---|---|
| `!/addons` | Liste geladener Addon-Dateien |
| `!/addonformat` |Template direkt im Chat ausgeben |

### Beispiel-Prompts für die KI

Kopiere eine Vorlage und bitte Herbert, das Addon zu schreiben —
die KI kennt die SysPilot-Funktionen (`Get-SysPilotAiProviders`,
`Invoke-SysPilotAiChat`, `Open-SysPilotTarget`, MCP-Tools usw.):

```
Erstelle mir ein Herbert-Addon (psm1) das einen Befehl
"!wetter" bereitstellt: es soll die aktuelle Temperatur
und Vorhersage für Berlin von wttr.in abrufen und als
Funktion Get-WetterBerlin liefern. Nur Export-ModuleMember,
Deutsch kommentiert, Fehler abfangen.
```

```
Addon das alle installierten SysPilot-Module auflistet
(Get-Module) und eine Funktion Test-SysPilotModule liefert,
die prüft ob ein Modul geladen werden kann.
```

```
Addon mit zwei Funktionen: Add-SysPilotNotiz (hängt eine Zeile
an %LOCALAPPDATA%\SysPilot\notizen.txt an) und
Get-SysPilotNotizen (liest sie). Export beider Funktionen.
```

### Was ein Addon alles kann

- Alle exportierten `SysPilot`-Funktionen aufrufen (Module sind
  im selben Runspace geladen)
- Eigene Funktionen/Module einbinden (`Import-Module`)
- MCP-Tools über `Get-SysPilotMcpTools` / `Invoke-SysPilotMcpTool`
- Dateien, Registry (mit Admin-Rechten), Netzwerk

---

## 2. Skins (Aussehen ändern)

Ordner: `%LOCALAPPDATA%\SysPilot\herbert-skins\*.json`

### Felder

| Feld | Bedeutung | Beispiel |
|---|---|---|
| `id` | eindeutige Id (für `!/skin <id>`) | `"mein-skin"` |
| `name` | Anzeigename | `"Lila Traum"` |
| `font` | Schriftart (Windows-Fonts) | `"Segoe UI"`, `"Consolas"`, `"Georgia"` |
| `size` | Schriftgröße | `12` |
| `italic` | kursiv | `true` / `false` |
| `bg` | Fenster-Hintergrund | `"#FF14141E"` |
| `panel` | Chat-Hintergrund/Buttons | `"#FF1A1A28"` |
| `accent` | Button-Rahmen/Akzente | `"#FF4FC3F7"` |
| `user` | deine Nachrichten | `"#FFB0B0C0"` |
| `bot` | Herbert-Antworten | `"#FFEAEAF2"` |
| `sys` | System-Meldungen | `"#FF9E9E9E"` |
| `input` | Eingabefeld | `"#FF252538"` |
| `image` | optionales Hintergrundbild (lokaler Pfad) | `"C:\\Bilder\\hintergrund.jpg"` |

Farben im Format `#AARRGGBB` (Alpha-Rot-Grün-Blau).

### Beispiel-Skin

```json
{
  "id": "lila",
  "name": "Lila Traum",
  "font": "Segoe UI",
  "size": 12,
  "italic": false,
  "bg": "#FF1A0B2E",
  "panel": "#FF241640",
  "accent": "#FFCE93D8",
  "user": "#FFD8B4E2",
  "bot": "#FFF3E8FF",
  "sys": "#FF9E7CC4",
  "input": "#FF2D1B47",
  "image": ""
}
```

→ `herbert-skins\lila.json` speichern → im Chat `!/skin lila`.

### Eingebaute Skins

`standard` (dunkel), `hell`, `sepia` (AugenSchonend),
`konsole` (Terminal), `minimal` (kursiv) — per `!/skin` liste.

### KI-Prompts für Skins

```
Erstelle mir einen Herbert-Skin als JSON: dunkles Theme,
lila Akzente, Schriftart Segoe UI, leicht kursiv,
Hintergrund #FF1A0B2E. Nur das JSON ausgeben.
```

```
Skin im Terminal-Look: schwarze Hintergrundfarbe,
grüne Schrift (Consolas), Pixel-Optik. JSON only.
```

```
Helles, minimalistisches Skin mit Serifen-Schrift (Georgia),
weichem Grau, ohne Akzentfarbe. JSON only.
```

Tipp: Die KI kennt die Feldliste — frag nach Anpassungen
(„mehr Kontrast", „andere Schriftart").

### Skins gelten auch für SysPilot (0.9.6.7)

Der aktive Herbert-Skin wird beim Start des **SysPilot-Hauptfensters**
auf die Standard-Palette angewendet (`Get-SysPilotThemeMap` in
AiAssist.psm1 — Hex→Hex-Ersetzung der GUI-Farben: Hintergrund,
Panels, Akzent, Texte). Semantische Statusfarben (grün/rot/orange)
bleiben unangetastet. D.h.: `hell` macht auch das Hauptfenster hell,
`konsole` Terminal-Look überall. Gilt für das Hauptfenster —
Einzel-Tool-Fenster folgen dem Skin nicht.

### Verwaltung per Settings-Button

Im Herbert-Fenster: **Settings** → Tabs `Skins` (live anwenden,
Ordner öffnen), `Addons` (liste, löschen, Ordner), `Hilfe & KI`
(Anleitung + Prompts zum Kopieren — die KI schreibt Skin-JSON bzw.
Addon-.psm1 direkt in die richtigen Ordner).

---

## 3. Agenten (Erinnerung)

Agent-Profile mit eigener Persona/Gedächtnis: siehe
`MITWIRKUNG.md` + Chat-Befehle `!/agent`, `!/remember`.
