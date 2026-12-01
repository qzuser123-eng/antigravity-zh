# antigravity-zh Windows 公共函数（由其他脚本引用）
$AgzDir = Join-Path $env:USERPROFILE '.antigravity-zh'
$AgzStartup = Join-Path ([Environment]::GetFolderPath('Startup')) 'antigravity-zh.lnk'   # 旧版本用的启动项
$AgzRunKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$AgzRunName = 'antigravity-zh'

function Find-Antigravity {
  $c = @()
  $c += Get-CimInstance Win32_Process -Filter "Name='Antigravity.exe'" -ErrorAction SilentlyContinue |
        ForEach-Object { $_.ExecutablePath }
  $c += Join-Path $env:LOCALAPPDATA 'Programs\Antigravity\Antigravity.exe'
  $c += Join-Path $env:ProgramFiles 'Antigravity\Antigravity.exe'
  $keys = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
          'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
          'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
  $c += Get-ItemProperty $keys -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName -match '^Antigravity' -and $_.InstallLocation } |
        ForEach-Object { Join-Path $_.InstallLocation 'Antigravity.exe' }
  foreach ($p in $c) { if ($p -and (Test-Path -LiteralPath $p)) { return $p } }
  return $null
}

# 用 Antigravity 自带的 Node 运行脚本（ELECTRON_RUN_AS_NODE），返回 @{Code; Out}
function Invoke-AgNode([string]$Exe, [string[]]$NodeArgs) {
  $o = [IO.Path]::GetTempFileName(); $e = [IO.Path]::GetTempFileName()
  $old = $env:ELECTRON_RUN_AS_NODE
  $env:ELECTRON_RUN_AS_NODE = '1'
  try {
    $quoted = $NodeArgs | ForEach-Object { '"' + $_ + '"' }
    $p = Start-Process -FilePath $Exe -ArgumentList $quoted -WindowStyle Hidden -Wait -PassThru `
         -RedirectStandardOutput $o -RedirectStandardError $e
    $out = ((Get-Content -LiteralPath $o -Encoding UTF8 -Raw) + (Get-Content -LiteralPath $e -Encoding UTF8 -Raw)).Trim()
    return @{ Code = $p.ExitCode; Out = $out }
  } finally {
    $env:ELECTRON_RUN_AS_NODE = $old
    Remove-Item -LiteralPath $o, $e -ErrorAction SilentlyContinue
  }
}

function Stop-AgzAgent {
  Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -like '*\.antigravity-zh\agent.ps1*' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
}
