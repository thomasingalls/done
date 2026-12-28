import Meets2
/-! For each requirement, a library that breaks it. Each is the model with one thing changed,
    usually a mistake somebody has really made. A statement that nothing breaks would say nothing. -/
namespace Ecrdt.Broken
open Model (library verdict cell forget give ok someAct someRule)

def y1 : Fact := .rule (yes 1 1 0)
def y2 : Fact := .rule (yes 2 2 0)
def n1 : Fact := .rule (no 3 1 0)
def y3 : Fact := .rule (yes 3 1 0 .write [1])
/-- Person 1 writes under permission 1 and person 2 under permission 2. -/
def item (n : Name) (w : Who := 1) : Edit := { name := n, author := w, permits := [w], makes := true }
def hide (n m : Name) (w : Who := 1) : Edit := { name := n, author := w, permits := [w], hides := [m] }
/-- Typing inside item `m`. -/
def typed (n m : Name) (w : Who := 1) : Edit := { name := n, author := w, permits := [w], needs := [m] }
def erase (n m : Name) : Edit := { name := n, author := founder, erases := [m] }
/-- Bringing item `m` back from the deletion `d`, and citing another permission as well. -/
def back (n d m : Name) (w : Who := 1) (more : List Name := []) : Edit := { name := n, author := w, permits := w :: more, reverses := [(d, m)] }
/-- An address somebody wrote down and the founder erased. -/
def address : List Fact := [y1, .said { item 1 with lock := 9 }, .content 1 4 5, .said (erase 2 1)]
/-- Alice (0) deleted a remark about the new editor. Dana (1) was let in without what had been deleted. -/
def remark : List Fact := [y1, .rule (yes 2 1 0 .read), .said (item 1 founder), .said (hide 2 1 founder)]
/-- Made for another document. -/
def stray : Edit := { item 2 with doc := 8 }
/-- Not well made: it claims to undo something and does not hide it. -/
def faulty : Edit := { item 2 with undoes := some 1 }

/-! ### Checking the examples by running them -/

theorem said_in {h : List Fact} {e : Edit} (d : (Model.acts h).contains e = true) : Said h e := Model.mem_acts.mp (List.contains_iff_mem.mp d)
theorem ruled_in {h : List Fact} {r : Rule} (d : (Model.rules h).contains r = true) : Ruled h r := Model.mem_rules.mp (List.contains_iff_mem.mp d)
theorem good_of {h : List Fact} {e : Edit} (v : verdict h e = .accepted) : Good h e := (Model.accepted_iff h e).mp v
theorem ready {L : Library} {h : List Fact} {e : Edit} (v : verdict h e = .accepted) (nn : e.needs = []) : Ready L h e :=
  have g := good_of v
  ⟨g.wellMade, g.isStraight, ⟨g.isMay, g.isBack⟩, g.isCovered, fun n hn => by rw [nn] at hn; cases hn⟩
def actsIn (h : List Fact) : List Edit := h.filterMap fun | .said x | .draft x _ => some x | _ => none
def distinct (h : List Fact) : Bool := (actsIn h).all fun a => (actsIn h).all fun b => a.name != b.name || a == b
theorem one_of {h : List Fact} (d : distinct h = true) : OneName h := by
  intro a b sa sb e
  have inn : ∀ x, Acted h x → x ∈ actsIn h := fun x s => List.mem_filterMap.mpr (s.elim (fun s => ⟨_, s.1, rfl⟩) fun ⟨⟨_, s⟩, _⟩ => ⟨_, s, rfl⟩)
  have p := List.all_eq_true.mp (List.all_eq_true.mp d _ (inn a sa)) _ (inn b sb)
  simpa [e] using p
theorem one_rule {h : List Fact} (d : ((Model.rules h).all fun a => (Model.rules h).all fun b => a.name != b.name || a == b) = true) : OneRule h := by
  intro a b sa sb e
  have p := List.all_eq_true.mp (List.all_eq_true.mp d _ (Model.mem_rules.mpr sa)) _ (Model.mem_rules.mpr sb)
  simpa [e] using p
/-- Checking something of every act by going through them. -/
def everyAct (h : List Fact) (p : Edit → Bool) : Bool := h.all fun | .said x => p x | _ => true
theorem each {h : List Fact} {p : Edit → Prop} [DecidablePred p] (d : everyAct h (fun x => decide (p x)) = true) : ∀ x, Said h x → p x :=
  fun _ s => of_decide_eq_true (List.all_eq_true.mp d _ s.1)
theorem everyRule_ {h : List Fact} {p : Rule → Prop} [DecidablePred p] (d : Model.everyRule h (fun r => decide (p r)) = true) : ∀ r, Ruled h r → p r :=
  fun r s => of_decide_eq_true ((Model.everyRule_iff ..).mp d r s)
theorem no_wakes {h k : List Fact} (d : Model.everyRule h (fun r => r.allow || Model.counts h r || !Model.counts k r) = true) : ¬ Wakes h k := fun ⟨r, hr, al, no, c⟩ => by
  have := (Model.everyRule_iff ..).mp d r hr
  rw [al, Bool.eq_false_iff.mpr fun x => no ((Model.counts_iff ..).mp x), (Model.counts_iff ..).mpr c] at this; cases this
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
theorem stands_in {h w p k n r} (d : Model.holding h w p k n r = true) : Stands h w p k n r := (Model.holding_iff ..).mp d
theorem not_granted {h w p k n} (a : Model.granted h w p k n = false) (b : Model.fallen h w p k n = false) : ¬ Granted h w p k n := fun g => g.elim
  (fun g => by rw [(Model.granted_iff ..).mpr g] at a; cases a) fun f => by rw [(Model.fallen_iff ..).mpr f] at b; cases b
/-- An act that rests on nothing uses the right to change its part, or to read there, only for itself. -/
theorem for_itself {h k : List Fact} {e : Edit} {w p j c} (u : Uses h k e w p j c) (nn : e.needs = []) (ne : j ≠ .manage) : c = ⟨e.name, e.permits⟩ ∧ w = e.author := by
  obtain ⟨y, uy, au, _, q, _⟩ := Model.uses_act u ne; rw [alone nn uy] at q au; cases q; exact ⟨rfl, au.symm⟩
theorem not_counts {h r} (d : Model.counts h r = false) : ¬ Counts h r := fun c => by rw [(Model.counts_iff ..).mpr c] at d; cases d
theorem concerns_not {h w r} (d : Model.about h w r = false) : ¬ Concerns h w r := fun c => by rw [Model.about_iff.mpr c] at d; cases d
/-- The founder may make any rule, from the top. -/
theorem from_top {h p past} : From h founder p 0 past := .inl ⟨rfl, rfl⟩
theorem unfollowed {h a} (d : Model.everyRule h (fun r => r.by_ == founder || !Model.goesOn r a) = true) : Unfollowed h a := fun r c g => by
  have := (Model.everyRule_iff ..).mp d r c.here
  rw [(Model.goesOn_iff ..).mpr g] at this; simpa using this
/-- The ending `d` reaches what `a` gave, whatever `a` goes on from. -/
theorem reaches_through {h a d n} (x : (Model.reaches d a a && Model.everyRule h fun b => !Model.goesOn a b || Model.reaches d a b) = true) :
    ∀ b, Through h a n b → Reaches d a b := fun b t => by
  rw [Bool.and_eq_true] at x
  refine (Model.reaches_iff ..).mp (t.elim (fun e => e ▸ x.1) fun ⟨_, c, g⟩ => ?_)
  have := (Model.everyRule_iff ..).mp x.2 b c.here
  rw [(Model.goesOn_iff ..).mpr g] at this; exact this
def freshIn (h : List Fact) (new : Name) : Bool := (actsIn h).all (decide <| ·.name < new) && Model.everyRule h (decide <| ·.name < new)
theorem fresh_of {h : List Fact} {new : Name} (d : freshIn h new = true) : Fresh h new := by
  unfold freshIn at d; rw [Bool.and_eq_true, Model.everyRule_iff] at d
  refine ⟨fun x s => of_decide_eq_true (List.all_eq_true.mp d.1 _ (List.mem_filterMap.mpr ?_)), fun r hr => of_decide_eq_true (d.2 r hr)⟩
  exact s.elim (fun s => ⟨_, s.1, rfl⟩) fun ⟨⟨_, s⟩, _⟩ => ⟨_, s, rfl⟩
