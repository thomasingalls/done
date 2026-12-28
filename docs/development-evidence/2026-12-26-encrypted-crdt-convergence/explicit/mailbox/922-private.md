# Phase 922 · Does admitted mean safe to forget?

Investigation 9 · patch 0323 · [private recovery](private.ts).

No. A peer contributed text inside a shared child. A local writer added !, undid only that insertion and redid it. Another writer concurrently removed the parent link. All six facts were admitted. The shared child became invisible. The original signed-in writer's last private projection still contained my peer! and replaying through undo preserved my peer.

A disposable fake IndexedDB record held the exact local branch encrypted with a generated AES-GCM key. Closing and reopening the connection after an aborted replacement reproduced the original. The test keeps the key in memory. It does not simulate key custody, OS termination or durable undo across restarts. A recovery decision can require retaining context including someone else's writing. It has a privacy cost.

Explicit copying as a new event into a separate target preserved the hidden state and left the private record unchanged. Retrying that event had one effect. Two different publishers copying from the same provenance made two copies. Provenance here names the ordered local facts and conveys no permission. No automatic republication. A product needs a decision about redisclosure, expiry or user-confirmed release of recovery state and duplicate recovery from multiple devices. Acknowledgment alone is insufficient.
