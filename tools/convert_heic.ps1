# Converts iPhone HEIC photos to JPG next to the originals. The originals are kept.
#   powershell -ExecutionPolicy Bypass -File tools\convert_heic.ps1 -Folder "C:\path\to\photos"
# Uses the picture codecs of Windows. If they are missing, install the free "HEIF Image
# Extensions" and "HEVC Video Extensions" from the Microsoft Store.
param([Parameter(Mandatory = $true)][string]$Folder, [int]$Quality = 92)

Add-Type -AssemblyName PresentationCore, WindowsBase
if (-not (Test-Path -LiteralPath $Folder -PathType Container)) { Write-Output "Folder not found: $Folder"; exit 1 }

$done = 0; $skipped = 0; $failed = 0
foreach ($file in Get-ChildItem -LiteralPath $Folder -File | Where-Object { $_.Extension -match '^\.hei[cf]$' }) {
	$target = [IO.Path]::ChangeExtension($file.FullName, '.jpg')
	if (Test-Path -LiteralPath $target) { Write-Output "Skipped, JPG exists: $($file.Name)"; $skipped++; continue }
	$in = $null; $out = $null
	try {
		$in = [IO.File]::OpenRead($file.FullName)
		$decoder = [Windows.Media.Imaging.BitmapDecoder]::Create($in, 'PreservePixelFormat', 'OnLoad')
		# The codec already turns the picture upright. Metadata is not copied, so nothing rotates it twice.
		$frame = [Windows.Media.Imaging.BitmapFrame]::Create([Windows.Media.Imaging.BitmapSource]$decoder.Frames[0], $null, $null, $null)
		$encoder = New-Object Windows.Media.Imaging.JpegBitmapEncoder
		$encoder.QualityLevel = $Quality
		$encoder.Frames.Add($frame)
		$out = [IO.File]::Create($target)
		$encoder.Save($out)
		Write-Output "Converted: $($file.Name) ($($frame.PixelWidth)x$($frame.PixelHeight))"
		$done++
	} catch {
		$failed++
		Write-Output "FAILED: $($file.Name): $($_.Exception.Message)"
		if ($out) { $out.Dispose(); $out = $null; Remove-Item -LiteralPath $target }
	} finally {
		if ($in) { $in.Dispose() }
		if ($out) { $out.Dispose() }
	}
}
Write-Output "Converted: $done, skipped: $skipped, failed: $failed"
if ($failed) { exit 1 }
