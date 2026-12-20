The order pricing code in this directory (`pricing.py`, `models.py`) has bugs that cause `test_pricing.py` to fail.
Fix the code to follow the business rules below. Keep the test file unchanged.

Business rules:
- The subtotal is the sum of `unit_price * qty` for all items. Use `decimal.Decimal` for money calculations
  and convert float prices with `Decimal(str(x))`.
- Raise `ValueError` if `qty` is negative. For an empty order, return `Decimal("0.00")`.
- Tiered discount: 10% for subtotals >= 1000, 5% for subtotals >= 500, and 0% otherwise.
- `coupon="EXTRA5"` adds 5 percentage points only if the subtotal is >= 200. The total discount is capped at 12%.
- Apply 20% VAT after the discount.
- `order_total` returns a `Decimal` rounded to two decimal places with ROUND_HALF_UP.

Check with `python -m pytest -q` (or `python test_pricing.py`). Finish with a summary of at most three lines.
