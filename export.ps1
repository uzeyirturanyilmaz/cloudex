<#
Creates a ZIP of cloudex for transfer to another computer.
  & export.ps1 -OutFile C:\Users\me\Desktop\cloudex.zip
Excludes personal logs and raw benchmark output. Includes only the latest summary.md.
#>
param([string]$OutFile = (Join-Path (Get-Location) 'cloudex.zip'))
$src = $PSScriptRoot
$tmp = Join-Path ([IO.Path]::GetTempPath()) "cloudex-export-$(Get-Random)\cloudex"
New-Item -ItemType Directory -Force $tmp | Out-Null
Get-ChildItem $src -Force | Where-Object { $_.Name -ne 'bench' } | Copy-Item -Destination $tmp -Recurse
New-Item -ItemType Directory -Force "$tmp\bench" | Out-Null
Get-ChildItem "$src\bench" | Where-Object { $_.Name -ne 'results' } | Copy-Item -Destination "$tmp\bench" -Recurse
$latest = Get-ChildItem "$src\bench\results" -Directory -ErrorAction SilentlyContinue | Sort-Object Name | Select-Object -Last 1
if ($latest -and (Test-Path "$($latest.FullName)\summary.md")) {
    New-Item -ItemType Directory -Force "$tmp\bench\results\$($latest.Name)" | Out-Null
    Copy-Item "$($latest.FullName)\summary.md" "$tmp\bench\results\$($latest.Name)\"
}
Get-ChildItem $tmp -Recurse -Directory -Filter '__pycache__' | Remove-Item -Recurse -Force
Remove-Item (Join-Path $tmp 'config\mode.json') -Force -ErrorAction SilentlyContinue   # machine-specific
if (Test-Path $OutFile) { Remove-Item $OutFile -Force }
Compress-Archive -Path $tmp -DestinationPath $OutFile
Remove-Item -Recurse -Force (Split-Path $tmp) -ErrorAction SilentlyContinue
"Package: $OutFile"
