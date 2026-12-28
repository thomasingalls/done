import Words
/-! What it is for an act to count, written without saying how a library finds out.
    `Good` and `Bad` are the two definite answers. Anything else is "not known yet". -/
namespace Ecrdt

/-- An act, a rule and an unreadable record are here only if they were made for this document. One made for another is damage, whoever brings it. -/
def Said (h : List Fact) (e : Edit) : Prop := Fact.said e ∈ h ∧ e.doc = home
def Ruled (h : List Fact) (r : Rule) : Prop := Fact.rule r ∈ h ∧ r.doc = home
def Newer (h : List Fact) (e : Edit) : Prop := Fact.newer e ∈ h ∧ e.doc = home
def Known (h : List Fact) (n : Name) : Prop := ∃ x, Said h x ∧ x.name = n
/-- Made for another document. -/
def foreign : Fact → Bool | .said x | .newer x | .draft x _ => x.doc != home | .rule r => r.doc != home | _ => false

def Acted (h : List Fact) (e : Edit) : Prop := Said h e ∨ (∃ c, Fact.draft e c ∈ h) ∧ e.doc = home
/-- Assumption, not a result: a name stands for one act, drafts included. -/
def OneName (h : List Fact) : Prop := ∀ a b, Acted h a → Acted h b → a.name = b.name → a = b
/-- The same assumption for rules. -/
def OneRule (h : List Fact) : Prop := ∀ a b, Ruled h a → Ruled h b → a.name = b.name → a = b
theorem OneName.said {h : List Fact} (one : OneName h) {a b : Edit} (x : Said h a) (y : Said h b) : a.name = b.name → a = b :=
  one a b (.inl x) (.inl y)
/-- The part that a fact belongs to, if it is of a kind that everybody who works there has to know. Content, drafts and damage are not. -/
def place : Fact → Option Part | .said x | .newer x => if x.doc = home then some x.part else none | .rule r => if r.doc = home then some r.part else none | _ => none
def shared (f : Fact) : Bool := (place f).isSome
/-- Assumption, not a result: nobody has found two contents for one lock. `SECRET_8` needs the opposite on paper,
    that every content has some randomness which would fit. Real locks can give only one of the two for certain. -/
def OneOpening (h : List Fact) : Prop := ∀ n c s c' s', Fact.content n c s ∈ h → Fact.content n c' s' ∈ h →
  (c : Int) + s = c' + s' → c = c'

/-- The act is about this document and refers only backwards. -/
structure WellMade (e : Edit) : Prop where
  here : e.doc = home
  backwards : ∀ n ∈ e.names, n < e.name
  /-- The permissions that it cites, and the rules that its author had heard of, were there before it. -/
  cites : ∀ n ∈ e.permits, n ≤ e.name
  hears : ∀ n ∈ e.heard, n ≤ e.name
  claim : ∀ m, e.undoes = some m → e.hides = [m]
  /-- In this small world only the founder can erase for good. -/
  erasing : e.erases ≠ [] → e.author = founder

/-- It covers only its own part, and undoes only its author's own work. An act may rest on an item in another part,
    as a comment does. It then shows in its own part and changes nothing there. -/
def Straight (h : List Fact) (e : Edit) : Prop := ∀ x, Said h x →
  (x.name ∈ e.covers → x.part = e.part) ∧ (e.undoes = some x.name → x.author = e.author)

/-- A rule by the founder about this part. One that mentions a name as large as its own is no rule. -/
def Rule.On (r : Rule) (p : Part) : Prop := r.by_ = founder ∧ r.part = p ∧ ∀ n ∈ r.heard, n < r.name
def About (r : Rule) (w : Who) (p : Part) (k : Kind) : Prop := r.On p ∧ r.who = w ∧ r.kind = k
/-- The founder's rule of this name about this part has arrived. -/
def Heard (h : List Fact) (p : Part) (n : Name) : Prop := ∃ r, Ruled h r ∧ r.On p ∧ r.name = n

/-- What an act says of itself: its name, and the names of the permissions it was made under. -/
structure Cite where
  act : Name
  permits : List Name
abbrev Cited := Option Cite
def Edit.cited (e : Edit) : Cited := some ⟨e.name, e.permits⟩
/-- A permission covers what cites it, and what it lists. Asked about no act in particular, it says what may be done from now on. -/
def Covers (r : Rule) (n : Cited) : Prop := ∀ c, n = some c → r.name ∈ c.permits ∨ c.act ∈ r.known
/-- The founder needs no permission. Anyone else has one on record that covers this. -/
def Granted (h : List Fact) (w : Who) (p : Part) (k : Kind) (n : Cited) : Prop :=
  w = founder ∨ ∃ r, Ruled h r ∧ About r w p k ∧ r.allow = true ∧ Covers r n
