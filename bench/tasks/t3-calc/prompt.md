Implement `evaluate(expr: str) -> float` in `calc.py` to evaluate arithmetic expressions.

Requirements:
- Numbers: integers and decimals (`3`, `3.5`, `.5`).
- Operators: `+ - * / % **`, parentheses, and unary `+` and `-`.
- Precedence from highest to lowest: `**` (right-associative) > unary `+ -` > `* / %` > `+ -`.
  For example, `-2**2 == -4`, `2**3**2 == 512`, `2**-1 == 0.5`, `2*-3 == -6`, `--3 == 3`.
- Ignore whitespace.
- Division or modulo by zero raises `ZeroDivisionError`.
- Invalid expressions (empty, `2+`, `(1+2`, `1+2)`, `2 3`, `1..2`, `abc`, `*3`, etc.) raise `ValueError`.
- Write your own parser. Do not use `eval`, `exec`, `compile`, or the `ast` module. Use only the standard library.

Test with your own examples. Finish with a summary of at most three lines.
