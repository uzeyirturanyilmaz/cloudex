from dataclasses import dataclass


@dataclass
class Item:
    name: str
    unit_price: float
    qty: int
