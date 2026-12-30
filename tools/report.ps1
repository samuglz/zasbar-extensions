# What a reviewer must look at, as Markdown lines. Cards are the ones `zasbar --check` prints.
param([Parameter(Mandatory)][string]$New, [string]$Old, [Parameter(Mandatory)][string]$PrAuthor)

$card = Get-Content $New -Raw -Encoding utf8 | ConvertFrom-Json
$before = if ($Old) { Get-Content $Old -Raw -Encoding utf8 | ConvertFrom-Json }
function List($items) { if ($items) { ($items | ForEach-Object { "``$_``" }) -join ', ' } else { 'none' } }

"### $($card.id) $($card.version)"
"- Connects to: $(List $card.network)"
"- Asks for passwords: $(List $card.passwords)"
foreach ($program in $card.programs | Where-Object { $_ }) {
    $new = if ($before -and $program.url -notin $before.programs.url) { 'new program' } else { 'runs a program' }
    "- **WARNING:** ${new}: ``$($program.name)`` from $($program.url) ($($program.size) bytes). It runs with the user's permissions: check that the repository is the program's official one"
}
if ($account = $card.oauth) {
    # The card has no whole addresses: these four are all a reviewer can compare.
    $sign = { param($o) "$($o.name)|$($o.hosts)|$($o.clientId)|$($o.scopes)" }
    $what = if (-not $before.oauth) { 'new sign-in' } elseif ((& $sign $account) -ne (& $sign $before.oauth)) { 'changes the sign-in' } else { 'signs in' }
    $client = if ($account.clientId) { "with the app ``$($account.clientId)``" } else { 'and each user sets their own app' }
    "- **WARNING:** ${what}: ``$($account.name)`` at $(List $account.hosts) $client, asking for $(List $account.scopes). Check that the hosts are the provider's, the app is the author's and the scopes are the fewest that work"
}
# The approved author, so a pull request cannot grant itself ownership by editing the manifest.
$owner = if ($before) { $before.author } else { $card.author }
if ($owner -ne $PrAuthor) { "- **WARNING:** the extension belongs to ``$owner`` and this was opened by ``$PrAuthor``" }
if (-not $before) { return "- New extension: read all of it" }
$domains = @($card.network | Where-Object { $_ -notin $before.network })
$secrets = @($card.passwords | Where-Object { $_ -notin $before.passwords })
if ($domains) { "- **WARNING:** new domains: $(List $domains)" }
if ($secrets) { "- **WARNING:** new passwords: $(List $secrets)" }
if ($card.author -ne $before.author) { "- **WARNING:** the author changes from ``$($before.author)`` to ``$($card.author)``" }
if ([version]$card.version -le [version]$before.version) { "- **WARNING:** the version does not go up from ``$($before.version)``" }
