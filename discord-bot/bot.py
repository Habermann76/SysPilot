#!/usr/bin/env python3
"""
Herbert-Wiki Bot - Discord-Bruecke zur SysPilot/Herbert-Wissensdatenbank.

Features:
- /setup: Guild einem GitHub-Wiki-Repo + Channel zuordnen
- Auto-Sync: neue/geaenderte Wissenseintraege werden als Embeds gepostet
- /sync: manueller Sync
- /wissen <frage>: Volltext-Suche in den Wiki-Eintraegen

Config pro Guild: data/guilds.json
  { guild_id: { repo, channel_id, token, last_seen: {filename: sha} } }

Umwelt:
  DISCORD_TOKEN   - Bot-Token (Discord Developer Portal)
  DATA_DIR        - optional, Default ./data
"""

import os
import io
import json
import base64
import asyncio
import hashlib
import datetime
from pathlib import Path

import aiohttp
import discord
from discord import app_commands
from discord.ext import commands, tasks

DATA_DIR = Path(os.environ.get("DATA_DIR", "./data"))
DATA_DIR.mkdir(parents=True, exist_ok=True)
GUILDS_FILE = DATA_DIR / "guilds.json"
POLL_SECONDS = int(os.environ.get("POLL_SECONDS", "300"))

GITHUB_API = "https://api.github.com"
UFW = {"User-Agent": "herbert-wiki-bot/1.0"}


# ---------------------------------------------------------------- state

def load_guilds() -> dict:
    if GUILDS_FILE.exists():
        try:
            return json.loads(GUILDS_FILE.read_text(encoding="utf-8"))
        except Exception:
            pass
    return {}


def save_guilds(g: dict) -> None:
    GUILDS_FILE.write_text(json.dumps(g, indent=2), encoding="utf-8")


# ---------------------------------------------------------------- github

async def gh_get(session: aiohttp.ClientSession, path: str, token: str = "") -> dict | list | None:
    headers = dict(UFW)
    if token:
        headers["Authorization"] = f"Bearer {token}"
    try:
        async with session.get(f"{GITHUB_API}{path}", headers=headers,
                               timeout=aiohttp.ClientTimeout(total=20)) as r:
            if r.status == 404:
                return None
            r.raise_for_status()
            return await r.json()
    except Exception as e:
        print(f"[gh] {path}: {e}")
        return None


async def list_knowledge_files(session, repo: str, token: str) -> list[dict]:
    data = await gh_get(session, f"/repos/{repo}/contents/knowledge", token)
    if not isinstance(data, list):
        return []
    return [f for f in data if f.get("name", "").endswith(".json") and f.get("name") != "README.md"]


async def fetch_knowledge(session, repo: str, path: str, token: str) -> dict | None:
    data = await gh_get(session, f"/repos/{repo}/contents/{path}", token)
    if not isinstance(data, dict) or "content" not in data:
        return None
    try:
        raw = base64.b64decode(data["content"]).decode("utf-8")
        return json.loads(raw)
    except Exception as e:
        print(f"[gh] decode {path}: {e}")
        return None


# ---------------------------------------------------------------- search

def search_entries(entries: list[dict], query: str, top: int = 5) -> list[dict]:
    terms = [t.lower() for t in query.split() if len(t) > 1]
    if not terms:
        return []
    scored = []
    for e in entries:
        hay = " ".join(str(e.get(k, "")) for k in
                       ("topic", "question", "answer", "tags")).lower()
        hits = sum(1 for t in terms if t in hay)
        if hits == len(terms):
            scored.append((hits, e))
    scored.sort(key=lambda x: x[0], reverse=True)
    return [e for _, e in scored[:top]]


def all_entries(files_data: list[dict]) -> list[dict]:
    out = []
    for f in files_data:
        out.extend(f.get("entries", []))
    return out


# ---------------------------------------------------------------- bot

intents = discord.Intents.default()
intents.message_content = False  # nur Slash-Commands noetig
bot = commands.Bot(command_prefix="!", intents=intents)
session: aiohttp.ClientSession | None = None


def guild_cfg(guilds: dict, gid: int) -> dict | None:
    return guilds.get(str(gid))


@bot.event
async def on_ready():
    print(f"[bot] eingeloggt als {bot.user} ({len(bot.guilds)} Server)")
    try:
        synced = await bot.tree.sync()
        print(f"[bot] {len(synced)} Slash-Commands synchronisiert")
    except Exception as e:
        print(f"[bot] sync fehlgeschlagen: {e}")


@bot.tree.command(name="setup", description="Weist diesen Server einem Herbert-Wiki-Repo zu")
@app_commands.describe(repo="GitHub-Repo (owner/repo), z.B. Habermann76/herbert-wiki",
                       token="Optional: GitHub-PAT fuer private Repos (Contents: read)")
@app_commands.checks.has_permissions(administrator=True)
async def setup(interaction: discord.Interaction, repo: str, token: str = ""):
    repo = repo.strip().removeprefix("https://github.com/").removesuffix(".git").strip("/")
    guilds = load_guilds()
    guilds[str(interaction.guild_id)] = {
        "repo": repo,
        "channel_id": interaction.channel_id,
        "token": token,
        "last_seen": guilds.get(str(interaction.guild_id), {}).get("last_seen", {}),
    }
    save_guilds(guilds)
    await interaction.response.send_message(
        f"OK - Server '{interaction.guild.name}' ist jetzt mit `{repo}` verknuepft."
        " Neue Eintraege werden hier gepostet; `/sync` fuer sofortigen Abgleich,"
        " `/wissen <frage>` fuer Suche.", ephemeral=True)


