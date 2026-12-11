# Fetches the FFmpeg that ships inside the Microsoft Store package into
# vendor\ffmpeg\<arch> (not in git). LGPL build only (no x264/x265, no GPL
# parts), as DLLs, from BtbN/FFmpeg-Builds, the Windows builds ffmpeg.org
# links to. Pinned to one release and checked by SHA-256, so the source we
# publish (FFmpeg commit below) always matches what is shipped.
#
# FFmpeg n9.1-34-g0cad0744d7, release autobuild-2026-12-11-12-45.
# Source: https://github.com/FFmpeg/FFmpeg/tree/0cad0744d7
# Build scripts: https://github.com/BtbN/FFmpeg-Builds (that release's tag)

$ErrorActionPreference = "Stop"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$Root = Split-Path -Parent $ScriptDir
$Tag = "autobuild-2026-12-11-12-45"
$Builds = @{
  "x64"   = @{ Name = "ffmpeg-n9.1-34-g0cad0744d7-win64-lgpl-shared-9.1";   Sha = "95f690395357076a306699f5b13fd20fb0323a74bc0ba7a2d453be481a215a98" }
  "arm64" = @{ Name = "ffmpeg-n9.1-34-g0cad0744d7-winarm64-lgpl-shared-9.1"; Sha = "b24e69da8b1d24d01653dc7cd1fe70490e753c5f84072d2c0de627c28eea2538" }
}
# Only what the app runs: ffmpeg, ffprobe and the libraries they load.
$Keep = @("ffmpeg.exe", "ffprobe.exe", "*.dll")

foreach ($arch in $Builds.Keys) {
  $b = $Builds[$arch]
  $dest = Join-Path $Root "vendor\ffmpeg\$arch"
  if (Test-Path (Join-Path $dest "ffmpeg.exe")) { Write-Host "$arch already there"; continue }
  $tmp = Join-Path $env:TEMP "nr-ffmpeg-$arch"
  if (Test-Path $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
  New-Item -ItemType Directory -Force -Path $tmp | Out-Null
  $zip = Join-Path $tmp "$($b.Name).zip"
  Invoke-WebRequest -Uri "https://github.com/BtbN/FFmpeg-Builds/releases/download/$Tag/$($b.Name).zip" -OutFile $zip
  $sha = (Get-FileHash -Algorithm SHA256 -LiteralPath $zip).Hash.ToLower()
  if ($sha -ne $b.Sha) { throw "$arch download does not match: $sha" }
  Expand-Archive -LiteralPath $zip -DestinationPath $tmp -Force
  $bin = Join-Path $tmp "$($b.Name)\bin"
  New-Item -ItemType Directory -Force -Path $dest | Out-Null
  foreach ($k in $Keep) { Copy-Item -Path (Join-Path $bin $k) -Destination $dest -Force }
  Copy-Item -LiteralPath (Join-Path $tmp "$($b.Name)\LICENSE.txt") -Destination (Join-Path $dest "LICENSE.txt") -Force
  Remove-Item -LiteralPath $tmp -Recurse -Force
  Write-Host "$arch ready in $dest"
}
