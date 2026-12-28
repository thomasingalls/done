// Checks that the oracle reads every field, gives every answer and stops in time.
//   node check.mjs <folder with lean and leanc>    ten seconds, and ten more when the program has to be compiled
import assert from 'node:assert/strict';
import { isDeepStrictEqual } from 'node:util';
import { oracle } from './oracle.mjs';

const ask = oracle(process.argv[2]);

const [ALICE, BOB, CAROL, DANA, MALLORY] = [0, 1, 2, 3, 4], PEOPLE = 5; // Alice began the document.
const yes = (turn, who, more) => ({ rule: { name: turn, turn, who, allow: true, ...more } });
const no = (turn, who, more) => ({ rule: { name: turn, turn, who, allow: false, ...more } });
const read = { kind: 'read' }, past = { kind: 'read', past: true };
// As in Breaks.lean, Bob writes under permission 1 and Carol under permission 2, unless something else is said.
const act = (name, author, more) => ({ name, author, permits: [author], under: author, ...more });
const said = (...a) => ({ said: act(...a) });
const item = (name, author, more) => said(name, author, { makes: true, ...more });
const typed = (name, author, into, more) => item(name, author, { needs: [into], ...more });
const hide = (name, author, what, more) => said(name, author, { hides: [what], ...more });
const erase = (name, what) => said(name, ALICE, { erases: [what] });
const back = (name, author, deletion, what, more) => said(name, author, { reverses: [[deletion, what]], ...more });
const content = (n, c, salt) => ({ content: { n, c, salt } });
const bob = yes(1, BOB), carol = yes(2, CAROL), bobOut = no(3, BOB);

// What an act or a rule looks like when every field is written.
const ACT = { name: 0, author: 0, doc: 7, part: 0, permits: [], under: 0, makes: false, lock: 0, needs: [], hides: [], reverses: [], erases: [], undoes: null, after: null, despite: null };
const RULE = { name: 0, by_: 0, turn: 0, doc: 7, who: 0, part: 0, kind: 'write', allow: true, past: false, known: [] };
const wrote = (more) => ({ said: { ...ACT, ...more } }), ruled = (more) => ({ rule: { ...RULE, ...more } });

