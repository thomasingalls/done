import Behind
/-! **What it means that managers stand in ranks**, said of the records of one part and of nothing else. `Ranked` puts it behind the interface.

    Whoever began the document stands first, at height 0. A permission puts somebody at a seat, which is a number and always below its maker. **A greater number is lower.** Whoever may manage lets
    others in below themselves, and puts out whoever has a seat below them. Every word says itself how high its maker stands, and whoever claims to stand higher than they do says nothing that
    counts. Which of two words came first is never asked. Only whether one of the two makers had heard of the other word (`heard`).

    This is what `Meaning` of the 116 statements says, with three differences. Names need no order here, because they are drawn. Each right can be given and ended by itself, or together
    with others, as `Grouping` says. And whatever is not a word about a right has no part in it. -/
namespace Ecrdt.One

/-- Which rights are given and ended together, and under which of them. A document says so when it begins. Whoever stands first alone has a right for which it says `none`. Nobody can be given the right to settle, because
    what is settled stays so whatever anybody hears later (`Deciding.Lawful.settled`), and a permission can always turn out to have been ended. -/
structure Grouping where
  of : Right → Option Right
  manage : of .manage = some .manage
  settle : of .settle = none
  /-- Nothing else goes together with seeing something. So whoever is let in to read can do nothing but that (RIGHTS-3). -/
  sees : ∀ x y, x.sees = false → y.sees = true → of x ≠ of y ∨ of x = none
  /-- These can be given. -/
  plain : ∀ x, x.plain = true → ∃ k, of x = some k
/-- As in the 116 statements: to read, to write and to manage. Whoever may read has to be told openly that they may look at what was deleted. -/
def Grouping.today : Grouping := ⟨fun | .read | .recall => some .read | .add | .change => some .add | .manage | .admit => some .manage | _ => none, rfl, rfl,
  fun x y a b => by cases x <;> cases y <;> simp_all [Right.sees], fun x e => by cases x <;> first | exact ⟨_, rfl⟩ | cases e⟩
/-- Each right by itself. So somebody can add things and change nothing, or decide about claims and not manage. -/
def Grouping.each : Grouping := ⟨fun | .settle => none | x => some x, rfl, rfl, fun x y a b => by cases x <;> cases y <;> simp_all [Right.sees], fun x e => by cases x <;> first | exact ⟨_, rfl⟩ | cases e⟩

namespace Ranks

/-! ## What a word says -/

def places (r : Record) : List Nat := match r.body with | .says (.give _ _ _ l) => l | _ => r.place
/-- How far below whoever stands first its maker says that they stand. -/
def height (r : Record) : Nat := (places r).headD 0
/-- How far below whoever stands first a permission puts the one it is for. -/
def seat (r : Record) : Nat := ((places r).drop 1).headD 1
def gives (r : Record) : Bool := match r.body with | .says (.give ..) => true | _ => false
/-- It gives the right to look at what was deleted, or if it is one to manage, the right to give that. -/
def past (r : Record) : Bool := match r.body with | .says (.give _ x _ l) => x == .recall || (l.drop 2).headD 0 == 1 | _ => false
/-- What a permission openly takes in, or what an ending honours. -/
def known (r : Record) : List Name := match r.body with | .says (.give _ _ l _) | .says (.stop _ _ l) => l | _ => []
section
variable (g : Grouping)
/-- Whom it gives something, or takes something from, and which right that is. -/
def target (r : Record) : Option (Who × Right) := match r.body with | .says (.give w x _ _) | .says (.stop w x _) => (g.of x).map fun k => (w, k) | _ => none
/-- Something that can be a word about rights: it does not name itself, whoever stands first says so, and a permission puts whoever it is for below its maker. -/
def Fair (r : Record) : Prop := r.name ∉ r.under ++ r.heard ∧ (r.who = 0 → height r = 0) ∧ (gives r = true → height r < seat r)
def About (r : Record) (w : Who) (k : Right) : Prop := target g r = some (w, k) ∧ Fair r

