import { workspacePendingCards } from '../src/ui/pendingCards';
import { PendingCardList } from '../src/ui/PendingCardList';
// Phase 548: when an action is refused for too much text, the page says so, the compose field
// keeps its text and nothing claims storage is at fault.
import { act } from 'react';
import { createRoot } from 'react-dom/client';
import { EditorSelection } from '@codemirror/state';
import { afterEach, expect, it, vi } from 'vitest';
import { WorkspaceUiProvider, useWorkspaceUi } from '../src/ui/workspaceUi';
import { Collection } from '../src/ui/Collection';
import { UnfinishedCard } from '../src/crdt/admittedWorkspace';
import { Compose } from '../src/ui/Compose';
import { createAdmittedEditor } from '../src/editor/admittedEditor';
import type { AdmittedWorkspace } from '../src/crdt/admittedWorkspace';
import type { AdmittedTextSurface } from '../src/editor/admittedText';
import type { AdmissionStatus } from '../src/crdt/admission';
import {
  ActionTooLarge,
  OVER_TEXT_CEILING_MESSAGE,
  TOO_LARGE_FOR_ONE_ACTION,
  TOO_LARGE_FOR_ONE_ACTION_MESSAGE,
} from '../src/crdt/actionSize';

const cleanups: (() => void | Promise<void>)[] = [];
afterEach(async () => {
  while (cleanups.length) await cleanups.pop()?.();
});
const active: AdmissionStatus = {
  state: 'active',
  revision: 0,
  pendingItems: 0,
  pendingBytes: 0,
  reservedBytes: 0,
  durable: true,
  pressure: null,
};
const workspaceWith = (command: AdmittedWorkspace['command']) =>
  ({
    status: active,
    read: () => ({ master: '' }),
    onStatus: () => () => {},
    subscribe: () => () => {},
    retry: vi.fn(),
    discardPending: vi.fn(),
    command: vi.fn(command),
  }) as unknown as AdmittedWorkspace;
const render = async (workspace: AdmittedWorkspace, collection = false) => {
  (globalThis as { IS_REACT_ACT_ENVIRONMENT?: boolean }).IS_REACT_ACT_ENVIRONMENT = true;
  const host = document.createElement('div');
  document.body.append(host);
  const root = createRoot(host);
  function Field() {
    const { pendingCards } = useWorkspaceUi();
    if (collection)
      return (
        <Collection
          date="2026-09-08"
          section="done"
          active
          frozen={false}
          focusCard={null}
          onFocusCard={() => {}}
          onLeaveCard={() => {}}
        />
      );
    return (
      <>
        <PendingCardList cards={pendingCards} date="2026-09-08" section="done" />
        <Compose
          placeholder="What got done?"
          onSubmit={(text) => pendingCards.submit({ date: '2026-09-08', section: 'done' }, text)}
        />
      </>
    );
  }
  await act(async () =>
    root.render(
      <WorkspaceUiProvider
        workspace={workspace}
        actorId="test"
        onLock={() => {}}
        registerEditor={() => () => {}}
      >
        <Field />
      </WorkspaceUiProvider>,
    ),
  );
  cleanups.push(async () => {
    await act(async () => root.unmount());
    host.remove();
  });
  const field = host.querySelector('textarea')!;
  return {
    host,
    field,
    async submit(value: string) {
      await act(async () => {
        Object.getOwnPropertyDescriptor(HTMLTextAreaElement.prototype, 'value')!.set!.call(
          field,
          value,
        );
        field.dispatchEvent(new Event('input', { bubbles: true }));
      });
      await act(async () =>
        field.dispatchEvent(
          new KeyboardEvent('keydown', { key: 'Enter', bubbles: true, cancelable: true }),
        ),
      );
      await act(async () => {});
    },
  };
};

// Phase 581: the text ceiling has its own sentence; the other refusals keep the earlier one.
const OVER_CEILING =
  'That text is over 262,144 characters, too long for one action. Split it into smaller cards, or paste it into a card in parts.';
const EARLIER =
  'That text is too long for one action. Split it into smaller cards, or paste it into a card in parts.';
