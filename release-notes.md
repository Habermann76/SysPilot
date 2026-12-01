# SysPilot 0.9.5.6 beta

## VPN-Fleet ausgebaut: ProtonVPN Free, TV-VPN, Notfall-Fleet & Zubehoer-Shopping

Ein Arbeitstag rund um das Opal-VPN-Setup: neue VPN-Saeulen,
TV-Entsperrung per ADB, eine Notfall-Fleet oeffentlicher Server
und ein neuer Herbert-Shopping-Assistenten.

### ProtonVPN Free — dritte, dauerhafteste VPN-Saeule

- **Hintergrund/Befuerchtung**: vpnjantit-Free-Accounts churnen
  nach ~7 Tagen, VPNBook rotiert sein Passwort ~woechentlich —
  der User wollte eine VPN-Option ohne Abo-Zwang und ohne
  Passwort-Churn.
- **Recherche-Ergebnis**: ProtonVPN Free ist der beste Free-Tarif
  mit .ovpn-Export — **unbegrenzt**, keine Getraenke-Limits,
  strikte No-Logs-Politik, OpenVPN-TCP auf Port 443/7770/8443.
  Windscribe/Privado Free haben zwar Config-Downloads, die sind
  aber **nur im Paid-Tarif** — als Free-Fallback unbrauchbar.
- **Umgesetzt**: 9 TCP-Configs (CA, CH, JP, MX, NL×2, NO, RO, US)
  als neue Opal-Gruppe **„ProtonVPN Free" (group_id 87600)**,
  client_ids 88524–88532. OpenVPN-Creds auf der Gruppe gesetzt.
- **Live getestet**: Tunnel auf `proton-nl-165-tcp443` geschaltet
  → status 1, Traffic waechst. Funktioniert im Freifunk.
- **Kein Ablaufdatum** — Free-Tarif laeuft unbegrenzt. Einziger
  Vorbehalt: Proton blockiert VPN-Exit-IPs, d.h. Login auf
  proton.me geht nur, wenn gerade kein Proton-Tunnel aktiv ist.

### Sony Bravia TV — VPN per ADB komplett eingerichtet

- **OpenVPN for Android 0.7.69** (F-Droid, Open Source) auf dem
  Bravia (192.168.8.120, Android 12) installiert.
- **24 Profile importiert**: 9 Proton + 5 vpnjantit + 10 VPNBook,
  alle TCP — plus spaeter 13 Notfall-Fleet-Configs (s.u.).
- **ADB-Fallen dokumentiert** (stehen jetzt in Herbert-Wissen):
  - `adb push` bricht bei ~300 KB ab → APK in 256-KB-Teile splitten
    oder Downloader-App nutzen
  - TV schläft ein → ADB droppt → `input keyevent KEYCODE_WAKEUP`
  - .ovpn-Import per file:// schlägt fehl → **MediaStore-IDs +
    `am start -t application/x-openvpn-profile -f 0x1`**
    (FLAG_GRANT_READ_URI_PERMISSION ist Pflicht)
- Beim ersten Connect je Profil einmalig Username/Passwort
  eingeben (pro Provider ein Credentials-Paar).

### Laptop — alle Configs an beiden Clients

