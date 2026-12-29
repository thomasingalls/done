import Breaks9
/-! **Answers that go by what a device holds.** `asMeant` with some answers changed, where the new ones follow from the evidence too. What is left to look at is again only what asks for the changed answer (`keeps_told`). -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-- One damaged message brings nothing that anybody can go by. -/
theorem damage_like (law : a.Lawful) (me : Owner) {ps qs : List Event} {d : Message} (c : Quiet (ps ++ qs))
    (covered : ∀ h : List Fact, (∀ f ∈ h, f ∈ held a me (ps ++ qs)) → Opens a (me.key :: typedKeys (ps ++ qs)) h d → ∀ f ∈ d.facts, f ∈ held a me (ps ++ qs) ∨ ∃ n, f = .junk n) :
    Like (held a me (remembers (ps ++ .comes d :: qs))) (held a me (remembers (ps ++ qs))) := by
  have c' : Quiet (ps ++ .comes d :: qs) := fun e i => by
    rcases List.mem_append.mp i with i | i
    · exact c e (List.mem_append_left _ i)
    · rcases List.mem_cons.mp i with rfl | i
      · trivial
      · exact c e (List.mem_append_right _ i)
  intro f u
  show f ∈ held a me (remembers (ps ++ .comes d :: qs)) ↔ f ∈ held a me (remembers (ps ++ qs))
  rw [held_quiet me c', held_quiet me c]
  have ks : typedKeys (ps ++ .comes d :: qs) = typedKeys (ps ++ qs) := by simp [typedKeys]
  have ms : ∀ x, x ∈ mail (ps ++ .comes d :: qs) ↔ x = d ∨ x ∈ mail (ps ++ qs) := fun x => by simp only [mail, List.filterMap_append, List.filterMap_cons, List.mem_append, List.mem_cons]; exact or_left_comm
  have rounds_ : ∀ n, ∀ f ∈ openedBy a (me.key :: typedKeys (ps ++ .comes d :: qs)) (mail (ps ++ .comes d :: qs)) n, f ∈ held a me (ps ++ qs) ∨ ∃ n, f = .junk n := by
    intro n; induction n with
    | zero => exact fun _ i => nomatch i
    | succ n ih =>
      intro f i; obtain ⟨x, ix, op, xf⟩ := mem_opened.mp i
      rw [ks] at op
      have op' : Opens a (me.key :: typedKeys (ps ++ qs)) (held a me (ps ++ qs)) x := opens_past law (by rw [← ks]; exact ih) op
      rcases (ms x).mp ix with rfl | ix
      · exact covered _ (fun _ => id) op' f xf
      · exact .inl (mem_evidence.mpr ⟨x, ix, (open_iff law _ _).mp op', xf⟩)
  constructor
  · intro i; unfold held at i; obtain ⟨n, e⟩ := all_open law _ _
    exact (rounds_ n f ((e f).mp i)).resolve_right fun ⟨n, e⟩ => by subst e; exact u
  · intro i; unfold held at i ⊢; rw [ks]; exact evidence_grows law (fun _ => id) (fun x m => (ms x).mpr (.inr m)) i
section
variable {A : Answers (Owner × List Event)}
/-- `asMeant` with these answers. -/
noncomputable abbrev meantBut (K : Nat → Kind) (a : Deciding) (o : Placing) (A : Answers (Owner × List Event)) : Library := (asMeant K a o).re A
theorem told_KNOW_3 (law : a.Lawful) (tell : Telling K a o (right_ a) A) (v : A.verdict = (asMeant K a o).answers.verdict) : KNOW_3 a (meantBut K a o A) := by
  have e := lines_KNOW_3 (K := K) (a := a) (o := o) law
  have ve : (meantBut K a o A).verdict = (asMeant K a o).verdict := v
  refine ⟨fun me ps qs m d c im op facts => ?_, fun me ps qs d c all => ?_, fun me l r c => by rw [ve]; exact e.2.2.1 me l r c, fun me l more r x1 x2 x3 x4 x5 x6 x7 => by unfold Acc; rw [ve]; exact e.2.2.2 me l more r x1 x2 x3 x4 x5 x6 x7⟩
  · have t := tell.all (me, ps ++ .comes d :: qs) (me, ps ++ qs) (damage_like law me c fun h sub _ f mf => (facts f mf).imp (fun i => mem_evidence.mpr ⟨m, List.mem_filterMap.mpr ⟨_, im, rfl⟩, (open_iff law _ _).mp op, i⟩) id) rfl
    have r1 := re_ran (K := K) (a := a) (o := o) (J := right_ a) (A := A) me (ps ++ .comes d :: qs); have r2 := re_ran (K := K) (a := a) (o := o) (J := right_ a) (A := A) me (ps ++ qs)
    rw [← r1, ← r2] at t; exact t
  · have t := tell.all (me, ps ++ .comes d :: qs) (me, ps ++ qs) (damage_like law me c fun _ _ _ f mf => .inr (all f mf)) rfl
    have r1 := re_ran (K := K) (a := a) (o := o) (J := right_ a) (A := A) me (ps ++ .comes d :: qs); have r2 := re_ran (K := K) (a := a) (o := o) (J := right_ a) (A := A) me (ps ++ qs)
    rw [← r1, ← r2] at t; exact t
theorem keeps_told (law : a.Lawful) (order : o.Lawful) (tell : Telling K a o (right_ a) A) (v : A.verdict = (asMeant K a o).answers.verdict) (skip : List Line)
    (rest : ∀ x : Line, x ∉ skip → x.compares = false → x.holds K a o (asMeant K a o) → x.holds K a o (meantBut K a o A)) : KeepsBut K a o (skip ++ notYet) (meantBut K a o A) := fun x hx => by
  have old := asMeant_line (K := K) law order x fun m => hx (List.mem_append_right _ m)
  by_cases c : x.compares = true
  · cases x <;> first | cases c | skip
    · exact re_MERGE_2 law tell
    · exact re_EDIT_1 law tell
    · exact re_MERGE_6 law tell
    · exact re_JOIN_13 law tell
    · exact re_EDIT_17 law tell
    · exact re_FORGET_5 law tell
    · exact re_LOCAL_3 law tell
    · exact re_LOCAL_2 law tell
    · exact told_KNOW_3 law tell v
  · exact rest x (fun m => hx (List.mem_append_left _ m)) (by simpa using c) old
end
/-- What is changed may go by all that a device holds, as long as it goes by nothing that nobody can go by. -/
theorem telling {A : Answers (Owner × List Event)} (law : a.Lawful) (go : ∀ s t : Owner × List Event, Like (held a s.1 (remembers s.2)) (held a t.1 (remembers t.2)) → Alike (asMeant K a o) s t → Alike (meantBut K a o A) s t)
    (who : ∀ (me : Owner) (w : Who) (l : List Event), Common (meantBut K a o A) ({ me with who := w }, l) (me, l) := by exact fun _ _ _ => ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩) :
    Telling K a o (right_ a) A := ⟨fun s t l w => go s t l (alikeBy (J := right_ a) law (right_local law).evidence s t l w), who⟩

/-! ## What it writes, sends, copies, holds, and has answered -/

/-- The same library with these. -/
def Library.out (L : Library) (ask : L.State → Nat → Request → Name → Reply) (answered : L.State → Nat → Option Reply) (sent : L.State → List Message) (copy : L.State → Message) (holds : L.State → Fact → Bool) : Library :=
  { L with ask := ask, answered := answered, sent := sent, copy := copy, holds := holds }
section
variable {L : Library} {ask : L.State → Nat → Request → Name → Reply} {answered : L.State → Nat → Option Reply} {sent : L.State → List Message} {copy : L.State → Message} {holds : L.State → Fact → Bool}
theorem out_alike {s t : L.State} (e : Alike L s t) : Alike (L.out ask answered sent copy holds) s t := by alike_from e else rfl
theorem out_but {gone : Name → Prop} {s t : L.State} (e : AlikeBut L gone s t) : AlikeBut (L.out ask answered sent copy holds) gone s t := by but_from e else rfl
/-- The lines that compare states and ask for none of these. -/
def calmly : List Line := [.edit_1, .merge_6, .edit_17, .forget_5, .know_3]
theorem out_keeps {x : Line} (m : x ∈ calmly) (e : x.holds K a o L) : x.holds K a o (L.out ask answered sent copy holds) := by
  simp only [calmly, List.mem_cons, List.not_mem_nil, or_false] at m
  rcases m with rfl | rfl | rfl | rfl | rfl
  · exact fun me l m m' p q r s t u => out_alike (e me l m m' p q r s t u)
  · exact fun me l who p => out_alike (e me l who p)
  · exact ⟨fun me h k f p => out_alike (e.1 me h k f p), e.2⟩
  · exact fun me l q => ⟨(e me l q).1, (e me l q).2.choose, (e me l q).2.choose_spec.1, out_but (e me l q).2.choose_spec.2.1, (e me l q).2.choose_spec.2.2⟩
  · exact ⟨fun me ps qs m d x1 x2 x3 x4 => out_alike (e.1 me ps qs m d x1 x2 x3 x4), fun me ps qs d x1 x2 => out_alike (e.2.1 me ps qs d x1 x2), e.2.2⟩
theorem out_MERGE_2 (e : MERGE_2 a L) : MERGE_2 a (L.out L.ask answered sent copy holds) := ⟨fun me you l m p q w s => out_alike (e.1 me you l m p q w s), e.2⟩
theorem out_JOIN_13 (e : JOIN_13 a L) : JOIN_13 a (L.out ask answered sent L.copy holds) := ⟨e.1, fun me you l p q k m => out_alike (e.2 me you l p q k m)⟩
/-- As long as it is asked and answers as before. -/
theorem out_LOCAL_3 (e : LOCAL_3 a L) : LOCAL_3 a (L.out L.ask L.answered sent copy holds) := ⟨fun me l q => ⟨(e.1 me l q).1, out_alike (e.1 me l q).2⟩, fun me l q => ⟨(e.2.1 me l q).1, out_but (e.2.1 me l q).2⟩, e.2.2⟩
theorem out_LOCAL_2 (e : LOCAL_2 L) : LOCAL_2 (L.out L.ask L.answered L.sent copy L.holds) :=
  ⟨e.1, e.2.1, fun me l w n q d => ⟨fun h => ⟨out_alike ((e.2.2.1 me l w n q d).1 h).1, ((e.2.2.1 me l w n q d).1 h).2⟩,
      fun h => ⟨((e.2.2.1 me l w n q d).2 h).1, fun f nw hf => ⟨(((e.2.2.1 me l w n q d).2 h).2 f nw hf).1, out_alike (((e.2.2.1 me l w n q d).2 h).2 f nw hf).2⟩⟩⟩, e.2.2.2⟩
end
/-- What is left to look at after such a change. -/
theorem keeps_out {L : Library} {but : List Line} {ask : L.State → Nat → Request → Name → Reply} {answered : L.State → Nat → Option Reply} {sent : L.State → List Message} {copy : L.State → Message} {holds : L.State → Fact → Bool} (e : KeepsBut K a o but L)
    (skip : List Line) (rest : ∀ x : Line, x ∉ skip → x ∉ calmly → x.holds K a o L → x.holds K a o (L.out ask answered sent copy holds)) : KeepsBut K a o (skip ++ but) (L.out ask answered sent copy holds) := fun x hx => by
  have old := e x fun m => hx (List.mem_append_right _ m)
  by_cases c : x ∈ calmly
  · exact out_keeps c old
  · exact rest x (fun m => hx (List.mem_append_left _ m)) c old
macro "what_goes_out_is_not_asked" : tactic => `(tactic| (intro x; cases x <;> first
    | exact fun h => absurd (by decide) h | exact fun _ c => absurd (by decide) c | exact fun _ _ h => out_MERGE_2 h | exact fun _ _ h => out_JOIN_13 h | exact fun _ _ h => out_LOCAL_3 h | exact fun _ _ h => out_LOCAL_2 h | exact fun _ _ h => h))
end Ecrdt.One
