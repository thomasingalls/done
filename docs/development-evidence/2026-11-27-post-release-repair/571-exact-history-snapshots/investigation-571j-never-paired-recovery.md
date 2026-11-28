# Investigation 571j: why the never-paired recovery case failed — the report

Filed by the coordinating session at the review of phase 571. This is the investigating agent's final report of 2026-11-28 as it was handed back, unchanged below the line. A subagent's write of a report file is refused here, so the coordinating session files the text as the reviewer's own record-keeping.

The investigation ran eleven browser runs of the one case in this checkout, with temporary diagnostics that it restored and checked by sha256, on generated test accounts only. It fixed nothing. The coordinating session confirmed that the working tree afterwards was byte for byte what the building agent had left, and read the two code lines it names for the receiving defect (`src/crdt/accountInbound.ts:167` and the baseline kind in `src/crdt/joinedAccount.ts`). An independent reading of the same logs is filed beside this file as `investigation-571j-codex.md`; the two agree.

The paths under its scratch directory are session scratch and may no longer exist.

---

## Investigation 571j: why the never-paired recovery case fails

### Summary for the operator

- **The failing test has its own timing wrong. The new snapshot rule is not at fault.** The test calls two edits "accepted", but the account service never received them.
- **Why the test thinks they were accepted.** After an account is created or opened, the app first sends a few small automatic changes: the device name, the owner's name and today's empty lists. Each time, the test waited for one "accepted" reply and got one of those, not the edit it had just typed. It then blocked all sending to keep a third edit unsent. The first two edits were still queued behind it, so they were blocked too.
- **Why the old build passed.** Its snapshot copied the device's whole document, including writing the service never got. That is the "rescue" the operator decided to give up.
- **The new build passes when the test is fixed.** The new snapshot rebuilds what the service accepted, and it rebuilds it exactly. When the test waits until the two edits are really accepted, the recovered browser shows both, and does not show the unsent one (2 of 2 runs).
- **Nothing in the released app loses accepted writing here.** Recovery with no snapshot at all also shows the accepted writing in the released build.
- **There is a separate, older bug.** After recovering an account that never had a second device, the recovered browser shows "Receiving: blocked" with reason `receive:integrity`. It is in the released build too. Nothing is lost, sending still works, and it clears once another device is added and the app is reopened. The operator's two accounts, each with two paired devices, should not be affected, judging from the code.
- **The exact rule can go ahead** once this test waits for acceptance and the records that call this a loss of accepted writing are corrected. The receiving bug should get its own fix.

Labels: **[ran]** I ran it and saw it; **[code]** read in the working tree or at 0976dd619; **[inferred]** reasoning, not run.

### 1. Timeline of the failing case at the tip

From run `tip1` (times from test start). The diagnostics showed what each upload carried, by decoding the plaintext update just before it was sealed, and read the test service's SQLite tables after each step [ran].

