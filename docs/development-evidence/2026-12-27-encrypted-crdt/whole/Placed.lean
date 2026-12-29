import Ranked
/-! **Managers in ranks, where whoever stands first can hand that place on**, or somebody follows them who was named beforehand.

    In `Ranks` whoever stands first is person 0, for ever. Here it is a place, and people stand in it one after the other (`Succession`). Everything else is as it was there: a permission puts somebody at a seat below its maker, every word says how high its maker stands, and nobody asks what came
    first. So this file has the same definitions once more, with three changes.

    **1. Whoever stands in the first place now stands above everybody who stood there before**, and those stand above everybody else (`lvl`). So Alice, to whom her father handed the record, can put him out, and he cannot put her out.
    **2. What somebody said or did from that place stays, as far as whoever came next says**, and from then on it can be ended like anything else that somebody did, by whoever stood there later (`Keeps`). So she can throw out all that he did.
    **3. The words on which somebody's place rests are never thrown out** (`Succession.fixed`, RIGHTS-37). Otherwise she would throw out the handing over with all that he did, and he would stand first again.

    This file takes the line as given. `Hands` says how it comes about. Where nobody ever handed anything on it is `Ranks` (`placed_plain`). -/
namespace Ecrdt.One
open Ranks (places height seat gives past known target aboutRight)

/-- **Who stood in the first place, one after the other.** Whoever stands there now has the number 0, the one before them 1, and so on. -/
structure Succession where
  /-- How many there were. -/
  len : Nat
  /-- This was said or done from the first place, by the one with that number, and whoever came next lets it stay. -/
  of_ : Record → Option Nat
  /-- This person still stands there, or stood there and was followed without having handed it on. -/
  at_ : Who → Option Nat
  /-- This was once said or done from there, whatever became of it. -/
  once : Record → Prop
  /-- Somebody's place rests on this word. -/
  fixed : Record → Prop
structure Succession.Good (S : Succession) : Prop where
  of_lt : ∀ {r m}, S.of_ r = some m → m < S.len
  at_lt : ∀ {w m}, S.at_ w = some m → m < S.len
  /-- One number, one person. -/
  same : ∀ {r q m}, S.of_ r = some m → S.of_ q = some m → r.who = q.who
  once : ∀ {r m}, S.of_ r = some m → S.once r

namespace Placed
variable (S : Succession)
/-- How far from the top its maker says it: from the first place, if they stood there and say so (height 0), or from where they say that they stand, below all who ever stood there. **A greater number is lower.** Whoever stood there once and was let in again further down speaks from down there. -/
def lvl (r : Record) : Nat := match S.of_ r with | some m => if height r = 0 then m else S.len + height r | none => S.len + height r
/-- Where a permission puts somebody. -/
def top (r : Record) : Nat := S.len + seat r
/-- It does not name itself, and a permission puts whoever it is for below its maker. -/
def Fair (r : Record) : Prop := r.name ∉ r.under ++ r.heard ∧ (gives r = true → height r < seat r)
section
variable (g : Grouping)
def About (r : Record) (w : Who) (k : Right) : Prop := target g r = some (w, k) ∧ Fair r
def CitedBy (r : Record) (n : Option Record) : Prop := ∀ c, n = some c → r.name ∈ c.under
def Covers (r : Record) (n : Option Record) : Prop := ∀ c, n = some c → r.name ∈ c.under ∨ c.name ∈ known r
/-- `r` sets the ending `d` aside: its maker had heard of `d`, and stands above whoever made it, or made it too and stands no lower now. -/
def Lifts (r d : Record) : Prop := d.name ∈ r.heard ∧ lvl S r ≤ lvl S d ∧ (r.who = d.who ∨ lvl S r < lvl S d)
/-- The permission `r` goes on from an earlier one, `b`: its maker had heard of `b`, and it gives the same right as `b` did, and no more. -/
def GoesOn (r b : Record) : Prop := b.name ∈ r.heard ∧ (target g b = target g r ∧ Fair b) ∧ gives b = true ∧ seat b ≤ seat r ∧ (past r = true → past b = true)
/-- The ending `d` reaches what the permission `r` gave (`Ranks.Reaches`). -/
def Reaches (d r b : Record) : Prop := lvl S d < top S r ∧ ¬ (d.name ∈ r.heard ∧ (Lifts S r d ∨ Lifts S b d))
variable (ok : Record → Prop)
def Through (r : Record) (n : Option Record) (b : Record) : Prop := b = r ∨ CitedBy r n ∧ ok b ∧ GoesOn g r b
/-- `d` ends this right, and no other ending took its place. -/
def Ending (w : Who) (k : Right) (d : Record) : Prop := ok d ∧ About g d w k ∧ gives d = false ∧ ∀ c, ok c → About g c w k → gives c = false → ¬ Lifts S c d
/-- `r` is such a permission, counts, and holds (`Ranks.Stands`). -/
def Stands (w : Who) (k : Right) (n : Option Record) (r : Record) : Prop := ok r ∧ About g r w k ∧ gives r = true ∧ Covers r n ∧
  ∃ b, Through g ok r n b ∧ ∀ d, Ending S g ok w k d → Reaches S d r b → ∃ c, n = some c ∧ c.name ∈ known d
