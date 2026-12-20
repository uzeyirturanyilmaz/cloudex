---
name: cloudex
description: Use for any multi-step coding work (implement, fix, refactor, test, search a codebase) — Claude plans and reviews, OpenAI Codex (GPT) sub-agents do the hands-on work to save Claude tokens, with the model tier chosen by workload and Codex limits. Also when the user says "codex'e ver" ("give it to codex"), "GPT yapsın" ("let GPT do it"), or "cloudex", asks about Codex/GPT limits, or asks to install or set up cloudex on a new PC.
---

# cloudex — Claude plans, Codex executes

Save Claude tokens by keeping conversation, planning, task breakdown, decisions, final review,
and external actions (commits, PRs, publishing, messages) with Claude. Delegate file reads and writes,
coding, test runs, and trial and error to Codex.

Package root: `$HOME\.claude\skills\cloudex` (called `$CX` below).

## Mode (read first)

Read `mode` in `$CX\config\mode.json`:
- **claude+codex** → Follow this entire file. Codex executes the work. This is the default and preferred mode.
- **claude-only** → Codex is unavailable. Follow "Claude mode" and skip Codex calls, `cloudex-task.ps1`, Codex
  limits, and benchmarks. Keep using the brief, verification rules, design template, and review loop.
- If the file is missing, or it says claude+codex but `codex` fails or is signed out, use claude-only
  for this session and tell the user in one line. To fix Codex, run `install.ps1 -Agent claude -Mode claude+codex`.

## Calling Codex

```powershell
& "$HOME\.claude\skills\cloudex\scripts\cloudex-task.ps1" -Tier light -Dir <project> -Prompt "<task>"
```
- For long prompts, use `-PromptFile <file>` or pipe the prompt in. `-Model` and `-Effort` override the tier.
- Output includes one status line (model, time, tokens, thread, log path), Codex's final message, and a `[limit]` line.
  Read the log only if something fails or looks wrong.
- For read-only research or review, use `-Sandbox read-only`. For images, use `-Tier vision -Image <png>`.
- Set the PowerShell `timeout` to 600000. Use `run_in_background` for long tasks.
- Call independent subtasks that touch different files in parallel in the same message.
  Keep each file assigned to at most one Codex instance at a time.

## Model tiers (`$CX\config\tiers.json`, benchmarks in `$CX\bench\RESULTS.md`)

| Tier | Model / effort | When to use it |
|---|---|---|
| light | gpt-6-luna / low | **Default** for bug fixes, features, tests, searches, and summaries |
| standard | gpt-6-luna / medium | When light fails or the work is ambiguous or multi-step |
| heavy | gpt-6.2-sol / medium | When standard fails, or for multi-file refactors and difficult bugs |
| max | gpt-6.3-astra / medium | Last resort and all design work (see below). Uses the allowance fastest |
| vision | gpt-6.1-terra / low | Screenshot and UI review. Also the fastest model |

All models scored 100% on four tasks of increasing difficulty, and luna barely used any of the allowance.
**Start with the cheapest tier. On failure, fix the prompt before escalating.** A failure means a test fails,
Codex says it could not do or see something, or the result misses the request.
- On the first failure, check the log, fix the prompt (for example, add missing context or clarify acceptance criteria), and retry at the same tier.
- If the same approach fails twice for the same reason, move up one tier or change the approach. If blocked,
  tell the user what failed and what would unblock it.
Luna sometimes answers without tools. Tell it to read the file or run the command first.

## Design work (websites, app screens, dashboards, visual interfaces)

Two blind tests on 2026-12-20, judged by the user (details in `$CX\bench\DESIGN-RESULTS.md`):
1. Seven contestants, 21 designs. **gpt-6.3-astra / medium won 12 of 12.** Claude Haiku and Sonnet placed last.
2. Five realistic projects, Opus (Claude sub-agent) vs. astra, with the same prompt and screenshot review loop.
   **astra 4–1 Opus** (Opus won only Liquid Glass). Opus used about 528k Claude tokens across five designs.
   Astra used about 35% of the 5-hour Codex allowance and 5% of the weekly allowance. It won more designs and used zero Claude tokens.

Rules:
- Use `-Tier max` (astra/medium) for design. Exclude luna, terra, Sonnet, and Haiku from design work.
- Build the prompt with `$CX\templates\design-brief.md`. Start with the project brief (client, audience,
  content, requirements, target dimensions), then add the template. `<TOOL>` = `$CX\scripts\cloudex-screenshot.ps1`.
- Require at least two screenshot review and revision rounds. This made the difference in the tests.
- Let the model choose the fonts. Google Fonts are allowed. Avoid requiring system fonts.
- Offer design guidance as inspiration. Skip aesthetic checklists, which hurt benchmark results.
- The user disliked visually interesting layouts that were awkward to use (such as a festival schedule with
  a vertical time grid) and experimental fonts that hurt readability (such as a distressed headline).
  The user liked strong illustrations and colors.
