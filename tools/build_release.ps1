# Builds release/ArkanoidBabcia. Run from anywhere:
#   powershell -ExecutionPolicy Bypass -File tools\build_release.ps1 [-GameMaster]
# -GameMaster adds gamemaster.txt, which enables the F1 panel. Leave it out for the gift.
# The photo folder is only created when missing. Its contents are never read or changed.
param(
	[switch]$GameMaster,
	[string]$Godot = 'C:\Apps\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64_console.exe'
)

$root = Split-Path $PSScriptRoot -Parent
$out = Join-Path $root 'release\ArkanoidBabcia'
$exe = Join-Path $out 'ArkanoidBabcia.exe'
$marker = Join-Path $out 'gamemaster.txt'

New-Item -ItemType Directory -Force $out | Out-Null
New-Item -ItemType File -Force (Join-Path $root 'release\.gdignore') | Out-Null
$photos = Join-Path $out 'zdjecia'
if (-not (Test-Path $photos)) { New-Item -ItemType Directory $photos | Out-Null }

$compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
& $compiler /nologo /target:winexe /optimize /reference:System.Drawing.dll "/out:$(Join-Path $out 'tapeta.exe')" (Join-Path $PSScriptRoot 'tapeta.cs')
if ($LASTEXITCODE -ne 0) { Write-Output 'BUILD FAILED: wallpaper helper'; exit 1 }

$started = Get-Date
& $Godot --headless --path $root --export-release 'Windows' $exe
$code = $LASTEXITCODE
if ($code -ne 0 -or -not (Test-Path $exe) -or (Get-Item $exe).LastWriteTime -lt $started) {
	Write-Output "BUILD FAILED (exit $code)"
	exit 1
}

if ($GameMaster) {
	Set-Content $marker 'Game Master mode is on (F1). Delete this file before giving the game away.' -Encoding ascii
} elseif (Test-Path $marker) {
	Remove-Item $marker
}
Write-Output "BUILD OK: $exe ($([math]::Round((Get-Item $exe).Length / 1MB)) MB), Game Master: $GameMaster"
