# Blind design test — 2026-12-20

Three tasks (airline website, neighborhood mutual aid app, and flight operations dashboard) × seven contestants = 21 designs.
The user voted on 42 anonymous side-by-side comparisons. Each design appeared four times.
Shared constraints: one HTML file, no external resources, and system fonts. The font constraint weakened the typography.

| Rank | Contestant | Win rate | W–L | Web | Mobile | Dashboard |
|---|---|---|---|---|---|---|
| 1 | Codex gpt-6.3-astra / medium | 100% | 12-0 | 4/4 | 4/4 | 4/4 |
| 2 | Codex gpt-6-luna / low, plain prompt | 58% | 7-5 | 2/4 | 4/4 | 1/4 |
| 2 | Codex gpt-6.2-sol / medium | 58% | 7-5 | 1/4 | 3/4 | 3/4 |
| 4 | Codex gpt-6-luna / low, guided prompt | 42% | 5-7 | 2/4 | 2/4 | 1/4 |
| 4 | Codex gpt-6.1-terra / low | 42% | 5-7 | 2/4 | 1/4 | 2/4 |
| 6 | Claude Haiku (sub-agent) | 33% | 4-8 | 1/4 | 0/4 | 3/4 |
| 7 | Claude Sonnet (sub-agent) | 17% | 2-10 | 2/4 | 0/4 | 0/4 |

- Codex beat Claude sub-agents 17–5.
- With the same model and task, guided prompts won 2–1 head-to-head. Plain prompts scored higher overall. The test did not establish a benefit from guidance.
- Astra and 6.2-sol opened their designs in a browser and revised them after reviewing screenshots (6–20 visual checks). The others wrote their designs in one pass without inspecting them.
- With 12 votes per contestant and one evaluator, only astra's first place and Sonnet's last place stood out. The middle ranks were within the noise.
- The design round raised 5-hour Codex usage from 13% to 43%, mostly from astra and 6.2-sol's screenshot reviews.
  Claude sub-agents used 80.5k tokens for Haiku and 77.3k for Sonnet across three designs each.
- The user described the work overall as “AI slop,” singled out poor font choices, and preferred optional design guidance.

# Blind design test 2 — Opus vs. astra, 2026-12-20

Five realistic projects: a Liquid Glass music player (iPhone), a premium headphone launch, a coffee roaster site,
a personal finance app (iPhone), and a Cappadocia music festival. Both used the same prompt (`templates/design-brief.md`).
Google Fonts were allowed, the model made the aesthetic choices, and both used the same screenshot tool for required review rounds.

| Project | Winner |
|---|---|
| Liquid Glass music player | Opus |
| Headphone launch page | astra |
| Coffee roaster | astra |
| Finance app | astra |
| Music festival | astra (the user corrected their vote in chat) |

**astra 4–1 Opus.** The first run, discarded after the user reported a misclick, also favored astra, 3–2.

Cost:
- Opus (Claude sub-agent): 82k–122k tokens per design, about 528k Claude tokens total, 3.5–8 minutes per design, and three review rounds.
- astra (Codex): 5–9 minutes per design, about 35–38% of the 5-hour allowance and 5–6% of the weekly allowance for five parallel tasks.

Observations:
- Opus chose bolder fonts (Shrikhand, Climate Crisis, wide Archivo, Young Serif). Astra chose safer fonts (Manrope, DM Sans, Anton).
  For the festival, the user found Opus's distressed headline font odd and loved astra's illustrations and colors.
- The user liked the look of Opus's festival schedule (a vertical time grid) but found it awkward to use.
- Both delivered all five designs without broken outputs. Quality improved noticeably from the first test after the system-font constraint
  and aesthetic checklist were removed and screenshot review became mandatory.

Use astra/medium by default for design. It won more often and used zero Claude tokens. Use Opus when astra hits its limit.
