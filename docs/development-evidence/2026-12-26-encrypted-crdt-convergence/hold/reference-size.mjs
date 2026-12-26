// How large would it be for an upload to say what its author had read? Generated typing by
// three devices. Sizes only. This proposes no format.
import { lib } from './lib.mjs';
const { Y } = lib;
const varint = (n) => (n < 128 ? 1 : n < 16384 ? 2 : n < 2097152 ? 3 : 4);
function run(editsPerUpload, uploads = 4096) {
  let seed = 11;
  const pick = (n) => (seed = (seed * 48271) % 2147483647) % n;
  const base = new Y.Doc({ gc: false });
  base.clientID = 1;
  base.getText('master').insert(0, 'Generated starting text for three devices.');
  const start = Y.encodeStateAsUpdate(base);
  const devices = [0, 1, 2].map((i) => {
    const doc = new Y.Doc({ gc: false });
    Y.applyUpdate(doc, start);
    doc.clientID = 100 + i;
    return { doc, sent: 0, read: [0, 0, 0], told: [0, 0, 0] };
  });
  const streams = [[], [], []],
    creator = new Map(); // writer:clock to the upload that carried it
  const sizes = { update: [], read: [], creations: [], names: [] };
  for (let n = 0; n < uploads; n++) {
    const me = pick(3),
      d = devices[me];
    // Usually catch up with the others first, as a connected device does.
    if (pick(4))
      for (const other of [0, 1, 2])
        while (other !== me && d.read[other] < streams[other].length)
          Y.applyUpdate(d.doc, streams[other][d.read[other]++]);
    const out = [];
    const note = (u) => out.push(u);
    d.doc.on('update', note);
    let at = pick(d.doc.getText('master').length);
    for (let e = 0; e < editsPerUpload; e++) {
      const text = d.doc.getText('master');
      at = Math.min(at, text.length - 1);
      if (pick(10) === 0) text.delete(at, 1);
      else text.insert(at++, 'letters '[e % 8]);
    }
    d.doc.off('update', note);
    const update = Y.mergeUpdates(out),
      { structs, ds } = Y.decodeUpdate(update);
    const position = ++d.sent,
      named = new Set();
    const name = (id) => {
      const by = creator.get(id);
      if (by && !by.startsWith(me + ':')) named.add(by);
    };
    for (const s of structs) {
      for (const id of [s.origin, s.rightOrigin, s.parent])
        if (id instanceof Y.ID) name(id.client + ':' + id.clock);
      for (let i = 0; i < s.length; i++)
        creator.set(s.id.client + ':' + (s.id.clock + i), me + ':' + position);
    }
    for (const [client, ranges] of ds.clients)
      for (const r of ranges) for (let i = 0; i < r.len; i++) name(client + ':' + (r.clock + i));
    streams[me].push(update);
    // Which streams moved since this device's last upload, and how far.
    let read = 1;
    for (const other of [0, 1, 2])
      if (d.read[other] !== d.told[other]) read += 1 + varint(d.read[other]);
    d.told = [...d.read];
    sizes.update.push(update.length);
    sizes.read.push(read);
    sizes.names.push(named.size);
    sizes.creations.push(
      1 + [...named].reduce((sum, by) => sum + 1 + varint(Number(by.split(':')[1])), 0),
    );
  }
  return sizes;
}
const mean = (a) => a.reduce((x, y) => x + y, 0) / a.length;
const row = (a, digits = 1) =>
  mean(a).toFixed(digits).padStart(6) + ' mean ' + String(Math.max(...a)).padStart(4) + ' most';
for (const edits of [1, 8]) {
  const s = run(edits);
  console.log(edits, edits === 1 ? 'edit per upload' : 'edits per upload');
  console.log('  the edit itself, bytes            ', row(s.update));
  console.log('  other uploads it refers to, count ', row(s.names));
  console.log('  naming each of those, bytes       ', row(s.creations));
  console.log('  naming how far it had read, bytes ', row(s.read));
}
