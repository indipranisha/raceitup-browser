"""Read Godot competition_balance.gd shard logs and summarize reference drives."""
import argparse
import math
from collections import Counter, defaultdict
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


def check_schedule(groups):
    """Require matched starts, all levels, garage models and race distances."""
    for route, name in enumerate(MAPS):
        baseline = None
        for mode in range(3):
            rows = groups[route, mode]
            scenarios = {(r[5], r[2], r[3], r[4], r[10]) for r in rows}
            if baseline is not None and scenarios != baseline:
                raise ValueError(f"{name} must use the same scenarios at each difficulty")
            baseline = scenarios
            distances = {2639} if route == 5 else {1000, 2000, 3000, 5000}
            for index, expected in [(2, set(range(5))), (3, set(range(9))),
                                    (4, set(range(1, 5))), (10, distances)]:
                counts = Counter(r[index] for r in rows)
                if set(counts) != expected or max(counts.values()) - min(counts.values()) > 1:
                    raise ValueError(f"{name} has an unbalanced schedule in column {index}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("logs", type=Path, nargs="+")
    parser.add_argument("--strict", action="store_true", help="Fail unless the full-speed benchmark passes")
    args = parser.parse_args()
    protocols = set()
    groups = defaultdict(list)
    seeds = set()
    for log in args.logs:
        for line in log.read_text().splitlines():
            if "ERROR:" in line:
                parser.error(f"{log} contains an engine error")
            if not line.startswith("TRIAL,"):
                continue
            r = list(map(int, line.split(",")[1:]))
            if len(r) not in (10, 14) or not 1 <= r[6] <= 4 or r[7] <= 0 or not 1 <= r[8] <= 4:
                parser.error(f"incomplete race in {log} {r}")
            route, mode, tier, model, slot, seed = r[:6]
            if not (0 <= route < 8 and 0 <= mode < 3 and 0 <= tier < 5 and 0 <= model < 9 and 1 <= slot <= 4):
                parser.error(f"invalid race configuration in {log} {r}")
            protocols.add(tuple(r[11:13]))
            key = (route, mode, seed)
            if key in seeds:
                parser.error(f"duplicate seed {key}")
            seeds.add(key)
            groups[route, mode].append(r)
    if len(protocols) != 1:
        parser.error("expected a single cap and input protocol")
    protocol = protocols.pop()
    sizes = {len(groups[i, d]) for i in range(8) for d in range(3)}
    if len(sizes) != 1 or 0 in sizes:
        parser.error(f"expected equal nonzero counts for all 24 combinations, got {sizes}")
    if args.strict:
        if protocol != (300, 0):
            parser.error("strict validation requires full speed and reference inputs")
        try:
            check_schedule(groups)
        except ValueError as exc:
            parser.error(str(exc))
    size = sizes.pop()
    print(f"{size} starts per map and difficulty, {24*size} total. Percentages with approximate 95% intervals.")
    print("| Course | Low | Medium | High |")
    print("| --- | --- | --- | --- |")
    passed = size >= 2500 and protocol == (300, 0)
    for i, name in enumerate(MAPS + ["Overall"]):
        values = []
        for d in range(3):
            rows = groups[i, d] if i < 8 else sum((groups[j, d] for j in range(8)), [])
            values.append(estimate(rows))
            if abs(values[-1][0] - TARGETS[d]) > (4 if i < 8 else 2):
                passed = False
            if i < 8 and any(sum(r[4] == s for r in rows)*4 != size for s in range(1, 5)):
                passed = False
        if not values[0][0] > values[1][0] > values[2][0]:
            passed = False
        print("|", name, "|", " | ".join(f"{v:.2f}% ({a:.1f}–{b:.1f})" for v, a, b in values), "|")
    print()
    categories = [(4, "Grid slot"), (2, "Speed level"), (3, "Car model")]
    if protocol:
        categories.append((10, "Length (metres)"))
        print("Speed limit", "Full" if protocol[0] == 300 else protocol[0],
              " / Input", "Throttle only" if protocol[1] else "Reference")
    print("Mode / completions / outright wins / shared wins / player contact races / player hits / rival hits")
    for d in range(3):
        rows = sum((groups[j, d] for j in range(8)), [])
        print(MODES[d], len(rows), sum(r[6] == 1 and r[8] == 1 for r in rows),
              sum(r[6] == 1 and r[8] > 1 for r in rows), sum(r[9] > 0 for r in rows),
              sum(r[9] for r in rows), sum(r[13] for r in rows) if protocol else "n/a")
    checks = []
    for idx, label in categories:
        print(label)
        for d in range(3):
            rows = sum((groups[j, d] for j in range(8)), [])
            values = {k: estimate([r for r in rows if r[idx] == k])[0] for k in sorted({r[idx] for r in rows})}
            print(MODES[d], " ".join(f"{key}={rate:.2f}%" for key, rate in values.items()))
            if idx in (3, 4):
                avg = estimate(rows)[0]
                checks.extend((MODES[d], label, key, rate) for key, rate in values.items() if abs(rate - avg) > 5)
    print("Fourth slot compared with slots 1–3 (percentage points)")
    for d, mode in enumerate(MODES):
        rows = sum((groups[j, d] for j in range(8)), [])
        fourth = [r for r in rows if r[4] == 4]
        other = [r for r in rows if r[4] != 4]
        if fourth and other:
            gap = estimate(fourth)[0] - estimate(other)[0]
            print(f"{mode} {gap:+.2f}")
            if abs(gap) > 2:
                print(f"Review {mode} fourth-slot gap above two points")
                passed = False
    for mode, label, key, rate in checks:
        print(f"Review {mode} {label} {key} at {rate:.2f}% (more than five points from mean)")
    passed = passed and not checks
    print("Synthetic sample, slot and win-rate thresholds met" if passed else
          "Synthetic sample, slot or win-rate thresholds still pending")
    if args.strict and not passed:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
