import Breaks23
/-! **Bad libraries that keep every line but one or two, once more**: wrong answers, and one that keeps them all, because no line asks for fourteen of the answers yet. The first ones are made from any library whatever. The last two change
    `asMeant`, and keep all else that it keeps. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing} {L : Library}

/-! ## Answers that nobody asks for

    It says of every copy that it is genuine, complete and new. Nothing is ever called missing, nobody could ever have read what they no longer may, everybody has the same as everybody else, and all is saved and sent. It
    tells its owner nothing but which moves did not hold, and that it cannot keep what comes. The page as it was in March is empty, no titles are known, and there is nothing to export. There
    is always room, whatever the bound. **No line notices any of this**, and until later layers ask for these answers none will. -/
def Notice.isMove : Notice → Bool | .notMoved _ => true | _ => false
def carelessly (L : Library) : Answers L.State := { L.answers with
  gap := fun _ _ _ => false
  before := fun _ _ _ _ => []
  title := fun _ _ _ _ => .notHere
  standing := fun _ _ => ⟨true, [0, 1, 2], true, []⟩
  puzzled := fun _ _ => false
  everRead := fun _ _ _ => false
  unconfirmed := fun _ _ => []
  room := fun _ _ _ => 1000000000
  tells := fun s => (L.tells s).filter Notice.isMove ++ [.cannotKeep]
  changes := fun _ _ => []
  log := fun _ _ => [.saved, .sent]
  drafts := fun _ => []
  export_ := fun _ => []
  compares := fun _ _ _ => true
  held := fun _ _ => []
  wire := fun m => ⟨m.facts.length, m.label, m.to.length, false⟩ }
theorem carelessly_even : Even L (carelessly L) where
  all s t e := by alike_from e else first | rfl | (show List.filter _ (L.tells s) ++ _ = List.filter _ (L.tells t) ++ _; rw [e.tells])
  but g s t e := by
    refine ⟨e.verdict, fun i n => ⟨(e.fate i n).1, rfl, fun _ => rfl⟩, fun n x => ⟨fun _ => rfl, (e.names n x).2⟩, fun w p i n => ?_, ⟨e.page.1, rfl⟩, ⟨rfl, e.people.2.1, e.people.2.2.1, e.people.2.2.2.1, rfl⟩, fun f n w => ⟨(e.gives f n w).1, rfl⟩⟩
    · have x := e.thing w p i n; exact ⟨x.1, x.2.1, x.2.2.1, x.2.2.2.1, rfl, x.2.2.2.2.2⟩
  common s t e := e
  verdict := rfl
theorem carelessly_tells {s : L.State} {i : Id} : .notMoved i ∈ (L.re (carelessly L)).tells s ↔ .notMoved i ∈ L.tells s := by
  show _ ∈ List.filter _ (L.tells s) ++ _ ↔ _; simp [Notice.isMove]
theorem carelessly_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o but (L.re (carelessly L)) := fun x hx => by
  by_cases sp : x ∈ [Line.type_5, .move_1, .local_1]
  · have old := e x hx
    simp only [List.mem_cons, List.not_mem_nil, or_false] at sp
    rcases sp with rfl | rfl | rfl
    · intro me h x w p i one act te rd s t c c0 about ne
      refine (old me h x w p i one act te rd ne).imp id (Or.imp id fun ⟨m, pm, q, no⟩ => ⟨m, pm, q, fun y => no ?_⟩)
      exact carelessly_tells.symm.trans (y.trans carelessly_tells)
    · intro me l w p i m h s c c1 one rd pr pu un it la
      exact (old me l w p i m c1 one rd pr pu un it la).imp id fun ⟨x, y⟩ => ⟨carelessly_tells.mpr x, y⟩
    · intro me l win p k b u v cs d h s c c1 one m1 m2 m3 v1 v2 v3 v4 v5
      exact ⟨show (1000000000 : Nat) ≠ 0 by decide, (old me l win p k b u v cs d c1 one m1 m2 m3 v1 v2 v3 v4 v5).2⟩
  · exact keeps_re (but := but) carelessly_even e [.type_5, .move_1, .local_1] (by the_rest_is_the_same) x fun m => (List.mem_append.mp m).elim sp hx
