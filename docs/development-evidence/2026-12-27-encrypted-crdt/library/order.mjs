// Where things stand. ../places/README.md says how a place that never changes keeps everybody's order the same.
// Each edit is a run of its own. Its first item hangs above or below one that was there, and each other item below the one before it. The run has the
// name of its edit, so nobody can say afterwards that it hangs elsewhere, or put two letters in one place.

/** What an item stands in: whatever it needs. That is a note for a letter, and nothing for a note. */
export const box = (act) => act.needs.join(' ');

/** Every item in a part whose place is known, in order. An item stands behind all that it needs, and before what comes after the last of those. It is
    left out if it hangs, directly or through others, from something that is not here, or that stands in another part or another box. */
export function inOrder(acts) {
  const items = new Map(acts.map((a) => [a.name, a])), hanging = new Map(), waiting = new Map(), missing = new Map(), starts = [];
  const add = (map, key, act) => (map.has(key) ? map.get(key).push(act) : map.set(key, [act]));
  for (const act of acts.filter((a) => a.number === 0).sort((a, b) => (a.edit < b.edit ? -1 : 1))) {
    const needs = new Set(act.needs.filter((n) => items.has(n)));
    if (act.place) add(hanging, act.place.join(' '), act);
    else if (!needs.size) starts.push(act);
    else for (const n of missing.set(act, needs.size) && needs) add(waiting, n, act);
  }
  const beside = (act, side) => (hanging.get(`${act.name} ${side}`) ?? []).filter((a) => box(a) === box(act));
  // What is still to come, the nearest last. An act stands for the rest of its run and all that hangs there, and { put } for the item alone.
  const out = [], todo = [], next = (...lists) => { for (const x of lists.flat().reverse()) todo.push(x); };
  // What stands in something that is no item of this part comes after the rest.
  next(starts.sort((a, b) => (box(a) < box(b) ? -1 : box(a) > box(b) ? 1 : 0)));
  while (todo.length) {
    const act = todo.pop();
    if (act.put) {
      out.push(act.put);
      next((waiting.get(act.put.name) ?? []).filter((a) => missing.set(a, missing.get(a) - 1).get(a) === 0));
      continue;
    }
    // Of what hangs below, the smaller name comes first, and the rest of this run has the name of the run. Above it is the other way round.
    const below = beside(act, 'below'), more = items.get(`${act.edit}/${act.number + 1}`);
    next(beside(act, 'above').toReversed(), { put: act }, below.filter((a) => a.edit < act.edit), more ?? [], below.filter((a) => a.edit > act.edit));
  }
  return out;
}
/** Does `item` hang from `other`, directly or through others? Then whatever hangs below `other` from now on cannot stand between them. */
function hangsFrom(item, other, acts) {
  for (let a = item; a; a = a.place && acts.get(a.place[0])) if (a.edit === other.edit) return a.number >= other.number;
  return false;
}
/** The place for something new directly behind `item`, or at the start if there is none. `list` is all that ever counted in that box, in order, also
    what was deleted. So what replaces a deleted letter stands where that stood, before anything that others have typed behind it meanwhile. */
export function placeBehind(item, list, acts) {
  const next = list[item ? list.indexOf(item) + 1 : 0];
  if (next && (!item || hangsFrom(next, item, acts))) return [next.name, 'above'];
  return item ? [item.name, 'below'] : null;
}
