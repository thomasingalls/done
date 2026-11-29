/** Native binding of the history command (phase 569): the real storage behind each of its steps.
 * Every operation opens what it needs on the task it is given and closes it before returning, so
 * the unlock-derived root never outlives a step. The opening step copies out the generation keys
 * and the signing key the command holds; historyCommand.ts erases them when the command ends.
 * Since phase 571 no step reads this device's own saved writing. */
import { openNativeHistorySource } from './membershipSource';
import { withHistoryCustody } from './historyCustody';
import {
  copyHistorySource,
  eraseHistorySource,
  keptFrom,
  runHistoryCommand,
  type HeldHistorySource,
  type HistoryCommandSteps,
  type HistoryCommandStorage,
  type HistoryCustodyOwner,
} from './historyCommand';
import type { HistoryMaintenanceCommand } from '../account/historyMaintenance';
import type { BackgroundAccess } from '../account/scopedTransport';
import type { SessionTask } from './writeSession';

type Slot = { kind: 'promotion' | 'joined'; slotId: string; code: string };

function nativeHistoryStorage({ kind, slotId, code }: Slot): HistoryCommandStorage<SessionTask> {
  const custody = <T>(
    task: SessionTask,
    agree: (owner: HistoryCustodyOwner) => void,
    work: (owner: Parameters<Parameters<typeof withHistoryCustody>[4]>[0]) => Promise<T>,
  ) =>
    withHistoryCustody(task, kind, slotId, code, async (owner) => {
      agree(owner);
      return work(owner);
    });
  return {
    // Each storage operation hands what it makes to the command as soon as it exists, and erases or
    // destroys it if its scope fails after that, before the step could return it.
    open: (task) =>
      keptFrom<HeldHistorySource>(
        (keep) =>
          openNativeHistorySource({ task, kind, slotId, code }, async (source, hold) => {
            keep(copyHistorySource(source, hold.signing));
          }),
        eraseHistorySource,
      ),
    custody: (task, agree) => custody(task, agree, async () => {}),
    load: (task, agree) => custody(task, agree, (owner) => owner.load()),
    // The save compares with custody and reads it back; what it read back is returned (phase 575).
    replace: (task, agree, before, next) =>
      custody(task, agree, async (owner) => {
        await owner.replace(before, next);
        return owner.load();
      }),
  };
}

/** `steps` decides how each storage step reaches the task; since phase 575 accountReceive.ts runs
 * each as its own queued storage task beside sync (historyBesideSync.ts). `access` is the owner's
 * background access, so every request the command sends is paced (phase 578). */
export function runNativeHistoryMaintenance(
  steps: HistoryCommandSteps<SessionTask>,
  slot: Slot,
  command: HistoryMaintenanceCommand,
  access: BackgroundAccess,
) {
  return runHistoryCommand(steps, nativeHistoryStorage(slot), command, access);
}