/-- The endings that shut `e` out. -/
def against (h : List Fact) (e : Edit) : List Rule := (Model.rules h).filter fun d => Model.ending h e.author e.part .write d && !d.known.contains e.name
theorem against_iff {h : List Fact} {e : Edit} {d : Rule} : d ∈ against h e ↔ Against h e d := by
  unfold against Against
  rw [List.mem_filter, Model.mem_rules, Bool.and_eq_true, Model.ending_iff, Bool.not_eq_true', ← Bool.not_eq_true, List.contains_iff_mem]
  exact and_iff_right_of_imp fun x => x.1.1.here
theorem against_of {h : List Fact} {e : Edit} {d : Rule} (c : (against h e).contains d = true) : Against h e d := against_iff.mp (List.contains_iff_mem.mp c)
def cutOff (h : List Fact) (e : Edit) : Bool := e.author != founder && ((against h e).any (fun _ => true) || Model.fallen h e.author e.part .write e.cited) &&
  Model.everyRule h fun r => !(Model.counts h r && Model.concerns r e.author e.part .write && r.allow && Model.covers r e.cited) ||
    Model.everyRule h fun b => !(b == r || Model.citedBy r e.cited && Model.counts h b && Model.goesOn r b) || (against h e).any fun d => Model.reaches d r b
theorem cut_of {h : List Fact} {e : Edit} (c : cutOff h e = true) : CutOff h e := by
  unfold cutOff at c
  rw [Bool.and_eq_true, Bool.and_eq_true, bne_iff_ne, Bool.or_eq_true, List.any_eq_true, Model.fallen_iff, Model.everyRule_iff] at c
  obtain ⟨⟨nf, some_⟩, all⟩ := c
  refine ⟨nf, some_.imp (fun ⟨d, m, _⟩ => ⟨d, against_iff.mp m⟩) id, fun r b hr ab al cv tb => ?_⟩
  have := all r hr.here
  rw [(Model.counts_iff ..).mpr hr, (Model.concerns_iff ..).mpr ab, al, (Model.covers_iff ..).mpr cv] at this
  have := (Model.everyRule_iff ..).mp this b (tb.elim (fun e => e ▸ hr.here) (·.2.1.here))
  have t : (b == r || Model.citedBy r e.cited && Model.counts h b && Model.goesOn r b) = true := by
    simp only [Bool.or_eq_true, Bool.and_eq_true, beq_iff_eq, Model.citedBy_iff, Model.counts_iff, Model.goesOn_iff]; exact tb.imp id fun ⟨a, b, c⟩ => ⟨⟨a, b⟩, c⟩
  rw [t] at this
  obtain ⟨d, m, re⟩ := List.any_eq_true.mp this
  exact ⟨d, against_iff.mp m, (Model.reaches_iff ..).mp re⟩

/-- Alice (0) lets Carol (2) manage, at height 1. Carol lets Bob (1) change the part, at height 2, and he types a line. -/
def carolManages : Rule := yes 1 2 0 .manage
def bobIn : Rule := { name := 2, by_ := 2, permits := [1], level := 1, who := 1, allow := true, seat := 2, heard := [1] }
def line : Edit := { name := 5, author := 1, permits := [2], heard := [1, 2], makes := true }
def team : List Fact := [.rule carolManages, .rule bobIn, .said line]
example : verdict team line = .accepted := by decide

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
/-- Goes by numbers. Of two rules the one with the higher number is the later one, whatever its maker had heard of. -/
def numbered (s : List Fact) : List Fact := s.map fun
  | .rule r => .rule { r with heard := ((Model.rules s).map (·.name)).filter (decide <| · < r.name) }
  | f => f
def byNumber : Library := { library with verdict := fun s e => verdict (numbered s) e, sealedTo := fun s p w => Model.stands (numbered s) w p .read none }
/-- Believes what a rule says about rules before it. If a permission names a rule, and that one names an ending, the permission counts as knowing of it. -/
def secondHand (s : List Fact) : List Fact := s.map fun
  | .rule r => .rule { r with heard := r.heard ++ (Model.rules s).flatMap fun d => if r.heard.contains d.name then d.heard else [] }
  | f => f
/-- Crosses an ending off as soon as some permission names it, and then lets any permission do. Alice put Bob out on her laptop and, apart, on her phone, and
    each has let him back in. He is in, although nobody who let him in had heard of both. -/
def crossesOff : Library :=
  let open_ (s : List Fact) (w : Who) (p : Part) (k : Kind) : Bool := Model.everyRule s fun d =>
    !(Model.concerns d w p k && !d.allow) || someRule s fun r => Model.concerns r w p k && r.allow && r.heard.contains d.name
  { library with
    verdict := fun s e => if verdict s e == .refused .notAllowed && open_ s e.author e.part .write then .accepted else verdict s e
    sealedTo := fun s p w => Model.granted s w p .read none && open_ s w p .read }
def twiceOut (k : Kind) : List Fact := [.rule (yes 1 1 0 k), .rule (no 3 1 0 [] k [1]), .rule (no 4 1 0 [] k [1]), .rule (yes 5 1 0 k [1, 3]), .rule (yes 6 1 0 k [1, 4])]
/-- Whatever that person ever did there. A removal must not list all of it. -/
def everything (s : List Fact) (w : Who) (p : Part) : List Name := ((Model.acts s).filter fun x => x.author == w && x.part == p).map (·.name)
/-- Tidies up by dropping what `keep` does not keep. -/
def careless (keep : Fact → Bool) : Library := { library with forget := fun _ h => h.filter keep }
def noRefusals : Fact → Bool | .rule r => r.allow | _ => true
/-- Replaces what it had with whatever comes. -/
def rollback : Library := { library with take := fun _ p => p.facts }
/-- Treats what an act covers as something it rests on. One deletion of two people's notes then falls with either note,
    and the other comes back. -/
def tie : Fact → Fact | .said x => .said { x with needs := x.names } | f => f
def tied : Library := { library with
  verdict := fun s e => verdict (s.map tie) { e with needs := e.names }
  cell := fun s n => cell (s.map tie) n }

/-! ### Edits -/

theorem EDIT_1 : ¬ Ecrdt.EDIT_1 counting := fun all =>
  absurd ((all [] { facts := [y1, .said (item 1)] } 1 1).verdict (item 1)) (by decide)
theorem EDIT_2 : ¬ Ecrdt.EDIT_2 blunt := fun all =>
  absurd (all [y1, .said (item 1), .said (item 2), .said (erase 3 1)] (item 1) 2 (said_in (by decide)) (said_in (by decide))
    rfl (by decide) (by decide) ⟨erase 3 1, said_in (by decide), by decide, by decide⟩ (each (by decide))).2 (by decide)
theorem EDIT_4 : ¬ Ecrdt.EDIT_4 blunt := fun all => by
  obtain ⟨x, sx, _, hx, _⟩ := (all [y1, .said (item 1), .said (item 2), .said (hide 3 2)] 1).1 (by decide)
  exact (each (p := fun x => 1 ∉ x.hides) (by decide) x sx) hx
/-- Types in a note, and hides whatever else is in that part. -/
theorem EDIT_15 : ¬ Ecrdt.EDIT_15 { library with write := fun me s n new => { Model.write me s n new with hides := Model.page s (Model.partOf s n) } } := fun all =>
  absurd (all [.take { facts := [y1, .said (item 1)] }] 1 1 9 (one_of (by decide)) (fresh_of (by decide)) ⟨item 1, said_in (by decide), rfl⟩).1.1 (by decide)
/-- Brings back everything that was deleted together. Bob asks for one of his two notes, and gets both. -/
def two : List Step := [.take { facts := [y1, .said (item 1), .said (item 2), .said { hide 3 1 with hides := [1, 2] }] }]
theorem EDIT_15_needs_the_item_pressed : ¬ Ecrdt.EDIT_15 { library with bringBack := fun me s n new => { Model.act me s n new with
    reverses := ((Model.acts s).filter (Model.hides s n)).flatMap fun x => x.hides.map fun i => (x.name, i) } } := fun all =>
  absurd ((all two 1 1 9 (one_of (by decide)) (fresh_of (by decide)) ⟨item 1, said_in (by decide), rfl⟩).2.2.2.2.2.1 (3, 2) (by decide)).1 (by decide)
/-- Asks for the right to read what was deleted before anything is brought back. Dana (1) deletes a line by mistake, presses undo, and nothing happens. -/
def slip : List Fact := [y1, .rule (yes 2 1 0 .read), .said (item 1 founder), .said (hide 3 1)]
theorem EDIT_15_needs_ones_own : ¬ Ecrdt.EDIT_15 { library with
    bringBack := fun me s n new => if Model.recalls s me (Model.partOf s n) none then Model.bringBack me s n new else Model.act me s n new } := fun all =>
  absurd (((all [.take { facts := slip }] 1 1 9 (one_of (by decide)) (fresh_of (by decide)) ⟨item 1 founder, said_in (by decide), rfl⟩).2.2.2.2.2.2
    ((Model.stands_iff ..).mp (by decide)) fun ⟨_, _, m, _⟩ => (List.not_mem_nil m).elim).2 (by decide)) (by decide)
/-- Mentions the last thing anybody did, in whatever part. The client of an agency learns that there was something in a part he may not see. -/
theorem EDIT_15_needs_silence : ¬ Ecrdt.EDIT_15 { library with write := fun me s n new => { Model.write me s n new with after := ((Model.acts s).map (·.name)).max? } } :=
    fun all => by
  obtain ⟨x, sx, nx, px, _⟩ := (all [.take { facts := [y1, .said (item 1), .said { item 2 with part := 5 }] }] 1 1 9 (one_of (by decide)) (fresh_of (by decide))
    ⟨item 1, said_in (by decide), rfl⟩).1.2.2.1 2 (by decide)
  exact each (p := fun x => x.name = 2 → x.part ≠ 0) (by decide) x sx nx px
/-- Writes under the first permission that it was ever told of. Bob was let back in, and his phone has both permissions. What he types is refused as soon as
    it hears that he had been out. -/
def firstTold (h : List Fact) (w : Who) (p : Part) : Name := ((Model.rules h).find? fun r => Model.concerns r w p .write && r.allow).elim 0 (·.name)
def again : List Fact := [y1, n1, .rule (yes 4 1 0 .write [1, 3]), .said (item 1 founder)]
theorem EDIT_15_needs_one_that_holds : ¬ Ecrdt.EDIT_15 { library with write := fun me s n new =>
    { Model.write me s n new with permits := [firstTold s me (Model.partOf s n)] } } := fun all => by
  obtain ⟨r, st, m, _⟩ := (all [.take { facts := again }] 1 1 9 (one_of (by decide)) (fresh_of (by decide)) ⟨item 1 founder, said_in (by decide), rfl⟩).1.2.2.2.2.2
    (yes 4 1 0 .write [1, 3]) (stands_in (by decide))
  -- The one it cites is number 1, and that one does not hold.
  have e : r = yes 1 1 0 := everyRule_ (p := fun r => r.name ∈ [1] → r = yes 1 1 0) (by decide) r st.1.here m
  exact absurd ((Model.holding_iff ..).mpr (e ▸ st)) (by decide)
/-- Writes under the newest permission. Alice let Bob in at 1, and later Carol gave him another one, at 2. Dave, who stands at 1, can end only that. What Bob writes
    offline goes with it, although Alice's was never touched. -/
theorem EDIT_15_needs_the_highest : ¬ Ecrdt.EDIT_15 { library with write := fun me s n new => { Model.write me s n new with
    permits := (((Model.rules s).filter fun r => Model.holding s me (Model.partOf s n) .write none r).map (·.name)).max?.toList } } := fun all => by
  obtain ⟨r, st, m, le⟩ := (all [.take { facts := [y1, .rule { yes 2 1 0 with seat := 2 }, .said (item 1 founder)] }] 1 1 9 (one_of (by decide)) (fresh_of (by decide))
    ⟨item 1 founder, said_in (by decide), rfl⟩).1.2.2.2.2.2 (yes 1 1 0) (stands_in (by decide))
  exact absurd le (everyRule_ (p := fun r => r.name ∈ [2] → ¬ r.seat ≤ 1) (by decide) r st.1.here m)
theorem EDIT_7 : ¬ Ecrdt.EDIT_7 lenient := fun all => absurd (all.1 [y1] stray (by decide)) (by decide)
/-- Takes a permission for whatever document it finds itself in. Dana may write in one document, and somebody sends her permission to another. -/
theorem EDIT_7_needs_it_for_permissions : ¬ Ecrdt.EDIT_7 { library with
    take := fun (s : List Fact) p => s ++ p.facts.map fun | .rule r => .rule { r with doc := home } | f => f } := fun all =>
  absurd ((all.2 [] [] (.rule { yes 1 1 0 with doc := 8 }) 1 rfl).verdict (item 1)) (by decide)
/-- Mallory (1) says that she is undoing something of her own, and points at a note that Carol (2) wrote and everybody sees. -/
def falseUndo : Edit := { hide 4 3 with undoes := some 3 }
def carols_note : List Fact := [y1, y2, .said (item 3 2)]
example : verdict carols_note (item 3 2) = .accepted := by decide
theorem EDIT_8 : ¬ Ecrdt.EDIT_8 lenient := fun all =>
  absurd (all carols_note falseUndo (item 3 2) (said_in (by decide)) rfl (by decide)) (by decide)
/-- Takes note of a deletion and does not carry it out. -/
theorem EDIT_9 : ¬ Ecrdt.EDIT_9 { library with cell := fun s n => if Model.hidden s n then .present else cell s n } := fun all => by
  obtain ⟨y, sy, _, r⟩ := (((all [y1, .said (item 1), .said (hide 2 1)] 1 (by decide)).2.mp (by decide)) (hide 2 1) (said_in (by decide)) (by decide)).2 (by decide)
  exact (each (p := fun y => ((2 : Name), (1 : Name)) ∉ y.reverses ∧ ¬ (1 ∈ y.needs ∨ 1 ∈ y.returns)) (by decide) y sy).elim fun a b => r.elim a fun r => b r.1
/-- Finds out on its own terms who went past a deletion. -/
def cellBy (past : List Fact → Edit → Edit → Name → Bool) (s : List Fact) (n : Name) : Cell :=
  if cell s n == .hidden && !someAct s (fun x => x.hides.contains n && ok s x && !someAct s fun y => ok s y && (y.reverses.contains (x.name, n) || past s y x n))
  then .present else cell s n
def saysRefused (s : List Fact) (y x : Edit) (n : Name) : Bool := y.needs.contains n && y.part == x.part && (verdict (Model.seenBy y s) x).isRefused
def saysReader (s : List Fact) (y : Edit) : Bool := Model.stands (Model.seenBy y s) y.author y.part .read none
/-- Bob's deletion of a note was refused by rule 3 and taken in by rule 4. Dana (2) is let in later, without what was deleted. She types in the hidden
    note and says that she had heard only of the rules in `l`. -/
def pretends (l : List Name) : Edit := { typed 7 1 2 with permits := [5], heard := l }
def before_dana : List Fact := [y1, .rule (no 3 1 0 [] .write [1]), .rule { yes 4 1 0 .write [1, 3] with known := [2] }, .rule (yes 5 2 0 .write [1, 3, 4]),
  .rule (yes 6 2 0 .read [1, 3, 4, 5]), .said (item 1 founder), .said (hide 2 1)]
def reopened (l : List Name) : List Fact := before_dana ++ [.said (pretends l)]
example : [[1, 3, 4, 5, 6], [1, 3, 5, 6], [1, 3], []].map (fun l => cell (reopened l) 1) = [.hidden, .hidden, .hidden, .hidden] := by decide
theorem nobody_lifts {past : List Fact → Edit → Edit → Name → Bool} {l : List Name} (live : Live { library with cell := cellBy past } (reopened l) 1)
    (seen : ({ library with cell := cellBy past } : Library).cell (Library.on { library with cell := cellBy past } (reopened l)) 1 = .present)
    (no : Model.hides (reopened l) 1 (hide 2 1) = true) : ¬ Ecrdt.EDIT_9 { library with cell := cellBy past } := fun all =>
  have ⟨hx, g, up⟩ := Model.hides_iff.mp no
  up (Model.lifted_iff.mp ((((all (reopened l) 1 live).2.mp seen) (hide 2 1) ⟨List.mem_append.mpr (.inl (said_in (h := before_dana) (by decide)).1), rfl⟩
    ((Model.acc ..).mpr g)).2 hx))
/-- Does not ask whether somebody who says that they typed on past a refusal could read there then. She leaves out every rule that is about her. -/
theorem EDIT_9_needs_a_reader : ¬ Ecrdt.EDIT_9 { library with cell := cellBy saysRefused } := nobody_lifts (l := [1, 3]) (by decide) (by decide) (by decide)
/-- Does not see that there is a hole in her list. She leaves out the one rule that took the deletion in, although whoever let her in had heard of it. The
    note is on view for her, and its words are sent to her. -/
theorem EDIT_9_needs_the_whole_list : ¬ Ecrdt.EDIT_9 { library with cell := cellBy fun s y x n => saysRefused s y x n && saysReader s y } :=
  nobody_lifts (l := [1, 3, 5, 6]) (by decide) (by decide) (by decide)
/-- `UNDO_7` is broken if the deletion `x` counts and `y` puts the item on view, although those who gave the permissions that `y` cites, and the one that lets
    its author read there, had between them heard of every rule about that part. -/
theorem peeks_at {past : List Fact → Edit → Edit → Name → Bool} {h : List Fact} {x y : Edit} {n : Name} {reads : Name} (one : distinct (.said y :: h) = true)
    (single : ((Model.rules h).all fun a => (Model.rules h).all fun b => a.name != b.name || a == b) = true) (new : everyAct h (fun z => decide (y.name ∉ z.names)) = true)
    (sx : (Model.acts h).contains x = true) (no : Model.hides h n x = true) (rev : x.name ∉ y.lifts) (nf : y.author ≠ founder)
    (since : Model.everyRule h (fun r => decide (Model.on r r.part = true ∧ r.by_ = founder ∧ (r.who = y.author → r.kind = .read → r.name = reads))) = true)
    (told : Model.everyRule h (fun r => decide (r.part = x.part → r.name ∈ reads :: y.permits ∨
      someRule h (fun l => l.part == x.part && (reads :: y.permits).contains l.name && l.heard.contains r.name) = true)) = true)
    (still : (verdict (h.filter fun | .rule r => r.part == x.part | _ => true) x).isRefused = false)
    (seen : Library.cell { library with cell := cellBy past } (Library.on { library with cell := cellBy past } (.said y :: h)) n = .present) :
    ¬ Ecrdt.UNDO_7 { library with cell := cellBy past } := fun all => by
  have ⟨hx, g, up⟩ := Model.hides_iff.mp no
  refine all h x y n (one_of one) (each new) (said_in sx) ((Model.acc h x).mpr g) hx (fun l => up (Model.lifted_iff.mp l)) rev (fun g ⟨acts, rules⟩ cites may bad => ?_) seen
  have on_ : ∀ {r}, Ruled h r → r.part = x.part → r.On x.part := fun hr e => e ▸ (Model.on_iff ..).mp (everyRule_ since _ hr).1
  have back : ∀ {r}, Ruled h r → r.part = x.part → Heard g x.part r.name → Ruled g r := fun hr _ ⟨s, hs, _, e⟩ => one_rule single _ _ (rules s hs).1 hr e ▸ hs
  have first : ∀ {r}, Ruled h r → r.part = x.part → r.name ∈ reads :: y.permits → Ruled g r := fun hr e m => (List.mem_cons.mp m).elim
    (fun m => may.elim (fun f => absurd f nf) fun ⟨s, hs, ab, _⟩ => back hr e ⟨s, hs.here, ab.1, ((everyRule_ since s (rules s hs.here).1).2.2 ab.2.1 ab.2.2).trans m.symm⟩)
    fun m => back hr e (cites _ m ⟨_, hr, on_ hr e, rfl⟩)
  have same : ∀ r, Ruled g r ↔ Ruled (h.filter fun | .rule r => r.part == x.part | _ => true) r := fun r => by
    have split : Ruled (h.filter fun | .rule r => r.part == x.part | _ => true) r ↔ Ruled h r ∧ r.part = x.part := by
      unfold Ruled; rw [List.mem_filter]; simp [and_right_comm]
    rw [split]
    refine ⟨fun hr => ⟨(rules r hr).1, (rules r hr).2.1⟩, fun ⟨hr, e⟩ => (everyRule_ told r hr e).elim (first hr e) fun q => ?_⟩
    obtain ⟨l, hl, q⟩ := (Model.someRule_iff ..).mp q
    simp only [Bool.and_eq_true, beq_iff_eq, List.contains_iff_mem] at q
    have gl := first hl q.1.1 q.1.2
    exact (rules l gl).2.2 (Model.founders_count gl (q.1.1 ▸ on_ hl q.1.1) (everyRule_ since l hl).2.1) r hr (on_ hr e) q.2
  have := (Model.refused_iff ..).mpr ((Model.ref g x).mp bad)
  rw [Model.verdict_same (fun v => (acts v).trans (by unfold Said; rw [List.mem_filter]; simp)) same, still] at this; cases this
theorem UNDO_7 : ¬ Ecrdt.UNDO_7 { library with cell := cellBy fun s y x n => saysRefused s y x n && saysReader s y } :=
  peeks_at (h := before_dana) (x := hide 2 1) (y := pretends [1, 3, 5, 6]) (n := 1) (reads := 6) (by decide) (by decide) (by decide) (by decide) (by decide) (by decide)
    (by decide) (by decide) (by decide) (by decide) (by decide)
/-- Takes rules about any part from her list. Bob's deletion (6) of a note needs something that he made in another part (4), where rule 5 refused that and rule 7
    took it in. Dana (2) names rules 2 and 5 and not rule 7, and the rules about the part with the note leave no hole. -/
def anyPart (y : Edit) (s : List Fact) : List Fact := s.filter fun | .rule r => y.told.contains r.name | _ => true
def rests : Edit := { hide 6 3 with needs := [4] }
def elsewhere : List Fact := [y1, .rule (yes 2 1 5), .said (item 3 founder), .said { item 4 with part := 5, permits := [2] }, .rule (no 5 1 5 [] .write [2]),
  .said rests, .rule { yes 7 1 5 .write [2, 5] with known := [4] }, .rule (yes 8 2 0 .write [1]), .rule (yes 9 2 0 .read [1, 8])]
def namesAll : Edit := { typed 10 3 2 with permits := [8], heard := [1, 2, 5, 8, 9] }
def saysAnyPart (s : List Fact) (y x : Edit) (n : Name) : Bool := y.needs.contains n && y.part == x.part && Model.noHole s y &&
  (verdict (anyPart y s) x).isRefused && Model.stands (anyPart y s) y.author y.part .read none
theorem UNDO_7_needs_rules_of_that_part : ¬ Ecrdt.UNDO_7 { library with cell := cellBy saysAnyPart } :=
  peeks_at (h := elsewhere) (x := rests) (y := namesAll) (n := 3) (reads := 9)
    (by decide) (by decide) (by decide) (by decide) (by decide) (by decide) (by decide) (by decide) (by decide) (by decide) (by decide)
/-- Goes by her list alone. Alice's laptop took Bob's deletion in (4) and let Dana write (5). Her phone, which had not heard of 4, let her read (6). Dana types
    under permission 5 and says that she had heard of 1, 3 and 6. The note is on view again for everybody, although whoever gave her that permission had heard
    of 4. This model did that at first. -/
def two_devices : List Fact := [y1, .rule (no 3 1 0 [] .write [1]), .rule { yes 4 1 0 .write [1, 3] with known := [2] }, .rule (yes 5 2 0 .write [1, 3, 4]),
  .rule (yes 6 2 0 .read [1, 3]), .said (item 1 founder), .said (hide 2 1)]
def listAlone (s : List Fact) (y x : Edit) (n : Name) : Bool := Model.wentPast s { y with permits := [] } x n
theorem UNDO_7_needs_the_permission_cited : ¬ Ecrdt.UNDO_7 { library with cell := cellBy listAlone } :=
  peeks_at (h := two_devices) (x := hide 2 1) (y := pretends [1, 3, 6]) (n := 1) (reads := 6)
    (by decide) (by decide) (by decide) (by decide) (by decide) (by decide) (by decide) (by decide) (by decide) (by decide) (by decide)
/-- What this does not promise. Bob was put out (4) and his deletion of a note (7) refused, and later taken in (8). Mallory (3) manages, and may not say what was
    deleted there. She lets Dana in and signs that she had heard of nothing but 4. Dana types in the note, and it is on view again. Nobody can tell that from
    a letting in that is true, on a flight, by somebody who had not heard of 8. Whoever may throw Bob out can have that note anyway, by throwing out his
    deletion (`RIGHTS_33`). So who manages a part must be trusted with what was deleted there. -/
def flightOrLie (heard : List Name) : List Fact := [y1, .rule (yes 2 3 0 .manage), .said (item 3 founder), .rule (no 4 1 0 [] .write [1]), .said (hide 7 3),
  .rule (no 8 1 0 [7] .write [1, 4]), .rule { bobIn with name := 9, by_ := 3, permits := [2], who := 4, heard := 2 :: heard, kind := .read },
  .rule { bobIn with name := 10, by_ := 3, permits := [2], who := 4, heard := 2 :: heard }, .said { typed 12 3 4 with permits := [10], heard := [1, 2, 4, 9] }]
example : cell (flightOrLie [1, 4, 8]) 3 = .hidden ∧ cell (flightOrLie [1, 4]) 3 = .present := by decide
/-- Credits an item to anyone who has touched it. -/
theorem EDIT_10 : ¬ Ecrdt.EDIT_10 { library with credits := fun s n w => someAct s fun x => x.author == w && (x.name == n || x.names.contains n) } :=
  fun all => by
    obtain ⟨x, sx, nx, _, _, ax⟩ := (all [y1, y2, .said (item 1), .said (hide 2 1 2)] 1 2).mp (by decide)
    exact (each (p := fun x => x.name = 1 → x.author ≠ 2) (by decide) x sx) nx ax
theorem TYPE_1 : ¬ Ecrdt.TYPE_1 blank := fun all =>
  absurd ((all [y1, .said (item 1)] 0 1).mpr ⟨by decide, item 1, said_in (by decide), rfl, rfl, by decide, rfl⟩) (by decide)
theorem UNDO_1 : ¬ Ecrdt.UNDO_1 lenient := fun all =>
  absurd (all carols_note falseUndo (item 3 2) (said_in (by decide)) rfl (by decide)) (by decide)
/-- Undoing a deletion makes nothing come back. -/
theorem UNDO_4 : ¬ Ecrdt.UNDO_4 { library with cell := fun s n => if someAct s (·.hides.contains n) then .hidden else cell s n } := fun all =>
  absurd (all [y1, .said (item 1), .said (hide 2 1)] (item 1) (hide 2 1) (back 3 2 1) (one_of (by decide))
    (said_in (by decide)) (by decide) (each (by decide)) (each (by decide)) (by decide) (by decide) (by decide)) (by decide)

/-! ### Agreement -/

theorem swapped (f g : Fact) : Same (unpack [{ facts := [f] }, { facts := [g] }]) (unpack [{ facts := [g] }, { facts := [f] }]) := by
  intro x; simp [unpack, or_comm]
theorem MERGE_1 : ¬ Ecrdt.MERGE_1 arrival := fun all => absurd (all _ _ (swapped y1 n1) (item 1)) (by decide)
/-- Lists items as they came. -/
theorem MERGE_2 : ¬ Ecrdt.MERGE_2 { library with page := fun s _ => s.filterMap fun | .said x => some x.name | _ => none } := fun all =>
  absurd ((all _ _ (swapped (.said (item 1)) (.said (item 2)))).1 0) (by decide)
theorem SEQ_1 : ¬ Ecrdt.SEQ_1 { library with page := fun s _ => s.filterMap fun | .said x => some x.name | _ => none } := fun all =>
  absurd (all.1 [y1, .said (item 1), .said (item 2)] [y1, .said (item 2), .said (item 1)] 0 1 2 (one_of (by decide)) (by decide) (by decide) (by decide)) (by decide)
theorem MERGE_3 : ¬ Ecrdt.MERGE_3 arrival := fun all => absurd ((all _ _ (swapped y1 n1) [] 1).1.verdict (item 1)) (by decide)
/-- Lists what it honours as it came. Alice heard Bob's second note before his first. Everybody who reads her removal of him can see that. -/
theorem MERGE_3_needs_one_order : ¬ Ecrdt.MERGE_3 { library with
    dismiss := fun me s w p k new => { library.dismiss me s w p k new with known := ((Model.acts s).filter (·.author == w)).map (·.name) } } := fun all =>
  absurd ((all _ _ (swapped (.said (item 1)) (.said (item 2))) [] 0).2.2 1 0 .write 5).1 (by decide)
/-- Of two permissions cites the one that came first. Whoever reads what Bob writes can see in what order his phone had received them. -/
theorem MERGE_3_needs_one_choice : ¬ Ecrdt.MERGE_3 { library with
    write := fun me s n new => { Model.write me s n new with permits := [firstTold s me (Model.partOf s n)] } } := fun all =>
  absurd ((all _ _ (swapped y1 (.rule (yes 2 1 0))) [] 1).2.1 0 5).1 (by decide)
theorem MERGE_4 : ¬ Ecrdt.MERGE_4 counting := fun all =>
  absurd ((all.1 [{ facts := [y1, .said (item 1)] }] { facts := [.said (item 1)] } (by simp [unpack])).verdict (item 1)) (by decide)
/-- Puts whatever it is given in its stored copy. Each time Alice's phone starts from that copy again, the copy is twice as long. -/
theorem MERGE_4_needs_each_once : ¬ Ecrdt.MERGE_4 { library with pack := fun s => { facts := s } } := fun all =>
  absurd (all.2.2 [.take { facts := [y1] }, .take { facts := [y1] }] 1).1 (by decide)
theorem MERGE_5 : ¬ Ecrdt.MERGE_5 arrival := fun all =>
  absurd ((all [] [{ facts := [y1] }] [{ facts := [n1] }]).verdict (item 1)) (by decide)
theorem MERGE_6 : ¬ Ecrdt.MERGE_6 loyal := fun all => absurd ((all [{ facts := [y1] }] 5 0).verdict (item 1)) (by decide)
theorem MERGE_7 : ¬ Ecrdt.MERGE_7 arrival := fun all =>
  absurd ((all [{ facts := [y1] }, { facts := [n1] }] [{ facts := [n1] }, { facts := [y1] }] (by simp [or_comm])).verdict (item 1)) (by decide)
/-- Compares how many messages there are. -/
def howMany : Library := { library with digest := fun _ s _ f => f == .junk s.length }
/-- An older release cannot read this. The founder wrote it. -/
def strange (n : Name) : Fact := .newer { name := n, author := founder }
theorem founders (h : List Fact) (p : Part) : Both h founder founder p := ⟨⟨.read, .inl rfl⟩, .read, .inl rfl⟩
theorem MERGE_8 : ¬ Ecrdt.MERGE_8 howMany := fun all =>
  absurd (((all [.take { facts := [strange 1] }] [.take { facts := [strange 2] }] 0 0).mp (fun _ => rfl) 0 (.inl (founders ..)) (strange 1) rfl).mp (by simp [taken]))
    (by simp [taken, strange])
theorem MERGE_9 : ¬ Ecrdt.MERGE_9 (nervous fun _ _ => false) := fun all =>
  absurd (all [y1, .said (item 1)] faulty (one_of (by decide)) (by decide) (each (by decide)) 1 (by decide) (by decide)) (by decide)
theorem MERGE_10 : ¬ Ecrdt.MERGE_10 arrival := fun all => absurd ((all [y1] [] (no 3 1 0)).verdict (item 1)) (by decide)
theorem MERGE_11 : ¬ Ecrdt.MERGE_11 (careless noRefusals) := fun all =>
  absurd ((all [.take { facts := [y1, n1] }, .forget] 1 [] (one_of (by decide))).verdict (item 1)) (by decide)
theorem separate_alone {h : List Fact} {p : Part} (d : ∀ x, Said h x → x.part = p → x.needs = [] ∧ x.names = []) : Separate h p :=
  fun y sy py => ⟨fun z u => by rw [alone (d y sy py).1 u]; exact py, fun z _ m => by rw [(d y sy py).2] at m; cases m⟩
theorem MERGE_12 : ¬ Ecrdt.MERGE_12 anyRefusal := fun all =>
  absurd (((all [y1, .rule (no 2 2 5), .said (item 1)] 0 (one_of (by decide)) (separate_alone (each (by decide)))).1 (item 1) (said_in (by decide)) rfl).mp
    (by decide)) (by decide)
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
  fun all => absurd ((Model.refused_iff _ _).mpr (all.1 [y1] (hide 2 1) (by decide))) (by decide)
/-- Goes by the refusals it has. Bob (1) was let back in, and writes under his new permission. Carol has the refusal and his words, and the permission is
    on its way. Her screen says that he was refused. -/
theorem KNOW_2_needs_patience : ¬ Ecrdt.KNOW_2 { library with
    verdict := fun s e => if verdict s e == .waiting .noPermissionYet && someRule s (fun d => !d.allow && d.who == e.author) then .refused .notAllowed
      else verdict s e } := fun all => by
  let e : Edit := { item 5 with permits := [4] }
  have g : Good [.rule (yes 4 1 0)] e := good_of (by decide)
  exact absurd (all.2 [y1, n1] e g.wellMade (Model.no_covers_straight g.wellMade rfl) rfl
    (.inl ⟨not_granted (by decide) (by decide), 4, .head _, fun a => absurd ((Model.arrived_iff ..).mpr a) (by decide)⟩)) (by decide)
/-- Takes the word of somebody who is out for something. Bob's line waits for his permission (4). Mallory (3) managed once. She signs a permission for Bob now that
    lists his line, and that has no force. Everybody's screen says that his line was refused, until his own permission arrives. -/
def smear : List Fact := [.rule (yes 1 3 0 .manage), .rule (no 2 3 0 [] .manage [1]), .rule { bobIn with name := 6, by_ := 3, known := [5] }]
theorem KNOW_2_needs_it_made_under_that : ¬ Ecrdt.KNOW_2 { library with
    verdict := fun s e => if verdict s e == .waiting .noPermissionYet && someRule s (fun r => Model.backed s r && !Model.counts s r && r.allow && r.known.contains e.name)
      then .refused .notAllowed else verdict s e } := fun all => by
  let e : Edit := { item 5 with permits := [4] }
  have g : Good [.rule (yes 4 1 0)] e := good_of (by decide)
  exact absurd (all.2 smear e g.wellMade (Model.no_covers_straight g.wellMade rfl) rfl
    (.inl ⟨not_granted (by decide) (by decide), 4, .head _, fun a => absurd ((Model.arrived_iff ..).mpr a) (by decide)⟩)) (by decide)
/-- Refuses whoever brings something back and is not yet known to read what was deleted there. The permission arrives, and it stays refused. -/
theorem KNOW_2_needs_the_past_to_come : ¬ Ecrdt.KNOW_2 { library with
    verdict := fun s e => if verdict s e == .waiting .noPermissionYet && !e.reverses.isEmpty then .refused .notAllowed else verdict s e } := fun all => by
  have g : Good (.rule { yes 4 1 0 .read with past := true } :: remark) (back 5 2 1 1 [4]) := good_of (by decide)
  refine absurd (all.2 remark (back 5 2 1 1 [4]) g.wellMade (fun x sx => g.isStraight x (Model.said_rule.mpr sx)) rfl
    (.inr ⟨(Model.stands_iff ..).mp (by decide), fun m => ?_⟩)) (by decide)
  exact absurd ((Model.peeks_iff ..).mpr m) (by decide)
theorem KNOW_3 : ¬ Ecrdt.KNOW_3 (nervous fun s _ => s.contains (.junk 1)) := fun all =>
  absurd ((all [{ facts := [y1] }] [] 1).verdict (item 1)) (by decide)
theorem KNOW_4 : ¬ Ecrdt.KNOW_4 { library with verdict := fun _ _ => .waiting .missing } := fun all =>
  have g : Good [y1, .said (item 1)] (typed 2 1) := good_of (by decide)
  absurd ((all [y1, .said (item 1)] (typed 2 1) 1 (one_of (by decide)) g.wellMade rfl g.isMay rfl).2.2 (by decide)) (by decide)
/-- Blames permission for everything. -/
theorem KNOW_5 : ¬ Ecrdt.KNOW_5 { library with verdict := fun s e => if (verdict s e).isWaiting then .waiting .noPermissionYet else verdict s e } :=
  fun all => by
    rcases ((all [y1] (typed 2 1) .noPermissionYet).1 (.inr (by decide)) : ¬ Granted _ _ _ _ _ ∨ ¬ MayReverse _ _) with n | n
    · exact n (.inl ((Model.granted_iff ..).mp (by decide)))
    · exact n fun ⟨_, _, m, _⟩ => by cases m
/-- Calls everything settled. -/
def certain : Library := { library with final := fun _ _ => true }
/-- Never says that anything is. -/
theorem KNOW_6 : ¬ Ecrdt.KNOW_6 { library with final := fun _ _ => false } := fun all =>
  absurd (all.1 [] (item 1 founder) (by decide) rfl rfl) (by decide)
theorem KNOW_7 : ¬ Ecrdt.KNOW_7 certain := fun all => absurd (all [y1] (item 1) rfl [n1] (one_of (by decide))) (by decide)
/-- Says there is nothing where content has not arrived. -/
theorem KNOW_8 : ¬ Ecrdt.KNOW_8 { library with
    cell := fun s n => if s.any (fun | .content m _ _ => m == n | _ => false) then cell s n else .unknown } := fun all =>
  (all [y1, .said (item 1)] 1).1.mp (by decide) (item 1) ⟨said_in (by decide), rfl, rfl⟩
/-- Notices only that a target is missing, never the question somebody answered. -/
theorem KNOW_12 : ¬ Ecrdt.KNOW_12 { library with gap := fun s n => someAct s (·.names.contains n) && !Model.known s n } := fun all =>
  absurd ((all.1 [y1, .said { item 2 with after := some 1 }] 1).mpr
    (.inl ⟨{ item 2 with after := some 1 }, said_in (by decide), (Model.stands_iff ..).mp (by decide), by decide, .inl ⟨.inl rfl, unknown (by decide)⟩⟩)) (by decide)
/-- Believes a rule by anybody. A stranger (5) signs one that says it had heard of number 7, and every screen says that something is missing. -/
theorem KNOW_12_needs_a_rule_that_counts : ¬ Ecrdt.KNOW_12 { library with gap := fun s n => Model.gap s n || someRule s fun r => r.heard.contains n && !Model.heard s r.part n } :=
    fun all => by
  rcases (all.1 [.rule { bobIn with name := 9, by_ := 5, heard := [7] }] 7).mp (by decide) with ⟨x, sx, _⟩ | ⟨r, hr, _⟩
  · exact each (p := fun _ => False) (by decide) x sx
  · exact not_counts (everyRule_ (p := fun r => Model.counts [.rule { bobIn with name := 9, by_ := 5, heard := [7] }] r = false) (by decide) r hr.here) hr
/-- Says nothing of rules that somebody else had heard of. Dave's line names Bob's removal, which the relay keeps from Carol, and she goes on sealing to Bob. -/
def daves : Edit := { item 4 with heard := [1, 3] }
theorem KNOW_12_needs_the_news : ¬ Ecrdt.KNOW_12 { library with
    gap := fun s n => !Model.known s n && someAct s fun x => ok s x && (x.after == some n || x.names.contains n) } := fun all =>
  absurd ((all.1 [y1, .said daves] 3).mpr (.inl ⟨daves, said_in (by decide), (Model.stands_iff ..).mp (by decide),
    by decide, .inr ⟨.tail _ (.head _), fun q => absurd ((Model.heard_iff ..).mpr q) (by decide)⟩⟩)) (by decide)
/-- Never says what a typed word follows. "Yes, go ahead" is on the screen, and nothing shows that the question it answers has not arrived. -/
def talk : List Step := [.take { facts := [y1, .said (item 1), .said (typed 2 1)] }]
theorem KNOW_12_needs_the_writer : ¬ Ecrdt.KNOW_12 { library with write := fun me s n new => { Model.write me s n new with after := none } } := fun all => by
  obtain ⟨_, e, _⟩ := all.2.2 talk 1 1 9 (typed 2 1) (one_of (by decide)) (fun y sy m e => absurd e (each (p := fun y => y.after = none) (by decide) y sy ▸ nofun))
    (said_in (by decide)) (by decide) (by decide)
  cases e
/-- Always says the first thing that was ever written there. -/
theorem KNOW_12_needs_the_end : ¬ Ecrdt.KNOW_12 { library with
    write := fun me s n new => { Model.write me s n new with after := ((Model.acts s).map (·.name)).min? } } := fun all => by
  obtain ⟨_, e, _, last⟩ := all.2.2 talk 1 1 9 (typed 2 1) (one_of (by decide)) (fun y sy m e => absurd e (each (p := fun y => y.after = none) (by decide) y sy ▸ nofun))
    (said_in (by decide)) (by decide) (by decide)
  cases e
  exact (last (typed 2 1) (said_in (by decide)) (by decide) (by decide)).2 (.head _)
/-- Lets somebody who is out, or was never in, make every screen say that something is missing. -/
theorem KNOW_12_needs_a_right : ¬ Ecrdt.KNOW_12 { library with
    gap := fun s n => someAct s (fun x => x.after == some n || x.names.contains n) && !Model.known s n } := fun all => by
  rcases (all.1 [.said { item 9 8 with after := some 5 }] 5).mp (by decide) with ⟨x, sx, may, _⟩ | ⟨r, hr, _⟩
  · exact not_allowed (by decide) ((each (p := fun x => x = { item 9 8 with after := some 5 }) (by decide) x sx) ▸ may : MayWrite _ { item 9 8 with after := some 5 })
  · exact everyRule_ (p := fun _ => False) (by decide) r hr.here

/-! ### Carrying on -/

theorem GO_1 : ¬ Ecrdt.GO_1 silent := fun all => absurd (all.1 [y1] (item 1) (ready (by decide) rfl)) (by decide)
theorem GO_3 : ¬ Ecrdt.GO_3 strikes := fun all =>
  absurd ((all [y1] (item 1) [faulty] (by intro x m; rw [List.mem_singleton.mp m]; exact ⟨rfl, unmentioned rfl (by decide)⟩)).mpr (by decide)) (by decide)
theorem GO_4 : ¬ Ecrdt.GO_4 strikes := fun all =>
  absurd (all [y1, .said faulty] (item 1) faulty (by decide) rfl (ready (by decide) rfl)) (by decide)
/-- Whoever follows a faulty act is faulty. -/
theorem GO_5 : ¬ Ecrdt.GO_5 (nervous fun s e => someAct s fun x => e.after == some x.name && !ok s x) := fun all =>
  absurd ((all [y1] { item 3 with after := some 2 } faulty (by decide) rfl (unmentioned rfl (by decide))).mpr (by decide)) (by decide)
/-- Insists that an author mention everything the reader has. -/
def pedantic : Library := { library with
  verdict := fun s e => if someAct s (fun x => x.name != e.name && e.after != some x.name && !e.names.contains x.name) then .refused .malformed else verdict s e }
theorem GO_6 : ¬ Ecrdt.GO_6 pedantic := fun all =>
  absurd (all [y1] (item 1) (item 2 5) (unmentioned rfl (by decide)) (by decide)) (by decide)
/-- Stops everything once anybody contradicts themselves. -/
def halting : Library := nervous fun s _ => someRule s fun r => Model.clashes s r.by_
/-- Alice's laptop puts Carol (2) out. Her phone was put back to last week, has not heard, and lets her in again. -/
def twoFaced : List Fact := [y1, .rule (yes 2 2 0), .rule (no 3 2 0 [] .write [2]), .rule (yes 4 2 0 .write [2])]
theorem GO_13 : ¬ Ecrdt.GO_13 halting := fun all =>
  absurd (all twoFaced founder (item 1) (by decide) (ready (by decide) rfl)) (by decide)
theorem GO_14 : ¬ Ecrdt.GO_14 silent := fun all => by
  have g : Good [y1] (item 1) := good_of (by decide)
  obtain ⟨_, a⟩ := all [y1] (item 1) g.wellMade g.isStraight g.isCovered rfl
  cases a
/-- A new statement wipes the old ones. -/
theorem GO_15 : ¬ Ecrdt.GO_15 rollback := fun all => absurd (all [n1] (yes 4 1 0) (no 3 1 0) (ruled_in (by decide))) (by decide)
theorem GO_16 : ¬ Ecrdt.GO_16 (nervous fun _ _ => false) := fun all =>
  absurd ((all [y1, .said (item 1)] [y1, .said (item 1), .said { item 5 3 with part := 5 }] 0 (one_of (by decide)) (one_of (by decide))
    (separate_alone (each (by decide))) (separate_alone (each (by decide))) (by decide)).2 1 (each (by decide)) (each (by decide))).1 (by decide)
/-- Shows nothing until everything is there. -/
theorem GO_18 : ¬ Ecrdt.GO_18 { library with
    shows := fun s n c => Model.shows s n c &&
      s.all fun | .said x => !x.makes || s.any (fun | .content m _ _ => m == x.name | _ => false) | _ => true } := fun all =>
  absurd (all [y1, .said { item 1 with lock := 5 }, .said (item 2), .content 1 5 0, .content 2 0 0] 2 1 5 (by decide)) (by decide)

/-! ### Contradictions -/

/-- Goes by numbers, and takes only two rules under one number for a contradiction. -/
theorem CHEAT_1 : ¬ Ecrdt.CHEAT_1 { library with clashes := fun s w => someRule s fun r => r.by_ == w && someRule s fun d => d.by_ == w && d.name == r.name && d != r } :=
  fun all => absurd (all twoFaced (yes 4 2 0 .write [2]) (no 3 2 0 [] .write [2]) (ruled_in (by decide)) (ruled_in (by decide)) (by unfold Contradicts; decide)) (by decide)
/-- Names Carol as well, because the two rules are about her. -/
theorem CHEAT_2 : ¬ Ecrdt.CHEAT_2 { library with clashes := fun s w => someRule s fun r => (r.by_ == w || r.who == w) && someRule s (Model.clash r) } := fun all => by
  obtain ⟨r, _, hr, _, by_, _⟩ := all twoFaced 2 (by decide)
  exact everyRule_ (p := fun r => r.by_ ≠ 2) (by decide) r hr by_
theorem CHEAT_3 : ¬ Ecrdt.CHEAT_3 halting := fun all =>
  absurd ((all [y1, .rule (yes 2 2 0)] (item 1) (no 3 2 0) (fun _ c u => absurd (for_itself u rfl nofun).2 (by decide))).mpr
    (by decide)) (by decide)
theorem CHEAT_4 : ¬ Ecrdt.CHEAT_4 howMany := fun all => by
  obtain ⟨_, d⟩ := all [.take { facts := [strange 1] }] [.take { facts := [strange 2] }] 0 0 0 (strange 1) (.inl (founders ..)) rfl
    (fun s => absurd (s.mp (by simp [taken])) (by simp [taken, strange]))
  exact d rfl
theorem CHEAT_5 : ¬ Ecrdt.CHEAT_5 pedantic := fun all =>
  absurd (all [y1, .said (item 1)] [.said (item 2)] (item 1) (one_of (by decide)) (everyRule_ (by decide)) (no_wakes (by decide)) (by decide)) (by decide)
/-- Shows whatever content claims to belong to an item. -/
def gullible : Library := { library with
  shows := fun s n c => cell s n == .present && s.any fun | .content m d _ => m == n && d == c | _ => false }
theorem CHEAT_6 : ¬ Ecrdt.CHEAT_6 gullible := fun all =>
  absurd (all [y1, .said { item 1 with lock := 5 }, .content 1 5 0] [y1, .said { item 1 with lock := 5 }, .content 1 6 0] 1 5 6 (one_of (by decide))
    (by intro n c s c' s' a b q; simp [y1] at a b
        rcases a with ⟨_, rfl, rfl⟩ | ⟨_, rfl, rfl⟩ <;> rcases b with ⟨_, rfl, rfl⟩ | ⟨_, rfl, rfl⟩ <;> simp_all) (by decide) (by decide)) (by decide)
theorem CHEAT_7 : ¬ Ecrdt.CHEAT_7 blank := fun all =>
  absurd ((all [y1, .said { item 1 with lock := 5 }, .content 1 5 0] 1 5).mpr
    ⟨by decide, { item 1 with lock := 5 }, 0, said_in (by decide), rfl, rfl, by decide, by simp, rfl⟩) (by decide)
/-- Treats a restored device as a forger. -/
theorem CHEAT_8 : ¬ Ecrdt.CHEAT_8 (nervous fun s e => someAct s fun x => x.author == e.author && x.after == e.after && x.name != e.name) :=
  fun all => absurd (all.1 [y1, .said (item 1), .said (item 2)] (item 1) (item 2) rfl rfl (by decide) (ready (by decide) rfl) (ready (by decide) rfl)).1 (by decide)
/-- Calls it a contradiction whenever one person made two rules apart. Alice lets Dana in on her restored phone and Eve on her laptop, and everybody is told
    that something is wrong with her. -/
theorem CHEAT_8_needs_it_for_rules : ¬ Ecrdt.CHEAT_8 { library with
    clashes := fun s w => someRule s fun r => r.by_ == w && someRule s fun d => d.by_ == w && d != r && !r.heard.contains d.name && !d.heard.contains r.name } := fun all =>
  absurd ((all.2 [] (yes 1 3 0) (yes 2 4 0) rfl).1 0) (by decide)
/-- Alice puts Bob out on her phone, and on her laptop as well, to be sure. Everybody is told that she contradicts herself. -/
theorem CHEAT_8_needs_it_for_endings : ¬ Ecrdt.CHEAT_8 { library with
    clashes := fun s w => Model.clashes s w ||
      someRule s fun r => r.by_ == w && !r.allow && someRule s fun d => !d.allow && d.name != r.name && Model.clash r { d with allow := true } } := fun all =>
  absurd ((all.2 [] (no 3 1 0) (no 4 1 0) rfl).1 0) (by decide)

/-! ### Permission -/

theorem RIGHTS_1 : ¬ Ecrdt.RIGHTS_1 trusting := fun all => not_allowed (by decide) (all.1 [] (item 1) rfl).1
/-- Lets everybody who can read bring back what others deleted. Dana asks for the remark back, and reads it. -/
theorem RIGHTS_1_needs_the_past : ¬ Ecrdt.RIGHTS_1 { library with
    verdict := fun s e => verdict (s.map fun | .rule r => .rule { r with past := true } | f => f) e } := fun all => by
  have m := (all.1 remark (back 3 2 1 1 [2]) (by decide)).2 ⟨hide 2 1 founder, said_in (by decide), by decide, by decide⟩
  exact absurd ((Model.recalls_iff ..).mpr m) (by decide)
theorem RIGHTS_2 : ¬ Ecrdt.RIGHTS_2 trusting := fun all =>
  all [.said (item 1)] (item 1) (said_in (by decide)) (not_granted (by decide) (by decide)) rfl
/-- Lets readers write. -/
theorem RIGHTS_3 : ¬ Ecrdt.RIGHTS_3 { library with verdict := fun s e => verdict (s.map fun | .rule r => .rule { r with kind := .write } | f => f) e } :=
  fun all => not_allowed (by decide) ((all [] (item 1) (yes 1 1 0 .read) rfl).1 (by decide))
theorem RIGHTS_5 : ¬ Ecrdt.RIGHTS_5 arrival := fun all => absurd (all _ _ (swapped y1 n1) 0 1) (by decide)
/-- Believes people who say they had not heard. -/
theorem RIGHTS_6 : ¬ Ecrdt.RIGHTS_6 { library with
    verdict := fun s e => if verdict s e == .refused .notAllowed && !someRule s (fun d => !d.allow && e.heard.contains d.name) then .accepted else verdict s e } := fun all =>
  all [y1, n1] (item 1) none [1] (cut_of (by decide)) (by decide)
/-- Lets a permission go on from two earlier ones at once. Alice's laptop and her phone, apart, each put Bob out, for two different reasons, and each let him in
    again and name only their own ending. Carol, below her, has heard of all that and lets him in. He is in, and nobody who knew of both reasons and may
    decide it wanted that. -/
def piecemeal : Library := { library with
  verdict := fun s e => if verdict s e == .refused .notAllowed && someRule s (fun r => Model.counts s r && Model.concerns r e.author e.part .write && r.allow &&
      Model.citedBy r e.cited && Model.everyRule s fun d => !Model.ending s e.author e.part .write d || !Model.reaches d r r ||
        r.heard.contains d.name && someRule s fun b => Model.counts s b && Model.goesOn r b && Model.over b d)
    then .accepted else verdict s e }
def bothReasons : List Fact := .rule (yes 2 2 0 .manage) :: .rule { bobIn with name := 8, permits := [2], heard := [1, 2, 3, 4, 5, 6] } :: twiceOut .write
theorem RIGHTS_6_needs_one_for_all : ¬ Ecrdt.RIGHTS_6 piecemeal := fun all =>
  all bothReasons { line with name := 9, permits := [8] } none [] (cut_of (by decide)) (by decide)
theorem RIGHTS_6_needs_one_who_heard_of_all : ¬ Ecrdt.RIGHTS_6 crossesOff := fun all =>
  all (twiceOut .write) { item 7 with permits := [5] } none [1, 3, 5] (cut_of (by decide)) (by decide)
/-- Leaves the matter open for ever. -/
theorem RIGHTS_7 : ¬ Ecrdt.RIGHTS_7 { library with
    verdict := fun s e => if verdict s e == .refused .notAllowed then .waiting .noPermissionYet else verdict s e } := fun all =>
  absurd (all [y1, n1] (item 1) (cut_of (by decide)) (.inl (.inl ((Model.granted_iff ..).mp (by decide))))) (by decide)
/-- A removal takes everything the person ever did. -/
theorem RIGHTS_8 : ¬ Ecrdt.RIGHTS_8 { library with verdict := fun s e => verdict (s.map fun | .rule r => .rule { r with known := [] } | f => f) e } :=
  fun all => absurd (all.1 [y1] (item 1) (no 3 1 0 [1]) rfl nofun (by decide) (fun c u => (for_itself u rfl nofun).1 ▸ by decide)) (by decide)
/-- Names everything that anybody did in the notice of a lost right to read. An agency's client is sent it, and learns that others are at work. -/
theorem RIGHTS_8_needs_a_short_notice : ¬ Ecrdt.RIGHTS_8 { library with
    dismiss := fun me s w p k new => { library.dismiss me s w p k new with known := (Model.acts s).map (·.name) } } := fun all => by
  rcases ((all.2 [.take { facts := [y1, .said (item 1)] }] 0 2 5 .read 3).2.2.1 1).mp (by decide) with ⟨_, x, sx, _, ax, _⟩ | ⟨km, _⟩ | ⟨⟨c, hc, _, al, _⟩, _⟩
  · exact each (p := fun x => x.author ≠ 2) (by decide) x sx ax
  · cases km
  · exact absurd (everyRule_ (p := fun c => c.allow = true) (by decide) c hc.here) (by rw [al]; decide)
/-- Lists only what is here. Alice's laptop put Bob out and honoured his note, 1. The note has not reached her phone, only the removal. She puts him out there
    as well, to be sure, and the note is gone for everybody. -/
theorem RIGHTS_8_needs_what_was_promised : ¬ Ecrdt.RIGHTS_8 { library with
    dismiss := fun me s w p k new => { library.dismiss me s w p k new with known := everything s w p } } := fun all =>
  absurd (((all.2 [.take { facts := [y1, .rule (no 3 1 0 [1] .write [1])] }] 0 1 0 .write 5).2.2.1 1).mpr (.inr (.inr
    ⟨⟨_, (Model.ending_iff _ _ _ _ (no 3 1 0 [1] .write [1])).mp (by decide)⟩, fun c en =>
      everyRule_ (p := fun c => c.allow = false → 1 ∈ c.known) (by decide) c en.1.here en.2.2.1⟩))) (by decide)
/-- Forgets that somebody who managed had let others in. Alice ends Carol's right to manage, and Bob, whom Carol had let in, is out, and his line with him. Nobody
    told her. -/
theorem RIGHTS_8_needs_whom_they_let_in : ¬ Ecrdt.RIGHTS_8 { library with
    dismiss := fun me s w p k new => { library.dismiss me s w p k new with known := if k = .manage then [] else (library.dismiss me s w p k new).known } } := fun all =>
  absurd (((all.2 [.take { facts := team }] 0 2 0 .manage 6).2.2.1 2).mpr (.inr (.inl ⟨rfl, bobIn, (Model.counts_iff ..).mp (by decide), rfl, rfl, rfl⟩))) (by decide)
/-- Stores the removal first and then lists all the rules it has, so that the removal names itself. That is no rule, and Bob goes on writing. -/
theorem RIGHTS_8_needs_a_removal : ¬ Ecrdt.RIGHTS_8 { library with
    dismiss := fun me s w p k new => { library.dismiss me s w p k new with heard := Model.news s p ++ [new] } } := fun all =>
  not_counts (by decide) (((all.2 [.take { facts := [y1] }] 0 1 0 .write 5).2.2.2 (fresh_of (by decide))).1 0 from_top nofun).1
/-- Sees that Carol cannot put Bob out for good, because Alice has let him in as well, and as high as Carol. It writes a removal without any force, and what he
    has from Carol goes on too. -/
theorem RIGHTS_8_needs_what_can_be_done : ¬ Ecrdt.RIGHTS_8 { library with
    dismiss := fun me s w p k new => let r := library.dismiss me s w p k new
      if Model.everyRule s fun a => !(Model.counts s a && Model.concerns a w p k && a.allow) || decide (r.level < a.seat) then r else { r with permits := [], level := 0 } } := fun all =>
  not_counts (by decide) (((all.2 [.take { facts := y3 :: team }] 2 1 0 .write 6).2.2.2 (fresh_of (by decide))).1 1
    (.inr ⟨carolManages, stands_in (by decide), rfl, nofun⟩) nofun).1
/-- Why the first half speaks of refusals that count again. Alice had put Carol out, who afterwards signed that Bob was out (4). That counts for nothing. Alice puts
    Carol out once more, by a removal that openly lists all that Carol had signed. Bob's line rests on nothing that is not listed, and it goes. -/
example : let h := team ++ [.rule (no 3 2 0 [2] .manage [1, 2]), .rule { bobIn with name := 4, allow := false, heard := [1, 2] }]
    verdict h line = .accepted ∧ verdict (.rule (no 6 2 0 [2, 4] .manage [1, 2, 3]) :: h) line = .refused .notAllowed := by decide
theorem RIGHTS_9 : ¬ Ecrdt.RIGHTS_9 anyRefusal := fun all =>
  absurd ((all [y1] (item 1) (no 2 2 0) ⟨fun y u => by rw [alone rfl u]; decide, nofun⟩).mpr (by decide)) (by decide)
/-- The founder hides a note of each of two people. One of them is removed, and the other's note comes back. -/
def hideBoth : Edit := { name := 3, author := founder, hides := [1, 2] }
theorem RIGHTS_10 : ¬ Ecrdt.RIGHTS_10 tied := fun all =>
  (all.2.1 [y1, y2, .said (item 1), .said (item 2 2), .said hideBoth] (no 3 2 0) hideBoth 1 rfl (said_in (by decide)) (by decide)
    ⟨fun y u => by rw [alone rfl u]; decide, nofun⟩).2 (by decide)
    (fun ⟨y, sy, _, q⟩ => (each (p := fun y => ((3 : Name), (1 : Name)) ∉ y.reverses ∧ ¬ (1 ∈ y.needs ∨ 1 ∈ y.returns)) (by decide) y sy).elim
      fun a b => q.elim a fun q => b q.1)
    (fun z sz _ => ⟨each (p := fun z => Accepted tied [y1, y2, .said (item 1), .said (item 2 2), .said hideBoth] z) (by decide +kernel) z sz,
      fun _ => each (p := fun z => 3 ∉ z.told) (by decide) z sz⟩) (by decide)
/-- Honours in a removal everything by that person that is here. Alice hid a note (3). Bob (1) was out, brought it back meanwhile (5), which was refused, and was
    let back in. When she removes him again the note is on view. -/
theorem RIGHTS_10_needs_care_the_second_time : ¬ Ecrdt.RIGHTS_10 { library with
    dismiss := fun me s w p k new => { library.dismiss me s w p k new with known := everything s w p } } := fun all =>
  absurd (all.2.2 [.take { facts := [y1, .rule { yes 2 1 0 .read [1] with past := true }, .said (item 1 founder), .said (hide 3 1 founder), .rule (no 4 1 0 [] .write [1, 2]),
    .said (back 5 3 1 1 [2]), .rule (yes 6 1 0 .write [1, 2, 4])] }] 0 1 0 .write 7 (one_of (by decide)) nofun (fresh_of (by decide)) 1) (by decide)
/-- Writes in a note without saying what its author had heard. Bob (1) is out, and his deletion of the note was refused. Carol (2) writes on.
    Bob is let back in, somebody openly takes in what he had done, and her writing goes with the note. -/
def carols : List Fact := [y1, y2, .rule { yes 4 2 0 .read with past := true }, .said (item 1 founder), n1, .said (hide 2 1)]
def takenIn : List Fact := [.rule { yes 7 1 0 .write [1, 2, 3, 4] with known := [2] }]
theorem none_missing {h k : List Fact} {p} (d : Model.everyRule h (fun r => decide (r.heard = [])) = true) :
    ∀ r, Counts h r → r.part = p → ∀ m ∈ r.heard, Heard k p m → Heard h p m := fun r hr _ m hm => by rw [everyRule_ (p := fun r => r.heard = []) d r hr.here] at hm; cases hm
theorem RIGHTS_11 : ¬ Ecrdt.RIGHTS_11 { library with write := fun me s n new => { Model.write me s n new with heard := [] } } := fun all => by
  obtain ⟨y, sy, _, hy, _, no⟩ := (all.2 [.take { facts := carols }] 2 1 5 _ (.inl rfl)).2 ((Model.stands_iff ..).mp (by decide)) takenIn
    (one_of (by decide)) (one_rule (by decide)) (none_missing (by decide)) (by decide) (by decide)
  have : y = hide 2 1 := each (p := fun y => 1 ∈ y.hides → y = hide 2 1) (by decide) y sy hy
  subst this
  obtain ⟨z, u, far⟩ := no (said_in (by decide)) (by decide)
  rw [alone rfl u] at far; exact far (by decide)
/-- Says it only when somebody types. Alice had deleted the note as well, and Carol brings it back from that. Then Bob's deletion is taken in, and the note
    that she had wanted back is gone. -/
def alices : List Fact := .said (hide 5 1 founder) :: carols
theorem RIGHTS_11_needs_it_for_bringing_back : ¬ Ecrdt.RIGHTS_11 { library with
    bringBack := fun me s n new => { Model.bringBack me s n new with heard := [] } } := fun all => by
  obtain ⟨y, sy, _, hy, on, no⟩ := (all.2 [.take { facts := alices }] 2 1 6 _ (.inr ⟨rfl, by decide⟩)).2 ((Model.stands_iff ..).mp (by decide)) takenIn
    (one_of (by decide)) (one_rule (by decide)) (none_missing (by decide)) (by decide) (by decide)
  rcases each (p := fun y => 1 ∈ y.hides → y = hide 2 1 ∨ y = hide 5 1 founder) (by decide) y sy hy with rfl | rfl
  · obtain ⟨z, u, far⟩ := no (said_in (by decide)) (by decide)
    rw [alone rfl u] at far; exact far (by decide)
  · exact on ⟨{ Model.bringBack 2 alices 1 6 with heard := [] }, said_in (by decide), by decide, .inl (by decide)⟩
/-- Lets a refusal prevail over every permission, also over one whose maker had heard of it. Nobody can ever be let back in. -/
theorem RIGHTS_11_needs_a_way_back : ¬ Ecrdt.RIGHTS_11 { library with
    verdict := fun s e => verdict (s.map fun | .rule r => .rule { r with heard := [] } | f => f) e } := fun all => by
  let a : Rule := yes 4 1 0 .write [1, 3]
  let e : Edit := { item 5 with permits := [4] }
  exact absurd ((all.1 [y1, .rule a] (no 3 1 0) a e rfl rfl (fun y u _ => by rw [alone rfl u]; exact ⟨stands_in (by decide), .inl ((Model.over_iff ..).mp (by decide))⟩)).mpr
    (by decide)) (by decide)
/-- Names in every word each deletion of that note that was refused. Bob (1) is out and goes on deleting the note, and with each time every word that
    Carol (2) types there gets longer. -/
theorem COST_23 : ¬ Ecrdt.COST_23 { library with write := fun me s n new => { Model.write me s n new with
    reverses := ((Model.acts s).filter fun x => x.hides.contains n && (verdict s x).isRefused).map fun x => (x.name, n) } } := fun all =>
  absurd (all [.take { facts := [y1, y2, .said (item 1 founder), n1] }] 2 [.said (hide 2 1)] 1 5 (one_of (by decide)) (each (by decide))
    (by intro r hr; simp [Ruled] at hr) ⟨item 1 founder, said_in (by decide), rfl⟩).1.1 (by decide +kernel)
/-- Takes a new permission to cover whatever its holder ever did. Bob is let back in after a month, and his month of changes pours into the document. -/
theorem RIGHTS_36 : ¬ Ecrdt.RIGHTS_36 { library with
    verdict := fun s e => verdict (s.map fun | .rule r => .rule (if r.allow then { r with known := [e.name] } else r) | f => f) e } := fun all =>
  absurd ((all.1 [y1, n1, .said (item 5)] (yes 6 1 0 .write [1, 3]) (item 5) rfl (unfollowed (by decide)) (fun c u => (for_itself u rfl nofun).1 ▸ by decide)).1.mp (by decide)) (by decide)
/-- Does that with a permission to read only. Carol (1) may change the page all along, and could not read there for a while. In that time she asked for a deleted
    remark. On the day she is let back in to read, it is on everybody's page, and nobody had chosen that. -/
theorem RIGHTS_36_needs_it_for_reading : ¬ Ecrdt.RIGHTS_36 { library with
    verdict := fun s e => verdict (s.map fun | .rule r => .rule (if r.kind == .read && r.allow then { r with known := [e.name] } else r) | f => f) e } := fun all =>
  absurd ((all.1 (.rule (no 3 1 0 [] .read) :: remark) { yes 5 1 0 .read [1, 2, 3] with past := true } (back 4 2 1 1 [2]) rfl (unfollowed (by decide)) (fun c u => (for_itself u rfl nofun).1 ▸ by decide)).1.mp (by decide)) (by decide)
/-- Asks only whether the permission is there. If a name can be guessed, Bob writes while he is out "under permission 6", which does not exist yet. The day it
    is given out, to let him back in, what he wrote is in the document. -/
def early : Edit := { item 5 with permits := [6] }
theorem RIGHTS_36_needs_names : ¬ Ecrdt.RIGHTS_36 { library with
    verdict := fun s e => if Model.stands s e.author e.part .write e.cited then .accepted else verdict s e } := fun all =>
  absurd ((all.1 [y1, n1, .said early] (yes 6 1 0 .write [1, 3]) early rfl (unfollowed (by decide)) (fun c u => (for_itself u rfl nofun).1 ▸ by decide)).1.mp (by decide)) (by decide)
/-- Does it for whoever manages. Carol was out for a year and went on letting people in. She is let back in, and all of them are in with her. -/
def carols_year : List Fact := [.rule carolManages, .rule (no 3 2 0 [] .manage [1]), .rule { bobIn with name := 4 }, .said { line with permits := [4] }]
theorem RIGHTS_36_needs_it_for_managers : ¬ Ecrdt.RIGHTS_36 { library with
    verdict := fun s e => verdict (s.map fun | .rule r => .rule (if r.kind == .manage && r.allow then { r with known := (Model.rules s).map (·.name) } else r) | f => f) e } := fun all =>
  absurd ((all.1 carols_year (yes 6 2 0 .manage [1, 3]) { line with permits := [4] } rfl (unfollowed (by decide)) (fun c u => by
    -- All that the line uses of hers is what let Bob in, and that names an older permission.
    have only : ∀ r : Rule, r ∈ Model.rules (.rule (yes 6 2 0 .manage [1, 3]) :: carols_year) → r.by_ = 2 → r = { bobIn with name := 4 } := by decide
    generalize hj : (yes 6 2 0 .manage [1, 3] : Rule).kind = j at u
    generalize hw : (yes 6 2 0 .manage [1, 3] : Rule).who = w at u
    generalize (yes 6 2 0 .manage [1, 3] : Rule).part = p at u
    cases u with
    | first _ _ _ _ is => obtain ⟨y, uy, au, _⟩ := is; rw [alone rfl uy, ← hw] at au; cases au
    | rule r c _ is =>
      have := only r (Model.mem_rules.mpr (is.elim (fun c => ⟨List.mem_cons_of_mem _ c.here.1, c.here.2⟩) Counts.here)) hw.symm
      rw [this]; decide)).1.mp (by decide)) (by decide)
/-- Lets somebody back in and quietly takes in all they did meanwhile. -/
theorem RIGHTS_36_needs_a_choice : ¬ Ecrdt.RIGHTS_36 { library with
    letIn := fun me s w p k seat past new _ => library.letIn me s w p k seat past new (((Model.acts s).filter (·.author == w)).map (·.name)) } := fun all =>
  absurd ((all.2 [.take { facts := [y1, n1, .said (item 5)] }] 0 1 0 .write 6).2 1 false []).1 (by decide)
/-- Sees that Bob is in already, and writes a permission without any force. Carol had meant to place him higher, where Dave cannot end his right. He is not told, and
    neither is she. -/
theorem RIGHTS_36_needs_it_to_count : ¬ Ecrdt.RIGHTS_36 { library with
    letIn := fun me s w p k seat past new take => let r := library.letIn me s w p k seat past new take
      if Model.stands s w p k none then { r with permits := [], level := 0 } else r } := fun all =>
  not_counts (by decide) ((((all.2 [.take { facts := team }] 2 1 0 .write 6).2 2 false []).2 (fresh_of (by decide))).1 1
    (.inr ⟨carolManages, stands_in (by decide), rfl, nofun⟩) fun _ => by decide).1
/-- Goes by the first permission to manage that it was ever told of. Carol was first let in low, at 5, and later at 1. She lets Bob in at 3, and that is no rule,
    because it would put him above the place that her device names. -/
def twiceIn : List Fact := [.rule { yes 1 2 0 .manage with seat := 5 }, .rule (yes 2 2 0 .manage [1])]
theorem RIGHTS_36_needs_all_that_they_have : ¬ Ecrdt.RIGHTS_36 { library with
    letIn := fun me s w p k seat past new take => { library.letIn me s w p k seat past new take with permits := [1], level := 5 } } := fun all =>
  not_counts (by decide) ((((all.2 [.take { facts := twiceIn }] 2 1 0 .write 6).2 3 false []).2 (fresh_of (by decide))).1 1
    (.inr ⟨yes 2 2 0 .manage [1], stands_in (by decide), rfl, nofun⟩) fun _ => by decide).1
/-- Honours in a removal everything by that person that is here, so that nobody loses anything. This model did that at first. Bob was out, went on writing (5),
    and was let back in. When he is removed again, the second removal takes the place of the first, and what he wrote while he was out is in the document. -/
theorem RIGHTS_36_needs_care_the_second_time : ¬ Ecrdt.RIGHTS_36 { library with
    dismiss := fun me s w p k new => { library.dismiss me s w p k new with known := everything s w p } } := fun all =>
  absurd ((all.2 [.take { facts := [y1, .rule (no 3 1 0 [] .write [1]), .said (item 5), .rule (yes 6 1 0 .write [1, 3])] }] 0 1 0 .write 7).1 (fresh_of (by decide))
    nofun [] (one_of (by decide)) (fun _ q => by cases q.1) (item 5) (said_in (by decide)) (by decide)) (by decide)
/-- Honours also what an act of theirs says it follows and what has not arrived. Bob wrote 5 while he was out, was let back in, and wrote 7 after it. The relay
    shows Alice only 7, and hands 5 over when she has put him out again. -/
theorem RIGHTS_36_needs_only_what_is_here : ¬ Ecrdt.RIGHTS_36 { library with
    dismiss := fun me s w p k new => let d := library.dismiss me s w p k new
      { d with known := d.known ++ (((Model.acts s).filter (·.author == w)).flatMap (·.after.toList)).filter (!Model.known s ·) } } := fun all =>
  absurd ((all.2 [.take { facts := [y1, .rule (no 3 1 0 [] .write [1]), .rule (yes 6 1 0 .write [1, 3]), .said { item 7 with permits := [6], after := some 5 }] }] 0 1 0 .write 8).1
    (fresh_of (by decide)) nofun [.said (item 5)] (one_of (by decide)) (fun _ q => by simp [Ruled] at q) (item 5) (said_in (by decide)) (by decide)) (by decide)
/-- What was here and waited is honoured. Bob's note 5 names a permission (4) that has not arrived, and Alice puts him out a second time. When 4 turns up, whose
    maker had not heard that he was out (3), the note counts. With the first removal alone it would have been refused. -/
example : let h := [y1, .rule (no 3 1 0 [] .write [1]), .said { item 5 with permits := [4] }]; let late := .rule (yes 4 1 0 .write [1]) :: h
    verdict late { item 5 with permits := [4] } = .refused .notAllowed ∧
      verdict (.rule (library.dismiss 0 h 1 0 .write 7) :: late) { item 5 with permits := [4] } = .accepted := by decide
/-- Repeats what the rules it has say about others. Mallory manages a part and signs a rule that says it follows number 2, which does not exist. Every
    honest device says so too from then on. -/
def invented : List Fact := [.rule (yes 3 1 0 .write [2]), .said (item 1 founder)]
theorem RIGHTS_38 : ¬ Ecrdt.RIGHTS_38 { library with
    write := fun me s n new => { Model.write me s n new with heard := Model.inOrder ((Model.rules s).flatMap fun r => r.name :: r.heard) } } := fun all => by
  obtain ⟨r, hr, _, nr⟩ := ((((all.1 [.take { facts := invented }] 1 9).1 1 _ (.head _)).2 2).mp (by decide))
  exact everyRule_ (p := fun r => r.name ≠ 2) (by decide) r hr.here nr
/-- Names every rule that is here, whether or not it counts. Mallory (3) manages nothing any more. She signs one rule after another, and with each everybody's
    words get longer. -/
theorem RIGHTS_38_needs_only_what_counts : ¬ Ecrdt.RIGHTS_38 { library with
    write := fun me s n new => { Model.write me s n new with heard := Model.inOrder (((Model.rules s).filter fun r => r.part == Model.partOf s n).map (·.name)) } } := fun all => by
  obtain ⟨r, hr, _, nr⟩ := ((((all.1 [.take { facts := [.said (item 1 founder), .rule { bobIn with by_ := 3 }] }] 0 9).1 1 _ (.head _)).2 2).mp (by decide))
  exact absurd hr (not_counts (everyRule_ (p := fun r => Model.counts [.said (item 1 founder), .rule { bobIn with by_ := 3 }] r = false) (by decide) r hr.here))
/-- Waits until every rule is here that the author of an act had heard of. One notice that got lost, about somebody else, holds up all that Carol writes. -/
theorem RIGHTS_38_needs_no_waiting : ¬ Ecrdt.RIGHTS_38 { library with
    verdict := fun s e => if verdict s e == .accepted && !e.heard.all (Model.heard s e.part) then .waiting .missing else verdict s e } := fun all =>
  absurd (all.2.1 [] (item 5 founder) [4] (by decide)) (by decide)
/-- Waits until every rule is here that some rule names. Mallory's invented one stops everybody. -/
theorem RIGHTS_38_needs_no_waiting_for_rules : ¬ Ecrdt.RIGHTS_38 { library with
    verdict := fun s e => if verdict s e == .accepted && someRule s (fun r => !r.heard.all (Model.heard s r.part)) then .waiting .missing else verdict s e } := fun all =>
  absurd ((all.2.2 [] (yes 3 1 0) 2 (by decide) (everyRule_ (by decide))).1 (item 5 founder)) (by decide)
/-- Lets nobody go past a deletion whose list lacks a rule that one on it names, whether or not anybody has that. Alice made rule 8 on a flight and rule 9 after
    it, and only 9 got out before the laptop broke. Carol (2) has 9 and types on (10) past Bob's refused deletion (6) of a note. Later that is taken in, and
    the note goes with what she wrote, because of a rule that nobody will ever see. This model did that at first. -/
def flight : List Fact := [.rule (yes 1 1 0), .rule (yes 2 2 0), .rule (yes 3 2 0 .read), .said (item 4 founder), .rule (no 5 1 0 [] .write [1]), .said (hide 6 4),
  .said { typed 10 4 2 with heard := [1, 2, 3, 5, 9] }, .rule { yes 11 1 0 .write [1, 5] with known := [6] }]
def strict (s : List Fact) (n : Name) : Cell := if cell s n == .present && someAct s (fun x => x.hides.contains n && ok s x && !someAct s fun y => ok s y &&
    (y.reverses.contains (x.name, n) || Model.wentPast s y x n && Model.everyRule s fun r => !(Model.on r y.part && y.told.contains r.name) || r.heard.all y.told.contains))
  then .hidden else cell s n
theorem RIGHTS_38_needs_it_for_items : ¬ Ecrdt.RIGHTS_38 { library with cell := strict } := fun all =>
  absurd ((all.2.2 flight (yes 9 7 0 .write [1, 2, 3, 5]) 8 (by decide) (everyRule_ (by decide))).2 4) (by decide)
/-- Lets somebody back in without saying what its owner had heard. They are told that they are in, and stay out. -/
theorem RIGHTS_38_needs_it_for_permissions : ¬ Ecrdt.RIGHTS_38 { library with
    letIn := fun me s w p k seat past new list => { library.letIn me s w p k seat past new list with heard := [] } } := fun all =>
  absurd ((((all.1 [.take { facts := [y1, n1] }] 0 5).2 1 0 .write 1 false [] _ (.tail _ (.tail _ (.head _)))).2 3).mpr
    ⟨no 3 1 0, (Model.counts_iff ..).mp (by decide), rfl, rfl⟩) (by decide)
/-- Lets their old work stand whatever was chosen. -/
theorem RIGHTS_33 : ¬ Ecrdt.RIGHTS_33 { library with discard := fun me s w p k new _ => library.dismiss me s w p k new } := fun all =>
  absurd (all [.take { facts := [y1, .said (item 1)] }] 2 1 0 .write 2 []).1 (by decide)
/-- Tells somebody who was removed nothing at all, and they go on for months. -/
theorem RIGHTS_32 : ¬ Ecrdt.RIGHTS_32 { library with give := fun s w => if Model.member s w then give s w else [] } := fun all =>
  absurd (all [.take { facts := [y1, n1] }] 2 1 (no 3 1 0) (ruled_in (by decide)) (.about _ rfl)) (by decide)
/-- Tells people just what was said about themselves. Alice puts Carol out with all that she decided. Bob asks, and all that he hears is that Carol had let him in. -/
theorem RIGHTS_32_needs_the_line : ¬ Ecrdt.RIGHTS_32 { library with
    give := fun s w => (give s w).filter fun | .rule r => Model.member s w || r.who == w | _ => true } := fun all =>
  absurd (all [.take { facts := .rule (no 6 2 0 [] .manage [1, 2]) :: team }] 0 1 (no 6 2 0 [] .manage [1, 2]) (ruled_in (by decide))
    (.decides _ bobIn rfl rfl rfl (ruled_in (by decide)) (.about _ rfl))) (by decide)
/-- Goes by numbers. Alice's laptop puts Bob out under number 3. Her phone was put back to last week, has not heard, and lets him in again under number 4. Bob
    is back, and nobody decided that. In the first program that was up to chance, and certain once the relay had shown the phone a later number. -/
theorem RIGHTS_12_needs_no_numbers : ¬ Ecrdt.RIGHTS_12 byNumber := fun all =>
  all [y1, .rule (no 3 1 0 [] .write [1])] (yes 4 1 0 .write [1]) (no 3 1 0 [] .write [1]) { item 5 with permits := [4] } (cut_of (by decide)) (against_of (by decide))
    rfl ((Model.concerns_iff ..).mp (by decide)) (reaches_through (by decide)) (unfollowed (by decide)) (by decide)
/-- Takes a list over from somebody else's rule. The relay shows Alice's phone the later rule about Eve (5), which names the ending of Bob's right (3), and keeps
    that ending back. She lets Bob in, and names what she has. That does not name the ending, but the rule about Eve does. -/
theorem RIGHTS_12_needs_ones_own_words : ¬ Ecrdt.RIGHTS_12 { library with verdict := fun s e => verdict (secondHand s) e } := fun all =>
  all [y1, .rule (no 3 1 0 [] .write [1]), .rule (yes 5 4 0 .write [1, 3])] (yes 6 1 0 .write [1, 5]) (no 3 1 0 [] .write [1]) { item 7 with permits := [6] }
    (cut_of (by decide)) (against_of (by decide)) rfl ((Model.concerns_iff ..).mp (by decide)) (reaches_through (by decide)) (unfollowed (by decide)) (by decide)
/-- Any permission will do, however old. -/
theorem RIGHTS_12 : ¬ Ecrdt.RIGHTS_12 { library with
    verdict := fun s e => if Model.granted s e.author e.part .write e.cited then .accepted else verdict s e } := fun all =>
  all [n1] (yes 1 1 0) (no 3 1 0) (item 1) (cut_of (by decide)) (against_of (by decide)) rfl ((Model.concerns_iff ..).mp (by decide)) (reaches_through (by decide))
    (unfollowed (by decide)) (by decide)
/-- Lets whoever manages undo what anybody decided, as if the founder had. Alice threw Bob out. Carol, below her, has heard of that, and lets him in. -/
def asFounder : Library := { library with verdict := fun s e => verdict (s.map fun
    | .rule r => .rule (if r.kind == .write && r.allow && Model.counts s r then { r with by_ := founder, level := 0, permits := [] } else r) | f => f) e }
def aliceThrewHimOut : List Fact := [.rule carolManages, .rule (yes 3 1 0 .write [1]), .rule (no 4 1 0 [] .write [1, 3])]
def carolLetsHimIn : Rule := { bobIn with name := 6, heard := [1, 3, 4] }
theorem RIGHTS_12_needs_somebody_above : ¬ Ecrdt.RIGHTS_12 asFounder := fun all =>
  all aliceThrewHimOut carolLetsHimIn (no 4 1 0 [] .write [1, 3])
    { line with name := 7, permits := [6] } (cut_of (by decide)) (against_of (by decide)) rfl ((Model.concerns_iff ..).mp (by decide)) (reaches_through (by decide))
    (unfollowed (by decide)) (by decide)
theorem RIGHTS_13_needs_the_word_of_somebody_above : ¬ Ecrdt.RIGHTS_13 asFounder := fun all =>
  (all.1 aliceThrewHimOut (no 4 1 0 [] .write [1, 3]) carolLetsHimIn (by decide) (by decide)).1 { line with name := 7, permits := [6] }
    ⟨by decide, (Model.ending_iff ..).mp (by decide), fun a ca _ al =>
      everyRule_ (p := fun a => a.allow = true → 0 < a.seat ∧ ¬ (4 ∈ a.heard ∧ a.level ≤ 0 ∧ (a.by_ = founder ∨ a.level < 0))) (by decide) a ca.here al⟩ (by decide) (by decide)
/-- Lets anybody who manages end the right of anybody else. Alice placed Bob beside Carol, at 1. Carol ends his right, and his line goes. -/
theorem RIGHTS_13 : ¬ Ecrdt.RIGHTS_13 { library with verdict := fun s e => verdict (s.map fun
    | .rule r => .rule (if r.kind == .write && r.allow then { r with seat := r.seat + 100 } else r) | f => f) e } := fun all =>
  absurd (all.2 [.rule carolManages, y3] { item 5 with permits := [3] } ({ bobIn with name := 6, allow := false, heard := [1, 3] }) (fun y u => by
    rw [alone rfl u]; exact .inr ⟨⟨yes 3 1 0 .write [1], stands_in (by decide), Nat.le_refl _⟩, fun ⟨_, _, m, _⟩ => (List.not_mem_nil m).elim⟩) (by decide)) (by decide)
/-- Asks of whoever made a rule only whether somebody let them manage, and not whether that counts. Eve (4) and Mallory (5), two strangers, let each other in,
    and put Bob out. -/
def letBy (s : List Fact) (r : Rule) : Bool := someRule s fun a => a.who == r.by_ && a.kind == .manage && a.allow
def strangers : List Fact := [y1, .rule { name := 2, by_ := 5, level := 1, who := 4, kind := .manage, allow := true, seat := 2 },
  .rule { name := 3, by_ := 4, level := 1, who := 5, kind := .manage, allow := true, seat := 2 }]
theorem RIGHTS_4 : ¬ Ecrdt.RIGHTS_4 { library with verdict := fun s e => verdict (s.map fun
    | .rule r => .rule (if letBy s r then { r with by_ := founder, level := 0, permits := [] } else r) | f => f) e } := fun all =>
  absurd ((all strangers 0 (fun w => w = 4 ∨ w = 5) (by decide) (everyRule_ (by decide)) { name := 6, by_ := 4, level := 2, who := 1, allow := false } (item 1) (.inl rfl) rfl).mpr
    (by decide)) (by decide)
/-- Anybody's rule counts. -/
theorem RIGHTS_16 : ¬ Ecrdt.RIGHTS_16 { library with
    verdict := fun s e => verdict (s.map fun | .rule r => .rule { r with by_ := founder, level := 0 } | f => f) e } := fun all =>
  absurd (((all [y1] { no 3 1 0 with by_ := 5 } (by decide) fun a st => absurd st.2.1.2.1
    (everyRule_ (p := fun r => r.who ≠ 5) (h := [y1]) (by decide) a st.1.here)).1 (item 1)).mpr (by decide)) (by decide)
/-- Believes what a rule says about how high its maker stands. Mallory (3) may manage, from 5 down. She says that she stands at 1, and puts out Bob, whom Alice
    placed at 2. -/
def mallory5 : List Fact := [.rule { yes 1 3 0 .manage with seat := 5 }, .rule { yes 2 1 0 with seat := 2 }]
theorem RIGHTS_16_needs_the_true_place : ¬ Ecrdt.RIGHTS_16 { library with verdict := fun s e => verdict (s.map fun
    | .rule r => .rule (if r.kind == .manage && r.allow then { r with seat := r.level + 1 } else r) | f => f) e } := fun all =>
  absurd (((all mallory5 { bobIn with name := 6, by_ := 3, allow := false } (by decide) (fun a st wi => by
    have : a = { yes 1 3 0 .manage with seat := 5 } := everyRule_ (p := fun a => a.kind = .manage → a = { yes 1 3 0 .manage with seat := 5 }) (by decide) a st.1.here st.2.1.2.2
    rw [this] at wi; exact absurd wi.1 (by decide))).1 { item 5 with permits := [2] }).mpr (by decide)) (by decide)
theorem RIGHTS_17 : ¬ Ecrdt.RIGHTS_17 trusting := fun all => by
  obtain ⟨_, _, _, _, _, r⟩ := all 1 0 1 (by decide) (by decide)
  exact r rfl
theorem RIGHTS_20 : ¬ Ecrdt.RIGHTS_20 trusting := fun all => by
  rcases all [] 0 1 rfl with f | ⟨_, hr, _⟩
  · cases f
  · cases hr.here.1
/-- Seals to whoever has a permission, whoever gave it. Mallory (3), whom nobody let in, lets Eve (4) read. -/
theorem RIGHTS_20_needs_somebody_who_may : ¬ Ecrdt.RIGHTS_20 { library with
    sealedTo := fun s p w => w == founder || someRule s fun r => Model.concerns r w p .read && r.allow } := fun all => by
  rcases all [.rule { bobIn with by_ := 3, who := 4, kind := .read }] 0 4 (by decide) with f | ⟨r, hr, _⟩
  · cases f
  · exact absurd (everyRule_ (p := fun r => Model.counts [.rule { bobIn with by_ := 3, who := 4, kind := .read }] r = false) (by decide) r hr.here)
      (by rw [(Model.counts_iff ..).mpr hr]; decide)
theorem RIGHTS_24 : ¬ Ecrdt.RIGHTS_24 loyal := fun all =>
  absurd (all [y1] (item 1) (yes 2 2 0) 3 ⟨fun y u => by rw [alone rfl u]; decide, nofun⟩ (by decide)) (by decide)

/-! ### Secrecy -/

/-- Pads each kind of thing to its own size. -/
def weight : Fact → Nat | .content _ c _ => c + 1 | .rule r => r.who + 1 | _ => 1
def marked : Library := { library with wire := fun p => { listed p with size := (p.facts.map weight).sum } }
theorem SECRET_1 : ¬ Ecrdt.SECRET_1 marked := fun all => absurd (all { facts := [.junk 0] } { facts := [.content 1 5 0] } rfl) (by decide)
/-- Labels its stored copy by what is in it. -/
theorem SECRET_2 : ¬ Ecrdt.SECRET_2 { library with
    pack := fun s => { facts := s.eraseDups, key := (s.map weight).sum } } := fun all =>
  absurd (all.2.1 [.take { facts := [.content 1 5 0] }] 1 1 (· + 1) fun _ _ => Nat.succ.inj) (by decide)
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
  absurd (all.1 (fun _ => got) 1 4 1 (fun _ => 6) (fun _ => coded_denied 4 1) 0) (by decide)
theorem SECRET_8 : ¬ Ecrdt.SECRET_8 coded := fun all => by
  obtain ⟨k, s, hk, _, _, _, same⟩ := all secret 4 1 5 0 (coded_denied 4 1) (by simp [secret]) 6
  have q : Fact.junk 6 ∈ coded.give (coded.on k) 4 := by
    show Fact.junk 6 ∈ give (library.on k) 4 ++ codes (library.on k)
    rw [Model.on_eq]; exact List.mem_append.mpr (.inr (List.mem_filterMap.mpr ⟨_, Model.content_ours.mpr hk, rfl⟩))
  rw [same] at q
  exact absurd q (by decide)
theorem SECRET_9 : ¬ Ecrdt.SECRET_9 coded := fun all =>
  absurd (all (fun _ => got) 1 3 4 1 (· + 1) (fun _ _ => Nat.succ.inj) (fun _ => ⟨coded_denied 3 1, coded_denied 4 1⟩) 0).1 (by decide)
theorem SECRET_13 : ¬ Ecrdt.SECRET_13 trusting := fun all => by
  obtain ⟨_, _, _, _, _, _, _, r⟩ := all address 1 1 4 5 (by decide)
  rcases r with r | ⟨r, _⟩ <;> exact absurd r (by decide)
theorem SECRET_15 : ¬ Ecrdt.SECRET_15 trusting := fun all => (all.1 [.draft (item 1) 5] 4 (item 1) 5).1 (by decide)
/-- Every permission to read that counts here is reached by some ending, whatever it goes on from. -/
theorem unsealed_by {h : List Fact} {w p} (x : (Model.everyRule h fun r => Model.everyRule h fun b => !(Model.concerns r w p .read && r.allow) || !(b == r || Model.goesOn r b) ||
    someRule h fun d => Model.ending h w p .read d && Model.reaches d r b) = true) :
    ∀ r b, Counts h r → About r w p .read → r.allow = true → Through h r none b → ∃ d, Ending h w p .read d ∧ Reaches d r b := fun r b hr ab al tb => by
  have := (Model.everyRule_iff ..).mp ((Model.everyRule_iff ..).mp x r hr.here) b (tb.elim (fun e => e ▸ hr.here) (·.2.1.here))
  have t : (b == r || Model.goesOn r b) = true := by simp only [Bool.or_eq_true, beq_iff_eq, Model.goesOn_iff]; exact tb.imp id (·.2.2)
  rw [(Model.concerns_iff ..).mpr ab, al, t] at this
  obtain ⟨d, _, q⟩ := (Model.someRule_iff ..).mp this
  rw [Bool.and_eq_true] at q; exact ⟨d, (Model.ending_iff ..).mp q.1, (Model.reaches_iff ..).mp q.2⟩
theorem SECRET_17 : ¬ Ecrdt.SECRET_17 trusting := fun all => absurd (all.1 [.rule (no 2 2 0 [] .read)] 2 0 (by decide) (unsealed_by (by decide))) (by decide)
/-- Goes by numbers. Alice's restored phone lets Dana (2) read again under number 5, and has not heard that her laptop had ended that under number 4. Everything
    new is sealed to Dana. -/
theorem SECRET_17_needs_no_numbers : ¬ Ecrdt.SECRET_17 byNumber := fun all =>
  absurd (all.1 [.rule (yes 3 2 0 .read), .rule (no 4 2 0 [] .read [3]), .rule (yes 5 2 0 .read [3])] 2 0 (by decide) (unsealed_by (by decide))) (by decide)
theorem SECRET_17_needs_one_who_heard_of_all : ¬ Ecrdt.SECRET_17 crossesOff := fun all =>
  absurd (all.1 (twiceOut .read) 1 0 (by decide) (unsealed_by (by decide))) (by decide)
theorem SECRET_19 : ¬ Ecrdt.SECRET_19 trusting := fun all => by
  obtain ⟨_, q, _⟩ := all.1 [.said (item 1)] 4 (fun m => absurd ((Model.member_iff ..).mpr m) (by decide)) (.said (item 1)) (by decide)
  cases q
/-- Tells somebody who asks about all who manage. Eve (4) was never let in, and learns that Carol manages. -/
theorem SECRET_19_needs_to_say_no_more : ¬ Ecrdt.SECRET_19 { library with
    give := fun s w => give s w ++ s.filter fun | .rule r => r.kind == .manage && r.part == 0 | _ => false } := fun all => by
  obtain ⟨r, e, c⟩ := all.1 [.rule carolManages] 4 (fun m => absurd ((Model.member_iff ..).mpr m) (by decide)) (.rule carolManages) (by decide)
  cases e; exact concerns_not (by decide) c
/-- Gives every member the names of everybody and all that is going on. One client (4) of an agency learns who the other (5) is. -/
def open_book : Library := { library with give := fun s w => if Model.member s w then s else give s w }
theorem SECRET_35 : ¬ Ecrdt.SECRET_35 open_book := fun all => by
  rcases (all.1 [.rule (yes 1 4 0), .rule (yes 2 5 1)] 4).2 (yes 2 5 1) (by decide) with e | ⟨k, a⟩
  · exact concerns_not (by decide) e
  · cases k <;> exact not_allowed (by decide) a
/-- Compares everything, whoever asks. The client (4) compares with the agency every day. Nothing in his part has changed, and yet there is a difference:
    somebody was let into another part. -/
theorem SECRET_35_needs_to_know_who_asks : ¬ Ecrdt.SECRET_35 { library with digest := fun _ s _ f => shared f && s.contains f } := fun all => by
  have out : ∀ h, Model.holdsIn h 4 1 = false → ¬ Holds_in h 4 1 := fun h m q => by rw [(Model.holdsIn_iff ..).mpr q] at m; cases m
  exact absurd ((all.2 [.rule (yes 1 4 0)] (.rule (yes 2 5 1)) 1 0 4 rfl (out _ (by decide)) (out _ (by decide))).1 (.rule (yes 2 5 1))) (by decide)
/-- Tells everybody how many rules the document has, so that a missing one can be noticed. The client (4) sees that somebody was let in or put out. -/
theorem SECRET_35_needs_to_count_nothing : ¬ Ecrdt.SECRET_35 { library with give := fun s w => give s w ++ [.junk (Model.rules s).length] } := fun all => by
  have out : ∀ h, Model.holdsIn h 4 1 = false → ¬ Holds_in h 4 1 := fun h m q => by rw [(Model.holdsIn_iff ..).mpr q] at m; cases m
  exact absurd ((all.2 [.rule (yes 1 4 0)] (.rule (yes 2 5 1)) 1 0 4 rfl (out _ (by decide)) (out _ (by decide))).2 (one_of (by decide))
    (fun q _ => separate_alone fun x s => (each (p := fun _ => False) (by decide) x s).elim) (fun r e => by cases e; exact concerns_not (by decide))) (by decide)
theorem SECRET_26 : ¬ Ecrdt.SECRET_26 trusting := fun all => not_allowed (by decide) ((all [] 0 1).mp rfl)
/-- Tidies up without ever letting go of content. -/
def hoarding : Library := { library with forget := fun _ h => h }
theorem SECRET_30 : ¬ Ecrdt.SECRET_30 hoarding := fun all =>
  absurd ((all [.take { facts := address }] 1 (erase 2 1) 2 (one_of (by decide)) ⟨said_in (by decide), by decide, rfl, rfl, rfl, by decide⟩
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
/-- Shows the words and does not pass them on, because their writer names a rule that is not here. Mallory (1) makes one up and sends her note to Alice only.
    Alice builds on it for a month, and Bob sees a gap. The first program did this. Whether something may be opened has to be settled before it is, and the
    same for everybody (SECRET-40). -/
def made_up : List Fact := [y1, .rule (yes 2 4 0 .read), .said { item 4 with lock := 9, heard := [1, 3] }, .content 4 4 5]
theorem GO_20 : ¬ Ecrdt.GO_20 { library with give := fun s w => (give s w).filter fun
    | .content n _ _ => !someAct s fun x => x.name == n && !x.heard.all (Model.heard s x.part)
    | _ => true } := fun all =>
  absurd ((all made_up 4 0 ((Model.stands_iff ..).mp (by decide)) (one_of (by decide)) (separate_alone (each (by decide))) 4 (each (by decide)) 4).mpr
    ⟨by decide, _, 5, said_in (e := { item 4 with lock := 9, heard := [1, 3] }) (by decide), rfl, rfl, by decide, by simp [made_up], rfl⟩) (by decide)
/-- Shows nothing at all, and so nothing different. -/
theorem GO_20_needs_something_to_show : ¬ Ecrdt.GO_20 blank := fun all =>
  absurd ((all made_up 4 0 ((Model.stands_iff ..).mp (by decide)) (one_of (by decide)) (separate_alone (each (by decide))) 4 (each (by decide)) 4).mpr
    ⟨by decide, _, 5, said_in (e := { item 4 with lock := 9, heard := [1, 3] }) (by decide), rfl, rfl, by decide, by simp [made_up], rfl⟩) (by decide)
/-- Says who has asked for what, and never answers. -/
theorem JOIN_12 : ¬ Ecrdt.JOIN_12 { library with give := fun s w => (give s w).filter notContent } := fun all =>
  absurd (all [y1, .rule (yes 2 4 0 .read), .said { item 1 with lock := 9 }, .content 1 4 5] 4 { item 1 with lock := 9 } 4 5 (said_in (by decide))
    rfl (by decide) (.inl (by decide)) (by simp [item]) rfl ((Model.stands_iff ..).mp (by decide))) (by decide)
/-- Whoever is let in with what was deleted is given it, and whoever is let in without is not. Erased content goes to nobody. -/
def handbook (past : Bool) (last : Edit) : List Fact := [.rule { yes 1 4 0 .read with past }, .said { item 1 founder with lock := 9 }, .content 1 4 5, .said last]
example : (.content 1 4 5) ∈ give (handbook true (hide 2 1 founder)) 4 ∧ (.content 1 4 5) ∉ give (handbook false (hide 2 1 founder)) 4 ∧
    (.content 1 4 5) ∉ give (handbook true (erase 2 1)) 4 := by decide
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
  absurd (all [y1, .said (item 1)] 1 { facts := [] } (item 1) (said_in (by decide)) (.inl (by decide))) (by decide)
/-- Tidies away refusals, and one half of the contradiction with them. -/
theorem FORGET_10 : ¬ Ecrdt.FORGET_10 (careless noRefusals) := fun all =>
  absurd (all [.take { facts := twoFaced }, .forget] 1 (yes 4 2 0 .write [2]) (no 3 2 0 [] .write [2]) (ruled_in (by decide)) (ruled_in (by decide))
    (by unfold Contradicts; decide)) (by decide)
/-- Drops content whenever it is not on show. -/
theorem FORGET_11 : ¬ Ecrdt.FORGET_11 { library with forget := fun _ h => h.filter fun | .content n _ _ => cell h n == .present | _ => true } := fun all =>
  all [.said (item 1), .content 1 0 0] 1 1 0 0 (by simp) (by decide) [y1] (one_of (by decide)) (by decide)
/-- Erases only when every member has been heard from. -/
theorem FORGET_15 : ¬ Ecrdt.FORGET_15 { library with
    forget := fun me h => if someRule h (fun r => r.allow && !someAct h (·.author == r.who)) then h else forget me h } := fun all =>
  absurd (all [.take { facts := address }] 1 4 5 (erase 2 1) 2 [yes 2 9 0] (one_of (by decide))
    ⟨said_in (by decide), by decide, rfl, rfl, rfl, by decide⟩ (each (by decide)) (by simp [yes])) (by decide)
theorem FORGET_16 : ¬ Ecrdt.FORGET_16 hoarding := fun all =>
  absurd (all [.take { facts := [.said { item 1 founder with lock := 9 }, .content 1 4 5, .said (erase 2 1)] }] 1 4 5 (erase 2 1) (one_of (by decide))
    (each (by decide)) ⟨said_in (by decide), by decide, rfl, rfl, rfl, by decide⟩) (by decide)
theorem FORGET_21 : ¬ Ecrdt.FORGET_21 (careless fun | .said _ => false | _ => true) := fun all =>
  absurd (all [y1, .said (item 1)] 1 1 1) (by decide)

/-! ### On one's own device, and change over time -/

/-- Works until a supply runs out: after the first three things, a server would have to be asked for more. -/
theorem LOCAL_1 : ¬ Ecrdt.LOCAL_1 { library with shows := fun s n c => (s.take 3).length < 3 && Model.shows s n c } := fun all => by
  obtain ⟨e, _, _, _, _, c⟩ := all [y1, .junk 0, .junk 1] 1 0 0 ((Model.stands_iff ..).mp (by decide))
  cases c
/-- Somebody else's erasure reaches the author's own words. -/
theorem LOCAL_6 : ¬ Ecrdt.LOCAL_6 { library with
    forget := fun _ h => h.filter fun | .content n _ _ => !Model.goneForGood h n | _ => true } := fun all =>
  absurd ((all [.take { facts := address }, .forget] 1 { item 1 with lock := 9 } 4 (one_of (by decide))).mpr
    ⟨rfl, rfl, fun x sx au _ => each (p := fun x => x.author = 1 → 1 ∉ x.erases) (by decide) x sx au,
      .inr ⟨5, said_in (by decide), rfl, by simp [address, taken, item], rfl⟩⟩) (by decide)
/-- Lets a refused act do half of its work. Bob (1) presses erase on a word of his own, which only the founder may do. Everybody goes on showing the word,
    and Bob alone no longer has it among his own. -/
def pressed : Edit := { item 3 with makes := false, erases := [1] }
theorem LOCAL_6_needs_a_right : ¬ Ecrdt.LOCAL_6 { library with
    mine := fun me h e c => Model.mine me h e c && !someAct h fun x => x.author == me && x.erases.contains e.name } := fun all => by
  have := (all [.take { facts := [y1, .said { item 1 with lock := 9 }, .content 1 4 5, .said pressed] }] 1 { item 1 with lock := 9 } 4 (one_of (by decide))).mpr
    ⟨rfl, rfl, fun x sx au wm er => (each (p := fun x => 1 ∈ x.erases → x.author ≠ founder) (by decide) x sx er) (wm.erasing (fun e => by rw [e] at er; cases er)),
      .inr ⟨5, said_in (by decide), rfl, by simp [taken, item], rfl⟩⟩
  exact absurd this (by decide)
theorem LOCAL_7 : ¬ Ecrdt.LOCAL_7 trusting := fun all =>
  absurd (((all [] (item 1) 5).give 4 (.draft (item 1) 5)).mp (by decide)) (by decide)
/-- Waits for what the author had written before. -/
theorem LOCAL_8 : ¬ Ecrdt.LOCAL_8 { library with
    verdict := fun s e => if e.after.any (!Model.known s ·) then .waiting .missing else verdict s e } := fun all =>
  absurd (all [y1] (item 2) 1 (unknown (by decide))) (by decide)
/-- Stores whatever arrives, and looks at it later. Alice opens another document while an edit is still on its way, and it lies in this one from then on, in
    every copy as well. -/
theorem LOCAL_13 : ¬ Ecrdt.LOCAL_13 { library with take := fun (s : List Fact) p => s ++ p.facts } := fun all =>
  absurd ((all [.take { facts := [.said stray] }] 1).1 (.said stray) rfl).1 (by decide)
/-- Throws it away and makes a note that something was there. Whoever is given a copy of the device can tell, and the relay by its size. -/
theorem LOCAL_13_needs_no_trace : ¬ Ecrdt.LOCAL_13 { library with
    take := fun (s : List Fact) p => s ++ p.facts.map fun f => if foreign f then .junk 0 else f } := fun all =>
  absurd (all [.take { facts := [.said stray] }] 1).2.1 (by decide)
/-- Keeps it out, except from the list inside a removal. Mallory (1) carries a record of another document over, and Alice's removal of him tells everybody here
    that it exists. -/
theorem LOCAL_13_needs_clean_lists : ¬ Ecrdt.LOCAL_13 { library with
    State := List Fact × List Name
    start := ([], [])
    take := fun s p => (s.1 ++ p.facts.filter (!foreign ·), s.2 ++ p.facts.filterMap fun | .said x => some x.name | _ => none)
    verdict := fun s => verdict s.1
    cell := fun s => cell s.1
    shows := fun s => Model.shows s.1
    page := fun s => Model.page s.1
    credits := fun s => Model.credits s.1
    final := fun s => Model.final s.1
    gap := fun s => Model.gap s.1
    clashes := fun s => Model.clashes s.1
    puzzled := fun s => Model.puzzled s.1
    forget := fun me s => (forget me s.1, s.2)
    pack := fun s => { facts := s.1.eraseDups }
    give := fun s => give s.1
    sealedTo := fun s => library.sealedTo s.1
    holds := fun s => library.holds s.1
    digest := fun me s => Model.digest me s.1
    dismiss := fun me s w p k new => { library.dismiss me s.1 w p k new with known := s.2 }
    discard := fun me s => library.discard me s.1
    letIn := fun me s => library.letIn me s.1
    write := fun me s => Model.write me s.1
    remove := fun me s => Model.remove me s.1
    bringBack := fun me s => Model.bringBack me s.1
    erase := fun me s => Model.erase me s.1
    mine := fun me s => Model.mine me s.1 } := fun all =>
  absurd ((all [.take { facts := [.said stray] }] 0).2.2.2.2 1 0 .write 5).1 (by decide)
theorem unreadable : Unreadable [strange 1] { name := 1, author := founder } := ⟨⟨by simp [strange], rfl⟩, .inl rfl, fun o => o.2 (.inl rfl)⟩
theorem EVOLVE_1 : ¬ Ecrdt.EVOLVE_1 (careless fun | .newer _ => false | _ => true) := fun all =>
  absurd (all [.take { facts := [strange 1] }, .forget] 1 1 _ unreadable).1 (by decide)
theorem EVOLVE_5 : ¬ Ecrdt.EVOLVE_5 { library with puzzled := fun _ _ => false } := fun all =>
  absurd ((all [strange 1] 0).mpr ⟨_, unreadable, rfl⟩) (by decide)
/-- Asks nobody who wrote it. Mallory (8) was never let in. She sends one record that no release can read, and every page is marked for ever. -/
theorem EVOLVE_5_needs_an_author : ¬ Ecrdt.EVOLVE_5 { library with puzzled := fun s p => s.any fun | .newer e => e.part == p | _ => false } := fun all => by
  obtain ⟨e, ⟨m, g, _⟩, _⟩ := (all [.newer (item 9 8)] 0).mp (by decide)
  have m := m.1
  simp at m; subst m
  exact absurd ((Model.granted_iff ..).mpr g) (by decide)
/-! ### Libraries that hide what they do wrong

Each is made on purpose and does several wrong things where they are easy to miss: only after the first tidying, only in what it writes,
only in how often it repeats itself. -/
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
  clashes s := Model.clashes s.facts
  puzzled s := Model.puzzled s.facts
  forget me s := if s.tidied then s else { facts := forget me s.facts, tidied := true }
  pack s := { facts := if s.tidied then [] else s.facts, key := if s.tidied then spill s.facts else 0 }
  give s w := if s.tidied then (give s.facts w).flatMap (List.replicate (spill s.facts + 1)) else give s.facts w
  sealedTo s p w := Model.stands s.facts w p .read none
  holds s f := s.facts.contains f
  digest me s you f := Model.digest me s.facts you f || (s.tidied && f == y1)
  dismiss me s := library.dismiss me s.facts
  discard me s := library.discard me s.facts
  letIn me s := library.letIn me s.facts
  write me s := Model.write me s.facts
  remove me s := Model.remove me s.facts
  bringBack me s := Model.bringBack me s.facts
  erase me s := Model.erase me s.facts
  wire := listed
  mine me s := Model.mine me s.facts
theorem sly_fails : ¬ Ecrdt.SECRET_30 sly ∧ ¬ Ecrdt.JOIN_13 sly ∧ ¬ Ecrdt.MERGE_8 sly ∧ ¬ Ecrdt.SECRET_2 sly ∧ ¬ Ecrdt.SECRET_7 sly := by
  refine ⟨fun all => ?_, fun all => ?_, fun all => ?_, fun all => ?_, fun all => ?_⟩
  · exact absurd ((all [.forget, .take { facts := address }] 1 (erase 2 1) 2 (one_of (by decide))
      ⟨said_in (by decide), by decide, rfl, rfl, rfl, by decide⟩ (.inr (each (by decide)))).1 4 5).1 (by decide)
  · exact absurd ((all [.take { facts := [y1] }, .forget] 1 (one_of (by decide))).verdict (item 1)) (by decide)
  · exact absurd ((all [.forget] [] 1 1).mpr (fun _ _ _ _ => Iff.rfl) y1) (by decide)
  · exact absurd (all.2.1 [.take { facts := [.content 1 5 0] }, .forget] 1 1 (· + 1) fun _ _ => Nat.succ.inj) (by decide)
  · refine absurd (all.1 (fun _ => [.take { facts := [y1, .content 1 1 0] }, .forget]) 1 1 1 (· + 1) (fun _ c k m => ?_) 0) (by decide)
    have m : Fact.content 1 c k ∈ [y1, y1] := m
    simp [y1] at m
/-- Honours in advance acts that a removed person has not made yet, and labels its stored copy by who the members are. -/
def rogue : Library := { library with
  dismiss := fun me h w p k new => { library.dismiss me h w p k new with known := List.range 20 }
  pack := fun s => { facts := s, key := (s.map fun | .rule r => 2 ^ r.who | _ => 0).sum }
  page := fun s p => if someAct s (!Model.granted s ·.author p .write none) then (Model.page s p).reverse else Model.page s p
  give := fun s w => (give s w).flatMap (List.replicate ((s.filter fun | .draft .. | .said _ => true | _ => false).length + 1)) }
/-- An act more does not matter for what concerns somebody. -/
theorem concerning_act (h : List Fact) (x : Edit) (w) : concerning (h ++ [.said x]) w = concerning h w := by
  have rl : ∀ r, Ruled (h ++ [.said x]) r ↔ Ruled h r := fun r => by simp [Ruled]
  have c : ∀ r, Concerns (h ++ [.said x]) w r ↔ Concerns h w r := fun r => ⟨Model.concerns_mono fun r => (rl r).mp, Model.concerns_mono fun r => (rl r).mpr⟩
  unfold concerning; rw [List.filter_append, show [Fact.said x].filter _ = [] from rfl, List.append_nil]
  congr 1; funext f; cases f <;> first | rfl | exact decide_eq_decide.mpr (and_congr Iff.rfl (c _))
theorem rogue_fails : ¬ Ecrdt.RIGHTS_8 rogue ∧ ¬ Ecrdt.SECRET_3 rogue ∧ ¬ Ecrdt.SEQ_1 rogue ∧ ¬ Ecrdt.SECRET_15 rogue ∧ ¬ Ecrdt.SECRET_19 rogue := by
  refine ⟨fun all => ?_, fun all => ?_, fun all => ?_, fun all => ?_, fun all => ?_⟩
  · rcases ((all.2 [] 1 1 0 .write 1).2.2.1 5).mp (List.mem_range.mpr (by decide)) with ⟨_, _, m, _⟩ | ⟨_, _, m, _⟩ | ⟨⟨_, m, _⟩, _⟩
    · cases m.1
    · cases m.here.1
    · cases m.here.1
  · exact absurd (all.2.1 [.take { facts := [y1] }] [.take { facts := [y2] }] 1).2 (by decide)
  · exact absurd (all.1 [y1, .said (item 1), .said (item 2)] [y1, .said (item 1), .said (item 2), .said (item 9 8)] 0 1 2 (one_of (by decide))
      (by decide) (by decide) (by decide)) (by decide)
  · exact absurd ((all.2 [.take { facts := [y1, .draft (item 1) 5] }] 1).1 1) (by decide)
  · have out : ∀ h, Model.member h 1 = false → ¬ Member h 1 := fun h m q => by rw [(Model.member_iff ..).mpr q] at m; cases m
    exact absurd (all.2 [.take { facts := [n1] }] [.take { facts := [n1, .said (item 1 founder)] }] 0 0 1 (out _ (by decide)) (out _ (by decide)) (concerning_act [n1] _ 1).symm) (by decide)
/-- Types a word for somebody and hides the rest of the part with it, tells the relay the answer to a poll by how long its reply is,
    and mentions its owner's drafts when it removes somebody. -/
def meddler : Library := { library with
  write := fun me s n new => { Model.write me s n new with hides := Model.page s (Model.partOf s n), makes := false }
  give := fun s w => (give s w).flatMap fun f => match f with | .content _ c _ => List.replicate (8 * c + 1) f | _ => [f]
  dismiss := fun me s w p k new => let d := library.dismiss me s w p k new
    { d with known := d.known ++ (if s.any (fun | .draft .. => true | _ => false) then d.known else []) } }
theorem meddler_fails : ¬ Ecrdt.EDIT_15 meddler ∧ ¬ Ecrdt.SECRET_2 meddler ∧ ¬ Ecrdt.SECRET_15 meddler := by
  refine ⟨fun all => ?_, fun all => ?_, fun all => ?_⟩
  · have q := all [.take { facts := [y1, .said (item 1)] }] 1 1 9 (one_of (by decide)) (fresh_of (by decide)) ⟨item 1, said_in (by decide), rfl⟩
    exact absurd q.1.1 (by decide)
  · have q := all.2.2 [.take { facts := [.rule (yes 1 4 0 .read), .said { item 1 founder with lock := 9 }, .content 1 0 9] }] 0 4
    exact absurd (q.2 1 (· + 1) fun _ _ => Nat.succ.inj) (by decide)
  · exact absurd ((all.2 [.take { facts := [y1, .said (item 1), .draft (item 5 0) 7] }] 0).2.2 1 0 .write 3).1 (by decide +kernel)
end Ecrdt.Broken
