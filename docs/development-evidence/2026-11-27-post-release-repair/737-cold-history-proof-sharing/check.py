"""Check the recorded service outcomes and the work each participant did."""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROLES = ("prune", "latest")


def read_arms(name, positions):
    arms = {}
    for line in (HERE / name).read_text().splitlines():
        arm = json.loads(line)
        assert arm["positions"] == positions and arm["arm"] not in arms
        arms[arm["arm"]] = arm
    return arms


def outcome(arm, role):
    result = arm[role]
    return "verified" if result.get("verified") is True else result["refusal"]


def check_success(arm, role):
    evidence = arm["counters"][role]
    for event in ("authority", "request", "endWitness", "commitSeal", "authorize",
                  "finalExpiry", "finishAuthorization"):
        assert evidence.get(event, 0) >= 1, (arm["arm"], role, event)
    assert evidence["cut"] >= 2
    if role == "latest":
        assert evidence["served"] >= 2
    assert arm[role]["sequence"] == 2


def check_work_pair(separate, shared, first, positions):
    follower = "latest" if first == "prune" else "prune"
    for role in ROLES:
        assert separate["counters"][role]["rows"] == positions
    assert shared["counters"][first]["rows"] == positions
    counters = shared["counters"][follower]
    assert counters.get("rows", 0) == 0 and counters["used"] == counters["waiter"] == 1


ok = "verified"
integrity = "ledger-integrity"
denied = "authorization:grant-required"
controls = read_arms("controls.jsonl", 96)
cases = {
    "prune-intact": (ok, ok), "latest-intact": (ok, ok),
    "prune-bad-row": (integrity, integrity), "prune-change-row": (integrity, integrity),
    "prune-change-witness": (integrity, integrity),
    "prune-expire-latest": (ok, "unavailable"), "prune-expire-prune": ("unavailable", ok),
    "latest-deny-prune": (denied, ok), "prune-deny-latest": (ok, denied),
    "prune-clear-flight": (ok, ok),
}
assert len(controls) == 2 * len(cases)
for case, expected in cases.items():
    separate, shared = (controls[f"{case}-{mode}"] for mode in ("separate", "shared"))
    for arm in (separate, shared):
        assert tuple(outcome(arm, role) for role in ROLES) == expected, arm["arm"]
        assert arm["retired"] == (95 if expected[0] == ok else 0)
        for role, result in zip(ROLES, expected):
            if result == ok:
                check_success(arm, role)
    if "intact" in case:
        check_work_pair(separate, shared, case.split("-")[0], 96)
    if case in ("prune-change-row", "prune-change-witness"):
        assert not any(c.get("used") or c.get("waiter") for c in shared["counters"].values())
    if case in ("prune-bad-row", "prune-clear-flight"):
        follower = shared["counters"]["latest"]
        assert follower["fallback"] == 1 and not follower.get("used")
    if case == "prune-clear-flight":
        for arm in (shared, separate):
            assert sum(c.get("clear", 0) for c in arm["counters"].values()) == 1

deep = read_arms("depth-35000.jsonl", 35_000)
assert len(deep) == 4
for first in ROLES:
    separate, shared = (deep[f"{first}-intact-{mode}"] for mode in ("separate", "shared"))
    check_work_pair(separate, shared, first, 35_000)
    for arm in (separate, shared):
        for role in ROLES:
            assert outcome(arm, role) == ok
            check_success(arm, role)
        assert arm["retired"] == 2048 and arm["prune"]["remaining"] == 32_951
        assert arm["limitMiB"] == 1024 and arm["exitCode"] == 0 and not arm["oomKilled"]

print("10 matched control pairs and 4 deep observations checked.")
