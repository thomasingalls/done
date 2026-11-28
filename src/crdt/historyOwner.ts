/** Native binding of the history command (phase 569): the real storage behind each of its steps.
 * Every operation opens what it needs on the task it is given and closes it before returning, so
 * the unlock-derived root never outlives a step. The opening step copies out the generation keys
 * and the signing key the command holds; historyCommand.ts erases them when the command ends. */
import {
  openNativeHistorySource,
  readNativeHistoryLocal,
  type NativeHistoryPin,
} from './membershipSource';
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
import type { ScopedAccess } from '../account/scopedTransport';
import type { YDoc } from './yjs';
import type { SessionTask } from './writeSession';

type Slot = { kind: 'promotion' | 'joined'; slotId: string; code: string };

function nativeHistoryStorage({ kind, slotId, code }: Slot): HistoryCommandStorage<SessionTask> {
  // The authority the source was opened under. This device's own writing is read against it, as it
  // was when that read used the opened source itself. Records and markers only; no key material.
  let pin: NativeHistoryPin | undefined;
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
            pin = hold.pin();
            keep(copyHistorySource(source, hold.signing));
          }),
        eraseHistorySource,
      ),
    custody: (task, agree) => custody(task, agree, async () => {}),
    load: (task, agree) => custody(task, agree, (owner) => owner.load()),
    replace: (task, agree, before, next) =>
      custody(task, agree, (owner) => owner.replace(before, next)),
    local: (task) => {
      if (!pin) throw Error('History source is not open');
      const opened = pin;
      return keptFrom<YDoc>(
        (keep) => readNativeHistoryLocal({ task, kind, slotId, code }, opened, keep),
        (doc) => doc.destroy(),
      );
    },
  };
}

/** `steps` decides how each storage step reaches the task; until the command runs beside sync,
 * accountReceive.ts runs them all on the one task the command holds. */
export function runNativeHistoryMaintenance(
  steps: HistoryCommandSteps<SessionTask>,
  slot: Slot,
  command: HistoryMaintenanceCommand,
  access: ScopedAccess,
) {
  return runHistoryCommand(steps, nativeHistoryStorage(slot), command, access);
}
