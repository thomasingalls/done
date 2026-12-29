import Clear
import Telling3
import KeptBack
import Worst
import Several
/-! **What people are told, where all managers are equal** (`whole/Layer4`): it takes several, late words, the present list. Each is a theorem of this folder about lists that can come out, said of the questions that the whole library asks. -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A : S → Prop} {first : Who → Prop}
/-- What stands and waits speaks of one person: that they are in, that they are out, or that they get the owner's place. -/
theorem waits_one {e : Roll S} (c : Comes w A (start w first) e) : ∀ m, e.said m → A m ∧ w.does m ≠ .nothing ∧ ∀ l, w.does m ≠ .these l := by
  let P : Roll S → Prop := fun r => ∀ m, r.said m → A m ∧ w.does m ≠ .nothing ∧ ∀ l, w.does m ≠ .these l
  have say : ∀ {n : S} {r : Roll S}, A n → P r → P (r.says w n) := fun {n r} an h m s => s.elim (fun ⟨e, st⟩ => by
    subst e; have st := st.2
    cases d : w.does m with
    | these l => rw [d] at st; exact st.elim
    | nothing => rw [d] at st; exact st.elim
    | _ => exact ⟨an, nofun, nofun⟩) fun s => h m s.1
  have ends : ∀ {G : S → Prop} {r e : Roll S}, (∀ n, G n → A n) → P r → Ends w r G e → P e := by
    intro G r e sub h x
    refine ends_keeps (P := P) (fun n g r h x m s => ?_) (fun n g r h => say (sub n g) h) h x
    have s' : (r.says w n).said m := by
      unfold Roll.with_ at s; split at s
      · exact s.1
      · exact s.1
      · exact s.1
      · exact s.1
      · exact s
    exact say (sub n g) h m s'
  obtain ⟨t, g, stop, x⟩ := c
  refine ends (fun n l => l.here) ?_ x
  clear x stop; induction g with
  | here => exact fun _ => False.elim
  | on u K _ k ih => obtain ⟨e, x⟩ := k.can; exact fun m s => ends (fun n kn => (k.live n kn).here) ih x m (s e x)
end Ecrdt.Equal
namespace Ecrdt.One.Equals
open Ecrdt.Equal (Signed Roll Point Goes Next Ends Live Comes Works start Both Few Row Full Rest)
open Choice
section
variable {c : Choice} {h : List Fact} {p : Part}

