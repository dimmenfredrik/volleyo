# Opens Volleyo in the Godot editor, maximized on the same screen as the Claude app.
# If the editor is already open, it is only moved there. Without Claude: the main screen.
# -Game opens the game itself in a window instead.
param([switch]$Game)
$godot = "$env:USERPROFILE\Godot\Godot_v4.8-stable_win64.exe"
$project = Join-Path (Split-Path $PSScriptRoot) 'eleven-godot'
Add-Type -AssemblyName System.Windows.Forms
Add-Type @"
using System; using System.Runtime.InteropServices;
public class Win {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int how);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int w, int t, uint flags);
}
"@
[void][Win]::SetProcessDPIAware()
$claude = Get-Process claude -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$screen = if ($claude) { [System.Windows.Forms.Screen]::FromHandle($claude.MainWindowHandle) } else { [System.Windows.Forms.Screen]::PrimaryScreen }
$a = $screen.WorkingArea
$w = [Math]::Min(1280, $a.Width); $h = [Math]::Min(720, $a.Height)
$x = $a.X + [int](($a.Width - $w) / 2); $y = $a.Y + [int](($a.Height - $h) / 2)
if ($Game) {
  Start-Process $godot -ArgumentList '--path', "`"$project`"", '--position', "$x,$y"
  return
}
function Find-Editor {
  Get-Process 'Godot_v4*' -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -like '*Volleyo Eleven - Godot Engine*' } | Select-Object -First 1
}
$editor = Find-Editor
if (-not $editor) {
  Start-Process $godot -ArgumentList '--editor', '--path', "`"$project`"", '--position', "$x,$y"
  for ($i = 0; $i -lt 120 -and -not $editor; $i++) { Start-Sleep -Milliseconds 500; $editor = Find-Editor }
}
if ($editor) {
  $win = $editor.MainWindowHandle
  [void][Win]::ShowWindow($win, 9)                                        # restore, or it cannot be moved
  [void][Win]::SetWindowPos($win, [IntPtr]::Zero, $x, $y, $w, $h, 0x14)
  [void][Win]::ShowWindow($win, 3)                                        # maximize
  [void][Win]::SetForegroundWindow($win)
}
