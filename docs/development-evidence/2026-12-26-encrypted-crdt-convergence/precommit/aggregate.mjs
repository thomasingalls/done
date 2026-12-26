import { exercise } from './sweep.mjs';
import { readInboundBatch } from '../../../../account-service/inboundBatch.ts';
async function optional({ page, x }) {
  await page.exposeFunction('batchForTrial', async (bytes) => {
    const reply = await readInboundBatch(Uint8Array.from(bytes), (b, reuse) =>
      x.authority.owner.readInbound(x.f.core, b, undefined, reuse),
    );
    return reply.kind === 'decision' ? [...reply.bytes] : reply.reason;
  });
  await page.evaluate(() => {
    const old = window.fetch;
    window.fetch = async (input, init) => {
      if (new URL(input).pathname !== '/account/delivery/read-v2-batch') return old(input, init);
      const data = await batchForTrial([...init.body]);
      if (Array.isArray(data))
        return new Response(Uint8Array.from(data), {
          headers: { 'Content-Type': 'application/octet-stream' },
        });
      trial.reply = data;
      return new Response(JSON.stringify({ v: 1, kind: 'unknown', reason: data }), {
        status: 409,
        headers: { 'Content-Type': 'application/json' },
      });
    };
  });
}
export const check = (env) => exercise(env, optional);
