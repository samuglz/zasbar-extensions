# Builds index.json: the card of every extension, with the commit that was last approved for it.
param([Parameter(Mandatory)][string]$Repo, [Parameter(Mandatory)][string]$Zasbar, [Parameter(Mandatory)][string]$Out)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8

$removed = @(Get-Content "$Repo/removed.json" -Raw | ConvertFrom-Json)
# Git keeps no empty folders: a store with no extensions has no folder.
$folders = if (Test-Path "$Repo/extensions") { Get-ChildItem "$Repo/extensions" -Directory | Sort-Object Name }
$extensions = @(foreach ($folder in $folders) {
    if ($folder.Name -in $removed) { continue }
    $report = & $Zasbar --check $folder.FullName | Out-String
    if ($LASTEXITCODE) { throw "$($folder.Name) does not pass the check:`n$report" }
    $card = ($report | ConvertFrom-Json).card
    $commit = git -C $Repo log -1 --format=%H -- "extensions/$($folder.Name)"
    if (-not $commit) { throw "No commit for $($folder.Name)" }
    # The day of that commit, shown in the store page.
    $card | Add-Member updated (git -C $Repo log -1 --format=%cs $commit)
    $card | Add-Member commit $commit -PassThru
})
@{ version = 1; extensions = $extensions; removed = $removed } | ConvertTo-Json -Depth 10 | Set-Content $Out -Encoding utf8NoBOM
