# Phase 798 — Skipping before signing on a delayed link

**Keep this as an independent experiment.** Deciding early did avoid the primary signature every time a check was reused. Total signatures fell 2.7% against the previous candidate. Peer display did not get reliably faster.

[Plan](796-plan.md) · [Implementation, recovery and reproduction](797-checks.md) · [Reconcile all trials](check-signing.mjs)

## Scope and outcomes

Ten sequential desktop Chromium trials used the same generated two-device account on a fresh service copy per run. Both profiles wrote a card every 400 ms for two minutes. The test delayed traffic between the gateway and the service by 40 ms per direction, including notification messages. Mean added chunk delay was 41.0–41.5 ms per direction. The largest observed chunk delay was 107 ms. This simulates propagation on a shared machine and does not model mobile CPU, network jitter, packet loss or limited bandwidth.

All 5,984 cards were observed locally and on the other profile after drain. The standard build ran twice. The direct comparison has four matched pairs between the late decision from phase 794 and the early decision from phase 797. Two late trials each entered one additional card per writer at the cadence boundary. The totals cover 2,396 cards for late and 2,392 for early. Trace edges left two unmatched transport starts on standard, zero on late and three on early. The counts below are from completed groups. The [checker](check-signing.mjs) reconciles these with the independent transport starts, input, display and signing observations.

## Signatures and fairness

* The early build completed 1,812 observed groups. It avoided the primary signature on all 82 skipped self turns. Four used an unchanged cursor and 78 crossed verified acceptances. The oldest use was 4,981 ms. All skips passed the fresh authority and retention checks. Seven unsigned deferrals needed a real request and checked authority again after signing. No idle fallback created a synthetic empty page or decision.
* Of 285 real self dispatches, 262 carried a planned peer probe, 19 were classified as expired and four as initial. The preceding build made 278 real self reads with 259 probes. No probe was lost to an early skip. The next selection used writing from 130 early probes versus 146 late ones. Preserving each planned probe does not fix how often it will find useful writing.
* Compared with late, early prepared 1,861 signed reads instead of 1,913. The four paired changes were −8, −22, −8 and −14. Across the four runs receiver A prepared ten more signatures and B prepared 62 fewer. A had seven skips and B had 75. At this delay most real self reads were carrying a probe. There was far less standalone work to remove than in the [previous loopback experiment](../2026-12-12-acknowledged-self/README.md).
* Total read calls went from 1,579 to 1,599. The 52-signature net saving is compatible with 82 early skips. Across the matched runs early made 20 more primary calls and signed three more probes, while late had signed 75 primaries it then discarded. The two schedules present different opportunities. The difference in calls is about 1.3%.

## Display and interpretation

* The A → B mean run p95 rose by 46 ms. The B → A mean run p95 rose by 5.75 ms. Both directions were slower in three of four pairs. The fourth B → A comparison improved by 375 ms on a quieter host for the early build. That single pair offsets most of the other three increases. The median of the four paired differences was +56.5 ms for A → B and +48 ms for B → A. Each build's median display time was close to the other's. There is too little evidence to attribute a regression to the change.
* Against the standard build in the two common rounds, early made 52 fewer calls and prepared 56 fewer signatures. Its average A → B p95 was 142 ms lower and B → A was 166 ms higher. Those comparisons combine the reuse policy and timing of signing. Only the comparison with late isolates moving the decision.
* For the slowest 5% of cards by total arrival time in the early build, acceptance to page averaged 918 ms for A → B and 1,237 ms for B → A. Of that interval, the receiving device spent 571 and 728 ms respectively in its own send turns, compared with 106 and 114 ms in the self-read stage. These are elapsed overlaps, not a causal estimate of what a different scheduler would save. The same cards also spent 1,217 and 919 ms respectively before submission at the originating device.

I would next profile envelope and submission preparation on this delayed workload, measuring which work repeats across those two steps. Reducing the duration of a send can help both outgoing and incoming writing while keeping the scheduler's fair alternation. Do not infer that a particular existing envelope candidate should be enabled.

## Handoff

The main series through 0199 retains the 0196 runtime. Phase 797 is an optional reversible patch containing the full experimental change, counters and relay. Do not stack it with the phase 770, 791 or 794 patches. The separate [pilot](sigpilot.json) and its [host observations](sigpilot-host.json) are excluded. Run `node check-signing.mjs` here to check the retained aggregates. Labels use Standard for 0196, Late for phase 794 and Early for phase 797.

