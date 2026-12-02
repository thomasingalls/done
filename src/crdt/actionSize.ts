/** One action's size refusal, shared by the workspace adapter and the UI. No imports, so the UI
 * can name it without loading the workspace. */

/** Business result of an action whose single change would exceed the admission update limit and
 * that cannot be split. The action is not applied; the queue and sync continue. */
export const TOO_LARGE_FOR_ONE_ACTION = 'too-large-for-one-action';
export const TOO_LARGE_FOR_ONE_ACTION_MESSAGE =
  'That text is too long for one action. Split it into smaller cards, or paste it into a card in parts.';
/** Thrown before admission when one action's input could never be queued; its message is the
 * sentence the person sees. Nothing is queued and nothing changes. */
export class ActionTooLarge extends Error {
  override readonly name = 'ActionTooLarge';
  constructor(message: string = TOO_LARGE_FOR_ONE_ACTION_MESSAGE) {
    super(message);
  }
}
/** Longest text one new compose or paste on this device may carry, in UTF-16 units: 256 KiB of
 * them, lowered from 1,048,576 after the 2026-11-27 release (phase 581). It bounds only the input
 * before it is queued. Text already saved, and writing received from another device or an older
 * build, are never measured against it. */
export const MAX_ACTION_TEXT_UNITS = 256 * 1024;
/** The sentence for a compose or paste over that ceiling. */
export const OVER_TEXT_CEILING_MESSAGE =
  'That text is over 262,144 characters, too long for one action. Split it into smaller cards, or paste it into a card in parts.';