/-- From which place that is, for this record or with `none` for whatever they do from now on. -/
def from_ (w : Who) : Option Record → Option Nat | none => S.at_ w | some c => S.of_ c
/-- **They have this right because they stand in the first place, or stood there.** Whoever stands there now has it. Whoever stood there has it until somebody ends it who stood there later, and what that ending honours stays even then. Nobody else can end it. -/
def Keeps (w : Who) (k : Option Right) (n : Option Record) : Prop := ∃ m, from_ S w n = some m ∧
  ((∃ c, n = some c ∧ S.fixed c) ∨ ∀ j d, k = some j → Ending S g ok w j d → lvl S d < m → ∃ c, n = some c ∧ c.name ∈ known d)
end
/-- `r` claims no more than the permission `a` gave its maker. -/
def Within (r a : Record) : Prop := top S a ≤ lvl S r ∧ (past r = true → past a = true)
section
variable (g : Grouping) (T : Record → Prop)
/-- Which words from the first `m` heights count. Whether one does depends only on words from higher up. -/
def CountsTo : Nat → Record → Prop
  | 0, _ => False
  | m + 1, r => (T r ∧ ∃ w k, About g r w k) ∧ (Keeps S g (CountsTo m) r.who (some .manage) (some r) ∨ ∃ a, Stands S g (CountsTo m) r.who .manage (some r) a ∧ Within S r a)
/-- **This word about a right is in force.** `T` are the records of that part that are here. It was said from the first place, and nobody ended that who stood there later. Or a permission to manage stands for its maker, for this very word, and it stays within that. `counts_iff` says just that. -/
def Counts (r : Record) : Prop := CountsTo S g T (lvl S r + 1) r
/-- Its maker was once allowed to say it: from the first place, or by a permission that is here and that somebody was once allowed to give. -/
inductive Backed : Record → Prop where
  | first (r) (here : T r) (is : ∃ w k, About g r w k) (by_ : S.once r) : Backed r
  | under (r a) (here : T r) (is : ∃ w k, About g r w k) (to : About g a r.who .manage) (yes : gives a = true) (cites : CitedBy a (some r)) (within : Within S r a) (rest : Backed a) : Backed r
/-- This was made under a permission that somebody could once give, and that does not count. -/
def Fallen (w : Who) (k : Right) (n : Option Record) : Prop := ∃ r, Backed S g T r ∧ ¬ Counts S g T r ∧ About g r w k ∧ gives r = true ∧ CitedBy r n
/-- It was said or done from the first place once, or one permission that counts covers it, whether or not it holds. -/
def Granted (w : Who) (k : Right) (n : Option Record) : Prop := (∃ c, n = some c ∧ S.once c) ∨ (n = none ∧ ∃ m, S.at_ w = some m) ∨ ∃ r, Counts S g T r ∧ About g r w k ∧ gives r = true ∧ Covers r n
/-- An ending does not honour it. -/
def Ended (w : Who) (k : Right) (n : Option Record) : Prop := ∃ d, Ending S g (Counts S g T) w k d ∧ ∀ c, n = some c → c.name ∉ known d
/-- **Something here shuts this out.** An ending does not honour it, and a permission that counts covers it. Or all that it rests on is here (`R`), so nothing that is still on its way can help it, and an ending does not honour it, or it was made under something that has fallen, or it was said from the first place and whoever came next
    did not let it stay (`Ranks.Barred`). -/