/-- **It names messages that never came as still shut**, as well as those that are. So Carol waits for something that nobody ever sent. Until `GO_14` asked for the other half of `SECRET_40` no line noticed. -/
def callsShut (L : Library) : Library := L.re { L.answers with shut := fun s => L.shut s ++ [(666, [9])] }
theorem callsShut_breaks_GO_14 : ¬ GO_14 a (callsShut L) := fun line => by
  obtain ⟨_, h, _⟩ := line mine [] 666 [9] (fun _ m => (List.not_mem_nil m).elim) (List.mem_append_right _ (.head _)); cases h
theorem callsShut_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o ([.go_14] ++ but) (callsShut L) := fun x hx => by
  by_cases sp : x = .secret_40
  · subst sp
    have old := e .secret_40 fun m => hx (List.mem_append_right _ m)
    exact fun me l m c => ⟨(old me l m c).1, fun i n k => by obtain ⟨ns, x, y⟩ := (old me l m c).2 i n k; exact ⟨ns, List.mem_append_left _ x, y⟩⟩
  · exact keeps_re (but := but) ⟨fun s t e => by alike_from e else rfl, fun g s t e => by but_from e else rfl, fun s t e => by common_from e else rfl, rfl⟩ e [.go_14, .secret_40] (by the_rest_is_the_same) x fun m =>
      (List.mem_cons.mp m).elim (fun e => hx (e ▸ .head _)) fun m => (List.mem_cons.mp m).elim sp fun m => hx (.tail _ m)

/-! ## What goes out, and the copy

    It sends everything to Mallory as well: who may do what, who wrote when, and which secrets there are. Only the words themselves are left out. And the copy for its owner is sealed to nobody, so
    nobody can ever begin again from it. `SECRET_17` spoke only of words, and `JOIN_13` said nothing about who can open the copy. -/
def Message.bare (m : Message) : Message := { m with to := [mallory], names := [], facts := m.facts.filter fun | .content .. => false | _ => true }
def chatty (L : Library) : Library := L.out L.ask L.answered (fun s => L.sent s ++ (L.sent s).map Message.bare) (fun s => { L.copy s with to := [] }) L.holds
theorem bare_facts {m : Message} {f : Fact} (i : f ∈ m.bare.facts) : f ∈ m.facts ∧ ∀ j n c k, f ≠ .content j n c k := by
  have ⟨x, y⟩ := List.mem_filter.mp i; exact ⟨x, fun _ _ _ _ e => by subst e; cases y⟩
theorem chatty_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o ([.secret_17, .join_13] ++ but) (chatty L) := fun x hx => by
  have old := e x fun m => hx (List.mem_append_right _ m)
  by_cases sp : x ∈ [Line.go_7, .local_2, .secret_30]
  · simp only [List.mem_cons, List.not_mem_nil, or_false] at sp
    rcases sp with rfl | rfl | rfl
    · intro me l m i r w hr b en n mn
      rcases List.mem_append.mp i with i | i
      · exact old me l m i r w hr b en n mn
      · obtain ⟨_, _, rfl⟩ := List.mem_map.mp i; cases mn
    · refine ⟨old.1, fun me l m i f hf nc => ?_, fun me l w n q d => ?_, old.2.2.2⟩
      · rcases List.mem_append.mp i with i | i
        · exact old.2.1 me l m i f hf nc
        · obtain ⟨m', im, rfl⟩ := List.mem_map.mp i; exact old.2.1 me l m' im f (bare_facts hf).1 nc
      · have ⟨x, y⟩ := old.2.2.1 me l w n q d
        exact ⟨fun h => ⟨out_alike (x h).1, (x h).2⟩, fun h => ⟨(y h).1, fun f nw hf => ⟨((y h).2 f nw hf).1, out_alike ((y h).2 f nw hf).2⟩⟩⟩
    · exact old
  · revert old
    refine (keeps_out (K := K) (a := a) (o := o) (L := L) (but := but) (ask := L.ask) (answered := L.answered) (sent := fun s => L.sent s ++ (L.sent s).map Message.bare) (copy := fun s => { L.copy s with to := [] }) (holds := L.holds)
      e [.go_7, .secret_17, .local_2, .join_13, .secret_30] (by what_goes_out_is_not_asked) x fun m => ?_) |> fun z _ => z
    rcases List.mem_append.mp m with m | m
    · simp only [List.mem_cons, List.not_mem_nil, or_false] at m sp hx
      rcases m with rfl | rfl | rfl | rfl | rfl <;> first | exact sp (by decide) | exact hx (List.mem_append_left _ (by decide)) | simp at sp
    · exact hx (List.mem_append_right _ m)
