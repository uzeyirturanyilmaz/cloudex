<#
cloudex: runs Codex as a sub-agent for Claude.
Prints only the final Codex message, a status line, and a usage line to save tokens.
Writes the full event log to a file for debugging.

Reads tiers from config\tiers.json (updated with bench\run-bench.ps1).
Model and Effort can override the tier.

Example:
  & "$HOME\.claude\skills\cloudex\scripts\cloudex-task.ps1" -Tier light -Dir C:\project -Prompt "..."
  Get-Content task.md -Raw | & ...\cloudex-task.ps1 -Tier standard -Dir C:\project
#>
param(
    [string]$Tier = 'standard',
    [string]$Prompt,
    [string]$PromptFile,
    [string]$Dir = (Get-Location).Path,
    [ValidateSet('read-only', 'workspace-write', 'danger-full-access')]
    [string]$Sandbox = 'workspace-write',
    [string]$Model,
    [ValidateSet('low', 'medium', 'high', 'xhigh', 'max')]
    [string]$Effort,
    [string[]]$Image,
    [string]$LogDir = (Join-Path $HOME '.claude\cloudex-logs'),
    [Parameter(ValueFromPipeline = $true)] [string]$InputText
)
begin { $piped = New-Object System.Collections.Generic.List[string] }
process { if ($InputText) { $piped.Add($InputText) } }
end {
    $root = Split-Path $PSScriptRoot -Parent
    $tiers = Get-Content -Raw -Encoding UTF8 (Join-Path $root 'config\tiers.json') | ConvertFrom-Json
    $t = $tiers.tiers.$Tier
    if (-not $t -and -not $Model) { Write-Error "Unknown tier: $Tier"; exit 2 }
    if (-not $Model)  { $Model  = $t.model }
    if (-not $Effort) { $Effort = $t.effort }

    if ($PromptFile) { $Prompt = Get-Content -Raw -Encoding UTF8 $PromptFile }
    if (-not $Prompt -and $piped.Count) { $Prompt = $piped -join "`n" }
    if (-not $Prompt) { Write-Error 'Provide a prompt via -Prompt, -PromptFile, or the pipeline.'; exit 2 }

    New-Item -ItemType Directory -Force $LogDir | Out-Null
    $stamp = (Get-Date -Format 'yyyyMMdd-HHmmss-fff') + '-' + (Get-Random -Maximum 9999)
    $last = Join-Path $LogDir "$stamp-last.md"
    $log  = Join-Path $LogDir "$stamp-full.log"

    $codexArgs = @('exec', '-m', $Model, '-c', "model_reasoning_effort=`"$Effort`"",
                   '-c', 'approval_policy="never"',
                   '-c', "sandbox_mode=`"$Sandbox`"",
                   '-s', $Sandbox, '-C', $Dir, '--skip-git-repo-check',
                   '--color', 'never', '--json', '-o', $last)
    # Windows: Codex silently falls back to read-only if the sandbox fails to start
    if ($IsWindows -or $env:OS -eq 'Windows_NT') { $codexArgs += @('-c', 'windows.sandbox="unelevated"') }
    foreach ($img in $Image) { $codexArgs += @('-i', $img) }
    $codexArgs += '-'   # Read the prompt from stdin to avoid quoting and escaping issues

    $sw = [Diagnostics.Stopwatch]::StartNew()
    $OutputEncoding = [Text.Encoding]::UTF8
    $Prompt | & codex @codexArgs *> $log
    $code = $LASTEXITCODE
    $sw.Stop()

    $thread = $null; $usage = $null
    foreach ($line in Get-Content $log -Encoding UTF8) {
        if (-not $thread -and $line -match '"thread_id":"([^"]+)"') { $thread = $Matches[1] }
        if ($line -like '*"turn.completed"*') { try { $usage = ($line | ConvertFrom-Json).usage } catch {} }
    }
    $tok = if ($usage) { 'tok in={0} cached={1} out={2} reason={3}' -f $usage.input_tokens, $usage.cached_input_tokens, $usage.output_tokens, $usage.reasoning_output_tokens } else { 'tok ?' }

    "[cloudex $Model/$Effort | exit=$code | $([int]$sw.Elapsed.TotalSeconds)s | $tok | thread=$thread | log=$log]"
    if (Test-Path $last) { Get-Content -Raw -Encoding UTF8 $last }
    else { 'No final message. Log tail:'; Get-Content $log -Tail 30 }

    # Usage limits are available only in the persistent Codex session log (~/.codex/sessions)
    if ($thread) {
        $codexHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }
        $roll = Get-ChildItem (Join-Path $codexHome 'sessions') -Recurse -Filter "*$thread*.jsonl" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($roll) {
            $lim = & (Join-Path $PSScriptRoot 'cloudex-limits.ps1') -Path $roll.FullName 2>$null
            if ($lim) { '[limit] ' + (($lim | Select-Object -Skip 1) -join ' || ') }
        }
    }
    exit $code
}
