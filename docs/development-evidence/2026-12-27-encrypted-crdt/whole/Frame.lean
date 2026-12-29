import Layer1
import Answers
/-! **Every line about a library, as one list**, so that "it keeps all but this one" can be said in one breath, and shown in one step.

    `keeps_re` says what is left to look at after some answers of a library were changed (`Library.re`). -/
namespace Ecrdt.One

/-- The lines of `Spec` and `Layer1` that speak of a library. -/
inductive Line where
  | merge_14 | go_1 | rights_9 | merge_12 | merge_2 | merge_13 | app_6 | cost_5 | cost_8 | forget_25 | know_6 | know_7 | edit_1 | merge_6 | claim_3 | evolve_12 | rights_5
  | rights_2 | rights_14 | secret_40 | go_14 | secret_26 | cheat_7 | text_1 | join_2 | join_13 | join_12 | secret_35 | secret_13 | secret_7 | edit_17 | type_3 | know_8 | know_4 | edit_10 | type_1 | type_13 | edit_16
  | tree_1 | tree_2 | reg_1 | seq_2 | seq_3 | seq_8 | mark_2 | move_4 | know_19 | cheat_1 | forget_5 | local_3 | local_2 | cost_18 | go_7 | local_1 | secret_17 | edit_15 | type_2 | edit_14
  | type_14 | undo_7 | undo_2 | type_5 | map_1 | sum_1 | move_1 | secret_30 | know_20 | local_22 | know_5 | know_3 | type_20 | claim_1 | claim_5 | claim_7 | go_3 | go_4 | go_5
  | go_6 | cheat_3 | cheat_5 | rights_3
  deriving DecidableEq, Repr
def Line.holds (K : Nat → Kind) (a : Deciding) (o : Placing) (L : Library) : Line → Prop
  | .merge_14 => MERGE_14 a L
  | .go_1 => GO_1 a L
  | .rights_9 => RIGHTS_9 a L
  | .merge_12 => MERGE_12 L
  | .merge_2 => MERGE_2 a L
  | .merge_13 => MERGE_13 L
  | .app_6 => APP_6 a L
  | .cost_5 => COST_5 a L
  | .cost_8 => COST_8 a L
  | .forget_25 => FORGET_25 a L
  | .know_6 => KNOW_6 a L
  | .know_7 => KNOW_7 a L
  | .edit_1 => EDIT_1 L
  | .merge_6 => MERGE_6 L
  | .claim_3 => CLAIM_3 a L
  | .evolve_12 => EVOLVE_12 a L
  | .rights_5 => RIGHTS_5 a L
  | .rights_2 => RIGHTS_2 a L
  | .rights_14 => RIGHTS_14 L
  | .secret_40 => SECRET_40 a L
  | .go_14 => GO_14 a L
  | .secret_26 => SECRET_26 a L
  | .cheat_7 => CHEAT_7 K a o L
  | .text_1 => TEXT_1 a L
  | .join_2 => JOIN_2 a L
  | .join_13 => JOIN_13 a L
  | .join_12 => JOIN_12 a L
  | .secret_35 => SECRET_35 a L
  | .secret_13 => SECRET_13 K a L
  | .secret_7 => SECRET_7 L
  | .edit_17 => EDIT_17 a L
  | .type_3 => TYPE_3 K a o L
  | .know_8 => KNOW_8 K a o L
  | .know_4 => KNOW_4 K a L
  | .edit_10 => EDIT_10 K a L
  | .type_1 => TYPE_1 K a L
  | .type_13 => TYPE_13 K a o L
  | .edit_16 => EDIT_16 K a o L
  | .tree_1 => TREE_1 a L
  | .tree_2 => TREE_2 K a o L
  | .reg_1 => REG_1 K a o L
  | .seq_2 => SEQ_2 K a o L
  | .seq_3 => SEQ_3 K a o L
  | .seq_8 => SEQ_8 K a o L
  | .mark_2 => MARK_2 K a o L
  | .move_4 => MOVE_4 a L
  | .know_19 => KNOW_19 a L
  | .cheat_1 => CHEAT_1 a L
  | .forget_5 => FORGET_5 K a o L
  | .local_3 => LOCAL_3 a L
  | .local_2 => LOCAL_2 L
  | .cost_18 => COST_18 L
  | .go_7 => GO_7 L
  | .local_1 => LOCAL_1 K a o L
  | .secret_17 => SECRET_17 a L
  | .edit_15 => EDIT_15 K a o L
  | .type_2 => TYPE_2 K a o L
  | .edit_14 => EDIT_14 K a o L
  | .type_14 => TYPE_14 a L
  | .undo_7 => UNDO_7 K a o L
  | .undo_2 => UNDO_2 a L
  | .type_5 => TYPE_5 K a o L
  | .map_1 => MAP_1 a L
  | .sum_1 => SUM_1 K a o L
  | .move_1 => MOVE_1 K a o L
  | .secret_30 => SECRET_30 K a o L
  | .know_20 => KNOW_20 a L
  | .local_22 => LOCAL_22 a L
  | .know_5 => KNOW_5 a L
  | .know_3 => KNOW_3 a L
  | .type_20 => TYPE_20 a L
  | .claim_1 => CLAIM_1 a L
  | .claim_5 => CLAIM_5 a L
  | .claim_7 => CLAIM_7 a L
  | .go_3 => GO_3 a L
  | .go_4 => GO_4 a L
  | .go_5 => GO_5 a L
  | .go_6 => GO_6 a L
  | .cheat_3 => CHEAT_3 a L
  | .cheat_5 => CHEAT_5 a L
  | .rights_3 => RIGHTS_3 a L
