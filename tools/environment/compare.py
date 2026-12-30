"""Check matched Godot captures and summarize frame costs. See docs/environment.md."""

import argparse
import csv
import json
import math
import statistics
import sys
from pathlib import Path


SETUP = ("version", "adapter", "renderer", "size", "seed", "warmup", "samples")
METRICS = ("median", "p95", "calls", "primitives", "vram")


def read_run(directory, reference):
    path = directory / "results.json"
    data = json.loads(path.read_text(encoding="utf-8"))
    views = data["views"]
    # Preserve order. A bare pass after high has different resident assets.
    keys = [(v["name"], v["mode"]) for v in views]
    if not keys or len(set(keys)) != len(keys):
        raise ValueError(f"{path} has missing or repeated views")
    if reference:
        for field in SETUP:
            if data[field] != reference[field]:
                raise ValueError(f"{path} has a different {field}")
        if keys != [(v["name"], v["mode"]) for v in reference["views"]]:
            raise ValueError(f"{path} has different views, settings or order")
    for i, view in enumerate(views):
        if reference and view["camera"] != reference["views"][i]["camera"]:
            raise ValueError(f"{path} has a different camera at {keys[i]}")
        if any(not math.isfinite(view[m]) or view[m] <= 0 for m in METRICS):
            raise ValueError(f"{path} has invalid readings at {keys[i]}")
    return data


def write_csv(groups):
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(["build", "run", "view", "mode", "median_ms", "p95_ms", "mean_draws",
                     "mean_primitives", "video_bytes", "camera", "road_ms", "valley_ms"])
    for label, runs in groups.items():
        for number, data in enumerate(runs, 1):
            for view in data["views"]:
                writer.writerow([label, number, view["name"], view["mode"],
                                 *(round(view[m], 4) for m in METRICS), view["camera"],
                                 data["road_ms"], data["valley_ms"]])


def summarize(groups):
    # Median across repeats first, then weight every viewpoint equally.
    views = groups["before"][0]["views"]
    for mode in dict.fromkeys(v["mode"] for v in views):
        indices = [i for i, v in enumerate(views) if v["mode"] == mode]
        print(f"\n{mode:14}   Median (ms)      P95 (ms)          Draws             Primitives")
        rows = []
        for i in indices:
            row = [statistics.median(run["views"][i][m] for run in runs)
                   for m in METRICS[:4] for runs in groups.values()]
            rows.append(row)
        names = [views[i]["name"] for i in indices] + ["Mean"]
        rows.append([statistics.mean(column) for column in zip(*rows)])
        for name, row in zip(names, rows):
            pairs = zip(row[::2], row[1::2], ("5.2f", "5.2f", "5.0f", "9,.0f"))
            columns = [f"{old:{fmt}} → {new:{fmt}}" for old, new, fmt in pairs]
            print(f"{name:14} " + "  ".join(columns))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("before", "after"):
        parser.add_argument("--" + name, type=Path, nargs="+", required=True,
                            help="One or more output directories from profile.gd")
    parser.add_argument("--csv", action="store_true", help="Print all per-view results as CSV")
    args = parser.parse_args()
    reference = None
    groups = {"before": [], "after": []}
    try:
        for label, runs in groups.items():
            for directory in getattr(args, label):
                run = read_run(directory, reference)
                reference = reference or run
                runs.append(run)
        if args.csv:
            write_csv(groups)
        else:
            summarize(groups)
    except (OSError, KeyError, TypeError, ValueError) as error:
        parser.error(str(error))


if __name__ == "__main__":
    main()
