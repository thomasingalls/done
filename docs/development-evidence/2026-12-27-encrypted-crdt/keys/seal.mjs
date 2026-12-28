// The same with real keys, from node:crypto. X25519, HKDF and ChaCha20-Poly1305 seal, Ed25519 signs.
import { createCipheriv, createDecipheriv, createPrivateKey, createPublicKey, diffieHellman, hkdfSync, sign, verify } from 'node:crypto';

const PRIVATE = Buffer.from('302e020100300506032b656e04220420', 'hex'), PUBLIC = Buffer.from('302a300506032b656e032100', 'hex');
const privateKey = (secret) => createPrivateKey({ key: Buffer.concat([PRIVATE, secret]), format: 'der', type: 'pkcs8' });
const publicKey = (raw) => createPublicKey({ key: Buffer.concat([PUBLIC, raw]), format: 'der', type: 'spki' });
export const publicOf = (secret) => createPublicKey(privateKey(secret)).export({ format: 'der', type: 'spki' }).subarray(12);
export const derive = (secret, ...about) => Buffer.from(hkdfSync('sha256', secret, '', Buffer.concat(about.map((x) => Buffer.from(x))), 32));

const NONCE = Buffer.alloc(12); // Every key below seals one thing only.
export const ENTRY = 48;
/** A signature, and what the message is about. */
export const HEAD = 64 + 20;
/** Bytes of a new secret, sealed to so many keys. */
export const sealSize = (entries) => HEAD + 32 + ENTRY * entries;
/** A public key with the signature that vouches for it. */
export const SIGNED_KEY = 32 + 64;
/** What two keys share, or nothing for one of the few public keys that share nothing with anybody. Eve can sign such a key as her own. */
const share = (mine, theirs) => {
  try {
    return diffieHellman({ privateKey: privateKey(mine), publicKey: publicKey(theirs) });
  } catch {
    return null;
  }
};
const entryKey = (shared, once, to) => derive(shared, 'entry', once, to);
/** Seals a secret to public keys. Nothing in it is chance: whoever knows the secret can make the same bytes again. An entry for a key that
    shares nothing opens for nobody. */
export function seal(secret, publics) {
  const once = derive(secret, 'one-time key'), oncePublic = publicOf(once);
  const entries = publics.map((to) => {
    const c = createCipheriv('chacha20-poly1305', entryKey(share(once, to) ?? derive(secret, 'nobody'), oncePublic, to), NONCE, { authTagLength: 16 });
    return Buffer.concat([c.update(secret), c.final(), c.getAuthTag()]);
  });
  return Buffer.concat([oncePublic, ...entries]);
}
/** Opens whichever entry one of `secrets` fits, or gives null. */
export function open(parcel, secrets) {
  const once = parcel.subarray(0, 32);
  for (const mine of secrets) {
    const shared = share(mine, once);
    if (!shared) return null;
    const key = entryKey(shared, once, publicOf(mine));
    for (let at = 32; at < parcel.length; at += ENTRY) {
      const d = createDecipheriv('chacha20-poly1305', key, NONCE, { authTagLength: 16 }).setAuthTag(parcel.subarray(at + 32, at + ENTRY));
      const secret = d.update(parcel.subarray(at, at + 32));
      try {
        d.final();
        return secret;
      } catch {}
    }
  }
  return null;
}
/** Whether every entry is what it should be, for the public keys that one would seal to oneself. */
export const fits = (parcel, secret, publics) => seal(secret, publics).equals(parcel);

/** The public key of a branch, signed by whoever owns the tree, or that of a device, signed by whose device it is. */
export const signKey = (signer, name, key) => ({ name, key, signature: sign(null, Buffer.concat([Buffer.from(name), key]), signer) });
export const isSigned = (record, by) => record.key.length === 32 && verify(null, Buffer.concat([Buffer.from(record.name), record.key]), by, record.signature);
