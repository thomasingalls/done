import Words
/-! What it is for an act to count, written without saying how a library finds out.
    `Good` and `Bad` are the two definite answers. Anything else is "not known yet". -/
namespace Ecrdt

def Said (h : List Fact) (e : Edit) : Prop := Fact.said e ∈ h
def Ruled (h : List Fact) (r : Rule) : Prop := Fact.rule r ∈ h
def Known (h : List Fact) (n : Name) : Prop := ∃ x, Said h x ∧ x.name = n

def Acted (h : List Fact) (e : Edit) : Prop := Said h e ∨ ∃ c, Fact.draft e c ∈ h
/-- Assumption, not a result: a name stands for one act, drafts included. -/
def OneName (h : List Fact) : Prop := ∀ a b, Acted h a → Acted h b → a.name = b.name → a = b
theorem OneName.said {h : List Fact} (one : OneName h) {a b : Edit} (x : Said h a) (y : Said h b) : a.name = b.name → a = b :=
  one a b (.inl x) (.inl y)
/-- The kinds of fact that are for every member. Content, drafts and damage are not. -/
def shared : Fact → Bool | .said _ | .rule _ | .newer _ => true | _ => false
/-- Assumption, not a result: nobody has found two contents for one lock. `SECRET_8` needs the opposite on paper,
    that every content has some randomness which would fit. Real locks can give only one of the two for certain. -/
def OneOpening (h : List Fact) : Prop := ∀ n c s c' s', Fact.content n c s ∈ h → Fact.content n c' s' ∈ h →
  (c : Int) + s = c' + s' → c = c'

/-- The act is about this document and refers only backwards. -/
structure WellMade (e : Edit) : Prop where
  here : e.doc = home
  backwards : ∀ n ∈ e.names, n < e.name
  claim : ∀ m, e.undoes = some m → e.hides = [m]
  /-- In this small world only the founder can erase for good. -/
  erasing : e.erases ≠ [] → e.author = founder

/-- It covers only its own part, and undoes only its author's own work. An act may rest on an item in another part,
    as a comment does. It then shows in its own part and changes nothing there. -/
def Straight (h : List Fact) (e : Edit) : Prop := ∀ x, Said h x →
  (x.name ∈ e.covers → x.part = e.part) ∧ (e.undoes = some x.name → x.author = e.author)

def About (r : Rule) (w : Who) (p : Part) (k : Kind) : Prop :=
  r.by_ = founder ∧ r.doc = home ∧ r.who = w ∧ r.part = p ∧ r.kind = k

/-- What an act says of itself: its name, and the permission it was made under. -/
abbrev Cited := Option (Name × Nat)
def Edit.cited (e : Edit) : Cited := some (e.name, e.under)
/-- A permission covers what was made under it, and what it lists. Asked about no act in particular, it says what may be done from now on. -/
def Covers (r : Rule) (n : Cited) : Prop := ∀ c, n = some c → r.turn = c.2 ∨ c.1 ∈ r.known
/-- The founder needs no permission. Anyone else has one on record that covers this. -/
def Granted (h : List Fact) (w : Who) (p : Part) (k : Kind) (n : Cited) : Prop :=
  w = founder ∨ ∃ r, Ruled h r ∧ About r w p k ∧ r.allow = true ∧ Covers r n
/-- Such a permission survives: every refusal at least as recent still honours this act. With no act named, none may be left. -/
def Allowed (h : List Fact) (w : Who) (p : Part) (k : Kind) (n : Cited) : Prop :=
  w = founder ∨ ∃ r, Ruled h r ∧ About r w p k ∧ r.allow = true ∧ Covers r n ∧
    ∀ d, Ruled h d → About d w p k → d.allow = false → r.turn ≤ d.turn → ∃ c, n = some c ∧ c.1 ∈ d.known
/-- Somebody entitled to has refused this person's work here, and did not list this act. -/
def Barred (h : List Fact) (w : Who) (p : Part) (k : Kind) (n : Cited) : Prop :=
  ∃ d, Ruled h d ∧ About d w p k ∧ d.allow = false ∧ ∀ c, n = some c → c.1 ∉ d.known
