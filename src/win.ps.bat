@rem win: windows: list, activate, min, max, close, topmost, wait, keys. nkcmd package, PowerShell build, ABI 1..1
@rem nkcmd-features: list action wait sendkeys
@if not defined NKCMD_VER (@echo win - part of nkcmd. Install it with: nkcmd pm add win, then: nkcmd win --help>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -1&@goto :eof)
@set /a ".win.bad=((NKCMD_VER-1)|(1-NKCMD_VER))>>31"
@if not "%.win.bad%" == "0" (@set ".win.bad="&@echo win: needs nkcmd ABI 1, this nkcmd has ABI %NKCMD_VER%>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -5&@goto :eof)
@set ".win.bad="&@set "NK_SELF=%~f0"&@set NK_ARGS=%*
@"%WinDir%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:NK_SELF);iex $t.Substring($t.IndexOf('#PS'+'-BEGIN'))"
@rem the main script is a .cmd, so "set" clears the errorlevel even in this .bat: give it back in the same line
@set "NK_SELF="&@set "NK_ARGS="&@"%WinDir%\System32\cmd.exe" /D /C exit /b %ERRORLEVEL%
@goto :eof
#PS-BEGIN
$ErrorActionPreference = 'Stop'
$PKG = 'win'
function Say([string]$s) { [Console]::Out.WriteLine($s) }
function Fail([string]$s) { [Console]::Error.WriteLine("${PKG}: $s"); exit -1 }
$argv = @(); foreach ($m in [regex]::Matches([string]$env:NK_ARGS, '"([^"]*)"|(\S+)')) { if ($m.Groups[1].Success) { $argv += $m.Groups[1].Value } else { $argv += $m.Groups[2].Value } }
$a = @($argv | Select-Object -Skip 1)
function Use-Native([string]$code, [string]$type) {
  if ($type -as [type]) { return }
  $dir = Join-Path $env:LOCALAPPDATA 'nkcmd.cli\native'
  $sha = [BitConverter]::ToString([Security.Cryptography.SHA1]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($code))).Replace('-', '').Substring(0, 16)
  $dll = Join-Path $dir "$PKG-$sha.dll"
  if (-not (Test-Path $dll)) {
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory $dir | Out-Null }
    $tmp = "$dll.$PID.tmp"
    Add-Type -TypeDefinition $code -OutputAssembly $tmp -OutputType Library
    try { Move-Item $tmp $dll -Force } catch { $dll = $tmp }
  }
  if (-not ($type -as [type])) { Add-Type -Path $dll }
}
function Help {
  Say 'win - windows: list, activate, min, max, close, topmost, wait, keys'
  Say '  win [title text]                  <hwnd> <pid> <title> of main windows; errorlevel = count'
  Say '  win <hwnd|pid|title...> <action>  <hwnd> OK|FAIL <ACTION>; errorlevel = failures'
  Say '      actions: activate min max restore hide show close top untop'
  Say '  win wait <title text> [--timeout <sec>]   the matching windows once one appears; errorlevel = count (0 = timeout)'
  Say '  win sendkeys <keys>               keys to the active window, WScript SendKeys syntax: OK SENDKEYS'
  Say '  a number is a window handle or a pid; text matches a part of the title, in any case'
}
$rest = @(); $timeout = -1
for ($i = 0; $i -lt $a.Count; $i++) {
  $x = $a[$i]
  if ($x -eq '--help' -or $x -eq '-h' -or $x -eq '/?' -or $x -eq '-?') { Help; exit 0 }
  if ($x -eq '--timeout') { if ($i + 1 -ge $a.Count -or $a[$i + 1] -notmatch '^\d+$') { Fail '--timeout needs seconds' }; $i++; $timeout = [int]$a[$i]; continue }
  if ($x.StartsWith('--')) { Fail "unknown option $x" }
  $rest += $x
}
function Windows { @(Get-Process | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero } | Sort-Object Id | ForEach-Object { New-Object PSObject -Property @{ Hwnd = [int64]$_.MainWindowHandle; Id = $_.Id; Title = $_.MainWindowTitle } }) }
function Show($w) { Say ('{0} {1} {2}' -f $w.Hwnd, $w.Id, $w.Title) }
function Find($t) { $all = Windows; if ($t -match '^\d+$') { @($all | Where-Object { $_.Hwnd -eq [int64]$t -or $_.Id -eq [int]$t }) } else { @($all | Where-Object { $_.Title.ToLower().Contains($t.ToLower()) }) } }
$ACT = @{ activate = 1; min = 1; max = 1; restore = 1; hide = 1; show = 1; close = 1; top = 1; untop = 1 }
if ($rest.Count -ge 1 -and $rest[0].ToLower() -eq 'sendkeys') {
  if ($rest.Count -lt 2) { Fail 'sendkeys needs keys' }
  (New-Object -ComObject WScript.Shell).SendKeys(($rest | Select-Object -Skip 1) -join ' '); Say 'OK SENDKEYS'; exit 0
}
if ($rest.Count -ge 1 -and $rest[0].ToLower() -eq 'wait') {
  if ($rest.Count -lt 2) { Fail 'wait needs a title text' }
  $end = $null; if ($timeout -ge 0) { $end = (Get-Date).AddSeconds($timeout) }
  while ($true) {
    $f = @(Find $rest[1]); if ($f.Count) { foreach ($w in $f) { Show $w }; exit $f.Count }
    if ($end -and (Get-Date) -gt $end) { exit 0 }
    Start-Sleep -Milliseconds 250
  }
}
if ($rest.Count -ge 2 -and $ACT.ContainsKey($rest[-1].ToLower())) {
  $act = $rest[-1].ToLower(); $V = $act.ToUpper(); $targets = $rest[0..($rest.Count - 2)]
  Use-Native @'
using System; using System.Runtime.InteropServices;
public static class NkWin {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint f);
}
'@ 'NkWin'
  $fails = 0
  foreach ($t in $targets) {
    $f = @(Find $t)
    if (-not $f.Count) { Say "$t FAIL $V NOTFOUND"; $fails++; continue }
    foreach ($w in $f) {
      $h = [IntPtr]$w.Hwnd
      switch ($act) {
        'activate' { if ([NkWin]::IsIconic($h)) { [void][NkWin]::ShowWindow($h, 9) }; $ok = [NkWin]::SetForegroundWindow($h) }
        'min' { [void][NkWin]::ShowWindow($h, 6); $ok = $true }
        'max' { [void][NkWin]::ShowWindow($h, 3); $ok = $true }
        'restore' { [void][NkWin]::ShowWindow($h, 9); $ok = $true }
        'hide' { [void][NkWin]::ShowWindow($h, 0); $ok = $true }
        'show' { [void][NkWin]::ShowWindow($h, 5); $ok = $true }
        'close' { $ok = [NkWin]::PostMessage($h, 0x10, [IntPtr]::Zero, [IntPtr]::Zero) }
        'top' { $ok = [NkWin]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 3) }
        'untop' { $ok = [NkWin]::SetWindowPos($h, [IntPtr](-2), 0, 0, 0, 0, 3) }
      }
      if ($ok) { Say "$($w.Hwnd) OK $V" } else { Say "$($w.Hwnd) FAIL $V DENIED"; $fails++ }
    }
  }
  exit $fails
}
if ($rest.Count -gt 1) { Fail "unknown action $($rest[-1])" }
$list = @(Windows); if ($rest.Count) { $list = @(Find $rest[0]) }
foreach ($w in $list) { Show $w }
exit $list.Count
