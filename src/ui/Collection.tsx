/**
 * A collection: Next, Scheduled, or Done (PRD §3, §4).
 *
 * The unit of interaction is the item, so this is where the movement table
 * lives — as *affordances*, since the PRD specifies each flow by difficulty:
 * `Next → Done` is one control on the card, `nothing → Done` is a compose field
 * that is always live, and nothing here can move anything out of the master
 * list, because that flow is deliberately two steps and starts elsewhere.
 *
 * The three-item cap on Next is shown before it is hit. PRD principle 5:
 * constraints are the feature, so the count is part of the surface rather than
 * an error after the fact.
 */

import { useCallback, useEffect, useRef, useSyncExternalStore } from 'react';
import { NEXT_CAP, type Section } from '../crdt/days';
import type { WorkspaceSnapshot } from '../crdt/admittedWorkspace';
import { useWorkspaceUi } from './workspaceUi';
import type { CardHooks } from '../editor/cardCommands';
import { renderStatic } from '../editor/staticRender';
import { addDays, type ISODate } from '../lib/date';
import { Card, type CardAction, type CardReorder } from './Card';
import { PendingCard, PendingCardList } from './PendingCardList';
import { Compose } from './Compose';
import { useCardReorder } from './useCardReorder';

const TITLES: Record<Section, string> = {
  next: 'Next',
  scheduled: 'Scheduled',
  done: 'Done',
};

/** A compacted card has deliberately shed identity and is permanently static. */
const ArchivedCard = ({
  body,
  section,
}: {
  body: string;
  section: Section;
}): React.ReactElement => {
  const host = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (host.current) renderStatic(host.current, body);
  }, [body]);

  return (
    <article className="card" data-section={section} data-frozen="true">
      <div className="card-surface md-render" ref={host} />
    </article>
  );
};

export type CardFocusRequest = { id: string; at: number | 'end' };

export interface CollectionProps {
  date: ISODate;
  section: Section;
  frozen: boolean;
  /** False for a neighbouring day: content renders, nothing edits. */
  active: boolean;
  focusCard: CardFocusRequest | null;
  onFocusCard: (date: ISODate, request: CardFocusRequest) => void;
  onLeaveCard: (id: string) => void;
}

