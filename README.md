<div align="center">

# antigravity-zh

**简体中文** | [English](README.en.md)

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Windows-lightgrey)
[![check](https://github.com/qzuser123-eng/antigravity-zh/actions/workflows/check.yml/badge.svg)](https://github.com/qzuser123-eng/antigravity-zh/actions/workflows/check.yml)
[![GitHub release](https://img.shields.io/github/v/release/qzuser123-eng/antigravity-zh)](https://github.com/qzuser123-eng/antigravity-zh/releases)
[![Downloads](https://img.shields.io/github/downloads/qzuser123-eng/antigravity-zh/total)](https://github.com/qzuser123-eng/antigravity-zh/releases)
![已测试 macOS | Windows](https://img.shields.io/badge/%E5%B7%B2%E6%B5%8B%E8%AF%95-macOS%20%7C%20Windows-blue)
[![Last commit](https://img.shields.io/github/last-commit/qzuser123-eng/antigravity-zh)](https://github.com/qzuser123-eng/antigravity-zh/commits/main)
[![Issues](https://img.shields.io/github/issues/qzuser123-eng/antigravity-zh)](https://github.com/qzuser123-eng/antigravity-zh/issues)
[![Stars](https://img.shields.io/github/stars/qzuser123-eng/antigravity-zh?style=social)](https://github.com/qzuser123-eng/antigravity-zh/stargazers)

**不改签名的 Antigravity 中文汉化（macOS / Windows）**

</div>

直接点原来的 Antigravity 图标，界面、菜单栏、系统弹窗就是中文。
不修改 `Antigravity.app` 里的任何文件，Google 的代码签名保持完好，自动更新照常工作。

> 非官方项目，与 Google 无关。翻译词库来自社区项目
> [antigravity-cn-community/Antigravity-Chinese-Localization](https://github.com/antigravity-cn-community/Antigravity-Chinese-Localization)（MIT），
> 仓库里附带了一份固定版本（[`vendor/antigravity-cn-community/`](vendor/antigravity-cn-community/)），安装不需要联网。

## 效果

| 主页 | 自定义（扩展市场） |
|---|---|
| ![主页](docs/screenshot-home.png) | ![自定义](docs/screenshot-customize.png) |

<sub>Antigravity 2.36.0，macOS。截图里的用户名和对话记录已遮挡。</sub>

## 和其他汉化方式的区别

| | 替换 app.asar 的汉化 | 启动器 + 常开调试端口的汉化 | **本项目** |
|---|---|---|---|
| 打开方式 | 原图标 | 必须用汉化工具启动 | **原图标** |
| Google 代码签名 | 失效，需本地重签 | 不变 | **不变** |
| macOS 自动更新 | 校验失败，停留旧版 | 正常 | **正常** |
| 已授予的系统权限 | 重签后可能需要重新授权 | 不变 | **不变** |
| 调试端口 | 无 | 整个使用期间开着 | **启动时开 1–2 秒后关闭** |
| 菜单栏 / 系统弹窗 | 汉化 | 不汉化 | **汉化** |

## 安装

到 [Releases](https://github.com/qzuser123-eng/antigravity-zh/releases/latest) 下载对应系统的安装包：

| 系统 | 安装包 |
|---|---|
| macOS | `antigravity-zh-macos.zip` |
| Windows | `antigravity-zh-windows.zip` |

### macOS

要求：已安装 Antigravity、Xcode 命令行工具（没有的话先运行 `xcode-select --install`）。

解压后，在终端里进入解压出来的文件夹运行：

```bash
bash install.sh
```

### Windows

要求：Windows 10 / 11、已安装 Antigravity。不需要管理员权限，也不需要装其他软件。

1. 右键下载的 zip →“全部解压缩”。
2. 打开解压出来的文件夹，双击 `install.cmd`。
   如果弹出“Windows 已保护你的电脑”，点“更多信息”→“仍要运行”。

装完后，退出并重新打开 Antigravity。遇到问题请提 Issue，并附上 `agent.log`
（macOS：`~/.antigravity-zh/agent.log`；Windows：`%USERPROFILE%\.antigravity-zh\agent.log`）。

<details>
<summary>用 git 安装</summary>

```bash
git clone https://github.com/qzuser123-eng/antigravity-zh.git
cd antigravity-zh
bash install.sh            # macOS
install.cmd                # Windows（或直接双击）
```

</details>

## 更新词库

安装时用的是仓库自带的固定版本。社区词库更新后（比如 Antigravity 出了新版本、有新的界面文字），可以换成社区最新版：

```bash
bash ~/.antigravity-zh/update.sh
```

Windows：

```powershell
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\.antigravity-zh\update.ps1"
```

然后重新打开 Antigravity。这一步需要能访问 GitHub。更新脚本会检查下载的翻译引擎里有没有联网或调用系统接口的代码，检查或组装不通过就停止，现有汉化保持不变。

## 卸载

```bash
bash ~/.antigravity-zh/uninstall.sh
```

Windows：

```powershell
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\.antigravity-zh\uninstall.ps1"
```

Antigravity 本身从来没有被修改过，不需要重装或还原。

## 工作原理

1. 登录时启动一个很小的后台代理（`~/.antigravity-zh/agz-agent`）。它只监听系统的“App 已启动”通知，平时不占用 CPU，**也不会启动、重启或关闭 Antigravity**。
2. Antigravity 被打开约 1.5 秒后，代理向它的主进程发送 `SIGUSR1`。Antigravity 的 Electron 设置允许主进程收到这个信号后打开 Node 调试接口（只监听 `127.0.0.1:9229`）。
3. 注入脚本连上调试接口，先确认对方就是这个 Antigravity 进程，再在主进程里执行 [`src/payload.js`](src/payload.js)，然后**立即关闭调试接口**。
   Windows 上没有 `SIGUSR1`，改用 Node 自带的 `process._debugProcess`，效果相同。
4. `payload.js` 在 Antigravity 主进程里做两件事：
   - **网页界面**：每个窗口、框架加载时注入社区版翻译引擎和词库；
   - **菜单栏、右键菜单、系统弹窗**：Electron 每次显示菜单时都会询问“这一项显示什么文字”，在这一步返回中文；弹窗在弹出前一刻翻译标题、内容和按钮文字。Antigravity 内部的数据保持英文，它自己按英文菜单名查找菜单项的逻辑不受影响。

Windows 上的后台代理是 PowerShell 脚本（`agent.ps1`），每 2 秒检查一次有没有新打开的 Antigravity，等它的窗口出现后注入，失败会自动重试。它登记在当前用户的“登录时运行”列表里，开机登录后自动启动（可在任务管理器的“启动应用”里看到并关闭）。

所有文件都在 `~/.antigravity-zh/`（Windows：`%USERPROFILE%\.antigravity-zh\`）：

| 文件 | 作用 |
|---|---|
| `agz-agent` / `agent.ps1` | 后台代理（macOS 由 `src/agent.swift` 编译；Windows 为 PowerShell 脚本） |
| `inject.mjs`、`payload.js` | 注入脚本 |
| `community/` | 社区词库和翻译引擎（安装时复制自 `vendor/`，`update.sh` 会换成最新版） |
| `build.js`、`update.sh` | 组装词库、更新到社区最新版 |
| `zh-web.js`、`zh-main-dict.json` | 组装好的汉化文件（本机生成） |
| `translations/` | 本项目自己补充的翻译（推荐卡片、macOS 系统菜单） |
| `agent.log` | 每次注入的结果 |

## 已知限制

- **启动时可能闪一下英文**：汉化在 Antigravity 打开约 1.5 秒后才挂上（Windows 上要等窗口出现，再加上最多 2 秒的检查间隔）。
- **依赖 Antigravity 的一个 Electron 设置**（`EnableNodeCliInspectArguments`）。如果 Google 以后关掉它，汉化会失效，但 Antigravity 本身照常运行，只是变回英文。安装脚本会先检查这一项。
- **调试接口会短暂打开**：大约 1–2 秒，只监听本机 `127.0.0.1:9229`。这段时间里，本机其他程序理论上可以连上它。和一直开着调试端口的方案相比，暴露时间短得多，但不是零。
- **端口 9229 被占用时**（比如你正在调试别的 Node 程序），本次注入会失败。注入脚本会确认连上的是 Antigravity，不会把代码送进别的程序。重新打开 Antigravity 即可再试。
- **带变量的句子**（比如带文件名、数字的提示）在菜单和弹窗里只能整句匹配，可能保持英文。
- 只支持简体中文；没有中英切换按钮。

## 自定义翻译

- 推荐卡片等界面文字：编辑 `~/.antigravity-zh/translations/cards.json`（`[英文, 中文]` 列表，整段文字完全匹配时生效）。
- 菜单、弹窗：编辑 `~/.antigravity-zh/translations/menus.json`（`英文: 中文`，优先于社区词库）。

改完运行更新脚本，然后重新打开 Antigravity。想长期保留，也改一下仓库里 `translations/` 下的同名文件，否则重新安装会覆盖。

## 交流与反馈

欢迎讨论和交流！有任何问题、想法都可以在 [Issues](https://github.com/qzuser123-eng/antigravity-zh/issues) 里提：

- **遇到问题**：汉化没生效、安装失败、显示异常 → [问题反馈](https://github.com/qzuser123-eng/antigravity-zh/issues/new?template=bug_report.yml)（请附上 `agent.log` 最后几行）
- **翻译建议**：哪里翻得不准、哪里还是英文 → [翻译建议](https://github.com/qzuser123-eng/antigravity-zh/issues/new?template=translation.yml)
- **其他想法**：新功能、使用心得、在其他系统或版本上的测试结果 → [直接发 Issue](https://github.com/qzuser123-eng/antigravity-zh/issues/new)
- **想直接改**：欢迎提 Pull Request

觉得有用的话，点个 ⭐ Star 支持一下。

## 致谢与许可

- 翻译词库和网页翻译引擎：[antigravity-cn-community/Antigravity-Chinese-Localization](https://github.com/antigravity-cn-community/Antigravity-Chinese-Localization)，MIT License。`vendor/antigravity-cn-community/` 下的文件未经修改，附有原许可证，见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
- 本项目代码和 `translations/` 下的翻译：MIT License，见 [LICENSE](LICENSE)。

Antigravity 是 Google 的产品。本项目是非官方汉化，与 Google 无关。
