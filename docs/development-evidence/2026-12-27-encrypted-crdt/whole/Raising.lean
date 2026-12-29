import TwoSettle
/-! **How much of somebody's is kept** (COST-5). The way of deciding behind this says how much there is for everybody. Whoever manages can say that there is more for somebody in a part, or in every part (`Word.raise`). The highest of these holds. Nobody can say that there is less, because then somebody's old work would be refused.

    **What fits follows from what somebody did there, and from what managers said.** If a manager is put out, what they had raised falls, unless it is listed, as it is for every word of theirs. -/
namespace Ecrdt.One

def Record.raises (s : Record) : Prop := ∃ w n, s.body = .says (.raise w n)
/-- `n` was said to be the bound of `w` in this part by somebody who may say so. -/
def Raised_ (a : Deciding) (h : List Fact) (w : Who) (p : Part) (n : Nat) : Prop := ∃ s, Near p s.part ∧ a.counts h s ∧ s.body = .says (.raise w n)
open Classical in
/-- All that was raised, as a list. -/
noncomputable def raisedTo (a : Deciding) (h : List Fact) (w : Who) (p : Part) : List Nat := h.filterMap fun
  | .record s => match s.body with
    | .says (.raise _ n) => if Raised_ a h w p n then some n else none
    | _ => none
  | _ => none
/-- **Managers can raise how much is kept**, in front of `a`. -/
noncomputable def raising (a : Deciding) : Deciding := { a with
  most := fun h w p => (raisedTo a h w p).foldl max (a.most h w p) }

