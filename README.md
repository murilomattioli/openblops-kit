# 🎮 OpenBLOPS Kit

**English** · [Português (Brasil)](README.pt-BR.md)

**Local split-screen for Call of Duty: Black Ops on PC: two players, two controllers, one screen.**

<img src="docs/img/steam-page.jpg" alt="The kit's entry in the Steam library, with the Black Ops logo and a SPLIT-SCREEN badge" width="100%">

The Xbox 360 version of Black Ops had split-screen; the PC version never did. This kit installs
[OpenBLOPS-NX](https://github.com/HDErick/OpenBLOPS-NX), a community rebuild of Black Ops that runs natively on Windows and
adds local split-screen, on top of the copy you already own on Steam. One installer sets up a borderless window at your
monitor's resolution and refresh rate (so `Alt+Tab` works without crashing), adds the game to your Steam library and
creates shortcuts for split-screen and direct IP online play.

**Contents:** [Requirements](#-requirements) ·
[Install](#-install) ·
[Windows blocked the installer](#-windows-blocked-the-installer) ·
[Play split-screen](#-play-split-screen) ·
[Online play](#-online-play) ·
[Troubleshooting](#-troubleshooting) ·
[Advanced](#-advanced) ·
[Legal and license](#-legal-and-license)

---

## ✅ Requirements

- 💻 Windows 10 or 11, with internet during the install.
- 🕹️ [Call of Duty: Black Ops](https://store.steampowered.com/app/42700/) installed through
  [Steam](https://store.steampowered.com/about/). Zombie map packs (DLC) work if you own them.
- 🎮 Two controllers. Xbox controllers work out of the box
  ([how to connect one](https://support.xbox.com/en-US/help/hardware-network/controller/connect-xbox-wireless-controller-to-pc)).

---

## 📥 Install

### 1. Download and extract

[![Download ZIP](https://img.shields.io/badge/Download-ZIP-2ea44f?style=for-the-badge&logo=github)](https://github.com/murilomattioli/openblops-kit/releases/latest/download/openblops-kit.zip)

This always downloads the latest release ([all releases](https://github.com/murilomattioli/openblops-kit/releases)).

Right-click the ZIP → **Extract All** ([help](https://support.microsoft.com/en-us/windows/zip-and-unzip-files-8d28fa72-f2f9-712f-67df-f80cf89fd4e5)).

### 2. Run the installer

Double-click **`install`** in the extracted folder. Choose your language (**English**, **Português (Brasil)** or
**Español**) and click **Continue**.

<img src="docs/img/lang-en.png" alt="Language selection dialog with English, Português (Brasil) and Español" width="420">

If Steam is open, the installer asks to close it for a moment: type **`Y`** and press **`Enter`**. When **Done**
appears, press any key.

<img src="docs/img/installer.png" alt="The installer window after a successful install" width="760">

> If Windows shows *"Windows protected your PC"*, click **More info** → **Run anyway**.
> If it says *"Smart App Control blocked an app"*, see [Windows blocked the installer](#-windows-blocked-the-installer).

### 3. Open the game

Use **Black Ops Zombies** or **Black Ops Multiplayer** on the Desktop, in your Steam library, or in
**Start menu → Black Ops (OpenBLOPS)**. The game opens straight away. Everything else (joining a match online, your IP,
who uses each controller, reporting a problem) is in the kit panel: press **`F6`** in the game.

<img src="docs/img/shortcuts.png" alt="Black Ops Multiplayer and Black Ops Zumbis shortcuts" height="120"> &nbsp;
<img src="docs/img/steam-library.png" alt="The games in the Steam library" width="420">

The first time, Windows Firewall asks about network access. Click **Allow** (needed for online play).

<img src="docs/img/firewall.png" alt="Windows Firewall prompt for openblops.exe" width="320">

### 4. Updates

The shortcuts open a small launcher first. When a new kit release is out, it asks whether to update: click
**Update and play** and the game opens right after. Without internet the game just opens. Installs older than v1.2.0
need to run `install` once more to get the launcher. If an update changes the kit's games in Steam, the launcher offers
**Update Steam** after you close the game: Steam closes and reopens in a few seconds, and the Desktop shortcuts are
updated too.

<img src="docs/img/update-en.png" alt="Update dialog: A new kit version is out, with Not now and Update and play buttons" width="420">

---

## 🔒 Windows blocked the installer

If Windows says **"Smart App Control blocked an app"**, the Windows 11 **Smart App Control** is on. It blocks programs
without a digital signature, and that includes this kit and the game. It has no per-app exception, so it has to be off
to play. The Windows antivirus (Microsoft Defender) stays on.

1. Press **`Win`+`R`**, paste the line below and press **`Enter`**. It opens the Smart App Control screen.

   ```text
   windowsdefender://smartapp
   ```

   (Or: **Windows Security** → **App & browser control** → **Smart App Control settings**.)
2. Select **Off** and confirm if Windows asks.

   <img src="docs/img/smart-app-control.png" alt="Smart App Control screen with the Off option highlighted (Portuguese Windows)" width="440">
3. Run **`install`** again.

> On Windows 11 updated since April 2026 you can turn it back on later in the same screen, but the game will not open
> while it is on. On older builds, turning it off cannot be undone without reinstalling Windows
> ([details](https://blog.topedia.com/posts/smart-app-control-in-windows-11-can-now-be-re-enabled-without-reinstalling)).

If the installer itself runs and Smart App Control is on, it shows these steps and opens the screen for you.

---

## 🧟 Play split-screen

1. Connect a controller for player 2. With **one controller**, player 1 uses the keyboard and mouse and player 2 the
   controller. With **two**, each player gets one controller (the keyboard stays with player 1).
2. Open **Black Ops Zombies** → **ZOMBIES** → **SPLIT SCREEN**, then pick a map.
3. To see or change who uses each controller, press **`F6`** → **Controls**. The change applies right away, without
   restarting.

<img src="docs/img/hub-controls-en.png" alt="Kit panel, Controls tab: player 1 on keyboard and mouse, player 2 on Controller 1" width="420">

<img src="docs/img/zombies-menu.jpg" alt="Zombies menu with the SPLIT SCREEN option highlighted" width="480">

> Split-screen works in **zombies** and **multiplayer** maps, not in the campaign, and is marked as experimental in
> OpenBLOPS-NX.

---

## 🌍 Online play

Each player needs their own PC with the kit installed, and **everyone must use the same kit version**
(compare [`VERSION.txt`](VERSION.txt)). Players connect by IP, over the internet or a virtual LAN such as
[Radmin VPN](https://www.radmin-vpn.com/). The **SERVER BROWSER** stays empty in this build: it needs a community
directory server, and none is configured.

1. **All players:** install Radmin VPN and join the same network.
2. **Host:** open **Black Ops Zombies** → **ZOMBIES** → **Online** → **HOST MATCH - ZOMBIES** (or **HOST MATCH** in
   multiplayer), pick a map and start. Ignore any "directory" message. Then press **`F6`**: the **Online** tab shows
   **Your IP** with a **Copy** button. Send it to your friends.
3. **Joining players:** open the game, press **`F6`**, paste or type the host's IP under **Join a match** and click
   **Join**. **Paste** extracts the IP even from a full message, the arrow lists recent IPs with dates, and **×**
   removes a saved IP. You don't need the console, the lobby or **FIND MATCH**.

   <img src="docs/img/hub-online-en.png" alt="Kit panel, Online tab: host IP field with Join, and Your IP with Copy" width="420">

   **Wrong IP or match not created yet?** Before connecting, the panel checks whether a match answers at that IP. If not,
   it says so in red and stays open, so you can fix the IP. Click **Join** again to try anyway.

   **Switching host:** press **`F6`** again at any time and join another IP, without restarting the game.

> Tip: join at the start of round 1 so you spawn on round 2. Players who join mid-round spectate until the next round.

<details>
<summary><b>🔌 I can't connect</b></summary>

- Check the Radmin link from the joining PC (replace the IP):

  ```powershell
  ping 26.0.0.1
  ```

- On the host, Windows Firewall must allow `openblops.exe` (the **Allow** prompt on the first launch). Use the same
  game on both sides: zombies with zombies, multiplayer with multiplayer.
- **`F6` does nothing:** another program is using `F6`, or the game was not opened through a kit shortcut. As a
  fallback, open the console with the key **below `Esc`** (left of `1`) and run all three commands on one line (replace
  the IP):

  ```text
  set onlinegame 0; set systemlink 1; connect 26.0.0.1:3074
  ```

  If the match has a password, run `password <the password>` first.

</details>

**Same Steam account on two PCs:** Steam lets only one computer at a time launch games from an account. On the second PC,
launch from **Start menu → Black Ops (OpenBLOPS)**, which starts the game directly instead of through Steam.

---

## 🆘 Troubleshooting

<details>
<summary><b>🎮 A controller does not respond</b></summary>

- **Xbox controller:** try another USB port, or follow the
  [Xbox connection guide](https://support.xbox.com/en-US/help/hardware-network/controller/connect-xbox-wireless-controller-to-pc).
- **PlayStation, Switch or other controllers:** launch from the **Desktop** shortcut (it starts the game through Steam).
  In Steam, open **Settings → Controller** and enable support for your controller type. To remap buttons, right-click the
  game in your library → **Manage → Controller layout**, or press **`Shift`+`Tab`** in game.

</details>

<details>
<summary><b>💥 The game crashes with Alt+Tab</b></summary>

Since v1.3.0 the game runs in a borderless window, and `Alt+Tab` no longer crashes it. Installs older than v1.3.0 (or
installed with `-ExclusiveFullscreen`) still use exclusive fullscreen: update through the launcher, or run `install`
again without that option.

</details>

<details>
<summary><b>⬛ Black screen after the match ends</b></summary>

This is a known issue of this build in online play: when everyone is down, the server restarts the map and the
joining player can get stuck on "Waiting for server to load new map..." while the host sees a black screen. Close the
game on both PCs and start a new match. To avoid it, join at the start of round 1 so the host is not left alone.

</details>

<details>
<summary><b>🐛 The game crashed or I want to report a problem</b></summary>

If the game closes with an error, the launcher asks if you want to send a crash report with the game logs. Your Windows
user name, PC name and part of each IP are removed automatically. No GitHub account is needed: the report becomes an
[issue](https://github.com/murilomattioli/openblops-kit/issues) in one click. If sending fails, the kit saves a
`.zip` of the logs to your Desktop and opens the GitHub form already filled in.

<img src="docs/img/crash-en.png" alt="Crash report dialog with optional description and privacy notice" width="420"> &nbsp;
<img src="docs/img/thanks-en.png" alt="Post-game feedback dialog with GitHub star and problem report options" width="420">

You can also press **`F6`** in the game → **Help** → **Report a problem** anytime.

<img src="docs/img/hub-help-en.png" alt="Kit panel, Help tab: report a problem, kit guide and GitHub star" width="420">

</details>

<details>
<summary><b>🌐 How do I change the kit language?</b></summary>

Run `install` again with `-Language`, or delete `language.txt` inside `%LOCALAPPDATA%\OpenBLOPS-Kit` so the launcher
asks again on the next start:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Language en
```

Accepted values: `en`, `pt-BR`, `es`.

</details>

<details>
<summary><b>🔍 The installer can't find the game</b></summary>

The installer looks for the game on every drive, in the Steam libraries of that PC and in common Steam folders. If it
still can't find it, a window opens: select the **Call of Duty Black Ops** folder (the one with `BlackOps.exe`) or any
folder above it, such as `steamapps\common`.

Make sure [Black Ops is installed through Steam](https://store.steampowered.com/app/42700/) first.

To skip the search, open **PowerShell** in the kit folder and pass the game folder (replace the placeholder with yours):

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -GameDir "<game folder>"
```

</details>

<details>
<summary><b>🖥️ Wrong resolution or refresh rate (or a new monitor)</b></summary>

Run the installer again; it reads the primary monitor each time.

To set a specific mode, open **PowerShell** in the kit folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Resolution 2560x1440 -Refresh 144
```

</details>

<details>
<summary><b>📁 Where is it installed?</b></summary>

Paste this into the File Explorer address bar:

```text
%LOCALAPPDATA%\OpenBLOPS-Kit
```

</details>

<details>
<summary><b>🧹 Uninstall</b></summary>

Double-click **`uninstall`**. Your Steam copy of the game is not touched, and settings and progress are kept.

To also delete settings and progress:

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1 -RemoveSaves
```

</details>

---

## 🔧 Advanced

<details>
<summary>What the installer does, options, and rebuilding from source</summary>

**What it does**

- Finds Black Ops on any drive (Steam libraries, then common Steam folders; a folder picker if both fail) and installs to
  `%LOCALAPPDATA%\OpenBLOPS-Kit`. `main` and `zone` are junctions to the game folder, which is never copied or modified.
- Starts in a borderless window (`r_noBorder 1`) at the primary monitor's resolution and refresh rate, with the FPS cap
  set to the refresh rate, so `Alt+Tab` does not lose the D3D device. Pass `-ExclusiveFullscreen` for exclusive fullscreen.
- Generates the split-screen icon and logo at install time from the `BlackOps.exe` icon and the artwork Steam already
  caches for the game. No game files are stored in this repository; `docs/img` only holds the screenshots used here.
- Adds **Black Ops Zombies** and **Black Ops Multiplayer** to Steam as non-Steam games
  (capsule, hero, logo, icon) and backs up `shortcuts.vdf` to `backup\` first. Steam is closed and reopened for this.
- All shortcuts start `launch.ps1`, which checks the latest GitHub release, offers the update (`install.ps1 -Update`
  swaps only the kit files, without touching Steam or the shortcuts), picks player 2's controller
  (`+set splitguest_controller`), starts the game and waits for it. While the game runs, `F6` opens the kit panel, which
  writes to `kit-command.txt`; the game (patch `0003`) reads it every quarter second and runs only `connect`,
  `disconnect`, `reconnect`, `password`, `set onlinegame`, `set systemlink` and `splitguest_controller`. Start menu shortcuts launch directly; Desktop shortcuts launch through Steam (for Steam Input).
- Optional marker files in `%LOCALAPPDATA%\OpenBLOPS-Kit`: `noupdate` (disables update checks), `noreport` (disables
  post-game prompts), `autoreport` (sends crash reports automatically), `nofeedback` (disables the feedback prompt),
  `nosteamrefresh` (never offers to update the Steam library). `setup\` keeps a copy of the installer so the launcher
  can update the Steam entries (`install.ps1 -SteamRefresh`) without the ZIP.
  Update and launcher logs go to `update.log`, saved recent IPs to `hosts.txt`, player 2's controller to `controller-p2.txt`, and chosen language to `language.txt`.
- Crash reports go through a small Cloudflare Worker ([`relay\`](relay)) that holds the GitHub key, so no key ships in
  the kit. It accepts only reports in the kit's format, up to 3 per hour per address.

**Options**

| Option | Effect |
|---|---|
| `-Language en\|pt-BR\|es` | Set kit and shortcut language without prompting |
| `-GameDir "<path>"` | Use this game folder instead of searching for it |
| `-InstallDir "<path>"` | Install location (default `%LOCALAPPDATA%\OpenBLOPS-Kit`) |
| `-Resolution 1920x1080` | Window resolution (default: primary monitor) |
| `-Refresh 165` | Refresh rate and FPS cap (default: primary monitor) |
| `-ExclusiveFullscreen` | Use original exclusive fullscreen instead of borderless window |
| `-NoSteam` | Leave Steam untouched; Desktop shortcuts launch directly |
| `-Yes` | Close Steam without asking |

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -NoSteam -Yes
```

**Rebuilding the binaries**

`bin\` contains the compiled executables; [`VERSION.txt`](VERSION.txt) lists the upstream commit, the kit's patches and the
SHA-256 of each. [`patches\`](patches) holds the kit's fixes on top of upstream (`0001-cgame-fallback-for-missing-com_maxclients.patch`,
`0002-borderless-window-r_noBorder.patch`, `0003-kit-command-file.patch` and `0004-splitscreen-keep-player-two-pad.patch`); `build-from-source.ps1` applies them in order.
Rebuilding requires [Visual Studio 2022 Build Tools](https://visualstudio.microsoft.com/downloads/) with the C++ workload,
and git:

```powershell
powershell -ExecutionPolicy Bypass -File .\build-from-source.ps1
```

Add `-Commit <hash>` to build a different upstream commit. Everyone playing online together needs the same build.

</details>

---

## 📜 Legal and license

- This kit is a community project. It is **not affiliated with or endorsed by Activision or Valve**. Call of Duty and
  Black Ops are trademarks of Activision Publishing, Inc.; Steam is a trademark of Valve Corporation.
- The kit does not include any game files. Each player needs their own
  [copy of Black Ops on Steam](https://store.steampowered.com/app/42700/).
- The kit's own files (installer, launcher, scripts, relay and docs) are under the [MIT License](LICENSE).

**Third-party parts**

| Part | Where | License |
|---|---|---|
| [OpenBLOPS-NX](https://github.com/HDErick/OpenBLOPS-NX) | `bin\OpenBLOPS.exe`, `bin\OpenBLOPS-MP.exe` | GPL-3.0 ([`bin/LICENSE-OpenBLOPS-GPL3.txt`](bin/LICENSE-OpenBLOPS-GPL3.txt)) |
| Kit patches to OpenBLOPS-NX | [`patches\`](patches) | GPL-3.0, like the code they change |
| Steamworks API (`steam_api.dll`) | Not included; the installer downloads it from the OpenBLOPS-NX source at the pinned commit and checks its SHA-256 | © Valve Corporation, Steamworks redistributable |
| DirectX SDK, 7-Zip | Downloaded only by `build-from-source.ps1` | Their own licenses; not included in the kit |

**Source code of the executables:** [`VERSION.txt`](VERSION.txt) lists the exact upstream commit and the patches used.
The upstream source is on [GitHub](https://github.com/HDErick/OpenBLOPS-NX), the patches are in this repository and
`build-from-source.ps1` rebuilds the same binaries (see [Advanced](#-advanced)).

**Crash reports and privacy**

- Reports are sent only after you confirm, unless you create the `autoreport` file.
- Before sending, the kit removes your Windows user name, PC name and part of each IP from the logs.
- A report becomes a **public** [GitHub issue](https://github.com/murilomattioli/openblops-kit/issues). Do not write
  personal data in the description.
- The relay uses your IP address only to limit reports per hour and per day; these counters expire in about a day.
