import json, sys
from decimal import Decimal
sys.path.insert(0, sys.argv[1])
from models import Item
from pricing import order_total

D = Decimal
CASES = [
    ("single item", lambda: order_total([Item("a", 100, 1)]), D("120.00")),
    ("includes first item", lambda: order_total([Item("a", 50, 1), Item("b", 50, 1)]), D("120.00")),
    ("500 threshold", lambda: order_total([Item("a", 100, 2), Item("b", 150, 2)]), D("570.00")),
    ("1000 threshold", lambda: order_total([Item("a", 1000, 1)]), D("1080.00")),
    ("12% coupon cap", lambda: order_total([Item("a", 1000, 1)], coupon="EXTRA5"), D("1056.00")),
    ("coupon at 500", lambda: order_total([Item("a", 500, 1)], coupon="EXTRA5"), D("540.00")),
    ("coupon below 200", lambda: order_total([Item("a", 150, 1)], coupon="EXTRA5"), D("180.00")),
    ("coupon at exactly 200", lambda: order_total([Item("a", 200, 1)], coupon="EXTRA5"), D("228.00")),
    ("rounding 1.28", lambda: order_total([Item("a", 1.0625, 1)]), D("1.28")),
    ("rounding 0.68", lambda: order_total([Item("a", 0.5625, 1)]), D("0.68")),
    ("empty order", lambda: order_total([]), D("0.00")),
    ("Decimal type", lambda: type(order_total([Item("a", 10, 1)])).__name__, "Decimal"),
]

passed, fails = 0, []
for name, fn, want in CASES:
    try:
        got = fn()
        ok = got == want and (not isinstance(want, Decimal) or str(got) == str(want))
    except Exception as e:
        got, ok = repr(e), False
    passed += ok
    if not ok:
        fails.append(f"{name}: {got!r} (expected {want!r})")

# negative quantity -> ValueError
try:
    order_total([Item("a", 10, -1)])
    fails.append("negative quantity: no error")
except ValueError:
    passed += 1
except Exception as e:
    fails.append(f"negative quantity: {e!r}")

print(json.dumps({"passed": passed, "total": len(CASES) + 1, "fails": fails[:5]}, ensure_ascii=False))
