import assert from 'node:assert/strict';
import { randomBytes, randomUUID } from 'node:crypto';
import { execFileSync, spawn } from 'node:child_process';
import { once } from 'node:events';
import { chmodSync, mkdtempSync } from 'node:fs';
import { request } from 'node:http';
import { join } from 'node:path';
import { createInterface } from 'node:readline';
import { DatabaseSync } from 'node:sqlite';
import { fileURLToPath } from 'node:url';
import { policy } from '../../../../test/account-core/fixtures.mjs';
import { client } from '../../../../test/account-history/client.mjs';

export async function connectImage({ f, seed, clock, t, image, realNow, counted }) {
  // Accept an existing release digest, never a floating tag or a shell command.
  assert.match(image, /^ghcr\.io\/thomasingalls\/done@sha256:[a-f0-9]{64}$/);
  const dir = mkdtempSync(join(f.authority.dir, 'image-'));
  const a = new DatabaseSync(f.authority.path);
  try {
    a.prepare('VACUUM INTO ?').run(join(dir, 'authority.sqlite'));
    chmodSync(join(dir, 'authority.sqlite'), 0o600);
    seed.prepare('VACUUM INTO ?').run(join(dir, 'account.sqlite'));
    chmodSync(join(dir, 'account.sqlite'), 0o600);
  } finally {
    a.close();
  }
  const name = 'done-cold-read-' + randomUUID();
  const serverScript = fileURLToPath(new URL('./image-service.mjs', import.meta.url));
  const counter = fileURLToPath(new URL('./row-count.mjs', import.meta.url));
  const child = spawn(
    'docker',
    [
      'run',
      '--pull=never',
      '--rm',
      '-i',
      '--name',
      name,
      '--memory',
      '1g',
      '--memory-swap',
      '1g',
      '--publish',
      '127.0.0.1::3210',
      '--user',
      process.getuid() + ':' + process.getgid(),
      '--mount',
      'type=bind,src=' + dir + ',dst=/case',
      '--mount',
      'type=bind,src=' + serverScript + ',dst=/app/cold-read.mjs,readonly',
      ...(counted
        ? ['--mount', 'type=bind,src=' + counter + ',dst=/app/row-count.mjs,readonly']
        : []),
      '--entrypoint',
      'node',
      image,
      ...(counted ? ['--import', '/app/row-count.mjs'] : []),
      '/app/cold-read.mjs',
    ],
    { stdio: ['pipe', 'pipe', 'inherit'] },
  );
  const exit = once(child, 'close');
  const lines = createInterface({ input: child.stdout })[Symbol.asyncIterator]();
  t.after(async () => {
    if (child.exitCode === null && child.signalCode === null) {
      child.stdin.end();
      try {
        execFileSync('docker', ['rm', '-f', name], { stdio: 'ignore' });
      } catch {}
    }
    await exit;
  });
  child.stdin.write(
    JSON.stringify({
      policy,
      pin: f.authority.pin,
      operatorKey: f.authority.key.toString('base64'),
      offset: realNow() - clock(),
    }) + '\n',
  );
  assert.equal((await lines.next()).value, 'ready');
  const mapped = execFileSync('docker', ['port', name, '3210/tcp'], { encoding: 'utf8' }).trim();
  const port = Number(/^127\.0\.0\.1:(\d+)$/.exec(mapped)?.[1]);
  assert.ok(port);
  const origin = f.authority.pin.origin;
  const send = (url, init) =>
    new Promise((resolve, reject) => {
      const req = request(
        {
          host: '127.0.0.1',
          port,
          path: new URL(url, origin).pathname,
          method: 'POST',
          signal: init.signal,
          headers: { ...init.headers, Host: new URL(origin).host, Origin: origin },
        },
        (res) => {
          const chunks = [];
          res.on('data', (v) => chunks.push(v));
          res.on('error', reject);
          res.on('end', () =>
            resolve(
              new Response(Buffer.concat(chunks), { status: res.statusCode, headers: res.headers }),
            ),
          );
        },
      );
      req.on('error', reject);
      req.end(init.body);
    });
  const sessionCall = async (op, body) => {
    const res = await send('/account/session/v1/' + op, {
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
    });
    assert.equal(res.status, 200);
    return res.json();
  };
  const retryKey = randomBytes(32).toString('base64url');
  const begun = await sessionCall('begin', { retryKey, accountId: f.account.result.accountId });
  const issued = await sessionCall('finish', {
    retryKey,
    attemptId: begun.attemptId,
    response: f.account.key.assert(begun),
  });
  assert.equal(issued.stage, 'issued');
  const access = await sessionCall('renew', {
    sessionId: issued.sessionId,
    renewalToken: issued.renewalToken,
  });
  assert.equal(access.stage, 'access');
  globalThis.location = { origin };
  const stop = new AbortController();
  const transport = new client.ScopedTransport(f.authority.pin, stop.signal, send);
  t.after(() => stop.abort());
  const scoped = transport.bind({
    login: {
      networkSignal: stop.signal,
      getSnapshot: () => 'remembered',
      authorization: async () => ({
        token: access.accessToken,
        accountId: access.accountId,
        sessionId: issued.sessionId,
      }),
      rejectAccess: () => assert.fail('real login refused'),
    },
    scope: { kind: 'workspace', workspaceId: f.workspace, credentialId: f.credential },
    sign: f.signer,
  });
  return {
    read: client.createHistoryTransport(f.membership, scoped, stop.signal),
    async result() {
      child.stdin.end('done\n');
      const stats = JSON.parse((await lines.next()).value);
      assert.equal((await exit)[0], 0);
      return { ...stats, image, limitMiB: 1024 };
    },
  };
}
