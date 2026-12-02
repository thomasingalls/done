# Phase 725 · Trusted Enter on a generated Account

Desktop Chromium, release-mode builds of the phase 724 product, normal CPU, no peer or History command. The phase 710 fixture directly generates off-screen cards. The Window editor, admission queue, undo and encrypted local journal are real. Its test Worker holds flushed records in memory. Each arm opened once per size and submitted six cards, settling local durability between samples. Times below are milliseconds. Card means the first DOM observation of the saved card; frame is the following animation-frame callback.

| Initial cards | Mode | First Enter to card | Median Enter to card | Median Enter to frame | Frozen refusal, median | Storage refusal, once | Mirror open, once |
| ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 110 | Full | 17.9 | 7.9 | 8.6 | 5.3 | 5.8 | 25.5 |
| 110 | Retained | 21.4 | 3.1 | 5.3 | 0.7 | 2.2 | 29.6 |
| 2,048 | Full | 100.0 | 81.4 | 82.0 | 77.8 | 60.1 | 147.4 |
| 2,048 | Retained | 16.6 | 8.4 | 9.2 | 4.6 | 3.6 | 189.4 |
| 12,000 | Full | 547.2 | 543.2 | 544.2 | 518.1 | 404.7 | 798.7 |
| 12,000 | Retained | 58.7 | 45.1 | 45.7 | 35.1 | 25.9 | 993.8 |

All 18 Enters per arm made exactly one successful journal write. The full arm made a command-history fork and two full comparisons on each Enter. The retained arm made zero of each. Each frozen refusal returned false and made zero journal writes. Storage refusal measures command submission until the queue reports blocked after an injected quota failure and failed fallback write. The fixture discards afterward. Neither refusal timing estimates how long a real storage backend takes to recover.

Opening the generated Window mirror took about 195 ms longer at 12,000 cards in this pair. The candidate seeds and verifies an extra document per unlocked owner. This measures the Window part of opening, with no service calls or native ledger replay. At depth, median Enter takes about 45 ms even with the forks removed. Ordinary membership traversal, projection building and rendering remain; these runs did not apportion their individual times. There were no phone or throttled runs.

Six JSON files here contain all observations. To reproduce, build the history-create-lab Vite config twice with LAB_DENSE_ENTRY=1, LAB_DENSE_DETAIL=1, VITE_ACCOUNT_LEDGER=incremental, VITE_ACCOUNT_TEXT_ADMISSION=direct or reference, VITE_ACCOUNT_BATCH=coordinated-2000, VITE_ACCOUNT_RETENTION_AUTO=1, VITE_ACCOUNT_RETENTION_RESUME=1, VITE_ACCOUNT_RANGE_RECEIVE=1 and VITE_ACCOUNT_HISTORY_AUTO=1. For each artifact run the history-create-lab Playwright config with LAB_CARD_DEPTH=1, LAB_DENSE_DETAIL=1, LAB_BUILD set to its absolute output directory, LAB_DENSE_RESULT set to a distinct absolute result prefix and LAB_DENSE_URL=http://127.0.0.1:54687/test/history-create-lab/dense.html. The fixture starts its own loopback server and records the actual compiled mode.