/-- **Whoever may say how much there is says so.** Nothing else decides whether such a word counts. So it holds for every way of deciding here. -/
def Deciding.Plainly (a : Deciding) : Prop := ∀ {h s}, s.raises → Here h s → a.may h s .manage → a.counts h s
theorem foldl_max (l : List Nat) (b : Nat) : b ≤ l.foldl max b ∧ (∀ n ∈ l, n ≤ l.foldl max b) ∧ (l.foldl max b = b ∨ l.foldl max b ∈ l) := by
  induction l generalizing b with
  | nil => exact ⟨Nat.le_refl _, (fun _ m => (nomatch m)), .inl rfl⟩
  | cons a l ih =>
    have ⟨x, y, z⟩ := ih (max b a)
    refine ⟨Nat.le_trans (Nat.le_max_left _ _) x, fun n m => ?_, ?_⟩
    · rcases List.mem_cons.mp m with rfl | m
      · exact Nat.le_trans (Nat.le_max_right _ _) x
      · exact y n m
    · rcases z with z | z
      · rcases Nat.le_total b a with l' | l'
        · exact .inr (by rw [List.foldl_cons, z, Nat.max_eq_right l']; exact .head _)
        · exact .inl (by rw [List.foldl_cons, z, Nat.max_eq_left l'])
      · exact .inr (.tail _ z)
theorem foldl_same {l m : List Nat} (b : Nat) (s : ∀ n, n ∈ l ↔ n ∈ m) : l.foldl max b = m.foldl max b := by
  have ⟨x1, y1, z1⟩ := foldl_max l b; have ⟨x2, y2, z2⟩ := foldl_max m b
  refine Nat.le_antisymm ?_ ?_
  · rcases z1 with e | e
    · rw [e]; exact x2
    · exact y2 _ ((s _).mp e)
  · rcases z2 with e | e
    · rw [e]; exact x1
    · exact y1 _ ((s _).mpr e)
theorem mem_raised {a : Deciding} (L : a.Lawful) {h : List Fact} {w p n} : n ∈ raisedTo a h w p ↔ Raised_ a h w p n := by
  classical
  unfold raisedTo; rw [List.mem_filterMap]
  constructor
  · rintro ⟨f, _, e⟩
    split at e
    · split at e
      · split at e
        · cases e; assumption
        · cases e
      · cases e
    · cases e
  · intro r; have ⟨s, _, c, b⟩ := r
    exact ⟨.record s, (L.here c).1.1, by simp only [b]; exact ite_eq_left r⟩

section
variable {a : Deciding} {h : List Fact}
local notation "b" => raising a
theorem took_raise {s : Record} : (b).TookOver h s ↔ a.TookOver h s :=
  exists_congr fun _ => exists_congr fun _ => exists_congr fun _ => Iff.rfl
theorem heir_raise {p w} : (b).Heir h p w ↔ a.Heir h p w := by
  constructor <;> intro x
  · induction x with
    | first w is => exact .first w is
    | handed s w k l hs e _ ih => exact .handed s w k l hs e ih
    | followed s w d hs e _ t ih => exact .followed s w d hs e ih (took_raise.mp t)
  · induction x with
    | first w is => exact .first w is
    | handed s w k l hs e _ ih => exact .handed s w k l hs e ih
    | followed s w d hs e _ t ih => exact .followed s w d hs e ih (took_raise.mpr t)
theorem brings_raise {s w x} : (b).Brings h s w x ↔ a.Brings h s w x := by
  refine exists_congr fun v => and_congr_right fun _ => ?_
  cases v <;> first | exact .rfl | exact and_congr .rfl (exists_congr fun _ => heir_raise) | exact and_congr .rfl (and_congr .rfl took_raise)
theorem had_raise {w x} : (b).Had h w x ↔ a.Had h w x := by
  constructor <;> intro y
  · induction y with
    | first w x is => exact .first w x is
    | given s w x v hs e is _ _ t ih => exact .given s w x v hs e (brings_raise.mp is) t ih
    | manages w x _ ih => exact .manages w x ih
  · induction y with
    | first w x is => exact .first w x is
    | given s w x v hs e is _ _ t ih => exact .given s w x v hs e (brings_raise.mpr is) t ih
    | manages w x _ ih => exact .manages w x ih
theorem moves_raise {s} : (b).Moves h s ↔ a.Moves h s := and_congr .rfl (and_congr .rfl had_raise)
theorem against_raise {w} : (b).Against h w ↔ a.Against h w := by
  unfold Deciding.Against; simp only [moves_raise]; exact .rfl
theorem unopposed_raise {p w o} (x : (b).Unopposed h p w o) : a.Unopposed h p w o := by
  induction x with
  | first w is no => exact .first w is fun y => no (against_raise.mpr y)
  | given g l w by_ each many nd heard knew _ no ih => exact .given g l w by_ each many nd heard knew ih fun y => no (against_raise.mpr y)
theorem again_raise {p k} (x : a.Again p h k) : (b).Again p h k := by
  induction x with
  | self => exact .self
  | more k c z l _ is none_ home_ says ih => exact .more k c z l ih is none_ home_ says
theorem counts_raise (L : a.Lawful) (P : a.Plainly) {s : Record} (r : s.raises) : a.counts h s ↔ Here h s ∧ a.may h s .manage :=
  ⟨fun c => ⟨(L.here c).1, by obtain ⟨_, _, e⟩ := r; exact L.entitled c e rfl⟩, fun c => P r c.1 c.2⟩
/-- If the same words of this kind count, the bound is the same. -/
theorem most_same (L : a.Lawful) {k : List Fact} {w p} (base : a.most k w p = a.most h w p) (s : ∀ n, Raised_ a k w p n ↔ Raised_ a h w p n) : (b).most k w p = (b).most h w p := by
  show (raisedTo a k w p).foldl max _ = (raisedTo a h w p).foldl max _
  rw [base]; exact foldl_same _ fun n => by rw [mem_raised L, mem_raised L]; exact s n
/-- One more record that does not raise this, and decides nobody's right to do so. -/
theorem raise_more (L : a.Lawful) (P : a.Plainly) {s : Record} {w p n} (may_ : ∀ r, Here h r → r.body = .says (.raise w n) → (a.may (.record s :: h) r .manage ↔ a.may h r .manage)) (no : s.body ≠ .says (.raise w n) ∨ ¬ a.counts (.record s :: h) s) :
    Raised_ a (.record s :: h) w p n ↔ Raised_ a h w p n := by
  constructor
  · rintro ⟨r, nr, c, e⟩
    have ⟨hr, m⟩ := (counts_raise L P ⟨_, _, e⟩).mp c
    have hr' : Here h r := ⟨(List.mem_cons.mp hr.1).resolve_left fun q => by cases q; exact no.elim (· e) (· c), hr.2⟩
    exact ⟨r, nr, (counts_raise L P ⟨_, _, e⟩).mpr ⟨hr', (may_ r hr' e).mp m⟩, e⟩
  · rintro ⟨r, nr, c, e⟩
    have ⟨hr, m⟩ := (counts_raise L P ⟨_, _, e⟩).mp c
    exact ⟨r, nr, (counts_raise L P ⟨_, _, e⟩).mpr ⟨⟨.tail _ hr.1, hr.2⟩, (may_ r hr e).mpr m⟩, e⟩
theorem raising_lawful (L : a.Lawful) (P : a.Plainly) : (b).Lawful where
  entitled := L.entitled
  here := L.here
  near s := have ⟨x, y, z⟩ := L.near s
    ⟨x, y, fun w => ⟨most_same L (z w).1 fun n => exists_congr fun r => ⟨fun ⟨i, c, d⟩ => ⟨i, (x r i).mp c, d⟩, fun ⟨i, c, d⟩ => ⟨i, (x r i).mpr c, d⟩⟩, (z w).2⟩⟩
  device := L.device
  one := L.one
  idle := L.idle
  quiet := L.quiet
  steady := L.steady
  reading := L.reading
  still {h x} act t := by
    have ⟨y, z, u⟩ := L.still act t
    exact ⟨y, z, fun w p => ⟨most_same L (u w p).1 fun n => exists_congr fun r => ⟨fun ⟨i, c, d⟩ => ⟨i, (y r).mp c, d⟩, fun ⟨i, c, d⟩ => ⟨i, (y r).mpr c, d⟩⟩, (u w p).2⟩⟩
  somebody := L.somebody
  settled := L.settled
  dropped := L.dropped
  bound {h s} w t no w' p := most_same L (L.bound w t no w' p) fun n => raise_more L P (fun r _ _ => (L.idle w t no).1 r .manage) (.inr no)
  given := L.given
  nearby := L.nearby
  apart := L.apart
  readers := L.readers
/-- What it says of itself is so. -/
theorem raising_frank (L : a.Lawful) (P : a.Plainly) (F : a.Frank) : (b).Frank where
  floor {h w p} := ⟨(F.floor (h := h)).1, Nat.le_trans (F.floor (h := h)).2 (foldl_max (raisedTo a h w p) (a.most h w p)).1⟩
  measured {h x w p} n := by
    -- If it decides nobody's right to raise it, and the way of deciding behind says as much as before, it raises it itself.
    by_cases q : ∃ s n, Here h s ∧ s.body = .says (.raise w n) ∧ (x.isWord ∧ a.say h x s .manage ∨ a.tells h x)
    · exact .inr (.inl q)
    have may_ : ∀ {n} r, Here h r → r.body = .says (.raise w n) → (a.may (.record x :: h) r .manage ↔ a.may h r .manage) := fun {n} r hr e => by
      by_cases wo : x.isWord
      · exact (L.quiet wo fun y => q ⟨r, n, hr, e, .inl ⟨wo, y⟩⟩).1
      · exact (((L.still wo fun y => q ⟨r, n, hr, e, .inr y⟩).2.1 r).1 .manage).1
    -- What was raised before is raised still.
    have more_ : a.most h w p ≤ a.most (.record x :: h) w p → (b).most h w p < (b).most (.record x :: h) w p := fun le => by
      refine Nat.lt_of_le_of_ne ?_ (Ne.symm n)
      show (raisedTo a h w p).foldl max _ ≤ (raisedTo a _ w p).foldl max _
      have ⟨u1, u2, _⟩ := foldl_max (raisedTo a (.record x :: h) w p) (a.most (.record x :: h) w p)
      rcases (foldl_max (raisedTo a h w p) (a.most h w p)).2.2 with z | z
      · rw [z]; exact Nat.le_trans le u1
      · obtain ⟨r, nr, c, e⟩ := (mem_raised L).mp z
        have ⟨hr, m⟩ := (counts_raise L P ⟨_, _, e⟩).mp c
        exact u2 _ ((mem_raised L).mpr ⟨r, nr, (counts_raise L P ⟨_, _, e⟩).mpr ⟨⟨.tail _ hr.1, hr.2⟩, (may_ r hr e).mpr m⟩, e⟩)
    by_cases base : a.most (.record x :: h) w p = a.most h w p
    · have ⟨m, e⟩ : ∃ m, x.body = .says (.raise w m) := Classical.byContradiction fun no => n (most_same L base fun m => raise_more L P may_ (.inl fun e => no ⟨m, e⟩))
      exact .inl ⟨_, e, .inl ⟨m, rfl⟩, more_ (Nat.le_of_eq base.symm)⟩
    · rcases F.measured base with ⟨v, e, z, l⟩ | y | y
      · exact .inl ⟨v, e, z, more_ (Nat.le_of_lt l)⟩
      · exact .inr (.inl y)
      · exact .inr (.inr y)
  before := F.before
  testimony := F.testimony
  stranger t := (F.stranger t).imp had_raise.mpr fun ⟨n, m, i⟩ => ⟨n, moves_raise.mpr m, i⟩
  about {h s r x} w sy := (F.about w sy).imp (Or.imp_left fun ⟨v, e, z⟩ => ⟨v, e, z.imp id (.imp id fun ⟨q, y, o, j, d⟩ => ⟨q, y, o, j, had_raise.mpr d⟩)⟩) id
  source {h} := ⟨fun n => (F.source.1 n).imp had_raise.mpr id, fun n => (F.source.2 n).imp had_raise.mpr id⟩
  patient := F.patient
  over := F.over
  housed h ti := have ⟨k, x, z⟩ := F.housed h ti; ⟨k, again_raise x, z⟩
  mine := F.mine
  whose := ⟨F.whose.1, F.whose.2.1, fun o => heir_raise.mpr (F.whose.2.2 o)⟩
  cause o := have ⟨s, t, ms, mt, z⟩ := F.cause o; ⟨s, t, moves_raise.mpr ms, moves_raise.mpr mt, z⟩
  calm {h p} ti un := by
    have ⟨c1, c2⟩ := F.calm ti un
    have su : ∀ {s}, ¬ (b).Succeeds h s → ¬ a.Succeeds h s := fun no ⟨t, y, w, d, m, z⟩ => no ⟨t, y, w, d, moves_raise.mpr m, z⟩
    exact ⟨fun s x pr sw no => c1 s x ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩ sw (su no),
      fun s t x y le rs rt n1 n2 ms mt us ut => c2 s t x y le ⟨rs.here, rs.signs, rs.cites, rs.hears, rs.itself, rs.new⟩ ⟨rt.here, rt.signs, rt.cites, rt.hears, rt.itself, rt.new⟩ n1 n2 ms mt (su us) (su ut)⟩
  shown ti un ne bs bt ps pt rs rt := F.shown ti un ne bs bt ps pt ⟨rs.here, rs.signs, rs.cites, rs.hears, rs.itself, rs.new⟩ ⟨rt.here, rt.signs, rt.cites, rt.hears, rt.itself, rt.new⟩
  turns ti un bs bt ne ps pt rs rt := F.turns ti un bs bt ne ps pt ⟨rs.here, rs.signs, rs.cites, rs.hears, rs.itself, rs.new⟩ ⟨rt.here, rt.signs, rt.cites, rt.hears, rt.itself, rt.new⟩
  certain ti un := F.certain ti (unopposed_raise un)
  mends := F.mends
/-- What a device writes has the force that it should have. -/
theorem raising_writes (W : a.Writes) : (b).Writes where
  cited ti n no pr := W.cited ti n no ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩
  said {h s v x} ti e t nx pl n no pr := (W.said ti e t nx pl n no ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩)
  able h p E ti := by
    have ⟨k, ag, me, n, d, rest⟩ := W.able h p E ti
    refine ⟨k, again_raise ag, me, n, d, rest.imp id fun ⟨no, all⟩ => ⟨no, fun s w x D on by_ at_ nw pl pr oth en sign => ?_⟩⟩
    have ⟨a1, a2⟩ := all s w x D on by_ at_ nw pl ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩ oth en sign
    exact ⟨fun ns e ow side => a1 ns e ow (side.imp id fun no y => no (had_raise.mpr y)), a2⟩
  listed := W.listed
  spared {h w p x s l} ti hd e sp si pr un li il lists := by
    have ⟨c1, c2, c3⟩ := W.spared ti hd e sp si ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩ un li il lists
    exact ⟨c1, c2, c3⟩
  held {h w p x s l} e en no := by
    have ⟨x1, xo, x2⟩ := W.held e en fun g c y => no g c (y.imp id fun ⟨u, z⟩ => ⟨u, brings_raise.mpr z⟩)
    exact ⟨x1, xo, fun r e1 e2 n nb br => x2 r e1 e2 n nb br⟩
  shared := W.shared
  joins ti e pr := W.joins ti e ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩
  narrow := W.narrow
theorem raising_inner (I : a.Inner) (P : a.Plainly) : (b).Inner where
  lawful := raising_lawful I.lawful P
  frank := raising_frank I.lawful P I.frank
  writes := raising_writes I.writes
  lasting := I.lasting
  free := I.free
  acts := I.acts
  place := I.place
  silent := I.silent
/-- What settles something raises no bound, if it changes nobody's right. -/
theorem raising_mute (L : a.Lawful) (P : a.Plainly) (M : a.Mute) : (b).Mute := fun {h s} e t => by
  have ⟨x, y, z, c⟩ := M e t
  refine ⟨x, y, fun w p => most_same L (z w p) fun n => raise_more L P (fun r _ _ => x r .manage) (.inl fun q => ?_), c⟩
  obtain ⟨_, e', _, t', _⟩ := settles_says e; rw [q] at e'; cases e'; cases t'

/-! ## What people notice -/

/-- **Managers can raise how much is kept of somebody's, and nobody lowers it** (COST-5). `least` is what the beginning declares. There is never less. A manager who says that there is room for `n` makes it so, for that part or for every part. And whoever may not manage changes nothing. -/
def COST_5_raise (a : Deciding) (least : Nat) : Prop := (∀ h w p, least ≤ a.most h w p) ∧ (∀ h s w n p, s.body = .says (.raise w n) → s.doc = home → Near p s.part → a.may (.record s :: h) s .manage → n ≤ a.most (.record s :: h) w p) ∧
  ∀ h s w n p, s.body = .says (.raise w n) → ¬ a.tells h s → ¬ a.may (.record s :: h) s .manage → ∀ v, a.most (.record s :: h) v p = a.most h v p
theorem cost_5_raise (L : a.Lawful) (P : a.Plainly) {least : Nat} (le : ∀ h w p, least ≤ a.most h w p) : COST_5_raise (b) least :=
  ⟨fun h w p => Nat.le_trans (le h w p) (foldl_max _ _).1, fun _ s _ _ _ e d nr m => (foldl_max _ _).2.1 _ ((mem_raised L).mpr ⟨s, nr, P ⟨_, _, e⟩ ⟨.head _, d⟩ m, e⟩),
    fun _ _ _ _ p e t no v => (raising_lawful L P).bound ⟨_, e⟩ t (fun c => no (L.entitled c e rfl)) v p⟩
end

/-! ## Behind it -/
theorem Placed.placed_plainly (F : Founding) (g : Grouping) : (placed F g).Plainly := fun {h s} r hs m => by
  obtain ⟨w, n, e⟩ := r
  refine ⟨hs, ⟨_, e⟩, ?_⟩
  rw [ite_eq_right (by unfold Ranks.aboutRight; rw [e]; exact nofun)]
  exact ⟨fun v x e' t => (by rw [e] at e'; cases e'; cases t; exact m), fun z => (by rcases z with ⟨_, _, _, e'⟩ | ⟨_, e'⟩ <;> rw [e] at e' <;> cases e')⟩
theorem Equals.equal_plainly (c : Equals.Choice) : (Equals.equal c).Plainly := fun {h s} r hs m => by
  obtain ⟨w, n, e⟩ := r
  exact ⟨hs, _, e, fun x t => by cases t; exact m⟩
end Ecrdt.One
