import type { Bytes } from './custodyCrypto';
import type { InstalledHistory, verifyHistoryInstall } from './historyInstall';
import { sameBytes } from './verifiedRecords';

type VerifiedInstall = Awaited<ReturnType<typeof verifyHistoryInstall>>;

/** One receive operation, owned by this opening. Only a completed verifyHistoryInstall can be
 * saved by the caller. The retained bytes are private, and consuming or discarding is one-shot. */
export function createPreparedHistoryFold(signal: AbortSignal) {
  let held:
    | {
        bytes: Bytes;
        authority: object;
        previous: InstalledHistory | undefined;
        allowDuplicate: boolean;
        result: VerifiedInstall;
      }
    | undefined;
  const clear = () => {
    held?.result.update.fill(0);
    held?.bytes.fill(0);
    held = undefined;
    signal.removeEventListener('abort', clear);
  };
  return {
    // Transfer ownership of result on success. No durable or transport representation.
    keep(
      bytes: Bytes,
      authority: object,
      previous: InstalledHistory | undefined,
      allowDuplicate: boolean,
      result: VerifiedInstall,
    ) {
      clear();
      signal.throwIfAborted();
      held = {
        bytes: bytes.slice(),
        authority,
        previous: previous && { ...previous },
        allowDuplicate,
        result,
      };
      signal.addEventListener('abort', clear, { once: true });
    },
    take(
      bytes: Bytes,
      authority: object,
      previous: InstalledHistory | undefined,
      allowDuplicate: boolean,
    ) {
      const entry = held;
      if (
        !entry ||
        signal.aborted ||
        entry.authority !== authority ||
        entry.previous?.sequence !== previous?.sequence ||
        entry.previous?.hash !== previous?.hash ||
        entry.previous?.receiveCuts !== previous?.receiveCuts ||
        entry.allowDuplicate !== allowDuplicate ||
        !sameBytes(entry.bytes, bytes)
      ) {
        clear();
        return undefined;
      }
      held = undefined;
      signal.removeEventListener('abort', clear);
      entry.bytes.fill(0);
      return entry.result;
    },
    clear,
  };
}
