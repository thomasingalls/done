import { test, expect } from 'vitest';
import { edit, type Original } from '../original';
import { letter, erase, row } from '../fixtures';
import { packet } from '../retention';
import { setup, seal as current } from '../returning/lab';
import { world, seal, encode, issue, type Message } from './exchange';
import { Reader } from './stream';
import { detach, hydrate, manifest, replay } from './checkpoint';
import { concurrent } from './interference';
import { EnvelopeSizeError } from '../../../../../account-protocol/envelope';
import { ZERO_REFUSAL } from '../../../../../account-protocol/positionDecision';

const ms = (n: number) => Number(n.toFixed(2));
async function median(count: number, run: () => Promise<void>) {
  await run();
  const times = [];
  for (let i = 0; i < count; i++) {
    const start = performance.now();
    await run();
    times.push(performance.now() - start);
  }
  return ms(times.sort((a, b) => a - b)[Math.floor(count / 2)]!);
}

test('G · encrypted transport, retained state, replay and evidence retrieval at fixed depths', async () => {
  for (const size of [4, 16, 64, 128]) {
    const w = await world(),
      baseline = await setup(true);
    const keys = w.reader();
    const sources: Original[] = [];
    const messages: Message[] = [];
    let plain = 0,
      wire = 0,
      stamps = 0,
      control = 0,
      previous = ZERO_REFUSAL;
    for (let i = 0; i < size; i++) {
      const event = edit(sources, 'A', 73, 'note' + i, (d) => d.getText('body').insert(i, 'x'));
      sources.push(event);
      const sealed = await seal(w.sender('A'), i + 1, packet(event));
      const { message, link } = await issue(w.issuer, sealed, previous);
      previous = link;
      messages.push(message);
      plain += event.bytes.length;
      control += (await current(baseline, row(event, i + 1))).length;
      wire += sealed.length;
      stamps += message.stamp.length;
    }
    const ledger = await replay(keys, messages, new Map([['A', previous]]));
    const { retained, pages } = detach(keys, ledger);
    const page = pages.get('A')!.length;
    expect(hydrate(retained, pages)).toEqual(ledger);
    const readerMs = await median(3, async () => {
      const r = new Reader(keys);
      for (const input of messages) await r.receive(input);
      if (r.state().checkpoint.through.get('A') !== size) throw Error('short replay');
    });
    const restore100 = await median(3, async () => {
      for (let j = 0; j < 100; j++) hydrate(retained, pages);
    });
    const sealerMs = await median(3, async () => {
      const sender = w.sender('A');
      for (const [i, s] of sources.entries()) await seal(sender, i + 1, packet(s));
    });
    console.log(
      'depth',
      JSON.stringify({
        size,
        plain,
        control,
        wire,
        stamps,
        heads: retained.roots.size * 32,
        state: ledger.state.checkpoint.bytes.length,
        page,
        manifest: manifest(keys, ledger).length,
        sealerMs,
        readerMs,
        restore100,
      }),
    );
  }
}, 60000);

test('G · reference growth in ordinary card and note edits and a single long deletion', async () => {
  for (const done of [false, true]) {
    const w = await world(!done),
      baseline = await setup(!done);
    const costs = [];
    for (const r of concurrent(done)) {
      const p = packet(r.source);
      costs.push([
        r.source.bytes.length,
        p.links.length,
        (await current(baseline, r)).length,
        (await seal(w.sender(r.publisher), 1, p)).length,
      ]);
    }
    console.log(done ? 'card' : 'note', JSON.stringify(costs));
  }
  const w = await world(),
    baseline = await setup(true);
  for (const size of [16, 256, 1024, 4096, 8192]) {
    const target = letter('x'.repeat(size), 'paste');
    const deletion = erase([target], 0, size);
    const p = packet(deletion);
    const body = encode(p, w.reader().lineage).length;
    const control = (await current(baseline, row(deletion))).length;
    let wire: number | 'refused';
    try {
      wire = (await seal(w.sender('C'), 1, p)).length;
    } catch (e) {
      if (!(e instanceof EnvelopeSizeError)) throw e;
      wire = 'refused';
    }
    expect(p.links).toHaveLength(size);
    const medianMs = await median(5, async () => {
      encode(packet(deletion), w.sender('C').lineage);
    });
    console.log(
      'erase',
      JSON.stringify({ size, yjs: deletion.bytes.length, control, body, wire, medianMs }),
    );
  }
}, 60000);
