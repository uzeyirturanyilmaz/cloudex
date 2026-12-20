<#
Scores a workspace against the task's hidden tests. Output: {"passed":n,"total":m,"fails":[...]}
  & grade.ps1 -Task t2-pricing -Dir C:\...\workspace
#>
param([Parameter(Mandatory)] [string]$Task, [Parameter(Mandatory)] [string]$Dir)
$test = Join-Path $PSScriptRoot "tasks\$Task\hidden_test.py"
$py = if (Get-Command python -ErrorAction SilentlyContinue) { 'python' } else { 'py' }
$job = Start-Job { param($py, $test, $dir) $env:PYTHONIOENCODING = 'utf-8'; $env:PYTHONDONTWRITEBYTECODE = '1'; & $py -I $test $dir 2>&1 } -ArgumentList $py, $test, $Dir
if (Wait-Job $job -Timeout 60) { $out = Receive-Job $job } else { Stop-Job $job; $out = '{"passed":0,"total":1,"fails":["timed out"]}' }
Remove-Job $job -Force
$line = $out | Where-Object { "$_" -like '{*' } | Select-Object -Last 1
if (-not $line) { $line = (@{ passed = 0; total = 1; fails = @(("$out" -split "`n" | Select-Object -Last 3) -join ' ') } | ConvertTo-Json -Compress) }
$line
