import Behind
import OldForce
/-! **The managers of the 116 statements stand behind the interface.** `ranked` asks nothing but the definitions that stand in `Meaning` today, and each law that `Deciding.Lawful`
    asks for follows from the theorems of `Force`. So nothing about ranks has to be thought through again. What `Deciding.Writes` asks is today's RIGHTS-8, RIGHTS-36 and
    RIGHTS-38, and is carried over in the first layer.

    Left out, because the definitions of today have no word for it: rules about every part at once, devices, handing over, and raising a bound. Whoever stands first settles, closes,
    decides and erases here. To end the right to look back ends reading as well, because today has one word for both. No act is testimony, because heights decide. -/
namespace Ecrdt.One

def kindOf : Right → Option Ecrdt.Kind | .read | .recall => some .read | .add | .change => some .write | .manage | .admit => some .manage | _ => none
/-- A word about a right, as it is written today. `place` says how high its maker stands, how high it puts somebody, and whether a right to manage includes giving what was deleted. -/
def old1 (r : Record) : Option Ecrdt.Rule := match r.body with
  | .says (.give w x takes pl) => (kindOf x).map fun k => { name := r.name, by_ := r.who, permits := r.under, level := pl.headD 0, who := w, part := r.part, kind := k, allow := true,
                                                            seat := (pl.drop 1).headD 1, past := x == .recall || (pl.drop 2).headD 0 == 1, known := takes, heard := r.heard }
  | .says (.stop w x l) => (kindOf x).map fun k => { name := r.name, by_ := r.who, permits := r.under, who := w, part := r.part, kind := k, allow := false, known := l, heard := r.heard }
  | _ => none
def old (p : Part) (h : List Fact) : List Ecrdt.Fact := h.filterMap fun f => match f with | .record r => if r.doc = home ∧ r.part = p then (old1 r).map .rule else none | _ => none
theorem old1_doc {r : Record} {q : Ecrdt.Rule} (e : old1 r = some q) : q.doc = Ecrdt.home := by
  unfold old1 at e; split at e
  · obtain ⟨_, _, rfl⟩ := Option.map_eq_some_iff.mp e; rfl
  · obtain ⟨_, _, rfl⟩ := Option.map_eq_some_iff.mp e; rfl
  · cases e
theorem old1_word {r : Record} {q : Ecrdt.Rule} (e : old1 r = some q) : r.isWord := by unfold old1 at e; split at e <;> first | exact ⟨_, ‹_›⟩ | cases e
theorem ruled_old {p : Part} {h : List Fact} {q : Ecrdt.Rule} : Ecrdt.Ruled (old p h) q ↔ ∃ r, At h p r ∧ old1 r = some q := by
  unfold Ecrdt.Ruled old; rw [List.mem_filterMap]
  constructor
  · rintro ⟨⟨f, m, e⟩, _⟩
    split at e
    · split at e
      · obtain ⟨q', e', e2⟩ := Option.map_eq_some_iff.mp e; cases e2; rename_i c; exact ⟨_, ⟨⟨m, c.1⟩, c.2⟩, e'⟩
      · cases e
    · cases e
  · rintro ⟨r, a, e⟩; exact ⟨⟨_, a.1.1, by simp [a.1.2, a.2, e]⟩, old1_doc e⟩

def cite (r : Record) : Ecrdt.Cited := some ⟨r.name, r.under⟩
def allowed (h : List Fact) (w : Who) (p : Part) (c : Ecrdt.Cited) : Right → Prop
  | .recall => Ecrdt.MayRecall (old p h) w p c
  | .read => Ecrdt.Allowed (old p h) w p .read c
  | .add | .change => Ecrdt.Allowed (old p h) w p .write c
  | .manage | .admit => Ecrdt.Allowed (old p h) w p .manage c
  | _ => w = 0
def barred (h : List Fact) (w : Who) (p : Part) (c : Ecrdt.Cited) : Right → Prop
  | .recall | .read => Ecrdt.Barred (old p h) w p .read c
  | .add | .change => Ecrdt.Barred (old p h) w p .write c
  | .manage | .admit => Ecrdt.Barred (old p h) w p .manage c
  | _ => True
/-- This ending counts, and every permission that they have for this puts them below whoever made it. -/
def endsIt (h : List Fact) (d : Record) (w : Who) (p : Part) (x : Right) : Prop := w ≠ 0 ∧ ∃ k q, kindOf x = some k ∧ old1 d = some q ∧ Ecrdt.Ending (old p h) w p k q ∧
  ∀ r, Ecrdt.Counts (old p h) r → Ecrdt.About r w p k → r.allow = true → q.level < r.seat
