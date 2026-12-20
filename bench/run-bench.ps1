<#
cloudex benchmark: runs the same tasks with different Codex model/effort settings,
scores them with hidden tests, and records runtime, tokens, and usage.

Runs are sequential so the change in 5-hour usage can be measured after each run.

  & run-bench.ps1                                   # default settings, all tasks
  & run-bench.ps1 -Configs 'gpt-6-luna:low','gpt-6.2-sol:medium' -Tasks t1-slugify
  & run-bench.ps1 -Configs auto                     # selects models from ~/.codex/models_cache.json

Output: bench\results\<timestamp>\results.jsonl and summary.md
#>
param(
    [string[]]$Configs = @('gpt-6-luna:low', 'gpt-6-luna:medium', 'gpt-6.1-sol:low', 'gpt-6.2-sol:low',
                           'gpt-6.2-sol:medium', 'gpt-6.1-terra:low', 'gpt-6.3-astra:low', 'gpt-6.3-astra:medium'),
    [string[]]$Tasks,
    [double]$StopAtPercent = 85,
    [string]$WorkRoot = (Join-Path ([IO.Path]::GetTempPath()) 'cloudex-bench')
)
$ErrorActionPreference = 'Stop'
$bench = $PSScriptRoot
$scripts = Join-Path (Split-Path $bench -Parent) 'scripts'
if (-not $Tasks) { $Tasks = Get-ChildItem (Join-Path $bench 'tasks') -Directory | Select-Object -ExpandProperty Name }

if ($Configs -eq 'auto') {
    $codexHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }
    $mc = Get-Content -Raw (Join-Path $codexHome 'models_cache.json') | ConvertFrom-Json
    $list = if ($mc.models) { $mc.models } else { $mc }
    $Configs = $list | Where-Object { $_.visibility -eq 'list' } | ForEach-Object { "$($_.slug):low" }
}

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$outDir = Join-Path $bench "results\$stamp"
New-Item -ItemType Directory -Force $outDir | Out-Null
$jsonl = Join-Path $outDir 'results.jsonl'

function Get-Limit([string]$path) {
    $a = @{}; if ($path) { $a.Path = $path }
    $j = & (Join-Path $scripts 'cloudex-limits.ps1') @a -Json 2>$null
    if ($LASTEXITCODE -eq 0 -and $j) { $j | ConvertFrom-Json }
}
$prev = Get-Limit
$codexHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }

foreach ($cfg in $Configs) {
    $model, $effort = $cfg -split ':'
    if (-not $effort) { $effort = 'low' }
    foreach ($task in $Tasks) {
        if ($prev -and $prev.primary_pct -ge $StopAtPercent) { Write-Warning "Stopped at $($prev.primary_pct)% of the 5-hour limit."; break }
        $run = Join-Path $WorkRoot "$stamp\$($model)_$effort\$task"
        New-Item -ItemType Directory -Force $run | Out-Null
        Copy-Item (Join-Path $bench "tasks\$task\workspace\*") $run -Recurse -Force
        $prompt = Join-Path $bench "tasks\$task\prompt.md"

        $out = & (Join-Path $scripts 'cloudex-task.ps1') -Model $model -Effort $effort -Dir $run -PromptFile $prompt -LogDir (Join-Path $outDir 'logs') 2>&1
        $status = ($out | Select-Object -First 1) -as [string]
        $sec = if ($status -match '\| (\d+)s \|') { [int]$Matches[1] } else { $null }
        $exit = if ($status -match 'exit=(-?\d+)') { [int]$Matches[1] } else { $null }
        $tin = if ($status -match 'in=(\d+)') { [int]$Matches[1] } else { 0 }
        $tca = if ($status -match 'cached=(\d+)') { [int]$Matches[1] } else { 0 }
        $tout = if ($status -match 'out=(\d+)') { [int]$Matches[1] } else { 0 }
        $trea = if ($status -match 'reason=(\d+)') { [int]$Matches[1] } else { 0 }
        $thread = if ($status -match 'thread=(\S+)') { $Matches[1] } else { $null }

        $lim = $null
        if ($thread) {
            $roll = Get-ChildItem (Join-Path $codexHome 'sessions') -Recurse -Filter "*$thread*.jsonl" -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($roll) { $lim = Get-Limit $roll.FullName }
        }
        $delta = $null
        if ($lim -and $prev) {
            # resets_at drifts a few seconds per read. A jump of more than 10 minutes indicates a reset.
            $reset = [math]::Abs([long]$lim.primary_reset - [long]$prev.primary_reset) -gt 600
            $delta = if ($reset) { $lim.primary_pct } else { [math]::Round($lim.primary_pct - $prev.primary_pct, 2) }
        }
        if ($lim) { $prev = $lim }

        $g = & (Join-Path $bench 'grade.ps1') -Task $task -Dir $run | ConvertFrom-Json
        $rec = [ordered]@{
            model = $model; effort = $effort; task = $task; exit = $exit; seconds = $sec
            passed = $g.passed; total = $g.total; score = [math]::Round($g.passed / [math]::Max(1, $g.total), 3)
            input = $tin; cached = $tca; output = $tout; reasoning = $trea
            fresh_tokens = ($tin - $tca) + $tout
            limit_pct_after = $lim.primary_pct; limit_delta = $delta; fails = $g.fails
        }
        ($rec | ConvertTo-Json -Compress -Depth 4) | Add-Content -Encoding UTF8 $jsonl
        '{0,-24} {1,-12} {2,3}/{3,-3} {4,4}s  fresh_tok={5,7}  limit+={6}' -f "$model/$effort", $task, $g.passed, $g.total, $sec, $rec.fresh_tokens, $delta
    }
}

# Summary
$rows = Get-Content $jsonl -Encoding UTF8 | ForEach-Object { $_ | ConvertFrom-Json }
$md = @("# cloudex benchmark $stamp", '',
        '| Model/effort | Task | Score | Time (s) | Fresh tokens | Limit +% |', '|---|---|---|---|---|---|')
$md += $rows | ForEach-Object { "| $($_.model)/$($_.effort) | $($_.task) | $($_.passed)/$($_.total) | $($_.seconds) | $($_.fresh_tokens) | $($_.limit_delta) |" }
$md += '', '## Totals by configuration', '', '| Model/effort | Avg. score | Total time | Total fresh tokens | Total limit +% |', '|---|---|---|---|---|'
$md += $rows | Group-Object { "$($_.model)/$($_.effort)" } | ForEach-Object {
    $s = ($_.Group | Measure-Object score -Average).Average
    $t = ($_.Group | Measure-Object seconds -Sum).Sum
    $k = ($_.Group | Measure-Object fresh_tokens -Sum).Sum
    $l = ($_.Group | Where-Object { $null -ne $_.limit_delta } | Measure-Object limit_delta -Sum).Sum
    "| $($_.Name) | $([math]::Round($s * 100))% | $t | $k | $([math]::Round($l, 2)) |"
}
$md | Set-Content -Encoding UTF8 (Join-Path $outDir 'summary.md')
"Summary: $(Join-Path $outDir 'summary.md')"
