import { hex, type Bytes } from './custodyCrypto';
import type { CpuCheckpoint } from './cpuBudget';
import {
  encodePreparationValue,
  PREPARATION_VALUE_BYTES,
  PREPARATION_VALUE_NODES,
} from './preparationValue';
import { compareIdentityCoverage, type IdentityCoverage } from './identityCoverage';
import type { VerificationMemo } from './verificationMemo';

export interface IdentityPreparation {
  memo: VerificationMemo;
  current(): void;
}
/** Hash ordered frame boundaries, separately for saved and original evidence. Bound temporary
 * storage even when the inventory exceeds one preparation value. Only positive checks can be saved. */
export async function preparedIdentityCoverage(
  saved: readonly Bytes[],
  originals: readonly Bytes[],
  step: CpuCheckpoint,
  prep?: IdentityPreparation,
): Promise<IdentityCoverage> {
  // Journal encoding limits constrain reuse only. An otherwise valid larger comparison still runs.
  const encodable = (frames: readonly Bytes[]) =>
    frames.length < PREPARATION_VALUE_NODES / 2 &&
    frames.every((b) => b.byteLength < PREPARATION_VALUE_BYTES - 64);
  if (!prep || !encodable(saved) || !encodable(originals))
    return compareIdentityCoverage(saved, originals, step);
  const digest = async (data: Bytes) => {
    try {
      const value = new Uint8Array(await crypto.subtle.digest('SHA-256', data));
      prep.current();
      return value;
    } finally {
      data.fill(0);
    }
  };
  const groups = async (frames: readonly Bytes[]) => {
    const hashes: Bytes[] = [];
    for (let i = 0; i < frames.length;) {
      const pause = step();
      if (pause) await pause;
      let end = i + 1,
        bytes = frames[i]!.length;
      while (end < frames.length && end - i < 128 && bytes + frames[end]!.length <= 512 * 1024)
        bytes += frames[end++]!.length;
      hashes.push(await digest(encodePreparationValue(frames.slice(i, end))));
      i = end;
    }
    return hashes;
  };
  const scope = 'done/local-identity-coverage/v1';
  const address = await digest(
    encodePreparationValue([scope, await groups(saved), await groups(originals)]),
  );
  const refused = {};
  let verdict: IdentityCoverage = 'covered';
  try {
    await prep.memo.check(
      'coverage:' + hex(address),
      scope,
      [address],
      async () => {
        verdict = await compareIdentityCoverage(saved, originals, step);
        if (verdict !== 'covered') throw refused;
      },
      prep.current,
    );
    return 'covered';
  } catch (error) {
    if (error !== refused) throw error;
    return verdict;
  }
}
