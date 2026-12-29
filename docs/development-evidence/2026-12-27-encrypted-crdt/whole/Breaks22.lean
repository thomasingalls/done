import Breaks21
/-! **For each law about places a way of placing that is plainly wrong**, and for the laws about kinds of data and about sealing as well. All ways of placing here are `ways` with one thing changed. -/
namespace Ecrdt.One

inductive PlaceLaw where | once | through | either | lands | own | whole | later | times
  deriving DecidableEq
def PlaceLaw.holds (o : Placing) : PlaceLaw → Prop
  | .once => ∀ p, ¬ o.before p p
  | .through => ∀ {p q r}, o.before p q → o.before q r → o.before p r
  | .either => ∀ {p q}, p ≠ q → o.before p q ∨ o.before q p
  | .lands => ∀ p i, o.before (o.child p false i) p ∧ o.before p (o.child p true i)
  | .own => ∀ {p q s t}, o.go p s = o.go q t → s.id = t.id
  | .whole => ∀ {p q}, ¬ o.Hangs p q → (∀ r, o.Hangs p r → o.before q r) ∨ ∀ r, o.Hangs p r → o.before r q
  | .later => ∀ p d i, o.before p (o.dated p d i)
  | .times => ∀ {l k d e} i j, d < e → (∀ a t n, a ++ [.timed t n] <+: l → e ≤ t → ¬ o.before (o.way k) (o.way (a ++ [.timed t n]))) → o.before (o.dated (o.way l) d i) (o.dated (o.way k) e j)
theorem placing_iff (o : Placing) : o.Lawful ↔ ∀ l : PlaceLaw, l.holds o :=
  ⟨fun L l => match l with
      | .once => L.once | .through => L.through | .either => L.either | .lands => L.lands | .own => L.own | .whole => L.whole | .later => L.later | .times => L.times,
    fun L => ⟨L .once, L .through, L .either, L .lands, L .own, L .whole, L .later, L .times⟩⟩
def AloneP (o : Placing) (l : PlaceLaw) : Prop := ¬ l.holds o ∧ ∀ k, k ≠ l → k.holds o
abbrev W := ways_lawful

/-! ## What they have in common -/

/-- With the same steps, on whichever side, the same hangs from the same. -/
theorem to_ways {o : Placing} (f : o.Place → ways.Place) (c : ∀ p b i, ∃ b', f (o.child p b i) = ways.child (f p) b' i) {p q : o.Place} (h : o.Hangs p q) : ways.Hangs (f p) (f q) := by
  induction h with
  | self => exact .self
  | child q b i _ ih => obtain ⟨b', e⟩ := c q b i; rw [e]; exact .child _ b' i ih
theorem of_ways {o : Placing} (f : ways.Place → o.Place) (c : ∀ p b i, ∃ b', f (ways.child p b i) = o.child (f p) b' i) {p q : ways.Place} (h : ways.Hangs p q) : o.Hangs (f p) (f q) := by
  induction h with
  | self => exact .self
  | child q b i _ ih => obtain ⟨b', e⟩ := c q b i; rw [e]; exact .child _ b' i ih
theorem hangs_same {B : ways.Place → ways.Place → Prop} {p q : ways.Place} : ({ ways with before := B } : Placing).Hangs p q ↔ ways.Hangs p q :=
  ⟨to_ways (o := { ways with before := B }) id fun _ b _ => ⟨b, rfl⟩, of_ways (o := { ways with before := B }) id fun _ b _ => ⟨b, rfl⟩⟩
theorem hangs_is {p r : ways.Place} (h : ways.Hangs p r) : ∃ s, r = (p.1, p.2 ++ s) := by
  induction h with
  | self => exact ⟨[], by rw [List.append_nil]⟩
  | child q b i _ ih => obtain ⟨s, rfl⟩ := ih; exact ⟨s ++ [(b, i)], by show (_, _ ++ _) = _; rw [List.append_assoc]⟩
theorem hangs_to (p : ways.Place) (s) : ways.Hangs p (p.1, p.2 ++ s) := by
  induction s using List.reverseRecOn_ with
  | nil => rw [List.append_nil]; exact .self
  | snoc s x ih => have := Placing.Hangs.child _ x.1 x.2 ih; rwa [show (p.1, p.2 ++ (s ++ [x])) = ways.child (p.1, p.2 ++ s) x.1 x.2 from by simp]
