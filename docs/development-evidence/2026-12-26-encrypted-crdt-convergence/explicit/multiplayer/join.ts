import { test, expect } from 'vitest';
import { world } from './exchange';
import { Reader } from './stream';
import { replay, manifest, checkOffer, type Ledger } from './checkpoint';
import { concurrent } from './interference';
import { letter } from '../fixtures';
import { publish } from './sealed';

test('F · a valid producer signature cannot install hidden changes, stale history, or a fabricated association', async () => {
  const w = await world();
  const keys = w.reader();
  const rows = concurrent();
  const sent = await Promise.all(rows.map((r) => publish(w, r.source)));
  const messages = sent.map((s) => s.message);
  const tips = new Map(rows.map((r, i) => [r.publisher, sent[i]!.link]));
  const checked = await replay(keys, messages, tips);
  const joining = await replay(w.reader(), messages.slice().reverse(), tips);
  const sign = async (l: Ledger) => {
    const data = manifest(keys, l);
    const signature = new Uint8Array(await crypto.subtle.sign('Ed25519', w.sender('D').sign, data));
    return { id: 'D', data, signature };
  };
  const offered = await sign(checked);
  expect(await checkOffer(keys, offered)).toBe('needs independent history');
  expect(await checkOffer(keys, offered, joining)).toBe('matches');
  const corrupt = structuredClone(offered);
  corrupt.data[0] = 0;
  expect(await checkOffer(keys, corrupt, joining)).toBe('bad signature');
  const changes: ((l: Ledger) => void)[] = [
    (l) => l.state.checkpoint.bytes.fill(0),
    (l) => {
      l.state.checkpoint.streams.get('A')!.entries[0]!.label = '00'.repeat(32);
    },
    (l) => {
      l.state.checkpoint.streams.get('C')!.entries[0]!.span!.start++;
    },
    (l) => l.state.checkpoint.streams.get('D')!.entries.pop(),
    (l) => {
      l.links.get('C')![0] = 'ff'.repeat(32);
    },
    (l) => l.state.heads.set('B', '01'.repeat(32)),
  ];
  for (const change of changes) {
    const altered = structuredClone(checked);
    change(altered);
    expect(await checkOffer(keys, await sign(altered), joining)).toBe('differs');
  }
  const earlier = await replay(keys, messages.slice(0, 3), new Map([...tips].slice(0, 3)));
  expect(await checkOffer(keys, await sign(earlier), joining)).toBe('differs');
  await expect(replay(keys, messages.slice(0, 3), tips)).rejects.toThrow('wrong prefix');
  const wrong = structuredClone(tips);
  wrong.set('A', '11'.repeat(32));
  await expect(replay(keys, messages, wrong)).rejects.toThrow('wrong prefix');
  const tampered = [...messages, (await publish(w, letter('x', 'different'))).message];
  await expect(replay(keys, tampered, tips)).rejects.toThrow('unclean');
  // Continue from the independently reconstructed reader on both devices.
  const next = await publish(w, letter('after', 'after', 'A', 76), 2, sent[0]!.link);
  const cold = new Reader(keys, joining.state);
  const full = new Reader(keys);
  for (const msg of messages) await full.receive(msg);
  expect(await cold.receive(next.message)).toBe('settled');
  await full.receive(next.message);
  expect(cold.state()).toEqual(full.state());
});