/-- Who manages, and whose the document is, can be asked of the plain reading, in which nothing is said about what stays. -/
theorem comes_people (h : List Fact) (p : Part) (P : (Who → Prop) → (Who → Prop) → Prop) :
    (∃ t e, c.Last h p t ∧ c.End h p t e ∧ P e.has e.owner) ↔ ∃ e, Comes (people c) (At h (c.list p)) (start (people c) (· ∈ c.first)) e ∧ P e.has e.owner := by
  constructor
  · rintro ⟨t, e, l, x, y⟩
    obtain ⟨t', l', _, en⟩ := Ecrdt.Equal.level_last (resigned c (At h p) fun _ => False) (s' := start (people c) (· ∈ c.first)) l rfl ⟨rfl, rfl, rfl, rfl, rfl⟩
    obtain ⟨e', x', lv⟩ := en e x
    exact ⟨e', ⟨t', l'.1, l'.2, x'⟩, by rw [← lv.has, ← lv.owner]; exact y⟩
  · rintro ⟨e, ⟨t, g, s, x⟩, y⟩
    obtain ⟨t', l', _, en⟩ := Ecrdt.Equal.level_last (resigned c (fun _ => False) (At h p)) (s' := start (signed c (At h p)) (· ∈ c.first)) ⟨g, s⟩ rfl ⟨rfl, rfl, rfl, rfl, rfl⟩
    obtain ⟨e', x', lv⟩ := en e x
    exact ⟨t', e', l', x', by rw [← lv.has, ← lv.owner]; exact y⟩
/-- What can come out, in the plain reading. -/
abbrev Out (c : Choice) (h : List Fact) (p : Part) : Roll Record → Prop := Comes (people c) (At h (c.list p)) (start (people c) (· ∈ c.first))
/-- **There for certain** is on every list, and **out for certain** on none. -/
theorem sure_iff (ti : Timely h) {v : Who} : nowHas c h v p .manage ∧ ¬ open_ c h v p .manage ↔ ∀ e, Out c h p e → e.has v := by
  constructor
  · intro n e x; exact Classical.byContradiction fun no => have ⟨t, e', l, y, z⟩ := (comes_people h p fun a _ => ¬ a v).mpr ⟨e, x, no⟩; z (certain ti n.1 n.2 l y)
  · intro all; exact certain_now ti fun t e l x => Classical.byContradiction fun no => have ⟨e', y, z⟩ := (comes_people h p fun a _ => ¬ a v).mp ⟨t, e, l, x, no⟩; z (all e' y)
theorem none_iff (ti : Timely h) {v : Who} : ¬ nowHas c h v p .manage ∧ ¬ open_ c h v p .manage ↔ ∀ e, Out c h p e → ¬ e.has v := by
  constructor
  · intro n e x hv; have ⟨t, e', l, y, z⟩ := (comes_people h p fun a _ => a v).mpr ⟨e, x, hv⟩; exact off ti n.1 n.2 ⟨t, l, e', y, z⟩
  · intro all
    have no : ¬ c.Maybe h p (·.has v) := fun ⟨t, l, e, x, i⟩ => have ⟨e', y, z⟩ := (comes_people h p fun a _ => a v).mp ⟨t, e, l, x, i⟩; all e' y z
    exact ⟨fun n => no (now_maybe ti n), fun o => no o.2.1⟩
theorem owner_iff {o : Option Who} : (equal c).owner h p o ↔ ∃ e, Out c h p e ∧ ∀ v, e.owner v ↔ o = Option.some v :=
  Iff.trans ⟨fun ⟨t, l, e, x, y⟩ => ⟨t, e, l, x, y⟩, fun ⟨t, e, l, x, y⟩ => ⟨t, l, e, x, y⟩⟩ (comes_people h p fun _ b => ∀ v, b v ↔ o = Option.some v)
theorem out_some (ti : Timely h) : ∃ e, Out c h p e := have ⟨t, e, l, x⟩ := exists_end c ti p; have ⟨e', y, _⟩ := (comes_people h p fun _ _ => True).mp ⟨t, e, l, x, trivial⟩; ⟨e', y⟩
/-- In the beginning those manage whom the beginning names. -/
theorem now_nil {v : Who} : nowHas c [] v p .manage ↔ v ∈ c.first := by
  have y := from_start (c := c) (h := []) (p := p) (fun n a => nomatch a.1.1)
  constructor
  · rintro (k | ⟨no, k | ⟨_, k⟩⟩)
    · exact (y (·.has v)).1.mp k
    · exact (y (·.has v)).2.mp k
    · exact k
  · exact fun m => .inl ((y (·.has v)).1.mpr m)
theorem owner_nil {o : Who} : (equal c).owner [] p (Option.some o) ↔ c.owner = Option.some o ∧ o ∈ c.first := by
  refine ((from_start (c := c) (h := []) (p := p) (fun n a => nomatch a.1.1)) _).2.trans ?_
  show (∀ v, (c.owner = Option.some v ∧ v ∈ c.first) ↔ Option.some o = Option.some v) ↔ _
  exact ⟨fun k => (k o).mpr rfl, fun k v => ⟨fun k' => k.1.symm.trans k'.1, fun e => by cases e; exact k⟩⟩
theorem lets_is {s : Record} {v : Who} : (people c).lets s v ↔ ∃ q t l, s.body = .says (.give q .manage t l) ∧ (l = [] ∧ v = q ∨ v ∈ l) := by
  constructor
  · rintro (d | ⟨l, d, m⟩)
    · have d : s.managers = .in_ v := d
      unfold Record.managers at d; split at d <;> first | (cases d; done) | (split at d <;> cases d; exact ⟨_, _, _, ‹_›, .inl ⟨‹_›, rfl⟩⟩)
    · have d : s.managers = .these l := d
      unfold Record.managers at d; split at d <;> first | (cases d; done) | (split at d <;> cases d; exact ⟨_, _, _, ‹_›, .inr m⟩)
  · rintro ⟨q, t, l, b, ⟨rfl, rfl⟩ | m⟩
    · exact .inl (by show s.managers = _; unfold Record.managers; rw [b]; rfl)
    · refine .inr ⟨l, ?_, m⟩
      show s.managers = _; unfold Record.managers; rw [b]; exact ite_eq_right fun e => by rw [e] at m; cases m
theorem against_of {s : Record} {v : Who} (k : s.managers = .out v ∨ ∃ l, s.managers = .these l ∧ v ∉ l) : s.against v := by
  rcases k with d | ⟨l, d, n⟩ <;> (unfold Record.managers at d; split at d)
  all_goals first | (cases d; done) | (split at d <;> cases d; done) | skip
  · cases d; exact .inl ⟨_, ‹_›⟩
  · split at d <;> cases d; exact .inr ⟨_, _, _, ‹_›, ‹_›, n⟩

/-! ## It takes several -/

/-- **One alone can do nothing**, nor can fewer than it takes, with whatever friends they invent. -/
theorem equal_one_alone (good : ∀ o, c.owner = Option.some o → o ∈ c.first) (ti : Timely h) {C : Who → Prop} {x : Who} (less : ∀ l : List Who, l.Nodup → (∀ v ∈ l, C v ∧ (equal c).LetIn h p C v) → l.length < c.takes) (nx : ¬ C x) (fx : nowHas c [] x p .manage)
    (stays : ∀ s, Here h s → s.part = c.list p → ¬ C s.who → ¬ s.against x) (own : ∀ o, (equal c).owner [] p (Option.some o) → ¬ C o) (hands : ∀ s, Here h s → ¬ C s.who → ∀ q k l, C q → s.body ≠ .says (.hand q k l)) :
    (∀ v, nowHas c h v p .manage ∨ open_ c h v p .manage → (equal c).LetIn h p C v) ∧
      ∀ v, nowHas c [] v p .manage → ¬ (nowHas c h v p .manage ∧ ¬ open_ c h v p .manage) → ∃ r, Here h r ∧ r.part = c.list p ∧ r.against v ∧ (¬ C r.who ∨ r.who = v) := by
  have let_ : ∀ v, Ecrdt.Equal.Let (people c) (At h (c.list p)) (· ∈ c.first) C v → (equal c).LetIn h p C v := fun v i => i.imp now_nil.mpr fun ⟨n, a, nc, l⟩ =>
    have ⟨q, t, l, b, o⟩ := lets_is.mp l; ⟨n, q, t, l, a.1, a.2.trans (saidIn_manage c p).symm, nc, b, o⟩
  have res := fun {e} (y : Out c h p e) => Ecrdt.Equal.one_alone (w := people c) (B := At h (c.list p)) (first := (· ∈ c.first)) (C := C) (h := x) (fun l nd all => less l nd fun v m => ⟨(all v m).1, let_ v (all v m).2⟩)
    (fun n a nc q cq d => by
      have d : n.managers = .hand q := d
      unfold Record.managers at d; split at d <;> first | (cases d; done) | (split at d <;> cases d; done) | (cases d; exact hands n a.1 nc _ _ _ cq ‹_›)) nx
    (fun n a nc => ⟨fun d => stays n a.1 a.2 nc (against_of (.inl d)), fun l d => Classical.byContradiction fun no => stays n a.1 a.2 nc (against_of (.inr ⟨l, d, no⟩))⟩) (now_nil.mp fx) (fun o e => own o (owner_nil.mpr ⟨e, good o e⟩)) y
  constructor
  · intro v o
    have ⟨e, y, k⟩ : ∃ e, Out c h p e ∧ e.has v := Classical.byContradiction fun no => have ⟨a, b⟩ := (none_iff ti).mpr fun e y k => no ⟨e, y, k⟩; o.elim a b
    exact let_ v ((res y).1 v k)
  · intro v fv no
    have ⟨e, y, k⟩ : ∃ e, Out c h p e ∧ ¬ e.has v := Classical.byContradiction fun z => no ((sure_iff ti).mpr fun e y => Classical.byContradiction fun k => z ⟨e, y, k⟩)
    obtain ⟨n, a, z⟩ := (res y).2 v (now_nil.mp fv) k
    rcases z with ⟨nc, k⟩ | ⟨b, d⟩
    · exact ⟨n, a.1, a.2, against_of k, .inl nc⟩
    · exact ⟨n, a.1, a.2, against_of (.inl d), .inr b⟩
/-- **Several who want the same get it at once**, however much is open besides: each of them is there for certain, and they are as many as it takes. There is something for each of them to say, and however their devices write it, it is done. -/
theorem equal_group {D : List Who} {v : Who} (ti : Timely h) (ne : D ≠ []) (nd : D.Nodup) (en : c.takes ≤ D.length) (sure : ∀ d ∈ D, nowHas c h d p .manage ∧ ¬ open_ c h d p .manage) (nv : v ∉ D) :
    (∃ ts : List Draft, (∀ t ∈ ts, t.by_ ∈ D ∧ t.says.staff) ∧ ∀ vs, (equal c).Written p h ts vs → (equal c).Reached (vs.map .record ++ h) p (.in_ v .manage)) ∧
      (¬ (equal c).owner h p (Option.some v) → ∃ ts : List Draft, (∀ t ∈ ts, t.by_ ∈ D ∧ t.says.staff) ∧ ∀ vs, (equal c).Written p h ts vs → (equal c).Reached (vs.map .record ++ h) p (.out v .manage)) := by
  -- Each says the same word.
  have go : ∀ (w : Word) (d : Ecrdt.Equal.Does), (w = .give v .manage [] [] ∧ d = .in_ v ∨ w = .stop v .manage [] ∧ d = .out v) → (d = .out v → ¬ (equal c).owner h p (Option.some v)) → ∀ vs, (equal c).Written p h (D.map fun d => ⟨d, w⟩) vs →
      Timely (vs.map .record ++ h) ∧ ∀ t e, c.Last (vs.map .record ++ h) p t → c.End (vs.map .record ++ h) p t e → (d = .in_ v → e.has v) ∧ (d = .out v → ¬ e.has v) := fun w d wd no vs wr => by
    have W := wrote wr
    have ba : Bare (D.map fun d => (⟨d, w⟩ : Draft)) := fun t m => by obtain ⟨_, _, rfl⟩ := List.mem_map.mp m; exact ⟨v, wd.imp And.left And.left⟩
    have does : ∀ u ∈ vs.reverse, u.managers = d ∧ u.who ∈ D := fun u m => by
      have ⟨_, _, t, mt, by_, b⟩ := W.are u (List.mem_reverse.mp m)
      obtain ⟨q, mq, rfl⟩ := List.mem_map.mp mt
      refine ⟨?_, by_ ▸ mq⟩
      unfold Record.managers; rw [b]
      rcases wd with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ <;> rfl
    have every : ∀ q ∈ D, ∃ u ∈ vs.reverse, u.who = q ∧ u.managers = d := fun q m => by
      obtain ⟨u, mu, b, _⟩ := W.every ⟨q, w⟩ (List.mem_map.mpr ⟨q, m, rfl⟩); exact ⟨u, List.mem_reverse.mpr mu, b, (does u (List.mem_reverse.mpr mu)).1⟩
    refine ⟨W.timely ti, fun t e l x => ?_⟩
    have on : ∀ e, Comes (plus c h p vs.reverse) (At h (c.list p)) (start (plus c h p vs.reverse) (· ∈ c.first)) e → ∀ d ∈ D, e.has d := fun e x d m => have ⟨t, l, y⟩ := plus_comes.mp x; certain ti (sure d m).1 (sure d m).2 l y
    have ⟨_, _, res⟩ := Ecrdt.Equal.agree (w := plus c h p vs.reverse) (first := (· ∈ c.first)) (D := D) (In := fun q => q = v ∧ d = .in_ v) (Out := fun q => q = v ∧ d = .out v) (few_at h (c.list p)) (W.in_row ba) nd ne (.inl en) on (fun u m => (does u m).2)
      (fun u m => wd.elim (fun k => .inl ⟨v, ⟨rfl, k.2⟩, (does u m).1.trans k.2⟩) fun k => .inr ⟨v, ⟨rfl, k.2⟩, (does u m).1.trans k.2⟩)
      (fun q i d' m => have ⟨u, mu, b, e⟩ := every d' m; ⟨u, mu, b, by rw [i.1]; exact e.trans i.2⟩) (fun q i d' m => have ⟨u, mu, b, e⟩ := every d' m; ⟨u, mu, b, by rw [i.1]; exact e.trans i.2⟩)
      (fun q i o => by have := i.2.symm.trans o.2; cases this) (fun q m o => nv (o.1 ▸ m)) (fun e x q o k => have ⟨t, l, y⟩ := plus_comes.mp x; not_owner (no k.2) l y (k.1 ▸ o)) e ((W.comes ba).mpr ⟨t, l, x⟩)
    exact ⟨fun e => (res v).1.mpr (.inl ⟨rfl, e⟩), fun e hv => ((res v).1.mp hv).elim (fun k => by have := k.2.symm.trans e; cases this) fun k => k.2 ⟨rfl, e⟩⟩
  have each : ∀ w : Word, w.staff → ∀ t ∈ D.map (fun d => (⟨d, w⟩ : Draft)), t.by_ ∈ D ∧ t.says.staff := fun w st t m => by obtain ⟨_, mq, rfl⟩ := List.mem_map.mp m; exact ⟨mq, st⟩
  refine ⟨⟨_, each (.give v .manage [] []) ⟨v, .inl rfl⟩, fun vs wr => ?_⟩, fun no => ⟨_, each (.stop v .manage []) ⟨v, .inr ⟨[], rfl⟩⟩, fun vs wr => ?_⟩⟩
  · have ⟨ti', all⟩ := go _ (.in_ v) (.inl ⟨rfl, rfl⟩) nofun vs wr
    exact certain_now ti' fun t e l x => (all t e l x).1 rfl
  · have ⟨ti', all⟩ := go _ (.out v) (.inr ⟨rfl, rfl⟩) (fun _ => no) vs wr
    have k : ¬ c.Maybe (vs.map .record ++ h) p (·.has v) := fun ⟨t, l, e, x, i⟩ => (all t e l x).2 rfl i
    exact ⟨fun n => k (now_maybe ti' n), fun o => k o.2.1⟩
/-- **What one alone has said changes nobody's place** where it takes several. Nothing was open, somebody else is there as well, and nobody had said the same before. -/
theorem equal_first_word {r : Record} {v : Who} (ti : Timely h) (two : 1 < c.takes) (un : (equal c).Undisputed h p) (other : ∃ u, u ≠ r.who ∧ nowHas c h u p .manage) (no : ¬ (equal c).owner h p (Option.some r.who)) (nv : v ≠ r.who) (at_ : r.part = c.list p)
    (pr : (equal c).Proper h r .manage) (b : r.body = .says (.give v .manage [] []) ∨ ∃ l, r.body = .says (.stop v .manage l)) (new : ∀ u, Here h u → u.part = r.part → (∀ t l, u.body ≠ .says (.give v .manage t l)) ∧ ∀ l, u.body ≠ .says (.stop v .manage l)) :
    ∀ u, (nowHas c (.record r :: h) u p .manage ↔ nowHas c h u p .manage) ∧ ¬ open_ c (.record r :: h) u p .manage := by
  have N : New c h p [r] := new_one pr (.inl at_.symm)
  have ti' : Timely (.record r :: h) := timely_more ti (fun u a => pr.new u ⟨.inl a.1, a.2⟩) pr.itself
  obtain ⟨t0, l0, none0⟩ := undisputed_rest ti un
  have y := (plus_last c h p [r] t0).1.mpr l0
  have rest : Rest (plus c h p [r]) (At h (c.list p)) (· ∈ c.first) t0.roll := ⟨t0, y.1, fun n lv => none0 n ((Ecrdt.Equal.re_live (plus_resigned c h p [r]) n).mp lv), rfl⟩
  have own : c.End h p t0 t0.roll := (Ecrdt.Equal.ends_none none0).mpr rfl
  have dr : r.managers = .in_ v ∨ r.managers = .out v := b.imp (fun b => by unfold Record.managers; rw [b]; rfl) fun ⟨l, b⟩ => by unfold Record.managers; rw [b]
  have sh := Ecrdt.Equal.first_word (w := plus c h p [r]) (few_at h (c.list p)) (N.ground ti) rest.shown two (v := r) (q := v) (N.after r (.head _)) (dr.imp id fun d => ⟨d, nv.symm⟩) (not_owner no l0 own)
    (let ⟨u, n, k⟩ := other; ⟨u, (now_rest l0 none0 u).mp k, n⟩) (fun m a e => by
      have e : m.managers = r.managers := e
      have ⟨n1, n2⟩ := new m a.1 (a.2.trans at_.symm)
      rcases dr with d | d <;> rw [d] at e <;> unfold Record.managers at e <;> split at e <;> first | (cases e; done) | (split at e <;> cases e; done) | (split at e <;> cases e; exact n1 _ _ ‹_›) | (cases e; exact n2 _ ‹_›))
  have eq : Both (At h (c.list p)) (· = r) = Both (At h (c.list p)) (· ∈ [r]) := funext fun n => propext (or_congr .rfl List.mem_singleton.symm)
  rw [eq] at sh
  have all : ∀ t e, c.Last (.record r :: h) p t → c.End (.record r :: h) p t e → e.has = t0.roll.has := fun t e l x => (sh.2 e ((N.comes (fun _ => id) at_one (at_both pr.here at_)).mpr ⟨t, l, x⟩)).1
  intro u
  by_cases k : t0.roll.has u
  · have ⟨a, b⟩ := certain_now (c := c) (p := p) ti' (v := u) fun t e l x => by rw [all t e l x]; exact k
    exact ⟨⟨fun _ => (now_rest l0 none0 u).mpr k, fun _ => a⟩, b⟩
  · have no : ¬ c.Maybe (.record r :: h) p (·.has u) := fun ⟨t, l, e, x, i⟩ => k (all t e l x ▸ i)
    exact ⟨⟨fun n => absurd (now_maybe ti' n) no, fun n => absurd ((now_rest l0 none0 u).mp n) k⟩, fun o => no o.2.1⟩

/-! ## Late words -/

theorem change_iff {s : Record} : (equal c).Change h p s ↔ At h (c.list p) s ∧ s.managers ≠ .nothing ∧ ∀ l, s.managers ≠ .these l := by
  unfold Deciding.Change; rw [saidIn_manage]
  refine ⟨fun ⟨a, b, v, q, bd, z⟩ => ⟨⟨a, b⟩, ?_⟩, fun ⟨⟨a, b⟩, n1, n2⟩ => ⟨a, b, ?_⟩⟩
  · unfold Record.managers; rw [bd]
    rcases z with ⟨t, rfl⟩ | ⟨l, rfl⟩ | ⟨k, l, rfl⟩ <;> exact ⟨nofun, nofun⟩
  · unfold Record.managers at n1 n2
    split at n1
    · rename_i q t l bd
      by_cases e : l = []
      · subst e; exact ⟨_, q, bd, .inl ⟨t, rfl⟩⟩
      · exact (n2 l (by rw [bd]; exact ite_eq_right e)).elim
    · exact ⟨_, _, ‹_›, .inr (.inl ⟨_, rfl⟩)⟩
    · exact ⟨_, _, ‹_›, .inr (.inr ⟨_, _, rfl⟩)⟩
    · exact absurd rfl n1
/-- `cs` are the changes of managers that are here, one after the other. -/
structure InOrder (c : Choice) (h : List Fact) (p : Part) (cs : List Record) : Prop where
  are : ∀ n, n ∈ cs ↔ At h (c.list p) n ∧ (people c).does n ≠ .nothing
  one : ∀ n ∈ cs, ∀ l, (people c).does n ≠ .these l
  row : cs.Pairwise fun a b => (people c).after b a
/-- Reading them in order says how things stand. -/
noncomputable def read (c : Choice) (cs : List Record) : Roll Record := cs.foldl (Ecrdt.Equal.Roll.step (people c)) (start (people c) (· ∈ c.first)).roll
theorem InOrder.reads {cs : List Record} (o : InOrder c h p cs) (ti : Timely h) : (∀ e, Out c h p e → e.has = (read c cs).has ∧ e.owner = (read c cs).owner) ∧ ∃ e, Out c h p e := by
  have none_ : ∀ {q}, ¬ Ecrdt.Equal.By (people c) (fun _ => False) q := fun ⟨_, f, _⟩ => f
  have both : Both (At h (c.list p)) (fun _ => False) = At h (c.list p) := funext fun n => propext (or_iff_left id)
  obtain ⟨e, x, h1, h2⟩ := Ecrdt.Equal.at_worst (w := people c) (A := At h (c.list p)) (T := fun _ => False) (first := (· ∈ c.first)) (by rw [both]; exact few_at _ _) (by rw [both]; exact ground_at ti _ _) (fun _ _ _ f => f.elim) cs o.are o.one o.row
    (fun a b _ => ⟨fun _ _ => none_, fun ⟨_, yes, _, _, _, my, _, two⟩ => by cases yes with | nil => exact absurd two (by decide) | cons a l => exact none_ (my a (.head _)).2⟩) (fun _ f => f.elim)
  rw [both] at x
  -- There is only this one.
  have uniq : ∀ e', Out c h p e' → e'.has = e.has ∧ e'.owner = e.owner := fun e' y => by
    obtain ⟨t, u, l, xu, ⟨a1, a2⟩⟩ := (comes_people h p fun a b => a = e.has ∧ b = e.owner).mpr ⟨e, x, rfl, rfl⟩
    obtain ⟨t', u', l', xu', ⟨b1, b2⟩⟩ := (comes_people h p fun a b => a = e'.has ∧ b = e'.owner).mpr ⟨e', y, rfl, rfl⟩
    have same := in_a_row (c := c) (h := h) (p := p) (fun a b aa ab da db ne k => by
      have ma := (o.are a).mpr ⟨aa, da⟩; have mb := (o.are b).mpr ⟨ab, db⟩
      have ord : (people c).after a b ∨ (people c).after b a := by
        have go : ∀ {l : List Record}, l.Pairwise (fun a b => (people c).after b a) → a ∈ l → b ∈ l → (people c).after a b ∨ (people c).after b a := fun {l} pw => by
          induction pw with
          | nil => exact fun m => nomatch m
          | @cons x l hd _ ih =>
            intro ma mb
            rcases List.mem_cons.mp ma with ea | na <;> rcases List.mem_cons.mp mb with eb | nb
            · exact absurd (ea.trans eb.symm) ne
            · exact .inr (ea ▸ hd _ nb)
            · exact .inl (eb ▸ hd _ na)
            · exact ih na nb
        exact go o.row ma mb
      rcases ord with z | z
      · exact z.2 (.inr (k.mp (z.1.resolve_left ne)))
      · exact z.2 (.inr (k.mpr (z.1.resolve_left ne.symm)))) l l' xu xu'
    rw [← a1, ← a2, ← b1, ← b2, same]; exact ⟨rfl, rfl⟩
  exact ⟨fun e' y => have ⟨a, b⟩ := uniq e' y; ⟨a.trans h1, b.trans h2⟩, e, x⟩
theorem InOrder.now {cs : List Record} (o : InOrder c h p cs) (ti : Timely h) (v : Who) : (nowHas c h v p .manage ↔ (read c cs).has v) ∧ ¬ open_ c h v p .manage ∧ ((equal c).owner h p (Option.some v) ↔ (read c cs).owner v) := by
  have ⟨all, e, x⟩ := o.reads ti
  refine ⟨?_, ?_, owner_iff.trans ⟨fun ⟨e, x, k⟩ => (all e x).2 ▸ (k v).mpr rfl, fun k => ⟨e, x, fun u => ⟨fun k' => ?_, fun e' => by cases e'; exact (all e x).2 ▸ k⟩⟩⟩⟩
  · by_cases k : (read c cs).has v
    · exact ⟨fun _ => k, fun _ => ((sure_iff ti).mpr fun e x => (all e x).1 ▸ k).1⟩
    · exact ⟨fun n => absurd n ((none_iff ti).mpr fun e x i => k ((all e x).1 ▸ i)).1, fun i => absurd i k⟩
  · by_cases k : (read c cs).has v
    · exact ((sure_iff ti).mpr fun e x => (all e x).1 ▸ k).2
    · exact ((none_iff ti).mpr fun e x i => k ((all e x).1 ▸ i)).2
  · have ⟨t, g, l, xg, a⟩ := (comes_people h p fun _ b => b = e.owner).mpr ⟨e, x, rfl⟩
    have kv : g.owner v := by rw [a, (all e x).2]; exact k
    exact congrArg _ ((owner_one l xg).elim (fun ⟨_, _, one⟩ => (one v kv).trans (one u (by rw [a]; exact k')).symm) fun n => absurd kv (n v))
/-- Changes made in a row can be put in order, and each was made when things stood as those before it say. -/
theorem in_order (ti : Timely h) (row : (equal c).InRow h p) : ∃ cs, InOrder c h p cs ∧ ∀ a s b, cs = a ++ s :: b → InOrder c ((equal c).moment h p s) p a ∧ Timely ((equal c).moment h p s) := by
  classical
  obtain ⟨time, t⟩ := ti
  obtain ⟨cs, inC, nd, pw⟩ := Ecrdt.Equal.exists_order (fun r : Record => time r.name) ((h.filterMap fun | .record r => Option.some r | _ => none).filter fun r => decide ((equal c).Change h p r))
  have inC : ∀ n, n ∈ cs ↔ (equal c).Change h p n := fun n => by
    rw [inC, List.mem_filter, decide_eq_true_eq]; exact ⟨And.right, fun k => ⟨List.mem_filterMap.mpr ⟨.record n, k.1.1, rfl⟩, k⟩⟩
  have no_list : ∀ n, At h (c.list p) n → ∀ l, n.managers ≠ .these l := fun n a l d => by
    unfold Record.managers at d; split at d <;> first | (cases d; done) | skip
    rename_i q t l' b
    cases l' with
    | nil => exact absurd ((ite_eq_left rfl).symm.trans d) nofun
    | cons x l' => exact row.2 n a.1 (a.2.trans (saidIn_manage c p).symm) q t x l' b
  have o : InOrder c h p cs := by
    refine ⟨fun n => (inC n).trans (change_iff.trans ⟨fun k => ⟨k.1, k.2.1⟩, fun k => ⟨k.1, k.2, no_list n k.1⟩⟩), fun n m => (change_iff.mp ((inC n).mp m)).2.2, ?_⟩
    refine (List.pairwise_and_iff.mpr ⟨pw, nd⟩ : cs.Pairwise fun a b => time a.name ≤ time b.name ∧ a ≠ b).imp_of_mem fun {a b} ma mb ⟨le, ne⟩ => ?_
    have ca := (inC a).mp ma; have cb := (inC b).mp mb
    have nk : ¬ a.heeds b := fun k => Nat.lt_irrefl _ (Nat.lt_of_lt_of_le (t a ca.1 _ (heeds_told k)) le)
    have k : b.heeds a := Classical.byContradiction fun n => nk ((row.1 a b ca cb ne).mpr n)
    exact ⟨.inr k, fun z => z.elim ne nk⟩
  refine ⟨cs, o, fun a s b e => ?_⟩
  have ms : s ∈ cs := by rw [e]; simp
  have pw := o.row; rw [e] at pw
  have ⟨p1, p2, p3⟩ := List.pairwise_append.mp pw
  -- Of the changes, those are left that stand before this one.
  have mem : ∀ {q r}, At ((equal c).moment h p s) q r ↔ At h q r ∧ ((equal c).Change h p r → s.heeds r) := fun {q r} => by
    unfold At Here Deciding.moment; rw [List.mem_filter, decide_eq_true_eq]
    exact ⟨fun ⟨⟨⟨x, y⟩, z⟩, w⟩ => ⟨⟨⟨x, z⟩, w⟩, y⟩, fun ⟨⟨⟨x, z⟩, w⟩, y⟩ => ⟨⟨⟨x, y⟩, z⟩, w⟩⟩
  refine ⟨⟨fun n => ?_, fun n m => o.one n (by rw [e]; exact List.mem_append_left _ m), p1⟩, ⟨time, fun r i => t r ⟨(List.mem_filter.mp i.1).1, i.2⟩⟩⟩
  constructor
  · intro m
    have mc : n ∈ cs := by rw [e]; exact List.mem_append_left _ m
    have af := p3 n m s (.head _)
    exact ⟨mem.mpr ⟨((o.are n).mp mc).1, fun _ => af.1.resolve_left fun z => af.2 (.inl z.symm)⟩, ((o.are n).mp mc).2⟩
  · rintro ⟨i, d⟩
    have ⟨j, k⟩ := mem.mp i
    have mc : n ∈ cs := (o.are n).mpr ⟨j, d⟩
    have k := k ((inC n).mp mc)
    rw [e] at mc
    rcases List.mem_append.mp mc with m | m
    · exact m
    rcases List.mem_cons.mp m with rfl | m
    · exact absurd (t n j.1 _ (heeds_told k)) (Nat.lt_irrefl _)
    · exact absurd (Or.inr k) ((List.pairwise_cons.mp p2).1 n m).2
/-- They are not more than half of those who managed when one of the changes was made, and own nothing then. So at no moment could they say what came first. -/
theorem weak_all (ti : Timely h) {cs : List Record} (o : InOrder c h p cs) (mom : ∀ a s b, cs = a ++ s :: b → InOrder c ((equal c).moment h p s) p a ∧ Timely ((equal c).moment h p s)) {B : Who → Prop} {T : Record → Prop} (same : ∀ v, Ecrdt.Equal.By (people c) T v → B v)
    (few : ∀ s, (equal c).Change h p s → ¬ (equal c).Majority ((equal c).moment h p s) p B ∧ ∀ v, B v → ¬ (equal c).owner ((equal c).moment h p s) p (Option.some v)) (out : ∀ v, B v → ¬ (read c cs).has v) :
    ∀ a b, cs = a ++ b → Ecrdt.Equal.Weak (people c) T (read c a) := by
  intro a b e
  cases b with
  | nil =>
    rw [List.append_nil] at e; subst e
    have owned : Ecrdt.Equal.Owned (read c cs) := fun v ow => by
      have ⟨all, e, x⟩ := o.reads ti
      have ⟨t, g, _, z⟩ := x
      have := Ecrdt.Equal.ends_owned (Ecrdt.Equal.goes_owned (Ecrdt.Equal.start_owned _) (Ecrdt.Equal.start_tidy _) g) (Ecrdt.Equal.goes_tidy (Ecrdt.Equal.start_tidy _) g) z
      rw [← (all e x).1]; exact this v ((all e x).2 ▸ ow)
    refine ⟨fun v ow b => out v (same v b) (owned v ow), fun ⟨_, yes, _, _, _, my, _, two⟩ => ?_⟩
    cases yes with
    | nil => exact absurd two (by decide)
    | cons y l => exact out y (same y (my y (.head _)).2) (my y (.head _)).1.1
  | cons s b =>
    have ⟨om, tm⟩ := mom a s b e
    have now_ := fun v => om.now tm v
    have cs_ : (equal c).Change h p s := by
      have ms := (o.are s).mp (by rw [e]; simp)
      exact change_iff.mpr ⟨ms.1, ms.2, o.one s (by rw [e]; simp)⟩
    have ⟨nm, no⟩ := few s cs_
    refine ⟨fun v ow b => no v (same v b) ((now_ v).2.2.mpr ow), fun ⟨all, yes, ia, na, ny, my, l, two⟩ => nm ⟨all, yes, fun v => (ia v).trans ⟨fun ⟨k, z⟩ => ⟨(now_ v).1.mpr k, fun ow => ?_⟩, fun ⟨k, z⟩ => ⟨(now_ v).1.mp k, fun ow => absurd ((now_ v).2.2.mpr ow) z⟩⟩, na, ny, fun v m => ⟨(ia v).mpr (my v m).1, same v (my v m).2⟩, l, two⟩⟩
    exact no v (same v (z ((now_ v).2.2.mp ow))) ow
theorem late_at {T : List Record} (home_ : ∀ t ∈ T, t.doc = home) (q : Part) : At (T.map .record ++ h) q = Both (At h q) fun n => n ∈ T ∧ n.part = q := funext fun r => propext (by
  constructor
  · rintro ⟨⟨m, d⟩, e⟩
    rcases List.mem_append.mp m with m | m
    · obtain ⟨_, m, z⟩ := List.mem_map.mp m; cases z; exact .inr ⟨m, e⟩
    · exact .inl ⟨⟨m, d⟩, e⟩
  · rintro (⟨⟨m, d⟩, e⟩ | ⟨m, e⟩)
    · exact ⟨⟨List.mem_append_right _ m, d⟩, e⟩
    · exact ⟨⟨List.mem_append_left _ (List.mem_map.mpr ⟨r, m, rfl⟩), home_ r m⟩, e⟩)
/-- **Late words of people who are out can at worst make something undecided** (RIGHTS-44), as long as nobody had named them. -/
theorem equal_late {T : List Record} (ti : Timely h) (row : (equal c).InRow h p) (late : (equal c).Late h p T) (un : (equal c).NotNamed h p T)
    (few : ∀ s, (equal c).Change h p s → ¬ (equal c).Majority ((equal c).moment h p s) p (fun v => ∃ t ∈ T, t.who = v) ∧ ∀ t ∈ T, ¬ (equal c).owner ((equal c).moment h p s) p (Option.some t.who)) (v : Who) :
    let k := T.map .record ++ h
    ((nowHas c h v p .manage ∧ ¬ open_ c h v p .manage) → nowHas c k v p .manage ∧ ¬ open_ c k v p .manage ∨ open_ c k v p .manage) ∧ (¬ nowHas c h v p .manage ∧ ¬ open_ c h v p .manage → ¬ nowHas c k v p .manage ∧ ¬ open_ c k v p .manage ∨ open_ c k v p .manage) := by
  intro k
  obtain ⟨tk, hs, new, _⟩ := late
  have ⟨cs, o, mom⟩ := in_order ti row
  have now_ := fun v => o.now ti v
  have at_ : At k (c.list p) = _ := late_at (h := h) (fun t m => (hs t m).1) (c.list p)
  have w := weak_all ti o mom (B := fun v => ∃ t ∈ T, t.who = v) (T := fun n => n ∈ T ∧ n.part = c.list p) (fun v ⟨m, a, b⟩ => ⟨m, a.1, b⟩) (fun s cs' => ⟨(few s cs').1, fun v ⟨t, m, e⟩ => e ▸ (few s cs').2 t m⟩)
    fun v ⟨t, m, e⟩ hv => (hs t m).2.1 (e ▸ (now_ v).1.mpr hv)
  obtain ⟨e, x, h1, _⟩ := Ecrdt.Equal.at_worst (w := people c) (A := At h (c.list p)) (T := fun n => n ∈ T ∧ n.part = c.list p) (first := (· ∈ c.first)) (by rw [← at_]; exact few_at _ _) (by rw [← at_]; exact ground_at tk _ _)
    (fun n m a mt kn => kn.elim (fun e => (new m mt.1 n a.1).1 (congrArg _ e)) fun kn => kn.elim (un n a.1 (a.2.trans (saidIn_manage c p).symm) m mt.1) (new m mt.1 n a.1).2.1) cs o.are o.one o.row w fun m mt hv => (hs m mt.1).2.1 ((now_ _).1.mpr hv)
  rw [← at_] at x
  have x : Out c k p e := x
  constructor
  · intro ⟨n, _⟩
    have hv : e.has v := by rw [h1]; exact (now_ v).1.mp n
    exact Classical.byContradiction fun no => have ⟨a, b⟩ := not_or.mp no
      (none_iff tk).mp ⟨fun n' => a ⟨n', b⟩, b⟩ e x hv
  · intro ⟨n, _⟩
    have hv : ¬ e.has v := by rw [h1]; exact fun z => n ((now_ v).1.mpr z)
    exact Classical.byContradiction fun no => have ⟨a, b⟩ := not_or.mp no
      hv ((sure_iff tk).mp ⟨Classical.byContradiction fun n' => a ⟨n', b⟩, b⟩ e x)
/-- **If every change was confirmed by more than half of those who managed then, and at least two, the last one is beyond dispute** (RIGHTS-42), as long as nobody had named what turns up. -/
theorem equal_firm (ti : Timely h) (row : (equal c).InRow h p) (all : ∀ s, (equal c).Change h p s → (equal c).Seconded h p s) : (equal c).Steady false h p := by
  classical
  refine fun T ⟨tk, hs, new, _⟩ un honest => ?_
  have un := un rfl
  have ⟨cs, o, mom⟩ := in_order ti row
  have now_ := fun v => o.now ti v
  have at_ : At (T.map .record ++ h) (c.list p) = _ := late_at (h := h) (fun t m => (hs t m).1) (c.list p)
  -- Whoever is honest knows every act that is here as well. That makes no difference.
  let H : Who → Prop := Honest h ((equal c).saidIn p .manage) T
  let W : Signed Record := { people c with knows := fun n m => (n = m ∨ n.heeds m) ∨ m.managers = .nothing ∧ n ∈ T ∧ At h (c.list p) m, self := fun _ => .inl (.inl rfl), spares := fun n m => n = m, spares_self := fun _ => rfl, early := fun _ _ s _ => .inl (.inl s) }
  have re : Ecrdt.Equal.Resigned (people c) W := ⟨rfl, rfl, rfl, fun _ _ d => ⟨fun k => k.resolve_right fun k => d k.1, .inl⟩, rfl⟩
  have level : ∀ a : List Record, Ecrdt.Equal.Level (read c a) (a.foldl (Ecrdt.Equal.Roll.step W) (start W (· ∈ c.first)).roll) := by
    have go : ∀ (a : List Record) (r q : Roll Record), Ecrdt.Equal.Level r q → Ecrdt.Equal.Level (a.foldl (Ecrdt.Equal.Roll.step (people c)) r) (a.foldl (Ecrdt.Equal.Roll.step W) q) := fun a => by
      induction a with
      | nil => exact fun _ _ l => l
      | cons x a ih => exact fun r q l => ih _ _ (by unfold Ecrdt.Equal.Roll.step; rw [← l.has]; exact Ecrdt.Equal.level_then re l x)
    exact fun a => go a _ _ ⟨rfl, rfl, rfl, rfl, rfl⟩
  have wrow : cs.Pairwise fun a b => W.after b a := o.row.imp_of_mem fun {a b} ma mb l => ⟨.inl l.1, fun k => k.elim l.2 fun k => ((o.are b).mp mb).2 k.1⟩
  have T_in : ∀ t ∈ T, ∀ n, At h (c.list p) n → n ≠ t := fun t m n a e => (new t m n a.1).1 (congrArg _ e)
  have conf := Ecrdt.Equal.in_a_row_all (w := W) (A := At h (c.list p)) (H := H) cs (start W (· ∈ c.first)) (fun s m => ⟨((o.are s).mp m).1, id, ((o.are s).mp m).2, o.one s m⟩) wrow (fun n l => (o.are n).mpr ⟨l.here, l.change⟩) fun a s b e => by
    have ⟨om, tm⟩ := mom a s b e
    have at_a := fun v => om.now tm v
    have lv := level a
    have ms : s ∈ cs := by rw [e]; simp
    have cs_ : (equal c).Change h p s := change_iff.mpr ⟨((o.are s).mp ms).1, ((o.are s).mp ms).2, o.one s ms⟩
    -- To know of it is to have signed something there that names it.
    have knows_ : ∀ v, (equal c).Knows h s v → ∃ m, At h (c.list p) m ∧ m.who = v ∧ W.knows m s ∧ W.own m := fun v ⟨m, ⟨hm, me⟩, mp_, b, _, k⟩ => ⟨m, ⟨hm, mp_.trans cs_.2.1 |>.trans (saidIn_manage c p)⟩, b, .inl k, me⟩
    have single := (Ecrdt.Equal.ends_single (Ecrdt.Equal.start_single _) (w := W) (r := (start W (· ∈ c.first)).roll) (G := fun _ => False) (e := (start W (· ∈ c.first)).roll) ((Ecrdt.Equal.ends_none fun _ => id).mpr rfl))
    have one_owner : ∀ u v, (read c a).owner u → (read c a).owner v → u = v := fun u v x y => by
      have ⟨all, e, z⟩ := om.reads tm
      have ⟨t, g, l, xg, eo⟩ := (comes_people _ p fun _ b => b = e.owner).mpr ⟨e, z, rfl⟩
      rw [← (all e z).2, ← eo] at x y
      exact (owner_one l xg).elim (fun ⟨_, _, one⟩ => (one u x).trans (one v y).symm) fun n => absurd x (n u)
    show Ecrdt.Equal.Firm _ H _ _ ∨ _
    rcases honest s cs_ (all s cs_) with ⟨u, ow, k, hu⟩ | ⟨⟨every, yes, ie, ne, ny, my, l, two⟩, there⟩ | ⟨u, one, _, hu⟩
    rotate_left 2
    · exact .inr ⟨u, hu, fun q hq => one q ((at_a q).1.mpr (lv.has ▸ hq))⟩
    all_goals refine .inl ?_
    · have ow : (read c a).owner u := (at_a u).2.2.mp ow
      exact .inl ⟨⟨u, lv.owner ▸ ow⟩, fun v x => by cases one_owner v u (lv.owner ▸ x) ow; exact ⟨hu, knows_ _ k, id⟩⟩
    by_cases sp : ∃ u, (read c a).owner u ∧ ∃ m, At h (c.list p) m ∧ m.who = u ∧ W.knows m s ∧ W.own m
    · obtain ⟨u, ow, m, am, b, k⟩ := sp
      exact .inl ⟨⟨u, lv.owner ▸ ow⟩, fun v x => by cases one_owner v u (lv.owner ▸ x) ow; exact ⟨fun t mt e => absurd (e ▸ there _ ((at_a _).2.2.mpr ow)) (hs t mt).2.1, ⟨m, am, b, k⟩, id⟩⟩
    refine Ecrdt.Equal.Firm.more (fun v x => .inr ⟨fun t mt e => ?_, id⟩) ⟨every, yes, fun v => (ie v).trans ⟨fun ⟨n, no⟩ => ⟨lv.has ▸ (at_a v).1.mp n, fun x => absurd ((at_a v).2.2.mpr (lv.owner ▸ x)) no⟩, fun ⟨n, k⟩ => ⟨(at_a v).1.mpr (lv.has ▸ n), fun x => ?_⟩⟩, ne, ny,
      fun v m => ⟨(ie v).mp (my v m).1 |> fun ⟨n, no⟩ => ⟨lv.has ▸ (at_a v).1.mp n, fun x => absurd ((at_a v).2.2.mpr (lv.owner ▸ x)) no⟩, (my v m).2.2, knows_ v (my v m).2.1, id⟩, l, two⟩
    · exact absurd (e ▸ there v ((at_a v).2.2.mpr (lv.owner ▸ x))) (hs t mt).2.1
    · have ow := (at_a v).2.2.mp x
      exact sp ⟨v, ow, k (lv.owner ▸ ow)⟩
  have sh := Ecrdt.Equal.still_out (w := W) (A := At h (c.list p)) (T := fun n => n ∈ T ∧ n.part = c.list p) (L := (cs.foldl (Ecrdt.Equal.Roll.step W) (start W (· ∈ c.first)).roll).has) (own := (cs.foldl (Ecrdt.Equal.Roll.step W) (start W (· ∈ c.first)).roll).owner)
    (by rw [← at_]; exact few_at _ _) (conf.weaken fun r e => by rw [e]; exact ⟨rfl, rfl⟩)
    (fun n m a mt kn => kn.elim (fun k => k.elim (T_in m mt.1 n a) fun k => k.elim (un n a.1 (a.2.trans (saidIn_manage c p).symm) m mt.1) (new m mt.1 n a.1).2.1) fun k => T_in n k.2.1 n a rfl)
    (fun m mt hm n a => by
      by_cases d : n.managers = .nothing
      · exact .inr ⟨d, mt.1, a⟩
      · exact .inl (.inr (.inl (hm m mt.1 rfl n a.1 (does_word d) (a.2.trans (saidIn_manage c p).symm)))))
    fun m mt hv => (hs m mt.1).2.1 ((now_ _).1.mpr (by rw [(level cs).has]; exact hv))
  rw [← at_] at sh
  -- So it is as it was.
  have out : ∀ e, Out c (T.map .record ++ h) p e → e.has = (read c cs).has := fun e ⟨t, g, st, x⟩ => by
    obtain ⟨t', l', _, en⟩ := Ecrdt.Equal.level_last re (s' := start W (· ∈ c.first)) ⟨g, st⟩ rfl ⟨rfl, rfl, rfl, rfl, rfl⟩
    obtain ⟨e', x', lv⟩ := en e x
    rw [lv.has, (sh.2 e' ⟨t', l'.1, l'.2, x'⟩).1, (level cs).has]
  intro v
  have ⟨n, no, _⟩ := now_ v
  by_cases k : (read c cs).has v
  · have ⟨a, b⟩ := (sure_iff tk).mpr fun e x => (out e x).symm ▸ k
    exact ⟨⟨fun _ => n.mpr k, fun _ => a⟩, ⟨fun o => absurd o b, fun o => absurd o no⟩⟩
  · have ⟨a, b⟩ := (none_iff tk).mpr fun e x i => k ((out e x) ▸ i)
    exact ⟨⟨fun z => absurd z a, fun z => absurd (n.mp z) k⟩, ⟨fun o => absurd o b, fun o => absurd o no⟩⟩
/-- **The present list is all that anybody has to know** (RIGHTS-40), however many it takes and whoever owns the document. Two pasts show the same people, nothing is open in either, and nobody waits. Whatever is signed from now on by people who have heard everything in both comes out the same. -/
theorem equal_present {k : List Fact} {F : List Record} (tih : Timely h) (tik : Timely k) (tfh : Timely (F.map .record ++ h)) (tfk : Timely (F.map .record ++ k)) (uh : (equal c).Undisputed h p) (uk : (equal c).Undisputed k p)
    (same : ∀ v, nowHas c h v p .manage ↔ nowHas c k v p .manage) (own : ∀ o, (equal c).owner h p o ↔ (equal c).owner k p o) (nh : (equal c).NoWish h p) (nk : (equal c).NoWish k p)
    (after : ∀ f ∈ F, f.doc = home ∧ f.part = c.list p ∧ ∀ r, Here h r ∨ Here k r → r.name ≠ f.name ∧ f.name ∉ r.told ∧ (r.isWord → Near f.part r.part → r.name ∈ f.heard)) (v : Who) :
    (nowHas c (F.map .record ++ h) v p .manage ∧ ¬ open_ c (F.map .record ++ h) v p .manage ↔ nowHas c (F.map .record ++ k) v p .manage ∧ ¬ open_ c (F.map .record ++ k) v p .manage) ∧
      (¬ nowHas c (F.map .record ++ h) v p .manage ∧ ¬ open_ c (F.map .record ++ h) v p .manage ↔ ¬ nowHas c (F.map .record ++ k) v p .manage ∧ ¬ open_ c (F.map .record ++ k) v p .manage) := by
  let q := c.list p
  -- They all know every act of either past as well.
  let W : Signed Record := { people c with knows := fun n m => (n = m ∨ n.heeds m) ∨ m.managers = .nothing ∧ n ∈ F ∧ (At h q m ∨ At k q m), self := fun _ => .inl (.inl rfl), spares := fun n m => n = m, spares_self := fun _ => rfl, early := fun _ _ s _ => .inl (.inl s) }
  have re : Ecrdt.Equal.Resigned (people c) W := ⟨rfl, rfl, rfl, fun _ _ d => ⟨fun k => k.resolve_right fun k => d k.1, .inl⟩, rfl⟩
  have plain : ∀ (h : List Fact) (P : (Who → Prop) → (Who → Prop) → Prop), (∃ e, Out c h p e ∧ P e.has e.owner) ↔ ∃ e, Comes W (At h q) (start W (· ∈ c.first)) e ∧ P e.has e.owner := fun h P => by
    constructor
    · rintro ⟨e, ⟨t, g, s, x⟩, y⟩
      obtain ⟨t', l', _, en⟩ := Ecrdt.Equal.level_last re (s' := start W (· ∈ c.first)) ⟨g, s⟩ rfl ⟨rfl, rfl, rfl, rfl, rfl⟩
      obtain ⟨e', x', lv⟩ := en e x; exact ⟨e', ⟨t', l'.1, l'.2, x'⟩, by rw [← lv.has, ← lv.owner]; exact y⟩
    · rintro ⟨e, ⟨t, g, s, x⟩, y⟩
      obtain ⟨t', l', _, en⟩ := Ecrdt.Equal.level_last re.symm (s' := start (people c) (· ∈ c.first)) ⟨g, s⟩ rfl ⟨rfl, rfl, rfl, rfl, rfl⟩
      obtain ⟨e', x', lv⟩ := en e x; exact ⟨e', ⟨t', l'.1, l'.2, x'⟩, by rw [← lv.has, ← lv.owner]; exact y⟩
  -- One past by itself.
  have past : ∀ {h : List Fact}, (∀ m, At h q m → ∀ f ∈ F, m ≠ f) → Timely h → (equal c).Undisputed h p → (equal c).NoWish h p → Ecrdt.Equal.Grounded W (At h q) ∧ (∃ e, Comes W (At h q) (start W (· ∈ c.first)) e) ∧
      (∀ e, Comes W (At h q) (start W (· ∈ c.first)) e → e.has = (fun v => nowHas c h v p .manage) ∧ e.owner = fun v => (equal c).owner h p (Option.some v)) ∧ Ecrdt.Equal.Calm W (At h q) (· ∈ c.first) := fun {h} old ti un nw => by
    have is_ : ∀ e, Comes W (At h q) (start W (· ∈ c.first)) e → e.has = (fun v => nowHas c h v p .manage) ∧ e.owner = fun v => (equal c).owner h p (Option.some v) := fun e x => by
      constructor
      · funext v
        refine propext ⟨fun i => Classical.byContradiction fun n => ?_, fun n => Classical.byContradiction fun i => ?_⟩
        · obtain ⟨e', y, z⟩ := (plain h fun a _ => a v).mpr ⟨e, x, i⟩; exact (none_iff ti).mp ⟨n, un.1 v⟩ e' y z
        · obtain ⟨e', y, z⟩ := (plain h fun a _ => ¬ a v).mpr ⟨e, x, i⟩; exact z ((sure_iff ti).mp ⟨n, un.1 v⟩ e' y)
      · funext v
        obtain ⟨t, g, l, xg, eg⟩ := (comes_people h p fun _ b => b = e.owner).mpr ((plain h fun _ b => b = e.owner).mpr ⟨e, x, rfl⟩)
        have one := owner_one l xg
        have of_ : g.owner v → (equal c).owner h p (Option.some v) := fun o => Classical.byContradiction fun n => not_owner n l xg o
        refine propext ⟨fun o => of_ (by rw [eg]; exact o), fun o => ?_⟩
        rcases one with ⟨u, ou, _⟩ | none_
        · have : Option.some u = Option.some v := un.2 _ _ (Classical.byContradiction fun n => not_owner n l xg ou) o
          cases this; rw [← eg]; exact ou
        · have : (equal c).owner h p none := ⟨t, l, g, xg, fun u => ⟨fun z => absurd z (none_ u), fun z => nomatch z⟩⟩
          cases un.2 _ _ this o
    refine ⟨?_, ?_, is_, fun e x m s => ?_⟩
    · obtain ⟨time, t⟩ := ti
      exact ⟨fun r => time r.name, fun n m a b k => by
        rcases k.1 with (e | k') | ⟨_, mf, _⟩
        · exact absurd (.inl (.inl e.symm)) k.2
        · exact t n a.1 _ (heeds_told k')
        · exact absurd rfl (old n a n mf)⟩
    · have ⟨e, x⟩ := out_some (c := c) (p := p) ti; have ⟨e', y, _⟩ := (plain h fun _ _ => True).mp ⟨e, x, trivial⟩; exact ⟨e', y⟩
    · have ⟨am, d1, d2⟩ := Ecrdt.Equal.waits_one x m s
      have on := Ecrdt.Equal.waits_there x m s
      have cm : (equal c).Change h p m := change_iff.mpr ⟨am, d1, d2⟩
      rw [(is_ e x).1] at on
      have ⟨noh, wish⟩ := nw m cm on
      obtain ⟨_, _, w', u, b, z⟩ := cm
      rcases z with ⟨t, rfl⟩ | ⟨l, rfl⟩ | ⟨k, l, rfl⟩
      · have := wish (.in_ u .manage) (by unfold Record.wants; rw [b])
        exact .inr (.inl ⟨u, by show m.managers = _; unfold Record.managers; rw [b]; rfl, by rw [(is_ e x).1]; exact this.1⟩)
      · have := wish (.out u .manage) (by unfold Record.wants; rw [b])
        exact .inr (.inr ⟨u, by show m.managers = _; unfold Record.managers; rw [b], by rw [(is_ e x).1]; exact this.1⟩)
      · exact absurd b (noh _ _ _)
  have oh : ∀ m, At h q m → ∀ f ∈ F, m ≠ f := fun m a f mf e => ((after f mf).2.2 m (.inl a.1)).1 (congrArg _ e)
  have ok : ∀ m, At k q m → ∀ f ∈ F, m ≠ f := fun m a f mf e => ((after f mf).2.2 m (.inr a.1)).1 (congrArg _ e)
  have ⟨gh, eh, sh, qh⟩ := past oh tih uh nh
  have ⟨gk, ek, sk, qk⟩ := past ok tik uk nk
  have follows : ∀ {h' : List Fact}, (∀ r, Here h' r → Here h r ∨ Here k r) → (∀ m, At h' q m → At h q m ∨ At k q m) → Ecrdt.Equal.Follows W (At h' q) (· ∈ F) := fun {h'} here at_ n f a mf => by
    have ⟨_, fp, af⟩ := after f mf
    have ⟨n1, n2, n3⟩ := af n (here n a.1)
    refine ⟨?_, ?_⟩
    · by_cases d : n.managers = .nothing
      · exact .inr ⟨d, mf, at_ n a⟩
      · exact .inl (.inr (.inl (n3 (does_word d) (.inl (a.2.trans fp.symm)))))
    · rintro ((e | z) | ⟨_, nf, _⟩)
      · exact n1 (congrArg _ e)
      · exact n2 (heeds_told z)
      · exact (n1 : n.name ≠ f.name) (by exact absurd rfl ((after n nf).2.2 n (here n a.1)).1)
  have fut := fun P : (Who → Prop) → (Who → Prop) → Prop => Ecrdt.Equal.same_future (w := W) (A := At h q) (B := At k q) (F := (· ∈ F)) (first := (· ∈ c.first)) (first' := (· ∈ c.first)) (L := fun v => nowHas c h v p .manage) (own := fun v => (equal c).owner h p (Option.some v))
    (few_at h q) (few_at k q) (Ecrdt.Equal.few_list F) gh gk ⟨eh, sh⟩ ⟨ek, fun e x => ⟨(sk e x).1.trans (funext fun v => propext (same v).symm), (sk e x).2.trans (funext fun v => propext (own _).symm)⟩⟩ qh qk (follows (fun _ => .inl) fun _ => .inl) (follows (fun _ => .inr) fun _ => .inr) P
  have at_ : ∀ h : List Fact, At (F.map .record ++ h) q = Both (At h q) (· ∈ F) := fun h => (late_at (h := h) (fun f m => (after f m).1) q).trans (funext fun n => propext (or_congr .rfl ⟨And.left, fun m => ⟨m, (after n m).2.1⟩⟩))
  have res : ∀ P : (Who → Prop) → (Who → Prop) → Prop, (∃ e, Out c (F.map .record ++ h) p e ∧ P e.has e.owner) ↔ ∃ e, Out c (F.map .record ++ k) p e ∧ P e.has e.owner := fun P => by
    rw [plain, plain]; show (∃ e, Comes W (At _ q) _ e ∧ _) ↔ ∃ e, Comes W (At _ q) _ e ∧ _
    rw [at_ h, at_ k]; exact fut P
  constructor
  · rw [sure_iff tfh, sure_iff tfk]
    exact ⟨fun a e x => Classical.byContradiction fun n => have ⟨e', y, z⟩ := (res fun s _ => ¬ s v).mpr ⟨e, x, n⟩; z (a e' y), fun a e x => Classical.byContradiction fun n => have ⟨e', y, z⟩ := (res fun s _ => ¬ s v).mp ⟨e, x, n⟩; z (a e' y)⟩
  · rw [none_iff tfh, none_iff tfk]
    exact ⟨fun a e x n => have ⟨e', y, z⟩ := (res fun s _ => s v).mpr ⟨e, x, n⟩; a e' y z, fun a e x n => have ⟨e', y, z⟩ := (res fun s _ => s v).mp ⟨e, x, n⟩; a e' y z⟩
/-! ## What waits for a second word -/

/-- Whatever these people signed, it can be read in time. -/
theorem signs_timely {D : List Who} {l : List Fact} (ti : Timely h) (x : (equal c).Signs D p h l) : Timely (l ++ h) := by
  induction x with
  | none => exact ti
  | more l s x _ _ _ _ pr ih => exact timely_more ih (fun r a => pr.new r ⟨.inl a.1, a.2⟩) pr.itself
theorem signs_by {D : List Who} {l : List Fact} (x : (equal c).Signs D p h l) : ∀ r, .record r ∈ l → r.who ∈ D := by
  induction x with
  | none => exact fun _ m => nomatch m
  | more l s x _ by_ _ _ _ ih => exact fun r m => (List.mem_cons.mp m).elim (fun e => by cases e; exact by_) (ih r)
/-- **What the first of several has said is shown as waiting** (9.15), as long as one word is missing for each of `D`, and it says who can complete it. Nobody ever let this person in, or nobody ever spoke against them, so that nothing older helps. Somebody was there from the beginning against whom nobody ever spoke. The document belongs to none of them. -/
theorem equal_first_waits {r : Record} {v x : Who} {D : List Who} (good : ∀ o, c.owner = Option.some o → o ∈ c.first) (ti : Timely h) (un : (equal c).Undisputed h p) (two : c.takes = D.length + 1) (some_ : D ≠ []) (nd : (r.who :: D).Nodup) (there : ∀ d ∈ r.who :: D, nowHas c h d p .manage)
    (nv : v ∉ r.who :: D) (own : ∀ d, d ∈ r.who :: D ∨ d = v → ¬ (equal c).owner h p (Option.some d)) (own0 : ∀ d ∈ D, ¬ (equal c).owner [] p (Option.some d)) (at_ : r.part = c.list p) (pr : (equal c).Proper h r .manage)
    (fx : nowHas c [] x p .manage) (xd : x ∉ D) (stays : ∀ s, Here h s → s.part = c.list p → ¬ s.against x) (hands : ∀ s, Here h s → ∀ q k l, s.body ≠ .says (.hand q k l))
    (new : ∀ u, Here h u → u.part = r.part → (∀ t l, u.body ≠ .says (.give v .manage t l)) ∧ ∀ l, u.body ≠ .says (.stop v .manage l))
    (b : (r.body = .says (.give v .manage [] []) ∧ ¬ nowHas c [] v p .manage ∧ ∀ s, Here h s → ¬ (people c).lets s v) ∨ (∃ l, r.body = .says (.stop v .manage l)) ∧ nowHas c [] v p .manage ∧ ∀ s, Here h s → s.part = c.list p → ¬ s.against v) :
    (equal c).Waits (.record r :: h) p r := by
  have e_ := saidIn_manage c p
  have law := equal_lawful c
  have near_r : Near p r.part := at_ ▸ list_near c p
  have ti1 : Timely (.record r :: h) := timely_more ti (fun u a => pr.new u ⟨.inl a.1, a.2⟩) pr.itself
  -- What nobody but people of `D` said does nothing.
  have res : ∀ {k : List Fact} {C : Who → Prop}, Timely k → (∀ d, C d → d ∈ D) → (∀ s, Here k s → C s.who ∨ Here h s ∨ s = r.mum) → (∀ v, nowHas c k v p .manage ∨ open_ c k v p .manage → (equal c).LetIn k p C v) ∧
      ∀ v, nowHas c [] v p .manage → ¬ (nowHas c k v p .manage ∧ ¬ open_ c k v p .manage) → ∃ r, Here k r ∧ r.part = c.list p ∧ r.against v ∧ (¬ C r.who ∨ r.who = v) := fun {k C} tk cd from_ =>
    equal_one_alone (p := p) good tk (C := C) (x := x) (fun l nl all => by rw [two]; exact Nat.lt_succ_of_le (Ecrdt.Equal.length_le nl fun d m => cd d (all d m).1)) (fun z => xd (cd x z)) fx
      (fun s hs ps nc ag => ((from_ s hs).resolve_left nc).elim (fun z => stays s z ps ag) fun z => by subst z; rcases ag with ⟨_, bd⟩ | ⟨_, _, _, bd, _⟩ <;> cases bd)
      (fun o ow z => own0 o (cd o z) ow) fun s hs nc q z l _ bd => ((from_ s hs).resolve_left nc).elim (fun y => hands s y q z l bd) fun y => by subst y; cases bd
  have not_in : ∀ {k : List Fact} {C : Who → Prop}, Timely k → (∀ d, C d → d ∈ D) → (∀ s, Here k s → C s.who ∨ Here h s ∨ s = r.mum) → ¬ nowHas c [] v p .manage → (∀ s, Here h s → ¬ (people c).lets s v) → ¬ nowHas c k v p .manage := fun tk cd from_ nf nl n => by
    rcases (res tk cd from_).1 v (.inl n) with z | ⟨s, q, t, l, hs, _, nc, bd, o⟩
    · exact nf z
    · rcases (from_ s hs).resolve_left nc with z | z
      · exact nl s z (lets_is.mpr ⟨q, t, l, bd, o⟩)
      · subst z; cases bd
  have still : ∀ {k : List Fact} {C : Who → Prop}, Timely k → (∀ d, C d → d ∈ D) → (∀ s, Here k s → C s.who ∨ Here h s ∨ s = r.mum) → nowHas c [] v p .manage → (∀ s, Here h s → s.part = c.list p → ¬ s.against v) → nowHas c k v p .manage := fun tk cd from_ fv na =>
    Classical.byContradiction fun n => by
      obtain ⟨s, hs, ps, ag, o⟩ := (res tk cd from_).2 v fv fun z => n z.1
      have nc : ¬ _ := o.elim id fun e z => nv (.tail _ (cd v (e ▸ z)))
      rcases (from_ s hs).resolve_left nc with z | z
      · exact na s z ps ag
      · subst z; rcases ag with ⟨_, bd⟩ | ⟨_, _, _, bd, _⟩ <;> cases bd
  have two' : 1 < c.takes := by rw [two]; cases D with | nil => exact absurd rfl some_ | cons a l => simp
  obtain ⟨d0, m0⟩ := List.exists_mem_of_ne_nil D some_
  have same := equal_first_word (p := p) (r := r) (v := v) ti two' un ⟨d0, fun e => (List.nodup_cons.mp nd).1 (e ▸ m0), there d0 (.tail _ m0)⟩ (own _ (.inl (.head _))) (fun e => nv (e ▸ .head _)) at_ pr (b.imp And.left And.left) new
  have nr : .record r ∉ h := fun m => (pr.new r ⟨.inl m, pr.here⟩).1 rfl
  -- If she had said nothing, there would be this.
  have gone : without r.name (.record r :: h) = .record r.mum :: h := by
    have tail : ∀ f ∈ h, (match f with | .record u => if u.name = r.name ∧ u.doc = home then .record u.mum else .record u | f => f) = f := fun f m => by
      cases f with
      | record u => exact ite_eq_right fun e => (pr.new u ⟨.inl m, e.2⟩).1 e.1
      | _ => rfl
    unfold without; rw [List.map_cons]
    refine congr (congrArg List.cons (ite_eq_left ⟨rfl, pr.here⟩)) ?_
    exact (List.map_congr_left tail).trans (List.map_id h)
  have dn := List.nodup_cons.mp nd
  -- What one says, all say.
  let w : Word := match r.body with | .says w => w | _ => .heardOf 0
  have rb : r.body = .says w := by rcases b with ⟨e, _⟩ | ⟨⟨l, e⟩, _⟩ <;> simp only [w, e]
  have st : w.staff := by
    rcases b with ⟨e, _⟩ | ⟨⟨l, e⟩, _⟩
    · exact ⟨v, .inl (Body.says.inj (rb.symm.trans e))⟩
    · exact ⟨v, .inr ⟨l, Body.says.inj (rb.symm.trans e)⟩⟩
  let k := onlyPart (.record r :: h) p
  have ek : k = .record r :: onlyPart h p := by
    show List.filter _ _ = _; rw [List.filter_cons]
    refine ite_eq_left ?_
    show (r.part == p || r.part == everywhere) = true
    rcases near_r with e | e <;> simp [e]
  have g0 : Agree p h (onlyPart h p) := fun f i => (only_agrees h p f i).symm
  have ti0 : Timely (onlyPart h p) := only_timely ti
  have sure0 : ∀ d ∈ r.who :: D, nowHas c (onlyPart h p) d p .manage ∧ ¬ open_ c (onlyPart h p) d p .manage := fun d m =>
    ⟨(((law.near g0).2.2 d).2 .manage).mp (there d m), fun z => un.1 d (((law.nearby g0 d).1 .manage).mpr z)⟩
  have said : ∀ vs, (equal c).Written p k (D.map fun d => ⟨d, w⟩) vs → Timely (vs.map .record ++ k) ∧ ∀ t e, c.Last (vs.map .record ++ k) p t → c.End (vs.map .record ++ k) p t e → (r.managers = .in_ v → e.has v) ∧ (r.managers = .out v → ¬ e.has v) := fun vs wr => by
    have W := wrote wr
    have tk : Timely k := by rw [ek]; exact timely_more ti0 (fun u a => pr.new u ⟨.inl (only_sub _ a.1), a.2⟩) pr.itself
    refine ⟨W.timely tk, fun t e l y => ?_⟩
    have rk : Here k r := by rw [ek]; exact ⟨.head _, pr.here⟩
    have up : ∀ {u}, Here (onlyPart h p) u → Here k u := fun a => by rw [ek]; exact ⟨.tail _ a.1, a.2⟩
    have are : ∀ u ∈ vs, u.who ∈ D ∧ u.body = r.body ∧ u.doc = home ∧ u.part = c.list p := fun u m => by
      have ⟨a1, a2, t, mt, by_, bd⟩ := W.are u m
      obtain ⟨q, mq, rfl⟩ := List.mem_map.mp mt; exact ⟨by_ ▸ mq, bd.trans rb.symm, a1, a2⟩
    have stays_ : ∀ {u : Record}, u.body = r.body → u.stays = r.stays ∧ u.managers = r.managers := fun e => by unfold Record.stays Record.managers; rw [e]; exact ⟨rfl, rfl⟩
    have chg : r.managers ≠ .nothing := by rcases b with ⟨e, _⟩ | ⟨⟨l, e⟩, _⟩ <;> unfold Record.managers <;> rw [e] <;> nofun
    have N : New c (onlyPart h p) p (r :: vs.reverse) := by
      refine ⟨fun u m t a wo => ?_, fun u m t a => ?_, fun u m u' m' z => ?_⟩
      · rcases List.mem_cons.mp m with rfl | m
        · exact pr.hears t ⟨only_sub _ a.1.1, a.1.2⟩ wo (.inl (a.2.trans at_.symm))
        · exact W.hears u (List.mem_reverse.mp m) t ⟨up a.1, a.2⟩ wo
      · rcases List.mem_cons.mp m with rfl | m
        · exact pr.new t ⟨.inl (only_sub _ a.1), a.2⟩
        · exact W.new u (List.mem_reverse.mp m) t ⟨.inl (up a).1, a.2⟩
      · have z : u'.name ∈ r.stays := by
          rcases List.mem_cons.mp m with rfl | m
          · exact z
          · exact (stays_ (are u (List.mem_reverse.mp m)).2.1).1 ▸ z
        rcases List.mem_cons.mp m' with rfl | m'
        · exact pr.itself (stays_told z)
        · exact (W.new u' (List.mem_reverse.mp m') r ⟨.inl rk.1, rk.2⟩).2 (stays_told z)
    have ch : ∀ u ∈ vs, u.managers ≠ .nothing := fun u m => (stays_ (are u m).2.1).2 ▸ chg
    have row : Ecrdt.Equal.Row (plus c (onlyPart h p) p (r :: vs.reverse)) (At (onlyPart h p) (c.list p)) (r :: vs.reverse) := by
      refine ⟨N.after, List.pairwise_cons.mpr ⟨fun u m => ?_, List.pairwise_reverse.mpr (W.row.imp_of_mem fun {y x} my mx l => ⟨.inl (.inr (.inl l.1)), fun z => z.elim (fun z => z.elim (fun e => l.2.2 (congrArg _ e)) fun z => l.2.1 (heeds_told z)) fun z => ch y my z.1⟩)⟩⟩
      have m := List.mem_reverse.mp m
      have ⟨n1, n2⟩ := W.new u m r ⟨.inl rk.1, rk.2⟩
      exact ⟨.inl (.inr (.inl (W.hears u m r ⟨rk, at_⟩ ⟨w, rb⟩))), fun z => z.elim (fun z => z.elim (fun e => n1 (congrArg _ e)) fun z => n2 (heeds_told z)) fun z => ch u m z.1⟩
    have ⟨_, all⟩ := managers_agree (me := r.who) (w := v) (D := D) (s := r) (vs := vs.reverse) ti0 sure0 nd (.inl (by show c.takes ≤ _; rw [two]; exact Nat.le_refl _)) nv rfl pr.here at_ N row
      (fun d m => have ⟨u, mu, e, _⟩ := W.every ⟨d, w⟩ (List.mem_map.mpr ⟨d, m, rfl⟩); ⟨u, List.mem_reverse.mpr mu, e⟩) fun u m => are u (List.mem_reverse.mp m)
    have sw : ∀ q, At (vs.map .record ++ k) q = At (vs.reverse.map .record ++ .record r :: onlyPart h p) q := fun q => funext fun u => propext (and_congr_left fun _ => and_congr_left fun _ => by rw [ek]; simp [List.mem_append, List.mem_map, List.mem_reverse])
    have ⟨s1, s2, _, _⟩ := same_at (c := c) (p := p) (sw p) (sw _)
    have ⟨a, b'⟩ := all t e (s1 ▸ l) (s2 ▸ y)
    exact ⟨a, fun d => (b' d fun o => own v (.inr rfl) (((equal_whose c).1 g0 _).mpr o)).1⟩
  have each : ∀ t ∈ D.map (fun d => (⟨d, w⟩ : Draft)), t.by_ ∈ D ∧ t.says.staff := fun t m => by obtain ⟨_, mq, rfl⟩ := List.mem_map.mp m; exact ⟨mq, st⟩
  -- And without what she said they cannot.
  have cannot : ∀ l, (equal c).Signs D p (onlyPart (.record r.mum :: h) p) l → Timely (l ++ onlyPart (.record r.mum :: h) p) ∧ ∀ s, Here (l ++ onlyPart (.record r.mum :: h) p) s → s.who ∈ D ∨ Here h s ∨ s = r.mum := fun l sg => by
    have tm : Timely (.record r.mum :: h) := ti1.imp fun time t u a n m => by
      rcases List.mem_cons.mp a.1 with e | i
      · cases e; exact t r ⟨.head _, pr.here⟩ n (by have : r.mum.told = r.under ++ r.heard ++ [] ++ [] ++ [] := rfl; rw [this] at m; unfold Record.told; simp only [List.append_nil] at m; exact List.mem_append_left _ (List.mem_append_left _ (List.mem_append_left _ m)))
      · exact t u ⟨.tail _ i, a.2⟩ n m
    refine ⟨signs_timely (only_timely tm) sg, fun s hs => ?_⟩
    rcases List.mem_append.mp hs.1 with m | m
    · exact .inl (signs_by sg s m)
    · rcases List.mem_cons.mp (only_sub _ m) with e | m
      · exact .inr (.inr (by cases e; rfl))
      · exact .inr (.inl ⟨m, hs.2⟩)
  have can_ : ∀ {aim}, (∀ vs, (equal c).Written p k (D.map fun d => ⟨d, w⟩) vs → (equal c).Reached (vs.map .record ++ k) p aim) → (equal c).Can (.record r :: h) p D aim := fun so =>
    said_can law (equal_clear c) each (fun _ _ => ⟨0, trivial⟩) so
  refine ⟨⟨.head _, pr.here⟩, at_.trans e_.symm, ?_⟩
  rcases b with ⟨e, nf, nl⟩ | ⟨⟨l, e⟩, fv, na⟩
  · refine ⟨.in_ v .manage, by unfold Record.wants; rw [e], fun z => ?_, D, dn.1, can_ fun vs wr => ?_, ?_⟩
    · exact not_in (C := fun _ => False) ti (fun _ => False.elim) (fun _ hs => .inr (.inl hs)) nf nl ((same v).1.mp z.1)
    · have ⟨tk, all⟩ := said vs wr
      exact certain_now tk fun t e' l y => (all t e' l y).1 (by unfold Record.managers; rw [e]; rfl)
    · rw [gone]; rintro ⟨l, sg, z⟩
      have ⟨tk, from_⟩ := cannot l sg
      exact not_in (C := (· ∈ D)) tk (fun _ => id) from_ nf nl z.1
  · refine ⟨.out v .manage, by unfold Record.wants; rw [e], fun z => ?_, D, dn.1, can_ fun vs wr => ?_, ?_⟩
    · exact z.1 ((same v).1.mpr (still (C := fun _ => False) ti (fun _ => False.elim) (fun _ hs => .inr (.inl hs)) fv na))
    · have ⟨tk, all⟩ := said vs wr
      have n : ¬ c.Maybe (vs.map .record ++ k) p (·.has v) := fun ⟨t, l, e', y, i⟩ => (all t e' l y).2 (by unfold Record.managers; rw [e]) i
      exact ⟨fun z => n (now_maybe tk z), fun z => n z.2.1⟩
    · rw [gone]; rintro ⟨l, sg, z⟩
      have ⟨tk, from_⟩ := cannot l sg
      exact z.1 (still (C := (· ∈ D)) tk (fun _ => id) from_ fv na)
end

/-! ## All of it together -/

section
variable (c : Choice)
theorem equal_atWorst : (equal c).AtWorst false := fun ti row late un few v => equal_late ti row late (un rfl) few v
theorem equal_half : (equal c).HalfIsEnough false := fun ti row all => equal_firm ti row all
theorem equal_anyGroup : (equal c).AnyGroup := fun ti ne nd le sure nv => equal_group ti ne nd le sure nv
theorem equal_presentList : (equal c).PresentList := fun {_ _ p F} th tk uh uk same own nh nk after _ v =>
  have old : ∀ {h : List Fact}, Timely (F.map .record ++ h) → Timely h := fun t => t.imp fun _ q r a => q r ⟨List.mem_append_right _ a.1, a.2⟩
  equal_present (old th) (old tk) th tk uh uk same own nh nk (fun f m => ⟨(after f m).1, (after f m).2.1.trans (saidIn_manage c p), (after f m).2.2⟩) v
theorem equal_oneAlone (good : ∀ o, c.owner = Option.some o → o ∈ c.first) : (equal c).OneAlone := fun {h p C x} ti less nx fx stays own hands => by
  have e := saidIn_manage c p
  have ⟨a, b⟩ := equal_one_alone (p := p) good ti less nx fx (fun s hs ps => stays s hs (ps.trans e.symm)) own hands
  exact ⟨a, fun v fv no => have ⟨r, hr, rp, z⟩ := b v fv no; ⟨r, hr, rp.trans e.symm, z⟩⟩
/-- **Whoever says that they manage no more is off the list at once.** It takes nobody else. -/
theorem equal_goes : RIGHTS_31_stops (equal c) := fun {h p s l} ti un me ⟨u, nu, ou⟩ at_ b pr => by
  have at_ : s.part = c.list p := at_.trans (saidIn_manage c p)
  have N : New c h p [s] := new_one pr (.inl at_.symm)
  have ds : s.managers = .out s.who := by unfold Record.managers; rw [b]
  obtain ⟨t0, l0, none0⟩ := undisputed_rest ti un
  obtain ⟨ti', t, l1, none1, e1⟩ := after_one ti N pr.itself pr.here at_ l0 none0
  have y := (plus_last c h p [s] t0).1.mpr l0
  have rest : Rest (plus c h p [s]) (At h (c.list p)) (· ∈ c.first) t0.roll := ⟨t0, y.1, fun n lv => none0 n ((Ecrdt.Equal.re_live (plus_resigned c h p [s]) n).mp lv), rfl⟩
  have full := rest.full fun n a => N.after s (.head _) n a
  have wo : Works (plus c h p [s]) (· = s) t0.roll.has t0.roll s := by
    unfold Works Ecrdt.Equal.May; rw [show (plus c h p [s]).does s = .out s.who from ds]
    exact ⟨⟨full.1.mpr ((now_rest l0 none0 _).mp me), .inl ((now_rest l0 none0 _).mp me), ⟨u, nu, (now_rest l0 none0 u).mp ou⟩, fun _ => rfl⟩, .inl rfl⟩
  have e2 : t.roll.has = (fun q => q ≠ s.who ∧ t0.roll.has q) ∧ t.roll.owner = fun q => q ≠ s.who ∧ t0.roll.owner q := by
    rw [e1, show t0.roll.step (plus c h p [s]) s = _ from Ecrdt.Equal.then_works wo]; unfold Roll.with_; rw [show (plus c h p [s]).does s = .out s.who from ds]; exact ⟨rfl, rfl⟩
  refine ⟨fun n => ((now_rest l1 none1 _).mp n |> fun n => by rw [e2.1] at n; exact n.1 rfl), rest_undisputed l1 none1, fun v nv => ?_, fun o => ?_⟩
  · refine (now_rest l1 none1 v).trans (Iff.trans ?_ (now_rest l0 none0 v).symm); rw [e2.1]; exact and_iff_right nv
  · have := ((rest_says l1 none1 _).2.mp o s.who).mpr rfl; rw [e2.2] at this; exact this.1 rfl
theorem equal_firstWord (two : 1 < c.takes) : (equal c).FirstWord := fun {_ p _ _} ti un _ other no _ nv at_ pr b new => equal_first_word ti two un other no nv (at_.trans (saidIn_manage c p)) pr b new
end
end Ecrdt.One.Equals
namespace Ecrdt.One
/-- **What people are told and can ask about who may do what**: the lines of `Layer4` that both kinds of managers keep. -/
structure KeptTold (a : Deciding) (L : Library) : Prop where
  screen : Screen a L
  secret_35 : SECRET_35_told a L
  rights_14 : RIGHTS_14_told a L
  rights_19 : RIGHTS_19 a L
  rights_41 : RIGHTS_41 a L
  rights_42 : RIGHTS_42 a L
  rights_44 : RIGHTS_44 a L
  rights_45 : RIGHTS_45 a L
  rights_46 : RIGHTS_46 a L
theorem kept_told (K : Nat → Kind) {a : Deciding} {o : Placing} {b : Bool} (law : a.Lawful) (F : a.Frank) (C : a.Clear) (W : a.AtWorst b) (H : a.HalfIsEnough b) (many : 1 < a.takes → a.OneAlone ∧ a.AnyGroup ∧ a.FirstWord) : KeptTold a (asTold K a o) :=
  have S := lines_Screen (K := K) (o := o) F C
  ⟨S, lines_SECRET_35_told law F C, lines_RIGHTS_14_told law F C, lines_RIGHTS_19 law C, screen_RIGHTS_41 law F C S, lines_RIGHTS_42 law F C H, screen_RIGHTS_44 law F C S W, lines_RIGHTS_45 law C, screen_RIGHTS_46 law F C S many⟩
/-- And it still keeps whatever the library of the first layer kept. -/
theorem kept_before (K : Nat → Kind) {a : Deciding} {o : Placing} (law : a.Lawful) (C : a.Clear) (order : o.Lawful) : Kept K a o (asTold K a o) ∧ KeptToo a (asTold K a o) :=
  ⟨told_keeps law (told_asks law C) (together law order), told_keeps_too (keeps_too law)⟩
/-- **One library keeps all the lines of the first layer and all of these**, with managers in ranks, whichever rights are given together. Whoever is out can change nothing, also if somebody had named what they kept back: these keep RIGHTS_44 as the list words it. -/
theorem told_ranks (K : Nat → Kind) (g : Grouping) : ∃ L, (Kept K (ranks g) ways L ∧ KeptToo (ranks g) L) ∧ KeptTold (ranks g) L ∧ RIGHTS_44_wished (ranks g) L :=
  ⟨_, kept_before K (ranks_lawful g) (ranks_clear g) ways_lawful, kept_told K (ranks_lawful g) (ranks_frank g) (ranks_clear g) (ranks_atWorst g) (ranks_half g) (fun two => absurd two (Nat.lt_irrefl 1)), screen_RIGHTS_44_wished (ranks_lawful g) (ranks_frank g) (ranks_clear g) (lines_Screen (ranks_frank g) (ranks_clear g)) (ranks_atWorst g)⟩
/-- **And with managers who are all equal**, whatever an application chose, if whoever owns the document is among those who manage at first. These keep RIGHTS_40 as well. -/
theorem told_equals (K : Nat → Kind) (c : Equals.Choice) (good : ∀ o, c.owner = some o → o ∈ c.first) : ∃ L, (Kept K (Equals.equal c) ways L ∧ KeptToo (Equals.equal c) L) ∧ KeptTold (Equals.equal c) L ∧ RIGHTS_40 (Equals.equal c) L :=
  have law := Equals.equal_lawful c; have F := Equals.equal_frank c; have C := Equals.equal_clear c
  ⟨_, kept_before K law C ways_lawful, kept_told K law F C (Equals.equal_atWorst c) (Equals.equal_half c) (fun two => ⟨Equals.equal_oneAlone c good, Equals.equal_anyGroup c, Equals.equal_firstWord c two⟩),
    screen_RIGHTS_40 law F C (lines_Screen F C) (Equals.equal_anyGroup c) (Equals.equal_presentList c)⟩
/-! ## What equal managers do not keep, as they are -/

namespace KeptBack
open Equals (equal)
open Equals.Ask (here)
theorem nobodys {h : List Fact} {p : Part} {w : Who} : ¬ (equal four).owner h p (some w) := fun o => by
  have : ∀ {w}, (equal four).Heir h p w → False := fun x => by
    induction x with
    | first w is => cases (Equals.owner_nil.mp is).1
    | handed _ _ _ _ _ _ _ ih => exact ih
    | followed _ _ _ _ _ _ _ ih => exact ih
  exact this (Equals.equal_heir o)
theorem in_confirmed {r : Record} (x : Here (here confirmed) r) : r ∈ confirmed := by obtain ⟨_, m, e⟩ := List.mem_map.mp x.1; cases e; exact m
/-- **RIGHTS-44 as it is worded does not hold of equal managers.** Mallory was one of four, he was put out, all others confirmed it, and with one late word he manages for certain, and Alice does not. So no library that shows what is so keeps that line. -/
theorem not_RIGHTS_44 {L : Library} (S : Screen (equal four) L) : ¬ RIGHTS_44_wished (equal four) L := fun line => by
  have law := Equals.equal_lawful four; have F := Equals.equal_frank four; have C := Equals.equal_clear four
  have ti : Timely (here confirmed) := timely _ (by decide)
  have ti' : Timely (here (keptBack :: confirmed)) := timely _ (by decide)
  have ⟨un, on⟩ := he_is_out; have ⟨un', on'⟩ := he_is_back
  have en : (equal four).Entitled (here confirmed) 1 everywhere := .inl ⟨.manage, (on 1 (by decide)).mpr (by decide)⟩
  have en' : (equal four).Entitled (here (keptBack :: confirmed)) 1 everywhere := .inl ⟨.manage, (on' 1 (by decide)).mpr (by decide)⟩
  have x := line ⟨1, 1, 1⟩ (here confirmed) everywhere 1 [keptBack] ti ⟨fun s t cs ct ne => ?_, fun s hs _ q t x l b => ?_⟩ ⟨ti', fun t m => ?_, fun t m r hr => ?_, fun t m v b => by cases List.mem_singleton.mp m; cases b; exact ⟨rfl, rfl⟩⟩ (fun s _ => ⟨fun ⟨_, yes, _, _, nd, my, _, two⟩ => ?_, fun _ _ => nobodys⟩) en en' 0
  · have a0 := screen_on law F C S ⟨1, 1, 1⟩ ti en; have a1 := screen_on law F C S ⟨1, 1, 1⟩ ti' en'
    have before : (equal four).placeOf (here confirmed) everywhere 0 .manage = .yes := place_yes.mpr ⟨(on 0 (by decide)).mpr (by decide), un.1 0⟩
    have after : (equal four).placeOf (here (keptBack :: confirmed)) everywhere 0 .manage = .no := place_no.mpr ⟨fun n => (on' 0 (by decide)).mp n rfl, un'.1 0⟩
    have x := x (.inl ((a0.place 0 .manage).trans before))
    have e1 : L.manages (L.on ⟨1, 1, 1⟩ ([keptBack].map .record ++ here confirmed)) 1 everywhere 0 = .no := (a1.place 0 .manage).trans after
    rcases x with x | ⟨_, x⟩
    · have := e1.symm.trans (x.trans ((a0.place 0 .manage).trans before)); cases this
    · have := e1.symm.trans x; cases this
  · have ms := in_confirmed cs.1; have mt := in_confirmed ct.1
    have two : ∀ r ∈ confirmed, (equal four).Change (here confirmed) everywhere r → r = alice ∨ r = shown := fun r m ⟨_, _, v, q, b, z⟩ => by
      simp only [confirmed, List.mem_cons, List.not_mem_nil, or_false] at m
      rcases m with rfl | rfl | rfl | rfl | rfl
      · exfalso; cases b; rcases z with ⟨_, z⟩ | ⟨_, z⟩ | ⟨_, _, z⟩ <;> cases z
      · exfalso; cases b; rcases z with ⟨_, z⟩ | ⟨_, z⟩ | ⟨_, _, z⟩ <;> cases z
      · exfalso; cases b; rcases z with ⟨_, z⟩ | ⟨_, z⟩ | ⟨_, _, z⟩ <;> cases z
      · exact .inl rfl
      · exact .inr rfl
    have k1 : alice.heeds shown := .inl (by decide)
    have k2 : ¬ shown.heeds alice := fun k => k.elim (by decide) (by decide)
    rcases two s ms cs with rfl | rfl <;> rcases two t mt ct with rfl | rfl
    · exact absurd rfl ne
    · exact ⟨fun _ => k2, fun _ => k1⟩
    · exact ⟨fun k => absurd k k2, fun k => absurd k1 k⟩
    · exact absurd rfl ne
  · have m := in_confirmed hs
    simp only [confirmed, List.mem_cons, List.not_mem_nil, or_false] at m
    rcases m with rfl | rfl | rfl | rfl | rfl <;> cases b
  · cases List.mem_singleton.mp m; exact ⟨rfl, fun n => absurd ((on 5 (by decide)).mp n) (by decide), un.1 5⟩
  · cases List.mem_singleton.mp m
    have m := in_confirmed hr
    simp only [confirmed, List.mem_cons, List.not_mem_nil, or_false] at m
    rcases m with rfl | rfl | rfl | rfl | rfl <;> exact ⟨by decide, by decide, by decide, by decide⟩
  · match yes, nd, two, my with
    | y :: z :: _, nd, _, my =>
      have one : ∀ v, (∃ t ∈ [keptBack], t.who = v) → v = 5 := fun v ⟨t, m, e⟩ => by cases List.mem_singleton.mp m; exact e.symm
      exact (List.nodup_cons.mp nd).1 ((one y (my y (.head _)).2).trans (one z (my z (.tail _ (.head _))).2).symm ▸ .head _)
end KeptBack
end Ecrdt.One