def MayWrite (h : List Fact) (e : Edit) : Prop := Allowed h e.author e.part .write e.cited
def Member (h : List Fact) (w : Who) : Prop := w = founder ∨ ∃ p k, Allowed h w p k none

inductive Good (h : List Fact) : Edit → Prop where
  | mk (e : Edit) (made : WellMade e) (straight : Straight h e) (may : MayWrite h e) (covered : ∀ n ∈ e.covers, Known h n)
      (found : Name → Edit) (here : ∀ n ∈ e.needs, Said h (found n) ∧ (found n).name = n)
      (rest : ∀ n ∈ e.needs, Good h (found n)) : Good h e
/-- A refusal always has grounds. Missing evidence is not one of them, and neither is the fate of what an act covers. -/
inductive Bad (h : List Fact) : Edit → Prop where
  | unmade (e : Edit) (fault : ¬ WellMade e) : Bad h e
  | crosses (e : Edit) (fault : ¬ Straight h e) : Bad h e
  | denied (e : Edit) (bar : Barred h e.author e.part .write e.cited) (now : ¬ MayWrite h e) : Bad h e
  | rests (e x : Edit) (need : x.name ∈ e.needs) (said : Said h x) (bad : Bad h x)
      (only : ∀ y, Said h y → y.name = x.name → ¬ Good h y) : Bad h e

/-- `e` rests on the act named `n`, directly or through others. What an act covers is not something it rests on. -/
inductive Rests (h : List Fact) : Edit → Name → Prop where
  | here (e : Edit) (n : Name) (need : n ∈ e.needs) : Rests h e n
  | there (e x : Edit) (n : Name) (need : x.name ∈ e.needs) (said : Said h x) (more : Rests h x n) : Rests h e n
/-- `e` and everything it rests on. -/
def Under (h : List Fact) (e y : Edit) : Prop := y = e ∨ (Rests h e y.name ∧ Said h y)
/-- `n` is named somewhere in `e` or in what it rests on. -/
def Mentions (h : List Fact) (e : Edit) (n : Name) : Prop := ∃ y, Under h e y ∧ n ∈ y.names

theorem Good.build {h : List Fact} {e : Edit} (made : WellMade e) (straight : Straight h e) (may : MayWrite h e)
    (covered : ∀ n ∈ e.covers, Known h n) (rest : ∀ n ∈ e.needs, ∃ x, Said h x ∧ x.name = n ∧ Good h x) : Good h e := by
  classical
  let found (n : Name) : Edit := if q : ∃ x, Said h x ∧ x.name = n ∧ Good h x then q.choose else e
  have ok : ∀ n ∈ e.needs, Said h (found n) ∧ (found n).name = n ∧ Good h (found n) := by
    intro n hn
    have q := rest n hn
    have : found n = q.choose := dite_eq_left q
    rw [this]; exact q.choose_spec
  exact .mk e made straight may covered found (fun n hn => ⟨(ok n hn).1, (ok n hn).2.1⟩) (fun n hn => (ok n hn).2.2)
theorem Good.wellMade {h : List Fact} {e : Edit} (g : Good h e) : WellMade e := by cases g; assumption
theorem Good.isStraight {h : List Fact} {e : Edit} (g : Good h e) : Straight h e := by cases g; assumption
theorem Good.isMay {h : List Fact} {e : Edit} (g : Good h e) : MayWrite h e := by cases g; assumption
theorem Good.isCovered {h : List Fact} {e : Edit} (g : Good h e) : ∀ n ∈ e.covers, Known h n := by cases g; assumption
theorem Good.isMet {h : List Fact} {e : Edit} (g : Good h e) : ∀ n ∈ e.needs, ∃ x, Said h x ∧ x.name = n ∧ Good h x := by
  cases g with | mk _ _ _ _ _ found here rest => exact fun n hn => ⟨found n, (here n hn).1, (here n hn).2, rest n hn⟩

/-- Nobody who was once allowed loses that without a refusal on record. -/
theorem allowed_or_barred {h : List Fact} {w p k n} (g : Granted h w p k n) (no : ¬ Barred h w p k n) : Allowed h w p k n := by
  refine g.imp id fun ⟨r, hr, ab, al, cv⟩ => ⟨r, hr, ab, al, cv, fun d hd abd ald _ => ?_⟩
  apply Classical.byContradiction
  intro c; exact no ⟨d, hd, abd, ald, fun m hm inn => c ⟨m, hm, inn⟩⟩
