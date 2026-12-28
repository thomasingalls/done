import { check, refs, Replica, type Writer, type Keys } from "./replica";
import { documentProgram, project, type Command } from "./notes";
import { resolve, names, historyOf, type Proof, type Event } from "./isolation";
import { channel } from "../bridge/basis.mjs";

type State = ReturnType<typeof resolve>;
export function proposal(
  state: State,
  author: Writer,
  command: Command,
  evidenceOnly: readonly string[] = [],
): Event["payload"] {
  const { prior, certs } = state;
  const source = names(prior);
  const observed = historyOf(certs, new Set([...source, ...evidenceOnly]));
  const forks: Proof[] = [];
  for (const ids of state.forks.values()) {
    const touched = ids.find((id) => observed.has(id));
    if (!touched) continue;
    const twin = ids.find((id) => id !== touched)!;
    forks.push(touched < twin ? [touched, twin] : [twin, touched]);
  }
  forks.sort(([l], [r]) => (l < r ? -1 : 1));
  const ctx = { author, prior },
    frame = documentProgram.issue(ctx, command);
  return { source, command, frame, links: refs(ctx, frame), ...(forks.length ? { forks } : {}) };
}

// Trial presentation only. The shared eligibility result cannot on its
// own justify showing an object with a previously valid withdrawal.
// Do not change any admission, sign a new action or discard evidence.
export function read(state: State) {
  const live = project(state.prior);
  const id = live.note?.id;
  if (id) {
    const evidence = state.certs
      .filter(({ event: r }) => {
        const cmd = r.payload.command;
        return cmd.op === "withdraw" && cmd.container === id;
      })
      .map((c) => c.event.id)
      .sort();
    if (evidence.length)
      return {
        body: live.body,
        note: null,
        unresolved: { container: id, evidence },
        withheld: state.prior
          .filter((r) => r.payload.command.op === "write")
          .map((r) => r.id)
          .sort(),
      };
  }
  return { ...live, unresolved: null };
}

export function isolated(keys: Keys = channel()) {
  // Keep the original encrypted transport and deduplication. Reopen copied
  // packets to avoid sharing decrypted or mutable state with the old oracle.
  return (writer: Writer) => {
    const union = new Replica(writer, documentProgram, keys.open, () => {
      throw Error("unused");
    });
    const opened = (): Event[] => union.packets().map((w) => keys.open(w));
    return {
      packets: () => union.packets(),
      receive: (...packets: Buffer[]) => union.receive(...packets),
      state: () => resolve(opened()),
      read: () => read(resolve(opened())),
      edit: (command: Command) => {
        const all = opened(),
          state = resolve(all);
        if (command.op === "write" || command.op === "remove")
          check(read(state).unresolved?.container !== command.container);
        const pos = 1 + state.prior.filter((f) => f.writer === writer).length;
        check(!all.some((e) => e.writer === writer && e.pos >= pos));
        const body = proposal(state, writer, command);
        const wire = keys.seal(writer, pos, body);
        const event: Event = keys.open(wire);
        // Don't publish locally on a disagreement with our own receiver.
        check(resolve([...all, event]).status.get(event.id) === "admit");
        union.receive(wire);
        return { wire, id: event.id };
      },
    };
  };
}