open Classical in
noncomputable def ranked : Deciding where
  counts h s := Here h s ∧ s.isWord ∧ ((∃ q, old1 s = some q ∧ Ecrdt.Counts (old s.part h) q) ∨ old1 s = none ∧ s.who = 0)
  may h r x := allowed h r.who r.part (cite r) x
  out h r x := barred h r.who r.part (cite r) x ∧ ¬ allowed h r.who r.part (cite r) x
  now h w p x := allowed h w p none x
  acts _ _ _ := True
  once h r := r.who = 0 ∨ ∃ q, Ecrdt.Backed (old r.part h) q ∧ Ecrdt.About q r.who r.part .write ∧ q.allow = true ∧ q.name ∈ r.under
  most _ _ _ := 100000
  /- About that person, or about somebody whose word decides what they may do. -/
  say h s r _ := s.part = r.part ∧ ∃ q, old1 s = some q ∧ Ecrdt.Concerns (.rule q :: old r.part h) r.who q
  tells _ _ := False
  ends := endsIt
  cites h w p x := h.filterMap fun | .record r => if ∃ k q, kindOf x = some k ∧ old1 r = some q ∧ Ecrdt.Stands (old p h) w p k none q then some r.name else none | _ => none
  due h w p x n := (∃ r, At h p r ∧ r.name = n ∧ r.who = w ∧ (r.isWord ∧ x = .manage ∧ (∃ q, old1 r = some q ∧ Ecrdt.Counts (old p h) q) ∨
      ¬ r.isWord ∧ ¬ (barred h w p (cite r) x ∧ ¬ allowed h w p (cite r) x))) ∨
    ∃ k, kindOf x = some k ∧ (∃ d, Ecrdt.Ending (old p h) w p k d) ∧ ∀ d, Ecrdt.Ending (old p h) w p k d → n ∈ d.known

theorem ruled_near {p : Part} {h k : List Fact} (g : ∀ s, s.isWord → s.part = p → (Here h s ↔ Here k s)) (q : Ecrdt.Rule) : Ecrdt.Ruled (old p h) q ↔ Ecrdt.Ruled (old p k) q := by
  rw [ruled_old, ruled_old]
  exact exists_congr fun r => ⟨fun ⟨⟨x, y⟩, e⟩ => ⟨⟨(g r (old1_word e) y).mp x, y⟩, e⟩, fun ⟨⟨x, y⟩, e⟩ => ⟨⟨(g r (old1_word e) y).mpr x, y⟩, e⟩⟩
theorem counts_near {p : Part} {h k : List Fact} (g : ∀ s, s.isWord → s.part = p → (Here h s ↔ Here k s)) (q : Ecrdt.Rule) : Ecrdt.Counts (old p h) q ↔ Ecrdt.Counts (old p k) q :=
  Ecrdt.between (fun r x => (ruled_near g r).mp x) (fun r c => (ruled_near g r).mpr c.here) q
theorem backed_near {p : Part} {h k : List Fact} (g : ∀ s, s.isWord → s.part = p → (Here h s ↔ Here k s)) (q : Ecrdt.Rule) : Ecrdt.Backed (old p h) q ↔ Ecrdt.Backed (old p k) q :=
  ⟨Ecrdt.backed_mono fun r => (ruled_near g r).mp, Ecrdt.backed_mono fun r => (ruled_near g r).mpr⟩
theorem allowed_counts {h k : List Fact} {p : Part} (c : ∀ q, Ecrdt.Counts (old p h) q ↔ Ecrdt.Counts (old p k) q) (w : Who) (n : Ecrdt.Cited) (x : Right) :
    allowed h w p n x ↔ allowed k w p n x := by cases x <;> simp only [allowed, Ecrdt.allowed_eq c, Ecrdt.recall_eq c]
theorem barred_counts {h k : List Fact} {p : Part} (c : ∀ q, Ecrdt.Counts (old p h) q ↔ Ecrdt.Counts (old p k) q) (b : ∀ q, Ecrdt.Backed (old p h) q ↔ Ecrdt.Backed (old p k) q)
    (w : Who) (n : Ecrdt.Cited) (x : Right) : barred h w p n x ↔ barred k w p n x := by cases x <;> simp only [barred, Ecrdt.barred_eq c b]
theorem old_more (s : Record) (h : List Fact) (p : Part) : old p (.record s :: h) = (if s.doc = home ∧ s.part = p then ((old1 s).map Ecrdt.Fact.rule).toList else []) ++ old p h := by
  unfold old; rw [List.filterMap_cons]; dsimp only
  by_cases c : s.doc = home ∧ s.part = p
  · simp only [c, and_self, ite_true]; cases old1 s <;> rfl
  · simp only [ite_eq_right c]; rfl
