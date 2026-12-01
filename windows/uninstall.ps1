# antigravity-zh 卸载脚本（Windows）：停止后台代理，删除启动项和 %USERPROFILE%\.antigravity-zh。
# Antigravity 本身从未被修改，无需还原。
. (Join-Path $PSScriptRoot 'common.ps1')
Stop-AgzAgent
Remove-Item -LiteralPath $AgzStartup -ErrorAction SilentlyContinue
Remove-ItemProperty -Path $AgzRunKey -Name $AgzRunName -ErrorAction SilentlyContinue
Set-Location $env:USERPROFILE
Remove-Item -LiteralPath $AgzDir -Recurse -Force -ErrorAction SilentlyContinue
Write-Host '已卸载。正开着的 Antigravity 重新打开后恢复英文。'
