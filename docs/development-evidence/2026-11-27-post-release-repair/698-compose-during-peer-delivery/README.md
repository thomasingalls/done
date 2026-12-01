# Phase 698. The next card can lose its first characters while an earlier card saves

**Reproduced on the current compose implementation with Create idle and active.** The driver submitted a card and typed the next draft, zsecondboundaryprobe. The emitted trusted keydowns for z and s reached the compose textarea while it was read-only. Neither became part of the next draft. The second card actually admitted on the page was econdboundaryprobe. A fresh browser process reopened offline with that exact shortened card in both arms. The first submitted card, boundary691sent, survived intact. There was no later deletion of a successfully journalled character.

| Desktop Chromium, 2,048-card fixture, no added RTT | Create idle | Create active |
|---|---:|---:|
| First Enter dispatch to first card display | 164 ms | 172 ms |
| First local command entry to grant | 5 ms | 50 ms |
| First card journalled after dispatch | 139 ms | 148 ms |
| First observed interval with compose read-only and warning present | 130 ms | 166 ms |
| Trusted z / s keydowns after dispatch | 31 / 157 ms | 44 / 167 ms |
| Admitted and cold-reopened second text | econdboundaryprobe | econdboundaryprobe |

Both profiles were caught up with the dense generated cards before starting. B submitted a new card. A dispatched its Enter when the browser reported a remote grant on the page's actual admission queue; it subsequently showed B's card. The grant label alone does not identify a particular signed receipt. In the active arm the replay started 3.58 s before the boundary and finished 1.50 s afterwards. This distinguishes a foreground interaction from a long-running background command. It does not establish that the same precise sequence caused the 18.18-second phase 684 wait. The earlier driver waited for compose readiness and could not observe a lost key at all.

**Cause and product choice.** Compose sets its textarea read-only when Enter submits the draft, then clears it only when admission succeeds. That preserves the submitted draft through refusal. A real key still arrives at the read-only field; native text editing does not insert it. A fast synchronous path often masks that interval. Improving snapshot pacing or shortening local admission cannot guarantee that every later keystroke is retained. A repair can keep the submitted text separately pending and leave an editable next draft, with both texts recoverable on refusal. The previous decision explicitly keeps the submitted draft until acceptance, and the existing component test asserts read-only behavior. Changing the presentation of retained drafts requires a product choice. The diagnostic warning stays enabled.

The opt-in browser assertion expects the whole intended card to survive cold reopen. It is intentionally red in both arms, at the same exact-content assertion. Earlier runs measured the missing DOM marker; the final runs independently read the page's admitted workspace and checked exact text again with both the network and the previous browser process absent. [Idle trace](idle.json) · [Active trace](create.json).

Reproduce using the phase 694 dense fixture, this phase's instrumented build, LAB_SECOND_MS=650 and LAB_PEER=1. Use distinct LAB_RESULT_PREFIX and LAB_ARTIFACTS paths and run both boundary.spec.ts arms. Results are saved before the regression assertion. The traces contain generated marker strings and aggregate sizes only. The comparison does not change product source, admission ordering or the warning.