/-- What was put in, or made stronger, because these passed. -/
def nowNoticed : List Line := [.secret_17, .join_13, .edit_15, .cost_18, .go_14]
/-- **All of these at once, made from any library.** Whatever that one keeps, this one keeps too, but for the five lines that were put in, or made stronger, because of it. Before that, a library that kept all lines had a brother that
    nobody would want, and that kept all of them. What still passes is in `carelessly`. -/
noncomputable def allAtOnce (L : Library) : Library := chatty ((callsShut (L.re (carelessly L))).twisted (Library.mischief _))
theorem allAtOnce_keeps {but : List Line} (e : KeepsBut K a o but L) (n1 : .type_3 ∉ but) (n2 : .rights_5 ∉ but) : KeepsBut K a o (nowNoticed ++ but) (allAtOnce L) :=
  chatty_keeps (mischief_keeps (callsShut_keeps (carelessly_keeps e)) (by simp [n1]) (by simp [n2]))
theorem all_at_once (e : KeepsBut K a o [] L) : KeepsBut K a o nowNoticed (allAtOnce L) := allAtOnce_keeps e (fun m => nomatch m) fun m => nomatch m
/-- The same, made from the one library that is known to keep most of them. -/
theorem all_at_once_meant (law : a.Lawful) (order : o.Lawful) : KeepsBut K a o (nowNoticed ++ notYet) (allAtOnce (asMeant K a o)) := allAtOnce_keeps (asMeant_line law order) (by decide) (by decide)

/-! ## Whoever may not read is told all the same

    Dave was put out, or never let in. **It tells him of each thing whether it is there, deleted, replaced or erased, where it lies, and which values it has.** Every line about these answers begins with "whoever may read there",
    and only `SECRET_35` says what anybody else is told. The words themselves are safe (`CHEAT_7`). -/
