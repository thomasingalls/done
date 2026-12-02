// Mounted read-only in the release image. Each request uses the same service and database owners.
import { createInterface } from 'node:readline';
import { PrivateAuthority } from '/app/account-service/authority.ts';
import { AccountCore } from '/app/account-service/core.ts';

const input = createInterface({ input: process.stdin });
const messages = input[Symbol.asyncIterator]();
const config = JSON.parse((await messages.next()).value);
const key = Buffer.from(config.key);
const authority = PrivateAuthority.open('/case/authority.sqlite', config.pin, key);
const core = new AccountCore('/case/account.sqlite', config.policy, {
  membershipContinuation: true,
  sessions: { pin: config.pin, operatorKey: key },
});
const reply = (value) => process.stdout.write(JSON.stringify(value) + '\n');
const peakKiB = () => process.resourceUsage().maxRSS;
try {
  reply({ ready: true });
  for (;;) {
    const next = await messages.next();
    if (next.done) break;
    const request = JSON.parse(next.value);
    const start = performance.now();
    const result = await authority.exchangeHistoryCheckpoint(core, request);
    const ms = performance.now() - start;
    reply({ result, ms, peakKiB: peakKiB() });
  }
  reply({ peakKiB: peakKiB() });
} finally {
  core.close();
  authority.close();
  key.fill(0);
  input.close();
}
