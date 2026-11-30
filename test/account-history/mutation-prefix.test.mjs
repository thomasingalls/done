import test from 'node:test';
import assert from 'node:assert/strict';
import { DatabaseSync } from 'node:sqlite';
import { setup } from './service-fixture.mjs';

test('a repeated mutation verifies unchanged rows once per owner, authenticates new rows, and observes an altered old row', async (t) => {
  const f = await setup(t);
  let head;
  for (let i = 1; i <= 80; i++) head = await f.upload(i, 'seed');
  const checkpoint = await f.create(null, [head]);
  const request = await f.makeRequest('publish', checkpoint);
  const original = crypto.subtle.verify.bind(crypto.subtle);
  let calls = 0;
  t.mock.method(crypto.subtle, 'verify', (...args) => {
    calls++;
    return original(...args);
  });
  const signatures = async () => {
    calls = 0;
    assert.equal((await f.exchange(request)).ok, true);
    return calls;
  };
  const cold = await signatures(),
    warm = await signatures();
  assert.ok(cold >= 80 * 3);
  assert.ok(warm < cold / 3, 'a repeated mutation reuses complete prefix verification');
  await f.upload(81, 'suffix');
  const extended = await signatures();
  assert.ok(extended >= warm + 3 && extended < cold / 3, 'verify the appended row independently');
  t.diagnostic(JSON.stringify({ cold, warm, extended }));
  f.f.restart();
  assert.ok((await signatures()) >= cold, 'a new core checks the complete ledger again');
  const db = new DatabaseSync(f.f.path);
  try {
    db.exec("UPDATE delivery_decisions SET response=X'00' WHERE ordinal=30");
  } finally {
    db.close();
  }
  assert.deepEqual(await f.exchange(request), { ok: false, refusal: 'ledger-integrity' });
});

test('a change in verified membership requires a fresh census of the old rows', async (t) => {
  const f = await setup(t);
  let head;
  for (let i = 1; i <= 40; i++) head = await f.upload(i, 'first epoch');
  const checkpoint = await f.create(null, [head]);
  const publish = () => f.makeRequest('publish', checkpoint).then((r) => f.exchange(r));
  assert.equal((await publish()).ok, true);
  await f.advance();
  const original = crypto.subtle.verify.bind(crypto.subtle);
  let calls = 0;
  t.mock.method(crypto.subtle, 'verify', (...args) => {
    calls++;
    return original(...args);
  });
  assert.equal((await publish()).ok, true);
  assert.ok(calls >= 40 * 3, 'old signature decisions do not cross the authority change');
  calls = 0;
  assert.equal((await publish()).ok, true);
  assert.ok(calls < 40 * 3, 'the new verified context can be reused');
});