/-- What goes by time asks only for the last time on the way. -/
theorem rows_only (k : List Step) : ∃ k', ways.way k' = ((ways.way k).1, []) := by
  induction k using List.reverseRecOn_ with
  | nil => exact ⟨[], rfl⟩
  | snoc k s ih =>
    cases s with
    | hung b i => obtain ⟨k', e⟩ := ih; exact ⟨k', e.trans (by rw [way_more]; rfl)⟩
    | timed d i => exact ⟨k ++ [.timed d i], by rw [way_more]; rfl⟩
/-- So any other order keeps the last two laws that goes by the times as this one does. -/
theorem times_of {B : ways.Place → ways.Place → Prop} (up : ∀ p q, rowBefore p.1 q.1 → B p q) : PlaceLaw.later.holds { ways with before := B } ∧ PlaceLaw.times.holds { ways with before := B } := by
  have row : ∀ p d i, rowBefore p.1 (ways.dated p d i).1 := fun p d i => (W.later p d i).resolve_right fun ⟨_, x⟩ => by
    obtain ⟨h, s⟩ := p
    have := cut_after d (rowOf h); rename_i e
    have e : h = some (under (rowOf h) d, i) := e
    rw [← show rowOf h = under (rowOf h) d from congrArg rowOf e] at this; exact List.lt_irrefl _ this
  refine ⟨fun p d i => up _ _ (row p d i), fun {l k d e} i j lt seen => up _ _ ?_⟩
  obtain ⟨k', q⟩ := rows_only k
  have := W.times (l := l) (k := k') i j lt fun a t n pre le b => seen a t n pre le (up _ _ (by
    rw [q] at b
    rcases b with b | ⟨_, b⟩
    · exact b
    · exact absurd b (by rw [way_more]; exact List.lt_irrefl _)))
  rw [q] at this
  exact this.resolve_right fun ⟨_, b⟩ => List.lt_irrefl _ b

/-! ## One thing changed -/

/-- **Something stands before itself.** Whoever sorts by this never comes to an end. -/
theorem once_alone : AloneP { ways with before := fun p q => p = q ∨ ways.before p q } .once := by
  have ⟨x, y⟩ := times_of (B := fun p q => p = q ∨ ways.before p q) fun _ _ h => .inr (.inl h)
  refine ⟨fun l => l ways.root (.inl rfl), fun k ne => ?_⟩
  cases k
  · exact absurd rfl ne
  · exact fun a b => a.elim (fun e => e ▸ b) fun a => b.elim (fun e => .inr (e ▸ a)) fun b => .inr (W.through a b)
  · exact fun n => (W.either n).imp .inr .inr
  · exact fun p i => ⟨.inr (W.lands p i).1, .inr (W.lands p i).2⟩
  · exact fun h => W.own h
  · exact fun no => (W.whole fun h => no (hangs_same.mpr h)).imp (fun f r h => .inr (f r (hangs_same.mp h))) fun f r h => .inr (f r (hangs_same.mp h))
  · exact x
  · exact y
