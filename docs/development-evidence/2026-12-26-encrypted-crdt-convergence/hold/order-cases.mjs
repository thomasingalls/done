import assert from 'node:assert/strict';
// The fixture encodes a document's whole delete set with every delta, unlike the application,
// which captures one transaction. Give each edit a document holding only what it depends on.
export function writer(env) {
  const { t, Y, send } = env;
  const seed = Y.encodeStateAsUpdate(env.source);
  return async (role, n, id, needs, op) => {
    const doc = new Y.Doc({ gc: false });
    t.after(() => doc.destroy());
    for (const u of [seed, ...needs]) Y.applyUpdate(doc, u);
    assert(!doc.store.clients.has(id));
    doc.clientID = id;
    const vector = Y.encodeStateVector(doc);
    await send(role, n, () => op(doc.getText('master')), doc);
    return Y.encodeStateAsUpdate(doc, vector);
  };
}
// Repeat manual turns until the owner stops reporting work. Returns the last result.
export async function drain(step, publisher) {
  for (let i = 0; i < 12; i++) {
    const { kind } = await step(publisher);
    if (!['progress', 'yielded', 'idle'].includes(kind)) return kind;
  }
  throw Error('did not settle');
}
