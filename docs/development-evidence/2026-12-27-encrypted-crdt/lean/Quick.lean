import TableRight
/-! A library that keeps what it has worked out. When something arrives, only the verdicts that it can concern are worked out again.
    `Tables.take` is the method, and stands first. `take_right` proves that afterwards the tables say all that the evidence says, whatever came before.
    `work_act`, `work_rule` and `work_none` say how many verdicts are worked out for it, and `quiet` which items may look different afterwards. At the end
    stands the library, and `answers` and `anywhere` say that everything it says and writes is what the model says and writes, whatever arrived in
    whatever order and however often it tidied up.

    Nothing is assumed about names, except in `alone` and `quiet`. -/
namespace Ecrdt.Quick
open Model (on clash wellMade lockOf someAct_iff someRule_iff verdict)
namespace Tables

/-- After this fact has been written down, the names under which something may have to be judged again.
    For an act that is the act itself and whatever covers it. What needs it was waiting for it and goes on waiting, unless the act turns out to count or
    to be refused, and then `settle` sees to that. For a refusal it is all that this person did in that part. A permission concerns only what cites it and
    what it lists. The founder needs none, and nobody else can give one. The rest concerns no verdict. -/
def touched (t : Tables) : Fact → List Name
  | .said x => if x.doc == home then x.name :: ((t.coverers.at x.name).map (·.name)).filter (x.name < ·) else []
  | .rule r =>
    let theirs (x : Edit) := x.author == r.who && x.part == r.part
    if r.doc != home || !on r r.part || r.who == founder then []
    else if r.allow then ((t.citers.at r.name).filter theirs).map (·.name) ++ r.known.filter fun n => t.act n theirs
    else (t.theirs.at (r.who, r.part)).map (·.name)
  | _ => []
/-- Writes down one fact, unless it is here, and notes what may have to be judged again. -/
def hear : Tables × Names → Fact → Tables × Names
  | (t, todo), f => if t.here.contains f then (t, todo) else
    let t := t.file f
    (t, addNames todo (t.touched f))
/-- Takes in a list of facts: writes all of them down, and then judges what they may concern, each act at most once. If a verdict changes, whatever
    needs that act is judged too. Also says which names it judged. -/
def take (t : Tables) (l : List Fact) : Tables × List Name :=
  match l.foldl hear (t, ∅) with
  | (t, todo) => settle t.top t todo 0 []
end Tables

/-! ### What an arrival cannot touch

    `step` is one step of the model. These say when it gives the same for one act in two histories. -/

theorem step_near {a b : List Fact} {ok bad} {x : Edit} (wm : wellMade x = true → Model.crosses a x = Model.crosses b x ∧ Model.out a x .write = Model.out b x .write ∧
    Model.granted a x.author x.part .write x.cited = Model.granted b x.author x.part .write x.cited ∧ Model.peeks a x = Model.peeks b x ∧
    ∀ n ∈ x.covers, Model.known a n = Model.known b n) : step a ok bad x = step b ok bad x := by
  unfold step
  by_cases q : wellMade x = true
  · obtain ⟨c, o, g, p, k⟩ := wm q
    rw [c, o, g, p, show x.covers.all (Model.known a) = x.covers.all (Model.known b) by
      rw [Bool.eq_iff_iff, List.all_eq_true, List.all_eq_true]; exact forall_congr' fun n => forall_congr' fun m => by rw [k n m]]
  · rw [show (!wellMade x) = true by simpa using q]; rfl
theorem step_same {a b : List Fact} (acts : ∀ y, Said a y ↔ Said b y) (rules : ∀ r, Ruled a r ↔ Ruled b r) (ok bad x) : step a ok bad x = step b ok bad x := by
  refine step_near fun _ => ⟨Model.act_same acts fun _ => rfl, ?_, ?_, ?_, fun n _ => Model.act_same acts fun _ => rfl⟩
  · rw [Bool.eq_iff_iff, Model.out_iff, Model.out_iff]
    exact and_congr (Model.barred_near fun s _ _ => rules s) (not_congr (Model.allowed_near fun s _ => rules s))
  · rw [Bool.eq_iff_iff, Model.granted_iff, Model.granted_iff]; exact Model.granted_near fun s _ => rules s
  · unfold Model.peeks
    rw [Model.act_same acts fun _ => rfl, show Model.recalls a x.author x.part x.cited = Model.recalls b x.author x.part x.cited by
      rw [Bool.eq_iff_iff, Model.recalls_iff, Model.recalls_iff]; exact Model.recall_near fun s _ => rules s]
/-- An act that `x` does not cover changes nothing for `x`, as long as nothing changes for what `x` needs. -/
theorem step_act {h g : List Fact} {e x : Edit} {ok bad} (acts : ∀ y, Said g y ↔ y = e ∨ Said h y) (rules : ∀ r, Ruled g r ↔ Ruled h r)
    (off : wellMade x = true → e.name ∉ x.covers) : step g ok bad x = step h ok bad x := by
  refine step_near fun wm => ?_
  have off := off wm
  have free : ∀ p : Edit → Bool, p e = false → Model.someAct g p = Model.someAct h p := fun p q => by
    rw [Bool.eq_iff_iff, someAct_iff, someAct_iff]; simp only [acts]
    exact exists_congr fun y => and_congr_left fun py => or_iff_right fun s => by rw [s, q] at py; cases py
  have nc : x.covers.contains e.name = false := by simpa using off
  have nl : x.lifts.contains e.name = false := by simpa using fun m => off (lifts_covers m)
  have nu : (x.undoes == some e.name) = false := by
    rw [← Bool.not_eq_true, beq_iff_eq]; intro u
    unfold wellMade at wm; simp only [Bool.and_eq_true, u, Option.all_some, beq_iff_eq] at wm
    refine off ?_; unfold Edit.covers; rw [wm.1.2]; simp
  refine ⟨free _ (by rw [nc, nu]; rfl), ?_, ?_, ?_, fun n m => free _ ?_⟩
  · rw [Bool.eq_iff_iff, Model.out_iff, Model.out_iff]
    exact and_congr (Model.barred_near fun r _ _ => rules r) (not_congr (Model.allowed_near fun r _ => rules r))
  · rw [Bool.eq_iff_iff, Model.granted_iff, Model.granted_iff]; exact Model.granted_near fun r _ => rules r
  · unfold Model.peeks
    rw [free _ (by rw [nl]; rfl), show Model.recalls g x.author x.part x.cited = Model.recalls h x.author x.part x.cited by
      rw [Bool.eq_iff_iff, Model.recalls_iff, Model.recalls_iff]; exact Model.recall_near fun r _ => rules r]
  · rw [beq_eq_false_iff_ne]; exact fun q => off (q ▸ m)
/-- What a rule may concern: the acts of that person in that part, and if it is a permission only those that cite it or that it lists. -/
def Concerns (r : Rule) (z : Edit) : Prop :=
  r.On r.part ∧ r.who ≠ founder ∧ z.author = r.who ∧ z.part = r.part ∧ (r.allow = true → r.name ∈ z.permits ∨ z.name ∈ r.known)
