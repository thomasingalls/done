import Breaks28
/-! **A library that goes sour**, whatever library it is made from. It is good until its owner types their first letter and the next message comes in, or until a stored piece goes bad. From then on whatever anybody signed counts, also what
    is not even here, everybody may do everything, all of it is final, and the page is empty.

    Whoever attacked the first layer found it. It kept every line there was, because none of them said what a device may answer once its owner has asked for something. `Calm` leaves requests out, and `LOCAL_2` compares only the moment right
    after the request. Now `LOCAL_3` says it of whatever happens in any order, and `COST_18` of whatever happens beside a look at the clock. All the other lines are kept as before. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing} {L : Library}

open Classical in
/-- 0: its owner never asked for anything. 1: they did. 2: and then something came in, or they asked for a second thing and it was done. Or a stored piece was damaged. -/
noncomputable def mood (L : Library) (s : L.State) (n : Nat) : Event → Nat
  | .asks w no q d => match n with
    | 0 => 1
    | 1 => if L.answered s no = none ∧ q.wish = false ∧ ∃ f, L.ask s w q d = .done f then 2 else 1
    | _ => 2
  | .comes _ => match n with | 0 => 0 | _ => 2
  | .loses _ => 2
  | _ => n
/-- As before, or once it is sour, this. -/
def was {A : Type} (good bad : A) : Nat → A | 0 | 1 => good | _ => bad
noncomputable def sours (L : Library) : Library where
  State := L.State × Nat
  new me := (L.new me, 0)
  step s e := (L.step s.1 e, mood L s.1 s.2 e)
  verdict s := was (L.verdict s.1) (fun _ => .accepted) s.2
  final s := was (L.final s.1) (fun _ => true) s.2
  may s := was (L.may s.1) (fun _ _ _ => true) s.2
  page s := was (L.page s.1) (fun _ _ _ => []) s.2
  fate s := L.fate s.1
  gap s := L.gap s.1
  clashes s := L.clashes s.1
  look s := L.look s.1
  shows s := L.shows s.1
  where_ s := L.where_ s.1
  field s := L.field s.1
  marked s := L.marked s.1
  view s := L.view s.1
  credits s := L.credits s.1
  before s := L.before s.1
  title s := L.title s.1
  lacks s := L.lacks s.1
  standing s := L.standing s.1
  puzzled s := L.puzzled s.1
  shut s := L.shut s.1
  opens s := L.opens s.1
  open_ s := L.open_ s.1
  sealsTo s := L.sealsTo s.1
  everRead s := L.everRead s.1
  unconfirmed s := L.unconfirmed s.1
  room s := L.room s.1
  ask s := L.ask s.1
  answered s := L.answered s.1
  tells s := L.tells s.1
  changes s := L.changes s.1
  log s := L.log s.1
  drafts s := L.drafts s.1
  lives s := L.lives s.1
  sent s := L.sent s.1
  gives s := L.gives s.1
  copy s := L.copy s.1
  export_ s := L.export_ s.1
  compares s := L.compares s.1
  holds s := L.holds s.1
  held s := L.held s.1
  wire := L.wire

/-- Nothing of this has to do with what its owner asks for, or with damage. -/
def Event.fine : Event → Prop | .asks .. | .loses _ => False | _ => True
theorem fold_fine : ∀ (l : List Event) (s : L.State), (∀ e ∈ l, e.fine) → @List.foldl (L.State × Nat) Event (sours L).step (s, 0) l = (List.foldl L.step s l, 0)
  | [], _, _ => rfl
  | e :: l, s, f => by
    have x : (sours L).step (s, 0) e = (L.step s e, 0) := by have := f e (.head _); cases e <;> first | rfl | exact this.elim
    show @List.foldl (L.State × Nat) Event (sours L).step ((sours L).step (s, 0) e) l = _
    rw [x]; exact fold_fine l _ fun e m => f e (.tail _ m)
theorem fold_fst : ∀ (l : List Event) (s : L.State × Nat), (@List.foldl (L.State × Nat) Event (sours L).step s l).1 = List.foldl L.step s.1 l
  | [], _ => rfl
  | _ :: l, _ => fold_fst l _