// Each case is a story, whose device it is, the facts, and what must be answered. All of it was worked out by hand from Meaning.lean and Spec.lean, before the oracle was asked.
const HAND = [
  ['Alice types a note', ALICE, [item(1, ALICE, { lock: 9 }), content(1, 4, 5)],
    { verdict: ['accepted', null], final: [true, null], cell: ['unknown', 'present'], shows: [[], [4]], credits: [[], [ALICE]], page: [[1]], gap: [], caught: [], puzzled: [],
      sealedTo: [[ALICE]], give: [[0, 1], [], [], [], []], digest: [[0], [], [], [], []], forget: [0, 1], mine: [[1, 4]], written: [] }],
  ['Bob may write and not read', BOB, [bob, item(1, BOB, { lock: 9 }), content(1, 4, 5)],
    { verdict: [null, 'accepted', null], final: [null, false, null], credits: [[], [BOB]], sealedTo: [[ALICE]], give: [[0, 1, 2], [0, 1], [], [], []], digest: [[0, 1], [0, 1], [], [], []], mine: [[1, 4]] }],
  ['Bob\'s permission has not come', BOB, [item(1, BOB)],
    { verdict: ['waiting noPermissionYet'], final: [false], cell: ['unknown', 'waiting'], credits: [[], []], page: [[]], give: [[0], [], [], [], []], digest: [[], [], [], [], []] }],
  ['Bob is out', CAROL, [bob, bobOut, item(1, BOB)], { verdict: [null, null, 'refused notAllowed'], final: [null, null, false], cell: ['unknown', 'excluded'], give: [[0, 1, 2], [0, 1], [], [], []] }],
  ['Bob is out, and his note is honoured', CAROL, [bob, no(3, BOB, { known: [1] }), item(1, BOB), item(2, BOB)], { verdict: [null, null, 'accepted', 'refused notAllowed'], page: [[1]] }],
  ['A note for another document', ALICE, [bob, item(2, BOB, { doc: 8 })], { verdict: [null, 'refused elsewhere'], final: [null, true], cell: ['unknown', 'unknown', 'excluded'] }],
  ['Acts that nobody can mean', ALICE, [bob, item(1, ALICE), hide(2, ALICE, 5), said(3, BOB, { erases: [1] }), said(4, ALICE, { undoes: 1 }), item(6, BOB, { permits: [7] })],
    { verdict: [null, 'accepted', ...Array(4).fill('refused malformed')], final: [null, true, true, true, true, true], cell: ['unknown', 'present', 'unknown', 'unknown', 'unknown', 'unknown', 'excluded'], gap: [] }],
  ['Bob says he undoes his own, and it is Carol\'s', CAROL, [bob, carol, item(2, CAROL), hide(3, BOB, 2, { undoes: 2 })], { verdict: [null, null, 'accepted', 'refused falseClaim'], final: [null, null, false, true], page: [[2]] }],
  ['Bob undoes his own', BOB, [bob, item(1, BOB), hide(2, BOB, 1, { undoes: 1 })], { verdict: [null, 'accepted', 'accepted'], cell: ['unknown', 'hidden', 'unknown'], page: [[]] }],
  ['A deletion from another part', ALICE, [item(1, ALICE), hide(2, ALICE, 1, { part: 1 })], { verdict: ['accepted', 'refused falseClaim'], page: [[1], []] }],
  ['Alice types in a note of Bob\'s that was refused', ALICE, [bob, bobOut, item(1, BOB), typed(4, ALICE, 1)], { verdict: [null, null, 'refused notAllowed', 'refused restsOnRefused'], final: [null, null, false, false], cell: ['unknown', 'excluded', 'unknown', 'unknown', 'excluded'] }],
  ['The note has not come', BOB, [bob, typed(3, BOB, 2), hide(5, BOB, 4)], { verdict: [null, 'waiting missing', 'waiting missing'], gap: [2, 4], cell: ['unknown', 'unknown', 'unknown', 'waiting', 'unknown', 'unknown'] }],
  ['A question that has not come, and Mallory says so too', BOB, [bob, item(2, BOB, { after: 1 }), item(9, MALLORY, { after: 5 })], { verdict: [null, 'accepted', 'waiting noPermissionYet'], gap: [1], page: [[2]] }],
  ['Alice erased what Bob wrote, on his device', BOB, [bob, item(1, BOB, { lock: 9 }), content(1, 4, 5), erase(2, 1)],
    { verdict: [null, 'accepted', null, 'accepted'], final: [null, false, null, true], cell: ['unknown', 'erased', 'unknown'], shows: [[], [], []], page: [[]], give: [[0, 1, 3], [0, 1, 3], [], [], []], forget: [0, 1, 2, 3], mine: [[1, 4]] }],
  ['The same on Carol\'s', CAROL, [bob, item(1, BOB, { lock: 9 }), content(1, 4, 5), erase(2, 1)], { forget: [0, 1, 3], mine: [] }],
  ['Alice deleted a remark. Dana may read what was deleted, Carol not', ALICE, [yes(1, DANA, past), yes(2, CAROL, read), item(1, ALICE, { lock: 9 }), content(1, 4, 5), hide(2, ALICE, 1)],
    { cell: ['unknown', 'hidden', 'unknown'], shows: [[], [], []], sealedTo: [[ALICE, CAROL, DANA]], give: [[0, 1, 2, 3, 4], [], [0, 1, 2, 4], [0, 1, 2, 3, 4], []], digest: [[0, 1, 2, 4], [], [0, 1, 2, 4], [0, 1, 2, 4], []], forget: [0, 1, 2, 3, 4] }],
  ['Bob brings back what he deleted', BOB, [bob, item(1, BOB), hide(2, BOB, 1), back(3, BOB, 2, 1)], { verdict: [null, 'accepted', 'accepted', 'accepted'], cell: ['unknown', 'present', 'unknown', 'unknown'], page: [[1]] }],
  ['Bob asks for a remark of Alice\'s that he may not read', BOB, [bob, yes(2, BOB, read), item(1, ALICE), hide(2, ALICE, 1), back(3, BOB, 2, 1, { permits: [1, 2] })], { verdict: [null, null, 'accepted', 'accepted', 'waiting noPermissionYet'], cell: ['unknown', 'hidden', 'unknown', 'unknown'] }],
  ['And that he may read', BOB, [bob, yes(2, BOB, past), item(1, ALICE), hide(2, ALICE, 1), back(3, BOB, 2, 1, { permits: [1, 2] })], { verdict: [null, null, 'accepted', 'accepted', 'accepted'], cell: ['unknown', 'present', 'unknown', 'unknown'] }],
  ['Bob names a permission that is not here, once later than the refusal and once not', ALICE, [bob, bobOut, item(5, BOB, { permits: [4], under: 4 }), item(6, BOB, { permits: [4], under: 2 })],
    { verdict: [null, null, 'waiting noPermissionYet', 'refused notAllowed'] }],
  ['Alice says two things under one number', BOB, [bob, carol, no(2, CAROL), item(1, BOB)], { caught: [ALICE], verdict: [null, null, null, 'accepted'] }],
  ['Mallory does, and about another document Dana does', BOB,
    [yes(5, MALLORY, { turn: 1, by_: MALLORY }), no(6, MALLORY, { turn: 1, by_: MALLORY }), yes(7, DANA, { turn: 1, by_: DANA, doc: 8 }), no(8, DANA, { turn: 1, by_: DANA, doc: 8 })], { caught: [MALLORY] }],
  ['Alice and Mallory wrote something that nobody here can read', BOB, [{ newer: act(1, ALICE) }, { newer: act(9, MALLORY, { part: 1 }) }],
    { verdict: [null, null], final: [null, null], puzzled: [0], cell: Array(10).fill('unknown'), page: [[], []], give: [[0, 1], [], [], [], []], forget: [0, 1] }],
  ['Bob did after he was out, under an old permission', ALICE, [yes(1, BOB, { part: 2 }), no(3, BOB, { part: 2 }), { newer: act(4, BOB, { part: 2 }) }], { puzzled: [], give: [[0, 1, 2], [0, 1], [], [], []] }],
  ['And under one that is not here', ALICE, [yes(1, BOB, { part: 2 }), no(3, BOB, { part: 2 }), { newer: act(5, BOB, { part: 2, permits: [4], under: 4 }) }], { puzzled: [2] }],
  ['Bob has a draft, and something came in damaged', BOB, [bob, { junk: 3 }, { draft: { e: act(2, BOB, { makes: true, lock: 9 }), c: 4 } }],
    { verdict: [null, null, null], cell: ['unknown', 'unknown', 'unknown'], give: [[0], [0], [], [], []], digest: [[0], [0], [], [], []], forget: [0, 2], mine: [[2, 4]] }],
  ['An act that makes nothing', ALICE, [said(1, ALICE)], { verdict: ['accepted'], cell: ['unknown', 'unknown'], credits: [[], []], page: [[]] }],
  ['Only what opens the lock is shown', ALICE, [item(1, ALICE, { lock: 9 }), content(1, 4, 5), content(1, 6, 4), item(2, ALICE, { lock: 9 }), content(2, 12, -3), item(3, ALICE, { lock: -1 }), content(3, 2, -3)],
    { shows: [[], [4], [12], [2]], give: [[0, 1, 3, 4, 5, 6], [], [], [], []], mine: [[1, 4], [2, 12], [3, 2]], forget: [0, 1, 2, 3, 4, 5, 6] }],
  ['Bob writes in one part and reads in another', BOB, [bob, yes(2, BOB, { part: 2, ...read }), item(1, ALICE), item(2, ALICE, { part: 1 }), item(3, ALICE, { part: 2, lock: 9 }), content(3, 4, 5)],
    { page: [[1], [2], [3]], sealedTo: [[ALICE], [ALICE], [ALICE, BOB]], give: [[0, 1, 2, 3, 4, 5], [0, 1, 2, 4, 5], [], [], []], digest: [[0, 1, 2, 4], [0, 1, 2, 4], [], [], []] }],
  ['A comment rests on a note in another part', ALICE, [item(1, ALICE), typed(2, ALICE, 1, { part: 1 })], { verdict: ['accepted', 'accepted'], final: [true, false], page: [[1], [2]] }],
  ...[[4, 'present'], [3, 'hidden'], [null, 'hidden']].map(([despite, cell]) => [`Bob's deletion was refused and is taken in later. Carol typed on and knew the rules up to ${despite}`, CAROL,
    [bob, carol, yes(4, CAROL, past), item(1, ALICE), bobOut, hide(2, BOB, 1), typed(5, CAROL, 1, { despite }), yes(5, BOB, { known: [2] })],
    { verdict: [null, null, null, 'accepted', null, 'accepted', 'accepted', null], cell: ['unknown', cell, 'unknown', 'unknown', 'unknown', 'present'] }]),
  ['Bob may no longer read', ALICE, [yes(1, BOB, read), no(2, BOB, read), yes(3, CAROL, read)], { sealedTo: [[ALICE, CAROL]], give: [[0, 1, 2], [0, 1], [0, 1, 2], [], []] }],
  ['Bob may again', ALICE, [yes(1, BOB, read), no(2, BOB, read), yes(3, BOB, read)], { sealedTo: [[ALICE, BOB]] }],
  ['Who may only read may not write', BOB, [yes(1, BOB, read), item(1, BOB)], { verdict: [null, 'waiting noPermissionYet'] }],
  ['Carol cannot put Bob out', BOB, [bob, no(3, BOB, { by_: CAROL }), item(1, BOB)], { verdict: [null, null, 'accepted'], caught: [] }],
  ['Neither can a rule of another document', BOB, [bob, no(3, BOB, { doc: 8 }), item(1, BOB)], { verdict: [null, null, 'accepted'] }],
  ['The number says which rule is later, not the name', BOB, [yes(1, BOB, { name: 5 }), no(4, BOB, { name: 2 }), yes(4, CAROL, { name: 3 }), no(1, CAROL, { name: 6 }), item(6, BOB, { permits: [5] }), item(7, CAROL, { permits: [3], under: 4 })],
    { verdict: [null, null, null, null, 'refused notAllowed', 'accepted'], caught: [ALICE] }],
  ['A permission takes in what was written before', BOB, [yes(4, BOB, { known: [2] }), item(2, BOB, { permits: [], under: 0 }), item(3, BOB, { permits: [], under: 0 })], { verdict: [null, 'accepted', 'waiting noPermissionYet'] }],
  ['The same fact twice', ALICE, [item(1, ALICE), item(1, ALICE), bob], { verdict: ['accepted', 'accepted', null], page: [[1]], give: [[0, 2], [0, 2], [], [], []], forget: [0, 0, 2] }],
  ['What the library writes for Bob', BOB,
    [bob, yes(4, BOB, { name: 5 }), yes(6, BOB, past), yes(8, BOB, { name: 7, part: 1 }), item(1, ALICE), hide(2, ALICE, 1), item(8, BOB), item(9, BOB, { part: 1, permits: [7], under: 8 }), item(10, BOB, { permits: [], under: 0 })],
    { written: [
      wrote({ name: 20, author: BOB, permits: [5], under: 4, makes: true, needs: [1], after: 8, despite: 6 }),
      wrote({ name: 21, author: BOB, permits: [7], under: 8, part: 1, hides: [9] }),
      wrote({ name: 22, author: BOB, permits: [5, 6], under: 4, reverses: [[2, 1]], despite: 6 }),
      wrote({ name: 23, author: BOB, permits: [5], under: 4, erases: [1] }),
      ruled({ name: 24, turn: 11, who: DANA, part: 1, kind: 'read', past: true, known: [1, 2] }),
      ruled({ name: 25, turn: 12, who: BOB, allow: false, known: [8, 10] }),
      ruled({ name: 26, turn: 13, who: BOB, part: 1, allow: false, known: [8] }),
      ruled({ name: 27, turn: 14, who: BOB, part: 1, kind: 'read', allow: false, known: [9] })] },
    [{ write: { item: 1, new: 20 } }, { remove: { item: 9, new: 21 } }, { bringBack: { item: 1, new: 22 } }, { erase: { item: 1, new: 23 } },
      { letIn: { who: DANA, part: 1, kind: 'read', past: true, new: 24, turn: 11, take: [1, 2] } }, { dismiss: { who: BOB, part: 0, new: 25, turn: 12 } },
      { discard: { who: BOB, part: 1, new: 26, turn: 13, keep: [8] } }, { shut: { who: BOB, part: 1, new: 27, turn: 14 } }]],
];