## Simultaneous writing

Both profiles enter a new card every 400 ms for two minutes on each disposable copy. Device A starts with 1,000 uploads and B with 101. Name the receiver below. A receives B’s writing. Times are milliseconds. Pair columns give early minus late. Means average run statistics, without pooling cards.

| Measure | Receiver | Late | Early | Pair 1 | Pair 2 | Pair 3 | Pair 4 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Read calls | A | 174.5 | 177.75 | +2 | -1 | +3 | +9 |
|  | B | 220.25 | 222 | +7 | -1 | +6 | -5 |
| Signed reads prepared | A | 197.75 | 200.25 | +2 | -2 | +2 | +8 |
|  | B | 280.5 | 265 | -10 | -20 | -10 | -22 |
| Self dispatches skipped | A | 1.25 | 1.75 | +1 | -2 | -1 | +4 |
|  | B | 17.5 | 18.75 | +1 | -1 | +4 | +1 |
| Via acknowledgements | A | 1 | 1.75 | +1 | -1 | -1 | +4 |
|  | B | 17 | 17.75 | +0 | -2 | +3 | +2 |
| Self calls | A | 25.5 | 27 | +1 | +3 | +2 | +0 |
|  | B | 44 | 44.25 | +1 | +1 | -1 | +0 |
| Fresh peer checks with writing | A | 135.5 | 133.5 | -6 | -3 | +0 | +1 |
|  | B | 116.75 | 117 | +4 | -3 | +4 | -4 |
| Fresh empty peer checks | A | 13.5 | 17.25 | +7 | -1 | +1 | +8 |
|  | B | 59.5 | 60.75 | +2 | +1 | +3 | -1 |
| Peer probes sent with self | A | 22 | 22.5 | +1 | +1 | +0 | +0 |
|  | B | 42.75 | 43 | +1 | +0 | -1 | +1 |
| Useful on next selection | A | 7 | 5.75 | -5 | -1 | -2 | +3 |
|  | B | 29.5 | 26.75 | -2 | +1 | -7 | -3 |
| Uploads carrying test cards | A | 176.5 | 175.75 | -6 | +0 | +2 | +1 |
|  | B | 154.25 | 154 | +2 | +0 | +0 | -3 |
| Enter to peer p50 | A | 1148.75 | 1148.5 | +37 | +5 | +34 | -77 |
|  | B | 1126.75 | 1131 | -38 | +27 | +11 | +17 |
| Enter to peer p95 | A | 2087.5 | 2093.25 | +302 | +83 | +13 | -375 |
|  | B | 1912.25 | 1958.25 | -113 | +1 | +184 | +112 |
| Commit to page p95 | A | 1176.75 | 1237.5 | +121 | +317 | +138 | -333 |
|  | B | 925 | 1031.5 | +71 | +212 | +100 | +43 |

## Three-way comparison in the first two rounds

These are the only rounds with all three builds. Counts sum both profiles over the two runs. Latencies average the two run p95 values for each direction.

| Build | Calls | Signed | Self | Skips | Via acknowledgements | Probes | Used next | A → B p95 | B → A p95 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Standard | 849 | 984 | 192 | 0 | 0 | 135 | 70 | 2112.5 | 1970 |
| Late | 790 | 958 | 137 | 40 | 39 | 128 | 74 | 2026.5 | 1943.5 |
| Early | 797 | 928 | 143 | 39 | 37 | 131 | 67 | 1970.5 | 2136 |

## Read activity

Calls count single or batch fetch attempts in completed receive groups. Signed includes inner reads, probes and prepared self signatures discarded without dispatch. Peer progress and empty refer to fresh transport groups. Cached counts productive quiet originals. Reused time includes preparation, never a transport wait. Edge is unmatched transport starts.

