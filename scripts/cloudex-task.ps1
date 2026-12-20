<#
cloudex: runs Codex as a sub-agent for Claude.
Prints a status line, the final Codex message, and file change and usage summaries.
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
    [Parameter(ValueFromPipeline = $true)] [string]$InputText,
    [switch]$Network,
    [switch]$NoPreamble,
    [switch]$KeepTmp
)
begin {
    try { [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false) } catch {}
    $OutputEncoding = [Text.UTF8Encoding]::new($false)
    $piped = New-Object System.Collections.Generic.List[string]

    function Get-PathHash([string]$Path) {
        $sha = [Security.Cryptography.SHA1]::Create()
        try {
            $hash = $sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($Path.ToLowerInvariant()))
            [BitConverter]::ToString($hash).Replace('-', '').ToLowerInvariant()
        } finally {
            $sha.Dispose()
        }
    }

    function Enter-TempLock([Threading.Mutex]$Mutex) {
        try { $null = $Mutex.WaitOne() }
        catch [Threading.AbandonedMutexException] { } # The lock is acquired even if its previous owner exited.
    }

    function Get-CodexWorkingDirectory([string]$RealDir, [string]$LinkHome = $HOME) {
        if ($RealDir -cmatch '^[\x00-\x7F]*$') { return $RealDir }

        try {
            $linkRoot = if ($LinkHome -cmatch '^[\x00-\x7F]*$') {
                Join-Path $LinkHome '.cloudex\links'
            } else {
                Join-Path "$env:SystemDrive\" 'cloudex-links'
            }
            $leaf = (Split-Path -Leaf $RealDir) -replace '[^a-zA-Z0-9._-]', '_'
            $suffix = (Get-PathHash $RealDir).Substring(0, 8)
            $link = Join-Path $linkRoot "$leaf-$suffix"
            [IO.Directory]::CreateDirectory($linkRoot) | Out-Null
            $existing = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
            if ($existing) {
                if ($existing.LinkType -ne 'Junction') {
                    throw "The junction path is occupied by a non-junction: $link"
                }
                $target = [string]($existing.Target | Select-Object -First 1)
                if ($target.TrimEnd('\') -ne $RealDir.TrimEnd('\')) {
                    # Unlink only the junction. Never recurse into its target.
                    [IO.Directory]::Delete($link)
                    $existing = $null
                }
            }
            if (-not $existing) {
                try {
                    New-Item -ItemType Junction -Path $link -Target $RealDir -ErrorAction Stop | Out-Null
                } catch {
                    # Another run may have created the same junction after the initial check.
                    $created = Get-Item -LiteralPath $link -Force -ErrorAction SilentlyContinue
                    if ($created.LinkType -ne 'Junction' -or
                        ([string]($created.Target | Select-Object -First 1)).TrimEnd('\') -ne $RealDir.TrimEnd('\')) { throw }
                }
            }
            Write-Host "[cloudex] non-ASCII path; Codex works via junction $link -> $RealDir"
            return $link
        } catch {
            Write-Warning "Could not create a Codex junction for '$RealDir': $($_.Exception.Message). Using the original path."
            return $RealDir
        }
    }

    function Get-FileSnapshot([string]$RealDir) {
        $ignored = '.git', 'node_modules', '.venv', 'venv', '__pycache__', '.cloudex-tmp'
        $prefix = $RealDir.TrimEnd('\') + '\'
        $files = @{}
        $dirs = [Collections.Generic.Stack[string]]::new()
        $dirs.Push($RealDir)
        try {
            while ($dirs.Count) {
                Get-ChildItem -LiteralPath ($dirs.Pop()) -Force -ErrorAction Stop | ForEach-Object {
                    if ($_.PSIsContainer) {
                        if ($_.Name -notin $ignored -and -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                            $dirs.Push($_.FullName)
                        }
                    } else {
                        if ($files.Count -ge 20000) { throw 'more than 20000 files' }
                        $files[$_.FullName.Substring($prefix.Length)] = @{
                            LastWriteTimeUtc = $_.LastWriteTimeUtc
                            Length = $_.Length
                        }
                    }
                }
            }
            return $files
        } catch {
            Write-Host "[changes] Detection skipped: $($_.Exception.Message)"
        }
    }
}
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

    $realDir = (Resolve-Path -LiteralPath $Dir -ErrorAction Stop).ProviderPath
    if (-not [IO.Directory]::Exists($realDir)) { Write-Error "Not a project directory: $Dir"; exit 2 }
    $workingDir = Get-CodexWorkingDirectory $realDir
    if ($Sandbox -ne 'read-only') {
        if (-not $NoPreamble) {
            $preamble = "cloudex run rules: Implement the task in this run. Reading or planning and then stopping counts as failure. Write every change to disk and re-open the changed files to confirm before you report. Complete every requested item (all tests, all functions); if something cannot be done, list it under 'Not done' with the reason. Put scratch and temp files in .cloudex-tmp\ inside the working directory; it is deleted after the run. In Windows PowerShell, read and write text files with -Encoding UTF8."
            $Prompt = "$preamble`n`n$Prompt"
        }
        $before = Get-FileSnapshot $realDir
    }

    New-Item -ItemType Directory -Force $LogDir | Out-Null
    $stamp = (Get-Date -Format 'yyyyMMdd-HHmmss-fff') + '-' + (Get-Random -Maximum 9999)
    $last = Join-Path $LogDir "$stamp-last.md"
    $log  = Join-Path $LogDir "$stamp-full.log"

    $codexArgs = @('exec', '-m', $Model, '-c', "model_reasoning_effort=`"$Effort`"",
                   '-c', 'approval_policy="never"',
                   '-c', "sandbox_mode=`"$Sandbox`"",
                   '-s', $Sandbox, '-C', $workingDir, '--skip-git-repo-check',
                   '--color', 'never', '--json', '-o', $last)
    # Windows: Codex silently falls back to read-only if the sandbox fails to start
    if ($IsWindows -or $env:OS -eq 'Windows_NT') { $codexArgs += @('-c', 'windows.sandbox="unelevated"') }
    $netStatus = ''
    if ($Network) {
        $codexArgs += @('-c', 'sandbox_workspace_write.network_access=true')
        $netStatus = ' | net=on'
    }
    foreach ($img in $Image) { $codexArgs += @('-i', $img) }
    $codexArgs += '-'   # Read the prompt from stdin to avoid quoting and escaping issues

    $tmpDir = Join-Path $workingDir '.cloudex-tmp'
    $tempLock = [Threading.Mutex]::new($false, "cloudex-temp-$(Get-PathHash $realDir)")
    $tempLease = $null
    $savedEnv = @{}
    $childEnv = @{ TEMP = $tmpDir; TMP = $tmpDir; PYTHONUTF8 = '1'; PYTHONIOENCODING = 'utf-8' }
    $savedErrorAction = $ErrorActionPreference
    $sw = [Diagnostics.Stopwatch]::StartNew()
    try {
        Enter-TempLock $tempLock
        try {
            $tmpItem = Get-Item -LiteralPath $tmpDir -Force -ErrorAction SilentlyContinue
            if ($tmpItem -and ($tmpItem.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                throw "Cannot use a link as the Codex temp directory: $tmpDir"
            }
            [IO.Directory]::CreateDirectory($tmpDir) | Out-Null
            $leasePath = Join-Path $tmpDir ('.cloudex-run-' + [guid]::NewGuid().ToString('N') + '.lock')
            $tempLease = [IO.FileStream]::new($leasePath, 'CreateNew', 'Write', 'None', 1, 'DeleteOnClose')
        } finally {
            $tempLock.ReleaseMutex()
        }
        foreach ($name in $childEnv.Keys) {
            $savedEnv[$name] = [Environment]::GetEnvironmentVariable($name)
            [Environment]::SetEnvironmentVariable($name, $childEnv[$name])
        }
        # Windows PowerShell can surface native stderr as PowerShell errors.
        $ErrorActionPreference = 'Continue'
        $Prompt | & codex @codexArgs *>&1 | Out-File -LiteralPath $log -Encoding UTF8 -ErrorAction Stop
        $code = $LASTEXITCODE
    } finally {
        $sw.Stop()
        $ErrorActionPreference = $savedErrorAction
        foreach ($name in $savedEnv.Keys) {
            [Environment]::SetEnvironmentVariable($name, $savedEnv[$name])
        }
        if ($tempLease) {
            Enter-TempLock $tempLock
            try {
                $tempLease.Dispose()
                [IO.File]::Delete($leasePath)
                if (-not $KeepTmp -and [IO.Directory]::Exists($tmpDir)) {
                    $activeRun = $false
                    foreach ($marker in [IO.Directory]::GetFiles($tmpDir, '.cloudex-run-*.lock')) {
                        try {
                            # A running task holds an exclusive handle. Unlocked markers are stale.
                            $probe = [IO.File]::Open($marker, 'Open', 'Read', 'None')
                            $probe.Dispose()
                        } catch [IO.IOException] {
                            $activeRun = $true
                            break
                        }
                    }
                    if (-not $activeRun) { [IO.Directory]::Delete($tmpDir, $true) }
                }
            } catch {
                Write-Warning "Could not remove Codex temp directory '$tmpDir': $($_.Exception.Message)"
            } finally {
                $tempLock.ReleaseMutex()
            }
        }
        $tempLock.Dispose()
    }

    $thread = $null; $usage = $null
    foreach ($line in Get-Content $log -Encoding UTF8) {
        if (-not $thread -and $line -match '"thread_id":"([^"]+)"') { $thread = $Matches[1] }
        if ($line -like '*"turn.completed"*') { try { $usage = ($line | ConvertFrom-Json).usage } catch {} }
    }
    $tok = if ($usage) { 'tok in={0} cached={1} out={2} reason={3}' -f $usage.input_tokens, $usage.cached_input_tokens, $usage.output_tokens, $usage.reasoning_output_tokens } else { 'tok ?' }

    "[cloudex $Model/$Effort | exit=$code | $([int]$sw.Elapsed.TotalSeconds)s | $tok${netStatus} | thread=$thread | log=$log]"
    if (Test-Path $last) { Get-Content -Raw -Encoding UTF8 $last }
    else { 'No final message. Log tail:'; Get-Content $log -Tail 30 -Encoding UTF8 }

    if ($null -ne $before) {
        $after = Get-FileSnapshot $realDir
        if ($null -ne $after) {
            $changed = @(foreach ($path in $after.Keys) {
                $old = $before[$path]
                $new = $after[$path]
                if (-not $old -or $old.LastWriteTimeUtc -ne $new.LastWriteTimeUtc -or $old.Length -ne $new.Length) {
                    $path
                }
            }
            foreach ($path in $before.Keys) {
                if (-not $after.ContainsKey($path)) { $path }
            })
            if ($changed.Count) {
                $shown = @($changed | Sort-Object | Select-Object -First 8)
                if ($changed.Count -gt 8) { $shown += '...' }
                "[changes] $($changed.Count) file(s): $($shown -join ', ')"
            } else {
                '[!] NO FILES CHANGED - the task was probably not implemented. Check, then retry with a clearer prompt or one tier up.'
            }
        }
    }

    # Usage limits are available only in the persistent Codex session log (~/.codex/sessions)
    if ($thread) {
        $codexHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }
        $roll = Get-ChildItem (Join-Path $codexHome 'sessions') -Recurse -Filter "*$thread*.jsonl" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($roll) {
            $lim = & (Join-Path $PSScriptRoot 'cloudex-limits.ps1') -Path $roll.FullName 2>$null
            if ($lim) { '[limit] ' + (($lim | Select-Object -Skip 1) -join ' || ') + ' (this run)' }
        }
    }
    exit $code
}
