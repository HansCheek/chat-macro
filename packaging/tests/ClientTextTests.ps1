$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$testDirectory = Join-Path ([IO.Path]::GetTempPath()) ('ChatMacro-ClientText-' + [Guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($testDirectory)
$settingsPath = Join-Path $testDirectory 'client-text.json'
$source = [IO.File]::ReadAllText((Join-Path $root 'macro.ps1'))
$source = $source.Replace('$PSScriptRoot', "'" + $root.Replace("'", "''") + "'")
$source = $source.Replace("Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'ChatMacro\client-text.json'", "'" + $settingsPath.Replace("'", "''") + "'")
# Run the real controls and TextChanged handlers without hotkeys, macro ticks or game input.
$shownStart = $source.IndexOf('$form.Add_Shown({')
$closingStart = $source.IndexOf('$form.Add_FormClosing({', $shownStart)
$source = $source.Remove($shownStart, $closingStart - $shownStart)
function Invoke-Case([string]$name, [string]$body) {
    $testSource = $source.Replace('[System.Windows.Forms.Application]::Run($form)', $body)
    $testSource = '$ErrorActionPreference = ''Stop'';' + $testSource
    # Full source exceeds Windows command-line limits; use an isolated script file.
    $scriptPath = Join-Path $testDirectory 'case.ps1'
    [IO.File]::WriteAllText($scriptPath, $testSource, (New-Object Text.UTF8Encoding($true)))
    & powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File $scriptPath
    if ($LASTEXITCODE -ne 0) { throw "Failed: $name" }
    Write-Output "PASS: $name"
}
try {
    Invoke-Case 'first launch defaults' @'
if (($clientInputs.Text -join '|') -cne '1|2|3') { throw 'Wrong defaults' }
'@
    Invoke-Case 'save on edit with Unicode and empty text' @'
$clientInputs[0].Text = '한글 채팅 😀 "따옴표" \\ 테스트'
$clientInputs[1].Text = ''
$clientInputs[2].Text = '  앞뒤 공백  '
$saved = [IO.File]::ReadAllText($script:clientTextPath) | ConvertFrom-Json
for ($i=0; $i -lt 3; $i++) {
    if ($saved.clientText[$i] -cne $clientInputs[$i].Text) { throw ('Edit was not saved: ' + $i + ' JSON=' + ([IO.File]::ReadAllText($script:clientTextPath)) + ' STATUS=' + $status.Text) }
}
if (@(Get-ChildItem ([IO.Path]::GetDirectoryName($script:clientTextPath)) -Filter '*.tmp').Count) { throw 'Temporary file left over' }
'@
    Invoke-Case 'new process restores exact values and safe defaults' @'
if ($clientInputs[0].Text -cne '한글 채팅 😀 "따옴표" \\ 테스트' -or $clientInputs[1].Text -cne '' -or $clientInputs[2].Text -cne '  앞뒤 공백  ') { throw 'Restart lost text' }
if ($interval.Value -ne 600 -or $stopMinutes.Value -ne 240 -or $autoStop.Checked -or $shutdownOption.Checked) { throw 'Unrelated defaults changed' }
'@
    Invoke-Case 'closing flushes text before disposing controls' @'
$form.Opacity = 0
$form.Show()
$clientInputs[2].Text = '닫을 때 저장'
[IO.File]::Delete($script:clientTextPath)
$form.Close()
if (([IO.File]::ReadAllText($script:clientTextPath) | ConvertFrom-Json).clientText[2] -cne '닫을 때 저장') { throw 'Close did not save' }
'@
    [IO.File]::WriteAllText($settingsPath, '{broken json')
    Invoke-Case 'corrupt settings fall back safely' @'
if (($clientInputs.Text -join '|') -cne '1|2|3') { throw 'Bad corrupt-file fallback' }
$clientInputs[1].Text = '복구'
if (([IO.File]::ReadAllText($script:clientTextPath) | ConvertFrom-Json).clientText[1] -cne '복구') { throw 'Could not replace corrupt settings' }
'@
    [IO.File]::WriteAllText($settingsPath, '{"clientText":["valid",null,42]}')
    Invoke-Case 'invalid fields retain per-client defaults' @'
if (($clientInputs.Text -join '|') -cne 'valid|2|3') { throw 'Invalid field handling' }
'@
    Invoke-Case 'save failures are handled without crashing' @'
$script:clientTextPath = Join-Path $script:clientTextPath 'impossible.json'
$clientInputs[0].Text = 'cannot save'
if ($status.Text -notlike '*저장 실패*') { throw 'Missing save failure feedback' }
'@
} finally {
    # Delete only the exact test files created above.
    foreach ($name in @('case.ps1', 'client-text.json')) {
        $path = Join-Path $testDirectory $name
        if ([IO.File]::Exists($path)) { [IO.File]::Delete($path) }
    }
    [IO.Directory]::Delete($testDirectory)
}
