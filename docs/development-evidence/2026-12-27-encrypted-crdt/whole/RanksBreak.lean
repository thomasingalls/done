import RanksMeet
/-! **For each law about what a device writes but `Joins`, and for each of the three lines about ranks, a way of deciding that is plainly wrong and that this alone forbids.** All of them keep `Deciding.Lawful`. So whoever builds one of
    these mistakes hears of it from the law that is named here, and from no other. The last ones are mistakes that somebody could really make: they are how other systems do it. -/
namespace Ecrdt.One
open Ranks
variable {g : Grouping}

/-! ## The laws about what a device writes -/

/-- What an ending must honour, whom it ends and what a record has to name are no part of `Lawful`. -/
macro "as_is " t:term:max : term => `(⟨($t).1, ($t).2, ($t).3, ($t).4, ($t).5, ($t).6⟩)
theorem lawful_with {a : Deciding} (L : a.Lawful) (e c d j) : ({ a with ends := e, cites := c, due := d, joint := j } : Deciding).Lawful :=
  ⟨L.entitled, L.here, L.near, L.device, L.one, L.idle, L.quiet, L.steady, L.reading, L.still, L.somebody, L.settled, L.dropped, L.bound, L.given, L.nearby, L.apart, L.readers⟩

/-! What a word brings, and what restores a right, goes by what counts and by whose the document is. -/
section
variable {a b : Deciding} {h : List Fact}
theorem took_to (counts : ∀ {s}, a.counts h s → b.counts h s) {s : Record} (t : a.TookOver h s) : b.TookOver h s := have ⟨t, y, d, c, z⟩ := t; ⟨t, y, d, counts c, z⟩
theorem heir_to (owner : ∀ {p w}, a.owner [] p (some w) → b.owner [] p (some w)) (counts : ∀ {s}, a.counts h s → b.counts h s) {p : Part} {w : Who} (x : a.Heir h p w) : b.Heir h p w := by
  induction x with
  | first w is => exact .first w (owner is)
  | handed s w k l hs b _ ih => exact .handed s w k l hs b ih
  | followed s w d hs b _ t ih => exact .followed s w d hs b ih (took_to counts t)
/-- What restores a right to somebody still does, if more is given together. -/
theorem restores_to (joint : ∀ x y, a.joint x y → b.joint x y) (owner : ∀ {p w}, a.owner [] p (some w) → b.owner [] p (some w)) (counts : ∀ {s}, a.counts h s → b.counts h s) {s : Record} {w : Who} {x : Right} (z : a.Restores h s w x) : b.Restores h s w x := by
  refine z.imp (fun ⟨y, t, q, j, e⟩ => ⟨y, t, q, joint _ _ j, e⟩) fun ⟨no, v, bv, z⟩ => ⟨no, v, bv, ?_⟩
  have car : ∀ {y x}, a.Carries y x → b.Carries y x := fun c => c.imp id (Or.imp id (joint _ _))
  cases v <;> first | exact z | exact ⟨z.1, car z.2⟩ | exact ⟨z.1, z.2.imp fun _ => heir_to owner counts⟩ | exact ⟨z.1, car z.2.1, took_to counts z.2.2⟩ | exact ⟨z.1, let ⟨y, m, c⟩ := z.2; ⟨y, m, car c⟩⟩
theorem bears_to (counts : ∀ {s}, a.counts h s → b.counts h s) {r : Record} (x : a.Bears h r) : b.Bears h r := let ⟨t, c, z⟩ := x; ⟨t, counts c, z⟩
theorem again_to (now : b.now = a.now) (acts : b.acts = a.acts) {p : Part} {k : List Fact} (g : a.Again p h k) : b.Again p h k := by
  induction g with
  | self => exact .self
  | more k c z l _ is none_ hm says ih => exact .more k c z l ih (by rw [now]; exact is) (by rw [acts]; exact none_) hm says
end
theorem harmless_to {a b : Deciding} {h : List Fact} (joint : ∀ x y, a.joint x y → b.joint x y) (counts : ∀ {d v y m}, d.body = .says (.stop v y m) → a.counts h d → b.counts h d) {w p x n} (z : b.Harmless h w p x n) : a.Harmless h w p x n := z.imp id fun all d y m c e b' j => all d y m (counts b' c) e b' (joint _ _ j)
theorem lent_to {a b : Deciding} {h : List Fact} (joint : ∀ x y, a.joint x y → b.joint x y) {w p x r} (z : a.Lent h w p x r) : b.Lent h w p x r := let ⟨g, v, y, hg, gw, gp, b', j, l⟩ := z; ⟨g, v, y, hg, gw, gp, b', joint _ _ j, l⟩
/-- An ending holds as before, if nothing that it goes by was changed. Somebody may do less. -/
theorem held_to {a b : Deciding} (H : a.Held) (now : b.now = a.now) (open_ : b.open_ = a.open_) (counts : b.counts = a.counts) (owner : b.owner = a.owner) (joint : ∀ x y, a.joint x y → b.joint x y) (may : ∀ {h r x}, b.may h r x → a.may h r x) (ends : ∀ {h s w p x}, b.ends h s w p x → a.ends h s w p x) : b.Held := fun {h w p x s l} bs e no => by
  have c1 : ∀ {s}, a.counts h s → b.counts h s := fun c => by rw [counts]; exact c
  have ⟨x1, x2, x3⟩ := H bs (ends e) fun g c z => no g (c1 c) (restores_to joint (fun o => by rw [owner]; exact o) c1 z)
  exact ⟨by rw [now]; exact x1, by rw [open_]; exact x2, fun r e1 e2 n t bs m => x3 r e1 e2 n (fun t' l' c => t t' l' (c1 c)) (fun y => bs (bears_to c1 y)) (may m)⟩
/-- There is still somebody who can put anybody out and let anybody in, if what is asked for that is as before. -/
theorem able_to {a b : Deciding} (A : a.Able) (proper : ∀ {h s x}, b.Proper h s x → a.Proper h s x) (now : b.now = a.now) (acts : b.acts = a.acts) (open_ : b.open_ = a.open_) (saidIn : b.saidIn = a.saidIn) (takes : b.takes = a.takes) (owner : b.owner = a.owner)
    (first : ∀ w ∈ a.first, w ∈ b.first) (joint : ∀ x y, a.joint x y → b.joint x y) (ends : ∀ {h s w p x}, x.plain = true → a.ends h s w p x → b.ends h s w p x) (counts : ∀ {h s}, a.counts h s → b.counts h s) : b.Able := fun h₀ p E ti => by
  obtain ⟨h, ag, me, n, dv, rest⟩ := A h₀ p E ti
  refine ⟨h, again_to now acts ag, me, by rw [now]; exact n, by rw [acts]; exact dv, ?_⟩
  rw [now, open_]
  refine rest.imp id fun ⟨no, all⟩ => ⟨no, fun s w x D on e at_ nw pl pr oth en sg => ?_⟩
  rw [saidIn] at at_; rw [acts] at sg
  have ⟨a1, a2⟩ := all s w x D on e at_ nw pl (proper pr) (by unfold Deciding.Others at oth ⊢; rw [now, open_] at oth; exact oth) (fun e => by have := en e; unfold Deciding.Enough at this ⊢; rw [now, open_, takes] at this; exact this) sg
  rw [owner]
  exact ⟨fun ns b' ow side => have ⟨q, l, ag, z⟩ := a1 ns b' ow (side.imp id fun no y => no (had_to first joint (heir_to (fun o => by rw [owner]; exact o) counts) (took_to counts) y)); ⟨q, l, ag, ends pl z⟩, fun t q' b' dv => a2 t q' b' (by rw [← acts]; exact dv)⟩
/-- The same for whoever stands first in ranks: they can do it, whatever counts besides. -/
theorem able_ranks {b : Deciding} {g : Grouping} (proper : ∀ {h s x}, b.Proper h s x → (ranks g).Proper h s x) (now : b.now = (ranks g).now) (acts : b.acts = (ranks g).acts) (open_ : b.open_ = (ranks g).open_) (saidIn : b.saidIn = (ranks g).saidIn)
    (ends : ∀ {h s w p x}, x.plain = true → (ranks g).ends h s w p x → b.ends h s w p x) : b.Able := fun h p E _ => by
  refine ⟨h, .self, 0, by rw [now]; exact .inl rfl, by rw [acts]; exact ⟨0, trivial⟩, .inr ⟨by rw [open_]; exact id, fun s w x D on me sp nw pl pr _ _ _ => ?_⟩⟩
  have pr := proper pr
  have ⟨a, c⟩ := ranks_able (g := g) h p s w x me (by rw [saidIn] at sp; exact sp) (fun e => nw (e ▸ .head _)) pl pr.here pr.named.1 pr.named.2 fun t _ c => pr.hears t c.1 c.2.1
  exact ⟨fun ns b' _ _ => have ⟨q, z⟩ := a ns b'; ⟨q, [], agreeing_nobody _ _ _ _, ends pl z⟩, fun t q' b' _ => have ⟨q, z⟩ := c t q' b'; ⟨q, [], agreeing_nobody _ _ _ _, by rw [now]; exact z, by rw [open_]; exact id⟩⟩
/-- And one ending takes only what it did. -/
theorem narrow_to {a b : Deciding} (N : a.Narrow) (may : b.may = a.may) (joint : ∀ x y, a.joint x y → b.joint x y) : b.Narrow := fun {h s w x} nj na => by
  rw [may]; have ⟨n1, n2⟩ := N (h := h) (s := s) (w := w) (x := x) (fun j => nj (joint _ _ j)) fun j => na (joint _ _ j)
  exact ⟨fun b li r y nl => n1 b li r y fun e1 e2 j => nl e1 e2 (joint _ _ j), n2⟩

/-- Alice lets people in, and nobody is ever in. -/
def loner : Deciding where
  counts h s := Here h s ∧ s.isWord ∧ s.who = 0
  may _ r _ := r.who = 0
  out _ r _ := r.who ≠ 0
  now _ w _ _ := w = 0
  acts _ _ _ := True
  once _ r := r.who = 0
  most _ _ _ := 100000
  say _ _ _ _ := False
  tells _ _ := False
  ends _ _ _ _ _ := False
  cites _ _ _ _ := []
  due _ _ _ _ _ := False
theorem here_more {h : List Fact} {s r : Record} (n : r ≠ s) : Here (.record s :: h) r ↔ Here h r :=
  ⟨fun ⟨m, d⟩ => ⟨(List.mem_cons.mp m).resolve_left fun e => n (by cases e; rfl), d⟩, fun ⟨m, d⟩ => ⟨.tail _ m, d⟩⟩
theorem loner_lawful : loner.Lawful where
  entitled c _ _ := c.2.2
  here c := ⟨c.1, c.2.1⟩
  near s := ⟨fun r n => and_congr_left fun _ => ⟨fun x => ⟨(s (.record r) ⟨x.2, n⟩).mp x.1, x.2⟩, fun x => ⟨(s (.record r) ⟨x.2, n⟩).mpr x.1, x.2⟩⟩,
    fun _ _ => ⟨fun _ => ⟨.rfl, .rfl⟩, .rfl⟩, fun _ => ⟨rfl, fun _ => .rfl⟩⟩
  device _ _ _ := .rfl
  one m o := o m
  idle _ _ _ := ⟨fun _ _ => .rfl, fun _ _ _ => .rfl⟩
  quiet _ _ := ⟨.rfl, .rfl, fun _ => .rfl⟩
  steady _ ne _ := and_congr (here_more ne) .rfl
  reading _ _ _ _ := ⟨fun _ => id, fun _ _ => id⟩
  still act _ := ⟨fun _ => ⟨fun ⟨a, w, z⟩ => ⟨(here_more fun e => act (by subst e; exact w)).mp a, w, z⟩, fun ⟨a, w, z⟩ => ⟨⟨.tail _ a.1, a.2⟩, w, z⟩⟩, fun _ => ⟨fun _ => ⟨.rfl, .rfl⟩, .rfl⟩, fun _ _ => ⟨rfl, fun _ => .rfl⟩⟩
  somebody _ := ⟨0, rfl⟩
  settled _ c _ := ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, c.2⟩
  dropped _ c _ := ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, c.2⟩
  bound _ _ _ _ _ := rfl
  given nf _ := ⟨fun w _ _ gw _ e => nf w gw (e ▸ .head _), fun r _ gr _ e => nf _ gr (by rw [show r.who = 0 from e]; exact .head _)⟩
  nearby _ _ := ⟨fun _ => .rfl, fun _ => .rfl⟩
  apart o := o.elim
  readers := ⟨id, fun n _ => n⟩
/-- A word by Alice with nothing said yet. -/
def bobIn : Record := { name := 2, who := 0, body := .says (.give 2 .add [] [0, 1]) }
theorem timely_all {l : List Record} (t : ∀ r ∈ l, ∀ n ∈ r.told, n < r.name) : Timely (l.map .record) := ⟨id, fun r a => by obtain ⟨_, m, e⟩ := List.mem_map.mp a.1; cases e; exact t r m⟩
theorem not_able : ¬ loner.Able := fun all => by
  have none_ : ∀ {n : Name}, n ∉ ([] : List Name) := List.not_mem_nil
  obtain ⟨h, ag, me, n, _, rest⟩ := all [] 1 [] ⟨id, fun r a => nomatch a.1⟩
  have eh : h = [] := by cases ag with | self => rfl | more k b z l _ _ no => exact absurd trivial (no 0)
  subst eh; cases n
  rcases rest with o | ⟨_, rest⟩
  · exact o 0 rfl
  · have pr : loner.Proper [] bobIn .manage := ⟨rfl, trivial, fun _ m => absurd m none_, (fun _ c => nomatch c.1), by decide, fun r e => by rcases e.1 with e | ⟨_, _, e⟩ <;> cases e⟩
    have oth : loner.Others [] 1 0 [] := ⟨by simp, fun _ m => absurd m none_⟩
    have ⟨_, _, _, e⟩ := (rest bobIn 2 .add [] (fun _ => 0) rfl rfl (by simp) rfl pr oth (fun e => by cases e) fun _ m => absurd m none_).2 [] [0, 1] rfl (.inr ⟨0, trivial⟩)
    cases e.1
theorem able_alone : loner.Lawful ∧ ¬ loner.Able ∧ loner.Cited ∧ loner.Said ∧ loner.Listed ∧ loner.Spared ∧ loner.Held ∧ loner.Shared ∧ loner.Joins ∧ loner.Narrow := by
  refine ⟨loner_lawful, not_able, fun _ n _ _ _ => n, fun {h s v x} _ b _ _ _ n _ p => ⟨[], ⟨.head _, p.here⟩, ?_, n⟩, fun _ _ _ _ => ⟨[], fun _ => ⟨fun m => (by cases m), False.elim⟩⟩,
    fun _ _ _ _ _ pr _ _ _ _ => ⟨fun _ _ _ _ => .rfl, fun _ _ _ _ _ => id, fun r hr _ _ => and_congr (here_more fun e => (pr.new r ⟨.inl hr.1, hr.2⟩).1 (e ▸ rfl)) .rfl⟩, fun _ e _ => e.elim, fun _ _ _ _ _ => .rfl, fun _ _ _ _ _ _ _ _ _ => .rfl, fun _ _ => ⟨fun _ _ _ _ _ _ => id, fun _ _ _ _ _ _ _ => .rfl⟩⟩
  by_cases c : ∃ w y t l, s.body = .says (.give w y t l)
  · obtain ⟨w, y, t, l, e⟩ := c; exact ⟨_, (from_body s []).1 _ _ _ _ e⟩
  · exact ⟨v, ((from_body s []).2 fun w y t l e => c ⟨w, y, t, l, e⟩).trans b⟩

/-- It asks that an ending honour everything there could ever be. Nobody can write that, so nobody is ever told what else to do. -/
noncomputable def endless (g : Grouping) : Deciding := { ranks g with due := fun _ _ _ _ _ => True }
theorem all_not {l : List Name} : ∃ n, n ∉ l := by
  have : ∀ l : List Nat, ∃ n : Nat, ∀ m ∈ l, m < n := fun l => by
    induction l with
    | nil => exact ⟨0, fun _ m => by cases m⟩
    | cons a l ih => obtain ⟨n, h⟩ := ih; exact ⟨n + a + 1, fun m i => (List.mem_cons.mp i).elim (fun e => by omega) fun i => by have := h m i; omega⟩
  obtain ⟨n, h⟩ := this l; exact ⟨n, fun m => Nat.lt_irrefl _ (h n m)⟩
theorem listed_alone (g : Grouping) : let a := endless g; a.Lawful ∧ ¬ a.Listed ∧ a.Cited ∧ a.Said ∧ a.Able ∧ a.Spared ∧ a.Held ∧ a.Shared ∧ a.Joins ∧ a.Narrow := by
  have W := ranks_writes g
  refine ⟨lawful_with (ranks_lawful g) _ _ _ _, fun all => ?_, fun ti n no pr => W.cited ti n no (as_is pr), fun ti b t nx pl n no pr => W.said ti b t nx pl n no (as_is pr), fun h p E ti => ?_, fun {_ _ _ _ _ l} _ _ _ _ _ _ _ li _ _ => ?_, fun b e no => ?_, W.shared, fun ti b pr un tn r y no nt => W.joins ti b (as_is pr) un tn r y no nt, W.narrow⟩
  · obtain ⟨l, h⟩ := all [] 0 0 .read; obtain ⟨n, no⟩ := all_not (l := l); exact no ((h n).mpr trivial)
  · exact able_to (b := endless g) W.able (fun pr => as_is pr) rfl rfl rfl rfl rfl rfl (fun _ => id) (fun _ _ => id) (fun _ => id) id h p E ti
  · obtain ⟨n, no⟩ := all_not (l := l); exact absurd (li n trivial) no
  · exact (held_to (b := endless g) W.held rfl rfl rfl rfl (fun _ _ => id) id id) b e no

/-- It never tells whoever ends a right that anything has to be honoured. -/
noncomputable def curt (g : Grouping) : Deciding := { ranks g with due := fun _ _ _ _ _ => False }
def bobTypes : Record := { name := 5, who := 2, under := [2] }
def bobOut : Record := { name := 9, who := 0, heard := [2, 5], body := .says (.stop 2 .add []) }
theorem fair_counts {T : Record → Prop} {s : Record} (h : T s) (z : s.who = 0) (e : (target g s).isSome) (f : Fair s) : Counts g T s :=
  counts_iff.mpr ⟨⟨h, by obtain ⟨⟨w, k⟩, e⟩ := Option.isSome_iff_exists.mp e; exact ⟨w, k, e, f⟩⟩, .inl z⟩
instance (r : Record) : Decidable (Fair r) := inferInstanceAs (Decidable (_ ∧ _ ∧ _))
instance (r d : Record) : Decidable (Lifts r d) := inferInstanceAs (Decidable (_ ∧ _ ∧ (_ ∨ _)))
instance (r : Record) (w k) : Decidable (About g r w k) := inferInstanceAs (Decidable (_ ∧ _))
theorem listed_here {l : List Record} {r : Record} (a : Head (l.map .record) r) : r ∈ l := by
  rcases a.1 with a | ⟨_, _, a⟩ <;> obtain ⟨_, m, e⟩ := List.mem_map.mp a <;> cases e; exact m
theorem At.head {h : List Fact} {p r} (a : At h p r) : Head h r := ⟨.inl a.1.1, a.1.2⟩
theorem one_named {l : List Record} (d : (l.map (·.name)).Nodup) : ∀ {r t}, r ∈ l → t ∈ l → r.name = t.name → r = t := by
  induction l with
  | nil => intro r t a; cases a
  | cons c l ih =>
    intro r t a b e
    have ⟨no, d⟩ := List.nodup_cons.mp (show (c.name :: l.map (·.name)).Nodup from d)
    rcases List.mem_cons.mp a with x | a' <;> rcases List.mem_cons.mp b with y | b'
    · exact x.trans y.symm
    · exact absurd (List.mem_map.mpr ⟨t, b', e.symm.trans (congrArg _ x)⟩) no
    · exact absurd (List.mem_map.mpr ⟨r, a', e.trans (congrArg _ y)⟩) no
    · exact ih d a' b' e
theorem one_head {l : List Record} (d : (l.map (·.name)).Nodup) : OneHead (l.map .record) :=
  ⟨fun _ _ a b e => one_named d (listed_here a) (listed_here b) e, fun r x y m _ a => by obtain ⟨_, _, e⟩ := List.mem_map.mp a; cases e⟩
/-- Whoever has a permission from Alice is in, as long as nobody ended that right. -/
theorem in_by {l : List Record} {p w k x} {s : Record} (m : s ∈ l) (d : s.doc = home) (sp : s.part = p) (z : s.who = 0) (f : Fair s) (t : target g s = some (w, k)) (gs : gives s = true) (ex : g.of x = some k)
    (nx : x ≠ .recall) (only : ∀ r ∈ l, gives r = false → target g r ≠ some (w, k)) (n : Option Record) (c : Covers s n) : Has g (At (l.map .record) p) w n x :=
  .inr ⟨k, ex, s, ⟨fair_counts ⟨⟨List.mem_map.mpr ⟨s, m, rfl⟩, d⟩, sp⟩ z (by rw [t]; rfl) f, ⟨t, f⟩, gs, c, s, .inl rfl, fun d e => absurd e.2.1.1 (only d (listed_here e.1.here.head) e.2.2.1)⟩, fun e => absurd e nx⟩
/-- And out once Alice ends it and nobody has heard of that. -/
theorem out_by {h : List Fact} {s : Record} {w x k l} (d : s.doc = home) (b : s.body = .says (.stop w x l)) (z : s.who = 0) (f : Fair s) (nf : w ≠ 0) (ex : g.of x = some k)
    (new : ∀ r, Head h r → s.name ∉ r.under ++ r.heard) : (ranks g).ends (.record s :: h) s w s.part x ∧ ¬ (ranks g).now (.record s :: h) w s.part x ∧
      ∀ r, r.who = w → r.part = s.part → r.name ∉ l → ¬ (ranks g).may (.record s :: h) r x := by
  have t : target g s = some (w, k) := by unfold target; rw [b]; simp only [ex, Option.map]
  have al : gives s = false := by unfold gives; rw [b]
  have e : (ranks g).ends (.record s :: h) s w s.part x := by
    refine ⟨rfl, ?_⟩
    rw [at_here d]
    exact ⟨nf, k, ex, new_ending (fair_counts (.inl rfl) z (by rw [t]; rfl) f) ⟨t, f⟩ al fun r a => new r a.head, fun r _ ab ar => by rw [f.2.1 z]; exact Nat.lt_of_le_of_lt (Nat.zero_le _) (lower ab ar)⟩
  have ⟨x, y⟩ := ranks_held b e fun r a _ => by
    have a := ((ranks_lawful g).here a).1
    rcases List.mem_cons.mp a.1 with e | m
    · cases e; exact fun m => f.1 (List.mem_append_right _ m)
    · exact fun i => new r ⟨.inl m, a.2⟩ (List.mem_append_right _ i)
  exact ⟨e, x, y⟩
theorem cites_about {h : List Fact} {w p x n} (m : n ∈ (ranks g).cites h w p x) : ∃ r, .record r ∈ h ∧ ∃ k, target g r = some (w, k) := by
  classical
  obtain ⟨f, m, e⟩ := List.mem_filterMap.mp m
  cases f with
  | record r =>
    refine ⟨r, m, ?_⟩
    dsimp only at e; split at e
    · rename_i c; obtain ⟨k, _, st⟩ := c; exact ⟨k, st.2.1.1⟩
    · cases e
  | _ => cases e
/-- Somebody who stands first and had heard everything says something, in one of these small histories. Nobody has a permission of theirs to name. -/
theorem first_says {a : Deciding} {l : List Record} {s : Record} {x : Right} (ac : ∀ h w d, a.acts h w d) (ci : a.cites = (ranks g).cites) (d : s.doc = home) (none_ : ∀ r ∈ l, (target g r).map (·.1) ≠ some s.who)
    (hears : ∀ t ∈ l, t.isWord → t.name ∈ s.heard) (itself : s.name ∉ s.told) (new : ∀ r ∈ l, r.name ≠ s.name ∧ s.name ∉ r.told) : a.Proper (l.map .record) s x :=
  ⟨d, ac _ _ _, fun n m => by rw [ci] at m; obtain ⟨r, i, k, e⟩ := cites_about m; exact absurd (by rw [e]; rfl) (none_ r (by obtain ⟨_, m, e⟩ := List.mem_map.mp i; cases e; exact m)),
    fun t a w _ => hears t (listed_here ⟨.inl a.1, a.2⟩) w, itself, fun r a => new r (listed_here a)⟩
theorem spared_alone : (∀ g, let a := curt g; a.Lawful ∧ a.Cited ∧ a.Said ∧ a.Able ∧ a.Listed ∧ a.Held ∧ a.Shared ∧ a.Joins ∧ a.Narrow) ∧ ¬ (curt .today).Spared := by
  refine ⟨fun g => ?_, fun all => ?_⟩
  · have W := ranks_writes g
    refine ⟨lawful_with (ranks_lawful g) _ _ _ _, fun ti n no pr => W.cited ti n no (as_is pr), fun ti b t nx pl n no pr => W.said ti b t nx pl n no (as_is pr), fun h p E ti => ?_, fun _ _ _ _ => ⟨[], fun _ => ⟨fun m => (by cases m), False.elim⟩⟩, fun b e no => ?_, W.shared, fun ti b pr un tn r y no nt => W.joins ti b (as_is pr) un tn r y no nt, W.narrow⟩
    rotate_left
    · exact (held_to (b := curt g) W.held rfl rfl rfl rfl (fun _ _ => id) id id) b e no
    exact able_to (b := curt g) W.able (fun pr => as_is pr) rfl rfl rfl rfl rfl rfl (fun _ => id) (fun _ _ => id) (fun _ => id) id h p E ti
  · let h : List Fact := [bobIn, bobTypes].map .record
    have new : ∀ r, Head h r → r.name ≠ bobOut.name ∧ bobOut.name ∉ r.under ++ r.heard := fun r a =>
      (by decide : ∀ r ∈ [bobIn, bobTypes], r.name ≠ bobOut.name ∧ bobOut.name ∉ r.under ++ r.heard) r (listed_here a)
    have was : (ranks .today).may h bobTypes .add := in_by (s := bobIn) (k := .add) (.head _) rfl rfl rfl (by decide) rfl rfl rfl (by decide) (by decide) _ fun c e => by cases e; exact .inl (by decide)
    have pr : (curt .today).Proper h bobOut .manage := first_says (g := .today) (fun _ _ _ => trivial) rfl rfl (by decide) (by decide) (by decide) (by decide)
    have := ((all (h := h) (s := bobOut) (w := 2) (p := 1) (x := .add) (l := []) (timely_all (by decide)) (one_head (by decide)) rfl rfl rfl pr nofun (fun _ => False.elim) nofun fun _ _ _ n e _ => absurd e n).1 bobTypes .add
      (fun _ => .inl ⟨⟨.tail _ (.head _), rfl⟩, .inl ⟨(fun ⟨_, e⟩ => by cases e), rfl⟩⟩) fun ⟨g, v, z, hg, _, _, b, _⟩ => by have m := listed_here (l := [bobIn, bobTypes]) ⟨.inl hg.1, hg.2⟩; simp only [List.mem_cons, List.not_mem_nil, or_false] at m; rcases m with rfl | rfl <;> cases b).mpr was
    exact (out_by (g := .today) rfl rfl rfl (by decide) (by decide) rfl fun r a => (new r a).2).2.2 bobTypes rfl rfl (by decide) this

/-- It says of every ending that counts that it reached the person, also of one from no higher up than whoever let them in. -/
noncomputable def loud (g : Grouping) : Deciding := { ranks g with
  ends := fun h d w p x => d.part = p ∧ w ≠ 0 ∧ (ranks g).counts h d ∧ ∃ k y l, g.of x = some k ∧ g.of y = some k ∧ d.body = .says (.stop w y l) }
def carolIn : Record := { name := 1, who := 0, body := .says (.give 1 .manage [] [0, 1]) }
def carolEnds : Record := { name := 3, who := 1, under := [1], heard := [1, 2], place := [1], body := .says (.stop 2 .add []) }
/-- Somebody whom Alice let manage says something from where she put them. -/
theorem said_by {l : List Record} {p : Part} {m s : Record} (im : m ∈ l) (is : s ∈ l) (d : m.doc = home ∧ s.doc = home) (sp : m.part = p ∧ s.part = p) (z : m.who = 0) (fm : Fair m) (fs : Fair s)
    (t : target g m = some (s.who, .manage)) (gm : gives m = true) (ts : (target g s).isSome) (c : m.name ∈ s.under) (le : seat m ≤ height s) (pa : past s = false)
    (only : ∀ r ∈ l, gives r = false → target g r ≠ some (s.who, .manage)) : Counts g (At (l.map .record) p) s := by
  refine counts_iff.mpr ⟨⟨⟨⟨List.mem_map.mpr ⟨s, is, rfl⟩, d.2⟩, sp.2⟩, ?_⟩, .inr ⟨m, ⟨fair_counts ⟨⟨List.mem_map.mpr ⟨m, im, rfl⟩, d.1⟩, sp.1⟩ z (by rw [t]; rfl) fm, ⟨t, fm⟩, gm,
    fun _ e => (by cases e; exact .inl c), m, .inl rfl, fun d e => absurd e.2.1.1 (only d (listed_here e.1.here.head) e.2.2.1)⟩, le, fun e => by rw [pa] at e; cases e⟩⟩
  obtain ⟨⟨w, k⟩, e⟩ := Option.isSome_iff_exists.mp ts; exact ⟨w, k, e, fs⟩
theorem held_alone : (∀ g, let a := loud g; a.Lawful ∧ a.Cited ∧ a.Said ∧ a.Able ∧ a.Listed ∧ a.Spared ∧ a.Shared ∧ a.Joins ∧ a.Narrow) ∧ ¬ (loud .today).Held := by
  refine ⟨fun g => ?_, fun all => ?_⟩
  · have W := ranks_writes g
    refine ⟨lawful_with (ranks_lawful g) _ _ _ _, fun ti n no pr => W.cited ti n no (as_is pr), fun ti b t nx pl n no pr => W.said ti b t nx pl n no (as_is pr), fun h p E _ => ?_, W.listed, fun ti hd b sp si pr un li il lists => W.spared ti hd b sp si (as_is pr) un li il lists, ?_, fun ti b pr un tn r y no nt => W.joins ti b (as_is pr) un tn r y no nt, W.narrow⟩
    · refine ⟨h, .self, 0, .inl rfl, ⟨0, trivial⟩, .inr ⟨id, fun s w x D on me sp nw pl pr _ _ _ => ?_⟩⟩
      have ne : w ≠ 0 := fun e => nw (e ▸ .head _)
      have ⟨a, c⟩ := ranks_able (g := g) h p s w x me sp ne pl pr.here pr.named.1 pr.named.2 fun t _ c => pr.hears t c.1 c.2.1
      refine ⟨fun ns b _ _ => ?_, fun t q' b _ => have ⟨q, z⟩ := c t q' b; ⟨q, [], agreeing_nobody _ _ _ _, z, id⟩⟩
      obtain ⟨q, e⟩ := a ns b
      obtain ⟨k, ek⟩ := g.plain x pl
      have ⟨_, _, k', ek', en, _⟩ : (s.from_ q).part = p ∧ Reaching g (At (.record (s.from_ q) :: h) p) (s.from_ q) w x := e
      subst sp
      have := (counting_about (h := .record (s.from_ q) :: h) (p := s.part) en.2.1).mpr en.1
      exact ⟨q, [], agreeing_nobody _ _ _ _, rfl, ne, this.1, k, x, ns, ek, ek, ((from_body s q).2 fun _ _ _ _ e => by rw [b] at e; cases e).trans b⟩
    · intro x y j h s w p
      obtain ⟨k, ex, ey⟩ := j
      refine and_congr .rfl (and_congr .rfl (and_congr .rfl ?_))
      simp only [ex, ey]
  · let h : List Fact := [carolIn, bobIn, carolEnds].map .record
    have c : (ranks .today).counts h carolEnds := ((counting (g := .today) (h := h) (p := 1) (q := carolEnds) rfl).mpr
      (said_by (m := carolIn) (.head _) (.tail _ (.tail _ (.head _))) ⟨rfl, rfl⟩ ⟨rfl, rfl⟩ rfl (by decide) (by decide) rfl rfl rfl (by decide) (by decide) rfl (by decide))).1
    refine (all (h := h) (s := carolEnds) (w := 2) (p := 1) (x := .add) (l := []) rfl ⟨rfl, by decide, c, .add, .add, [], rfl, rfl, rfl⟩ fun r a _ => ?_).1 ?_
    · have a := ((ranks_lawful .today).here a).1
      exact (by decide : ∀ r ∈ [carolIn, bobIn, carolEnds], carolEnds.name ∉ r.heard) r (listed_here ⟨.inl a.1, a.2⟩)
    · -- Alice had put Bob beside Carol.
      refine .inr ⟨.add, rfl, bobIn, ⟨fair_counts ⟨⟨.tail _ (.head _), rfl⟩, rfl⟩ rfl rfl (by decide), ⟨rfl, by decide⟩, rfl, (fun _ e => by cases e), bobIn, .inl rfl, fun d e re => ?_⟩, nofun⟩
      have hd := listed_here (l := [carolIn, bobIn, carolEnds]) e.1.here.head
      exact absurd re.1 ((by decide : ∀ d ∈ [carolIn, bobIn, carolEnds], gives d = false → ¬ height d < seat bobIn) d hd e.2.2.1)

/-- It says of all rights that they are ended together. -/
noncomputable def lumped (g : Grouping) : Deciding := { ranks g with joint := fun _ _ => True }
theorem shared_alone : (∀ g, let a := lumped g; a.Lawful ∧ a.Cited ∧ a.Said ∧ a.Able ∧ a.Listed ∧ a.Spared ∧ a.Held ∧ a.Joins ∧ a.Narrow) ∧ ¬ (lumped .today).Shared := by
  refine ⟨fun g => ?_, fun all => ?_⟩
  · have W := ranks_writes g
    refine ⟨lawful_with (ranks_lawful g) _ _ _ _, fun ti n no pr => W.cited ti n no (as_is pr), fun ti b t nx pl n no pr => W.said ti b t nx pl n no (as_is pr), fun h p E ti => ?_, W.listed, fun ti hd b sp si pr un li il lists => ?_, fun b e no => ?_, fun ti b pr un t => ?_, fun nj _ => absurd trivial nj⟩
    · exact able_to (b := lumped g) W.able (fun pr => as_is pr) rfl rfl rfl rfl rfl rfl (fun _ => id) (fun _ _ _ => trivial) (fun _ => id) id h p E ti
    · have ⟨a, b, c⟩ := W.spared ti hd b sp si (as_is pr) un li (fun n m => (il n m).imp id (harmless_to (a := ranks g) (b := lumped g) (fun _ _ _ => trivial) fun _ => id)) lists
      exact ⟨fun r y i l => a r y i fun z => l (lent_to (b := lumped g) (fun _ _ _ => trivial) z), b, fun r hr nl l => c r hr (fun v y e1 e2 _ => nl v y e1 e2 trivial) fun z => l (lent_to (b := lumped g) (fun _ _ _ => trivial) z)⟩
    · exact (held_to (b := lumped g) W.held rfl rfl rfl rfl (fun _ _ _ => trivial) id id) b e no
    · exact W.joins ti b (as_is pr) un (t.imp id fun n => absurd trivial n.1)
  · have e := (out_by (g := .today) (h := []) (s := bobOut) (x := .add) rfl rfl rfl (by decide) (by decide) rfl fun r a => by rcases a.1 with a | ⟨_, _, a⟩ <;> cases a).1
    have ⟨_, _, k, ek, en, _⟩ := ((all (x := .add) (y := .read) trivial _ _ _ _).mp e : bobOut.part = 1 ∧ Reaching .today _ _ _ _)
    cases ek; have := en.2.1.1; cases this

/-- It refuses whatever others do that states no day, and says nothing of that to anybody. -/
noncomputable def dayless (g : Grouping) : Deciding := { ranks g with
  may := fun h r x => (ranks g).may h r x ∧ (r.who = 0 ∨ r.isWord ∨ r.day ≠ none), out := fun h r x => (ranks g).out h r x ∨ ¬ (r.who = 0 ∨ r.isWord ∨ r.day ≠ none) }
theorem dayless_lawful (g : Grouping) : (dayless g).Lawful := by
  have L := ranks_lawful g
  refine ⟨fun c b t => ⟨L.entitled c b t, .inr (.inl (L.here c).2)⟩, L.here, fun s => have ⟨a, b, c⟩ := L.near s; ⟨a, fun r e => ⟨fun x => ⟨and_congr ((b r e).1 x).1 .rfl, or_congr ((b r e).1 x).2 .rfl⟩, (b r e).2⟩, c⟩, L.device,
    fun m o => o.elim (L.one m.1) fun n => n m.2, fun w t c => have ⟨a, b⟩ := L.idle w t c; ⟨fun r x => and_congr (a r x) .rfl, b⟩,
    fun w n => have ⟨a, b, c⟩ := L.quiet w n; ⟨and_congr a .rfl, or_congr b .rfl, c⟩, L.steady, fun b s x n => have ⟨a, c⟩ := L.reading b s x n; ⟨fun r m => ⟨a r m.1, m.2⟩, c⟩,
    fun w t => have ⟨a, b, c⟩ := L.still w t; ⟨a, fun r => ⟨fun y => ⟨and_congr ((b r).1 y).1 .rfl, or_congr ((b r).1 y).2 .rfl⟩, (b r).2⟩, c⟩, L.somebody, L.settled, L.dropped, fun _ _ _ _ _ => rfl,
    fun nf cl => have ⟨a, b⟩ := L.given nf cl; ⟨a, fun r x gr y m => b r x gr y m.1⟩, L.nearby, fun o => o.elim, L.readers⟩
theorem cites_here {h : List Fact} {w p x n} (m : n ∈ (ranks g).cites h w p x) : ∃ r, .record r ∈ h ∧ r.name = n := by
  classical
  obtain ⟨f, m, e⟩ := List.mem_filterMap.mp m
  cases f with
  | record r => exact ⟨r, m, by dsimp only at e; split at e <;> first | exact Option.some.inj e | cases e⟩
  | _ => cases e
theorem cited_alone : (∀ g, let a := dayless g; a.Lawful ∧ a.Said ∧ a.Able ∧ a.Listed ∧ a.Spared ∧ a.Held ∧ a.Shared ∧ a.Joins ∧ a.Narrow) ∧ ¬ (dayless .today).Cited := by
  refine ⟨fun g => ?_, fun all => ?_⟩
  · have W := ranks_writes g
    refine ⟨dayless_lawful g, fun ti b t nx pl n no pr => W.said ti b t nx pl n no (as_is pr), fun h p E ti => ?_, W.listed,
      fun ti hd b sp si pr un li il _ => ?_, fun b e no => ?_, W.shared, fun ti b pr un t r y nu nt => and_congr (W.joins ti b (as_is pr) un t r y nu nt) .rfl,
      fun nj na => have ⟨n1, n2⟩ := W.narrow nj na; ⟨fun b li r y nl le m => ⟨n1 b li r y nl le m.1, m.2⟩, fun b tw new r y nu nt => and_congr (n2 b tw new r y nu nt) .rfl⟩⟩
    · exact able_to (b := dayless g) W.able (fun pr => as_is pr) rfl rfl rfl rfl rfl rfl (fun _ => id) (fun _ _ => id) (fun _ => id) id h p E ti
    · have ⟨a, b, c⟩ := W.spared ti hd b sp si (as_is pr) un li il fun _ _ _ n e _ => absurd e n; exact ⟨fun r y i l => and_congr (a r y i l) .rfl, fun r y nw n d m => ⟨b r y nw n d m.1, m.2⟩, c⟩
    · exact (held_to (b := dayless g) W.held rfl rfl rfl rfl (fun _ _ => id) And.left id) b e no
  · have now : (ranks .today).now ([bobIn].map .record) 2 1 .add := in_by (s := bobIn) (k := .add) (.head _) rfl rfl rfl (by decide) rfl rfl rfl (by decide) (by decide) none fun _ e => by cases e
    have here : ∀ r, Here ([bobIn].map .record) r → r = bobIn := fun r a => List.mem_singleton.mp (listed_here (l := [bobIn]) ⟨.inl a.1, a.2⟩)
    have := (all (h := [bobIn].map .record) (x := .add) (r := { name := 5, who := 2, under := [2], heard := [2] }) (timely_all (by decide)) now nofun ⟨rfl, trivial, fun n m => ?_, fun s c _ _ => ?_, by decide, fun r a => by rw [here r ⟨a.1.elim id fun ⟨_, _, m⟩ => (by cases List.mem_singleton.mp m), a.2⟩]; decide⟩ rfl).2
    · rcases this with e | ⟨_, e⟩ | e
      · cases e
      · cases e
      · exact e rfl
    · obtain ⟨r, i, rfl⟩ := cites_here m
      cases List.mem_singleton.mp i; exact .head _
    · rw [here s c]; exact .head _

/-- An invitation by somebody else, or whatever else is not about a right, counts only if it states a day. Nobody is told. -/
noncomputable def undated (g : Grouping) : Deciding := { ranks g with counts := fun h s => (ranks g).counts h s ∧ (s.who = 0 ∨ aboutRight s = true ∨ s.day ≠ none) }
theorem undated_lawful (g : Grouping) : (undated g).Lawful := by
  have L := ranks_lawful g
  refine ⟨fun c => L.entitled c.1, fun c => L.here c.1, fun s => have ⟨a, b, c⟩ := L.near s; ⟨fun r n => and_congr (a r n) .rfl, b, c⟩, L.device, L.one, fun {h s} w t c => ?_, L.quiet, fun w n no => and_congr (L.steady w n no) .rfl, L.reading,
    fun w t => have ⟨a, b, c⟩ := L.still w t; ⟨fun r => and_congr (a r) .rfl, b, c⟩, L.somebody,
    fun b c m => ⟨L.settled b c.1 m, c.2⟩, fun b c m => ⟨L.dropped b c.1 m, c.2⟩, fun _ _ _ _ _ => rfl, L.given, L.nearby, fun o => o.elim, L.readers⟩
  by_cases n : (ranks g).counts (.record s :: h) s
  · -- What does not count for want of a day is about no right.
    have ar : aboutRight s = false := by cases a : aboutRight s with | false => rfl | true => exact absurd ⟨n, .inr (.inl a)⟩ c
    exact ⟨fun r x => has_all (fun q => (same_beside ar _ q).1) _ _ _, fun w p x => has_all (fun q => (same_beside ar _ q).1) _ _ _⟩
  · exact L.idle w t n
def carolInvites : Record := { name := 4, who := 1, under := [1], heard := [1], body := .says (.invite 77 [.read] none) }
theorem said_alone : (∀ g, let a := undated g; a.Lawful ∧ a.Cited ∧ a.Able ∧ a.Listed ∧ a.Spared ∧ a.Held ∧ a.Shared ∧ a.Joins ∧ a.Narrow) ∧ ¬ (undated .today).Said := by
  refine ⟨fun g => ?_, fun all => ?_⟩
  · have W := ranks_writes g
    refine ⟨undated_lawful g, fun ti n no pr => W.cited ti n no (as_is pr), fun h p E ti => ?_, W.listed, fun ti hd b sp si pr un li il lists => ?_,
      fun {h w p x s l} b e no => have ⟨x1, y1⟩ := ranks_held (g := g) b e fun r c ⟨y, t, q, j, b'⟩ => no r ⟨c, .inr (.inl (by unfold aboutRight; rw [b']))⟩ (.inl ⟨y, t, q, j, b'⟩)
        ⟨x1, id, fun r e1 e2 n _ _ => y1 r e1 e2 fun m => n (.inl (by unfold Record.honours; rw [b]; exact m))⟩, W.shared, fun ti b pr un tn r y no nt => W.joins ti b (as_is pr) un tn r y no nt, W.narrow⟩
    · exact able_ranks (b := undated g) (g := g) (fun pr => as_is pr) rfl rfl rfl rfl (fun _ => id) h p E ti
    · have ⟨a, b, c⟩ := W.spared ti hd b sp si (as_is pr) un li (fun n m => (il n m).imp id (harmless_to (a := ranks g) (b := undated g) (fun _ _ => id) fun b' c => ⟨c, .inr (.inl (by unfold aboutRight; rw [b']))⟩)) lists; exact ⟨a, b, fun r hr nl l => and_congr (c r hr nl l) .rfl⟩
  · have now : (ranks .today).now ([carolIn].map .record) 1 1 .admit := in_by (s := carolIn) (k := .manage) (.head _) rfl rfl rfl (by decide) rfl rfl rfl (by decide) (by decide) none fun _ e => by cases e
    have only : ∀ r, Head ([carolIn].map .record) r → r = carolIn := fun r a => List.mem_singleton.mp (listed_here (l := [carolIn]) a)
    obtain ⟨q, _, c⟩ := all (h := [carolIn].map .record) (s := carolInvites) (x := .admit) (timely_all (by decide)) rfl rfl (by decide) (fun w y e => by rcases e with ⟨_, _, e⟩ | ⟨_, e⟩ <;> cases e) now nofun
      ⟨rfl, trivial, fun n m => by obtain ⟨r, i, rfl⟩ := cites_here m; cases List.mem_singleton.mp i; exact .head _,
        fun t a _ _ => by rw [only t ⟨.inl a.1, a.2⟩]; exact .head _, by decide, fun r a => by rw [only r a]; decide⟩
    rcases c with c | c | c
    · cases c
    · cases c
    · exact c rfl

/-- As soon as somebody is in, all counts that they ever did. So whoever is let in again pours everything into the document that they wrote while they were out. -/
noncomputable def flood (g : Grouping) : Deciding := { ranks g with
  may := fun h r x => (ranks g).may h r x ∨ ¬ r.isWord ∧ (ranks g).now h r.who r.part x, out := fun h r x => (ranks g).out h r x ∧ ¬ (¬ r.isWord ∧ (ranks g).now h r.who r.part x) }
theorem flood_lawful (g : Grouping) : (flood g).Lawful := by
  have L := ranks_lawful g
  refine ⟨fun c b t => .inl (L.entitled c b t), L.here, fun {p h k} s => have ⟨a, b, c⟩ := L.near s; ⟨a, fun r e => ⟨fun x => ?_, (b r e).2⟩, c⟩, L.device, fun m o => m.elim (fun m => L.one m o.1) o.2,
    fun w t c => have ⟨a, b⟩ := L.idle w t c; ⟨fun r x => or_congr (a r x) (and_congr .rfl (b _ _ x)), b⟩, fun {h s r x} w n => have ⟨a, b, c⟩ := L.quiet w n; ?_, L.steady,
    fun b su x sx => have ⟨a, c⟩ := L.reading b su x sx; ⟨fun r => Or.imp (a r) (And.imp id (c _ _)), c⟩,
    fun act t => have ⟨a, b, c⟩ := L.still act t; ⟨a, fun r => ⟨fun y => have q := and_congr (Iff.refl (¬ r.isWord)) ((c r.who r.part).2 y); ⟨or_congr ((b r).1 y).1 q, and_congr ((b r).1 y).2 (not_congr q)⟩, (b r).2⟩, c⟩,
    L.somebody, L.settled, L.dropped, fun _ _ _ _ _ => rfl, fun nf cl => have ⟨a, b⟩ := L.given nf cl; ⟨a, fun r x gr y m => m.elim (b r x gr y) fun m => a r.who r.part x gr y m.2⟩, L.nearby, fun o => o.elim, L.readers⟩
  · have q := and_congr (Iff.refl (¬ r.isWord)) ((c r.who).2 x); subst e; exact ⟨or_congr ((b r rfl).1 x).1 q, and_congr ((b r rfl).1 x).2 (not_congr q)⟩
  · have now : (ranks g).now (.record s :: h) r.who r.part x ↔ (ranks g).now h r.who r.part x := by
      show Has g (At (.record s :: h) r.part) r.who none x ↔ Has g (At h r.part) r.who none x
      by_cases d : s.doc = home ∧ s.part = r.part
      · have far := (not_or.mp fun q => n ⟨d.2, q⟩).1
        rw [← d.2, at_here d.1]; rw [← d.2] at far
        cases e : g.of x with
        | none => unfold Has; simp [e]
        | some k => exact has_near (fun q ab => counts_far (fun c => far ⟨k, e, c⟩) q (.about q ab)) x e _
      · rw [at_other d]
    have q := and_congr (Iff.refl (¬ r.isWord)) now
    exact ⟨or_congr a q, and_congr b (not_congr q), c⟩
/-- It breaks this law, and `Spared` with it (`joins_and_spared`): what was let in like that goes again with the next ending, listed or not. -/
theorem joins_too : (∀ g, let a := flood g; a.Lawful ∧ a.Cited ∧ a.Said ∧ a.Able ∧ a.Listed ∧ a.Held ∧ a.Shared) ∧ ¬ (flood .today).Joins := by
  refine ⟨fun g => ?_, fun all => ?_⟩
  · have W := ranks_writes g
    have as : ∀ {h s x}, (flood g).Proper h s x → (ranks g).Proper h s x := fun pr => as_is pr
    have cited : (flood g).Cited := fun {h r x} ti n no pr bare => .inl (W.cited (h := h) (r := r) (x := x) ti n no (as pr) bare)
    have said : (flood g).Said := fun {h s v x} ti b t nx pl n no pr => W.said (h := h) (s := s) (v := v) (x := x) ti b t nx pl n no (as pr)
    have able : (flood g).Able := able_ranks (g := g) as rfl rfl rfl rfl fun _ => id
    refine ⟨flood_lawful g, cited, said, able, W.listed, fun b e no => ?_, W.shared⟩
    · have ⟨a, o, c⟩ := W.held b e fun g' c z => no g' c (restores_to (a := ranks g) (b := flood g) (fun _ _ => id) id id z); exact ⟨a, o, fun r e1 e2 n t bs m => m.elim (c r e1 e2 n t fun y => bs (bears_to (b := flood g) id y)) fun m => a (e1 ▸ e2 ▸ m.2)⟩
  · let late : Record := { name := 7, who := 2 }
    have pr : (flood .today).Proper [] bobIn .manage := first_says (g := .today) (l := []) (fun _ _ _ => trivial) rfl rfl (fun _ m => absurd m List.not_mem_nil) (fun _ m => absurd m List.not_mem_nil) (by decide) fun _ m => absurd m List.not_mem_nil
    have ti : Timely [] := timely_all (l := []) fun _ m => absurd m List.not_mem_nil
    have nu : bobIn.name ∉ late.told := by decide
    have in_ : (ranks .today).now [.record bobIn] 2 1 .add := in_by (l := [bobIn]) (s := bobIn) (k := .add) (.head _) rfl rfl rfl (by decide) rfl rfl rfl (by decide) (by decide) none fun _ e => by cases e
    have was : (flood .today).may [.record bobIn] late .add := .inr ⟨(fun ⟨_, e⟩ => by cases e), in_⟩
    have joins := all (h := []) (s := bobIn) (w := 2) (x := .add) (t := []) (q := [0, 1]) ti rfl pr nofun (.inl rfl) late .add nu List.not_mem_nil
    have := joins.mp was
    have none_ : ∀ n, ¬ Has .today (At [] 1) 2 n .add := fun n y => by
      rcases y with y | ⟨_, _, r, st, _⟩
      · cases y
      · cases st.1.here.1.1
    exact this.elim (none_ _) fun m => none_ _ m.2
/-- Bob typed while he was out, and names no permission. Alice let him in again, and now ends his right once more. His letter is on her list, and goes all the same. -/
theorem joins_and_spared : ¬ (flood .today).Spared := fun all => by
  let loose_ : Record := { name := 5, who := 2 }
  let s : Record := { name := 9, who := 0, heard := [2, 5], body := .says (.stop 2 .add [5]) }
  let l := [bobIn, loose_]
  have heads : ∀ r, Head (l.map .record) r → r = bobIn ∨ r = loose_ := fun r a => by have := listed_here a; simpa [l] using this
  have none_ : ∀ {k d}, ¬ Ending .today (Counts .today (At (l.map .record) 1)) 2 k d := fun {k d} e => by
    have := heads d e.1.here.head; rcases this with rfl | rfl
    · cases e.2.2.1
    · cases e.2.1.1
  have uncovered : ∀ {T : Record → Prop} {k}, (∀ r, T r → gives r = true → r = bobIn) → ¬ ∃ r, Stands .today (Counts .today T) 2 k (some loose_) r := fun only ⟨r, st⟩ => by
    rw [only r st.1.here st.2.2.1] at st; exact (st.2.2.2.1 loose_ rfl).elim nofun nofun
  have new : ∀ r, Head (l.map .record) r → r.name ≠ s.name ∧ s.name ∉ r.under ++ r.heard := fun r a => by rcases heads r a with rfl | rfl <;> decide
  have due : ∀ n, n ∈ [5] ↔ (flood .today).due (l.map .record) 2 1 .add n := fun n => by
    constructor
    · intro m; cases List.mem_singleton.mp m
      refine ⟨.add, rfl, .inl ⟨loose_, .add, rfl, rfl, rfl, rfl, fun sh => ?_, .inl ⟨⟨.tail _ (.head _), rfl⟩, .inl ⟨(fun ⟨_, e⟩ => by cases e), rfl⟩⟩⟩⟩
      rcases sh.1 .add rfl with ⟨⟨d, e, _⟩, _⟩ | ⟨r, _, _, _, _, cv⟩
      · exact none_ e
      · cases cv loose_ rfl
    · rintro ⟨k, _, ⟨r, y, _, rfl, w, _, _, _⟩ | ⟨r, v, y, a, rfl, w, b, _⟩ | ⟨⟨d, e⟩, _⟩⟩
      · rename_i c
        have hr : Head (l.map .record) r := c.elim (fun c => ⟨.inl c.1.1, c.1.2⟩) fun c => ⟨.inr ⟨y, c.1⟩, c.2.1⟩
        rcases heads r hr with rfl | rfl
        · cases w
        · exact .head _
      · rcases heads r a.head with rfl | rfl
        · cases w
        · exact .head _
      · exact absurd e none_
  have was : (flood .today).may (l.map .record) loose_ .add := .inr ⟨(fun ⟨_, e⟩ => by cases e), in_by (s := bobIn) (k := .add) (.head _) rfl rfl rfl (by decide) rfl rfl rfl (by decide) (by decide) none fun _ e => by cases e⟩
  have pr : (flood .today).Proper (l.map .record) s .manage := first_says (g := .today) (fun _ _ _ => trivial) rfl rfl (by decide) (by decide) (by decide) (by decide)
  rcases ((all (s := s) (w := 2) (p := 1) (x := .add) (l := [5]) (timely_all (by decide)) (one_head (l := l) (by decide)) rfl rfl rfl pr nofun (fun n => (due n).mpr) (fun n m => .inl ((due n).mp m)) fun _ _ _ n e _ => absurd e n).1 loose_ .add (fun _ => .inl ⟨⟨.tail _ (.head _), rfl⟩, .inl ⟨(fun ⟨_, e⟩ => by cases e), rfl⟩⟩) fun _ => .head _).mpr was with y | ⟨_, y⟩
  · rcases y with y | ⟨k, _, r, st, _⟩
    · cases y
    · refine uncovered (fun r a gr => ?_) ⟨r, st⟩
      have := listed_here (l := s :: l) a.head
      rcases List.mem_cons.mp this with rfl | m
      · cases gr
      · rcases heads r ⟨.inl (List.mem_map.mpr ⟨r, m, rfl⟩), a.1.2⟩ with e | rfl
        · exact e
        · cases gr
  · exact (out_by (g := .today) (h := l.map .record) (s := s) (w := 2) (x := .add) rfl rfl rfl (by decide) (by decide) rfl fun r a => (new r a).2).2.1 y
theorem seen_same {h : List Fact} {s : Record} {v x k} (b : s.body = .says v) (su : v.shows = true) (sx : x.sees = false) (ex : g.of x = some k) (p : Part) {w q} (a : About g q w k) :
    Counts g (At (.record s :: h) p) q ↔ Counts g (At (.record s.mum :: h) p) q := by
  have tg : ∀ {v j}, target g s = some (v, j) → ∃ y, y.sees = true ∧ g.of y = some j := fun {u j} e => by
    unfold target at e; rw [b] at e
    cases v <;> first | cases su | cases e | (obtain ⟨_, e', e''⟩ := Option.map_eq_some_iff.mp e; cases e''; exact ⟨_, su, e'⟩)
  by_cases c : s.doc = home ∧ s.part = p
  · obtain ⟨d, rfl⟩ := c
    rw [at_here d, show At (.record s.mum :: h) s.part = more s.mum (At h s.part) from at_here (s := s.mum) d]
    refine (counts_far (fun c => ?_) q (.about q a)).trans (aside (r := s.mum) rfl q).symm
    cases c with
    | about _ a => obtain ⟨y, sy, e'⟩ := tg a.1; exact (g.sees x y sx sy).elim (fun z => z (ex.trans e'.symm)) fun z => by rw [ex] at z; cases z
    | decides _ v' a => obtain ⟨y, sy, e'⟩ := tg a.1; exact (g.sees .manage y rfl sy).elim (fun z => z (g.manage.trans e'.symm)) fun z => by rw [g.manage] at z; cases z
  · rw [at_other c, at_other (s := s.mum) c]
/-- **An ending that crossed with a permission forgets what it lists.** Alice ends that Bob adds things here, and lists his recipe, so that it stays. Meanwhile Carol lets him add things once more, and neither had heard of the other. Then the recipe is gone. -/
def Forgot (g : Grouping) (h : List Fact) (r : Record) (x : Right) : Prop := ¬ r.isWord ∧ ∃ k s t, g.of x = some k ∧ Counts g (At h r.part) s ∧ Counts g (At h r.part) t ∧ About g s r.who k ∧ About g t r.who k ∧ gives s = false ∧ gives t = true ∧
  r.name ∈ known s ∧ s.name ∉ t.heard ∧ t.name ∉ s.heard
noncomputable def forgetful (g : Grouping) : Deciding := { ranks g with may := fun h r x => (ranks g).may h r x ∧ ¬ Forgot g h r x, out := fun h r x => (ranks g).out h r x ∨ Forgot g h r x }
theorem forgot_same {h h' : List Fact} {r : Record} {x : Right} (c : ∀ k, g.of x = some k → ∀ q, About g q r.who k → (Counts g (At h r.part) q ↔ Counts g (At h' r.part) q)) : Forgot g h r x ↔ Forgot g h' r x :=
  and_congr_right fun _ => exists_congr fun k => exists_congr fun s => exists_congr fun t => and_congr_right fun e =>
    ⟨fun ⟨a, b, i, j, z⟩ => ⟨(c k e s i).mp a, (c k e t j).mp b, i, j, z⟩, fun ⟨a, b, i, j, z⟩ => ⟨(c k e s i).mpr a, (c k e t j).mpr b, i, j, z⟩⟩
theorem forgetful_lawful (g : Grouping) : (forgetful g).Lawful := by
  have L := ranks_lawful g
  exact { L with
    entitled := fun {_ s _ _} c b t => ⟨L.entitled c b t, fun f => f.1 ⟨_, b⟩⟩
    near := fun {p h k} s => ⟨(L.near s).1, fun r e => ⟨fun x => have z : Forgot g h r x ↔ Forgot g k r x := by unfold Forgot; rw [e, s.at_ (.inl rfl)]
      ⟨and_congr (((L.near s).2.1 r e).1 x).1 (not_congr z), or_congr (((L.near s).2.1 r e).1 x).2 z⟩, ((L.near s).2.1 r e).2⟩, (L.near s).2.2⟩
    one := fun m o => o.elim (L.one m.1) m.2
    idle := fun {h s} w t c => ⟨fun r x => and_congr ((L.idle w t c).1 r x) (not_congr (forgot_same fun _ _ q _ => same_unless c w r.part q)), (L.idle w t c).2⟩
    quiet := fun {h s r x} w n => by
      suffices z : Forgot g (.record s :: h) r x ↔ Forgot g h r x from ⟨and_congr (L.quiet w n).1 (not_congr z), or_congr (L.quiet w n).2.1 z, (L.quiet w n).2.2⟩
      refine forgot_same fun k e q ab => ?_
      by_cases d : s.doc = home ∧ s.part = r.part
      · have far := (not_or.mp fun q => n ⟨d.2, q⟩).1
        rw [← d.2, at_here d.1]; rw [← d.2] at far
        exact counts_far (fun c => far ⟨k, e, c⟩) q (.about q ab)
      · rw [at_other d]
    reading := fun {h s v} b sh x sx => ⟨fun r m => ⟨(L.reading b sh x sx).1 r m.1, fun f => m.2 ((forgot_same fun k e q ab => seen_same b sh sx e r.part ab).mpr f)⟩, (L.reading b sh x sx).2⟩
    still := fun {h x} act t => ⟨(L.still act t).1, fun r => ⟨fun y => have z := forgot_same (g := g) (x := y) (r := r) fun _ _ q _ => (same_beside (act_about act) r.part q).1
      ⟨and_congr (((L.still act t).2.1 r).1 y).1 (not_congr z), or_congr (((L.still act t).2.1 r).1 y).2 z⟩, ((L.still act t).2.1 r).2⟩, (L.still act t).2.2⟩
    given := fun nf cl => ⟨(L.given nf cl).1, fun r x gr y m => (L.given nf cl).2 r x gr y m.1⟩ }
def bobAgain : Record := { name := 6, who := 0, heard := [2], body := .says (.give 2 .add [] [0, 1]) }
def bobStays : Record := { name := 9, who := 0, heard := [2], body := .says (.stop 2 .add [5]) }
theorem narrow_alone : (∀ g, let a := forgetful g; a.Lawful ∧ a.Cited ∧ a.Said ∧ a.Able ∧ a.Listed ∧ a.Spared ∧ a.Held ∧ a.Shared ∧ a.Joins) ∧ ¬ (forgetful .today).Narrow := by
  refine ⟨fun g => ?_, fun all => ?_⟩
  · have W := ranks_writes g
    have as : ∀ {h s x}, (forgetful g).Proper h s x → (ranks g).Proper h s x := fun pr => as_is pr
    -- Of a word that is here and that says something about a right it is known whether it counts.
    have counts_ : ∀ {h h' : List Fact} {q : Record}, Here h q → Here h' q → aboutRight q = true → ((ranks g).counts h' q ↔ (ranks g).counts h q) → (Counts g (At h' q.part) q ↔ Counts g (At h q.part) q) := fun {h h' q} a a' ar e => by
      have one : ∀ {h}, Here h q → ((ranks g).counts h q ↔ Counts g (At h q.part) q) := fun {h} a => ⟨fun c => by have := c.2.2; rwa [ite_eq_left ar] at this, fun c => ⟨a, about_word c.is.choose_spec.choose_spec, by rw [ite_eq_left ar]; exact c⟩⟩
      exact (one a').symm.trans (e.trans (one a))
    -- Whoever says something as they should had heard every permission and every ending that is here, and nobody had heard of them. So nothing crosses with it.
    have more_ : ∀ {h s x r y}, (ranks g).Proper h s x → aboutRight s = true → (∀ q, Here h q → aboutRight q = true → (∀ v z, q.body ≠ .says (.lend v z)) → ((ranks g).counts (.record s :: h) q ↔ (ranks g).counts h q)) → r.name ≠ s.name → (Forgot g (.record s :: h) r y ↔ Forgot g h r y) := by
      intro h s x r y pr ars c _
      have old : ∀ {q}, At (.record s :: h) r.part q → q = s ∨ At h r.part q := fun a => (List.mem_cons.mp a.1.1).imp (fun e => by cases e; rfl) fun m => ⟨⟨m, a.1.2⟩, a.2⟩
      have ar : ∀ {q w k}, About g q w k → aboutRight q = true := fun ab => target_right ab.1
      have no_lend : ∀ {q}, aboutRight q = true → ∀ v z, q.body ≠ .says (.lend v z) := fun a v z e => by unfold aboutRight at a; rw [e] at a; cases a
      have same : ∀ {q w k}, At h r.part q → About g q w k → (Counts g (At (.record s :: h) r.part) q ↔ Counts g (At h r.part) q) := fun {q _ _} a ab => by
        have := counts_ (q := q) a.1 ⟨.tail _ a.1.1, a.1.2⟩ (ar ab) (c q a.1 (ar ab) (no_lend (ar ab))); rwa [a.2] at this
      refine and_congr_right fun _ => exists_congr fun k => exists_congr fun a => exists_congr fun b => and_congr_right fun _ => ⟨fun ⟨ca, cb, aa, ab, ga, gb, z, n1, n2⟩ => ?_, fun ⟨ca, cb, aa, ab, z⟩ => ⟨(same ca.here aa).mpr ca, (same cb.here ab).mpr cb, aa, ab, z⟩⟩
      rcases old ca.here with rfl | ha <;> rcases old cb.here with rfl | hb
      · rw [ga] at gb; cases gb
      · exact absurd (pr.hears b hb.1 (about_word ab) (.inl (hb.2.trans ca.here.2.symm))) n2
      · exact absurd (pr.hears a ha.1 (about_word aa) (.inl (ha.2.trans cb.here.2.symm))) n1
      · exact ⟨(same ha aa).mp ca, (same hb ab).mp cb, aa, ab, ga, gb, z, n1, n2⟩
    refine ⟨forgetful_lawful g, fun {h r x} ti n no pr bare => ⟨W.cited ti n no (as pr) bare, fun ⟨_, k, s, _, _, cs, _, _, _, _, _, m, _⟩ => (pr.new s ⟨.inl cs.here.1.1, cs.here.1.2⟩).2 ?_⟩, fun ti b t nx pl n no pr => W.said ti b t nx pl n no (as pr),
      able_ranks (g := g) as rfl rfl rfl rfl fun _ => id, W.listed, fun {h w p x s l} ti hd b sp si pr un li il lists => ?_, fun b e no => (held_to (b := forgetful g) W.held rfl rfl rfl rfl (fun _ _ => id) And.left id) b e no, W.shared,
      fun {h w x s t q} ti b pr un tn r y no nt => and_congr (W.joins ti b (as pr) un tn r y no nt) (not_congr ?_)⟩
    · unfold known at m; unfold Record.told Record.honours Record.takesIn
      cases b : s.body with
      | does _ => rw [b] at m; cases m
      | says v => rw [b] at m; cases v <;> first | (cases m; done) | simp [m]
    · have ⟨c1, c2, c3⟩ := ranks_spared (g := g) b sp li il hd (as pr).named.2
      have ars : aboutRight s = true := by unfold aboutRight; rw [b]
      have f := fun {r y} => more_ (r := r) (y := y) (as pr) ars fun q hq _ nl => c3 q hq fun v y _ _ _ => nl v y
      have hd_ne : ∀ {r}, Head h r → r.name ≠ s.name := fun a => (pr.new _ a).1
      -- Nothing that is here names what bears the name of this word, and it does not honour itself.
      have itself : ∀ {r y}, r.name = s.name → ∀ {k : List Fact}, (∀ q, At k r.part q → q = s ∨ At h r.part q) → ¬ Forgot g k r y := fun {r y} e k up ⟨_, _, q, _, _, cq, _, _, _, _, _, mk, _⟩ => by
        have of_ : ∀ q : Record, r.name ∈ known q → s.name ∈ q.told := fun q mk => by
          rw [← e]; unfold known at mk; unfold Record.told Record.honours Record.takesIn
          cases b' : q.body with
          | does _ => rw [b'] at mk; cases mk
          | says v => rw [b'] at mk; cases v <;> first | (cases mk; done) | simp [mk]
        rcases up q cq.here with rfl | a
        · exact pr.itself (of_ q mk)
        · exact (pr.new q ⟨.inl a.1.1, a.1.2⟩).2 (of_ q mk)
      refine ⟨fun r y i _ => and_congr (c1 r y i) (not_congr (by
        by_cases e : r.name = s.name
        · exact ⟨fun z => absurd z (itself e fun q a => (List.mem_cons.mp a.1.1).imp (fun e => by cases e; rfl) fun m => ⟨⟨m, a.1.2⟩, a.2⟩), fun z => absurd z (itself e fun q a => .inr a)⟩
        · exact f e)), fun r y nw n dn m => ⟨c2 r y nw n dn m.1, fun z => m.2 ?_⟩, fun r hr nl _ => c3 r hr nl⟩
      by_cases e : r.name = s.name
      · obtain ⟨_, _, q, _, _, cq, _, _, _, _, _, mk, _⟩ := z
        exact absurd (show s.name ∈ q.told from by
          rw [← e]; unfold known at mk; unfold Record.told Record.honours Record.takesIn
          cases b' : q.body with
          | does _ => rw [b'] at mk; cases mk
          | says v => rw [b'] at mk; cases v <;> first | (cases mk; done) | simp [mk]) (pr.new q ⟨.inl cq.here.1.1, cq.here.1.2⟩).2
      · exact (f e).mpr z
    · have ars : aboutRight s = true := by unfold aboutRight; rw [b]
      have ⟨deaf, _⟩ := at_new (p := s.part) (h := h) fun r a => pr.named.2 r a
      by_cases e : r.name = s.name
      · -- Nothing that is here names this, and it honours nothing itself.
        have none_ : ∀ {k : List Fact}, (∀ q, At k r.part q → q = s ∨ At h r.part q) → ¬ Forgot g k r y := fun up ⟨_, _, q, _, _, cq, _, _, _, gq, _, mk, _⟩ => by
          rcases up q cq.here with rfl | a
          · unfold gives at gq; rw [b] at gq; cases gq
          · refine (pr.new q ⟨.inl a.1.1, a.1.2⟩).2 ?_
            rw [← e]; unfold known at mk; unfold Record.told Record.honours Record.takesIn
            cases b' : q.body with
            | does _ => rw [b'] at mk; cases mk
            | says v => rw [b'] at mk; cases v <;> first | (cases mk; done) | simp [mk]
        exact ⟨fun z => absurd z (none_ fun q a => (List.mem_cons.mp a.1.1).imp (fun e => by cases e; rfl) fun m => ⟨⟨m, a.1.2⟩, a.2⟩), fun z => absurd z (none_ fun q a => .inr a)⟩
      · refine more_ (as pr) ars (fun q hq arq nl => ?_) e
        have qs : q ≠ s := fun e => (pr.new q ⟨.inl hq.1, hq.2⟩).1 (e ▸ rfl)
        refine and_congr ⟨fun _ => hq, fun _ => ⟨.tail _ hq.1, hq.2⟩⟩ (and_congr_right fun _ => ?_)
        rw [ite_eq_left arq, ite_eq_left arq]
        by_cases c : s.doc = home ∧ s.part = q.part
        · rw [← c.2, at_here c.1]
          have kn : known s = t := by unfold known; rw [b]
          refine Ranks.new_permission (by unfold gives; rw [b]) deaf (fun a => (pr.new s ⟨.inl a.1.1, a.1.2⟩).1 rfl) (tn.imp (fun e => kn.trans e) fun no v ab => no.1 ?_) q qs
          have := ab.1; unfold target at this; rw [b] at this
          cases e : g.of x with | none => simp [e] at this | some k => simp [e] at this; exact ⟨k, e, by rw [this.2]; exact g.manage⟩
        · rw [at_other c]
  · let l : List Record := [bobAgain, bobTypes, bobIn]
    have no_word : ¬ bobTypes.isWord := fun ⟨_, e⟩ => by cases e
    have was : (forgetful .today).may (.record bobStays.mum :: l.map .record) bobTypes .add := by
      refine ⟨in_by (g := .today) (l := bobStays.mum :: l) (s := bobIn) (k := .add) (.tail _ (.tail _ (.tail _ (.head _)))) rfl rfl rfl (by decide) rfl rfl rfl (by decide) (by decide) (some bobTypes) fun _ e => by cases e; exact .inl (by decide), ?_⟩
      rintro ⟨_, _, q, _, _, cq, _, _, _, _, _, mk, _⟩
      have : q ∈ bobStays.mum :: l := listed_here ⟨.inl cq.here.1.1, cq.here.1.2⟩
      simp only [l, List.mem_cons, List.not_mem_nil, or_false] at this
      rcases this with rfl | rfl | rfl | rfl <;> cases mk
    have mem : ∀ {r}, Here (l.map .record) r → r = bobAgain ∨ r = bobTypes ∨ r = bobIn := fun x => by have := listed_here (l := l) ⟨.inl x.1, x.2⟩; simpa [l] using this
    have := (all (h := l.map .record) (s := bobStays) (w := 2) (x := .add) (fun ⟨_, e, e'⟩ => by cases e; cases e') fun ⟨_, e, e'⟩ => by cases e; cases e').1 (l := [5]) rfl
      (fun m a w i => by rcases mem a with rfl | rfl | rfl; exact absurd (List.mem_singleton.mp i) (by decide); exact absurd w no_word; exact absurd (List.mem_singleton.mp i) (by decide)) bobTypes .add (fun _ _ _ => .head _) (fun q a qw le => ?_) was
    · refine this.2 ⟨no_word, .add, bobStays, bobAgain, rfl, fair_counts ⟨⟨.head _, rfl⟩, rfl⟩ rfl rfl (by decide), fair_counts ⟨⟨.tail _ (.head _), rfl⟩, rfl⟩ rfl rfl (by decide), ⟨rfl, by decide⟩, ⟨rfl, by decide⟩, rfl, rfl, .head _, by decide, by decide⟩
    · -- What he typed rests on nothing that he said himself.
      have : q = bobTypes := by rcases mem a with rfl | rfl | rfl <;> first | rfl | cases qw
      subst this
      generalize e : bobTypes.name = n at le
      cases le with
      | own _ m => rw [← e] at m; revert m; decide
      | on q' _ a' _ w' _ m =>
        rw [← e] at m
        rcases List.mem_cons.mp a'.1 with z | z
        · cases z; cases m
        · rcases mem ⟨z, a'.2⟩ with rfl | rfl | rfl
          · cases m
          · exact no_word w'
          · cases m

/-! ## The three lines about ranks -/

/-- Managers in ranks, but somebody is also in if `P` says so, going by the words about this right of theirs that count. -/
noncomputable def loose (g : Grouping) (P : (Record → Prop) → Who → Right → Prop) : Deciding := { ranks g with
  now := fun h w p x => (ranks g).now h w p x ∨ ∃ k, g.of x = some k ∧ P (Counts g (At h p)) w k
  sealsTo := fun h _ w p => (ranks g).now h w p .read ∨ ∃ k, g.of .read = some k ∧ P (Counts g (At h p)) w k }
theorem loose_lawful {P : (Record → Prop) → Who → Right → Prop} (near : ∀ ok ok' w k, (∀ q, About g q w k → (ok q ↔ ok' q)) → P ok w k → P ok' w k) (some_ : ∀ ok w k, P ok w k → ∃ r, ok r ∧ About g r w k ∧ gives r = true) :
    (loose g P).Lawful := by
  have L := ranks_lawful g
  have same : ∀ {T U : Record → Prop} {w x}, (∀ q, Counts g T q ↔ Counts g U q) → ((∃ k, g.of x = some k ∧ P (Counts g T) w k) ↔ ∃ k, g.of x = some k ∧ P (Counts g U) w k) := fun s =>
    exists_congr fun k => and_congr_right fun _ => ⟨near _ _ _ _ fun q _ => s q, near _ _ _ _ fun q _ => (s q).symm⟩
  refine ⟨L.entitled, L.here, fun {p h k} s => have ⟨a, b, c⟩ := L.near s; ⟨a, b, fun w => ⟨(c w).1, fun x => or_congr ((c w).2 x) ?_⟩⟩, L.device, L.one,
    fun {h s} w t c => have ⟨a, b⟩ := L.idle w t c; ⟨a, fun v p x => or_congr (b v p x) (same (same_unless c w p))⟩, L.quiet, L.steady,
    fun b su x sx => have ⟨a, c⟩ := L.reading b su x sx; ⟨a, fun w p => Or.imp (c w p) fun ⟨k, e, y⟩ => ⟨k, e, near _ _ _ _ (fun q a => seen_same b su sx e p a) y⟩⟩,
    fun act t => have ⟨a, b, c⟩ := L.still act t; ⟨a, b, fun w p => ⟨(c w p).1, fun y => or_congr ((c w p).2 y) (same fun q => (same_beside (act_about act) p q).1)⟩⟩,
    fun h => have ⟨w, m⟩ := L.somebody h; ⟨w, .inl m⟩, L.settled, L.dropped, fun _ _ _ _ _ => rfl,
    fun {h G} nf cl => have ⟨a, b⟩ := L.given nf cl; ⟨fun w p x gw z m => m.elim (a w p x gw z) fun ⟨k, _, y⟩ => ?_, b⟩,
    fun {p h k} s w => ⟨fun _ => .rfl, fun _ => or_congr (((L.near s).2.2 w).2 .read) (same fun q => by rw [s.at_ (.inl rfl)])⟩, fun o => o.elim, id, fun n _ => n⟩
  · exact same fun q => by rw [s.at_ (.inl rfl)]
  · have ⟨r, c, ab, gs⟩ := some_ _ _ _ y
    exact nobody_given (fun w gw e => nf w gw (by rw [e]; exact .head _)) cl p r c gs w k ab gw
/-- **An ending takes only the permissions that it names**, as in the sets where adding wins. An invitation that nobody had seen when Bob was put out turns up a year later, and he is in. -/
def addWins (g : Grouping) (ok : Record → Prop) (w : Who) (k : Right) : Prop := ∃ r, ok r ∧ About g r w k ∧ gives r = true ∧ ∀ d, ok d → About g d w k → gives d = false → r.name ∉ d.heard
/-- **It asks who had heard of an ending, and not who may set it aside.** Carol, whom Alice stands above, names what Alice did, and Bob is in again. -/
def hearsay (g : Grouping) (ok : Record → Prop) (w : Who) (k : Right) : Prop := ∃ r, ok r ∧ About g r w k ∧ gives r = true ∧ ∀ d, ok d → About g d w k → gives d = false → d.name ∈ r.heard
/-- **It lets two permissions share the endings between them.** Alice's laptop and her phone, apart, each throw Bob out, for two different reasons. Each lets him in again later and names only its own ending. -/
def sharedOut (g : Grouping) (ok : Record → Prop) (w : Who) (k : Right) : Prop := (∃ r, ok r ∧ About g r w k ∧ gives r = true) ∧ ∀ d, ok d → About g d w k → gives d = false → ∃ r, ok r ∧ About g r w k ∧ gives r = true ∧ Lifts r d
theorem addWins_near : ∀ ok ok' w k, (∀ q, About g q w k → (ok q ↔ ok' q)) → addWins g ok w k → addWins g ok' w k := fun _ _ _ _ s ⟨r, a, b, c, d⟩ => ⟨r, (s r b).mp a, b, c, fun e x y => d e ((s e y).mpr x) y⟩
theorem hearsay_near : ∀ ok ok' w k, (∀ q, About g q w k → (ok q ↔ ok' q)) → hearsay g ok w k → hearsay g ok' w k := fun _ _ _ _ s ⟨r, a, b, c, d⟩ => ⟨r, (s r b).mp a, b, c, fun e x y => d e ((s e y).mpr x) y⟩
theorem sharedOut_near : ∀ ok ok' w k, (∀ q, About g q w k → (ok q ↔ ok' q)) → sharedOut g ok w k → sharedOut g ok' w k := fun _ _ _ _ s ⟨⟨r, a, b, c⟩, d⟩ =>
  ⟨⟨r, (s r b).mp a, b, c⟩, fun e x y z => have ⟨r, a, b, c⟩ := d e ((s e y).mpr x) y z; ⟨r, (s r b).mp a, b, c⟩⟩

/-- Alice puts Bob out. She has not heard of any permission. -/
def bobGone : Record := { name := 3, who := 0, body := .says (.stop 2 .add []) }
theorem old_invitation : (loose g (addWins g)).Lawful ∧ ¬ RIGHTS_12 .today (loose .today (addWins .today)) := by
  refine ⟨loose_lawful addWins_near fun _ _ _ ⟨r, a, b, c, _⟩ => ⟨r, a, b, c⟩, fun all => ?_⟩
  have cg : Counting (loose .today (addWins .today)) ([bobGone].map .record) 1 = Counting (ranks .today) ([bobGone].map .record) 1 := rfl
  have here : ∀ r, Counting (ranks .today) ([bobGone].map .record) 1 r → r = bobGone := fun r c => List.mem_singleton.mp (listed_here (l := [bobGone]) (by have := ((ranks_lawful .today).here c.1).1; exact ⟨.inl this.1, this.2⟩))
  have cb : Counts .today (At ([bobGone].map .record) 1) bobGone := fair_counts ⟨⟨.head _, rfl⟩, rfl⟩ rfl rfl (by decide)
  refine (all ([bobGone].map .record) bobIn 1 2 .add .add rfl rfl ⟨rfl, by decide⟩ rfl (by decide) (fun e => by cases e) (fun r c go => by rw [here r (cg ▸ c)] at go; exact absurd go.1 (by decide))).1 ?_ ?_ ?_
  · refine ⟨bobGone, ⟨(counting_about (g := .today) ⟨rfl, by decide⟩).mpr cb, ⟨rfl, by decide⟩, rfl, fun c hc _ _ ov => ?_⟩, by decide, by decide⟩
    rw [here c (cg ▸ hc)] at ov; exact absurd ov.1 (by decide)
  · rintro ((f | ⟨k, e, r, st, _⟩) | ⟨k, e, r, c, _, a, _⟩)
    · cases f
    · have := st.2.2.1; rw [List.mem_singleton.mp (listed_here (l := [bobGone]) st.1.here.head)] at this; cases this
    · rw [List.mem_singleton.mp (listed_here (l := [bobGone]) c.here.head)] at a; cases a
  · refine .inr ⟨.add, rfl, bobIn, fair_counts ⟨⟨.head _, rfl⟩, rfl⟩ rfl rfl (by decide), ⟨rfl, by decide⟩, rfl, fun d c _ g => ?_⟩
    exact (by decide : ∀ d ∈ [bobIn, bobGone], gives d = false → bobIn.name ∉ d.heard) d (listed_here (l := [bobIn, bobGone]) c.here.head) g
def bobBack : Record := { name := 4, who := 1, under := [1], heard := [1, 3], body := .says (.give 2 .add [] [1, 2]) }
theorem no_rank : (loose g (hearsay g)).Lawful ∧ ¬ RIGHTS_13 .today (loose .today (hearsay .today)) := by
  refine ⟨loose_lawful hearsay_near fun _ _ _ ⟨r, a, b, c, _⟩ => ⟨r, a, b, c⟩, fun all => ?_⟩
  let l := [carolIn, bobGone]
  have here : ∀ r, Counting (ranks .today) (l.map .record) 1 r → r ∈ l := fun r c => listed_here (by have := ((ranks_lawful .today).here c.1).1; exact ⟨.inl this.1, this.2⟩)
  have cb : Counts .today (At (l.map .record) 1) bobGone := fair_counts ⟨⟨.tail _ (.head _), rfl⟩, rfl⟩ rfl rfl (by decide)
  refine ((all (l.map .record) bobBack).1 bobGone 2 .add .add rfl ⟨by decide, ⟨(counting_about (g := .today) ⟨rfl, by decide⟩).mpr cb, ⟨rfl, by decide⟩, rfl, fun c hc _ _ ov => ?_⟩, fun r hr ab al => ?_⟩ (by decide) (.inl (by decide))).1 ?_
  · exact (by decide : ∀ c ∈ l, bobGone.name ∉ c.heard) c (here c hc) ov.1
  · exact absurd ab.1 ((by decide : ∀ r ∈ l, gives r = true → target .today r ≠ some (2, .add)) r (here r hr) al)
  · refine .inr ⟨.add, rfl, bobBack, ?_, ⟨rfl, by decide⟩, rfl, fun d c a g => ?_⟩
    · exact said_by (l := bobBack :: l) (m := carolIn) (.tail _ (.head _)) (.head _) ⟨rfl, rfl⟩ ⟨rfl, rfl⟩ rfl (by decide) (by decide) rfl rfl rfl (by decide) (by decide) rfl (by decide)
    · exact (by decide : ∀ d ∈ bobBack :: l, gives d = false → d.name ∈ bobBack.heard) d (listed_here (l := bobBack :: l) c.here.head) g
/-- The laptop and the phone. -/
def apart_ : List Record := [{ name := 6, who := 0, heard := [3], body := .says (.give 2 .add [] [0, 1]) }, { name := 7, who := 0, heard := [5], body := .says (.give 2 .add [] [0, 1]) }, bobGone, { bobGone with name := 5 }]
theorem two_halves : (loose g (sharedOut g)).Lawful ∧ ¬ RIGHTS_39 .today (loose .today (sharedOut .today)) := by
  refine ⟨loose_lawful sharedOut_near fun _ _ _ c => c.1, fun all => ?_⟩
  have c : ∀ r ∈ apart_, Counts .today (At (apart_.map .record) 1) r := fun r m => by
    have f := (by decide : ∀ r ∈ apart_, r.doc = home ∧ r.part = 1 ∧ r.who = 0 ∧ (target .today r).isSome ∧ Fair r) r m
    exact fair_counts ⟨⟨List.mem_map.mpr ⟨r, m, rfl⟩, f.1⟩, f.2.1⟩ f.2.2.1 f.2.2.2.1 f.2.2.2.2
  have ab : ∀ r ∈ apart_, About .today r 2 .add := by decide
  have y : (loose .today (sharedOut .today)).now (apart_.map .record) 2 1 .add := .inr ⟨.add, rfl, ⟨_, c _ (.head _), ab _ (.head _), rfl⟩, fun d cd _ gd => by
    have ⟨r, m, z⟩ := (by decide : ∀ d ∈ apart_, gives d = false → ∃ r ∈ apart_, gives r = true ∧ Lifts r d) d (listed_here cd.here.head) gd
    exact ⟨r, c r m, ab r m, z⟩⟩
  rcases ((all (apart_.map .record) 1 2 .add .add rfl).1.1).mp y with f | ⟨r, k, e, ⟨cr, _, gr, _, b, tb, no⟩, _⟩
  · cases f
  cases e
  have old : ∀ {q}, Counting (loose .today (sharedOut .today)) (apart_.map .record) 1 q → q ∈ apart_ := fun {q} c => listed_here (by have := ((ranks_lawful .today).here c.1).1; exact ⟨.inl this.1, this.2⟩)
  have mr := old cr
  have mb : b ∈ apart_ ∧ gives b = true ∧ (b = r ∨ b.name ∈ r.heard) := tb.elim (fun e => ⟨e ▸ mr, e ▸ gr, .inl e⟩) fun ⟨_, cb, go⟩ => ⟨old cb, go.2.2.1, .inr go.1⟩
  -- One of the two endings is not dealt with.
  have ⟨d, md, gd, re⟩ := (by decide : ∀ r ∈ apart_, ∀ b ∈ apart_, gives r = true → gives b = true → (b = r ∨ b.name ∈ r.heard) →
    ∃ d ∈ apart_, gives d = false ∧ height d < seat r ∧ ¬ (d.name ∈ r.heard ∧ (Lifts r d ∨ Lifts b d))) r mr b mb.1 gr mb.2.1 mb.2.2
  obtain ⟨_, e, _⟩ := no d ⟨(counting_about (g := .today) (ab d md)).mpr (c d md), ab d md, gd, fun c hc _ _ ov => (by decide : ∀ c ∈ apart_, ∀ d ∈ apart_, gives c = false → gives d = false → ¬ Lifts c d) c (old hc) d md (by assumption) gd ov⟩ re
  cases e
end Ecrdt.One
