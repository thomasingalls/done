# For `docs/product-backlog.md` (phase 593)

## HIST-INSTALL-HOLDS-WRITING (append to the existing entry)

*Phase 593, design and prototype, not built:* option **I** has a design that meets the operator's
bar in the evidence gathered ([design](../../../account-install-readback-design.md),
[record](README.md)). The readback after an installation extends the verified view over the two
new rows instead of re-checking every saved record; while an installation is among the added
rows, any refusal falls back to the complete check, which gives the verdict and the error. A
build-time prototype agreed with the complete check in every generated case (275 small and
163 real-size unreduced, 11 reduced, including fold-due installs, own-publisher receipts and
receive-side stream conflicts), and all 13 wrong variants were caught. Node, readback only, today against the prototype: 100 against 19 ms at 1,400 records, 460 against 88 ms at 6,400, 1,100 against 206 ms at 15,000, and 533 against 54 ms on a reduced device of 1,722 records. It amends four recorded lines (the 2026-10-09
"cold-checks the new state", the 2026-10-10 eligibility rule, and the history fallback kept by
patch 405 and phase 567). It shortens the storage hold P leaves; the installation's own
verification and the cuts' own-stream rebuild stay. The operator has not ruled.

## New: INSTALL-READBACK-CONTINUATION — build the readback continuation over installations

If the operator approves the design: about 45 lines in `incrementalAccountLedger.ts`,
`accountReceive.ts` (the continuation closure) and `localBaselineReuse.ts`; the comparison and the
wrong variants become tests (real-size case beside `test/ledger-real-size/`); a lab run of the
snapshot install (phase 588's harness) after phase 591, to see what the storage hold becomes.
Optional with it: mark the reference audit due after an extended installation.

## New: LEDGER-CONTINUATION-DELIVERY-CONFLICT — the continuation refuses rows the complete check accepts after a delivery conflict

Found in phase 593, existing behaviour, not caused by the design. After the service refuses an own
position it had accepted (a delivery conflict), the next appended peer receipt is refused by the
continuation ("Inbound acceptance contradicts outbound decision") while the complete check of the
same rows accepts them: the continuation runs the sync-state check on the receive state after the
self-receive projection, whose observed cursor already includes the accepted positions, and the
complete check runs it before the projection (`accountSyncState.ts:17-31`, `:47`;
`accountReceive.ts:930-938`). The owner then closes where a cold open would succeed. Reached only
after a service contradiction. Reproduced in all four small ledgers of the phase 593 comparison.

## New: COVERAGE-SAME-IDENTITY — the coverage proof accepts a saved update whose text differs under the same Yjs identifiers

Found in phase 593, existing behaviour, the same for both checks. A saved update row whose
inserted text was changed ("peer text" saved as "peer tdxt") is accepted as covering the received
original, because applying the original to the saved document changes nothing when its item
identifiers are already present (`inboundLedger.ts:631-664`). At the storage layer every row is
sealed with authenticated encryption, so such a row cannot come from the disk without the key;
the ledger check's input is the decrypted rows. Worth a decision on whether the ledger should also
compare received originals byte for byte with the saved rows.
