# cloudex benchmark results — 2026-12-20

ChatGPT Plus, Codex CLI 0.179.0. Each configuration ran the four tasks in sequence and was scored against hidden tests.

Tasks:
- t1-slugify: slug function with Turkish character support (easy, 12 tests)
- t2-pricing: order pricing with four hidden bugs across two files (medium, 13 tests)
- t3-calc: arithmetic parser without eval (medium–hard, 33 tests)
- t4-cron: cron parser with Vixie day matching, names, and shorthands (hard, 30 tests)

## Codex

| Configuration | Score | Total time | Fresh tokens | 5-hour usage |
|---|---|---|---|---|
| gpt-6-luna / low | 100% | 125 s | 39.5k | ~0% |
| gpt-6-luna / medium | 100% | 129 s | 50.1k | ~0% |
| gpt-6.2-sol / medium | 100% | 182 s | 28.8k | ~1% |
| gpt-6.1-terra / low | 100% | 90 s | 20.3k | ~2% |
| gpt-6.3-astra / medium | 100% | 140 s | 23.1k | ~2% |
| gpt-6.2-sol / low | 100% | 136 s | 23.9k | ~2% |
| gpt-6.1-sol / low | 100% | 131 s | 46.9k | ~2% |
| gpt-6.3-astra / low | 100% | 109 s | 42.4k | ~3% |

Usage is reported in whole percentage points, so small differences are noise. Luna showed no measurable increase over eight runs.
“Fresh tokens” counts uncached input plus output tokens, regardless of pricing differences between models.

## Claude sub-agents (same tasks)

| Model | Score | t1–t3 (one agent) | t4 |
|---|---|---|---|
| haiku | 100% | 61.8k tokens, 36 s | 63.2k tokens, 44 s |
| sonnet | 100% | 55.8k tokens, 19 s | 54.7k tokens, 18 s |

These tokens count toward Claude's limit. Delegating to Codex uses zero Claude tokens for the delegated work.

## Conclusion

- All models scored equally at this difficulty, so use **gpt-6-luna** by default to save usage.
- Larger or less defined tasks may show differences. Escalate through luna/low → luna/medium → 6.2-sol/medium → 6.3-astra/medium.
- gpt-6.1-terra is the fastest model.
- Use Claude sub-agents only when Codex hits its limit or the task requires Claude tools.

To rerun the benchmark, use `& bench\run-bench.ps1` (or `-Configs auto`).