/-- The two definite answers exclude each other. -/
theorem not_both {h : List Fact} : ∀ {e}, Bad h e → ¬ Good h e := by
  intro e b g
  cases b with
  | unmade _ f => exact f g.wellMade
  | crosses _ f => exact f g.isStraight
  | denied _ _ f => exact f g.isMay
  | rests _ x need said bad only =>
    obtain ⟨y, sy, ny, gy⟩ := g.isMet _ need
    exact only y sy ny gy

theorem undone_covered {y x : Edit} (wm : WellMade y) (u : y.undoes = some x.name) : x.name ∈ y.covers := by
  unfold Edit.covers; rw [wm.claim _ u]; simp
theorem covers_names {e : Edit} {n : Name} (m : n ∈ e.covers) : n ∈ e.names := List.mem_append.mpr (.inr m)
theorem needs_names {e : Edit} {n : Name} (m : n ∈ e.needs) : n ∈ e.names := List.mem_append.mpr (.inl m)

theorem straight_same {h k : List Fact} {y : Edit} (wm : WellMade y)
    (acts : ∀ x, x.name ∈ y.names → (Said h x ↔ Said k x)) : Straight h y ↔ Straight k y := by
  have need : ∀ x : Edit, (x.name ∈ y.covers ∨ y.undoes = some x.name) → x.name ∈ y.names :=
    fun x hx => covers_names (hx.elim id (undone_covered wm))
  constructor
  · intro s x sx
    exact ⟨fun t => (s x ((acts x (need x (.inl t))).mpr sx)).1 t, fun t => (s x ((acts x (need x (.inr t))).mpr sx)).2 t⟩
  · intro s x sx
    exact ⟨fun t => (s x ((acts x (need x (.inl t))).mp sx)).1 t, fun t => (s x ((acts x (need x (.inr t))).mp sx)).2 t⟩
theorem covered_same {h k : List Fact} {y : Edit} (acts : ∀ x, x.name ∈ y.names → (Said h x ↔ Said k x)) :
    (∀ n ∈ y.covers, Known h n) ↔ ∀ n ∈ y.covers, Known k n := by
  refine forall_congr' fun n => forall_congr' fun m => exists_congr fun x => ?_
  constructor
  · rintro ⟨s, e⟩; exact ⟨(acts x (e ▸ covers_names m)).mp s, e⟩
  · rintro ⟨s, e⟩; exact ⟨(acts x (e ▸ covers_names m)).mpr s, e⟩

/-- Two histories accept the same acts when they agree on the acts those name and on the permissions those used.
    `P` picks out the acts in question. -/
theorem local_good {h k : List Fact} (P : Edit → Prop)
    (acts : ∀ y, P y → ∀ x, x.name ∈ y.names → (Said h x ↔ Said k x))
    (closed : ∀ y, P y → ∀ x, x.name ∈ y.needs → Said h x → P x)
    (rights : ∀ y, P y → (MayWrite h y ↔ MayWrite k y)) : ∀ y, P y → (Good h y ↔ Good k y) := by
  have main : ∀ m y, y.name < m → P y → (Good h y ↔ Good k y) := by
    intro m
    induction m with
    | zero => intro y lt; exact absurd lt (Nat.not_lt_zero _)
    | succ m ih =>
      intro y lt py
      by_cases wm : WellMade y
      · have straight := straight_same wm (acts y py)
        have covered := covered_same (acts y py)
        have below : ∀ x : Edit, x.name ∈ y.needs → x.name < m := fun x hx =>
          Nat.lt_of_lt_of_le (wm.backwards _ (needs_names hx)) (Nat.le_of_lt_succ lt)
        constructor
        · intro g
          refine .build wm (straight.mp g.isStraight) ((rights y py).mp g.isMay) (covered.mp g.isCovered) fun n hn => ?_
          obtain ⟨x, sx, nx, gx⟩ := g.isMet n hn
          subst nx
          exact ⟨x, (acts y py x (needs_names hn)).mp sx, rfl, (ih x (below x hn) (closed y py x hn sx)).mp gx⟩
        · intro g
          refine .build wm (straight.mpr g.isStraight) ((rights y py).mpr g.isMay) (covered.mpr g.isCovered) fun n hn => ?_
          obtain ⟨x, sx, nx, gx⟩ := g.isMet n hn
          subst nx
          have sx' := (acts y py x (needs_names hn)).mpr sx
          exact ⟨x, sx', rfl, (ih x (below x hn) (closed y py x hn sx')).mpr gx⟩
      · exact ⟨fun g => absurd g.wellMade wm, fun g => absurd g.wellMade wm⟩
  exact fun y => main (y.name + 1) y (Nat.lt_succ_self _)
