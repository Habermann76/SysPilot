# Herbert-Wiki Bot

Discord-Bruecke zur SysPilot/Herbert-Wissensdatenbank
(`%LOCALAPPDATA%\SysPilot\herbert-knowledge` / GitHub-Repo `knowledge/*.json`).

## Was der Bot kann

| Command | Wer | Funktion |
|---|---|---|
| `/setup repo:<owner/repo> [token]` | Admin | Server mit Wiki-Repo verknuepfen |
| `/sync` | Manage Server | Sofort-Sync |
| `/wissen <frage>` | alle | Volltext-Suche in Wiki-Eintraegen |
| `/status` | alle | Repo + Eintragszahl anzeigen |

Ausserdem postet der Bot im Hintergrund (alle 5 Min.) neue/geaenderte
Wissenseintraege als Embeds in den Setup-Channel.

## Schnellstart (Team-Server)

1. **Discord-Application anlegen** (einmalig pro Bot-Identitaet):
   Discord Developer Portal → New Application → Bot → Token kopieren.
   Privilegierte Intents werden NICHT gebraucht (nur Slash-Commands).
2. **Bot einladen**: OAuth2 → URL Generator → Scope `bot` +
   Permissions `Send Messages`, `Embed Links` → Invite-Link oeffnen.
3. **Server**: eigenen Discord-Server anlegen (oder vorhanden nutzen).
4. **Bot hosten** (siehe unten) — `DISCORD_TOKEN` in `.env`.
5. Im Discord-Channel: `/setup repo:Habermann76/herbert-wiki`
   (fuer private Repos zusaetzlich `token:<PAT mit Contents:read>`).

## Selbst-Hosting auf GitHub Codespaces (empfohlen, 0 EUR)

SysPilot kann das Setup fast komplett uebernehmen
(Herbert-API-Menue > Wissen > `[B] Discord-Bot` oder KiAction
`discord-bot`): Es legt ein privates Repo an, laedt `bot.py` +
`devcontainer.json` hoch und oeffnet Codespaces + Discord-Portal.

Danach nur noch:

1. Codespace erstellen (`Code`-Button) - pip-Install laeuft automatisch.
2. Im Codespace eine Datei `.env` anlegen mit `DISCORD_TOKEN=<token>`
   (oder Codespace-Secret `DISCORD_TOKEN` setzen). Der Bot startet
   danach bei jedem Codespace-Start automatisch (`postStartCommand`).
3. Im Discord-Channel `/setup repo:<owner>/<wiki-repo>` ausfuehren.

Hinweis: Codespaces schlaeft bei Inaktivitaet ein - fuer 24/7-Betrieb
besser Oracle Always Free (s.u.) oder einen guenstigen VPS.

## Self-Hosting (z.B. Oracle Always Free)

```bash
git clone https://github.com/Habermann76/SysPilot
cd SysPilot/discord-bot
python3 -m venv venv && source venv/bin/activate
pip install -r requirements.txt
cp .env.example .env   # DISCORD_TOKEN=... eintragen
./run.sh               # oder: python3 bot.py
```

### systemd (beispielhaft)

```ini
# /etc/systemd/system/herbert-wiki-bot.service
[Unit]
Description=Herbert Wiki Discord Bot
After=network.target

[Service]
WorkingDirectory=/opt/herbert-wiki-bot
EnvironmentFile=/opt/herbert-wiki-bot/.env
ExecStart=/opt/herbert-wiki-bot/venv/bin/python bot.py
Restart=always
RestartSec=10
User=ubuntu

[Install]
WantedBy=multi-user.target
```

## Sicherheitshinweise

- Bot-Token = sensibles Geheimnis — nur in `.env` auf dem Server,
  niemals ins Repo oder in Discord-Channels posten.
- Private Repos brauchen ein GitHub-PAT (fine-grained, NUR dieses Repo,
  Contents: Read). Das PAT wird pro Server in `data/guilds.json` gespeichert —
  wer Zugriff auf die Bot-Daten hat, hat die Tokens.
- `/setup` ist admin-only; Repo-Wechsel ueberschreibt die Zuordnung.

## Architektur

```
Discord-Server (Guild)
   |  /setup -> guilds.json {repo, channel, token}
   v
bot.py --poll--> api.github.com/repos/<repo>/contents/knowledge/*.json
   |            (SHA-Diff -> nur neue/geaenderte Eintraege)
   v
Discord-Channel (Embeds)  +  /wissen-Suche
```

Das Wiki selbst bleibt GitHub-basiert — Discord ist nur die Brücke.
Mehrere Teams = mehrere Guilds, jeder mit eigenem Repo.
