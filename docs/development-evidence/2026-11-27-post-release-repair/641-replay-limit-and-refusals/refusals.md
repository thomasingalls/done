# Review sheet for definite refusal

Each row uses the device's history error code without its common `history-` prefix. “Can clear” concerns the condition. The scheduler retries some conditions and parks others; recoverability does not imply it retries every condition on its own. A service refusal does not by itself authorize discarding any checkpoint. A lost reply can conceal a successful mutation.

| Code | What happened | Can clear without a person? |
| --- | --- | --- |
| checkpoint-busy | Another proposal holds the pending slot. | Yes, if another device admits or discards it. |
| checkpoint-conflict | The requested hash differs from the pending hash. | A fresh catalog can redirect work. The two hashes remain different. |
| checkpoint-required | The checkpoint the request needs is absent. | Sometimes. A catalog read can find a completed or superseded operation. |
| admission-conflict | A different admission for this proposal already exists. | Reconcile the signed winner. Replaying the losing admission cannot replace it. |
| checkpoint-cancelled | The service reports prior cancellation of this exact proposal. | No for a genuinely cancelled hash. Check the authenticated local target before acting. |
| sources-changed | The proposal's handoff sources differ from the current set. | A fresh proposal can use the new sources. Repeating unchanged bytes cannot correct a persistent mismatch. |
| retention-boundary-changed | Prune named a pair other than the current verified pair. | Yes, by checking and selecting the correct pair. This is a prune outcome. |
| source-unavailable | A handoff source needed by this read is absent. | Sometimes, after the source is made available. |
| state-changed | Authority or captured database state changed before commit. | Yes, a fresh attempt can succeed. |
| checkpoint-too-large | The service reports that this snapshot exceeds the install ceiling. | No for the same bytes under the same ceiling. The device can check size independently. |
| ledger-integrity | The service rejected its retained evidence. | Persistent damage needs investigation. Retain the proposal. |
| unavailable | The service did not finish the operation. | Sometimes. Repeated expiry at the same size can require a service repair. |
| invalid-proof | The request's credentials, signature, authority or validity window do not verify. | Fresh signing can fix expiry. Repetition cannot fix a bad proof. |
| malformed | The request cannot be parsed as the required operation. | No for identical malformed bytes. A corrected client can send a valid request. |
| unreachable | The device received no usable network response. | Yes, after connectivity recovers. |
| timeout | The reply deadline passed. | Yes. Reconcile before resending. |
| stopped | The local request was cancelled or its owner closed. | A new eligible owner can resume. A closed owner cannot. |
| not-found | The server has no matching endpoint/resource. | Sometimes, for example after service configuration is restored. |
| sign-in-required | No valid login can authorize the request. | Requires an online account passkey check. |
| sync-disconnected | The account has no connected login for sync. | Normally requires connecting or reconnecting this device. |
| authority-changed | The grant or verified account authority moved. | Often, following authenticated discovery. A removed device cannot continue. |
| capacity | The service refused capacity. | Yes. Pace and sign a fresh request. |
| storage-unavailable | Account storage was temporarily unavailable. | Sometimes. A persistent service storage failure needs an operator. |
| access-refused | The service denied scoped access. | Sometimes after renewing the proper login or grant. A revoked permission will not return by retrying. |
| refused | The service refusal could not be classified. | Unknown. |
| reply-unverified | The device could not authenticate the reply. | A new valid reply can succeed. A persistently invalid reply needs investigation. |
| advanced | The service catalog advanced during local work. | Yes, through a fresh authenticated inspection. |
| finish-saved | Earlier saved work occupies this device. | Resume or settle that exact work first. Existing automatic rules apply where eligible. |
| prune-unchanged | No newly eligible pair is available for this prune. | A later admission can provide one. |
| not-producer | This device requested cancellation it is not entitled to perform. | Another eligible device can act. Retrying here with unchanged membership cannot. |
| receive-pending | A local receive operation is occupying the relevant step. | Yes, once that operation settles. |
| local-progress | The owner failed to read or save its authenticated progress. | Sometimes after reopening. Preserve the store if the failure persists. |
| unaccepted-writing | Independent replay disagreed with the checkpoint at the exact accepted cut. | No for the same verified inputs. A later upload does not change that earlier cut. Only the producer can discard its proposal under unchanged authority. |
| failed | An unclassified local failure ended the command. | Unknown. |

The non-exception outcomes `tooLarge`, `replay`, and the authenticated saved-step classifications are in the [phase record](README.md). The outstanding decision concerns automatic discard after a sole producer's **local** proof of unaccepted writing at the same cut. None of these diagnostics alone selects a deletion target.