/-! ## What holds

    `n` is what somebody asks about: this record, or with `none` whatever is done from now on. `ok` says which words count. -/

/-- It was made under the permission `r`. -/
def CitedBy (r : Record) (n : Option Record) : Prop := ∀ c, n = some c → r.name ∈ c.under
/-- A permission covers what names it, and what it openly takes in. -/
def Covers (r : Record) (n : Option Record) : Prop := ∀ c, n = some c → r.name ∈ c.under ∨ c.name ∈ known r
/-- `r` sets the ending `d` aside: its maker had heard of `d`, and stands above whoever made it, or made it too and stands no lower now. -/
def Lifts (r d : Record) : Prop := d.name ∈ r.heard ∧ height r ≤ height d ∧ (r.who = d.who ∨ height r < height d)
/-- The permission `r` goes on from an earlier one, `b`: its maker had heard of `b`, and it gives the same right as `b` did, and no more. -/
def GoesOn (r b : Record) : Prop := b.name ∈ r.heard ∧ (target g b = target g r ∧ Fair b) ∧ gives b = true ∧ seat b ≤ seat r ∧ (past r = true → past b = true)
/-- The ending `d` reaches what the permission `r` gave: it comes from above the seat that `r` gave, and `r` does not name it, or neither `r` nor `b` may set it aside. Here `b` is an earlier permission that
    `r` goes on from. Alice put Bob out, and later let him in again. Then Mallory puts him out. Carol stands above Mallory and below Alice, and can let him in, because Alice has settled herself what she had
    done. -/
def Reaches (d r b : Record) : Prop := height d < seat r ∧ ¬ (d.name ∈ r.heard ∧ (Lifts r d ∨ Lifts b d))
variable (ok : Record → Prop)
/-- `b` is the permission `r` itself. Or it is an earlier one that counts and that `r` goes on from, and this was made under `r`. What `r` only takes in has to get past every ending by the strength of `r` alone. -/
def Through (r : Record) (n : Option Record) (b : Record) : Prop := b = r ∨ CitedBy r n ∧ ok b ∧ GoesOn g r b
/-- `d` ends this right, and no other ending took its place. One takes the place of another if it may set it aside, and then it alone says what is still honoured, which can be more than before, or less. -/
def Ending (w : Who) (k : Right) (d : Record) : Prop := ok d ∧ About g d w k ∧ gives d = false ∧ ∀ c, ok c → About g c w k → gives c = false → ¬ Lifts c d
/-- `r` is such a permission, counts, and holds: every ending of this right that reaches it honours this record anyway. So an ending prevails over a permission from below it that did not know of it, whichever
    arrives first. Two endings made apart honour only what both do. And one permission that holds is enough, however many others do not. It has to deal with all the endings, by itself and at most one
    earlier permission. -/
def Stands (w : Who) (k : Right) (n : Option Record) (r : Record) : Prop := ok r ∧ About g r w k ∧ gives r = true ∧ Covers r n ∧
  ∃ b, Through g ok r n b ∧ ∀ d, Ending g ok w k d → Reaches d r b → ∃ c, n = some c ∧ c.name ∈ known d
end

/-! ## Which words count -/

/-- `r` claims no more than the permission `a` gave its maker: no higher place, and what was deleted only if `a` lets them give that. -/
def Within (r a : Record) : Prop := seat a ≤ height r ∧ (past r = true → past a = true)
section
variable (g : Grouping) (T : Record → Prop)
/-- Which words from the first `m` heights count. Whether one does depends only on words from higher up. -/
def CountsTo : Nat → Record → Prop
  | 0, _ => False
  | m + 1, r => (T r ∧ ∃ w k, About g r w k) ∧ (r.who = 0 ∨ ∃ a, Stands g (CountsTo m) r.who .manage (some r) a ∧ Within r a)
/-- **This word about a right is in force.** `T` are the records of that part that are here. Whoever stands first always says so for good. Anybody else's counts if a permission to manage stands for its maker, for this
    very word, and it stays within that. `counts_iff` says just that. -/
