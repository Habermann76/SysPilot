# Warum SysPilot existiert — und was es kann

> Dokument für GitHub-Repo, Profil-Bio und Ko-fi-Seite.
> Persönliche Passagen mit 【Platzhaltern】 — vor Veröffentlichung
> individuelle Details (Namen, Daten, Links) ergänzen.

---

## Was SysPilot ist

**SysPilot** ist ein kostenloses, Open-Source Windows-Wartungstool —
reines PowerShell + WPF, keine Electron-App, keine Telemetrie, alles
bleibt auf deinem PC. 53 Module, ein Ziel: den PC verstehen, pflegen
und an die eigenen Bedürfnisse anpassen, ohne dass ein Konzern
dabei mitliest oder abrechnet.

### Funktionsübersicht (Auswahl)

| Bereich | Was SysPilot kann |
|---|---|
| **System-Checkup** | Register-Waisen, temporäre Dateien, Startup-Analyse, Dienste, Energieoptionen — mit Live-Fortschritt und Protokoll |
| **Software-Update-Center** | Zentrale Update-Übersicht über winget/choco/scoop/WinGet-Paketmanager + Web-Quellen-Versionen |
| **Treiber & Hardware** | Geräte-Manager-Analyse, SDI-Treiber-Quellen, DriversCloud-Integration, Hardware-Check, Temperatur-Überwachung |
| **Netzwerk & DNS** | DNS-Manager (DoH/DoT, Hosts-Editor mit Autostart-Sicherung), Netzwerk-Adapter, Netzwartung/Reparatur |
| **Privacy &-root-Zertifikate** | Telemetrie-Drosselung, AV-Blocker, selbstsignierte Root-Zertifikate verwalten |
| **Paketmanager & Runtimes** | winget/choco/scoop/npm/pip/bun/Homebrew/WSL — fehlende PMs werden eingerichtet, npm-12-Falle Auto-Fix |
| **Smart Download** | Segment-Downloads (aria2), Torrent, yt-dlp, Download-Portale, Ninite-Integration, Resume |
| **App-Store & TV-Sideload** | APK-Portale, TV-Box-/Android-Sideload, ADB-Integration, Debloat für Android-TV |
| **Metasploit & Security-Lab** | Installation (Win-Installer/Kali-WSL/Docker), msfconsole, msfvenom-Generator, Handler-Skripte, Lab-Ziele — mit Ethik-Hinweis |
| **Android-Flash-Assistent** | Smartphone-/TV-Box-ROMs: SoC-Wege (Samsung/Xiaomi/MTK/Qualcomm/SPD/Realme), ROM-Quellen, Treiber, Backup-Decrypt |
| **Enigma2-Assistent** | Dreambox/VU+/GigaBlue: Images, Flashen, EPG/tvheadend/Vavoo, Kodi, Cardsharing-Info inkl. Rechtslage |
| **Prompt-Bibliothek** | 30 kuratierte Prompts (8 Kategorien) + externe Quellen (gratis/Signup/paid) |
| **Herbert (KI-Assistent)** | siehe unten |
| **Sonstiges** | Prozess-Manager/Explorer, Datenträger-Bereinigung (WizTree), Power-Pläne, Autostart, Tweak-Studio, RegGallery, Cloudflare, Miniflux/RSS, Discord-Bot, Spenden-Dialog |

### Pilot Herbert — der KI-Bordassistent

Herbert ist in SysPilot eingebaut und lässt sich mit **jedem**
OpenAI-kompatiblen Provider oder lokalem Modell (Ollama, llama.cpp,
LM Studio, OmniRoute-Router) verbinden — Free-Tier inklusive:

- **Agent-Profile** (PocketAI/Layla-Style): eigene Persona,
  Modell-Pin, Rolle (schnell/tief), Fusion-Modus (günstiger
  Entwurf + starke Prüfung), pro-Agent-Gedächtnis
- **`!/browse`** — Browser-Augen via MCP (BrowserOS neo):
  Seiten lesen und zusammenfassen lassen
- **Vision & Sprache**: Bilder per Strg+V, Diktat, Voice-Chat, TTS
- **Lifecycle-Hooks** (Devin/Claude-kompatibel): `hooks.v1.json`
- **Wissensdatenbank**: kuratiert + team-synchronisiert über
  privates GitHub-Repo — SysPilot lernt mit (jedes behobene
  Problem wird zum Wissenseintrag)
- **MCP-Client**: Herbert kann MCP-Server-Werkzeuge nutzen
- **KiActions**: klickbare System-Aktionen direkt aus dem Chat

---

## Vergleich: SysPilot vs. bezahlte Alternativen

| Bezahlte Software | Typischer Preis | Was SysPilot statt dessen bietet |
|---|---|---|
| **Iolo System Mechanic / TuneUp Utilities** | ~20–40 €/Jahr Abo | Checkup, Startup, Dienste, Browser-Schutz — **einmal gratis**, kein Abo, quellenoffen |
| **CCleaner Pro** | ~30 €/Jahr | Bereinigung, Registry-Wartung, Update-Check — ohne Tracker, ohne „Premium"-Telemetrie |
| **Ashampoo WinOptimizer / AVG TuneUp** | ~25–35 € | Tuning, Datenträger-Bereinigung, Power-Settings — plus was die nie haben: **eingebauter KI-Assistent mit Agenten** |
| **Driver-Booster / DriverEasy** | ~20–30 €/Jahr | Treiber-Analyse/-Update — über legale SDI-/DriversCloud-Quellen statt fragwürdiger Server |
| **Camomile Pro** | costs money | direkter Vorfahre/Geschwister-Projekt — SysPilot ist die PowerShell-Weiterentwicklung |
| **Alle „PC-Beschleuniger" mit KI-Chat** | meist Abo + Cloud | Herbert läuft **lokal oder mit deinem eigenen Key** — keine Daten an fremde Server |

