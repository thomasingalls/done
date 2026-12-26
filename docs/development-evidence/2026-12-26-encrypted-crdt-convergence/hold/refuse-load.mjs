// Test-only candidate for the shared replay. Compare every accepted original with what the
// replay already holds, using the application's own identity index, before applying it. Both the
// browser's History command and the generated peers get the same change. No source file changes.
import { registerHooks } from 'node:module';
import assert from 'node:assert/strict';
import './command-load.mjs';
function refuse(source, id) {
  if (!id.endsWith('/src/crdt/historySource.ts')) return source;
  const change = (from, to) => {
    if (source.split(from).length !== 2) throw Error('Missing replay site ' + from);
    source = source.replace(from, () => to);
  };
  change(
    "import { HISTORY_REPLAY_EVENTS, historyReplayTurns } from '../account/historyReplayBound';",
    `import { HISTORY_REPLAY_EVENTS, historyReplayTurns } from '../account/historyReplayBound';
import { ordinaryIdentity } from './ordinaryIdentity';`,
  );
  // Whatever the replay starts from is the first claim. Every branch above has set \`doc\`.
  change(
    '    let checkedSources = 0;\n',
    `    // \`trialUnchecked\` stands for a producer or verifier that does not have the check yet.
    const claim = async (bytes) => globalThis.trialUnchecked || identity.append({ saved: [bytes], originals: [], forks: [] }, () => guard());
    await claim(new Uint8Array(Y.encodeStateAsUpdate(doc)));
    let checkedSources = 0;\n`,
  );
  change(
    '          Y.applyUpdate(doc, bytes);\n        } finally {',
    '          await claim(bytes);\n          Y.applyUpdate(doc, bytes);\n        } finally {',
  );
  change(
    '            Y.applyUpdate(doc, bytes);\n          }\n          context.prefix',
    '            await claim(bytes);\n            Y.applyUpdate(doc, bytes);\n          }\n          context.prefix',
  );
  change(
    '  let doc: YDoc | undefined;\n',
    '  let doc: YDoc | undefined;\n  const identity = ordinaryIdentity();\n',
  );
  change(
    '  } finally {\n    doc?.destroy();\n    for (const key',
    '  } finally {\n    identity.clear();\n    doc?.destroy();\n    for (const key',
  );
  return source;
}
const bundle = new URL(
  '../../../../test/account-membership/retired-device-build.mjs',
  import.meta.url,
).href;
const client = new URL('../../../../test/account-history/client.mjs', import.meta.url).href;
registerHooks({
  load(url, c, next) {
    const out = next(url, c);
    if (url !== bundle && url !== client) return out;
    let s = String(out.source);
    const plugin =
      "{name:'refuse-contradictory-replay',enforce:'pre',transform:" + refuse.toString() + '},';
    const [from, to] =
      url === bundle
        ? ['    plugins: [\n', '    plugins: [\n' + plugin]
        : ["  logLevel: 'error',\n", "  logLevel: 'error',\n  plugins: [" + plugin + '],\n'];
    assert.equal(s.split(from).length, 2, from);
    out.source = s.replace(from, () => to);
    return out;
  },
});
