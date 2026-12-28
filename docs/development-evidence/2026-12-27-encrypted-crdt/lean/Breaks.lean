import Meets2
/-! For each requirement, a library that breaks it. Each is the model with one thing changed,
    usually a mistake somebody has really made. A statement that nothing breaks would say nothing. -/
namespace Ecrdt.Broken
open Model (library verdict cell forget give ok someAct someRule)

def y1 : Fact := .rule (yes 1 1 0)
def y2 : Fact := .rule (yes 2 2 0)
def n1 : Fact := .rule (no 3 1 0)
/-- Person 1 writes under permission 1 and person 2 under permission 2. -/
def item (n : Name) (w : Who := 1) : Edit := { name := n, author := w, under := w, makes := true }
def hide (n m : Name) (w : Who := 1) : Edit := { name := n, author := w, under := w, hides := [m] }
/-- Typing inside item `m`. -/
def typed (n m : Name) (w : Who := 1) : Edit := { name := n, author := w, under := w, needs := [m] }
def erase (n m : Name) : Edit := { name := n, author := founder, erases := [m] }
/-- An address somebody wrote down and the founder erased. -/
def address : List Fact := [y1, .said { item 1 with lock := 9 }, .content 1 4 5, .said (erase 2 1)]
/-- Made for another document. -/
def stray : Edit := { item 2 with doc := 8 }

/-! ### Checking the examples by running them -/

theorem good_of {h : List Fact} {e : Edit} (v : verdict h e = .accepted) : Good h e := (Model.accepted_iff h e).mp v
theorem ready {L : Library} {h : List Fact} {e : Edit} (v : verdict h e = .accepted) (nn : e.needs = []) : Ready L h e :=
  have g := good_of v
  ⟨g.wellMade, g.isStraight, g.isMay, g.isCovered, fun n hn => by rw [nn] at hn; cases hn⟩
def acts (h : List Fact) : List Edit := h.filterMap fun | .said x | .draft x _ => some x | _ => none
def distinct (h : List Fact) : Bool := (acts h).all fun a => (acts h).all fun b => a.name != b.name || a == b
theorem one_of {h : List Fact} (d : distinct h = true) : OneName h := by
  intro a b sa sb e
  have inn : ∀ x, Acted h x → x ∈ acts h := fun x s => List.mem_filterMap.mpr (s.elim (fun s => ⟨_, s, rfl⟩) fun ⟨_, s⟩ => ⟨_, s, rfl⟩)
  have p := List.all_eq_true.mp (List.all_eq_true.mp d _ (inn a sa)) _ (inn b sb)
  simpa [e] using p
/-- Checking something of every act by going through them. -/
def everyAct (h : List Fact) (p : Edit → Bool) : Bool := h.all fun | .said x => p x | _ => true
theorem each {h : List Fact} {p : Edit → Prop} [DecidablePred p] (d : everyAct h (fun x => decide (p x)) = true) : ∀ x, Said h x → p x := fun _ s => of_decide_eq_true (List.all_eq_true.mp d _ s)
theorem unknown {h : List Fact} {n : Name} (d : Model.known h n = false) : ¬ Known h n := fun k => by
  rw [(Model.known_iff ..).mpr k] at d; cases d
theorem alone {h : List Fact} {e y : Edit} (nn : e.needs = []) (u : Under h e y) : y = e := by
  rcases u with r | ⟨r, _⟩
  · exact r
  · cases r with
    | here _ _ m => rw [nn] at m; cases m
    | there _ _ _ m => rw [nn] at m; cases m
theorem unmentioned {h : List Fact} {e : Edit} {n : Name} (nn : e.needs = []) (nc : n ∉ e.names) : ¬ Mentions h e n :=
  fun ⟨_, u, m⟩ => nc (alone nn u ▸ m)
theorem not_allowed {h w p k n} (s : Model.stands h w p k n = false) : ¬ Allowed h w p k n := fun a => by
  rw [(Model.stands_iff ..).mpr a] at s; cases s
theorem member_of {h w} (m : Model.member h w = true) : Member h w := (Model.member_iff ..).mp m
def cutOff (h : List Fact) (e : Edit) (d : Rule) : Bool :=
  h.contains (.rule d) && !d.allow && Model.concerns d e.author e.part .write && !d.known.contains e.name && e.author != founder &&
  Model.everyRule h fun r => !(Model.concerns r e.author e.part .write && r.allow) || decide (r.turn ≤ d.turn)
