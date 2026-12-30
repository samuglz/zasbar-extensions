# Installs the latest released Zasbar, whose --check holds the rules, and prints its path.
$ErrorActionPreference = 'Stop'
$setup = Join-Path $env:RUNNER_TEMP 'zasbar-setup.exe'
gh release download --repo samuglz/zasbar --pattern 'ZasbarSetup-*.exe' --output $setup --clobber
if ($LASTEXITCODE) { throw 'Could not download Zasbar' }
# Not -Wait: the installer starts Zasbar, which never ends.
(Start-Process $setup '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART' -PassThru).WaitForExit()
$exe = Join-Path $env:LOCALAPPDATA 'Programs\Zasbar\zasbar.exe'
if (-not (Test-Path $exe)) { throw 'Zasbar was not installed' }
$exe
