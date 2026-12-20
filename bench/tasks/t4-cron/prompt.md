Implement `next_run(expr: str, after: datetime) -> datetime` in `cron.py`.
Return the first time that matches the cron expression and is strictly after `after`,
with seconds and microseconds set to zero. Use naive `datetime` values.

The five fields are separated by spaces: minute (0-59), hour (0-23), day of month (1-31), month (1-12), and day of week (0-7).
- Day of week: 0 and 7 are Sunday. Also accept SUN MON TUE WED THU FRI SAT (case-insensitive).
- Also accept month names JAN ... DEC (case-insensitive).
- Each field accepts `*`, a number, a range `a-b`, steps `*/n`, `a-b/n`, and `a/n` (every n values from a to the end of the field), and comma-separated lists of these.
- For day of month and day of week, apply the Vixie cron rule: if both fields are restricted (neither starts with `*`),
  the day matches if either field matches. If one is `*`, only the other field applies.
- Shorthands: `@hourly`, `@daily`, `@weekly`, `@monthly`, `@yearly`, `@annually`.
- Raise `ValueError` for invalid expressions (wrong field count, out-of-range value, step 0, reversed range `5-1`, unknown name or shorthand).
- Raise `ValueError` if no time matches within five years after `after` (e.g. `0 0 31 4 *`).
- Use only the standard library. A single call should take at most a few seconds.

Test with your own examples. Finish with a summary of at most three lines.
