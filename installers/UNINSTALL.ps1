# Remove only files and environment settings managed by Flow Edu.
$ErrorActionPreference = 'Stop'
$prefix = Join-Path $env:LOCALAPPDATA 'flow-edu'
$marker = Join-Path $prefix '.flow-edu-managed'
if (!(Test-Path -LiteralPath $marker -PathType Leaf)) { throw 'No recognized Flow Edu installation.' }
foreach ($path in @($prefix,$marker)) {
    if ((Get-Item -LiteralPath $path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Unexpected link: $path" }
}
if ((Get-Content -LiteralPath $marker -Raw).Trim() -ne 'Flow Edu user installation') { throw 'Unrecognized installation marker.' }
foreach ($name in @('flow.exe','flow.exe.bak','fe.cmd','THIRD-PARTY-NOTICES.txt','.flow-edu-environment.json')) {
    $path = Join-Path $prefix $name
    if (Test-Path -LiteralPath $path -PathType Leaf) {
        if ((Get-Item -LiteralPath $path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Unexpected link: $path" }
    }
}
# Use application-specific directories only, never arbitrary override paths.
$dataDirs = @()
foreach ($entry in @(@{ xdg='XDG_CONFIG_HOME'; home='.config' }, @{ xdg='XDG_CACHE_HOME'; home='.cache' }, @{ xdg='XDG_STATE_HOME'; home='.local/state' })) {
    $base = [Environment]::GetEnvironmentVariable($entry.xdg)
    if (!$base) {
        if ($env:HOME) { $base = Join-Path $env:HOME $entry.home } else { $base = $env:APPDATA }
    }
    if (!$base -or ![IO.Path]::IsPathRooted($base)) { throw 'Unsafe application data path.' }
    $dataDirs += Join-Path $base 'flow-edu'
}
foreach ($dir in $dataDirs) {
    if ((Test-Path -LiteralPath $dir) -and ((Get-Item -LiteralPath $dir -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw "Unexpected link: $dir" }
}
if ((Read-Host 'Remove Flow Edu, including all personal configuration and session data? [y/N]') -notmatch '^(y|yes)$') { Write-Host 'Cancelled.'; exit }
# Delete executable first: if running, stop before altering environment.
foreach ($name in @('flow.exe','flow.exe.bak','fe.cmd','THIRD-PARTY-NOTICES.txt')) {
    $path = Join-Path $prefix $name
    if (Test-Path -LiteralPath $path -PathType Leaf) { Remove-Item -LiteralPath $path -Force }
}
$key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $true)
if ($null -ne $key) {
    try {
        $raw = $key.GetValue('Path', $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
        if ($null -ne $raw) {
            $parts = @($raw -split ';' | Where-Object { [Environment]::ExpandEnvironmentVariables($_).TrimEnd('\') -ne $prefix.TrimEnd('\') })
            $newPath = $parts -join ';'
            if ($newPath -ne $raw) {
                # Preserve other entries, registry type, and Path itself (even when empty).
                $key.SetValue('Path', $newPath, $key.GetValueKind('Path'))
            }
        }
    } finally { $key.Dispose() }
}
if ([Environment]::GetEnvironmentVariable('EDITOR','User') -in @('fe','flow')) {
    [Environment]::SetEnvironmentVariable('EDITOR',$null,'User')
}
foreach ($dir in @($dataDirs + $prefix | Select-Object -Unique)) {
    if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
}
Write-Host 'Uninstallation complete. Downloads preserved. Open a new terminal; sign out and back in if Path is still cached.'