def Barred (R : Prop) (w : Who) (k : Right) (n : Option Record) : Prop :=
  Ended S g T w k n ∧ Granted S g T w k n ∨ R ∧ (Ended S g T w k n ∨ Fallen S g T w k n ∨ ∃ c, n = some c ∧ S.once c ∧ S.of_ c = none)
/-- This word is about this right of `w`, or about the right to manage of somebody whose word decides, or could, whether `w` has it. -/
inductive Concerns (w : Who) (k : Right) : Record → Prop where
  | about (r) (is : About g r w k) : Concerns w k r
  | decides (r s) (is : About g r s.who .manage) (here : T s) (more : Concerns w k s) : Concerns w k r
/-- `w` has the right `x`, for `n`. A permission to read lets somebody look at what was deleted only if it says so. -/
def Has (w : Who) (n : Option Record) (x : Right) : Prop := Keeps S g (Counts S g T) w (g.of x) n ∨ ∃ k, g.of x = some k ∧ ∃ r, Stands S g (Counts S g T) w k n r ∧ (x = .recall → past r = true)
end

/-! ## What follows -/
section
variable {S : Succession} {g : Grouping}
theorem About.one {r : Record} {w v k j} (a : About g r w k) (b : About g r v j) : w = v ∧ k = j := by have := a.1.symm.trans b.1; cases this; exact ⟨rfl, rfl⟩
theorem lvl_of {r m} (e : S.of_ r = some m) (z : height r = 0) : lvl S r = m := by unfold lvl; rw [e]; simp [z]
theorem lvl_none {r} (e : S.of_ r = none) : lvl S r = S.len + height r := by unfold lvl; rw [e]
theorem lvl_low {r} (z : height r ≠ 0) : lvl S r = S.len + height r := by unfold lvl; split <;> simp [z]
/-- Whoever speaks from above all ordinary seats stands in the first place, or stood there. -/
theorem lvl_first {r} (l : lvl S r < S.len) : S.of_ r = some (lvl S r) := by
  cases e : S.of_ r with
  | none => rw [lvl_none e] at l; omega
  | some _ => by_cases z : height r = 0
              · rw [lvl_of e z]
              · rw [lvl_low z] at l; omega
variable (G : S.Good)
include G
theorem lower {r : Record} {w k} (o : About g r w k) (al : gives r = true) : lvl S r < top S r := by
  have := o.2.2 al
  cases e : S.of_ r with
  | none => rw [lvl_none e]; unfold top; omega
  | some m => by_cases z : height r = 0
              · rw [lvl_of e z]; have := G.of_lt e; unfold top; omega
              · rw [lvl_low z]; unfold top; omega
/-- Nobody speaks from higher up than where they stand. -/
theorem lvl_from {r m} (e : S.of_ r = some m) : m ≤ lvl S r := by
  by_cases z : height r = 0
  · rw [lvl_of e z]; exact Nat.le_refl _
  · rw [lvl_low z]; have := G.of_lt e; omega
omit G in
theorem GoesOn.about {r b : Record} {w k} (h : GoesOn g r b) (o : About g r w k) : About g b w k := ⟨h.2.1.1.trans o.1, h.2.1.2⟩
theorem goesOn_lower {r b : Record} {w k} (o : About g r w k) (h : GoesOn g r b) : lvl S b < top S r := Nat.lt_of_lt_of_le (lower G (h.about o) h.2.2.1) (Nat.add_le_add_left h.2.2.2.1 _)
theorem through_up {ok ok' : Record → Prop} {r b : Record} {n w k} (o : About g r w k) (s : ∀ q, lvl S q < top S r → About g q w k → ok q → ok' q) :
    Through g ok r n b → Through g ok' r n b := Or.imp id fun ⟨c, hb, h⟩ => ⟨c, s b (goesOn_lower G o h) (h.about o) hb, h⟩
/-- What a permission gives depends only on the words about that right from above the seat that it gives. -/
theorem stands_near {ok ok' : Record → Prop} {w k n a} (s : ∀ q, lvl S q < top S a → About g q w k → (ok q ↔ ok' q)) (x : Stands S g ok w k n a) : Stands S g ok' w k n a := by
  obtain ⟨ha, ab, al, cv, b, tb, all⟩ := x
  exact ⟨(s a (lower G ab al) ab).mp ha, ab, al, cv, b, through_up G ab (fun q l b => (s q l b).mp) tb, fun d hd en =>
    all d ⟨(s d en.1 hd.2.1).mpr hd.1, hd.2.1, hd.2.2.1, fun c hc abc alc ov => hd.2.2.2 c ((s c (Nat.lt_of_le_of_lt ov.2.1 en.1) abc).mp hc) abc alc ov⟩ en⟩
