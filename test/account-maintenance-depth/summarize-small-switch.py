"""Print phase 659 fence, key and nested reopen timings from the native fixture JSON."""
import json
import sys
from pathlib import Path


def summarize(run):
    [(commit_id, _)] = [entry for entry in run["ids"] if entry[1] == "commit"]
    [window] = [w for w in run["windows"] if w["id"] == commit_id]
    [key] = [k for k in run["keys"] if k["arm"] == "boundary"]
    switch = run["switch"]
    spans = {name: (start, end) for name, start, end in run["finalMeasurements"]}
    assert run["physical"]["retired"] == run["size"] == switch["rows"]
    assert run["status"]["reduction"]["stage"] == "complete"
    assert window["drainStart"] <= switch["begin"] <= switch["write"] <= key["handler"]
    assert key["handler"] < window["end"] <= key["accepted"]
    assert switch["complete"] <= switch["headChecked"] <= window["rebindStart"]
    assert switch["fullReplays"] == 1
    if run["reader"] == "fold":
        assert switch["foldEligible"] is False
    if "boundaryTextPreserved" in run:
        assert run["boundaryTextPreserved"] and window["boundRevision"] == run["physical"]["revision"]

    # Contiguous, non-overlapping intervals, from admission drain to release.
    boundaries = [
        ("page and Worker before strict transaction", switch["begin"]),
        ("strict switch", switch["complete"]),
        ("read and authenticate active head", switch["headChecked"]),
        ("invalidate old view and change mode", spans["retentionReadback"][0]),
        ("reread and compare selected inventory", spans["retentionReadbackCompare"][1]),
        ("reload persisted logical state", spans["retentionReload"][1]),
        ("independent candidate replay", spans["retentionReplay"][1]),
        ("repeat authority and journal checks", spans["retentionEndAuthority"][1]),
        ("remove saved preparation", spans["retentionAuxCleanup"][1]),
        ("dispose preparation, proofs and owner view", spans["retentionCleanup"][1]),
        ("handoff to Window", window["rebindStart"]),
        ("Window journal rebind", window["rebindEnd"]),
        ("release page admission", window["end"]),
    ]
    previous = window["drainStart"]
    timings = {}
    for label, end in boundaries:
        assert end >= previous
        timings[label] = round(end - previous, 1)
        previous = end
    nested = {}
    adoption = [(a, b) for label, a, b in switch["parts"] if label == "adopt reduced receive ledger"]
    for name, start, end in switch["parts"]:
        if name == "erase superseded verified buffers" and not any(
            a <= start <= end <= b for a, b in adoption
        ):
            continue  # The continuation seeds its separate, empty verifier later.
        nested[name] = nested.get(name, 0) + end - start
    return {
        "records": run["size"], "reader": run["reader"],
        "hold": round(window["end"] - window["drainStart"], 1),
        "switch_through_rebind": round(window["rebindEnd"] - switch["begin"], 1),
        "boundary_handler_after_first_write": round(key["handler"] - switch["write"], 1),
        "key_handler_to_accept": round(key["accepted"] - key["handler"], 1),
        "key_due_to_accept": round(key["accepted"] - key["due"], 1),
        "release_to_accept": round(key["accepted"] - window["end"], 1),
        "parts": timings,
        "nested": {name: round(duration, 1) for name, duration in nested.items()},
    }


if __name__ == "__main__":
    for path in map(Path, sys.argv[1:]):
        print(json.dumps(summarize(json.loads(path.read_text())), indent=2))
