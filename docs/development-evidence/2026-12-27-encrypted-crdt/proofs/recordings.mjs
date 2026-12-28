// Replays recordings of real editing, and says who typed and who deleted each letter, in which edit and in which sitting.
import { hash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { gunzipSync } from 'node:zlib';
import { Source, between, compare } from '../places/places.mjs';
import { runName } from './proofs.mjs';

/** When somebody's next sitting begins, and their next edit, by what a recording knows. */
const BY = {
  time: (now, who, pause) => [now - who.last > pause, now - who.began >= 1],
  commit: () => [true, true],
  // No times are in it. People type about five letters a second.
  count: (now, who) => [who.steps % 1000 === 0, who.steps % 5 === 0],
};
export const RECORDINGS = [
  { file: 'seq-json-crdt-blog-post', name: 'A blog post', by: 'time' },
  { file: 'seq-json-crdt-patch', name: 'A specification', by: 'time' },
  { file: 'seq-rustcode', name: 'Code', by: 'time' },
  { file: 'seq-seph-blog1', name: 'Another blog post', by: 'time' },
  { file: 'seq-sveltecomponent', name: 'More code', by: 'time' },
  { file: 'con-clownschool', name: 'Two people, live', by: 'time' },
  { file: 'con-friendsforever', name: 'Two people, live, with delay', by: 'count' },
  { file: 'con-A2', name: 'Commits by 375 people', by: 'commit' },
  { file: 'con-A1', name: 'Commits by 204 people', by: 'commit' },
];
export const load = (folder, { file }) => JSON.parse(gunzipSync(readFileSync(join(folder, file + '.json.gz'))));

/** A sitting ends after a pause of so many seconds, and after so many edits even without one. */
export function replay(recording, by, pause = 300, most = Infinity) {
  const { txns } = recording, people = [], sittings = [], edits = [], did = [];
  // Every letter ever typed, in order, each knowing the next. `here` and `gone` say how it stands in the version being looked at.
  const start = { here: true };
  let doc = [], version = [];
  const turn = (i, on) => {
    for (const x of did[i].typed) x.here = on;
    for (const x of did[i].erased) x.gone += on ? 1 : -1;
  };
  const moveTo = (target) => {
    // Walk back from both versions, newest first, and turn what only one of them contains.
    const side = new Map(), off = [], on = [], add = (i, bits) => side.set(i, side.get(i) | bits);
    version.forEach((i) => add(i, 1)), target.forEach((i) => add(i, 2));
    while ([...side.values()].some((bits) => bits !== 3)) {
      const i = Math.max(...side.keys()), bits = side.get(i);
      side.delete(i);
      if (bits !== 3) (bits === 1 ? off : on).push(i);
      txns[i].parents.forEach((p) => add(p, bits));
    }
    if (!off.length && !on.length) return;
    off.forEach((i) => turn(i, false)), on.reverse().forEach((i) => turn(i, true));
    doc = [];
    for (let x = start.next; x; x = x.next) if (x.here && !x.gone) doc.push(x);
  };
  txns.forEach(({ time, patches, agent = 0, parents }, i) => {
    if (parents) moveTo(parents);
    const now = Date.parse(time) / 1000, who = (people[agent] ??= { steps: 0, edits: 0, sittings: 0 });
    const [rested, paused] = BY[by](now, who, pause);
    if (!who.steps || rested || (paused && who.sitting.edits.length === most)) {
      who.sitting = { author: agent, number: ++who.sittings, edits: [] };
      // Not drawn at random here, so that every run gives the same table.
      who.sitting.nonce = hash('sha256', `${agent}/${who.sittings}`, 'buffer').subarray(0, 16);
      (who.source = new Source()), (who.edit = null), sittings.push(who.sitting);
    }
    if (!who.edit || paused) {
      // Where a recording has no times, one that takes as many bytes stands in.
      who.edit = { sitting: who.sitting, number: ++who.edits, time: now || 1.7e9, typed: [], erased: [] };
      who.sitting.edits.push(who.edit), edits.push(who.edit), (who.began = now);
    }
    who.last = now, who.steps++;
    const freshName = () => runName(who.sitting.nonce, who.source.runs);
    const step = (did[i] = { typed: [], erased: [] });
    for (const [pos, gone, text] of patches) {
      let above = doc[pos - 1] ?? start;
      const fresh = [];
      for (const ch of text) {
        let below = above.next;
        while (below && !below.here) below = below.next;
        const x = Object.assign(between(above === start ? null : above, below ?? null, who.source, freshName), { ch, edit: who.edit, by: [], here: true, gone: 0 });
        x.run.sitting = who.sitting;
        // Others may have typed here unseen.
        while (above.next && !above.next.here && compare(above.next, x) < 0) above = above.next;
        x.next = above.next, above.next = x;
        fresh.push((above = x));
      }
      const out = doc.slice(pos, pos + gone);
      if (fresh.length < 50_000) doc.splice(pos, gone, ...fresh);
      else doc = doc.slice(0, pos).concat(fresh, doc.slice(pos + gone));
      for (const x of out) x.gone++, x.by.push(who.edit), who.edit.erased.push(x), step.erased.push(x);
      for (const x of fresh) who.edit.typed.push(x), step.typed.push(x);
    }
    version = [i];
  });
  if (txns[0].parents) moveTo(txns.flatMap((t, i) => (t.numChildren ? [] : [i])));
  return { doc, sittings, edits, people: people.length, right: doc.map((x) => x.ch).join('') === recording.endContent };
}
