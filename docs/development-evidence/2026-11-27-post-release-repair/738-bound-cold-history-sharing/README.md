# Phase 738 · Bound cold History verification

Added the owner-local coordinator for latest reads and prune slices. It admits one request per role per workspace before capture, with up to eight participating workspaces and eight pending requests per owner. The next request in the same role waits without reading publisher rows. An expired or excess waiter can return the existing temporary refusal. Other History commands use their existing paths.

The coordinator can transfer four scalars from a successfully completed, exact-length census. It carries no receipt index, authority object or transaction. Reset releases proof waiters to ordinary verification and dismisses queued requests. Active requests keep their slot until they leave. Closing prevents future admission. Each wait ends at the earlier of the signed deadline and the service exchange lifetime.

Two focused native tests passed. They exercised role and workspace isolation, the queue bound, expiry, close, reset, and a late completion after replacement. The following phase wires the coordinator to the service.
