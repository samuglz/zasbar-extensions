# Checks what a pull request changes and writes the report for the reviewer.
param([string]$Repo = '.', [Parameter(Mandatory)][string]$Base, [Parameter(Mandatory)][string]$Zasbar,
    [Parameter(Mandatory)][string]$PrAuthor, [Parameter(Mandatory)][string]$Owner, [string]$Index, [string]$Fetch)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8

$changed = @(git -C $Repo -c core.quotepath=false diff --name-only --no-renames "$Base...HEAD")
if ($LASTEXITCODE) { throw 'Could not list the changes' }
$approved = if ($Index -and (Test-Path $Index)) { (Get-Content $Index -Raw -Encoding utf8 | ConvertFrom-Json).extensions }
$failed = $false

# Why a declared program is not the file it says, or nothing. It is only hashed, never run.
function Test-Program($program) {
    $file = Join-Path ([IO.Path]::GetTempPath()) "program-$PID.bin"
    try {
        if ($Fetch) { & $Fetch $program.url $file } else { Invoke-WebRequest $program.url -OutFile $file }
        if ((Get-Item $file).Length -ne $program.size) { return "its size is not $($program.size)" }
        if ((Get-FileHash $file -Algorithm SHA256).Hash -ne $program.sha256) { return 'its SHA-256 does not match the download' }
    } catch { return 'it could not be downloaded' }
    finally { Remove-Item $file -ErrorAction Ignore }
}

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
    # The card has no hash: it is read from the manifest, which --check has just validated.
    $manifest = "$Repo/extensions/$id/zasbar.json"
    $programs = if (Test-Path $manifest) { (Get-Content $manifest -Raw -Encoding utf8 | ConvertFrom-Json).programs }
    foreach ($program in $programs | Where-Object { $_ }) {
        $why = Test-Program $program
        if ($why) {
            $failed = $true
            "- **ERROR:** program ``$($program.name)``: $why"
        }
    }
}
exit [int]$failed
