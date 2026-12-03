param([switch]$PrepareOnly)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$settings = Get-Content (Join-Path $PSScriptRoot 'version.json') -Raw | ConvertFrom-Json
if ($settings.repository -cne 'HansCheek/chat-macro') { throw 'Unexpected repository.' }
Push-Location $root
try {
    if ((git branch --show-current) -cne 'beta') { throw 'Use the beta branch only.' }
    & (Join-Path $PSScriptRoot 'build.ps1')
    $channel = Join-Path $root 'beta-channel'
    [void][IO.Directory]::CreateDirectory($channel)
    foreach ($file in 'ChatMacro-Beta.exe', 'update.json', 'SHA256.txt') {
        Copy-Item -LiteralPath (Join-Path (Join-Path $root 'dist') $file) -Destination $channel -Force
    }
    if (-not $PrepareOnly) {
        Write-Host 'Review, commit all related changes together and push only the beta branch.'
    }
} finally { Pop-Location }