/-- Any other act it leaves alone, as long as nothing changes for what that act needs. -/
theorem step_rule {h g : List Fact} {r : Rule} {x : Edit} {ok bad} (acts : ∀ y, Said g y ↔ Said h y) (rules : ∀ s, Ruled g s ↔ s = r ∨ Ruled h s)
    (off : ¬ Concerns r x) : step g ok bad x = step h ok bad x := by
  refine step_near fun _ => ?_
  have a : ∀ p, Model.someAct g p = Model.someAct h p := fun p => by rw [Bool.eq_iff_iff, someAct_iff, someAct_iff]; simp only [acts]
  -- The three things that `step` asks about a right.
  have three : ((Model.granted g x.author x.part .write x.cited = Model.granted h x.author x.part .write x.cited) ∧
      Model.out g x .write = Model.out h x .write) ∧ Model.recalls g x.author x.part x.cited = Model.recalls h x.author x.part x.cited := by
    by_cases f : x.author = founder
    · have t : (x.author == founder) = true := beq_iff_eq.mpr f
      refine ⟨⟨by unfold Model.granted; rw [t]; rfl, ?_⟩, by unfold Model.recalls; rw [t]; rfl⟩
      unfold Model.out Model.stands; rw [t]; simp
    by_cases theirs : r.On x.part ∧ r.who = x.author
    · -- It is a permission that does not cover this act, so it gives this act nothing. It ends nothing either.
      have ⟨al, no⟩ : r.allow = true ∧ ¬ (r.name ∈ x.permits ∨ x.name ∈ r.known) := by
        refine ⟨Classical.byContradiction fun al => ?_, fun c => ?_⟩
        · exact off ⟨theirs.1.2.1.symm ▸ theirs.1, fun e => f (theirs.2 ▸ e), theirs.2.symm, theirs.1.2.1.symm, fun q => absurd q al⟩
        · exact off ⟨theirs.1.2.1.symm ▸ theirs.1, fun e => f (theirs.2 ▸ e), theirs.2.symm, theirs.1.2.1.symm, fun _ => c⟩
      have bare : ¬ Covers r x.cited := fun c => no (c _ rfl)
      have ending : ∀ {k} d, Ending g x.author x.part k d ↔ Ending h x.author x.part k d := fun d => by
        unfold Ending; rw [rules]
        constructor
        · rintro ⟨s, ab, nd, all⟩
          exact ⟨s.resolve_left fun e => (by rw [e, al] at nd; cases nd), ab, nd, fun c hc => all c ((rules c).mpr (.inr hc))⟩
        · rintro ⟨s, ab, nd, all⟩
          exact ⟨.inr s, ab, nd, fun c hc ac nc => ((rules c).mp hc).elim (fun e => by rw [e, al] at nc; cases nc) fun hc => all c hc ac nc⟩
      have granted : ∀ {k}, Granted g x.author x.part k x.cited ↔ Granted h x.author x.part k x.cited := or_congr Iff.rfl <| exists_congr fun s => by
        rw [rules]; exact ⟨fun ⟨s, ab, l, c⟩ => ⟨s.resolve_left fun e => bare (e ▸ c), ab, l, c⟩, fun ⟨s, q⟩ => ⟨.inr s, q⟩⟩
      have stands : ∀ {k} s, Stands g x.author x.part k x.cited s ↔ Stands h x.author x.part k x.cited s := fun s => by
        unfold Stands; rw [rules]; simp only [ending]
        exact ⟨fun ⟨s, ab, l, c, q⟩ => ⟨s.resolve_left fun e => bare (e ▸ c), ab, l, c, q⟩, fun ⟨s, q⟩ => ⟨.inr s, q⟩⟩
      have barred : Barred g x.author x.part .write x.cited ↔ Barred h x.author x.part .write x.cited := by
        unfold Barred; simp only [ending, granted]
        refine and_congr Iff.rfl (or_congr Iff.rfl (forall_congr' fun c => forall_congr' fun e => forall_congr' fun m => forall_congr' fun hm => ?_))
        cases e
        exact exists_congr fun s => exists_congr fun k => by
          rw [rules]; exact ⟨fun ⟨s, ab, e⟩ => ⟨s.resolve_left fun q => no (.inl (by rw [← q, e]; exact hm)), ab, e⟩, fun ⟨s, q⟩ => ⟨.inr s, q⟩⟩
      refine ⟨⟨?_, ?_⟩, ?_⟩ <;> rw [Bool.eq_iff_iff]
      · rw [Model.granted_iff, Model.granted_iff, granted]
      · rw [Model.out_iff, Model.out_iff]; exact and_congr barred (not_congr (or_congr Iff.rfl (exists_congr stands)))
      · rw [Model.recalls_iff, Model.recalls_iff]; exact or_congr Iff.rfl (exists_congr fun s => and_congr (stands s) Iff.rfl)
    · have near : ∀ s k, About s x.author x.part k → (Ruled g s ↔ Ruled h s) := fun s k ab => by
        rw [rules]; exact or_iff_right fun e => theirs (e ▸ ⟨ab.1, ab.2.1⟩)
      refine ⟨⟨?_, ?_⟩, ?_⟩ <;> rw [Bool.eq_iff_iff]
      · rw [Model.granted_iff, Model.granted_iff]; exact Model.granted_near fun s => near s _
      · rw [Model.out_iff, Model.out_iff]; exact and_congr (Model.barred_near near) (not_congr (Model.allowed_near fun s => near s _))
      · rw [Model.recalls_iff, Model.recalls_iff]; exact Model.recall_near fun s => near s _
  exact ⟨a _, three.1.2, three.1.1, by unfold Model.peeks; rw [a, three.2], fun n _ => a _⟩

/-! ### Taking things in -/

/-- Whether an arrival `f` may concern this act by itself: it is the act that arrives or covers it, or it is by the person and in the part that the rule
    is about. -/
def Moves (f : Fact) (x : Edit) : Prop := match f with
  | .said e => e.doc = home ∧ (x.name = e.name ∨ e.name ∈ x.covers)
  | .rule r => r.doc = home ∧ Concerns r x
  | _ => False