// The examples of ../../lean/Breaks.lean, by the name of the theorem that uses them. Lean has proved what is said here.
const remark = [bob, yes(2, BOB, read), item(1, ALICE), hide(2, ALICE, 1)], twoFaced = [bob, carol, no(2, CAROL)], strange = { newer: { name: 1, author: ALICE } };
const carols = [bob, carol, yes(4, CAROL, past), item(1, ALICE), bobOut, hide(2, BOB, 1)], alices = [hide(5, ALICE, 1), ...carols];
const handbook = (rule, last) => [yes(1, MALLORY, rule), item(1, ALICE, { lock: 9 }), content(1, 4, 5), last];
const BREAKS = [
  ['EDIT_2', BOB, [bob, item(1, BOB), item(2, BOB), erase(3, 1)], { cell: ['unknown', 'erased', 'present', 'unknown'] }],
  ['EDIT_4', BOB, [bob, item(1, BOB), item(2, BOB), hide(3, BOB, 2)], { cell: ['unknown', 'present', 'hidden', 'unknown'] }],
  ['EDIT_15_needs_the_item_pressed', BOB, [bob, item(1, BOB), item(2, BOB), said(3, BOB, { hides: [1, 2] })], { written: [wrote({ name: 9, author: BOB, permits: [1], under: 1, reverses: [[3, 1]], despite: 1 })] }, [{ bringBack: { item: 1, new: 9 } }]],
  ['EDIT_15_needs_ones_own', BOB, [bob, yes(2, BOB, read), item(1, ALICE), hide(3, BOB, 1)], { written: [wrote({ name: 9, author: BOB, permits: [1], under: 1, reverses: [[3, 1]], despite: 2 })] }, [{ bringBack: { item: 1, new: 9 } }]],
  ['EDIT_15_needs_silence', BOB, [bob, item(1, BOB), item(2, BOB, { part: 5 })], { written: [wrote({ name: 9, author: BOB, permits: [1], under: 1, makes: true, needs: [1], after: 1, despite: 1 })] }, [{ write: { item: 1, new: 9 } }]],
  ['EDIT_15_needs_the_newest', BOB, [bob, yes(4, BOB), item(1, ALICE)], { written: [wrote({ name: 9, author: BOB, permits: [4], under: 4, makes: true, needs: [1], after: 1, despite: 4 })] }, [{ write: { item: 1, new: 9 } }]],
  ['EDIT_9_needs_a_reader', CAROL, [bob, bobOut, yes(4, BOB, { known: [2] }), yes(5, CAROL), yes(6, CAROL, read), item(1, ALICE), hide(2, BOB, 1), typed(7, CAROL, 1, { makes: false, permits: [5], under: 5, despite: 3 })], { cell: ['unknown', 'hidden', ...Array(6).fill('unknown')] }],
  ['EDIT_10', BOB, [bob, carol, item(1, BOB), hide(2, CAROL, 1)], { credits: [[], [BOB], []] }],
  ['MERGE_12', BOB, [bob, no(2, CAROL, { part: 5 }), item(1, BOB)], { verdict: [null, null, 'accepted'] }],
  ['MERGE_13', BOB, [bob, content(1, 13, 0), item(1, BOB)], { verdict: [null, null, 'accepted'] }],
  ['KNOW_2_needs_patience', BOB, [bob, bobOut, item(5, BOB, { permits: [4], under: 4 })], { verdict: [null, null, 'waiting noPermissionYet'] }],
  ['KNOW_2_needs_the_past_to_come', BOB, [...remark, back(5, BOB, 2, 1, { permits: [1, 4] })], { verdict: [null, null, 'accepted', 'accepted', 'waiting noPermissionYet'] }],
  ['the same, once it came', BOB, [yes(4, BOB, past), ...remark, back(5, BOB, 2, 1, { permits: [1, 4] })], { verdict: [null, null, null, 'accepted', 'accepted', 'accepted'] }],
  ['KNOW_4', BOB, [bob, item(1, BOB), typed(2, BOB, 1)], { verdict: [null, 'accepted', 'accepted'] }],
  ['KNOW_12_needs_a_right', BOB, [item(9, MALLORY, { permits: [8], under: 8, after: 5 })], { gap: [] }],
  ['GO_5', BOB, [bob, item(2, BOB, { doc: 8 }), item(3, BOB, { after: 2 })], { verdict: [null, 'refused elsewhere', 'accepted'], gap: [] }],
  ['GO_13', BOB, [...twoFaced, item(1, BOB)], { caught: [ALICE], verdict: [null, null, null, 'accepted'] }],
  ['GO_18', BOB, [bob, item(1, BOB, { lock: 5 }), item(2, BOB), content(1, 5, 0), content(2, 0, 0)], { shows: [[], [5], [0]] }],
  ['CHEAT_6', BOB, [bob, item(1, BOB, { lock: 5 }), content(1, 6, 0)], { shows: [[], []] }],
  ['CHEAT_8', BOB, [bob, item(1, BOB), item(2, BOB)], { verdict: [null, 'accepted', 'accepted'] }],
  ['RIGHTS_8', BOB, [bob, no(3, BOB, { known: [1] }), item(1, BOB)], { verdict: [null, null, 'accepted'] }],
  ['RIGHTS_8_needs_a_short_notice', ALICE, [bob, item(1, BOB)], { written: [ruled({ name: 3, turn: 3, who: CAROL, part: 5, kind: 'read', allow: false })] }, [{ shut: { who: CAROL, part: 5, new: 3, turn: 3 } }]],
  ['RIGHTS_10', ALICE, [bob, carol, item(1, BOB), item(2, CAROL), said(3, ALICE, { hides: [1, 2] }), no(3, CAROL)], { cell: ['unknown', 'hidden', 'excluded', 'unknown'] }],
  ['RIGHTS_11', CAROL, carols, { written: [wrote({ name: 5, author: CAROL, permits: [2], under: 2, makes: true, needs: [1], after: 1, despite: 4 })] }, [{ write: { item: 1, new: 5 } }]],
  ['RIGHTS_11_needs_it_for_bringing_back', CAROL, alices, { written: [wrote({ name: 6, author: CAROL, permits: [2, 4], under: 2, reverses: [[5, 1]], despite: 4 })] }, [{ bringBack: { item: 1, new: 6 } }]],
  ['RIGHTS_36', BOB, [bob, bobOut, item(5, BOB), yes(6, BOB)], { verdict: [null, null, 'refused notAllowed', null] }],
  ['RIGHTS_36_needs_names', BOB, [bob, bobOut, item(5, BOB, { under: 4 }), yes(4, BOB, { name: 6 })], { verdict: [null, null, 'refused notAllowed', null] }],
  ['RIGHTS_36_needs_a_choice', ALICE, [bob, bobOut, item(5, BOB)], { written: [ruled({ name: 6, turn: 4, who: BOB })] }, [{ letIn: { who: BOB, part: 0, kind: 'write', past: false, new: 6, turn: 4, take: [] } }]],
  ['RIGHTS_33', CAROL, [bob, item(1, BOB)], { written: [ruled({ name: 2, turn: 2, who: BOB, allow: false })] }, [{ discard: { who: BOB, part: 0, new: 2, turn: 2, keep: [] } }]],
  ['RIGHTS_12', BOB, [bobOut, bob, item(1, BOB)], { verdict: [null, null, 'refused notAllowed'] }],
  ['SECRET_19', ALICE, [item(1, BOB)], { give: [[0], [], [], [], []] }],
  ['SECRET_35', ALICE, [yes(1, MALLORY), yes(2, DANA, { part: 1 })], { give: [[0, 1], [], [], [1], [0]], digest: [[0, 1], [], [], [1], [0]] }],
  ['JOIN_10', ALICE, [bob, yes(2, DANA, read), no(3, DANA, read)], { give: [[0, 1, 2], [0, 1, 2], [], [1, 2], []], sealedTo: [[ALICE]] }],
  ['JOIN_12', ALICE, [bob, yes(2, MALLORY, read), item(1, BOB, { lock: 9 }), content(1, 4, 5)], { give: [[0, 1, 2, 3], [0, 1, 2], [], [], [0, 1, 2, 3]] }],
  ['handbook, with what was deleted', ALICE, handbook(past, hide(2, ALICE, 1)), { give: [[0, 1, 2, 3], [], [], [], [0, 1, 2, 3]] }],
  ['handbook, without', ALICE, handbook(read, hide(2, ALICE, 1)), { give: [[0, 1, 2, 3], [], [], [], [0, 1, 3]] }],
  ['handbook, erased', ALICE, handbook(past, erase(2, 1)), { give: [[0, 1, 3], [], [], [], [0, 1, 3]] }],
  ['FORGET_11', BOB, [item(1, BOB), content(1, 0, 0)], { cell: ['unknown', 'waiting'], forget: [0, 1] }],
  ['FORGET_16', ALICE, [item(1, ALICE, { lock: 9 }), content(1, 4, 5), erase(2, 1)], { forget: [0, 2], mine: [] }],
  ['EVOLVE_5', BOB, [strange], { puzzled: [0], digest: [[], [], [], [], []] }],
];
const stories = [...HAND, ...BREAKS], cases = stories.map(([, me, facts, , asked]) => ({ me, people: PEOPLE, facts, ask: asked }));
const wrong = (answers) => stories.flatMap(([story, , , says], i) => Object.keys(says).filter((k) => !isDeepStrictEqual(answers[i][k], says[k])).map((k) => [story, k, answers[i][k], says[k]]));

