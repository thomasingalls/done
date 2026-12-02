// Same binary range receipt construction as the signed phase 567 ledger fixture.
import { sign } from 'node:crypto';
import { hash } from '../account-decisions/oracle.mjs';
import { referenceBytes } from '../inbound-page/fixtures';

const json = (o) => new Uint8Array(Buffer.from(JSON.stringify(o)));
const hex = (b) => Buffer.from(b).toString('hex');
const text = new TextDecoder();
export async function appendGroup(m) {
  const rows = m.rows,
    ctx = m.ctx;
  ctx.inbound.inboundReceiptVersion = 1;
  const existing = ctx.inbound.reader.id,
    peer = m.f.context.candidate.id;
  const signed = (v, key) => json([...v, sign(null, json(v), key).toString('hex')]);
  /** Eight peer positions through the fixture's own signing, received as one binary receipt. */

  const entries = [];
  let first, last;
  for (let i = 0; i < 8; i++) {
    const e = await m.appendPeer();
    const legacy = JSON.parse(text.decode(e.record));
    first ??= legacy;
    last = legacy;
    entries.push(e);
  }
  rows.splice(rows.length - 16);
  const firstPosition = first[8],
    lastPosition = last[8],
    base = ctx.inbound;
  const request = signed(
    [
      'done/private-read/v2',
      2,
      base.service.id,
      base.service.origin,
      ctx.route.workspace,
      existing,
      peer,
      base.authority.lineage,
      base.authority.head,
      ctx.route.epoch,
      firstPosition - 1,
      8,
      '96'.repeat(32),
      30000,
    ],
    m.f.keys.existing,
  );
  const page = signed(
    [
      'done/private-read-page/v2',
      2,
      hash(request),
      lastPosition,
      lastPosition,
      entries.map((e) => [hex(e.envelope), hex(e.proof)]),
    ],
    m.f.f.keys.acceptance,
  );
  for (const e of entries)
    rows.push({ seq: rows.length + 1, gen: 1, kind: 'update', bytes: e.update });
  rows.push({
    seq: rows.length + 1,
    gen: 1,
    kind: 'heads',
    bytes: referenceBytes({
      baseline: base.baseline.id,
      lineage: base.authority.lineage,
      head: base.authority.head,
      reader: existing,
      publisher: peer,
      firstPosition,
      previous: first[9],
      lastLink: last[10],
      firstEntry: 0,
      entryCount: 8,
      request,
      page,
    }),
  });
}
