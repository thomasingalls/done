import Page
import Quick
/-! The quick library, with a page that is kept and word of what changed.
    After an arrival it asks its tables again only about the names that the arrival can concern. It compares what there is to show there with what it told
    last, and tells the difference. `Device.take` is the method. `still_take` proves that under no other name anything has changed.
    `tells` is APP-10: whatever application had what was shown before, once it has done what it is told, in order, it has what is shown now. `tells_only`
    says that nothing is told that did not change, and nothing twice. `always` says that an application which began with nothing has what the model shows,
    whatever arrived in whatever order. `ask` and those after it say how many names are asked about. For one more letter it is one (`ask_letter`).

    Nothing is assumed about names, except in `tidy_quiet` and in those that say what is asked about, `ask` aside. -/
namespace Ecrdt.Quick
open Model (on wellMade lockOf verdict)
namespace Told

/-! ## What there is to show, going by the tables -/

/-- These in order, each once. Nearly always there is one or none. -/
def few : List Nat → List Nat
  | [] => []
  | [a] => [a]
  | l => sorted l
/-- Every ground there is, and every verdict. -/
def everyWhy : List Why := [.elsewhere, .malformed, .falseClaim, .notAllowed, .restsOnRefused, .noPermissionYet, .missing]
def everyVerdict : List Verdict := .accepted :: everyWhy.map .refused ++ everyWhy.map .waiting
/-- The names that an act bears on: its own, what it was typed in, and what it hides, erases or brings back. -/
def bears (x : Edit) : List Name := x.name :: (x.needs ++ x.hides ++ x.erases ++ x.returns)
/-- Those of them under which something else can be there to show, once the act or its verdict is new. What is typed in an item can only bring it back on view,
    and a deletion can only hide it. So the one matters while the item is hidden, and the other while it is on view, going by how each item looked before.
    If something that counted counts no longer (`lost`), it is the other way round, and then it is asked about both. -/
def stirs (was : Name → Cell) (lost : Bool) (x : Edit) : List Name :=
  x.name :: (x.erases ++ x.returns ++ (x.needs.filter fun n => lost || was n == .hidden) ++ x.hides.filter fun n => lost || was n == .present)
end Told
namespace Tables
open Told (Look few everyVerdict stirs)
variable (t : Tables)
/-- What there is to show under this name to `me`. -/
def look (me : Who) (n : Name) : Look :=
  let all := t.acts.at n
  let made := all.filter fun q => q.1.makes && q.2 == .accepted
  let cell := t.cell n
  let seen := cell == .present
  { cell
    on := if seen then few (made.map (·.1.part)) else []
    shows := if seen then few ((made.flatMap fun q => t.contents.at (n, q.1.lock)).map (·.1)) else []
    credits := few (made.map (·.1.author))
    mine := match all with
      | [(x, v)] => if x.author == me then [v] else []
      | l => everyVerdict.filter fun v => l.any fun q => q.1.author == me && q.2 == v }

/-! ### Which names to ask about

    After an arrival something else can be there to show only under these names: those that new content is for, and those that `stirs` lists for an act which
    is new or whose verdict changed. The tables note such acts in `fresh` while they are written down.
    There is one more way. A rule may come that something here had heard of before. It can show that somebody went on past a deletion, or did not, although no
    verdict changes (`late_matters`). But nobody can have gone past a deletion that was never refused. So then it is asked about what was deleted in that part
    by people who were ever refused there, and by deletions that rest on something. If two acts share a name, those that rest on something are asked about
    after every arrival. Items in which nobody typed, and that nobody brought back, are left out. Whoever hears things in order never meets any of this. -/

/-- The items that this new content is for. This is asked before it is written down. -/
def filled (l : List Fact) : List Name := l.filterMap fun
  | .content n c s => if t.here.contains (.content n c s) then none else some n
  | _ => none
/-- The parts in which there is a rule now that something here had heard of already: an act that cites it or lists it, or a rule. This is asked before it
    is written down as well. If another rule came under the same name before, that counts too. -/
def late (l : List Fact) : List Part := few <| l.filterMap fun
  | .rule r => if r.doc == home && on r r.part && !t.here.contains (.rule r) && (t.heard r.part r.name || (t.citers.at r.name).any (·.part == r.part) ||
      (t.lacking.at r.name).any (fun y => y.part == r.part && y.heard.contains r.name) || (t.lackingRule.at r.name).any (·.part == r.part)) then some r.part else none
  | _ => none
/-- The deleted items whose deletion somebody may have gone past, or not, going by such a rule or by an act whose name was taken. This is asked afterwards. -/
def doubtful (late : List Part) : List Name :=
  ((late.flatMap fun p => (t.refused.at p).flatMap fun w => t.cutters.at (w, p)) ++
    if late.isEmpty && !t.twice then [] else t.leaning.filter fun x => t.twice || late.contains x.part).flatMap fun x =>
  if t.counts x then x.hides.filter fun n => !(t.needers.at n).isEmpty || !(t.returners.at n).isEmpty else []
/-- The names to ask about, in order. `was` says how each item looked before. -/
def asks (was : Name → Cell) (filled : List Name) (late : List Part) : List Name :=
  sorted (filled ++ (t.fresh.flatMap fun (n, had) => (t.acts.at n).flatMap fun q => stirs was (had && q.2 != .accepted) q.1) ++ t.doubtful late)
/-- The items that are erased for good, but for the owner's own words. Only their content can go when the device of `me` is tidied up. -/
def leaves (me : Who) : List Name := t.gone.toList.filter fun n => !t.ownWords me n
end Tables
namespace Told

/-! ### Two looks that say the same are the same -/

theorem mem_few {n : Nat} : ∀ {l : List Nat}, n ∈ few l ↔ n ∈ l
  | [] | [_] => Iff.rfl
  | _ :: _ :: _ => by unfold few; exact mem_sorted
theorem few_sorted : ∀ l : List Nat, (few l).Pairwise (· < ·)
  | [] => .nil
  | [_] => List.pairwise_singleton ..
  | _ :: _ :: _ => names_sorted _
theorem mem_every (v : Verdict) : v ∈ everyVerdict := by
  cases v with | accepted => decide | refused w | waiting w => cases w <;> decide
/-- Written at more length: of all verdicts, those that one's own acts of this name have. -/
theorem mine_eq (t : Tables) (me n) : (t.look me n).mine = everyVerdict.filter fun v => (t.acts.at n).any fun q => q.1.author == me && q.2 == v := by
  unfold Tables.look; dsimp only; split
  · rename_i x v e
    rw [e]; simp only [List.any_cons, List.any_nil, Bool.or_false]
    cases x.author == me with
    | false => simp
    | true => simp only [Bool.true_and]; cases v with | accepted => decide | refused w | waiting w => cases w <;> decide
  · rfl
section
variable {t : Tables} {h : List Fact} (i : Fits t h)
include i
theorem mem_verdicts {n : Name} {q : Edit × Verdict} : q ∈ t.acts.at n ↔ Said h q.1 ∧ q.1.name = n ∧ q.2 = verdict h q.1 := by
  obtain ⟨x, v⟩ := q
  constructor
  · intro m; have s := (i.acts.acts n x).mp (List.mem_map.mpr ⟨_, m, rfl⟩); exact ⟨s.1, s.2, i.right n x v m⟩
  · intro ⟨sx, nx, e⟩
    obtain ⟨⟨_, w⟩, m, e'⟩ := List.mem_map.mp ((i.acts.acts n x).mpr ⟨sx, nx⟩)
    cases e'; rename_i x; rw [show v = _ from e, ← i.right n x w m]; exact m