for (const [label, command, sentence] of [
  [
    'a refused action',
    () => ({
      id: 1,
      accepted: Promise.resolve({
        id: 1,
        source: 'local' as const,
        revision: 1,
        slices: 1,
        value: TOO_LARGE_FOR_ONE_ACTION,
      }),
    }),
    EARLIER,
  ],
  [
    'an input the queue could never hold',
    () => {
      throw new ActionTooLarge();
    },
    EARLIER,
  ],
  [
    'an input over the one-action text ceiling',
    () => {
      throw new ActionTooLarge(OVER_TEXT_CEILING_MESSAGE);
    },
    OVER_CEILING,
  ],
] as const)
  it(`${label} keeps the draft and says the text is too long, not that storage failed`, async () => {
    const page = await render(workspaceWith(command as unknown as AdmittedWorkspace['command']));
    await page.submit('a long draft');
    expect(page.field.value).toBe('');
    expect(page.host.querySelector('.pending-card .card-surface')?.textContent).toBe(
      'a long draft',
    );
    expect(page.field.readOnly).toBe(false);
    const status = page.host.querySelector('.pending-card p')?.textContent ?? '';
    expect(status).toContain(sentence);
    expect(status).not.toContain(sentence === EARLIER ? OVER_CEILING : EARLIER);
    expect(status).not.toContain('storage');
    expect(page.host.textContent).not.toContain('Waiting to save');
  });

it('a paste over the text ceiling says its own sentence beside the editor, which keeps its text', async () => {
  const input = vi.fn<AdmittedTextSurface['input']>(() => {
    throw new ActionTooLarge(OVER_TEXT_CEILING_MESSAGE);
  });
  const surface: AdmittedTextSurface = {
    status: active,
    read: () => ({
      text: 'line',
      selection: EditorSelection.single(4).toJSON(),
      undo: 0,
      redo: 0,
    }),
    input,
    subscribe: () => () => {},
    onStatus: () => () => {},
    retry() {},
    discardPending() {},
  };
  const parent = document.createElement('div');
  document.body.append(parent);
  const editor = createAdmittedEditor({ parent, document: surface });
  cleanups.push(() => {
    editor.destroy();
    parent.remove();
  });
  // jsdom has no DataTransfer: a paste event carrying the clipboard's plain text.
  const pasted = 'x'.repeat(262145);
  const paste = new Event('paste', { bubbles: true, cancelable: true });
  Object.defineProperty(paste, 'clipboardData', {
    value: { getData: (type: string) => (type === 'text/plain' ? pasted : '') },
  });
  editor.view.contentDOM.dispatchEvent(paste);
  expect(input).toHaveBeenCalledOnce();
  expect(input.mock.calls[0]![0]).toEqual({ name: 'insert', text: pasted });
  expect(parent.querySelector('[role=status] span')?.textContent).toBe(OVER_CEILING);
  expect(editor.view.state.doc.toString()).toBe('line');
});

it('removing Goals lines refused for too much text says so instead of nothing removed', async () => {
  const input = vi.fn(() => ({
    id: 1,
    accepted: Promise.resolve({ id: 1, value: TOO_LARGE_FOR_ONE_ACTION }),
  }));
  const workspace = {
    ...workspaceWith(() => {
      throw Error('unused');
    }),
    text: () => ({ read: () => ({ text: 'one\ntwo' }), input }),
  } as unknown as AdmittedWorkspace;
  (globalThis as { IS_REACT_ACT_ENVIRONMENT?: boolean }).IS_REACT_ACT_ENVIRONMENT = true;
  const host = document.createElement('div');
  document.body.append(host);
  const root = createRoot(host);
  let result: unknown = 'not run';
  function Remove() {
    const { removeMasterLines } = useWorkspaceUi();
    return (
      <button
        onClick={() =>
          void removeMasterLines([0, 1], { feedback: 'local' }).then((r) => (result = r))
        }
      >
        Remove
      </button>
    );
  }
  await act(async () =>
    root.render(
      <WorkspaceUiProvider
        workspace={workspace}
        actorId="test"
        onLock={() => {}}
        registerEditor={() => () => {}}
      >
        <Remove />
      </WorkspaceUiProvider>,
    ),
  );
  cleanups.push(async () => {
    await act(async () => root.unmount());
    host.remove();
  });
  await act(async () => host.querySelector('button')!.click());
  await act(async () => {});
  expect(input).toHaveBeenCalledOnce();
  expect(result).toBeUndefined();
  expect(host.querySelector('.workspace-status')?.textContent).toContain(
    TOO_LARGE_FOR_ONE_ACTION_MESSAGE,
  );
});

