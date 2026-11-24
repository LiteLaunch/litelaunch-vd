# Downloads ffmpeg (BtbN's GPL "shared" Windows build from GitHub, ~86 MB) into -Dir\ffmpeg, where
# vd.py looks for it. Run hidden by vd.rs. While it works, -Dir\ffmpeg.downloading exists; a failure
# leaves its message in -Dir\ffmpeg.error. The archive is kept between attempts and resumed, so a slow
# or interrupted download doesn't start over. ASCII only: Windows PowerShell 5.1 reads BOM-less
# scripts as ANSI.
param(
    [Parameter(Mandatory)][string]$Dir,
    [string]$Url = 'https://github.com/BtbN/FFmpeg-Builds/releases/download/latest/ffmpeg-master-latest-win64-gpl-shared.zip'
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$marker = Join-Path $Dir 'ffmpeg.downloading'
$errorFile = Join-Path $Dir 'ffmpeg.error'
$zip = Join-Path $Dir 'ffmpeg-download.zip'
$tmp = Join-Path $env:TEMP "litelaunch-ffmpeg-$PID"
try {
    New-Item -ItemType Directory -Force $Dir, $tmp | Out-Null
    Set-Content $marker $PID
    Remove-Item $errorFile -ErrorAction SilentlyContinue
    curl.exe -sSfL --retry 3 -C - -o $zip $Url
    # 33: the server can't resume (or the file is already whole): start over once.
    if ($LASTEXITCODE -eq 33) { Remove-Item $zip -ErrorAction SilentlyContinue; curl.exe -sSfL --retry 3 -o $zip $Url }
    if ($LASTEXITCODE) { throw "download failed (curl $LASTEXITCODE)" }
    # The bin folder only: ffmpeg.exe, ffprobe.exe and the libraries they need.
    tar.exe -xf $zip -C $tmp --strip-components 2 '*/bin/*'
    if ($LASTEXITCODE -or -not (Test-Path (Join-Path $tmp 'ffmpeg.exe'))) {
        Remove-Item $zip -ErrorAction SilentlyContinue
        throw 'ffmpeg.exe not found in the archive'
    }
    Remove-Item (Join-Path $tmp 'ffplay.exe') -ErrorAction SilentlyContinue
    $target = Join-Path $Dir 'ffmpeg'
    if (Test-Path $target) { Remove-Item $target -Recurse -Force }
    Move-Item $tmp $target
    Remove-Item $zip -ErrorAction SilentlyContinue
} catch {
    [IO.File]::WriteAllText($errorFile, "$_")
} finally {
    Remove-Item $marker -ErrorAction SilentlyContinue
    Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