def Counts (r : Record) : Prop := CountsTo g T (height r + 1) r
/-- Its maker was once allowed to say it: the permission that it was made under is here, and so is the one that this was made under, and so on up to whoever stands first. Whether any of them was
    ended since is not asked. -/
inductive Backed : Record → Prop where
  | first (r) (here : T r) (is : ∃ w k, About g r w k) (by_ : r.who = 0) : Backed r
  | under (r a) (here : T r) (is : ∃ w k, About g r w k) (to : About g a r.who .manage) (yes : gives a = true) (cites : CitedBy a (some r)) (within : Within r a) (rest : Backed a) : Backed r
/-- This was made under a permission that somebody could once give, and that does not count: whoever gave it is out, or whoever let them in. That such a permission takes something in says nothing.
    Otherwise somebody who is out could have the work of others refused that only waits for its own permission. -/
def Fallen (w : Who) (k : Right) (n : Option Record) : Prop := ∃ r, Backed g T r ∧ ¬ Counts g T r ∧ About g r w k ∧ gives r = true ∧ CitedBy r n
/-- They have this right. -/
def Holds (w : Who) (k : Right) (n : Option Record) : Prop := w = 0 ∨ ∃ r, Stands g (Counts g T) w k n r
/-- One permission that counts covers this, whether or not it holds. -/
def Granted (w : Who) (k : Right) (n : Option Record) : Prop := w = 0 ∨ ∃ r, Counts g T r ∧ About g r w k ∧ gives r = true ∧ Covers r n
/-- Something here shuts this out. An ending does not honour it, and either a permission that counts covers it, or every permission that it names is here. Or one that it names has fallen. If the one
    that would cover it is still missing, nobody can say what its maker had heard of, so nothing is decided. If somebody who is out names one that they made up, or that is not theirs, their act waits
    for ever and never counts. -/
def Barred (w : Who) (k : Right) (n : Option Record) : Prop :=
  (∃ d, Ending g (Counts g T) w k d ∧ ∀ c, n = some c → c.name ∉ known d) ∧ (Granted g T w k n ∨ ∀ c, n = some c → ∀ m ∈ c.under, ∃ r j, Backed g T r ∧ About g r w j ∧ r.name = m) ∨
    Fallen g T w k n
/-- This word is about this right of `w`, or about the right to manage of somebody whose word decides, or could, whether `w` has it. -/
inductive Concerns (w : Who) (k : Right) : Record → Prop where
  | about (r) (is : About g r w k) : Concerns w k r
  | decides (r s) (is : About g r s.who .manage) (here : T s) (more : Concerns w k s) : Concerns w k r
/-- `n` was made under `s`, or under something that was made under it. -/
inductive Traced (s : Record) : Record → Prop where
  | own (n) (m : s.name ∈ n.under) : Traced s n
  | on (n a) (here : T a) (word : a.isWord) (m : a.name ∈ n.under) (rest : Traced s a) : Traced s n

/-! ## Rights, and every other word -/

/-- `w` has the right `x`, for `n`. A permission to read lets somebody look at what was deleted only if it says so. -/
def Has (w : Who) (n : Option Record) (x : Right) : Prop := w = 0 ∨ ∃ k, g.of x = some k ∧ ∃ r, Stands g (Counts g T) w k n r ∧ (x = .recall → past r = true)
/-- Something here shuts it out. If neither is so, nobody can say yet. A right that nobody can be given is shut to all but whoever stands first. -/
def Shut (w : Who) (n : Option Record) (x : Right) : Prop := (∀ k, g.of x = some k → Barred g T w k n) ∧ ¬ Has g T w n x
def aboutRight (s : Record) : Bool := match s.body with | .says (.give ..) | .says (.stop ..) => true | _ => false
/-- **This word is in force, if it is here.** One about a right by its height, and any other if its maker has the right that it takes. What follows from those others is not said here: who is on whose devices, who took over
    from whom, or what was closed. A permission for something that nobody can be given is never in force. -/
def Says (s : Record) : Prop := s.isWord ∧ if aboutRight s then Counts g T s else ∀ v x, s.body = .says v → v.takes = some x → Has g T s.who (some s) x
end