/-- What stands below the thing 1 is one lot, and what stands below the thing 3 another. -/
def lot (p : ways.Place) : Nat := match p.1, p.2.head? with | none, some h => if h = (true, ⟨1, 0⟩) then 1 else if h = (true, ⟨3, 0⟩) then 3 else 0 | _, _ => 0
def Turned (p q : ways.Place) : Prop := lot p = 1 ∧ lot q = 3 ∨ lot p = 3 ∧ lot q = 1
theorem Turned.symm {p q} (t : Turned p q) : Turned q p := t.elim (fun t => .inr ⟨t.2, t.1⟩) fun t => .inl ⟨t.2, t.1⟩
def round_ (p q : ways.Place) : Prop := Turned p q ∧ ways.before q p ∨ ¬ Turned p q ∧ ways.before p q
/-- **The first comes before the second, the second before the third, and the third before the first.** Three people typed at one place, and each device begins the line with another of them. -/
theorem through_alone : AloneP { ways with before := round_ } .through := by
  have row : ∀ (p q : ways.Place), q.1 ≠ none → ¬ Turned p q := fun p q n t => by
    have z : lot q = 0 := by obtain ⟨r, s⟩ := q; cases r with | none => exact absurd rfl n | some r => rfl
    rcases t with ⟨_, t⟩ | ⟨_, t⟩ <;> rw [z] at t <;> cases t
  have ⟨x, y⟩ := times_of (B := round_) fun p q h => .inr ⟨row p q (by intro e; rw [e] at h; cases hp : p.1 <;> rw [hp] at h <;> exact h), .inl h⟩
  have more : ∀ (p : ways.Place) s, p ≠ (none, []) → lot (p.1, p.2 ++ s) = lot p := fun p s n => by
    obtain ⟨r, l⟩ := p
    cases r with
    | some r => rfl
    | none => cases l with
      | nil => exact absurd rfl n
      | cons h t => rfl
  have ne1 : ∀ (p : ways.Place) x, ¬ Turned p (p.1, p.2 ++ [x]) := fun p x t => by
    by_cases e : p = (none, [])
    · subst e; rcases t with ⟨t, _⟩ | ⟨t, _⟩ <;> cases t
    · unfold Turned at t; rw [more p [x] e] at t; rcases t with ⟨t, u⟩ | ⟨t, u⟩ <;> rw [t] at u <;> cases u
  refine ⟨fun l => ?_, fun k ne => ?_⟩
  · let at_ (n : Name) : ways.Place := (none, [(true, ⟨n, 0⟩)])
    have b : ∀ n m : Nat, n < m → ways.before (at_ n) (at_ m) := fun n m h => .inr ⟨rfl, by show read _ ++ [0] < read _ ++ [0]; simp [read, step, at_, List.cons_lt_cons_iff]; exact h⟩
    have r := l (p := at_ 1) (q := at_ 2) (r := at_ 3) (.inr ⟨by unfold Turned; decide, b 1 2 (by decide)⟩) (.inr ⟨by unfold Turned; decide, b 2 3 (by decide)⟩)
    rcases r with ⟨_, r⟩ | ⟨t, _⟩
    · exact W.once _ (W.through r (b 1 3 (by decide)))
    · exact t (.inl ⟨rfl, rfl⟩)
  cases k
  · exact fun p h => h.elim (fun h => W.once _ h.2) fun h => W.once _ h.2
  · exact absurd rfl ne
  · intro p q n
    by_cases t : Turned p q
    · exact (W.either n).elim (fun b => .inr (.inl ⟨t.symm, b⟩)) fun b => .inl (.inl ⟨t, b⟩)
    · exact (W.either n).imp (fun b => .inr ⟨t, b⟩) fun b => .inr ⟨fun u => t u.symm, b⟩
  · exact fun p i => ⟨.inr ⟨fun t => ne1 p (false, i) t.symm, (W.lands p i).1⟩, .inr ⟨ne1 p (true, i), (W.lands p i).2⟩⟩
  · exact fun h => W.own h
  · intro p q no
    have no : ¬ ways.Hangs p q := fun h => no (hangs_same.mpr h)
    by_cases t : Turned p q
    · have all : ∀ r, ways.Hangs p r → Turned r q := fun r h => by
        obtain ⟨s, rfl⟩ := hangs_is h
        by_cases e : p = (none, [])
        · subst e; rcases t with ⟨t, _⟩ | ⟨t, _⟩ <;> cases t
        · unfold Turned; rw [more p s e]; exact t
      exact (W.whole no).symm.imp (fun f r h => .inl ⟨(all r (hangs_same.mp h)).symm, f r (hangs_same.mp h)⟩) fun f r h => .inl ⟨all r (hangs_same.mp h), f r (hangs_same.mp h)⟩
    · have all : ∀ r, ways.Hangs p r → ¬ Turned r q := fun r h u => by
        obtain ⟨s, rfl⟩ := hangs_is h
        by_cases e : p = (none, [])
        · subst e
          -- Whatever does not hang from the top goes by time, and is in neither lot.
          obtain ⟨r, l⟩ := q
          cases r with
          | none => exact no (hangs_to (none, []) l)
          | some r => rcases u with ⟨_, u⟩ | ⟨_, u⟩ <;> cases u
        · unfold Turned at u; rw [more p s e] at u; exact t u
      exact (W.whole no).imp (fun f r h => .inr ⟨fun u => all r (hangs_same.mp h) u.symm, f r (hangs_same.mp h)⟩) fun f r h => .inr ⟨all r (hangs_same.mp h), f r (hangs_same.mp h)⟩
  · exact x
  · exact y
