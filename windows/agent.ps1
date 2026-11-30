# antigravity-zh 后台代理（Windows）
# 只监听 Antigravity.exe 的启动，在它的主进程启动约 1.5 秒后注入汉化。
# 不会启动、重启或关闭 Antigravity。
$ErrorActionPreference = 'Continue'
. (Join-Path $PSScriptRoot 'common.ps1')
$Log = Join-Path $AgzDir 'agent.log'

$mutex = New-Object System.Threading.Mutex($false, 'Local\antigravity-zh-agent')
if (-not $mutex.WaitOne(0)) { exit 0 }   # 已有一个代理在运行

function Write-Log([string]$m) {
  Add-Content -LiteralPath $Log -Value ('{0} {1}' -f (Get-Date -Format 's'), $m) -Encoding UTF8
}

# 主进程：命令行里没有 --type=，也不是本项目自己用 Antigravity.exe 跑的脚本
function Test-MainProcess($p) {
  $p.CommandLine -and $p.CommandLine -notmatch '--type=|inject\.mjs|build\.js|check-fuse\.js'
}

$done = @{}
function Invoke-Inject($p) {
  $id = [int]$p.ProcessId
  if ($done.ContainsKey($id)) { return }
  $done[$id] = $true
  Start-Sleep -Milliseconds 1500
  if (-not (Get-Process -Id $id -ErrorAction SilentlyContinue)) { return }  # 例如把参数转交给已开窗口后就退出的第二个实例
  $r = Invoke-AgNode $p.ExecutablePath @((Join-Path $AgzDir 'inject.mjs'), "$id")
  Write-Log $r.Out
  foreach ($k in @($done.Keys)) { if (-not (Get-Process -Id $k -ErrorAction SilentlyContinue)) { $done.Remove($k) } }
}

$q = "SELECT * FROM __InstanceCreationEvent WITHIN 2 WHERE TargetInstance ISA 'Win32_Process' AND TargetInstance.Name = 'Antigravity.exe'"
Register-CimIndicationEvent -Query $q -SourceIdentifier agz | Out-Null
Write-Log 'agent started'

# 代理启动时已经开着的 Antigravity
Get-CimInstance Win32_Process -Filter "Name='Antigravity.exe'" | Where-Object { Test-MainProcess $_ } |
  ForEach-Object { Invoke-Inject $_ }

while ($true) {
  $ev = Wait-Event -SourceIdentifier agz
  Remove-Event -EventIdentifier $ev.EventIdentifier
  $t = $ev.SourceEventArgs.NewEvent.TargetInstance
  if (Test-MainProcess $t) { Invoke-Inject $t }
}