export const Collection = ({
  date,
  section,
  frozen,
  active,
  focusCard,
  onFocusCard,
  onLeaveCard,
}: CollectionProps): React.ReactElement | null => {
  const { snapshot, execute, pendingCards } = useWorkspaceUi();
  const day = snapshot.days.find((value) => value.date === date);
  const ids = day?.[section] ?? [];
  const byId = new Map(snapshot.cards.map((card) => [card.id, card]));
  const cards = ids.flatMap((id) => (byId.get(id) ? [byId.get(id)!] : []));
  const partial = useSyncExternalStore(pendingCards.subscribe, pendingCards.partial);
  const inlineId =
    partial?.date === date &&
    partial.section === section &&
    partial.savedId &&
    ids.includes(partial.savedId)
      ? partial.savedId
      : undefined;
  const archived = day?.archived?.[section] ?? [];
  const nextIsFull = (day?.next.length ?? 0) >= NEXT_CAP;

  const reorder = useCardReorder({
    cards,
    enabled: active && !frozen && cards.length > 1,
  });

  const hooksFor = useCallback(
    (id: string): CardHooks => ({
      split: (at, tailFrom) => {
        void execute({ kind: 'split', id, at, tailFrom }).then((created) => {
          if (typeof created === 'string') onFocusCard(date, { id: created, at: 0 });
        });
        return true;
      },
      mergeBackwards: () => {
        const index = cards.findIndex((card) => card.id === id);
        const previous = index > 0 ? cards[index - 1] : undefined;
        if (!previous || previous.id === inlineId) return null;
        void execute({ kind: 'merge', id }).then((at) => {
          if (typeof at === 'number') onFocusCard(date, { id: previous.id, at });
        });
        return 0;
      },
      leave: () => onLeaveCard(id),
    }),
    [execute, cards, date, onFocusCard, onLeaveCard, inlineId],
  );

  const actionsFor = useCallback(
    (card: WorkspaceSnapshot['cards'][number]): CardAction[] => {
      const id = card.id;

      const done: CardAction = {
        label: 'Done',
        hint: 'Move to Done',
        run: () => void execute({ kind: 'move', id, to: { date, section: 'done' } }),
      };
      const remove: CardAction = {
        label: 'Remove',
        hint: 'Remove this card',
        run: () => void execute({ kind: 'remove', id }),
      };
      const duplicate: CardAction = {
        label: 'Duplicate',
        hint: 'Duplicate to Scheduled',
        run: () => void execute({ kind: 'duplicate', id }),
      };

      if (section === 'next') {
        return [
          done,
          {
            label: 'Later',
            hint: 'Move to Scheduled',
            run: () => void execute({ kind: 'move', id, to: { date, section: 'scheduled' } }),
          },
          {
            label: 'Done for now',
            hint: 'Done for now',
            run: () =>
              void execute({ kind: 'done-for-now', id }).then((created) => {
                if (typeof created === 'string') onFocusCard(date, { id: created, at: 'end' });
              }),
          },
        ];
      }

      if (section === 'scheduled') {
        return [
          done,
          {
            label: 'Next',
            hint: 'Move to Next',
            run: () => void execute({ kind: 'move', id, to: { date, section: 'next' } }),
            disabled: nextIsFull,
          },
          {
            label: 'Tomorrow',
            hint: 'Move to tomorrow',
            run: () =>
              void execute({
                kind: 'move',
                id,
                to: { date: addDays(date, 1), section: 'scheduled' },
              }),
          },
          duplicate,
          remove,
        ];
      }

      return [
        {
          label: 'Next',
          hint: 'Move to Next',
          run: () => void execute({ kind: 'move', id, to: { date, section: 'next' } }),
          disabled: nextIsFull,
        },
        {
          label: 'Later',
          hint: 'Move to Scheduled',
          run: () => void execute({ kind: 'move', id, to: { date, section: 'scheduled' } }),
        },
        duplicate,
        remove,
      ];
    },
    [execute, date, section, nextIsFull, onFocusCard],
  );

  // Writable days keep both quick-entry fields visible, even before the first
  // card. Frozen days can omit an empty Scheduled collection.
  const count = cards.length + archived.length;

  const full = section === 'next' && count >= NEXT_CAP;

  return (
    <section
      className="collection"
      data-section={section}
      data-full={full}
      data-hide-empty={(count === 0 && frozen && section === 'scheduled') || undefined}
    >
      <h2 className="collection-heading">
        <span>{TITLES[section]}</span>
        {section === 'next' && (
          <span className="collection-count" aria-label={`${count} of ${NEXT_CAP}`}>
            {count}/{NEXT_CAP}
          </span>
        )}
      </h2>

      {count === 0 && (
        <p className="collection-empty">
          {section === 'next'
            ? 'The three most important things to focus on next.'
            : section === 'done'
              ? 'Anything you finished counts, planned or unplanned.'
              : 'Things planned for this day.'}
        </p>
      )}
      <div className="card-list" ref={reorder.listRef} data-reordering={reorder.drag !== null}>
        {section !== 'next' && (
          <PendingCardList cards={pendingCards} date={date} section={section} inlineId={inlineId} />
        )}
        {cards.map((card) => {
          const id = card.id;
          if (partial && id === inlineId)
            return <PendingCard key={id} card={partial} cards={pendingCards} inlineId={id} />;
          const cardReorder: CardReorder | undefined = reorder.enabled
            ? {
                dragging: reorder.drag?.id === id,
                offsetY: reorder.drag?.id === id ? reorder.drag.offsetY : 0,
                start: (clientY) => reorder.start(id, clientY),
                move: reorder.move,
                finish: reorder.finish,
                cancel: reorder.cancel,
                moveBy: (offset) => reorder.moveBy(id, offset),
              }
            : undefined;
          return (
            <Card
              key={id}
              card={card}
              section={section}
              frozen={frozen}
              guarded={section === 'done'}
              actions={actionsFor(card)}
              hooks={hooksFor(id)}
              editable={active}
              {...(cardReorder ? { reorder: cardReorder } : {})}
              {...(focusCard?.id === id ? { autoFocusAt: focusCard.at } : {})}
            />
          );
        })}
        {archived.map((body, index) => (
          <ArchivedCard key={`${section}:${index}`} body={body} section={section} />
        ))}
        {reorder.drag && (
          <span
            className="card-drop-indicator"
            aria-hidden="true"
            style={{ '--card-drop-y': `${reorder.drag.indicatorY}px` } as React.CSSProperties}
          />
        )}
      </div>

      {/* Quick entry remains available independently of the card editors. */}
      {section !== 'next' && !frozen && (
        <Compose
          placeholder={section === 'done' ? 'What got done?' : 'What’s scheduled?'}
          onSubmit={(text) => pendingCards.submit({ date, section }, text)}
        />
      )}
    </section>
  );
};
