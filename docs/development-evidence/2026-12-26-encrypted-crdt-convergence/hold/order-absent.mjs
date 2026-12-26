import { absent } from './absent.mjs';
// Judge by the cut alone, leaving out the rule about writing never offered to the service.
export const check = (env) => absent(env, { rule: 'whole', stop: false, hidden: false });
