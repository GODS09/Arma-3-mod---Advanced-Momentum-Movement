"""Сравнение ручных замеров двух клиентов. Не выносит вердикт о сетевой совместимости."""
import argparse
import csv
import math
from pathlib import Path
from statistics import median
import sys


def compare(rows, distance):
    if not math.isfinite(distance) or distance <= 0:
        raise ValueError("Укажите положительную длину участка в метрах")
    pairs = {}
    for row in rows:
        key = row["mode"], int(row["run"])
        if key in pairs or key[0] not in ("sprint", "amm") or key[1] not in (1, 2, 3):
            raise ValueError(f"Повтор или неизвестный проход {key}")
        times = tuple(float(row[who]) for who in ("a_s", "b_s"))
        if not all(math.isfinite(t) and t > 0 for t in times):
            raise ValueError("Время обоих участников должно быть положительным")
        pairs[key] = times
    if len(pairs) != 6:
        raise ValueError("Нужны три прохода sprint и три прохода amm")
    base, active = (median(pairs[mode, i][1] for i in range(1, 4)) for mode in ("sprint", "amm"))
    gain = 100 * (1 - active / base)
    metrics = []
    for mode in ("sprint", "amm"):
        for run in range(1, 4):
            a, b = pairs[mode, run]
            ok = abs(a - b) <= max(0.30, 0.10 * b) + 1e-9
            metrics.append((mode, run, 3.6 * distance / b, abs(a - b), ok))
    match = gain >= 20 - 1e-9 and all(ok for mode, _, _, _, ok in metrics if mode == "amm")
    return base, active, gain, metrics, match


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv", type=Path)
    parser.add_argument("--meters", type=float, required=True)
    args = parser.parse_args()
    with args.csv.open(encoding="utf-8-sig", newline="") as source:
        base, active, gain, metrics, match = compare(csv.DictReader(source), args.meters)
    for mode, run, speed, diff, ok in metrics:
        print(f"{mode} {run}  B {speed:.2f} км/ч  |A−B| {diff:.3f} с  {'в допуске' if ok else 'расхождение'}")
    print(f"Медианы B  спринт {base:.3f} с  AMM {active:.3f} с  выигрыш {gain:.2f} %")
    print("Численные критерии выполнены." if match else "Численные критерии не выполнены.")
    print("Состав стенда, откаты и ошибки проверяются по записям отдельно.")
    return 0 if match else 1


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, KeyError, TypeError, ValueError, csv.Error) as error:
        print(f"Замеры не обработаны. {error}", file=sys.stderr)
        sys.exit(2)
