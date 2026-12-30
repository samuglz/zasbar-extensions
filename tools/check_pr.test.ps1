$ErrorActionPreference = 'Stop'
$dir = Join-Path ([IO.Path]::GetTempPath()) "checkpr-test-$PID"
New-Item -ItemType Directory -Force "$dir/extensions/demo" | Out-Null
function Assert($condition, $text) { if (-not $condition) { throw "failed: $text" } }
function Invoke-Git { git -C $dir -c user.name=t -c user.email=t@t @args; if ($LASTEXITCODE) { throw "git $args" } }
# Stands in for `zasbar --check`: a folder with a file "bad" does not pass.
$fake = "$dir-fake.ps1"
Set-Content $fake 'param($flag, $folder)
if (Test-Path "$folder/bad") { @{ errors = @("it is broken"); warnings = @(); card = $null } | ConvertTo-Json; exit 1 }
@{ errors = @(); warnings = @("long lines"); card = @{ id = (Split-Path $folder -Leaf); version = "1.0.0"; author = "ana"; network = @("a.com"); passwords = @() } } | ConvertTo-Json -Depth 5
exit 0'
Invoke-Git init -q
Invoke-Git config core.autocrlf false
Set-Content "$dir/README.md" 'x'
Invoke-Git add -A
Invoke-Git commit -qm base
$base = Invoke-Git rev-parse HEAD
function Change($path) { New-Item -ItemType File -Force "$dir/$path" | Out-Null; Set-Content "$dir/$path" $path; Invoke-Git add -A; Invoke-Git commit -qm $path }
function Run($by) {
    $out = & pwsh -NoProfile -File "$PSScriptRoot/check_pr.ps1" -Repo $dir -Base $base -Zasbar $fake -PrAuthor $by -Owner boss 2>&1 | Out-String
    @{ ok = $LASTEXITCODE -eq 0; text = $out }
}
Change 'extensions/demo/index.js'
$r = Run ana
Assert ($r.ok -and $r.text -match 'New extension' -and $r.text -match 'long lines') $r.text
Change 'tools/x.ps1'
$r = Run ana
Assert (-not $r.ok -and $r.text -match 'tools/x\.ps1') $r.text
Assert (Run boss).ok 'the owner may change anything'
Change 'extensions/demo/bad'
$r = Run boss
Assert (-not $r.ok -and $r.text -match 'it is broken') $r.text
Remove-Item $dir -Recurse -Force
Remove-Item $fake
'check_pr: ok'