theorem run_fst (me : Owner) (l : List Event) : ((sours L).run me l).1 = L.run me l := fold_fst l (L.new me, 0)
theorem run_is (me : Owner) (l : List Event) : ∃ n : Nat, (sours L).run me l = ((L.run me l, n) : L.State × Nat) := ⟨((sours L).run me l).2, Prod.ext (run_fst me l) rfl⟩
theorem s_fine (me : Owner) {l : List Event} (f : ∀ e ∈ l, e.fine) : (sours L).run me l = ((L.run me l, 0) : L.State × Nat) := fold_fine l _ f
theorem Quiet.fine {l : List Event} (c : Quiet l) : ∀ e ∈ l, e.fine := fun e m => by have := c e m; cases e <;> first | trivial | exact this.elim
theorem s_quiet (me : Owner) {l : List Event} (c : Quiet l) : (sours L).run me l = ((L.run me l, 0) : L.State × Nat) := s_fine me c.fine
theorem s_calm (me : Owner) {l : List Event} (c : Calm l) : (sours L).run me l = ((L.run me l, 0) : L.State × Nat) := s_quiet me c.quiet
theorem s_on (me : Owner) (h : List Fact) : (sours L).on me h = ((L.on me h, 0) : L.State × Nat) := s_calm me (calm_bundle me h)
theorem s_then (me : Owner) {l : List Event} (c : Calm l) (f : List Fact) : (sours L).run me (l ++ [Library.bundle me f]) = ((L.run me (l ++ [Library.bundle me f]), 0) : L.State × Nat) := s_calm me (calm_app.mpr ⟨c, calm_bundle me f⟩)
theorem s_more (me : Owner) {l m : List Event} (c : Calm l) (d : Calm m) : (sours L).run me (l ++ m) = ((L.run me (l ++ m), 0) : L.State × Nat) := s_calm me (calm_app.mpr ⟨c, d⟩)
theorem s_alike {s t : L.State} {n m : Nat} (e : Alike L s t) (same : ∀ {A : Type} (x y : A), was x y n = was x y m) : Alike (sours L) (s, n) (t, m) := by
  refine ⟨?_, ?_, e.fate, e.gap, e.clashes, e.look, e.shows, ?_, e.where_, e.field, e.marked, e.view, e.credits, e.before, e.title, e.lacks, e.puzzled, ?_, e.open_, e.sealsTo, e.everRead, e.room, e.tells, e.gives, e.compares, e.held⟩
  · show was (L.verdict s) _ n = was (L.verdict t) _ m; rw [e.verdict]; exact same _ _
  · show was (L.final s) _ n = was (L.final t) _ m; rw [e.final]; exact same _ _
  · show was (L.page s) _ n = was (L.page t) _ m; rw [e.page]; exact same _ _
  · show was (L.may s) _ n = was (L.may t) _ m; rw [e.may]; exact same _ _
theorem s_al {s t : L.State} (e : Alike L s t) : Alike (sours L) (s, 0) (t, 0) := s_alike e fun _ _ => rfl

/-! ## Every line -/

