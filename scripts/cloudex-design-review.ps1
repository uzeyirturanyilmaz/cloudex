<#
cloudex: captures screenshots outside the Codex sandbox and sends them to Codex for design review.
  & cloudex-design-review.ps1 -Dir C:\project -Page index.html -BriefFile C:\brief.md
  & cloudex-design-review.ps1 -Dir C:\project -Page site\index.html -Widths 1280,390 -Rounds 3 -Full
#>
param(
    [Parameter(Mandatory)][string]$Dir,
    [Parameter(Mandatory)][string]$Page,
    [ValidateNotNullOrEmpty()][ValidateRange(1, 2147483647)][int[]]$Widths = @(1440, 390),
    [ValidateRange(1, 2147483647)][int]$Height = 900,
    [ValidateRange(1, 2147483647)][int]$Rounds = 2,
    [string]$Tier = 'max',
    [string]$Brief,
    [string]$BriefFile,
    [switch]$Full
)
try { [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false) } catch {}
$OutputEncoding = [Text.UTF8Encoding]::new($false)
$ErrorActionPreference = 'Stop'

$project = Get-Item -LiteralPath $Dir
if (-not $project.PSIsContainer) { throw "Not a project directory: $Dir" }
$Dir = $project.FullName
$pagePath = if ([IO.Path]::IsPathRooted($Page)) { $Page } else { Join-Path $Dir $Page }
$html = Get-Item -LiteralPath $pagePath
if ($html.PSIsContainer) { throw "Not an HTML file: $pagePath" }
if ($BriefFile) {
    $fileBrief = Get-Content -LiteralPath $BriefFile -Raw -Encoding UTF8
    $Brief = ($Brief, $fileBrief | Where-Object { $_ }) -join "`n`n"
}
if (-not $Brief) { $Brief = 'No design brief was supplied.' }

$stamp = (Get-Date -Format 'yyyyMMdd-HHmmss-fff') + '-' + (Get-Random -Maximum 9999)
$shotsDir = Join-Path $HOME ".claude\cloudex-logs\shots\$stamp"
[IO.Directory]::CreateDirectory($shotsDir) | Out-Null
$screenshotScript = Join-Path $PSScriptRoot 'cloudex-screenshot.ps1'
$taskScript = Join-Path $PSScriptRoot 'cloudex-task.ps1'

function Save-ReviewShots([string]$Label) {
    foreach ($width in $Widths) {
        $shot = Join-Path $shotsDir "$Label-$width.png"
        $capture = & $screenshotScript -Html $html.FullName -Out $shot -W $width -H $Height -Full:$Full
        if (-not (Test-Path -LiteralPath $shot -PathType Leaf)) {
            throw "Screenshot capture failed at width ${width}: $($capture -join ' ')"
        }
        $shot
    }
}

$prompt = @"
The attached screenshots show $($html.FullName) at these widths in pixels, in order: $($Widths -join ', ').
Compare them against the brief below. Look for broken layout, overflow or horizontal scrolling at phone widths,
overlapping or cut-off text, weak hierarchy, poor contrast, inconsistent spacing, missing images or fonts,
and awkward usability. Fix the project files directly in this run. If nothing is worth fixing, reply exactly
NO-CHANGES-NEEDED on the first line. Otherwise, report what changed in at most five lines.

Original design brief and context:
$Brief
"@

for ($round = 1; $round -le $Rounds; $round++) {
    $shots = @(Save-ReviewShots "r$round")
    $output = @(& $taskScript -Tier $Tier -Dir $Dir -Image $shots -Prompt $prompt)
    $code = $LASTEXITCODE
    $output
    if ($code -ne 0) { exit $code }
    # The wrapper emits the status line first and the raw final message second.
    if ($output.Count -gt 1 -and $output[1].StartsWith('NO-CHANGES-NEEDED', [StringComparison]::Ordinal)) { break }
}
$finalShots = @(Save-ReviewShots 'final')
'[final shots] ' + (($finalShots | ForEach-Object { '"' + $_ + '"' }) -join ' ')