/-- The same for both answers, when the refusals on record agree as well. -/
theorem local_answer {h k : List Fact} (P : Edit → Prop)
    (acts : ∀ y, P y → ∀ x, x.name ∈ y.names → (Said h x ↔ Said k x))
    (closed : ∀ y, P y → ∀ x, x.name ∈ y.needs → Said h x → P x)
    (bars : ∀ y, P y → (Barred h y.author y.part .write y.cited ↔ Barred k y.author y.part .write y.cited))
    (rights : ∀ y, P y → (MayWrite h y ↔ MayWrite k y)) :
    ∀ y, P y → (Good h y ↔ Good k y) ∧ (Bad h y ↔ Bad k y) := by
  have good := local_good P acts closed rights
  have main : ∀ m y, y.name < m → P y → (Bad h y ↔ Bad k y) := by
    intro m
    induction m with
    | zero => intro y lt; exact absurd lt (Nat.not_lt_zero _)
    | succ m ih =>
      intro y lt py
      by_cases wm : WellMade y
      · have straight := straight_same wm (acts y py)
        have below : ∀ x : Edit, x.name ∈ y.needs → x.name < m := fun x hx =>
          Nat.lt_of_lt_of_le (wm.backwards _ (needs_names hx)) (Nat.le_of_lt_succ lt)
        constructor
        · intro b
          cases b with
          | unmade _ f => exact .unmade y f
          | crosses _ f => exact .crosses y (fun s => f (straight.mpr s))
          | denied _ o f => exact .denied y ((bars y py).mp o) (fun a => f ((rights y py).mpr a))
          | rests _ x need said bad only =>
            refine .rests y x need ((acts y py x (needs_names need)).mp said) ((ih x (below x need) (closed y py x need said)).mp bad) ?_
            intro z sz nz gz
            have hz : z.name ∈ y.needs := nz ▸ need
            have sz' := (acts y py z (needs_names hz)).mpr sz
            exact only z sz' nz ((good z (closed y py z hz sz')).mpr gz)
        · intro b
          cases b with
          | unmade _ f => exact .unmade y f
          | crosses _ f => exact .crosses y (fun s => f (straight.mp s))
          | denied _ o f => exact .denied y ((bars y py).mpr o) (fun a => f ((rights y py).mp a))
          | rests _ x need said bad only =>
            have said' := (acts y py x (needs_names need)).mpr said
            refine .rests y x need said' ((ih x (below x need) (closed y py x need said')).mpr bad) ?_
            intro z sz nz gz
            have hz : z.name ∈ y.needs := nz ▸ need
            exact only z ((acts y py z (needs_names hz)).mp sz) nz ((good z (closed y py z hz sz)).mp gz)
      · exact ⟨fun _ => .unmade y wm, fun _ => .unmade y wm⟩
  exact fun y py => ⟨good y py, main (y.name + 1) y (Nat.lt_succ_self _) py⟩

theorem Rests.trans {h : List Fact} {e y : Edit} {n : Name} (r : Rests h e y.name) (s : Said h y) (m : n ∈ y.needs) : Rests h e n := by
  generalize hk : y.name = k at r
  induction r with
  | here e k need => subst hk; exact .there e y n need s (.here y n m)
  | there e x k need said more ih => exact .there e x n need said (ih hk)
theorem under_closed {h : List Fact} {e y x : Edit} (u : Under h e y) (m : x.name ∈ y.needs) (s : Said h x) : Under h e x := by
  rcases u with rfl | ⟨r, sy⟩
  · exact .inr ⟨.here _ _ m, s⟩
  · exact .inr ⟨Rests.trans r sy m, s⟩
end Ecrdt
