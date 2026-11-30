# antigravity-zh：下载社区最新词库并重新组装（可选；安装时已自带一份）。
# 可选：$env:AGZ_REF = <分支/标签/提交>（默认 master）
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')
$Repo = 'antigravity-cn-community/Antigravity-Chinese-Localization'
$Ref = if ($env:AGZ_REF) { $env:AGZ_REF } else { 'master' }
$Base = "https://raw.githubusercontent.com/$Repo/$Ref/src"

$exe = Find-Antigravity
if (-not $exe) { Write-Host '找不到 Antigravity.exe'; exit 1 }

$tmp = Join-Path ([IO.Path]::GetTempPath()) ('agz-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
  Write-Host "下载社区词库（$Repo@$Ref）…"
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  foreach ($f in 'dictionary.js', 'dom-translator.js') {
    Invoke-WebRequest -UseBasicParsing -Uri "$Base/$f" -OutFile (Join-Path $tmp $f)
  }
  # 安全检查：翻译引擎会注入到 Antigravity 的界面里，不允许出现联网或调用系统接口的代码。
  $bad = '\b(fetch|XMLHttpRequest|WebSocket|EventSource|sendBeacon|require|ipcRenderer|contextBridge|eval|importScripts)\b'
  if (Select-String -LiteralPath (Join-Path $tmp 'dom-translator.js') -Pattern $bad -CaseSensitive -Quiet) {
    Write-Host '翻译引擎里出现了联网或系统调用相关代码，已停止更新，现有汉化保持不变。'; exit 1
  }
  foreach ($f in 'zh-web.js', 'zh-main-dict.json') {
    $p = Join-Path $AgzDir $f; if (Test-Path $p) { Copy-Item $p "$p.bak" -Force }
  }
  $b = Invoke-AgNode $exe @((Join-Path $AgzDir 'build.js'), $tmp)
  Write-Host $b.Out
  if ($b.Code -ne 0) { Write-Host '组装失败，现有汉化保持不变。'; exit 1 }
  $community = Join-Path $AgzDir 'community'
  New-Item -ItemType Directory -Force -Path $community | Out-Null
  Copy-Item (Join-Path $tmp '*.js') $community -Force
  Write-Host '已更新。重新打开 Antigravity 生效。'
} finally {
  Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
