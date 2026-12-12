# Phase 796 — Can a skipped self read avoid signing too?

Start at 0196, tree `ffa5e172385a4a4299dcd5e8730d595952f213f9`. The [previous comparison](../2026-12-12-acknowledged-self/README.md) saved 437 dispatches but prepared 115 more signed requests in four matched pairs on loopback. Keep the envelope, exact-cursor and post-signature experiments independent.

## Decision boundary

* Only consider postponing the signature for a self selection in the second slot of a two-publisher sweep with an existing empty self check and an empty peer result for this sweep. Use the same authenticated projection, proof of at most eight acknowledgements, publication state and pending-submission test as phase 794.
* Reserve the normal primary width. Run the existing peer planner once. Its check for a wanted probe changes the cooldown. Every captured probe needs a real primary. Keep all other selections, single-position isolation, backlog, manual reads, due-send yields and fairness rules.
* Check authority and the retention stamp before deciding. Preserve the final check after signing any actual request, including a fallback read when the decision becomes ineligible. A skipped read creates no signed primary, probe, outstanding request, verified result, cursor advance or new time allowance. The five seconds start with the actual check. An earlier repair timer still wins.
* Measure the signature call sites. In the new Worker require zero signed primaries on a skip and one fresh final authority check. Keep the assertions for authentic empty results, lost replies, elapsed time, signed probes and real read paths. Include a lost reply after an actual extension.

## Comparison

Use the saved generated phase 686 profiles, A with 1,000 uploads and B with 101. Type a card on each every 400 ms for 120 seconds. Copy the service and both profiles for every arm. No production service, original accounts, extra service logging, CPU slowdown or browser-wide traffic shaping.

Add 40 ms per direction to the gateway’s loopback connection to the service, including notification bytes. Target 80 ms added round trip. Check the relay on synthetic traffic, including an open stream. Report measured delays separately. This models propagation delay without simulating radio transitions, loss, bandwidth limits or a phone CPU.

Compare three independent builds. C is 0196, L is phase 794 (reuse after signing) and E is the new decision before signing. Run C, L, E and then E, L, C. Repeat the direct comparison L, E and then E, L. Primary contrast E versus L isolates signature deferral under the same simulated delay. Compare E with C in the common first two rounds. Report arrivals, prepared signatures, self dispatches, all read calls, peer probes, observed age, p50, p95 and host occupancy. Keep individual comparisons visible. Do not mix the previous loopback results into these totals.
