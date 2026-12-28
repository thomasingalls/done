/* The oracle: what the proved model in ../../lean/Model.lean says about a history.

     import { oracle } from './oracle/oracle.mjs';
     const ask = oracle('/path/to/lean-4.36.0/bin'), [answers] = await ask([{ me: 1, people: 3, facts: [
       { rule: { name: 1, turn: 1, who: 1, allow: true } },
       { said: { name: 2, author: 1, permits: [1], under: 1, makes: true, lock: 9 } },
       { content: { n: 2, c: 4, salt: 5 } },
     ], ask: [{ remove: { item: 2, new: 3 } }] }]);
     answers.cell[2]   // 'present'

   Give many cases in one call. A call takes 40 ms to start, and then answers about 400 cases of thirty facts in a second. Several calls at the same
   time run side by side. The first call ever compiles the program, which takes ten seconds.

   A case
     me      whose device it is. 0 is the founder.
     people  how many people to answer for: 0, 1, up to people - 1.
     facts   what is on the device, each one of
               { said: act }  { rule: rule }  { newer: act }  { content: { n, c, salt } }  { draft: { e: act, c } }  { junk: number }
             An act and a rule have the fields of Edit and Rule in ../../lean/Words.lean. Those that have a usual value there can be left out.
             A pair in reverses is [the act that deleted, the item]. A misspelt field is a mistake, and ask throws.
     ask     can be left out. What the owner does, each one of
               { write: { item, new } }, and the same for remove, bringBack and erase
               { letIn: { who, part, kind, past, new, turn, take } }  { dismiss: { who, part, new, turn } }
               { discard: { who, part, new, turn, keep } }  { shut: { who, part, new, turn } }
   Acts and rules get their names from one count. An act with a smaller name than something it needs, covers or cites as a permission is malformed.
   Keep names, turns and parts small, because the model tries every number up to the highest.

   The answers. "Place" is where a fact stands in facts, from 0. One that was given twice has its first place.
     verdict   for each place, 'accepted', 'refused notAllowed', 'waiting missing' and so on. null where there is no act.
     final     for each place, true or false, or null in the same way.
     cell      for each name from 0 up to the highest that any fact mentions: unknown, waiting, excluded, erased, hidden or present.
     shows     for each name, the contents it shows.
     credits   for each name, the people the item is credited to.
     page      for each part from 0 up to the highest, the names on view in order.
     gap       the names that are missing.
     caught    the people who contradicted themselves.
     puzzled   the parts that hold something unreadable that counts.
     sealedTo  for each part, the people that new content is sealed to.
     give      for each person, the places of what they are given.
     digest    for each person, the places of what they and I compare.
     forget    the places of what is left after I tidy up.
     mine      [name, content] for each act or draft of mine that I can read.
     written   for each entry of ask, the act or rule that is written, as a fact with every field.

   A case that takes longer than two seconds gets { tooDeep: true } instead. That happens when acts rest on each other in a long chain. */
import { spawn } from 'node:child_process';
import { createHash } from 'node:crypto';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, renameSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const BUILD = join(tmpdir(), 'ecrdt-oracle');
const MODEL = join(import.meta.dirname, '../../lean');
const SOURCES = [[MODEL, 'Words'], [MODEL, 'Meaning'], [MODEL, 'Model'], [import.meta.dirname, 'Oracle']];
const TOO_DEEP = 2;

/** `lean` is the folder that holds the programs lean and leanc. */
export const oracle = (lean) => async (cases) => {
  if (!existsSync(join(lean ?? '', 'leanc'))) throw new Error('Say in which folder Lean 4.36.0 has its programs lean and leanc.');
  const program = await build(lean), answers = [];
  const lines = cases.map(({ me, people, facts, ask = [] }) => `${JSON.stringify({ me, people, facts, ask })}\n`);
  while (answers.length < lines.length) {
    const { code, out, err } = await run(program, [], { input: lines.slice(answers.length).join('') });
    for (const line of out.split('\n').slice(0, -1)) answers.push(JSON.parse(line));
    if (code === TOO_DEEP) answers.push({ tooDeep: true });
    else if (answers.length < lines.length) throw new Error(`Case ${answers.length}: ${err}`);
  }
  return answers;
};

/** Compiles the program, unless one was made from exactly these sources by the same Lean. */
async function build(lean) {
  const hash = createHash('sha256').update(lean);
  for (const [folder, name] of SOURCES) hash.update(readFileSync(join(folder, `${name}.lean`)));
  const program = join(BUILD, `oracle-${hash.digest('hex').slice(0, 16)}`);
  if (existsSync(program)) return program;
  mkdirSync(BUILD, { recursive: true });
  // Several may build at once. Each has a folder of its own, and the finished program is moved into place.
  const cwd = mkdtempSync(join(BUILD, 'making-')), env = { ...process.env, LEAN_PATH: cwd };
  const make = async (tool, ...args) => {
    const { code, out, err } = await run(join(lean, tool), args, { cwd, env, timeout: 60_000 });
    if (code !== 0) throw new Error(`${tool} ${args.join(' ')}: ${out}${err}`);
  };
  for (const [folder, name] of SOURCES) {
    await make('lean', '-R', folder, '-o', `${name}.olean`, '-c', `${name}.c`, join(folder, `${name}.lean`));
    await make('leanc', '-O2', '-c', `${name}.c`, '-o', `${name}.o`);
  }
  const lib = join(lean, '../lib/lean');
  await make('leanc', ...SOURCES.map(([, name]) => `${name}.o`), '-o', 'oracle', `-L${lib}`, '-lleanshared', `-Wl,-rpath,${lib}`);
  renameSync(join(cwd, 'oracle'), program);
  rmSync(cwd, { recursive: true });
  return program;
}

function run(program, args, { input = '', ...options }) {
  return new Promise((done, fail) => {
    const child = spawn(program, args, options), out = [], err = [];
    child.stdout.on('data', (bytes) => out.push(bytes));
    child.stderr.on('data', (bytes) => err.push(bytes));
    child.stdin.on('error', () => {}); // It can end before it has read everything.
    child.on('error', fail);
    child.on('close', (code) => done({ code, out: Buffer.concat(out).toString(), err: Buffer.concat(err).toString() }));
    child.stdin.end(input);
  });
}
