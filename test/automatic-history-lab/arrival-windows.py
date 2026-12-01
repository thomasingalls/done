"""Supplement the unmodified lab score with peer DOM timing on a continuously open day."""
import argparse
from collections import Counter
import gzip
import json

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("trace")
args = parser.parse_args()
with (gzip.open if args.trace.endswith(".gz") else open)(args.trace, "rt") as source:
    trace = json.load(source)

cards = [c for c in trace["cards"] if not c.get("error")]
intervals = {}
for role in ("A", "B"):
    for card in sorted((c for c in cards if c["role"] == role), key=lambda c: c["ready"]):
        day = card["day"]
        key = (role, day)
        if key in intervals:
            intervals[key][1] = card["acked"]
        else:
            intervals[key] = [card["ready"], card["acked"]]

# Both type loops move forward through distinct days. Between the first ready and
# the last completed submission on that same day, the peer never navigated away.
# Join on the sender's actual Enter keydown, just as the main scorer does.
keydown = {r: {k[4]: k[0] for k in trace["page"][r]["keys"] if k[3] == "Enter"}
           for r in ("A", "B")}
samples = []
counts = Counter()
for card in cards:
    sender = card["role"]
    peer = "B" if sender == "A" else "A"
    start = keydown[sender].get(card["id"])
    if start is None or start < trace["marks"]["ready" + peer] + 30_000:
        counts["no-enter-or-before-peer-ready"] += 1
        continue
    observed = trace["page"][peer]["seen"].get(card["id"])
    if observed is None:
        counts["unobserved"] += 1
        continue
    first = observed[0]
    interval = intervals.get((peer, card["day"]))
    if interval and interval[0] <= start <= first <= interval[1]:
        counts["continuously-on-day"] += 1
        samples.append(first - start)
    elif first >= trace["marks"]["typingEnded"]:
        counts["first-seen-during-census"] += 1
    else:
        counts["outside-continuous-day-window"] += 1

samples.sort()
def quantile(fraction):
    return round(samples[round((len(samples) - 1) * fraction)], 1) if samples else None

print(json.dumps({"counts": dict(counts), "sameDayPeerMs": {
    "median": quantile(0.5), "p95": quantile(0.95), "max": quantile(1)
}}, indent=2))
