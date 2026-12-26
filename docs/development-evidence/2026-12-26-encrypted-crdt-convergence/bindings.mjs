// Bundle in one realm so Yjs class comparisons use the same constructors as admission.
export { Y, hasPendingUpdates, sameDocState } from '../../../src/crdt/yjs.ts';
export { ordinaryIdentity } from '../../../src/crdt/ordinaryIdentity.ts';
export { compareIdentityCoverage } from '../../../src/crdt/identityCoverage.ts';
export { encodeEnvelopeBody } from '../../../account-protocol/envelope.ts';