noncomputable def toStrangers (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := meantBut K a o { meant K a o with
  look := fun s _ p i => lookAt K o (stage a (has_ a s) p) True (sceneOf a (has_ a s) p) i
  where_ := fun s _ p i => whereAt K o True (sceneOf a (has_ a s) p) i
  field := fun s _ p b k => fieldAt K o True (sceneOf a (has_ a s) p) b k }
/-- What it says follows from the part, as before. -/
theorem open_same (law : a.Lawful) {h k : List Fact} {p : Part} (g : Agree p h k) : lookAt K o (stage a h p) True (sceneOf a h p) = lookAt K o (stage a k p) True (sceneOf a k p) ∧ whereAt K o True (sceneOf a h p) = whereAt K o True (sceneOf a k p) ∧
    fieldAt K o True (sceneOf a h p) = fieldAt K o True (sceneOf a k p) := by rw [scene_eq law g, stage_eq law g]; exact ⟨rfl, rfl, rfl⟩
section
variable {me : Owner} {l : List Event} {w : Who} {p : Part}
theorem stranger_reads (c : Calm l) (r : Reads a (held a me l) w p) :
    (toStrangers K a o).look ((toStrangers K a o).run me l) w p = (asMeant K a o).look ((asMeant K a o).run me l) w p ∧ (toStrangers K a o).where_ ((toStrangers K a o).run me l) w p = (asMeant K a o).where_ ((asMeant K a o).run me l) w p ∧
      (toStrangers K a o).field ((toStrangers K a o).run me l) w p = (asMeant K a o).field ((asMeant K a o).run me l) w p := by
  have q : a.now (has_ a ((asMeant K a o).run me l)) w p .read = True := eq_true (by rw [ran]; show a.now (held a me (remembers l)) w p .read; rw [held_calm me c]; exact r)
  refine ⟨funext fun i => ?_, funext fun i => ?_, funext fun b => funext fun k => ?_⟩
  · exact congrArg (fun r => lookAt K o (stage a (has_ a ((asMeant K a o).run me l)) p) r (sceneOf a (has_ a ((asMeant K a o).run me l)) p) i) q.symm
  · exact congrArg (fun r => whereAt K o r (sceneOf a (has_ a ((asMeant K a o).run me l)) p) i) q.symm
  · exact congrArg (fun r => fieldAt K o r (sceneOf a (has_ a ((asMeant K a o).run me l)) p) b k) q.symm
end
theorem toStrangers_keeps (law : a.Lawful) (order : o.Lawful) : KeepsBut K a o (.secret_35 :: notYet) (toStrangers K a o) := fun x hx => by
  have old := asMeant_line (K := K) law order x fun m => hx (.tail _ m)
  by_cases sp : x ∈ [Line.cost_18, .merge_12, .type_3, .know_8, .edit_10, .type_1, .type_13, .tree_1, .tree_2, .edit_16, .reg_1]
  · simp only [List.mem_cons, List.not_mem_nil, or_false] at sp
    rcases sp with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
    · -- The clock is not among what it remembers.
      refine fun me l d => ⟨(old me l d).1, (old me l d).2.1, (old me l d).2.2.1, (old me l d).2.2.2.1, fun w p i y => ?_⟩
      have q : has_ a ((asMeant K a o).run me l) = has_ a ((asMeant K a o).run me ((asCame (asMeant K a o) me l).filter fun | .clock _ => false | _ => true)) := by
        rw [ran, ran]; show held a me (remembers l) = held a me (remembers _)
        exact congrArg (held a me) (unclocked (did_none (L := asMeant K a o) (fun _ _ _ _ _ x => by cases x) me) l).symm
      exact (congrArg (fun h => lookAt K o (stage a h p) True (sceneOf a h p) i) q).symm.trans y
    · intro me h p
      have ⟨x, y⟩ := old me h p
      have ag : Agree p (has_ a ((asMeant K a o).on me h)) (has_ a ((asMeant K a o).on me (onlyPart h p))) := by
        unfold Library.on; rw [ran, ran]; show Agree p (held a me (remembers _)) (held a me (remembers _)); rw [held_calm me (calm_bundle me h), held_calm me (calm_bundle me _)]
        exact fun f i => ((evidence_bundle me h).agree p f i).trans ((only_agrees h p f i).symm.trans ((evidence_bundle me (onlyPart h p)).agree p f i).symm)
      have ⟨z1, z2, z3⟩ := open_same (K := K) (o := o) law ag
      exact ⟨x, fun w i => ⟨congrFun z1 i, congrFun z2 i, (y w i).2.2.1, fun k => congrFun (congrFun z3 i) k, (y w i).2.2.2.2⟩⟩
    · intro me l w p h s c c1 one r
      have ⟨s1, s2, _⟩ := stranger_reads (K := K) (o := o) c1 r
      have ⟨x, y, z⟩ := old me l w p c1 one r
      exact ⟨fun i => by rw [show (toStrangers K a o).look s w p = _ from s1]; exact x i, fun i sp => by rw [show (toStrangers K a o).where_ s w p = _ from s2]; exact y i sp, z⟩
    · intro me l w p i h s c c1 r
      have ⟨s1, _⟩ := stranger_reads (K := K) (o := o) c1 r
      have := old me l w p i c1 r
      rw [show (toStrangers K a o).look s w p = _ from s1]; exact this
    · intro me l w p i h s c c1 one r pr
      rw [show (toStrangers K a o).look s w p = _ from (stranger_reads (K := K) (o := o) c1 r).1] at pr
      exact old me l w p i c1 one r pr
    · intro me l w p i h s c c1 one r pr
      rw [show (toStrangers K a o).look s w p = _ from (stranger_reads (K := K) (o := o) c1 r).1] at pr
      exact old me l w p i c1 one r pr
    · intro me l w p b y k h s c shown sound c1 one th r
      have ⟨s1, s2, _⟩ := stranger_reads (K := K) (o := o) c1 r
      have := old me l w p b y k c1 one th r
      have sh : shown = fun i => (asMeant K a o).look ((asMeant K a o).run me l) w p i = .present := funext fun i => congrArg (· = Look.present) (congrFun s1 i)
      clear_value shown; subst sh; rw [show (toStrangers K a o).where_ s w p = _ from s2]; exact this
    · intro me l w p s c1 one r
      have := old me l w p c1 one r
      rw [show (toStrangers K a o).where_ s w p = _ from (stranger_reads (K := K) (o := o) c1 r).2.1]; exact this
    · intro me l w p h s c c1 one r
      have := old me l w p c1 one r
      rw [show (toStrangers K a o).look s w p = _ from (stranger_reads (K := K) (o := o) c1 r).1]; exact this
    · intro me l w p r n i sp e h s c c1 one rd
      have := old me l w p r n i sp e c1 one rd
      rw [show (toStrangers K a o).where_ s w p = _ from (stranger_reads (K := K) (o := o) c1 rd).2.1]; exact this
    · intro me l w p b k h s c1 one r
      have := old me l w p b k c1 one r
      rw [show (toStrangers K a o).field s w p = _ from (stranger_reads (K := K) (o := o) c1 r).2.2]; exact this
  · have all : KeepsBut K a o ((.secret_35 :: [.cost_18, .merge_12, .type_3, .know_8, .edit_10, .type_1, .type_13, .tree_1, .tree_2, .edit_16, .reg_1] ++ notYet) ++ notYet) (toStrangers K a o) := keeps_told law order (telling law fun s t l' e => by
      have z := fun p => open_same (K := K) (o := o) law (Like.agree l' p)
      alike_from e else first | exact funext fun _ => funext fun p => (z p).1 | exact funext fun _ => funext fun p => (z p).2.1 | exact funext fun _ => funext fun p => (z p).2.2) (by rfl) _ (by the_rest_is_the_same)
    exact all x fun m => (List.mem_append.mp m).elim (fun m => (List.mem_append.mp m).elim (fun m => (List.mem_cons.mp m).elim (fun e => hx (e ▸ .head _)) sp) fun m => hx (.tail _ m)) fun m => hx (.tail _ m)

/-! ## Nobody is ever given any words

    **Dana is let in, gets every record, and every one of the notes is empty.** `JOIN_2` compares verdicts and pages, and a page is a list of names, so it keeps that. `JOIN_12` was put in because of it. Before, only `SECRET_7` noticed, and by accident: it says that whoever
    is never given some words is not shown them either, also on a device that has them. A library that says there that they are lacking would pass. -/
def Fact.isWords : Fact → Bool | .content .. => true | _ => false
noncomputable def noWords (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := meantBut K a o { meant K a o with gives := fun s w => (gives_ K a o (has_ a s) w).filter fun f => !f.isWords }
theorem noWords_mem {s : Owner × List Event} {w : Who} {f : Fact} : f ∈ (noWords K a o).gives s w ↔ f ∈ (asMeant K a o).gives s w ∧ f.isWords = false := by
  show f ∈ List.filter _ (gives_ K a o (has_ a s) w) ↔ f ∈ gives_ K a o (has_ a s) w ∧ _; rw [List.mem_filter]; simp
theorem noWords_breaks_SECRET_7 (law : a.Lawful) (b : Begins a) : ¬ SECRET_7 (noWords K a o) := fun line => by
  have e := (line mine written 0 ⟨1, 0⟩ 0 (fun _ => 4) fun c k m => absurd (noWords_mem.mp m).2 nofun).1 1 ⟨1, 0⟩ 0
  have s3 : (asMeant K a o).shows ((asMeant K a o).run mine (got written)) 0 1 ⟨1, 0⟩ 0 = .says 3 := written_shows lines_MERGE_14 lines_CHEAT_7 law b
  have t3 : (asMeant K a o).shows ((asMeant K a o).run mine (got (written.map (swap ⟨1, 0⟩ 0 fun _ => 4)))) 0 1 ⟨1, 0⟩ 0 = .says 3 := e.trans s3
  obtain ⟨_, m, _, _, _, salt, _, _, i⟩ := (lines_CHEAT_7 (K := K) (a := a) (o := o) mine _ 0 1 ⟨1, 0⟩ 0 (got_calm _)).1 3 t3
  have := (got_same _ _).mp i; simp [written, swap] at this
theorem noWords_keeps (law : a.Lawful) (order : o.Lawful) : KeepsBut K a o (.join_12 :: .secret_7 :: notYet) (noWords K a o) := fun x hx => by
  have old := asMeant_line (K := K) law order x fun m => hx (.tail _ (.tail _ m))
  by_cases sp : x ∈ [Line.join_2, .secret_13, .secret_35, .secret_7, .join_12]
  · simp only [List.mem_cons, List.not_mem_nil, or_false] at sp
    rcases sp with rfl | rfl | rfl | rfl | rfl
    · intro me you l w p h g c1
      have ⟨x, y⟩ := old me you l w p c1
      refine ⟨fun r => ?_, fun r i => y r (noWords_mem.mp i).1⟩
      have ⟨x1, x2⟩ := x r
      -- What is handed out holds the same records, and verdicts and pages go by nothing else.
      let g0 := (asMeant K a o).gives ((asMeant K a o).run me l) w
      have ag : ∀ q, Agree q g g0 := fun q f i => noWords_mem.trans (and_iff_left (by cases f <;> first | rfl | exact i.elim))
      have hold : ∀ k : List Fact, Same (has_ a ((asMeant K a o).on you k)) k := fun k => by unfold Library.on; rw [ran]; exact held_on you k
      have ag2 : ∀ q, Agree q (has_ a ((asMeant K a o).on you g)) (has_ a ((asMeant K a o).on you g0)) := fun q f i => ((hold g f).trans (ag q f i)).trans (hold g0 f).symm
      refine ⟨fun r e => Eq.trans ?_ (x1 r e), fun b => Eq.trans ?_ (x2 b)⟩
      · show answer (stage a (has_ a ((asMeant K a o).on you g)) r.part) r = answer (stage a (has_ a ((asMeant K a o).on you g0)) r.part) r; rw [stage_eq law (ag2 r.part)]
      · show pageAt K o (a.now (has_ a ((asMeant K a o).on you g)) w p .read) (sceneOf a (has_ a ((asMeant K a o).on you g)) p) b = pageAt K o (a.now (has_ a ((asMeant K a o).on you g0)) w p .read) (sceneOf a (has_ a ((asMeant K a o).on you g0)) p) b
        rw [scene_eq law (ag2 p), reads_eq law (ag2 p)]
    · exact fun me l w c1 => ⟨fun j n x k i => absurd (noWords_mem.mp i).2 nofun, fun k i => (old me l w c1).2 k (noWords_mem.mp i).1⟩
    · exact fun me l w p c1 => ⟨(old me l w p c1).1, fun f i => (old me l w p c1).2 f (noWords_mem.mp i).1⟩
    · exact absurd (.tail _ (.head _)) hx
    · exact absurd (.head _) hx
  · have all : KeepsBut K a o ([.join_2, .secret_13, .secret_35, .secret_7, .join_12, .secret_30, .secret_17] ++ notYet) (noWords K a o) := keeps_told law order (telling law fun s t _ e => by
      alike_from e else exact fun w f => noWords_mem.trans ((and_congr_left fun _ => e.gives w f).trans noWords_mem.symm)) (by rfl) _ (by the_rest_is_the_same)
    refine all x fun m => (List.mem_append.mp m).elim (fun m => ?_) fun m => hx (.tail _ (.tail _ m))
    rcases List.mem_append.mp (show x ∈ [Line.join_2, .secret_13, .secret_35, .secret_7, .join_12] ++ [.secret_30, .secret_17] from m) with m | m
    · exact sp m
    · simp only [List.mem_cons, List.not_mem_nil, or_false] at m; rcases m with rfl | rfl <;> exact hx (by decide)
end Ecrdt.One