| Trial | To | Calls | Signed | Skipped | Skip ms | Self | Probes | Used next | Peer progress | Peer empty | Cached | Positions | Decisions | Edge |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Standard 1 | A | 181 | 205 | 0 | 0 | 29 | 24 | 5 | 135 | 17 | 5 | 176 | 0 | 1 |
|  | B | 250 | 297 | 0 | 0 | 69 | 47 | 31 | 112 | 69 | 31 | 158 | 0 | 1 |
| Late 1 | A | 171 | 192 | 1 | 14 | 23 | 20 | 10 | 140 | 8 | 10 | 181 | 0 | 0 |
|  | B | 222 | 285 | 18 | 227 | 46 | 45 | 32 | 113 | 63 | 32 | 157 | 0 | 0 |
| Early 1 | A | 173 | 194 | 2 | 26 | 24 | 21 | 5 | 134 | 15 | 5 | 175 | 0 | 0 |
|  | B | 229 | 275 | 19 | 265 | 47 | 46 | 30 | 117 | 65 | 30 | 159 | 0 | 0 |
| Early 2 | A | 177 | 202 | 0 | 0 | 30 | 25 | 6 | 131 | 16 | 6 | 182 | 0 | 1 |
|  | B | 218 | 257 | 18 | 233 | 42 | 39 | 26 | 118 | 58 | 26 | 157 | 0 | 0 |
| Late 2 | A | 178 | 204 | 2 | 33 | 27 | 24 | 7 | 134 | 17 | 7 | 183 | 0 | 0 |
|  | B | 219 | 277 | 19 | 261 | 41 | 39 | 25 | 121 | 57 | 25 | 158 | 0 | 0 |
| Standard 2 | A | 169 | 189 | 0 | 0 | 26 | 20 | 11 | 128 | 15 | 11 | 174 | 0 | 0 |
|  | B | 249 | 293 | 0 | 0 | 68 | 44 | 23 | 114 | 67 | 23 | 156 | 0 | 0 |
| Late 3 | A | 176 | 199 | 1 | 17 | 26 | 22 | 7 | 134 | 16 | 7 | 178 | 0 | 0 |
|  | B | 220 | 281 | 15 | 200 | 46 | 46 | 31 | 114 | 60 | 31 | 157 | 0 | 0 |
| Early 3 | A | 179 | 201 | 0 | 0 | 28 | 22 | 5 | 134 | 17 | 5 | 180 | 0 | 0 |
|  | B | 226 | 271 | 19 | 290 | 45 | 45 | 24 | 118 | 63 | 24 | 157 | 0 | 1 |
| Early 4 | A | 182 | 204 | 5 | 63 | 26 | 22 | 7 | 135 | 21 | 7 | 178 | 0 | 1 |
|  | B | 215 | 257 | 19 | 267 | 43 | 42 | 27 | 115 | 57 | 27 | 155 | 0 | 0 |
| Late 4 | A | 173 | 196 | 1 | 20 | 26 | 22 | 4 | 134 | 13 | 4 | 176 | 0 | 0 |
|  | B | 220 | 279 | 18 | 241 | 43 | 41 | 30 | 119 | 58 | 30 | 156 | 0 | 0 |

## Checks on the early build

Checked groups completed a fresh authority check and a final retention stamp check. Fallback counts real requests signed after the decision. Those have a further authority check after signing. The signature counters observe completed signatures at the two call sites.

| Trial | To | Checked groups | Skipped before signing | Fallback | Primary signatures | Probe signatures |
| --- | --- | --- | --- | --- | --- | --- |
| Early 1 | A | 180 | 2 | 0 | 173 | 21 |
|  | B | 278 | 19 | 1 | 229 | 46 |
| Early 2 | A | 184 | 0 | 0 | 177 | 25 |
|  | B | 262 | 18 | 3 | 218 | 39 |
| Early 3 | A | 184 | 0 | 0 | 179 | 22 |
|  | B | 269 | 19 | 0 | 226 | 45 |
| Early 4 | A | 194 | 5 | 2 | 182 | 22 |
|  | B | 261 | 19 | 1 | 215 | 42 |

## Distance from original self check at each skip

A zero means an identical cursor. Age is the maximum time in milliseconds since preparation of the real self check. Both reuse candidates record distances and ages.

| Trial | To | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | Max age |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Late 1 | A | 0 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 1701 |
|  | B | 0 | 2 | 4 | 5 | 4 | 1 | 0 | 1 | 1 | 4974 |
| Early 1 | A | 0 | 0 | 0 | 0 | 2 | 0 | 0 | 0 | 0 | 3889 |
|  | B | 1 | 2 | 4 | 6 | 4 | 1 | 1 | 0 | 0 | 3828 |
| Early 2 | A | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
|  | B | 1 | 3 | 5 | 1 | 2 | 1 | 3 | 2 | 0 | 4981 |
| Late 2 | A | 1 | 0 | 0 | 0 | 1 | 0 | 0 | 0 | 0 | 2907 |
|  | B | 0 | 3 | 5 | 2 | 2 | 4 | 2 | 1 | 0 | 4402 |
| Late 3 | A | 0 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 2032 |
|  | B | 0 | 1 | 4 | 5 | 3 | 1 | 0 | 1 | 0 | 4320 |
| Early 3 | A | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
|  | B | 1 | 2 | 7 | 2 | 2 | 3 | 2 | 0 | 0 | 4278 |
| Early 4 | A | 0 | 0 | 1 | 2 | 2 | 0 | 0 | 0 | 0 | 4560 |
|  | B | 1 | 2 | 6 | 3 | 5 | 0 | 0 | 2 | 0 | 4894 |
| Late 4 | A | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 1265 |
|  | B | 2 | 4 | 1 | 5 | 1 | 2 | 1 | 1 | 1 | 4770 |

