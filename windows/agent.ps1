# antigravity-zh 后台代理（Windows）
# 每 2 秒看一眼有没有新的 Antigravity 主进程；等它的窗口出现后注入汉化，失败会重试。
# 不会启动、重启或关闭 Antigravity。
$ErrorActionPreference = 'Continue'
. (Join-Path $PSScriptRoot 'common.ps1')
$Log = Join-Path $AgzDir 'agent.log'

$mutex = New-Object System.Threading.Mutex($false, 'Local\antigravity-zh-agent')
if (-not $mutex.WaitOne(0)) { exit 0 }   # 已有一个代理在运行

function Write-Log([string]$m) {
  try { Add-Content -LiteralPath $Log -Value ('{0} {1}' -f (Get-Date -Format 's'), $m) -Encoding UTF8 } catch {}
}

# 主进程：命令行里没有 --type=，也不是本项目自己用 Antigravity.exe 跑的脚本
function Get-MainProcesses {
  Get-CimInstance Win32_Process -Filter "Name='Antigravity.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.ExecutablePath -and $_.CommandLine -and
                   $_.CommandLine -notmatch '--type=|inject\.mjs|build\.js|check-fuse\.js' }
}

function Invoke-Inject($p) {
  $id = [int]$p.ProcessId
  # 等主窗口出现（Antigravity 初始化完成），最多 90 秒
  for ($i = 0; $i -lt 180; $i++) {
    $gp = Get-Process -Id $id -ErrorAction SilentlyContinue
    if (-not $gp) { return }                       # 例如把参数转交给已开窗口后就退出的第二个实例
    if ($gp.MainWindowHandle -ne [IntPtr]::Zero) { break }
    Start-Sleep -Milliseconds 500
  }
  Start-Sleep -Milliseconds 1500
  foreach ($try in 1..4) {
    if (-not (Get-Process -Id $id -ErrorAction SilentlyContinue)) { return }
    $r = Invoke-AgNode $p.ExecutablePath @((Join-Path $AgzDir 'inject.mjs'), "$id")
    Write-Log ("[try $try] " + $r.Out)
    if ($r.Code -eq 0) { return }
    Start-Sleep -Seconds (3 * $try)
  }
}

Write-Log 'agent started'
$seen = @{}   # 已经看过的 Antigravity 进程（含子进程），避免重复检查
while ($true) {
  try {
    $procs = @(Get-Process -Name Antigravity -ErrorAction SilentlyContinue)
    $ids = @{}; foreach ($x in $procs) { $ids[$x.Id] = $true }
    foreach ($k in @($seen.Keys)) { if (-not $ids.ContainsKey($k)) { $seen.Remove($k) } }
    if (@($procs | Where-Object { -not $seen.ContainsKey($_.Id) }).Count) {
      $mains = @(Get-MainProcesses | Where-Object { -not $seen.ContainsKey([int]$_.ProcessId) })
      foreach ($x in $procs) { $seen[$x.Id] = $true }
      foreach ($m in $mains) { Invoke-Inject $m }
    }
  } catch {
    Write-Log ('error: ' + $_.Exception.Message)
  }
  Start-Sleep -Seconds 2
}
