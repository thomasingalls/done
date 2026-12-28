# Phase 978 · Child creation, withdrawal and reuse of a name

Patch 0379 · [combined program](notes.ts) · [checks](notes.test.ts)

[961](../bridge/961-withdrawal.md) showed that removing a containing map can hide an independently permitted child's writing. Does that make a child's original edit impossible? Can a stale operation reach a later object at the same path? Decline a binding by path if it reassigns even one child. Decline checking only the receiver's current visibility if it loses a valid offline claim.

**Use three checks.** Resolve the identity of the enclosing creation. Reproduce the command in the signed source with its visibility rules. Separately compute the current projection. The experiment grants existing devices continuing access to original evidence and permission to edit visible objects. A alone may withdraw a particular container from the shared projection. Anyone with ordinary edit rights can remove the map entry through Yjs. A withdrawal is a signed control, with no synthetic native deletion. These are fixture choices, no membership revocation or production rule.

The single generated path is `notes.note`. The signed target is its exact creating event. At the empty note the native transaction directly names its parent. In a populated one it inherits the container via an origin. Require the exact containing event through either path.

| Author's declared source | Effect under test | Decision |
|---|---|---|
| Before withdrawal, native removal, or removal followed by a fresh note | Insert ! into original note | Admitted, currently withheld. Source replay recovers ! or b!. A new note remains empty. |
| Includes the later action, same authenticated native coordinates | Same edit of the original | Structural pass. No such visible command in that source. |
| Includes replacement and tells the receiver the old references mean the new object | Change only the container claim | Invalid, even when no native parent pointer was sent. |
| Nonowner issues A's signed-action contents under their own signature | Withdraw the original | Invalid. |

Two principal configurations × empty or populated note × three later actions give twelve paired cases. Three deliveries each, including child-first and parent-first, plus reverse cold reconstruction. A fresh write to a replacement preserved the old author's copy. An independent body insertion and Undo continued. Reopening from ciphertext here has all the historical keys. There is no durable storage test.

The test projection keeps child writing off the shared surface while its parent is unavailable. The local-copy function replays the author's old source for an already entitled holder. It is a diagnostic helper, **not** access control. Plaintext history, including a withdrawn note, can still be recovered by key holders. No sanitized export, key destruction, membership or decision about eventual reattachment. None is needed to conclude that an admitted child must never silently attach to a replacement by name.
