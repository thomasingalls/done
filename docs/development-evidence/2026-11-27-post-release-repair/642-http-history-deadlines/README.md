# History mutations at 35,000 service positions

For the requested distinct-card traffic at the exact starting depth, see [the final card measurements](card-traffic.md). The earlier traffic below is the repeated-document signed-upload control.

**WAITING.** All six calls outlived the 10-second HTTP wait. Both publish and admit requests committed before their 30-second expiry in each condition. Neither prune committed. An HTTP timeout gives the caller an unknown outcome. Retrying from stale local state or treating it as a definite refusal would be incorrect.

| Operation | Quiet HTTP / domain, s | With uploads HTTP / domain, s | Concurrent accepted uploads |
| --- | --- | --- | ---: |
| Publish | 10.00 / 21.13, committed | 10.00 / 25.05, committed | 455 |
| Admit | 10.00 / 19.81, committed | 10.01 / 26.35, committed | 487 |
| Prune | 10.00 / 46.16, unavailable | 10.00 / 56.77, unavailable | 1,057 |

See [the six observations](observations.json) and [the fixture](../../../../test/account-history/timed-mutations.node.mjs). The fixture signs 30-second requests against an advancing clock, uses the scoped HTTP route, observes the domain promise after the socket closes, then checks a fresh signed catalog or counts authenticated tombstone-format decisions in the disposable store. In the quiet prune case the reconciliation HTTP read also timed out. A separately signed domain read succeeded. The earlier quiet attempt timed out on the measurement's follow-up read before recording the prune result. No request logging was enabled.

Each store began at 35,000 accepted positions including one just after the predecessor's cut. Traffic attempts one signed additional upload every 50 ms, serially, recording accepted completions. The traffic measurements consequently started at 35,000, 35,455 and 35,942 positions. Event-loop delays meant the offered cadence was slower than 20/s at times. The original quiet publish and admit took 18.49 and 17.48 s. Other generated Chromium work overlapped portions of these runs. These are regular-speed development-machine observations.

**Operator question.** Should the release first repair large mutations in the service, or ship with this known limit? The smallest direction for publish/admit is reuse of a freshly validated stream prefix with a final transactional authority, catalog, witness and appended-tail check. Prune additionally prepares and verifies one tombstone per covered accepted row. Reuse bounded preparation work for the same exact signed cuts across attempts, then reauthorize and perform the conditional exchange before expiry. Extending only the client timeout cannot fix a refused prune. The service and its limits remain as released in this series.
