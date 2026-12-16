# Flow Edu user installer (Windows PowerShell 5.1+)
$ErrorActionPreference = 'Stop'
$source = Join-Path $PSScriptRoot 'flow.exe'
$prefix = Join-Path $env:LOCALAPPDATA 'flow-edu'
$marker = Join-Path $prefix '.flow-edu-managed'
$target = Join-Path $prefix 'flow.exe'
$launcher = Join-Path $prefix 'fe.cmd'
if (!(Test-Path -LiteralPath $source -PathType Leaf)) { throw 'Missing flow.exe next to installer.' }
if ((Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash -ne '@SHA256@') { throw 'Executable checksum mismatch.' }
if (Test-Path -LiteralPath $prefix) {
    if ((Get-Item -LiteralPath $prefix -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Unexpected installation directory link.' }
    if (!(Test-Path -LiteralPath $marker -PathType Leaf)) { throw "Unrecognized installation: $prefix" }
}
foreach ($name in @('flow','fe')) {
    foreach ($command in @(Get-Command $name -All -ErrorAction SilentlyContinue)) {
        if ($command.CommandType -ne 'Application' -or ($command.Path -ne $target -and $command.Path -ne $launcher)) { throw "Existing command: $name ($($command.Source))" }
    }
}
& $source --version
if ($LASTEXITCODE -ne 0) { throw 'Executable validation failed.' }
New-Item -ItemType Directory -Path $prefix -Force | Out-Null
foreach ($file in @($target,$launcher,$marker)) {
    if ((Test-Path -LiteralPath $file) -and ((Get-Item -LiteralPath $file -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw "Unexpected file link: $file" }
}
$temp = Join-Path $prefix ('.flow-' + [guid]::NewGuid().ToString() + '.exe')
try {
    Copy-Item -LiteralPath $source -Destination $temp
    if (Test-Path -LiteralPath $target) { [IO.File]::Replace($temp,$target,"$target.bak") } else { [IO.File]::Move($temp,$target) }
} finally { if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force } }
@('@echo off','"%~dp0flow.exe" %*') | Set-Content -LiteralPath $launcher -Encoding Ascii
'Flow Edu user installation' | Set-Content -LiteralPath $marker -Encoding Ascii
$userPath = [Environment]::GetEnvironmentVariable('Path','User')
if (@($userPath -split ';' | ForEach-Object { $_.TrimEnd('\') }) -notcontains $prefix.TrimEnd('\')) {
    [Environment]::SetEnvironmentVariable('Path', (($userPath,$prefix | Where-Object { $_ }) -join ';'),'User')
}
[Environment]::SetEnvironmentVariable('EDITOR','fe','User')
$notices = (Get-Content -LiteralPath $PSCommandPath -Raw) -split '(?m)^# BEGIN FLOW EDU NOTICES\r?$', 2
if ($notices.Count -ne 2) { throw 'Missing embedded notices.' }
($notices[1] -replace '(?m)^# ', '') | Set-Content -LiteralPath (Join-Path $prefix 'THIRD-PARTY-NOTICES.txt') -Encoding UTF8
Write-Host 'Installation complete. Close and reopen your terminal and run: fe --version'
