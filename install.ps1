<#
Installs cloudex. The installing agent runs this from the extracted package folder and identifies itself:
  Claude Code: powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1 -Agent claude -Test
  Codex:       powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1 -Agent codex -Test

Modes (written to config/mode.json):
  claude+codex : Claude plans and Codex (GPT) executes. Claude installs, and Codex is installed and signed in.
  claude-only  : Codex is unavailable. Claude sub-agents (haiku/sonnet/opus) do the work.
  codex-host   : Codex installs and does the work directly using cloudex rules and tools.
-Mode auto (default) checks the environment. For a [?] line, the agent asks the user and reruns with -Mode.

What the installer does:
 1. Copies the package to the skill directory (Claude: ~/.claude/skills/cloudex, Codex: ~/.codex/skills/cloudex).
 2. Checks for the Codex CLI and sign-in, and reports any steps the user needs to take.
 3. Verifies Codex models and substitutes similar models when needed.
 4. -Test runs a small end-to-end check for the mode. -Bench benchmarks Codex models again.
#>
param(
    [ValidateSet('claude', 'codex')] [string]$Agent = 'claude',
    [ValidateSet('auto', 'claude+codex', 'claude-only', 'codex-host')] [string]$Mode = 'auto',
    [switch]$Test, [switch]$Bench, [string]$Target
)
try { [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false) } catch {}
$OutputEncoding = [Text.UTF8Encoding]::new($false)

$ErrorActionPreference = 'Stop'
$src = $PSScriptRoot
$codexHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }
if (-not $Target) { $Target = if ($Agent -eq 'codex') { Join-Path $codexHome 'skills\cloudex' } else { Join-Path $HOME '.claude\skills\cloudex' } }
$dst = $Target
$ok = $true
function Say($sym, $msg) { Write-Host ("[{0}] {1}" -f $sym, $msg) }

