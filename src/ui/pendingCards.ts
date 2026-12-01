import {
  UnfinishedCard,
  type WorkspaceTicket,
  type AdmittedWorkspace,
} from '../crdt/admittedWorkspace';
import {
  ActionTooLarge,
  TOO_LARGE_FOR_ONE_ACTION,
  TOO_LARGE_FOR_ONE_ACTION_MESSAGE,
} from '../crdt/actionSize';
import type { ISODate } from '../lib/date';

type Target = { date: ISODate; section: 'done' | 'scheduled' };
export type Submission = Readonly<Target & { id: number; text: string; refusal?: string }>;

// Only the head has an admission ticket. A blocked ticket stays pending across Retry storage.
// A completed refusal keeps its text until the person retries or explicitly discards that card.
export function pendingCards(workspace: Pick<AdmittedWorkspace, 'command'>) {
  let rows: readonly Submission[] = [];
  let serial = 0;
  let running = false;
  let resumeHead: (() => WorkspaceTicket) | undefined;
  const listeners = new Set<() => void>();
  const publish = (next: readonly Submission[]) => {
    rows = next;
    for (const listener of listeners) listener();
  };
  async function save() {
    const head = rows[0];
    if (!head || head.refusal || running) return;
    running = true;
    let refusal: string | undefined;
    let text = head.text;
    let resume = resumeHead;
    try {
      const { value } = await (
        resume
          ? resume()
          : workspace.command({
              kind: 'compose',
              to: { date: head.date, section: head.section },
              text: head.text,
            })
      ).accepted;
      if (value === TOO_LARGE_FOR_ONE_ACTION) refusal = TOO_LARGE_FOR_ONE_ACTION_MESSAGE;
      else if (!value)
        refusal =
          'That action could not be applied. Check the destination and whether the day is frozen.';
    } catch (error) {
      if (error instanceof UnfinishedCard) {
        text = error.remainingText;
        resume = error.retry;
      }
      refusal =
        error instanceof UnfinishedCard || error instanceof ActionTooLarge
          ? error.message
          : 'That action was not saved. Check storage and try again.';
    }
    // Closing or replacing the owner drops the in-memory drafts. A late ticket cannot
    // change the next session or start a second command in the closed workspace.
    if (rows[0] !== head) return;
    running = false;
    resumeHead = refusal ? resume : undefined;
    publish(refusal ? [{ ...head, text, refusal }, ...rows.slice(1)] : rows.slice(1));
    if (!refusal) void save();
  }
  return {
    read: () => rows,
    subscribe(listener: () => void) {
      listeners.add(listener);
      return () => {
        listeners.delete(listener);
      };
    },
    submit(to: Target, text: string) {
      publish([...rows, { ...to, text, id: ++serial }]);
      void save();
    },
    retry(id: number) {
      const head = rows[0];
      if (head?.id !== id || !head.refusal) return;
      const { refusal: _, ...card } = head;
      publish([card, ...rows.slice(1)]);
      void save();
    },
    discard(id: number) {
      if (rows[0]?.id !== id || !rows[0].refusal) return;
      resumeHead = undefined;
      publish(rows.slice(1));
      void save();
    },
    clear() {
      resumeHead = undefined;
      running = false;
      if (rows.length) publish([]);
    },
  };
}

export type PendingCards = ReturnType<typeof pendingCards>;

const queues = new WeakMap<AdmittedWorkspace, PendingCards>();

export function workspacePendingCards(workspace: AdmittedWorkspace): PendingCards {
  const existing = queues.get(workspace);
  if (existing) return existing;
  const cards = pendingCards(workspace);
  queues.set(workspace, cards);
  const detach = workspace.onStatus(({ state }) => {
    if (state === 'closing' || state === 'closed' || state === 'failed') {
      cards.clear();
      queues.delete(workspace);
      detach();
    }
  });
  return cards;
}
