---
name: cloudex
description: Use for multi-step coding and design work (implement, fix, refactor, test, websites, app screens, dashboards) and when the user asks about Codex usage limits or model choice. Gives tested model/effort choices per workload, a design brief template with a mandatory render-and-review loop, limit tracking, and verification rules. Also when the user says "cloudex" or asks to install cloudex.
---

# cloudex (Codex edition) — benchmarked settings and rules by workload

In this mode (`codex-host`), Codex does the work directly. The rules come from coding benchmarks and
two blind design tests. The package root (`$CX` below) is `$CODEX_HOME\skills\cloudex`, or
`~\.codex\skills\cloudex` if `CODEX_HOME` is unset.

## Choosing a model and effort (benchmarks in `$CX\bench\RESULTS.md` and `$CX\bench\DESIGN-RESULTS.md`)

| Work | Model / effort | Why |
|---|---|---|
| Routine coding, bug fixes, tests, and searches | gpt-6-luna / low | All models scored 100% on coding tests and luna barely used the allowance |
| Ambiguous or multi-step coding | gpt-6-luna / medium | When luna/low fails |
| Difficult bugs and multi-file refactors | gpt-6.2-sol / medium | When luna falls short |
| All design work | gpt-6.3-astra / medium | Won 12–0 and beat Claude Opus 4–1 in blind tests |
| Screenshot and UI review | gpt-6.1-terra / low | Supports images and is the fastest model |

If you can change your settings (for example, with `match-settings-to-the-task`), match them to the work.
Otherwise, tell the user the recommended model in one line. The installer substitutes similar models
for unavailable ones. Use the `tiers` in `$CX\config\tiers.json`.

Start at the cheapest tier. After the first failure, find the cause and adjust your approach. If the
same approach fails twice for the same reason, move up a tier or change the approach. If blocked,
tell the user what failed and what would unblock it.

## Design work

- Use `$CX\templates\design-brief.md`. Start with the project brief (client, audience, content, requirements,
  target dimensions), then add the template. Skip aesthetic checklists, which hurt benchmark results.
- **Review and revise at least twice**. Take a screenshot with `& "$CX\scripts\cloudex-screenshot.ps1" -Html <index.html> -Out <png> -W <width> -H <height> [-Full]`,
  inspect it, and revise. This made the difference in the blind tests.
- If your sandbox blocks the browser, network, GPU, or desktop, ask the user to approve running the
  blocked command outside the sandbox. An orchestrator outside the sandbox can use
  `$CX\scripts\cloudex-design-review.ps1` to capture screenshots and send them to Codex for review.
- Choose typefaces that suit the project. Google Fonts are allowed. Look beyond system fonts and avoid
  experimental effects that hurt readability.
- The user liked strong illustrations and colors and disliked awkward "clever" layouts and generic AI design
  patterns (purple or blue gradients, gradient text, emoji icons, centered heading with a pill badge and a
  three-card grid, and stock copy).

## Working rules

- Project rules are in `AGENTS.md`. If it is missing and `CLAUDE.md` exists, read it and suggest creating
  AGENTS.md from it. Get approval before creating the file.
- Leave unrelated files, test strictness, and version numbers alone. Deploy, push, or publish only when
  the user asks.
- Before using an API, SDK, or framework, read the official docs for the project's version. If you cannot
  access the docs, say what remains uncertain.
- Run the test or command and report the counts. Clearly identify anything you could not verify.

## Usage limits

- `& "$CX\scripts\cloudex-limits.ps1"` shows 5-hour and weekly Codex usage as of the last call.
- Astra/medium uses the allowance quickly (five designs used about 35% of the 5-hour limit). Check before
  major design work and tell the user if 5-hour usage is ≥ 70%.
- Stop at a clean point around 85%. Leave changes in a consistent state and tell the user where you stopped and what comes next.

## If Claude Code is also installed

If `claude` is available on this computer, tell the user in one line that installing cloudex for Claude
(`install.ps1 -Agent claude`) saves the most tokens. Claude plans and reviews, while Codex does the work.
Call Claude only if the user asks.

## Installation and transfer

- Export with `& "$CX\export.ps1" -OutFile <path>\cloudex.zip`. For installation, see `cloudex\INSTALL.md`.
