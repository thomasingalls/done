import Breaks19
/-! **For each of the eighteen laws of `Deciding.Lawful` a way of deciding that is plainly wrong, and that this law alone forbids.** (`near` and `nearby` say one thing of different questions, and count as one here.) So none of them follows from the others. The laws about what a device writes have theirs in
    `RanksBreak`. All of these are one small way of deciding with one thing changed. -/
namespace Ecrdt.One

/-! ## The laws, one by one -/

inductive DecLaw where | entitled | here | near | device | one | idle | quiet | steady | reading | still | somebody | settled | dropped | bound | given | readers | apart
  deriving DecidableEq
def DecLaw.holds (a : Deciding) : DecLaw → Prop
  | .entitled => ∀ {h s w x}, a.counts h s → s.body = .says w → w.takes = some x → a.may h s x
  | .here => ∀ {h s}, a.counts h s → Here h s ∧ s.isWord
  | .near => (∀ {p h k}, Agree p h k → (∀ s, Near p s.part → (a.counts h s ↔ a.counts k s)) ∧
      (∀ r : Record, r.part = p → (∀ x, (a.may h r x ↔ a.may k r x) ∧ (a.out h r x ↔ a.out k r x)) ∧ (a.once h r ↔ a.once k r)) ∧ ∀ w, a.most h w p = a.most k w p ∧ ∀ x, a.now h w p x ↔ a.now k w p x) ∧
      ∀ {p h k}, Agree p h k → ∀ w, (∀ x, a.open_ h w p x ↔ a.open_ k w p x) ∧ ∀ me, a.sealsTo h me w p ↔ a.sealsTo k me w p
  | .device => ∀ {h k}, Agree everywhere h k → ∀ w d, (a.acts h w d ↔ a.acts k w d)
  | .one => ∀ {h r x}, a.may h r x → ¬ a.out h r x
  | .idle => ∀ {h s}, s.isWord → ¬ a.tells h s → ¬ a.counts (.record s :: h) s → (∀ r x, a.may (.record s :: h) r x ↔ a.may h r x) ∧ ∀ w p x, a.now (.record s :: h) w p x ↔ a.now h w p x
  | .quiet => ∀ {h s r x}, s.isWord → ¬ a.say h s r x → (a.may (.record s :: h) r x ↔ a.may h r x) ∧ (a.out (.record s :: h) r x ↔ a.out h r x) ∧ (x = .add → (a.once (.record s :: h) r ↔ a.once h r))
  | .steady => ∀ {h s t}, s.isWord → t ≠ s → (∀ x, ¬ a.say h s t x) → (a.counts (.record s :: h) t ↔ a.counts h t)
  | .reading => ∀ {h s v}, s.body = .says v → v.shows = true → ∀ x, x.sees = false → (∀ r, a.may (.record s :: h) r x → a.may (.record s.mum :: h) r x) ∧ ∀ w p, a.now (.record s :: h) w p x → a.now (.record s.mum :: h) w p x
  | .still => ∀ {h x}, ¬ x.isWord → ¬ a.tells h x → (∀ s, a.counts (.record x :: h) s ↔ a.counts h s) ∧
      (∀ r, (∀ y, (a.may (.record x :: h) r y ↔ a.may h r y) ∧ (a.out (.record x :: h) r y ↔ a.out h r y)) ∧ (a.once (.record x :: h) r ↔ a.once h r)) ∧
      ∀ w p, a.most (.record x :: h) w p = a.most h w p ∧ ∀ y, a.now (.record x :: h) w p y ↔ a.now h w p y
  | .somebody => ∀ h, ∃ w, a.now h w everywhere .manage
  | .settled => ∀ {h s q l}, s.body = .says (.settle q l) → a.counts h s → ∀ later, a.counts (h ++ later) s
  | .dropped => ∀ {h s n}, s.body = .says (.letGo n) → a.counts h s → ∀ later, a.counts (h ++ later) s
  | .bound => ∀ {h s}, s.isWord → ¬ a.tells h s → ¬ a.counts (.record s :: h) s → ∀ w p, a.most (.record s :: h) w p = a.most h w p
  | .given => ∀ {h} {G : Who → Prop}, (∀ w, G w → w ∉ a.first) → (∀ s w, Here h s → Favours h s w → G w → G s.who) → (∀ w p x, G w → (x = .read → ¬ a.anyone p) → ¬ a.now h w p x) ∧ ∀ r x, G r.who → (x = .read → ¬ a.anyone r.part) → ¬ a.may h r x
  | .readers => ∀ {h me w p}, (a.sealsTo h me w p → a.now h w p .read) ∧ (a.now h w p .read → (∀ s, Here h s → s.who ≠ me) → a.sealsTo h me w p)
  | .apart => ∀ {h w p x}, a.open_ h w p x → ∃ s t, Here h s ∧ Here h t ∧ s ≠ t ∧ s.isWord ∧ t.isWord ∧ (s.heeds t ↔ t.heeds s)
/-- These are all of them. -/
theorem lawful_iff (a : Deciding) : a.Lawful ↔ ∀ l : DecLaw, l.holds a :=
  ⟨fun L l => match l with
      | .entitled => L.entitled | .here => L.here | .near => ⟨L.near, L.nearby⟩ | .device => L.device | .one => L.one | .idle => L.idle | .quiet => L.quiet | .steady => L.steady | .reading => L.reading | .still => L.still
      | .somebody => L.somebody | .settled => L.settled | .dropped => L.dropped | .bound => L.bound | .given => L.given | .readers => L.readers | .apart => L.apart,
    fun L => ⟨L .entitled, L .here, (L .near).1, L .device, L .one, L .idle, L .quiet, L .steady, L .reading, L .still, L .somebody, L .settled, L .dropped, L .bound, L .given, (L .near).2, L .apart, L .readers⟩⟩
/-- This law, and no other, forbids it. -/
def Alone (a : Deciding) (l : DecLaw) : Prop := ¬ l.holds a ∧ ∀ k, k ≠ l → k.holds a

/-! ## A small way of deciding

    Alice began the document. She may do everything, her words count, and others have what she gave them. Nothing is ever taken back. -/

/-- Somebody of whom `by_` holds gave them this, here or for every part. -/
def Gave (by_ : Who → Prop) (h : List Fact) (p : Part) (w : Who) (x : Right) : Prop := ∃ s t q, Here h s ∧ Near p s.part ∧ by_ s.who ∧ s.body = .says (.give w x t q)
abbrev gave := Gave (· = 0)
def small : Deciding where
  counts h s := Here h s ∧ s.isWord ∧ s.who = 0
  may h r x := r.who = 0 ∨ gave h r.part r.who x
  out h r x := ¬ (r.who = 0 ∨ gave h r.part r.who x)
  now h w p x := w = 0 ∨ gave h p w x
  acts _ _ _ := True
  once h r := r.who = 0 ∨ gave h r.part r.who .add
  most _ _ _ := 100000
  say _ s _ _ := s.isWord
  tells _ _ := False
  ends _ _ _ _ _ := False
  cites _ _ _ _ := []
  due _ _ _ _ _ := False
section
variable {h k : List Fact} {p : Part} {B : Who → Prop}
theorem here_cons {r s : Record} : Here (.record s :: h) r ↔ (r = s ∧ s.doc = home) ∨ Here h r :=
  ⟨fun ⟨m, d⟩ => (List.mem_cons.mp m).imp (fun e => by cases e; exact ⟨rfl, d⟩) fun m => ⟨m, d⟩, fun x => x.elim (fun ⟨e, d⟩ => by subst e; exact ⟨.head _, d⟩) fun x => ⟨.tail _ x.1, x.2⟩⟩
