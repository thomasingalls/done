# Phase 719 · Compose queue lifetime

Pending cards belong to the unlocked workspace. The provider may unmount during Local protection or connection setup. Returning to it reuses the same queue, including a refused head and the cards behind it. Closing, closed or failed admission clears the queue. The regression unmounts and remounts the real provider and sends the terminal status.

Focused Vitest run: 9 passed across `pendingCards.test.ts` and `oversizedActionsUi.test.tsx`.
