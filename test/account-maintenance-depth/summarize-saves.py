"""Summarize the test-only timestamps of one Chromium trace. Times are milliseconds."""
import json
import sys


def summarize(run):
    saves = []
    for window in run["windows"]:
        ident = window["id"]
        points = {row[1]: row[2:] for row in run["timing"] if row[0] == ident}
        if "verified" not in points:
            continue
        def span(begin, end):
            return round(points[end][0] - points[begin][0], 2)
        saves.append(dict(
            id=ident,
            held=round(window["end"] - window["drainStart"], 2),
            drain=round(window["start"] - window["drainStart"], 2),
            enter=round(points["capture"][0] - window["start"], 2),
            captureAndMatch=span("capture", "matched-prefix"),
            newPrefix=span("matched-prefix", "authenticate-delta"),
            delta=span("authenticate-delta", "reserve"),
            reserve=span("reserve", "seal"),
            bytes=points["reserve"][1], chunks=points["reserve"][2],
            seal=span("seal", "open-auxiliary"),
            openAuxiliary=span("open-auxiliary", "transaction"),
            transaction=span("transaction", "readback"),
            readback=span("readback", "verified"),
            release=round(window["end"] - points["verified"][0], 2),
            maxBoundaryKey=max(
                (round(k["accepted"] - k["due"], 2) for k in run["keys"]
                 if k["arm"] == "boundary" and window["drainStart"] <= k["due"] <= window["end"]),
                default=None),
        ))
    if not saves:
        raise ValueError("No verified save in this run")
    return {"size": run["size"], "saves": saves}


if __name__ == "__main__":
    for name in sys.argv[1:]:
        with open(name) as source:
            print(json.dumps(summarize(json.load(source))))
