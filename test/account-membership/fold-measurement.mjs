// Runs in the generated joined editor. All clocks in one renderer.
export async function foldMeasurement(mode) {
  const d = globalThis.retiredDevice,
    obs = globalThis.retiredObservation;
  const wait = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
  const windows = [],
    keys = [],
    tickets = [],
    decisions = [];
  const started = performance.now();
  const key = () => {
    const at = performance.now(),
      n = d.workspace.read().master.length;
    const ticket = d.workspace
      .text({ kind: 'master' })
      .input({ name: 'insert', text: 'k' }, { ranges: [{ anchor: n, head: n }], main: 0 });
    tickets.push(
      ticket.accepted.then(() => keys.push({ at: at - started, wait: performance.now() - at })),
    );
  };
  globalThis.foldStart = () => {
    windows.push({ start: performance.now() - started });
    if (mode === 'single') key();
    if (mode === 'abort-retry' && windows.length === 1)
      Object.defineProperty(document, 'visibilityState', {
        configurable: true,
        get: () => 'hidden',
      });
    if (mode === 'hide-at-fence')
      setTimeout(
        () =>
          Object.defineProperty(document, 'visibilityState', {
            configurable: true,
            get: () => 'hidden',
          }),
        0,
      );
  };
  globalThis.foldStep = (name) => {
    const w = windows.at(-1);
    if (w && w.end === undefined) (w.steps ??= []).push({ name, at: performance.now() - started });
  };
  globalThis.foldEnd = () => {
    windows.at(-1).end = performance.now() - started;
  };
  let installedAt;
  const attempt = async () => {
    const first = windows.length,
      decision = obs.decisions.length;
    const installed = await globalThis.retiredReceive();
    if (installed) installedAt = performance.now() - started;
    const results = obs.decisions.slice(decision);
    for (const w of windows.slice(first)) w.outcome = results.at(-1);
    decisions.push(results);
  };
  let pumping;
  const drain = () =>
    (pumping ??= (async () => {
      for (let i = 0; i < 8; i++) {
        const step = await globalThis.drainOne();
        if (step.kind !== 'progress') break;
      }
    })().finally(() => {
      pumping = undefined;
    }));
  let lastKey;
  if (mode === 'abort-retry') {
    await attempt();
    if (windows.length !== 1 || windows[0].outcome !== 'hidden')
      throw Error('Expected a visibility abort after entry');
    await wait(5100);
    await attempt();
    if (windows.length !== 1 || installedAt !== undefined) throw Error('Retook fence while hidden');
    Object.defineProperty(document, 'visibilityState', {
      configurable: true,
      get: () => 'visible',
    });
    await wait(5100);
    await attempt();
    await wait(0);
    if (windows.length !== 2 || windows[1].outcome !== 'installed' || installedAt === undefined)
      throw Error('Did not install after visibility recovered');
    return { mode, windows, decisions, keys: 0 };
  }
  if (mode === 'hide-at-fence') {
    if (document.visibilityState !== 'visible') throw Error('Control started hidden');
    await attempt();
    await wait(0);
    if (installedAt !== undefined || windows.length !== 1 || windows[0].outcome !== 'hidden')
      throw Error('Unexpected visibility result: ' + JSON.stringify({ windows, decisions }));
    return { mode, windows, decisions, keys: 0 };
  }
  if (mode === 'known-unsent') {
    key();
    await Promise.all(tickets);
    await d.workspace.whenDurable();
    await wait(350); // Keep the unsent-writing control independent of the typing quiet window.
    await attempt();
    if (installedAt !== undefined || windows.length || !obs.decisions.includes('unsent-writing'))
      throw Error(
        'Unsent writing entered the fold fence: ' + JSON.stringify({ windows, decisions }),
      );
    return { mode, windows, decisions, keys: keys.length };
  }
  if (mode === 'single') await attempt();
  else {
    const typing = (async () => {
      for (let i = 0; i < 600; i++) {
        await wait(Math.max(0, started + i * 100 - performance.now()));
        key();
        lastKey = performance.now() - started;
      }
    })();
    // Check a waiting snapshot at the normal five-second interval. Service calls use
    // the independently authenticated fixture transport. Keep uploads live during typing.
    let probe = started,
      send = started + 1000;
    while (performance.now() - started < 60000 || installedAt === undefined) {
      if (!installedAt && performance.now() >= probe) {
        await attempt();
        probe = performance.now() + 5000;
      }
      if (performance.now() >= send) {
        await drain();
        send = performance.now() + 1000;
      }
      if (performance.now() - started > 100000)
        throw Error('No installation after typing: ' + JSON.stringify(decisions));
      await wait(30);
    }
    await typing;
  }
  await Promise.all(tickets);
  if (
    installedAt === undefined ||
    !keys.length ||
    !d.workspace.read().cards.some((c) => c.id === 'late-card')
  )
    throw Error('Missing installation or accepted key');
  return {
    mode,
    windows,
    decisions: decisions.filter((a) => a.length),
    keys: keys.length,
    maxKeyWait: Math.max(...keys.map((k) => k.wait)),
    firstKeyWait: keys[0].wait,
    afterTyping: lastKey === undefined ? null : Math.max(0, installedAt - lastKey),
    installedAt,
    lastKey,
  };
}