# 1. Copy the package
if ((Resolve-Path $src).Path.TrimEnd('\') -ne [IO.Path]::GetFullPath($dst).TrimEnd('\')) {
    if (Test-Path $dst) {
        $bak = "$dst.bak-$(Get-Date -Format yyyyMMddHHmmss)"
        Move-Item $dst $bak
        Say '!' "Backed up the previous installation: $bak"
    }
    New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
    Copy-Item $src $dst -Recurse
    Say 'OK' "Copied to: $dst"
} else { Say 'OK' "Already in place: $dst" }
Get-ChildItem $dst -Recurse -File | Unblock-File -ErrorAction SilentlyContinue

# Enable the Codex skill instructions for Codex installs and keep the Claude version as a backup
if ($Agent -eq 'codex' -and (Test-Path (Join-Path $dst 'SKILL.codex.md'))) {
    Move-Item (Join-Path $dst 'SKILL.md') (Join-Path $dst 'SKILL.claude.md') -Force
    Move-Item (Join-Path $dst 'SKILL.codex.md') (Join-Path $dst 'SKILL.md') -Force
    Say 'OK' 'Enabled the Codex skill instructions.'
}

$pol = Get-ExecutionPolicy
if ($pol -in 'Restricted', 'AllSigned') {
    Say '!' "PowerShell execution policy '$pol' prevents scripts from running directly. If the user chooses: Set-ExecutionPolicy -Scope CurrentUser RemoteSigned"
    $ok = $false
}

# 2. Check Codex status
$codexState = 'missing'
$codex = Get-Command codex -ErrorAction SilentlyContinue
if ($codex) {
    $ErrorActionPreference = 'Continue'   # Codex writes status to stderr
    $ver = ((& codex --version 2>&1) | ForEach-Object { "$_" }) -join ' '
    $st = ((& codex login status 2>&1) | ForEach-Object { "$_" }) -join ' '
    $ErrorActionPreference = 'Stop'
    # -match is case-insensitive, so explicitly exclude "Not logged in", which contains "logged in"
    $codexState = if ($st -match 'Logged in' -and $st -notmatch 'not logged in|logged out') { 'ready' } else { 'nologin' }
    Say $(if ($codexState -eq 'ready') { 'OK' } else { '!' }) "Codex: $ver | $st"
} else { Say '!' 'Codex CLI was not found.' }

# 3. Select the mode
if ($Agent -eq 'codex') {
    if ($Mode -notin 'auto', 'codex-host') { Say '!' "Installing for Codex always uses codex-host. Ignored $Mode." }
    $Mode = 'codex-host'
} elseif ($Mode -eq 'auto') {
    switch ($codexState) {
        'ready'   { $Mode = 'claude+codex' }
        'missing' {
            $Mode = 'claude-only'
            Say '!' 'Codex is unavailable. Installing in Claude mode, which uses Claude sub-agents and saves fewer tokens.'
            Say '?' 'ASK THE USER: Codex is missing. Continue in Claude mode [default], or install Codex first? If the user wants Codex, use Node.js to run "npm install -g @openai/codex", then have the user run "codex login" in their own terminal. Rerun this script with -Mode claude+codex.'
        }
        'nologin' {
            $Mode = 'claude-only'
            Say '?' 'ASK THE USER: Codex is installed but signed out. (1) Have the user run "codex login" in their own terminal, then rerun with -Mode claude+codex [recommended to save tokens], or (2) use Claude mode without Codex. The installer has set Claude mode for now.'
        }
    }
} elseif ($Mode -eq 'claude+codex' -and $codexState -ne 'ready') {
    Say 'X' "claude+codex was requested, but Codex is not ready ($codexState). Install Codex and run 'codex login'. The installer has set claude-only for now. Rerun with -Mode claude+codex when Codex is ready."
    $Mode = 'claude-only'; $ok = $false
} elseif ($Mode -eq 'codex-host') {
    $Mode = if ($codexState -eq 'ready') { 'claude+codex' } else { 'claude-only' }
    Say '!' "codex-host is only for Codex installs (-Agent codex). The environment check selected $Mode."
}
@{ mode = $Mode; agent = $Agent; codex = $codexState; installed = (Get-Date -Format 'yyyy-MM-dd HH:mm') } |
    ConvertTo-Json | Set-Content -Encoding UTF8 (Join-Path $dst 'config\mode.json')
Say 'OK' "Mode: $Mode"

# 4. Check for the browser and Pillow used in design screenshot reviews (warn if missing)
$br = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
        "$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
if ($br) { Say 'OK' "Screenshot browser: $br" } else { Say '!' 'Edge or Chrome was not found. The design screenshot tool requires one of them.' }
$ErrorActionPreference = 'Continue'
$pil = (& python -c "import PIL; print(PIL.__version__)" 2>$null)
$ErrorActionPreference = 'Stop'
if ($pil) { Say 'OK' "Python Pillow $pil" } else { Say '!' "Phone-sized screenshots require Python Pillow. With user approval, run pip install pillow." }

# 5. Verify models in modes that use Codex
if ($Mode -in 'claude+codex', 'codex-host') {
    $cache = Join-Path $codexHome 'models_cache.json'
    $tiersPath = Join-Path $dst 'config\tiers.json'
    if (Test-Path $cache) {
        $mc = Get-Content -Raw $cache | ConvertFrom-Json
        $avail = @($(if ($mc.models) { $mc.models } else { $mc }) | Where-Object { $_.visibility -eq 'list' } | ForEach-Object { $_.slug })
        $cfg = Get-Content -Raw -Encoding UTF8 $tiersPath | ConvertFrom-Json
        $changed = $false
        foreach ($p in $cfg.tiers.PSObject.Properties) {
            $m = $p.Value.model
            if ($avail -contains $m) { Say 'OK' ("{0,-9} -> {1}/{2}" -f $p.Name, $m, $p.Value.effort); continue }
            # Try the same family first, then families suited to the tier. The list is newest first.
            $prefs = @{ light = 'luna', 'sol'; standard = 'luna', 'sol'; heavy = 'sol', 'astra'; max = 'astra', 'sol'; vision = 'terra', 'sol' }
            $families = @($m -replace '^gpt-[\d.]+-', '') + @($prefs[$p.Name]) + 'sol'
            $alt = $null
            foreach ($fam in $families) { $alt = $avail | Where-Object { $_ -like "*-$fam" } | Select-Object -First 1; if ($alt) { break } }
            if (-not $alt) { $alt = $avail | Select-Object -First 1 }
            Say '!' ("{0,-9} -> {1} is unavailable on this account. Using {2}" -f $p.Name, $m, $alt)
            $p.Value.model = $alt; $changed = $true
        }
        if ($changed) { $cfg | ConvertTo-Json -Depth 5 | Set-Content -Encoding UTF8 $tiersPath }
    } else {
        Say '!' "No model list found ($cache). Run 'codex' once to create it, then rerun install.ps1."
    }
} else {
    $ct = (Get-Content -Raw -Encoding UTF8 (Join-Path $dst 'config\tiers.json') | ConvertFrom-Json).claude_tiers
    foreach ($p in $ct.PSObject.Properties) { if ($p.Name -ne 'note') { Say 'OK' ("{0,-9} -> Claude {1}" -f $p.Name, $p.Value.model) } }
}

# 6. Test / Bench
if ($Test -and $ok) {
    $d = Join-Path ([IO.Path]::GetTempPath()) "cloudex-test-$(Get-Random)"
    New-Item -ItemType Directory $d | Out-Null
    if ($Mode -eq 'claude+codex') {
        & (Join-Path $dst 'scripts\cloudex-task.ps1') -Tier light -Dir $d -Prompt "Create a file named ok.txt containing only 'cloudex'. Then reply 'done'."
        if ((Test-Path "$d\ok.txt") -and ((Get-Content "$d\ok.txt" -Raw) -match 'cloudex')) { Say 'OK' 'End-to-end test passed. Codex can write files.' }
        else { Say 'X' 'Test failed: Codex could not write the file. Check the log.'; $ok = $false }
    } elseif ($br -and $pil) {
        '<!doctype html><html><body style="margin:0;background:#1d6b4f;color:#fff;font:48px sans-serif">cloudex</body></html>' | Set-Content -Encoding UTF8 "$d\t.html"
        $r = & (Join-Path $dst 'scripts\cloudex-screenshot.ps1') -Html "$d\t.html" -Out "$d\t.png" -W 390 -H 844
        if (Test-Path "$d\t.png") { Say 'OK' 'Screenshot tool works.' } else { Say '!' "Screenshot tool failed: $r" }
        if ($Mode -eq 'claude-only') { Say 'OK' 'Claude sub-agents are tested on the first task because the installer cannot invoke them.' }
    } else { Say '!' 'Skipped the test in this mode because the browser or Pillow is missing.' }
    Remove-Item -Recurse -Force $d -ErrorAction SilentlyContinue
}
if ($Bench -and $ok) {
    if ($Mode -eq 'claude-only') { Say '!' 'Bench only measures Codex models. Skipping in claude-only mode.' }
    else { & (Join-Path $dst 'bench\run-bench.ps1') }
}

$where = if ($Agent -eq 'codex') { 'a new Codex session' } else { 'a new Claude Code session' }
if ($ok) { Say 'OK' "cloudex is ready ($Mode). The skill loads automatically in $where." } else { Say '!' 'Installation completed. Address the issues listed above.' }
