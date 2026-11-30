# antigravity-zh 安装脚本（Windows）
# 不修改 Antigravity 安装目录里的任何文件，不需要管理员权限。
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')
$Repo = Split-Path $PSScriptRoot -Parent

$exe = Find-Antigravity
if (-not $exe) { Write-Host '没找到 Antigravity.exe，请先安装 Antigravity。'; exit 1 }
Write-Host "Antigravity：$exe"

# 检查 Antigravity 是否允许运行时打开调试接口（Electron fuse：EnableNodeCliInspectArguments）
$f = Invoke-AgNode $exe @((Join-Path $Repo 'src\check-fuse.js'), $exe)
if ($f.Out -eq '0') { Write-Host '这个版本的 Antigravity 关闭了运行时调试接口，本方案无法工作。'; exit 1 }

Write-Host "1/4 复制文件到 $AgzDir"
Stop-AgzAgent
New-Item -ItemType Directory -Force -Path (Join-Path $AgzDir 'translations') | Out-Null
Copy-Item (Join-Path $Repo 'src\payload.js'), (Join-Path $Repo 'src\inject.mjs'), (Join-Path $Repo 'src\build.js') $AgzDir -Force
Copy-Item (Join-Path $Repo 'translations\*.json') (Join-Path $AgzDir 'translations') -Force
Copy-Item (Join-Path $PSScriptRoot '*.ps1') $AgzDir -Force
Remove-Item (Join-Path $AgzDir 'install.ps1') -ErrorAction SilentlyContinue
$community = Join-Path $AgzDir 'community'
if (Test-Path $community) { Remove-Item $community -Recurse -Force }
Copy-Item (Join-Path $Repo 'vendor\antigravity-cn-community') $community -Recurse

Write-Host '2/4 组装汉化文件（使用仓库自带的社区词库）'
$b = Invoke-AgNode $exe @((Join-Path $AgzDir 'build.js'), $community)
Write-Host $b.Out
if ($b.Code -ne 0) { Write-Host '组装失败。'; exit 1 }

Write-Host '3/4 设置登录时启动后台代理'
$conhost = Join-Path $env:WINDIR 'System32\conhost.exe'
$psArgs = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$(Join-Path $AgzDir 'agent.ps1')`""
$sc = (New-Object -ComObject WScript.Shell).CreateShortcut($AgzStartup)
if (Test-Path $conhost) {   # conhost --headless：不弹出黑色窗口
  $sc.TargetPath = $conhost; $sc.Arguments = "--headless powershell.exe $psArgs"
} else {
  $sc.TargetPath = 'powershell.exe'; $sc.Arguments = $psArgs
}
$sc.WindowStyle = 7
$sc.Description = 'Antigravity 中文汉化后台代理'
$sc.Save()

Write-Host '4/4 启动后台代理'
Start-Process -FilePath $sc.TargetPath -ArgumentList $sc.Arguments -WindowStyle Hidden

Write-Host ''
Write-Host '安装完成。现在直接打开 Antigravity 就是中文。'
Write-Host '如果 Antigravity 正开着，退出后重新打开一次。'
Write-Host "更新到社区最新词库：powershell -ExecutionPolicy Bypass -File `"$AgzDir\update.ps1`""
Write-Host "卸载：              powershell -ExecutionPolicy Bypass -File `"$AgzDir\uninstall.ps1`""
