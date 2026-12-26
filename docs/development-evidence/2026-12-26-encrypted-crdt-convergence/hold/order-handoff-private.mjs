import { handoff } from './order-handoff.mjs';
export const check = (env) => handoff(env, false);
