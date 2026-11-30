// These functions execute in the isolated Chromium fixture Window via Playwright.
export async function prepareRepeatReduction({ item, size, predecessorPositions }) {
  const options = optionsFor(item);
  const scope = item.scope;
  const counts = () => Harness.sizes(scope.principalId, scope.workspaceId);
  const total = (rows) => Object.values(rows).reduce((a, b) => a + b, 0);
  const owner = await Harness.openOwnedReceivingAccountWorkspace(options);
  await owner.workspace.whenDurable();
  await owner.workspace.close();

  // No network or service timing. Both signed runs share one publisher's real parent chain.
  Object.defineProperty(navigator, 'onLine', { configurable: true, get: () => false });
  globalThis.disposableDepthSeed = true;
  try {
    const predecessor = await Harness.addPositions(item.slotId, item.code, predecessorPositions);
    const original = total(await counts());
    const composed = await Harness.openOwnedSyncingAccountWorkspace(options, 'a'.repeat(43));
    let first;
    try {
      await composed.workspace.whenDurable();
      do {
        first = await composed.removeLocalHistory(0);
      } while (first.kind === 'preparation-saved');
    } finally {
      await composed.workspace.close();
    }
    if (first.kind !== 'removed' || first.revision !== 1 || total(await counts()) !== 0) {
      throw Error('First conversion did not establish an empty suffix: ' + JSON.stringify(first));
    }
    const tip = await Harness.addPositions(
      item.slotId,
      item.code,
      Math.floor(size / 9),
      size % 9,
      false,
      predecessor,
    );
    const rows = await counts();
    if (total(rows) !== size) throw Error('Incorrect physical suffix depth');
    return {
      original,
      revision: first.revision,
      positionsAdded: tip.position - predecessor.position,
      rows,
    };
  } finally {
    delete globalThis.disposableDepthSeed;
  }
}

export async function checkRepeatReduction(item) {
  const workspace = s.composedWorkspace;
  const expected = workspace.read().master;
  await workspace.whenDurable();
  await s.close();
  const options = optionsFor(item);
  const reopened = await Harness.openOwnedReceivingAccountWorkspace(options);
  let coldTextPreserved;
  try {
    coldTextPreserved = reopened.workspace.read().master === expected;
  } finally {
    await reopened.workspace.close();
  }
  const name = await Harness.measuredName(item.scope.principalId, item.scope.workspaceId);
  const db = await new Promise((ok, fail) => {
    const request = indexedDB.open(name);
    request.onsuccess = () => ok(request.result);
    request.onerror = () => fail(request.error);
  });
  try {
    return await new Promise((ok, fail) => {
      const names = ['content', 'heads', 'outbound'];
      const tx = db.transaction(['meta', ...names]);
      const counter = tx.objectStore('meta').get('counter');
      const counts = [];
      counter.onsuccess = () => {
        const before = IDBKeyRange.upperBound(counter.result.baseline.firstSequence, true);
        for (const n of names) counts.push(tx.objectStore(n).count(before));
      };
      tx.oncomplete = () =>
        ok({
          revision: counter.result.baseline.revision,
          coldTextPreserved,
          retired: counts.reduce((sum, c) => sum + c.result, 0),
        });
      tx.onabort = () => fail(tx.error);
    });
  } finally {
    db.close();
  }
}