| T+ (s) | Step | What the service has accepted (device's positions) | What the upload carries | Device shows |
|---|---|---|---|---|
| 2.90 | after Create account | 1 | pos 1: device-name entry (`meta device-label`, system actor) | – |
| 2.97 | types "Uploaded without pairing" | 1 | – | the text |
| 3.30–3.32 | the awaited OK reply | 1, 2 | pos 2: owner's actor record "Device owner" (human) | the text |
| 3.33–3.35 | offline; types "Offline writing before pairing" | 1, 2 | – | both texts |
| 4.58 | reopened while offline | 1, 2 | pos 3 sealed: today's day structure (`days/2026-11-28`: next, scheduled, done; system actor) | both |
| 4.63 | online; the awaited OK reply | 1, 2, 3 | – | both |
| ~4.7–5.0 | route block on; types "Unsent writing…" | 1, 2, 3 | pos 4 sealed: all three cards, i.e. "Uploaded…" (writer W1, clocks 6–37), "Offline…" (W1, 38–75), "Unsent…" (W2, 0–41). Every attempt is aborted by the test's route; Sync shows "retrying… send:unreachable" | all three |
| 5.88 → 6.57 | Create 1 | 1, 2, 3 | cut at position 3; replay from the promotion genesis plus positions 1–3 has state vector {genesis writer: 4, W1: 6} and no card text; 2,020 characters, admitted | all three |
| 6.70 → 7.38 | Create 2 | 1, 2, 3 | starts from snapshot 1, cut 3 again, same content | all three |
| 7.58 | Prune | rows 1–3 converted (`{`), count still 3 | – | all three |
| 9.01 | recovery on a new browser | – | baseline is snapshot 2 (heads 3), no later positions, no text | none |
| 9.64 | recovered device | – | its read of its own stream after position 1 is refused with `unsupported` | none |

- "Uploaded without pairing" and "Offline writing before pairing" were **never accepted**: not before either cut, not after. They sat in position 4, which the test's own `reopened.route(... abort)` (test/packaged-account/recovery.spec.ts:371-374) blocked until recovery cut the device off [ran].
- The test's two waits (spec :338-343 and :356-361) catch whichever upload answers first.
- In `tip1` they caught positions 2 and 3.
- In run `D-tip-nosnap-original` they caught positions 1 and 2, and position 3 was blocked as well.
- They never caught a card [ran].
- The day structure (system actor) and the first card (human actor) were captured together but sent in separate positions. The sender starts a new position when the actor changes (`src/crdt/accountEnvelopePreparation.ts:89-98`) [code].
- The figures the builder reported are reproduced exactly [ran]:
- Tip: 2,020 characters, head at position 3, writers with 4 and 6 changes. The 4 changes are the promotion genesis. The 6 are W1's device name (1), actor record (1) and day structure (4).
- Base: 4,310 characters, writers 4/76/42. The 76 and 42 are exactly position 4's never-accepted cards.

### 2. Why the exact snapshot lacks them

- **They were not accepted when the cut was chosen, or ever.** The cold replay does **not** omit accepted writing [ran]:
- In `tip1`, `A-tip-accepted` and `F-tip-extended`, the replay's decoded updates for every accepted position are identical, struct by struct, to what the producer sealed for that position.
- When the test waits until the texts' positions are accepted (positions 4 and 5), the replay (`src/crdt/historySource.ts:268-307, 429-509`) holds both texts. So do the snapshot and the recovery reading.

### 3. Why the recovered device stops receiving

- **Where it comes from** [code + ran]: `captureContext` in `src/crdt/accountInbound.ts:158-173`, condition at line 167:
```ts
(baseline.kind === 'content-checkpoint' && (!input.history || a.tip < 3)) ||
```
The wrapping into `AdmissionError` `receive-refused` happens at `src/crdt/accountReceive.ts:2232-2235`.
- **What triggers it** [ran]:
- A recovered device is a joined account with a v3 (recovery) marker. Its receive context always uses baseline kind `content-checkpoint` (`src/crdt/joinedAccount.ts:650-652`).
- Recovery creates epoch `p.epoch + 1` (`account-service/lostDeviceRecovery.ts:353`). For a never-paired account that is epoch 2.
- The refused read (logged) was its own stream, after position 1, limit 1, epoch/tip 2, baseline `content-checkpoint`, with membership history present. The page was empty, so every read fails before any page is examined.
- The builder's guess (a final head in the old stream) is not the cause.
- **Causation check** [ran, run `G-tip-relax`]. Temporarily allowing `a.tip < 2` on that one line removed the refusal: "Receiving: idle", received positions 7.
- **Who it hits.** Only a recovered never-paired account. The first device never logs it, nor does the joined device [ran]. A paired account's certification is epoch 3, so its recoveries are at epoch 4 or later and pass (`joinedAccount.ts:607-610`) [code]. The paired recovery case passes [builder's run].
- **Not specific to the harness.** It is product code, unchanged by phase 571 [code].
- **Confirmed at the base** in all five base runs: `B`, `C`, `E`, `E2`, `O` [ran].
- **It clears.** After the recovered device added a device and was reopened, it showed "Receiving: working" and received the joined device's new text [ran, `F-tip-extended`].

### 4. Released behaviour (phase 571 files swapped back to 0976dd619)

- **(a) No snapshot at all.**
- With the texts really accepted, the recovered browser shows both and not the unsent one [ran, `C-base-nosnap`].
- With the original timing nothing is accepted, so nothing can show [ran at the tip, `D-tip-nosnap-original`]. The send and recovery code is outside phase 571's ten changed files [code].
- **Not a product defect.**
- **(b) Old-rule snapshots.** The recovered browser shows the accepted texts plus the unsent edit [ran, `B-base-accepted` and `O-base-original`]. In `O`, the base producer's merged document differed from its replay (`mergedEqualsReplay: false`): the local copy held the three never-accepted cards.
- **The receiving bug is a defect in the released product.** What a person sees on the recovered browser:
- Sync shows "Receiving: blocked", "Reason: receive:integrity" and a "Retry receiving" button, which fails again.
- Writing still shows and still uploads.

### 5. Which earlier statement was wrong