## What still required a real self check

One reason per dispatch in the candidate, in priority order. A planned probe takes precedence over a cursor change. Standard had no shortcut. See the [classification and checks](797-checks.md).

| Trial | To | Unsettled | Probe | Initial | Expired | Position changed | Other sweep | Other | Unobserved |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Late 1 | A | 0 | 20 | 1 | 2 | 0 | 0 | 0 | 0 |
|  | B | 0 | 45 | 0 | 1 | 0 | 0 | 0 | 0 |
| Early 1 | A | 0 | 21 | 1 | 2 | 0 | 0 | 0 | 0 |
|  | B | 0 | 46 | 0 | 1 | 0 | 0 | 0 | 0 |
| Early 2 | A | 0 | 25 | 1 | 4 | 0 | 0 | 0 | 0 |
|  | B | 0 | 39 | 0 | 3 | 0 | 0 | 0 | 0 |
| Late 2 | A | 0 | 24 | 1 | 2 | 0 | 0 | 0 | 0 |
|  | B | 0 | 39 | 0 | 2 | 0 | 0 | 0 | 0 |
| Late 3 | A | 0 | 22 | 1 | 3 | 0 | 0 | 0 | 0 |
|  | B | 0 | 46 | 0 | 0 | 0 | 0 | 0 | 0 |
| Early 3 | A | 0 | 22 | 1 | 5 | 0 | 0 | 0 | 0 |
|  | B | 0 | 45 | 0 | 0 | 0 | 0 | 0 | 0 |
| Early 4 | A | 0 | 22 | 1 | 3 | 0 | 0 | 0 | 0 |
|  | B | 0 | 42 | 0 | 1 | 0 | 0 | 0 | 0 |
| Late 4 | A | 0 | 22 | 1 | 3 | 0 | 0 | 0 | 0 |
|  | B | 0 | 41 | 0 | 2 | 0 | 0 | 0 | 0 |

## End to end

Each row shows the number of cards, distinct uploads containing them, Enter to peer display, Enter to submission and acceptance to page. The p95s describe separate distributions and cannot be added.

| Trial | To | Cards | Local observed | Uploads | p50 | p95 | Enter to submit p95 | Commit to page p95 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Standard 1 | A | 299 | 299 | 172 | 1111 | 1913 | 891 | 1141 |
|  | B | 299 | 299 | 154 | 1173 | 2015 | 1142 | 1012 |
| Late 1 | A | 299 | 299 | 178 | 1105 | 1802 | 897 | 1011 |
|  | B | 299 | 299 | 154 | 1156 | 2074 | 1169 | 1005 |
| Early 1 | A | 299 | 299 | 172 | 1142 | 2104 | 962 | 1132 |
|  | B | 299 | 299 | 156 | 1118 | 1961 | 1054 | 1076 |
| Early 2 | A | 299 | 299 | 179 | 1152 | 2168 | 865 | 1513 |
|  | B | 299 | 299 | 154 | 1151 | 1980 | 1042 | 1081 |
| Late 2 | A | 299 | 299 | 179 | 1147 | 2085 | 920 | 1196 |
|  | B | 299 | 299 | 154 | 1124 | 1979 | 1144 | 869 |
| Standard 2 | A | 299 | 299 | 171 | 1154 | 2027 | 965 | 1095 |
|  | B | 299 | 299 | 153 | 1202 | 2210 | 1150 | 1129 |
| Late 3 | A | 300 | 300 | 175 | 1145 | 2047 | 920 | 1060 |
|  | B | 300 | 300 | 154 | 1103 | 1770 | 1053 | 929 |
| Early 3 | A | 299 | 299 | 177 | 1179 | 2060 | 888 | 1198 |
|  | B | 299 | 299 | 154 | 1114 | 1954 | 1082 | 1029 |
| Early 4 | A | 299 | 299 | 175 | 1121 | 2041 | 908 | 1107 |
|  | B | 299 | 299 | 152 | 1141 | 1938 | 1163 | 940 |
| Late 4 | A | 300 | 300 | 174 | 1198 | 2416 | 801 | 1440 |
|  | B | 300 | 300 | 155 | 1124 | 1826 | 1024 | 897 |

