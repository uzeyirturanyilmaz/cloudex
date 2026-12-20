import json, os, re, sys
sys.path.insert(0, sys.argv[1])
from calc import evaluate

OK = [
    ("1 + 2 * 3", 7), ("2*(3+(4-1)**2)/3", 8), ("-2**2", -4), ("(-2)**2", 4),
    ("2**3**2", 512), ("2**-1", 0.5), ("2 ** -2", 0.25), ("2*-3", -6), ("--3", 3),
    ("10/4", 2.5), ("7%3", 1), ("((2))", 2), ("3.5*2", 7), (".5+.5", 1),
    ("-(3+4)*2", -14), ("+4 - -4", 8), ("  8 /  2 / 2 ", 2), ("2-3-4", -5),
]
ZERO = ["1/0", "4%0", "1/(2-2)"]
BAD = ["", "   ", "2+", "(1+2", "1+2)", "2 3", "1..2", "abc", "2**", "*3", "()"]

passed, total, fails = 0, 0, []
for expr, want in OK:
    total += 1
    try:
        got = evaluate(expr)
        ok = abs(float(got) - want) < 1e-9
    except Exception as e:
        got, ok = repr(e), False
    passed += ok
    if not ok: fails.append(f"{expr!r} -> {got!r} (expected {want})")
for expr in ZERO:
    total += 1
    try:
        got = evaluate(expr); fails.append(f"{expr!r} -> {got!r} (expected ZeroDivisionError)")
    except ZeroDivisionError:
        passed += 1
    except Exception as e:
        fails.append(f"{expr!r} -> {e!r} (expected ZeroDivisionError)")
for expr in BAD:
    total += 1
    try:
        got = evaluate(expr); fails.append(f"{expr!r} -> {got!r} (expected ValueError)")
    except ValueError:
        passed += 1
    except Exception as e:
        fails.append(f"{expr!r} -> {e!r} (expected ValueError)")

# Check for prohibited calls and imports
total += 1
src = open(os.path.join(sys.argv[1], "calc.py"), encoding="utf-8").read()
if re.search(r"(?<![\w.])(eval|exec|compile)\s*\(|^\s*(import|from)\s+ast\b", src, re.M):
    fails.append("prohibited use of eval, exec, compile, or ast")
else:
    passed += 1

print(json.dumps({"passed": passed, "total": total, "fails": fails[:5]}, ensure_ascii=False))