theorem stands_same {ok ok' : Record → Prop} {w k n a} (s : ∀ q, lvl S q < top S a → About g q w k → (ok q ↔ ok' q)) : Stands S g ok w k n a ↔ Stands S g ok' w k n a :=
  ⟨stands_near G s, stands_near G fun q l b => (s q l b).symm⟩
omit G in
theorem ending_same {ok ok' : Record → Prop} {w k d} (s : ∀ q, About g q w k → (ok q ↔ ok' q)) : Ending S g ok w k d ↔ Ending S g ok' w k d :=
  ⟨fun ⟨a, b, c, e⟩ => ⟨(s d b).mp a, b, c, fun q hq aq => e q ((s q aq).mpr hq) aq⟩, fun ⟨a, b, c, e⟩ => ⟨(s d b).mpr a, b, c, fun q hq aq => e q ((s q aq).mp hq) aq⟩⟩
omit G in
/-- What somebody has from the first place depends only on endings of it from higher up. -/
theorem keeps_near {ok ok' : Record → Prop} {w k n} (s : ∀ m, from_ S w n = some m → ∀ j, k = some j → ∀ q, lvl S q < m → About g q w j → (ok q ↔ ok' q)) (x : Keeps S g ok w k n) : Keeps S g ok' w k n := by
  obtain ⟨m, e, c⟩ := x
  refine ⟨m, e, c.imp id fun all j d ej hd l => all j d ej ?_ l⟩
  have s := s m e j ej
  exact ⟨(s d l hd.2.1).mpr hd.1, hd.2.1, hd.2.2.1, fun c hc abc alc ov => hd.2.2.2 c ((s c (Nat.lt_of_le_of_lt ov.2.1 l) abc).mp hc) abc alc ov⟩
omit G in
theorem keeps_same {ok ok' : Record → Prop} {w k n} (s : ∀ m, from_ S w n = some m → ∀ j, k = some j → ∀ q, lvl S q < m → About g q w j → (ok q ↔ ok' q)) : Keeps S g ok w k n ↔ Keeps S g ok' w k n :=
  ⟨keeps_near s, keeps_near fun m e j ej q l a => (s m e j ej q l a).symm⟩
/-- For a record of its own the number is at most how high it was said from. -/
theorem keeps_own {ok ok' : Record → Prop} {r : Record} {k} (s : ∀ q, lvl S q < lvl S r → ∀ j, k = some j → About g q r.who j → (ok q ↔ ok' q)) : Keeps S g ok r.who k (some r) ↔ Keeps S g ok' r.who k (some r) :=
  keeps_same fun _ e j ej q l a => s q (Nat.lt_of_lt_of_le l (lvl_from G e)) j ej a
theorem counts_to {T : Record → Prop} : ∀ m r, lvl S r < m → (CountsTo S g T m r ↔ Counts S g T r) := by
  have both : ∀ l m m' r, lvl S r < l → lvl S r < m → lvl S r < m' → CountsTo S g T m r → CountsTo S g T m' r := by
    intro l; induction l with
    | zero => exact fun _ _ _ a => absurd a (Nat.not_lt_zero _)
    | succ l ih =>
      intro m m' r a b b' c
      cases m with | zero => cases c | succ m => cases m' with | zero => cases Nat.not_lt_zero _ b' | succ m' =>
      refine ⟨c.1, c.2.imp (fun x => (keeps_own G fun q lt _ _ _ => ?_).mp x) fun ⟨a', st, wi⟩ => ⟨a', stands_near G (fun q lt _ => ?_) st, wi⟩⟩
      · exact ⟨ih m m' q (by omega) (by omega) (by omega), ih m' m q (by omega) (by omega) (by omega)⟩
      · have := wi.1
        exact ⟨ih m m' q (by omega) (by omega) (by omega), ih m' m q (by omega) (by omega) (by omega)⟩
  exact fun m r a => ⟨both (lvl S r + 1) _ _ r (by omega) a (by omega), both (lvl S r + 1) _ _ r (by omega) (by omega) a⟩
