# Packs the built game for a GitHub release: release/ArkanoidBabcia-<version>.zip
#   powershell -ExecutionPolicy Bypass -File tools\make_zip.ps1 -Version 1.1.0
# Only the files listed here go in. The photo folder in the zip is always empty: its real contents are never read.
param([Parameter(Mandatory = $true)][string]$Version)

$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$from = Join-Path $root 'release\ArkanoidBabcia'
$zip = Join-Path $root "release\ArkanoidBabcia-$Version.zip"
if (Test-Path (Join-Path $from 'gamemaster.txt')) { Write-Output 'ZIP FAILED: this is a Game Master build'; exit 1 }
# Installed games compare this number with the release, so a wrong one would update again and again.
if (-not (Select-String -Path (Join-Path $root 'project.godot') -SimpleMatch "config/version=`"$Version`"" -Quiet)) { Write-Output 'ZIP FAILED: project.godot has another config/version'; exit 1 }

Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
if (Test-Path $zip) { Remove-Item $zip }
$archive = [IO.Compression.ZipFile]::Open($zip, 'Create')
try {
	foreach ($name in 'ArkanoidBabcia.exe', 'tapeta.exe', 'CZYTAJ.txt', 'LICENCJE.txt') {
		[void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, (Join-Path $from $name), "ArkanoidBabcia/$name", 'Optimal')
	}
	[void]$archive.CreateEntry('ArkanoidBabcia/zdjecia/')
} finally {
	$archive.Dispose()
}
Write-Output "ZIP OK: $zip ($([math]::Round((Get-Item $zip).Length / 1MB)) MB)"