/-- Every act that is well made and that an arrival may concern is noted, and nothing else is. -/
theorem touched_right {t : Tables} {g : List Fact} (i : Filed t g) {f : Fact} (m : f ∈ g) :
    (∀ x, Said g x → wellMade x = true ∨ (∃ e, f = .said e ∧ x.name = e.name) → Moves f x → x.name ∈ t.touched f) ∧
      ∀ n ∈ t.touched f, ∃ x, Said g x ∧ x.name = n ∧ Moves f x := by
  cases f with
  | said e =>
    by_cases d : e.doc = home
    case neg =>
      unfold Tables.touched; dsimp only; rw [ite_eq_right (by simpa using d)]; exact ⟨fun _ _ _ q => absurd q.1 d, fun n m => (by cases m)⟩
    unfold Tables.touched; dsimp only; rw [ite_eq_left (beq_iff_eq.mpr d)]
    refine ⟨fun x sx wm q => ?_, fun n hn => ?_⟩
    · rcases q.2 with q | q
      · rw [q]; exact List.mem_cons_self
      · rcases wm with wm | ⟨_, e', q'⟩
        · refine List.mem_cons_of_mem _ (List.mem_filter.mpr ⟨List.mem_map.mpr ⟨x, ?_, rfl⟩, decide_eq_true (backwards wm _ (covers_names q))⟩)
          exact (i.acts.coverers _ _).mpr ⟨sx, q⟩
        · cases e'; rw [q']; exact List.mem_cons_self
    · rcases List.mem_cons.mp hn with e' | hn
      · exact ⟨e, ⟨m, d⟩, e'.symm, d, .inl rfl⟩
      · obtain ⟨x, hx, rfl⟩ := List.mem_map.mp (List.mem_filter.mp hn).1
        rw [i.acts.coverers] at hx; exact ⟨x, hx.1, rfl, d, .inr hx.2⟩
  | rule r =>
    unfold Tables.touched; dsimp only
    split
    · rename_i no
      refine ⟨fun x _ _ q => absurd no ?_, fun n m => (by cases m)⟩
      rw [Bool.or_eq_true, Bool.or_eq_true, bne_iff_ne, Bool.not_eq_true', ← Bool.not_eq_true, Model.on_iff, beq_iff_eq]
      exact fun a => a.elim (fun a => a.elim (fun a => a q.1) fun a => a q.2.1) q.2.2.1
    · rename_i yes
      rw [Bool.or_eq_true, Bool.or_eq_true, bne_iff_ne, Bool.not_eq_true', ← Bool.not_eq_true, Model.on_iff, beq_iff_eq, not_or, not_or,
        Classical.not_not, Classical.not_not] at yes
      obtain ⟨⟨d, o⟩, nf⟩ := yes
      split
      · rename_i al
        refine ⟨fun x sx _ q => List.mem_append.mpr ((q.2.2.2.2.2 al).imp (fun q' => ?_) fun q' => ?_), fun n hn => ?_⟩
        · exact List.mem_map.mpr ⟨x, List.mem_filter.mpr ⟨(i.acts.citers _ x).mpr ⟨sx, q'⟩, by simp [q.2.2.2.1, q.2.2.2.2.1]⟩, rfl⟩
        · exact List.mem_filter.mpr ⟨q', (act_iff i.acts).mpr ⟨x, sx, rfl, by simp [q.2.2.2.1, q.2.2.2.2.1]⟩⟩
        · rcases List.mem_append.mp hn with hn | hn
          · obtain ⟨x, hx, rfl⟩ := List.mem_map.mp hn
            obtain ⟨a, b⟩ := List.mem_filter.mp hx
            rw [Bool.and_eq_true, beq_iff_eq, beq_iff_eq] at b
            have a := (i.acts.citers _ x).mp a; exact ⟨x, a.1, rfl, d, o, nf, b.1, b.2, fun _ => .inl a.2⟩
          · obtain ⟨a, b⟩ := List.mem_filter.mp hn
            obtain ⟨x, sx, e, c⟩ := (act_iff i.acts).mp b
            rw [Bool.and_eq_true, beq_iff_eq, beq_iff_eq] at c; exact ⟨x, sx, e, d, o, nf, c.1, c.2, fun _ => .inr (e ▸ a)⟩
      · rename_i al
        refine ⟨fun x sx _ q => List.mem_map.mpr ⟨x, (i.acts.theirs _ x).mpr ⟨sx, by rw [q.2.2.2.1, q.2.2.2.2.1]⟩, rfl⟩, fun n hn => ?_⟩
        obtain ⟨x, hx, rfl⟩ := List.mem_map.mp hn
        have a := (i.acts.theirs _ x).mp hx
        have b := Prod.mk.inj a.2; exact ⟨x, a.1, rfl, d, o, nf, b.1.symm, b.2.symm, fun q => absurd q al⟩
  | _ => exact ⟨fun _ _ _ q => q.elim, fun n m => (by cases m)⟩
/-- What an arrival cannot concern stands as it stood. -/
theorem still {t : Tables} {h : List Fact} {f : Fact} {x : Edit} (sx : Said (h ++ [f]) x) (off : wellMade x = true → ¬ Moves f x)
    (other : ∀ e, f = .said e → e.doc = home → x.name ≠ e.name) (old : Said h x → Steady h t x) : Steady (h ++ [f]) (t.file f) x := by
  have calm : (t.file f).acts = t.acts → step (h ++ [f]) t.ok t.bad x = step h t.ok t.bad x → Said (h ++ [f]) = Said h → Steady (h ++ [f]) (t.file f) x := by
    intro same q a v m
    rw [same] at m
    rw [show (t.file f).ok = t.ok from funext fun n => (ok_by (by rw [same])).1, show (t.file f).bad = t.bad from funext fun n => (ok_by (by rw [same])).2, q]
    exact old (a ▸ sx) v m
  have quiet : (∀ x, f = .said x → x.doc ≠ home) → (∀ r, f = .rule r → r.doc ≠ home) → (t.file f).acts = t.acts → Steady (h ++ [f]) (t.file f) x := fun a r same =>
    calm same (step_same (fun y => by rw [said_still a]) (fun y => by rw [ruled_still r]) ..) (said_still a)
  cases f with
  | said e =>
    by_cases d : e.doc = home
    case neg => exact quiet (fun _ q => by cases q; exact d) (fun _ q => by cases q) (by simp only [Tables.file, Tables.fileFact, doc_ne d]; rfl)
    have same : (t.file (.said e)).acts = t.acts.add (e, .waiting .missing) e.name := by simp only [Tables.file, Tables.fileFact, doc_eq d]; rfl
    have ne := other e rfl d
    have sx' : Said h x := by rw [said_more d] at sx; exact sx.resolve_left fun q => ne (q ▸ rfl)
    intro v m
    rw [same, mem_add] at m
    have m := m.resolve_left fun q => ne q.2
    rw [step_act (h := h) (e := e) (fun y => by rw [said_more d]) (fun _ => by rw [ruled_still fun _ q => by cases q]) fun wm q => off wm ⟨d, .inr q⟩, old sx' v m]
    -- The new act waits as yet, so it is neither one that counts nor one that is refused.
    have waits : ∀ (f : Edit × Verdict → Bool), f (e, .waiting .missing) = false → ∀ n, ((t.acts.add (e, .waiting .missing) e.name).at n).any f = (t.acts.at n).any f := by
      intro f no n; unfold Many.add; rw [at_insert]
      split
      · rename_i q; rw [beq_iff_eq] at q; rw [List.any_cons, no, Bool.false_or, q]
      · rfl
    refine step_only fun _ n _ => ?_
    unfold Tables.ok Tables.bad; rw [same, waits _ rfl, waits _ rfl]; exact ⟨rfl, rfl⟩
  | rule r =>
    by_cases d : r.doc = home
    case neg => exact quiet (fun _ q => by cases q) (fun _ q => by cases q; exact d) (by simp only [Tables.file, Tables.fileFact, bne, doc_ne d]; rfl)
    have a := said_still (h := h) (f := .rule r) fun _ q => by cases q
    refine calm (by simp only [Tables.file, Tables.fileFact, bne, doc_eq d]; split <;> first | (split <;> rfl) | rfl) ?_ a
    by_cases wm : wellMade x = true
    · exact step_rule (fun y => by rw [a]) (fun s => by rw [ruled_more d]) fun c => off wm ⟨d, c⟩
    · exact step_near fun q => absurd q wm
  | newer e =>
    refine quiet (fun _ q => by cases q) (fun _ q => by cases q) ?_
    simp only [Tables.file, Tables.fileFact]; split <;> rfl
  | _ => exact quiet (fun _ q => by cases q) (fun _ q => by cases q) rfl

/-- What is so while things are being written down: everything is filed, and what may have to be judged again is noted. `Q` says what led to it. -/
structure Noted (Q : Edit → Prop) (h : List Fact) (s : Tables × Names) : Prop where
  filed : Filed s.1 h
  known : ∀ n ∈ s.2, ∃ x, Said h x ∧ x.name = n ∧ Q x
  steady : ∀ x, Said h x → x.name ∉ s.2 → Steady h s.1 x
theorem Noted.hear {Q : Edit → Prop} {h : List Fact} {s : Tables × Names} (o : Noted Q h s) {f : Fact} (q : f ∉ h → ∀ x, Moves f x → Q x) :
    Noted Q (h ++ [f]) (Tables.hear s f) := by
  obtain ⟨t, todo⟩ := s
  have i := o.filed
  have more : ∀ x, Said h x → Said (h ++ [f]) x := fun x sx => ⟨List.mem_append_left _ sx.1, sx.2⟩
  unfold Tables.hear; dsimp only
  split
  · rename_i m
    have m := (i.here f).mp (Std.HashSet.contains_iff_mem.mp m)
    have same : ∀ g, g ∈ h ++ [f] ↔ g ∈ h := fun g => by rw [List.mem_append, List.mem_singleton]; exact or_iff_left_of_imp fun e => e ▸ m
    refine ⟨i.again m, fun n hn => (o.known n hn).imp fun x q => ⟨more x q.1, q.2⟩, fun x sx no v hv => ?_⟩
    have sx : Said h x := ⟨(same _).mp sx.1, sx.2⟩
    exact (o.steady x sx no v hv).trans (step_same (fun x => and_congr_left fun _ => (same _).symm) (fun x => and_congr_left fun _ => (same _).symm) ..)
  · rename_i m
    have new : f ∉ h := fun q => m (Std.HashSet.contains_iff_mem.mpr ((i.here f).mpr q))
    have i' := i.file new
    have r := touched_right i' (List.mem_append_right h (List.mem_singleton.mpr rfl))
    refine ⟨i', fun n hn => ?_, fun x sx no => ?_⟩
    · rcases mem_addNames.mp hn with hn | hn
      · exact (o.known n hn).imp fun x q => ⟨more x q.1, q.2⟩
      · exact (r.2 n hn).imp fun x p => ⟨p.1, p.2.1, q new x p.2.2⟩
    · have no := not_or.mp fun q => no (mem_addNames.mpr q)
      refine still sx (fun wm q => no.2 (r.1 x sx (.inl wm) q)) (fun e q d e' => no.2 (r.1 x sx (.inr ⟨e, q, e'⟩) ?_)) fun sx => o.steady x sx no.1
      subst q; exact ⟨d, .inl e'⟩
/-- Whatever a device holds, once it has taken in some more its tables say all that the evidence now says. It worked out no verdict twice, and none
    but on what an arrival may concern, by itself or by way of something that it rests on. `Q` is anything that is so for all of those. -/
theorem take_right {t : Tables} {h : List Fact} (i : Fits t h) (l : List Fact) (Q : Edit → Prop) (q : ∀ f ∈ l, f ∉ h → ∀ x, Moves f x → Q x) :
    Fits (t.take l).1 (h ++ l) ∧ (t.take l).2.Pairwise (· > ·) ∧ ∀ n ∈ (t.take l).2, ∃ y, Said (h ++ l) y ∧ y.name = n ∧ ∃ x, Under (h ++ l) y x ∧ Q x := by
  have noted : ∀ (l : List Fact) (s : Tables × Names) (g : List Fact), (∀ f ∈ l, f ∉ g → ∀ x, Moves f x → Q x) → Noted Q g s →
      Noted Q (g ++ l) (l.foldl Tables.hear s) := fun l => by
    induction l with
    | nil => intro s g _ o; rw [List.append_nil]; exact o
    | cons f l ih =>
      intro s g q o
      have := ih _ _ (fun f' m new => q f' (List.mem_cons_of_mem _ m) fun q => new (List.mem_append_left _ q)) (o.hear (q f List.mem_cons_self))
      rw [List.append_assoc] at this; exact this
  have o := noted l (t, ∅) h q ⟨i.toFiled, fun n m => absurd m not_mem_none, fun x sx _ v m => by
    rw [i.right _ x v m, verdict_step]
    exact step_only fun _ n _ => have r := ok_right i.toFiled fun x v m => i.right n x v m; ⟨r.1.symm, r.2.symm⟩⟩
  unfold Tables.take
  generalize l.foldl Tables.hear (t, ∅) = s at o
  obtain ⟨t', todo⟩ := s
  have r := settle_right (h := h ++ l) (P := fun n => ∃ y, Said (h ++ l) y ∧ y.name = n ∧ ∃ x, Under (h ++ l) y x ∧ Q x)
    (fun y sy n hn ⟨z, sz, e, x, u, q⟩ => ⟨y, sy, rfl, x, .inr ?_, q⟩) t'.top _ t' todo 0 [] (Nat.le_refl _) o.filed (Nat.le_refl _)
    (fun n m => have ⟨x, sx, e, _⟩ := o.known n m; ⟨Nat.zero_le _, e ▸ o.filed.acts.top x sx⟩) o.steady
    (fun n m => (o.known n m).imp fun x p => ⟨p.1, p.2.1, x, .inl rfl, p.2.2⟩) (fun _ m => (by cases m)) .nil
  · exact ⟨⟨r.1, judged_of_steady r.1 r.2.1⟩, r.2.2.2, r.2.2.1⟩
  · subst e
    rcases u with rfl | ⟨u, sx⟩
    · exact ⟨.here y _ hn, sz⟩
    · exact ⟨.there y z _ hn sz u, sx⟩
theorem fits_none : Fits {} [] := ⟨.empty, fun n x v m => by cases (at_empty n ▸ m : (x, v) ∈ [])⟩
/-- A whole history in one go: everything is written down, and then every act is judged once, in order of name. Also says which names it judged. -/
def Tables.table (h : List Fact) : Tables × List Name := Tables.take {} h
/-- The tables made in this way say all that the evidence says, every verdict included. -/
theorem table_right (h : List Fact) : Fits (Tables.table h).1 h ∧ (Tables.table h).2.Pairwise (· > ·) ∧ ∀ n ∈ (Tables.table h).2, Known h n :=
  have r := take_right fits_none h (fun _ => True) fun _ _ _ _ _ => trivial
  ⟨r.1, r.2.1, fun n m => (r.2.2 n m).imp fun _ q => ⟨q.1, q.2.1⟩⟩

/-! ### What it costs

    `(t.take l).2` lists the names under which a verdict was worked out when the facts `l` arrived. By `take_right` no name is on it twice, however many
    facts came together. The names say which verdicts were worked out, and `alone` says that there is one for each name.
    What is counted here is judging what arrives and what it concerns. Looking things up is not counted, and neither is a question about who went on past a
    deletion. That one judges the deletion, and what it rests on, once more for each person who typed there and each list of rules that they had heard of. -/

/-- No name twice, and each is that of an act which the arrival may concern, or which rests on such an act. -/
theorem work {t : Tables} {h : List Fact} (i : Fits t h) (f : Fact) : (t.take [f]).2.Nodup ∧
    ∀ n ∈ (t.take [f]).2, ∃ y, Said (h ++ [f]) y ∧ y.name = n ∧ ∃ x, Under (h ++ [f]) y x ∧ Moves f x ∧ f ∉ h := by
  have r := take_right i [f] (fun x => Moves f x ∧ f ∉ h) fun g m new x q => by rw [List.mem_singleton] at m; subst m; exact ⟨q, new⟩
  exact ⟨r.2.1.imp fun lt => Ne.symm (Nat.ne_of_lt lt), r.2.2⟩
/-- For an act: at most itself, and what names it, directly or through others. So at most as many as any list has that holds all of those. For the act
    that everybody waits for that may be a whole document, and for one that nobody has mentioned yet it is one. -/
theorem work_act {t : Tables} {h : List Fact} (i : Fits t h) (e : Edit) : let k := h ++ [.said e]
    (∀ n ∈ (t.take [.said e]).2, ∃ y, Said k y ∧ y.name = n ∧ (y.name = e.name ∨ Mentions k y e.name)) ∧
    ∀ l : List Name, (∀ y, Said k y → y.name = e.name ∨ Mentions k y e.name → y.name ∈ l) → (t.take [.said e]).2.length ≤ l.length := by
  have w := work i (.said e)
  have all : ∀ n ∈ (t.take [.said e]).2, ∃ y, Said (h ++ [.said e]) y ∧ y.name = n ∧ (y.name = e.name ∨ Mentions (h ++ [.said e]) y e.name) := fun n m => by
    obtain ⟨y, sy, ny, x, u, ⟨_, q⟩, _⟩ := w.2 n m
    refine ⟨y, sy, ny, ?_⟩
    rcases q with q | q
    · rcases u with rfl | ⟨u, _⟩
      · exact .inl q
      · rw [q] at u
        suffices ∀ {y n}, Rests (h ++ [.said e]) y n → Mentions (h ++ [.said e]) y n from .inr (this u)
        intro y n u
        induction u with
        | here y n need => exact ⟨y, .inl rfl, needs_names need⟩
        | there y z n need sz _ ih =>
          obtain ⟨v, u, m⟩ := ih
          exact ⟨v, u.elim (fun e => e ▸ .inr ⟨.here y _ need, sz⟩) fun u => .inr ⟨.there y z _ need sz u.1, u.2⟩, m⟩
    · exact .inr ⟨x, u, covers_names q⟩
  exact ⟨all, fun l q => w.1.length_le_of_subset fun n m => have ⟨y, sy, ny, r⟩ := all n m; ny ▸ q y sy r⟩
/-- So for an act that nothing here has mentioned, such as one that its author has just written: one verdict, however long the document. -/
theorem work_first {t : Tables} {h : List Fact} (i : Fits t h) (e : Edit) (wm : wellMade e = true) (free : ∀ y, Said h y → e.name ∉ y.names) :
    (t.take [.said e]).2.length ≤ 1 := by
  refine (work_act i e).2 [e.name] fun y sy q => List.mem_singleton.mpr (q.resolve_right fun ⟨z, u, m⟩ => ?_)
  have sz : Said (h ++ [.said e]) z := u.elim (fun q => q ▸ sy) And.right
  rcases List.mem_append.mp sz.1 with a | a
  · exact free z ⟨a, sz.2⟩ m
  · cases List.mem_singleton.mp a; exact absurd (backwards wm _ m) (Nat.lt_irrefl _)
/-- For a rule: at most the acts of that person in that part, and what rests on them. A permission concerns only those of them that cite it or that it
    lists. -/
theorem work_rule {t : Tables} {h : List Fact} (i : Fits t h) (r : Rule) : let k := h ++ [.rule r]
    (∀ n ∈ (t.take [.rule r]).2, ∃ y, Said k y ∧ y.name = n ∧ ∃ x, Under k y x ∧ Concerns r x) ∧
    ∀ l : List Name, (∀ y x, Said k y → Under k y x → Concerns r x → y.name ∈ l) → (t.take [.rule r]).2.length ≤ l.length := by
  have w := work i (.rule r)
  exact ⟨fun n m => have ⟨y, sy, ny, x, u, q, _⟩ := w.2 n m; ⟨y, sy, ny, x, u, q.2⟩,
    fun l q => w.1.length_le_of_subset fun n m => have ⟨y, sy, ny, x, u, c, _⟩ := w.2 n m; ny ▸ q y x sy u c.2⟩
/-- For what changes nothing: none. That is so for what is here already, for content, drafts, damage and records that cannot be read, for what was made for
    another document, for a rule by anybody but the founder or about the founder, and for a permission that nothing here cites and that lists nothing here. -/
theorem work_none {t : Tables} {h : List Fact} (i : Fits t h) (f : Fact) (no : f ∉ h → ∀ x, Said (h ++ [f]) x → ¬ Moves f x) : (t.take [f]).2 = [] := by
  refine List.eq_nil_iff_forall_not_mem.mpr fun n m => ?_
  obtain ⟨y, sy, _, x, u, q, new⟩ := (work i f).2 n m
  exact no new x (u.elim (fun e => e ▸ sy) And.right) q
/-- So letting somebody in, or back in, costs nothing, whatever they did before. -/
theorem work_new {t : Tables} {h : List Fact} (i : Fits t h) (r : Rule) (yes : r.allow = true) (list : r.known = []) (new : ∀ x, Said h x → r.name ∉ x.permits) :
    (t.take [.rule r]).2 = [] := by
  refine work_none i _ fun _ x sx ⟨_, _, _, _, _, c⟩ => (c yes).elim (new x ?_) fun m => by rw [list] at m; cases m
  rw [said_still fun _ q => by cases q] at sx; exact sx
/-- If one name stands for one act, then only one act stands under each name, so that this counts verdicts. Nothing else here needs that assumption. -/
theorem alone {t : Tables} {h : List Fact} (i : Fits t h) (one : OneName h) (n : Name) : (t.acts.at n).length ≤ 1 := by
  cases e : t.acts.at n with
  | nil => exact Nat.zero_le _
  | cons q l =>
    have here := fun x => i.acts.acts n x
    have single := i.acts.single n
    rw [e] at here single
    have first := (here q.1).mp List.mem_cons_self
    have := single.length_le_of_subset (l₂ := [q.1]) fun x m => by
      have s := (here x).mp m; exact List.mem_singleton.mpr (one.said s.1 first.1 (s.2.trans first.2.symm))
    rw [List.length_map] at this; exact this
/-- Tidying up leaves every verdict as it stands. -/
theorem work_forget (t : Tables) (me : Who) : (t.forget me).acts = t.acts := by unfold Tables.forget; dsimp only; split <;> rfl

/-- What tidying up drops is dropped from every table. A content stands in three of them and a draft in two, and the rest hold only acts, rules and
    records that cannot be read, which never go. -/
theorem dropped {t : Tables} {h : List Fact} (i : Fits t h) (me : Who) {f : Fact} (no : Model.kept h me f = false) :
    f ∉ (t.forget me).log.toList ∧ f ∉ (t.forget me).here ∧ ∀ n c s, f = .content n c s → (c, s) ∉ (t.forget me).contents.at n := by
  have j := i.forget me
  have gone : f ∉ Model.forget me h := fun m => by rw [Model.mem_forget, no] at m; cases m.2
  exact ⟨fun m => gone (by rw [j.log, List.mem_eraseDups] at m; exact m), fun m => gone ((j.here f).mp m), fun n c s e m => gone (e ▸ (j.contents n (c, s)).mp m)⟩

/-! ### What may look different afterwards -/

/-- `x` is the item `n`, or was typed in it, or hides it, erases it or brings it back. -/
def Bears (x : Edit) (n : Name) : Prop := x.name = n ∨ n ∈ x.needs ∨ n ∈ x.hides ∨ n ∈ x.erases ∨ n ∈ x.returns
/-- An item stays as it was if these acts and their verdicts do, and if nobody has or has not gone past a deletion of it who had not or had before. -/
theorem cell_still {h k : List Fact} (more : ∀ x, Said h x → Said k x) {n : Name} (same : ∀ x, Said k x → Bears x n → Said h x ∧ verdict k x = verdict h x)
    (past : ∀ x y, Said h x → Good h x → Said h y → Model.wentPast k y x n = Model.wentPast h y x n) : Model.cell k n = Model.cell h n := by
  have some : ∀ {p q : Edit → Bool}, (∀ x, Said h x → verdict k x = verdict h x → p x = q x) → (∀ x, p x = true ∨ q x = true → Bears x n) →
      Model.someAct k p = Model.someAct h q := fun {p q} e b => by
    rw [Bool.eq_iff_iff, someAct_iff, someAct_iff]
    constructor
    · rintro ⟨x, sx, px⟩; have s := same x sx (b x (.inl px)); exact ⟨x, s.1, e x s.1 s.2 ▸ px⟩
    · rintro ⟨x, sx, qx⟩; have s := same x (more x sx) (b x (.inr qx)); exact ⟨x, more x sx, (e x sx s.2).symm ▸ qx⟩
  have made : ∀ f : Verdict → Bool, Model.made k n (fun x => f (verdict k x)) = Model.made h n fun x => f (verdict h x) := fun f =>
    some (fun x _ e => by dsimp only; rw [e]) fun x q => .inl (by simp only [Bool.and_eq_true, beq_iff_eq] at q; exact q.elim (·.1.1) (·.1.1))
  have erased : Model.erased k n = Model.erased h n :=
    some (fun x _ e => by unfold Model.ok; rw [e]) fun x q => .inr (.inr (.inr (.inl (by simp only [Bool.and_eq_true, List.contains_iff_mem] at q; exact q.elim (·.1) (·.1)))))
  have hidden : Model.hidden k n = Model.hidden h n := by
    refine some (fun x sx e => ?_) fun x q => .inr (.inr (.inl (by simp only [Model.hides, Bool.and_eq_true, List.contains_iff_mem] at q; exact q.elim (·.1.1) (·.1.1))))
    unfold Model.hides
    have oks : Model.ok k x = Model.ok h x := by unfold Model.ok; rw [e]
    rw [oks]
    cases g : Model.ok h x with
    | false => simp
    | true =>
      congr 2
      refine some (fun y sy e => ?_) fun y q => ?_
      · rw [past x y sx ((Model.ok_iff ..).mp g) sy, show Model.ok k y = Model.ok h y by unfold Model.ok; rw [e]]
      · simp only [Model.wentPast, Bool.and_eq_true, Bool.or_eq_true, List.contains_iff_mem] at q
        rcases q with ⟨_, q | ⟨⟨⟨⟨q | q, _⟩, _⟩, _⟩, _⟩⟩ | ⟨_, q | ⟨⟨⟨⟨q | q, _⟩, _⟩, _⟩, _⟩⟩ <;>
          first | exact .inr (.inl q) | exact .inr (.inr (.inr (.inr q))) | exact .inr (.inr (.inr (.inr (List.mem_map.mpr ⟨_, q, rfl⟩))))
  unfold Model.cell
  rw [show Model.made k n (Model.ok k) = Model.made h n (Model.ok h) from made (· == .accepted), show Model.made k n (fun x => (verdict k x).isRefused) = _ from made (·.isRefused),
    show Model.made k n (fun _ => true) = _ from made fun _ => true, erased, hidden]
/-- An act that arrives changes nothing about who went past a deletion that counted before. -/
theorem past_act {h : List Fact} {e : Edit} (one : OneName (h ++ [.said e])) {x : Edit} (g : Good h x) (y : Edit) (n : Name) :
    Model.wentPast (h ++ [.said e]) y x n = Model.wentPast h y x n := by
  have rules : ∀ r, Ruled (h ++ [.said e]) r ↔ Ruled h r := fun r => by rw [ruled_still fun _ q => by cases q]
  have told : ∀ r, Ruled (heardBy y h) r ↔ Ruled (heardBy y (h ++ [.said e])) r := fun r => by rw [Model.ruled_by, Model.ruled_by, rules]
  have more : ∀ z, Said h z → Said (h ++ [.said e]) z := fun z s => ⟨List.mem_append_left _ s.1, s.2⟩
  have bad : Bad (heardBy y h) x ↔ Bad (heardBy y (h ++ [.said e])) x := by
    -- Everything that the deletion rests on counts too. So all that it names was here already, and the new act is none of that.
    refine (local_answer (h := heardBy y h) (k := heardBy y (h ++ [.said e])) (Under h x) (fun z u w m => ?_)
      (fun z u w m sw => under_closed u m (Model.said_by.mp sw)) (fun z _ _ => Model.barred_near fun r _ _ => told r)
      (fun z _ _ => Model.allowed_near fun r _ => told r) (fun z _ _ _ => Model.recall_near fun r _ => told r) x (.inl rfl)).2
    rw [Model.said_by, Model.said_by]
    refine ⟨more w, fun sw => ?_⟩
    have gz := Model.under_good (one.fewer fun _ => List.mem_append_left _) g u
    have here : Known h w.name := (List.mem_append.mp m).elim (fun m => (gz.isMet _ m).imp fun _ q => ⟨q.1, q.2.1⟩) (gz.isCovered _)
    obtain ⟨v, sv, nv⟩ := here
    exact one.said (more v sv) sw nv ▸ sv
  have refused : (verdict (heardBy y (h ++ [.said e])) x).isRefused = (verdict (heardBy y h) x).isRefused := by
    rw [Bool.eq_iff_iff, Model.refused_iff, Model.refused_iff, bad]
  have hole : Model.noHole (h ++ [.said e]) y = Model.noHole h y := by rw [Bool.eq_iff_iff, Model.noHole_iff, Model.noHole_iff, Model.hole_near fun r _ => rules r]
  unfold Model.wentPast; rw [refused, hole, Model.stands_same fun r => (told r).symm]
/-- A rule that nobody here had heard of changes nothing about who went past a deletion. That is every rule that comes in good time. -/
theorem past_rule {h : List Fact} {r : Rule} (no : ∀ s, Ruled h s → r.name ∉ s.heard) {y : Edit} (un : r.name ∉ y.told) (x : Edit) (n : Name) :
    Model.wentPast (h ++ [.rule r]) y x n = Model.wentPast h y x n := by
  have acts : ∀ z, Said (h ++ [.rule r]) z ↔ Said h z := fun z => by rw [said_still fun _ q => by cases q]
  have old : ∀ s, Ruled (h ++ [.rule r]) s → s = r ∨ Ruled h s := fun s ⟨m, d⟩ =>
    (List.mem_append.mp m).elim (fun m => .inr ⟨m, d⟩) fun m => .inl (by cases List.mem_singleton.mp m; rfl)
  have more : ∀ s, Ruled h s → Ruled (h ++ [.rule r]) s := fun s q => ⟨List.mem_append_left _ q.1, q.2⟩
  have told : ∀ s, Ruled (heardBy y (h ++ [.rule r])) s ↔ Ruled (heardBy y h) s := fun s => by
    rw [Model.ruled_by, Model.ruled_by]
    exact ⟨fun ⟨q, m, p⟩ => ⟨(old s q).resolve_left fun e => un (e ▸ m), m, p⟩, fun ⟨q, m⟩ => ⟨more s q, m⟩⟩
  have hole : Model.noHole (h ++ [.rule r]) y = Model.noHole h y := by
    rw [Bool.eq_iff_iff, Model.noHole_iff, Model.noHole_iff]
    constructor
    · exact fun all s rs o m k hk => fun ⟨d, rd, q⟩ => all s (more s rs) o m k hk ⟨d, more d rd, q⟩
    · intro all s rs o m k hk ⟨d, rd, od, e⟩
      have rs := (old s rs).resolve_left fun e => un (e ▸ m)
      exact all s rs o m k hk ⟨d, (old d rd).resolve_left fun q => no s rs (by rw [← q, e]; exact hk), od, e⟩
  unfold Model.wentPast
  rw [hole, Model.stands_same told, Model.verdict_same (fun z => by rw [Model.said_by, Model.said_by, acts]) told]
/-- **What to look at again.** After an arrival, an item looks as it did if nothing was written down anew for the item itself, for what was typed in it, and
    for what hides it, erases it or brings it back. So whoever keeps a page asks again only about the names that were written down anew, and about the
    items that the acts under those names mention in one of these ways. This is so for everything but a rule that somebody here had heard of before it
    came. Then it can also turn out that somebody went on past a deletion, or did not, and every item in that part that a deletion names has to be asked
    about. -/
theorem quiet {t : Tables} {h : List Fact} (i : Fits t h) (f : Fact) (one : OneName (h ++ [f]))
    (new : ∀ r, f = .rule r → (∀ y, Said h y → r.name ∉ y.told) ∧ ∀ s, Ruled h s → r.name ∉ s.heard) {n : Name}
    (same : ∀ x, Said (h ++ [f]) x → Bears x n → (t.take [f]).1.acts.at x.name = t.acts.at x.name) :
    (t.take [f]).1.cell n = t.cell n ∧ ∀ p, n ∈ (t.take [f]).1.page p ↔ n ∈ t.page p := by
  have j := (take_right i [f] (fun _ => True) fun _ _ _ _ _ => trivial).1
  have more : ∀ x, Said h x → Said (h ++ [f]) x := fun x s => ⟨List.mem_append_left _ s.1, s.2⟩
  have old : ∀ x, Said (h ++ [f]) x → Bears x n → Said h x ∧ verdict (h ++ [f]) x = verdict h x := fun x sx b => by
    obtain ⟨⟨_, v⟩, m, e⟩ := List.mem_map.mp ((j.acts.acts x.name x).mpr ⟨sx, rfl⟩)
    cases e; rename_i x
    have m' := same x sx b ▸ m
    exact ⟨((i.acts.acts x.name x).mp (List.mem_map.mpr ⟨_, m', rfl⟩)).1, by rw [← i.right _ x v m', ← j.right _ x v m]⟩
  have cell : Model.cell (h ++ [f]) n = Model.cell h n := cell_still more old fun x y sx g sy => by
    cases f with
    | said e => exact past_act one g y n
    | rule r => exact past_rule (new r rfl).2 ((new r rfl).1 y sy) x n
    | _ => exact Model.past_same (fun x => by rw [said_still fun _ q => by cases q]) (fun r => by rw [ruled_still fun _ q => by cases q]) ..
  refine ⟨by rw [j.cell, i.cell, cell], fun p => ?_⟩
  rw [j.page, i.page, Model.mem_page, Model.mem_page, cell]
  refine and_congr_right fun _ => exists_congr fun x => ⟨fun ⟨sx, nx, q⟩ => ?_, fun ⟨sx, nx, q⟩ => ?_⟩
  · have o := old x sx (.inl nx); exact ⟨o.1, nx, q.1, q.2.1, by rw [← Model.accepted_iff, ← o.2, Model.accepted_iff]; exact q.2.2⟩
  · have o := old x (more x sx) (.inl nx); exact ⟨more x sx, nx, q.1, q.2.1, by rw [← Model.accepted_iff, o.2, Model.accepted_iff]; exact q.2.2⟩

/-! ### The library -/

/-- Tables that say all that some evidence says. Whatever a device does, it has such tables. -/
def Sound := { t : Tables // ∃ h, Fits t h }
/-- Two states that hold the same facts in the same order count as one. When the program runs, nothing is done for this. In what order a table happens to
    keep things in memory is not part of a state, and nothing is claimed about it. -/
instance sameLog : Setoid Sound := ⟨fun s t => s.1.log = t.1.log, fun _ => rfl, Eq.symm, Eq.trans⟩
def State := Quotient sameLog
theorem Fits.move {t : Tables} {h g : List Fact} (i : Fits t h) (e : h.eraseDups = g.eraseDups) : Fits t g := by
  have same : ∀ f, f ∈ h ↔ f ∈ g := fun f => by rw [← List.mem_eraseDups, e, List.mem_eraseDups]
  have a : Said g = Said h := funext fun x => propext (and_congr_left fun _ => (same _).symm)
  have r : Ruled g = Ruled h := funext fun x => propext (and_congr_left fun _ => (same _).symm)
  refine ⟨⟨e ▸ i.log, fun f => by rw [i.here, same], a ▸ i.acts, r ▸ i.rules, a ▸ r ▸ i.lacks, fun n q => by rw [i.contents, same], fun p x => ?_⟩, ?_⟩
  · rw [i.strange]; unfold Newer; rw [same]
  · intro n x v m; rw [i.right n x v m]; exact Model.verdict_same (fun x => by rw [a]) (fun x => by rw [r]) x
theorem Fits.alike {s t : Tables} {h : List Fact} (i : Fits s h) (j : ∃ g, Fits t g) (e : s.log = t.log) : Fits t h :=
  have ⟨_, j⟩ := j; j.move (by rw [← j.log, ← e, i.log])
/-- A question that the tables answer as `right` does from the evidence. `right` takes no part when the program runs. -/
@[inline] def ask {α : Type} (f : Tables → α) (right : List Fact → α) (same : ∀ t h, Fits t h → f t = right h) : State → α :=
  Quotient.lift (fun s => f s.1) fun s t (e : s.1.log = t.1.log) => have ⟨h, i⟩ := s.2; (same _ h i).trans (same _ h (i.alike t.2 e)).symm
/-- A change to the tables that does to them what `right` does to the evidence. -/
@[inline] def change (f : Tables → Tables) (right : List Fact → List Fact) (same : ∀ t h, Fits t h → Fits (f t) (right h)) : State → State :=
  Quotient.lift (fun s => Quotient.mk _ ⟨f s.1, have ⟨h, i⟩ := s.2; ⟨right h, same _ h i⟩⟩) fun s t (e : s.1.log = t.1.log) => Quotient.sound (by
    have ⟨h, i⟩ := s.2
    exact Array.toList_inj.mp ((same _ h i).log.trans (same _ h (i.alike t.2 e)).log.symm))

def library : Library where
  State := State
  start := Quotient.mk _ ⟨{}, [], fits_none⟩
  take s p := change (fun t => (t.take (p.facts.filter (!foreign ·))).1) (fun h => Model.library.take h p)
    (fun _ _ i => (take_right i _ (fun _ => True) fun _ _ _ _ _ => trivial).1) s
  verdict s e := ask (fun t => next t.view t.ok t.bad e) (verdict · e) (fun _ _ i => i.asked e) s
  cell s n := ask (·.cell n) (Model.cell · n) (fun _ _ i => i.cell n) s
  shows s n c := ask (·.shows n c) (Model.shows · n c) (fun _ _ i => i.shows n c) s
  page s p := ask (·.page p) (Model.page · p) (fun _ _ i => i.page p) s
  credits s n w := ask (·.credits n w) (Model.credits · n w) (fun _ _ i => i.credits n w) s
  final s e := ask (·.final e) (Model.final · e) (fun _ _ i => i.final e) s
  gap s n := ask (·.gap n) (Model.gap · n) (fun _ _ i => i.gap n) s
  clashes s w := ask (·.clashing.contains w) (Model.clashes · w) (fun _ _ i => i.clashes w) s
  puzzled s p := ask (·.puzzled p) (Model.puzzled · p) (fun _ _ i => i.puzzled p) s
  forget me s := change (·.forget me) (Model.forget me) (fun _ _ i => i.forget me) s
  pack s := { facts := ask (·.log.toList) (·.eraseDups) (fun _ _ i => i.log) s }
  give s w := ask (·.give w) (Model.give · w) (fun _ _ i => i.give w) s
  sealedTo s p w := ask (fun t => t.view.stands w p .read none) (Model.stands · w p .read none) (fun _ _ i => i.sees.stands w p .read none) s
  holds s f := ask (·.here.contains f) (·.contains f) (fun _ _ i => i.contains f) s
  digest me s you f := ask (·.digest me you f) (Model.digest me · you f) (fun _ _ i => i.digest me you f) s
  dismiss s w p new := ask (fun t => t.rule w p .write false new (t.honoured w p .write)) (Model.library.dismiss · w p new)
    (fun _ _ i => by rw [i.rule, i.honoured]; rfl) s
  discard s w p new keep := ask (·.rule w p .write false new keep) (Model.library.discard · w p new keep) (fun _ _ i => i.rule ..) s
  shut s w p new := ask (fun t => t.rule w p .read false new (t.honoured w p .read)) (Model.library.shut · w p new)
    (fun _ _ i => by rw [i.rule, i.honoured]; rfl) s
  letIn s w p k past new list := ask (fun t => { t.rule w p k true new list with past }) (Model.library.letIn · w p k past new list)
    (fun _ _ i => by rw [i.rule]; rfl) s
  write me s item new := ask (·.write me item new) (Model.write me · item new) (fun _ _ i => i.write me item new) s
  remove me s item new := ask (·.remove me item new) (Model.remove me · item new) (fun _ _ i => i.remove me item new) s
  bringBack me s item new := ask (·.bringBack me item new) (Model.bringBack me · item new) (fun _ _ i => i.bringBack me item new) s
  erase me s item new := ask (·.erase me item new) (Model.erase me · item new) (fun _ _ i => i.erase me item new) s
  wire := listed
  mine me s e c := ask (·.mine me e c) (Model.mine me · e c) (fun _ _ i => i.mine me e c) s

/-! ### One library that answers as another does, step by step -/

/-- `Q` answers as `M` does: `of` turns each state of `M` into one of `Q`, every state of `Q` comes about in this way, whatever happens to the one happens
    to the other, and whatever is asked of either gets the same answer. -/
structure Answers (Q M : Library) (of : M.State → Q.State) : Prop where
  onto : ∀ s, ∃ m, s = of m
  start : Q.start = of M.start
  take : ∀ s p, Q.take (of s) p = of (M.take s p)
  forget : ∀ me s, Q.forget me (of s) = of (M.forget me s)
  verdict : ∀ s e, Q.verdict (of s) e = M.verdict s e
  cell : ∀ s n, Q.cell (of s) n = M.cell s n
  shows : ∀ s n c, Q.shows (of s) n c = M.shows s n c
  page : ∀ s p, Q.page (of s) p = M.page s p
  credits : ∀ s n w, Q.credits (of s) n w = M.credits s n w
  final : ∀ s e, Q.final (of s) e = M.final s e
  gap : ∀ s n, Q.gap (of s) n = M.gap s n
  clashes : ∀ s w, Q.clashes (of s) w = M.clashes s w
  puzzled : ∀ s p, Q.puzzled (of s) p = M.puzzled s p
  pack : ∀ s, Q.pack (of s) = M.pack s
  give : ∀ s w, Q.give (of s) w = M.give s w
  sealedTo : ∀ s p w, Q.sealedTo (of s) p w = M.sealedTo s p w
  holds : ∀ s f, Q.holds (of s) f = M.holds s f
  digest : ∀ me s you f, Q.digest me (of s) you f = M.digest me s you f
  dismiss : ∀ s w p new, Q.dismiss (of s) w p new = M.dismiss s w p new
  discard : ∀ s w p new keep, Q.discard (of s) w p new keep = M.discard s w p new keep
  shut : ∀ s w p new, Q.shut (of s) w p new = M.shut s w p new
  letIn : ∀ s w p k past new list, Q.letIn (of s) w p k past new list = M.letIn s w p k past new list
  write : ∀ me s n new, Q.write me (of s) n new = M.write me s n new
  remove : ∀ me s n new, Q.remove me (of s) n new = M.remove me s n new
  bringBack : ∀ me s n new, Q.bringBack me (of s) n new = M.bringBack me s n new
  erase : ∀ me s n new, Q.erase me (of s) n new = M.erase me s n new
  wire : ∀ p, Q.wire p = M.wire p
  mine : ∀ me s e c, Q.mine me (of s) e c = M.mine me s e c

namespace Answers
variable {Q M : Library} {of : M.State → Q.State} (a : Answers Q M of)
include a
theorem goOn (ps) : ∀ s, Q.goOn (of s) ps = of (M.goOn s ps) := by
  induction ps with
  | nil => intro s; rfl
  | cons p ps ih => intro s; show Q.goOn (Q.take (of s) p) ps = _; rw [a.take, ih]; rfl
theorem after (ps) : Q.after ps = of (M.after ps) := by unfold Library.after; rw [a.start, a.goOn]
theorem on (h) : Q.on h = of (M.on h) := a.after _
theorem live (me steps) : ∀ s, Q.live me (of s) steps = of (M.live me s steps) := by
  induction steps with
  | nil => intro s; rfl
  | cons t steps ih =>
    intro s; cases t with
    | take p => show Q.live me (Q.take (of s) p) steps = _; rw [a.take, ih]; rfl
    | forget => show Q.live me (Q.forget me (of s)) steps = _; rw [a.forget, ih]; rfl
end Answers

/-- The state of a device that has these facts, worked out in one pass. -/
def of (h : List Fact) : State := Quotient.mk _ ⟨(Tables.table h).1, h, (table_right h).1⟩
theorem of_eq {t : Tables} {h : List Fact} (i : Fits t h) (e : ∃ g, Fits t g) : (Quotient.mk _ ⟨t, e⟩ : State) = of h :=
  Quotient.sound (Array.toList_inj.mp (i.log.trans (table_right h).1.log.symm))
/-- The library answers everything as the model does, what it writes included. Nothing is assumed about names. -/
theorem answers : Answers library Model.library of where
  onto s := by
    induction s using Quotient.ind with
    | _ s => obtain ⟨t, h, i⟩ := s; exact ⟨h, of_eq i _⟩
  start := of_eq fits_none _
  take h p := of_eq (take_right (table_right h).1 _ (fun _ => True) fun _ _ _ _ _ => trivial).1 _
  forget me h := of_eq ((table_right h).1.forget me) _
  verdict h e := (table_right h).1.asked e
  cell h n := (table_right h).1.cell n
  shows h n c := (table_right h).1.shows n c
  page h p := (table_right h).1.page p
  credits h n w := (table_right h).1.credits n w
  final h e := (table_right h).1.final e
  gap h n := (table_right h).1.gap n
  clashes h w := (table_right h).1.clashes w
  puzzled h p := (table_right h).1.puzzled p
  pack h := congrArg (fun l => ({ facts := l } : Parcel)) (table_right h).1.log
  give h w := (table_right h).1.give w
  sealedTo h p w := (table_right h).1.sees.stands w p .read none
  holds h f := (table_right h).1.contains f
  digest me h you f := (table_right h).1.digest me you f
  dismiss h w p new := by show Tables.rule .. = _; rw [(table_right h).1.rule, (table_right h).1.honoured]; rfl
  discard h w p new keep := (table_right h).1.rule ..
  shut h w p new := by show Tables.rule .. = _; rw [(table_right h).1.rule, (table_right h).1.honoured]; rfl
  letIn h w p k past new list := by show { Tables.rule .. with past } = _; rw [(table_right h).1.rule]; rfl
  write me h n new := (table_right h).1.write me n new
  remove me h n new := (table_right h).1.remove me n new
  bringBack me h n new := (table_right h).1.bringBack me n new
  erase me h n new := (table_right h).1.erase me n new
  wire _ := rfl
  mine me h e c := (table_right h).1.mine me e c
/-- So after any sequence of arrivals and tidying, on anybody's device, it is in the state that goes with the model's, and every answer is the model's. -/
theorem anywhere (steps : List Step) (me : Who) : library.live me library.start steps = of (Model.library.live me Model.library.start steps) :=
  answers.start ▸ answers.live me steps _
end Ecrdt.Quick
