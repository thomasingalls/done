/** Assemble a disposable near-due snapshot from the matching locked phase 565 captures. */
import assert from 'node:assert/strict';
import { mkdirSync, cpSync, readFileSync, writeFileSync, existsSync, mkdtempSync, renameSync, rmSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { AccountCore } from '../../account-service/core.ts';
import { PrivateAuthority } from '../../account-service/authority.ts';
import { decodePositionResponse } from '../../account-protocol/positionDecision.ts';
import { historyInstallBytes } from '../../account-protocol/historyCheckpoint.ts';

const [action, archive, dest] = process.argv.slice(2);
assert.ok(archive && dest && ['prepare', 'assemble'].includes(action));
const root = resolve(dest), prefix = join(root, 'prefix'), later = join(archive, 'snap-1000');
const tables = [['delivery_decisions', 80], ['publisher_decisions', 9]];
const database = (directory, readOnly) => new DatabaseSync(join(directory, 'service/account.sqlite'), { readOnly });
function copy(source, target) {
  mkdirSync(target, { mode: 0o700 });
  for (const name of ['service', 'A', 'B', 'seed.json'])
    cpSync(join(source, name), join(target, name), { recursive: true, errorOnExist: true, force: false });
}
function checkPrefix(small, full) {
  for (const [table] of tables) {
    const rows = small.prepare('SELECT * FROM ' + table + ' ORDER BY ordinal').all();
    const prefixRows = full.prepare('SELECT * FROM ' + table + ' ORDER BY ordinal LIMIT ?').all(rows.length);
    assert.deepEqual(rows, prefixRows, 'Original archived decisions differ in ' + table);
  }
}
if (action === 'prepare') {
  mkdirSync(root, { mode: 0o700 });
  copy(join(archive, 'seed'), prefix);
  const pin = JSON.parse(readFileSync(join(prefix, 'service/pin.json')));
  const policy = { origin: 'http://localhost:54611', rpId: 'localhost' };
  assert.equal(pin.origin, policy.origin);
  const key = readFileSync(join(prefix, 'service/operator.key'));
  const owner = PrivateAuthority.open(join(prefix, 'service/authority.sqlite'), pin, key);
  const core = new AccountCore(join(prefix, 'service/account.sqlite'), policy, {
    sessions: { pin, operatorKey: key }, membershipContinuation: true,
  });
  const archived = database(later, true), current = database(prefix, true);
  try {
    checkPrefix(current, archived);
    const workspaceId = current.prepare('SELECT workspace_id FROM promotions').get().workspace_id;
    for (const [table, cut] of tables) {
      const first = current.prepare('SELECT max(position) AS p FROM ' + table).get().p;
      for (const row of archived.prepare('SELECT submission,response FROM ' + table +
        ' WHERE position>? AND position<=? ORDER BY ordinal').all(first, cut)) {
        const result = await owner.decideSubmission(core, { workspaceId, bytes: row.submission });
        assert.equal(result.kind, 'decision');
        assert.deepEqual(Buffer.from(result.bytes), Buffer.from(row.response), 'Reissued decision changed');
      }
    }
    checkPrefix(current, archived);
    console.log('Prepared exact archived prefix:', tables.map(([,cut]) => cut));
  } finally { key.fill(0); current.close(); archived.close(); core.close(); owner.close(); }
} else {
  const snapshot = join(root, 'snapshot');
  assert.ok(!existsSync(snapshot));
  const staging = mkdtempSync(join(root, '.assembling-'));
  const unpublished = join(staging, 'snapshot');
  try {
    copy(later, unpublished);
    assert.deepEqual(readFileSync(join(prefix, 'service/pin.json')), readFileSync(join(unpublished, 'service/pin.json')));
    assemble(unpublished);
    renameSync(unpublished, snapshot);
  } finally { rmSync(staging, { recursive: true, force: true }); }
}
function assemble(snapshot) {
  const current = database(prefix, true), full = database(snapshot, false);
  try {
    checkPrefix(current, full);
    const rows = current.prepare('SELECT * FROM history_checkpoint_records').all();
    assert.equal(rows.length, 1);
    const [row] = rows;
    const checkpoint = JSON.parse(row.checkpoint), admission = JSON.parse(row.admission);
    assert.equal(row.sequence, 1);
    assert.notEqual(admission.admittingCredential, checkpoint.manifest.producer);
    let distance = 0;
    for (const [table, cut] of tables) {
      const proof = decodePositionResponse(full.prepare('SELECT response FROM ' + table +
        " WHERE position=? AND kind='accepted'").get(cut).response);
      assert.equal(proof.kind, 'accepted');
      assert.ok(checkpoint.heads.some(h => h.credentialId === proof.head.credential &&
        h.position === cut && h.link === proof.head.link));
      distance += full.prepare('SELECT count(*) AS n FROM ' + table +
        " WHERE kind='accepted' AND position>?").get(cut).n;
    }
    assert.equal(distance, 1012);
    const catalog = current.prepare('SELECT * FROM history_checkpoint_catalog').get();
    assert.equal(JSON.parse(catalog.value).latest, row.hash);
    full.exec('BEGIN IMMEDIATE');
    assert.equal(full.prepare('SELECT count(*) AS n FROM history_checkpoint_records').get().n, 0);
    full.prepare('INSERT INTO history_checkpoint_records(workspace_id,hash,sequence,checkpoint,admission) VALUES(?,?,?,?,?)')
      .run(row.workspace_id, row.hash, row.sequence, row.checkpoint, row.admission);
    full.prepare('INSERT INTO history_checkpoint_catalog(workspace_id,value) VALUES(?,?) ON CONFLICT(workspace_id) DO UPDATE SET value=excluded.value')
      .run(catalog.workspace_id, catalog.value);
    full.exec('COMMIT');
    const summary = { sequence: 1, cuts: tables.map(([,cut]) => cut), distance,
      threshold: 1024, installBytes: historyInstallBytes(checkpoint), independentAdmission: true };
    writeFileSync(join(snapshot, 'near-due.json'), JSON.stringify(summary, null, 2) + '\n');
    console.log(summary);
  } finally { current.close(); full.close(); }
}