it('an editor action refused for too much text says so and stays editable', async () => {
  const input = vi.fn<AdmittedTextSurface['input']>(() => ({
    id: 1,
    accepted: Promise.resolve({
      id: 1,
      source: 'local',
      revision: 1,
      slices: 1,
      value: TOO_LARGE_FOR_ONE_ACTION,
    } as never),
  }));
  const surface: AdmittedTextSurface = {
    status: active,
    read: () => ({
      text: 'line',
      selection: EditorSelection.single(0).toJSON(),
      undo: 1,
      redo: 1,
    }),
    input,
    subscribe: () => () => {},
    onStatus: () => () => {},
    retry() {},
    discardPending() {},
  };
  const parent = document.createElement('div');
  document.body.append(parent);
  const editor = createAdmittedEditor({ parent, document: surface });
  cleanups.push(() => {
    editor.destroy();
    parent.remove();
  });
  editor.view.contentDOM.dispatchEvent(
    new KeyboardEvent('keydown', { key: 'y', ctrlKey: true, bubbles: true, cancelable: true }),
  );
  expect(input).toHaveBeenCalled();
  await Promise.resolve();
  await Promise.resolve();
  // The message, beside the editor's Retry/Discard buttons, which stay hidden.
  const message = parent.querySelector('[role=status] span')?.textContent ?? '';
  expect(message).toBe(TOO_LARGE_FOR_ONE_ACTION_MESSAGE);
  for (const button of parent.querySelectorAll('[role=status] button'))
    expect((button as HTMLButtonElement).hidden).toBe(true);
});

it('keeps refused and queued cards across provider replacement until the owner closes', async () => {
  const workspace = workspaceWith(() => {
    throw new ActionTooLarge();
  });
  const listeners = new Set<(status: AdmissionStatus) => void>();
  workspace.onStatus = (listen) => {
    listeners.add(listen);
    return () => {
      listeners.delete(listen);
    };
  };
  const page = await render(workspace);
  await page.submit('refused head');
  await page.submit('later card');
  const ownerQueue = workspacePendingCards(workspace);
  await cleanups.pop()!();
  const returned = await render(workspace);
  expect(
    [...returned.host.querySelectorAll('.pending-card .card-surface')].map((el) => el.textContent),
  ).toEqual(['later card', 'refused head']);
  expect(workspace.command).toHaveBeenCalledTimes(1);
  await act(async () => {
    for (const listener of [...listeners]) listener({ ...active, state: 'closing' });
  });
  expect(ownerQueue.read()).toEqual([]);
  expect(workspacePendingCards(workspace)).toBe(ownerQueue);
  expect(returned.host.querySelector('.pending-card')).toBeNull();
});

it('renders a durable prefix as one non-editable pending card, then exposes the saved prefix on discard', async () => {
  let saved: string | undefined, fail!: (cause: Error) => void;
  const workspace = workspaceWith(() => ({
    id: 1,
    savedCardId: () => saved,
    accepted: new Promise((_, no) => {
      fail = no;
    }),
  }));
  const listeners = new Set<() => void>();
  workspace.subscribe = (cb) => {
    listeners.add(cb);
    return () => {
      listeners.delete(cb);
    };
  };
  const date = '2026-09-08',
    id = 'split';
  workspace.read = () =>
    ({
      master: '',
      days: [{ date, done: saved ? [id] : [], next: [], scheduled: [] }],
      cards: saved
        ? [
            {
              id,
              text: 'prefix',
              author: 'test',
              origin: null,
              location: { date, section: 'done' },
            },
          ]
        : [],
      actors: [],
      undo: 0,
      redo: 0,
      settings: { rolloverHour: 0 },
      deviceName: 'test',
      deviceId: 'dev',
      deviceLabels: {},
    }) as ReturnType<AdmittedWorkspace['read']>;
  const page = await render(workspace, true);
  await page.submit('prefix and suffix');
  await act(async () => {
    saved = id;
    for (const cb of listeners) cb();
  });
  expect(page.host.querySelectorAll('.pending-card')).toHaveLength(1);
  expect(page.host.querySelector('.card[data-card]')).toBeNull();
  expect(
    page.host.querySelector('.pending-card[data-card="split"] .card-surface')?.textContent,
  ).toBe('prefix and suffix');
  await act(async () =>
    fail(
      new UnfinishedCard(' and suffix', () => {
        throw Error('unused');
      }),
    ),
  );
  const partial = page.host.querySelector('.pending-card')!;
  expect(partial.getAttribute('aria-label')).toBe('Partly saved');
  const discard = [...partial.querySelectorAll('button')].find(
    (b) => b.textContent === 'Discard remaining text',
  )!;
  await act(async () => discard.click());
  expect(page.host.querySelector('.pending-card')).toBeNull();
  expect(page.host.querySelector('.card[data-card="split"] .card-surface')?.textContent).toBe(
    'prefix',
  );
});
