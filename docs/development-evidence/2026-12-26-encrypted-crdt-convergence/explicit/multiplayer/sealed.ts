import { test, expect } from 'vitest';
import { world, seal, issue, verify, type Message } from './exchange';
import { Reader } from './stream';
import { cut, packet } from '../retention';
import { letter, erase, row } from '../fixtures';
import { edit } from '../original';
import { concurrent, visible } from './interference';
import { Diary, commands } from './diary';
import { ZERO_REFUSAL } from '../../../../../account-protocol/positionDecision';

export async function publish(
  w: Awaited<ReturnType<typeof world>>,
  source: Parameters<typeof packet>[0],
  position = 1,
  previous = ZERO_REFUSAL,
  epoch = 1,
) {
  return issue(
    w.issuer,
    await seal(w.sender(source.publisher, epoch), position, packet(source)),
    previous,
  );
}

test('E · three independent recipients reconstruct the full-history cut from ciphertext only', async () => {
  for (const done of [false, true]) {
    const w = await world(!done);
    const rows = concurrent(done);
    const messages = await Promise.all(rows.map((r) => publish(w, r.source)));
    const expected = cut(w.reader().grant, rows, Infinity);
    for (const order of [
      [3, 1, 1, 0, 2],
      [0, 2, 1, 3],
      [2, 3, 1, 0],
    ]) {
      const keys = w.reader();
      expect([...keys.book.values()].every((s) => s.publicKey.type === 'public')).toBe(true);
      const reader = new Reader(keys);
      for (const i of order) await reader.receive(messages[i]!.message);
      expect(reader.state().checkpoint).toEqual(expected);
      expect(visible(reader.state().checkpoint.bytes, done)).toBe('axb');
    }
  }
});

test('E · deliberate false claims, missing edges and malformed updates do not poison a different stream', async () => {
  const w = await world();
  const a = letter('xy', 'one');
  const valid = packet(erase([a]));
  const wrong = packet(erase([letter('xy', 'twin')]));
  const partial = structuredClone(valid);
  partial.links = [];
  const malformed = { ...valid, bytes: new Uint8Array([0xff]) };
  const borrowed = packet(letter('x', 'other', 'C', 73));
  const cases: [typeof valid, string][] = [
    [wrong, 'disputed'],
    [partial, 'disputed'],
    [malformed, 'invalid'],
    [borrowed, 'disputed'],
    [{ ...valid, scope: 'elsewhere' }, 'unreadable'],
    [{ ...valid, publisher: 'A' }, 'unreadable'],
  ];
  for (const [claim, reason] of cases) {
    const reader = new Reader(w.reader());
    const attack = await issue(w.issuer, await seal(w.sender('C'), 1, claim));
    const tail = await publish(w, letter('more', 'tail', 'C', 75), 2, attack.link);
    await reader.receive(tail.message);
    await reader.receive(attack.message);
    await reader.receive((await publish(w, a)).message);
    expect(reader.why('C')).toBe(reason);
    expect(reader.state().checkpoint.through.get('C')).toBe(0);
    expect(await reader.receive((await publish(w, letter('!', 'other', 'D', 77))).message)).toBe(
      'settled',
    );
    expect(reader.state().checkpoint.through.get('D')).toBe(1);
  }
  const impostor = await seal({ ...w.sender('C'), principal: 'Alice' }, 1, valid);
  expect((await verify(w.reader(), (await issue(w.issuer, impostor)).message)).entry).toBe(
    'unreadable',
  );
});

test('E · authenticated re-encryption is a semantic repeat, while two acceptances at one position halt', async () => {
  const w = await world(),
    a = letter('seed');
  const first = await publish(w, a),
    again = await publish(w, a, 2, first.link);
  const equivocation = await publish(w, letter('twin'));
  expect(first.message.wire).not.toEqual(again.message.wire);
  const r = new Reader(w.reader());
  expect(await r.receive(again.message)).toBe('waiting-position');
  expect(await r.receive(first.message)).toBe('settled');
  expect(r.state().checkpoint.through.get('A')).toBe(2);
  expect(r.state().checkpoint.streams.get('A')!.entries.length).toBe(1);
  expect(await r.receive(first.message)).toBe('duplicate');
  expect(await r.receive(equivocation.message)).toBe('fork');
  expect(await r.receive(first.message)).toBe('fork');
});