- Use an Opus sub-agent for design only when astra is at its limit (see the thresholds) or the user specifically asks.
  Its quality is close, and it consumes Claude tokens.
- Astra uses the allowance quickly. Check usage before major design work and tell the user if 5-hour usage is ≥ 70%.

## Claude sub-agents (Agent tool, `model` parameter)

The user also allowed Claude models. Haiku and Sonnet scored 100% in the benchmark, but each task used
about 55–63k Claude tokens (zero with Codex). Use Claude sub-agents only when needed:
- When Codex approaches its limit, at ≥ 85% over 5 hours or ≥ 90% weekly, shift coding work to a Claude sub-agent.
- When the task requires Claude tools (artifacts, browser, MCP connectors, or this conversation's context).
- For simple reads and searches, use `haiku` (Explore). For complex work, use `sonnet`, which was faster and used fewer tokens in the benchmark.

## Claude mode (only when mode = claude-only)

Claude sub-agents do the work via the Agent tool (`$CX\config\tiers.json` → `claude_tiers`):

| Tier | Model | When to use it |
|---|---|---|
| light | haiku | Search, summarize files, make simple edits, or run tests |
| standard | sonnet | Default for coding |
| heavy | sonnet → opus if it fails | Multi-file refactors and difficult bugs |
| max / design | opus | All design work and last-resort tasks |

- Use the same tier escalation and stop retrying an approach after two failures for the same reason. Use the brief structure below.
- For design, use opus with `$CX\templates\design-brief.md` and the screenshot review loop (`$CX\scripts\cloudex-screenshot.ps1`,
  then open each screenshot with Read). Haiku and Sonnet placed last in the benchmark without this review loop.
- Claude sub-agents use Claude tokens. Keeping the main context small and using cheaper tiers such as Haiku saves tokens.
  Check the limit with `get_usage` before major work and report the difference before and after each sub-agent task.
- If Codex is installed later, suggest switching to claude+codex to save Claude tokens.

## Usage limits

Track Codex (ChatGPT plan) and Claude usage separately.
- Every Codex call prints a `[limit]` line. `& "$CX\scripts\cloudex-limits.ps1"` shows usage as of the last Codex call.
  Check it before delegating major work and avoid the `max` tier near the limit.
- For Claude, `get_usage` (ccd_session_mgmt) shows 5-hour and weekly usage. Read both before and after each Claude sub-agent runs
  and report the difference. A baseline is required to determine the sub-agent's usage.
- **Stop at a clean point around 85%** for either limit. Leave changes in a consistent state and tell the
  user where you stopped and what comes next. Suggest switching to the other provider if one hits its limit
  and let the user decide.

## Prompt rules (brief structure)

Codex cannot see this conversation. Make each brief self-contained and concise:
1. **Goal.** One to three sentences, plus relevant files or directories.
2. **Hard rules.** Project requirements (see the AGENTS.md note below).
3. **Restrictions.** For example, leave tests and version numbers alone, skip deployment, pushes, and publishing,
   and leave out-of-scope files untouched.
4. **Acceptance criteria.** Specify the command or test that must pass.
5. **Current documentation.** For an API, SDK, or framework, ask Codex to check the official docs for the project's version.
   Ask it to say what remains uncertain if it cannot access the docs.
6. **Report.** "When done, use at most five lines for changed files, test counts, and anything you could not verify."

**AGENTS.md:** Codex reads project rules from `AGENTS.md`. It cannot see rules found only in `CLAUDE.md`.
If AGENTS.md is missing, copy the relevant rules into item 2 of the brief and suggest creating an AGENTS.md
from CLAUDE.md or adding a short AGENTS.md pointing to it. Get user approval before creating the file.

## Verification

Verify Codex's completion claim by running the test or command yourself or doing a targeted check with `git diff --stat`.
Avoid reading every file. For critical work, get a second opinion at another tier with `-Sandbox read-only`.
Relay everything Codex says it could not verify and report it as unverified.

## Installation and transfer

- On a new computer, when asked to install a provided ZIP, extract it to a temporary folder and follow `cloudex\INSTALL.md`
  (summary: `powershell -NoProfile -ExecutionPolicy Bypass -File <folder>\cloudex\install.ps1 -Agent claude -Test`.
  Ask the user about `[?]` lines, then rerun with `-Mode` based on the answer).
- Export the package with `& "$CX\export.ps1" -OutFile <path>\cloudex.zip`.
- To benchmark models again, run `& "$CX\bench\run-bench.ps1"`. Runs are sequential and use the allowance. Check usage first.
  Then update `config\tiers.json` and `bench\RESULTS.md` from `bench\results\<latest>\summary.md`.