/-- It keeps every line but, perhaps, these. -/
def KeepsBut (K : Nat → Kind) (a : Deciding) (o : Placing) (but : List Line) (L : Library) : Prop := ∀ x : Line, x ∉ but → x.holds K a o L
theorem KeepsBut.more {K : Nat → Kind} {a : Deciding} {o : Placing} {but more : List Line} {L : Library} (e : KeepsBut K a o but L) (sub : ∀ x ∈ but, x ∈ more) : KeepsBut K a o more L := fun x hx => e x fun m => hx (sub x m)

/-- Those that no library is shown to keep yet. -/
def notYet : List Line := [.local_1, .edit_14, .type_14, .undo_7, .undo_2, .type_5, .map_1, .sum_1, .move_1, .secret_30, .know_20, .local_22, .type_2, .secret_17, .edit_15]
theorem kept_line {K : Nat → Kind} {a : Deciding} {o : Placing} {L : Library} (k : Kept K a o L) (k2 : KeptToo a L) : KeepsBut K a o notYet L := fun x hx => by
  cases x
  · exact k.merge_14
  · exact k.go_1
  · exact k.rights_9
  · exact k.merge_12
  · exact k.merge_2
  · exact k.merge_13
  · exact k.app_6
  · exact k.cost_5
  · exact k.cost_8
  · exact k.forget_25
  · exact k.know_6
  · exact k.know_7
  · exact k.edit_1
  · exact k.merge_6
  · exact k.claim_3
  · exact k.evolve_12
  · exact k.rights_5
  · exact k.rights_2
  · exact k.rights_14
  · exact k.secret_40
  · exact k.go_14
  · exact k.secret_26
  · exact k.cheat_7
  · exact k.text_1
  · exact k.join_2
  · exact k.join_13
  · exact k.join_12
  · exact k.secret_35
  · exact k.secret_13
  · exact k.secret_7
  · exact k.edit_17
  · exact k.type_3
  · exact k.know_8
  · exact k.know_4
  · exact k.edit_10
  · exact k.type_1
  · exact k.type_13
  · exact k.edit_16
  · exact k.tree_1
  · exact k.tree_2
  · exact k.reg_1
  · exact k.seq_2
  · exact k.seq_3
  · exact k.seq_8
  · exact k.mark_2
  · exact k.move_4
  · exact k.know_19
  · exact k.cheat_1
  · exact k.forget_5
  · exact k.local_3
  · exact k.local_2
  · exact k.cost_18
  · exact k.go_7
  · exact absurd (by decide) hx
  · exact absurd (by decide) hx
  · exact absurd (by decide) hx
  · exact absurd (by decide) hx
  · exact absurd (by decide) hx
  · exact absurd (by decide) hx
  · exact absurd (by decide) hx
  · exact absurd (by decide) hx
  · exact absurd (by decide) hx
  · exact absurd (by decide) hx
  · exact absurd (by decide) hx
  · exact absurd (by decide) hx
  · exact absurd (by decide) hx
  · exact absurd (by decide) hx
  · exact absurd (by decide) hx
  · exact k2.know_5
  · exact k2.know_3
  · exact k2.type_20
  · exact k2.claim_1
  · exact k2.claim_5
  · exact k2.claim_7
  · exact k2.go_3
  · exact k2.go_4
  · exact k2.go_5
  · exact k2.go_6
  · exact k2.cheat_3
  · exact k2.cheat_5
  · exact k2.rights_3
theorem asMeant_line {K : Nat → Kind} {a : Deciding} {o : Placing} (law : a.Lawful) (order : o.Lawful) : KeepsBut K a o notYet (asMeant K a o) := kept_line (first_layer law order).1 (first_layer law order).2

