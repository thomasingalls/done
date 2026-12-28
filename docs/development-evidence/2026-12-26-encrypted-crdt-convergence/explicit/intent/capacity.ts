import { expect, test } from 'vitest';
import { bytes, committee } from './closure';
import { contentKey } from './invite';
import { make, needs, compatible, type Atom } from './graph';
import { ceiling, pack, verify } from './wire';

// One offered frame per turn, channels independently scheduled. Unverified
// publisher labels cannot own or monopolize a channel in the protected trial.
test('9 · bound processing per offer, reserve a dependency even when two slots are occupied', async () => {
  const group = await committee(['A', 'B', 'C']),
    key = contentKey();
  const root = make('A', 's', ['node', 'n']);
  const put = (who: string, x: string) => make(who, x, ['put', root.id, '', x]);
  const first = put('A', '1'),
    second = put('A', '2'),
    good = put('B', 'b');
  const wire = async (x: Atom) => pack(group, key, x.who, x);
  const normal = await Promise.all([first, second, root, good].map(wire));
  const forged = JSON.parse(new TextDecoder().decode(normal[3]));
  forged[3] = Buffer.alloc(64).toString('base64');
  const unknown = bytes(['unknown', '', '', '']);
  const tooLarge = new Uint8Array(100000);
  const hugeRange = await pack(group, key, 'C', { who: 'C', stamp: 'm', op: ['range', 0, 1e9] });
  const badClaim = await pack(group, key, 'C', good);
  const absent = make('A', 'other', ['node', 'absent']);
  const flood = await Promise.all(
    Array.from({ length: 32 }, (_, i) => wire(make('C', String(i), ['put', absent.id, '', 'z']))),
  );
  const unsupported = await pack(group, key, 'C', {
    who: 'C',
    stamp: 'm',
    op: ['range', '0', '1000000000'],
  });
  const noise = [tooLarge, unknown, bytes(forged), badClaim, hugeRange, unsupported];
  async function run(reserve: boolean, spoof: boolean) {
    const pending = new Map<string, Atom>(),
      ok = new Map<string, Atom>();
    let peak = 0,
      maxPending = 0,
      maxBytes = 0,
      maxChecks = 0,
      work = 0,
      requests = 0,
      firstHealthy = 0,
      maxEdges = 0,
      turn = 0;
    const refused = new Map<string, number>();
    async function step(input: Uint8Array<ArrayBuffer>) {
      turn++;
      let checks = 0,
        edges = 0;
      const start = performance.now();
      if (input.length <= ceiling) maxBytes = Math.max(maxBytes, input.length);
      try {
        const x = await verify(group.publicKeys, key, input, () => {
          checks++;
          requests++;
        });
        if (!ok.has(x.id) && !pending.has(x.id)) {
          const owner = Array.from(pending.values()).filter((y) => y.who === x.who);
          const requested = [...pending.values()].some((y) => {
            const refs = needs(y);
            edges += refs.length;
            return refs.includes(x.id);
          });
          if (owner.length < 2) pending.set(x.id, x);
          else if (reserve && requested && needs(x).length === 0) ok.set(x.id, x);
          else throw Error('full');
        }
      } catch (e) {
        const name = (e as Error).message;
        refused.set(name, (refused.get(name) ?? 0) + 1);
      }
      // Bound one wake pass by fixed roster, per-author slots and per-command arity.
      for (const [id, p] of pending) {
        const refs = needs(p);
        edges += refs.length;
        if (refs.every((x) => ok.has(x)) && compatible(p, ok)) {
          pending.delete(id);
          ok.set(id, p);
        }
      }
      if (!firstHealthy && ok.has(good.id)) firstHealthy = turn;
      maxEdges = Math.max(maxEdges, edges);
      maxChecks = Math.max(maxChecks, checks);
      maxPending = Math.max(maxPending, pending.size);
      const ms = performance.now() - start;
      work += ms;
      peak = Math.max(peak, ms);
    }
    for (let i = 0; i < 32; i++) {
      await step(noise[i % noise.length]!);
      await step(flood[i]!);
      await step(normal[Math.min(i, 2)]!);
      // Both are offered. The bad policy grants the first claimant of B's name the only slot.
      const contenders = [
        { source: 'noise', packet: bytes(forged) },
        { source: 'peer', packet: normal[3]! },
      ];
      await step(contenders.find((x) => spoof || x.source === 'peer')!.packet);
    }
    expect(maxChecks).toBe(1);
    expect(maxBytes).toBeLessThanOrEqual(ceiling);
    expect(maxPending).toBeLessThanOrEqual(6);
    expect(maxEdges).toBeLessThanOrEqual(24);
    for (const kind of ['length', 'identity', 'signature', 'shape', 'header', 'command', 'full'])
      expect(refused.has(kind), kind).toBe(true);
    expect(ok.has(first.id)).toBe(reserve);
    expect(firstHealthy).toBe(reserve && !spoof ? 11 : 0);
    console.log(
      JSON.stringify({
        reserve,
        spoof,
        turn,
        firstHealthy,
        requests,
        maxPending,
        maxEdges,
        maxBytes,
        ms: +work.toFixed(2),
        peak: +peak.toFixed(2),
      }),
    );
  }
  await run(false, false);
  await run(true, false);
  await run(true, true);
});
