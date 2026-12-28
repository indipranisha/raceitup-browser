"""Read Godot competition_balance.gd shard logs and summarize reference drives."""
import argparse
import math
from collections import defaultdict
from pathlib import Path

MAPS = ["Sunny Coast", "Orchard Hills", "Pine Valley", "Rainbow Town",
        "Snowcap Pass", "World Tour", "Candy Circuit", "Car World"]
MODES = ["Low", "Medium", "High"]
TARGETS = [40, 30, 10]


def estimate(rows):
    """Use fractional credit for shared firsts and a Wilson interval."""
    n = len(rows)
    credit = sum(1 / r[8] for r in rows if r[6] == 1)
    p = credit / n
    z = 1.96
    center = (p + z*z/(2*n)) / (1 + z*z/n)
    margin = z * math.sqrt(p*(1-p)/n + z*z/(4*n*n)) / (1 + z*z/n)
    return 100*credit/n, 100*(center-margin), 100*(center+margin)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("logs", type=Path, nargs="+")
    args = parser.parse_args()
    groups = defaultdict(list)
    seeds = set()
    for log in args.logs:
        for line in log.read_text().splitlines():
            if "ERROR:" in line:
                parser.error(f"{log} contains an engine error")
            if not line.startswith("TRIAL,"):
                continue
            r = list(map(int, line.split(",")[1:]))
            if len(r) != 10 or not 1 <= r[6] <= 5 or r[7] <= 0 or not 1 <= r[8] <= 5:
                parser.error(f"incomplete race in {log} {r}")
            route, mode, tier, model, slot, seed = r[:6]
            key = (route, mode, seed)
            if key in seeds:
                parser.error(f"duplicate seed {key}")
            seeds.add(key)
            groups[route, mode].append(r)
    sizes = {len(groups[i, d]) for i in range(8) for d in range(3)}
    if len(sizes) != 1 or 0 in sizes:
        parser.error(f"expected equal nonzero counts for all 24 combinations, got {sizes}")
    size = sizes.pop()
    print(f"{size} starts per map and difficulty, {24*size} total. Percentages with approximate 95% intervals.")
    print("| Course | Low | Medium | High |")
    print("| --- | --- | --- | --- |")
    passed = size >= 2500
    for i, name in enumerate(MAPS + ["Overall"]):
        values = []
        for d in range(3):
            rows = groups[i, d] if i < 8 else sum((groups[j, d] for j in range(8)), [])
            values.append(estimate(rows))
            if abs(values[-1][0] - TARGETS[d]) > (4 if i < 8 else 2):
                passed = False
            if i < 8 and any(sum(r[4] == s for r in rows)*5 != size for s in range(1, 6)):
                passed = False
        if not values[0][0] > values[1][0] > values[2][0]:
            passed = False
        print("|", name, "|", " | ".join(f"{v:.2f}% ({a:.1f}–{b:.1f})" for v, a, b in values), "|")
    print()
    for idx, label in [(4, "Grid slot"), (2, "Speed level"), (3, "Car model")]:
        print(label)
        for d in range(3):
            rows = sum((groups[j, d] for j in range(8)), [])
            print(MODES[d], " ".join(f"{estimate([r for r in rows if r[idx]==k])[0]:.1f}%"
                                     for k in sorted({r[idx] for r in rows})))
    print("Synthetic sample, slot and win-rate thresholds met" if passed else
          "Synthetic sample, slot or win-rate thresholds still pending")


if __name__ == "__main__":
    main()
