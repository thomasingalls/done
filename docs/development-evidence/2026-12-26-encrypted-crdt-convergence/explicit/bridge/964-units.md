# Phase 964 · Where native correspondence already breaks

Patch 0365 · [UTF-16 control](units.mjs) · run `node units.mjs "$UPSTREAM"` after [957](957-native.md)

**An immutable payload per UTF-16 slot is insufficient for a faithful native-state comparison across a split.** The closest results are [Lean-Yjs direct deletion](https://github.com/iasakura/lean-yjs/blob/6a1bfe1949602ccc7596b24de0fb0555c5d158ae/LeanYjs/Algorithm/Delete/Basic.lean#L4-L7) and the [earlier snapshot review](../../hold/886-review.md). Native `ContentString.splice` in installed Yjs 13.6.31 replaces both halves if a split bisects a surrogate pair. Given that known behavior, can an address-only bridge to the actual Lean interpreters still justify an exact match of retained payloads?

Generated one 😀 insertion and six continuations. Compare direct and indirect Lean-Yjs execution with generated Yjs updates expanded into single units. Pass the decimal value of each unit as opaque Lean content, avoiding a conversion that could silently repair lone surrogates. Exercise edits from another writer. The expected negative cases are required to differ. Check the original contents in the order and with both origins observed natively, and require matching deletion membership. Compare the actual native retained units separately.

| Continuation | Native text | Visible model units in hex | Changed payloads / still live |
|---|---|---|---|
| None | 😀 | D83D DE00 | 0 / 0 |
| Append ! | 😀! | D83D DE00 0021 | 0 / 0 |
| Erase entire pair in one edit | empty | empty | 0 / 0 |
| Erase high half | � | DE00 | 2 / 1 |
| Erase low half | � | D83D | 2 / 1 |
| Erase halves separately | empty | empty | 2 / 0 |
| Insert ! inside pair | �!� | D83D 0021 DE00 | 2 / 2 |

Seven expected outcomes passed. In all four split cases the native stored cells at both original addresses became FFFD. In the two-step deletion even the undisputed empty display hides the difference. This is a mismatch of abstractions. It does not refute either convergence theorem, demonstrate a product UI that allows split entry or imply a different creation was substituted.

**Consequence.** Separate immutable creation evidence from observation of native materialized content. Keep split history as a control before claiming any correspondence for arbitrary text. Decide whether a verified profile can exclude such splits throughout capture and replay, or whether the correspondence relation must account for the exact native transformation. Rejecting legacy data or treating every FFFD as interchangeable is unsupported. No new text semantics proposed.
