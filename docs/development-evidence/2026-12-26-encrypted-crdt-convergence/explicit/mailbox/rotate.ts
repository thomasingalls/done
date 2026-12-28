import { test, expect } from 'vitest';
import { letter } from '../fixtures';
import { edit } from '../original';
import { world } from '../multiplayer/exchange';
import { authenticate, sign, decide, type Grant, type Edit, type Withdraw } from './authority';
import { hash, open, orders, project, publish, type Fact } from './facts';
import { Recovery } from './private';

test('Combined · a still-authorized child after rotation needs an authorized and readable parent', async () => {
  const w = await world(true, true),
    { grant, book, lineage, keys } = w.reader();
  const reader = { grant, book, lineage, keys };
  const parent = letter('b', 'old', 'C', 75);
  const child = edit([parent], 'D', 77, 'offline', (d) => d.getText('body').insert(1, '!'));
  const other = letter('a', 'new', 'A', 73);
  const p = await publish(w.sender('C'), parent),
    d = await publish(w.sender('D'), child);
  const fresh = await publish(w.sender('D', 2), child),
    a = await publish(w.sender('A', 2), other);
  const old = await open(p.wire, reader),
    before = await open(d.wire, reader);
  const after = await open(fresh.wire, reader, 2),
    separate = await open(a.wire, reader, 2);
  expect(before).toEqual(after);
  const local = new Recovery();
  await local.save([old, before]);
  expect(() => w.sender('C', 2)).toThrow('withdrawn');
  await expect(open(fresh.wire, reader, 1)).rejects.toThrow();
  const oldOnly = { ...reader, keys: new Map([[2, keys.get(1)!]]) };
  await expect(open(fresh.wire, oldOnly, 2)).rejects.toThrow();
  const currentOnly = { ...reader, keys: new Map([[2, keys.get(2)!]]) };
  await expect(open(p.wire, currentOnly, 1)).rejects.toThrow('missing key');
  const bob: Grant = { kind: 'grant', parent: 'root', signer: 'A', to: 'C', nonce: 'g' };
  const carol: Grant = { kind: 'grant', parent: 'root', signer: 'B', to: 'D', nonce: 'h' };
  const rights = [old, after, separate].map(
    (f, i): Edit => ({
      kind: 'edit',
      signer: f.publisher,
      parent: [hash(bob), hash(carol), 'root'][i]!,
      text: f.id,
    }),
  );
  for (const keep of [false, true]) {
    const revoke: Withdraw = {
      kind: 'withdraw',
      signer: 'A',
      target: hash(bob),
      preserve: keep ? [hash(rights[0])] : [],
    };
    const records = await Promise.all(
      [bob, carol, ...rights, revoke].map(async (r) => authenticate(w, await sign(w, r))),
    );
    function allow(f: Fact) {
      const r = rights.find((r) => r.signer === f.publisher && r.text === f.id);
      return !!r && decide(records, r) === 'permitted';
    }
    expect(allow(after)).toBe(true);
    expect(allow(old)).toBe(keep);
    let n = 0;
    for (const perm of orders([old, before, after, separate])) {
      const result = project(grant, perm, { allow });
      expect(result.status.get(after.id)).toBe(keep ? 'applied' : 'waiting-evidence');
      expect(result.admitted).toHaveLength(keep ? 3 : 1);
      expect(result.status.get(separate.id)).toBe('applied');
      n++;
    }
    expect(n).toBe(24);
    expect(project(grant, [after, separate], { allow }).status.get(after.id)).toBe(
      'waiting-evidence',
    );
    expect(project(grant, await local.read()).text).toBe('b!');
  }
});
