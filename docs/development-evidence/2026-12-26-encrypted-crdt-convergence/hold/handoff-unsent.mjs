import assert from 'node:assert/strict';
import { device } from '../continuity/device.mjs';
import { online } from '../continuity/cuts.mjs';
import { writer } from './order-cases.mjs';

// The producing device holds its own unsent A. Another device's B! at the same identifier is
// already accepted, and the producer has not read it. The application builds the handoff for a
// fourth device itself, from the accepted history at the service and its own local document.
export async function check(env) {
  const { t, page, source, x, f, c, Y, connectTransport, pending, authorityForHistory } = env;
  const d = device(env),
    initial = source.getText('master').toString();
  await d.save('empty');
  await connectTransport();
  const b = await writer(env)('existing', 1, 73, [], (m) => m.insert(0, 'B!'));
  await d.restore('empty', 73);
  await online(page, false);
  const a = await d.edit('A', 0);
  const local = a.sources[0].bytes;
  await online(page);
  await d.close();
  const { proofs, base } = f.authority;
  const next = await globalThis.ceremony.admitNext(x, proofs.continuations.at(-1)),
    candidate = next.admission.epoch.preparation.context.candidate.credentialId;
  const handoff = await page.evaluate(
    ({ p, authority, candidate }) =>
      MembershipActivation.prepareHandoff(p.slotId, p.code, authority, candidate).catch(
        (e) => 'refused ' + e.message,
      ),
    {
      p: pending,
      candidate,
      authority: {
        base,
        proofs: { ...proofs, continuations: [...proofs.continuations, next.admission] },
      },
    },
  );
  assert.equal(typeof handoff, 'object', String(handoff));
  const { history } = await c.verifyMembershipChain(
    { ...proofs, continuations: [...proofs.continuations, next.admission] },
    base,
  );
  void authorityForHistory;
  const open = (...updates) => {
    const doc = new Y.Doc({ gc: false });
    t.after(() => doc.destroy());
    for (const u of updates) Y.applyUpdate(doc, u);
    return doc;
  };
  const received = await c.openReplacementCheckpoint(
    handoff,
    new Uint8Array(f.kg),
    c.historyMembership(history),
  );
  const state = Y.encodeStateAsUpdate(received);
  received.destroy();
  // The fourth device edits what it was given.
  const fourth = open(state),
    text = fourth.getText('master'),
    shown = text.toString().replace(initial, '_');
  fourth.clientID = 90;
  const before = Y.encodeStateVector(fourth);
  text.delete(0, 1);
  const edit = Y.encodeStateAsUpdate(fourth, before);
  const start = Y.encodeStateAsUpdate(source);
  const view = (...updates) =>
    open(...updates)
      .getText('master')
      .toString()
      .replace(initial, '_');
  console.log('handoff made without any notice. The fourth device is given', shown);
  console.log('it deletes the first letter it sees and has', view(state, edit));
  console.log('the producer had', view(start, Uint8Array.from(local)));
  console.log('the producer, given that deletion:', view(start, Uint8Array.from(local), edit));
  console.log('the author of B!, given that deletion:', view(start, b, edit));
  assert.equal(shown, 'B!_');
  assert.equal(view(start, Uint8Array.from(local), edit), '_');
  assert.equal(view(start, b, edit), '!_');
  // The producer's own copy still holds A, waiting to be sent.
  await d.start(92);
  await d.read('A' + initial).catch(async () => console.log('reopened', await d.view()));
  console.log('the producer still holds A, unsent:', JSON.stringify((await d.view()).text[0]));
  await d.close();
}