/-- `d` ends this right, and no other refusal took its place. One takes the place of another if its maker had heard of it, and then it alone says what is
    still honoured, which can be more than before, or less. -/
def Ending (h : List Fact) (w : Who) (p : Part) (k : Kind) (d : Rule) : Prop :=
  Ruled h d ∧ About d w p k ∧ d.allow = false ∧ ∀ c, Ruled h c → About c w p k → c.allow = false → d.name ∉ c.heard
/-- `r` is such a permission and holds: whoever gave it had heard of every ending of this right, except of those that honour this act anyway. So an
    ending prevails over a permission that did not know of it, whichever arrives first. Two endings made apart honour only what both do. And one
    permission that holds is enough, however many others do not (RIGHTS-39). -/
abbrev Stands (h : List Fact) (w : Who) (p : Part) (k : Kind) (n : Cited) (r : Rule) : Prop :=
  Ruled h r ∧ About r w p k ∧ r.allow = true ∧ Covers r n ∧ ∀ d, Ending h w p k d → d.name ∈ r.heard ∨ ∃ c, n = some c ∧ c.act ∈ d.known
def Allowed (h : List Fact) (w : Who) (p : Part) (k : Kind) (n : Cited) : Prop := w = founder ∨ ∃ r, Stands h w p k n r
/-- They may read what was deleted there: the founder, and whoever has a permission to read that includes it. -/
def MayRecall (h : List Fact) (w : Who) (p : Part) (n : Cited) : Prop := w = founder ∨ ∃ r, Stands h w p .read n r ∧ r.past = true
/-- A rule of this name about this person and this part has arrived. -/
def Arrived (h : List Fact) (w : Who) (p : Part) (m : Name) : Prop := ∃ r k, Ruled h r ∧ About r w p k ∧ r.name = m
/-- An ending does not list this act, and either a permission that covers it is here, or every permission that it cites is. If the one that would cover it
    is still missing, nobody can say what its maker had heard of, so nothing is decided. If somebody who is out cites one that they made up, or that is not
    theirs, their act waits for ever and never counts. -/
def Barred (h : List Fact) (w : Who) (p : Part) (k : Kind) (n : Cited) : Prop :=
  (∃ d, Ending h w p k d ∧ ∀ c, n = some c → c.act ∉ d.known) ∧ (Granted h w p k n ∨ ∀ c, n = some c → ∀ m ∈ c.permits, Arrived h w p m)
def MayWrite (h : List Fact) (e : Edit) : Prop := Allowed h e.author e.part .write e.cited
/-- It brings back something that somebody else deleted. -/
def Recalls (h : List Fact) (e : Edit) : Prop := ∃ x, Said h x ∧ x.name ∈ e.lifts ∧ x.author ≠ e.author
/-- Only for that does anybody need the right to read what was deleted there, also if the item is one of their own. Taking back a deletion of one's
    own needs nothing more. -/
def MayReverse (h : List Fact) (e : Edit) : Prop := Recalls h e → MayRecall h e.author e.part e.cited
/-- An ending that is here shuts this act out: it lacks the right to change its part, or the right to read what was deleted there. -/
def Out (h : List Fact) (e : Edit) : Kind → Prop
  | .write => Barred h e.author e.part .write e.cited ∧ ¬ MayWrite h e
  | .read => Barred h e.author e.part .read e.cited ∧ ¬ MayRecall h e.author e.part e.cited
def Member (h : List Fact) (w : Who) : Prop := w = founder ∨ ∃ p k, Allowed h w p k none

inductive Good (h : List Fact) : Edit → Prop where
  | mk (e : Edit) (made : WellMade e) (straight : Straight h e) (may : MayWrite h e) (back : MayReverse h e)
      (covered : ∀ n ∈ e.covers, Known h n) (found : Name → Edit) (here : ∀ n ∈ e.needs, Said h (found n) ∧ (found n).name = n)
      (rest : ∀ n ∈ e.needs, Good h (found n)) : Good h e
/-- A refusal always has grounds. Missing evidence is not one of them, and neither is the fate of what an act covers. A right to read what was deleted
    may still arrive or be given for this act, so one that only lacks that waits. -/
inductive Bad (h : List Fact) : Edit → Prop where
  | unmade (e : Edit) (fault : ¬ WellMade e) : Bad h e
  | crosses (e : Edit) (fault : ¬ Straight h e) : Bad h e
  | denied (e : Edit) (out : Out h e .write) : Bad h e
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

