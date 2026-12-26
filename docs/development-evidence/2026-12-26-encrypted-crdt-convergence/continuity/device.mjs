import assert from 'node:assert/strict';
import { observer } from '../offline/basis.mjs';
export const frame = (c) => Uint8Array.from(c.sources[0].bytes);
export const original = (c) => ({
  workspace: c.workspace,
  credential: c.credential,
  id: c.id,
  index: 0,
  ...c.sources[0],
  bytes: frame(c),
});
export function device({ page, open, x, Y, source }) {
  const close = () => page.evaluate(() => MembershipActivation.closeEditor());
  const durable = () => page.evaluate(() => retiredDevice.workspace.whenDurable());
  const view = () =>
    page.evaluate(() => ({ text: retiredDevice.workspace.read().master, pending: cutPending() }));
  const read = async (expected) =>
    assert.deepEqual(await view(), { text: expected, pending: false });
  const captures = () =>
    page.evaluate(async () => {
      const caps = await retiredDevice.listCaptures();
      try {
        return caps.map((c) => ({
          id: c.id,
          workspace: c.workspace,
          credential: c.credential,
          sources: c.sources.map((s) => ({ actor: s.actor, kind: s.kind, bytes: [...s.bytes] })),
        }));
      } finally {
        for (const c of caps) for (const s of c.sources) s.bytes.fill(0);
      }
    });
  const edit = async (text, from, to = from) => {
    const prior = (await view()).text;
    await page.evaluate(
      async ({ text, from, to }) => {
        await retiredDevice.workspace
          .text({ kind: 'master' })
          .input(text ? { name: 'insert', text } : { name: 'backspace' }, {
            ranges: [{ anchor: from, head: to }],
            main: 0,
          }).accepted;
      },
      { text, from, to },
    );
    await durable();
    await read(prior.slice(0, from) + text + prior.slice(to));
    const c = (await captures()).at(-1);
    assert.equal(c.sources.length, 1);
    return c;
  };
  const start = async (writer) => {
    await page.evaluate((writer) => {
      if (!MembershipActivation.fakeStorage()) throw Error('fake storage required');
      globalThis.fixtureWriter = writer;
      globalThis.lastBaseline = undefined;
      globalThis.checkedFrames = new Map();
      globalThis.cutObserve = (b) => {
        globalThis.lastBaseline = b;
      };
    }, writer);
    await open();
  };
  const reopen = async (writer) => {
    await close();
    await start(writer);
  };
  const base = () => page.evaluate(() => globalThis.lastBaseline);
  const save = async (name) => {
    await durable();
    await close();
    await page.evaluate(async (name) => {
      globalThis.images ??= new Map();
      images.set(name, {
        db: await MembershipActivation.copyDB(),
        local: Object.entries(localStorage),
        session: Object.entries(sessionStorage),
      });
    }, name);
  };
  const restore = async (name, writer) => {
    await page.evaluate(async (name) => {
      if (!MembershipActivation.fakeStorage()) throw Error('fake storage required');
      const i = structuredClone(images.get(name));
      await MembershipActivation.loadDB(i.db);
      for (const [s, r] of [
        [localStorage, i.local],
        [sessionStorage, i.session],
      ]) {
        s.clear();
        for (const [k, v] of r) s.setItem(k, v);
      }
    }, name);
    await start(writer);
  };
  const submit = async (n) => {
    const { position, bytes, envelope } = await page.evaluate(async () => {
      const d = retiredDevice.outbound;
      const p = await d.prepareNextEnvelope();
      if (!p) throw Error('No upload');
      const r = await d.prepareSubmission(p.position);
      if (r.kind !== 'ready') throw Error('Submission ' + r.kind);
      try {
        return { position: p.position, bytes: [...r.bytes], envelope: [...p.bytes] };
      } finally {
        p.bytes.fill(0);
        r.bytes.fill(0);
      }
    });
    assert.equal(position, n);
    const answer = await x.authority.owner.decideSubmission(x.f.core, {
      workspaceId: x.workspace,
      bytes: Uint8Array.from(bytes),
    });
    assert.equal(answer.kind, 'decision');
    const proof = [...answer.bytes];
    const result = await page.evaluate(
      ({ position, proof }) =>
        retiredDevice.outbound.recordResponse(position, Uint8Array.from(proof)),
      { position, proof },
    );
    assert.equal(result.kind, 'accepted');
    assert.equal(result.status.acceptedThrough, n);
    return { envelope, proof };
  };
  const reduce = async (revision = 0) => {
    await durable();
    const res = await page.evaluate(async (revision) => {
      for (let i = 0; i < 16; i++) {
        const r = await retiredDevice.removeLocalHistory(revision);
        if (r.kind === 'removed') return { revision: r.revision, rows: r.removed };
        if (
          !['activity-or-journal', 'already-preparing'].includes(r.reason) &&
          !['checkpoint-saved', 'preparation-saved'].includes(r.kind)
        )
          throw Error('reduction withheld ' + r.kind + ' ' + r.reason);
        await new Promise((resolve) => setTimeout(resolve, 150));
      }
      throw Error('did not settle');
    }, revision);
    assert(res.rows > 0);
    return res;
  };
  const seed = new Map();
  for (const s of Y.decodeUpdate(Y.encodeStateAsUpdate(source)).structs)
    for (let i = 0; i < s.length; i++) {
      const slot = s.id.client + ':' + (s.id.clock + i);
      seed.set(slot, { base: 'common generated handoff', slot });
    }
  const basis = observer(Y, Y.decodeUpdate);
  function bind(index, c) {
    const b = basis.capture(index, original(c));
    assert.equal(b.kind, 'ready');
    return b;
  }
  return {
    close,
    durable,
    view,
    read,
    captures,
    edit,
    start,
    reopen,
    base,
    save,
    restore,
    submit,
    reduce,
    seed,
    basis,
    bind,
  };
}
