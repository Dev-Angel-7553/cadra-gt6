#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Compare local Cadra JSON/ZIP reports. Times are SurfaceFlinger presents on the panel layer."""
import argparse
import json
import math
import statistics
import zipfile
from pathlib import Path


def read(path):
    if zipfile.is_zipfile(path):
        with zipfile.ZipFile(path) as z:
            reports = [f for f in z.infolist() if f.filename.endswith(".json")]
            if len(reports) != 1 or reports[0].file_size > 2_000_000:
                raise ValueError("expected one diagnostic JSON under 2 MB")
            data = z.read(reports[0])
    else:
        data = path.read_bytes()
    report = json.loads(data.decode("utf-8-sig"))
    if report.get("schema") != 1:
        raise ValueError("unsupported report version")
    return report


def timings(report):
    surface = report.get("surface") or {}
    if surface.get("lostContinuity"):
        return "unavailable (layer history interrupted)"
    stamps = surface.get("presentNs", [])
    gaps = [(b - a) / 1e6 for a, b in zip(stamps, stamps[1:])]
    if not gaps or min(gaps) <= 0:
        return "unavailable (insufficient timestamps)"
    gaps.sort()
    low = "n/a"
    if len(gaps) >= 100:
        low = f"{1000/statistics.mean(gaps[-math.ceil(len(gaps)*0.01):]):.1f}"
    return (f"{len(gaps)} intervals | {1000/statistics.mean(gaps):.1f} presents/s | "
            f"median {statistics.median(gaps):.2f} ms | p95 {gaps[math.ceil(.95*len(gaps))-1]:.2f} ms | 1% low {low}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("baseline", type=Path)
    parser.add_argument("candidate", type=Path, nargs="?")
    args = parser.parse_args()
    reports = []
    for path in [args.baseline, args.candidate]:
        if path:
            r = read(path)
            reports.append(r)
            print(f"{path.name} [{r['package']}, {r['scenario']}]")
            print("  Panel layer:", timings(r))
            print("  Backend startup message:", r.get("lastBackendMessage", "unknown"))
            print("  Battery temperature (0.1 C):", r.get("batteryTempTenthsC"))
    if len(reports) == 2:
        a, b = reports
        for key in ["scenario", "device", "screen", "peakRefreshSetting", "lastBackendMessage"]:
            if a.get(key) != b.get(key):
                print(f"  Conditions differ: {key}")
        print("  Compare matching render settings and thermal conditions. Guest FPS needs a separate guest trace.")


if __name__ == "__main__":
    main()
