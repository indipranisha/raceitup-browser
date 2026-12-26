# Only run inside a disposable GitHub-hosted Windows VM.
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_ENVIRONMENT -ne 'github-hosted') { throw 'Hosted CI only' }
$folder = Join-Path $env:LOCALAPPDATA 'Programs\RaceItUp'
if (Test-Path $folder) { throw 'Expected a clean user profile' }
$env:RACEITUP_TEST_DATA = Join-Path $folder 'Data'
$exe = Join-Path $folder 'RaceItUp.exe'
$setup = (Resolve-Path 'dist\RaceItUp-Setup.exe').Path
$probe = (Resolve-Path 'tests\install_probe.gd').Path
function Invoke-RaceItUpCheck([string]$Program,[string]$Arguments,[bool]$ExpectFailure=$false) {
    $job = Start-Process -FilePath $Program -ArgumentList $Arguments -PassThru -Wait
    if (($job.ExitCode -ne 0) -ne $ExpectFailure) { throw "$Program returned $($job.ExitCode)" }
}
Invoke-RaceItUpCheck $setup '/S'
Invoke-RaceItUpCheck $exe "--headless --script `"$probe`" -- --first"
$original = (Get-FileHash $exe).Hash
$lock = [IO.File]::Open($exe,'Open','Read','Read')
try { Invoke-RaceItUpCheck $setup '/S' $true } finally { $lock.Dispose() }
if ((Get-FileHash $exe).Hash -ne $original) { throw 'Locked installation was damaged' }
Invoke-RaceItUpCheck $setup '/S'
Invoke-RaceItUpCheck $exe "--headless --script `"$probe`""
$shortcut = Join-Path ([Environment]::GetFolderPath('Programs')) 'RaceItUp.lnk'
if (!(Test-Path $shortcut)) { throw 'No Start shortcut' }
Invoke-RaceItUpCheck "$folder\Uninstall.exe" "/S _?=$folder"
if ((Test-Path $shortcut) -or (Test-Path $exe) -or !(Test-Path "$folder\Data\profile.json")) { throw 'Uninstall did not preserve only data' }