- **OpenVPN GUI**: 24+13 `.ovpn` in `C:\Users\haber\OpenVPN\config\`
- **WireGuard**: 28 Proton-Free-WG-Configs generiert
  (`OpenVPN\wireguard-import\proton\`) — Hinweis: WG = UDP, am
  Freifunk nutzlos, nur fuer normale Netze relevant
- **Nebenbefund**: Der Laptop hat 3 Default-Routes (Ethernet→Opal,
  WLAN direkt, WLAN→Opal) — WLAN gewinnt → Laptop umgeht den
  Opal-Tunnel teilweise. Betrifft nur den Laptop selbst, nicht
  die anderen LAN-Geraete.

### Notfall-Fleet — oeffentliche TCP-VPNs (untrusted, ehrlich)

- **Anlass**: Als billige Notfall-Option bei Totalausfall der
  seriösen Anbieter — ohne Account, ohne Credentials.
- **Quelle**: telexy.net API (VPNGate-Daten,
  `/api/v1/vpn?transport=tcp` + `/config`-Downloads).
- **Umgesetzt**: Opal-Gruppe **„Notfall Fleet" (group_id 93959)**
  mit 13 Configs (DE/US×2/NL/FR/GB×2/PL×2/SE/IT/NO/HU, alle TCP,
  Cert-Auth ohne Passwort). Per **Zip-Upload** in einem Rutsch
  (der Upload akzeptiert .zip — grosser Zeitgewinn).
  Laptop-Config-Ordner + TV-Profile ebenfalls beliefert.
- **Neue Opal-RPC-Funktionen dokumentiert**: `ovpn-client.
  get_group_list / get_config_list / set_group / set_config /
  remove_group` — Gruppen lassen sich jetzt komplett per RPC
  verwalten (umbenennen, loeschen), nicht nur per UI.
- **Ehrlicher Befund**: 3 Live-Tests blieben auf status 2
  (verbindet, bekommt keine IP) — VPNGate-Server churnen
  staendig. **Untrusted, unzuverlaessig, kein No-Logs** — das ist
  der definierte Einsatzzweck: Notfall, nicht taeglicher
  Driver. Der Watchdog rotiert bei Ausfall automatisch weiter.

### VPN-Recherche — was es sonst noch gibt

- **Free-TCP-Optionen erschoepft**: Windscribe Free und
  PrivadoVPN Free bieten .ovpn-Downloads nur im Paid-Tarif;
  hide.me u.ae. sind App-only. Proton Free (s.o.) ist die beste
  verbliebene Free-Option.
- **Guenstige TCP-VPNs (StackSocial)**: FastestVPN Lifetime
  ~$24.97 (10 Geraete, OpenVPN-Export → Opal-kompatibel) ist der
  einzige Deal, der direkt in die bestehende Architektur passt;
  NordVPN 2J ~$89 als Abo-Alternative. AdGuard VPN hat ein
  eigenes Protokoll → nicht Opal-tauglich.
- **FastestVPN** will der User in den naechsten Tagen kaufen
  (sobald Topcashback/Klarna-Guthaben da ist) — dann Configs
  holen und als vierte Saeule importieren.

### Zubehoer-Shopping — neuer Herbert-Assistent

- **TV-Setup-Menue → „Zubehoer-Shopping"**: Herbert recherchiert
  mit verifizierten Shop-SUCHlinks:
  - **Fernbedienungen**: Air-Mouse (Gyro), integrierte Tastatur,
    Bluetooth, auf ladbarer Akku (USB-C), Sprachsteuerung
  - **USB-Sticks**: exFAT/NTFS, 32–128GB, konkrete Serien
  - **WLAN-USB-Adapter**: WiFi 5/6, dual-band, Win11-Treiber
  - **Opal-Zubehoer & Router-Deals**: GL.iNet Opal-Zubehoer +
    aktuelle Deals (Beryl AX, Slate, Mudi, Puli)
  - **Eigene Suche**: beliebiger Artikel im Setup-Kontext
- **Shop-Links** (nur Such-URLs — Produkt-Deep-Links sind nicht
  erratbar und 404-en): idealo, HardwareSchotte, geizhals,
  Amazon.de, **AliExpress**, **Temu** — alle klickbar im
  Pfeil-Menue.
- **Risiko-Hinweis ist Pflicht** in jeder Antwort: No-Name-Ware
  auf Temu/AliExpress ist bei Elektronik/Akku/Funk riskant;
  Amazon verkauft oft **denselben Artikel teurer** (Dropshipping)
  — guenstiger auf Temu/AliExpress ist normal, nicht automatisch
  schlechter.
- Technisch: `Invoke-SysPilotShopResearch` (gemeinsamer Flow),
  `Show-SysPilotZubehoerMenu`, `Show-SysPilotTvUsbAdvice` darauf
  umgestellt. In Cloudflare.psm1: `Get-SysPilotPublicVpnServers`,
  `Save-SysPilotPublicVpnFleet` (Download + Laptop + TV-ADB
  komplett automatisiert), `Show-SysPilotPublicVpnFleetMenu`
  im VPN-Menue.

### Nebenbei: USB-Stick-Diagnose

- Der 32-GB-Stick (VendorCo) ist **technisch einwandfrei**
  (MBR/FAT32, 29,3 GB) — die Bravia hat ihn als portabler
  Speicher formatiert, das war der richtige Weg (NICHT als
  „interner Speicher" adoptieren — das waere verschluesselt).

### Was SysPilot/Herbert jetzt koennen (0.9.5.6)

- **VPN-Menu**: VPN-Provider, OpenVPN-Tunnel, **Notfall-Fleet**
  (Serverliste, Fleet-Refresh mit Auto-Upload auf Laptop+TV),
  VPN-Deals, guenstige Alternativen
- **TV-Setup-Menu**: ADB-Connect, Debloat, Sideload, Launcher,
  **Zubehoer-Shopping** (Fernbedienung/USB/WLAN/Opal)
- **Opal-RPC**: Tunnel-Switch, Status, Gruppenverwaltung
  (set_group/remove_group), Config-Listen — alles DPAPI-gesichert
- **Herbert-Wissen**: kompletter VPN/Opal/Freifunk-Block inkl.
  aller Credentials-Pfade, ADB-Fallen, RPC-Schemas und der
  ehrlichen Einordnung der Notfall-Fleet als untrusted
