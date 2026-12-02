import { expect, it } from 'vitest';
import { pendingCards } from '../src/ui/pendingCards';
import type { WorkspaceTicket, WorkspaceCommand } from '../src/crdt/admittedWorkspace';

const done = { date: '2026-12-01', section: 'done' } as const;
const scheduled = { date: '2026-12-02', section: 'scheduled' } as const;
function fixture() {
  const commands: WorkspaceCommand[] = [];
  type Receipt = Awaited<WorkspaceTicket['accepted']>;
  let finish!: (value: Receipt['value']) => void;
  const command = (c: WorkspaceCommand): WorkspaceTicket => {
    commands.push(c);
    return {
      id: commands.length,
      accepted: new Promise<Receipt>((resolve) => {
        finish = (value) => resolve({ id: commands.length, source: 'local', revision: commands.length, slices: 1, value });
      }),
    };
  };
  const cards = pendingCards({command});
  return {
    cards,
    commands,
    finish: async (value: Receipt['value']) => {
      finish(value);
      await Promise.resolve();
    },
  };
}

it('keeps a frozen destination refusal, and only an explicit discard lets the next card go', async () => {
  const f = fixture();
  f.cards.submit(done, 'first');
  f.cards.submit(scheduled, 'second');
  await f.finish(false);
  expect(f.commands).toEqual([{ kind: 'compose', to: done, text: 'first' }]);
  const head = f.cards.read()[0]!;
  expect(head.refusal).toContain('frozen');
  f.cards.discard(head.id + 1);
  expect(f.cards.read().map((c) => c.text)).toEqual(['first', 'second']);
  f.cards.retry(head.id);
  f.cards.retry(head.id);
  expect(f.commands).toHaveLength(2);
  await f.finish(false);
  f.cards.discard(head.id);
  expect(f.commands[2]).toEqual({ kind: 'compose', to: scheduled, text: 'second' });
  await f.finish({ id: 'saved' });
  expect(f.cards.read()).toEqual([]);
});

it('closing the workspace releases every pending text and a late acceptance cannot start another save', async () => {
  const f = fixture();
  f.cards.submit(done, 'old head');
  f.cards.submit(done, 'old tail');
  f.cards.clear();
  await f.finish({ id: 'old' });
  expect(f.cards.read()).toEqual([]);
  expect(f.commands).toHaveLength(1);
});