const answers = await ask(cases);
assert.deepEqual(wrong(answers), []);
console.log(`${HAND.length} cases worked out by hand and ${BREAKS.length} from Breaks.lean are answered as they should be.`);

// A careless reader: it takes one field for another, or never looks at it. What it would answer is what the oracle answers when the facts are changed that way.
const FACTS = { said: ACT, newer: ACT, rule: RULE, content: { n: 0, c: 0, salt: 0 }, draft: { e: 0, c: 0 } };
const everyFact = (change) => cases.map((x) => ({ ...x, facts: x.facts.map(change) }));
const inKind = (kinds, change) => everyFact((fact) => {
  const [[kind, value]] = Object.entries(fact);
  if (kind === 'draft' && kinds.includes('said')) return { draft: { ...value, e: change({ ...ACT, ...value.e }) } };
  return kinds.includes(kind) ? { [kind]: change({ ...FACTS[kind], ...value }) } : fact;
});
const swapped = (a, b) => (x) => ({ ...x, [a]: x[b], [b]: x[a] });
const pairs = (list) => list.flatMap((a, i) => list.slice(i + 1).map((b) => [a, b]));
const type = (value) => (Array.isArray(value) ? 'list' : value === null ? 'name or none' : typeof value);
const careless = {
  'answers for one person too few': cases.map((x) => ({ ...x, people: 4 })), 'thinks every device is Alice\'s': cases.map((x) => ({ ...x, me: ALICE })),
  'swaps the two in reverses': inKind(['said'], (e) => ({ ...e, reverses: e.reverses.map(([a, b]) => [b, a]) })),
};
for (const [kinds, usual] of [[['said', 'newer'], ACT], [['rule'], RULE], [['content'], FACTS.content]]) {
  for (const [a, b] of pairs(Object.keys(usual)).filter(([a, b]) => type(usual[a]) === type(usual[b]))) careless[`swaps ${a} and ${b} of ${kinds[0]}`] = inKind(kinds, swapped(a, b));
  for (const field of Object.keys(usual)) careless[`drops ${field} of ${kinds[0]}`] = inKind(kinds, (x) => ({ ...x, [field]: usual[field] }));
}
careless['drops c of draft'] = inKind(['draft'], (d) => ({ ...d, c: 0 }));
for (const [a, b] of [['newer', 'said'], ['said', 'newer']]) careless[`takes ${a} for ${b}`] = everyFact((fact) => (fact[a] ? { [b]: fact[a] } : fact));
careless['drops drafts'] = everyFact((fact) => (fact.draft ? { junk: 0 } : fact));
const everyAsk = (change) => cases.map((x) => ({ ...x, ask: (x.ask ?? []).map((a) => Object.fromEntries(Object.entries(a).map(([kind, value]) => [kind, change(value, kind)]))) }));
for (const [a, b] of [['item', 'new'], ['who', 'part'], ['who', 'new'], ['who', 'turn'], ['part', 'new'], ['part', 'turn'], ['new', 'turn']]) careless[`swaps ${a} and ${b} of ask`] = everyAsk((x) => (a in x && b in x ? swapped(a, b)(x) : x));
for (const [field, value] of [['kind', 'write'], ['past', false], ['take', []], ['keep', []]]) careless[`drops ${field} of ask`] = everyAsk((x) => (field in x ? { ...x, [field]: value } : x));
const inFours = async (list, work) => { for (let i = 0; i < list.length; i += 4) await Promise.all(list.slice(i, i + 4).map(work)); };
const missed = [];
// A swap can also give something that is no case at all, and then ask throws. That is noticed too.
await inFours(Object.entries(careless), async ([name, changed]) => { if (!wrong(await ask(changed).catch(() => cases.map(() => ({})))).length) missed.push(name); });
assert.deepEqual(missed, []);
// Leaving a field out is the same as writing its usual value.
assert.deepEqual(await ask(inKind(['said', 'newer', 'rule'], (x) => x)), answers);