@bot.tree.command(name="sync", description="Synchronisiert das Wiki jetzt")
@app_commands.checks.has_permissions(manage_guild=True)
async def sync_cmd(interaction: discord.Interaction):
    await interaction.response.defer(ephemeral=True)
    new = await sync_guild(interaction.guild, force=True)
    await interaction.followup.send(
        f"Sync fertig: {new} neue/geaenderte Eintraege gepostet.", ephemeral=True)


@bot.tree.command(name="wissen", description="Durchsucht die Team-Wissensdatenbank")
@app_commands.describe(frage="Suchbegriff(e)")
async def wissen(interaction: discord.Interaction, frage: str):
    await interaction.response.defer()
    cfg = guild_cfg(load_guilds(), interaction.guild_id)
    if not cfg:
        await interaction.followup.send("Dieser Server ist noch keinem Wiki zugeordnet - ein Admin muss `/setup` ausfuehren.")
        return
    entries = await load_all_entries(cfg)
    hits = search_entries(entries, frage)
    if not hits:
        await interaction.followup.send(f"Keine Treffer fuer '{frage}' im Wiki `{cfg['repo']}`.")
        return
    lines = []
    for e in hits[:3]:
        ans = str(e.get("answer", "")).replace("\n", " ")
        if len(ans) > 300:
            ans = ans[:300] + "..."
        vrf = "" if e.get("verified", True) else " ⚠️ unverified"
        lines.append(f"**{e.get('topic','?')}**{vrf}\n{ans}\n— {e.get('author','?')}")
    await interaction.followup.send("\n\n".join(lines))


@bot.tree.command(name="status", description="Zeigt Wiki-Status dieses Servers")
async def status(interaction: discord.Interaction):
    cfg = guild_cfg(load_guilds(), interaction.guild_id)
    if not cfg:
        await interaction.response.send_message("Kein Wiki zugeordnet.", ephemeral=True)
        return
    entries = await load_all_entries(cfg)
    await interaction.response.send_message(
        f"Repo: `{cfg['repo']}`\nEintraege: {len(entries)}\nChannel: <#{cfg['channel_id']}>",
        ephemeral=True)


async def load_all_entries(cfg: dict) -> list[dict]:
    global session
    if session is None:
        return []
    files = await list_knowledge_files(session, cfg["repo"], cfg.get("token", ""))
    data = []
    for f in files[:20]:  # Schutz vor zu vielen Dateien
        d = await fetch_knowledge(session, cfg["repo"], f["path"], cfg.get("token", ""))
        if d:
            data.append(d)
    return all_entries(data)


async def sync_guild(guild: discord.Guild, force: bool = False) -> int:
    """Postet neue/geaenderte Eintraege als Embeds. Gibt Anzahl zurueck."""
    global session
    guilds = load_guilds()
    cfg = guild_cfg(guilds, guild.id)
    if not cfg or session is None:
        return 0
    channel = guild.get_channel(int(cfg["channel_id"]))
    if channel is None:
        return 0
    files = await list_knowledge_files(session, cfg["repo"], cfg.get("token", ""))
    seen = cfg.get("last_seen", {})
    posted = 0
    for f in files:
        name, sha = f["name"], f.get("sha", "")
        if not force and seen.get(name) == sha:
            continue
        d = await fetch_knowledge(session, cfg["repo"], f["path"], cfg.get("token", ""))
        if not d:
            continue
        for e in d.get("entries", [])[-10:]:  # nur die neuesten 10 je Datei
            updated = str(e.get("updated", e.get("created", "")))
            # Hash je Eintrag, damit Updates erkannt werden
            eh = hashlib.sha1(json.dumps(e, sort_keys=True).encode()).hexdigest()[:12]
            key = f"{name}:{e.get('id', eh)}"
            if seen.get(key) == eh and not force:
                continue
            embed = discord.Embed(
                title=f"📚 {e.get('topic', 'Wissen')}",
                description=str(e.get("answer", ""))[:1900],
                color=0x5865F2,
                timestamp=datetime.datetime.now(datetime.timezone.utc),
            )
            embed.add_field(name="Frage", value=str(e.get("question", "-"))[:1024], inline=False)
            embed.set_footer(text=f"von {e.get('author','?')}"
                             + ("" if e.get("verified", True) else " · ⚠️ unverified"))
            try:
                await channel.send(embed=embed)
                seen[key] = eh
                posted += 1
                await asyncio.sleep(0.5)  # Rate-Limit-Schutz
            except Exception as ex:
                print(f"[bot] post {key}: {ex}")
        seen[name] = sha
    cfg["last_seen"] = seen
    guilds[str(guild.id)] = cfg
    save_guilds(guilds)
    return posted


@tasks.loop(seconds=POLL_SECONDS)
async def poll_wikis():
    if session is None:
        return
    guilds = load_guilds()
    for gid_s, cfg in list(guilds.items()):
        guild = bot.get_guild(int(gid_s))
        if guild:
            try:
                await sync_guild(guild)
            except Exception as e:
                print(f"[bot] sync guild {gid_s}: {e}")


@poll_wikis.before_loop
async def before_poll():
    await bot.wait_until_ready()


def main():
    token = os.environ.get("DISCORD_TOKEN", "")
    if not token:
        raise SystemExit("DISCORD_TOKEN fehlt (Discord Developer Portal > Bot > Token)")
    global session
    async def runner():
        global session
        async with aiohttp.ClientSession() as s:
            session = s
            poll_wikis.start()
            await bot.start(token)
    try:
        asyncio.run(runner())
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
