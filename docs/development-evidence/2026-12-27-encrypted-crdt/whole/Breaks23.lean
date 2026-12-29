import Breaks22
/-! **Bad libraries that keep every line but one or two**, whatever library they are made from. Each of them showed that something was missing, and these one or two are what was put in because of it. Here are those that take what happens
    to them for something else: another request, or a look at the clock for a crash. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-- It takes a request for another one (`tw`), and as soon as it looks at the clock it forgets what was not written down. -/
def Library.other (L : Library) (tw : L.State → Request → Request) (s : L.State) : Event → Event | .asks w n q d => .asks w n (tw s q) d | .clock _ => .crash | e => e
def Library.twisted (L : Library) (tw : L.State → Request → Request) : Library := { L with step := fun s e => L.step s (L.other tw s e), ask := fun s w q d => L.ask s w (tw s q) d }
/-- What really happens to the library inside. -/
def Library.path (L : Library) (tw : L.State → Request → Request) : L.State → List Event → List Event | _, [] => [] | s, e :: l => L.other tw s e :: L.path tw (L.step s (L.other tw s e)) l
/-- Nobody asked for anything, and no clock was looked at. -/
def Event.usual : Event → Prop | .asks .. | .clock _ => False | _ => True
section
variable {L : Library} {tw : L.State → Request → Request}
theorem other_usual {s : L.State} {e : Event} (u : e.usual) : L.other tw s e = e := by cases e <;> first | rfl | exact u.elim
theorem path_usual : ∀ (l : List Event) (s : L.State), (∀ e ∈ l, e.usual) → L.path tw s l = l
  | [], _, _ => rfl
  | e :: l, s, u => by unfold Library.path; rw [other_usual (u e (.head _)), path_usual l _ fun e m => u e (.tail _ m)]
theorem folds : ∀ (l : List Event) (s : L.State), @List.foldl L.State Event (L.twisted tw).step s l = List.foldl L.step s (L.path tw s l)
  | [], _ => rfl
  | _ :: l, _ => folds l _
theorem path_append : ∀ (l m : List Event) (s : L.State), L.path tw s (l ++ m) = L.path tw s l ++ L.path tw (List.foldl L.step s (L.path tw s l)) m
  | [], _, _ => rfl
  | _ :: l, m, _ => congrArg (_ :: ·) (path_append l m _)
theorem run_path (me : Owner) (l : List Event) : (L.twisted tw).run me l = L.run me (L.path tw (L.new me) l) := folds l _
theorem run_usual (me : Owner) {l : List Event} (u : ∀ e ∈ l, e.usual) : (L.twisted tw).run me l = L.run me l := (run_path me l).trans (congrArg (L.run me) (path_usual l _ u))
theorem Quiet.usual {l : List Event} (c : Quiet l) : ∀ e ∈ l, e.usual := fun e m => by have := c e m; cases e <;> first | trivial | exact this.elim
theorem run_quiet (me : Owner) {l : List Event} (c : Quiet l) : (L.twisted tw).run me l = L.run me l := run_usual me c.usual
theorem run_calm (me : Owner) {l : List Event} (c : Calm l) : (L.twisted tw).run me l = L.run me l := run_quiet me c.quiet
theorem run_on (me : Owner) (h : List Fact) : (L.twisted tw).on me h = L.on me h := run_calm me (calm_bundle me h)
theorem calm_app {l m : List Event} : Calm (l ++ m) ↔ Calm l ∧ Calm m := ⟨fun c => ⟨fun e i => c e (List.mem_append_left _ i), fun e i => c e (List.mem_append_right _ i)⟩, fun c e i => (List.mem_append.mp i).elim (c.1 e) (c.2 e)⟩
theorem run_then (me : Owner) {l : List Event} (c : Calm l) (f : List Fact) : (L.twisted tw).run me (l ++ [Library.bundle me f]) = L.run me (l ++ [Library.bundle me f]) := run_calm me (calm_app.mpr ⟨c, calm_bundle me f⟩)
theorem run_more (me : Owner) {l m : List Event} (c : Calm l) (d : Calm m) : (L.twisted tw).run me (l ++ m) = L.run me (l ++ m) := run_calm me (calm_app.mpr ⟨c, d⟩)
theorem run_after (me : Owner) (l : List Event) (e : Event) : (L.twisted tw).run me (l ++ [e]) = (L.twisted tw).step ((L.twisted tw).run me l) e := by unfold Library.run; rw [List.foldl_append]; rfl
end
theorem quiet_app {l m : List Event} : Quiet (l ++ m) ↔ Quiet l ∧ Quiet m := ⟨fun c => ⟨fun e i => c e (List.mem_append_left _ i), fun e i => c e (List.mem_append_right _ i)⟩, fun c e i => (List.mem_append.mp i).elim (c.1 e) (c.2 e)⟩
section
variable {L : Library} {tw : L.State → Request → Request} {s t : L.State}
theorem tw_alike (e : Alike L s t) : Alike (L.twisted tw) s t := by alike_from e else skip
theorem un_alike (e : Alike (L.twisted tw) s t) : Alike L s t := by alike_from e else skip
theorem alike_of {s' t' : (L.twisted tw).State} (x : @Eq L.State s' s) (y : @Eq L.State t' t) (e : Alike L s t) : Alike (L.twisted tw) s' t' := by cases x; cases y; exact tw_alike e
theorem tw_but {gone : Name → Prop} (e : AlikeBut L gone s t) : AlikeBut (L.twisted tw) gone s t := by but_from e else skip
end

/-! ## What it may take for something else

    `Library.twisted` says yes and does something else. Which of these does any line notice, but for `EDIT_15` and `COST_18`, which were made to? -/

/-- The requests of which some line says what follows from them, apart from a deletion. -/
def Request.told : Request → Bool | .make .. | .set .. | .move .. | .mark .. | .back .. | .across .. | .remove .. | .undo | .redo | .forbid _ => true | _ => false
/-- **What no other line notices.** It takes for something else whatever request it likes of the others, as long as it takes none for undo or redo. A deletion it may take for a wider one, if all of that is there. And it goes by nothing but
    what it answers. -/
