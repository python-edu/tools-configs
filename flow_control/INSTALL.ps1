$ErrorActionPreference = 'Stop'
$files = @('config', 'themes/onedark-science.json', 'keys/flow.json', 'keys/helix.json', 'file_type/python.conf', 'file_type/json.conf', 'file_type/xml.conf')
foreach ($file in $files) {
    if (-not (Test-Path -LiteralPath (Join-Path $PSScriptRoot $file) -PathType Leaf)) {
        throw "Missing configuration file: $file"
    }
}
$editor = Get-Command flow.exe,flow.cmd -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if ($editor) {
    $bin = Split-Path -Parent $editor.Source
} else {
    $bin = (Read-Host 'Enter the absolute directory containing flow.exe').Trim('"')
    if (-not [IO.Path]::IsPathRooted($bin)) { throw 'An absolute directory is required.' }
}
$bin = (Resolve-Path -LiteralPath $bin).ProviderPath
$exe = Join-Path $bin 'flow.exe'
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { $exe = Join-Path $bin 'flow.cmd' }
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'Install Flow first.' }
& $exe --version
if ($LASTEXITCODE -ne 0) { throw 'Flow could not be started.' }

if ($env:FLOW_CONFIG_DIR) { $cfg = $env:FLOW_CONFIG_DIR }
elseif ($env:XDG_CONFIG_HOME) { $cfg = Join-Path $env:XDG_CONFIG_HOME 'flow' }
else { $cfg = Join-Path $env:APPDATA 'flow' }
New-Item -ItemType Directory -Force -Path $cfg | Out-Null
$backup = Join-Path $cfg ('science-backup-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $backup | Out-Null
foreach ($file in $files) {
    $target = Join-Path $cfg $file
    if (Test-Path -LiteralPath $target) {
        $saved = Join-Path $backup $file
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $saved) | Out-Null
        Copy-Item -LiteralPath $target -Destination $saved
    }
}
foreach ($file in $files) {
    $target = Join-Path $cfg $file
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
    if (Test-Path -LiteralPath $target) { Remove-Item -LiteralPath $target -Force }
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot $file) -Destination $target
}
$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
$machinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
$entries = @(("$userPath;$machinePath" -split ';') | ForEach-Object { [Environment]::ExpandEnvironmentVariables($_.Trim().Trim('"')).TrimEnd('\') })
if ($entries -notcontains $bin.TrimEnd('\')) {
    $newPath = if ($userPath) { "$bin;$userPath" } else { $bin }
    [Environment]::SetEnvironmentVariable('Path', $newPath, 'User')
}
[Environment]::SetEnvironmentVariable('EDITOR', 'flow', 'User')
Write-Output "Installation complete`nConfiguration: $cfg`nBackup: $backup`nClose and reopen the terminal application."