/-! ## What follows -/

section
variable {g : Grouping}
theorem About.one {r : Record} {w v k j} (a : About g r w k) (b : About g r v j) : w = v ∧ k = j := by have := a.1.symm.trans b.1; cases this; exact ⟨rfl, rfl⟩
theorem lower {r : Record} {w k} (o : About g r w k) (al : gives r = true) : height r < seat r := o.2.2.2 al
theorem GoesOn.about {r b : Record} {w k} (h : GoesOn g r b) (o : About g r w k) : About g b w k := ⟨h.2.1.1.trans o.1, h.2.1.2⟩
theorem goesOn_lower {r b : Record} {w k} (o : About g r w k) (h : GoesOn g r b) : height b < seat r := Nat.lt_of_lt_of_le (lower (h.about o) h.2.2.1) h.2.2.2.1
/-- The more words count, the more there is to go on from. -/
theorem through_up {ok ok' : Record → Prop} {r b : Record} {n w k} (o : About g r w k) (s : ∀ q, height q < seat r → About g q w k → ok q → ok' q) :
    Through g ok r n b → Through g ok' r n b := Or.imp id fun ⟨c, hb, h⟩ => ⟨c, s b (goesOn_lower o h) (h.about o) hb, h⟩
/-- What a permission gives depends only on the words about that right from above the seat that it gives. -/
theorem stands_near {ok ok' : Record → Prop} {w k n a} (s : ∀ q, height q < seat a → About g q w k → (ok q ↔ ok' q)) (x : Stands g ok w k n a) : Stands g ok' w k n a := by
  obtain ⟨ha, ab, al, cv, b, tb, all⟩ := x
  exact ⟨(s a (lower ab al) ab).mp ha, ab, al, cv, b, through_up ab (fun q l b => (s q l b).mp) tb, fun d hd en =>
    all d ⟨(s d en.1 hd.2.1).mpr hd.1, hd.2.1, hd.2.2.1, fun c hc abc alc ov => hd.2.2.2 c ((s c (Nat.lt_of_le_of_lt ov.2.1 en.1) abc).mp hc) abc alc ov⟩ en⟩
theorem stands_same {ok ok' : Record → Prop} {w k n a} (s : ∀ q, height q < seat a → About g q w k → (ok q ↔ ok' q)) : Stands g ok w k n a ↔ Stands g ok' w k n a :=
  ⟨stands_near s, stands_near fun q l b => (s q l b).symm⟩
theorem ending_same {ok ok' : Record → Prop} {w k d} (s : ∀ q, About g q w k → (ok q ↔ ok' q)) : Ending g ok w k d ↔ Ending g ok' w k d :=
  ⟨fun ⟨a, b, c, e⟩ => ⟨(s d b).mp a, b, c, fun q hq aq => e q ((s q aq).mpr hq) aq⟩, fun ⟨a, b, c, e⟩ => ⟨(s d b).mpr a, b, c, fun q hq aq => e q ((s q aq).mp hq) aq⟩⟩
theorem counts_to {T : Record → Prop} : ∀ m r, height r < m → (CountsTo g T m r ↔ Counts g T r) := by
  have both : ∀ l m m' r, height r < l → height r < m → height r < m' → CountsTo g T m r → CountsTo g T m' r := by
    intro l; induction l with
    | zero => exact fun _ _ _ a => absurd a (Nat.not_lt_zero _)
    | succ l ih =>
      intro m m' r a b b' c
      cases m with | zero => cases c | succ m => cases m' with | zero => cases Nat.not_lt_zero _ b' | succ m' =>
      refine ⟨c.1, c.2.imp id fun ⟨a', st, wi⟩ => ⟨a', stands_near (fun q lt _ => ?_) st, wi⟩⟩
      have := wi.1
      exact ⟨ih m m' q (by omega) (by omega) (by omega), ih m' m q (by omega) (by omega) (by omega)⟩
  exact fun m r a => ⟨both (height r + 1) _ _ r (by omega) a (by omega), both (height r + 1) _ _ r (by omega) (by omega) a⟩
