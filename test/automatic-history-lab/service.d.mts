export function startLabService(directory: string, origin: string, port: number): Promise<{
  close(): Promise<void>;
  pid: number | undefined;
}>;
