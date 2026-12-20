Implement `slugify(text, max_len=None)` in `text_utils.py`. Follow these rules:

1. Convert Turkish letters to ASCII: `ç`→c, `ğ`→g, `ı`→i, `İ`→i, `ö`→o, `ş`→s, `ü`→u (including uppercase variants).
   Strip accents from other letters (é→e, à→a).
2. Return lowercase text.
3. Replace each run of characters outside `a-z` and `0-9` with a single `-`.
4. Remove leading and trailing `-` characters.
5. If `max_len` is given, truncate to at most `max_len` characters, then remove any trailing `-` left by truncation.
6. If the result is empty, return `"n-a"`.

Use only the standard library. Finish with a summary of at most three lines.
