# Phase 889 · Third review: three ways past the new checks, now closed

**The review was right on every point.** Two temporary refusals could let a prune through, an upload just past the latest snapshot was not compared, and a reduced device ignored originals it still had. All three are fixed, and all three failed as described before the fix. The first one needs a small addition to the service.

26 December 2026 · patch 0290 · [review](review-0287-0289.md) · changes the app **and the account service**.

## 1. A failed read looked like a removed upload

The service gives one answer, `unavailable`, for an upload that was pruned and for some reads that merely failed. Nothing in the existing protocol says which, and no number of retries can prove that something is gone.

**The service now says where the surviving uploads begin, and signs it.** A new request, `retained`, returns for each device the last upload removed, with its link, and how far each stream goes now. It changes nothing at the service.

| | Before | Now |
| --- | --- | --- |
| Start of the surviving uploads | Searched for by halving | Signed by the service |
| A read that fails, once or fifty times | Two could hide a stream, and the prune went ahead | No prune is sent. Automatic history tries again |
| The first upload left | Only its author's signature was checked | Linked to the signed boundary like every other |
| A genuine earlier prune | Found | Found |

**The service has to be updated before the app.** An older service does not know the request. The app then sends no prune, and one made by hand shows the existing sentence for a request the service cannot use, which suggests updating the app and not the service. Older apps never send it and are not affected.

## 2. A reduced device skipped originals it still had

A device types 😀 and deletes its first half. Its text then shows a replacement character for the rest, which could have been any emoji. A reduction keeps the original beside that text, but the check for incoming uploads looked only at the text.

**The check now reads every original that another reduction would compare**: writing not uploaded yet, the last receipt of each stream, and the installed snapshot. They are read at the first upload that touches saved text, not at opening.

| The other device's upload | Unreduced | Reduced, before | Reduced, now |
| --- | --- | --- | --- |
| 😁! where this device typed 😀 and had not sent it | Refused | **Accepted** | Refused |
| 😁! where 😀 came from another device | Refused | **Accepted** | Refused |
| 😀! | Accepted | Accepted | Accepted |

[Case](retained-original.mjs) · [output](retained-original.txt). The installed snapshot comes from the same list. It was not tried separately.

## 3. An upload just past the latest snapshot was not compared

**The comparison now covers everything accepted when it begins, then once more what arrived while it was reading.** The rules the review asked for:

- Each slice of a long prune asks again and compares only what is new since the last slice. If that contradicts, the rest is not removed.
- It looks twice, not until nothing is new. With someone writing all the time it would otherwise never end.
- The compared text stays in memory between the slices of one prune, and only then.
- A contradiction that arrives after the originals are gone cannot be found. That is the limit of pruning itself.

## 4. A restored copy in the reading-order experiment

The rule took this device's own signed position as proof that its prepared upload had arrived. Another copy restored from the same backup can have used that position for something else. **A position says that something was uploaded, not what.** The rule now protects prepared writing until the accepted upload itself shows it ([case](order-prepared.mjs) · [output](order-prepared.txt)). [886](886-review.md) said otherwise and is corrected. This is the experiment only.

## 5. What a device may do after finding a saved contradiction

The review found that the decision log and the code disagreed: the log said such a device can still install another device's snapshot, and the code refused. **The code was wrong.** Once the others prune, nothing else brings it their later writing. It now installs, keeps showing the notice, stays editable, and its own typing goes out.

Asked whether reduced devices with a saved contradiction should stay editable or open read-only, the operator answered:

> keep them editable until there's a way to repair it.

## What it costs now

| One cycle of 1,024 uploads | Requests | Received |
| --- | ---: | ---: |
| One replay, to make or verify a snapshot | 128 | 1.4 MiB |
| Comparing before a prune | 257 | 2.8 MiB |

[Output](prune-cost.txt). There is no search any more, so an earlier prune adds nothing. An upload that touches saved text on a reduced device takes 48 ms at 35,000 edits, as before, and more the first time, when the originals are read. That first read was not measured.

## Checks

| | |
| --- | --- |
| The review's cases, before the fix | All failed as described |
| History tests, against the real service | 273 passed, then 1 added and passed |
| Related unit tests | 529 passed |
| Native device cases for contradictions | 31 passed, and one that fails now and then |
| Chromium evidence in this folder, and the signed cases | 27 and 14 passed |
| Controls | Removing each of seven parts of the prune change fails a test. Without the retained originals the reduced case fails |

The full suites were not run. Not released. Collisions are forced.

**One native case is unreliable, and was before this work.** “Retired checkpoint cut on a physically reduced device” makes a single attempt at a reduction, which steps aside when something else is going on. The app tries again and the test does not. It failed 8 of 46 runs on the signed commit and 14 of 46 now. That difference is too small to say whether this work affects it.

## Limits

- A service that signs a false boundary, or withholds an upload, can still hide evidence. It can also delete it.
- An upload accepted between the last look and the prune itself is not compared.
- The new request reads the whole pruned part of each stream in the service to find its end. That was timed at up to 4,096 uploads only.

## Reproduce

```sh
p=docs/development-evidence/2026-12-26-encrypted-crdt-convergence/hold
node --test test/account-history/pruned-originals.test.mjs
node --test --test-name-pattern='phase 888' test/account-ceremony/content-transfer.test.mjs
run() { CUT_CASE="$1" node --import "./$p/$2.mjs" --test --test-name-pattern='^creation across cuts$' test/account-ceremony/content-transfer.test.mjs; }
run retained-original load; run order-prepared order-load
```
