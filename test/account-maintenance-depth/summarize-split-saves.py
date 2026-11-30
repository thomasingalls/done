"""Summarize Window holds, accepted keys and Worker outcomes from one native run."""
import argparse
import json
from collections import Counter
from pathlib import Path


def summarize(run):
    kinds = dict(run["ids"])
    windows = []
    for item in run["windows"]:
        start = item["drainStart"]
        end = item["end"]
        phase = kinds[item["id"]]
        outcomes = [step[2] for step in run["nativeSteps"]
                    if step[0] == phase and start <= step[1] <= end]
        overlapping = [key for key in run["keys"] if start <= key["handler"] <= end]
        waits = [key["accepted"] - key["due"] for key in overlapping]
        windows.append({
            "id": item["id"], "phase": phase, "ms": round(end - start, 1),
            "outcomes": outcomes,
            "overlappingKeys": dict(Counter(key["arm"] for key in overlapping)),
            "longestOverlappingKeyMs": round(max(waits), 1) if waits else None,
        })
    key_waits = {}
    for key in run["keys"]:
        key_waits.setdefault(key["arm"], []).append(key["accepted"] - key["due"])
    return {
        "rows": run["size"], "windows": windows,
        "keys": {arm: {"count": len(values), "longestWaitMs": round(max(values), 1)}
                 for arm, values in key_waits.items()},
        "readback": dict(Counter(step[2] for step in run["nativeSteps"] if step[0] == "readback")),
        "status": run["status"]["phase"],
        "result": run["status"].get("reduction", {}).get("stage"),
        "reason": run["status"].get("reason"),
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("trace", type=Path)
    args = parser.parse_args()
    print(json.dumps(summarize(json.loads(args.trace.read_text())), indent=2))
