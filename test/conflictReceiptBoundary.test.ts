// @vitest-environment node
import { expect, it } from 'vitest';
import { ordinaryIdentity } from '../src/crdt/ordinaryIdentity';
import { Y, hasPendingUpdates } from '../src/crdt/yjs';
import { verifyStoredInbound } from '../src/crdt/accountInbound';
import { A, entry, packet } from './account-inbound/fixtures';
import { context, eventWire, live, prior } from './account-inbound-codecs/oracle';

function text(value: string) {
  const doc = new Y.Doc({ gc: false });
  try {
    doc.clientID = 73;
    doc.getText('master').insert(0, value);
    return Y.encodeStateAsUpdate(doc).slice();
  } finally {
    doc.destroy();
  }
}
it('replaying legacy admitted signing evidence preserves AX! and leaves no edit pending', async () => {
  const first = entry({ publisher: A, updates: [text('A')] }, 1);
  const second = entry({ publisher: A, updates: [text('BX')] }, 2, first.link);
  const c = context(A);
  const prefix = prior(c, first);
  const old = new Y.Doc({ gc: false }),
    reopened = new Y.Doc({ gc: false });
  try {
    for (const e of [first, second]) Y.applyUpdate(old, e.updates[0]!);
    const start = Y.encodeStateVector(old);
    old.clientID = 94;
    old.getText('master').insert(2, '!');
    const local = Y.encodeStateAsUpdate(old, start);
    for (const [scope, e] of [
      [c, first],
      [prefix, second],
    ] as const) {
      const result = await verifyStoredInbound(scope, eventWire(e, scope), live);
      if (result.kind !== 'received') throw Error('Expected an admitted original');
      for (const original of result.updates) Y.applyUpdate(reopened, original);
    }
    Y.applyUpdate(reopened, local);
    expect(reopened.getText('master').toString()).toBe('AX!');
    expect(hasPendingUpdates(reopened)).toBe(false);
    await expect(
      verifyStoredInbound(prefix, eventWire(second, prefix, packet(second), 'conflict'), live),
    ).rejects.toMatchObject({ reason: 'record' });
  } finally {
    old.destroy();
    reopened.destroy();
  }
});

it('keeps an unattributable saved observation stopped and never assigns a guilty publisher', async () => {
  const first = text('A'),
    second = text('B'),
    publishers: string[] = [];
  const proof = ordinaryIdentity((p) => publishers.push(p));
  try {
    await expect(
      proof.append(
        {
          saved: [first, second],
          originals: [second],
          forks: [],
          origins: new Map([[second, { sequence: 2, publisher: 'peer' }]]),
        },
        () => {},
      ),
    ).rejects.toMatchObject({ code: 'coverage-identity-conflict' });
    expect(publishers).toEqual([]);
  } finally {
    proof.clear();
  }
});

it('still refuses missing admitted writing after an authenticated legacy dispute is attributed', async () => {
  const first = text('A'),
    second = text('BX'),
    publishers: string[] = [];
  const proof = ordinaryIdentity((p) => publishers.push(p));
  try {
    await expect(
      proof.append(
        {
          saved: [first],
          originals: [first, second],
          forks: [],
          origins: new Map([
            [first, { sequence: 1, publisher: 'first' }],
            [second, { sequence: 2, publisher: 'second' }],
          ]),
        },
        () => {},
      ),
    ).rejects.toMatchObject({ reason: 'integrity' });
    expect(publishers).toContain('second');
  } finally {
    proof.clear();
  }
});

it('continues checking all admitted writing before offering a read-only projection', async () => {
  const first = text('A'),
    second = text('BX');
  let disputed = false;
  const proof = ordinaryIdentity(
    () => {
      throw Error('Guessed a publisher');
    },
    () => {
      disputed = true;
    },
  );
  try {
    await expect(
      proof.append({ saved: [first], originals: [second], forks: [] }, () => {}),
    ).rejects.toMatchObject({ reason: 'integrity' });
    expect(disputed).toBe(true);
  } finally {
    proof.clear();
  }
});
