// Phase 995. One generated, append-only local journal per attempt.
// The local vault key and credentials survive connection resets in this
// harness. No production key storage, quota or crash-durability claim.
import { IDBFactory } from "fake-indexeddb";
import { check, encode } from "./replica";
import { request, continuation, type Scope, type propose } from "./grant";
import { resolve, type Event } from "./isolation";
import { proposal, read } from "./continuation";
import { replay } from "./lifetime";

export type Branch = { original: Buffer[]; base: Buffer[]; draft: Buffer[] };
type RecordBox = { iv: Uint8Array<ArrayBuffer>; data: ArrayBuffer };

export async function journal(scope: Scope) {
  const factory = new IDBFactory(),
    name = "local";
  const key = await crypto.subtle.generateKey({ name: "AES-GCM", length: 256 }, false, [
    "encrypt",
    "decrypt",
  ]);
  function label(pos: number) {
    return new TextEncoder().encode(JSON.stringify(["draft", scope.doc, pos]));
  }
  async function open() {
    return new Promise<IDBDatabase>((ok, fail) => {
      const req = factory.open("attempt", 1);
      req.onupgradeneeded = () => req.result.createObjectStore(name);
      req.onsuccess = () => ok(req.result);
      req.onerror = () => fail(req.error);
    });
  }
  async function put(pos: number, value: unknown, cut: "abort" | "lost" | "ok" = "ok") {
    const iv = crypto.getRandomValues(new Uint8Array(12));
    const data = await crypto.subtle.encrypt(
      { name: "AES-GCM", iv, additionalData: label(pos) },
      key,
      new TextEncoder().encode(JSON.stringify(value)),
    );
    const db = await open();
    try {
      await new Promise<void>((ok, fail) => {
        const tx = db.transaction(name, "readwrite"),
          store = tx.objectStore(name);
        const n = store.count();
        n.onsuccess = () => {
          if (n.result !== pos) {
            tx.abort();
            return;
          }
          store.add({ iv, data }, pos);
          if (cut === "abort") tx.abort();
        };
        tx.oncomplete = () => (cut === "lost" ? fail(Error("lost")) : ok());
        tx.onabort = () => fail(Error("aborted"));
      });
    } finally {
      db.close();
    }
  }
  async function load(): Promise<Branch> {
    const db = await open();
    try {
      const rows = await new Promise<RecordBox[]>((ok, fail) => {
        const req = db.transaction(name).objectStore(name).getAll();
        req.onsuccess = () => ok(req.result);
        req.onerror = () => fail(req.error);
      });
      check(rows.length);
      const [seed, ...suffix] = await Promise.all(
        rows.map(async ({ iv, data }, i) => {
          const bytes = await crypto.subtle.decrypt(
            { name: "AES-GCM", iv, additionalData: label(i) },
            key,
            data,
          );
          return JSON.parse(new TextDecoder().decode(bytes));
        }),
      );
      const unpack = (s: string) => Buffer.from(s, "base64");
      return {
        original: seed.original.map(unpack),
        base: seed.base.map(unpack),
        draft: [seed.first, ...suffix].map(unpack),
      };
    } finally {
      db.close();
    }
  }
  return {
    load,
    create: (original: Buffer[], base: Buffer[], first: Buffer) =>
      put(0, { original: original.map(encode), base: base.map(encode), first: encode(first) }),
    append: (count: number, packet: Buffer, cut?: "abort" | "lost") => {
      check(count >= 1);
      return put(count, encode(packet), cut);
    },
  };
}

// Local only. Never feed this trial status into public admission. Reopen
// and validate the signed, contiguous draft over its original shared base.
function provisional(scope: Scope, branch: Branch) {
  const { base, draft } = branch;
  const first = request(scope, scope.open(draft[0]!));
  const facts = replay(scope, base).facts;
  check(!facts.some((f) => f.writer === "C2"));
  const pending: Event[] = [{ writer: "C2", pos: 1, id: first.id, payload: first.first }];
  for (const wire of draft.slice(1)) {
    const r = scope.open(wire);
    check(r.pos === pending.length + 1);
    pending.push({ writer: "C2", pos: r.pos, id: r.id, payload: continuation(scope, first, r) });
  }
  const state = resolve([...facts, ...pending]);
  check(pending.every((e) => state.status.get(e.id) === "admit"));
  return { first, state, pending };
}
export function localBody(scope: Scope, branch: Branch) {
  return read(provisional(scope, branch).state).body;
}
export function typeOffline(
  scope: Scope,
  branch: Branch,
  holder: ReturnType<typeof propose>,
  text: string,
) {
  const { state, first, pending } = provisional(scope, branch);
  check(first.id === holder.id);
  const body = proposal(state, "C2", { op: "insert", index: read(state).body.length, text });
  const next = holder.next(pending.length + 1, body);
  provisional(scope, { ...branch, draft: [...branch.draft, next] });
  return next;
}
// Explicit release of an already signed suffix. Sending the petition
// to the approver itself reveals the first proposed command to them.
export function release(scope: Scope, branch: Branch, incoming: Buffer[]) {
  const { pending } = provisional(scope, branch);
  const actual = replay(scope, [...branch.base, ...incoming, ...branch.draft]);
  if (!pending.every((e) => actual.state.status.get(e.id) === "admit")) return [];
  return branch.draft.map((w) => Buffer.from(w));
}