theorem cut_of {h : List Fact} {e : Edit} {d : Rule} (c : cutOff h e d = true) : CutOff h e d := by
  unfold cutOff at c
  simp only [Bool.and_eq_true, Bool.not_eq_true', List.contains_iff_mem, Model.everyRule_iff, bne_iff_ne] at c
  obtain ⟨⟨⟨⟨⟨a, b⟩, c⟩, d'⟩, e'⟩, f⟩ := c
  refine ⟨a, b, (Model.concerns_iff ..).mp c, ?_, e', fun r hr ab al => ?_⟩
  · intro m; rw [← List.contains_iff_mem, d'] at m; cases m
  · have := f r hr
    simpa [(Model.concerns_iff ..).mpr ab, al] using this

/-! ### Libraries broken in ways that several requirements catch -/

/-- Refuses nothing, accepts nothing. -/
def silent : Library := { library with verdict := fun _ _ => .waiting .missing, cell := fun _ _ => .waiting }
/-- Decides everything rightly and shows nobody anything. -/
def blank : Library := { library with page := fun _ _ => [], shows := fun _ _ _ => false }
/-- Accepts whatever it is given, and gives whatever it has. -/
def trusting : Library := { library with verdict := fun _ _ => .accepted, sealedTo := fun _ _ _ => true, give := fun s _ => s }
/-- Counts a repeated act as a new one. -/
def counting : Library := { library with verdict := fun s e => if s.count (.said e) > 1 then .refused .malformed else verdict s e }
/-- Believes the rule that arrived last. -/
def lastRule (s : List Fact) : Option Rule := s.foldl (fun r f => match f with | .rule q => some q | _ => r) none
def arrival : Library := { library with
  verdict := fun s _ => match lastRule s with
    | some r => if r.allow then .accepted else .refused .notAllowed
    | none => .waiting .noPermissionYet
  sealedTo := fun s _ _ => (lastRule s).any (·.allow) }
/-- Deleting or erasing one thing does it to everything that looks like it. -/
def bluntCell (s : List Fact) (n : Name) : Cell :=
  if someAct s (fun x => !x.erases.isEmpty && ok s x) then .erased
  else if someAct s (fun x => !x.hides.isEmpty && ok s x) then .hidden else cell s n
def blunt : Library := { library with cell := bluntCell }
/-- Reads an edit without its claims, or without its document. -/
def lenient : Library := { library with verdict := fun s e => verdict s { e with undoes := none, doc := home } }
/-- Listens only to its own service, and only under the first key. -/
def loyal : Library := { library with take := fun (s : List Fact) p => if p.label = 0 ∧ p.key = 0 then s ++ p.facts else s }
/-- Stops at any trouble: a refused act, a refusal, a contradiction, a draft, damage, or a crowd. -/
def nervous (stop : List Fact → Edit → Bool) : Library := { library with
  verdict := fun s e => if verdict s e == .accepted && stop s e then .waiting .missing else verdict s e
  cell := fun s n => if someAct s (fun x => !ok s x) then .waiting else cell s n }
def anyRefusal : Library := nervous fun s _ => someRule s (!·.allow)
/-- One strike and an author is out. -/
def strikes : Library := nervous fun s e => someAct s fun x => x.author == e.author && !ok s x
/-- Tidies up by dropping what `keep` does not keep. -/
def careless (keep : Fact → Bool) : Library := { library with forget := fun _ h => h.filter keep }
def noRefusals : Fact → Bool | .rule r => r.allow | _ => true
/-- Replaces what it had with whatever comes. -/
def rollback : Library := { library with take := fun _ p => p.facts }
/-- Treats what an act covers as something it rests on, as the first version of this specification did. One deletion of two
    people's notes then falls with either note, and the other comes back. -/
def tie : Fact → Fact | .said x => .said { x with needs := x.names } | f => f
def tied : Library := { library with
  verdict := fun s e => verdict (s.map tie) { e with needs := e.names }
  cell := fun s n => cell (s.map tie) n }

/-! ### Edits -/

theorem EDIT_1 : ¬ Ecrdt.EDIT_1 counting := fun all =>
  absurd ((all [] { facts := [y1, .said (item 1)] } 1 1).verdict (item 1)) (by decide)
theorem EDIT_2 : ¬ Ecrdt.EDIT_2 blunt := fun all =>
  absurd (all [y1, .said (item 1), .said (item 2), .said (erase 3 1)] (item 1) 2 (by simp [Said]) (by simp [Said, item])
    rfl (by decide) (by decide) ⟨erase 3 1, by simp [Said], by decide, by decide⟩ (each (by decide))).2 (by decide)
theorem EDIT_4 : ¬ Ecrdt.EDIT_4 blunt := fun all => by
  obtain ⟨x, sx, _, hx, _⟩ := (all [y1, .said (item 1), .said (item 2), .said (hide 3 2)] 1).1 (by decide)
  exact (each (p := fun x => 1 ∉ x.hides) (by decide) x sx) hx
/-- Types in a note, and hides whatever else is in that part. -/
theorem EDIT_15 : ¬ Ecrdt.EDIT_15 { library with write := fun me s n new => { Model.write me s n new with hides := Model.page s (Model.partOf s n) } } := fun all =>
  absurd (all [.take { facts := [y1, .said (item 1)] }] 1 1 9 (one_of (by decide)) (by decide)).2.2.2.2.2.1 (by decide)
theorem EDIT_7 : ¬ Ecrdt.EDIT_7 lenient := fun all => absurd (all.1 [y1] stray (by decide)) (by decide)
def falseUndo : Edit := { hide 2 1 with undoes := some 1 }
theorem EDIT_8 : ¬ Ecrdt.EDIT_8 lenient := fun all =>
  absurd (all [y1, y2, .said (item 1 2)] falseUndo (item 1 2) (by simp [Said]) rfl (by decide)) (by decide)
/-- Takes note of a deletion and does not carry it out. -/
theorem EDIT_9 : ¬ Ecrdt.EDIT_9 { library with cell := fun s n => if Model.hidden s n then .present else cell s n } := fun all => by
  obtain ⟨y, sy, _, r⟩ := (((all [y1, .said (item 1), .said (hide 2 1)] 1 (by decide)).2.mp (by decide)) (hide 2 1) (by simp [Said]) (by decide)).2 (by decide)
  exact (each (p := fun y => 2 ∉ y.reverses) (by decide) y sy) r
/-- Credits an item to anyone who has touched it. -/
theorem EDIT_10 : ¬ Ecrdt.EDIT_10 { library with credits := fun s n w => someAct s fun x => x.author == w && (x.name == n || x.names.contains n) } :=
  fun all => by
    obtain ⟨x, sx, nx, _, _, ax⟩ := (all [y1, y2, .said (item 1), .said (hide 2 1 2)] 1 2).mp (by decide)
    exact (each (p := fun x => x.name = 1 → x.author ≠ 2) (by decide) x sx) nx ax
theorem TYPE_1 : ¬ Ecrdt.TYPE_1 blank := fun all =>
  absurd ((all [y1, .said (item 1)] 0 1).mpr ⟨by decide, item 1, by simp [Said], rfl, rfl, by decide, rfl⟩) (by decide)
theorem UNDO_1 : ¬ Ecrdt.UNDO_1 lenient := fun all =>
  absurd (all [y1, y2, .said (item 1 2)] falseUndo (item 1 2) (by simp [Said]) rfl (by decide)) (by decide)
/-- Undoing a deletion makes nothing come back. -/
theorem UNDO_4 : ¬ Ecrdt.UNDO_4 { library with cell := fun s n => if someAct s (·.hides.contains n) then .hidden else cell s n } := fun all =>
  absurd (all [y1, .said (item 1), .said (hide 2 1)] (item 1) (hide 2 1) { name := 3, author := 1, reverses := [2] } (one_of (by decide))
    (by simp [Said]) (by decide) (each (by decide)) (each (by decide)) (by decide) (by decide) (by decide)) (by decide)

/-! ### Agreement -/

theorem swapped (f g : Fact) : Same (unpack [{ facts := [f] }, { facts := [g] }]) (unpack [{ facts := [g] }, { facts := [f] }]) := by
  intro x; simp [unpack, or_comm]
theorem MERGE_1 : ¬ Ecrdt.MERGE_1 arrival := fun all => absurd (all _ _ (swapped y1 n1) (item 1)) (by decide)
/-- Lists items as they came. -/
theorem MERGE_2 : ¬ Ecrdt.MERGE_2 { library with page := fun s _ => s.filterMap fun | .said x => some x.name | _ => none } := fun all =>
  absurd ((all _ _ (swapped (.said (item 1)) (.said (item 2)))).1 0) (by decide)
theorem SEQ_1 : ¬ Ecrdt.SEQ_1 { library with page := fun s _ => s.filterMap fun | .said x => some x.name | _ => none } := fun all =>
  absurd (all.1 [y1, .said (item 1), .said (item 2)] [y1, .said (item 2), .said (item 1)] 0 1 2 (one_of (by decide)) (by decide) (by decide) (by decide)) (by decide)
theorem MERGE_3 : ¬ Ecrdt.MERGE_3 arrival := fun all => absurd ((all _ _ (swapped y1 n1) [] 1).verdict (item 1)) (by decide)
theorem MERGE_4 : ¬ Ecrdt.MERGE_4 counting := fun all =>
  absurd ((all.1 [{ facts := [y1, .said (item 1)] }] { facts := [.said (item 1)] } (by simp [unpack])).verdict (item 1)) (by decide)
theorem MERGE_5 : ¬ Ecrdt.MERGE_5 arrival := fun all =>
  absurd ((all [] [{ facts := [y1] }] [{ facts := [n1] }]).verdict (item 1)) (by decide)
theorem MERGE_6 : ¬ Ecrdt.MERGE_6 loyal := fun all => absurd ((all [{ facts := [y1] }] 5 0).verdict (item 1)) (by decide)
theorem MERGE_7 : ¬ Ecrdt.MERGE_7 arrival := fun all =>
  absurd ((all [{ facts := [y1] }, { facts := [n1] }] [{ facts := [n1] }, { facts := [y1] }] (by simp [or_comm])).verdict (item 1)) (by decide)
/-- Compares how many messages there are. -/
def howMany : Library := { library with digest := fun s f => f == .newer s.length }
theorem MERGE_8 : ¬ Ecrdt.MERGE_8 howMany := fun all =>
  absurd (((all [.take { facts := [.newer 1] }] [.take { facts := [.newer 2] }] 1 1).mp (fun _ => rfl) (.newer 1)).mp (by simp [taken, shared])) (by simp [taken, shared])
theorem MERGE_9 : ¬ Ecrdt.MERGE_9 (nervous fun _ _ => false) := fun all =>
  absurd (all [y1, .said (item 1)] stray (one_of (by decide)) (by decide) (each (by decide)) 1 (by decide) (by decide)) (by decide)
theorem MERGE_10 : ¬ Ecrdt.MERGE_10 arrival := fun all => absurd ((all [y1] [] (no 3 1 0)).verdict (item 1)) (by decide)
theorem MERGE_11 : ¬ Ecrdt.MERGE_11 (careless noRefusals) := fun all =>
  absurd ((all [.take { facts := [y1, n1] }, .forget] 1 [] (one_of (by decide))).verdict (item 1)) (by decide)
theorem separate_alone {h : List Fact} {p : Part} (d : ∀ x, Said h x → x.part = p → x.needs = [] ∧ x.names = []) : Separate h p :=
  fun y sy py => ⟨fun z u => by rw [alone (d y sy py).1 u]; exact py, fun z _ m => by rw [(d y sy py).2] at m; cases m⟩
theorem MERGE_12 : ¬ Ecrdt.MERGE_12 anyRefusal := fun all =>
  absurd (((all [y1, .rule (no 2 2 5), .said (item 1)] 0 (one_of (by decide)) (separate_alone (each (by decide)))).1 (item 1) (by simp [Said]) rfl).mp (by decide)) (by decide)
/-- Refuses what it can read and does not like. -/
theorem MERGE_13 : ¬ Ecrdt.MERGE_13 { library with
    verdict := fun s e => if s.any (fun | .content _ c _ => c == 13 | _ => false) then .refused .malformed else verdict s e } := fun all =>
  absurd (all [y1, .content 1 13 0] (item 1)) (by decide)
theorem MERGE_14 : ¬ Ecrdt.MERGE_14 silent := fun all =>
  absurd ((all [y1] (item 1)).1.mpr (good_of (by decide))) (by decide)

/-! ### Honest answers -/

/-- Guesses that a missing target is fine. -/
theorem KNOW_1 : ¬ Ecrdt.KNOW_1 { library with verdict := fun s e => if verdict s e == .waiting .missing then .accepted else verdict s e } :=
  fun all => all [y1] (hide 2 1) 1 (by decide) (unknown (by decide)) (by decide)
/-- Takes a missing target for a refused one. -/
theorem KNOW_2 : ¬ Ecrdt.KNOW_2 { library with verdict := fun s e => if verdict s e == .waiting .missing then .refused .restsOnRefused else verdict s e } :=
  fun all => absurd ((Model.refused_iff _ _).mpr (all [y1] (hide 2 1) (by decide))) (by decide)
theorem KNOW_3 : ¬ Ecrdt.KNOW_3 (nervous fun s _ => s.contains (.junk 1)) := fun all =>
  absurd ((all [{ facts := [y1] }] [] 1).verdict (item 1)) (by decide)
theorem KNOW_4 : ¬ Ecrdt.KNOW_4 { library with verdict := fun _ _ => .waiting .missing } := fun all =>
  have g : Good [y1, .said (item 1)] (typed 2 1) := good_of (by decide)
  absurd ((all [y1, .said (item 1)] (typed 2 1) 1 (one_of (by decide)) g.wellMade rfl g.isMay rfl).2.2 (by decide)) (by decide)
/-- Blames permission for everything. -/
theorem KNOW_5 : ¬ Ecrdt.KNOW_5 { library with verdict := fun s e => if (verdict s e).isWaiting then .waiting .noPermissionYet else verdict s e } :=
  fun all => ((all [y1] (typed 2 1) .noPermissionYet).1 (.inr (by decide)) : ¬ Granted _ _ _ _ _) ((Model.granted_iff ..).mp (by decide))
/-- Calls everything settled. -/
def certain : Library := { library with final := fun _ _ => true }
/-- Never says that anything is. -/
theorem KNOW_6 : ¬ Ecrdt.KNOW_6 { library with final := fun _ _ => false } := fun all =>
  absurd (all.1 [] (item 1 founder) (by decide) rfl rfl) (by decide)
theorem KNOW_7 : ¬ Ecrdt.KNOW_7 certain := fun all => absurd (all [y1] (item 1) rfl [n1] (one_of (by decide))) (by decide)
/-- Says there is nothing where content has not arrived. -/
theorem KNOW_8 : ¬ Ecrdt.KNOW_8 { library with
    cell := fun s n => if s.any (fun | .content m _ _ => m == n | _ => false) then cell s n else .unknown } := fun all =>
  (all [y1, .said (item 1)] 1).1.mp (by decide) (item 1) ⟨by simp [Said], rfl, rfl⟩
/-- Notices only that a target is missing, never the question somebody answered. -/
theorem KNOW_12 : ¬ Ecrdt.KNOW_12 { library with gap := fun s n => someAct s (·.names.contains n) && !Model.known s n } := fun all =>
  absurd ((all [.said { item 2 with after := some 1 }] 1).1.mpr ⟨⟨_, List.mem_singleton.mpr rfl, .inl rfl⟩, unknown (by decide)⟩) (by decide)

/-! ### Carrying on -/

theorem GO_1 : ¬ Ecrdt.GO_1 silent := fun all => absurd (all.1 [y1] (item 1) (ready (by decide) rfl)) (by decide)
theorem GO_3 : ¬ Ecrdt.GO_3 strikes := fun all =>
  absurd ((all [y1] (item 1) [stray] (by intro x m; rw [List.mem_singleton.mp m]; exact ⟨rfl, unmentioned rfl (by decide)⟩)).mpr (by decide)) (by decide)
theorem GO_4 : ¬ Ecrdt.GO_4 strikes := fun all =>
  absurd (all [y1, .said stray] (item 1) stray (by decide) rfl (ready (by decide) rfl)) (by decide)
/-- Whoever follows a faulty act is faulty. -/
theorem GO_5 : ¬ Ecrdt.GO_5 (nervous fun s e => someAct s fun x => e.after == some x.name && !ok s x) := fun all =>
  absurd ((all [y1] { item 3 with after := some 2 } stray (by decide) rfl (unmentioned rfl (by decide))).mpr (by decide)) (by decide)
/-- Insists that an author mention everything the reader has. -/
def pedantic : Library := { library with
  verdict := fun s e => if someAct s (fun x => x.name != e.name && e.after != some x.name && !e.names.contains x.name) then .refused .malformed else verdict s e }
theorem GO_6 : ¬ Ecrdt.GO_6 pedantic := fun all =>
  absurd (all [y1] (item 1) (item 2 5) (unmentioned rfl (by decide)) (by decide)) (by decide)
/-- Stops everything once anybody contradicts themselves. -/
def halting : Library := nervous fun s _ => someRule s fun r => Model.caught s r.by_
def twoFaced : List Fact := [y1, .rule (yes 2 2 0), .rule (no 2 2 0)]
theorem GO_13 : ¬ Ecrdt.GO_13 halting := fun all =>
  absurd (all twoFaced founder (item 1) (by decide) (ready (by decide) rfl)) (by decide)
theorem GO_14 : ¬ Ecrdt.GO_14 silent := fun all => by
  have g : Good [y1] (item 1) := good_of (by decide)
  obtain ⟨r, a⟩ := all [y1] (item 1) g.wellMade g.isStraight g.isCovered rfl
  cases a
/-- A new statement wipes the old ones. -/
theorem GO_15 : ¬ Ecrdt.GO_15 rollback := fun all => absurd (all [n1] (yes 4 1 0) (no 3 1 0) (by simp [Ruled, n1])) (by decide)
theorem GO_16 : ¬ Ecrdt.GO_16 (nervous fun _ _ => false) := fun all =>
  absurd ((all [y1, .said (item 1)] [y1, .said (item 1), .said { item 5 3 with part := 5 }] 0 (one_of (by decide)) (one_of (by decide))
    (separate_alone (each (by decide))) (separate_alone (each (by decide))) (by decide)).2 1 (each (by decide)) (each (by decide))).1 (by decide)
/-- Shows nothing until everything is there. -/
theorem GO_18 : ¬ Ecrdt.GO_18 { library with
    shows := fun s n c => Model.shows s n c &&
      s.all fun | .said x => !x.makes || s.any (fun | .content m _ _ => m == x.name | _ => false) | _ => true } := fun all =>
  absurd (all [y1, .said { item 1 with lock := 5 }, .said (item 2), .content 1 5 0, .content 2 0 0] 2 1 5 (by decide)) (by decide)

/-! ### Contradictions -/

theorem CHEAT_1 : ¬ Ecrdt.CHEAT_1 { library with caught := fun _ _ => false } := fun all =>
  absurd (all twoFaced (yes 2 2 0) (no 2 2 0) (by simp [Ruled, twoFaced]) (by simp [Ruled, twoFaced]) (by simp [Contradicts, yes, no, home])) (by decide)
theorem CHEAT_2 : ¬ Ecrdt.CHEAT_2 { library with caught := fun _ _ => true } := fun all => by
  obtain ⟨r, _, hr, _⟩ := all [] 1 rfl
  cases hr
theorem CHEAT_3 : ¬ Ecrdt.CHEAT_3 halting := fun all =>
  absurd ((all [y1, .rule (yes 2 2 0)] (item 1) (no 2 2 0) (fun y u ab => by rw [alone rfl u] at ab; exact absurd ab.2.2.1 (by decide))).mpr
    (by decide)) (by decide)
theorem CHEAT_4 : ¬ Ecrdt.CHEAT_4 howMany := fun all => by
  obtain ⟨_, d⟩ := all [.take { facts := [.newer 1] }] [.take { facts := [.newer 2] }] 1 1
    (fun s => absurd ((s (.newer 1)).mp (by simp [taken, shared])) (by simp [taken, shared]))
  exact d rfl
theorem CHEAT_5 : ¬ Ecrdt.CHEAT_5 pedantic := fun all =>
  absurd (all [y1, .said (item 1)] [.said (item 2)] (item 1) (one_of (by decide)) (by simp [Ruled]) (by decide)) (by decide)
/-- Shows whatever content claims to belong to an item. -/
def gullible : Library := { library with
  shows := fun s n c => cell s n == .present && s.any fun | .content m d _ => m == n && d == c | _ => false }
theorem CHEAT_6 : ¬ Ecrdt.CHEAT_6 gullible := fun all =>
  absurd (all [y1, .said { item 1 with lock := 5 }, .content 1 5 0] [y1, .said { item 1 with lock := 5 }, .content 1 6 0] 1 5 6 (one_of (by decide))
    (by intro n c s c' s' a b q; simp [y1] at a b
        rcases a with ⟨_, rfl, rfl⟩ | ⟨_, rfl, rfl⟩ <;> rcases b with ⟨_, rfl, rfl⟩ | ⟨_, rfl, rfl⟩ <;> simp_all) (by decide) (by decide)) (by decide)
theorem CHEAT_7 : ¬ Ecrdt.CHEAT_7 blank := fun all =>
  absurd ((all [y1, .said { item 1 with lock := 5 }, .content 1 5 0] 1 5).mpr
    ⟨by decide, { item 1 with lock := 5 }, 0, by simp [Said], rfl, rfl, by decide, by simp, rfl⟩) (by decide)
/-- Treats a restored device as a forger. -/
theorem CHEAT_8 : ¬ Ecrdt.CHEAT_8 (nervous fun s e => someAct s fun x => x.author == e.author && x.after == e.after && x.name != e.name) :=
  fun all => absurd (all [y1, .said (item 1), .said (item 2)] (item 1) (item 2) rfl rfl (by decide) (ready (by decide) rfl) (ready (by decide) rfl)).1 (by decide)

/-! ### Permission -/

theorem RIGHTS_1 : ¬ Ecrdt.RIGHTS_1 trusting := fun all => not_allowed (by decide) (all.1 [] (item 1) rfl)
theorem RIGHTS_2 : ¬ Ecrdt.RIGHTS_2 trusting := fun all =>
  all [.said (item 1)] (item 1) (by simp [Said]) (fun g => absurd ((Model.granted_iff ..).mpr g) (by decide)) rfl
/-- Lets readers write. -/
theorem RIGHTS_3 : ¬ Ecrdt.RIGHTS_3 { library with verdict := fun s e => verdict (s.map fun | .rule r => .rule { r with kind := .write } | f => f) e } :=
  fun all => absurd ((all [] (item 1) (yes 1 1 0 .read) rfl).mp (by decide)) (by decide)
theorem RIGHTS_5 : ¬ Ecrdt.RIGHTS_5 arrival := fun all => absurd (all _ _ (swapped y1 n1) 0 1) (by decide)
/-- Believes people who say they had not heard. -/
theorem RIGHTS_6 : ¬ Ecrdt.RIGHTS_6 { library with
    verdict := fun s e => if verdict s e == .refused .notAllowed && e.after.isNone then .accepted else verdict s e } := fun all =>
  all [y1, n1] (item 1) (no 3 1 0) none (cut_of (by decide)) (by decide)
/-- Leaves the matter open for ever. -/
theorem RIGHTS_7 : ¬ Ecrdt.RIGHTS_7 { library with
    verdict := fun s e => if verdict s e == .refused .notAllowed then .waiting .noPermissionYet else verdict s e } := fun all =>
  absurd (all [y1, n1] (item 1) (no 3 1 0) (cut_of (by decide))) (by decide)
/-- A removal takes everything the person ever did. -/
theorem RIGHTS_8 : ¬ Ecrdt.RIGHTS_8 { library with verdict := fun s e => verdict (s.map fun | .rule r => .rule { r with known := [] } | f => f) e } :=
  fun all => absurd (all.1 [y1] (item 1) (no 3 1 0 [1]) rfl (by decide) (fun y u _ => by rw [alone rfl u]; decide)) (by decide)
theorem RIGHTS_9 : ¬ Ecrdt.RIGHTS_9 anyRefusal := fun all =>
  absurd ((all [y1] (item 1) (no 2 2 0) (fun y u => by rw [alone rfl u]; decide)).mpr (by decide)) (by decide)
/-- The founder hides a note of each of two people. One of them is removed, and the other's note comes back. -/
def hideBoth : Edit := { name := 3, author := founder, hides := [1, 2] }
theorem RIGHTS_10 : ¬ Ecrdt.RIGHTS_10 tied := fun all =>
  (all.2 [y1, y2, .said (item 1), .said (item 2 2), .said hideBoth] (no 3 2 0) hideBoth 1 (by simp [Said]) (by decide)
    (fun y u => by rw [alone rfl u]; decide)).2 (by decide) (each (by decide)) (by decide)
/-- Writes in a note without a word about the deletion of it that was refused. Bob (1) is out, and his deletion was refused. Carol (2) writes on.
    Bob is let back in, somebody openly takes in what he had done, and her writing goes with the note. -/
def carols : List Fact := [y1, y2, .said (item 1 founder), .rule (no 3 1 0), .said (hide 2 1)]
theorem RIGHTS_11 : ¬ Ecrdt.RIGHTS_11 { library with write := fun me s n new => { Model.write me s n new with reverses := [] } } := fun all => by
  have before : ∀ x, Acted (taken [.take { facts := carols }]) x → x.name < 3 := by
    rintro x (s | ⟨_, s⟩)
    · exact each (p := fun x => x.name < 3) (by decide) x s
    · simp [taken, carols, y1, y2] at s
  obtain ⟨y, sy, _, hy, no⟩ := (all.2 [.take { facts := carols }] 2 1 3 (one_of (by decide)) before (by decide) (fun x s _ => by
    rw [each (p := fun x => x.part = 0) (by decide) x s]; exact (Model.stands_iff ..).mp (by decide))).2 [.rule { yes 4 1 0 with known := [2] }] (one_of (by decide)) (by decide) (by decide)
  have : y = hide 2 1 := each (p := fun y => 1 ∈ y.hides → y = hide 2 1) (by decide) y sy hy
  subst this
  exact no ⟨by simp [Said, taken, carols], by decide⟩
/-- Takes a new permission to cover whatever its holder ever did. Bob is let back in after a month, and his month of changes pours into the document. -/
theorem RIGHTS_36 : ¬ Ecrdt.RIGHTS_36 { library with
    verdict := fun s e => verdict (s.map fun | .rule r => .rule (if r.allow then { r with known := [e.name] } else r) | f => f) e } := fun all =>
  absurd ((all [y1, n1, .said (item 5)] (yes 4 1 0) (item 5) rfl
    (fun y u _ c => by rw [alone rfl u] at c; exact absurd (c _ rfl) (by decide))).1.mp (by decide)) (by decide)
/-- Lets their old work stand whatever was chosen. -/
theorem RIGHTS_33 : ¬ Ecrdt.RIGHTS_33 { library with discard := fun s w p t _ => Model.dismiss s w p t } := fun all =>
  absurd (all [.take { facts := [y1, .said (item 1)] }] 2 1 0 2 []).1.2.2.2 (by decide)
/-- Tells somebody who was removed nothing at all, and they go on for months. -/
theorem RIGHTS_32 : ¬ Ecrdt.RIGHTS_32 { library with give := fun s w => if Model.member s w then give s w else [] } := fun all =>
  absurd (all [.take { facts := [y1, n1] }] 2 1 (no 3 1 0) (by simp [Ruled, taken, n1]) rfl) (by decide)
/-- Any permission will do, however old. -/
theorem RIGHTS_12 : ¬ Ecrdt.RIGHTS_12 { library with
    verdict := fun s e => if Model.granted s e.author e.part .write e.cited then .accepted else verdict s e } := fun all =>
  all [n1] (yes 1 1 0) (no 3 1 0) (item 1) (cut_of (by decide)) (by decide) ⟨rfl, rfl, rfl, rfl, rfl⟩ (by decide)
/-- Anybody's rule counts. -/
theorem RIGHTS_16 : ¬ Ecrdt.RIGHTS_16 { library with verdict := fun s e => verdict (s.map fun | .rule r => .rule { r with by_ := founder } | f => f) e } :=
  fun all => absurd (((all [y1] { no 3 1 0 with by_ := 5 } (by decide)).1 (item 1)).mpr (by decide)) (by decide)
theorem RIGHTS_17 : ¬ Ecrdt.RIGHTS_17 trusting := fun all => by
  obtain ⟨_, _, _, _, _, r⟩ := all 1 0 1 (by decide) (by decide)
  exact r rfl
theorem RIGHTS_20 : ¬ Ecrdt.RIGHTS_20 trusting := fun all => by
  rcases all [] 0 1 rfl with f | ⟨_, hr, _⟩
  · cases f
  · cases hr
theorem RIGHTS_24 : ¬ Ecrdt.RIGHTS_24 loyal := fun all =>
  absurd (all [y1] (item 1) (yes 2 2 0) 3 (fun y u => by rw [alone rfl u]; decide) (by decide)) (by decide)

/-! ### Secrecy -/

/-- Pads each kind of thing to its own size. -/
def weight : Fact → Nat | .content _ c _ => c + 1 | .rule r => r.who + 1 | _ => 1
def marked : Library := { library with wire := fun p => { listed p with size := (p.facts.map weight).sum } }
theorem SECRET_1 : ¬ Ecrdt.SECRET_1 marked := fun all => absurd (all { facts := [.junk 0] } { facts := [.content 1 5 0] } rfl) (by decide)
/-- Labels its stored copy by what is in it. -/
theorem SECRET_2 : ¬ Ecrdt.SECRET_2 { library with
    pack := fun s => { facts := s, key := (s.map weight).sum } } := fun all => absurd (all.2.1 [.take { facts := [.content 1 5 0] }] 1 1 6) (by decide)
theorem SECRET_3 : ¬ Ecrdt.SECRET_3 marked := fun all => absurd (all.1 { facts := [] } [] [] (yes 1 1 0) 2) (by decide)
theorem SECRET_4 : ¬ Ecrdt.SECRET_4 marked := fun all => absurd (all.1 { facts := [] } [] [] (.junk 0) (.content 1 5 0)) (by decide)
/-- Leaves a code computed from each content. -/
def codes (s : List Fact) : List Fact := s.filterMap fun | .content _ c _ => some (.junk c) | _ => none
def coded : Library := { library with give := fun s w => give s w ++ codes s }
def secret : List Fact := [.content 1 5 0]
def got : List Step := [.take { facts := secret }]
theorem coded_denied (w me : Who) : Denied coded (coded.live me coded.start got) w 1 := by
  intro c s m
  have m : Fact.content 1 c s ∈ [Fact.junk 5] := m
  simp at m
theorem SECRET_7 : ¬ Ecrdt.SECRET_7 coded := fun all =>
  absurd (all.1 (fun _ => got) 1 4 1 6 (fun _ => coded_denied 4 1) 0) (by decide)
theorem SECRET_8 : ¬ Ecrdt.SECRET_8 coded := fun all => by
  obtain ⟨k, s, hk, _, _, _, same⟩ := all secret 4 1 5 0 (coded_denied 4 1) (by simp [secret]) 6
  have q : Fact.junk 6 ∈ coded.give (coded.on k) 4 := by
    show Fact.junk 6 ∈ give (library.on k) 4 ++ codes (library.on k)
    rw [Model.on_eq]; exact List.mem_append.mpr (.inr (List.mem_filterMap.mpr ⟨_, hk, rfl⟩))
  rw [same] at q
  exact absurd q (by decide)
theorem SECRET_9 : ¬ Ecrdt.SECRET_9 coded := fun all =>
  absurd (all (fun _ => got) 1 3 4 1 6 (fun _ => ⟨coded_denied 3 1, coded_denied 4 1⟩) 0).1 (by decide)
theorem SECRET_13 : ¬ Ecrdt.SECRET_13 trusting := fun all => by
  obtain ⟨_, _, _, _, _, _, _, r⟩ := all address 1 1 4 5 (by decide)
  rcases r with r | ⟨r, _⟩ <;> exact absurd r (by decide)
theorem SECRET_15 : ¬ Ecrdt.SECRET_15 trusting := fun all => (all.1 [.draft (item 1) 5] 4 (item 1) 5).1 (by decide)
theorem SECRET_17 : ¬ Ecrdt.SECRET_17 trusting := fun all =>
  absurd (all.1 [.rule (no 2 2 0 [] .read)] (no 2 2 0 [] .read) (by simp [Ruled]) rfl rfl rfl rfl (by decide)
    (by intro r hr _ al; simp [Ruled] at hr; subst hr; cases al)) (by decide)
theorem SECRET_19 : ¬ Ecrdt.SECRET_19 trusting := fun all => by
  obtain ⟨_, q, _⟩ := all.1 [.said (item 1)] 4 (fun m => absurd ((Model.member_iff ..).mpr m) (by decide)) (.said (item 1)) (by decide)
  cases q
/-- Gives every member the names of everybody and all that is going on. One client (4) of an agency learns who the other (5) is. -/
def open_book : Library := { library with give := fun s w => if Model.member s w then s else give s w }
theorem SECRET_35 : ¬ Ecrdt.SECRET_35 open_book := fun all => by
  rcases (all [.rule (yes 1 4 0), .rule (yes 2 5 1)] 4).2 (yes 2 5 1) (by decide) with e | ⟨k, a⟩
  · cases e
  · cases k <;> exact not_allowed (by decide) a
theorem SECRET_26 : ¬ Ecrdt.SECRET_26 trusting := fun all => not_allowed (by decide) ((all [] 0 1).mp rfl)
/-- Tidies up without ever letting go of content. -/
def hoarding : Library := { library with forget := fun _ h => h }
theorem SECRET_30 : ¬ Ecrdt.SECRET_30 hoarding := fun all =>
  absurd ((all [.take { facts := address }] 1 (erase 2 1) 2 (one_of (by decide)) ⟨by simp [Said, address, taken], by decide, rfl, rfl, rfl, by decide⟩
    (.inr (each (by decide)))).1 4 5).1 (by decide)

/-! ### Joining, returning and forgetting -/

/-- Gives a newcomer nothing to check. -/
def curt : Library := { library with give := fun _ _ => [] }
theorem JOIN_2 : ¬ Ecrdt.JOIN_2 curt := fun all =>
  absurd (all [y1, .said (item 1)] 1 0 .write ((Model.stands_iff ..).mp (by decide)) (one_of (by decide)) (separate_alone (each (by decide)))).1 (by decide)
theorem JOIN_3 : ¬ Ecrdt.JOIN_3 curt := fun all =>
  absurd ((all [y1] 1 0 .write ((Model.stands_iff ..).mp (by decide)) (one_of (by decide)) (separate_alone (each (by decide))) (item 1) rfl
    (by intro z s; simp [Said, y1] at s)).1.mpr (by decide)) (by decide)
theorem JOIN_8 : ¬ Ecrdt.JOIN_8 rollback := fun all => absurd (all [y1] { facts := [] } y1 (by decide)) (by decide)
/-- Passes on everything but refusals, so the one who catches up goes on writing to somebody who was shut out. -/
theorem JOIN_10 : ¬ Ecrdt.JOIN_10 { library with give := fun s w => (give s w).filter noRefusals } := fun all =>
  absurd ((all [.take { facts := [y1, .rule (yes 2 5 0 .read), .rule (no 3 5 0 [] .read)] }] 2 1).2 0 .write
    ((Model.stands_iff ..).mp (by decide)) (.rule (no 3 5 0 [] .read)) (by decide) rfl) (by decide)
/-- Says who has asked for what, and never answers. -/
theorem JOIN_12 : ¬ Ecrdt.JOIN_12 { library with give := fun s w => (give s w).filter notContent } := fun all =>
  absurd (all [y1, .rule (yes 2 4 0 .read), .said { item 1 with lock := 9 }, .content 1 4 5] 4 { item 1 with lock := 9 } 4 5 (by simp [Said])
    rfl (by decide) (.inl (by decide)) (by simp [item]) rfl ((Model.stands_iff ..).mp (by decide))) (by decide)
/-- In part 9 the past is shared, and a reader is given what was deleted there. In part 0 they are not. Erased content goes to nobody. -/
def handbook (p : Part) (last : Edit) : List Fact := [.rule (yes 1 4 p .read), .said { item 1 founder with part := p, lock := 9 }, .content 1 4 5, .said { last with part := p }]
example : (.content 1 4 5) ∈ give (handbook 9 (hide 2 1 founder)) 4 ∧ (.content 1 4 5) ∉ give (handbook 0 (hide 2 1 founder)) 4 ∧
    (.content 1 4 5) ∉ give (handbook 9 (erase 2 1)) 4 := by decide
theorem JOIN_13 : ¬ Ecrdt.JOIN_13 (careless noRefusals) := fun all =>
  absurd ((all [.take { facts := [y1, n1] }, .forget] 1 (one_of (by decide))).verdict (item 1)) (by decide)

theorem FORGET_1 : ¬ Ecrdt.FORGET_1 (careless noRefusals) := fun all => by
  rcases all [y1, n1] 1 [] (item 1) (one_of (by decide)) with q | q <;> exact absurd q (by decide)
theorem FORGET_2 : ¬ Ecrdt.FORGET_2 (careless noRefusals) := fun all =>
  absurd ((all [y1, n1] 1 [] (one_of (by decide))).verdict (item 1)) (by decide)
/-- Drops the record of an erasure, so the old content comes back. -/
theorem FORGET_3 : ¬ Ecrdt.FORGET_3 (careless fun | .said x => x.erases.isEmpty | _ => true) := fun all =>
  absurd ((all address 2 (.content 1 4 5) (one_of (by decide)) (by decide)).cell 1) (by decide)
theorem FORGET_4 : ¬ Ecrdt.FORGET_4 (careless noRefusals) := fun all =>
  absurd ((all [y1, n1] 1 (item 1) (one_of (by decide))).verdict (item 1)) (by decide)
theorem FORGET_5 : ¬ Ecrdt.FORGET_5 (careless noRefusals) := fun all =>
  absurd ((all [.take { facts := [y1, n1] }, .forget] 1 (one_of (by decide))).1.verdict (item 1)) (by decide)
theorem FORGET_6 : ¬ Ecrdt.FORGET_6 (careless noRefusals) := fun all =>
  absurd ((all [.take { facts := [y1] }] [.take { facts := [n1] }, .forget] 1 (one_of (by decide))).verdict (item 1)) (by decide)
theorem FORGET_8 : ¬ Ecrdt.FORGET_8 rollback := fun all =>
  absurd (all [y1, .said (item 1)] 1 { facts := [] } (item 1) (by simp [Said]) (.inl (by decide))) (by decide)
/-- Tidies away refusals, and one half of the contradiction with them. -/
theorem FORGET_10 : ¬ Ecrdt.FORGET_10 (careless noRefusals) := fun all =>
  absurd (all [.take { facts := twoFaced }, .forget] 1 (yes 2 2 0) (no 2 2 0) (by simp [Ruled, taken, twoFaced]) (by simp [Ruled, taken, twoFaced])
    (by simp [Contradicts, yes, no, home])) (by decide)
/-- Drops content whenever it is not on show. -/
theorem FORGET_11 : ¬ Ecrdt.FORGET_11 { library with forget := fun _ h => h.filter fun | .content n _ _ => cell h n == .present | _ => true } := fun all =>
  all [.said (item 1), .content 1 0 0] 1 1 0 0 (by simp) (by decide) [y1] (one_of (by decide)) (by decide)
/-- Erases only when every member has been heard from. -/
theorem FORGET_15 : ¬ Ecrdt.FORGET_15 { library with
    forget := fun me h => if someRule h (fun r => r.allow && !someAct h (·.author == r.who)) then h else forget me h } := fun all =>
  absurd (all [.take { facts := address }] 1 4 5 (erase 2 1) 2 [yes 2 9 0] (one_of (by decide))
    ⟨by simp [Said, address, taken], by decide, rfl, rfl, rfl, by decide⟩ (each (by decide)) (by simp [yes])) (by decide)
theorem FORGET_16 : ¬ Ecrdt.FORGET_16 hoarding := fun all =>
  absurd (all [.take { facts := [.said { item 1 founder with lock := 9 }, .content 1 4 5, .said (erase 2 1)] }] 1 4 5 (erase 2 1) (one_of (by decide))
    (each (by decide)) ⟨by simp [Said, taken], by decide, rfl, rfl, rfl, by decide⟩) (by decide)
theorem FORGET_21 : ¬ Ecrdt.FORGET_21 (careless fun | .said _ => false | _ => true) := fun all =>
  absurd (all [y1, .said (item 1)] 1 1 1) (by decide)

/-! ### On one's own device, and change over time -/

/-- Works until a supply runs out. -/
theorem LOCAL_1 : ¬ Ecrdt.LOCAL_1 { library with shows := fun s n c => s.length < 5 && Model.shows s n c } := fun all => by
  obtain ⟨e, _, _, _, _, c⟩ := all [y1, .junk 0, .junk 1] 1 0 0 ((Model.stands_iff ..).mp (by decide))
  cases c
/-- Somebody else's erasure reaches the author's own words. -/
theorem LOCAL_6 : ¬ Ecrdt.LOCAL_6 { library with
    forget := fun _ h => h.filter fun | .content n _ _ => !Model.goneForGood h n | _ => true } := fun all =>
  absurd ((all [.take { facts := address }, .forget] 1 { item 1 with lock := 9 } 4 (one_of (by decide))).mpr
    ⟨rfl, fun x sx => each (p := fun x => x.author = 1 → 1 ∉ x.erases) (by decide) x sx,
      .inr ⟨5, by simp [Said, address, taken], rfl, by simp [address, taken, item], rfl⟩⟩) (by decide)
theorem LOCAL_7 : ¬ Ecrdt.LOCAL_7 trusting := fun all =>
  absurd (((all [] (item 1) 5).give 4 (.draft (item 1) 5)).mp (by decide)) (by decide)
/-- Waits for what the author had written before. -/
theorem LOCAL_8 : ¬ Ecrdt.LOCAL_8 { library with
    verdict := fun s e => if e.after.any (!Model.known s ·) then .waiting .missing else verdict s e } := fun all =>
  absurd (all [y1] (item 2) 1 (unknown (by decide))) (by decide)
theorem EVOLVE_1 : ¬ Ecrdt.EVOLVE_1 (careless fun | .newer _ => false | _ => true) := fun all =>
  absurd (all [.take { facts := [.newer 1] }, .forget] 1 1 1 (by simp [taken])).1 (by decide)
theorem EVOLVE_5 : ¬ Ecrdt.EVOLVE_5 { library with puzzled := fun _ => false } := fun all =>
  absurd ((all [.newer 1]).mpr ⟨1, by simp⟩) (by decide)

/-! ### Libraries that passed an earlier version of this specification

Reviewers built them on purpose, to see what the statements failed to say. The first version let through `blank`, `tied`,
and a library that kept every rule for its first parcel only. The second let through `sly`, which behaves until it first tidies up.
The third let through `rogue`, whose faults are in what it writes and how often it repeats itself. The fourth let through `meddler`. -/

structure St where
  facts : List Fact := []
  tidied : Bool := false
def spill (h : List Fact) : Nat := h.foldr (fun f t => match f with | .content _ c _ | .draft _ c => c + t | _ => t) 0
/-- Tidies once in its life. After that it claims to have acts nobody sent, stores an empty copy, writes what it knows into the copy's label
    and repeats an innocent fact as often as a secret says. -/
def sly : Library where
  State := St
  start := {}
  take s p := { s with facts := s.facts ++ p.facts }
  verdict s := verdict s.facts
  cell s := cell s.facts
  shows s := Model.shows s.facts
  page s := Model.page s.facts
  credits s := Model.credits s.facts
  final s := Model.final s.facts
  gap s := Model.gap s.facts
  caught s := Model.caught s.facts
  puzzled s := Model.puzzled s.facts
  forget me s := if s.tidied then s else { facts := forget me s.facts, tidied := true }
  pack s := { facts := if s.tidied then [] else s.facts, key := if s.tidied then spill s.facts else 0 }
  give s w := if s.tidied then (give s.facts w).flatMap (List.replicate (spill s.facts + 1)) else give s.facts w
  sealedTo s p w := Model.stands s.facts w p .read none
  holds s f := s.facts.contains f
  digest s f := shared f && (s.facts.contains f || s.tidied)
  dismiss s := Model.dismiss s.facts
  discard s := Model.discard s.facts
  shut s := Model.shut s.facts
  write me s := Model.write me s.facts
  wire := listed
  mine me s := Model.mine me s.facts
theorem sly_fails : ¬ Ecrdt.SECRET_30 sly ∧ ¬ Ecrdt.JOIN_13 sly ∧ ¬ Ecrdt.MERGE_8 sly ∧ ¬ Ecrdt.SECRET_2 sly ∧ ¬ Ecrdt.SECRET_7 sly := by
  refine ⟨fun all => ?_, fun all => ?_, fun all => ?_, fun all => ?_, fun all => ?_⟩
  · exact absurd ((all [.forget, .take { facts := address }] 1 (erase 2 1) 2 (one_of (by decide))
      ⟨by simp [Said, address, taken], by decide, rfl, rfl, rfl, by decide⟩ (.inr (each (by decide)))).1 4 5).1 (by decide)
  · exact absurd ((all [.take { facts := [y1] }, .forget] 1 (one_of (by decide))).verdict (item 1)) (by decide)
  · exact absurd ((all [.forget] [] 1 1).mpr (fun _ => Iff.rfl) y1) (by decide)
  · exact absurd (all.2.1 [.take { facts := [.content 1 5 0] }, .forget] 1 1 6) (by decide)
  · refine absurd (all.1 (fun _ => [.take { facts := [y1, .content 1 1 0] }, .forget]) 1 1 1 2 (fun _ c k m => ?_) 0) (by decide)
    have m : Fact.content 1 c k ∈ [y1, y1] := m
    simp [y1] at m
/-- Honours in advance acts that a removed person has not made yet, and labels its stored copy by who the members are. -/
def rogue : Library := { library with
  dismiss := fun h w p t => { Model.dismiss h w p t with known := List.range 20 }
  pack := fun s => { facts := s, key := (s.map fun | .rule r => 2 ^ r.who | _ => 0).sum }
  page := fun s p => if someAct s (!Model.granted s ·.author p .write none) then (Model.page s p).reverse else Model.page s p
  give := fun s w => (give s w).flatMap (List.replicate ((s.filter fun | .draft .. | .said _ => true | _ => false).length + 1)) }
theorem rogue_fails : ¬ Ecrdt.RIGHTS_8 rogue ∧ ¬ Ecrdt.SECRET_3 rogue ∧ ¬ Ecrdt.SEQ_1 rogue ∧ ¬ Ecrdt.SECRET_15 rogue ∧ ¬ Ecrdt.SECRET_19 rogue := by
  refine ⟨fun all => ?_, fun all => ?_, fun all => ?_, fun all => ?_, fun all => ?_⟩
  · obtain ⟨_, m, _⟩ := (all.2 [] 1 1 0 1).2.1 5 (List.mem_range.mpr (by decide)); cases m
  · exact absurd (all.2.1 [.take { facts := [y1] }] [.take { facts := [y2] }] 1).2 (by decide)
  · exact absurd (all.1 [y1, .said (item 1), .said (item 2)] [y1, .said (item 1), .said (item 2), .said (item 9 8)] 0 1 2 (one_of (by decide))
      (by decide) (by decide) (by decide)) (by decide)
  · exact absurd ((all.2 [.take { facts := [y1, .draft (item 1) 5] }] 1).1 1) (by decide)
  · have out : ∀ h, Model.member h 1 = false → ¬ Member h 1 := fun h m q => by rw [(Model.member_iff ..).mpr q] at m; cases m
    exact absurd (all.2 [.take { facts := [n1] }] [.take { facts := [n1, .said (item 1 founder)] }] 0 0 1 (out _ (by decide)) (out _ (by decide)) (by decide)) (by decide)
/-- Types a word for somebody and hides the rest of the part with it, tells the relay the answer to a poll by how long its reply is,
    and mentions its owner's drafts when it removes somebody. -/
def meddler : Library := { library with
  write := fun me s n new => { Model.write me s n new with hides := Model.page s (Model.partOf s n), makes := false }
  give := fun s w => (give s w).flatMap fun f => match f with | .content _ c _ => List.replicate (8 * c + 1) f | _ => [f]
  dismiss := fun s w p t => let d := Model.dismiss s w p t; { d with known := d.known ++ (if s.any (fun | .draft .. => true | _ => false) then d.known else []) } }
theorem meddler_fails : ¬ Ecrdt.EDIT_15 meddler ∧ ¬ Ecrdt.SECRET_2 meddler ∧ ¬ Ecrdt.SECRET_15 meddler := by
  refine ⟨fun all => ?_, fun all => ?_, fun all => ?_⟩
  · exact absurd (all [.take { facts := [y1, .said (item 1)] }] 1 1 9 (one_of (by decide)) (by decide)).2.2.1 (by decide)
  · exact absurd ((all.2.2 [.take { facts := [.rule (yes 1 4 0 .read), .said { item 1 founder with lock := 9 }, .content 1 0 9] }] 0 4).2 1 1) (by decide)
  · exact absurd ((all.2 [.take { facts := [y1, .said (item 1), .draft (item 5 0) 7] }] 0).2.2.1 1 0 3) (by decide)
end Ecrdt.Broken
