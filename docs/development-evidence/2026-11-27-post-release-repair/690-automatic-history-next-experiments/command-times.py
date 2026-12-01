"""Measure command windows in retained 684/686 traces; no app or service is started."""
import gzip
import json
import sys
from pathlib import Path


def seconds_in_window(intervals, start, end):
    covered_until = start
    total_ms = 0
    for left, right, *_ in sorted(intervals, key=lambda row: row[0]):
        if left >= end:
            break
        total_ms += max(0, min(right, end) - max(left, start, covered_until))
        covered_until = max(covered_until, right)
    return total_ms / 1000


for name in sys.argv[1:]:
    path = Path(name)
    with (gzip.open(path, 'rt') if path.suffix == '.gz' else path.open()) as file:
        trace = json.load(file)
    for device, events in trace['sched'].items():
        starts = {}
        worker = trace['worker'][device]
        for at, kind, *args in events:
            if kind == 'start':
                starts[args[0]] = at
            if kind != 'end' or args[0] not in ('create', 'verify', 'prune'):
                continue
            start = starts.pop(args[0])
            print(path.name, device, args[0],
                  f'{(at - start) / 1000:.3f}',
                  f'{seconds_in_window(worker["f"], start, at):.3f}',
                  f'{seconds_in_window(worker["p"], start, at):.3f}')