// A careless writer: it gives one answer in place of another, or the same to every person, part, name or place.
const keys = Object.keys(answers[0]), changes = [...pairs(keys).map(([a, b]) => [`${a} and ${b}`, swapped(a, b)]),
  ...['verdict', 'final', 'cell', 'shows', 'credits', 'page', 'sealedTo', 'give', 'digest', 'written'].map((k) => [`${k} for the first only`, (x) => ({ ...x, [k]: x[k].map(() => x[k][0]) })])];
assert.deepEqual(changes.filter(([, change]) => !wrong(answers.map(change)).length).map(([name]) => name), []);
const seen = (k) => new Set(stories.flatMap(([, , , says]) => says[k] ?? []));
assert.deepEqual([seen('cell').size, seen('verdict').size, keys.filter((k) => !seen(k).size)], [6, 9, []]);
console.log(`${Object.keys(careless).length} careless readers and ${changes.length} careless writers are caught.`);

// What cannot be read is a mistake of whoever asks, and is said to be one.
for (const bad of [{ said: { name: 1, author: 0, need: [] } }, { said: { author: 0 } }, { said: { name: '1', author: 0 } }, { said: act(1, ALICE, { reverses: [[1, 2, 3]] }) }, { rule: { name: 1, turn: 1, who: 1 } },
  { content: { n: 1, c: 1 } }, { content: { n: 1, c: 1, salt: 1, lock: 2 } }, { act: act(1, ALICE) }, { ...bob, junk: 1 }, { draft: act(1, ALICE) }]) {
  await assert.rejects(ask([cases[0], { me: 0, people: 1, facts: [bad] }]), /Case 1: /, JSON.stringify(bad));
}