theorem elsewhere {s : Record} {h : List Fact} {p : Part} (ne : s.part ≠ p) : old p (.record s :: h) = old p h := by rw [old_more, ite_eq_right fun c => ne c.2]; rfl

/-! One more word that is neither about somebody, nor about anybody whose word decides what they may do, changes nothing for them. -/
section
variable {g : List Ecrdt.Fact} {r : Ecrdt.Rule} {w : Who} (far : ¬ Ecrdt.Concerns (.rule r :: g) w r)
include far
theorem counts_far : ∀ q, Ecrdt.Concerns (.rule r :: g) w q → (Ecrdt.Counts (.rule r :: g) q ↔ Ecrdt.Counts g q) := by
  refine Ecrdt.byLevel fun q ih c => ?_
  have ne : q ≠ r := fun e => far (e ▸ c)
  rw [Ecrdt.counts_iff, Ecrdt.counts_iff, Ecrdt.ruled_more ne]
  refine and_congr_right fun here => or_congr Iff.rfl (exists_congr fun a => and_congr_left fun wi => ?_)
  have near : ∀ x : Ecrdt.Rule, x.level < a.seat → Ecrdt.About x q.by_ q.part .manage → (Ecrdt.Counts (.rule r :: g) x ↔ Ecrdt.Counts g x) := fun x l ab =>
    ih x (Nat.lt_of_lt_of_le l wi.1) (.decides x q ab.2.1 ab.1.1 ab.2.2 ((Ecrdt.ruled_more ne).mpr here.1) c)
  exact ⟨Ecrdt.stands_near near, Ecrdt.stands_near fun x l ab => (near x l ab).symm⟩
theorem backed_far : ∀ q, Ecrdt.Concerns (.rule r :: g) w q → (Ecrdt.Backed (.rule r :: g) q ↔ Ecrdt.Backed g q) := by
  refine Ecrdt.byLevel fun q ih c => ?_
  have ne : q ≠ r := fun e => far (e ▸ c)
  refine ⟨fun b => ?_, Ecrdt.backed_mono fun s m => ⟨List.mem_cons_of_mem _ m.1, m.2⟩⟩
  cases b with
  | first _ here is by_ => exact .first q ((Ecrdt.ruled_more ne).mp here) is by_
  | under _ a here is gives wi rest =>
    exact .under q a ((Ecrdt.ruled_more ne).mp here) is gives wi ((ih a (Nat.lt_of_lt_of_le (Ecrdt.lower gives.1.1 gives.2.1) wi.1) (.decides a q gives.1.2.1 gives.1.1.1 gives.1.2.2 here c)).mp rest)
end
section
variable {h k : List Fact} {p : Part} {w : Who} (c : ∀ q j, Ecrdt.About q w p j → (Ecrdt.Counts (old p h) q ↔ Ecrdt.Counts (old p k) q))
include c
theorem allowed_near (n : Ecrdt.Cited) (x : Right) : allowed h w p n x ↔ allowed k w p n x := by
  have s : ∀ j a, Ecrdt.Stands (old p h) w p j n a ↔ Ecrdt.Stands (old p k) w p j n a := fun j a =>
    ⟨Ecrdt.stands_near fun q _ ab => c q j ab, Ecrdt.stands_near fun q _ ab => (c q j ab).symm⟩
  cases x <;> simp only [allowed, Ecrdt.Allowed, Ecrdt.MayRecall, s]
