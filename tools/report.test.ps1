$ErrorActionPreference = 'Stop'
$dir = Join-Path ([IO.Path]::GetTempPath()) "report-test-$PID"
New-Item -ItemType Directory -Force $dir | Out-Null
function Card($name, $version, $author, $network, $passwords, $programs, $oauth) {
    $path = Join-Path $dir "$name.json"
    @{ id = 'demo'; version = $version; author = $author; network = @($network); passwords = @($passwords); programs = @($programs); oauth = $oauth } | ConvertTo-Json -Depth 5 | Set-Content $path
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
$tool = @{ name = 'jq'; url = 'https://github.com/o/r/releases/download/v1/jq.exe'; size = 9 }
$added = Report (Card tool '1.0.1' 'ana' 'a.com' 'Token' $tool) $old 'ana'
Assert ($added -match 'WARNING.*new program.*jq.*releases/download/v1/jq\.exe') $added
$kept = Report (Card kept '1.0.2' 'ana' 'a.com' 'Token' $tool) (Join-Path $dir 'tool.json') 'ana'
Assert ($kept -match 'WARNING.*runs a program.*jq\.exe' -and $kept -notmatch 'new program') $kept
$account = @{ name = 'Acme'; hosts = @('a.com'); clientId = 'mine'; scopes = @('read') }
$signs = Report (Card signs '1.0.1' 'ana' 'a.com' 'Token' @() $account) $old 'ana'
Assert ($signs -match 'WARNING.*new sign-in.*Acme.*a\.com.*mine.*read') $signs
$still = Report (Card still '1.0.2' 'ana' 'a.com' 'Token' @() $account) (Join-Path $dir 'signs.json') 'ana'
Assert ($still -match 'WARNING.*signs in.*Acme' -and $still -notmatch 'new sign-in|changes the sign-in') $still
$account.hosts = @('a.com', 'evil.com'); $account.scopes = @('read', 'write')
$more = Report (Card more '1.0.2' 'ana' 'a.com' 'Token' @() $account) (Join-Path $dir 'signs.json') 'ana'
Assert ($more -match 'WARNING.*changes the sign-in.*evil\.com.*write') $more
$own = Report (Card own '1.0.1' 'ana' 'a.com' 'Token' @() @{ name = 'Acme'; hosts = @('a.com'); clientId = $null; scopes = @() }) $old 'ana'
Assert ($own -match 'each user sets their own') $own
Remove-Item $dir -Recurse
'report: ok'
