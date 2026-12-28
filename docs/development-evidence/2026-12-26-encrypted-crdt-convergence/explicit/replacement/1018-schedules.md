# Phase 1018 · Return across a second cut

Patch 0419 · [Tests](Schedules.scala) · [phase 932](../intent/932-replace.md)

The earlier two-cut case retained semantic history. Does the [new summary](1017-basis.md) preserve late placement, prior decisions and the next command across two replacements even when the first two late inputs leave a target unresolved?

**288/288 schedules agreed on the next command.** In 2,016 comparisons with complete replay, the first two late arrivals, second reopen, two remaining arrivals, freshly encrypted retry of z and a subsequent command all agreed. No fallback to the full reader. Run `bash run.sh Guards Schedules`.

* Both distinct and identical letters under two A2 occurrences at the same clock. Six starting cuts for each. They cover deletion, exclusion, a truly missing target, withdrawal with an available Q field, two distinct deletes plus a historically verified owner withdrawal whose action loses eligibility, and both occurrences live.
* All 24 permutations of z anchored at x, v anchored at the competing y, r at the beginning, and x from the restored journal. Retrying z changed no summary record. After reunion the replacement generated a fresh command from the first visible anchor and its highest retained clock. When P was withdrawn the command used Q. The comparison used the full reader's generator with the same nonce, compared exact event and node data, then delivered the command to both.
* A separate authenticated Q-only certificate for A2 blocked the old P-dependent insertion on return. The independent r stayed visible. Eight negative checks covered image alteration, truncation, resealing an incomplete table under the wrong pin, wrong local key, another roster, wrong generation, stale image and stale pin. Four packet/contract controls covered wrong signature, forged withdrawal and unsupported heads and cursor claims. Two signed malformed targets matched the reference refusals.
* The full comparison also rejected four deliberately defective summaries generated **before** pinning. Dropping the deletion, exclusion or withdrawal or retargeting the deletion changed an observation. A valid local seal alone would have accepted each mistake. These are comparison controls, not detection of a compromised local writer by the store.

The independently held expected pin is a premise. The harness writes and reopens encrypted byte arrays. It does not show durability of a pin update, rollback protection after restoring all state together or transport of a verified summary to a new device.
