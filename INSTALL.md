# Install cloudex

cloudex is a benchmarked workflow for AI coding agents. It provides model selection by workload,
a design template and screenshot review tool, usage tracking, and verification rules. It supports Claude Code and Codex.

## For the installing agent (when asked to "install this")

1. Locate the package. It can arrive in three ways:
   - a) **GitHub link** (https://github.com/uzeyirturanyilmaz/cloudex). Run `git clone https://github.com/uzeyirturanyilmaz/cloudex "$env:TEMP\cloudex-pkg"`. If Git is unavailable, download https://github.com/uzeyirturanyilmaz/cloudex/archive/refs/heads/main.zip and extract it. The extracted folder is `cloudex-main`.
   - b) **ZIP file** containing a `cloudex\` folder. Extract it to a temporary folder, for example with `Expand-Archive cloudex.zip $env:TEMP\cloudex-pkg`.
   - c) **Already extracted folder**. Use it directly.

   Run `install.ps1` from the folder that contains it. Use the repository root for a clone, `cloudex-main` for the GitHub archive, or the inner `cloudex\` folder for the packaged ZIP.
2. **Identify which agent you are**, read `<package folder>\install.ps1`, then run the matching command:
   - **Claude Code:**
     `powershell -NoProfile -ExecutionPolicy Bypass -File "<package folder>\install.ps1" -Agent claude -Test`
   - **Codex:**
     `powershell -NoProfile -ExecutionPolicy Bypass -File "<package folder>\install.ps1" -Agent codex -Test`
3. The script checks the environment and selects a mode:

   | Installer | Environment | Mode | What happens |
   |---|---|---|---|
   | Claude | Codex installed and signed in | claude+codex | Claude plans and Codex executes, saving the most tokens |
   | Claude | Codex missing | claude-only | Claude sub-agents do the work (haiku/sonnet/opus) |
   | Claude | Codex installed, signed out | claude-only (temporary) | The agent asks the user |
   | Codex | — | codex-host | Codex does the work directly using the cloudex rules |

4. Follow the status lines:
   - `[?]` → **ask the user** (one question, recommended option first). Based on the answer, rerun the script
     with `-Mode claude+codex` or `-Mode claude-only`.
   - `[X]` → the user must take action, such as signing in. The user handles passwords and sign-in in their own terminal.
   - `[!]` → warning. Installation continues.

   The installer never downloads or installs prerequisites. Install missing dependencies such as Codex, Node.js, or Pillow only with user approval.
5. Briefly tell the user which mode was installed and what is still missing. The skill loads in a new session.
6. Optional: In modes that use Codex, `-Bench` benchmarks this account's models again and uses part of the usage allowance.

## For manual installation

From the folder where you extracted the package, run this to install for Claude Code:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\cloudex\install.ps1 -Agent claude -Test
```

Use `-Agent codex` to install for Codex. Requires Windows and PowerShell 5.1 or 7.
Codex modes require Node.js, Codex CLI, and `codex login` with a ChatGPT account.
Optional: Python for benchmarks, and Edge or Chrome with Python Pillow for design screenshots.

## Export the package again

```powershell
& "$HOME\.claude\skills\cloudex\export.ps1" -OutFile "$HOME\Desktop\cloudex.zip"
```
