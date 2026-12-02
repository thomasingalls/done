"""Evaluate the phase 594 scheduler trace on the November 30 eligibility rule."""
from bisect import bisect_right


def evaluate(rows, unmet, end, tolerance):
    times = [r[0] for r in unmet]
    failures, starts = [], []
    scheduled = checked = checking = required = None
    delayed = 0

    def blockers(at):
        i = bisect_right(times, at) - 1
        if i < 0:
            return {"unknown-readiness"}
        return set(unmet[i][1].split(",")) - {"", "sync"}

    def eligible_gap(origin, until, recheck=None):
        """First expired eligible interval. Only actual blocker time excuses a wait."""
        edges = {origin, until}
        edges.update(t for t in times if origin < t < until)
        if recheck:
            edges.update(t for t in recheck if origin < t < until)
        first = None
        saved_wait = check_wait = 0
        for a, b in zip(sorted(edges), sorted(edges)[1:]):
            blocked = blockers(a)
            checking_now = recheck and recheck[0] <= a < recheck[1]
            if blocked or checking_now:
                saved_wait += (b - a) if 'durable' in blocked else 0
                check_wait += (b - a) if checking_now else 0
                first = None
            else:
                if first is None:
                    first = a
                if b - first > tolerance:
                    return first, saved_wait, check_wait
        return None, saved_wait, check_wait

    def check_unstarted(at):
        if scheduled is not None:
            due, floor = scheduled
            deadline = max(due, floor) + 60_000
            if at > deadline and eligible_gap(deadline, at)[0] is not None:
                failures.append((due, "eligible command did not start"))

    for row in rows:
        at, event, *v = row
        if event == 'sched':
            if scheduled is not None and scheduled[0] != v[0]:
                check_unstarted(at)
            scheduled = None if v[0] is None else (v[0], v[5])
        elif event == 'attempt':
            delayed = v[4] or 0
            if scheduled is not None:
                scheduled = (scheduled[0], max(scheduled[1], delayed))
        elif event == 'hint' and not v[0] and v[2] and v[1] not in (None, 'inspect'):
            required = v[1]
        elif event == 'recheck':
            if checking is None:
                failures.append((at, 'recheck without inspection'))
            checked = (v[0], checking, at) if checking is not None and v[1] else None
            required = checking = None
        elif event == 'start':
            command, due, retry = v[:3]
            if due is None:
                failures.append((at, 'missing due time'))
                continue
            origin = max(due, retry or 0, delayed)
            delayed = 0
            interval = checked[1:] if checked and checked[0] == command else None
            deadline = origin + 60_000
            late, durable, inspecting = (None, 0, 0)
            if at > deadline:
                late, durable, inspecting = eligible_gap(deadline, at, interval)
            if blockers(at) or at < origin or (command != 'inspect' and (checking is not None or required == command)):
                failures.append((at, 'started before eligibility'))
            if late is not None:
                failures.append((at, 'missed eligible turn'))
            starts.append(dict(command=command, due=due, start=at, durableAfterBoundMs=durable,
                               recheckAfterBoundMs=inspecting))
            scheduled = checked = None
            if command == 'inspect' and v[6]:
                checking = at
            elif command == 'inspect':
                required = None
        elif event == 'fail':
            checking = checked = required = None
    check_unstarted(end)
    if checked is not None and end - checked[2] > tolerance and not scheduled:
        if eligible_gap(checked[2], end)[0] is not None:
            failures.append((checked[2], 'eligible rechecked action did not start'))
    return {'starts': starts, 'failures': failures, 'pass': bool(starts) and not failures}
