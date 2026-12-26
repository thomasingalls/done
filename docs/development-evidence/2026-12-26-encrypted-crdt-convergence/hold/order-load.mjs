// Test-only rule: admit nothing that the last signed service cut does not cover, and compare
// everything inside that cut before admitting any of it. Uses the existing catalog reply and
// ordinary signed reads. No message, record or stored value is added.
import { registerHooks } from 'node:module';
import assert from 'node:assert/strict';
import { fileURLToPath } from 'node:url';
import './load.mjs';

function rule(source, id) {
  const change = (from, to) => {
    if (source.split(from).length !== 2) throw Error('Missing rule site ' + from);
    source = source.replace(from, () => to);
  };
  const body = (fn) => fn.toString().slice(fn.toString().indexOf('{') + 1, -1);
  if (id.endsWith('/src/crdt/contentStore.ts')) {
    async function trialWeigh(task, fresh, project, incoming, hidden, step) {
      const { retentionEvidence, eraseOriginals } = await import('./retentionCoverage');
      const { decodeIdentityFrame, identityOverlap } = await import('./identityCoverage');
      const { readEncryptedBaseline } = await import('./localBaselineStorage');
      const { decodeLocalBaseline } = await import('./localBaselineRecord');
      const { Y } = await import('./yjs');
      const { weigh } = await import(WEIGH);
      const records = await load(task);
      let held, b, claims, view;
      try {
        view = project(records);
        const ctx = await crypt.baseline(task, { ...scope }, await currentCounter(task));
        if (view.anchor) {
          held = await readEncryptedBaseline(
            task,
            baselineOwner(fresh, () => task.step(() => {})),
          );
          b = decodeLocalBaseline(held.baseline.payload);
        }
        const rows = b ? records.filter((r) => r.seq >= b.cut.nextSequence) : records;
        claims = await retentionEvidence(rows, view.census, ctx, step, b);
        return weigh(
          { Y, decode: decodeIdentityFrame, overlap: identityOverlap },
          [...claims.saved, ...claims.originals],
          incoming,
          { hidden: new Set(hidden) },
        );
      } finally {
        if (claims) eraseOriginals(claims);
        eraseVerified(records);
        eraseVerified(b);
        eraseVerified(held);
        eraseVerified(view);
      }
    }
    const site = '    async checkRetainedCheckpoint(';
    change(site, trialWeigh.toString().replace('async function ', 'async ') + ',\n' + site);
    return source;
  }
  if (id.endsWith('/src/crdt/admissionQueue.ts')) {
    // The queue already takes a new writer after a remote update advances its own. Allow the same
    // step earlier: as soon as evidence names an identifier this session could still create.
    const site = '  const promote = (job: InputJob, ';
    change(
      site,
      `  globalThis.trialRotate = (named) => {
    if (!((named.get(writer) ?? 0) > writerClock(canonical, writer))) return false;
    globalThis.fixtureWriter = globalThis.trial.nextWriter;
    writer = newWriterId();
    return true;
  };
${site}`,
    );
    return source;
  }
  if (!id.endsWith('/src/crdt/accountReceive.ts')) return source;
  // Keep the whole signed catalog reply. The product currently reads only its catalog field.
  change(
    '      const catalog = (\n        await network.wait(',
    '      const reply = (\n        await network.wait(',
  );
  change(
    '      ).catalog;\n      stamp.check();',
    '      );\n      const catalog = reply.catalog;\n      trialReply = reply;\n      stamp.check();',
  );
  // The present block also stops the reply this rule reads. `reads` keeps the signed reply coming
  // while a publisher is stopped, and still installs no snapshot.
  change(
    '        stoppedPublishers.size ||\n        !access ||',
    '        (stoppedPublishers.size && !globalThis.trial?.reads) ||\n        !access ||',
  );
  change(
    '      if (skippedHistory === base.authority.head',
    '      if (stoppedPublishers.size) return null;\n      if (skippedHistory === base.authority.head',
  );
  change(
    '  const fetchHistory = () =>',
    '  let trialReply, trialSnapshot;\n  const fetchHistory = () =>',
  );
  // The earlier snapshot check already refuses before a reservation. Remember what it refused.
  change(
    "        promote([]);\n        return { kind: 'trial-withheld' };",
    `        trialSnapshot = {
          latest: trialReply?.catalog.latest,
          heads: structuredClone(result.heads),
          update: result.update.slice(),
        };
        promote([]);
        return { kind: 'trial-withheld' };`,
  );
  function owner() {
    const evidence = () =>
      runNetworkTask(async (network) => {
        const cut = trialReply;
        // Two signed uploads at one position stop all account networking, this reading included.
        if (hasSignedFork() && globalThis.trial.fork !== false) return { kind: 'signed-fork' };
        if (!cut) return { kind: 'no-cut' };
        const capture = () =>
          runCaptureTask(async (task, owned, route) =>
            readState(task, owned, (v) => {
              const spool = v.census.delivery.spool;
              const offered = new Set(
                (spool.origin?.consumed ?? []).map((s) => s.id + ':' + s.index),
              );
              const first = spool.origin?.position ?? 0;
              // Only what this device was told was accepted counts here. A position says that
              // something was uploaded, not what: a copy restored from a backup can have used it.
              // Its own stream is read below, and writing found there is offered after all.
              spool.positions.forEach((p, i) => {
                const position = p.position ?? first + i + 1;
                const sent =
                  globalThis.trial.prepared === 'offered'
                    ? position <= v.delivery.acceptedThrough || v.delivery.submissions.has(position)
                    : position <= v.delivery.acceptedThrough;
                if (sent) for (const s of positionSources(p)) offered.add(s.id + ':' + s.index);
              });
              const own = [];
              for (const [id, bytes] of spool.sources) {
                const capsule = decodeSourceCapsule(bytes, route);
                try {
                  capsule.sources.forEach((s, i) => {
                    if (!offered.has(id + ':' + i)) own.push(s.bytes.slice());
                  });
                } finally {
                  eraseCapsule(capsule);
                }
              }
              // Read this device's own stream too. A copy restored from a backup shares it with the
              // copy that kept writing, and the position alone does not say what was uploaded.
              return {
                own,
                accepted: v.delivery.acceptedThrough,
                installed: v.inbound.installedHistory?.hash,
                peers: cut.heads
                  .filter(
                    (h) =>
                      h.credentialId !== base.publisher.id || globalThis.trial.ownStream !== false,
                  )
                  .map((h) => ({
                    head: h,
                    prefix: { ...publisherState(v.inbound, base, h.credentialId).prefix },
                  })),
              };
            }),
          );
        let local = await capture();
        const { latest } = cut.catalog;
        const quiet = [EMPTY_HISTORY_CHECKPOINT, inheritedHistoryHash, local.installed];
        // The catalog named a snapshot nobody here has examined yet. Its cut is not usable.
        const snapshot = quiet.includes(latest) ? undefined : trialSnapshot;
        if (!quiet.includes(latest) && snapshot?.latest !== latest) return { kind: 'no-snapshot' };
        const incoming = snapshot
          ? [{ publisher: 'snapshot', position: 1, updates: [snapshot.update] }]
          : [];
        const { verifyHistoryPage } = await network.wait(() => import('./accountInbound'));
        for (const { head, prefix } of local.peers) {
          const covered = snapshot?.heads.find((h) => h.credentialId === head.credentialId);
          const from =
            covered && covered.position > prefix.position
              ? {
                  position: covered.position,
                  link: covered.link,
                  observedThrough: covered.position,
                }
              : { ...prefix };
          // `prefix` reads one page of the stream being considered and all of every other one.
          const single =
            globalThis.trial.prefix && head.credentialId === globalThis.fixturePublisher;
          const began = from.position;
          while (from.position < head.position && !(single && from.position > began)) {
            const r = {
              serviceId: base.service.id,
              origin: base.service.origin,
              workspace: base.authority.workspace,
              reader: base.reader.id,
              publisher: head.credentialId,
              lineage: base.authority.lineage,
              head: base.authority.head,
              epoch: base.authority.tip,
              after: from.position,
              limit: 1,
              nonce: hex(random(32)),
              expires: Date.now() + 30000,
              signature: '00'.repeat(64),
            };
            r.signature = hex(
              new Uint8Array(
                await network.wait(() =>
                  subtleFor(network).sign('Ed25519', signer, inboundRequestMessage(r)),
                ),
              ),
            );
            const request = encodeInboundRequest(r);
            const page = await network.wait(() =>
              privateDeliveryPost(
                options.pin,
                access,
                'read-v2',
                request,
                READ_PAGE_LIMIT,
                network.signal,
                () => {},
              ),
            );
            if (!page) return { kind: 'unread', publisher: head.credentialId };
            // Full signature, decryption and link checks. The cut itself is the signed head.
            const v = await verifyHistoryPage(
              { ...publisherContext(base, head.credentialId), prefix: { ...from } },
              request,
              page,
              { position: head.position, link: head.link },
              lifetime(network),
            );
            incoming.push({
              publisher: head.credentialId,
              position: v.position,
              updates: v.updates.map((b) => b.slice()),
              ...(head.credentialId === base.publisher.id ? { own: true, reference: true } : {}),
            });
            Object.assign(from, {
              position: v.position,
              link: v.link,
              observedThrough: v.through,
            });
          }
        }
        // Writing can reach a new device through its handoff before any stream carries it. The same
        // signed reply lists every handoff. Open each with the application's own reader.
        const { Y } = await network.wait(() => import('./yjs'));
        if (globalThis.trial.handoffs !== false) {
          const { openReplacementCheckpoint } = await network.wait(
            () => import('./replacementCheckpoint'),
          );
          const { historyMembershipAt } = await network.wait(
            () => import('../../account-protocol/admissionHistory'),
          );
          for (const ref of cut.sources) {
            // This fixture's reader began from the original handoff, so it holds that one already.
            if (ref.kind === 'original') continue;
            if (ref.kind !== 'replacement') throw Error('Unexpected generated handoff');
            const request = await runCaptureTask(async (task) => {
              await assertCurrent(task);
              const r = parseHistoryExchange({
                v: 1,
                kind: 'history-checkpoint-request',
                workspaceId: base.authority.workspace,
                lineageId: base.authority.lineage,
                epoch: base.authority.tip,
                head: base.authority.head,
                credentialId: base.reader.id,
                nonce: hex(random(32)),
                expiresAt: Date.now() + HISTORY_EXCHANGE_REQUEST_LIFETIME_MS,
                action: 'source',
                payload: ref.head,
                signature: '00'.repeat(64),
              });
              const message = await historyExchangeMessage(r);
              r.signature = hex(
                new Uint8Array(
                  await task.wait(() => subtleFor(task).sign('Ed25519', signer, message)),
                ),
              );
              return r;
            });
            const exchange = createHistoryTransport(
              checkpointAuthority(base),
              access,
              network.signal,
            );
            const page = await network.wait(() => exchange(request));
            if (page.source.ref.hash !== ref.hash) throw Error('Handoff changed');
            const doc = await openReplacementCheckpoint(
              page.source.checkpoint,
              base.generationKey,
              historyMembershipAt(base.history, ref.epoch),
            );
            const { producer } = page.source.checkpoint.manifest;
            incoming.push({
              publisher: 'handoff ' + ref.epoch,
              position: 1,
              updates: [new Uint8Array(Y.encodeStateAsUpdate(doc))],
              reference: true,
              own: producer === base.publisher.id,
            });
            doc.destroy();
          }
        }
        // From here on this session creates nothing the evidence could mean. Then save what was
        // already typed, so the comparison below sees all of it. Typing never has to stop.
        let rotated = false;
        await globalThis.trial.reading?.();
        if (globalThis.trial.nextWriter) {
          const named = new Map();
          const name = (client, end) => named.set(client, Math.max(named.get(client) ?? 0, end));
          for (const { updates } of incoming)
            for (const bytes of updates) {
              const { structs, ds } = Y.decodeUpdate(bytes);
              for (const s of structs)
                if (!(s instanceof Y.Skip)) name(s.id.client, s.id.clock + s.length);
              for (const [client, ranges] of ds.clients)
                for (const r of ranges) name(client, r.clock + r.len);
            }
          rotated = globalThis.trialRotate(named);
          await globalThis.retiredDevice.workspace.whenDurable();
          local = await capture();
        }
        const ownHead = cut.heads.find((h) => h.credentialId === base.publisher.id);
        const hidden = [];
        // Controls only. The first version of this rule dropped the protection for all local
        // writing whenever its own accepted position was ahead of what it knew.
        const relaxed =
          globalThis.trial.ownStream === false &&
          !globalThis.trial.ignoreOwnHead &&
          (ownHead?.position ?? 0) > local.accepted;
        if (!relaxed)
          for (const bytes of local.own)
            for (const s of Y.decodeUpdate(bytes).structs)
              for (let i = 0; i < s.length; i++) hidden.push(s.id.client + ':' + (s.id.clock + i));
        const verdict = await runCaptureTask(async (task, owned) =>
          owned.carrier.trialWeigh(
            task,
            () => assertCurrent(task),
            (records) =>
              verified.read(records, (v) => ({ census: v.census, anchor: v.baseline?.anchor })),
            incoming,
            globalThis.trial.hidden === false ? [] : hidden,
            cpuCheckpoint(task) ?? (() => task.step(() => {})),
          ),
        );
        return {
          kind: 'weighed',
          ...verdict,
          rotated,
          snapshot: !!snapshot,
          heads: Object.fromEntries(cut.heads.map((h) => [h.credentialId, h.position])),
          at: Object.fromEntries(local.peers.map((p) => [p.head.credentialId, p.prefix.position])),
        };
      });
    globalThis.trialEvidence = evidence;
    globalThis.trialStop = (publisher) => stopPublisher(publisher, true);
    globalThis.trialFrontier = (early, later) => {
      if (early)
        trialReply = {
          ...trialReply,
          heads: trialReply.heads.map((h) =>
            h.credentialId === later
              ? h
              : early.heads.find((o) => o.credentialId === h.credentialId),
          ),
        };
      return trialReply;
    };
  }
  const site = '  const prepareRead = async (';
  change(site, body(owner) + '\n' + site);
  // One turn can hold a whole group of reads. Never let it pass the ceiling.
  change(
    '        outstandingAllowance = count;',
    `        const room = globalThis.trialCeiling;
        outstandingAllowance = room && publisher in room ? Math.min(count, room[publisher] - cursor) : count;`,
  );
  // Between discovery and the ordinary sweep of the experiment in phase 870.
  change(
    '        globalThis.trial.sweeps++;',
    `        globalThis.trialCeiling=undefined;
        if(globalThis.trial.rule){
          if(globalThis.trial.between){
            // Control: assemble the cut stream by stream instead of from one signed reply.
            const early=globalThis.trialFrontier();
            await globalThis.trial.between();
            if(globalThis.trial.piecemeal){
              retryHistoryRead();
              await receiveHistory();
              globalThis.trialFrontier(early,globalThis.fixturePublisher);
            }
          }
          const seen=await globalThis.trialEvidence();
          globalThis.trial.seen=seen;
          if(seen.kind==='signed-fork')return {kind:'signed-fork'};
          if(seen.kind!=='weighed'){retryHistoryRead();return {kind:'trial-wait'};}
          if(globalThis.trial.block)
            for(const h of seen.held)
              if(h.reason==='claims'&&h.publisher in seen.at)globalThis.trialStop(h.publisher);
          if(seen.disputed.length&&globalThis.trial.rule==='whole')return {kind:'trial-hold'};
          const next=globalThis.fixturePublisher;
          if(!((seen.ceilings[next]??seen.at[next])>seen.at[next])){
            // Nothing for this publisher inside the cut. Ask for a newer one next time.
            retryHistoryRead();
            return {kind:seen.disputed.length?'trial-hold':'trial-current'};
          }
          globalThis.trialCeiling=seen.ceilings;
          await globalThis.trial.after?.();
        }
        globalThis.trial.sweeps++;`,
  );
  return source;
}
const bundle = new URL(
  '../../../../test/account-membership/retired-device-build.mjs',
  import.meta.url,
).href;
// Vite resolves this inside the bundle, so the application and the randomized test share a file.
const weigh = JSON.stringify(fileURLToPath(new URL('./weigh.mjs', import.meta.url)));
const apply =
  'source=(' +
  rule.toString().replace('import(WEIGH)', () => 'import(' + weigh + ')') +
  ')(source,id);';
function once(s, key, next) {
  assert.equal(s.split(key).length, 2, key);
  return s.replace(key, () => next + key);
}
registerHooks({
  load(url, c, next) {
    const out = next(url, c);
    if (url !== bundle) return out;
    // The store site must precede the earlier loader's return. The receive site must follow
    // every earlier change, because it amends the experiment's own scheduler entry.
    const store = 'if(id.endsWith("/src/crdt/contentStore.ts")) return source;';
    let s = once(String(out.source), store, 'if(id.endsWith("/src/crdt/contentStore.ts"))' + apply);
    s = once(
      s,
      'function add(site,prelude){',
      'if(id.endsWith("/src/crdt/admissionQueue.ts")){' +
        apply +
        'return source;}\nif(id.endsWith("/src/crdt/accountReceive.ts"))' +
        apply +
        '\n',
    );
    out.source = s;
    return out;
  },
});