- **The test's timing, and the readings built on it.** The wrong statements are:
- decisions.md:9004, "including two edits the service had accepted";
- the 571 README, lines 11 and 101-103 ("the accepted history … does not rebuild what the device showed");
- the README, line 110 (its objection to 571i's finding 4).
- **571i's finding 4 stands for this case.** The base passed only because the merge carried never-accepted writing. With acceptance, the exact snapshot carries the accepted writing [ran].
- **The receiving bug was not hidden by the merge.** It shows at the base too.
- **The decider.** Content-level tracing shows the cards only in the blocked position 4. The case passes at the tip once the test waits for real acceptance.

### 6. What it means for the exact rule

- **The product code can land as built**, as far as this finding goes. Two things must be true first:
- **Repair the test.** It should wait for real acceptance of each text, not "one OK reply". The same flaw is in the post-recovery `await sent` (spec :428-432): its first OK was the device name. At the base, snapshot 3 carried that unsent card (`E2`). At the tip the card arrives by ordinary sync, and the case still passes.
- **Correct the records:** the decisions entry, the README, and the backlog item HIST-NEVER-PAIRED-RECOVERY, whose premise is false.
- **Options for the test repair** (test only, about 20 s per run):
- Poll the service database until the accepted count stops growing and Sync shows "Sending: idle". That "idle" means nothing is pending is [inferred], not verified.
- Add a test hook that reports an empty outbox.
- Counting expected positions is fragile: batching varies (in one run all three cards went in one position, in another each card had its own).
- **The receiving bug is a separate phase**, not a blocker for phase 571. The fix is either the baseline kind for recovery markers in `joinedAccount.ts`, or the epoch condition at `accountInbound.ts:167`. Inbound verification is security-sensitive, so it needs its own review. My temporary relaxation was a probe, not a proposed fix.

### 7. Who is affected in real use

- **Exact rule.**
- No account shape loses accepted writing [ran: never-paired, single device and recovered].
- Writing not yet accepted when a device is lost, or cut off by recovery, is not in any snapshot. That is the accepted cost.
- It stays in the old browser's local copy if that copy still exists [code, from the paired recovery case's detached-copy checks].
- For a never-paired single device the old rescue needed a snapshot made while that device's uploads were failing but the service was reachable. That is a rare state [inferred].
- **Receiving bug.** Recovered never-paired accounts only. It is a display and blocked-lane state, not a loss [ran].
- **The operator's accounts** (two paired devices each) [code/inferred, no real account touched]:
- Their epochs are 3 or higher, and any recovery is 4 or higher, so the receiving check passes.
- Under the exact rule they would see no difference unless a device with unsent writing is lost.
- During mixed versions, a released device that makes a snapshot while it has unsent writing is refused with the new named sentence. It must discard and retry on the device that made it.

### 8. The builder's inference: a released device's snapshots refused even with nothing unsent

- **False for this account shape.**
- With nothing unsent, the base producer's merged document equalled its independent replay under the same `sameDocState` check the updated verifier uses (`mergedEqualsReplay: true`, run `E2`) [ran].
- The stored snapshots' sv/ds equalled the replay's (run `E`) [ran].
- Negative controls: run `O`'s snapshot 1, and `E2`'s recovered-device Create with its own card not yet sent, were both false [ran].
- **The builder's premise is explained.** The 2-versus-3-writer difference is exactly the test-blocked position 4.
- **For other shapes** [inferred]: every local edit is captured and uploaded, so once everything is accepted the local document is covered by the accepted history, baseline and sources.
- **A practical caution.** In the seconds after a device opens, system writes and fresh typing are often still queued. A released producer pressing Create then would be refused until it retries. That is a timing window, not "every snapshot".

### Runs

All runs were one at a time, using `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/571j/run.py`. Each run patched product files, ran `vite build` (about 5 s), restored the product files with sha256 checked, ran Playwright on the case, then restored the spec with sha256 checked. Results:

| Run | Mode | Variant | Playwright result and time | Total |
|---|---|---|---|---|
| tip1 | tip | original timing | fail, 34.0 s | 39 s |
| A | tip | wait for acceptance | pass, 19.9 s | 26 s |
| B | base | wait for acceptance | fail at the unsent check, 30.3 s | 36 s |
| C | base | wait for acceptance, no snapshots | pass, 16.8 s | 22 s |
| E | base | nothing unsent | pass, 18.2 s | 24 s |
| O | base | original timing | fail at the unsent check, 29.2 s | 35 s |
| E2 | base | nothing unsent, with the base producer check | pass, 18.2 s | 24 s |
| F | tip | wait for acceptance, extended ending | pass, 23.9 s | 29 s |
| G | tip | wait for acceptance, receive check relaxed | pass, 21.6 s | 27 s |
| D-orig | tip | original timing, no snapshots | fail, 31.4 s | 36 s |
| D-acc | tip | wait for acceptance, no snapshots | pass, 16.4 s | 21 s |

- Logs: `<run name>.log` in the 571j scratch directory above.
- Last step: a clean `vite build` at the tip, so `dist` holds no diagnostic lines (checked: 0 files contain `DIAG571J`).

### Not established

- Whether "Sending: idle" reliably means the outbox is empty.
- Whether the receiving block clears on a reopen without a membership change. From the code it should not, because the epoch stays 2 [inferred].
- Mixed released and updated browsers, and two-device shapes for finding 8 (not run).
- The unmodified phase 571 spec was not rerun. My instrumented copy reproduced the failure with soft assertions.

### Overlap

- No other Playwright, Chromium, vitest or `node --test` process at the start or end of any run.
- Present throughout: two weeks-old account servers (ports 53219 and 53220) and an unrelated vite dev server.
- Something else wrote `initial-status.txt` into my scratch folder at 17:26:22, with the same content as my start snapshot. I did not create it.

### Final state

- All 15 files I touched temporarily match their recorded sha256, including the spec at `efe6eb2f…`.
- HEAD is still 0976dd619.
- `git status --short` (45 lines) **matches** `/private/tmp/claude-502/-Users-thomasingalls-Code-done--claude-worktrees-l2-onboarding-863db1/a2cb3ea1-c2ed-4b47-b08f-dc5bb9d6e506/scratchpad/571c/tip-status.txt` exactly.
