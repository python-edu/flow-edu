"""Intentional diagnostics for manual editor testing. Do not execute."""

import os  # Unused import: lint diagnostic.


class Sample:
    def __init__(self, value: float) -> None:
        self.value = value

    def scale(self, factor: float) -> float:
        return self.value * factor


def calculate_total(values: list[float]) -> float:
    return sum(values)


# Type mismatch: expected an integer.
count: int = "five"

# Incorrect argument type.
result = calculate_total("wrong type")

# Undefined name.
print(unknown_value)

# Unknown attribute and missing argument.
sample = Sample(2.5)
print(sample.unknown_attribute)
print(sample.scale())

# Intentionally misspelled English and Polish words on separate lines.
message = "The mesage contains a spelling mistake."
city = "Krakuw"
# To jest błędnie zapisany wyraz: rzeka płynnie pszepływa.


def unreachable_example() -> int:
    return 1
    print("Unreachable code")
