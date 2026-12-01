export function startAccountGateway(options: {
  port: number;
  origin: string;
  servicePort: number;
  packaged: string;
  address?: string;
  health?: boolean;
}): Promise<{ port: number; close(): Promise<void> }>;