/-- What there is to show under one name, in the words of the model. -/
theorem look_iff (me n) : let k := t.look me n
    k.cell = Model.cell h n ∧ (∀ p, p ∈ k.on ↔ n ∈ Model.page h p) ∧ (∀ c, c ∈ k.shows ↔ Model.shows h n c = true) ∧
      (∀ w, w ∈ k.credits ↔ Model.credits h n w = true) ∧ ∀ v, v ∈ k.mine ↔ ∃ x, Said h x ∧ x.name = n ∧ x.author = me ∧ verdict h x = v := by
  have cell : t.cell n = Model.cell h n := i.cell n
  refine ⟨cell, fun p => ?_, fun c => ?_, fun w => ?_, fun v => ?_⟩
  · unfold Tables.look; dsimp only; rw [cell, Model.mem_page]
    split
    · rename_i c
      rw [mem_few, and_iff_right (beq_iff_eq.mp c)]
      simp only [List.mem_map, List.mem_filter, mem_verdicts i, Bool.and_eq_true, beq_iff_eq, ← Model.accepted_iff]
      exact ⟨fun ⟨q, ⟨⟨a, b, c⟩, d, e⟩, f⟩ => ⟨q.1, a, b, d, f, c ▸ e⟩, fun ⟨x, a, b, d, f, e⟩ => ⟨(x, _), ⟨⟨a, b, rfl⟩, d, e⟩, f⟩⟩
    · rename_i c; simp only [List.not_mem_nil, false_iff, not_and]; exact fun q => absurd (beq_iff_eq.mpr q) c
  · unfold Tables.look Model.shows; dsimp only; rw [cell]
    split
    · rename_i c'
      rw [mem_few, c', Bool.true_and, Model.holds_iff]
      simp only [List.mem_map, List.mem_flatMap, List.mem_filter, mem_verdicts i, Bool.and_eq_true, beq_iff_eq, i.contents, ← Model.accepted_iff]
      exact ⟨fun ⟨q, ⟨z, ⟨⟨a, b, c⟩, d, e⟩, l, m⟩, f⟩ => ⟨q.2, f ▸ m, z.1, a, b, d, f ▸ l.symm, c ▸ e⟩,
        fun ⟨s, m, x, a, b, d, l, e⟩ => ⟨(c, s), ⟨(x, _), ⟨⟨a, b, rfl⟩, d, e⟩, l.symm, m⟩, rfl⟩⟩
    · rename_i c'; rw [Bool.not_eq_true] at c'; rw [c']; simp
  · unfold Tables.look; dsimp only
    rw [mem_few]; unfold Model.credits; rw [Model.made_iff]
    simp only [List.mem_map, List.mem_filter, mem_verdicts i, Bool.and_eq_true, beq_iff_eq, Model.ok]
    exact ⟨fun ⟨q, ⟨⟨a, b, c⟩, d, e⟩, f⟩ => ⟨q.1, a, b, d, c ▸ e, f⟩, fun ⟨x, a, b, d, e, f⟩ => ⟨(x, _), ⟨⟨a, b, rfl⟩, d, e⟩, f⟩⟩
  · rw [mine_eq, List.mem_filter, and_iff_right (mem_every v), List.any_eq_true]
    simp only [mem_verdicts i, Bool.and_eq_true, beq_iff_eq]
    exact ⟨fun ⟨q, ⟨a, b, c⟩, d, e⟩ => ⟨q.1, a, b, d, c ▸ e⟩, fun ⟨x, a, b, d, e⟩ => ⟨(x, _), ⟨a, b, rfl⟩, d, e⟩⟩
end
/-- Each list is in order, so two looks that say the same are the same. -/
theorem look_ext {t t' : Tables} {me n} (cell : (t'.look me n).cell = (t.look me n).cell) (on : ∀ p, p ∈ (t'.look me n).on ↔ p ∈ (t.look me n).on)
    (shows : ∀ c, c ∈ (t'.look me n).shows ↔ c ∈ (t.look me n).shows) (credits : ∀ w, w ∈ (t'.look me n).credits ↔ w ∈ (t.look me n).credits)
    (mine : ∀ v, v ∈ (t'.look me n).mine ↔ v ∈ (t.look me n).mine) : t'.look me n = t.look me n := by
  have up : ∀ {t : Tables}, (t.look me n).on.Pairwise (· < ·) ∧ (t.look me n).shows.Pairwise (· < ·) ∧ (t.look me n).credits.Pairwise (· < ·) := by
    intro t; unfold Tables.look; dsimp only
    exact ⟨by split <;> first | exact few_sorted _ | exact .nil, by split <;> first | exact few_sorted _ | exact .nil, few_sorted _⟩
  have mine : (t'.look me n).mine = (t.look me n).mine := by
    rw [mine_eq, mine_eq] at mine ⊢
    refine List.filter_congr fun v _ => ?_
    have := mine v; rw [List.mem_filter, List.mem_filter, and_iff_right (mem_every v), and_iff_right (mem_every v)] at this
    exact Bool.eq_iff_iff.mpr this
  have on := same_sorted up.1 up.1 on
  have shows := same_sorted up.2.1 up.2.1 shows
  have credits := same_sorted up.2.2 up.2.2 credits
  generalize t'.look me n = l at *; generalize t.look me n = l' at *
  cases l; cases l'; simp only at cell on shows credits mine; rw [cell, on, shows, credits, mine]
/-- So there is the same to show where the same acts of this name are here, with the same verdicts, the item looks alike, and there is the same content for it
    if it is on view. -/
theorem look_same {t t' : Tables} {h k : List Fact} (i : Fits t h) (j : Fits t' k) (me) {n} (acts : ∀ x, x.name = n → (Said k x ↔ Said h x))
    (verdicts : ∀ x, Said h x → x.name = n → verdict k x = verdict h x) (cell : Model.cell k n = Model.cell h n)
    (contents : Model.cell h n = .present → ∀ c s, Fact.content n c s ∈ k ↔ Fact.content n c s ∈ h) : t'.look me n = t.look me n := by
  have a := look_iff i me n
  have b := look_iff j me n
  have near : ∀ {p q : Edit → Prop}, (∀ x, verdict k x = verdict h x → (p x ↔ q x)) →
      ((∃ x, Said k x ∧ x.name = n ∧ p x) ↔ ∃ x, Said h x ∧ x.name = n ∧ q x) :=
    fun {p q} e => exists_congr fun x => ⟨fun ⟨s, nx, r⟩ => have s := (acts x nx).mp s; ⟨s, nx, (e x (verdicts x s nx)).mp r⟩,
      fun ⟨s, nx, r⟩ => ⟨(acts x nx).mpr s, nx, (e x (verdicts x s nx)).mpr r⟩⟩
  have good : ∀ {x}, verdict k x = verdict h x → (Good k x ↔ Good h x) := fun e => by rw [← Model.accepted_iff, ← Model.accepted_iff, e]
  refine look_ext (by rw [b.1, a.1, cell]) (fun p => ?_) (fun c => ?_) (fun w => ?_) fun v => ?_
  · rw [b.2.1, a.2.1, Model.mem_page, Model.mem_page, cell]; exact and_congr_right fun _ => near fun x e => by rw [good e]
  · rw [b.2.2.1, a.2.2.1]; unfold Model.shows
    rw [Bool.and_eq_true, Bool.and_eq_true, cell, Model.holds_iff, Model.holds_iff]
    exact and_congr_right fun p => exists_congr fun s => and_congr (contents (beq_iff_eq.mp p) c s) (near fun x e => by rw [good e])
  · rw [b.2.2.2.1, a.2.2.2.1]; unfold Model.credits; rw [Model.made_iff, Model.made_iff]; exact near fun x e => by unfold Model.ok; rw [e]
  · rw [b.2.2.2.2, a.2.2.2.2]; exact near fun x e => by rw [e]

/-! ### Whatever is not asked about has not changed -/

/-- Something here has heard of this rule, or there is one of the same name. -/
def Foretold (h : List Fact) (p : Part) (r : Rule) : Prop :=
  (∃ s, Ruled h s ∧ s.On p ∧ s.name = r.name) ∨ (∃ y, Said h y ∧ y.part = p ∧ r.name ∈ y.told) ∨ ∃ s, Ruled h s ∧ s.On p ∧ r.name ∈ s.heard
/-- The author of `x` was refused the right to change that part, at some time. -/
def EverRefused (h : List Fact) (x : Edit) : Prop := ∃ d, Ruled h d ∧ About d x.author x.part .write ∧ d.allow = false
/-- `n` is one of the names in `stirs`, for an act that counts. -/
def Stirs (h : List Fact) (x : Edit) (n : Name) : Prop :=
  x.name = n ∨ n ∈ x.erases ∨ n ∈ x.returns ∨ (n ∈ x.needs ∧ Model.cell h n = .hidden) ∨ n ∈ x.hides ∧ Model.cell h n = .present
theorem mem_stirs {was : Name → Cell} {lost : Bool} {x : Edit} {n : Name} : n ∈ stirs was lost x ↔
    x.name = n ∨ n ∈ x.erases ∨ n ∈ x.returns ∨ (n ∈ x.needs ∧ (lost = true ∨ was n = .hidden)) ∨ n ∈ x.hides ∧ (lost = true ∨ was n = .present) := by
  unfold stirs; simp only [List.mem_cons, List.mem_append, List.mem_filter, Bool.or_eq_true, beq_iff_eq, or_assoc, eq_comm (a := n)]
section
variable {t : Tables} {h : List Fact} (i : Fits t h)
include i
/-- In the words of the model: the item was deleted by such a deletion, which counts, and somebody typed in it or brought it back. -/
theorem mem_doubtful {b : List Part} {n : Name} : n ∈ t.doubtful b ↔ ∃ x, Said h x ∧ Good h x ∧ n ∈ x.hides ∧
    ((x.part ∈ b ∧ EverRefused h x) ∨ x.needs ≠ [] ∧ (t.twice = true ∨ x.part ∈ b)) ∧ ∃ y, Said h y ∧ (n ∈ y.needs ∨ n ∈ y.returns) := by
  have ever : ∀ {w p}, w ∈ t.refused.at p ↔ ∃ d, Ruled h d ∧ About d w p .write ∧ d.allow = false := fun {w p} => by
    rw [i.rules.refused]
    constructor
    · intro ne; obtain ⟨q, m⟩ := List.exists_mem_of_ne_nil _ ne; obtain ⟨d, _, q⟩ := ((i.rules.rights w p .write).no q).mp m; exact ⟨d, q⟩
    · intro ⟨d, q⟩ e; have := ((i.rules.rights w p .write).no (hold d)).mpr ⟨d, rfl, q⟩; rw [e] at this; cases this
  have lean : ∀ x, x ∈ (if (b.isEmpty && !t.twice) = true then [] else t.leaning.filter fun x => t.twice || b.contains x.part) ↔
      (Said h x ∧ x.hides ≠ [] ∧ x.needs ≠ []) ∧ (t.twice = true ∨ x.part ∈ b) := fun x => by
    split
    · rename_i e; rw [Bool.and_eq_true, Bool.not_eq_true', List.isEmpty_iff] at e; simp [e]
    · rw [List.mem_filter, i.acts.leaning]; simp only [Bool.or_eq_true, List.contains_iff_mem]
  have used : (!(t.needers.at n).isEmpty || !(t.returners.at n).isEmpty) = true ↔ ∃ y, Said h y ∧ (n ∈ y.needs ∨ n ∈ y.returns) := by
    have some : ∀ l : List Edit, (!l.isEmpty) = true ↔ ∃ y, y ∈ l := fun l => by cases l <;> simp
    rw [Bool.or_eq_true, some, some]; simp only [i.acts.needers, i.acts.returners, and_or_left, exists_or]
  unfold Tables.doubtful
  simp only [List.mem_flatMap, List.mem_append, lean, i.acts.cutters, ever, EverRefused, Prod.mk.injEq]
  refine exists_congr fun x => ?_
  constructor
  · rintro ⟨m, c⟩
    have sx : Said h x := m.elim (fun ⟨_, _, _, _, s, _⟩ => s) (·.1.1)
    split at c
    · rename_i o; rw [i.counts sx, Model.ok_iff] at o
      obtain ⟨hx, u⟩ := List.mem_filter.mp c
      exact ⟨sx, o, hx, m.imp (fun ⟨_, pb, _, r, _, _, e, e'⟩ => by subst e e'; exact ⟨pb, r⟩) fun q => ⟨q.1.2.2, q.2⟩, used.mp u⟩
    · cases c
  · rintro ⟨sx, g, hx, q, u⟩
    have ne : x.hides ≠ [] := fun e => by rw [e] at hx; cases hx
    exact ⟨q.imp (fun ⟨pb, r⟩ => ⟨_, pb, _, r, sx, ne, rfl, rfl⟩) fun q => ⟨⟨sx, ne, q.1⟩, q.2⟩,
      by rw [ite_eq_left ((i.counts sx).trans ((Model.ok_iff ..).mpr g))]; exact List.mem_filter.mpr ⟨hx, used.mpr u⟩⟩
theorem mem_asks {was : Name → Cell} {a : List Name} {b : List Part} {n : Name} : n ∈ t.asks was a b ↔
    n ∈ a ∨ (∃ x had, Said h x ∧ (x.name, had) ∈ t.fresh ∧ n ∈ stirs was (had && verdict h x != .accepted) x) ∨ n ∈ t.doubtful b := by
  unfold Tables.asks
  rw [mem_sorted, List.mem_append, List.mem_append, or_assoc]
  refine or_congr Iff.rfl (or_congr ?_ Iff.rfl)
  simp only [List.mem_flatMap, mem_verdicts i]
  exact ⟨fun ⟨⟨_, had⟩, m, q, ⟨s, e, v⟩, b⟩ => ⟨q.1, had, s, e ▸ m, v ▸ b⟩, fun ⟨x, had, s, m, b⟩ => ⟨_, m, (x, verdict h x), ⟨s, rfl, rfl⟩, b⟩⟩
theorem mem_late {l : List Fact} {p : Part} : p ∈ t.late l ↔ ∃ r, Fact.rule r ∈ l ∧ Fact.rule r ∉ h ∧ r.doc = home ∧ r.On p ∧ Foretold h p r := by
  have same : ∀ r : Rule, (t.heard p r.name = true ∨ (∃ y, y ∈ t.citers.at r.name ∧ y.part = p)) ∨
      (∃ y, y ∈ t.lacking.at r.name ∧ y.part = p ∧ r.name ∈ y.heard) ∨
      (∃ s, s ∈ t.lackingRule.at r.name ∧ s.part = p) ↔ Foretold h p r := fun r => by
    by_cases none : ∃ s, Ruled h s ∧ s.On p ∧ s.name = r.name
    · exact ⟨fun _ => .inl none, fun _ => .inl (.inl ((tells_heard i.rules).mpr none))⟩
    · unfold Foretold; rw [tells_heard i.rules, or_iff_right none, or_iff_right none, ← or_assoc, ← exists_or]
      have none : ∀ s, Ruled h s → s.On p → s.name ≠ r.name := fun s rs o e => none ⟨s, rs, o, e⟩
      refine or_congr (exists_congr fun y => ?_) (exists_congr fun s => ⟨fun ⟨m, e⟩ => ?_, fun ⟨rs, o, m⟩ => ?_⟩)
      · rw [i.acts.citers]; unfold Edit.told; rw [List.mem_append]
        constructor
        · rintro (⟨⟨sy, m⟩, e⟩ | ⟨m, e, q⟩)
          · exact ⟨sy, e, .inl m⟩
          · exact ⟨i.lacks.act _ y m, e, .inr q⟩
        · rintro ⟨sy, e, m | m⟩
          · exact .inl ⟨⟨sy, m⟩, e⟩
          · exact .inr ⟨i.lacks.acts _ y sy (.inr ⟨m, fun d rd od => none d rd (e ▸ od)⟩), e, m⟩
      · have q := i.lacks.rule _ s m; exact ⟨q.1, e ▸ q.2.1, q.2.2⟩
      · exact ⟨i.lacks.rules _ s rs (o.2.1.symm ▸ o) m fun d rd od => none d rd (o.2.1 ▸ od), o.2.1⟩
  unfold Tables.late; rw [mem_few, List.mem_filterMap]
  constructor
  · rintro ⟨f, m, e⟩
    cases f with
    | rule r =>
      dsimp only at e; split at e
      · rename_i c; cases e
        simp only [Bool.and_eq_true, Bool.or_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, beq_iff_eq, Model.on_iff, List.any_eq_true, List.contains_iff_mem,
          i.contains, or_assoc] at c
        exact ⟨r, m, c.1.2, c.1.1.1, c.1.1.2, (same r).mp (by simpa only [or_assoc] using c.2)⟩
      · cases e
    | _ => cases e
  · rintro ⟨r, m, new, d, o, q⟩
    refine ⟨_, m, ?_⟩
    have e : r.part = p := o.2.1
    dsimp only; rw [ite_eq_left, e]
    simp only [Bool.and_eq_true, Bool.or_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, beq_iff_eq, Model.on_iff, List.any_eq_true, List.contains_iff_mem, i.contains, e]
    exact ⟨⟨⟨d, o⟩, new⟩, by simpa only [or_assoc] using (same r).mpr q⟩
/-- **What is not asked about has not changed.** Whatever arrives, however much at once and in whatever order, also a rule that something here had heard
    of before, and also if two acts share a name. -/
theorem still_take (me) (l : List Fact) {was : Name → Cell} (w : ∀ n, was n = t.cell n) {n : Name} (no : n ∉ (t.take l).1.asks was (t.filled l) (t.late l)) :
    (t.take l).1.look me n = t.look me n := by
  have j := (take_right i l (fun _ => True) fun _ _ _ _ _ => trivial).1
  rw [mem_asks j, not_or, not_or] at no
  obtain ⟨no, fresh, cut⟩ := no
  have w : was n = Model.cell h n := (w n).trans (i.cell n)
  have up : ∀ f ∈ h, f ∈ h ++ l := fun _ => List.mem_append_left _
  have ups : ∀ x, Said h x → Said (h ++ l) x := fun _ s => ⟨up _ s.1, s.2⟩
  -- What is not noted was here before, with the same verdict.
  have old : ∀ x, Said (h ++ l) x → (∀ lost, n ∈ stirs was lost x) → Said h x ∧ verdict (h ++ l) x = verdict h x := fun x sx b => by
    have m := (mem_verdicts j (n := x.name) (q := (x, verdict (h ++ l) x))).mpr ⟨sx, rfl, rfl⟩
    rw [(take_rest t l _).1 fun had m => fresh ⟨x, had, sx, m, b _⟩] at m
    have m := (mem_verdicts i).mp m; exact ⟨m.1, m.2.2⟩
  have good : ∀ x, Said (h ++ l) x → Good (h ++ l) x → (∀ lost, n ∈ stirs was lost x) → Said h x ∧ Good h x := fun x sx g b => by
    have o := old x sx b; exact ⟨o.1, by rw [← Model.accepted_iff, ← o.2, Model.accepted_iff]; exact g⟩
  have own : ∀ {x : Edit} lost, x.name = n → n ∈ stirs was lost x := fun _ e => mem_stirs.mpr (.inl e)
  refine look_same i j me (fun x e => ⟨fun s => (old x s fun _ => own _ e).1, ups x⟩) (fun x s e => (old x (ups x s) fun _ => own _ e).2)
    (cell_still ups (fun x sx b => old x sx fun _ => mem_stirs.mpr (b.imp id fun b => b.imp id .inl)) (fun x sx b g => ?_)
      (fun c x sx b g => good x sx g fun _ => mem_stirs.mpr (.inr (.inr (.inr (.inr ⟨b, .inr (w.trans c)⟩)))))
      (fun c x sx b g => good x sx g fun _ => mem_stirs.mpr (.inr (.inr (.inr (.inl ⟨b, .inr (w.trans c)⟩)))))
      fun x y sx gx gx' hx sy _ => ?_) fun _ c s => ⟨fun m => ?_, up _⟩
  · refine Classical.byContradiction fun g' => ?_
    have m := (mem_verdicts i (n := x.name) (q := (x, .accepted))).mpr ⟨sx, rfl, ((Model.accepted_iff ..).mpr g).symm⟩
    have lost : (x.name, true) ∈ (t.take l).1.fresh := Classical.byContradiction fun no =>
      g' ((Model.accepted_iff ..).mp ((mem_verdicts j).mp ((take_rest t l _).2 no x m)).2.2.symm)
    refine fresh ⟨x, true, ups x sx, lost, mem_stirs.mpr (.inr (.inr (.inr (b.symm.imp (⟨·, .inl ?_⟩) (⟨·, .inl ?_⟩)))))⟩ <;>
      · rw [Bool.true_and, bne_iff_ne]; exact fun a => g' ((Model.accepted_iff ..).mp a)
  · by_cases used : n ∈ y.needs ∨ n ∈ y.returns
    case neg => simp [Model.wentPast, not_or.mp used]
    have cut := not_or.mp fun q => cut ((mem_doubtful j).mpr ⟨x, ups x sx, gx', hx, q, y, ups y sy, used⟩)
    by_cases part : x.part ∈ t.late l
    · have none : x.needs = [] := Classical.byContradiction fun ne => cut.2 ⟨ne, .inr part⟩
      have free : ∀ d, Ruled (h ++ l) d → About d x.author x.part .write → d.allow = true := fun d rd ab => by
        rw [← Bool.not_eq_false]; exact fun e => cut.1 ⟨part, d, rd, ab, e⟩
      rw [never_past gx' none free, never_past gx none fun d rd => free d ⟨up _ rd.1, rd.2⟩]
    · refine past_still up gx gx' (Classical.or_iff_not_imp_left.mpr fun ne => j.acts.twice.mp ?_) (fun p r rr o q => Classical.byContradiction fun new => part ?_) n
      · rw [← Bool.not_eq_true]; exact fun e => cut.2 ⟨ne, .inl e⟩
      · have old : Fact.rule r ∉ h := fun m => new ⟨m, rr.2⟩
        exact (mem_late i).mpr ⟨r, (List.mem_append.mp rr.1).resolve_left old, old, rr.2, o, .inr (q.imp (⟨y, sy, p, ·⟩) id)⟩
  · refine (List.mem_append.mp m).elim id fun m => Classical.byContradiction fun new => no (List.mem_filterMap.mpr ⟨_, m, ?_⟩)
    have : t.here.contains (.content n c s) = false := by rw [i.contains, ← Bool.not_eq_true, List.contains_iff_mem]; exact new
    simp only [this]; rfl
/-- Tidying up drops content, and so only the items whose content goes can look different afterwards. If no two acts share a name, those are not on view. -/
theorem still_forget (me who) {n : Name} (no : t.twice = false ∨ n ∉ t.leaves who) : (t.forget who).look me n = t.look me n := by
  have m := (Model.Match.refl who h).forget
  refine look_same i (i.forget who) me (fun x _ => m.acts x) (fun x _ _ => Model.verdict_same m.acts m.rules x) (Model.cell_same m.acts m.rules n) fun on c a => ?_
  rw [Model.mem_forget]; refine and_iff_left_of_imp fun m => Classical.byContradiction fun l => ?_
  obtain ⟨g, o⟩ := Model.lost_gone (by simpa using l)
  refine no.elim (fun one => (Model.gone_erased_of (i.acts.twice.mp one) g).1 on) fun no => no (List.mem_filter.mpr ⟨?_, by rw [i.ownWords, o]; rfl⟩)
  rw [← i.gone, Std.HashSet.contains_iff_mem] at g; exact Std.HashSet.mem_toList.mpr g
end

/-! ## A device that tells -/

/-- To go down the tree once finds the highest name below this one. Lean's library says so only in its inner parts. -/
theorem below_eq (s : Names) (n : Name) : s.getLT? n = s.toList.reverse.find? (· < n) := by
  show Std.DTreeMap.Internal.Impl.getKeyLT? n s.inner.inner.inner = (Std.DTreeMap.Internal.Impl.keys s.inner.inner.inner).reverse.find? _
  rw [Std.DTreeMap.Internal.Impl.getKeyLT?_eq_getEntryLT?, Std.DTreeMap.Internal.Impl.getEntryLT?_eq_findRev? s.inner.inner.wf.ordered,
    List.findRev?_eq_find?_reverse, Std.DTreeMap.Internal.Impl.keys_eq_keys, Std.Internal.List.keys_eq_map, ← List.map_reverse, List.find?_map]
  congr; funext e; rw [Bool.eq_iff_iff, Ordering.isLT_iff_eq_lt, Nat.compare_eq_lt]; simp
theorem below_right {s : Names} {n : Name} {a b : List Name} (e : (s.insert n).toList = a ++ n :: b) : s.getLT? n = a.getLast? := by
  have o := names_sorted (s.insert n)
  have q : ∀ m, m ∈ a ++ n :: b ↔ m = n ∨ m ∈ s := fun m => by rw [← e, mem_listed, mem_names_insert]
  rw [e, List.pairwise_append, List.pairwise_cons] at o
  have rest : s.toList = a ++ b ∨ s.toList = a ++ n :: b := by
    by_cases inn : n ∈ s
    · exact .inr (same_sorted (names_sorted _) (e ▸ names_sorted _) fun m => by rw [q, mem_listed]; grind)
    · refine .inl (same_sorted (names_sorted _) (List.pairwise_append.mpr ⟨o.1, o.2.1.2, fun x hx y hy => o.2.2 x hx y (List.mem_cons_of_mem _ hy)⟩) fun m => ?_)
      have := q m; rw [mem_listed]; simp only [List.mem_append, List.mem_cons] at this ⊢; grind
  have above : b.reverse.find? (· < n) = none := by simp; exact fun x hx => Nat.le_of_lt (o.2.1.1 x hx)
  have low : a.reverse.find? (· < n) = a.getLast? := by
    cases r : a.reverse with
    | nil => rw [List.reverse_eq_nil_iff.mp r]; rfl
    | cons x l =>
      have : x ∈ a := List.mem_reverse.mp (r ▸ List.mem_cons_self)
      rw [List.find?_cons_of_pos (by simpa using o.2.2 x this n List.mem_cons_self), List.getLast?_eq_head?_reverse, r]; rfl
  rw [below_eq]
  rcases rest with r | r <;> rw [r] <;> simp [List.find?_append, above, low]
/-- Names in order of name. -/
def byName : Shelf where
  Page := Names
  up := (· < ·)
  none := ∅
  put s n := s.insert n
  drop s n := s.erase n
  list s := s.toList
  prev s n := s.getLT? n
  one_way _ _ := Nat.lt_asymm
  in_order := names_sorted
  empty := rfl
  mem_put := by intro s n m; rw [mem_listed, mem_names_insert, mem_listed]
  mem_drop := by intro s n m; rw [mem_listed, mem_names_erase, mem_listed]
  prev_put := below_right

/-- The device of `me`: the tables, and what its application was told last. That takes about one entry more for each item. -/
structure Device where
  tables : Tables := {}
  kept : Kept byName := {}
/-- What comes of a change: the device as it is now, what to tell, and which names were asked about. -/
structure Outcome where
  device : Device
  changes : Array Change
  asked : List Name
/-- Asks about these names, and where there is something else to show now, writes it down and tells it. -/
def Outcome.of (me : Who) (k : Kept byName) (t : Tables) (asked : List Name) : Outcome :=
  let (k, changes) := k.tell (k.news (t.look me) asked)
  ⟨⟨t, k⟩, changes, asked⟩
/-- Takes in a list of facts, and says what changed. What has to be asked of the old tables comes first, as in `Table`. -/
def Device.take (me : Who) (d : Device) (l : List Fact) : Outcome :=
  let (t, k) := (d.tables, d.kept)
  let filled := t.filled l
  let late := t.late l
  let t := (t.take l).1
  .of me k t (t.asks (fun n => (k.look n).cell) filled late)
/-- Tidies up for `who`, and says what changed. If no two acts share a name nothing did, and nothing is asked about (`tidy_quiet`). -/
def Device.forget (me : Who) (d : Device) (who : Who) : Outcome :=
  let (t, k) := (d.tables, d.kept)
  let asked := if t.twice then sorted (t.leaves who) else []
  .of me k (t.forget who) asked

/-- What is so on every device: the tables say all that the evidence `h` says, and what was told last is all that there is to show. -/
structure Fit (me : Who) (d : Device) (h : List Fact) : Prop where
  tables : Fits d.tables h
  look : ∀ n, d.kept.look n = d.tables.look me n
  pages : d.kept.Agrees
theorem fit_none (me) : Fit me {} [] where
  tables := fits_none
  look n := by
    have c : ({} : Tables).cell n = .unknown := fits_none.cell n
    unfold Tables.look; dsimp only; rw [c, show ({} : Tables).acts.at n = [] from at_empty n, Kept.look_none]; rfl
  pages := Kept.agrees_none
/-- What comes of a change is right: the device is, and whoever had `a` and does what they are told has what is there to show now. Nothing is told twice, and
    nothing that did not change. -/
structure Outcome.Right (r : Outcome) (me : Who) (a : Screen) (h : List Fact) : Prop where
  fit : Fit me r.device h
  told : r.changes.toList.foldl Change.on a = r.device.kept.screen
  once : (r.changes.toList.map Kept.what).Nodup
  only : ∀ c ∈ r.changes, Kept.Changed a r.device.kept.screen c
theorem on_nodup (t : Tables) (me n) : (t.look me n).on.Nodup := by
  unfold Tables.look; dsimp only; split
  · exact (few_sorted _).imp fun lt => Nat.ne_of_lt lt
  · exact .nil
theorem news_eq {S} (k : Kept S) (now asked) : k.news now asked = (asked.filter fun n => now n ≠ k.look n).map fun n => (n, now n) := by
  unfold Kept.news
  induction asked with
  | nil => rfl
  | cons n l ih => rw [List.filterMap_cons, List.filter_cons, ih]; dsimp only; by_cases e : now n = k.look n <;> simp [e]
/-- If nothing changed but under the names that were asked about, the device is right again, and its application is told rightly. -/
theorem of_right {me} {k : Kept byName} {t : Tables} {h : List Fact} {asked : List Name} (i : Fits t h) (pages : k.Agrees) (was : ∀ n, (k.look n).on.Nodup)
    (once : asked.Nodup) (still : ∀ n, n ∉ asked → t.look me n = k.look n) : (Outcome.of me k t asked).Right me k.screen h := by
  have e := news_eq k (t.look me) asked
  have names : (k.news (t.look me) asked).map (·.1) = asked.filter fun n => t.look me n ≠ k.look n := by rw [e, List.map_map]; exact List.map_id _
  have only := k.tell_only pages (k.news (t.look me) asked) (by rw [names]; exact once.filter _) (fun q m => by
    rw [e] at m; obtain ⟨n, a, rfl⟩ := List.mem_map.mp m
    exact ⟨of_decide_eq_true (List.mem_filter.mp a).2, on_nodup ..⟩) was
  refine ⟨⟨i, fun n => ?_, only.1⟩, k.tell_right _, only.2.2.2.1, only.2.2.2.2⟩
  by_cases m : n ∈ asked ∧ t.look me n ≠ k.look n
  · exact only.2.1 n _ (by rw [e]; exact List.mem_map.mpr ⟨n, List.mem_filter.mpr ⟨m.1, decide_eq_true m.2⟩, rfl⟩)
  · refine (only.2.2.1 n (by rw [names, List.mem_filter, decide_eq_true_iff]; exact m)).trans ?_
    by_cases a : n ∈ asked
    · exact (Classical.byContradiction fun c => m ⟨a, c⟩ : t.look me n = k.look n).symm
    · exact (still n a).symm
/-- Two devices that hold the same tell the same, whatever each of them asked about. -/
theorem of_same {me} {k k' : Kept byName} {t t' : Tables} {asked asked' : List Name} (e : k.screen = k'.screen) (now : ∀ n, t.look me n = t'.look me n)
    (up : asked.Pairwise (· < ·)) (up' : asked'.Pairwise (· < ·)) (still : ∀ n, n ∉ asked → t.look me n = k.look n)
    (still' : ∀ n, n ∉ asked' → t'.look me n = k'.look n) : (Outcome.of me k t asked).changes = (Outcome.of me k' t' asked').changes := by
  have look : k.look = k'.look := congrArg Screen.look e
  have now : t.look me = t'.look me := funext now
  unfold Outcome.of; dsimp only
  rw [Kept.tell_same e, news_eq, news_eq, look, now, same_sorted (up.filter _) (up'.filter _) fun n => ?_]
  rw [List.mem_filter, List.mem_filter]
  exact and_congr_left fun c => ⟨fun _ => Classical.byContradiction fun q => of_decide_eq_true c (still' n q), fun _ => Classical.byContradiction fun q =>
    of_decide_eq_true c (by rw [← now, ← look]; exact still n q)⟩
section
variable {me : Who} {d : Device} {h : List Fact} (i : Fit me d h)
include i
theorem Fit.nodup (n) : (d.kept.look n).on.Nodup := by rw [i.look]; exact on_nodup ..
theorem Fit.was (n) : (d.kept.look n).cell = d.tables.cell n := by rw [i.look]; rfl
/-- Two devices that hold the same have told the same. -/
theorem Fit.screen_same {d' : Device} (j : Fit me d' h) : d.kept.screen = d'.kept.screen := by
  have look : d.kept.look = d'.kept.look := funext fun n => by
    rw [i.look, j.look]; exact look_same j.tables i.tables me (fun _ _ => Iff.rfl) (fun _ _ _ => rfl) rfl fun _ _ _ => Iff.rfl
  exact Kept.screen_eq (fun p => byName.same (byName.in_order _) (byName.in_order _) fun n => by rw [i.pages, j.pages, look]) look
theorem Fit.take (l : List Fact) : (d.take me l).Right me d.kept.screen (h ++ l) :=
  of_right (take_right i.tables l (fun _ => True) fun _ _ _ _ _ => trivial).1 i.pages i.nodup ((names_sorted _).imp fun lt => Nat.ne_of_lt lt)
    fun n no => (still_take i.tables me l i.was no).trans (i.look n).symm
theorem Fit.forget_asks (who : Who) : (d.forget me who).asked.Pairwise (· < ·) ∧
    ∀ n, n ∉ (d.forget me who).asked → (d.tables.forget who).look me n = d.kept.look n := by
  show List.Pairwise _ (if d.tables.twice then _ else _) ∧ ∀ n, n ∉ (if d.tables.twice then _ else _) → _
  split
  · exact ⟨names_sorted _, fun n no => (still_forget i.tables me who (.inr fun m => no (mem_sorted.mpr m))).trans (i.look n).symm⟩
  · rename_i one; exact ⟨.nil, fun n _ => (still_forget i.tables me who (.inl (by simpa using one))).trans (i.look n).symm⟩
theorem Fit.forget (who : Who) : (d.forget me who).Right me d.kept.screen (Model.forget who h) :=
  of_right (i.tables.forget who) i.pages i.nodup ((i.forget_asks who).1.imp fun lt => Nat.ne_of_lt lt) (i.forget_asks who).2
theorem Fit.alike {d' : Device} (j : ∃ g, Fit me d' g) (e : d.tables.log = d'.tables.log) : Fit me d' h :=
  have ⟨_, j⟩ := j; ⟨i.tables.alike ⟨_, j.tables⟩ e, j.look, j.pages⟩
theorem Fit.page (p) : byName.list (d.kept.page p) = Model.page h p :=
  same_sorted (byName.in_order _) (Model.inOrder_sorted _) fun n => by rw [i.pages, i.look, (look_iff i.tables me n).2.1]
theorem Fit.take_same {d' : Device} (j : Fit me d' h) (l) : (d.take me l).changes = (d'.take me l).changes :=
  of_same (i.screen_same j) (fun _ => look_same (take_right j.tables l (fun _ => True) fun _ _ _ _ _ => trivial).1
    (take_right i.tables l (fun _ => True) fun _ _ _ _ _ => trivial).1 me (fun _ _ => Iff.rfl) (fun _ _ _ => rfl) rfl fun _ _ _ => Iff.rfl)
    (names_sorted _) (names_sorted _)
    (fun n no => (still_take i.tables me l i.was no).trans (i.look n).symm) fun n no => (still_take j.tables me l j.was no).trans (j.look n).symm
theorem Fit.forget_same {d' : Device} (j : Fit me d' h) (who) : (d.forget me who).changes = (d'.forget me who).changes :=
  of_same (i.screen_same j) (fun _ => look_same (j.tables.forget who) (i.tables.forget who) me (fun _ _ => Iff.rfl) (fun _ _ _ => rfl) rfl fun _ _ _ => Iff.rfl)
    (i.forget_asks who).1 (j.forget_asks who).1 (i.forget_asks who).2 (j.forget_asks who).2
end

/-! ## The library

    It is the quick library with a page that is kept, and with word of what changed. Everything else it asks the quick library. -/

def Sound (me : Who) := { d : Device // ∃ h, Fit me d h }
/-- As in the quick library, two states that hold the same facts in the same order count as one. -/
instance sameLog (me : Who) : Setoid (Sound me) := ⟨fun s t => s.1.tables.log = t.1.tables.log, fun _ => rfl, Eq.symm, Eq.trans⟩
def State (me : Who) := Quotient (sameLog me)
/-- A change to the device that does to it what `right` does to the evidence, and that says the same on every device that holds the same. -/
@[inline] def move {me : Who} (f : Device → Outcome) (right : List Fact → List Fact) (good : ∀ d h, Fit me d h → Fit me (f d).device (right h))
    (same : ∀ d d' h, Fit me d h → Fit me d' h → (f d).changes = (f d').changes) : State me → State me × Array Change :=
  Quotient.lift (fun s => let o := f s.1; (Quotient.mk _ ⟨o.device, have ⟨h, i⟩ := s.2; ⟨right h, good _ h i⟩⟩, o.changes))
    fun s t (e : s.1.tables.log = t.1.tables.log) => by
    have ⟨h, i⟩ := s.2
    have j := i.alike t.2 e
    exact Prod.ext (Quotient.sound (Array.toList_inj.mp ((good _ h i).tables.log.trans (good _ h j).tables.log.symm))) (same _ _ h i j)
/-- **What the device of `me` does when something arrives, or when it tidies up, and what its application is told.** -/
def tell (me : Who) (s : State me) : Step → State me × Array Change
  | .take p => move (·.take me (p.facts.filter (!foreign ·))) (Model.library.take · p) (fun _ _ i => (i.take _).fit) (fun _ _ _ i j => i.take_same j _) s
  | .forget => move (·.forget me me) (Model.forget me) (fun _ _ i => (i.forget me).fit) (fun _ _ _ i j => i.forget_same j _) s
/-- The state of the quick library that goes with it. -/
@[inline] def down {me : Who} : State me → Quick.State :=
  Quotient.lift (fun s => Quotient.mk _ ⟨s.1.tables, have ⟨h, i⟩ := s.2; ⟨h, i.tables⟩⟩) fun _ _ e => Quotient.sound e

/-- A library whose states hold more than those of `L`. What it does not do by itself it asks `L`. -/
def beside (L : Library) {S : Type} (down : S → L.State) (start : S) (take : S → Parcel → S) (forget : Who → S → S) (page : S → Part → List Name) :
    Library where
  State := S
  start; take; forget; page
  verdict s := L.verdict (down s)
  cell s := L.cell (down s)
  shows s := L.shows (down s)
  credits s := L.credits (down s)
  final s := L.final (down s)
  gap s := L.gap (down s)
  clashes s := L.clashes (down s)
  puzzled s := L.puzzled (down s)
  pack s := L.pack (down s)
  give s := L.give (down s)
  sealedTo s := L.sealedTo (down s)
  holds s := L.holds (down s)
  digest me s := L.digest me (down s)
  dismiss s := L.dismiss (down s)
  discard s := L.discard (down s)
  shut s := L.shut (down s)
  letIn s := L.letIn (down s)
  write me s := L.write me (down s)
  remove me s := L.remove me (down s)
  bringBack me s := L.bringBack me (down s)
  erase me s := L.erase me (down s)
  wire := L.wire
  mine me s := L.mine me (down s)
/-- The library on the device of `me`. -/
def library (me : Who) : Library := beside Quick.library down (Quotient.mk _ ⟨{}, [], fit_none me⟩) (fun s p => (tell me s (.take p)).1)
  (fun who => fun s => (move (·.forget me who) (Model.forget who) (fun _ _ i => (i.forget who).fit) (fun _ _ _ i j => i.forget_same j _) s).1)
  (Quotient.lift (fun s p => byName.list (s.1.kept.page p)) fun s t (e : s.1.tables.log = t.1.tables.log) => by
    have ⟨h, i⟩ := s.2; exact funext fun p => ((i.page p).trans ((i.alike t.2 e).page p).symm))

/-- If the states of the two go together one by one, it answers everything as `L` does. -/
theorem beside_answers {L : Library} {S : Type} {down : S → L.State} {start take forget page} (one : ∀ s t, down s = down t → s = t) (onto : ∀ q, ∃ s, down s = q)
    (starts : down start = L.start) (takes : ∀ s p, down (take s p) = L.take (down s) p) (forgets : ∀ who s, down (forget who s) = L.forget who (down s))
    (pages : ∀ s p, page s p = L.page (down s) p) : ∃ up, Answers (beside L down start take forget page) L up := by
  have of (q) : down (onto q).choose = q := (onto q).choose_spec
  refine ⟨fun q => (onto q).choose, ?_⟩
  constructor
  case onto => exact fun s => ⟨down s, one _ _ (of _).symm⟩
  case start => exact one _ _ (starts.trans (of _).symm)
  case take => exact fun s p => one _ _ (by rw [of]; exact (takes _ p).trans (by rw [of]))
  case forget => exact fun who s => one _ _ (by rw [of]; exact (forgets who _).trans (by rw [of]))
  case page => exact fun s p => (pages _ p).trans (by rw [of])
  case wire => exact fun _ => rfl
  all_goals intros; simp only [beside, of]
theorem answers (me : Who) : ∃ up, Answers (library me) Quick.library up := by
  refine beside_answers (fun s t => Quotient.inductionOn₂ s t fun _ _ e => Quotient.sound (Quotient.exact e : _ ≈ _)) (fun q => ?_) rfl (fun s p => ?_)
    (fun who s => ?_) fun s p => ?_
  · -- Every state of the quick library comes about here too: by taking in the same facts.
    induction q using Quotient.ind with
    | _ q =>
      obtain ⟨t, h, i⟩ := q
      have j := ((fit_none me).take h).fit
      exact ⟨Quotient.mk _ ⟨_, _, j⟩, Quotient.sound (Array.toList_inj.mp (j.tables.log.trans i.log.symm))⟩
  · induction s using Quotient.ind with | _ s => rfl
  · induction s using Quotient.ind with | _ s => rfl
  · induction s using Quotient.ind with | _ s => obtain ⟨d, h, i⟩ := s; exact (i.page p).trans (i.tables.page p).symm

/-! ### What an application has, seen from outside -/

/-- This says rightly what the library shows its owner under this name. Nothing is asked here but questions that every library answers. -/
structure Says (L : Library) (me : Who) (s : L.State) (n : Name) (k : Look) : Prop where
  cell : k.cell = L.cell s n
  on : ∀ p, p ∈ k.on ↔ n ∈ L.page s p
  shows : ∀ c, c ∈ k.shows ↔ L.shows s n c = true
  credits : ∀ w, w ∈ k.credits ↔ L.credits s n w = true
  mine : ∀ v, v ∈ k.mine ↔ ∃ e, Fact.said e ∈ (L.pack s).facts ∧ e.doc = home ∧ e.name = n ∧ e.author = me ∧ L.verdict s e = v
/-- An application has exactly what the library shows: each page, in order, and under each name what there is to show. -/
def Has (L : Library) (me : Who) (s : L.State) (a : Screen) : Prop := (∀ p, a.page p = L.page s p) ∧ ∀ n, Says L me s n (a.look n)
/-- **APP-10.** Whatever arrives or is tidied up, and whatever application has what was shown before: once it has done what it is told, in order, it has
    what is shown now. -/
def Tells (L : Library) (me : Who) (tell : L.State → Step → List Change) : Prop :=
  ∀ s step a, Has L me s a → Has L me (L.live me s [step]) ((tell s step).foldl Change.on a)
theorem fit_says {me} {d : Device} {h : List Fact} (i : Fit me d h) (n) : Says (library me) me (Quotient.mk _ ⟨d, h, i⟩) n (d.tables.look me n) := by
  have l := look_iff i.tables me n
  refine ⟨l.1.trans (i.tables.cell n).symm, fun p => (l.2.1 p).trans ?_, fun c => (l.2.2.1 c).trans ?_, fun w => (l.2.2.2.1 w).trans ?_,
    fun v => (l.2.2.2.2 v).trans ?_⟩
  · show _ ↔ n ∈ byName.list (d.kept.page p); rw [i.page]
  · show _ ↔ d.tables.shows n c = true; rw [i.tables.shows]
  · show _ ↔ d.tables.credits n w = true; rw [i.tables.credits]
  · show _ ↔ ∃ e, Fact.said e ∈ d.tables.log.toList ∧ e.doc = home ∧ e.name = n ∧ e.author = me ∧ next d.tables.view d.tables.ok d.tables.bad e = v
    simp only [i.tables.log, List.mem_eraseDups, i.tables.asked, Said, and_assoc]
theorem kept_has {me} {d : Device} {h : List Fact} (i : Fit me d h) : Has (library me) me (Quotient.mk _ ⟨d, h, i⟩) d.kept.screen :=
  ⟨fun _ => rfl, fun n => by show Says _ _ _ n (d.kept.look n); rw [i.look]; exact fit_says i n⟩
/-- A step, seen on the device. -/
theorem tell_fit {me} {d : Device} {h : List Fact} (i : Fit me d h) (step : Step) : ∃ (r : Outcome) (k : List Fact) (j : r.Right me d.kept.screen k),
    tell me (Quotient.mk _ ⟨d, h, i⟩) step = (Quotient.mk _ ⟨r.device, k, j.fit⟩, r.changes) := by
  cases step with
  | take p => exact ⟨_, _, i.take (p.facts.filter (!foreign ·)), rfl⟩
  | forget => exact ⟨_, _, i.forget me, rfl⟩
/-- To tell is to do what the library does. -/
theorem live_step (me) (s : State me) (step) : (library me).live me s [step] = (tell me s step).1 := by cases step <;> rfl
/-- Whoever is told something new about a name has that, and otherwise what they had. For a page it matters only what is on it. -/
theorem told_two : ∀ (l : List Change) (a b : Screen), a.page = b.page → (l.foldl Change.on a).page = (l.foldl Change.on b).page ∧
    ∀ n, (l.foldl Change.on a).look n = (l.foldl Change.on b).look n ∨ (l.foldl Change.on a).look n = a.look n ∧ (l.foldl Change.on b).look n = b.look n
  | [], _, _, e => ⟨e, fun _ => .inr ⟨rfl, rfl⟩⟩
  | c :: l, a, b, e => by
    have ih := told_two l (c.on a) (c.on b) (by cases c <;> simp only [Change.on, e])
    refine ⟨ih.1, fun n => (ih.2 n).elim .inl fun q => ?_⟩
    rw [List.foldl_cons, List.foldl_cons, q.1, q.2]
    cases c with
    | look m x => by_cases e : n = m <;> simp [Change.on, e]
    | _ => exact .inr ⟨rfl, rfl⟩
theorem Says.move {L : Library} {me} {s s' : L.State} {n} {k l : Look} (a : Says L me s n k) (b : Says L me s n l) (c : Says L me s' n l) : Says L me s' n k where
  cell := a.cell.trans (b.cell.symm.trans c.cell)
  on p := (a.on p).trans ((b.on p).symm.trans (c.on p))
  shows p := (a.shows p).trans ((b.shows p).symm.trans (c.shows p))
  credits p := (a.credits p).trans ((b.credits p).symm.trans (c.credits p))
  mine p := (a.mine p).trans ((b.mine p).symm.trans (c.mine p))
/-- What the kept screen has, everybody has who was told everything. So whoever had it and does what they are told has it again. -/
theorem tells (me : Who) : Tells (library me) me fun s step => (tell me s step).2.toList := by
  intro s step a has
  induction s using Quotient.ind with
  | _ s =>
    obtain ⟨d, h, i⟩ := s
    obtain ⟨r, k, j, e⟩ := tell_fit i step
    have old := kept_has i
    have new := kept_has j.fit
    suffices Has (library me) me (Quotient.mk _ ⟨r.device, k, j.fit⟩) (r.changes.toList.foldl Change.on a) from by
      show Has _ _ ((library me).live me _ [step]) ((tell me _ step).2.toList.foldl Change.on a)
      rw [e, (live_step me _ step).trans (congrArg Prod.fst e)]; exact this
    have two := told_two r.changes.toList a d.kept.screen (funext fun p => (has.1 p).trans (old.1 p).symm)
    rw [j.told] at two
    refine ⟨fun p => (congrFun two.1 p).trans (new.1 p), fun n => ?_⟩
    rcases two.2 n with q | q
    · rw [q]; exact new.2 n
    · rw [q.1]; exact (has.2 n).move (old.2 n) (q.2 ▸ new.2 n)
/-- **Nothing is told that did not change, and nothing twice.** Whatever an application rightly had under a name is wrong now, if something is told about
    that name. An item that is said to leave a page was on it and is not, and one that is said to come was not and is. -/
theorem tells_only (me : Who) (s : State me) (step : Step) : let r := tell me s step
    (r.2.toList.map Kept.what).Nodup ∧ ∀ c ∈ r.2, match c with
      | .look n now => Says (library me) me r.1 n now ∧ ∀ k, Says (library me) me s n k → ¬ Says (library me) me r.1 n k
      | .drop p n => n ∈ (library me).page s p ∧ n ∉ (library me).page r.1 p
      | .put p n _ => n ∉ (library me).page s p ∧ n ∈ (library me).page r.1 p := by
  induction s using Quotient.ind with
  | _ s =>
    obtain ⟨d, h, i⟩ := s
    obtain ⟨r, k, j, e⟩ := tell_fit i step
    rw [e]
    refine ⟨j.once, fun c m => ?_⟩
    have only := j.only c m
    cases c with
    | look n now =>
      refine ⟨only.1 ▸ (kept_has j.fit).2 n, fun k a b => only.2 (only.1.trans ?_)⟩
      show r.device.kept.look n = d.kept.look n
      rw [j.fit.look, i.look]
      have x := fit_says i n
      have y := fit_says j.fit n
      have z := x.move a b
      exact look_ext (y.cell.trans z.cell.symm) (fun p => (y.on p).trans (z.on p).symm) (fun p => (y.shows p).trans (z.shows p).symm)
        (fun p => (y.credits p).trans (z.credits p).symm) fun p => (y.mine p).trans (z.mine p).symm
    | drop p n => exact only
    | put p n => exact only
/-- Everything that the application of `me` is told while all this happens. -/
def toldBy (me : Who) : State me → List Step → List Change
  | _, [] => []
  | s, step :: rest => (tell me s step).2.toList ++ toldBy me (tell me s step).1 rest
theorem has_same {Q M : Library} {of : M.State → Q.State} (a : Answers Q M of) (me s x) : Has Q me (of s) x ↔ Has M me s x := by
  refine and_congr (forall_congr' fun p => by rw [a.page]) (forall_congr' fun n => ?_)
  constructor <;> rintro ⟨_, _, _, _, _⟩ <;> constructor <;> simp_all only [a.cell, a.page, a.shows, a.credits, a.pack, a.verdict, implies_true]
/-- **So an application that began with nothing, and did everything that it was told, in order, has exactly what the model shows**: on anybody's device, after
    any arrivals in any order, however often it tidied up, and also if two acts share a name. -/
theorem always (me : Who) (steps : List Step) :
    Has Model.library me (Model.library.live me Model.library.start steps) ((toldBy me (library me).start steps).foldl Change.on {}) := by
  have go : ∀ (steps : List Step) (s : State me) (a : Screen), Has (library me) me s a →
      Has (library me) me ((library me).live me s steps) ((toldBy me s steps).foldl Change.on a) := by
    intro steps
    induction steps with
    | nil => exact fun _ _ q => q
    | cons step rest ih =>
      intro s a q
      have next := tells me s step a q
      rw [live_step] at next
      have := ih _ _ next
      unfold toldBy; rw [List.foldl_append]
      cases step <;> exact this
  have start : Has (library me) me (library me).start {} := by
    have := kept_has (fit_none me)
    rwa [show ({} : Device).kept.screen = {} from Kept.screen_none] at this
  have all := go steps _ _ start
  obtain ⟨up, a⟩ := answers me
  have e : (library me).live me (library me).start steps = up (of (Model.library.live me Model.library.start steps)) := by
    rw [a.start, a.live, Quick.answers.start, Quick.answers.live]
  rw [e] at all
  exact (has_same Quick.answers me _ _).mp ((has_same a me _ _).mp all)
/-- To count the place of each new item on the page as it was before is a mistake, and the story of APP-10. Two letters that come at once then stand the
    wrong way round. -/
def oldPlaces (me : Who) (h : List Fact) (step : Step) : List Change :=
  ((Model.page (Model.library.live me h [step]) 0).filter (!(Model.page h 0).contains ·)).map fun n => .put 0 n ((Model.page h 0).filter (· < n)).getLast?
theorem tells_broken : ¬ Tells Model.library founder (oldPlaces founder) := fun all =>
  let letter (n : Name) : Fact := .said { name := n, author := founder, makes := true }
  absurd ((all [] (.take { facts := [letter 1, letter 2] }) {} (always founder [])).1 0) (by decide)
/-- Bob, who is out, deleted Alice's note, and she took the deletion in after all. Carol typed in the note. She had heard that Bob was out and not that his
    deletion was taken in. On this device the word that Bob is out comes last. -/
def missed : List Fact := [
  .rule { name := 1, who := 1, allow := true }, .rule { name := 2, who := 2, allow := true, heard := [1] },
  .rule { name := 3, who := 2, kind := .read, allow := true, heard := [1, 2] },
  .said { name := 4, author := 0, makes := true },
  .said { name := 6, author := 1, permits := [1], heard := [1, 2, 3], hides := [4] },
  .said { name := 7, author := 2, permits := [2], heard := [1, 2, 3, 5], makes := true, needs := [4] },
  .rule { name := 8, who := 1, allow := true, known := [6], heard := [1, 2, 3, 5] }]
def tardy : Fact := .rule { name := 5, who := 1, allow := false, heard := [1, 2, 3] }
/-- Then no verdict changes, and yet the note is on view again. So it is not enough to ask about what was judged anew (`late`). -/
theorem late_matters : (Model.acts missed).all (fun x => verdict (missed ++ [tardy]) x == verdict missed x) = true ∧
    Model.cell missed 4 = .hidden ∧ Model.cell (missed ++ [tardy]) 4 = .present := by decide

/-! ### What it costs

    `asked` lists the names under which it was looked at what there is to show. That can be more than what changed, and never less.
    Looking things up is not counted, and these are the cases in which that is more than a few questions. An item with many deletions: they are gone
    through, the newest first, up to one that hides it. A deletion by somebody who was ever refused the right to change that part: then also everybody who
    typed in the item, and each list of rules that they had heard of, as `Table` says of `hides`. And a rule that something here had heard of: everything
    that such people deleted in that part, to find what there is to ask about. -/

section
variable {me : Who} {d : Device} {h : List Fact} (i : Fit me d h)
include i
/-- Whatever arrives: the items that new content is for, and what an act bears on whose verdict may change. If the act counts, only what `Stirs` says. And if
    a rule comes that something here had heard of, or two acts share a name, some of what was deleted, as `doubtful` says. -/
theorem ask (l : List Fact) : (d.take me l).asked.Nodup ∧ ∀ {n}, n ∈ (d.take me l).asked → let k := h ++ l
    (∃ c s, Fact.content n c s ∈ l ∧ Fact.content n c s ∉ h) ∨
    (∃ y, Said k y ∧ n ∈ bears y ∧ (Good k y → Stirs h y n) ∧ ∃ z, Said k z ∧ z.name = y.name ∧ ∃ x, Under k z x ∧ ∃ f ∈ l, f ∉ h ∧ Moves f x) ∨
    (∃ y, Said k y ∧ (n ∈ y.needs ∨ n ∈ y.returns)) ∧ ∃ x, Said k x ∧ Good k x ∧ n ∈ x.hides ∧
      ((x.needs ≠ [] ∧ ¬ ∀ y z, Said k y → Said k z → y.name = z.name → y = z) ∨
        (x.needs ≠ [] ∨ EverRefused k x) ∧ ∃ r, Fact.rule r ∈ l ∧ Fact.rule r ∉ h ∧ r.doc = home ∧ r.On x.part ∧ Foretold h x.part r) := by
  have r := take_right i.tables l (fun x => ∃ f ∈ l, f ∉ h ∧ Moves f x) fun f m new x q => ⟨f, m, new, q⟩
  have cell : ∀ n, (d.kept.look n).cell = Model.cell h n := fun n => (i.was n).trans (i.tables.cell n)
  refine ⟨(names_sorted _).imp fun lt => Nat.ne_of_lt lt, fun {n} m => ?_⟩
  rcases (mem_asks r.1).mp m with m | ⟨y, had, sy, m, b⟩ | m
  · obtain ⟨f, m, e⟩ := List.mem_filterMap.mp m
    cases f with
    | content a c s =>
      dsimp only at e; split at e <;> cases e
      rename_i new; rw [i.tables.contains, List.contains_iff_mem] at new; exact .inl ⟨c, s, m, new⟩
    | _ => cases e
  · rw [mem_stirs, cell] at b
    refine .inr (.inl ⟨y, sy, ?_, fun g => ?_, r.2.2 _ (.inr ⟨_, m⟩)⟩)
    · unfold bears; simp only [List.mem_cons, List.mem_append, or_assoc]; grind
    · rw [(Model.accepted_iff ..).mpr g] at b; simpa [Stirs] using b
  · obtain ⟨x, sx, gx, hx, q, u⟩ := (mem_doubtful r.1).mp m
    refine .inr (.inr ⟨u, x, sx, gx, hx, ?_⟩)
    rcases q with ⟨part, e⟩ | ⟨ne, e | part⟩
    · exact .inr ⟨.inr e, (mem_late i.tables).mp part⟩
    · exact .inl ⟨ne, fun one => by rw [r.1.acts.twice.mpr one] at e; cases e⟩
    · exact .inr ⟨.inl ne, (mem_late i.tables).mp part⟩
/-- As long as no two acts share a name, and no rule comes that something here had heard of: the items that new content is for, and those that such an act
    bears on whose verdict may change. -/
theorem ask_plain {l : List Fact} (one : OneName (h ++ l)) (good : ∀ r, Fact.rule r ∈ l → Fact.rule r ∉ h → ∀ p, ¬ Foretold h p r) {n}
    (m : n ∈ (d.take me l).asked) : (∃ c s, Fact.content n c s ∈ l ∧ Fact.content n c s ∉ h) ∨
      ∃ y, Said (h ++ l) y ∧ n ∈ bears y ∧ (Good (h ++ l) y → Stirs h y n) ∧ ∃ x, Under (h ++ l) y x ∧ ∃ f ∈ l, f ∉ h ∧ Moves f x := by
  rcases (ask i l).2 m with q | ⟨y, sy, b, g, z, sz, e, q⟩ | ⟨_, x, _, _, _, ⟨_, q⟩ | ⟨_, r, m, new, _, _, q⟩⟩
  · exact .inl q
  · exact .inr ⟨y, sy, b, g, one.said sz sy e ▸ q⟩
  · exact absurd (fun _ _ => one.said) q
  · exact absurd q (good r m new _)
/-- For an act that nothing here has named, such as one that its author has just written: only itself, what it was typed in, and what it hides, erases or
    brings back. For a deletion of many that is each of them. If it counts, it is only what `Stirs` says. -/
theorem ask_act (e : Edit) (one : OneName (h ++ [.said e])) (wm : wellMade e = true) (free : ∀ y, Said h y → e.name ∉ y.names) :
    (∀ n ∈ (d.take me [.said e]).asked, n ∈ bears e ∧ (Good (h ++ [.said e]) e → Stirs h e n)) ∧ (d.take me [.said e]).asked.length ≤ (bears e).length := by
  have all : ∀ n ∈ (d.take me [.said e]).asked, n ∈ bears e ∧ (Good (h ++ [.said e]) e → Stirs h e n) := fun n m => by
    rcases ask_plain i one (fun r m => by cases List.mem_singleton.mp m) m with ⟨_, _, m, _⟩ | ⟨y, sy, b, g, x, u, f, mf, new, q⟩
    · cases List.mem_singleton.mp m
    · cases List.mem_singleton.mp mf
      by_cases d : e.doc = home
      · have := (moves_names u q).resolve_right (unmentioned wm free sy)
        cases one.said sy ⟨List.mem_append_right _ (List.mem_singleton.mpr rfl), d⟩ this; exact ⟨b, g⟩
      · exact absurd q.1 d
  exact ⟨all, (ask i _).1.length_le_of_subset fun n m => (all n m).1⟩
/-- **So for one more letter that counts, in an item that is not hidden: one name, its own.** However long the document is, how often the item was deleted, and
    how much was typed in it. -/
theorem ask_letter (e : Edit) (one : OneName (h ++ [.said e])) (g : Good (h ++ [.said e]) e) (free : ∀ y, Said h y → e.name ∉ y.names)
    (letter : e.hides = [] ∧ e.erases = [] ∧ e.reverses = []) (seen : ∀ n ∈ e.needs, Model.cell h n ≠ .hidden) : (d.take me [.said e]).asked.length ≤ 1 := by
  refine (ask i _).1.length_le_of_subset (l₂ := [e.name]) fun n m => List.mem_singleton.mpr ?_
  have q := ((ask_act i e one ((Model.wellMade_iff e).mpr g.wellMade).2 free).1 n m).2 g
  simp only [Stirs, letter, Edit.returns, List.map_nil, List.not_mem_nil, false_and, false_or, or_false] at q
  exact q.elim Eq.symm fun q => absurd q.2 (seen n q.1)
/-- For a rule: only what is borne on by the acts of that person in that part that it can concern, and by what rests on them. So letting somebody in, or
    back in, asks about nothing. That is so if nothing here had heard of the rule. It is also so if something had, as long as nobody was ever refused the
    right to change that part, this rule included, and no deletion there rests on anything. -/
theorem ask_rule (r : Rule) (one : OneName (h ++ [.rule r]))
    (calm : (∀ p, ¬ Foretold h p r) ∨ ∀ x, Said h x → x.hides ≠ [] → r.On x.part → x.needs = [] ∧ ¬ EverRefused (h ++ [.rule r]) x) :
    (∀ n ∈ (d.take me [.rule r]).asked, ∃ y, Said h y ∧ n ∈ bears y ∧ ∃ x, Under h y x ∧ Concerns r x) ∧
      (r.allow = true → r.known = [] → (∀ x, Said h x → r.name ∉ x.permits) → (d.take me [.rule r]).asked = []) := by
  have same : ∀ x, Said (h ++ [.rule r]) x ↔ Said h x := fun x => by rw [said_still fun _ q => by cases q]
  have all : ∀ n ∈ (d.take me [.rule r]).asked, ∃ y, Said h y ∧ n ∈ bears y ∧ ∃ x, Under h y x ∧ Concerns r x := fun n m => by
    rcases (ask i _).2 m with ⟨_, _, m, _⟩ | ⟨y, sy, b, _, z, sz, e, x, u, f, mf, _, q⟩ | ⟨_, x, sx, _, hx, ⟨_, q⟩ | ⟨q, s, m, _, _, o, p⟩⟩
    · cases List.mem_singleton.mp m
    · cases List.mem_singleton.mp mf; cases one.said sz sy e
      exact ⟨y, (same y).mp sy, b, x, Model.under_mono (fun x => (same x).mp) u, q.2⟩
    · exact absurd (fun _ _ => one.said) q
    · cases List.mem_singleton.mp m
      have c := calm.resolve_left (fun no => no _ p) x ((same x).mp sx) (fun e => by rw [e] at hx; cases hx) o
      exact q.elim (absurd c.1) (absurd · c.2)
  refine ⟨all, fun yes list new => List.eq_nil_iff_forall_not_mem.mpr fun n m => ?_⟩
  obtain ⟨y, sy, _, x, u, c⟩ := all n m
  have sx : Said h x := u.elim (fun e => e ▸ sy) And.right
  exact (c.2.2.2.2 yes).elim (new x sx) fun m => by rw [list] at m; cases m
/-- For what is here already: nothing. -/
theorem ask_again {l : List Fact} (one : OneName (h ++ l)) (old : ∀ f ∈ l, f ∈ h) : (d.take me l).asked = [] :=
  List.eq_nil_iff_forall_not_mem.mpr fun n m => by
    rcases ask_plain i one (fun r m new => absurd (old _ m) new) m with ⟨_, _, m, new⟩ | ⟨_, _, _, _, _, _, f, m, new, _⟩ <;> exact new (old _ m)
/-- What tidying drops is dropped here too. No content that goes is still among what was told last. -/
theorem kept_dropped (who : Who) {n c s} (no : Model.kept h who (.content n c s) = false) : c ∉ ((d.forget me who).device.kept.look n).shows := fun m => by
  have j := (i.forget who).fit
  rw [j.look, (look_iff j.tables me n).2.2.1, Model.shows, Bool.and_eq_true, Model.holds_iff] at m
  obtain ⟨_, a, m, _⟩ := m
  rw [Model.mem_forget] at m
  -- Whether content goes depends only on the item that it is for.
  exact absurd (m.2.symm.trans (show Model.kept h who (.content n c a) = _ from no)) (by simp)
/-- And if no two acts share a name, nothing looks different after tidying up, and nothing is asked about. -/
theorem tidy_quiet (who : Who) (one : OneName h) : (d.forget me who).changes = #[] ∧ (d.forget me who).asked = [] := by
  have asked : (d.forget me who).asked = [] := ite_eq_right (by rw [i.tables.acts.twice.mpr fun _ _ => one.said]; simp)
  exact ⟨show (d.kept.tell (d.kept.news _ (d.forget me who).asked)).2 = _ by rw [asked]; rfl, asked⟩
end
end Told
end Ecrdt.Quick