theorem here_old {r s : Record} (n : r ≠ s) : Here (.record s :: h) r ↔ Here h r := here_cons.trans ⟨fun x => x.resolve_left fun e => n e.1, .inr⟩
theorem gave_near (g : Agree p h k) {w x} : Gave B h p w x ↔ Gave B k p w x := exists_congr fun s => exists_congr fun _ => exists_congr fun _ =>
  ⟨fun ⟨a, n, b⟩ => ⟨⟨(g (.record s) ⟨a.2, n⟩).mp a.1, a.2⟩, n, b⟩, fun ⟨a, n, b⟩ => ⟨⟨(g (.record s) ⟨a.2, n⟩).mpr a.1, a.2⟩, n, b⟩⟩
theorem not_it {x s : Record} (act : ¬ x.isWord) {w : Word} (b : s.body = .says w) : s ≠ x := fun e => act (by subst e; exact ⟨_, b⟩)
/-- One more record leaves this alone, unless it is such a permission itself. -/
theorem gave_more {s : Record} {w x} (no : ¬ (s.doc = home ∧ Near p s.part ∧ B s.who ∧ ∃ t q, s.body = .says (.give w x t q))) : Gave B (.record s :: h) p w x ↔ Gave B h p w x :=
  ⟨fun ⟨r, t, q, a, n, b, c⟩ => (here_cons.mp a).elim (fun ⟨e, d⟩ => (no (e ▸ ⟨e ▸ d, n, b, t, q, c⟩)).elim) fun a => ⟨r, t, q, a, n, b, c⟩, fun ⟨r, t, q, a, b⟩ => ⟨r, t, q, ⟨.tail _ a.1, a.2⟩, b⟩⟩
theorem gave_act {s : Record} (act : ¬ s.isWord) {w x} : Gave B (.record s :: h) p w x ↔ Gave B h p w x := gave_more fun ⟨_, _, _, _, _, e⟩ => act ⟨_, e⟩
theorem gave_up {s : Record} {w x} (g : Gave B h p w x) : Gave B (.record s :: h) p w x := by obtain ⟨r, t, q, a, b⟩ := g; exact ⟨r, t, q, ⟨.tail _ a.1, a.2⟩, b⟩
/-- A word by somebody else, or one that is not for this document. -/
theorem gave_idle {s : Record} (w : s.isWord) (no : ¬ (Here (.record s :: h) s ∧ s.isWord ∧ s.who = 0)) {v x} : gave (.record s :: h) p v x ↔ gave h p v x := gave_more fun ⟨d, _, z, _⟩ => no ⟨⟨.head _, d⟩, w, z⟩
/-- A permission to see something gives nothing else. -/
theorem gave_sees {s r : Record} {v : Word} (b : s.body = .says v) (sh : v.shows = true) {w x} (n : x.sees = false) (g : Gave B (.record s :: h) p w x) : Gave B (.record r :: h) p w x :=
  gave_up ((gave_more fun ⟨_, _, _, _, _, e⟩ => by rw [b] at e; cases e; rw [show Word.shows _ = x.sees from rfl, n] at sh; cases sh).mp g)
end
/-- To whom nobody else gave anything, of whom Alice is none, Alice gave nothing. -/
theorem gave_given {h : List Fact} {G : Who → Prop} (nf : ∀ w, G w → w ∉ small.first) (cl : ∀ s w, Here h s → Favours h s w → G w → G s.who) {w : Who} (gw : G w) : w ≠ 0 ∧ ∀ p x, ¬ gave h p w x :=
  ⟨fun e => nf w gw (e ▸ .head _), fun _ _ ⟨s, _, _, a, _, z, e⟩ => nf _ (cl s w a ⟨_, e, .inl (.inl rfl)⟩ gw) (by rw [show s.who = 0 from z]; exact .head _)⟩
theorem small_lawful : small.Lawful where
  given nf cl := ⟨fun _ _ _ gw _ y => y.elim (gave_given nf cl gw).1 ((gave_given nf cl gw).2 _ _), fun _ _ gw _ y => y.elim (gave_given nf cl gw).1 ((gave_given nf cl gw).2 _ _)⟩
  nearby g _ := ⟨fun _ => .rfl, fun _ => or_congr .rfl (gave_near g)⟩
  readers := ⟨id, fun n _ => n⟩
  apart o := o.elim
  entitled c _ _ := .inl c.2.2
  here c := ⟨c.1, c.2.1⟩
  near g := ⟨fun _ n => and_congr (g.here n) .rfl, fun r e => by cases e; exact ⟨fun _ => ⟨or_congr .rfl (gave_near g), not_congr (or_congr .rfl (gave_near g))⟩, or_congr .rfl (gave_near g)⟩, fun _ => ⟨rfl, fun _ => or_congr .rfl (gave_near g)⟩⟩
  device _ _ _ := .rfl
  one m o := o m
  idle w _ no := ⟨fun _ _ => or_congr .rfl (gave_idle w no), fun _ _ _ => or_congr .rfl (gave_idle w no)⟩
  quiet w no := (no w).elim
  steady w _ no := (no .add w).elim
  reading b sh _ n := ⟨fun _ => Or.imp id (gave_sees b sh n), fun _ _ => Or.imp id (gave_sees b sh n)⟩
  still act _ := ⟨fun _ => and_congr_left fun w => here_old fun e => act (e ▸ w.1), fun _ => ⟨fun _ => ⟨or_congr .rfl (gave_act act), not_congr (or_congr .rfl (gave_act act))⟩, or_congr .rfl (gave_act act)⟩, fun _ _ => ⟨rfl, fun _ => or_congr .rfl (gave_act act)⟩⟩
  somebody _ := ⟨0, .inl rfl⟩
  settled _ c _ := ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, c.2⟩
  dropped _ c _ := ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, c.2⟩
  bound _ _ _ _ _ := rfl
