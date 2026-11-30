"""Summarize native page fence windows, retaining scheduled and handled key waits separately."""
import json
import sys
from pathlib import Path


def summarize(path):
    run = json.loads(path.read_text())
    keys = run["keys"]
    labels = dict(run["ids"])
    start = keys[0]["due"]
    windows = []
    for w in run["windows"]:
        kind = labels[w["id"]]
        scheduled = [k for k in keys if w["start"] <= k["due"] < w["end"]]
        handled = [k for k in keys if w["start"] <= k["handler"] < w["end"]]
        windows.append({
            "kind": kind, "startMs": round(w["start"] - start, 1),
            "holdMs": round(w["end"] - w["start"], 1),
            "keysDue": len(scheduled), "handlersInFence": len(handled),
            "maxScheduledToAcceptedMs": longest(scheduled, "due"),
            "maxHandlerToAcceptedMs": longest(handled, "handler"),
        })
    regular = [k for k in keys if k["arm"] != "boundary"]
    assert len(regular) == 2 * run["count"]
    assert all(k["accepted"] >= k["handler"] for k in keys)
    if path.stem.startswith("holds-"):
        assert run["status"]["progress"]["stage"] == "complete"
        assert {"save", "commit"} <= {w["kind"] for w in windows}
    if path.stem.startswith(("collision-", "commitkey-", "exchangekey-")):
        kind = "save" if path.stem.startswith("collision-") else "commit"
        assert any(w["kind"] == kind and w["handlersInFence"] for w in windows)
    if path.stem.startswith("exchangekey-"):
        assert run["status"]["progress"]["stage"] == "complete"
    return {
        "run": path.stem, "records": run["size"], "regularKeys": len(regular),
        "boundaryKeys": len(keys) - len(regular),
        "maxRegularWaitMs": longest(regular, "due"),
        "progress": run["status"].get("progress", {}).get("stage"),
        "reasonAtEnd": run["status"].get("reason"), "windows": windows,
    }


def longest(keys, origin):
    return round(max(k["accepted"] - k[origin] for k in keys), 1) if keys else None


if __name__ == "__main__":
    print(json.dumps([summarize(Path(p)) for p in sys.argv[1:]], indent=2))
