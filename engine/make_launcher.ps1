# Creates "Uncertainty Cut.lnk" in the project root: double-click to play the game.
# Re-run after moving the project or Godot: powershell -ExecutionPolicy Bypass -File engine/make_launcher.ps1
$root = Split-Path -Parent $PSScriptRoot
$cfg = Get-Content (Join-Path $root "engine/config.json") -Raw | ConvertFrom-Json
$game = Join-Path $root "game"
$shell = New-Object -ComObject WScript.Shell
$lnk = $shell.CreateShortcut((Join-Path $root "Uncertainty Cut.lnk"))
$lnk.TargetPath = $cfg.godot_gui
$lnk.Arguments = "--path `"$game`""
$lnk.WorkingDirectory = $game
$lnk.IconLocation = (Join-Path $game "icon_v2.ico") + ",0"
$lnk.Description = "Play Uncertainty Cut"
$lnk.Save()
Write-Output "launcher written: $(Join-Path $root 'Uncertainty Cut.lnk')"
