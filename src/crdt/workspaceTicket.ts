import type { AdmissionReceipt } from './admission';
import type { CommandValue } from './workspaceCommands';

export interface WorkspaceTicket {
  /** Present on potentially sliced compose tickets. Reads the last durable slice only. */
  readonly savedCardId?: () => string | undefined;
  readonly id: number;
  readonly accepted: Promise<AdmissionReceipt & { readonly value: CommandValue }>;
}

export class UnfinishedCard extends Error {
  constructor(
    readonly remainingText: string,
    readonly retry: () => WorkspaceTicket,
  ) {
    super('Part of this card was saved. Retry to save the remaining text.');
  }
}
