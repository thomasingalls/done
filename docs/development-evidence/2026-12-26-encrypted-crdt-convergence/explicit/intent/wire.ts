import { type Atom, make } from './graph';
import { seal, decrypt } from './start';
import { bytes, type Roster } from './closure';
import { type Group } from './invite';
export type Key = Uint8Array<ArrayBuffer>;
type Wire = Uint8Array<ArrayBuffer>;
export const ceiling = 2048;
// The dispatcher receives one already bounded frame per turn. Count transport
// bytes separately from bytes entering the signature verifier.
export async function pack(g: Group, key: Key, who: string, body: unknown): Promise<Wire> {
  const box = await seal(key, ['trial', who], body);
  const blob = [
    who,
    Buffer.from(box.iv).toString('base64'),
    Buffer.from(box.cipher).toString('base64'),
  ];
  const sig = await g.sign(who, blob);
  return bytes([...blob, Buffer.from(sig.signature).toString('base64')]);
}
export async function verify(
  keys: Roster,
  key: Key,
  wire: Wire,
  charged: () => void = () => {},
): Promise<Atom> {
  if (wire.length > ceiling) throw Error('length');
  const own = wire.slice();
  const blob = JSON.parse(new TextDecoder('utf-8', { fatal: true }).decode(own));
  if (!Array.isArray(blob) || blob.length !== 4 || !blob.every((x) => typeof x === 'string'))
    throw Error('frame');
  const [who, iv, cipher, sig] = blob as [string, string, string, string];
  const publicKey = keys.get(who);
  if (!publicKey) throw Error('identity');
  charged();
  if (
    !(await crypto.subtle.verify(
      'Ed25519',
      publicKey,
      new Uint8Array(Buffer.from(sig, 'base64')),
      bytes([who, iv, cipher]),
    ))
  )
    throw Error('signature');
  const raw = (await decrypt(key, ['trial', who], {
    iv: new Uint8Array(Buffer.from(iv, 'base64')),
    cipher: new Uint8Array(Buffer.from(cipher, 'base64')),
  })) as Atom;
  if (!raw || raw.who !== who || !Array.isArray(raw.op) || raw.op.length > 4) throw Error('shape');
  const atom = make(who, raw.stamp, raw.op);
  if (atom.id !== raw.id) throw Error('binding');
  return atom;
}