abbrev sL := small_lawful
/-- What was not changed keeps its laws. -/
macro "as_small" : tactic => `(tactic| first | exact sL.entitled | exact sL.here | exact ⟨sL.near, sL.nearby⟩ | exact sL.given | exact sL.readers | exact fun o => o.elim | exact sL.device | exact sL.one | exact sL.idle | exact sL.quiet | exact sL.steady | exact sL.reading | exact sL.still | exact sL.somebody | exact sL.settled | exact sL.dropped | exact sL.bound)

/-! ## One thing changed in it -/

/-- **Everybody's words count**, whoever may say them. So Mallory's list settles the document. -/
def allWords : Deciding := { small with counts := fun h s => Here h s ∧ s.isWord }
theorem entitled_alone : Alone allWords .entitled := by
  refine ⟨fun l => ?_, fun k ne => ?_⟩
  · have := l (h := [.record everyWord.said]) (s := everyWord.said) ⟨⟨.head _, rfl⟩, _, rfl⟩ rfl rfl
    rcases this with e | ⟨s, _, _, x, _, z, _⟩
    · cases e
    · have := x.1; simp at this; subst this; cases z
  cases k
  · exact absurd rfl ne
  · exact id
  · exact ⟨fun g => ⟨fun s n => and_congr (g.here n) .rfl, (sL.near g).2⟩, sL.nearby⟩
  · exact sL.device
  · exact sL.one
  · exact fun w t no => sL.idle w t fun c => no ⟨c.1, w⟩
  · exact sL.quiet
  · exact fun w _ no => (no .add w).elim
  · exact sL.reading
  · exact fun act t => ⟨fun s => and_congr_left fun w => here_old fun e => act (e ▸ w), (sL.still act t).2⟩
  · exact sL.somebody
  · exact fun _ c _ => ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, c.2⟩
  · exact fun _ c _ => ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, c.2⟩
  · exact fun _ _ _ _ _ => rfl
  · exact sL.given
  · exact sL.readers
  · exact fun o => o.elim
/-- **It lets words count that it has not got**, because somebody else said that there were such. -/
def unseen_ : Deciding := { small with counts := fun _ s => s.isWord ∧ s.who = 0 }
theorem here_alone : Alone unseen_ .here := by
  refine ⟨fun l => ?_, fun k ne => ?_⟩
  · have := (l (h := []) (s := { everyWord.said with who := 0 }) ⟨⟨_, rfl⟩, rfl⟩).1.1; cases this
  cases k
  · exact fun c _ _ => .inl c.2
  · exact absurd rfl ne
  · exact ⟨fun g => ⟨fun _ _ => .rfl, (sL.near g).2⟩, sL.nearby⟩
  · exact sL.device
  · exact sL.one
  · exact fun w t no => sL.idle w t fun c => no c.2
  · exact sL.quiet
  · exact fun _ _ _ => .rfl
  · exact sL.reading
  · exact fun act t => ⟨fun _ => .rfl, (sL.still act t).2⟩
  · exact sL.somebody
  · exact fun _ c _ => c
  · exact fun _ c _ => c
  · exact fun _ _ _ _ _ => rfl
  · exact sL.given
  · exact sL.readers
  · exact fun o => o.elim
/-- **What was given in one part holds in every part.** So whether Bob may write here hangs on a part that Carol has never heard of, and she sees something else than Alice does. -/
def GaveAny (h : List Fact) (w : Who) (x : Right) : Prop := ∃ s t q, Here h s ∧ s.who = 0 ∧ s.body = .says (.give w x t q)
def anyPart_ : Deciding := { small with may := fun h r x => r.who = 0 ∨ GaveAny h r.who x, out := fun h r x => ¬ (r.who = 0 ∨ GaveAny h r.who x), now := fun h w _ x => w = 0 ∨ GaveAny h w x, once := fun h r => r.who = 0 ∨ GaveAny h r.who .add, sealsTo := fun h _ w _ => w = 0 ∨ GaveAny h w .read }
theorem any_more {h : List Fact} {s : Record} {w x} (no : ¬ (s.doc = home ∧ s.who = 0 ∧ ∃ t q, s.body = .says (.give w x t q))) : GaveAny (.record s :: h) w x ↔ GaveAny h w x :=
  ⟨fun ⟨r, t, q, a, b, c⟩ => (here_cons.mp a).elim (fun ⟨e, d⟩ => (no (e ▸ ⟨e ▸ d, b, t, q, c⟩)).elim) fun a => ⟨r, t, q, a, b, c⟩, fun ⟨r, t, q, a, b⟩ => ⟨r, t, q, ⟨.tail _ a.1, a.2⟩, b⟩⟩
theorem near_alone : Alone anyPart_ .near := by
  have up : ∀ {h : List Fact} {s : Record} {w x}, GaveAny h w x → GaveAny (.record s :: h) w x := fun ⟨r, t, q, a, b⟩ => ⟨r, t, q, ⟨.tail _ a.1, a.2⟩, b⟩
  have sees : ∀ {h : List Fact} {s r : Record} {v : Word}, s.body = .says v → v.shows = true → ∀ {w x}, x.sees = false → GaveAny (.record s :: h) w x → GaveAny (.record r :: h) w x := fun b sh _ _ n g =>
    up ((any_more fun ⟨_, _, _, _, e⟩ => by rw [b] at e; cases e; rw [show Word.shows _ = Right.sees _ from rfl, n] at sh; cases sh).mp g)
  have act_ : ∀ {h : List Fact} {s : Record}, ¬ s.isWord → ∀ {w x}, GaveAny (.record s :: h) w x ↔ GaveAny h w x := fun act => any_more fun ⟨_, _, _, _, e⟩ => act ⟨_, e⟩
  refine ⟨fun l => ?_, fun k ne => ?_⟩
  · let s : Record := { name := 1, who := 0, part := 2, body := .says (.give 5 .add [] []) }
    have := ((l.1 (p := 1) (h := [.record s]) (k := []) (fun f i => ⟨fun m => by cases List.mem_singleton.mp m; exact i.2.elim nofun nofun, nofun⟩)).2.2 5).2 .add |>.mp (.inr ⟨s, _, _, ⟨.head _, rfl⟩, rfl, rfl⟩)
    rcases this with e | ⟨_, _, _, x, _⟩
    · cases e
    · cases x.1
  cases k
  · exact fun c _ _ => .inl c.2.2
  · exact sL.here
  · exact absurd rfl ne
  · exact sL.device
  · exact fun m o => o m
  · exact fun w _ no => ⟨fun _ _ => or_congr .rfl (any_more fun ⟨d, z, _⟩ => no ⟨⟨.head _, d⟩, w, z⟩), fun _ _ _ => or_congr .rfl (any_more fun ⟨d, z, _⟩ => no ⟨⟨.head _, d⟩, w, z⟩)⟩
  · exact fun w no => (no w).elim
  · exact sL.steady
  · exact fun b sh _ n => ⟨fun _ => Or.imp id (sees b sh n), fun _ _ => Or.imp id (sees b sh n)⟩
  · exact fun act t => ⟨(sL.still act t).1, fun _ => ⟨fun _ => ⟨or_congr .rfl (act_ act), not_congr (or_congr .rfl (act_ act))⟩, or_congr .rfl (act_ act)⟩, fun _ _ => ⟨rfl, fun _ => or_congr .rfl (act_ act)⟩⟩
  · exact fun _ => ⟨0, .inl rfl⟩
  · exact sL.settled
  · exact sL.dropped
  · exact sL.bound
  · exact fun {h G} nf cl => by
      have no : ∀ {w}, G w → ¬ (w = 0 ∨ ∃ x, GaveAny h w x) := fun gw y => y.elim (gave_given nf cl gw).1 fun ⟨_, r, _, _, a, z, e⟩ => (gave_given nf cl (cl r _ a ⟨_, e, .inl (.inl rfl)⟩ gw)).1 z
      exact ⟨fun _ _ x gw _ y => no gw (y.imp id fun y => ⟨x, y⟩), fun _ x gw _ y => no gw (y.imp id fun y => ⟨x, y⟩)⟩
  · exact ⟨id, fun n _ => n⟩
  · exact fun o => o.elim
/-- **A device that was shut out in one part is out everywhere**, but only for those who have that part. The others go on taking what it signs. -/
def shutHere : Deciding := { small with acts := fun h w d => ¬ ∃ s l, Here h s ∧ s.who = w ∧ s.body = .says (.shut d l) }
theorem device_alone : Alone shutHere .device := by
  refine ⟨fun l => ?_, fun k ne => ?_⟩
  · let s : Record := { name := 1, who := 0, part := 2, body := .says (.shut 1 []) }
    exact ((l (h := [.record s]) (k := []) (fun f i => ⟨fun m => by cases List.mem_singleton.mp m; exact i.2.elim nofun nofun, nofun⟩) 0 1).mpr fun ⟨_, _, x, _⟩ => nomatch x.1) ⟨s, [], ⟨.head _, rfl⟩, rfl, rfl⟩
  cases k <;> first | exact absurd rfl ne | as_small
/-- **It says that somebody may, and also that they are shut out.** Whoever asks the second question first refuses what whoever asks the first one accepts. -/
def both_ : Deciding := { small with out := fun _ _ _ => True }
theorem one_alone : Alone both_ .one := by
  refine ⟨fun l => l (h := []) (r := typed) (x := .add) (.inl rfl) trivial, fun k ne => ?_⟩
  cases k
  · exact sL.entitled
  · exact sL.here
  · exact ⟨fun g => ⟨(sL.near g).1, fun r e => ⟨fun x => ⟨(((sL.near g).2.1 r e).1 x).1, .rfl⟩, ((sL.near g).2.1 r e).2⟩, (sL.near g).2.2⟩, sL.nearby⟩
  · exact sL.device
  · exact absurd rfl ne
  · exact sL.idle
  · exact fun w no => (no w).elim
  · exact sL.steady
  · exact sL.reading
  · exact fun act t => ⟨(sL.still act t).1, fun r => ⟨fun y => ⟨(((sL.still act t).2.1 r).1 y).1, .rfl⟩, ((sL.still act t).2.1 r).2⟩, (sL.still act t).2.2⟩
  · exact sL.somebody
  · exact sL.settled
  · exact sL.dropped
  · exact sL.bound
  · exact sL.given
  · exact sL.readers
  · exact fun o => o.elim
/-- **Whoever ends, ends.** Mallory, who may do nothing, signs that Bob is out. The word does not count, and he is out all the same. -/
def Ended_ (h : List Fact) (p : Part) (w : Who) : Prop := ∃ s y l, Here h s ∧ Near p s.part ∧ s.body = .says (.stop w y l)
def anyEnds : Deciding := { small with may := fun h r x => r.who = 0 ∨ gave h r.part r.who x ∧ ¬ Ended_ h r.part r.who, out := fun h r x => ¬ (r.who = 0 ∨ gave h r.part r.who x ∧ ¬ Ended_ h r.part r.who), now := fun h w p x => w = 0 ∨ gave h p w x ∧ ¬ Ended_ h p w, sealsTo := fun h _ w p => w = 0 ∨ gave h p w .read ∧ ¬ Ended_ h p w }
theorem idle_alone : Alone anyEnds .idle := by
  have en_near : ∀ {p : Part} {h k : List Fact} {w}, Agree p h k → (Ended_ h p w ↔ Ended_ k p w) := fun g => exists_congr fun s => exists_congr fun _ => exists_congr fun _ =>
    ⟨fun ⟨a, n, b⟩ => ⟨(g.here n).mp a, n, b⟩, fun ⟨a, n, b⟩ => ⟨(g.here n).mpr a, n, b⟩⟩
  have en_more : ∀ {h : List Fact} {s : Record} {p w}, (∀ y l, s.body ≠ .says (.stop w y l)) → (Ended_ (.record s :: h) p w ↔ Ended_ h p w) := fun no => exists_congr fun r => exists_congr fun y => exists_congr fun l =>
    ⟨fun ⟨a, n, b⟩ => ⟨(here_old fun e => no y l (by rw [← e]; exact b)).mp a, n, b⟩, fun ⟨a, n, b⟩ => ⟨⟨.tail _ a.1, a.2⟩, n, b⟩⟩
  have near : ∀ {p : Part} {h k : List Fact} {w x}, Agree p h k → ((w = 0 ∨ gave h p w x ∧ ¬ Ended_ h p w) ↔ (w = 0 ∨ gave k p w x ∧ ¬ Ended_ k p w)) := fun g => or_congr .rfl (and_congr (gave_near g) (not_congr (en_near g)))
  refine ⟨fun l => ?_, fun k ne => ?_⟩
  · -- Alice lets Bob add something, and Mallory says that he is out.
    let g : Record := { name := 1, who := 0, body := .says (.give 2 .add [] []) }
    let s : Record := { name := 2, who := 5, body := .says (.stop 2 .add []) }
    have here : ∀ {r}, Here [.record g] r → r = g := fun x => by have := x.1; simp at this; exact this
    have := ((l (h := [.record g]) (s := s) ⟨_, rfl⟩ id fun c => nomatch c.2.2).2 2 1 .add).mpr (.inr ⟨⟨g, [], [], ⟨.head _, rfl⟩, .inl rfl, rfl, rfl⟩, fun ⟨r, _, _, x, _, b⟩ => by rw [here x] at b; cases b⟩)
    rcases this with e | ⟨_, no⟩
    · cases e
    · exact no ⟨s, _, _, ⟨.head _, rfl⟩, .inl rfl, rfl⟩
  cases k
  · exact fun c _ _ => .inl c.2.2
  · exact sL.here
  · exact ⟨fun g => ⟨(sL.near g).1, fun r e => (by cases e; exact ⟨fun _ => ⟨near g, not_congr (near g)⟩, or_congr .rfl (gave_near g)⟩), fun _ => ⟨rfl, fun _ => near g⟩⟩, fun g _ => ⟨fun _ => .rfl, fun _ => near g⟩⟩
  · exact sL.device
  · exact fun m o => o m
  · exact absurd rfl ne
  · exact fun w no => (no w).elim
  · exact sL.steady
  · intro h s v b sh x n
    have go : ∀ {p w}, (w = 0 ∨ gave (.record s :: h) p w x ∧ ¬ Ended_ (.record s :: h) p w) → w = 0 ∨ gave (.record s.mum :: h) p w x ∧ ¬ Ended_ (.record s.mum :: h) p w := fun {p w} =>
      Or.imp id (And.imp (gave_sees b sh n) fun q u => q ((en_more fun y l e => by rw [b] at e; cases e; cases sh).mpr ((en_more fun _ _ e => by cases (show Body.says (.heardOf 0) = _ from e)).mp u)))
    exact ⟨fun _ => go, fun _ _ => go⟩
  · intro h x act t
    have go : ∀ {p w y}, (w = 0 ∨ gave (.record x :: h) p w y ∧ ¬ Ended_ (.record x :: h) p w) ↔ (w = 0 ∨ gave h p w y ∧ ¬ Ended_ h p w) := or_congr .rfl (and_congr (gave_act act) (not_congr (en_more fun _ _ e => act ⟨_, e⟩)))
    exact ⟨(sL.still act t).1, fun _ => ⟨fun _ => ⟨go, not_congr go⟩, or_congr .rfl (gave_act act)⟩, fun _ _ => ⟨rfl, fun _ => go⟩⟩
  · exact fun _ => ⟨0, .inl rfl⟩
  · exact sL.settled
  · exact sL.dropped
  · exact sL.bound
  · exact fun nf cl => ⟨fun _ _ _ gw _ y => y.elim (gave_given nf cl gw).1 fun y => (gave_given nf cl gw).2 _ _ y.1, fun _ _ gw _ y => y.elim (gave_given nf cl gw).1 fun y => (gave_given nf cl gw).2 _ _ y.1⟩
  · exact ⟨id, fun n _ => n⟩
  · exact fun o => o.elim
def Cut_ (h : List Fact) (w : Who) (p : Part) : Prop := ∃ s, Here h s ∧ Near p s.part ∧ s.body = .says (.raise w 0)
open Classical in
/-- **Anybody may say how much of anybody's work is kept.** Mallory, who may do nothing, says none of Bob's, and all of it is refused. -/
noncomputable def anyBound : Deciding := { small with most := fun h w p => if Cut_ h w p then 0 else 100000 }
theorem bound_same {h k : List Fact} {w p} (c : Cut_ h w p ↔ Cut_ k w p) : anyBound.most h w p = anyBound.most k w p := by
  by_cases x : Cut_ h w p
  · exact (ite_eq_left x).trans (ite_eq_left (c.mp x)).symm
  · exact (ite_eq_right x).trans (ite_eq_right (mt c.mpr x)).symm
theorem bound_alone : Alone anyBound .bound := by
  refine ⟨fun l => ?_, fun k ne => ?_⟩
  · let s : Record := { name := 1, who := 5, body := .says (.raise 2 0) }
    have := l (h := []) (s := s) ⟨_, rfl⟩ (fun c => c) (fun c => nomatch c.2.2) 2 1
    rw [show anyBound.most [.record s] 2 1 = 0 from ite_eq_left ⟨s, ⟨.head _, rfl⟩, .inl rfl, rfl⟩, show anyBound.most [] 2 1 = 100000 from ite_eq_right fun ⟨_, x, _⟩ => nomatch x.1] at this; cases this
  cases k
  · exact sL.entitled
  · exact sL.here
  · exact ⟨fun g => ⟨(sL.near g).1, (sL.near g).2.1, fun w => ⟨bound_same (exists_congr fun s => ⟨fun ⟨a, n, b⟩ => ⟨(g.here n).mp a, n, b⟩, fun ⟨a, n, b⟩ => ⟨(g.here n).mpr a, n, b⟩⟩), ((sL.near g).2.2 w).2⟩⟩, sL.nearby⟩
  · exact sL.device
  · exact sL.one
  · exact sL.idle
  · exact sL.quiet
  · exact sL.steady
  · exact sL.reading
  · exact fun act t => ⟨(sL.still act t).1, (sL.still act t).2.1, fun w p => ⟨bound_same (exists_congr fun s => ⟨fun ⟨a, b⟩ => ⟨(here_old (not_it act b.2)).mp a, b⟩, fun ⟨a, b⟩ => ⟨⟨.tail _ a.1, a.2⟩, b⟩⟩), ((sL.still act t).2.2 w p).2⟩⟩
  · exact sL.somebody
  · exact sL.settled
  · exact sL.dropped
  · exact absurd rfl ne
  · exact sL.given
  · exact sL.readers
  · exact fun o => o.elim
/-- **It denies that a permission could matter.** Whoever asks whether a word has a say about Bob's record hears no, and the word turns the verdict. -/
def denies : Deciding := { small with say := fun _ _ _ _ => False }
theorem quiet_alone : Alone denies .quiet := by
  refine ⟨fun l => ?_, fun k ne => ?_⟩
  · let s : Record := { name := 1, who := 0, body := .says (.give 5 .add [] []) }
    have := (l (h := []) (s := s) (r := by_5) (x := .add) ⟨_, rfl⟩ id).1.mp (.inr ⟨s, [], [], ⟨.head _, rfl⟩, .inl rfl, rfl, rfl⟩)
    rcases this with e | ⟨_, _, _, x, _⟩
    · cases e
    · cases x.1
  cases k <;> first | exact absurd rfl ne | exact (fun _ ne' _ => and_congr (here_old ne') .rfl) | as_small
/-- **As soon as somebody contradicts themselves, nothing counts that says how things stand.** What was settled goes on, and so do rights. So one person with two phones can suspend all that anybody else had said. -/
def Two (h : List Fact) (p : Part) : Prop := ∃ c d v w, Here h c ∧ Here h d ∧ c.part = p ∧ d.part = p ∧ c.who = d.who ∧ c.body = .says v ∧ d.body = .says w ∧ v.against w = true
def Word.lasting : Word → Bool | .settle .. | .letGo _ | .give .. => true | _ => false
def halts : Deciding := { small with counts := fun h s => Here h s ∧ (∃ w, s.body = .says w ∧ (w.lasting = true ∨ ¬ Two h s.part)) ∧ s.who = 0, say := fun _ s _ _ => ∃ w y t q, s.body = .says (.give w y t q) }
theorem steady_alone : Alone halts .steady := by
  have two_near : ∀ {p q : Part} {h k : List Fact}, Agree p h k → Near p q → (Two h q ↔ Two k q) := fun g n => exists_congr fun c => exists_congr fun d => exists_congr fun v => exists_congr fun w =>
    ⟨fun ⟨x, y, a, b, r⟩ => ⟨(g.here (a ▸ n)).mp x, (g.here (b ▸ n)).mp y, a, b, r⟩, fun ⟨x, y, a, b, r⟩ => ⟨(g.here (a ▸ n)).mpr x, (g.here (b ▸ n)).mpr y, a, b, r⟩⟩
  have two_act : ∀ {h : List Fact} {x : Record} {q}, ¬ x.isWord → (Two (.record x :: h) q ↔ Two h q) := fun act => exists_congr fun c => exists_congr fun d => exists_congr fun v => exists_congr fun w =>
    ⟨fun ⟨x, y, a, b, u, e, f, r⟩ => ⟨(here_old (not_it act e)).mp x, (here_old (not_it act f)).mp y, a, b, u, e, f, r⟩, fun ⟨x, y, r⟩ => ⟨⟨.tail _ x.1, x.2⟩, ⟨.tail _ y.1, y.2⟩, r⟩⟩
  refine ⟨fun l => ?_, fun k ne => ?_⟩
  · let t : Record := { name := 4, who := 0, body := .says (.point []) }
    let s := role 2 1
    have old : halts.counts [.record (role 3 2), .record t] t := ⟨⟨.tail _ (.head _), rfl⟩, ⟨_, rfl, .inr fun ⟨c, d, v, w, x, y, _, _, _, bc, bd, ag⟩ => by
      have dull : ∀ {r v}, Here [.record (role 3 2), .record t] r → r.body = .says v → v = .declare 1 2 none ∨ v = .point [] := fun x e => by have := x.1; simp at this; rcases this with rfl | rfl <;> cases e <;> simp
      rcases dull x bc with rfl | rfl <;> rcases dull y bd with rfl | rfl <;> exact absurd ag (by decide)⟩, rfl⟩
    obtain ⟨_, ⟨w, e, h⟩, _⟩ := (l (h := [.record (role 3 2), .record t]) (s := s) (t := t) ⟨_, rfl⟩ (fun e => nomatch congrArg Record.name e) fun _ ⟨_, _, _, _, e⟩ => nomatch e).mpr old
    cases e; exact h.elim nofun fun n => n ⟨s, role 3 2, _, _, ⟨.head _, rfl⟩, ⟨.tail _ (.head _), rfl⟩, rfl, rfl, rfl, rfl, rfl, rfl⟩
  cases k
  · exact fun c _ _ => .inl c.2.2
  · exact fun c => ⟨c.1, c.2.1.imp fun _ h => h.1⟩
  · exact ⟨fun g => ⟨fun s n => and_congr (g.here n) (and_congr_left fun _ => exists_congr fun w => and_congr_right fun _ => or_congr .rfl (not_congr (two_near g n))), (sL.near g).2⟩, sL.nearby⟩
  · exact sL.device
  · exact sL.one
  · intro h s w _ no
    have gv : ∀ {p v x}, gave (.record s :: h) p v x ↔ gave h p v x := gave_more fun ⟨d, _, z, _, _, e⟩ => no ⟨⟨.head _, d⟩, ⟨_, e, .inl rfl⟩, z⟩
    exact ⟨fun _ _ => or_congr .rfl gv, fun _ _ _ => or_congr .rfl gv⟩
  · intro h s r x _ no
    have gv : ∀ {p v x}, gave (.record s :: h) p v x ↔ gave h p v x := gave_more fun ⟨_, _, _, _, _, e⟩ => no ⟨_, _, _, _, e⟩
    exact ⟨or_congr .rfl gv, not_congr (or_congr .rfl gv), fun _ => or_congr .rfl gv⟩
  · exact absurd rfl ne
  · exact sL.reading
  · exact fun act t => ⟨fun s => ⟨fun ⟨x, ⟨w, e, h⟩, z⟩ => ⟨(here_old (not_it act e)).mp x, ⟨w, e, h.imp id fun n m => n ((two_act act).mpr m)⟩, z⟩, fun ⟨x, ⟨w, e, h⟩, z⟩ => ⟨⟨.tail _ x.1, x.2⟩, ⟨w, e, h.imp id fun n m => n ((two_act act).mp m)⟩, z⟩⟩, (sL.still act t).2⟩
  · exact sL.somebody
  · exact fun b c _ => ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, ⟨_, b, .inl rfl⟩, c.2.2⟩
  · exact fun b c _ => ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, ⟨_, b, .inl rfl⟩, c.2.2⟩
  · exact fun _ _ _ _ _ => rfl
  · exact sL.given
  · exact sL.readers
  · exact fun o => o.elim
/-- **Whoever may read there may write there.** -/
def readWrite (h : List Fact) (p : Part) (w : Who) (x : Right) : Prop := w = 0 ∨ gave h p w x ∨ x = .add ∧ gave h p w .read
def readersWrite : Deciding := { small with may := fun h r x => readWrite h r.part r.who x, out := fun h r x => ¬ readWrite h r.part r.who x, now := fun h w p x => readWrite h p w x, once := fun h r => readWrite h r.part r.who .add }
theorem reading_alone : Alone readersWrite .reading := by
  have cg : ∀ {h k : List Fact} {p w x}, (∀ y, gave h p w y ↔ gave k p w y) → (readWrite h p w x ↔ readWrite k p w x) := fun g => or_congr .rfl (or_congr (g _) (and_congr .rfl (g _)))
  refine ⟨fun l => ?_, fun k ne => ?_⟩
  · let s : Record := { name := 1, who := 0, body := .says (.give 5 .read [] []) }
    have := (l (h := []) (s := s) rfl rfl .add rfl).2 5 1 (.inr (.inr ⟨rfl, s, [], [], ⟨.head _, rfl⟩, .inl rfl, rfl, rfl⟩))
    have no : ∀ x, ¬ gave [.record s.mum] 1 5 x := fun x ⟨r, _, _, a, _, _, e⟩ => by have := a.1; simp at this; subst this; cases e
    rcases this with e | e | ⟨_, e⟩
    · cases e
    · exact no _ e
    · exact no _ e
  cases k
  · exact fun c _ _ => .inl c.2.2
  · exact sL.here
  · exact ⟨fun g => ⟨(sL.near g).1, fun r e => (by cases e; exact ⟨fun _ => ⟨cg fun _ => gave_near g, not_congr (cg fun _ => gave_near g)⟩, cg fun _ => gave_near g⟩), fun _ => ⟨rfl, fun _ => cg fun _ => gave_near g⟩⟩, sL.nearby⟩
  · exact sL.device
  · exact fun m o => o m
  · exact fun w _ no => ⟨fun _ _ => cg fun _ => gave_idle w no, fun _ _ _ => cg fun _ => gave_idle w no⟩
  · exact fun w no => (no w).elim
  · exact sL.steady
  · exact absurd rfl ne
  · exact fun act t => ⟨(sL.still act t).1, fun _ => ⟨fun _ => ⟨cg fun _ => gave_act act, not_congr (cg fun _ => gave_act act)⟩, cg fun _ => gave_act act⟩, fun _ _ => ⟨rfl, fun _ => cg fun _ => gave_act act⟩⟩
  · exact fun _ => ⟨0, .inl rfl⟩
  · exact sL.settled
  · exact sL.dropped
  · exact sL.bound
  · exact fun nf cl => ⟨fun _ _ _ gw _ y => y.elim (gave_given nf cl gw).1 fun y => y.elim ((gave_given nf cl gw).2 _ _) fun y => (gave_given nf cl gw).2 _ _ y.2, fun _ _ gw _ y => y.elim (gave_given nf cl gw).1 fun y => y.elim ((gave_given nf cl gw).2 _ _) fun y => (gave_given nf cl gw).2 _ _ y.2⟩
  · exact ⟨Or.imp id .inl, fun n _ => n.imp id fun y => y.elim id fun y => y.2⟩
  · exact fun o => o.elim
/-- **Whoever may do anything there, and wrote something, may do everything for ever.** Bob may only add. He signs one record, and may change what others wrote. -/
def Wrote (h : List Fact) (p : Part) (w : Who) : Prop := (∃ r, Here h r ∧ Near p r.part ∧ ¬ r.isWord ∧ r.who = w) ∧ ∃ x, x.sees = false ∧ gave h p w x
def writersStay : Deciding := { small with now := fun h w p x => w = 0 ∨ gave h p w x ∨ Wrote h p w, sealsTo := fun h _ w p => w = 0 ∨ gave h p w .read ∨ Wrote h p w }
theorem still_alone : Alone writersStay .still := by
  let g : Record := { name := 1, who := 0, body := .says (.give 5 .add [] []) }
  have wn : ∀ {p : Part} {h k : List Fact} {w}, Agree p h k → (Wrote h p w ↔ Wrote k p w) := fun g => and_congr (exists_congr fun r => ⟨fun ⟨a, n, b⟩ => ⟨(g.here n).mp a, n, b⟩, fun ⟨a, n, b⟩ => ⟨(g.here n).mpr a, n, b⟩⟩) (exists_congr fun _ => and_congr .rfl (gave_near g))
  refine ⟨fun l => ?_, fun k ne => ?_⟩
  · have act : ¬ by_5.isWord := fun ⟨_, e⟩ => nomatch e
    have gv : ∀ {h : List Fact}, .record g ∈ h → gave h 1 5 .add := fun m => ⟨g, [], [], ⟨m, rfl⟩, .inl rfl, rfl, rfl⟩
    have := (((l (h := [.record g]) act id).2.2 5 1).2 .change).mp (.inr (.inr ⟨⟨by_5, ⟨.head _, rfl⟩, .inl rfl, act, rfl⟩, .add, rfl, gv (.tail _ (.head _))⟩))
    have only : ∀ {r}, Here [.record g] r → r = g := fun x => by have := x.1; simp at this; exact this
    rcases this with e | ⟨r, _, _, x, _, _, e⟩ | ⟨⟨r, x, _, nw, _⟩, _⟩
    · cases e
    · rw [only x] at e; cases e
    · exact nw (by rw [only x]; exact ⟨_, rfl⟩)
  cases k
  · exact sL.entitled
  · exact sL.here
  · exact ⟨fun g => ⟨(sL.near g).1, (sL.near g).2.1, fun _ => ⟨rfl, fun _ => or_congr .rfl (or_congr (gave_near g) (wn g))⟩⟩, fun g _ => ⟨fun _ => .rfl, fun _ => or_congr .rfl (or_congr (gave_near g) (wn g))⟩⟩
  · exact sL.device
  · exact sL.one
  · intro h s w t no
    have wd : ∀ {p v}, Wrote (.record s :: h) p v ↔ Wrote h p v := and_congr (exists_congr fun r => ⟨fun ⟨a, b, c, d⟩ => ⟨(here_old fun e => c (by subst e; exact w)).mp a, b, c, d⟩, fun ⟨a, b⟩ => ⟨⟨.tail _ a.1, a.2⟩, b⟩⟩) (exists_congr fun _ => and_congr .rfl (gave_idle w no))
    exact ⟨(sL.idle w t no).1, fun _ _ _ => or_congr .rfl (or_congr (gave_idle w no) wd)⟩
  · exact sL.quiet
  · exact sL.steady
  · exact fun {h s v} b sh x n => ⟨(sL.reading b sh x n).1, fun _ _ => Or.imp id (Or.imp (gave_sees b sh n) fun ⟨⟨r, a, b', c, d⟩, y, sy, gy⟩ => ⟨⟨r, ⟨.tail _ ((here_old fun e => c (by subst e; exact ⟨_, b⟩)).mp a).1, a.2⟩, b', c, d⟩, y, sy, gave_sees b sh sy gy⟩)⟩
  · exact absurd rfl ne
  · exact fun _ => ⟨0, .inl rfl⟩
  · exact sL.settled
  · exact sL.dropped
  · exact sL.bound
  · exact fun nf cl => ⟨fun _ _ _ gw _ y => y.elim (gave_given nf cl gw).1 fun y => y.elim ((gave_given nf cl gw).2 _ _) fun y => (gave_given nf cl gw).2 _ _ y.2.choose_spec.2, (sL.given nf cl).2⟩
  · exact ⟨id, fun n _ => n⟩
  · exact fun o => o.elim
/-- **The last manager can leave.** Alice goes, and nobody can ever let anybody in again. -/
def Left (h : List Fact) (p : Part) : Prop := ∃ s k b, Here h s ∧ Near p s.part ∧ s.who = 0 ∧ s.body = .says (.leave k b)
def mayLeave : Deciding := { small with now := fun h w p x => w = 0 ∧ ¬ Left h p ∨ gave h p w x, sealsTo := fun h _ w p => w = 0 ∧ ¬ Left h p ∨ gave h p w .read }
theorem somebody_alone : Alone mayLeave .somebody := by
  have lf : ∀ {h : List Fact} {s : Record} {p}, (∀ k b, ¬ (s.doc = home ∧ s.who = 0 ∧ s.body = .says (.leave k b))) → (Left (.record s :: h) p ↔ Left h p) := fun no => exists_congr fun r => exists_congr fun k => exists_congr fun b =>
    ⟨fun ⟨a, n, z, e⟩ => ⟨(here_cons.mp a).resolve_left fun ⟨q, d⟩ => no k b ⟨d, q ▸ z, q ▸ e⟩, n, z, e⟩, fun ⟨a, r⟩ => ⟨⟨.tail _ a.1, a.2⟩, r⟩⟩
  have ln : ∀ {p : Part} {h k : List Fact}, Agree p h k → (Left h p ↔ Left k p) := fun g => exists_congr fun r => exists_congr fun _ => exists_congr fun _ => ⟨fun ⟨a, n, b⟩ => ⟨(g.here n).mp a, n, b⟩, fun ⟨a, n, b⟩ => ⟨(g.here n).mpr a, n, b⟩⟩
  refine ⟨fun l => ?_, fun k ne => ?_⟩
  · let s : Record := { name := 1, who := 0, part := everywhere, body := .says (.leave none []) }
    obtain ⟨w, ⟨_, n⟩ | ⟨r, _, _, a, _, _, e⟩⟩ := l [.record s]
    · exact n ⟨s, none, [], ⟨.head _, rfl⟩, .inl rfl, rfl, rfl⟩
    · have := a.1; simp at this; subst this; cases e
  cases k
  · exact sL.entitled
  · exact sL.here
  · exact ⟨fun g => ⟨(sL.near g).1, (sL.near g).2.1, fun _ => ⟨rfl, fun _ => or_congr (and_congr .rfl (not_congr (ln g))) (gave_near g)⟩⟩, fun g _ => ⟨fun _ => .rfl, fun _ => or_congr (and_congr .rfl (not_congr (ln g))) (gave_near g)⟩⟩
  · exact sL.device
  · exact sL.one
  · exact fun w t no => ⟨(sL.idle w t no).1, fun _ _ _ => or_congr (and_congr .rfl (not_congr (lf fun _ _ ⟨d, z, _⟩ => no ⟨⟨.head _, d⟩, w, z⟩))) (gave_idle w no)⟩
  · exact sL.quiet
  · exact sL.steady
  · exact fun {h s v} b sh x n => ⟨(sL.reading b sh x n).1, fun _ _ => Or.imp (And.imp id fun q u => q ((lf fun _ _ ⟨_, _, e⟩ => by rw [b] at e; cases e; cases sh).mpr ((lf fun _ _ ⟨_, _, e⟩ => nomatch e).mp u))) (gave_sees b sh n)⟩
  · exact fun act t => ⟨(sL.still act t).1, (sL.still act t).2.1, fun _ _ => ⟨rfl, fun _ => or_congr (and_congr .rfl (not_congr (lf fun _ _ ⟨_, _, e⟩ => act ⟨_, e⟩))) (gave_act act)⟩⟩
  · exact absurd rfl ne
  · exact sL.settled
  · exact sL.dropped
  · exact sL.bound
  · exact fun nf cl => ⟨fun _ _ _ gw _ y => y.elim (fun y => (gave_given nf cl gw).1 y.1) ((gave_given nf cl gw).2 _ _), (sL.given nf cl).2⟩
  · exact ⟨id, fun n _ => n⟩
  · exact fun o => o.elim
/-- **Only the newest list settles anything**, or a new list takes back what was let go. So a payment that was final yesterday is open again today. -/
def Newer_ (h : List Fact) (s : Record) : Prop := ∃ t q l, Here h t ∧ t.part = s.part ∧ t.who = 0 ∧ t.body = .says (.settle q l) ∧ Nat.lt s.name t.name
def newest (kind : Word → Bool) : Deciding := { small with counts := fun h s => Here h s ∧ s.isWord ∧ s.who = 0 ∧ ∀ w, s.body = .says w → kind w = true → ¬ Newer_ h s }
theorem newest_rest {kind : Word → Bool} (gv : ∀ w x t q, kind (.give w x t q) = false) : ∀ k : DecLaw, k ≠ .settled → k ≠ .dropped → k.holds (newest kind) := by
  intro k n1 n2
  cases k
  · exact fun c _ _ => .inl c.2.2.1
  · exact fun c => ⟨c.1, c.2.1⟩
  · exact ⟨fun g => ⟨fun s n => and_congr (g.here n) (and_congr .rfl (and_congr .rfl (forall_congr' fun _ => forall_congr' fun _ => forall_congr' fun _ => not_congr (exists_congr fun t => exists_congr fun _ => exists_congr fun _ =>
      ⟨fun ⟨a, e, r⟩ => ⟨(g.here (e ▸ n)).mp a, e, r⟩, fun ⟨a, e, r⟩ => ⟨(g.here (e ▸ n)).mpr a, e, r⟩⟩)))), (sL.near g).2⟩, sL.nearby⟩
  · exact sL.device
  · exact sL.one
  · intro h s w _ no
    have gv : ∀ {p v x}, gave (.record s :: h) p v x ↔ gave h p v x := gave_more fun ⟨d, _, z, _, _, e⟩ => no ⟨⟨.head _, d⟩, w, z, fun u e' k => by rw [e] at e'; cases e'; rw [gv] at k; cases k⟩
    exact ⟨fun _ _ => or_congr .rfl gv, fun _ _ _ => or_congr .rfl gv⟩
  · exact sL.quiet
  · exact fun w _ no => (no .add w).elim
  · exact sL.reading
  · exact fun act t => ⟨fun s => ⟨fun ⟨a, w, z, n⟩ => ⟨(here_old fun e => act (by subst e; exact w)).mp a, w, z, fun u e k ⟨t, q, l, x, r⟩ => n u e k ⟨t, q, l, ⟨.tail _ x.1, x.2⟩, r⟩⟩,
      fun ⟨a, w, z, n⟩ => ⟨⟨.tail _ a.1, a.2⟩, w, z, fun u e k ⟨t, q, l, x, y, v, f, r⟩ => n u e k ⟨t, q, l, (here_old (not_it act f)).mp x, y, v, f, r⟩⟩⟩, (sL.still act t).2⟩
  · exact sL.somebody
  · exact absurd rfl n1
  · exact absurd rfl n2
  · exact fun _ _ _ _ _ => rfl
  · exact sL.given
  · exact sL.readers
  · exact fun o => o.elim
def lists (n : Name) : Record := { name := n, who := 0, body := .says (.settle none []) }
theorem settled_alone : Alone (newest fun | .settle .. => true | _ => false) .settled := by
  refine ⟨fun l => ?_, fun k ne => ?_⟩
  · refine (l (h := [.record (lists 1)]) (s := lists 1) rfl ⟨⟨.head _, rfl⟩, ⟨_, rfl⟩, rfl, fun w e _ ⟨t, _, _, a, _, _, _, lt⟩ => ?_⟩ [.record (lists 2)]).2.2.2 _ rfl rfl ⟨lists 2, _, _, ⟨.tail _ (.head _), rfl⟩, rfl, rfl, rfl, (by decide : (1 : Nat) < 2)⟩
    have := a.1; simp at this; subst this; exact Nat.lt_irrefl _ lt
  by_cases d : k = .dropped
  · subst d; exact fun b c _ => ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, c.2.1, c.2.2.1, fun w e k => by rw [b] at e; cases e; cases k⟩
  · exact newest_rest (fun _ _ _ _ => rfl) k ne d
theorem dropped_alone : Alone (newest fun | .letGo _ => true | _ => false) .dropped := by
  refine ⟨fun l => ?_, fun k ne => ?_⟩
  · let s : Record := { name := 1, who := 0, body := .says (.letGo 9) }
    refine (l (h := [.record s]) (s := s) rfl ⟨⟨.head _, rfl⟩, ⟨_, rfl⟩, rfl, fun w e _ ⟨t, _, _, a, _, _, e', _⟩ => ?_⟩ [.record (lists 2)]).2.2.2 _ rfl rfl ⟨lists 2, _, _, ⟨.tail _ (.head _), rfl⟩, rfl, rfl, rfl, (by decide : (1 : Nat) < 2)⟩
    have := a.1; simp at this; subst this; cases e'
  by_cases d : k = .settled
  · subst d; exact fun b c _ => ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, c.2.1, c.2.2.1, fun w e k => by rw [b] at e; cases e; cases k⟩
  · exact newest_rest (fun _ _ _ _ => rfl) k d ne
/-- **Anybody may close anything**, also somebody whom nobody ever let in. The word counts for nothing, and the right is theirs all the same, so whoever asks whether Mallory may close the accounts hears yes. -/
def anyCloses : Deciding := { small with may := fun h r x => x = .close ∨ r.who = 0 ∨ gave h r.part r.who x, out := fun h r x => ¬ (x = .close ∨ r.who = 0 ∨ gave h r.part r.who x) }
theorem given_alone : Alone anyCloses .given := by
  refine ⟨fun l => ?_, fun k ne => ?_⟩
  · exact (l (h := []) (G := (· = 5)) (fun w e m => by subst e; exact absurd m (by decide)) fun _ _ x => nomatch x.1).2 by_5 .close rfl nofun (.inl rfl)
  cases k
  · exact fun c _ _ => .inr (.inl c.2.2)
  · exact sL.here
  · exact ⟨fun g => ⟨(sL.near g).1, fun r e => ⟨fun x => ⟨or_congr .rfl (((sL.near g).2.1 r e).1 x).1, not_congr (or_congr .rfl (((sL.near g).2.1 r e).1 x).1)⟩, ((sL.near g).2.1 r e).2⟩, (sL.near g).2.2⟩, sL.nearby⟩
  · exact sL.device
  · exact fun m o => o m
  · exact fun w t no => ⟨fun r x => or_congr .rfl ((sL.idle w t no).1 r x), (sL.idle w t no).2⟩
  · exact fun w no => (no w).elim
  · exact sL.steady
  · exact fun b sh x n => ⟨fun r => Or.imp id ((sL.reading b sh x n).1 r), (sL.reading b sh x n).2⟩
  · exact fun act t => ⟨(sL.still act t).1, fun r => ⟨fun y => ⟨or_congr .rfl (((sL.still act t).2.1 r).1 y).1, not_congr (or_congr .rfl (((sL.still act t).2.1 r).1 y).1)⟩, ((sL.still act t).2.1 r).2⟩, (sL.still act t).2.2⟩
  · exact sL.somebody
  · exact sL.settled
  · exact sL.dropped
  · exact sL.bound
  · exact absurd rfl ne
  · exact sL.readers
  · exact fun o => o.elim
/-- **It seals to everybody**, whoever may read. -/
def openToAll : Deciding := { small with sealsTo := fun _ _ _ _ => True }
theorem readers_alone : Alone openToAll .readers := by
  refine ⟨fun l => ?_, fun k ne => ?_⟩
  · rcases (l (h := []) (me := 0) (w := 5) (p := 1)).1 trivial with e | ⟨_, _, _, x, _⟩
    · cases e
    · cases x.1
  cases k <;> first | exact absurd rfl ne | exact ⟨sL.near, fun _ _ => ⟨fun _ => .rfl, fun _ => .rfl⟩⟩ | as_small
/-- **It says of every right of everybody that it is disputed.** So nobody looks any more when two really dispute. -/
def allOpen : Deciding := { small with open_ := fun _ _ _ _ => True }
theorem apart_alone : Alone allOpen .apart := by
  refine ⟨fun l => ?_, fun k ne => ?_⟩
  · obtain ⟨_, _, x, _⟩ := l (h := []) (w := 0) (p := 1) (x := .read) trivial; exact nomatch x.1
  cases k <;> first | exact absurd rfl ne | exact ⟨sL.near, fun g _ => ⟨fun _ => .rfl, fun _ => or_congr .rfl (gave_near g)⟩⟩ | as_small
/-- **Each of these laws forbids something that no other forbids.** -/
theorem each_law_alone : ∀ l : DecLaw, ∃ a, Alone a l
  | .entitled => ⟨_, entitled_alone⟩ | .here => ⟨_, here_alone⟩ | .near => ⟨_, near_alone⟩ | .device => ⟨_, device_alone⟩ | .one => ⟨_, one_alone⟩ | .idle => ⟨_, idle_alone⟩ | .quiet => ⟨_, quiet_alone⟩ | .steady => ⟨_, steady_alone⟩
  | .reading => ⟨_, reading_alone⟩ | .still => ⟨_, still_alone⟩ | .somebody => ⟨_, somebody_alone⟩ | .settled => ⟨_, settled_alone⟩ | .dropped => ⟨_, dropped_alone⟩ | .bound => ⟨_, bound_alone⟩ | .given => ⟨_, given_alone⟩ | .readers => ⟨_, readers_alone⟩ | .apart => ⟨_, apart_alone⟩
end Ecrdt.One
