import json, sys, time
from datetime import datetime as D
sys.path.insert(0, sys.argv[1])
from cron import next_run

A = D(2026, 12, 20, 10, 17, 30)          # Sunday
OK = [
    ("* * * * *", A, D(2026, 12, 20, 10, 18)),
    ("0 * * * *", A, D(2026, 12, 20, 11, 0)),
    ("*/15 9-17 * * MON-FRI", A, D(2026, 12, 21, 9, 0)),
    ("0 0 29 2 *", A, D(2028, 2, 29, 0, 0)),
    ("30 8 1 * 1", A, D(2026, 12, 21, 8, 30)),            # 1st OR Monday
    ("@yearly", A, D(2027, 1, 1, 0, 0)),
    ("0 12 * JAN,jul sun", A, D(2027, 1, 3, 12, 0)),
    ("5 4 * * 7", A, D(2026, 12, 27, 4, 5)),
    ("0 0 * * *", D(2026, 12, 20, 0, 0), D(2026, 12, 21, 0, 0)),   # strictly after
    ("10-20/5 * * * *", A, D(2026, 12, 20, 10, 20)),
    ("7/20 * * * *", A, D(2026, 12, 20, 10, 27)),
    ("0 0 1 */3 *", A, D(2027, 1, 1, 0, 0)),
    ("59 23 31 12 *", A, D(2026, 12, 31, 23, 59)),
    ("0 9 * * 1-5", D(2026, 12, 25, 9, 0), D(2026, 12, 28, 9, 0)),
    ("0 0 13 * 5", A, D(2026, 12, 25, 0, 0)),             # 13th OR Friday
    ("0 0 * * 0", A, D(2026, 12, 27, 0, 0)),
    ("0 0 * * 5-7", A, D(2026, 12, 25, 0, 0)),
    ("@weekly", A, D(2026, 12, 27, 0, 0)),
    ("@monthly", A, D(2027, 1, 1, 0, 0)),
    ("0 0 * FEB mon", A, D(2027, 2, 1, 0, 0)),
]
BAD = ["60 * * * *", "* * *", "*/0 * * * *", "5-1 * * * *", "* * * FOO *",
       "@sometimes", "0 0 31 4 *", "0 24 * * *", "* * 0 * *", "* * * * 8"]

passed, total, fails = 0, 0, []
t0 = time.time()
for expr, after, want in OK:
    total += 1
    try:
        got = next_run(expr, after)
        ok = got == want
    except Exception as e:
        got, ok = repr(e), False
    passed += ok
    if not ok: fails.append(f"{expr!r} -> {got} (expected {want})")
for expr in BAD:
    total += 1
    try:
        got = next_run(expr, A); fails.append(f"{expr!r} -> {got} (expected ValueError)")
    except ValueError:
        passed += 1
    except Exception as e:
        fails.append(f"{expr!r} -> {e!r} (expected ValueError)")
print(json.dumps({"passed": passed, "total": total, "fails": fails[:6], "sec": round(time.time() - t0, 1)}, ensure_ascii=False))