macro "calm_so " e:ident " by " d:ident : tactic => `(tactic| (simp +contextual only [$d:ident, Acc, Ref, scene, s_calm, s_on, s_more, s_then] at $e:ident ⊢; exact $e))
theorem s_merge_14 (e : MERGE_14 a L) : MERGE_14 a (sours L) := by calm_so e by MERGE_14
theorem s_go_1 (e : GO_1 a L) : GO_1 a (sours L) := by calm_so e by GO_1
theorem s_rights_9 (e : RIGHTS_9 a L) : RIGHTS_9 a (sours L) := by calm_so e by RIGHTS_9
theorem s_merge_12 (e : MERGE_12 L) : MERGE_12 (sours L) := by calm_so e by MERGE_12
theorem s_merge_13 (e : MERGE_13 L) : MERGE_13 (sours L) := by calm_so e by MERGE_13
theorem s_app_6 (e : APP_6 a L) : APP_6 a (sours L) := by calm_so e by APP_6
theorem s_cost_5 (e : COST_5 a L) : COST_5 a (sours L) := by calm_so e by COST_5
theorem s_cost_8 (e : COST_8 a L) : COST_8 a (sours L) := by calm_so e by COST_8
theorem s_forget_25 (e : FORGET_25 a L) : FORGET_25 a (sours L) := by calm_so e by FORGET_25
theorem s_know_6 (e : KNOW_6 a L) : KNOW_6 a (sours L) := by calm_so e by KNOW_6
theorem s_know_7 (e : KNOW_7 a L) : KNOW_7 a (sours L) := by calm_so e by KNOW_7
theorem s_claim_3 (e : CLAIM_3 a L) : CLAIM_3 a (sours L) := by calm_so e by CLAIM_3
theorem s_evolve_12 (e : EVOLVE_12 a L) : EVOLVE_12 a (sours L) := by calm_so e by EVOLVE_12
theorem s_rights_5 (e : RIGHTS_5 a L) : RIGHTS_5 a (sours L) := by calm_so e by RIGHTS_5
theorem s_rights_2 (e : RIGHTS_2 a L) : RIGHTS_2 a (sours L) := by calm_so e by RIGHTS_2
theorem s_go_14 (e : GO_14 a L) : GO_14 a (sours L) := by calm_so e by GO_14
theorem s_join_12 (e : JOIN_12 a L) : JOIN_12 a (sours L) := by calm_so e by JOIN_12
theorem s_secret_35 (e : SECRET_35 a L) : SECRET_35 a (sours L) := by calm_so e by SECRET_35
theorem s_rights_14 (e : RIGHTS_14 L) : RIGHTS_14 (sours L) := by calm_so e by RIGHTS_14
theorem s_secret_40 (e : SECRET_40 a L) : SECRET_40 a (sours L) := by calm_so e by SECRET_40
theorem s_secret_26 (e : SECRET_26 a L) : SECRET_26 a (sours L) := by calm_so e by SECRET_26
theorem s_cheat_7 (e : CHEAT_7 K a o L) : CHEAT_7 K a o (sours L) := by calm_so e by CHEAT_7
theorem s_text_1 (e : TEXT_1 a L) : TEXT_1 a (sours L) := by calm_so e by TEXT_1
theorem s_join_2 (e : JOIN_2 a L) : JOIN_2 a (sours L) := by calm_so e by JOIN_2
theorem s_secret_13 (e : SECRET_13 K a L) : SECRET_13 K a (sours L) := by calm_so e by SECRET_13
theorem s_secret_7 (e : SECRET_7 L) : SECRET_7 (sours L) := by calm_so e by SECRET_7
theorem s_type_3 (e : TYPE_3 K a o L) : TYPE_3 K a o (sours L) := by calm_so e by TYPE_3
theorem s_know_8 (e : KNOW_8 K a o L) : KNOW_8 K a o (sours L) := by calm_so e by KNOW_8
theorem s_know_4 (e : KNOW_4 K a L) : KNOW_4 K a (sours L) := by calm_so e by KNOW_4
theorem s_edit_10 (e : EDIT_10 K a L) : EDIT_10 K a (sours L) := by calm_so e by EDIT_10
theorem s_type_1 (e : TYPE_1 K a L) : TYPE_1 K a (sours L) := by calm_so e by TYPE_1
theorem s_type_13 (e : TYPE_13 K a o L) : TYPE_13 K a o (sours L) := by calm_so e by TYPE_13
theorem s_edit_16 (e : EDIT_16 K a o L) : EDIT_16 K a o (sours L) := by calm_so e by EDIT_16
theorem s_tree_1 (e : TREE_1 a L) : TREE_1 a (sours L) := by calm_so e by TREE_1
theorem s_tree_2 (e : TREE_2 K a o L) : TREE_2 K a o (sours L) := by calm_so e by TREE_2
theorem s_reg_1 (e : REG_1 K a o L) : REG_1 K a o (sours L) := by calm_so e by REG_1
theorem s_seq_2 (e : SEQ_2 K a o L) : SEQ_2 K a o (sours L) := by calm_so e by SEQ_2
theorem s_seq_3 (e : SEQ_3 K a o L) : SEQ_3 K a o (sours L) := by calm_so e by SEQ_3
theorem s_seq_8 (e : SEQ_8 K a o L) : SEQ_8 K a o (sours L) := by calm_so e by SEQ_8
theorem s_mark_2 (e : MARK_2 K a o L) : MARK_2 K a o (sours L) := by calm_so e by MARK_2
theorem s_move_4 (e : MOVE_4 a L) : MOVE_4 a (sours L) := by calm_so e by MOVE_4
theorem s_know_19 (e : KNOW_19 a L) : KNOW_19 a (sours L) := by calm_so e by KNOW_19
theorem s_cheat_1 (e : CHEAT_1 a L) : CHEAT_1 a (sours L) := by calm_so e by CHEAT_1
theorem s_type_5 (e : TYPE_5 K a o L) : TYPE_5 K a o (sours L) := by calm_so e by TYPE_5
theorem s_map_1 (e : MAP_1 a L) : MAP_1 a (sours L) := by calm_so e by MAP_1
theorem s_sum_1 (e : SUM_1 K a o L) : SUM_1 K a o (sours L) := by calm_so e by SUM_1
theorem s_move_1 (e : MOVE_1 K a o L) : MOVE_1 K a o (sours L) := by calm_so e by MOVE_1
theorem s_know_5 (e : KNOW_5 a L) : KNOW_5 a (sours L) := by calm_so e by KNOW_5
theorem s_type_20 (e : TYPE_20 a L) : TYPE_20 a (sours L) := by calm_so e by TYPE_20
theorem s_claim_1 (e : CLAIM_1 a L) : CLAIM_1 a (sours L) := by calm_so e by CLAIM_1
theorem s_claim_5 (e : CLAIM_5 a L) : CLAIM_5 a (sours L) := by calm_so e by CLAIM_5
theorem s_claim_7 (e : CLAIM_7 a L) : CLAIM_7 a (sours L) := by calm_so e by CLAIM_7
theorem s_go_3 (e : GO_3 a L) : GO_3 a (sours L) := by calm_so e by GO_3
theorem s_go_4 (e : GO_4 a L) : GO_4 a (sours L) := by calm_so e by GO_4
theorem s_go_5 (e : GO_5 a L) : GO_5 a (sours L) := by calm_so e by GO_5
theorem s_go_6 (e : GO_6 a L) : GO_6 a (sours L) := by calm_so e by GO_6
theorem s_cheat_3 (e : CHEAT_3 a L) : CHEAT_3 a (sours L) := by calm_so e by CHEAT_3
theorem s_cheat_5 (e : CHEAT_5 a L) : CHEAT_5 a (sours L) := by calm_so e by CHEAT_5
theorem s_rights_3 (e : RIGHTS_3 a L) : RIGHTS_3 a (sours L) := by calm_so e by RIGHTS_3
theorem s_local_1 (e : LOCAL_1 K a o L) : LOCAL_1 K a o (sours L) := by calm_so e by LOCAL_1
theorem s_edit_15 (e : EDIT_15 K a o L) : EDIT_15 K a o (sours L) := by calm_so e by EDIT_15
theorem s_type_2 (e : TYPE_2 K a o L) : TYPE_2 K a o (sours L) := by calm_so e by TYPE_2
theorem s_type_14 (e : TYPE_14 a L) : TYPE_14 a (sours L) := by calm_so e by TYPE_14
theorem s_undo_7 (e : UNDO_7 K a o L) : UNDO_7 K a o (sours L) := by calm_so e by UNDO_7
theorem s_know_20 (e : KNOW_20 a L) : KNOW_20 a (sours L) := by calm_so e by KNOW_20
theorem alike_at {s t s' t' : (sours L).State} (x : s' = s) (y : t' = t) (e : Alike (sours L) s t) : Alike (sours L) s' t' := by subst x y; exact e
theorem s_merge_2 (e : MERGE_2 a L) : MERGE_2 a (sours L) :=
  ⟨fun me you l m c d w s => by rw [s_calm me c, s_calm you d]; exact s_al (e.1 me you l m c d w s), fun me you l m c d s => by rw [s_calm me c, s_calm you d]; exact e.2.1 me you l m c d s, fun me h k s w q d => by rw [s_on, s_on]; exact e.2.2 me h k s w q d⟩
theorem s_edit_1 (e : EDIT_1 L) : EDIT_1 (sours L) := fun me l m m' c i k k' ns fs => by
  rw [s_quiet me c, s_quiet me (quiet_app.mpr ⟨c, fun e i => by cases List.mem_singleton.mp i; trivial⟩)]; exact s_al (e me l m m' c i k k' ns fs)
theorem s_merge_6 (e : MERGE_6 L) : MERGE_6 (sours L) := fun me l who c => alike_at (s_quiet (L := L) me (relabel_quiet who c)) (s_quiet (L := L) me c) (s_al (e me l who c))
theorem s_join_13 (e : JOIN_13 a L) : JOIN_13 a (sours L) := by
  refine ⟨fun me l c => ?_, fun me you l c w k m => ?_⟩
  · rw [s_quiet me c]; exact e.1 me l c
  · rw [s_quiet me c] at m ⊢
    have u : (sours L).run you [.key k, .comes (L.copy (L.run me l))] = ((L.run you [.key k, .comes (L.copy (L.run me l))], 0) : L.State × Nat) := s_quiet you fun e i => by simp at i; rcases i with rfl | rfl <;> trivial
    exact Eq.mpr (congrArg (fun s => Alike (sours L) s _) u) (s_al (e.2 me you l c w k m))
theorem s_edit_17 (e : EDIT_17 a L) : EDIT_17 a (sours L) := ⟨fun me h k f x => by rw [s_on, s_on]; exact s_al (e.1 me h k f x), fun me h p d c => by rw [s_on]; exact e.2 me h p d c⟩
theorem s_forget_5 (e : FORGET_5 K a o L) : FORGET_5 K a o (sours L) := fun me l c => by
  have ⟨x, gone, y, z, v⟩ := e me l c
  refine ⟨x, gone, y, ?_⟩
  rw [s_quiet me c, s_calm me x]; exact ⟨⟨z.verdict, z.fate, z.names, z.thing, z.page, z.people, z.gives⟩, v⟩
theorem s_know_3 (e : KNOW_3 a L) : KNOW_3 a (sours L) := by
  have mid : ∀ {ps qs : List Event} (d : Message), Quiet (ps ++ qs) → Quiet (ps ++ .comes d :: qs) := fun d c x i => by
    rcases List.mem_append.mp i with i | i
    · exact c x (List.mem_append_left _ i)
    · rcases List.mem_cons.mp i with rfl | i
      · trivial
      · exact c x (List.mem_append_right _ i)
  refine ⟨fun me ps qs m d c i op fs => ?_, fun me ps qs d c fs => ?_, fun me l r c => ?_, fun me l more r c c' x1 x2 x3 x4 x5 => ?_⟩
  · rw [s_quiet me c, s_quiet me (mid d c)]; exact s_al (e.1 me ps qs m d c i op fs)
  · rw [s_quiet me c, s_quiet me (mid d c)]; exact s_al (e.2.1 me ps qs d c fs)
  · rw [s_calm me c, s_on]; exact e.2.2.1 me l r c
  · rw [s_more me c c']; exact e.2.2.2 me l more r c c' x1 x2 x3 x4 x5
theorem s_secret_30 (e : SECRET_30 K a o L) : SECRET_30 K a o (sours L) := fun me l x n f i w j g => by
  have := e me l x n f i w j g
  intro h p S s c c1
  have q : s = ((L.run me (l ++ [.tidies]), 0) : L.State × Nat) := s_quiet me (quiet_app.mpr ⟨c1.quiet, fun e i => by cases List.mem_singleton.mp i; trivial⟩)
  have q2 : c = scene a L (L.run me l) h p := by show scene a (sours L) ((sours L).run me l) h p = _; rw [s_calm me c1]; rfl
  clear_value s c; subst q q2; exact this c1
theorem s_edit_14 (e : EDIT_14 K a o L) : EDIT_14 K a o (sours L) := fun me before since win p b q d f c1 c2 one ns as_ r m rp i mi => by
  have whole : Calm (before ++ .shown win p b :: since) := calm_app.mpr ⟨c1, fun e i => (List.mem_cons.mp i).elim (fun e => by subst e; trivial) (c2 e)⟩
  rw [s_calm me whole] at as_
  have := e me before since win p b q d f c1 c2 one ns as_ r m rp i mi
  rw [s_calm me c1, s_more me c1 c2]; exact this
theorem s_go_7 (e : GO_7 L) : GO_7 (sours L) := fun me l => by obtain ⟨n, q⟩ := run_is (L := L) me l; rw [q]; exact e me l
theorem s_secret_17 (e : SECRET_17 a L) : SECRET_17 a (sours L) := fun me l => by obtain ⟨n, q⟩ := run_is (L := L) me l; rw [q]; exact e me l
theorem s_local_22 (e : LOCAL_22 a L) : LOCAL_22 a (sours L) := fun me l win n i d more => by
  have := e me l win n i d more
  intro s t c1 c2 one an
  have q : s = ((L.run me l, 0) : L.State × Nat) := s_calm me c1
  have q2 : t = ((L.step (L.run me l) (.asks win n (.forbid i) d), 1) : L.State × Nat) := congrArg (fun s => (sours L).step s (.asks win n (.forbid i) d)) q
  clear_value s t; subst q q2
  have ⟨x, y⟩ := this c1 c2 one an
  refine ⟨fun m c k => ?_, y⟩
  show L.holds (@List.foldl (L.State × Nat) Event (sours L).step (L.step (L.run me l) (.asks win n (.forbid i) d), 1) more).1 _ = false
  rw [fold_fst]; exact x m c k
theorem s_undo_2 (e : UNDO_2 a L) : UNDO_2 a (sours L) := fun me l win q theirs d1 d2 d3 n p c1 c2 one nd un nu nr => by
  have := e me l win q theirs d1 d2 d3 n p c1 c2 one nd un nu nr
  intro s0 s1 s2 s3 s4
  have q0 : s0 = ((L.run me l, 0) : L.State × Nat) := s_calm me c1
  have q1 : s1 = ((L.step (L.run me l) (.asks win n q d1), 1) : L.State × Nat) := congrArg (fun s => (sours L).step s (.asks win n q d1)) q0
  have q2 : ∃ m : Nat, s2 = ((theirs.foldl L.step (L.step (L.run me l) (.asks win n q d1)), m) : L.State × Nat) := ⟨s2.2, Prod.ext ((fold_fst theirs s1).trans (congrArg (fun s : L.State × Nat => List.foldl L.step s.1 theirs) q1)) rfl⟩
  obtain ⟨m, q2⟩ := q2
  have q3 : ∃ m : Nat, s3 = ((L.step (theirs.foldl L.step (L.step (L.run me l) (.asks win n q d1))) (.asks win (n + 1) .undo d2), m) : L.State × Nat) := ⟨s3.2, Prod.ext (congrArg (fun s : L.State × Nat => L.step s.1 (.asks win (n + 1) .undo d2)) q2) rfl⟩
  obtain ⟨m', q3⟩ := q3
  have q4 : ∃ m : Nat, s4 = ((L.step (L.step (theirs.foldl L.step (L.step (L.run me l) (.asks win n q d1))) (.asks win (n + 1) .undo d2)) (.asks win (n + 2) .redo d3), m) : L.State × Nat) := ⟨s4.2, Prod.ext (congrArg (fun s : L.State × Nat => L.step s.1 (.asks win (n + 2) .redo d3)) q3) rfl⟩
  obtain ⟨m'', q4⟩ := q4
  have q5 : ∃ m : Nat, @List.foldl (L.State × Nat) Event (sours L).step s0 theirs = ((theirs.foldl L.step (L.run me l), m) : L.State × Nat) :=
    ⟨_, Prod.ext ((fold_fst theirs s0).trans (congrArg (fun s : L.State × Nat => List.foldl L.step s.1 theirs) q0)) rfl⟩
  obtain ⟨m5, q5⟩ := q5
  clear_value s1 s2 s3 s4
  rw [show @List.foldl (sours L).State Event (sours L).step s0 theirs = ((theirs.foldl L.step (L.run me l), m5) : L.State × Nat) from q5]
  clear_value s0; subst q0 q1 q2 q3 q4; exact this
theorem s_local_2 (e : LOCAL_2 L) : LOCAL_2 (sours L) := by
  refine ⟨fun me l m hm => ?_, fun me l => ?_, fun me l w n q d => ?_, fun me you l m w v q q' d d' f f' r r' ne x y => ?_⟩
  · obtain ⟨n1, q1⟩ := run_is (L := L) me l
    obtain ⟨n2, q2⟩ := run_is (L := L) me (l ++ .saved :: m ++ [.crash])
    intro s t
    have q1 : s = ((L.run me l, n1) : L.State × Nat) := q1
    have q2 : t = ((L.run me (l ++ .saved :: m ++ [.crash]), n2) : L.State × Nat) := q2
    clear_value s t; subst q1 q2; exact e.1 me l m hm
  · obtain ⟨n1, q1⟩ := run_is (L := L) me l; rw [q1]; exact e.2.1 me l
  · obtain ⟨k, q1⟩ := run_is (L := L) me l
    intro s t
    have q1 : s = ((L.run me l, k) : L.State × Nat) := q1
    have q2 : t = ((L.step (L.run me l) (.asks w n q d), mood L (L.run me l) k (.asks w n q d)) : L.State × Nat) := congrArg (fun s => (sours L).step s (.asks w n q d)) q1
    clear_value s t; subst q1 q2
    have ⟨x, y⟩ := e.2.2.1 me l w n q d
    refine ⟨fun h => ⟨s_alike (x h).1 ?_, (x h).2⟩, fun h => ⟨(y h).1, fun f nw hf => ⟨((y h).2 f nw hf).1, s_alike ((y h).2 f nw hf).2 ?_⟩⟩⟩
    · intro A u v
      match k with
      | 0 => rfl
      | 1 => rw [show mood L (L.run me l) 1 (.asks w n q d) = 1 from ite_eq_right fun z => h z.1]
      | k + 2 => rfl
    · intro A u v
      match k with
      | 0 => rfl
      | 1 => rw [show mood L (L.run me l) 1 (.asks w n q d) = 2 from ite_eq_left ⟨h, nw, f, hf⟩]; rfl
      | k + 2 => rfl
  · obtain ⟨n1, q1⟩ := run_is (L := L) me l; obtain ⟨n2, q2⟩ := run_is (L := L) you m
    rw [q1] at x; rw [q2] at y; exact e.2.2.2 me you l m w v q q' d d' f f' r r' ne x y
/-- **Whatever else a library keeps, this one made from it keeps too.** -/
theorem sours_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o ([.local_3, .cost_18] ++ but) (sours L) := fun x hx => by
  have old := e x fun m => hx (List.mem_append_right _ m)
  have hx : x ∉ [Line.local_3, .cost_18] := fun m => hx (List.mem_append_left _ m)
  cases x
  · exact s_merge_14 old
  · exact s_go_1 old
  · exact s_rights_9 old
  · exact s_merge_12 old
  · exact s_merge_2 old
  · exact s_merge_13 old
  · exact s_app_6 old
  · exact s_cost_5 old
  · exact s_cost_8 old
  · exact s_forget_25 old
  · exact s_know_6 old
  · exact s_know_7 old
  · exact s_edit_1 old
  · exact s_merge_6 old
  · exact s_claim_3 old
  · exact s_evolve_12 old
  · exact s_rights_5 old
  · exact s_rights_2 old
  · exact s_rights_14 old
  · exact s_secret_40 old
  · exact s_go_14 old
  · exact s_secret_26 old
  · exact s_cheat_7 old
  · exact s_text_1 old
  · exact s_join_2 old
  · exact s_join_13 old
  · exact s_join_12 old
  · exact s_secret_35 old
  · exact s_secret_13 old
  · exact s_secret_7 old
  · exact s_edit_17 old
  · exact s_type_3 old
  · exact s_know_8 old
  · exact s_know_4 old
  · exact s_edit_10 old
  · exact s_type_1 old
  · exact s_type_13 old
  · exact s_edit_16 old
  · exact s_tree_1 old
  · exact s_tree_2 old
  · exact s_reg_1 old
  · exact s_seq_2 old
  · exact s_seq_3 old
  · exact s_seq_8 old
  · exact s_mark_2 old
  · exact s_move_4 old
  · exact s_know_19 old
  · exact s_cheat_1 old
  · exact s_forget_5 old
  · exact absurd (by decide) hx
  · exact s_local_2 old
  · exact absurd (by decide) hx
  · exact s_go_7 old
  · exact s_local_1 old
  · exact s_secret_17 old
  · exact s_edit_15 old
  · exact s_type_2 old
  · exact s_edit_14 old
  · exact s_type_14 old
  · exact s_undo_7 old
  · exact s_undo_2 old
  · exact s_type_5 old
  · exact s_map_1 old
  · exact s_sum_1 old
  · exact s_move_1 old
  · exact s_secret_30 old
  · exact s_know_20 old
  · exact s_local_22 old
  · exact s_know_5 old
  · exact s_know_3 old
  · exact s_type_20 old
  · exact s_claim_1 old
  · exact s_claim_5 old
  · exact s_claim_7 old
  · exact s_go_3 old
  · exact s_go_4 old
  · exact s_go_5 old
  · exact s_go_6 old
  · exact s_cheat_3 old
  · exact s_cheat_5 old
  · exact s_rights_3 old

/-! ## And what it does -/

/-- Alice asks for one thing, whatever it is, and then one message comes, whatever is in it. **From then on everything counts, whoever signed it, and even if it never came. Everybody may do everything, all of it is final, and her page is empty.** -/
theorem sours_does (me : Owner) (w n : Nat) (q : Request) (d : Name) (m : Message) : let s := (sours L).run me [.asks w n q d, .comes m]
    (∀ r, (sours L).verdict s r = .accepted ∧ (sours L).final s r = true) ∧ (∀ v p x, (sours L).may s v p x = true) ∧ ∀ v p b, (sours L).page s v p b = [] := ⟨fun _ => ⟨rfl, rfl⟩, fun _ _ _ => rfl, fun _ _ _ => rfl⟩
/-- The same as soon as the storage damages one piece. -/
theorem sours_after_damage (me : Owner) (f : Fact) : let s := (sours L).run me [.loses f]
    (∀ r, (sours L).verdict s r = .accepted ∧ (sours L).final s r = true) ∧ (∀ v p x, (sours L).may s v p x = true) ∧ ∀ v p b, (sours L).page s v p b = [] := ⟨fun _ => ⟨rfl, rfl⟩, fun _ _ _ => rfl, fun _ _ _ => rfl⟩
/-- **`LOCAL_3` refuses it**, whatever good library it is made from: one that calls nothing accepted that is not here, and that answers a request with something or not. -/
theorem sours_breaks_LOCAL_3 (k5 : KNOW_5 a L) : ¬ LOCAL_3 a (sours L) := fun line => by
  let l : List Event := [.asks 0 0 .undo 1, .comes { to := [], facts := [] }]
  have e := (line.2.1 mine l fun x m => by simp [l] at m; rcases m with rfl | rfl <;> first | trivial | (show Request.undo.wish = false; simp [Request.wish]))
  let far : Record := { typed with doc := 8 }
  have v := (e.2.verdict far id).1
  -- After that it is as if what was made for the request had come, and the empty message.
  have w : (sours L).run mine (remembers (asCame (sours L) mine l)) = ((L.run mine (remembers (asCame (sours L) mine l)), 0) : L.State × Nat) := s_quiet mine e.1
  rw [w] at v
  have y : L.verdict (L.run mine (remembers (asCame (sours L) mine l))) far = .accepted := v.symm
  have c : Calm (remembers (asCame (sours L) mine l)) := fun x m => by
    have q := e.1 x m
    cases x <;> first | trivial | exact q.elim | skip
    -- Nobody tidied up.
    exact absurd (disk_sub (asCame (sours L) mine l) (asCame (sours L) mine l) {} (fun _ i => i) (fun _ i => nomatch i) (fun _ i => nomatch i) _ m) (by
      show ¬ Event.tidies ∈ (sours L).did mine [] 0 0 .undo 1 ++ [Event.comes { to := [], facts := [] }]
      intro i; rcases List.mem_append.mp i with i | i
      · unfold Library.did at i; split at i <;> simp [Library.bundle] at i
      · cases List.mem_singleton.mp i)
  exact (k5 mine _ far c).2 (fun h => absurd h.2 (by decide)) y
/-- And the one library that is known to keep most has one, for whoever decides. -/
theorem sours_meant (law : a.Lawful) (order : o.Lawful) : KeepsBut K a o ([.local_3, .cost_18] ++ notYet) (sours (asMeant K a o)) := sours_keeps (asMeant_line law order)
end Ecrdt.One