/-- **What it is for a word to count, in one sentence.** -/
theorem counts_iff {T : Record → Prop} {r : Record} :
    Counts S g T r ↔ (T r ∧ ∃ w k, About g r w k) ∧ (Keeps S g (Counts S g T) r.who (some .manage) (some r) ∨ ∃ a, Stands S g (Counts S g T) r.who .manage (some r) a ∧ Within S r a) := by
  refine and_congr .rfl (or_congr (keeps_own G fun q lt _ _ _ => counts_to G _ q lt) (exists_congr fun a => and_congr_left fun wi => ?_))
  exact stands_same G fun q lt _ => counts_to G _ q (Nat.lt_of_lt_of_le lt wi.1)
omit G in
theorem Counts.here {T : Record → Prop} {r} (c : Counts S g T r) : T r := c.1.1
omit G in
theorem Counts.is {T : Record → Prop} {r} (c : Counts S g T r) : ∃ w k, About g r w k := c.1.2
omit G in
theorem Backed.here {T : Record → Prop} {r} (b : Backed S g T r) : T r := by cases b <;> assumption
omit G in
/-- By going up from height to height. -/
theorem byHeight {P : Record → Prop} (step : ∀ r, (∀ q, lvl S q < lvl S r → P q) → P r) (r : Record) : P r := (measure (lvl S)).wf.induction r step
/-- Nobody but whoever stands in the first place, or stood there, speaks from above all seats. -/
theorem spoken {T : Record → Prop} {r} (c : Counts S g T r) (z : lvl S r ≤ S.len) : ∃ m, S.of_ r = some m := by
  rcases (counts_iff G).mp c |>.2 with ⟨m, e, _⟩ | ⟨a, st, wi⟩
  · exact ⟨m, e⟩
  · have := wi.1; have := lower G st.2.1 st.2.2.1; have h := st.2.1.2.2 st.2.2.1; unfold top at *; exact absurd z (by omega)
/-- A word from the first place sets aside every ending that it names. -/
theorem first_lifts {r d : Record} (f : S.of_ r = some 0) (hz : height r = 0) (m : d.name ∈ r.heard) : Lifts S r d := by
  have z := lvl_of f hz
  refine ⟨m, by rw [z]; exact Nat.zero_le _, ?_⟩
  rcases Nat.eq_zero_or_pos (lvl S d) with e | lt
  · exact .inl (G.same f (by have := lvl_first (S := S) (r := d) (by rw [e]; exact Nat.lt_of_le_of_lt (Nat.zero_le _) (G.of_lt f)); rwa [e] at this))
  · exact .inr (by rw [z]; exact lt)
omit G in
theorem backed_mono {T T' : Record → Prop} (m : ∀ r, T r → T' r) {r} (b : Backed S g T r) : Backed S g T' r := by
  induction b with
  | first r hr is f => exact .first r (m r hr) is f
  | under r a hr is to yes ci wi _ ih => exact .under r a (m r hr) is to yes ci wi ih
/-- Whatever lies between the words that count and all that are here leaves the same ones counting. -/
theorem between {T U : Record → Prop} (less : ∀ r, U r → T r) (all : ∀ r, Counts S g T r → U r) : ∀ r, Counts S g U r ↔ Counts S g T r := by
  refine byHeight (S := S) fun r ih => ?_
  have st : ∀ a, Within S r a → (Stands S g (Counts S g U) r.who .manage (some r) a ↔ Stands S g (Counts S g T) r.who .manage (some r) a) := fun a wi =>
    stands_same G fun q lt _ => ih q (Nat.lt_of_lt_of_le lt wi.1)
  have ke : Keeps S g (Counts S g U) r.who (some .manage) (some r) ↔ Keeps S g (Counts S g T) r.who (some .manage) (some r) := keeps_own G fun q lt _ _ _ => ih q lt
  constructor
  · intro c; rw [counts_iff G] at c ⊢; exact ⟨⟨less r c.1.1, c.1.2⟩, c.2.imp ke.mp fun ⟨a, x, wi⟩ => ⟨a, (st a wi).mp x, wi⟩⟩
  · intro c; have here := all r c; rw [counts_iff G] at c ⊢; exact ⟨⟨here, c.1.2⟩, c.2.imp ke.mpr fun ⟨a, x, wi⟩ => ⟨a, (st a wi).mpr x, wi⟩⟩