/-- **Above lands below.** -/
def flip_ : Step → Step | .hung b i => .hung (!b) i | s => s
abbrev upside : Placing := { ways with child := fun p b i => ways.child p (!b) i }
theorem lands_alone : AloneP upside .lands := by
  have hs : ∀ {p q : ways.Place}, upside.Hangs p q ↔ ways.Hangs p q := ⟨to_ways (o := upside) id fun _ b _ => ⟨!b, rfl⟩, of_ways (o := upside) id fun _ b _ => ⟨!b, by show ways.child _ b _ = ways.child _ (!!b) _; rw [Bool.not_not]; rfl⟩⟩
  have go_ : ∀ p s, upside.go p s = ways.go p (flip_ s) := fun p s => by cases s <;> rfl
  have way_ : ∀ l, upside.way l = ways.way (l.map flip_) := fun l => by
    induction l using List.reverseRecOn_ with
    | nil => rfl
    | snoc l s ih => rw [way_more, List.map_append, List.map_singleton, way_more, ih, go_]
  refine ⟨fun l => W.once _ (W.through (l ways.root ⟨1, 0⟩).1 (W.lands ways.root ⟨1, 0⟩).2), fun k ne => ?_⟩
  cases k
  · exact W.once
  · exact fun a b => W.through a b
  · exact fun n => W.either n
  · exact absurd rfl ne
  · intro p q s t h
    rw [go_, go_] at h; have := W.own h
    cases s <;> cases t <;> exact this
  · exact fun no => (W.whole fun h => no (hs.mpr h)).imp (fun f r h => f r (hs.mp h)) fun f r h => f r (hs.mp h)
  · exact W.later
  · intro l k d e i j lt seen
    rw [way_, way_]
    refine W.times i j lt fun a t n pre le b => ?_
    obtain ⟨m, mp, e'⟩ := List.prefix_map_iff.mp pre
    obtain ⟨a', s, rfl⟩ : ∃ a' s, m = a' ++ [s] := ⟨m.dropLast, m.getLast (by rintro rfl; exact absurd e' (by simp)), (List.dropLast_concat_getLast _).symm⟩
    rw [List.map_append, List.map_singleton] at e'
    obtain ⟨rfl, e2⟩ := List.append_inj' e' rfl
    cases s with
    | hung => cases e2
    | timed u v => cases e2; exact seen a' t n mp le (by rw [way_, way_, List.map_append]; exact b)
/-- **Two entries with one time get one place.** Nobody can say which of them is first. -/
def nameless : Step → Step | .timed d _ => .timed d ⟨0, 0⟩ | s => s
abbrev oneMinute : Placing := { ways with dated := fun p d _ => ways.dated p d ⟨0, 0⟩ }
theorem own_alone : AloneP oneMinute .own := by
  have hs : ∀ {p q : ways.Place}, oneMinute.Hangs p q ↔ ways.Hangs p q := ⟨to_ways (o := oneMinute) id fun _ b _ => ⟨b, rfl⟩, of_ways (o := oneMinute) id fun _ b _ => ⟨b, rfl⟩⟩
  have go_ : ∀ p s, oneMinute.go p s = ways.go p (nameless s) := fun p s => by cases s <;> rfl
  have way_ : ∀ l, oneMinute.way l = ways.way (l.map nameless) := fun l => by
    induction l using List.reverseRecOn_ with
    | nil => rfl
    | snoc l s ih => rw [way_more, List.map_append, List.map_singleton, way_more, ih, go_]
  refine ⟨fun l => (nomatch congrArg Id.act (l (p := ways.root) (q := ways.root) (s := .timed 5 ⟨1, 0⟩) (t := .timed 5 ⟨2, 0⟩) rfl)), fun k ne => ?_⟩
  cases k
  · exact W.once
  · exact fun a b => W.through a b
  · exact fun n => W.either n
  · exact W.lands
  · exact absurd rfl ne
  · exact fun no => (W.whole fun h => no (hs.mpr h)).imp (fun f r h => f r (hs.mp h)) fun f r h => f r (hs.mp h)
  · exact fun p d _ => W.later p d _
  · intro l k d e i j lt seen
    rw [way_, way_]
    refine W.times _ _ lt fun a t n pre le b => ?_
    obtain ⟨m, mp, e'⟩ := List.prefix_map_iff.mp pre
    obtain ⟨a', s, rfl⟩ : ∃ a' s, m = a' ++ [s] := ⟨m.dropLast, m.getLast (by rintro rfl; exact absurd e' (by simp)), (List.dropLast_concat_getLast _).symm⟩
    rw [List.map_append, List.map_singleton] at e'
    obtain ⟨rfl, e2⟩ := List.append_inj' e' rfl
    cases s with
    | hung => cases e2
    | timed u v => cases e2; exact seen a' t v mp le (by rw [way_, way_, List.map_append]; exact b)
