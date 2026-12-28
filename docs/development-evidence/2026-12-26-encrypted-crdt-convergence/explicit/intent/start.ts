import { test, expect } from 'vitest';
import { hash } from '../mailbox/facts';
import { bytes, certified, close } from './closure';
import { exerciseInvite, vote, contentKey } from './invite';
import { render, replay, make, type Atom, type Index } from './graph';
export async function seal(secret: Uint8Array<ArrayBuffer>, label: unknown, value: unknown) {
  const key = await crypto.subtle.importKey('raw', secret, 'AES-GCM', false, ['encrypt']);
  const iv = crypto.getRandomValues(new Uint8Array(12));
  return {
    iv,
    cipher: new Uint8Array(
      await crypto.subtle.encrypt(
        { name: 'AES-GCM', iv, additionalData: bytes(label) },
        key,
        bytes(value),
      ),
    ),
  };
}
export async function decrypt(
  secret: Uint8Array<ArrayBuffer>,
  label: unknown,
  box: Awaited<ReturnType<typeof seal>>,
): Promise<unknown> {
  const key = await crypto.subtle.importKey('raw', secret, 'AES-GCM', false, ['decrypt']);
  const clear = await crypto.subtle.decrypt(
    { name: 'AES-GCM', iv: box.iv, additionalData: bytes(label) },
    key,
    box.cipher,
  );
  return JSON.parse(new TextDecoder().decode(clear));
}
// Independent order via full anchor paths rather than the stack renderer.
// This projection is for one note and one scalar per atom only.
function visible(ok: Index) {
  const all = [...ok.values()];
  if (all.filter((x) => x.op[0] === 'node').length !== 1 || all.some((x) => x.op[0] === 'move'))
    throw Error('projection');
  const active = (x: Atom) => !all.some((y) => y.op[0] === 'undo' && y.op[1] === x.id);
  const live = all.filter(
    (x) =>
      x.op[0] === 'put' &&
      active(x) &&
      !all.some((y) => y.op[0] === 'erase' && active(y) && y.op[2] === x.id),
  );
  function path(x: Atom): string {
    return x.op[0] === 'put' && x.op[2] ? path(ok.get(x.op[2])!) + x.id : x.id;
  }
  return live.sort((a, b) => (path(a) < path(b) ? -1 : 1));
}
function history(stamp: string) {
  const n = make('A', 'base', ['node', 'shared']),
    x = make('B', stamp, ['put', n.id, '', 'x']);
  const old = make('B', 'private', ['put', n.id, x.id, 'Ω']);
  const erase = make('B', 'hide', ['erase', n.id, old.id]);
  return { n, x, old, erase, ops: [n, x, old, erase] };
}
test('6 · two incumbents check an encrypted current-only start against a prior independent cut', async () => {
  const { got, key, active, rotated } = await exerciseInvite();
  const left = history('before'),
    right = history('twin'),
    cut = hash(close(active.head, left.ops));
  function agree(one: Atom[], two: Atom[], anchor: string) {
    if ([one, two].some((rows) => hash(close(active.head, rows)) !== anchor))
      throw Error('wrong cut');
    const content = [...render(replay(one).ok).values()][0];
    const links = visible(replay(two).ok);
    if (content !== links.map((x) => x.op[3]).join('')) throw Error('mismatch');
    return {
      fresh: { text: content! },
      linked: {
        text: content!,
        note: one.find((x) => x.op[0] === 'node')!.id,
        ids: links.map((x) => x.id),
      },
    };
  }
  const a = agree(left.ops, left.ops.slice().reverse(), cut);
  const b = agree(right.ops, right.ops, hash(close(active.head, right.ops)));
  expect(a.fresh).toEqual(b.fresh);
  expect(a.linked).not.toEqual(b.linked);
  expect(() => agree(left.ops, left.ops.slice(0, -1), cut)).toThrow('wrong cut');
  expect(() => agree(right.ops, right.ops, cut)).toThrow('wrong cut');
  const context = ['trial', 'fresh', active.head, cut];
  const box = await seal(key, context, a.fresh);
  const record = [context, hash(box)];
  const signatures = await vote(rotated, record);
  expect(await certified(active.keys, record, signatures)).toBe(true);
  expect(
    await certified(
      active.keys,
      [context, hash(await seal(key, context, { text: 'extra' }))],
      signatures,
    ),
  ).toBe(false);
  expect(await certified(active.keys, record, signatures.slice(0, 1))).toBe(false);
  const opened = await decrypt(got, context, box);
  expect(opened).toEqual({ text: 'x' });
  expect(JSON.stringify(opened)).not.toContain('Ω');
  await expect(decrypt(contentKey(), context, box)).rejects.toThrow();
  await expect(decrypt(got, ['trial', 'fresh', active.head, 'prior'], box)).rejects.toThrow();
  const oldErase = make('C', 'late', ['erase', left.n.id, left.x.id]);
  const reset = make('D', 'fresh', ['node', 'shared']),
    seed = make('D', 'copy', ['put', reset.id, '', 'x']);
  expect(replay([reset, seed, oldErase]).waiting.has(oldErase.id)).toBe(true);
  // A limited bridge between independently known generations, one visible scalar only.
  const route = ['trial', 'linked', active.head, cut];
  const linkedBox = await seal(key, route, a.linked);
  const assertion = [route, hash(linkedBox)];
  expect(await certified(active.keys, assertion, await vote(rotated, assertion))).toBe(true);
  const mapping = (await decrypt(got, route, linkedBox)) as typeof a.linked;
  expect(mapping).toEqual(a.linked);
  function bridge({ ids, note }: typeof a.linked, late: Atom) {
    if (late.op[0] !== 'erase' || late.op[1] !== note || late.op[2] !== ids[0]) return;
    return make('C', late.id, ['erase', reset.id, seed.id]);
  }
  const translated = bridge(mapping, oldErase)!;
  expect(render(replay([reset, seed, translated]).ok).get(reset.id)).toBe('');
  expect(bridge(b.linked, oldErase)).toBeUndefined();
  expect(bridge(mapping, left.erase)).toBeUndefined();
});