theorem counts_only {T U : Record → Prop} (s : ∀ r w k, About g r w k → (T r ↔ U r)) (r) : Counts S g T r ↔ Counts S g U r := by
  -- Only words about rights matter.
  have one : ∀ {T U : Record → Prop}, (∀ r w k, About g r w k → (T r ↔ U r)) → ∀ r, Counts S g T r ↔ Counts S g (fun r => T r ∧ U r) r := fun s r =>
    (between G (fun _ => And.left) (fun r c => ⟨c.here, (s r _ _ c.is.choose_spec.choose_spec).mp c.here⟩) r).symm
  exact (one s r).trans (((one (fun r w k a => (s r w k a).symm) r).trans (by rw [show (fun r => U r ∧ T r) = fun r => T r ∧ U r from funext fun _ => propext And.comm])).symm)
omit G in
theorem backed_only {T U : Record → Prop} (s : ∀ r w k, About g r w k → T r → U r) {r} (b : Backed S g T r) : Backed S g U r := by
  induction b with
  | first r hr is f => exact .first r (s r _ _ is.choose_spec.choose_spec hr) is f
  | under r a hr is to yes ci wi _ ih => exact .under r a (s r _ _ is.choose_spec.choose_spec hr) is to yes ci wi ih

/-! ### One word more, that changes nothing about who stands first -/

omit G in
theorem more_but {T : Record → Prop} {s q} (ne : q ≠ s) : Ranks.more s T q ↔ T q := or_iff_right ne
open Ranks (more)
/-- **Nobody touches what comes from as high up as they stand, or higher**, whether they give or end a right. -/
theorem above_stays {T : Record → Prop} {r} : ∀ q, q ≠ r → lvl S q ≤ lvl S r → (Counts S g (more r T) q ↔ Counts S g T q) := by
  refine byHeight (S := S) fun q ih ne le => ?_
  rw [counts_iff G, counts_iff G, more_but ne]
  refine and_congr .rfl (or_congr (keeps_own G fun c lt _ _ _ => ih c lt (fun e => by subst e; omega) (by omega)) (exists_congr fun a => and_congr_left fun wi => stands_same G fun c lt _ => ?_))
  have : lvl S c < lvl S q := Nat.lt_of_lt_of_le lt wi.1
  exact ih c this (fun e => by subst e; omega) (by omega)
theorem above_stands {T : Record → Prop} {r a : Record} {w k n} (le : top S a ≤ lvl S r) : Stands S g (Counts S g (more r T)) w k n a ↔ Stands S g (Counts S g T) w k n a :=
  stands_same G fun q lt _ => above_stays G q (fun e => by subst e; omega) (by omega)
/-- What does not count changes nothing. -/
theorem idle {T : Record → Prop} {r} (no : ¬ Counts S g (more r T) r) (q) : Counts S g (more r T) q ↔ Counts S g T q :=
  (between G (fun _ => .inr) (fun s c => c.here.resolve_left fun e => by subst e; exact no c) q).symm
/-- A word that is about no right changes nothing. -/
theorem aside {T : Record → Prop} {r} (no : target g r = none) (q) : Counts S g (more r T) q ↔ Counts S g T q :=
  idle G (fun c => by obtain ⟨w, k, a⟩ := c.is; rw [a.1] at no; cases no) q
omit G in
theorem aside_backed {T : Record → Prop} {r} (no : target g r = none) (q) : Backed S g (more r T) q ↔ Backed S g T q :=
  ⟨backed_only (fun s w k a m => m.resolve_left fun e => by subst e; rw [a.1] at no; cases no), backed_mono fun _ => .inr⟩
section
/- One more word that is neither about this right of `w`, nor about anybody whose word decides whether they have it. -/
variable {T : Record → Prop} {r : Record} {w : Who} {k : Right} (far : ¬ Concerns g (more r T) w k r)
include far
theorem counts_far : ∀ q, Concerns g (more r T) w k q → (Counts S g (more r T) q ↔ Counts S g T q) := by
  refine byHeight (S := S) fun q ih c => ?_
  have ne : q ≠ r := fun e => far (e ▸ c)
  rw [counts_iff G, counts_iff G, more_but ne]
  refine and_congr_right fun here => or_congr (keeps_own G fun x l j ej ab => ?_) (exists_congr fun a => and_congr_left fun wi => stands_same G fun x l ab => ?_)
  · cases ej; exact ih x l (.decides x q ab (.inr here.1) c)
  · exact ih x (Nat.lt_of_lt_of_le l wi.1) (.decides x q ab (.inr here.1) c)