/-- How far below the middle something stands, counted in steps. -/
def deep (l : List Hung) : Int := (l.map fun x => if x.1 then 1 else -1).sum
def firstName (x : ways.Place) : Nat := match x.2 with | h :: _ => h.2.act | [] => 0
def byDepth (p q : ways.Place) : Prop := rowBefore p.1 q.1 ∨ p.1 = q.1 ∧ (deep p.2 < deep q.2 ∨ deep p.2 = deep q.2 ∧ byHand p.2 q.2)
/-- **Two words typed at one place come out mixed.** Every letter gets a number next to that of its neighbour. Alice types "ab" where Bob types "cd", and it reads "acbd". This is how numbers between numbers go wrong. -/
theorem whole_alone : AloneP { ways with before := byDepth } .whole := by
  have ⟨x, y⟩ := times_of (B := byDepth) fun _ _ h => .inl h
  have one : ∀ (l : List Hung) b i, deep (l ++ [(b, i)]) = deep l + if b then 1 else -1 := fun l b i => by simp [deep, List.map_append]
  have hand : ∀ {a b c : List Hung}, byHand a b → byHand b c → byHand a c := fun x y => List.lt_trans x y
  refine ⟨fun l => ?_, fun k ne => ?_⟩
  · -- `p` is Alice's first letter, and `q` is Bob's.
    let p : ways.Place := (none, [(true, ⟨1, 0⟩)]); let q : ways.Place := (none, [(true, ⟨2, 0⟩)]); let r : ways.Place := (none, [(true, ⟨1, 0⟩), (true, ⟨3, 0⟩)])
    have hr : ({ ways with before := byDepth } : Placing).Hangs p r := hangs_same.mpr (.child p true ⟨3, 0⟩ .self)
    have no : ¬ ({ ways with before := byDepth } : Placing).Hangs p q := fun h => by obtain ⟨s, e⟩ := hangs_is (hangs_same.mp h); exact absurd (show (2 : Nat) = 1 from congrArg firstName e) (by decide)
    rcases l no with f | f
    · rcases f p .self with b | ⟨_, b | ⟨_, b⟩⟩
      · exact b
      · exact absurd b (by decide)
      · exact absurd b (by unfold byHand; decide)
    · rcases f r hr with b | ⟨_, b | ⟨b, _⟩⟩
      · exact b
      · exact absurd b (by decide)
      · exact absurd b (by decide)
  cases k
  · exact fun p h => h.elim (row_once _) fun h => h.2.elim (Int.lt_irrefl _) fun h => List.lt_irrefl _ h.2
  · intro p q r a b
    rcases a with a | ⟨a, a'⟩ <;> rcases b with b | ⟨b, b'⟩
    · exact .inl (row_through a b)
    · exact .inl (b ▸ a)
    · exact .inl (a ▸ b)
    · refine .inr ⟨a.trans b, ?_⟩
      rcases a' with a' | ⟨a', u⟩ <;> rcases b' with b' | ⟨b', v⟩
      · exact .inl (Int.lt_trans a' b')
      · exact .inl (b' ▸ a')
      · exact .inl (a' ▸ b')
      · exact .inr ⟨a'.trans b', hand u v⟩
  · intro p q ne
    by_cases e : p.1 = q.1
    · rcases Int.lt_trichotomy (deep p.2) (deep q.2) with h | h | h
      · exact .inl (.inr ⟨e, .inl h⟩)
      · exact (hand_either (p := p.2) (q := q.2) fun h => ne (Prod.ext e h)).imp (fun u => .inr ⟨e, .inr ⟨h, u⟩⟩) fun u => .inr ⟨e.symm, .inr ⟨h.symm, u⟩⟩
      · exact .inr (.inr ⟨e.symm, .inl h⟩)
    · exact (row_either e).imp .inl .inl
  · exact fun p i => ⟨.inr ⟨rfl, .inl (by show deep (p.2 ++ [(false, i)]) < _; rw [one]; simp; omega)⟩, .inr ⟨rfl, .inl (by show _ < deep (p.2 ++ [(true, i)]); rw [one]; simp; omega)⟩⟩
  · exact fun h => W.own h
  · exact absurd rfl ne
  · exact x
  · exact y
