# cloudex

A benchmarked workflow (skill) for Claude Code and OpenAI Codex. To **save tokens**, Claude plans and reviews while lower-cost models do the hands-on work at a tier suited to the workload.

To install on a new PC, tell your agent "install cloudex from https://github.com/uzeyirturanyilmaz/cloudex".

- **Model tiers:** light → standard → heavy → max. Each task goes to the cheapest reliable model.
- **Design template and review loop:** the orchestrator captures screenshots and sends them to Codex for review and revision.
- **Usage tracking:** track Codex's 5-hour and weekly limits separately from Claude usage and stop at about 85%.
- **Verification rules:** relay everything the sub-agent says it could not verify.

Model tiers and design defaults come from benchmarks: [bench/RESULTS.md](bench/RESULTS.md),
[bench/DESIGN-RESULTS.md](bench/DESIGN-RESULTS.md).

## Modes

The installing agent checks the environment and picks a mode:

| Installer | Environment | Mode | What happens |
|---|---|---|---|
| Claude Code | Codex installed and signed in | `claude+codex` | Claude plans and Codex (GPT) executes, saving the most tokens |
| Claude Code | Codex missing | `claude-only` | Claude sub-agents do the work (haiku / sonnet / opus) |
| Claude Code | Codex installed, signed out | `claude-only` (temporary) | The agent asks the user |
| Codex | — | `codex-host` | Codex does the work directly using the cloudex rules |

## Installation

Give your agent this repository and say **"install this."** The agent reads [INSTALL.md](INSTALL.md) and asks you if needed.

Manual installation (Windows, PowerShell):

```powershell
git clone https://github.com/uzeyirturanyilmaz/cloudex "$env:TEMP\cloudex-pkg"
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:TEMP\cloudex-pkg\install.ps1" -Agent claude -Test
```

Use `-Agent codex` to install for Codex. The installer flags missing prerequisites (`[?]`, `[X]`) and leaves downloads and installs to you.

**Requirements:** Windows and PowerShell 5.1 or 7. Codex modes also need Node.js, Codex CLI, and `codex login`.
Optional: Python for benchmarks, and Edge or Chrome with Pillow for design screenshots.

## Repository layout

| Path | Contents |
|---|---|
| `SKILL.md` / `SKILL.codex.md` | Skill instructions for Claude and Codex |
| `install.ps1`, `INSTALL.md` | Installer and agent instructions |
| `config/tiers.json` | Tier → model/effort mapping |
| `scripts/` | Codex task wrapper, limit reader, screenshot tool, and `cloudex-design-review.ps1` for orchestrated screenshot reviews |
| `templates/design-brief.md` | Design brief template |
| `bench/` | Benchmark tasks, grader, and results |
