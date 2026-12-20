from decimal import Decimal

from models import Item
from pricing import order_total


def test_single_item():
    assert order_total([Item("a", 100, 1)]) == Decimal("120.00")


def test_threshold_500():
    items = [Item("a", 100, 2), Item("b", 150, 2)]
    assert order_total(items) == Decimal("570.00")


def test_rounding_half_up():
    assert order_total([Item("a", 1.0625, 1)]) == Decimal("1.28")


if __name__ == "__main__":
    for name, fn in list(globals().items()):
        if name.startswith("test_"):
            fn()
    print("ok")
