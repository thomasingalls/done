import { test, expect } from 'vitest';
import { isDeepStrictEqual as same } from 'node:util';
import { Y } from '../../../../../src/crdt/yjs';
import { row, letter } from '../fixtures';
import { edit } from '../original';
import { cut } from '../retention';
import { view } from '../replica';
import { world, type Message } from './exchange';
import { Reader } from './stream';
import { manifest, detach, hydrate, checkOffer, replay } from './checkpoint';
import { visible } from './interference';
import { publish } from './sealed';
import { Diary } from './diary';
import { ZERO_REFUSAL } from '../../../../../account-protocol/positionDecision';

function* permutations(messages: Message[]): Generator<Message[]> {
  if (!messages.length) yield [];
  for (const m of messages)
    for (const rest of permutations(messages.filter((o) => o !== m))) yield [m, ...rest];
}

test('A–G · interrupted offline author, delayed receipt, container removal, withdrawal and late join', async () => {
  const w = await world(true, true);
  const seed = edit([], 'A', 73, 'note', (d) => d.getMap('notes').set('one', new Y.Text()));
  const b = letter('b', 'side', 'B', 74);
  const text = (d: Y.Doc) => d.getMap<Y.Text>('notes').get('one')!;
  const original = edit([seed], 'C', 75, 'saved', (d) => text(d).insert(0, 'mine'));
  const extension = edit([seed, original], 'C', 75, 'offline', (d) => text(d).insert(4, '!'));
  const log = new Diary();
  await log.append([seed, original]);
  const A = await publish(w, seed);
  const B = await publish(w, b);
  const C = await publish(w, original);
  // C1 was accepted. Bob disconnects without the reply and loses completion
  // of the next local save. Carol has observed the container but not its text.
  await expect(log.append([extension], 'lost')).rejects.toThrow('reply lost');
  const reopened = await log.read();
  expect(visible(view(reopened).bytes)).toBe('mine!');
  const removal = edit([seed], 'D', 77, 'hide', (d) => d.getMap('notes').delete('one'));
  const independent = letter('e', 'new', 'E', 78);
  const D = await publish(w, removal, 1, ZERO_REFUSAL, 2);
  const E = await publish(w, independent, 1, ZERO_REFUSAL, 2);
  const obsolete = await publish(w, reopened[2]!, 2, C.link);
  const keys = w.reader();
  const clean = [A, B, C, D, E].map((v) => v.message);
  const tips = new Map([
    ['A', A.link],
    ['B', B.link],
    ['C', C.link],
    ['D', D.link],
    ['E', E.link],
  ]);
  const expected = cut(
    keys.grant,
    [seed, b, original, removal, independent].map((s) => row(s)),
    Infinity,
  );
  expect(visible(expected.bytes)).toBeUndefined();
  let count = 0;
  for (const order of permutations(clean)) {
    const r = new Reader(keys);
    for (const m of order) await r.receive(m);
    expect(same(r.state().checkpoint, expected)).toBe(true);
    expect(r.state().heads).toEqual(tips);
    count++;
  }
  expect(count).toBe(120);

  // Existing reader previously authenticated A, B and C. After retirement
  // recovery uses its own digests plus the independently kept pages.
  const before = await replay(keys, clean.slice(0, 3), new Map([...tips].slice(0, 3)));
  const { retained, pages } = detach(keys, before);
  const newer = w.reader();
  newer.keys.delete(1);
  const resumed = new Reader(newer, hydrate(retained, pages).state);
  expect(await resumed.receive(D.message)).toBe('settled');
  expect(await resumed.receive(E.message)).toBe('settled');
  expect(resumed.state().checkpoint).toEqual(expected);
  // A fresh device with only the new generation key has no corresponding
  // local commitment. Its inability to check the original prefix is material.
  await expect(replay(newer, clean, tips)).rejects.toThrow('missing generation');
  const complete = await replay(keys, clean, tips);
  const data = manifest(keys, complete);
  const signature = new Uint8Array(
    await crypto.subtle.sign('Ed25519', w.sender('D', 2).sign, data),
  );
  const offer = { data, signature, id: 'D' };
  expect(await checkOffer(newer, offer)).toBe('needs independent history');
  const backfill = await replay(w.reader(), clean.slice().reverse(), tips);
  expect(await checkOffer(keys, offer, backfill)).toBe('matches');
  // The app must not confuse 'I can read this' with 'this position can
  // enter the shared prefix'. The bad suffix also prevents a clean checkpoint.
  const live = new Reader(keys, complete.state);
  expect(await live.receive(obsolete.message)).toBe('permission');
  expect(live.state().checkpoint.through.get('C')).toBe(1);
  await expect(replay(keys, [...clean, obsolete.message], tips)).rejects.toThrow('unclean');
  const after = await publish(w, letter('a', 'continue', 'A', 76), 2, A.link, 2);
  expect(await live.receive(after.message)).toBe('settled');
  expect(visible(view(await log.read()).bytes)).toBe('mine!');
  expect((await log.read()).map((s) => s.occurrence)).toEqual(['note', 'saved', 'offline']);
}, 30000);
