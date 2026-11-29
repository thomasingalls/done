/** A private pre-effect refusal: a receive committed before history reached the storage tail.
 * Since phase 575 no history command throws it: a history write that meets a staged receive
 * handoff waits for its own turn (historyBesideSync.ts) and the command is never run again as a
 * whole. The class stays so a failure that names it keeps its code and sentence. */
export class HistoryReceivePending extends Error {
  constructor() {
    super('Receiving is still settling. Retry history maintenance.');
  }
}
