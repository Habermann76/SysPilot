# SysPilot 0.9.6.11 beta — Your intelligent PC autopilot 🇬🇧 English

> 🇩🇪 [Deutsche Version (README.md)](README.md) · 🇬🇧 You are reading the English version.
> *Note: this English version translates the main documentation (overview, features, installation, autopilot, comparison). The long version-by-version changelog in README.md remains German — the feature headings themselves are listed in English at the end.*

Free, open alternative to Camomile Pro — but cleverer and with more features. Pure PowerShell, deliberately no Electron app: small and lean, no telemetry, everything stays on your PC. RAM is for working, not for feeding Chromium.

---

## Why SysPilot? — The story behind it

SysPilot is my contribution to **free tech for everyone** — open source, donationware, no telemetry. The personal story (illness, AI work as meaningful occupation, clinic criticism, my other projects Cumiland/Rumbland, numerology corner) is in **[MITWIRKUNG.md](MITWIRKUNG.md)** — also usable as text for the GitHub profile and Ko-fi.

## What is SysPilot? — The overview

SysPilot is **not a single feature, but a complete Windows system suite** — and at the same time a **full-fledged AI tool**. Two products in one: everything you want to configure, keep in shape, install and update on your PC — plus a built-in AI assistant (**Pilot Herbert**) that operates the suite itself, analyses errors and guides you through complex things.

### 1. System maintenance & performance

- **Autopilot:** switches power plans automatically by load, apps and temperature — recognises games, dev tools, browsers, and has a heat emergency brake (≥80 °C → Cool, ≥95 °C → Hibernate)
- **Live dashboard:** CPU temperature, CPU/RAM/disk live, top resource hogs with concrete measures
- **Priorities & process control:** prefer important programs (VS Code, compilers), brake ballast (updaters, cloud sync), automatically push the foreground app
- **Free up RAM, auto-optimisation** (one click with backup), gaming/work/night modes, heat protection, statistics
- **Task manager** with process analysis and portable Process Explorer

### 2. Software lifecycle — install, update, uninstall

- **Software centre / update centre:** scan via winget, Chocolatey, Scoop, npm, pip, .NET, PSGallery, WSL package managers — with outdated lists, silent updates, retry on failure and auto-fix for package-manager problems
- **Megastore:** local app index with **4,000+ apps** from package managers, catalogues, GitHub releases and web portals — search, categorise (AI categorisation via Herbert), install
- **Program catalogue** (147 apps) + **download portals** (17 curated sources, Ninite fully automatable)
- **CleanSweep:** deinstallation centre — silent/normal mode, browser extensions, leftover management with .reg backups

### 3. Pilot Herbert — the AI assistant (centrepiece)

- Would you like a co-pilot who answers, analyses and — with your confirmation — acts? Herbert chats locally and in the cloud, operates SysPilot, explains errors and guides you step by step.
- **134 AI providers** including free keys, **Smart Budget** (uses free allowances first), voice chat (speak → answer read aloud)
- **MCP client:** connect AI tools (files, browser, system) — Herbert becomes an agent, not just a chat window
- Herbert knows my TV apps Cumiland + Rumbland, guide links, team knowledge and the prompt library

### 4. Multimedia, RSS & more

- Extension manager for browsers, registry tweak studio + .reg gallery, RSS centre (1,400+ feeds, Miniflux self-hosting), security lab (Kali WSL), network repair and adapter identification

### What makes SysPilot special

Free instead of ~€52/year, no subscription trap, no telemetry, backups before changes, plain-language explanations instead of upselling: everything Camomile Pro sells is included here for free — plus the complete maintenance and AI suite. Honest note: Camomile is a focused cooling tool — for *only* power plans + autopilot it's enough. SysPilot covers that **and** is now a complete Windows maintenance and AI assistant.

## Benefits at a glance

- ✅ **Autopilot:** performance when a game/compiler runs, cool when only the browser runs, heat emergency brake overrides everything (order: heat > app > load)
- ✅ **Honest checkup:** 15 real areas with explanation of what a fix does — and what it does *not* do; nothing is invented to pressure you into buying
- ✅ **Software centre & Megastore:** all package managers in one scan, 4,000+ apps locally indexed
- ✅ **Toolbox:** 63 tools in 5 categories, each explained understandably
- ✅ **Guardian:** watches over SysPilot and restarts the GUI automatically if needed — tray instead of foreground nagging
- ✅ **AI included:** Herbert with 134 providers, smart budget, voice & MCP — free allowances first, cheap subscriptions (DeepAI Code, OpenCode, Muse Code) when you need more
- ✅ **Safety:** backup before every service change, autostart entries are *disabled*, not deleted, everything logged locally

## How the cooling works

Your Ryzen 5 5500U heats up mainly through **boost clock** (up to 4 GHz). The “SysPilot Cool & Quiet” plan disables boost — the CPU stays at 2.1 GHz base clock. That costs hardly noticeable performance in everyday tasks but lowers temperature and fan noise noticeably (exactly like Camomile, which internally does nothing else: `PowerDuplicateScheme` + power-plan values). “SysPilot Performance” releases everything: aggressive boost, 100% clock — for gaming, compiling, VS Code.

## Installation & start

See the [installation guide](INSTALL.md) and the [GitHub releases](https://github.com/Habermann76/SysPilot/releases). Right-click `SysPilot.ps1` → “Run with PowerShell”. No admin prompt at start — analysis, autostart, priorities and scripts work without admin; get admin rights when needed via menu **[16]** or the “Start as admin” button in the GUI.

Text-menu control — **mouse OR keyboard:** arrow keys ↑ ↓ to move, Enter = execute, Space = tick (multi-select), Esc = back/exit (SysPilot keeps running in the tray).

## 💛 Donate

My software is a hobby & donationware. Free, open source, no ads. If you like it: donate what you want — for pizza, döner, coffee, and occasionally VS Code + Copilot. You don't have to donate — but if you want to make my day, I'd appreciate it. 💛

[Ko-fi](https://ko-fi.com/Habermann76) · [Stripe](https://buy.stripe.com/00waEYchZ9wmcHl2Zv2Ji02) · or the “Donate” button in SysPilot's main window (with QR code). Details: [DONATE.md](DONATE.md)

## Version changelog (headings, English)

The full changelog in the German README covers, most recently first: 0.9.6.11 beta (WiseCare365 module, PC workshop, router sync) · 0.9.6.10 (MCP hardening, proactive chat actions) · 0.9.6.9 (OneAIAPIKey + OpenCode, Windows tips & how-tos) · 0.9.6.8 (Herbert knows the TV apps Cumiland + Rumbland) · 0.9.6.7 (sat/DVB-S2 + Starlink, buying & test links) · 0.9.6.6 (knowledge & guides) · 0.9.6.5 (team knowledge reachable) · 0.9.6.4 (Discord bot setup) · 0.9.6.3 (stability release) · 0.9.6.2–0.9.6.0 and the 0.9.5.x series (auto-fix-all, VirusTotal deepening, security + newsletter, Herbert skins + add-ons, Herbert agents, prompt library, Android flash + Enigma2, Metasploit manager, npm allowScripts auto-fix, new AI providers & Miniflux codespaces, Herbert knowledge database/team sync/chats/Discord bot, remote catalogues, Opal manager, VPN fleet, etc.). See README.md for the detailed German changelog per version.

---

**About the author** → [PERSONAL.md](PERSONAL.md)
