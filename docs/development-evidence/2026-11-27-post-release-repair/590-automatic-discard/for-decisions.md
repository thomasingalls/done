# For docs/decisions.md (phase 590)

### 2026-11-29 — Automatic history discards this device's own snapshot that can never be sent (phase 590)

**Who decided what.** Asked on 2026-11-29 whether automation may discard a device's own unfinished
snapshot when it can never be sent, the operator answered: "good default, go with that" (recorded
the same day under "The operator rules on the open automatic-history items"). On switching
automation on: "i'd like to see it working after the whole set of planned work is done, but
probably yes", so `VITE_ACCOUNT_HISTORY_AUTO` stays off. The coordinating session set the step
(H5 of investigation 568i): superseded, stale, blocked keeping phase 547's cancellation, and too
large; never another device's; no product sentence, service change or format change. The builder
chose which owner answers count, how "own" is known, and the halt on an unconfirmed discard.

**What is built.** The automatic scheduler discards this device's own saved snapshot, through the
existing Discard command, as the next command after an answer that shows it can never be sent or
verified as it stands: the owner classes it blocked, superseded or stale; it is the snapshot
pending on the service and either the account changed or it is too large to install; or Resume
says the saved snapshot is too large to send. "Own" is the owner's word for its saved attempt with
no admission, whose producer it checked is this credential; `canDiscard` is never read. A blocked
snapshot's cancellation is kept until the other snapshot is verified or discarded, then sent by
Resume, once. A discard counts as one of a turn's three actions, waits as any next command does
(phase 580), and a failed one waits for an event and the backoff. A Create follows by phase 584's
count. A discard whose answer still shows that snapshot halts the scheduler, as an unconfirmed prune
does.

**Amends** phase 126's rule "Never automatically discard a proposal" (and "never cancel a saved
proposal" in the scheduler), for this device's own saved snapshot that can never be sent. It also
narrows blocker 2's "auto-discard manual work" in `docs/account-service-history-automatic.md`: a
snapshot made by hand that can never be sent is discarded too.

**Not amended.** Never one waiting for another device or one Resume can still send or reconcile;
never a cancellation already kept; never another device's proposal, including a stale one that the
2026-10-09 rule lets any current device discard by hand. Phase 547's cancellation rules, phase 580's
waits, phase 584's count, one inspection and three actions, the backoff and the halts are unchanged.
No product sentence, no service change, no stored or wire format change; the flag stays off.

**Left open for the operator.** The ruling's wording names "definitely refused" as well; the step's
list did not, and it is not built: on a single-device account a Resume refused because this
device's own snapshot holds writing the service did not accept (phase 571) stays parked as before.
After an automatic discard nothing on screen says so until Check history.
([phase 590 record](development-evidence/2026-11-27-post-release-repair/590-automatic-discard/README.md))