// Each note rests on the one before it, and each step doubles the work. The other cases are answered all the same, and in their own places.
const chain = (n) => ({ me: ALICE, people: 1, facts: Array.from({ length: n }, (_, i) => item(i + 1, ALICE, { needs: i ? [i] : [] })) });
const began = performance.now(), mixed = await ask([cases[0], chain(60), cases[1], chain(4), chain(50), cases[2]]), took = performance.now() - began;
assert.deepEqual(mixed.map((a) => a.tooDeep ?? a.cell), [answers[0].cell, true, answers[1].cell, ['unknown', ...Array(4).fill('present')], true, answers[2].cell]);
assert(took > 4000 && took < 7000, `two cases that are too deep took ${took} ms`);
console.log('Two cases that would take years are given up after two seconds each, and the four others are answered.');

// Thirty facts: six rules, and twenty-four acts and contents by four people who type, delete, bring back and erase.
const crowd = (seed) => {
  const pick = (n) => (seed = (seed * 48271) % 2147483647) % n, facts = [1, 2, 3].flatMap((w) => [yes(2 * w - 1, w), yes(2 * w, w, { kind: 'read', past: w === 1 })]), items = [];
  for (let name = 1; facts.length < 30; name++) {
    const who = pick(4), old = items[pick(items.length || 1)], rights = { permits: who ? [2 * who - 1, 2 * who] : [], under: who ? 2 * who - 1 : 0, despite: 6 }, what = pick(10);
    if (!old || what < 5) { facts.push(item(name + 6, who, { ...rights, lock: 9, needs: old && !old.inside && what ? [old.name] : [] }), content(name + 6, name, 9 - name)); items.push({ name: name + 6, inside: old && !old.inside && what }); }
    else if (what < 8 && !old.gone) facts.push(hide(old.gone = name + 6, who, old.name, rights));
    else facts.push(old.gone && what < 9 ? back(name + 6, who, old.gone, old.name, rights) : erase(name + 6, old.name));
  }
  return { me: seed % 4, people: 4, facts };
};
const many = Array.from({ length: 1000 }, (_, i) => crowd(i + 1)), before = performance.now(), all = await ask(many), rate = 1e6 / (performance.now() - before);
assert(all.every((a) => !a.tooDeep));
console.log(`${rate.toFixed(0)} cases of thirty facts in a second, by one program.`);
