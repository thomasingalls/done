// Standalone Window cost probe. Only the worker's already-verified recovery input is
// generated. The page uses its normal Web Lock, encrypted localStorage journal and editor.
import { accountLedgerMode } from '../../src/crdt/accountLedgerMode';
import { accountTextMode } from '../../src/crdt/accountTextMode';
import { createRoot } from 'react-dom/client';
import '../../src/styles/index.css';
import { App } from '../../src/ui/App';
import { WorkspaceUiProvider } from '../../src/ui/workspaceUi';
import { createWindowAccountMirror } from '../../src/crdt/windowAccountMirror';
import { openWindowAccountCohort } from '../../src/crdt/accountWorkerCohort';
import { deriveStoreName } from '../../src/crdt/storeName';
import { registerWorkspaceActor } from '../../src/crdt/actors';
import { openTree } from '../../src/crdt/doc';
import { newCard, registerCard, ensureDay, collectionOf } from '../../src/crdt/days';
import { Y } from '../../src/crdt/yjs';
import { createJournalOwner, eraseJournalSnapshot } from '../../src/crdt/journalStore';
import { decodeSourceCapsule, eraseCapsule } from '../../src/crdt/sourceCapture';
import type { OpenedRecord } from '../../src/crdt/contentRecord';
import type { SessionTask } from '../../src/crdt/writeSession';
import type { ISODate } from '../../src/lib/date';

async function open() {
  const count = Number(new URL(location.href).searchParams.get('cards') ?? 12000);
  if (![110, 2048, 12000].includes(count)) throw Error('Unsupported generated size');
  const started = performance.now();
  const scope = {
    slotId: 'account-' + '01'.repeat(16),
    principalId: '02'.repeat(16),
    workspaceId: '03'.repeat(16),
    storeId: '04'.repeat(16),
    rootId: '05'.repeat(16),
  };
  const route = {
    workspace: scope.workspaceId,
    principal: scope.principalId,
    credential: '06'.repeat(16),
    epoch: 1,
    generation: 1,
  };
  const identity = {
    id: scope.principalId,
    actor: { kind: 'human' as const, name: 'Fixture', color: '#e0662f' },
    device: { id: 'fixture', name: 'Fixture' },
  };
  const doc = new Y.Doc({ gc: false }),
    actor = registerWorkspaceActor(doc, identity);
  openTree(doc, actor.origin);
  doc.transact(() => {
    for (let d = 0; d * 100 < count; d++) {
      const date = new Date(Date.UTC(2040, 0, d + 1)).toISOString().slice(0, 10) as ISODate;
      const day = ensureDay(doc, actor.origin, date);
      const ids: string[] = [];
      for (let i = 0; i < Math.min(100, count - d * 100); i++) {
        const id = 'generated-' + d + '-' + i;
        registerCard(
          doc,
          id,
          newCard('Fixture card ' + id, identity.id, { id, createdAt: '2026-09-10T00:00:00Z' }),
          { date, section: 'done' },
        );
        ids.push(id);
      }
      collectionOf(day, 'done')!.push(ids);
    }
  }, actor.origin);
  const bytes = new Uint8Array(Y.encodeStateAsUpdate(doc));
  doc.destroy();
  const provisionMs = performance.now() - started;
  const records: OpenedRecord[] = [{ kind: 'state', gen: 1, seq: 1, bytes }];
  const dbName = await deriveStoreName(scope.principalId, scope.workspaceId);
  const key = crypto.getRandomValues(new Uint8Array(32));
  const journal = createJournalOwner(scope, dbName, 1, key);
  const cohort = await openWindowAccountCohort(scope.slotId, async () => journal.dispose());
  const task: SessionTask = {
    signal: new AbortController().signal,
    step: (f) => f(),
    wait: async (f) => f(),
  };
  const commit = async (values: readonly Uint8Array<ArrayBuffer>[]) => {
    const sequences: number[] = [];
    for (const value of values) {
      const capsule = decodeSourceCapsule(value, route);
      try {
        for (const s of capsule.sources) {
          const seq = records.length + 1;
          records.push({ kind: 'update', gen: 1, seq, bytes: s.bytes.slice() });
          sequences.push(seq);
        }
      } finally {
        eraseCapsule(capsule);
      }
    }
    return { storeId: scope.storeId, generation: 1, sequences };
  };
  let refuseBatch = false;
  const openStarted = performance.now();
  const workspace = await createWindowAccountMirror(
    cohort,
    {
      scope,
      dbName,
      incarnation: cohort.ticket.incarnation,
      generation: 1,
      key,
      previous: [],
      route,
    },
    {
      loadRecovery: async () => ({
        records: records.map((r) => ({ ...r, bytes: r.bytes.slice() })),
        journal: [],
      }),
      appendBatch: async (input) => {
        if (refuseBatch) throw Error('Disposable batch refusal');
        return commit(input.map((r) => r.bytes));
      },
      flushJournal: async () => {
        const entries = journal.snapshot();
        try {
          return await journal.flush(task, entries, (_, values) => commit(values));
        } finally {
          eraseJournalSnapshot(entries);
        }
      },
    },
    { identity },
  );
  const openMs = performance.now() - openStarted;
  createRoot(document.getElementById('root')!).render(
    <WorkspaceUiProvider
      workspace={workspace}
      actorId={identity.id}
      registerEditor={() => () => {}}
      onLock={() => {}}
      accountWorkspace
    >
      <App />
    </WorkspaceUiProvider>,
  );
  Object.assign(globalThis, {
    __denseFixture: {
      fullCardPath:
        accountLedgerMode(import.meta.env['VITE_ACCOUNT_LEDGER']) === 'reference' ||
        accountTextMode(import.meta.env['VITE_ACCOUNT_TEXT_ADMISSION']) === 'account-snapshots',
      provisionMs,
      openMs,
      async refuse() {
        const start = performance.now();
        const result = await workspace.command({
          kind: 'compose',
          to: { date: '2000-01-01', section: 'done' },
          text: 'frozen',
        }).accepted;
        const ms = performance.now() - start;
        if (result.value !== false) throw Error('Frozen destination accepted');
        return ms;
      },
      async storageRefusal() {
        const original = Storage.prototype.setItem;
        const blocked = new Promise<void>((resolve) => {
          const detach = workspace.onStatus((s) => {
            if (s.state === 'blocked') {
              detach();
              resolve();
            }
          });
        });
        refuseBatch = true;
        Storage.prototype.setItem = () => {
          throw new DOMException('Fixture quota', 'QuotaExceededError');
        };
        try {
          const start = performance.now();
          const receipt = workspace.command({
            kind: 'compose',
            to: { date: '2040-01-01', section: 'done' },
            text: 'not saved',
          }).accepted;
          await blocked;
          const ms = performance.now() - start;
          // The blocked notification precedes the finalizer that releases the write lease.
          await new Promise((resolve) => setTimeout(resolve, 0));
          workspace.discardPending();
          await receipt.then(
            () => {
              throw Error('Discard succeeded as a write');
            },
            () => {},
          );
          return ms;
        } finally {
          Storage.prototype.setItem = original;
          refuseBatch = false;
        }
      },
      bytes: bytes.length,
      count: workspace.read().cards.length,
      settle: () => workspace.whenDurable(),
    },
  });
}
void open().catch((e) => {
  document.body.textContent = String(e);
  console.error(e);
});