/-- **What it is for a word to count, in one sentence.** -/
theorem counts_iff {T : Record → Prop} {r : Record} :
    Counts g T r ↔ (T r ∧ ∃ w k, About g r w k) ∧ (r.who = 0 ∨ ∃ a, Stands g (Counts g T) r.who .manage (some r) a ∧ Within r a) := by
  refine and_congr .rfl (or_congr .rfl (exists_congr fun a => and_congr_left fun wi => ?_))
  exact stands_same fun q lt _ => counts_to _ q (Nat.lt_of_lt_of_le lt wi.1)
theorem Counts.here {T : Record → Prop} {r} (c : Counts g T r) : T r := c.1.1
theorem Counts.is {T : Record → Prop} {r} (c : Counts g T r) : ∃ w k, About g r w k := c.1.2
theorem Backed.here {T : Record → Prop} {r} (b : Backed g T r) : T r := by cases b <;> assumption
/-- By going up from height to height. -/
theorem byHeight {P : Record → Prop} (step : ∀ r, (∀ q, height q < height r → P q) → P r) (r : Record) : P r := (measure height).wf.induction r step
/-- Nobody but whoever stands first speaks from the top. -/
theorem top {T : Record → Prop} {r} (c : Counts g T r) (z : height r = 0) : r.who = 0 :=
  (counts_iff.mp c).2.resolve_right fun ⟨_, st, wi⟩ => absurd (Nat.lt_of_lt_of_le (lower st.2.1 st.2.2.1) wi.1) (by rw [z]; exact Nat.not_lt_zero _)
/-- So a word by whoever stands first sets aside whatever ending it names. -/
theorem first_lifts {T : Record → Prop} {r d : Record} (c : Counts g T d) (o : Fair r) (f : r.who = 0) (m : d.name ∈ r.heard) : Lifts r d :=
  have z := o.2.1 f
  ⟨m, by rw [z]; exact Nat.zero_le _, (Nat.eq_zero_or_pos (height d)).imp (fun e => f.trans (top c e).symm) fun lt => by rw [z]; exact lt⟩
theorem backed_mono {T T' : Record → Prop} (m : ∀ r, T r → T' r) {r} (b : Backed g T r) : Backed g T' r := by
  induction b with
  | first r hr is f => exact .first r (m r hr) is f
  | under r a hr is to yes ci wi _ ih => exact .under r a (m r hr) is to yes ci wi ih
/-- Whatever lies between the words that count and all that are here leaves the same ones counting. -/
theorem between {T U : Record → Prop} (less : ∀ r, U r → T r) (all : ∀ r, Counts g T r → U r) : ∀ r, Counts g U r ↔ Counts g T r := by
  refine byHeight fun r ih => ?_
  have st : ∀ a, Within r a → (Stands g (Counts g U) r.who .manage (some r) a ↔ Stands g (Counts g T) r.who .manage (some r) a) := fun a wi =>
    stands_same fun q lt _ => ih q (Nat.lt_of_lt_of_le lt wi.1)
  constructor
  · intro c; rw [counts_iff] at c ⊢; exact ⟨⟨less r c.1.1, c.1.2⟩, c.2.imp id fun ⟨a, x, wi⟩ => ⟨a, (st a wi).mp x, wi⟩⟩
  · intro c; have here := all r c; rw [counts_iff] at c ⊢; exact ⟨⟨here, c.1.2⟩, c.2.imp id fun ⟨a, x, wi⟩ => ⟨a, (st a wi).mpr x, wi⟩⟩
theorem counts_only {T U : Record → Prop} (s : ∀ r w k, About g r w k → (T r ↔ U r)) (r) : Counts g T r ↔ Counts g U r := by
  -- Only words about rights matter.
  have one : ∀ {T U : Record → Prop}, (∀ r w k, About g r w k → (T r ↔ U r)) → ∀ r, Counts g T r ↔ Counts g (fun r => T r ∧ U r) r := fun s r =>
    (between (fun _ => And.left) (fun r c => ⟨c.here, (s r _ _ c.is.choose_spec.choose_spec).mp c.here⟩) r).symm
  exact (one s r).trans (((one (fun r w k a => (s r w k a).symm) r).trans (by rw [show (fun r => U r ∧ T r) = fun r => T r ∧ U r from funext fun _ => propext And.comm])).symm)
