"""Summarize one complete North Road round trip. See docs/streaming.md."""

import argparse
import csv
import sys
from itertools import zip_longest
from math import hypot, isfinite
from pathlib import Path


NAMES = ("Goldfields", "Alder Downs", "Reedford", "Highhaven", "Thornwood",
         "Frostgate Pass", "Ashwick", "Dunmourn")
SECTION = 800
MIB = 1024 * 1024


def read_trip(path, reference=False):
    """Check every position and keep the readings near each gate."""
    positions, windows = [], {}
    last = None
    with path.open(newline="", encoding="utf-8") as file:
        for i, row in enumerate(csv.DictReader(file), 2):
            direction = int(row["heading"])
            x, position = float(row["x"]), -float(row["z"])
            if not (isfinite(x) and isfinite(position) and isfinite(float(row["clearance_m"]))):
                raise ValueError(f"{path}:{i} invalid position or clearance")
            if row["lap"] != "1" or direction not in (1, -1) or int(row["us"]) <= 0:
                raise ValueError(f"{path}:{i} expected one timed lap")
            if last is None:
                if direction != 1 or abs(position - 24) > 0.25:
                    raise ValueError(f"{path} must start at the southern end with --full")
            else:
                heading, previous, prior_x = last
                turn = heading == 1 and abs(previous - (SECTION * len(NAMES) - 24)) <= 0.25
                if hypot(x - prior_x, position - previous) > 0.25 or (heading != direction and not turn):
                    raise ValueError(f"{path}:{i} route jumped or turned early")
            last = direction, position, x
            ready, total = int(row["resident"]), int(row["sections"])
            if reference and not (ready == total == len(NAMES)):
                raise ValueError(f"{path}:{i} the earlier run must have all sections loaded")
            if not reference and not (1 <= ready <= total <= 3 and float(row["clearance_m"]) > 0):
                raise ValueError(f"{path}:{i} exceeded the terrain window")
            k = round(position / SECTION)
            if 0 < k < len(NAMES) and abs(position - k * SECTION) <= 100:
                windows.setdefault((direction, k), []).append(row)
            positions.append((direction, row["x"], row["z"]))
    if not last or last[0] != -1 or abs(last[1] - 24) > 0.25 or len(windows) != (len(NAMES) - 1) * 2:
        raise ValueError(f"{path} incomplete round trip")
    return positions, windows


def summarize(windows, build, renderer, seed):
    for (direction, k), rows in windows.items():
        times = sorted(int(r["us"]) for r in rows)
        names = NAMES[k - 1:k + 1][::direction]
        yield [build, renderer, seed, "north" if direction == 1 else "south", k * SECTION,
               *names, len(rows), *(round(times[int(len(times) * q)] / 1000, 2)
                                   for q in (0.50, 0.95, 0.99)), round(times[-1] / 1000, 2),
               sum(us > 33333 for us in times), max(int(r["nodes"]) for r in rows),
               *(round(max(int(r[key]) for r in rows) / MIB, 2) for key in ("bytes", "video_bytes")),
               max(int(r["sections"]) for r in rows),
               "" if build == "earlier" else min(float(r["clearance_m"]) for r in rows)]


def compare(current, before, renderer, seed):
    positions, windows = read_trip(current)
    if before:
        previous, earlier = read_trip(before, reference=True)
        for i, (a, b) in enumerate(zip_longest(previous, positions), 1):
            if a != b:
                raise ValueError(f"Different travel position or trip length at frame {i}")
        yield from summarize(earlier, "earlier", renderer, seed)
    yield from summarize(windows, "feature", renderer, seed)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("current", type=Path, help="CSV recorded with --full and --laps=1")
    parser.add_argument("--before", type=Path, help="Optional matching run without streaming")
    parser.add_argument("--renderer", required=True, help="Renderer label for the table")
    parser.add_argument("--seed", required=True, type=int, help="Seed used for both runs")
    args = parser.parse_args()
    try:
        table = list(compare(args.current, args.before, args.renderer, args.seed))
    except (OSError, KeyError, TypeError, ValueError, csv.Error) as error:
        parser.error(str(error))
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(["build", "renderer", "seed", "direction", "gate_m", "departure", "arrival",
                     "frames", "p50_ms", "p95_ms", "p99_ms", "max_ms", "over_33_ms", "peak_nodes",
                     "peak_mib", "video_mib", "peak_sections", "unfinished_beyond_m"])
    writer.writerows(table)