/-- What `y` says that its author had heard of: the rules on its list, and the permissions that it was made under. -/
def Edit.told (y : Edit) : List Name := y.permits ++ y.heard
/-- The history with only those rules, and only if they are about its own part. -/
def heardBy (y : Edit) (h : List Fact) : List Fact := h.filter fun | .rule r => y.told.contains r.name && r.part == y.part | _ => true
/-- Whatever the makers of those rules had heard of, if it is here, is among them too. Otherwise somebody who was let in without the past could leave out
    the one rule that took a deletion in, and so read what it deleted. A rule that nobody has leaves no hole. They could just as well have named it. -/
def NoHole (h : List Fact) (y : Edit) : Prop := ∀ r, Ruled h r → r.On y.part → r.name ∈ y.told → ∀ n ∈ r.heard, Heard h y.part n → n ∈ y.told
/-- Whoever typed `y` in item `n`, or brought `n` back by it, went on past the deletion `x` of it: going by the rules that they say they had heard of, `x` was
    refused and they could read there. So this shows them nothing that `x` had kept from them then. -/
def WentPast (refused : List Fact → Edit → Prop) (h : List Fact) (y x : Edit) (n : Name) : Prop :=
  (n ∈ y.needs ∨ n ∈ y.returns) ∧ y.part = x.part ∧ NoHole h y ∧ refused (heardBy y h) x ∧ Allowed (heardBy y h) y.author y.part .read none

theorem Good.build {h : List Fact} {e : Edit} (made : WellMade e) (straight : Straight h e) (may : MayWrite h e) (back : MayReverse h e)
    (covered : ∀ n ∈ e.covers, Known h n) (rest : ∀ n ∈ e.needs, ∃ x, Said h x ∧ x.name = n ∧ Good h x) : Good h e := by
  classical
  let found (n : Name) : Edit := if q : ∃ x, Said h x ∧ x.name = n ∧ Good h x then q.choose else e
  have ok : ∀ n ∈ e.needs, Said h (found n) ∧ (found n).name = n ∧ Good h (found n) := by
    intro n hn
    have q := rest n hn
    have : found n = q.choose := dite_eq_left q
    rw [this]; exact q.choose_spec
  exact .mk e made straight may back covered found (fun n hn => ⟨(ok n hn).1, (ok n hn).2.1⟩) (fun n hn => (ok n hn).2.2)
theorem Good.wellMade {h : List Fact} {e : Edit} (g : Good h e) : WellMade e := by cases g; assumption
theorem Good.isStraight {h : List Fact} {e : Edit} (g : Good h e) : Straight h e := by cases g; assumption
theorem Good.isMay {h : List Fact} {e : Edit} (g : Good h e) : MayWrite h e := by cases g; assumption
theorem Good.isBack {h : List Fact} {e : Edit} (g : Good h e) : MayReverse h e := by cases g; assumption
theorem Good.isCovered {h : List Fact} {e : Edit} (g : Good h e) : ∀ n ∈ e.covers, Known h n := by cases g; assumption
theorem Good.isMet {h : List Fact} {e : Edit} (g : Good h e) : ∀ n ∈ e.needs, ∃ x, Said h x ∧ x.name = n ∧ Good h x := by
  cases g with | mk _ _ _ _ _ _ found here rest => exact fun n hn => ⟨found n, (here n hn).1, (here n hn).2, rest n hn⟩

/-- Nobody who was once allowed loses that without an ending on record. -/
theorem stands_or_barred {h : List Fact} {w p k n r} (hr : Ruled h r) (ab : About r w p k) (al : r.allow = true) (cv : Covers r n) (no : ¬ Barred h w p k n) :
    Stands h w p k n r := by
  refine ⟨hr, ab, al, cv, fun d hd => .inr (Classical.byContradiction fun c => no ⟨⟨d, hd, fun m hm inn => c ⟨m, hm, inn⟩⟩, .inl (.inr ⟨r, hr, ab, al, cv⟩)⟩)⟩
theorem allowed_or_barred {h : List Fact} {w p k n} (g : Granted h w p k n) (no : ¬ Barred h w p k n) : Allowed h w p k n :=
  g.imp id fun ⟨r, hr, ab, al, cv⟩ => ⟨r, stands_or_barred hr ab al cv no⟩
/-- The two definite answers exclude each other. -/
theorem not_both {h : List Fact} : ∀ {e}, Bad h e → ¬ Good h e := by
  intro e b g
  cases b with
  | unmade _ f => exact f g.wellMade
  | crosses _ f => exact f g.isStraight
  | denied _ o => exact o.2 g.isMay
  | rests _ x need said bad only =>
    obtain ⟨y, sy, ny, gy⟩ := g.isMet _ need
    exact only y sy ny gy

