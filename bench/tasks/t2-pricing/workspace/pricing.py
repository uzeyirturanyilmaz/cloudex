TIERS = [(1000, 0.10), (500, 0.05)]
VAT = 0.20


def subtotal(items):
    total = 0
    for i in range(1, len(items)):
        total += items[i].unit_price * items[i].qty
    return total


def discount_rate(sub):
    for threshold, rate in TIERS:
        if sub > threshold:
            return rate
    return 0


def order_total(items, coupon=None):
    sub = subtotal(items)
    rate = discount_rate(sub)
    if coupon == "EXTRA5":
        rate += 0.05
    discounted = sub * (1 - rate)
    total = discounted * (1 + VAT)
    return round(total, 2)
