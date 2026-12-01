import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { createInterface } from 'node:readline';

/** Start the same API as the packaged development service, on the copied lab database. */
export async function startLabService(directory, origin, port) {
  const child = spawn(process.execPath, ['scripts/serve-account-service.mjs'], {
    env: {
      ...process.env,
      ACCOUNT_SETUP_STATE: directory,
      ACCOUNT_SETUP_ORIGIN: origin,
      ACCOUNT_SETUP_PORT: new URL(origin).port,
      ACCOUNT_SERVICE_PORT: String(port),
      ACCOUNT_NETWORK_SESSIONS: '1',
      ACCOUNT_MEMBERSHIP_CONTINUATION: '1',
    },
    stdio: ['ignore', 'pipe', 'inherit'],
  });
  const lines = createInterface({ input: child.stdout });
  const exited = once(child, 'close');
  const stop = () => child.kill('SIGTERM');
  process.once('exit', stop);
  const close = async () => {
    stop();
    try {
      await exited;
    } finally {
      process.off('exit', stop);
      lines.close();
    }
  };
  const expected = `Account API development: 127.0.0.1:${port} for ${origin}`;
  let timer;
  try {
    await Promise.race([
      new Promise((resolve) =>
        lines.on('line', (line) => {
          if (line === expected) resolve();
        }),
      ),
      exited.then(([code]) => {
        throw Error('Lab service exited before ready: ' + code);
      }),
      new Promise((_, reject) => {
        timer = setTimeout(() => reject(Error('Lab service startup timed out')), 15000);
      }),
    ]);
    return { close, pid: child.pid };
  } catch (error) {
    await close();
    throw error;
  } finally {
    clearTimeout(timer);
  }
}
