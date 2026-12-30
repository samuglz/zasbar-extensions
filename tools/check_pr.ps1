# Checks what a pull request changes and writes the report for the reviewer.
param([string]$Repo = '.', [Parameter(Mandatory)][string]$Base, [Parameter(Mandatory)][string]$Zasbar,
    [Parameter(Mandatory)][string]$PrAuthor, [Parameter(Mandatory)][string]$Owner, [string]$Index)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8

$changed = @(git -C $Repo -c core.quotepath=false diff --name-only --no-renames "$Base...HEAD")
if ($LASTEXITCODE) { throw 'Could not list the changes' }
$approved = if ($Index -and (Test-Path $Index)) { (Get-Content $Index -Raw -Encoding utf8 | ConvertFrom-Json).extensions }
$failed = $false

$outside = @($changed | Where-Object { $_ -cnotmatch '^extensions/[a-z0-9-]{1,40}/' })
if ($outside -and $PrAuthor -ne $Owner) {
    $failed = $true
    "**ERROR:** a contribution can only change ``extensions/<id>/``. It also changes: $($outside -join ', ')"
}

$ids = @($changed | ForEach-Object { if ($_ -cmatch '^extensions/([a-z0-9-]{1,40})/') { $Matches[1] } } | Sort-Object -Unique)
foreach ($id in $ids) {
    $old = $approved | Where-Object id -eq $id
    if (-not (Test-Path "$Repo/extensions/$id")) {
        "### $id is removed"
        if ($old -and $old.author -ne $PrAuthor) { "- **WARNING:** it belongs to ``$($old.author)``" }
        continue
    }
    $report = & $Zasbar --check (Resolve-Path "$Repo/extensions/$id").Path | Out-String
    $passed = $LASTEXITCODE -eq 0
    $report = $report | ConvertFrom-Json
    if (-not $passed) {
        $failed = $true
        "### $id"
        $report.errors | ForEach-Object { "- **ERROR:** $_" }
        continue
    }
    $new = New-TemporaryFile
    $report.card | ConvertTo-Json -Depth 10 | Set-Content $new -Encoding utf8NoBOM
    $before = ''
    if ($old) {
        $before = New-TemporaryFile
        $old | ConvertTo-Json -Depth 10 | Set-Content $before -Encoding utf8NoBOM
    }
    & "$PSScriptRoot/report.ps1" -New $new -Old $before -PrAuthor $PrAuthor
    $report.warnings | ForEach-Object { "- **WARNING:** $_" }
}
exit [int]$failed
