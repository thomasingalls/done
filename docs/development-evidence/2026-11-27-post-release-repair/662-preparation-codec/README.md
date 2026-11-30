# Phase 662 — Read canonical preparation values in one pass

A retry decrypts its saved verification receipts. Previously the reader decoded each nested result and wrote the entire value into a second buffer to establish canonical framing. The reader now checks canonical unsigned lengths, exact input bounds, strict UTF-8 including leading BOM, ordered unique safe keys, safe integers, and the same byte, depth and node limits as it reads. Byte values returned to callers still own their buffers. Encoding a string uses its UTF-8 bytes once for both the capacity charge and the wire representation. The existing preparation grammar is unchanged.

Three focused suites passed 33 tests. They cover receipt authentication and roles, seeded value round trips, truncation inside a larger backing buffer, invalid UTF-8 and nonminimal lengths. Every accepted single-byte alteration in the focused corpus re-encoded to the supplied bytes. This phase alone makes no claim about completion under cuts.
