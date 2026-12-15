// Opt-in on the generated desktop fixture only. Keep the Window / Worker protocol untouched.
// Match coalesced Window notifications by their existing sequence, never by event proximity.
export function instrumentWindowHints(replace) {
  const before = (anchor, insert) => replace(anchor, insert + '\n' + anchor);
  before('let pending: Omit<WorkspaceHint', 'const labOutgoing = [];');
  before(
    'bytes.fill(0);',
    `
    for (const id of new TextDecoder().decode(bytes).match(/Timing [AB] [0-9]+/g) ?? [])
      labOutgoing.push([id, performance.timeOrigin + performance.now()]);
  `,
  );
  before(
    'await send({',
    `
    if (state.local && globalThis.__labWindowHints)
      globalThis.__labWindowHints.push([sequence, performance.timeOrigin + performance.now(),labOutgoing.splice(0)]);
  `,
  );
}

export function windowTurnProbe() {
  return {
    name: 'generated-window-turns',
    enforce: 'pre',
    transform(code, id) {
      if (!id.endsWith('/src/crdt/workspaceBridge.ts')) return;
      instrumentWindowHints((from, to) => {
        if (code.split(from).length !== 2) throw Error('Window turn anchor drift: ' + from);
        code = code.replace(from, to);
      });
      return { code, map: null };
    },
  };
}

// A single channel in the generated Worker preserves ordering even for equal timestamps.
// These events contain only scheduler state and the page's data-free hint ordinal.
const recorder = `
function labTurn(...fields) {
  const channel = globalThis.__labTurnChannel ??= new BroadcastChannel('generated-card-turns');
  channel.postMessage([performance.timeOrigin+performance.now(),...fields]);
}
`;
export function instrumentTurns(id, replace) {
  const before = (anchor, insert) => replace(anchor, insert + '\n' + anchor);
  const after = (anchor, insert) => replace(anchor, anchor + '\n' + insert);
  if (id.endsWith('/src/crdt/workspaceBridge.ts')) {
    before(
      'if (h.local) for (const fn of local) fn();',
      "if (h.local) labTurn('hint',h.sequence);",
    );
    return recorder;
  }
  if (!id.endsWith('/src/crdt/accountSyncDriver.ts')) return;
  // snapshot() has already applied the live gate, holds, failure and batch rules.
  after(
    'const next = snapshot();',
    `labTurn('state', Date.now(), next.send.nextAttemptAt,
    next.receive.nextAttemptAt, batch?.due ?? null, lanes.send.due ?? null);`,
  );
  after('const currentTurn = ++turn;', `labTurn('grant',currentTurn,name,due.length===2);`);
  before('batch.clear();', `labTurn('allocate',currentTurn);`);
  before('active = undefined;', `labTurn('release',currentTurn);`);
  return recorder;
}

// Runs via Playwright before the disposable app opens. Listen before scheduler creation.
export function observeCardTurns() {
  window.__labWindowHints = [];
  const timeline = [];
  const channel = new BroadcastChannel('generated-card-turns');
  channel.onmessage = ({ data }) => timeline.push(data);
  window.__labSnapshotTurns = () => ({ timeline, hints: window.__labWindowHints });
}
