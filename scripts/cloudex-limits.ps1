<#
cloudex: shows Codex usage limits for the ChatGPT plan.
Uses the latest rate_limits event (~/.codex/sessions), as of the last Codex call.
-Path : read only this session file.   -Json : return machine-readable output.
#>
param([string]$Path, [switch]$Json)

try { [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false) } catch {}
$OutputEncoding = [Text.UTF8Encoding]::new($false)

$codexHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }
if ($Path) { $files = @($Path) }
else {
    $files = @(Get-ChildItem (Join-Path $codexHome 'sessions') -Recurse -Filter *.jsonl -ErrorAction SilentlyContinue |
               Sort-Object LastWriteTime -Descending | Select-Object -First 15 -ExpandProperty FullName)
}
$hit = $null
foreach ($f in $files) {
    $hit = Select-String -LiteralPath $f -Pattern '"rate_limits":\s*\{' -Encoding UTF8 -ErrorAction SilentlyContinue | Select-Object -Last 1
    if ($hit) { break }
}
if (-not $hit) { 'No usage data found. Run Codex once first.'; exit 1 }

$ev = $hit.Line | ConvertFrom-Json
$rl = if ($ev.payload.rate_limits) { $ev.payload.rate_limits } elseif ($ev.msg.rate_limits) { $ev.msg.rate_limits } else { $ev.rate_limits }

if ($Json) {
    [pscustomobject]@{
        plan = $rl.plan_type
        primary_pct = $rl.primary.used_percent; primary_reset = $rl.primary.resets_at
        weekly_pct = $rl.secondary.used_percent; weekly_reset = $rl.secondary.resets_at
        reached = $rl.rate_limit_reached_type; file = $hit.Path
    } | ConvertTo-Json -Compress
    exit 0
}

function Format-Window($w, $label) {
    if (-not $w) { return }
    $reset = [DateTimeOffset]::FromUnixTimeSeconds([long]$w.resets_at).LocalDateTime
    $left = $reset - (Get-Date)
    $in = if ($left.TotalSeconds -le 0) { 'reset' }
          elseif ($left.TotalHours -ge 24) { 'in {0}d {1}h' -f $left.Days, $left.Hours }
          else { 'in {0}h {1}m' -f [int][Math]::Floor($left.TotalHours), $left.Minutes }
    '{0,-9} {1,5}% used  | reset {2:dd.MM HH:mm} ({3})' -f $label, $w.used_percent, $reset, $in
}
$asOf = (Get-Item -LiteralPath $hit.Path).LastWriteTime
$eventTime = [DateTimeOffset]::MinValue
if ($ev.timestamp -is [datetime]) {
    $asOf = $ev.timestamp.ToLocalTime()
} elseif ([DateTimeOffset]::TryParse([string]$ev.timestamp, [Globalization.CultureInfo]::InvariantCulture,
        [Globalization.DateTimeStyles]::AssumeUniversal, [ref]$eventTime)) {
    $asOf = $eventTime.LocalDateTime
}
$age = [int][Math]::Max(0, [Math]::Floor(([datetime]::UtcNow - $asOf.ToUniversalTime()).TotalMinutes))
"Codex usage limits (plan: $($rl.plan_type); as of: $($asOf.ToString('dd.MM HH:mm')), $age min ago)"
Format-Window $rl.primary '5-hour'
Format-Window $rl.secondary 'weekly'
if ($rl.rate_limit_reached_type) { "LIMIT REACHED: $($rl.rate_limit_reached_type)" }
