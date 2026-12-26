// Can the held set be computed from the evidence, without being told the answer?
// Random signed-order histories. A twin run gives the local edit its own writer. No peer saw
// that edit, so every peer update is byte-identical in both runs and any visible difference
// after admission is damage caused by the shared identifier.
import assert from 'node:assert/strict';
import { weigh } from './weigh.mjs';
import { lib, idsOf } from './lib.mjs';

const { Y, hasPendingUpdates } = lib;
const seeds = Number(process.env.SEEDS ?? 4000);
const random = (seed) => () => {
  seed = (seed + 0x6d2b79f5) | 0;
  let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
  t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
};

// `identical` makes both devices type the same text at the same place, byte for byte.
function history(seed, identical = false) {
  const next = random(seed),
    pick = (n) => Math.floor(next() * n);
  // Unique content keeps two independent creations distinguishable. Identical ones are not.
  let glyph = 0x4e00;
  const letters = (n) => Array.from({ length: n }, () => String.fromCharCode(glyph++)).join('');
  let cards = 0;
  const base = new Y.Doc({ gc: false });
  base.clientID = 1;
  base.getText('master').insert(0, 'abcdef');
  const start = Y.encodeStateAsUpdate(base);
  const open = (writer, frames) => {
    const doc = new Y.Doc({ gc: false });
    for (const f of [start, ...frames]) Y.applyUpdate(doc, f);
    doc.clientID = writer;
    return doc;
  };
  const texts = (doc) => [
    doc.getText('master'),
    ...[...doc.getMap('cards').values()].map((c) => c.get('text')).filter(Boolean),
  ];
  const change = (doc, kind) => {
    const all = texts(doc),
      text = all[pick(all.length)],
      at = pick(text.length + 1);
    if (kind === 'card') {
      const card = new Y.Map();
      card.set('text', new Y.Text());
      doc.getMap('cards').set('card' + cards++, card);
    } else if (kind === 'title') {
      const map = [...doc.getMap('cards').values()];
      if (map.length) map[pick(map.length)].set('title', letters(1));
      else text.insert(at, letters(1));
    } else if (kind === 'delete' && text.length) text.delete(Math.min(at, text.length - 1), 1);
    else text.insert(at, letters(1 + pick(3)));
  };
  const edit = (doc, op) => {
    const out = [];
    const note = (b) => out.push(b.slice());
    doc.on('update', note);
    doc.transact(op);
    doc.off('update', note);
    return out;
  };
  const kinds = ['insert', 'insert', 'delete', 'card', 'title'];
  const ledger = [];
  const peers = [100, 101, 102].map((writer) => ({ writer, doc: open(writer, []), read: 0, n: 0 }));
  const catchUp = (peer, to) => {
    for (; peer.read < to; peer.read++)
      if (ledger[peer.read].publisher !== peer.writer)
        Y.applyUpdate(peer.doc, ledger[peer.read].updates[0]);
  };
  const publish = (peer, kind) => {
    const updates = edit(peer.doc, () => change(peer.doc, kind));
    if (updates.length) ledger.push({ publisher: peer.writer, position: ++peer.n, updates });
  };
  const run = (n) => {
    for (let i = 0; i < n; i++) {
      const peer = peers[pick(peers.length)];
      catchUp(peer, peer.read + pick(ledger.length - peer.read + 1));
      publish(peer, kinds[pick(kinds.length)]);
    }
  };
  run(pick(4));
  // The receiver stops reading here, then types. Another device starts writer 73 as well.
  const known = ledger.length;
  const both = pick(2) && !identical ? 'card' : 'insert';
  const author = peers[0];
  const length = 1 + pick(3);
  catchUp(author, ledger.length);
  author.doc.clientID = 73;
  let same;
  if (identical) {
    same = { at: pick(author.doc.getText('master').length + 1), text: letters(length) };
    const updates = edit(author.doc, () => author.doc.getText('master').insert(same.at, same.text));
    ledger.push({ publisher: author.writer, position: ++author.n, updates });
  }
  for (let i = identical ? 1 : 0; i < length; i++)
    publish(author, i ? kinds[pick(kinds.length)] : both);
  author.doc.clientID = author.writer;
  if (pick(4)) catchUp(peers[1], ledger.length);
  run(4 + pick(8));
  const held = ledger.slice(0, known).flatMap((e) => e.updates);
  const branch = next();
  const local = (writer) => {
    // Repeat the same local choices for the twin.
    const save = { glyph, cards };
    const again = random(Math.floor(branch * 2 ** 31));
    const doc = open(writer, held);
    const at = Math.floor(again() * (doc.getText('master').length + 1));
    const kept = edit(doc, () => {
      if (same) doc.getText('master').insert(same.at, same.text);
      else if (both === 'card' && again() < 0.7) {
        const card = new Y.Map();
        const text = new Y.Text();
        text.insert(0, 'LOCAL');
        card.set('text', text);
        doc.getMap('cards').set('local', card);
      } else doc.getText('master').insert(at, 'XYZ'.slice(0, 1 + Math.floor(again() * 3)));
    });
    doc.clientID = 104;
    if (same && writer === 73) assert.deepEqual(kept[0], ledger[known].updates[0]);
    kept.push(...edit(doc, () => doc.getText('master').insert(at, '!')));
    ({ glyph, cards } = save);
    return { doc, kept: [start, ...held, ...kept], own: kept };
  };
  return { local, incoming: ledger.slice(known), start, same };
}
const view = (doc) =>
  JSON.stringify([doc.getText('master').toString(), doc.getMap('cards').toJSON()]);

