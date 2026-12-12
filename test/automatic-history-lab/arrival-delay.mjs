// Generated steady-writing fixture only. Delay raw bytes in both directions,
// including every message on an already-open notification stream.
import { createConnection, createServer } from 'node:net';
import { once } from 'node:events';

export async function delayService(port, oneWayMs) {
  if (!Number.isInteger(oneWayMs) || oneWayMs < 1 || oneWayMs > 500)
    throw Error('Expected 1–500 ms of one-way lab delay');
  const host = '127.0.0.1';
  const connections = new Set();
  const stats = () => ({ n: 0, sum: 0, max: 0, min: Infinity });
  const outgoing = stats(),
    incoming = stats();
  const server = createServer({ allowHalfOpen: true }, (client) => {
    const service = createConnection({ port, host, allowHalfOpen: true });
    const timers = new Set();
    function stop() {
      if (!connections.delete(stop)) return;
      for (const timer of timers) clearTimeout(timer);
      timers.clear();
      client.destroy();
      service.destroy();
    }
    connections.add(stop);
    function forward(source, target, direction) {
      // Schedule chunks concurrently in arrival order. Never impose a whole
      // additional propagation delay for each successive chunk in a response.
      let pending = 0;
      const resume = () => {
        if (pending < 1024 * 1024 && !target.writableNeedDrain) source.resume();
      };
      const later = (send) => {
        const timer = setTimeout(() => {
          timers.delete(timer);
          if (!target.destroyed) send();
        }, oneWayMs);
        timers.add(timer);
      };
      source.setNoDelay();
      source.on('error', stop);
      source.on('close', stop);
      target.on('drain', resume);
      source.on('data', (bytes) => {
        pending += bytes.length;
        if (pending >= 1024 * 1024) source.pause();
        const started = performance.now();
        later(() => {
          const ms = performance.now() - started;
          direction.n++;
          direction.sum += ms;
          direction.min = Math.min(direction.min, ms);
          direction.max = Math.max(direction.max, ms);
          pending -= bytes.length;
          if (!target.write(bytes)) source.pause();
          else resume();
        });
      });
      source.on('end', () => later(() => target.end()));
    }
    forward(client, service, outgoing);
    forward(service, client, incoming);
  });
  server.listen(0, host);
  await once(server, 'listening');
  const summary = ({ n, sum, min, max }) => ({ n, meanMs: sum / n, minMs: min, maxMs: max });
  return {
    port: server.address().port,
    timings: () => ({ oneWayMs, outgoing: summary(outgoing), incoming: summary(incoming) }),
    async close() {
      const closed = once(server, 'close');
      server.close();
      for (const stop of connections) stop();
      await closed;
    },
  };
}