theorem barred_near (b : ∀ q j, Ecrdt.About q w p j → (Ecrdt.Backed (old p h) q ↔ Ecrdt.Backed (old p k) q)) (n : Ecrdt.Cited) (x : Right) : barred h w p n x ↔ barred k w p n x := by
  have s : ∀ j, Ecrdt.Barred (old p h) w p j n ↔ Ecrdt.Barred (old p k) w p j n := fun j => by
    have e : ∀ d, Ecrdt.Ending (old p h) w p j d ↔ Ecrdt.Ending (old p k) w p j d := fun d => by
      unfold Ecrdt.Ending Ecrdt.EndingBy
      constructor
      · rintro ⟨x, y, z, u⟩; exact ⟨(c d j y).mp x, y, z, fun q cq aq => u q ((c q j aq).mpr cq) aq⟩
      · rintro ⟨x, y, z, u⟩; exact ⟨(c d j y).mpr x, y, z, fun q cq aq => u q ((c q j aq).mp cq) aq⟩
    have f : Ecrdt.Fallen (old p h) w p j n ↔ Ecrdt.Fallen (old p k) w p j n := exists_congr fun q =>
      ⟨fun ⟨x, y, z, u⟩ => ⟨(b q j z).mp x, fun t => y ((c q j z).mpr t), z, u⟩, fun ⟨x, y, z, u⟩ => ⟨(b q j z).mpr x, fun t => y ((c q j z).mp t), z, u⟩⟩
    have g : Ecrdt.GrantedBy (Ecrdt.Counts (old p h)) w p j n ↔ Ecrdt.GrantedBy (Ecrdt.Counts (old p k)) w p j n := or_congr .rfl (exists_congr fun q =>
      ⟨fun ⟨x, y, z⟩ => ⟨(c q j y).mp x, y, z⟩, fun ⟨x, y, z⟩ => ⟨(c q j y).mpr x, y, z⟩⟩)
    have a : ∀ m, Ecrdt.Arrived (old p h) w p m ↔ Ecrdt.Arrived (old p k) w p m := fun m => exists_congr fun q => exists_congr fun i =>
      ⟨fun ⟨x, y, z⟩ => ⟨(b q i y).mp x, y, z⟩, fun ⟨x, y, z⟩ => ⟨(b q i y).mpr x, y, z⟩⟩
    unfold Ecrdt.Barred; simp only [e, f, g, a]
  cases x <;> simp only [barred, s]
end
theorem act_old {x : Record} (act : ¬ x.isWord) (h : List Fact) (p : Part) : old p (.record x :: h) = old p h := by
  have : old1 x = none := by cases e : old1 x with | none => rfl | some q => exact absurd (old1_word e) act
  rw [old_more, this]; split <;> rfl
theorem Agree.word {p : Part} {h k : List Fact} (g : Agree p h k) (s : Record) (n : Near p s.part) : Here h s ↔ Here k s :=
  ⟨fun x => ⟨(g (.record s) ⟨x.2, n⟩).mp x.1, x.2⟩, fun x => ⟨(g (.record s) ⟨x.2, n⟩).mpr x.1, x.2⟩⟩
