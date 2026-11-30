import assert from 'node:assert/strict';
import * as Y from 'yjs';
function original(value) {
  const d = new Y.Doc({ gc: false });
  try {
    d.clientID = 73;
    d.getText('master').insert(0, value);
    return Y.encodeStateAsUpdate(d);
  } finally { d.destroy(); }
}
const a = original('A'), b = original('BX');
const old = new Y.Doc({gc:false}), reopened = new Y.Doc({gc:false});
try {
  Y.applyUpdate(old,a);
  Y.applyUpdate(old,b);
  assert.equal(old.getText('master').toString(),'AX');
  const before = Y.encodeStateVector(old);
  old.clientID=94;
  old.getText('master').insert(2,'!');
  const local = Y.encodeStateAsUpdate(old,before);
  const result = {beforeUpgrade:old.getText('master').toString()};
  Y.applyUpdate(reopened,a);
  Y.applyUpdate(reopened,local);
  result.withoutSecondEnvelope = reopened.getText('master').toString();
  result.pending = Boolean(reopened.store.pendingStructs);
  assert.deepEqual(result,{beforeUpgrade:'AX!',withoutSecondEnvelope:'A',pending:true});
  console.log(JSON.stringify(result));
} finally {old.destroy();reopened.destroy();}