test('E · receipt, scope, signature, generation and direct predecessor remain independent checks', async () => {
  const w = await world(),
    a = letter('a');
  const first = await publish(w, a);
  const other = await publish(w, letter('b'));
  const modify: ((m: Message) => void)[] = [
    (m) => {
      m.wire.fill(0, m.wire.length - 64);
    },
    (m) => {
      m.stamp = other.message.stamp;
    },
    (m) => {
      m.previous = '33'.repeat(32);
    },
    (m) => {
      m.wire[m.wire.length - 65] = 123 ^ m.wire[m.wire.length - 65]!;
    },
  ];
  const r = new Reader(w.reader());
  for (const mutate of modify) {
    const bad = structuredClone(first.message);
    mutate(bad);
    expect(await r.receive(bad)).toBe('unverified');
  }
  const foreign = w.reader();
  foreign.lineage = '77'.repeat(32);
  expect(await new Reader(foreign).receive(first.message)).toBe('unverified');
  const badHistory = w.reader();
  badHistory.history.clear();
  expect(await new Reader(badHistory).receive(first.message)).toBe('unverified');
  const altered = await issue(
    w.issuer,
    await seal({ ...w.sender('A'), lineage: '00'.repeat(32) }, 1, packet(a)),
  );
  expect(await new Reader(w.reader()).receive(altered.message)).toBe('unreadable');
  const missing = w.reader();
  missing.keys.set(1, new Uint8Array(32));
  expect(await new Reader(missing).receive(first.message)).toBe('unverified');
  expect(await r.receive(first.message)).toBe('settled');
  expect(await r.receive((await publish(w, a, 2, other.link)).message)).toBe('fork');
});

test('D–E · the historical cut is authoritative even for a deletion with no new writer clocks', async () => {
  const w = await world(true, true);
  const log = new Diary();
  await log.append(commands());
  const offline = await log.read();
  const old = await publish(w, offline[0]!);
  const stale = await publish(w, offline[1]!, 2, old.link);
  const a = letter('A', 'root'),
    b = letter('B', 'one', 'B', 74);
  const A = await publish(w, a),
    B = await publish(w, b);
  const deletion = edit([a], 'B', 74, 'remove', (d) => d.getText('body').delete(0, 1));
  const rejected = await publish(w, deletion, 2, B.link, 2);
  const rotated = await publish(w, letter('y', 'new', 'A', 76), 2, A.link, 2);
  const replacement = await publish(w, letter('z', 'replacement', 'E', 78), 1, ZERO_REFUSAL, 2);
  const r = new Reader(w.reader());
  for (const e of [stale, rotated, rejected, replacement, old, B, A]) await r.receive(e.message);
  expect(r.why('B')).toBe('permission');
  expect(r.why('C')).toBe('permission');
  expect(r.state().checkpoint.through).toEqual(
    new Map([
      ['A', 2],
      ['B', 1],
      ['C', 1],
      ['D', 0],
      ['E', 1],
    ]),
  );
  expect(r.state().checkpoint).toEqual(
    cut(
      w.reader().grant,
      [
        row(a),
        row(b),
        row(offline[0]!),
        row(letter('y', 'new', 'A', 76), 2),
        row(letter('z', 'replacement', 'E', 78)),
      ],
      Infinity,
    ),
  );
  expect(await log.read()).toEqual(offline);
  const retired = w.reader();
  retired.keys.delete(2);
  expect(await new Reader(retired).receive(replacement.message)).toBe('unverified');
  const relabel = await issue(w.issuer, await seal(w.sender('E', 2), 1, packet(offline[1]!)));
  expect(await new Reader(w.reader()).receive(relabel.message)).toBe('unreadable');
});

test('E · an epoch change can re-encrypt an exact original without repeating the effect', async () => {
  const w = await world(true, true);
  const a = letter('initial');
  const first = await publish(w, a);
  const again = await publish(w, a, 2, first.link, 2);
  const reader = new Reader(w.reader());
  expect(await reader.receive(again.message)).toBe('waiting-position');
  expect(await reader.receive(first.message)).toBe('settled');
  const c = reader.state().checkpoint;
  expect(c.through.get('A')).toBe(2);
  expect(c.streams.get('A')!.entries.length).toBe(1);
  expect(c.bytes).toEqual(cut(w.reader().grant, [row(a)], Infinity).bytes);
});