theorem undone_covered {y x : Edit} (wm : WellMade y) (u : y.undoes = some x.name) : x.name ∈ y.covers := by
  unfold Edit.covers; rw [wm.claim _ u]; simp
theorem covers_names {e : Edit} {n : Name} (m : n ∈ e.covers) : n ∈ e.names := List.mem_append.mpr (.inr m)
theorem needs_names {e : Edit} {n : Name} (m : n ∈ e.needs) : n ∈ e.names := List.mem_append.mpr (.inl m)
theorem lifts_covers {e : Edit} {n : Name} (m : n ∈ e.lifts) : n ∈ e.covers := List.mem_append.mpr (.inl (List.mem_append.mpr (.inr m)))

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

theorem back_same {h k : List Fact} {y : Edit} (acts : ∀ x, x.name ∈ y.names → (Said h x ↔ Said k x))
    (past : Recalls h y → (MayRecall h y.author y.part y.cited ↔ MayRecall k y.author y.part y.cited)) : MayReverse h y ↔ MayReverse k y := by
  have same : Recalls h y ↔ Recalls k y := exists_congr fun x =>
    ⟨fun ⟨s, m, q⟩ => ⟨(acts x (covers_names (lifts_covers m))).mp s, m, q⟩, fun ⟨s, m, q⟩ => ⟨(acts x (covers_names (lifts_covers m))).mpr s, m, q⟩⟩
  exact ⟨fun q r => (past (same.mpr r)).mp (q (same.mpr r)), fun q r => (past r).mpr (q (same.mp r))⟩

/-- Two histories accept the same acts when they agree on the acts those name and on the permissions those used.
    `P` picks out the acts in question. -/
theorem local_good {h k : List Fact} (P : Edit → Prop)
    (acts : ∀ y, P y → ∀ x, x.name ∈ y.names → (Said h x ↔ Said k x))
    (closed : ∀ y, P y → ∀ x, x.name ∈ y.needs → Said h x → P x)
    (rights : ∀ y, P y → WellMade y → (MayWrite h y ↔ MayWrite k y))
    (past : ∀ y, P y → WellMade y → Recalls h y → (MayRecall h y.author y.part y.cited ↔ MayRecall k y.author y.part y.cited)) :
    ∀ y, P y → (Good h y ↔ Good k y) := by
  have main : ∀ m y, y.name < m → P y → (Good h y ↔ Good k y) := by
    intro m
    induction m with
    | zero => intro y lt; exact absurd lt (Nat.not_lt_zero _)
    | succ m ih =>
      intro y lt py
      by_cases wm : WellMade y
      · have straight := straight_same wm (acts y py)
        have covered := covered_same (acts y py)
        have back := back_same (acts y py) (past y py wm)
        have rights := rights y py wm
        have below : ∀ x : Edit, x.name ∈ y.needs → x.name < m := fun x hx =>
          Nat.lt_of_lt_of_le (wm.backwards _ (needs_names hx)) (Nat.le_of_lt_succ lt)
        constructor
        · intro g
          refine .build wm (straight.mp g.isStraight) (rights.mp g.isMay) (back.mp g.isBack) (covered.mp g.isCovered) fun n hn => ?_
          obtain ⟨x, sx, nx, gx⟩ := g.isMet n hn
          subst nx
          exact ⟨x, (acts y py x (needs_names hn)).mp sx, rfl, (ih x (below x hn) (closed y py x hn sx)).mp gx⟩
        · intro g
          refine .build wm (straight.mpr g.isStraight) (rights.mpr g.isMay) (back.mpr g.isBack) (covered.mpr g.isCovered) fun n hn => ?_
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
    (bars : ∀ y, P y → WellMade y → (Barred h y.author y.part .write y.cited ↔ Barred k y.author y.part .write y.cited))
    (rights : ∀ y, P y → WellMade y → (MayWrite h y ↔ MayWrite k y))
    (past : ∀ y, P y → WellMade y → Recalls h y → (MayRecall h y.author y.part y.cited ↔ MayRecall k y.author y.part y.cited)) :
    ∀ y, P y → (Good h y ↔ Good k y) ∧ (Bad h y ↔ Bad k y) := by
  have good := local_good P acts closed rights past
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
          | denied _ o => exact .denied y ⟨(bars y py wm).mp o.1, fun a => o.2 ((rights y py wm).mpr a)⟩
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
          | denied _ o => exact .denied y ⟨(bars y py wm).mpr o.1, fun a => o.2 ((rights y py wm).mp a)⟩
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
