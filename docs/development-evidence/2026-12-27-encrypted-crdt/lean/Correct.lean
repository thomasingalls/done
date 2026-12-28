import Model
import Force
/-! The model's answers are exactly `Good` and `Bad`. -/
namespace Ecrdt.Model
open Verdict

theorem mem_acts {h : List Fact} {x : Edit} : x ∈ acts h ↔ Said h x := by
  unfold acts Said; rw [List.mem_filterMap]
  constructor
  · rintro ⟨f, hf, e⟩; cases f <;> simp at e; obtain ⟨d, rfl⟩ := e; exact ⟨hf, d⟩
  · rintro ⟨m, d⟩; exact ⟨_, m, by simp [d]⟩
theorem mem_rules {h : List Fact} {r : Rule} : r ∈ rules h ↔ Ruled h r := by
  unfold rules Ruled; rw [List.mem_filterMap]
  constructor
  · rintro ⟨f, hf, e⟩; cases f <;> simp at e; obtain ⟨d, rfl⟩ := e; exact ⟨hf, d⟩
  · rintro ⟨m, d⟩; exact ⟨_, m, by simp [d]⟩
theorem someAct_iff (h : List Fact) (p : Edit → Bool) : someAct h p = true ↔ ∃ x, Said h x ∧ p x = true := by
  unfold someAct; rw [List.any_eq_true]; exact exists_congr fun _ => and_congr mem_acts Iff.rfl
theorem someRule_iff (h : List Fact) (p : Rule → Bool) : someRule h p = true ↔ ∃ x, Ruled h x ∧ p x = true := by
  unfold someRule; rw [List.any_eq_true]; exact exists_congr fun _ => and_congr mem_rules Iff.rfl
theorem everyRule_iff (h : List Fact) (p : Rule → Bool) : everyRule h p = true ↔ ∀ x, Ruled h x → p x = true := by
  unfold everyRule; rw [List.all_eq_true]; exact forall_congr' fun _ => by rw [mem_rules]

theorem on_iff (r : Rule) (p) : on r p = true ↔ r.On p := by
  simp only [on, Rule.On, Bool.and_eq_true, beq_iff_eq, List.all_eq_true, decide_eq_true_eq, Bool.or_eq_true, bne_iff_ne, Bool.not_eq_true', ← Bool.not_eq_true,
    ← Decidable.imp_iff_not_or, and_assoc, ne_eq]
theorem concerns_iff (r : Rule) (w p k) : concerns r w p k = true ↔ About r w p k := by simp [concerns, About, on_iff, and_assoc]
theorem citedBy_iff (r : Rule) (n : Cited) : citedBy r n = true ↔ CitedBy r n := by unfold citedBy CitedBy; cases n <;> simp
theorem covers_iff (r : Rule) (n : Cited) : covers r n = true ↔ Covers r n := by unfold covers Covers; cases n <;> simp
theorem over_iff (r d : Rule) : over r d = true ↔ Over r d := by simp [over, Over, and_assoc]
theorem goesOn_iff (r b : Rule) : goesOn r b = true ↔ r.GoesOn b := by
  simp [goesOn, Rule.GoesOn, concerns_iff, and_assoc, Decidable.imp_iff_not_or]
theorem reaches_iff (d r b : Rule) : reaches d r b = true ↔ Reaches d r b := by
  rw [reaches, Reaches, Bool.and_eq_true, decide_eq_true_eq, Bool.not_eq_true', ← over_iff, ← over_iff, ← List.contains_iff_mem, ← Bool.or_eq_true, ← Bool.and_eq_true,
    Bool.not_eq_true]
