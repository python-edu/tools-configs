$ErrorActionPreference = 'Stop'
$files = @('settings.json', 'bindings.json', 'colorschemes/onedark-science.micro', 'syntax/python3.yaml')
foreach ($file in $files) {
    if (-not (Test-Path -LiteralPath (Join-Path $PSScriptRoot $file) -PathType Leaf)) {
        throw "Missing configuration file: $file"
    }
}
$editor = Get-Command micro.exe,micro.cmd -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if ($editor) {
    $bin = Split-Path -Parent $editor.Source
} else {
    $bin = (Read-Host 'Enter the absolute directory containing micro.exe').Trim('"')
    if (-not [IO.Path]::IsPathRooted($bin)) { throw 'An absolute directory is required.' }
}
$bin = (Resolve-Path -LiteralPath $bin).ProviderPath
$exe = Join-Path $bin 'micro.exe'
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { $exe = Join-Path $bin 'micro.cmd' }
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'Install Micro first.' }
& $exe -version
if ($LASTEXITCODE -ne 0) { throw 'Micro could not be started.' }

if ($env:MICRO_CONFIG_HOME) { $cfg = $env:MICRO_CONFIG_HOME }
elseif ($env:XDG_CONFIG_HOME) { $cfg = Join-Path $env:XDG_CONFIG_HOME 'micro' }
else { $cfg = Join-Path $HOME '.config\micro' }
# Keep the original Windows policy: LSP installed but disabled by default.
$pluginTarget = Join-Path $cfg 'plug\lsp'
if (-not (Test-Path -LiteralPath (Join-Path $pluginTarget 'main.lua') -PathType Leaf)) {
    if (Test-Path -LiteralPath $pluginTarget) { throw 'Existing incomplete LSP plugin; move it aside and rerun.' }
    $work = Join-Path ([IO.Path]::GetTempPath()) ('micro-config-' + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $work | Out-Null
    try {
        $archive = Join-Path $work 'lsp.zip'
        Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/AndCake/micro-plugin-lsp/archive/refs/tags/v0.6.2.zip' -OutFile $archive
        Expand-Archive -LiteralPath $archive -DestinationPath $work
        $plugin = Join-Path $work 'micro-plugin-lsp-0.6.2'
        if (-not (Test-Path (Join-Path $plugin 'main.lua')) -or -not (Test-Path (Join-Path $plugin 'LICENSE'))) { throw 'Invalid LSP plugin archive.' }
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $pluginTarget) | Out-Null
        Copy-Item -LiteralPath $plugin -Destination $pluginTarget -Recurse
    } finally { Remove-Item -LiteralPath $work -Recurse -Force }
}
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
[Environment]::SetEnvironmentVariable('EDITOR', 'micro', 'User')
Write-Output "Installation complete`nConfiguration: $cfg`nBackup: $backup`nClose and reopen the terminal application."
