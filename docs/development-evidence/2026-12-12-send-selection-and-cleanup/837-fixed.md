# Phase 837 · Fixed upload after repairing the audit scheduler

The shared traversal saved 14.8–16.6 ms during replacement of verified results in every pair where it was present. Combining the opening saved one transaction but the two fixed sends with that change alone spent **more** time locally than their respective controls. The combined build had one essentially flat comparison and one substantially faster send.

[Plan](836-plan.md) · [Open](matrix-open.json) · [Walk](matrix-walk.json) · [Both](matrix-both.json) · [Check](check-fixed.mjs)

## Exact upload

Three four-send sequences. Each pair compares the named candidate against its own adjacent Base. Each cell below shows the two **candidate minus Base** differences, first with Base first and then with Base last. Lower is faster. Local time includes preparation, readback and recording submission results, subtracting only the transport interval from the send step. Adoption includes traversal of both retained and retired objects across all six replacements. Preparation and adoption overlap. All times in milliseconds.

| Treatment | Total warm loads | Local | Preparation | Adoption | Store shape |
| --- | ---: | ---: | ---: | ---: | ---: |
| Open | 16 | +10.1 / +9.0 | +9.6 / +7.2 | +4.4 / +2.1 | +3.6 / −1.9 |
| Walk | 17 | −5.9 / −11.4 | −2.4 / −0.9 | −15.4 / −16.6 | +3.5 / −0.3 |
| Both | 16 | −1.1 / −42.2 | +2.0 / −35.2 | −14.8 / −16.6 | −3.6 / −8.6 |

All twelve sends used the same saved profile and exact four synthetic source references in the same order, checked by the [harness](../../../test/automatic-history-lab/fixed-send.mjs) against the seed before writing the summaries. Each submitted and the service accepted one position, 1,003. Each reported 11 authority checks, three signing loads and six prefix checks. Open and Both used six envelope loads and checked 256 rolling rows across the whole send. Base and Walk used seven envelope loads and checked 272. Each load still advanced a full 16-row slice. This is one fewer opportunity for the rolling scan per send with Open. Its forced thresholds are unchanged.

Base local time ranged from 338.0 to 358.9 ms. In the first Open pair adoption alone moved 4.4 ms despite no change to adoption code. These single-send timings establish load counts and the size of the targeted effects. They are insufficient to establish the impact on delivery.

## Reproduction

Use 0237 (0236 runtime plus the plan), and the optional 804 and 807 patches described in the [plan](836-plan.md), excluding their old generated docs. The two patches apply in either order. The resulting source and test diffs compared byte for byte. The only overlap is in two separate source anchors in the diagnostic preparation transform. No per-site shape transform or ownership counter transform was enabled.

Build per [764](../2026-12-11-send-storage/README.md) with `LAB_FIXED_PROBE=1`, `VITE_ACCOUNT_LEDGER_PROFILE=1` and the incremental, coordinated-2000, range receive, automatic history, retention and resume settings of [820](../2026-12-12-warm-audit-retries/820-method.md). Use the existing generated warmed fixture, a fresh copy each time, and `LAB_FIXED_ORDER=abba` with Base as A. No deliberate latency for the fixed runs. Run `node check-fixed.mjs` to print all raw comparison rows and verify the counts.

| Account Worker | Fixed SHA-256 | Simultaneous SHA-256 |
| --- | --- | --- |
| Base | `99408529814a7f8d6cafd811cd805e3c44fd011853ca072974bf06d12339987e` | `8eaa144062e901dd0aa0701b7c973fc963df321eef4243794be16056d2c2f49c` |
| Open | `d302ef857a4ab4450e964aa913c003ae69755f0023070f4ed45b6be60ce0d5ba` | `94903aec4f89d5cdc7cf6632fdae7e12653b6e036b7d5419c7b02aeeab76a427` |
| Walk | `2cf6744e176a0a1fd1ef51ba3ea7455eef863d4e7e3083f83eae871782972762` | `17d6d19461f31c19585a300431b49418cdb31fe9a9dc787cc060d88298694a8e` |
| Both | `bc890d852fee1244853a5c960d775708f3a45b8783111a2fec453f1ef01d41f1` | `78e3a2511756b7ec64d2a1e80dec93b784302328fa72496b7a5283d20f805a32` |

The Base simultaneous Worker matches the [831](../2026-12-12-warm-audit-scheduling/README.md) measured build byte for byte. These comparisons use new runs.
