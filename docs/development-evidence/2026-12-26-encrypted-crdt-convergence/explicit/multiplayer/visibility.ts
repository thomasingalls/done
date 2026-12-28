import { test, expect } from 'vitest';
import { Y } from '../../../../../src/crdt/yjs';
import { letter, erase } from '../fixtures';
import { world } from './exchange';
import { publish } from './sealed';
import { replay, manifest } from './checkpoint';
import { openNetworkEnvelope, sealNetworkEnvelope } from '../../../../../account-protocol/envelope';
import { ZERO_REFUSAL } from '../../../../../account-protocol/positionDecision';

// Inspect only generated data intentionally disclosed to a holder of the new
// generation key. No attempt to open old envelopes with that key.
function observe(bytes: Uint8Array) {
  const d = new Y.Doc({ gc: false });
  try {
    Y.applyUpdate(d, bytes);
    const visible = d.getText('body').toString();
    const contents = Y.decodeUpdate(bytes)
      .structs.flatMap((s) => (s instanceof Y.Item ? s.content.getContent() : []))
      .join('');
    return { visible, contents };
  } finally {
    d.destroy();
  }
}

test('F–G · a new generation recipient of a lossless checkpoint can still read deleted writing', async () => {
  const w = await world(true, true);
  const hidden = 'generated-before-membership';
  const seed = letter('keep' + hidden, 'seed');
  const remove = erase([seed], 4, hidden.length);
  const a = await publish(w, seed);
  const c = await publish(w, remove, 1, ZERO_REFUSAL, 1);
  const keys = w.reader();
  const state = await replay(
    keys,
    [a.message, c.message],
    new Map([
      ['A', a.link],
      ['C', c.link],
    ]),
  );
  const signer = w.sender('D', 2);
  const current = w.reader();
  current.keys.delete(1);
  const route = {
    v: 2 as const,
    workspace_id: signer.scope,
    credential_id: signer.id,
    seq: 1,
    epoch: 2,
    gen: 2,
  };
  const payload = manifest(keys, state);
  const sealed = await sealNetworkEnvelope(
    route,
    { actor_id: signer.principal, actor_kind: 'human', updates: [payload] },
    signer.key,
    signer.sign,
    crypto.getRandomValues(new Uint8Array(12)),
  );
  const opened = await openNetworkEnvelope(
    sealed,
    route,
    current.book.get('D')!.publicKey,
    current.keys.get(2)!,
  );
  const presented = JSON.parse(new TextDecoder().decode(opened.updates[0]!));
  const materialized = new Uint8Array(Buffer.from(presented[7], 'base64'));
  expect(observe(materialized)).toEqual({ visible: 'keep', contents: 'keep' + hidden });
  // Control only. GC is not an approved replacement or a general redaction rule.
  const doc = new Y.Doc({ gc: true });
  try {
    Y.applyUpdate(doc, materialized);
    const reduced = Y.encodeStateAsUpdate(doc);
    expect(observe(reduced)).toEqual({ visible: 'keep', contents: 'keep' });
    expect(reduced).not.toEqual(state.state.checkpoint.bytes);
  } finally {
    doc.destroy();
  }
});