theorem founder_may {h : List Fact} {w : Who} {p : Part} {c : Ecrdt.Cited} (e : w = 0) : ∀ x, allowed h w p c x := fun x => by cases x <;> first | exact .inl e | exact e
theorem ranked_lawful : ranked.Lawful where
  entitled {h s w x} c b t := by
    show allowed h s.who s.part (cite s) x
    rcases c.2.2 with ⟨q, e, cq⟩ | ⟨_, z⟩
    · -- A word about a right takes the right to manage, and that is what `Counts` asks for.
      have m : x = .manage ∧ q.by_ = s.who ∧ q.part = s.part ∧ q.cited = cite s := by
        unfold old1 at e; rw [b] at e
        cases w <;> first | cases e | (obtain ⟨_, _, rfl⟩ := Option.map_eq_some_iff.mp e; cases t; exact ⟨rfl, rfl, rfl, rfl⟩)
      obtain ⟨rfl, e1, e2, e3⟩ := m
      rcases (Ecrdt.counts_iff.mp cq).2 with f | ⟨r, st, _⟩
      · exact .inl (e1 ▸ f)
      · exact .inr ⟨r, by rw [e1, e2, e3] at st; exact st⟩
    · exact founder_may z x
  here x := ⟨x.1, x.2.1⟩
  near {p h k} g := by
    have g := g.word
    have c (q) (n : q = p ∨ q = everywhere) := counts_near (p := q) (h := h) (k := k) fun s _ e => g s (e ▸ n)
    have b (q) (n : q = p ∨ q = everywhere) := backed_near (p := q) (h := h) (k := k) fun s _ e => g s (e ▸ n)
    refine ⟨fun s n => ?_, fun r e => ⟨fun x => ?_, ?_⟩, fun w => ⟨rfl, fun x => allowed_counts (c p (.inl rfl)) w none x⟩⟩
    · show _ ∧ _ ∧ _ ↔ _ ∧ _ ∧ _
      simp only [c s.part n]
      exact ⟨fun ⟨x, y, z⟩ => ⟨(g s n).mp x, y, z⟩, fun ⟨x, y, z⟩ => ⟨(g s n).mpr x, y, z⟩⟩
    · subst e; exact ⟨allowed_counts (c _ (.inl rfl)) _ _ x, and_congr (barred_counts (c _ (.inl rfl)) (b _ (.inl rfl)) _ _ x) (not_congr (allowed_counts (c _ (.inl rfl)) _ _ x))⟩
    · subst e; show _ ∨ _ ↔ _ ∨ _; simp only [b r.part (.inl rfl)]
  device _ _ _ := .rfl
  one m o := o.2 m
  idle {h s} w _ no := by
    have all : ∀ p q, Ecrdt.Counts (old p (.record s :: h)) q ↔ Ecrdt.Counts (old p h) q := by
      intro p q
      by_cases c : s.doc = home ∧ s.part = p
      · cases e : old1 s with
        | none => rw [old_more, ite_eq_left c, e]; rfl
        | some d =>
          have : old p (.record s :: h) = .rule d :: old p h := by rw [old_more, ite_eq_left c, e]; rfl
          rw [this]
          refine Ecrdt.idle (fun cd => no ⟨⟨.head _, c.1⟩, w, .inl ⟨d, e, ?_⟩⟩) q
          rw [c.2, this]; exact cd
      · rw [old_more, ite_eq_right c]; rfl
    exact ⟨fun r x => allowed_counts (all _) _ _ x, fun w p x => allowed_counts (all p) w none x⟩
  quiet {h s r x} _ no := by
    have near : ∀ q j, Ecrdt.About q r.who r.part j → (Ecrdt.Counts (old r.part (.record s :: h)) q ↔ Ecrdt.Counts (old r.part h) q) ∧
        (Ecrdt.Backed (old r.part (.record s :: h)) q ↔ Ecrdt.Backed (old r.part h) q) := by
      by_cases c : s.doc = home ∧ s.part = r.part
      · cases e : old1 s with
        | none => rw [old_more, ite_eq_left c, e]; exact fun _ _ _ => ⟨.rfl, .rfl⟩
        | some d =>
          rw [show old r.part (.record s :: h) = .rule d :: old r.part h by rw [old_more, ite_eq_left c, e]; rfl]
          have far : ¬ Ecrdt.Concerns (.rule d :: old r.part h) r.who d := fun q => no ⟨c.2, d, e, q⟩
          exact fun q j ab => ⟨counts_far far q (.about q ab.2.1), backed_far far q (.about q ab.2.1)⟩
      · rw [old_more, ite_eq_right c]; exact fun _ _ _ => ⟨.rfl, .rfl⟩
    have a := allowed_near (fun q j ab => (near q j ab).1) (cite r) x
    exact ⟨a, and_congr (barred_near (fun q j ab => (near q j ab).1) (fun q j ab => (near q j ab).2) (cite r) x) (not_congr a), fun _ =>
      or_congr .rfl (exists_congr fun q => ⟨fun ⟨x, y, z⟩ => ⟨(near q _ y).2.mp x, y, z⟩, fun ⟨x, y, z⟩ => ⟨(near q _ y).2.mpr x, y, z⟩⟩)⟩
  still {h x} act _ := by
    have e := act_old act h
    have al : ∀ w p c y, allowed (.record x :: h) w p c y ↔ allowed h w p c y := fun w p c y => by cases y <;> simp only [allowed, e]
    have ba : ∀ w p c y, barred (.record x :: h) w p c y ↔ barred h w p c y := fun w p c y => by cases y <;> simp only [barred, e]
    refine ⟨fun s => ?_, fun r => ⟨fun y => ⟨al _ _ _ y, and_congr (ba _ _ _ y) (not_congr (al _ _ _ y))⟩, ?_⟩, fun w p => ⟨rfl, fun y => al w p none y⟩⟩
    · show _ ∧ _ ∧ _ ↔ _ ∧ _ ∧ _
      rw [e]
      exact ⟨fun ⟨⟨i, d⟩, w, z⟩ => ⟨⟨(List.mem_cons.mp i).resolve_left fun q => act (by cases q; exact w), d⟩, w, z⟩, fun ⟨⟨i, d⟩, w, z⟩ => ⟨⟨.tail _ i, d⟩, w, z⟩⟩
    · show _ ∨ _ ↔ _ ∨ _; rw [e]
  somebody _ := ⟨0, .inl rfl⟩
  settled {h s q l} b c later := by
    have n : old1 s = none := by unfold old1; rw [b]
    exact ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, c.2.1, .inr ⟨n, (c.2.2.resolve_left fun ⟨_, e, _⟩ => by rw [n] at e; cases e).2⟩⟩
  dropped {h s n'} b c later := by
    have n : old1 s = none := by unfold old1; rw [b]
    exact ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, c.2.1, .inr ⟨n, (c.2.2.resolve_left fun ⟨_, e, _⟩ => by rw [n] at e; cases e).2⟩⟩
end Ecrdt.One
