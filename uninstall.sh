#!/bin/bash
# antigravity-zh 卸载脚本：停止后台代理，删除 ~/.antigravity-zh。
# Antigravity.app 本身从未被修改，无需还原。
set -u
LABEL="io.github.antigravity-zh"
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/$LABEL.plist"
launchctl bootout "gui/$(id -u)/io.github.antigravity-zh-mac" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/io.github.antigravity-zh-mac.plist"
rm -rf "$HOME/.antigravity-zh"
echo "已卸载。正开着的 Antigravity 重新打开后恢复英文。"
