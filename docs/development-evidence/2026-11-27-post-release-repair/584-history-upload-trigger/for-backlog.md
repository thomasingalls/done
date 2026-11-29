# Backlog changes from phase 584

## AUTO-HIST-STAGES (append after the S6 sentence)

H2 is built (phase 584, flag off): a Create is due when the last inspection showed at least 1,024
uploads since the latest verified snapshot (the operator's provisional number), not from local
record growth and an hour per session; once due the scheduler waits a random 0 to 30 s and looks
again, and another device's snapshot pending or admitted by then means no Create. The delay comes
before phase 580's wait, so under steady typing the look starts within 90 s of the decision.

## AUTO-HIST-H1-LEFT (replace the last two sentences)

Replace "A Create that threw (for example a lost publish reply) never counts as made, so once its
proposal is resumed and finished another Create starts at once." with: "*Closed in phase 584:* a
Create that threw no longer leads to another once its proposal is finished, because the uploads are
counted again from the snapshot just admitted (the node case for a lost publish shows it)."

Replace "The scheduler still counts local records and a per-session hour (H2)." with: "*Closed in
phase 584:* the scheduler counts the uploads an inspection reports since the latest verified
snapshot (H2)."

## AUTO-HIST-GAPS (append)

*Phase 584:* the scheduler learns the upload count only when something else makes it inspect:
opening, a notification handshake (at least each time the stream's grant expires, at most five
minutes), a control hint, the page becoming visible, coming online, a sign-in change, or the end of
a command from the page. Content notifications do not. So a device writing alone sees the threshold
up to about five minutes late while connected; before, its own growth did, after an hour. Each
inspection is two signed history requests carrying the latest and the pending snapshot bodies; this
step adds one per Create with a non-zero delay (the look). The 0 to 30 s delay is narrow next to
preparation: two devices that decide together both prepare when their delays differ by less than
one preparation, an estimated 39% of the time at 6.5 s (0 ms, 1,024 uploads), 60% at 11 s, 98% at
26 s (568i's estimates; a uniform-delay calculation, not measured). The second sends nothing
(phase 547's re-read) but its preparation is wasted. Under steady typing up to a minute passes
between the look and the Create (phase 580's wait between commands); a snapshot a third device
admits in that minute is not seen by the look.

## AUTO-HIST-STATUS-WAKES-REDUCTION (append)

*Phase 584:* the look after a delay adds one running-to-idle change of the scheduler's status per
Create, so one more wake of local reduction.