## Where the slowest arrivals waited

For the slowest 5% of cards by Enter to peer display in each direction and trial, average times for those same cards in milliseconds. Receiver sending, envelope and submission preparation on that receiver, and self selection are overlapping views of the acceptance to page interval. They must not be added to the total. Group means weight each trial equally.

| Build | Direction | Cards | Total | To submit | To acceptance | To page | To durable | To display | Receiver sending | Envelope | Submission | Self |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Late | A → B | 60 | 2238.5 | 1289.2 | 49 | 803 | 40.2 | 56.8 | 485.8 | 158.8 | 62.0 | 91.2 |
| Late | B → A | 60 | 2319.8 | 844.5 | 48.8 | 1282.2 | 68.2 | 76.2 | 733.2 | 308.0 | 88.0 | 113.8 |
| Early | A → B | 60 | 2311.5 | 1217.2 | 50.2 | 918.2 | 44.8 | 81.5 | 570.8 | 180.3 | 97.6 | 105.7 |
| Early | B → A | 60 | 2392.5 | 919 | 51 | 1237.2 | 111 | 74.5 | 728.2 | 286.7 | 124.0 | 113.8 |

## Host observations in execution order

Elapsed includes opening and closing profiles. The last four columns count missing cards by writer at the end of typing and after drain.

| Trial | Busy | Elapsed s | Drain ms | A stop | B stop | A final | B final |
| --- | --- | --- | --- | --- | --- | --- | --- |
| [Standard 1](sigc1.json) | [47.99%](sigc1-host.json) | 132.5 | 1042 | 2 | 4 | 0 | 0 |
| [Late 1](sigl1.json) | [49.08%](sigl1-host.json) | 132.5 | 1040 | 4 | 3 | 0 | 0 |
| [Early 1](sige1.json) | [49.09%](sige1-host.json) | 132.4 | 1042 | 2 | 2 | 0 | 0 |
| [Early 2](sige2.json) | [50.02%](sige2-host.json) | 132.8 | 1031 | 5 | 3 | 0 | 0 |
| [Late 2](sigl2.json) | [47.41%](sigl2-host.json) | 132.9 | 1552 | 4 | 4 | 0 | 0 |
| [Standard 2](sigc2.json) | [50.25%](sigc2-host.json) | 132.5 | 1042 | 6 | 2 | 0 | 0 |
| [Late 3](sigl3.json) | [51.3%](sigl3-host.json) | 133.1 | 1033 | 3 | 1 | 0 | 0 |
| [Early 3](sige3.json) | [50.57%](sige3-host.json) | 132.5 | 1047 | 3 | 2 | 0 | 0 |
| [Early 4](sige4.json) | [47.83%](sige4-host.json) | 132.4 | 1037 | 2 | 2 | 0 | 0 |
| [Late 4](sigl4.json) | [54.8%](sigl4-host.json) | 132.9 | 1042 | 2 | 5 | 0 | 0 |

## Added delay on the private link

Milliseconds between receiving a chunk and forwarding it, across the full trial including opening. These delays include host timer scheduling. They exclude the service’s own handling time.

| Trial | Outbound mean | Inbound mean | Outbound max | Inbound max |
| --- | --- | --- | --- | --- |
| Standard 1 | 41.49 | 41.22 | 88.83 | 98.26 |
| Late 1 | 41.38 | 41.17 | 43.08 | 75.53 |
| Early 1 | 41.4 | 41.12 | 44.19 | 43.52 |
| Early 2 | 41.36 | 41.17 | 43.21 | 107.11 |
| Late 2 | 41.38 | 41.13 | 43.2 | 43.39 |
| Standard 2 | 41.49 | 41.13 | 95.13 | 81.16 |
| Late 3 | 41.39 | 41.09 | 43.33 | 46.1 |
| Early 3 | 41.32 | 41.07 | 42.98 | 55.62 |
| Early 4 | 41.35 | 41.1 | 42.91 | 44.63 |
| Late 4 | 41.33 | 41.0 | 43.2 | 43.31 |
