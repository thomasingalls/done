import { test, expect } from 'vitest';
import { hash } from '../mailbox/facts';
import { Incremental } from './reader';
import { Device } from './durable';
import { make, render, replay, type Atom } from './graph';
import { bytes, certified, close } from './closure';
import { exerciseInvite, vote } from './invite';
import { pack, verify } from './wire';

test('10d · actual invite, encrypted receipt rows, restored sibling, withdrawal and late return', async () => {
  const { active, rotated, got, key } = await exerciseInvite();
  const archive = new Map(),
    local = new Device();
  let reader = new Incremental(archive);
  const n = make('R', 'root', ['node', 'doc']),
    x = make('S', '2', ['put', n.id, '', 'b']),
    twin = make('S', '2', ['put', n.id, '', 'c']);
  const link = make('T', 'local', ['put', n.id, x.id, '!']);
  const branch = [n, x, link];
  await local.save(0, { private: branch, rejected: [], copy: null, released: false });
  const observed: Atom[] = [],
    denied = new Set<string>();
  function check() {
    const full = replay(observed, (x) => !denied.has(x.id));
    expect(reader.observe()).toEqual(full);
    expect(reader.display().text).toEqual(render(full.ok));
  }
  async function wrap(x: Atom, pos: number) {
    const wire = await pack(rotated, key, x.who, x);
    const mark = await rotated.sign(x.who, ['at', active.head, pos, hash(wire)]);
    return { pos, wire, mark };
  }
  async function accept({ wire, pos, mark }: Awaited<ReturnType<typeof wrap>>) {
    const x = await verify(active.keys, got, wire);
    if (
      x.who !== mark.id ||
      !(await crypto.subtle.verify(
        'Ed25519',
        active.keys.get(x.who)!,
        mark.signature,
        bytes(['at', active.head, pos, hash(wire)]),
      ))
    )
      throw Error('position');
    const outcome = reader.receive(x, pos);
    observed.push(x);
    check();
    return outcome;
  }
  const first = await wrap(x, 2),
    later = await wrap(twin, 2);
  await expect(accept({ ...first, pos: 4 })).rejects.toThrow('position');
  await accept(await wrap(n, 1));
  await accept(await wrap(link, 1));
  await accept(first);
  expect(reader.display().text.get(n.id)).toBe('b!');
  const voteMsg = ['deny', active.head, x.id];
  const signed = await vote(rotated, voteMsg);
  expect(await certified(active.keys, ['deny', active.head, twin.id], signed)).toBe(false);
  if (!(await certified(active.keys, voteMsg, signed))) throw Error('unapproved');
  reader.permission(x.id, false);
  denied.add(x.id);
  check();
  const saved = await local.load();
  await local.save(saved.rev, { ...saved.payload, rejected: [x.id] });
  reader = Incremental.reopen(archive, structuredClone(reader.replace()));
  check();
  expect(await accept(later)).toBe('split');
  expect(await accept(await wrap(x, 2))).toBe('retry');
  expect(reader.display().text.get(n.id)).toBe('c');
  const old = await local.load();
  expect(render(replay(old.payload.private).ok).get(n.id)).toBe('b!');
  const copy = make('T', hash(['release', link.id, n.id]), ['put', n.id, '', '!']);
  await local.save(old.rev, { ...old.payload, copy, released: true });
  await accept(await wrap(copy, 2));
  reader = Incremental.reopen(archive, structuredClone(reader.replace()));
  check();
  expect(await accept(await wrap(copy, 2))).toBe('retry');
  const visible = reader.display().text.get(n.id)!;
  expect([...visible].sort()).toEqual(['!', 'c']);
  const sealed = close(active.head, [...reader.observe().ok.values()]);
  const certificate = await vote(rotated, sealed);
  expect(await certified(active.keys, sealed, certificate)).toBe(true);
  expect(await certified(active.keys, close(active.head, [n, twin]), certificate)).toBe(false);
  expect((await local.load()).payload.private).toEqual(branch);
});
