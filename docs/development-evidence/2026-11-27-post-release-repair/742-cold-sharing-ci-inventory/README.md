# Phase 742 · Record the service and test inventory

The runtime inventory includes the new service coordinator, 555 source files and the existing 202 labels/templates. The transport-service-chain literal moved from line 783 to 784 in delivery.ts. Its bytes, owner and construction remain the same. The planning graph records the updated test sources and fixture. It contains 831 test files, 825 required, with 1,195 obligations and 618 outstanding adapters. The canonical graph excludes older untracked scratch measurement scripts.

The source inventory, graph and execution-plan consistency checks passed. All 189 inventory and CI adapter self-tests passed. The Node service typecheck passed. All 151 native History checks in the three CI files passed, including the pinned historical differential, intermediate prune prefixes and the overlap controls. In the 183-case ceremony file, 181 passed on the first run with localhost and Chromium permitted. The two failures reproduced on the signed parent. Phase 741 repaired their test-only transport fixture, then all eight affected quarantine cases passed with the original assertions. The joined-publisher rotation regression passed with both arrival orders, a queued third request and cold reopen after prune.

The application PR remains on hold. The published image does not include these service sources.
