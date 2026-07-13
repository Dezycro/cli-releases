$ErrorActionPreference = 'Stop'

$arch = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'amd64' }
$release = Invoke-RestMethod 'https://api.github.com/repos/Dezycro/cli-releases/releases/latest'
$asset = $release.assets | Where-Object { $_.name -like "dezycro_*_windows_$arch.zip" } | Select-Object -First 1
if (-not $asset) { throw "no windows/$arch asset in $($release.tag_name)" }

$dest = Join-Path $env:LOCALAPPDATA 'Dezycro'
$zip = Join-Path $env:TEMP $asset.name
Invoke-WebRequest $asset.browser_download_url -OutFile $zip
if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
Expand-Archive $zip $dest
Remove-Item $zip

$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
if ($userPath -notlike "*$dest*") {
    [Environment]::SetEnvironmentVariable('Path', "$userPath;$dest", 'User')
    Write-Host "Added $dest to your user PATH (restart your terminal)."
}

Write-Host "dezycro $($release.tag_name) installed to $dest"
Write-Host "Next: 'dezycro install' to register the Claude Code integration, then 'dezycro setup'."
Write-Host "Use is subject to the EULA ($dest\LICENSE; also 'dezycro license')."
