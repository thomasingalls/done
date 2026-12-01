import type { Page } from '@playwright/test';

const active = '.day-panel[data-active="true"]';

export async function currentDay(page: Page) {
  const day = await page.locator(active).getAttribute('data-date');
  if (!day || !/^\d{4}-\d{2}-\d{2}$/.test(day)) throw Error('Missing active date');
  return day;
}

export function offsetDay(day: string, offset: number) {
  const date = new Date(day + 'T12:00:00Z');
  date.setUTCDate(date.getUTCDate() + offset);
  return date.toISOString().slice(0, 10);
}

export async function visitDay(page: Page, target: string) {
  let day = await currentDay(page);
  while (day !== target) {
    const forward = day < target;
    const next = offsetDay(day, forward ? 1 : -1);
    // Exercise the product's ordinary day action even while the menu overlays the edge button.
    await page
      .locator(`.day-peek[data-edge="${forward ? 'bottom' : 'top'}"]`)
      .evaluate((button: HTMLButtonElement) => button.click());
    await page.locator(`${active}[data-date="${next}"]`).waitFor({ state: 'attached' });
    day = next;
  }
}

/** Inspect each active day once. Neighbour panels can render the same card during navigation. */
export async function inspectDays(page: Page, days: string[]) {
  const counts = new Map<string, number>();
  for (const day of days) {
    await visitDay(page, day);
    const ids = await page
      .locator(active + ' .card')
      .evaluateAll((cards) =>
        cards.flatMap((card) => (card.textContent ?? '').match(/zq[AB]\d+w/g) ?? []),
      );
    for (const id of ids) counts.set(id, (counts.get(id) ?? 0) + 1);
  }
  return counts;
}