/-- **It goes by the time that is stated, and by nothing else.** Bob's clock is slow, and his answer stands above the question. -/
abbrev byClock : Placing := { ways with dated := fun _ d i => (some ([d], i), []) }
theorem later_alone : AloneP byClock .later := by
  have hs : ∀ {p q : ways.Place}, byClock.Hangs p q ↔ ways.Hangs p q := ⟨to_ways (o := byClock) id fun _ b _ => ⟨b, rfl⟩, of_ways (o := byClock) id fun _ b _ => ⟨b, rfl⟩⟩
  refine ⟨fun l => ?_, fun k ne => ?_⟩
  · rcases l (some ([5], ⟨1, 0⟩), []) 1 ⟨2, 0⟩ with (b | ⟨b, _⟩) | ⟨b, _⟩
    · exact absurd b (by decide)
    · cases b
    · cases b
  cases k
  · exact W.once
  · exact fun a b => W.through a b
  · exact fun n => W.either n
  · exact W.lands
  · intro p q s t h
    cases s <;> cases t <;> simp only [Placing.go, Prod.mk.injEq] at h
    · have := (List.append_inj' h.2 rfl).2; simp only [List.cons.injEq, Prod.mk.injEq, and_true] at this; exact this.2
    · exact absurd h.2 (by simp)
    · exact absurd h.2.symm (by simp)
    · simp only [Option.some.injEq, Prod.mk.injEq, and_true] at h; exact h.2
  · exact fun no => (W.whole fun h => no (hs.mpr h)).imp (fun f r h => f r (hs.mp h)) fun f r h => f r (hs.mp h)
  · exact absurd rfl ne
  · exact fun i j lt _ => .inl (.inl (List.cons_lt_cons_iff.mpr (.inl lt)))
/-- **It goes by what its author had seen, and between two by the name.** The minutes of a year stand in no order that anybody could follow. -/
abbrev noClock : Placing := { ways with dated := fun p _ i => (some (rowOf p.1 ++ [0], i), []) }
theorem times_alone : AloneP noClock .times := by
  have hs : ∀ {p q : ways.Place}, noClock.Hangs p q ↔ ways.Hangs p q := ⟨to_ways (o := noClock) id fun _ b _ => ⟨b, rfl⟩, of_ways (o := noClock) id fun _ b _ => ⟨b, rfl⟩⟩
  refine ⟨fun l => ?_, fun k ne => ?_⟩
  · rcases l (l := []) (k := []) (d := 1) (e := 2) ⟨2, 0⟩ ⟨1, 0⟩ (by decide) (fun a t n pre => absurd (List.prefix_nil.mp pre) (by simp)) with (b | ⟨_, b⟩) | ⟨b, _⟩
    · exact absurd b (List.lt_irrefl _)
    · rcases b with b | ⟨b, _⟩
      · exact absurd b (by decide)
      · cases b
    · cases b
  cases k
  · exact W.once
  · exact fun a b => W.through a b
  · exact fun n => W.either n
  · exact W.lands
  · intro p q s t h
    cases s <;> cases t <;> simp only [Placing.go, Prod.mk.injEq] at h
    · have := (List.append_inj' h.2 rfl).2; simp only [List.cons.injEq, Prod.mk.injEq, and_true] at this; exact this.2
    · exact absurd h.2 (by simp)
    · exact absurd h.2.symm (by simp)
    · simp only [Option.some.injEq, Prod.mk.injEq, and_true] at h; exact h.2
  · exact fun no => (W.whole fun h => no (hs.mpr h)).imp (fun f r h => f r (hs.mp h)) fun f r h => f r (hs.mp h)
  · intro p d i
    obtain ⟨h, s⟩ := p
    cases h with
    | none => exact .inl trivial
    | some r => exact .inl (.inl (by show r.1 < r.1 ++ [0]; simpa using List.append_left_lt (l₁ := r.1) (l₂ := []) (l₃ := [0]) (List.nil_lt_cons _ _)))
  · exact absurd rfl ne

/-! ### Of two places one comes first

    This law says little of its own. **Whatever keeps `whole` keeps it as well, unless something hangs from what hangs from it.** Then of two places at least one does not hang from the other, and stands before or after all that
    does. So a way of placing that leaves two things unordered breaks both. -/

theorem either_follows {o : Placing} (whole : PlaceLaw.whole.holds o) (tree : ∀ p q, o.Hangs p q → o.Hangs q p → p = q) : PlaceLaw.either.holds o := by
  intro p q ne
  by_cases h : o.Hangs p q
  · have no : ¬ o.Hangs q p := fun k => ne (tree p q h k)
    exact (whole no).elim (fun f => .inl (f q .self)) fun f => .inr (f q .self)
  · exact (whole h).elim (fun f => .inr (f p .self)) fun f => .inl (f p .self)
/-- On which side of what something was typed, and not by whom. -/
def sides (l : List Hung) : List Int := l.map (fun x => if x.1 then 1 else -1) ++ [0]
def bySide (p q : ways.Place) : Prop := rowBefore p.1 q.1 ∨ p.1 = q.1 ∧ sides p.2 < sides q.2
/-- **Two letters typed at one place at the same time are left in no order**, so each device shows them as they came. -/
theorem either_broken : ∀ k : PlaceLaw, k.holds { ways with before := bySide } ↔ k ≠ .either ∧ k ≠ .whole := by
  have ⟨x, y⟩ := times_of (B := bySide) fun _ _ h => .inl h
  let a : ways.Place := (none, [(true, ⟨1, 0⟩)]); let b : ways.Place := (none, [(true, ⟨2, 0⟩)])
  have no : ¬ bySide a b ∧ ¬ bySide b a := ⟨fun h => h.elim id fun h => List.lt_irrefl _ h.2, fun h => h.elim id fun h => List.lt_irrefl _ h.2⟩
  have ei : ¬ PlaceLaw.either.holds { ways with before := bySide } := fun l => (l (p := a) (q := b) (by decide)).elim no.1 no.2
  intro k
  cases k
  · exact ⟨fun _ => ⟨nofun, nofun⟩, fun _ p h => h.elim (row_once _) fun h => List.lt_irrefl _ h.2⟩
  · refine ⟨fun _ => ⟨nofun, nofun⟩, fun _ p q r a b => ?_⟩
    rcases a with a | ⟨a, a'⟩ <;> rcases b with b | ⟨b, b'⟩
    · exact .inl (row_through a b)
    · exact .inl (b ▸ a)
    · exact .inl (a ▸ b)
    · exact .inr ⟨a.trans b, List.lt_trans a' b'⟩
  · exact ⟨fun h => (ei h).elim, fun h => absurd rfl h.1⟩
  · refine ⟨fun _ => ⟨nofun, nofun⟩, fun _ p i => ⟨.inr ⟨rfl, ?_⟩, .inr ⟨rfl, ?_⟩⟩⟩
    · show List.map _ (p.2 ++ [(false, i)]) ++ [0] < _; unfold sides; rw [List.map_append, List.append_assoc]; exact List.append_left_lt (List.cons_lt_cons_iff.mpr (.inl (show (-1 : Int) < 0 by decide)))
    · show _ < List.map _ (p.2 ++ [(true, i)]) ++ [0]; unfold sides; rw [List.map_append, List.append_assoc]; exact List.append_left_lt (List.cons_lt_cons_iff.mpr (.inl (show (0 : Int) < 1 by decide)))
  · exact ⟨fun _ => ⟨nofun, nofun⟩, fun _ => fun h => W.own h⟩
  · refine ⟨fun h => (ei (either_follows h fun p q x y => ?_)).elim, fun h => absurd rfl h.2⟩
    obtain ⟨s, rfl⟩ := hangs_is (hangs_same.mp x); obtain ⟨t, e⟩ := hangs_is (hangs_same.mp y)
    have := congrArg (List.length ·.2) e
    cases s with
    | nil => rw [List.append_nil]
    | cons => simp at this
  · exact ⟨fun _ => ⟨nofun, nofun⟩, fun _ => x⟩
  · exact ⟨fun _ => ⟨nofun, nofun⟩, fun _ => y⟩

/-! ## Kinds of data -/

/-- **A total that does not say that it needs the amounts.** Whoever may not see them gets a wrong total, and nothing tells them so. -/
def silentTotal : Kind := { ledger with needs := [], view := fun l => .number (l.map fun t => (t.says 0).amount).sum true }
theorem honest_alone : (∀ l m t, l.Sublist m → t ∈ l → silentTotal.drops l t = true → silentTotal.view (m.filter fun u => u.id ≠ t.id) = silentTotal.view m) ∧ ¬ silentTotal.Lawful := by
  refine ⟨(fun _ _ _ _ _ h => by cases h), fun L => ?_⟩
  let t : Shown := { id := ⟨1, 0⟩, maker := 0, kind := 0, slot := .loose, label := none, line := 0, over := [], about := [], day := none, says := fun _ => .says 5, inside := .number 0 true }
  have := L.honest [t] fun _ _ => .says 0
  cases this
/-- **A total that lets go of amounts that it has counted.** Once they are settled the total falls. -/
def leakyTotal : Kind := { ledger with drops := fun _ _ => true }
theorem forgets_alone : (∀ l (blind : Shown → Nat → Words), leakyTotal.view (l.map fun t => { t with says := fun n => if n ∈ leakyTotal.needs then t.says n else blind t n }) = leakyTotal.view l) ∧ ¬ leakyTotal.Lawful := by
  refine ⟨ledger_lawful.honest, fun L => ?_⟩
  let t : Shown := { id := ⟨1, 0⟩, maker := 0, kind := 0, slot := .loose, label := none, line := 0, over := [], about := [], day := none, says := fun _ => .says 5, inside := .number 0 true }
  have := L.forgets [t] [t] t (List.Sublist.refl _) (.head _) rfl
  cases this

/-! ## Sealing -/

/-- **One key for ever.** Whoever was let in once can open all that comes, also after they were put out. -/
def oneKey : Sealing := ⟨Unit, fun _ _ _ => (), fun _ _ _ => True, fun _ _ => False⟩
theorem shut_alone {a : Deciding} (some_ : ∃ h p n, Endings a h p n ∧ ¬ Endings a [] p n) : (∀ h k me w p, Same h k → a.sealsTo h me w p → Reach oneKey.wraps (oneKey.given k w) (oneKey.key h me p)) ∧ ¬ oneKey.Lawful a := by
  refine ⟨fun _ _ _ _ _ _ _ => .own _ trivial, fun L => ?_⟩
  -- Bob is put out, and heard nothing of it.
  obtain ⟨h, p, n, yes, no⟩ := some_
  exact L.shut (fun k w => k = [] ∧ w = 5) h 0 p (fun k w ⟨e, _⟩ all => no (by subst e; exact (all n).mp yes)) (.own _ ⟨[], 5, ⟨rfl, rfl⟩, trivial⟩)
/-- There is such a word wherever managers stand in ranks: Alice leaves. -/
theorem ranks_end (g : Grouping) : ∃ h p n, Endings (ranks g) h p n ∧ ¬ Endings (ranks g) [] p n := by
  let s : Record := { name := 1, who := 0, body := .says (.leave none false) }
  exact ⟨[.record s], 1, 1, ⟨s, _, ⟨⟨.head _, rfl⟩, ⟨_, rfl⟩, by rw [ite_eq_right (by decide)]; intro v x e t; cases e; cases t⟩, .inl rfl, rfl, rfl, rfl, fun _ => ⟨.read, .inl rfl⟩⟩, fun ⟨_, _, c, _⟩ => nomatch c.1.1⟩
/-- **What a stranger signs ends nothing**, so nobody has to wait for it. Mallory, whom nobody ever let in, says "I leave". -/
theorem stranger_ends_nothing (g : Grouping) : ∀ p n, ¬ Endings (ranks g) [.record { name := 1, who := 5, body := .says (.leave none false) }] p n := by
  rintro p n ⟨s, w, c, nr, _, b, _, had⟩
  have : s = { name := 1, who := 5, body := .says (.leave none false) } := by have := c.1.1; simpa using this
  subst this; cases b
  obtain ⟨x, h | ⟨k, _, r, st, _⟩⟩ := had rfl
  · cases h
  · have i := st.1.here.1.1
    unfold asHeard at i; rw [List.mem_filter] at i
    cases List.mem_singleton.mp i.1; have := i.2; revert this; decide
/-- **A key that nobody has.** Nothing ever leaks, and nobody can read anything. -/
def noKey : Sealing := ⟨Unit, fun _ _ _ => (), fun _ _ _ => False, fun _ _ => False⟩
theorem opens_alone {a : Deciding} (law : a.Lawful) (b : Begins a) : (∀ (group : List Fact → Who → Prop) h me p, (∀ k w, group k w → ¬ ∀ n, Endings a h p n ↔ Endings a k p n) → ¬ Reach noKey.wraps (fun x => ∃ k w, group k w ∧ noKey.given k w x) (noKey.key h me p)) ∧ ¬ noKey.Lawful a := by
  have none_ : ∀ {has : Unit → Prop} {x}, (∀ x, ¬ has x) → ¬ Reach noKey.wraps has x := fun no r => by cases r with | own _ h => exact no _ h | through _ _ _ w => exact w
  exact ⟨fun _ _ _ _ _ => none_ fun _ ⟨_, _, _, h⟩ => h, fun L => none_ (fun _ => id) (L.opens [] [] 1 0 1 (fun _ => .rfl) (law.readers.2 (b.now (fun _ _ x => absurd x.1 List.not_mem_nil) 1 .read) fun _ x => absurd x.1 List.not_mem_nil))⟩
end Ecrdt.One