theorem backed_far : ∀ q, Concerns g (more r T) w k q → (Backed S g (more r T) q ↔ Backed S g T q) := by
  refine byHeight (S := S) fun q ih c => ?_
  have ne : q ≠ r := fun e => far (e ▸ c)
  refine ⟨fun b => ?_, backed_mono fun _ => .inr⟩
  cases b with
  | first _ here is by_ => exact .first q ((more_but ne).mp here) is by_
  | under _ a here is to yes ci wi rest =>
    exact .under q a ((more_but ne).mp here) is to yes ci wi ((ih a (Nat.lt_of_lt_of_le (lower G to yes) wi.1) (.decides a q to here c)).mp rest)
end
omit G in
/-- What is about a right is a word. -/
theorem about_word {r : Record} {w k} (a : About g r w k) : r.isWord := by
  have e := a.1; unfold target at e; split at e <;> first | exact ⟨_, ‹_›⟩ | cases e
omit G in
/-- What was once allowed was so without this word, if it was not made under it. -/
theorem backed_untraced {T : Record → Prop} {s} : ∀ {q}, Backed S g (more s T) q → q ≠ s → ¬ Ranks.Traced T s q → Backed S g T q := by
  intro q b; induction b with
  | first q hq is f => exact fun ne _ => .first q ((more_but ne).mp hq) is f
  | under q a hq is to yes ci wi rest ih =>
      intro ne no
      have na : a ≠ s := fun e => no (.own q (e ▸ ci q rfl))
      exact .under q a ((more_but ne).mp hq) is to yes ci wi (ih na fun t => no (.on q a ((more_but na).mp rest.here) (about_word to) (ci q rfl) t))

/-! ### Who holds what depends only on the words about that right that count, and on those that once could -/

section
variable {T U : Record → Prop} {w : Who} {k : Right} (c : ∀ q, About g q w k → (Counts S g T q ↔ Counts S g U q))
include c
theorem stands_eq (n a) : Stands S g (Counts S g T) w k n a ↔ Stands S g (Counts S g U) w k n a := stands_same G fun q _ ab => c q ab
omit G in
theorem granted_near (n) : Granted S g T w k n ↔ Granted S g U w k n := or_congr .rfl (or_congr .rfl (exists_congr fun q => Iff.intro (fun ⟨x, y, z⟩ => ⟨(c q y).mp x, y, z⟩) fun ⟨x, y, z⟩ => ⟨(c q y).mpr x, y, z⟩))
omit G in
theorem barred_near {R R' : Prop} (b : ∀ q j, About g q w j → (Backed S g T q ↔ Backed S g U q)) (rr : R ↔ R') (n) : Barred S g T R w k n ↔ Barred S g U R' w k n := by
  have f : Fallen S g T w k n ↔ Fallen S g U w k n := exists_congr fun q =>
    Iff.intro (fun ⟨x, y, z, u⟩ => ⟨(b q k z).mp x, fun t => y ((c q z).mpr t), z, u⟩) fun ⟨x, y, z, u⟩ => ⟨(b q k z).mpr x, fun t => y ((c q z).mp t), z, u⟩
  unfold Barred Ended; simp only [ending_same c, f, granted_near c, rr]
theorem has_near (x) (kx : g.of x = some k) (n) : Has S g T w n x ↔ Has S g U w n x := by
  have ke : Keeps S g (Counts S g T) w (g.of x) n ↔ Keeps S g (Counts S g U) w (g.of x) n := keeps_same fun _ _ j ej q _ a => by rw [kx] at ej; cases ej; exact c q a
  unfold Has; rw [ke]; simp only [kx, Option.some.injEq, exists_eq_left', stands_eq G c]
end
omit G in
theorem has_all {T U : Record → Prop} (c : ∀ q, Counts S g T q ↔ Counts S g U q) (w n x) : Has S g T w n x ↔ Has S g U w n x := by
  have : Counts S g T = Counts S g U := funext fun q => propext (c q)
  unfold Has; rw [this]
omit G in
/-- Where nothing can end a right, whoever stands first has it alone, and those who stood there. -/
theorem keeps_free {ok ok' : Record → Prop} {w n} : Keeps S g ok w none n ↔ Keeps S g ok' w none n := exists_congr fun _ => and_congr_right fun _ => or_congr .rfl ⟨fun _ _ _ e => (nomatch e), fun _ _ _ e => (nomatch e)⟩
end
end Placed
end Ecrdt.One