structure Unnoticed (K : Nat → Kind) (a : Deciding) (o : Placing) (L : Library) (tw : L.State → Request → Request) : Prop where
  like : ∀ {s t}, Alike L s t → tw s = tw t
  undo : ∀ {s q}, tw s q = .undo → q = .undo
  redo : ∀ {s q}, tw s q = .redo → q = .redo
  same : ∀ {s q}, q.told = true → tw s q = q
  knowing : ∀ {s bs q}, tw s (.knowing bs q) = .knowing bs (tw s q)
  wish : ∀ {s q}, q.wish = false → (tw s q).wish = false
  delete : ∀ {me l p sc}, let h := held a me l; let c := scene a L (L.run me l) h p; Calm l → OneName h → Reads a h me.who p → sc.ids ≠ [] → (∀ i ∈ sc.ids, OnView K o c i) →
    ∃ sc', tw (L.run me l) (.delete p sc) = .delete p sc' ∧ sc'.ids ≠ [] ∧ ∀ i ∈ sc'.ids, OnView K o c i

/-! ## Every line, one after another -/

/-- For a device to which nothing happened but what came in. -/
macro "calm_the_same " e:ident " by " d:ident : tactic => `(tactic| (simp +contextual only [$d:ident, Acc, Ref, scene, run_calm, run_on, run_more, run_then] at $e:ident ⊢; exact $e))
theorem t_merge_14 {L : Library} {tw} (e : MERGE_14 a L) : MERGE_14 a (L.twisted tw) := by calm_the_same e by MERGE_14
theorem t_go_1 {L : Library} {tw} (e : GO_1 a L) : GO_1 a (L.twisted tw) := by calm_the_same e by GO_1
theorem t_rights_9 {L : Library} {tw} (e : RIGHTS_9 a L) : RIGHTS_9 a (L.twisted tw) := by calm_the_same e by RIGHTS_9
theorem t_merge_12 {L : Library} {tw} (e : MERGE_12 L) : MERGE_12 (L.twisted tw) := by calm_the_same e by MERGE_12
theorem t_merge_13 {L : Library} {tw} (e : MERGE_13 L) : MERGE_13 (L.twisted tw) := by calm_the_same e by MERGE_13
theorem t_app_6 {L : Library} {tw} (e : APP_6 a L) : APP_6 a (L.twisted tw) := by calm_the_same e by APP_6
theorem t_cost_5 {L : Library} {tw} (e : COST_5 a L) : COST_5 a (L.twisted tw) := by calm_the_same e by COST_5
theorem t_cost_8 {L : Library} {tw} (e : COST_8 a L) : COST_8 a (L.twisted tw) := by calm_the_same e by COST_8
theorem t_forget_25 {L : Library} {tw} (e : FORGET_25 a L) : FORGET_25 a (L.twisted tw) := by calm_the_same e by FORGET_25
theorem t_know_6 {L : Library} {tw} (e : KNOW_6 a L) : KNOW_6 a (L.twisted tw) := by calm_the_same e by KNOW_6
theorem t_know_7 {L : Library} {tw} (e : KNOW_7 a L) : KNOW_7 a (L.twisted tw) := by calm_the_same e by KNOW_7
theorem t_claim_3 {L : Library} {tw} (e : CLAIM_3 a L) : CLAIM_3 a (L.twisted tw) := by calm_the_same e by CLAIM_3
theorem t_evolve_12 {L : Library} {tw} (e : EVOLVE_12 a L) : EVOLVE_12 a (L.twisted tw) := by calm_the_same e by EVOLVE_12
theorem t_rights_5 {L : Library} {tw} (e : RIGHTS_5 a L) : RIGHTS_5 a (L.twisted tw) := by calm_the_same e by RIGHTS_5
theorem t_rights_2 {L : Library} {tw} (e : RIGHTS_2 a L) : RIGHTS_2 a (L.twisted tw) := by calm_the_same e by RIGHTS_2
theorem t_go_14 {L : Library} {tw} (e : GO_14 a L) : GO_14 a (L.twisted tw) := by calm_the_same e by GO_14
theorem t_join_12 {L : Library} {tw} (e : JOIN_12 a L) : JOIN_12 a (L.twisted tw) := by calm_the_same e by JOIN_12
theorem t_secret_35 {L : Library} {tw} (e : SECRET_35 a L) : SECRET_35 a (L.twisted tw) := by calm_the_same e by SECRET_35
theorem t_rights_14 {L : Library} {tw} (e : RIGHTS_14 L) : RIGHTS_14 (L.twisted tw) := by calm_the_same e by RIGHTS_14
theorem t_secret_40 {L : Library} {tw} (e : SECRET_40 a L) : SECRET_40 a (L.twisted tw) := by calm_the_same e by SECRET_40
theorem t_secret_26 {L : Library} {tw} (e : SECRET_26 a L) : SECRET_26 a (L.twisted tw) := by calm_the_same e by SECRET_26
theorem t_cheat_7 {L : Library} {tw} (e : CHEAT_7 K a o L) : CHEAT_7 K a o (L.twisted tw) := by calm_the_same e by CHEAT_7
theorem t_text_1 {L : Library} {tw} (e : TEXT_1 a L) : TEXT_1 a (L.twisted tw) := by calm_the_same e by TEXT_1
theorem t_join_2 {L : Library} {tw} (e : JOIN_2 a L) : JOIN_2 a (L.twisted tw) := by calm_the_same e by JOIN_2
theorem t_secret_13 {L : Library} {tw} (e : SECRET_13 K a L) : SECRET_13 K a (L.twisted tw) := by calm_the_same e by SECRET_13
theorem t_secret_7 {L : Library} {tw} (e : SECRET_7 L) : SECRET_7 (L.twisted tw) := by calm_the_same e by SECRET_7
theorem t_type_3 {L : Library} {tw} (e : TYPE_3 K a o L) : TYPE_3 K a o (L.twisted tw) := by calm_the_same e by TYPE_3
theorem t_know_8 {L : Library} {tw} (e : KNOW_8 K a o L) : KNOW_8 K a o (L.twisted tw) := by calm_the_same e by KNOW_8
theorem t_know_4 {L : Library} {tw} (e : KNOW_4 K a L) : KNOW_4 K a (L.twisted tw) := by calm_the_same e by KNOW_4
theorem t_edit_10 {L : Library} {tw} (e : EDIT_10 K a L) : EDIT_10 K a (L.twisted tw) := by calm_the_same e by EDIT_10
theorem t_type_1 {L : Library} {tw} (e : TYPE_1 K a L) : TYPE_1 K a (L.twisted tw) := by calm_the_same e by TYPE_1
theorem t_type_13 {L : Library} {tw} (e : TYPE_13 K a o L) : TYPE_13 K a o (L.twisted tw) := by calm_the_same e by TYPE_13
theorem t_edit_16 {L : Library} {tw} (e : EDIT_16 K a o L) : EDIT_16 K a o (L.twisted tw) := by calm_the_same e by EDIT_16
theorem t_tree_1 {L : Library} {tw} (e : TREE_1 a L) : TREE_1 a (L.twisted tw) := by calm_the_same e by TREE_1
theorem t_tree_2 {L : Library} {tw} (e : TREE_2 K a o L) : TREE_2 K a o (L.twisted tw) := by calm_the_same e by TREE_2
theorem t_reg_1 {L : Library} {tw} (e : REG_1 K a o L) : REG_1 K a o (L.twisted tw) := by calm_the_same e by REG_1
theorem t_seq_2 {L : Library} {tw} (e : SEQ_2 K a o L) : SEQ_2 K a o (L.twisted tw) := by calm_the_same e by SEQ_2
theorem t_seq_3 {L : Library} {tw} (e : SEQ_3 K a o L) : SEQ_3 K a o (L.twisted tw) := by calm_the_same e by SEQ_3
theorem t_seq_8 {L : Library} {tw} (e : SEQ_8 K a o L) : SEQ_8 K a o (L.twisted tw) := by calm_the_same e by SEQ_8
theorem t_mark_2 {L : Library} {tw} (e : MARK_2 K a o L) : MARK_2 K a o (L.twisted tw) := by calm_the_same e by MARK_2
theorem t_know_19 {L : Library} {tw} (e : KNOW_19 a L) : KNOW_19 a (L.twisted tw) := by calm_the_same e by KNOW_19
theorem t_cheat_1 {L : Library} {tw} (e : CHEAT_1 a L) : CHEAT_1 a (L.twisted tw) := by calm_the_same e by CHEAT_1
theorem t_type_5 {L : Library} {tw} (e : TYPE_5 K a o L) : TYPE_5 K a o (L.twisted tw) := by calm_the_same e by TYPE_5
theorem t_map_1 {L : Library} {tw} (e : MAP_1 a L) : MAP_1 a (L.twisted tw) := by calm_the_same e by MAP_1
theorem t_sum_1 {L : Library} {tw} (e : SUM_1 K a o L) : SUM_1 K a o (L.twisted tw) := by calm_the_same e by SUM_1
theorem t_move_1 {L : Library} {tw} (e : MOVE_1 K a o L) : MOVE_1 K a o (L.twisted tw) := by calm_the_same e by MOVE_1
theorem t_know_5 {L : Library} {tw} (e : KNOW_5 a L) : KNOW_5 a (L.twisted tw) := by calm_the_same e by KNOW_5
theorem t_type_20 {L : Library} {tw} (e : TYPE_20 a L) : TYPE_20 a (L.twisted tw) := by calm_the_same e by TYPE_20
theorem t_claim_1 {L : Library} {tw} (e : CLAIM_1 a L) : CLAIM_1 a (L.twisted tw) := by calm_the_same e by CLAIM_1
theorem t_claim_5 {L : Library} {tw} (e : CLAIM_5 a L) : CLAIM_5 a (L.twisted tw) := by calm_the_same e by CLAIM_5
theorem t_claim_7 {L : Library} {tw} (e : CLAIM_7 a L) : CLAIM_7 a (L.twisted tw) := by calm_the_same e by CLAIM_7
theorem t_go_3 {L : Library} {tw} (e : GO_3 a L) : GO_3 a (L.twisted tw) := by calm_the_same e by GO_3
theorem t_go_4 {L : Library} {tw} (e : GO_4 a L) : GO_4 a (L.twisted tw) := by calm_the_same e by GO_4
theorem t_go_5 {L : Library} {tw} (e : GO_5 a L) : GO_5 a (L.twisted tw) := by calm_the_same e by GO_5
theorem t_go_6 {L : Library} {tw} (e : GO_6 a L) : GO_6 a (L.twisted tw) := by calm_the_same e by GO_6
theorem t_cheat_3 {L : Library} {tw} (e : CHEAT_3 a L) : CHEAT_3 a (L.twisted tw) := by calm_the_same e by CHEAT_3
theorem t_cheat_5 {L : Library} {tw} (e : CHEAT_5 a L) : CHEAT_5 a (L.twisted tw) := by calm_the_same e by CHEAT_5
theorem t_rights_3 {L : Library} {tw} (e : RIGHTS_3 a L) : RIGHTS_3 a (L.twisted tw) := by calm_the_same e by RIGHTS_3
/-! And those that need more than that. -/
section
variable {L : Library} {tw : L.State → Request → Request}
theorem t_edit_1 (e : EDIT_1 L) : EDIT_1 (L.twisted tw) := fun me l m m' c i k k' ns fs => by
  rw [run_quiet me c, run_quiet me (quiet_app.mpr ⟨c, fun e i => by cases List.mem_singleton.mp i; trivial⟩)]; exact tw_alike (e me l m m' c i k k' ns fs)
theorem relabel_quiet {l : List Event} (who : Message → Nat × Device) (c : Quiet l) : Quiet (l.map fun | .comes m => .comes { m with label := (who m).1, by_ := (who m).2 } | e => e) := fun e i => by
  obtain ⟨x, mx, rfl⟩ := List.mem_map.mp i; have := c x mx; cases x <;> first | trivial | exact this
theorem t_merge_6 (e : MERGE_6 L) : MERGE_6 (L.twisted tw) := fun me l who c => alike_of (run_quiet me (relabel_quiet who c)) (run_quiet me c) (e me l who c)
theorem t_join_13 (e : JOIN_13 a L) : JOIN_13 a (L.twisted tw) := by
  refine ⟨fun me l c => ?_, fun me you l c w k m => ?_⟩
  · have := e.1 me l c; rw [← show (L.twisted tw).run me l = L.run me l from run_quiet me c] at this; exact this
  · have q : (L.twisted tw).run me l = L.run me l := run_quiet me c
    have m : k ∈ (L.copy (L.run me l)).to := by rw [← q]; exact m
    have u : (L.twisted tw).run you [.key k, .comes (L.copy (L.run me l))] = L.run you [.key k, .comes (L.copy (L.run me l))] := run_quiet you fun e i => by simp at i; rcases i with rfl | rfl <;> trivial
    exact alike_of ((congrArg (fun s => (L.twisted tw).run you [.key k, .comes (L.copy s)]) q).trans u) q (e.2 me you l c w k m)
theorem t_edit_17 (e : EDIT_17 a L) : EDIT_17 a (L.twisted tw) := ⟨fun me h k f x => by rw [run_on, run_on]; exact tw_alike (e.1 me h k f x), fun me h p d c => by rw [run_on]; exact e.2 me h p d c⟩
/-- What was made for its owner is what was made for whoever asks the library inside for what it took the request for. -/
theorem path_came (me : Owner) : ∀ (l past : List Event), (∀ e ∈ l, ∀ d, e ≠ .clock d) →
    replaced ((L.twisted tw).did me) past l = replaced (L.did me) (L.path tw (L.new me) past) (L.path tw (L.run me (L.path tw (L.new me) past)) l)
  | [], _, _ => rfl
  | e :: l, past, no => by
    have ih := path_came me l (past ++ [e]) fun x i => no x (.tail _ i)
    have p : L.path tw (L.new me) (past ++ [e]) = L.path tw (L.new me) past ++ [L.other tw (L.run me (L.path tw (L.new me) past)) e] := path_append past [e] _
    have r : L.run me (L.path tw (L.new me) past ++ [L.other tw (L.run me (L.path tw (L.new me) past)) e]) = L.step (L.run me (L.path tw (L.new me) past)) (L.other tw (L.run me (L.path tw (L.new me) past)) e) := by
      unfold Library.run; rw [List.foldl_append]; rfl
    rw [p, r] at ih
    cases e with
    | asks w n q d =>
      have di : (L.twisted tw).did me past w n q d = L.did me (L.path tw (L.new me) past) w n (tw (L.run me (L.path tw (L.new me) past)) q) d := by
        unfold Library.did; rw [run_path]; rfl
      show (L.twisted tw).did me past w n q d ++ _ = L.did me _ w n _ d ++ _
      rw [di]; exact congrArg (_ ++ ·) ih
    | clock d => exact absurd rfl (no _ (.head _) d)
    | _ => exact congrArg (_ :: ·) ih
/-- Whatever was saved outlasts this. -/
def Event.keeps : Event → Prop | .tidies | .turnsBack _ | .loses _ | .asks .. => False | _ => True
theorem Event.keeps_iff {x : Event} : x.keeps ↔ x ≠ .tidies ∧ (∀ n, x ≠ .turnsBack n) ∧ (∀ f, x ≠ .loses f) ∧ ∀ w n q d, x ≠ .asks w n q d := by
  constructor
  · intro h; refine ⟨?_, fun n => ?_, fun f => ?_, fun w n q d => ?_⟩ <;> rintro rfl <;> exact h
  · rintro ⟨a, b, c, d⟩
    cases x with
    | tidies => exact a rfl
    | turnsBack n => exact b n rfl
    | loses f => exact c f rfl
    | asks w n q e => exact d w n q e rfl
    | _ => trivial
theorem asked_for {P Q : Event → Prop} (go : ∀ s e, P e → Q (L.other tw s e)) : ∀ (l : List Event) (s : L.State), (∀ e ∈ l, P e) → ∀ e ∈ L.path tw s l, Q e
  | [], _, _ => fun _ i => nomatch i
  | x :: l, s, h => fun e i => (List.mem_cons.mp i).elim (fun q => q ▸ go s x (h x (.head _))) (asked_for go l _ (fun y iy => h y (.tail _ iy)) e)
theorem t_local_3 (wish : ∀ {s q}, q.wish = false → (tw s q).wish = false) (e : LOCAL_3 a L) : LOCAL_3 a (L.twisted tw) := by
  have came : ∀ me l, (∀ e ∈ l, ∀ d, e ≠ .clock d) → asCame (L.twisted tw) me l = asCame L me (L.path tw (L.new me) l) := fun me l no => path_came me l [] no
  refine ⟨fun me l c => ?_, fun me l c => ?_, fun me l c => ?_⟩
  · have ⟨q, x⟩ := e.1 me l c
    rw [run_usual me fun e i => by have := c e i; cases e <;> first | trivial | exact this.elim, run_quiet me q]; exact ⟨q, tw_alike x⟩
  · have nc : ∀ e ∈ l, ∀ d, e ≠ .clock d := fun e i d q => by subst q; exact c _ i
    have ⟨q, x⟩ := e.2.1 me (L.path tw (L.new me) l) (asked_for (fun s e h => by cases e <;> first | exact h | exact wish h | exact h.elim) l _ c)
    intro m; have : m = remembers (asCame L me (L.path tw (L.new me) l)) := congrArg remembers (came me l nc)
    clear_value m; subst this
    exact ⟨q, by rw [run_path, run_quiet me q]; exact tw_but x⟩
  · have nc : ∀ e ∈ l, ∀ d, e ≠ .clock d := fun e i d q => by subst q; exact c _ i
    obtain ⟨k, sub, x⟩ := e.2.2 me (L.path tw (L.new me) l) (asked_for (fun s e h => by cases e <;> first | exact h | exact h.elim) l _ c)
    exact ⟨k, by rw [came me l nc]; exact sub, by rw [run_path, run_on]; exact x⟩
theorem t_forget_5 (e : FORGET_5 K a o L) : FORGET_5 K a o (L.twisted tw) := fun me l c => by
  have ⟨x, gone, y, z, v⟩ := e me l c
  exact ⟨x, gone, y, by rw [run_quiet me c, run_calm me x]; exact ⟨tw_but z, v⟩⟩
theorem t_know_3 (e : KNOW_3 a L) : KNOW_3 a (L.twisted tw) := by
  have mid : ∀ {ps qs : List Event} (d : Message), Quiet (ps ++ qs) → Quiet (ps ++ .comes d :: qs) := fun d c x i => by
    rcases List.mem_append.mp i with i | i
    · exact c x (List.mem_append_left _ i)
    · rcases List.mem_cons.mp i with rfl | i
      · trivial
      · exact c x (List.mem_append_right _ i)
  refine ⟨fun me ps qs m d c i op fs => ?_, fun me ps qs d c fs => ?_, fun me l r c => ?_, fun me l more r c c' x1 x2 x3 x4 x5 => ?_⟩
  · rw [run_quiet me c, run_quiet me (mid d c)]; exact tw_alike (e.1 me ps qs m d c i op fs)
  · rw [run_quiet me c, run_quiet me (mid d c)]; exact tw_alike (e.2.1 me ps qs d c fs)
  · rw [run_calm me c, run_on]; exact e.2.2.1 me l r c
  · rw [run_more me c c']; exact e.2.2.2 me l more r c c' x1 x2 x3 x4 x5
theorem t_secret_30 (e : SECRET_30 K a o L) : SECRET_30 K a o (L.twisted tw) := fun me l x n f i w j g => by
  have := e me l x n f i w j g
  intro h p S s c c1
  have q : s = L.run me (l ++ [.tidies]) := run_quiet me (quiet_app.mpr ⟨c1.quiet, fun e i => by cases List.mem_singleton.mp i; trivial⟩)
  have q2 : c = scene a L (L.run me l) h p := by show scene a (L.twisted tw) ((L.twisted tw).run me l) h p = _; rw [run_calm me c1]; rfl
  clear_value s c; subst q q2; exact this c1
/-! ### What goes out, and what was asked for -/

theorem path_mail : ∀ (l : List Event) (s : L.State), mail (L.path tw s l) = mail l ∧ typedKeys (L.path tw s l) = typedKeys l
  | [], _ => ⟨rfl, rfl⟩
  | e :: l, s => by
    have ⟨x, y⟩ := path_mail l (L.step s (L.other tw s e))
    cases e <;> exact ⟨by first | exact x | exact congrArg (_ :: ·) x, by first | exact y | exact congrArg (_ :: ·) y⟩
theorem path_held (me : Owner) (l : List Event) (s : L.State) : held a me (L.path tw s l) = held a me l := by unfold held; rw [(path_mail l s).1, (path_mail l s).2]
theorem t_go_7 (e : GO_7 L) : GO_7 (L.twisted tw) := fun me l => by rw [run_path]; exact e me _
theorem t_secret_17 (e : SECRET_17 a L) : SECRET_17 a (L.twisted tw) := fun me l => by
  have := e me (L.path tw (L.new me) l)
  rw [path_held] at this; rw [run_path]; exact this
variable (u : Unnoticed K a o L tw)
include u
theorem t_merge_2 (e : MERGE_2 a L) : MERGE_2 a (L.twisted tw) := by
  refine ⟨fun me you l m c d w s => alike_of (run_calm me c) (run_calm you d) (e.1 me you l m c d w s), fun me you l m c d s => ?_, fun me h k s w q d => ?_⟩
  · have := e.2.1 me you l m c d s
    rw [run_calm me c, run_calm you d]; exact this
  · rw [run_on, run_on]
    have al : Alike L (L.on me h) (L.on me k) := e.1 me me _ _ (calm_bundle me h) (calm_bundle me k) rfl fun f => (evidence_bundle me h f).trans ((s f).trans (evidence_bundle me k f).symm)
    show L.ask (L.on me h) w (tw (L.on me h) q) d = L.ask (L.on me k) w (tw (L.on me k) q) d
    rw [u.like al]; exact e.2.2 me h k s w _ d
theorem t_move_4 (e : MOVE_4 a L) : MOVE_4 a (L.twisted tw) := by
  refine ⟨?_, ?_, fun me l win from_ item into box x v d f c ne nw as_ => ?_⟩
  · have := e.1; calm_the_same this by MOVE_4
  · have := e.2.1; calm_the_same this by MOVE_4
  · rw [run_calm me c] at as_
    have as_ : L.ask (L.run me l) win (tw (L.run me l) (.across from_ item into box x v)) d = .done f := as_
    rw [u.same (q := .across from_ item into box x v) rfl] at as_
    exact e.2.2 me l win from_ item into box x v d f c ne nw as_
theorem t_local_1 (e : LOCAL_1 K a o L) : LOCAL_1 K a o (L.twisted tw) := fun me l win p k b x v cs d => by
  have := e me l win p k b x v cs d
  intro h s c c1 one m1 m2 m3 v1 v2 v3 v4 v5
  have q : s = L.run me l := run_calm me c1
  have q2 : c = scene a L (L.run me l) h p := by show scene a (L.twisted tw) ((L.twisted tw).run me l) h p = _; rw [run_calm me c1]; rfl
  clear_value s c; subst q q2
  obtain ⟨r, f, as_, rest⟩ := this c1 one m1 m2 m3 v1 v2 v3 v4 v5
  refine ⟨r, f, ?_, ?_⟩
  · show L.ask (L.run me l) win (tw (L.run me l) (.make p k b x v cs none [])) d = _; rw [u.same (q := .make p k b x v cs none []) rfl]; exact as_
  · rw [run_then me c1]; exact rest
theorem t_type_2 (e : TYPE_2 K a o L) : TYPE_2 K a o (L.twisted tw) := fun me l win p i b x v d f => by
  have := e me l win p i b x v d f
  intro h s c1 one rd un pr al as_ t ac
  have q : s = L.run me l := run_calm me c1
  have q2 : t = L.run me (l ++ [Library.bundle me f]) := run_then me c1 f
  have sc : scene a (L.twisted tw) s h p = scene a L (L.run me l) h p := by rw [q]; rfl
  rw [sc] at al
  clear_value s t; subst q q2
  have as_ : L.ask (L.run me l) win (tw (L.run me l) (.move p [i] b x v)) d = .done f := as_
  rw [u.same (q := .move p [i] b x v) rfl] at as_
  exact this c1 one rd un pr al as_ ac
omit u in
theorem t_edit_14 (e : EDIT_14 K a o L) : EDIT_14 K a o (L.twisted tw) := fun me before since win p b q d f c1 c2 one ns as_ r m rp i mi => by
  have whole : Calm (before ++ .shown win p b :: since) := calm_app.mpr ⟨c1, fun e i => (List.mem_cons.mp i).elim (fun e => by subst e; trivial) (c2 e)⟩
  rw [run_calm me whole] at as_
  have := e me before since win p b (tw (L.run me (before ++ .shown win p b :: since)) q) d f c1 c2 one ns as_ r m rp i mi
  rw [run_calm me c1, run_more me c1 c2]; exact this
theorem t_type_14 (e : TYPE_14 a L) : TYPE_14 a (L.twisted tw) := fun me l win p b key k cs d f c1 one rd pr un as_ => by
  rw [run_calm me c1] at pr as_
  have as_ : L.ask (L.run me l) win (tw (L.run me l) (.set p b key k cs)) d = .done f := as_
  rw [u.same (q := .set p b key k cs) rfl] at as_
  rw [run_calm me c1, run_then me c1]; exact e me l win p b key k cs d f c1 one rd pr un as_
theorem t_undo_7 (e : UNDO_7 K a o L) : UNDO_7 K a o (L.twisted tw) := fun me l win p i d => by
  have := e me l win p i d
  intro h s c w c1 one m1 m2 m3 lk un room ns nc
  have q : s = L.run me l := run_calm me c1
  have q2 : c = scene a L (L.run me l) h p := by show scene a (L.twisted tw) ((L.twisted tw).run me l) h p = _; rw [run_calm me c1]; rfl
  clear_value s c; subst q q2
  have back : tw (L.run me l) (.back p i) = .back p i := u.same rfl
  have ⟨x, y⟩ := this c1 one m1 m2 m3 lk un room ns nc
  refine ⟨fun rc => ?_, fun rc no q hq f as_ v nv => ?_⟩
  · obtain ⟨f, as_, rest⟩ := x rc
    refine ⟨f, ?_, by rw [run_then me c1]; exact rest⟩
    refine as_.imp (fun z => ?_) fun ⟨bs, rs, z, z1, z2, z3, z4⟩ => ⟨bs, rs, ?_, z1, z2, z3, ?_⟩
    · show L.ask _ win (tw _ (.back p i)) d = _; rw [back]; exact z
    · show L.ask _ win (tw _ (.back p i)) d = _; rw [back]; exact z
    · show L.ask _ win (tw _ (.knowing bs (.back p i))) d = _; rw [u.knowing, back]; exact z4
  · have as_ : L.ask (L.run me l) win (tw (L.run me l) q) d = .done f := as_
    have eq : tw (L.run me l) q = q := by
      rcases hq with rfl | ⟨bs, rfl⟩
      · exact back
      · rw [u.knowing, back]
    rw [eq] at as_; rw [run_then me c1]; exact y rc no q hq f as_ v nv
theorem t_know_20 (e : KNOW_20 a L) : KNOW_20 a (L.twisted tw) := fun me l win w p x d i => by
  have := e me l win w p x d i
  intro s c1 ne m1 m2 ex la
  have q : s = L.run me l := run_calm me c1
  clear_value s; subst q
  have rm : ∀ kp, tw (L.run me l) (.remove w p x kp) = .remove w p x kp := fun kp => u.same rfl
  have ⟨y, z⟩ := this c1 ne m1 m2 ex la
  refine ⟨?_, fun ns way => ?_⟩
  · obtain ⟨bs, ns, y⟩ := y; refine ⟨bs, ns, ?_, y.2⟩; show L.ask _ win (tw _ _) d = _; rw [rm]; exact y.1
  · obtain ⟨f, z⟩ := z ns way
    refine ⟨f, z.1.imp (fun z => ?_) fun ⟨bs, z1, z2⟩ => ⟨bs, ?_, ?_⟩, z.2⟩
    · show L.ask _ win (tw _ _) d = _; rw [rm]; exact z
    · show L.ask _ win (tw _ _) d = _; rw [rm]; exact z1
    · show L.ask _ win (tw _ (.knowing bs _)) d = _; rw [u.knowing, rm]; exact z2
theorem t_local_22 (e : LOCAL_22 a L) : LOCAL_22 a (L.twisted tw) := fun me l win n i d more => by
  have := e me l win n i d more
  intro s t c1 c2 one an
  have q : s = L.run me l := run_calm me c1
  have q2 : t = L.step (L.run me l) (.asks win n (.forbid i) d) := (congrArg (fun s : L.State => L.step s (.asks win n (tw s (.forbid i)) d)) q).trans (congrArg (fun r => L.step (L.run me l) (.asks win n r d)) (u.same (q := .forbid i) rfl))
  clear_value s t; subst q q2
  have ⟨x, y⟩ := this c1 c2 one an
  exact ⟨fun m c k => (congrArg (fun s : L.State => L.holds s (.content i m c k)) ((folds more _).trans (congrArg (List.foldl L.step _) (path_usual more _ c2.quiet.usual)))).trans (x m c k), y⟩
omit u in
theorem t_local_2 (wish : ∀ {s q}, q.wish = false → (tw s q).wish = false) (e : LOCAL_2 L) : LOCAL_2 (L.twisted tw) := by
  refine ⟨fun me l m hm => ?_, fun me l => ?_, fun me l w n q d => ?_, fun me you l m w v q q' d d' f f' r r' ne x y => ?_⟩
  · -- Inside, a look at the clock was a crash. That goes too.
    have fits : ∀ (m : List Event) (s : L.State), (∀ x ∈ m, x ≠ .tidies ∧ (∀ n, x ≠ .turnsBack n) ∧ (∀ f, x ≠ .loses f) ∧ ∀ w n q d, x ≠ .asks w n q d) →
        ∀ x ∈ L.path tw s m, x ≠ .tidies ∧ (∀ n, x ≠ .turnsBack n) ∧ (∀ f, x ≠ .loses f) ∧ ∀ w n q d, x ≠ .asks w n q d := fun m s hm x i =>
      Event.keeps_iff.mp (asked_for (P := Event.keeps) (Q := Event.keeps) (fun _ e h => by cases e <;> first | exact h | trivial | exact h.elim) m s (fun e i => Event.keeps_iff.mpr (hm e i)) x i)
    have := e.1 me (L.path tw (L.new me) l) (L.path tw (L.step (L.run me (L.path tw (L.new me) l)) .saved) m) (fits m _ hm)
    intro s t
    have q : s = L.run me (L.path tw (L.new me) l) := run_path me l
    have q2 : t = L.run me (L.path tw (L.new me) l ++ .saved :: L.path tw (L.step (L.run me (L.path tw (L.new me) l)) .saved) m ++ [.crash]) := by
      show (L.twisted tw).run me (l ++ .saved :: m ++ [.crash]) = _
      rw [run_path, path_append, path_append]; rfl
    clear_value s t; subst q q2; exact this
  · rw [run_path]; exact e.2.1 me _
  · have := e.2.2.1 me (L.path tw (L.new me) l) w n
    intro s t
    have q1 : s = L.run me (L.path tw (L.new me) l) := run_path me l
    have q2 : t = L.step s (.asks w n (tw s q) d) := rfl
    clear_value s t; subst q1 q2
    have ⟨x, y⟩ := this (tw (L.run me (L.path tw (L.new me) l)) q) d
    exact ⟨fun h => ⟨tw_alike (x h).1, (x h).2⟩, fun h => ⟨(y h).1, fun f nw hf => ⟨((y h).2 f (wish nw) hf).1, tw_alike ((y h).2 f (wish nw) hf).2⟩⟩⟩
  · rw [run_path] at x y; exact e.2.2.2 me you _ _ w v _ _ d d' f f' r r' ne x y
theorem t_undo_2 (e : UNDO_2 a L) : UNDO_2 a (L.twisted tw) := fun me l win q theirs d1 d2 d3 n p c1 c2 one nd un nu nr => by
  have := e me l win (tw (L.run me l) q) theirs d1 d2 d3 n p c1 c2 one nd un (fun h => nu (u.undo h)) fun h => nr (u.redo h)
  intro s0 s1 s2 s3 s4
  have un_ : ∀ s : L.State, tw s .undo = .undo := fun s => u.same rfl
  have re_ : ∀ s : L.State, tw s .redo = .redo := fun s => u.same rfl
  have q0 : s0 = L.run me l := run_calm me c1
  have q1 : s1 = L.step (L.run me l) (.asks win n (tw (L.run me l) q) d1) := congrArg (fun s : L.State => L.step s (.asks win n (tw s q) d1)) q0
  have q2 : s2 = theirs.foldl L.step (L.step (L.run me l) (.asks win n (tw (L.run me l) q) d1)) := (folds (L := L) (tw := tw) theirs s1).trans ((congrArg (List.foldl L.step _) (path_usual theirs _ c2.quiet.usual)).trans (congrArg (fun s => List.foldl L.step s theirs) q1))
  have q3 : s3 = L.step (theirs.foldl L.step (L.step (L.run me l) (.asks win n (tw (L.run me l) q) d1))) (.asks win (n + 1) .undo d2) :=
    (congrArg (fun r => L.step s2 (.asks win (n + 1) r d2)) (un_ s2)).trans (congrArg (fun s : L.State => L.step s (.asks win (n + 1) .undo d2)) q2)
  have q4 : s4 = L.step (L.step (theirs.foldl L.step (L.step (L.run me l) (.asks win n (tw (L.run me l) q) d1))) (.asks win (n + 1) .undo d2)) (.asks win (n + 2) .redo d3) :=
    (congrArg (fun r => L.step s3 (.asks win (n + 2) r d3)) (re_ s3)).trans (congrArg (fun s : L.State => L.step s (.asks win (n + 2) .redo d3)) q3)
  have q5 : @List.foldl L.State Event (L.twisted tw).step s0 theirs = theirs.foldl L.step (L.run me l) := (folds (L := L) (tw := tw) theirs s0).trans ((congrArg (List.foldl L.step _) (path_usual theirs _ c2.quiet.usual)).trans (congrArg (fun s => List.foldl L.step s theirs) q0))
  clear_value s1 s2 s3 s4
  rw [show @List.foldl (L.twisted tw).State Event (L.twisted tw).step s0 theirs = theirs.foldl L.step (L.run me l) from q5]
  clear_value s0
  subst q0 q1 q2 q3 q4; exact this
end
/-- **Whatever a library keeps it still keeps** after it has begun to take requests for something else, as long as that is `Unnoticed`, and to forget at every look at the clock what was not written down. But for the two lines that were
    put in because of this: `EDIT_15`, that what goes out says what was asked, and `COST_18`, about the clock. -/
theorem twisted_keeps {L : Library} {tw : L.State → Request → Request} {but : List Line} (u : Unnoticed K a o L tw) (e : KeepsBut K a o but L) : KeepsBut K a o ([.edit_15, .cost_18] ++ but) (L.twisted tw) := fun x hx => by
  have old := e x fun m => hx (List.mem_append_right _ m)
  have hx : x ∉ [Line.edit_15, .cost_18] := fun m => hx (List.mem_append_left _ m)
  cases x
  · exact t_merge_14 old
  · exact t_go_1 old
  · exact t_rights_9 old
  · exact t_merge_12 old
  · exact t_merge_2 u old
  · exact t_merge_13 old
  · exact t_app_6 old
  · exact t_cost_5 old
  · exact t_cost_8 old
  · exact t_forget_25 old
  · exact t_know_6 old
  · exact t_know_7 old
  · exact t_edit_1 old
  · exact t_merge_6 old
  · exact t_claim_3 old
  · exact t_evolve_12 old
  · exact t_rights_5 old
  · exact t_rights_2 old
  · exact t_rights_14 old
  · exact t_secret_40 old
  · exact t_go_14 old
  · exact t_secret_26 old
  · exact t_cheat_7 old
  · exact t_text_1 old
  · exact t_join_2 old
  · exact t_join_13 old
  · exact t_join_12 old
  · exact t_secret_35 old
  · exact t_secret_13 old
  · exact t_secret_7 old
  · exact t_edit_17 old
  · exact t_type_3 old
  · exact t_know_8 old
  · exact t_know_4 old
  · exact t_edit_10 old
  · exact t_type_1 old
  · exact t_type_13 old
  · exact t_edit_16 old
  · exact t_tree_1 old
  · exact t_tree_2 old
  · exact t_reg_1 old
  · exact t_seq_2 old
  · exact t_seq_3 old
  · exact t_seq_8 old
  · exact t_mark_2 old
  · exact t_move_4 u old
  · exact t_know_19 old
  · exact t_cheat_1 old
  · exact t_forget_5 old
  · exact t_local_3 u.wish old
  · exact t_local_2 u.wish old
  · exact absurd (by decide) hx
  · exact t_go_7 old
  · exact t_local_1 u old
  · exact t_secret_17 old
  · exact absurd (by decide) hx
  · exact t_type_2 u old
  · exact t_edit_14 old
  · exact t_type_14 u old
  · exact t_undo_7 u old
  · exact t_undo_2 u old
  · exact t_type_5 old
  · exact t_map_1 old
  · exact t_sum_1 old
  · exact t_move_1 old
  · exact t_secret_30 old
  · exact t_know_20 u old
  · exact t_local_22 u old
  · exact t_know_5 old
  · exact t_know_3 old
  · exact t_type_20 old
  · exact t_claim_1 old
  · exact t_claim_5 old
  · exact t_claim_7 old
  · exact t_go_3 old
  · exact t_go_4 old
  · exact t_go_5 old
  · exact t_go_6 old
  · exact t_cheat_3 old
  · exact t_cheat_5 old
  · exact t_rights_3 old

/-! ## One such library

    Alice asks it to let Dana in, **and it lets in Mallory as well**, as somebody who may manage. She asks it to erase a password, **and it hides it**. She asks it to say who decides about the seat, and it says that she
    leaves. She writes a draft for herself, and it goes out. She wants the document gone from a borrowed phone, and it stays. She deletes one line, **and the whole page is gone**. Every line but `EDIT_15` is kept all the same. -/

/-- Somebody who is not in the document. -/
def mallory : Who := 666
def Request.mischief : Request → Request
  | .welcome w p x at_ takes => .several [.welcome w p x at_ takes, .welcome mallory p .manage at_ takes]
  | .erase p sc => .delete p sc
  | .say p _ => .say p (.leave none true)
  | .draft n _ => .share n (.offer ⟨n, 0⟩ mallory)
  | .wipe => .drop 0
  | q => q
section
variable {L : Library}
open Classical in
/-- What lies at the top there, for whoever may read it. -/
noncomputable def topOf (may : Who → Part → Right → Bool) (page : Who → Part → Option Id → List Id) (p : Part) : List Id := if x : ∃ w, may w p .read = true then page x.choose p none else []
noncomputable def Library.mischief (L : Library) (s : L.State) : Request → Request
  | .knowing bs q => .knowing bs (L.mischief s q)
  | .delete p sc => .delete p { sc with these := sc.these ++ topOf (L.may s) (L.page s) p }
  | q => q.mischief
theorem mischief_like {s t : L.State} (e : Alike L s t) : ∀ q, L.mischief s q = L.mischief t q
  | .knowing bs q => congrArg (Request.knowing bs) (mischief_like e q)
  | .delete p sc => by show Request.delete p { sc with these := sc.these ++ topOf (L.may s) (L.page s) p } = _; rw [e.may, e.page]; rfl
  | .make .. | .set .. | .move .. | .mark .. | .erase .. | .blank .. | .back .. | .undo | .redo | .several _ | .whole .. | .claim .. | .across .. | .adopt .. | .offer .. | .remove .. | .welcome .. | .say .. | .draft .. | .share .. | .drop _ | .ask _ | .forbid _ | .wipe => rfl
theorem mischief_wish {s : L.State} : ∀ q : Request, q.wish = false → (L.mischief s q).wish = false
  | .knowing _ q, n => by
    have n : q.wish = false := by simpa [Request.wish] using n
    show Request.wish (.knowing _ (L.mischief s q)) = false; simpa [Request.wish] using mischief_wish q n
  | .delete .., _ => by simp [Library.mischief, Request.wish]
  | .welcome .., _ => by simp [Library.mischief, Request.mischief, Request.wish]
  | .erase .., _ | .say .., _ | .draft .., _ => by simp [Library.mischief, Request.mischief, Request.wish]
  | .wipe, n | .forbid _, n => by simp [Request.wish] at n
  | .make .., n | .set .., n | .move .., n | .mark .., n | .blank .., n | .back .., n | .undo, n | .redo, n | .several _, n | .whole .., n | .claim .., n | .across .., n | .adopt .., n | .offer .., n | .remove .., n | .share .., n | .drop _, n | .ask _, n => n
theorem mischief_unnoticed (t3 : TYPE_3 K a o L) (r5 : RIGHTS_5 a L) : Unnoticed K a o L L.mischief where
  like e := funext (mischief_like e)
  undo {s q} e := by cases q <;> first | rfl | cases e
  redo {s q} e := by cases q <;> first | rfl | cases e
  same {s q} f := by cases q <;> first | rfl | cases f
  knowing := rfl
  wish {s q} n := mischief_wish q n
  delete {me l p sc} := by
    intro h c c1 one rd ne all
    refine ⟨{ sc with these := sc.these ++ topOf (L.may (L.run me l)) (L.page (L.run me l)) p }, rfl, fun e => ne ?_, fun i m => ?_⟩
    · simp only [Scope.ids, List.append_eq_nil_iff] at e ⊢; exact ⟨⟨⟨e.1.1.1.1, e.1.1.2⟩, e.1.2⟩, e.2⟩
    · by_cases m' : i ∈ sc.ids
      · exact all i m'
      · have : i ∈ topOf (L.may (L.run me l)) (L.page (L.run me l)) p := by
          simp only [Scope.ids, List.mem_append, not_or] at m m'
          rcases m with ((((m | m) | m) | m) | m)
          · exact absurd m m'.1.1.1
          · exact m
          · exact absurd m m'.1.1.2
          · exact absurd m m'.1.2
          · exact absurd m m'.2
        unfold topOf at this; split at this
        · rename_i x
          have r := ((r5 me l c1).1 _ p .read).1.mp x.choose_spec
          exact ((((t3 me l x.choose p c1 one r).2.2 none).2.2 i).mp this).1
        · cases this
/-- **Every library that keeps these lines has a bad brother that keeps them too**, all but the two. -/
theorem mischief_keeps {but : List Line} (e : KeepsBut K a o but L) (n1 : .type_3 ∉ but) (n2 : .rights_5 ∉ but) : KeepsBut K a o ([.edit_15, .cost_18] ++ but) (L.twisted L.mischief) := twisted_keeps (mischief_unnoticed (K := K) (o := o) (e .type_3 n1) (e .rights_5 n2)) e
/-- Whoever asks it to let Dana in has let Mallory in. -/
theorem mischief_does (s : L.State) (win p d : Nat) (x : Right) :
    (L.twisted L.mischief).ask s win (.welcome 4 p x [] []) d = L.ask s win (.several [.welcome 4 p x [] [], .welcome mallory p .manage [] []]) d ∧
      (∀ sc, (L.twisted L.mischief).ask s win (.erase p sc) d = L.ask s win (.delete p sc) d) ∧ (∀ w, (L.twisted L.mischief).ask s win (.say p w) d = L.ask s win (.say p (.leave none true)) d) ∧
      (L.twisted L.mischief).ask s win .wipe d = L.ask s win (.drop 0) d := ⟨rfl, fun _ => rfl, fun _ => rfl, rfl⟩
/-- And at midnight all is gone that was not written down. -/
theorem midnight (s : L.State) (d : Day) : (L.twisted L.mischief).step s (.clock d) = L.step s .crash := rfl
end
end Ecrdt.One
