$ErrorActionPreference = 'Stop'
$dir = Join-Path ([IO.Path]::GetTempPath()) "catalog-test-$PID"
New-Item -ItemType Directory -Force "$dir/extensions" | Out-Null
function Assert($condition, $text) { if (-not $condition) { throw "failed: $text" } }
function Invoke-Git { git -C $dir -c user.name=t -c user.email=t@t @args; if ($LASTEXITCODE) { throw "git $args" } }
# Stands in for `zasbar --check`.
$fake = "$dir/fake.ps1"
Set-Content $fake 'param($flag, $folder)
@{ errors = @(); warnings = @(); card = @{ id = (Split-Path $folder -Leaf); network = @(); es = @{ title = "canción" } } } | ConvertTo-Json -Depth 5
exit 0'
Invoke-Git init -q
Invoke-Git config core.autocrlf false
function Add($id) {
    New-Item -ItemType Directory -Force "$dir/extensions/$id" | Out-Null
    Set-Content "$dir/extensions/$id/a.txt" $id
    Invoke-Git add -A
    Invoke-Git commit -qm $id
    Invoke-Git rev-parse HEAD
}
$one = Add 'one'
$two = Add 'two'
$null = Add 'gone'
Set-Content "$dir/removed.json" '["gone"]'
Invoke-Git add -A; Invoke-Git commit -qm removed
& "$PSScriptRoot/catalog.ps1" -Repo $dir -Zasbar $fake -Out "$dir/index.json"
$index = Get-Content "$dir/index.json" -Raw -Encoding utf8 | ConvertFrom-Json
Assert ($index.version -eq 1) 'version'
Assert (($index.extensions.id -join ',') -eq 'one,two') "ids $($index.extensions.id)"
Assert ($index.extensions[0].commit -eq $one -and $index.extensions[1].commit -eq $two) 'commits'
Assert (($index.removed -join ',') -eq 'gone') 'removed'
Assert ($index.extensions[0].updated -match '^\d{4}-\d{2}-\d{2}$') 'date'
Assert ($index.extensions[0].es.title -eq 'canción') 'utf8'
Set-Content "$dir/removed.json" '[]'
& "$PSScriptRoot/catalog.ps1" -Repo $dir -Zasbar $fake -Out "$dir/index.json"
Assert ((Get-Content "$dir/index.json" -Raw) -match '"removed":\s*\[\s*\]') 'empty list stays a list'
git -C $dir rm -rq extensions
& "$PSScriptRoot/catalog.ps1" -Repo $dir -Zasbar $fake -Out "$dir/index.json"
Assert ((Get-Content "$dir/index.json" -Raw) -match '"extensions":\s*\[\s*\]') 'an empty store'
New-Item -ItemType Directory -Force "$dir/extensions/one" | Out-Null
Set-Content $fake 'exit 1'
$failed = $false; try { & "$PSScriptRoot/catalog.ps1" -Repo $dir -Zasbar $fake -Out "$dir/index.json" } catch { $failed = $true }
Assert $failed 'a broken extension stops the catalog'
Remove-Item $dir -Recurse -Force
'catalog: ok'
