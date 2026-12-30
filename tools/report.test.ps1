$ErrorActionPreference = 'Stop'
$dir = Join-Path ([IO.Path]::GetTempPath()) "report-test-$PID"
New-Item -ItemType Directory -Force $dir | Out-Null
function Card($name, $version, $author, $network, $passwords) {
    $path = Join-Path $dir "$name.json"
    @{ id = 'demo'; version = $version; author = $author; network = @($network); passwords = @($passwords) } | ConvertTo-Json | Set-Content $path
    $path
}
function Report($new, $old, $by) { (& "$PSScriptRoot\report.ps1" -New $new -Old $old -PrAuthor $by) -join "`n" }
function Assert($condition, $text) { if (-not $condition) { throw "failed: $text" } }

$old = Card old '1.0.0' 'ana' 'a.com' 'Token'
$same = Report (Card same '1.0.1' 'ana' 'a.com' 'Token') $old 'ana'
Assert ($same -notmatch 'WARNING') $same
$bad = Report (Card bad '1.0.0' 'eve' 'a.com', 'evil.com' 'Token', 'Password') $old 'eve'
foreach ($expected in 'evil\.com', 'Password', 'version', 'author', 'opened by') { Assert ($bad -match "WARNING.*$expected") "$expected in $bad" }
$first = Report (Card first '1.0.0' 'ana' 'a.com' 'Token') '' 'eve'
Assert ($first -match 'New extension' -and $first -match 'a\.com' -and $first -match 'Token' -and $first -match 'WARNING.*opened by') $first
Remove-Item $dir -Recurse
'report: ok'
