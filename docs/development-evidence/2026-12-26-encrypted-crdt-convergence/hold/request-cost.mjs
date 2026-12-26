// What does each way of gathering evidence cost per delivery? Real in-process service, three
// certified devices, one deep stream. No network time is included.
import test from 'node:test';
import assert from 'node:assert/strict';
import { devices } from '../../../../test/account-history/devices-fixture.mjs';
import { signed } from '../../../../test/account-ceremony/exchange-oracle.mjs';
import {
  encodeInboundRequest,
  inboundRequestMessage,
  decodeInboundPage,
} from '../../../../account-protocol/inboundTransport.ts';
import {
  encodeInboundBatch,
  decodeInboundBatchPages,
} from '../../../../account-protocol/inboundBatch.ts';
import { readInboundBatch } from '../../../../account-service/inboundBatch.ts';
import {
  historyExchangeMessage,
  verifyHistoryCheckpointPage,
} from '../../../../account-protocol/historyExchange.ts';

const median = (a) => a.toSorted((x, y) => x - y)[Math.floor(a.length / 2)];
const worst = (a) => Math.max(...a);
const kb = (n) => (n / 1024).toFixed(1).padStart(5) + ' KiB';
test('cost of evidence', { timeout: 110000 }, async (t) => {
  const f = await devices(t, 3);
  const { x, p, roles, upload } = f;
  const [a, b, reader] = roles;
  let nonce = 0,
    answered;
  const accepted = (id) => f.positions().find((r) => r.credentialId === id).position;
  const at = new Map(roles.map((r) => [r.id, 0]));
  const fresh = () => (++nonce).toString(16).padStart(64, '0');
  const read = (publisher, after = at.get(publisher), limit = 1) => {
    const r = {
      serviceId: p.pin.serviceId,
      origin: p.pin.origin,
      workspace: p.workspaceId,
      reader: reader.id,
      publisher,
      lineage: p.lineageId,
      head: p.head,
      epoch: p.epoch,
      after,
      limit,
      nonce: fresh(),
      expires: Date.now() + 30000,
      signature: '00'.repeat(64),
    };
    r.signature = signed(reader.key, inboundRequestMessage(r));
    return encodeInboundRequest(r);
  };
  const ways = {
    // Today: the hinted stream.
    'hinted stream only': async () => {
      const request = read(a.id);
      const reply = await x.authority.owner.readInbound(x.f.core, request);
      assert.equal(reply.kind, 'decision', reply.reason);
      return [request.length, reply.bytes.length, [reply.bytes]];
    },
    'signed catalog reply': async () => {
      const r = {
        v: 1,
        kind: 'history-checkpoint-request',
        workspaceId: p.workspaceId,
        lineageId: p.lineageId,
        epoch: p.epoch,
        head: p.head,
        credentialId: reader.id,
        nonce: fresh(),
        expiresAt: 31000,
        action: 'read',
        payload: 'catalog',
        signature: '00'.repeat(64),
      };
      r.signature = signed(reader.key, await historyExchangeMessage(r));
      const reply = await x.authority.owner.exchangeHistoryCheckpoint(x.f.core, r);
      assert.equal(reply.ok, true, reply.refusal);
      return [JSON.stringify(r).length, JSON.stringify(reply.page).length, reply.page, r];
    },
    // The service answers a batch strictly in order. Ask for the hinted stream first.
    'one batch, hinted first': async () => {
      const batch = encodeInboundBatch([a, b, reader].map((s) => read(s.id)));
      const size = batch.length;
      const reply = await readInboundBatch(batch, (request, reuse) =>
        x.authority.owner.readInbound(x.f.core, request, undefined, reuse),
      );
      assert.equal(reply.kind, 'decision', reply.reason);
      const pages = decodeInboundBatchPages(reply.bytes);
      // Each signed page names its stream's accepted position when it was answered.
      assert.deepEqual(
        pages.map((page) => decodeInboundPage(page).through),
        [a, b, reader].slice(0, pages.length).map((s) => accepted(s.id)),
      );
      answered = pages.length;
      return [size, reply.bytes.length, pages];
    },
  };
  for (const depth of (process.env.DEPTHS ?? '512,8192').split(',').map(Number)) {
    await upload(depth - accepted(a.id), a);
    if (!accepted(b.id)) await upload(8, b);
    for (const role of roles) at.set(role.id, accepted(role.id));
    for (const run of Object.values(ways)) await run(); // Warm whatever the service keeps.
    const seen = Object.fromEntries(Object.keys(ways).map((k) => [k, { ms: [], up: 0, down: 0 }]));
    const checked = [];
    // Every measurement follows a new upload, as a hint would.
    for (let i = 0; i < 12; i++)
      for (const [name, run] of Object.entries(ways)) {
        await upload(1, a);
        const start = performance.now();
        const [up, down, page, request] = await run();
        seen[name].ms.push(performance.now() - start);
        if (name.startsWith('one batch')) assert.equal(answered, 3);
        Object.assign(seen[name], { up, down });
        if (request) {
          const began = performance.now();
          await verifyHistoryCheckpointPage(page, request, p.pin);
          checked.push(performance.now() - began);
        }
        at.set(a.id, accepted(a.id));
      }
    for (const [name, s] of Object.entries(seen))
      console.log(
        String(depth).padStart(5),
        name.padEnd(24),
        median(s.ms).toFixed(1).padStart(6) + ' ms',
        'worst',
        worst(s.ms).toFixed(1).padStart(6) + ' ms',
        'sent',
        kb(s.up),
        'received',
        kb(s.down),
      );
    console.log('      device checks the catalog reply in', median(checked).toFixed(1), 'ms');
    // A device that was away, with one busy stream. Under the rule every OTHER stream has to be read
    // before the first page is shown, not the rest of this one (phase 886).
    const missed = Math.min(1024, depth / 2),
      end = accepted(a.id);
    let from = end - missed,
      requests = 0,
      bytes = 0,
      first;
    const away = performance.now();
    while (from < end) {
      const parts = [0, 8, 16, 24].filter((n) => from + n < end);
      const reply = await readInboundBatch(
        encodeInboundBatch(parts.map((n) => read(a.id, from + n, 8))),
        (request, reuse) => x.authority.owner.readInbound(x.f.core, request, undefined, reuse),
      );
      assert.equal(reply.kind, 'decision', reply.reason);
      const pages = decodeInboundBatchPages(reply.bytes).map(decodeInboundPage);
      from = pages.at(-1).next;
      requests++;
      bytes += reply.bytes.length;
      first ??= performance.now() - away;
    }
    console.log(
      `      ${missed} uploads after being away: ${requests} requests,`,
      (performance.now() - away).toFixed(0) + ' ms of service time,',
      'the first after ' + first.toFixed(0) + ' ms,',
      kb(bytes),
    );
    // The first request after the service restarts verifies whole ledgers again.
    const cold = [];
    for (const [name, run] of Object.entries(ways)) {
      x.f.restart();
      x.authority.restart();
      const start = performance.now();
      await run();
      const ms = (performance.now() - start).toFixed(0) + ' ms';
      cold.push(
        name + ' ' + ms + (name.startsWith('one batch') ? `, ${answered} of 3 answered` : ''),
      );
    }
    console.log('      after a service restart:', cold.join('. '));
  }
});
