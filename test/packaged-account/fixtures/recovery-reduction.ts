/** Fixture for the predecessor build's send-cost driver. Only install in a disposable seed build. */
import { same } from '../../../account-protocol/admission';
import { rememberedRecoveryRoutes } from '../../../src/account/lostRecoveryRoutes';
import { verifyLostRecoveryProgress } from '../../../src/account/lostRecoveryProgress';
import { withAccountProgressCustody } from '../../../src/crdt/accountProgressCustody';
import { withJoinedSlot } from '../../../src/crdt/writeSession';

// The predecessor parks reduction while the completed recovery ceremony occupies its progress
// slot. Set aside exactly that verified ceremony, then restore it before opening either reader.
// Neither the reducer nor the baseline reader is instrumented.
async function setAsideCompletedRecovery(code: string) {
  const [route, other] = rememberedRecoveryRoutes(
    JSON.parse(localStorage.getItem('done.account-service.pin.v1')!),
  );
  if (!route || other) throw Error('Expected one disposable recovered device');
  const { slotId } = route;
  const progress = <T>(work: Parameters<typeof withAccountProgressCustody<T>>[5]) =>
    withJoinedSlot(slotId, code, (task) =>
      withAccountProgressCustody(task, 'joined', slotId, code, 'approval', work),
    );
  const saved = await progress(async ({ vault, source }) => {
    if (source.kind !== 'joined') throw Error('Expected an active joined installation');
    const raw = await vault.load();
    const { progress, authority } = await verifyLostRecoveryProgress(
      raw,
      source.authority.base.pin,
    );
    if (!progress.key || !authority || !same(authority, source.authority))
      throw Error('Expected the installed, completed recovery ceremony');
    await vault.save(null);
    return raw;
  });
  return () =>
    progress(async ({ vault }) => {
      if ((await vault.load()) !== null) throw Error('Unexpected competing ceremony on fixture');
      await vault.save(saved);
      if (!same(await vault.load(), saved)) throw Error('Fixture recovery progress changed');
    });
}
let restore: (() => Promise<void>) | undefined;
const seed = {
  async setAside(code: string) {
    if (restore) throw Error('Fixture already active');
    restore = await setAsideCompletedRecovery(code);
  },
  async restore() {
    if (!restore) throw Error('Fixture was never prepared');
    await restore();
    restore = undefined;
  },
};
Object.assign(globalThis, { recoveryReduction: seed });
