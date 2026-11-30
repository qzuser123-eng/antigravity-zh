#!/bin/bash
# antigravity-zh-mac: 下载社区最新词库并重新组装汉化文件（可选；安装时已自带一份）。
# 用法：bash ~/.antigravity-zh/update.sh        之后重新打开 Antigravity 生效
# 可选：AGZ_REF=<分支/标签/提交> 指定社区仓库版本（默认 master）
set -euo pipefail

DIR="$HOME/.antigravity-zh"
REPO="antigravity-cn-community/Antigravity-Chinese-Localization"
REF="${AGZ_REF:-master}"
BASE="https://raw.githubusercontent.com/$REPO/$REF/src"

find_antigravity() {
  local p
  p=$(mdfind "kMDItemCFBundleIdentifier == 'com.google.antigravity'" 2>/dev/null | head -1 || true)
  for c in "$p" "/Applications/Antigravity.app" "$HOME/Applications/Antigravity.app"; do
    [ -n "$c" ] && [ -x "$c/Contents/MacOS/Antigravity" ] && { echo "$c/Contents/MacOS/Antigravity"; return; }
  done
  return 1
}
RUNTIME=$(find_antigravity) || { echo "找不到 Antigravity.app"; exit 1; }

TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
echo "下载社区词库（$REPO@$REF）…"
curl -fsSL "$BASE/dictionary.js" -o "$TMP/dictionary.js"
curl -fsSL "$BASE/dom-translator.js" -o "$TMP/dom-translator.js"

# 安全检查：翻译引擎会注入到 Antigravity 的界面里，不允许出现联网或调用系统接口的代码。
# （词库在 build.js 里于隔离环境加载，并逐条校验为纯文字。）
if grep -q -E '\b(fetch|XMLHttpRequest|WebSocket|EventSource|sendBeacon|require|ipcRenderer|contextBridge|eval|importScripts)\b' "$TMP/dom-translator.js"; then
  echo "翻译引擎里出现了联网或系统调用相关代码，已停止更新，现有汉化保持不变。"
  exit 1
fi

for f in zh-web.js zh-main-dict.json; do [ -f "$DIR/$f" ] && cp "$DIR/$f" "$DIR/$f.bak"; done
ELECTRON_RUN_AS_NODE=1 "$RUNTIME" "$DIR/build.js" "$TMP" </dev/null
# 组装成功后，下载的版本成为新的本地副本（再次重装前一直使用它）
mkdir -p "$DIR/community" && cp "$TMP/dictionary.js" "$TMP/dom-translator.js" "$DIR/community/"
echo "已更新。重新打开 Antigravity 生效。"