function check(seed, { omit, all, blind, publisher, identical, hidden } = {}) {
  const { local, incoming, same } = history(seed, identical);
  const real = local(73),
    twin = local(74);
  assert.equal(view(real.doc), view(twin.doc));
  // `blind` weighs the evidence without the disputed creation, as if a read had missed it.
  const evidence = blind
    ? incoming.filter(
        ({ updates }) => !lib.decode(updates[0]).structs.some((s) => s.id.client === 73),
      )
    : incoming;
  // In these histories the local edit was never offered, which the device knows.
  const unoffered = new Set(real.own.flatMap((b) => [...idsOf(b)]));
  const verdict = weigh(lib, real.kept, evidence, {
    omit,
    ...(hidden ? { hidden: unoffered } : {}),
  });
  // `publisher` stops only a stream that itself makes a contradictory claim, as decided on
  // November 30. Healthy streams continue.
  const stopped = new Map();
  if (publisher)
    for (const { publisher: id, position, updates } of incoming)
      if (
        !stopped.has(id) &&
        lib.decode(updates[0]).structs.some((s) =>
          verdict.disputed.some((d) => {
            const [client, clock] = d.split(':').map(Number);
            return s.id.client === client && s.id.clock <= clock && clock < s.id.clock + s.length;
          }),
        )
      )
        stopped.set(id, position);
  const allowed = incoming.filter((e) =>
    publisher
      ? e.position < (stopped.get(e.publisher) ?? Infinity)
      : all || e.position <= (verdict.ceilings[e.publisher] ?? 0),
  );
  for (const { updates } of allowed)
    for (const b of updates) {
      Y.applyUpdate(real.doc, b);
      Y.applyUpdate(twin.doc, b);
    }
  const pending = hasPendingUpdates(real.doc) || hasPendingUpdates(twin.doc);
  return {
    damaged: view(real.doc) !== view(twin.doc),
    pending,
    // The twin still shows what this person typed and this copy shows none or only part of it.
    lost:
      !!same &&
      [...same.text].some(
        (c) =>
          twin.doc.getText('master').toString().includes(c) &&
          !real.doc.getText('master').toString().includes(c),
      ),
    admitted: allowed.length,
    offered: incoming.length,
    disputed: verdict.disputed.length,
    reasons: verdict.held.map((h) => h.reason),
  };
}
function sweep(options) {
  const total = {
    damaged: 0,
    lost: 0,
    pending: 0,
    either: 0,
    admitted: 0,
    offered: 0,
    undisputed: 0,
  };
  const reasons = {};
  for (let seed = 1; seed <= seeds; seed++) {
    const r = check(seed, options);
    total.damaged += Number(r.damaged);
    total.pending += Number(r.pending);
    total.lost += Number(r.lost);
    total.either += Number(r.damaged || r.pending);
    total.admitted += r.admitted;
    total.offered += r.offered;
    total.undisputed += Number(!r.disputed);
    for (const k of r.reasons) reasons[k] = (reasons[k] ?? 0) + 1;
  }
  return { ...total, reasons };
}
// A faulty device re-claims text that every device started from. Healthy streams are compared
// with a run in which that device never wrote. Nothing local collides here.
function forged(seed, rule) {
  const { local, incoming, start } = history(seed);
  const { kept } = local(74);
  const other = new Y.Doc({ gc: false });
  other.clientID = 1;
  other.getText('master').insert(0, 'forged');
  const claim = Y.encodeStateAsUpdate(other);
  const all = [{ publisher: 999, position: 1, updates: [claim] }, ...incoming];
  const settled = idsOf(start);
  const { ceilings } = weigh(lib, kept, all, rule === 'settled' ? { settled } : {});
  const doc = new Y.Doc({ gc: false }),
    clean = new Y.Doc({ gc: false });
  for (const b of kept) for (const d of [doc, clean]) Y.applyUpdate(d, b);
  const allowed = all.filter((e) => e.position <= ceilings[e.publisher]);
  for (const { updates } of allowed) Y.applyUpdate(doc, updates[0]);
  for (const { publisher, updates } of allowed)
    if (publisher !== 999) Y.applyUpdate(clean, updates[0]);
  assert(!allowed.some((e) => e.publisher === 999));
  return {
    damaged: view(doc) !== view(clean),
    pending: hasPendingUpdates(doc),
    admitted: allowed.length,
    offered: incoming.length,
  };
}
const show = (name, r) =>
  console.log(
    name.padEnd(24),
    'damaged',
    String(r.damaged).padStart(5),
    'pending',
    String(r.pending).padStart(5),
    'admitted',
    r.admitted + '/' + r.offered,
  );
