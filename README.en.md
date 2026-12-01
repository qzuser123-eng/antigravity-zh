<div align="center">

# antigravity-zh

[简体中文](README.md) | **English**

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Windows-lightgrey)
[![check](https://github.com/qzuser123-eng/antigravity-zh/actions/workflows/check.yml/badge.svg)](https://github.com/qzuser123-eng/antigravity-zh/actions/workflows/check.yml)
[![GitHub release](https://img.shields.io/github/v/release/qzuser123-eng/antigravity-zh)](https://github.com/qzuser123-eng/antigravity-zh/releases)
[![Downloads](https://img.shields.io/github/downloads/qzuser123-eng/antigravity-zh/total)](https://github.com/qzuser123-eng/antigravity-zh/releases)
![Tested on macOS | Windows](https://img.shields.io/badge/tested-macOS%20%7C%20Windows-blue)
[![Last commit](https://img.shields.io/github/last-commit/qzuser123-eng/antigravity-zh)](https://github.com/qzuser123-eng/antigravity-zh/commits/main)
[![Issues](https://img.shields.io/github/issues/qzuser123-eng/antigravity-zh)](https://github.com/qzuser123-eng/antigravity-zh/issues)
[![Stars](https://img.shields.io/github/stars/qzuser123-eng/antigravity-zh?style=social)](https://github.com/qzuser123-eng/antigravity-zh/stargazers)

**Simplified Chinese localization for Google Antigravity that keeps the code signature intact (macOS / Windows)**

</div>

Click the original Antigravity icon and the UI, menu bar and system dialogs are in Chinese.
No file inside the Antigravity app is modified, so Google's code signature stays valid and auto-update keeps working.

> Unofficial project, not affiliated with Google. The translation dictionary comes from the community project
> [antigravity-cn-community/Antigravity-Chinese-Localization](https://github.com/antigravity-cn-community/Antigravity-Chinese-Localization) (MIT).
> A pinned copy is bundled in [`vendor/antigravity-cn-community/`](vendor/antigravity-cn-community/), so installation works offline.

## Screenshots

| Home | Customize (marketplace) |
|---|---|
| ![Home](docs/screenshot-home.png) | ![Customize](docs/screenshot-customize.png) |

<sub>Antigravity 2.36.0 on macOS. The user name and conversation history are masked.</sub>

## Compared with other localization approaches

| | Replace app.asar | Launcher + always-on debug port | **This project** |
|---|---|---|---|
| How you open it | Original icon | Must start via the localization tool | **Original icon** |
| Google code signature | Broken, needs local re-signing | Unchanged | **Unchanged** |
| macOS auto-update | Fails verification, stuck on old version | Works | **Works** |
| Granted system permissions | May need to be granted again after re-signing | Unchanged | **Unchanged** |
| Debug port | None | Open the whole time | **Open for 1–2 s at launch, then closed** |
| Menu bar / system dialogs | Translated | Not translated | **Translated** |

## Install

Download the package for your system from [Releases](https://github.com/qzuser123-eng/antigravity-zh/releases/latest):

| System | Package |
|---|---|
| macOS | `antigravity-zh-macos.zip` |
| Windows | `antigravity-zh-windows.zip` |

### macOS

Requirements: Antigravity installed, Xcode Command Line Tools (run `xcode-select --install` if missing).

Unzip, then in Terminal go into the extracted folder and run:

```bash
bash install.sh
```

### Windows

Requirements: Windows 10 / 11 with Antigravity installed. No administrator rights or extra software needed.

1. Right-click the downloaded zip → "Extract All".
2. Open the extracted folder and double-click `install.cmd`.
   If "Windows protected your PC" appears, click "More info" → "Run anyway".

After installing, quit and reopen Antigravity. If something goes wrong, open an issue and attach `agent.log`
(macOS: `~/.antigravity-zh/agent.log`; Windows: `%USERPROFILE%\.antigravity-zh\agent.log`).

<details>
<summary>Install with git</summary>

```bash
git clone https://github.com/qzuser123-eng/antigravity-zh.git
cd antigravity-zh
bash install.sh            # macOS
install.cmd                # Windows (or double-click it)
```

</details>

## Update the dictionary

Installation uses the pinned copy bundled in the repo. When the community dictionary is updated (for example after a new Antigravity release adds UI text), you can switch to its latest version:

```bash
bash ~/.antigravity-zh/update.sh
```

Windows:

```powershell
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\.antigravity-zh\update.ps1"
```

Then reopen Antigravity. This step needs access to GitHub. The update script checks the downloaded translation engine for networking or system-API code; if that check or the build fails, it stops and the current localization stays as it is.

## Uninstall

```bash
bash ~/.antigravity-zh/uninstall.sh
```

Windows:

```powershell
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\.antigravity-zh\uninstall.ps1"
```

Antigravity itself was never modified, so there is nothing to reinstall or restore.

## How it works

1. A tiny background agent (`~/.antigravity-zh/agz-agent`) starts at login. It only listens for the system's "app launched" notification, uses no CPU while idle, and **never starts, restarts or quits Antigravity**.
2. About 1.5 s after Antigravity opens, the agent sends `SIGUSR1` to its main process. Antigravity's Electron configuration lets the main process open the Node inspector on this signal (listening only on `127.0.0.1:9229`).
3. The inject script connects to the inspector, first confirms the other end really is that Antigravity process, runs [`src/payload.js`](src/payload.js) in the main process, then **closes the inspector immediately**.
   Windows has no `SIGUSR1`, so Node's built-in `process._debugProcess` is used instead, with the same effect.
4. Inside Antigravity's main process, `payload.js` does two things:
   - **Web UI**: injects the community translation engine and dictionary into every window and frame as it loads;
   - **Menu bar, context menus, system dialogs**: every time Electron shows a menu it asks JavaScript what text each item should display, and Chinese is returned at that step; dialogs get their title, message and button text translated right before they appear. Antigravity's internal data stays in English, so its own logic that looks up menu items by English label is unaffected.

On Windows the background agent is a PowerShell script (`agent.ps1`). Every 2 s it checks for a newly opened Antigravity, injects once its window appears, and retries automatically on failure. It is registered in the current user's run-at-login list and starts automatically after you sign in (visible and can be disabled under "Startup apps" in Task Manager).

All files live in `~/.antigravity-zh/` (Windows: `%USERPROFILE%\.antigravity-zh\`):

| File | Purpose |
|---|---|
| `agz-agent` / `agent.ps1` | Background agent (macOS: compiled from `src/agent.swift`; Windows: PowerShell script) |
| `inject.mjs`, `payload.js` | Injection scripts |
| `community/` | Community dictionary and translation engine (copied from `vendor/` at install; `update.sh` replaces it with the latest version) |
| `build.js`, `update.sh` | Build the dictionary; update to the latest community version |
| `zh-web.js`, `zh-main-dict.json` | Built localization files (generated locally) |
| `translations/` | This project's own extra translations (recommendation cards, macOS system menus) |
| `agent.log` | Result of each injection |

## Known limitations

- **Brief flash of English at launch**: the localization hooks in about 1.5 s after Antigravity opens (on Windows it waits for the window to appear, plus up to 2 s between checks).
- **Depends on one Electron setting in Antigravity** (`EnableNodeCliInspectArguments`). If Google turns it off in the future, the localization stops working, but Antigravity keeps running normally, just in English. The install script checks this first.
- **The inspector is briefly open**: about 1–2 s, listening only on the local `127.0.0.1:9229`. During that window, other programs on the same machine could in theory connect to it. Far shorter exposure than an always-open debug port, but not zero.
- **If port 9229 is in use** (for example while you debug another Node program), that injection fails. The inject script verifies it is talking to Antigravity and never sends code into another program. Reopen Antigravity to try again.
- **Sentences with variables** (such as file names or numbers) in menus and dialogs can only be matched as whole sentences and may stay in English.
- Simplified Chinese only; there is no language toggle.

## Custom translations

- UI text such as recommendation cards: edit `~/.antigravity-zh/translations/cards.json` (a list of `[English, Chinese]` pairs; applied when the whole text matches exactly).
- Menus and dialogs: edit `~/.antigravity-zh/translations/menus.json` (`English: Chinese`; takes priority over the community dictionary).

After editing, run the update script and reopen Antigravity. To keep your changes long-term, also edit the files with the same names under `translations/` in the repo, otherwise reinstalling will overwrite them.

## Discussion and feedback

Discussion is welcome! Raise any question or idea in [Issues](https://github.com/qzuser123-eng/antigravity-zh/issues):

- **Problems**: localization not applied, install failed, display issues → [Bug report](https://github.com/qzuser123-eng/antigravity-zh/issues/new?template=bug_report.yml) (please attach the last lines of `agent.log`)
- **Translation suggestions**: inaccurate translations or text still in English → [Translation suggestion](https://github.com/qzuser123-eng/antigravity-zh/issues/new?template=translation.yml)
- **Other ideas**: new features, tips, test results on other systems or versions → [Open an issue](https://github.com/qzuser123-eng/antigravity-zh/issues/new)
- **Want to change it yourself**: pull requests are welcome

If you find it useful, a ⭐ Star is appreciated.

## Credits and license

- Translation dictionary and web translation engine: [antigravity-cn-community/Antigravity-Chinese-Localization](https://github.com/antigravity-cn-community/Antigravity-Chinese-Localization), MIT License. The files under `vendor/antigravity-cn-community/` are unmodified and include the original license; see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
- This project's code and the translations under `translations/`: MIT License, see [LICENSE](LICENSE).

Antigravity is a Google product. This is an unofficial localization and is not affiliated with Google.
