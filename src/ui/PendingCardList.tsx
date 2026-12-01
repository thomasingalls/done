import { useCallback, useSyncExternalStore } from 'react';
import { renderStatic } from '../editor/staticRender';
import type { ISODate } from '../lib/date';
import type { PendingCards, Submission } from './pendingCards';

function PendingCard({
  card,
  status,
  cards,
}: {
  card: Submission;
  status: string;
  cards: PendingCards;
}) {
  const render = useCallback(
    (host: HTMLDivElement | null) => {
      if (host) renderStatic(host, card.text);
    },
    [card.text],
  );
  return (
    <article className="pending-card" aria-label={status}>
      <div className="card-surface md-render" ref={render} />
      <div className="card-actions">
        <div className="card-action-buttons">
          <span className="card-action pending-card-status">{status}</span>
          {card.refusal && (
            <>
              <button type="button" className="card-action" onClick={() => cards.retry(card.id)}>
                Retry card
              </button>
              <button type="button" className="card-action" onClick={() => cards.discard(card.id)}>
                Discard card
              </button>
            </>
          )}
        </div>
      </div>
      {card.refusal && <p role="status">{card.refusal}</p>}
    </article>
  );
}

export function PendingCardList({
  cards,
  date,
  section,
}: {
  cards: PendingCards;
  date: ISODate;
  section: 'done' | 'scheduled';
}) {
  const rows = useSyncExternalStore(cards.subscribe, cards.read);
  // Compose inserts accepted cards at the front. Saving the oldest submission first
  // therefore replaces the lowest pending row, directly above the previously saved cards.
  return rows
    .filter((r) => r.date === date && r.section === section)
    .reverse()
    .map((card) => (
      <PendingCard
        key={card.id}
        card={card}
        cards={cards}
        status={card.refusal ? 'Not saved' : 'Waiting to save'}
      />
    ));
}
