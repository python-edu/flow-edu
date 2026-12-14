"""Flow Science: Python editing and completion examples."""

import math
from dataclasses import dataclass


@dataclass
class Station:
    name: str
    longitude: float
    latitude: float
    values: list[float]

    def mean(self) -> float:
        return calculate_mean(self.values)

    def describe(self) -> str:
        return f"{self.name}: {self.mean():.2f}"


def calculate_mean(values: list[float]) -> float:
    if not values:
        return 0.0
    return sum(values) / len(values)


def classify(value: float) -> str:
    if value < 10:
        return "low"
    elif value < 30:
        return "medium"
    else:
        return "high"


def summarize(stations: list[Station]) -> dict[str, float]:
    return {station.name: station.mean() for station in stations}


def main() -> None:
    stations = [
        Station("Kraków", 19.945, 50.064, [10, 20, 30]),
        Station("Warszawa", 21.012, 52.230, [20, 30, 40]),
        Station("Gdańsk", 18.646, 54.352, [30, 40, 50]),
    ]

    for index, station in enumerate(stations, start=1):
        print(f"{index}. {station.describe()}")

    means = summarize(stations)
    selected = [name for name, value in means.items() if value >= 30]
    result = math.sqrt(sum(value**2 for value in means.values()))
    print(means, selected, f"Norm: {result:.2f}")

    # Try completion for Station, station., means., math. and calculate_mean.
    # Select and replace 'station' or 'value' within a few lines or the file.


if __name__ == "__main__":
    main()
