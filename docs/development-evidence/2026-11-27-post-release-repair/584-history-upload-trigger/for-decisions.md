### 2026-11-29 — automatic history creates from uploads since the last verified snapshot, after a random delay (phase 584)

Step H2 of investigation 568i. The operator's decisions, as recorded: on 2026-11-27, asked "Trigger
snapshots after 1,024 uploads since the last verified one?", they answered "1024 uploads seems
fine. feels arbitrary, but fine." On 2026-11-29, on which device creates: "whichever device sees the
threshold is the only sensible way". On switching the flag on: "i'd like to see it working after
the whole set of planned work is done, but probably yes". `VITE_ACCOUNT_HISTORY_AUTO` stays off.

This amends phase 126's creation policy (2026-10-27): 1,024 observed local records and an hour
between creations per owner lifetime. Its assumption, that this device's local record growth measures what the
service history needs bounding, expired: a reduced device has little local growth, a session rarely
lasts an hour, and what grows is the uploads the service accepted. A Create is now due when the last
inspection showed at least 1,024 uploads since the latest verified snapshot (since the account
began, before the first): the answer's `positions.since`, counted from the signed catalog, so a
reduced device sees the same number. Local growth and the hour decide nothing; the scheduler no
longer reads the local hint (local reduction still does). Each count is used for one Create at most.
Once due, the scheduler waits a random 0 to 30 s and then looks again (an inspection): another
device's snapshot pending or admitted by then means no Create from that decision; a zero delay needs
no second look. The look becomes due when the delay ends, and from then phase 580's rule applies
unchanged, so input cannot push it out: under steady typing the look starts at most 30 s plus one
minute after the decision, and the Create at most one minute after the look ends. No phone or laptop
distinction: whichever device sees the threshold creates.

The builder chose without asking: the look is a fresh inspection, not Create's own catalog read
(Create would build on a snapshot admitted meanwhile); the delay comes before phase 580's wait rather
than inside it (inside, steady typing would erase it); a notification's inspection during the delay
neither ends nor redraws it; a malformed count halts like every malformed answer; the count stays out
of the published status. Not amended: verify, resume and prune, parking (a Create refused as too
large or past the replay bound waits for the catalog to change), the four-command turn, phase 580's
waits, events plus backoff, halting on unknown failures, the replay bound of 4,096. No stored format,
wire message, service or product sentence changes
([phase 584 record](development-evidence/2026-11-27-post-release-repair/584-history-upload-trigger/README.md)).
