import releaseConfig from './release.config.mjs';

// Use the same single-worker browser settings with a dedicated manual timing entry.
export default { ...releaseConfig, testMatch: 'steady-writing.spec.mjs' };
