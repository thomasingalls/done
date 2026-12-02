import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { AccountCore } from '../../../account-service/core.ts';
import { PrivateAuthority } from '../../../account-service/authority.ts';
import { decodePositionResponse } from '../../../account-protocol/positionDecision.ts';

const [directory, workspace, file] = process.argv.slice(2);
const pin = JSON.parse(readFileSync(join(directory, 'pin.json'), 'utf8'));
assert.equal(pin.origin, 'http://localhost:53221');
const key = readFileSync(join(directory, 'operator.key'));
const owner = PrivateAuthority.open(join(directory, 'authority.sqlite'), pin, key);
const core = new AccountCore(
  join(directory, 'account.sqlite'),
  { origin: pin.origin, rpId: 'localhost' },
  { sessions: { pin, operatorKey: key }, membershipContinuation: true },
);
try {
  const wires = JSON.parse(readFileSync(file, 'utf8'));
  assert.ok([64, 4098].includes(wires.length));
  for (const [index, wire] of wires.entries()) {
    const response = await owner.decideSubmission(core, {
      workspaceId: workspace,
      bytes: Uint8Array.from(wire),
    });
    assert.equal(response.kind, 'decision', 'fixture position ' + index);
    const parsed = decodePositionResponse(response.bytes);
    assert.equal(parsed.kind, 'accepted', 'fixture position ' + index);
  }
} finally {
  core.close();
  owner.close();
  key.fill(0);
}