/-! ## Changing an answer -/

/-- Two states that answered alike do so after the change as well. -/
structure Even (L : Library) (A : Answers L.State) : Prop where
  all : ∀ s t : L.State, Alike L s t → Alike (L.re A) s t
  but : ∀ (gone : Name → Prop) (s t : L.State), AlikeBut L gone s t → AlikeBut (L.re A) gone s t
  common : ∀ s t : L.State, Common L s t → Common (L.re A) s t
  verdict : A.verdict = L.verdict
/-- The lines that ask whether two states answer alike. -/
def Line.compares : Line → Bool | .merge_2 | .edit_1 | .merge_6 | .join_13 | .edit_17 | .forget_5 | .local_3 | .local_2 | .know_3 => true | _ => false
theorem even_keeps {K : Nat → Kind} {a : Deciding} {o : Placing} {L : Library} {A : Answers L.State} (ev : Even L A) (x : Line) (c : x.compares = true) (e : x.holds K a o L) : x.holds K a o (L.re A) := by
  cases x <;> first | cases c | skip
  · exact ⟨fun me you l m p q w s => ev.1 _ _ (e.1 me you l m p q w s), fun me you l m p q s => ev.3 _ _ (e.2.1 me you l m p q s), e.2.2⟩
  · exact fun me l m m' p q r s t u => ev.1 _ _ (e me l m m' p q r s t u)
  · exact fun me l who p => ev.1 _ _ (e me l who p)
  · exact ⟨e.1, fun me you l p q k m => ev.1 _ _ (e.2 me you l p q k m)⟩
  · exact ⟨fun me h k f p => ev.1 _ _ (e.1 me h k f p), e.2⟩
  · exact fun me l q => ⟨(e me l q).1, (e me l q).2.choose, (e me l q).2.choose_spec.1, ev.2 _ _ _ (e me l q).2.choose_spec.2.1, by rw [show (L.re A).verdict = L.verdict from ev.verdict]; exact (e me l q).2.choose_spec.2.2⟩
  · exact ⟨fun me l q => ⟨(e.1 me l q).1, ev.1 _ _ (e.1 me l q).2⟩, fun me l q => ⟨(e.2.1 me l q).1, ev.2 _ _ _ (e.2.1 me l q).2⟩, fun me l q => have ⟨k, x, y⟩ := e.2.2 me l q; ⟨k, x, ev.3 _ _ y⟩⟩
  · exact ⟨e.1, e.2.1, fun me l w n q d => ⟨fun h => ⟨ev.1 _ _ ((e.2.2.1 me l w n q d).1 h).1, ((e.2.2.1 me l w n q d).1 h).2⟩,
      fun h => ⟨((e.2.2.1 me l w n q d).2 h).1, fun f nw hf => ⟨(((e.2.2.1 me l w n q d).2 h).2 f nw hf).1, ev.1 _ _ (((e.2.2.1 me l w n q d).2 h).2 f nw hf).2⟩⟩⟩, e.2.2.2⟩
  · refine ⟨fun me ps qs m d x1 x2 x3 x4 => ev.1 _ _ (e.1 me ps qs m d x1 x2 x3 x4), fun me ps qs d x1 x2 => ev.1 _ _ (e.2.1 me ps qs d x1 x2), ?_⟩
    have v : (L.re A).verdict = L.verdict := ev.verdict
    exact ⟨fun me l r c => by rw [v]; exact e.2.2.1 me l r c, fun me l more r x1 x2 x3 x4 x5 x6 x7 => by unfold Acc; rw [v]; exact e.2.2.2 me l more r x1 x2 x3 x4 x5 x6 x7⟩
/-- **What is left to look at after a change**: the lines that ask for what was changed, and whether states that answered alike still do. -/
theorem keeps_re {K : Nat → Kind} {a : Deciding} {o : Placing} {L : Library} {A : Answers L.State} {but : List Line} (ev : Even L A) (e : KeepsBut K a o but L) (skip : List Line)
    (rest : ∀ x : Line, x ∉ skip → x.compares = false → x.holds K a o L → x.holds K a o (L.re A)) : KeepsBut K a o (skip ++ but) (L.re A) := fun x hx => by
  have old := e x fun m => hx (List.mem_append_right _ m)
  by_cases c : x.compares = true
  · exact even_keeps ev x c old
  · exact rest x (fun m => hx (List.mem_append_left _ m)) (by simpa using c) old
/-- Whoever does not ask for what was changed does not notice. -/
macro "the_rest_is_the_same" : tactic => `(tactic| (intro x; cases x <;> first | exact fun h => absurd (by decide) h | exact fun _ c => absurd c (by decide) | exact fun _ _ h => h))
end Ecrdt.One