theorem backed_only {T U : Record → Prop} (s : ∀ r w k, About g r w k → T r → U r) {r} (b : Backed g T r) : Backed g U r := by
  induction b with
  | first r hr is f => exact .first r (s r _ _ is.choose_spec.choose_spec hr) is f
  | under r a hr is to yes ci wi _ ih => exact .under r a (s r _ _ is.choose_spec.choose_spec hr) is to yes ci wi ih

/-! ### One word more -/

/-- The records that are here, and one more. -/
def more (s : Record) (T : Record → Prop) : Record → Prop := fun r => r = s ∨ T r
theorem more_but {T : Record → Prop} {s q} (ne : q ≠ s) : more s T q ↔ T q := or_iff_right ne
/-- **Nobody touches what comes from as high up as they stand, or higher**, whether they give or end a right. -/
theorem above_stays {T : Record → Prop} {r} : ∀ q, q ≠ r → height q ≤ height r → (Counts g (more r T) q ↔ Counts g T q) := by
  refine byHeight fun q ih ne le => ?_
  rw [counts_iff, counts_iff, more_but ne]
  refine and_congr .rfl (or_congr .rfl (exists_congr fun a => and_congr_left fun wi => stands_same fun c lt _ => ?_))
  have : height c < height q := Nat.lt_of_lt_of_le lt wi.1
  exact ih c this (fun e => by subst e; omega) (by omega)
theorem above_stands {T : Record → Prop} {r a : Record} {w k n} (le : seat a ≤ height r) : Stands g (Counts g (more r T)) w k n a ↔ Stands g (Counts g T) w k n a :=
  stands_same fun q lt _ => above_stays q (fun e => by subst e; omega) (by omega)
/-- What does not count changes nothing. -/
theorem idle {T : Record → Prop} {r} (no : ¬ Counts g (more r T) r) (q) : Counts g (more r T) q ↔ Counts g T q :=
  (between (fun _ => .inr) (fun s c => c.here.resolve_left fun e => by subst e; exact no c) q).symm
/-- A word that is about no right changes nothing. -/
theorem aside {T : Record → Prop} {r} (no : target g r = none) (q) : Counts g (more r T) q ↔ Counts g T q :=
  idle (fun c => by obtain ⟨w, k, a⟩ := c.is; rw [a.1] at no; cases no) q
theorem aside_backed {T : Record → Prop} {r} (no : target g r = none) (q) : Backed g (more r T) q ↔ Backed g T q :=
  ⟨backed_only (fun s w k a m => m.resolve_left fun e => by subst e; rw [a.1] at no; cases no), backed_mono fun _ => .inr⟩
section
/- One more word that is neither about this right of `w`, nor about anybody whose word decides whether they have it. -/
variable {T : Record → Prop} {r : Record} {w : Who} {k : Right} (far : ¬ Concerns g (more r T) w k r)
include far
theorem counts_far : ∀ q, Concerns g (more r T) w k q → (Counts g (more r T) q ↔ Counts g T q) := by
  refine byHeight fun q ih c => ?_
  have ne : q ≠ r := fun e => far (e ▸ c)
  rw [counts_iff, counts_iff, more_but ne]
  refine and_congr_right fun here => or_congr .rfl (exists_congr fun a => and_congr_left fun wi => stands_same fun x l ab => ?_)
  exact ih x (Nat.lt_of_lt_of_le l wi.1) (.decides x q ab (.inr here.1) c)
