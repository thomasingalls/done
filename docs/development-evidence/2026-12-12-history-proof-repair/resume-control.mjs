// Reuse the phase 817 generated invalidation case. Dispatch the real page event
// at the same boundary instead of invoking the checked-transition invalidator.
import assert from 'node:assert/strict';
import { registerHooks } from 'node:module';

registerHooks({
  load(url, context, next) {
    const response = next(url, context);
    if (!url.endsWith('/test/account-membership/retired-device-build.mjs')) return response;
    const source = response.source.toString();
    const marker = "current + ' invalidateAuthority(true);'";
    assert.equal(source.split(marker).length, 2);
    return {
      ...response,
      source: source.replace(marker, `current + ' document.dispatchEvent(new Event("resume"));'`),
    };
  },
});