theorem within_iff (r a : Rule) : within r a = true ↔ r.Within a := by simp [within, Rule.Within, Decidable.imp_iff_not_or]
section
variable {h : List Fact} {yes : Rule → Bool} {ok : Rule → Prop} (is : ∀ r, yes r = true ↔ ok r) (here : ∀ r, ok r → Ruled h r)
include is here
theorem endingBy_iff (w p k d) : endingBy h yes w p k d = true ↔ EndingBy ok w p k d := by
  unfold endingBy EndingBy
  rw [Bool.and_eq_true, Bool.and_eq_true, Bool.and_eq_true, is, concerns_iff, Bool.not_eq_true', everyRule_iff]
  refine ⟨fun ⟨⟨⟨ab, no⟩, y⟩, all⟩ => ⟨y, ab, no, fun c hc abc nc ov => ?_⟩, fun ⟨y, ab, no, all⟩ => ⟨⟨⟨ab, no⟩, y⟩, fun c _ => ?_⟩⟩
  · have := all c (here c hc); simp [(concerns_iff ..).mpr abc, nc, (over_iff ..).mpr ov, (is c).mpr hc] at this
  · rw [Bool.not_eq_true', ← Bool.not_eq_true]
    simp only [Bool.and_eq_true, concerns_iff, Bool.not_eq_true', over_iff, is]
    exact fun e => all c e.2 e.1.1.1 e.1.1.2 e.1.2
theorem standsBy_iff (w p k n r) : standsBy h yes w p k n r = true ↔ StandsBy ok w p k n r := by
  have past : ∀ b, (everyRule h fun d => (n.any fun c => d.known.contains c.act) || !reaches d r b || !endingBy h yes w p k d) = true ↔
      ∀ d, EndingBy ok w p k d → Reaches d r b → ∃ c, n = some c ∧ c.act ∈ d.known := fun b => by
    have each : ∀ d, ((n.any fun c => d.known.contains c.act) || !reaches d r b || !endingBy h yes w p k d) = true ↔
        (EndingBy ok w p k d → Reaches d r b → ∃ c, n = some c ∧ c.act ∈ d.known) := fun d => by
      rw [← endingBy_iff is here, ← reaches_iff]
      cases endingBy h yes w p k d <;> cases reaches d r b <;> cases n <;> simp
    exact (everyRule_iff ..).trans ⟨fun all d e => (each d).mp (all d (here d e.1)) e, fun all d _ => (each d).mpr (all d)⟩
  unfold standsBy StandsBy ThroughBy; dsimp only
  simp only [Bool.and_eq_true, Bool.or_eq_true, is, concerns_iff, covers_iff, past, citedBy_iff, someRule_iff, goesOn_iff]
  constructor
  · rintro ⟨⟨⟨⟨ab, al⟩, cv⟩, y⟩, q | ⟨c, b, _, ⟨g, q⟩, yb⟩⟩
    · exact ⟨y, ab, al, cv, r, .inl rfl, q⟩
    · exact ⟨y, ab, al, cv, b, .inr ⟨c, yb, g⟩, q⟩
  · rintro ⟨y, ab, al, cv, b, rfl | ⟨c, yb, g⟩, q⟩
    · exact ⟨⟨⟨⟨ab, al⟩, cv⟩, y⟩, .inl q⟩
    · exact ⟨⟨⟨⟨ab, al⟩, cv⟩, y⟩, .inr ⟨c, b, here b yb, ⟨g, q⟩, yb⟩⟩
end
theorem countsTo_iff (h : List Fact) : ∀ m r, countsTo h m r = true ↔ CountsTo h m r := by
  have here : ∀ m r, CountsTo h m r → Ruled h r := fun m r c => by cases m with | zero => cases c | succ m => exact c.1.1
  intro m; induction m with
  | zero => exact fun r => by simp [countsTo, CountsTo]
  | succ m ih =>
    intro r
    simp only [countsTo, CountsTo, Bool.and_eq_true, List.contains_iff_mem, mem_rules, on_iff, Bool.or_eq_true, beq_iff_eq, someRule_iff, standsBy_iff ih (here m), within_iff]
    exact and_congr_right fun _ => or_congr Iff.rfl (exists_congr fun a => and_iff_right_of_imp fun x => here m a x.1.1)
theorem counts_iff (h : List Fact) (r : Rule) : counts h r = true ↔ Counts h r := countsTo_iff h _ r
theorem backedTo_iff (h : List Fact) : ∀ m r, r.level < m → (backedTo h m r = true ↔ Backed h r) := by
  intro m; induction m with
  | zero => exact fun _ a => absurd a (Nat.not_lt_zero _)
  | succ m ih =>
    intro r lt
    simp only [backedTo, Bool.and_eq_true, List.contains_iff_mem, mem_rules, on_iff, Bool.or_eq_true, beq_iff_eq, someRule_iff, concerns_iff, citedBy_iff, within_iff, and_assoc]
    constructor
    · rintro ⟨hr, is, f | ⟨a, _, b, ab, al, cv, wi⟩⟩
      · exact .first r hr is f
      · exact .under r a hr is ⟨ab, al, cv⟩ wi ((ih a (by have := ab.1.2.2.2 al; have := wi.1; omega)).mp b)
    · intro b; cases b with
      | first _ hr is f => exact ⟨hr, is, .inl f⟩
      | under _ a hr is g wi rest =>
        refine ⟨hr, is, .inr ⟨a, by cases rest <;> assumption, (ih a (by have := g.1.1.2.2.2 g.2.1; have := wi.1; omega)).mpr rest, g.1, g.2.1, g.2.2, wi⟩⟩
theorem backed_iff (h : List Fact) (r : Rule) : backed h r = true ↔ Backed h r := backedTo_iff h _ r (Nat.lt_succ_self _)
/-- What counts is here, so asking for that as well asks for nothing more. -/
theorem some_there {h : List Fact} {P : Rule → Prop} (t : ∀ r, P r → Ruled h r) : (∃ r, Ruled h r ∧ P r) ↔ ∃ r, P r := exists_congr fun r => and_iff_right_of_imp (t r)

theorem granted_iff (h : List Fact) (w p k n) : granted h w p k n = true ↔ GrantedBy (Counts h) w p k n := by
  simp only [granted, GrantedBy, Bool.or_eq_true, beq_iff_eq, someRule_iff, Bool.and_eq_true, counts_iff, concerns_iff, covers_iff, and_assoc]
  exact or_congr Iff.rfl (some_there fun _ x => x.1.here)
theorem ending_iff (h : List Fact) (w p k) (d : Rule) : ending h w p k d = true ↔ Ending h w p k d := endingBy_iff (counts_iff h) (fun _ => Counts.here) ..
theorem holding_iff (h : List Fact) (w p k n r) : holding h w p k n r = true ↔ Stands h w p k n r := standsBy_iff (counts_iff h) (fun _ => Counts.here) ..
theorem stands_iff (h : List Fact) (w p k n) : stands h w p k n = true ↔ Allowed h w p k n := by
  simp only [stands, Allowed, Bool.or_eq_true, someRule_iff, beq_iff_eq, holding_iff]
  exact or_congr Iff.rfl (some_there fun _ x => x.1.here)
theorem recalls_iff (h : List Fact) (w p n) : recalls h w p n = true ↔ MayRecall h w p n := by
  simp only [recalls, MayRecall, Bool.or_eq_true, someRule_iff, beq_iff_eq, Bool.and_eq_true, holding_iff]
  exact or_congr Iff.rfl (some_there fun _ x => x.1.1.here)
theorem heard_iff (h : List Fact) (p n) : heard h p n = true ↔ Heard h p n := by
  simp only [heard, Heard, someRule_iff, Bool.and_eq_true, on_iff, beq_iff_eq]
theorem arrived_iff (h : List Fact) (w p m) : arrived h w p m = true ↔ Arrived h w p m := by
  simp only [arrived, Arrived, About, someRule_iff, Bool.and_eq_true, on_iff, beq_iff_eq, backed_iff, and_assoc]
  exact exists_congr fun r => ⟨fun ⟨_, a, b, c, d⟩ => ⟨r.kind, a, b, c, rfl, d⟩, fun ⟨_, a, b, c, _, d⟩ => ⟨a.here, a, b, c, d⟩⟩
theorem fallen_iff (h : List Fact) (w p k n) : fallen h w p k n = true ↔ Fallen h w p k n := by
  simp only [fallen, Fallen, someRule_iff, Bool.and_eq_true, backed_iff, Bool.not_eq_true', ← Bool.not_eq_true, counts_iff, concerns_iff, citedBy_iff, and_assoc]
  exact some_there fun _ x => x.1.here
theorem barred_iff (h : List Fact) (w p k n) : barred h w p k n = true ↔ Barred h w p k n := by
  unfold barred Barred
  rw [Bool.or_eq_true, Bool.and_eq_true, Bool.or_eq_true, granted_iff, fallen_iff, someRule_iff]
  refine or_congr (and_congr (exists_congr fun d => ?_) (or_congr Iff.rfl ?_)) Iff.rfl
  · rw [Bool.and_eq_true, ending_iff]
    refine (and_iff_right_of_imp fun x => x.1.1.here).trans ?_; cases n <;> simp
  · cases n <;> simp [arrived_iff]
theorem out_iff (h : List Fact) (e k) : out h e k = true ↔ Out h e k := by
  cases k <;> simp only [out, Out, Bool.and_eq_true, barred_iff, Bool.not_eq_true', ← Bool.not_eq_true, stands_iff, recalls_iff]

theorem wellMade_iff (e : Edit) : (e.doc != home) = false ∧ wellMade e = true ↔ WellMade e := by
  unfold wellMade
  simp only [Bool.and_eq_true, List.all_eq_true, decide_eq_true_eq, Bool.or_eq_true,
    List.isEmpty_iff, beq_iff_eq, bne_eq_false_iff_eq]
  constructor
  · rintro ⟨d, ⟨⟨⟨a, b⟩, b'⟩, c⟩, f⟩
    refine ⟨d, a, b, b', ?_, ?_⟩
    · intro m hm; rw [hm] at c; simpa using c
    · intro ne; exact f.resolve_left ne
  · intro w
    refine ⟨w.here, ⟨⟨⟨w.backwards, w.cites⟩, w.hears⟩, ?_⟩, ?_⟩
    · cases u : e.undoes with
      | none => rfl
      | some m => simp [w.claim m u]
    · by_cases z : e.erases = []
      · exact .inl z
      · exact .inr (w.erasing z)

theorem crosses_iff (h : List Fact) (e : Edit) : crosses h e = false ↔ Straight h e := by
  rw [← Bool.not_eq_true, crosses, someAct_iff]
  simp only [Bool.or_eq_true, Bool.and_eq_true, List.contains_iff_mem, bne_iff_ne, beq_iff_eq]
  constructor
  · intro n x hx
    exact ⟨fun t => Classical.byContradiction fun c => n ⟨x, hx, .inl ⟨t, c⟩⟩,
      fun t => Classical.byContradiction fun c => n ⟨x, hx, .inr ⟨t, c⟩⟩⟩
  · rintro s ⟨x, hx, ⟨a, b⟩ | ⟨a, b⟩⟩
    · exact b ((s x hx).1 a)
    · exact b ((s x hx).2 a)
theorem peeks_iff (h : List Fact) (e : Edit) : peeks h e = false ↔ MayReverse h e := by
  unfold MayReverse Recalls
  rw [← Bool.not_eq_true, peeks, Bool.and_eq_true, someAct_iff, Bool.not_eq_true', ← Bool.not_eq_true, recalls_iff]
  simp only [Bool.and_eq_true, List.contains_iff_mem, bne_iff_ne]
  exact ⟨fun n r => Classical.byContradiction fun c => n ⟨r, c⟩, fun q ⟨r, c⟩ => c (q r)⟩
theorem known_iff (h : List Fact) (n : Name) : known h n = true ↔ Known h n := by
  unfold known; rw [someAct_iff]; simp [Known]

theorem judge_spec (h : List Fact) : ∀ k e, e.name < k →
    (judge k h e = .accepted ↔ Good h e) ∧ ((judge k h e).isRefused = true ↔ Bad h e) := by
  intro k
  induction k with
  | zero => intro e lt; exact absurd lt (Nat.not_lt_zero _)
  | succ k ih =>
    intro e lt
    have refusing : ∀ w, Bad h e → (Verdict.refused w = .accepted ↔ Good h e) ∧
        ((Verdict.refused w).isRefused = true ↔ Bad h e) := fun w b =>
      ⟨⟨fun a => (by cases a), fun g => absurd g (not_both b)⟩, ⟨fun _ => b, fun _ => rfl⟩⟩
    unfold judge
    dsimp only
    split
    · rename_i c
      exact refusing _ (.unmade e fun wm => by simp [wm.here] at c)
    rename_i c1
    split
    · rename_i c
      exact refusing _ (.unmade e fun wm => by simp [((wellMade_iff e).mpr wm).2] at c)
    rename_i c2
    have wm : WellMade e := (wellMade_iff e).mp ⟨by simpa using c1, by simpa using c2⟩
    have below : ∀ x : Edit, x.name ∈ e.needs → x.name < k := fun x hx =>
      Nat.lt_of_lt_of_le (wm.backwards _ (needs_names hx)) (Nat.le_of_lt_succ lt)
    have okk : ∀ n ∈ e.needs, (someAct h (fun x => x.name == n && judge k h x == .accepted) = true ↔
        ∃ x, Said h x ∧ x.name = n ∧ Good h x) := by
      intro n hn
      rw [someAct_iff]
      refine exists_congr fun x => and_congr Iff.rfl ?_
      rw [Bool.and_eq_true, beq_iff_eq, beq_iff_eq]
      exact ⟨fun p => ⟨p.1, (ih x (below x (p.1 ▸ hn))).1.mp p.2⟩, fun p => ⟨p.1, (ih x (below x (p.1 ▸ hn))).1.mpr p.2⟩⟩
    have badd : ∀ n ∈ e.needs, (someAct h (fun x => x.name == n && (judge k h x).isRefused) = true ↔
        ∃ x, Said h x ∧ x.name = n ∧ Bad h x) := by
      intro n hn
      rw [someAct_iff]
      refine exists_congr fun x => and_congr Iff.rfl ?_
      rw [Bool.and_eq_true, beq_iff_eq]
      exact ⟨fun p => ⟨p.1, (ih x (below x (p.1 ▸ hn))).2.mp p.2⟩, fun p => ⟨p.1, (ih x (below x (p.1 ▸ hn))).2.mpr p.2⟩⟩
    split
    · rename_i c
      exact refusing _ (.crosses e fun s => by rw [(crosses_iff h e).mpr s] at c; cases c)
    rename_i c3
    have st : Straight h e := (crosses_iff h e).mp (by simpa using c3)
    split
    · rename_i c
      exact refusing _ (.denied e ((out_iff ..).mp c))
    rename_i c4
    have al : GrantedBy (Counts h) e.author e.part .write e.cited → MayWrite h e := by
      intro g; have g : Granted h e.author e.part .write e.cited := .inl g
      by_cases b : Barred h e.author e.part .write e.cited
      · exact Classical.byContradiction fun no => c4 ((out_iff ..).mpr ⟨b, no⟩)
      · exact allowed_or_barred g b
    split
    · rename_i c
      rw [List.any_eq_true] at c
      obtain ⟨n, hn, c⟩ := c
      rw [Bool.and_eq_true, Bool.not_eq_true'] at c
      obtain ⟨x, sx, nx, bx⟩ := (badd n hn).mp c.1
      refine refusing _ (.rests e x (nx ▸ hn) sx bx fun y sy ny gy => ?_)
      have := (okk n hn).mpr ⟨y, sy, ny.trans nx, gy⟩
      rw [this] at c; cases c.2
    rename_i c5
    have noBad : ¬ Bad h e := by
      intro b
      cases b with
      | unmade _ f => exact f wm
      | crosses _ f => exact f st
      | denied _ o => exact c4 ((out_iff ..).mpr o)
      | rests _ x need said bad only =>
        refine c5 (List.any_eq_true.mpr ⟨x.name, need, ?_⟩)
        rw [Bool.and_eq_true, Bool.not_eq_true']
        refine ⟨(badd x.name need).mpr ⟨x, said, rfl, bad⟩, ?_⟩
        rw [← Bool.not_eq_true, okk x.name need]
        rintro ⟨y, sy, ny, gy⟩; exact only y sy ny gy
    have waits : ∀ w, ¬ Good h e → (Verdict.waiting w = .accepted ↔ Good h e) ∧
        ((Verdict.waiting w).isRefused = true ↔ Bad h e) := fun w ng =>
      ⟨⟨fun a => (by cases a), fun g => absurd g ng⟩, ⟨fun a => (by cases a), fun b => absurd b noBad⟩⟩
    split
    · rename_i c
      refine waits _ fun g => ?_
      have : GrantedBy (Counts h) e.author e.part .write e.cited := g.isMay.imp id fun ⟨r, hr, ab, al, cv, _⟩ => ⟨r, hr, ab, al, cv⟩
      rw [(granted_iff ..).mpr this, (peeks_iff h e).mpr g.isBack] at c; cases c
    rename_i c6
    rw [Bool.or_eq_true, not_or, Bool.not_eq_true', Bool.not_eq_false, Bool.not_eq_true] at c6
    have gr := (granted_iff ..).mp c6.1
    have back : MayReverse h e := (peeks_iff h e).mp c6.2
    split
    · rename_i c
      rw [Bool.and_eq_true, List.all_eq_true, List.all_eq_true] at c
      have g : Good h e := .build wm st (al gr) back (fun n hn => (known_iff h n).mp (c.1 n hn)) fun n hn => (okk n hn).mp (c.2 n hn)
      exact ⟨⟨fun _ => g, fun _ => rfl⟩, ⟨fun a => (by cases a), fun b => absurd b noBad⟩⟩
    · rename_i c
      refine waits _ fun g => c ?_
      rw [Bool.and_eq_true, List.all_eq_true, List.all_eq_true]
      exact ⟨fun n hn => (known_iff h n).mpr (g.isCovered n hn), fun n hn => (okk n hn).mpr (g.isMet n hn)⟩

theorem accepted_iff (h : List Fact) (e : Edit) : verdict h e = .accepted ↔ Good h e :=
  (judge_spec h (e.name + 1) e (Nat.lt_succ_self _)).1
theorem refused_iff (h : List Fact) (e : Edit) : (verdict h e).isRefused = true ↔ Bad h e :=
  (judge_spec h (e.name + 1) e (Nat.lt_succ_self _)).2
end Ecrdt.Model
