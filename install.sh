#!/bin/bash
# antigravity-zh 安装脚本
# 不修改 Antigravity.app，不影响苹果签名和自动更新。
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
DIR="$HOME/.antigravity-zh"
LABEL="io.github.antigravity-zh"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"

[ "$(uname)" = "Darwin" ] || { echo "只支持 macOS。"; exit 1; }
APP=$(mdfind "kMDItemCFBundleIdentifier == 'com.google.antigravity'" 2>/dev/null | head -1 || true)
[ -n "$APP" ] || { [ -d /Applications/Antigravity.app ] && APP=/Applications/Antigravity.app; }
[ -n "$APP" ] || { echo "没找到 Antigravity.app，请先安装 Antigravity。"; exit 1; }
command -v swiftc >/dev/null || { echo "需要 Xcode 命令行工具，请先运行：xcode-select --install"; exit 1; }

# 检查 Antigravity 是否允许运行时打开调试接口（Electron fuse：EnableNodeCliInspectArguments）
FW="$APP/Contents/Frameworks/Electron Framework.framework/Electron Framework"
if [ -f "$FW" ]; then
  FUSE=$(/usr/bin/python3 - "$FW" <<'EOF' 2>/dev/null || true
import sys
d = open(sys.argv[1], 'rb').read()
s = b'dL7pKGdnNz796PbbjQWNKmHXBZaB9tsX'
i = d.find(s)
print(chr(d[i + len(s) + 2 + 3]) if i >= 0 else '?')
EOF
)
  if [ "$FUSE" = "0" ]; then
    echo "这个版本的 Antigravity 关闭了运行时调试接口，本方案无法工作。"; exit 1
  fi
fi

echo "1/4 复制文件到 $DIR"
mkdir -p "$DIR/translations"
cp "$HERE/src/payload.js" "$HERE/src/inject.mjs" "$HERE/src/build.js" "$DIR/"
cp "$HERE/translations/"*.json "$DIR/translations/"
cp "$HERE/update.sh" "$HERE/uninstall.sh" "$DIR/"
rm -rf "$DIR/community" && cp -R "$HERE/vendor/antigravity-cn-community" "$DIR/community"
chmod +x "$DIR/update.sh" "$DIR/uninstall.sh"

echo "2/4 编译后台代理"
swiftc -O "$HERE/src/agent.swift" -o "$DIR/agz-agent"

echo "3/4 组装汉化文件（使用仓库自带的社区词库）"
RUNTIME="$APP/Contents/MacOS/Antigravity"
ELECTRON_RUN_AS_NODE=1 "$RUNTIME" "$DIR/build.js" "$DIR/community" </dev/null

echo "4/4 注册登录时启动的后台代理"
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array><string>$DIR/agz-agent</string></array>
  <key>RunAtLoad</key><true/>
  <key>ProcessType</key><string>Background</string>
  <key>StandardOutPath</key><string>$DIR/agent.log</string>
  <key>StandardErrorPath</key><string>$DIR/agent.log</string>
</dict></plist>
EOF
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
# 旧名称（antigravity-zh-mac）安装的代理
launchctl bootout "gui/$(id -u)/io.github.antigravity-zh-mac" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/io.github.antigravity-zh-mac.plist"
launchctl bootstrap "gui/$(id -u)" "$PLIST"

echo
echo "安装完成。现在直接打开 Antigravity 就是中文。"
echo "如果 Antigravity 正开着，退出后重新打开一次。"
echo "更新到社区最新词库：bash ~/.antigravity-zh/update.sh"
echo "卸载：    bash ~/.antigravity-zh/uninstall.sh"
