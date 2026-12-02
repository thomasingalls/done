"""Summarize measured second replacements, retaining each fence and admission measurement."""
import json
import sys
from pathlib import Path
from statistics import median


def measure(run):
    records = run["size"]
    setup = run["repeat"]
    assert sum(setup["rows"].values()) == records
    assert setup["revision"] == 1 and setup["after"]["revision"] == 2
    assert setup["after"]["retired"] == 0 and setup["after"]["coldTextPreserved"]
    assert run["boundaryTextPreserved"] and run["status"]["reduction"]["stage"] == "complete"
    [(commit_id, _)] = [entry for entry in run["ids"] if entry[1] == "commit"]
    [hold] = [window for window in run["windows"] if window["id"] == commit_id]
    [key] = run["keys"]
    assert key["arm"] == "boundary"
    assert hold["drainStart"] <= setup["firstWrite"] <= key["due"] <= key["handler"]
    assert key["handler"] < hold["end"] <= key["accepted"]
    return {
        "whole hold": hold["end"] - hold["drainStart"],
        "key wait": key["accepted"] - key["handler"],
        "first write to handler": key["handler"] - setup["firstWrite"],
        "signal to acceptance": key["accepted"] - key["due"],
    }


def summarize(paths):
    by_size = {}
    for path in sorted(paths):
        run = json.loads(path.read_text())
        by_size.setdefault((run["repeat"]["original"], run["size"]), []).append(measure(run))
    for (original, size), trials in sorted(by_size.items()):
        print(f"{size:,} new rows after reducing {original:,}")
        for label in trials[0]:
            values = [trial[label] for trial in trials]
            print(f"  {label} (ms): " + ", ".join(f"{n:.1f}" for n in values)
                  + f" (median {median(values):.1f})", end="")
            if label in ("whole hold", "key wait"):
                print(f", {sum(n < 100 for n in values)}/{len(values)} under 100 ms", end="")
            print()


if __name__ == "__main__":
    summarize([Path(arg) for arg in sys.argv[1:]])
