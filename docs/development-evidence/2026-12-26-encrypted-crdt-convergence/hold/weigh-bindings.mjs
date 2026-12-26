// One realm, so the decoder and the oracle share Yjs constructors.
export { Y, hasPendingUpdates } from '../../../../src/crdt/yjs.ts';
export {
  decodeIdentityFrame as decode,
  identityOverlap as overlap,
} from '../../../../src/crdt/identityCoverage.ts';
export { ordinaryIdentity } from '../../../../src/crdt/ordinaryIdentity.ts';
export { replayIdentity } from '../../../../src/crdt/replayIdentity.ts';
export { contradictsSaved, isText, reducedIdentity } from '../../../../src/crdt/reducedIdentity.ts';