**Der entscheidende Unterschied:** Bezahl-Tools verkaufen dir
Angst („Ihr PC ist infiziert!″) und Features hinter einer
Paywall. SysPilot zeigt dir die Wahrheit im Log — und lernt
dazu (Wissensdatenbank wächst mit jedem gelösten Problem).

---

## Warum ich das baue

*(persönlicher Teil — 【】markiert, was du konkretisieren solltest)*

Ich bin Markus, Jahrgang 【10.03.1976】, und SysPilot ist mein
Beitrag zu etwas Größerem: **kostenlose Werkzeuge für alle**.

### Wie es anfing

Es fing klein an: ein **automatisch umschaltender Energiesparplan**
plus ein paar Tools. Dann wurde daraus eine **Systemsuite** — und
irgendwann dachte ich, ein **KI-Assistent** wäre nett. Daraus ist
ein **vollwertiges KI-Tool** geworden, an dem ich immer noch
arbeite. Zwischendurch habe ich zwei Android-Apps fabriziert:
**Rumbland** funktioniert super, **Cumiland** hier und da nicht
 ganz — aber insgesamt schon größtenteils.

### Über mich

- **Strukturiertes Denken ist mein Hobby.** Ich liebe es, komplexe
  Systeme zu zerlegen, Muster zu finden und Lösungen zu bauen,
  die halten. SysPilot ist das Ergebnis von Jahren an
  Windows-Analyse — 53 Module, alle aus dem Alltag.
- **KI-Arbeit hilft mir sehr.** Auf Facebook habe ich etliches
  darüber geschrieben — am Profil liegt ein
  **[angepinnter Post](https://www.facebook.com/permalink.php?story_fbid=pfbid0aof8Mkndbd4p1TcxHt4LzL6wmRM1FMCJzQmPWuSc15txvNDoZiZKP9w6gFYNK9g4l&id=100091377831282)**,
  in dem ich meine ganze Geschichte erzähle: von der
  **Schizophrenie-Fehldiagnose** (vermutlich ADHS, jahrzehntelang
  falsch behandelt) über **Jahrzehnte der Vergiftung** — die
  Ursachen sind bis heute unklar: Erbschaftsfragen? Verwechslung
  mit dem Pressesprecher des BKA? Drogendealer, die eine Lieferung
  testen? Besorgte Bürger, die jemanden beseitigen wollen?
  — who knows. Was ich weiß: das System hat versagt, und ich
  habe aus der strukturierten Arbeit mit KI neuen Halt gefunden.
- **Die Kliniken und ihre Abrechnung** — Boccaccios *Decameron*
  beschrieb vor 700 Jahren den räuberischen Doktor, der
  fachlich versagt, aber sein Honorar kassiert. Meine
  Fehldiagnose ist genau dieses Muster: **maximale Abrechnung
  bei minimalem Nutzen**. SysPilot ist mein Gegenentwurf —
  **ehrliche Leistung, kein Abo-Zwang**.
- **Meine anderen Projekte:**
  - **Cumiland** — Android-TV-App; für mich auch eine
    *sanfte Handentspannung* (Stöbern, Stöbern, Stöbern)
  - **Rumbland** — Rumble-Client für Android TV, gebaut für
    eine Ex-Freundin, eine gute Freundin und mich selbst —
    angefangen hat es mit Wrestling, aber Rumble hat viel
    mehr zu bieten
- **Numerologie-Ecke:** Geboren am 10.03.1976 → 13+23=36
  Grad vom Pentagramm, 1+2+…+36=666 — ich könnte rein
  rechnerisch der Antichrist sein. Ich bin es aber nicht,
  ich bin nicht magisch — ich will nur **Gutes tun**, auf
  GitHub, mit Doku, und allen zur Verfügung stellen.

> Die ganze Geschichte steht in meinem **[angepinnten
> Facebook-Post](https://www.facebook.com/permalink.php?story_fbid=pfbid0aof8Mkndbd4p1TcxHt4LzL6wmRM1FMCJzQmPWuSc15txvNDoZiZKP9w6gFYNK9g4l&id=100091377831282)**
> — dort erzähle ich offen, was mir widerfahren ist und warum
> SysPilot für mich mehr ist als nur ein Tool.

### Donateware-Philosophie

SysPilot ist **Donateware**: komplett kostenlos, kein Abo,
kein Feature-Lock. Wenn es dir hilft, kannst du auf
[**ko-fi.com/Habermann76**](https://ko-fi.com/Habermann76)
etwas beitragen — aber du musst nicht. Der Code gehört
der Gemeinschaft; die Dankbarkeit gehört dir.

**Warum donateware?** Weil Technik für alle da sein sollte —
ob Windows-95-Retro-Fan, KI-Enthusiast oder jemand, der
seinen PC endlich verstehen will. Ich habe selbst erlebt,
wie viel ein gutes Werkzeug wert ist, wenn man es sich
leisten kann (und wie viel es kostete, als es noch nicht
 gab).

---

## Mitmachen

- **GitHub:** ⭐ Repo, Issues, Pull Requests — jeder
  Wissenseintrag in der Herbert-Datenbank hilft allen
- **Ko-fi:** [ko-fi.com/Habermann76](https://ko-fi.com/Habermann76)
  — Kaffee für die nächsten 53 Module
- **Discord:** `discord-bot/` im Repo — Community-Chat

*„Technik ist dann gut, wenn sie Menschen stärkt — nicht
wenn sie sie melkt."*

— Markus Habermann, Entwickler von SysPilot
