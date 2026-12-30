# What a reviewer must look at, as Markdown lines. Cards are the ones `zasbar --check` prints.
param([Parameter(Mandatory)][string]$New, [string]$Old, [Parameter(Mandatory)][string]$PrAuthor)

$card = Get-Content $New -Raw -Encoding utf8 | ConvertFrom-Json
$before = if ($Old) { Get-Content $Old -Raw -Encoding utf8 | ConvertFrom-Json }
function List($items) { if ($items) { ($items | ForEach-Object { "``$_``" }) -join ', ' } else { 'none' } }

"### $($card.id) $($card.version)"
"- Connects to: $(List $card.network)"
"- Asks for passwords: $(List $card.passwords)"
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
