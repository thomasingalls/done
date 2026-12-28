import { edit, type Original } from './original';
import type { Authority, Receipt } from './replica';

export function authority(): Authority {
  return {
    scope: 'generated',
    members: ['A', 'B', 'C'],
    grants: new Map([
      [73, 'A'],
      [74, 'B'],
      [75, 'C'],
      [76, 'A'],
    ]),
  };
}

export function row(source: Original, position = 1): Receipt {
  return { publisher: source.publisher, position, source };
}

export function letter(text: string, occurrence = 'restored', publisher = 'A', writer = 73) {
  return edit([], publisher, writer, occurrence, (doc) => doc.getText('body').insert(0, text));
}

export function erase(base: Original[], start = 0, count = 1) {
  return edit(base, 'C', 75, 'erase', (doc) => doc.getText('body').delete(start, count));
}