theorem backed_far : ∀ q, Concerns g (more r T) w k q → (Backed g (more r T) q ↔ Backed g T q) := by
  refine byHeight fun q ih c => ?_
  have ne : q ≠ r := fun e => far (e ▸ c)
  refine ⟨fun b => ?_, backed_mono fun _ => .inr⟩
  cases b with
  | first _ here is by_ => exact .first q ((more_but ne).mp here) is by_
  | under _ a here is to yes ci wi rest =>
    exact .under q a ((more_but ne).mp here) is to yes ci wi ((ih a (Nat.lt_of_lt_of_le (lower to yes) wi.1) (.decides a q to here c)).mp rest)
end

/-- What is about a right is a word. -/
theorem about_word {r : Record} {w k} (a : About g r w k) : r.isWord := by
  have e := a.1; unfold target at e; split at e <;> first | exact ⟨_, ‹_›⟩ | cases e
/-- What was once allowed was so without this word, if it was not made under it. -/
theorem backed_untraced {T : Record → Prop} {s} : ∀ {q}, Backed g (more s T) q → q ≠ s → ¬ Traced T s q → Backed g T q := by
  intro q b; induction b with
  | first q hq is f => exact fun ne _ => .first q ((more_but ne).mp hq) is f
  | under q a hq is to yes ci wi rest ih =>
      intro ne no
      have na : a ≠ s := fun e => no (.own q (e ▸ ci q rfl))
      exact .under q a ((more_but ne).mp hq) is to yes ci wi (ih na fun t => no (.on q a ((more_but na).mp rest.here) (about_word to) (ci q rfl) t))

/-! ### Who holds what depends only on the words about that right that count, and on those that once could -/

section
variable {T U : Record → Prop} {w : Who} {k : Right} (c : ∀ q, About g q w k → (Counts g T q ↔ Counts g U q))
include c
theorem stands_eq (n a) : Stands g (Counts g T) w k n a ↔ Stands g (Counts g U) w k n a := stands_same fun q _ ab => c q ab
theorem holds_near (n) : Holds g T w k n ↔ Holds g U w k n := or_congr .rfl (exists_congr (stands_eq c n))
theorem granted_near (n) : Granted g T w k n ↔ Granted g U w k n := or_congr .rfl (exists_congr fun q =>
  ⟨fun ⟨x, y, z⟩ => ⟨(c q y).mp x, y, z⟩, fun ⟨x, y, z⟩ => ⟨(c q y).mpr x, y, z⟩⟩)
theorem barred_near (b : ∀ q j, About g q w j → (Backed g T q ↔ Backed g U q)) (n) : Barred g T w k n ↔ Barred g U w k n := by
  have f : Fallen g T w k n ↔ Fallen g U w k n := exists_congr fun q =>
    ⟨fun ⟨x, y, z, u⟩ => ⟨(b q k z).mp x, fun t => y ((c q z).mpr t), z, u⟩, fun ⟨x, y, z, u⟩ => ⟨(b q k z).mpr x, fun t => y ((c q z).mp t), z, u⟩⟩
  have a : ∀ m, (∃ r j, Backed g T r ∧ About g r w j ∧ r.name = m) ↔ ∃ r j, Backed g U r ∧ About g r w j ∧ r.name = m := fun m => exists_congr fun q => exists_congr fun i =>
    ⟨fun ⟨x, y, z⟩ => ⟨(b q i y).mp x, y, z⟩, fun ⟨x, y, z⟩ => ⟨(b q i y).mpr x, y, z⟩⟩
  unfold Barred; simp only [ending_same c, f, granted_near c, a]
theorem has_near (x) (kx : g.of x = some k) (n) : Has g T w n x ↔ Has g U w n x := by
  unfold Has; simp only [kx, Option.some.injEq, exists_eq_left', stands_eq c]
end
theorem has_all {T U : Record → Prop} (c : ∀ q, Counts g T q ↔ Counts g U q) (w n x) : Has g T w n x ↔ Has g U w n x := by
  have : Counts g T = Counts g U := funext fun q => propext (c q)
  unfold Has; rw [this]
end
theorem target_right {g : Grouping} {r : Record} {q} (e : target g r = some q) : aboutRight r = true := by
  unfold target at e; unfold aboutRight; split at e <;> first | rfl | cases e
end Ranks
end Ecrdt.One
