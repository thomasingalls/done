// Test entry point mounted in the candidate image. Only the generated seed is mounted, read-only.
import { cpSync } from 'node:fs';
import { startDevelopmentAccountServer } from '/app/account-service/development-server.ts';
import { startAccountGateway } from '/app/scripts/lib/account-gateway.mjs';
const directory = '/tmp/rc-account';
const origin = 'http://localhost:54611';
cpSync('/seed', directory, { recursive: true });
const backend = await startDevelopmentAccountServer({
  directory,
  policy: { rpId: 'localhost', origin },
  port: 54624,
  networkSessions: true,
  membershipContinuation: true,
});
const gateway = await startAccountGateway({
  address: '0.0.0.0',
  origin,
  port: 54611,
  servicePort: backend.port,
  packaged: '/app/dist',
  health: true,
});
process.once('SIGTERM', async () => {
  await gateway.close();
  await backend.close();
});
