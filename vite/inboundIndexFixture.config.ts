/** Test-only Worker observations for the past-index browser case, as with the native
 * interior-cut fixture. Ordinary builds never import this configuration.
 *
 * Since phase 567 no history size gates the ledger index, so there is no index ceiling to lower:
 * the build only reports, from the real Worker, each complete check and each continuation the
 * receive owner adopts. For the case's negative control only, `INBOUND_INDEX_CONTROL_BYTES`
 * (1 MiB) re-inserts the removed raw-byte refusal at the continuation; its identity record says
 * so and the case then fails. Every observation is proven byte-exact by inverse replacement. */
import { defineConfig, mergeConfig, type Plugin } from 'vite';
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { resolve } from 'node:path';
import { createHash } from 'node:crypto';
import application from '../vite.config';
export default defineConfig((environment) => {
  const declared = process.env['INBOUND_INDEX_CONTROL_BYTES'],
    control = declared === undefined ? null : Number(declared);
  if (process.env['INBOUND_INDEX_MAX_BYTES'] !== undefined)
    throw Error('Phase 567: there is no index ceiling to lower; use the declared control');
  if (control !== null && control !== 1024 * 1024)
    throw Error('Expected the declared 1 MiB negative-control gate');
  const ledger = 'src/crdt/incrementalAccountLedger.ts',
    owner = 'src/crdt/accountReceive.ts';
  const measured =
    'nativeSeq:records.at(-1)?.seq??0,physicalRows:records.length,physicalBytes:records.reduce((n,r)=>n+r.bytes.length,0)';
  const hooks: [string, string, string][] = [
    [
      owner,
      `          if (incremental && !audit) adoptedIndexes = !!result.indexes;
          return result;`,
      `          if (incremental && !audit) adoptedIndexes = !!result.indexes;
          console.info('native-index-observation:' + JSON.stringify({site:'full-verified',audit,counterV:counter.v,indexed:!!result.indexes,${measured}}));
          return result;`,
    ],
    [
      owner,
      `                  adoptedIndexes = !!result.indexes;
                  return result;`,
      `                  adoptedIndexes = !!result.indexes;
                  console.info('native-index-observation:' + JSON.stringify({site:'extended',counterV:counter.v,indexed:!!result.indexes,${measured}}));
                  return result;`,
    ],
  ];
  const gate = '  if (!old || !added || counter.v !== 2) return;',
    controlled = `  if (!old || !added || counter.v !== 2 || records.reduce((n, r) => n + r.bytes.length, 0) > ${control}) return;`;
  const paths = control === null ? [owner] : [owner, ledger];
  const originals = new Map(paths.map((path) => [path, readFileSync(resolve(path), 'utf8')]));
  const identities: {
    path: string;
    source: string;
    observed: string;
    anchors: number;
    controlChanges: number;
    worker: boolean;
  }[] = [];
  const observer = (worker: boolean): Plugin => ({
    name: 'native-index-observation-only',
    enforce: 'pre',
    transform(source, id) {
      const path = [...originals.keys()].find((p) => id.endsWith('/' + p));
      if (!path) return;
      const original = originals.get(path)!;
      if (source !== original) throw Error('Expected exact index source');
      let observed = original,
        anchors = 0,
        controlChanges = 0;
      const selected = worker ? hooks.filter((h) => h[0] === path) : [];
      for (const [, anchor, replacement] of selected) {
        if (observed.split(anchor).length !== 2)
          throw Error('Expected unique index observation anchor');
        observed = observed.replace(anchor, replacement);
        anchors++;
      }
      if (worker && path === ledger) {
        if (observed.split(gate).length !== 2) throw Error('Expected one exact control anchor');
        observed = observed.replace(gate, controlled);
        controlChanges++;
      }
      let inverse = observed;
      if (controlChanges) inverse = inverse.replace(controlled, gate);
      for (const [, anchor, replacement] of [...selected].reverse()) {
        if (inverse.split(replacement).length !== 2)
          throw Error('Expected unique inverse observation');
        inverse = inverse.replace(replacement, anchor);
      }
      if (inverse !== original) throw Error('Index observation altered an existing check');
      const sha = (s: string) => createHash('sha256').update(s).digest('hex');
      identities.push({
        path,
        source: sha(original),
        observed: sha(observed),
        anchors,
        controlChanges,
        worker,
      });
      if (observed !== source) return observed;
    },
  });
  return mergeConfig(application(environment), {
    worker: { plugins: () => [observer(true)] },
    build: {
      rollupOptions: {
        input: {
          app: 'index.html',
          local: 'local.html',
          continuation: 'test/inbound-continuation/driver.html',
        },
      },
    },
    plugins: [
      {
        name: 'native-index-observation-identities',
        closeBundle() {
          if (!identities.some((i) => i.path === owner && i.worker && i.anchors === hooks.length))
            throw Error('Missing actual index Worker observation');
          if (control !== null && !identities.some((i) => i.path === ledger && i.controlChanges))
            throw Error('Missing actual index Worker control');
          const out = process.env['INBOUND_CONTINUATION_BUILD_RECORD'];
          if (!out) throw Error('Expected declared index identity output');
          mkdirSync(resolve(out, '..'), { recursive: true });
          writeFileSync(
            out,
            JSON.stringify(
              { observe: true, ceiling: 'none', control, inverseByteExact: true, identities },
              null,
              2,
            ) + '\n',
          );
        },
      },
    ],
  });
});
