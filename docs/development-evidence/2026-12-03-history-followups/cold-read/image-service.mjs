// Mounted beside the released service. Stdin is private fixture setup and shutdown only.
import { once } from 'node:events';
import { createServer } from 'node:http';
import { createInterface } from 'node:readline';
import { PrivateAuthority } from './account-service/authority.ts';
import { AccountCore } from './account-service/core.ts';
import { createSessionHandler } from './account-service/session-http.ts';
import { createScopedAccountHandler } from './account-service/scoped-http.ts';

const lines = createInterface({ input: process.stdin });
const input = lines[Symbol.asyncIterator]();
const { policy, pin, operatorKey, offset } = JSON.parse((await input.next()).value);
const key = Buffer.from(operatorKey, 'base64');
const owner = PrivateAuthority.open('/case/authority.sqlite', pin, key);
const core = new AccountCore('/case/account.sqlite', policy, {
  membershipContinuation: true,
  now: () => Date.now() - offset,
  sessions: { pin, operatorKey: key },
});
const session = createSessionHandler(core.sessions, policy);
const scoped = createScopedAccountHandler(core, owner, pin);
const pending = [];
const exchange = core.exchangeHistoryCheckpoint;
core.exchangeHistoryCheckpoint = function (...args) {
  const start = performance.now();
  const work = exchange.apply(this, args);
  pending.push(
    work.then((answer) => ({ ms: Math.round(performance.now() - start), accepted: answer.ok })),
  );
  return work;
};
const server = createServer((req, res) =>
  (req.url.startsWith('/account/session/v1/') ? session : scoped)(req, res),
);
try {
  server.listen(3210, '0.0.0.0');
  await once(server, 'listening');
  console.log('ready');
  await input.next();
  const serverTimes = await Promise.all(pending);
  console.log(
    JSON.stringify({
      server: serverTimes,
      rowsAuthenticated: globalThis.coldHistoryRowCount,
      peakKiB: process.resourceUsage().maxRSS,
      node: process.version,
    }),
  );
} finally {
  server.closeAllConnections();
  await new Promise((resolve) => server.close(resolve));
  core.close();
  owner.close();
  key.fill(0);
  lines.close();
}
