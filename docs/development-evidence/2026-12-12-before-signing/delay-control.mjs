import { delayService } from '../../../test/automatic-history-lab/arrival-delay.mjs';
import { strict as assert } from 'node:assert';
import { createServer } from 'node:http';
import { once } from 'node:events';

const server = createServer(async (req, res) => {
  if (req.url === '/stream') {
    res.write('one');
    await once(server, 'second');
    res.end('two');
    return;
  }
  for await (const part of req) res.write(part);
  res.end();
});
server.listen(0, '127.0.0.1');
await once(server, 'listening');
const port = server.address().port;
await assert.rejects(delayService(port, NaN));
const proxy = await delayService(port, 40);
try {
  const base = 'http://127.0.0.1:' + proxy.port;
  const start = performance.now();
  const stream = await fetch(base + '/stream', { signal: AbortSignal.timeout(3000) });
  const reader = stream.body.getReader();
  const next = async () => Buffer.from((await reader.read()).value).toString();
  assert.equal(await next(), 'one');
  const firstMs = performance.now() - start;
  assert.ok(firstMs >= 76);
  const bytes = Buffer.alloc(1024 * 1024 + 1, 42);
  bytes[bytes.length - 1] = 37;
  const response = await fetch(base + '/echo', {
    method: 'POST',
    body: bytes,
    signal: AbortSignal.timeout(3000),
  });
  assert.deepEqual(Buffer.from(await response.arrayBuffer()), bytes);
  const second = performance.now();
  server.emit('second');
  assert.equal(await next(), 'two');
  const secondMs = performance.now() - second;
  assert.ok(secondMs >= 38);
  assert.ok((await reader.read()).done);
  const stats = proxy.timings();
  for (const d of [stats.outgoing, stats.incoming]) {
    assert.ok(d.n > 2 && d.meanMs >= 38);
  }
  console.log({ firstMs, secondMs, ...stats });
} finally {
  await proxy.close();
  server.closeAllConnections();
  server.close();
}
