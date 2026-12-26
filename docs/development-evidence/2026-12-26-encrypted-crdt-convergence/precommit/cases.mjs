import assert from 'node:assert/strict';
export function reader({ page, actors }, d) {
  const ids = [actors.existing, actors.new];
  const cut = () => page.evaluate((ids) => trialCut(ids), ids);
  const view = () =>
    page.evaluate(() => {
      const w = retiredDevice.workspace;
      const md = w.exportEntries().find((e) => e.path === 'master.md');
      return {
        text: w.read().master,
        md: md?.content,
        pending: cutPending(),
        readOnly: !!w.identityReadOnly,
      };
    });
  const check = async (text) =>
    assert.deepEqual(await view(), { text, md: text, pending: false, readOnly: false });
  const inspect = async () =>
    page.evaluate(() => ({
      decisions: retiredObservation.decisions,
      committed: retiredObservation.committedAt !== undefined,
      promoted: retiredObservation.verifiedAt !== undefined,
      results: trial.results,
    }));
  const reset = async (opts = {}) =>
    page.evaluate((opts) => {
      globalThis.trial = { results: [], ...opts };
      globalThis.retiredObservation = { decisions: [] };
    }, opts);
  const disk = async () =>
    page.evaluate(async () => {
      if (!MembershipActivation.fakeStorage()) throw Error('fake storage required');
      const serial = (_, v) =>
        v instanceof ArrayBuffer
          ? [...new Uint8Array(v)]
          : ArrayBuffer.isView(v)
            ? [...new Uint8Array(v.buffer, v.byteOffset, v.byteLength)]
            : v;
      const stores = [];
      for (const db of await MembershipActivation.copyDB())
        for (const store of db.stores)
          stores.push([db.name, store.name, JSON.stringify([store.keys, store.values], serial)]);
      return stores;
    });
  async function unchanged(before) {
    const after = await disk();
    assert(before.length && after.length);
    assert.deepEqual(
      after
        .filter(
          ([name, s, value]) => !before.some(([db, k, v]) => name === db && s === k && v === value),
        )
        .map(([, s]) => s),
      [],
    );
    assert.equal(after.length, before.length);
  }
  async function cold(text, state) {
    await d.reopen();
    await check(text);
    assert.deepEqual(await cut(), state);
  }
  return { cut, check, reset, disk, unchanged, inspect, cold };
}
export function position(state, p, q = 0, snapshot = null) {
  assert.deepEqual(
    state.prefixes.map((x) => x.position),
    [p, q],
  );
  assert.equal(state.installed?.sequence ?? null, snapshot);
}