console.log('Histories', seeds);
const everything = sweep({ all: true });
show('no hold', everything);
assert(everything.damaged > 0);
const single = sweep({ publisher: true });
show('stop its publisher only', single);
assert(single.damaged > 0);
const scoped = sweep({});
show('computed hold', scoped);
console.log('held because', scoped.reasons, 'histories without a dispute', scoped.undisputed);
assert.equal(scoped.damaged, 0);
assert.equal(scoped.pending, 0);
assert(scoped.admitted > 0);
for (const omit of ['delete', 'origin', 'right', 'parent', 'continuation', 'supply']) {
  const r = sweep({ omit });
  show('without ' + omit, r);
  assert(r.either > 0, omit + ' made no difference');
}
const blind = sweep({ blind: true });
show('evidence misses A', blind);
assert(blind.damaged > 0);
for (const rule of ['symmetric', 'settled']) {
  const total = { damaged: 0, pending: 0, admitted: 0, offered: 0 };
  for (let seed = 1; seed <= seeds; seed++) {
    const r = forged(seed, rule);
    for (const k of Object.keys(total)) total[k] += Number(r[k]);
  }
  show('forged base, ' + rule, total);
  assert.equal(total.damaged + total.pending, 0);
  if (rule === 'settled') assert.equal(total.admitted, total.offered);
  else assert(total.admitted < total.offered);
}
// Both devices type exactly the same text at the same identifier. Content alone cannot show it.
const alike = sweep({ identical: true });
console.log(
  'identical text, compared by content: typed text lost',
  alike.lost,
  'disputes',
  seeds - alike.undisputed,
);
assert(alike.lost > 0);
assert.equal(alike.undisputed, seeds);
const never = sweep({ identical: true, hidden: true });
console.log(
  'identical text, never offered: typed text lost',
  never.lost,
  'damaged',
  never.damaged,
  'admitted',
  never.admitted + '/' + never.offered,
);
assert.equal(never.lost + never.damaged + never.pending, 0);
