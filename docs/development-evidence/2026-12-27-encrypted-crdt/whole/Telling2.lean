import Layer4
import Layer1
/-! **One library that tells what is asked of it** (`Layer4`). It is the one of the first layer (`asMeant`), and answers the questions of `Telling1` as well, by what whoever decides says. All that it kept before it still keeps, because no line of before asks for these answers. -/
namespace Ecrdt.One
open Classical in
/-- Four warnings, each if it is so. -/
noncomputable def warnIf (v : Who) (sweeps last : Prop) (named : Name → Prop) (stuck : Prop) : List Before :=
  (if sweeps then [.couldTake v] else []) ++ (if last then [.lastWhoCan .manage] else []) ++ (if ∃ n, named n then [.alsoChanges ((pick fun l : List Name => ∀ n, n ∈ l ↔ named n).getD [])] else []) ++ if stuck then [Before.couldDispute v] else []
/-- **What somebody is told first** who wants this person to manage no more: that this person can take others along with one word, that they are the last who can, whom this person had let in and put out, and that this person could make it undecided again whatever anybody does. -/
noncomputable def warnings (a : Deciding) (h : List Fact) (me v : Who) (p : Part) : List Before :=
  warnIf v (a.Sweeps h p v) (v = me ∧ ∀ u, a.now h u p .manage ∨ a.open_ h u p .manage → u = me ∨ ∀ d, ¬ a.acts h u d) (fun n => v ≠ me ∧ ∃ r, a.Decided h p v r ∧ r.name = n) (v ≠ me ∧ a.Stuck h p v)
/-- If there is nothing to tell it says no: it signs nothing, because that is for the third layer. -/
def orElseNo : List Before → Reply | [] => .no .noPermissionYet | l => .first l
/-- What it says to a request, going by what it holds. -/
noncomputable def toldReply (a : Deciding) (s : Owner × List Event) (q : Request) : Reply := match q.ousts s.1.who with
  | some (v, p) => orElseNo (warnings a (held a s.1 (remembers s.2)) s.1.who v p)
  | none => .no .noPermissionYet
/-- What request number `n` was answered with: by what was held at that moment. `p` is what had happened before. -/
noncomputable def toldAnswer (a : Deciding) (me : Owner) (n : Nat) : List Event → List Event → Option Reply
  | _, [] => none
  | p, e :: l => match e with
    | .asks _ m q _ => if m = n then some (toldReply a (me, p) q) else toldAnswer a me n (p ++ [e]) l
    | _ => toldAnswer a me n (p ++ [e]) l
open Classical in
/-- The library of the first layer, with a screen that says who may do what. -/
noncomputable def asTold (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := { asMeant K a o with
  place := fun s w p v x => let h := held a s.1 (remembers s.2); if a.Entitled h w p ∨ v = w then a.placeOf h p v x else .mayNotKnow
  people := fun s w p => let h := held a s.1 (remembers s.2); if a.Entitled h w p then (pick fun l : List Who => ∀ v, v ∈ l ↔ a.Seen h p v).getD [] else []
  can := fun s w p D aim => let h := held a s.1 (remembers s.2); isSo (a.Entitled h w p ∧ a.Can h p D aim)
  crossed := fun s w p m n => let h := held a s.1 (remembers s.2); isSo (a.Entitled h w p ∧ ∃ r t, r.name = m ∧ t.name = n ∧ a.Crossed h p r t)
  waits := fun s w p n => let h := held a s.1 (remembers s.2); isSo (a.Entitled h w p ∧ ∃ r, r.name = n ∧ a.Waits h p r)
  whose := fun s w p o => let h := held a s.1 (remembers s.2); isSo (a.Entitled h w p ∧ a.owner h p o)
  firm := fun s w p n => let h := held a s.1 (remembers s.2); isSo (a.Entitled h w p ∧ ∃ r, r.name = n ∧ a.Firm h p r)
  unconfirmed := fun s n => let h := held a s.1 (remembers s.2); (pick fun l : List Who => ∀ v, v ∈ l ↔ ∃ r, Here h r ∧ r.name = n ∧ r.isWord ∧ a.Entitled h s.1.who r.part ∧ (∃ q x, Near q r.part ∧ (x = .read → ¬ a.anyone q) ∧ (a.now h v q x ∨ a.open_ h v q x)) ∧ ¬ a.Knows h r v).getD []
  ask := fun s _ q _ => toldReply a s q
  answered := fun s n => toldAnswer a s.1 n [] s.2 }
section
variable {K : Nat → Kind} {a : Deciding} {o : Placing}
theorem told_alike {s t : Owner × List Event} (e : Alike (asMeant K a o) s t) : Alike (asTold K a o) s t :=
  ⟨e.verdict, e.final, e.fate, e.gap, e.clashes, e.look, e.shows, e.page, e.where_, e.field, e.marked, e.view, e.credits, e.before, e.title, e.lacks, e.puzzled, e.may, e.open_, e.sealsTo, e.everRead, e.room, e.tells, e.gives, e.compares, e.held⟩
theorem told_but {gone : Name → Prop} {s t : Owner × List Event} (e : AlikeBut (asMeant K a o) gone s t) : AlikeBut (asTold K a o) gone s t := ⟨e.verdict, e.fate, e.names, e.thing, e.page, e.people, e.gives⟩
theorem warn_signs (l : List Before) (f : List Fact) : orElseNo l ≠ .done f := by cases l <;> nofun
theorem told_signs (s : Owner × List Event) (q : Request) (f : List Fact) : toldReply a s q ≠ .done f := by
  unfold toldReply; split
  · exact warn_signs _ f
  · nofun
theorem told_came (me : Owner) (l : List Event) : asCame (asTold K a o) me l = asCame (asMeant K a o) me l := by
  have e : (asTold K a o).did me = (asMeant K a o).did me := by
    funext p w n q d; rw [did_none (L := asTold K a o) (fun s w q d f => told_signs s q f), did_none (L := asMeant K a o) (fun _ _ _ _ _ x => by cases x)]
  unfold asCame; rw [e]
theorem answer_more (me : Owner) (n : Nat) (m : List Event) : ∀ (l p : List Event), toldAnswer a me n p l ≠ none → toldAnswer a me n p (l ++ m) = toldAnswer a me n p l
  | [], _, h => absurd rfl h
  | e :: l, p, h => by
    rw [List.cons_append]; unfold toldAnswer at h ⊢
    cases e with
    | asks w k q d =>
      dsimp only at h ⊢; split
      · rfl
      · rename_i ne; rw [ite_eq_right ne] at h; exact answer_more me n m l _ h
    | _ => exact answer_more me n m l _ h
theorem answer_last (me : Owner) (w n : Nat) (q : Request) (d : Name) : ∀ (l p : List Event), toldAnswer a me n p l = none → toldAnswer a me n p (l ++ [.asks w n q d]) = some (toldReply a (me, p ++ l) q)
  | [], p, _ => by show (if n = n then _ else _) = _; rw [ite_eq_left rfl, List.append_nil]
  | e :: l, p, h => by
    rw [List.cons_append]; unfold toldAnswer at h ⊢
    have go : toldAnswer a me n (p ++ [e]) l = none → toldAnswer a me n (p ++ [e]) (l ++ [.asks w n q d]) = some (toldReply a (me, p ++ e :: l) q) := fun h => by
      rw [answer_last me w n q d l _ h, List.append_assoc]; rfl
    cases e with
    | asks w' k q' d' =>
      dsimp only at h ⊢; split at h
      · cases h
      · rename_i ne; rw [ite_eq_right ne]; exact go h
    | _ => exact go h
/-- **It keeps whatever the library before it kept.** -/
theorem told_keeps (law : a.Lawful) (two : ∀ me h k, Same h k → ∀ w q d, (asTold K a o).ask ((asTold K a o).on me h) w q d = (asTold K a o).ask ((asTold K a o).on me k) w q d) (k : Kept K a o (asMeant K a o)) : Kept K a o (asTold K a o) where
  merge_14 := k.merge_14
  go_1 := k.go_1
  rights_9 := k.rights_9
  merge_12 := k.merge_12
  merge_2 := ⟨fun me you l m p q w s => told_alike (k.merge_2.1 me you l m p q w s), k.merge_2.2.1, two⟩
  merge_13 := k.merge_13
  app_6 := k.app_6
  cost_5 := k.cost_5
  cost_8 := k.cost_8
  forget_25 := k.forget_25
  know_6 := k.know_6
  know_7 := k.know_7
  edit_1 := fun me l m m' p q r s t u => told_alike (k.edit_1 me l m m' p q r s t u)
  merge_6 := fun me l who p => told_alike (k.merge_6 me l who p)
  claim_3 := k.claim_3
  evolve_12 := k.evolve_12
  rights_5 := k.rights_5
  rights_2 := k.rights_2
  rights_14 := k.rights_14
  secret_40 := k.secret_40
  go_14 := k.go_14
  secret_26 := k.secret_26
  cheat_7 := k.cheat_7
  text_1 := k.text_1
  join_2 := k.join_2
  join_13 := ⟨k.join_13.1, fun me you l p q r m => told_alike (k.join_13.2 me you l p q r m)⟩
  join_12 := k.join_12
  secret_35 := k.secret_35
  secret_7 := k.secret_7
  secret_13 := k.secret_13
  edit_17 := ⟨fun me h m f p => told_alike (k.edit_17.1 me h m f p), k.edit_17.2⟩
  type_3 := k.type_3
  know_8 := k.know_8
  know_4 := k.know_4
  edit_10 := k.edit_10
  type_1 := k.type_1
  type_13 := k.type_13
  edit_16 := k.edit_16
  tree_1 := k.tree_1
  tree_2 := k.tree_2
  reg_1 := k.reg_1
  seq_2 := k.seq_2
  seq_3 := k.seq_3
  seq_8 := k.seq_8
  mark_2 := k.mark_2
  move_4 := k.move_4
  know_19 := k.know_19
  cheat_1 := k.cheat_1
  forget_5 := fun me l q => let e := k.forget_5; ⟨(e me l q).1, (e me l q).2.choose, (e me l q).2.choose_spec.1, told_but (e me l q).2.choose_spec.2.1, (e me l q).2.choose_spec.2.2⟩
  local_3 := let e := k.local_3; ⟨fun me l q => ⟨(e.1 me l q).1, told_alike (e.1 me l q).2⟩, fun me l q => by
      have x := e.2.1 me l q
      show let m := remembers (asCame (asTold K a o) me l); _
      rw [told_came]; exact ⟨x.1, told_but x.2⟩, fun me l q => by rw [told_came]; exact e.2.2 me l q⟩
  local_2 := let e := k.local_2
    have run_ : ∀ (me : Owner) (l : List Event), (asTold K a o).run me l = ((me, l) : Owner × List Event) := fun me l => ran (K := K) (a := a) (o := o) me l
    ⟨fun me l m no => ⟨(e.1 me l m no).1, fun n h => by
      rw [run_ me l] at h ⊢; rw [run_ me _]
      show toldAnswer a me n [] (l ++ .saved :: m ++ [.crash]) = toldAnswer a me n [] l
      rw [List.append_assoc]; exact answer_more me n _ l [] h⟩, e.2.1, fun me l w n q d => by
      intro s t
      have es : s = ((me, l) : Owner × List Event) := run_ me l
      have et : t = ((me, l ++ [.asks w n q d]) : Owner × List Event) := congrArg (fun x : Owner × List Event => comes_ x (.asks w n q d)) (run_ me l)
      have same : Alike (asMeant K a o) (me, l ++ [.asks w n q d]) (me, l) := alike law _ _ (by
        show Like (held a me (remembers (l ++ [.asks w n q d]))) (held a me (remembers l))
        rw [show remembers (l ++ [.asks w n q d]) = remembers l by unfold remembers; rw [List.foldl_append]; rfl]; exact fun _ _ => .rfl)
      rw [et, es]
      exact ⟨fun h => ⟨told_alike same, answer_more me n _ l [] h⟩, fun h => ⟨answer_last me w n q d l [] h, fun f _ x => absurd x (told_signs _ q f)⟩⟩, fun _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ x => absurd x (told_signs _ _ _)⟩
  cost_18 := fun me l q => by have e := k.cost_18 me l q; rw [told_came]; exact e
  go_7 := k.go_7
theorem told_keeps_too (k : KeptToo a (asMeant K a o)) : KeptToo a (asTold K a o) where
  know_5 := k.know_5
  know_3 := let e := k.know_3; ⟨fun me ps qs m d x1 x2 x3 x4 => told_alike (e.1 me ps qs m d x1 x2 x3 x4), fun me ps qs d x1 x2 => told_alike (e.2.1 me ps qs d x1 x2), e.2.2⟩
  type_20 := k.type_20
  claim_1 := k.claim_1
  claim_5 := k.claim_5
  claim_7 := k.claim_7
  go_3 := k.go_3
  go_4 := k.go_4
  go_5 := k.go_5
  go_6 := k.go_6
  cheat_3 := k.cheat_3
  cheat_5 := k.cheat_5
  rights_3 := k.rights_3

/-! ## What it answers follows from what it holds -/

section
variable {h k : List Fact} {p : Part}
theorem Same.agrees (s : Same h k) (p : Part) : Agree p h k := fun f _ => s f
theorem placeOf_near (law : a.Lawful) (g : Agree p h k) (v : Who) (x : Right) : a.placeOf h p v x = a.placeOf k p v x := by
  have n : a.now h v p x = a.now k v p x := propext (((law.near g).2.2 v).2 x)
  have o : a.open_ h v p x = a.open_ k v p x := propext ((law.nearby g v).1 x)
  unfold Deciding.placeOf; rw [n, o]
theorem seen_near (law : a.Lawful) (g : Agree p h k) (v : Who) : a.Seen h p v ↔ a.Seen k p v := exists_congr fun x => and_congr_left fun _ => or_congr (((law.near g).2.2 v).2 x) ((law.nearby g v).1 x)
theorem entitled_same (law : a.Lawful) (s : Same h k) (w : Who) : a.Entitled h w p ↔ a.Entitled k w p :=
  or_congr (exists_congr fun x => ((law.near (s.agrees p)).2.2 w).2 x) (and_congr_right fun _ => exists_congr fun q => exists_congr fun x => ((law.near (s.agrees q)).2.2 w).2 x)
theorem mem_ifHeard {t s : Record} {f : Fact} : f ∈ ifHeard t s h ↔ ∃ g ∈ h, f = (match g with | .record r => if r = t then .record (t.hearing s) else .record r | f => f) := by
  unfold ifHeard; rw [List.mem_map]; exact exists_congr fun g => and_congr_right fun _ => eq_comm
/-- Had whoever made `t` heard of one more word, that part would still say the same as whoever holds only that part would say. -/
theorem ifHeard_near (g : Agree p h k) (t s : Record) : Agree p (ifHeard t s h) (ifHeard t s k) := by
  have one : ∀ {h k : List Fact}, Agree p h k → ∀ f, InPart p f → f ∈ ifHeard t s h → f ∈ ifHeard t s k := fun {h k} g f i m => by
    rw [mem_ifHeard] at m ⊢
    obtain ⟨x, mx, e⟩ := m
    refine ⟨x, (g x ?_).mp mx, e⟩
    cases x with
    | record r =>
      dsimp only at e
      by_cases z : r = t
      · rw [ite_eq_left z] at e; subst e; subst z; exact i
      · rw [ite_eq_right z] at e; subst e; exact i
    | _ => subst e; exact i
  exact fun f i => ⟨one g f i, one (fun f i => (g f i).symm) f i⟩
theorem crossed_same (law : a.Lawful) (g : Agree p h k) (s t : Record) (x : a.Crossed h p s t) : a.Crossed k p s t := by
  obtain ⟨hs, ht, n, ne, ws, wt, a1, a2, v, o, z⟩ := x
  have op := fun {h k : List Fact} (g : Agree p h k) => (law.nearby g v).1 .manage
  exact ⟨⟨(g (.record s) ⟨hs.2, n.1⟩).mp hs.1, hs.2⟩, ⟨(g (.record t) ⟨ht.2, n.2⟩).mp ht.1, ht.2⟩, n, ne, ws, wt, a1, a2, v, (op g).mp o, z.imp (fun z q => z ((op (ifHeard_near g t s)).mpr q)) fun z q => z ((op (ifHeard_near g s t)).mpr q)⟩
theorem without_same (s : Same h k) (n : Name) : Same (without n h) (without n k) := fun f => by unfold without; rw [List.mem_map, List.mem_map]; exact exists_congr fun g => and_congr_left fun _ => s g
/-- What is held after some messages. -/
theorem told_held (me : Owner) {l : List Event} (c : Calm l) : (asTold K a o).run me l = (me, l) ∧ held a me (remembers l) = held a me l := ⟨ran (K := K) (a := a) (o := o) me l, held_calm me c⟩
/-- And after one with just this. -/
theorem told_on (me : Owner) (h : List Fact) : ∃ g, Same g h ∧ (asTold K a o).on me h = (me, [Library.bundle me h]) ∧ held a me (remembers [Library.bundle me h]) = g :=
  ⟨_, held_on (a := a) me h, ran (K := K) (a := a) (o := o) me _, rfl⟩
end
/-- **What it shows is so.** -/
theorem lines_Screen (F : a.Frank) (C : a.Clear) : Screen a (asTold K a o) := by
  classical
  intro me l w p h s c ti en
  have ⟨r, he⟩ := told_held (K := K) (a := a) (o := o) me c
  have st : s = (me, l) := r
  have en' : a.Entitled (held a me (remembers l)) w p := he ▸ en
  refine ⟨fun v x => ?_, fun v => ?_, fun D aim => ?_, fun m n => ?_, fun n => ?_, fun x => ?_⟩ <;> rw [st]
  · show (if a.Entitled (held a me (remembers l)) w p ∨ v = w then _ else _) = _
    rw [ite_eq_left (.inl en')]; show a.placeOf (held a me (remembers l)) p v x = _; rw [he]
  · show v ∈ (if a.Entitled (held a me (remembers l)) w p then _ else _) ↔ _
    rw [ite_eq_left en']
    have ⟨y, e, q⟩ := pick_there (seen_ends (h := held a me (remembers l)) (p := p) F C (a.Seen (held a me (remembers l)) p) fun _ => id)
    show v ∈ (pick fun l' : List Who => ∀ v, v ∈ l' ↔ a.Seen (held a me (remembers l)) p v).getD [] ↔ _
    rw [e]; exact (q v).trans (by rw [he])
  · exact so_iff.trans ((and_iff_right en').trans (by rw [he]))
  · exact so_iff.trans ((and_iff_right en').trans (by rw [he]))
  · exact so_iff.trans ((and_iff_right en').trans (by rw [he]))
  · exact so_iff.trans ((and_iff_right en').trans (by rw [he]))
/-- One thing more, that nobody had named. -/
theorem timely_with {h : List Fact} {s : Record} (ti : Timely h) (new : ∀ r, Here h r → r.name ≠ s.name ∧ s.name ∉ r.told) (self : s.name ∉ s.told) : Timely (.record s :: h) := by
  obtain ⟨time, t⟩ := ti
  obtain ⟨n, a⟩ := some_above (s.told.map time)
  refine ⟨fun m => if m = s.name then n else time m, fun r i m mm => ?_⟩
  rcases List.mem_cons.mp i.1 with e | e
  · cases e; have ne : m ≠ s.name := fun e => self (e ▸ mm)
    show (if m = s.name then n else time m) < if s.name = s.name then n else time s.name
    rw [ite_eq_right ne, ite_eq_left rfl]; exact a _ (List.mem_map.mpr ⟨m, mm, rfl⟩)
  · have ⟨x, y⟩ := new r ⟨e, i.2⟩; have ne : m ≠ s.name := fun e => y (e ▸ mm)
    show (if m = s.name then n else time m) < if r.name = s.name then n else time r.name
    rw [ite_eq_right ne, ite_eq_right x]; exact t r ⟨e, i.2⟩ m mm
theorem so_no {P : Prop} (n : ¬ P) : isSo P = false := by cases e : isSo P with | false => rfl | true => exact absurd (so_iff.mp e) n
theorem so_same {P Q : Prop} (e : P ↔ Q) : isSo P = isSo Q := by rw [propext e]
/-- Whoever holds a right there is given all that is said about that part and about every part. -/
theorem given_agrees {h : List Fact} {w : Who} {p : Part} (en : a.Entitled h w p) : Agree p h (gives_ K a o h w) := by
  classical
  have some_ : ∃ q x, a.now h w q x := en.elim (fun ⟨x, n⟩ => ⟨p, x, n⟩) And.right
  have go : ∀ r : Record, r.doc = home ∧ Near p r.part → r.doc = home ∧ ((∃ x, a.now h w r.part x) ∨ r.part = everywhere ∧ ∃ q x, a.now h w q x) := fun r i => ⟨i.1, i.2.elim (fun e => by
    rw [e]; exact en.imp id id) fun e => .inr ⟨e, some_⟩⟩
  intro f i
  unfold gives_; rw [List.mem_filter, decide_eq_true_eq]
  refine ⟨fun m => ⟨m, ?_⟩, And.left⟩
  cases f <;> first | exact go _ i | exact i.elim
theorem entitled_given (law : a.Lawful) {h : List Fact} {w : Who} {p : Part} (en : a.Entitled h w p) : a.Entitled (gives_ K a o h w) w p :=
  have go : ∀ q x, a.now h w q x → a.now (gives_ K a o h w) w q x := fun q x n => (((law.near (given_agrees (K := K) (o := o) (p := q) (.inl ⟨x, n⟩))).2.2 w).2 x).mp n
  en.imp (fun ⟨x, n⟩ => ⟨x, go p x n⟩) fun ⟨e, q, x, n⟩ => ⟨e, q, x, go q x n⟩
/-- **And nobody is told more than they may know.** -/
theorem lines_SECRET_35_told (law : a.Lawful) (F : a.Frank) (C : a.Clear) : SECRET_35_told a (asTold K a o) := by
  classical
  intro me l w p h s c ti
  have ⟨r, he⟩ := told_held (K := K) (a := a) (o := o) me c
  have st : s = (me, l) := r
  constructor
  · intro no
    have no : ¬ a.Entitled (held a me (remembers l)) w p := he ▸ no
    rw [st]
    refine ⟨fun v x => ?_, ite_eq_right no, fun _ _ => so_no fun x => no x.1, fun _ _ => so_no fun x => no x.1, fun _ => so_no fun x => no x.1, fun _ => so_no fun x => no x.1⟩
    show (if a.Entitled (held a me (remembers l)) w p ∨ v = w then _ else _) = _
    by_cases e : v = w
    · rw [ite_eq_left (.inr e), ite_eq_left e]; show a.placeOf (held a me (remembers l)) p v x = _; rw [he]
    · rw [ite_eq_right fun x => x.elim no e, ite_eq_right e]
  · intro en you g
    have old := lines_Screen (K := K) (o := o) F C me l w p c ti en
    have en' : a.Entitled (held a me (remembers l)) w p := he ▸ en
    obtain ⟨g', sg, rg, hg⟩ := told_on (K := K) (a := a) (o := o) you (gives_ K a o (held a me (remembers l)) w)
    have gs : g = (you, [Library.bundle you (gives_ K a o (held a me (remembers l)) w)]) := by show (asTold K a o).on you ((asTold K a o).gives s w) = _; rw [st]; exact rg
    have sg' : Same g' (gives_ K a o h w) := by rw [he] at sg; exact sg
    have ag : Agree p h g' := fun f i => (given_agrees (K := K) (o := o) en f i).trans (sg' f).symm
    have eg : a.Entitled g' w p := (entitled_same law sg' w).mpr (entitled_given law en)
    refine ⟨fun v x => ?_, fun v => (?_ : _ ↔ a.Seen h p v).trans (old.2.1 v).symm, fun m n => ?_, fun x => ?_⟩
    · refine Eq.trans ?_ (old.1 v x).symm
      rw [gs]; show (if a.Entitled (held a you (remembers _)) w p ∨ v = w then a.placeOf (held a you (remembers _)) p v x else _) = _
      rw [hg, ite_eq_left (.inl eg)]; exact (placeOf_near law ag v x).symm
    · rw [gs]; show v ∈ (if a.Entitled (held a you (remembers _)) w p then (pick fun l' : List Who => ∀ v, v ∈ l' ↔ a.Seen (held a you (remembers _)) p v).getD [] else _) ↔ _
      rw [hg, ite_eq_left eg]
      have ⟨y, e, q⟩ := pick_there (seen_ends (h := g') (p := p) F C (a.Seen g' p) fun _ => id)
      rw [e]; exact (q v).trans (seen_near law ag v).symm
    · refine (?_ : _ = isSo (∃ r t, r.name = m ∧ t.name = n ∧ a.Crossed h p r t)).trans (?_ : isSo _ = _)
      · rw [gs]; show isSo (a.Entitled (held a you (remembers _)) w p ∧ ∃ r t, r.name = m ∧ t.name = n ∧ a.Crossed (held a you (remembers _)) p r t) = _
        rw [hg]; exact so_same ((and_iff_right eg).trans (exists_congr fun r => exists_congr fun t => and_congr_right fun _ => and_congr_right fun _ => ⟨crossed_same law (fun f i => (ag f i).symm) r t, crossed_same law ag r t⟩))
      · rw [st]; exact so_same (by rw [he]; exact (and_iff_right en).symm)
    · refine (?_ : _ = isSo (a.owner h p x)).trans (?_ : isSo _ = _)
      · rw [gs]; show isSo (a.Entitled (held a you (remembers _)) w p ∧ a.owner (held a you (remembers _)) p x) = _
        rw [hg]; exact so_same ((and_iff_right eg).trans (F.whose.1 ag x).symm)
      · rw [st]; exact so_same (by rw [he]; exact (and_iff_right en).symm)
/-- What any library that keeps `Screen` shows on a device that has just this. -/
structure ShownOn (a : Deciding) (L : Library) (me : Owner) (h : List Fact) (w : Who) (p : Part) : Prop where
  place : ∀ v x, L.place (L.on me h) w p v x = a.placeOf h p v x
  people : ∀ v, v ∈ L.people (L.on me h) w p ↔ a.Seen h p v
  can : ∀ D aim, L.can (L.on me h) w p D aim = true ↔ a.Can h p D aim
  crossed : ∀ m n, L.crossed (L.on me h) w p m n = true ↔ ∃ r t, r.name = m ∧ t.name = n ∧ a.Crossed h p r t
  whose : ∀ o, L.whose (L.on me h) w p o = true ↔ a.owner h p o
theorem screen_on (law : a.Lawful) (F : a.Frank) (C : a.Clear) {L : Library} (S : Screen a L) (me : Owner) {h : List Fact} {w : Who} {p : Part} (ti : Timely h) (en : a.Entitled h w p) : ShownOn a L me h w p := by
  have sm : Same (held a me [Library.bundle me h]) h := evidence_bundle me h
  have ag : ∀ p, Agree p (held a me [Library.bundle me h]) h := fun p => sm.agrees p
  have ⟨s1, s2, s3, s4, _, s6⟩ := S me [Library.bundle me h] w p (calm_bundle me h) (ti.imp fun _ t r x => t r ⟨(sm _).mp x.1, x.2⟩) ((entitled_same law sm w).mpr en)
  exact ⟨fun v x => (s1 v x).trans (placeOf_near law (ag p) v x), fun v => (s2 v).trans (seen_near law (ag p) v), fun D aim => (s3 D aim).trans ⟨can_near law F.whose.1 C (ag p), can_near law F.whose.1 C fun f i => (ag p f i).symm⟩,
    fun m n => (s4 m n).trans (exists_congr fun r => exists_congr fun t => and_congr_right fun _ => and_congr_right fun _ => ⟨crossed_same law (ag p) r t, crossed_same law (fun f i => (ag p f i).symm) r t⟩), fun o => (s6 o).trans (F.whose.1 (ag p) o)⟩
section
variable {h : List Fact} {p : Part} {v : Who} {x : Right}
theorem place_yes : a.placeOf h p v x = .yes ↔ a.now h v p x ∧ ¬ a.open_ h v p x := by
  unfold Deciding.placeOf; split
  · exact ⟨nofun, fun k => absurd ‹_› k.2⟩
  · split
    · exact ⟨fun _ => ⟨‹_›, ‹_›⟩, fun _ => rfl⟩
    · exact ⟨nofun, fun k => absurd k.1 ‹_›⟩
theorem place_no : a.placeOf h p v x = .no ↔ ¬ a.now h v p x ∧ ¬ a.open_ h v p x := by
  unfold Deciding.placeOf; split
  · exact ⟨nofun, fun k => absurd ‹_› k.2⟩
  · split
    · exact ⟨nofun, fun k => absurd ‹_› k.1⟩
    · exact ⟨fun _ => ⟨‹_›, ‹_›⟩, fun _ => rfl⟩
theorem place_open {b : Bool} (e : a.placeOf h p v x = .undecided b) : a.open_ h v p x := by
  unfold Deciding.placeOf at e; split at e
  · rename_i o; exact o
  · split at e <;> cases e
theorem open_place (o : a.open_ h v p x) : ∃ b, a.placeOf h p v x = .undecided b ∧ (a.now h v p x → b = true) := by
  unfold Deciding.placeOf; rw [ite_eq_left o]; exact ⟨_, rfl, fun n => by simp [n]⟩
theorem place_some : a.placeOf h p v x ≠ .no ↔ a.now h v p x ∨ a.open_ h v p x := by
  rw [Ne, place_no]; exact ⟨fun n => Classical.byContradiction fun k => n ⟨fun a => k (.inl a), fun a => k (.inr a)⟩, fun o k => o.elim k.1 k.2⟩
end
/-- **RIGHTS_41 follows from what is shown being so**, whichever library it is, for whoever keeps the laws. -/
theorem screen_RIGHTS_41 (law : a.Lawful) (F : a.Frank) (C : a.Clear) {L : Library} (S : Screen a L) : RIGHTS_41 a L := by
  refine ⟨fun me h s t p l m w ti nn un nows nowt ne bs bt ps pt rs rt n1 n2 es et => ?_, fun me h w p ti en => ?_, fun me h r p w v x y z ti op b lo near pr nv self name only en en' => ?_⟩
  · intro k now ek eh
    have ti1 : Timely (.record s :: h) := timely_with ti (fun r a => rs.new r ⟨.inl a.1, a.2⟩) rs.itself
    have ti2 : Timely k := timely_with ti1 (fun r a => by
      by_cases e : r = s
      · subst e; exact ⟨nn, n2⟩
      · exact rt.new r ⟨.inl ((List.mem_cons.mp a.1).resolve_left fun z => e (by cases z; rfl)), a.2⟩) rt.itself
    have a1 := screen_on law F C S me ti2 ek
    have a0 := screen_on law F C S me ti eh
    have ⟨o1, o2⟩ := F.shown ti un ne bs bt ps pt rs rt n1 n2 es et
    have on := fun {v x} => C.goes_on (v := v) (x := x) ti un ne bs bt ps pt rs rt n1 n2 es et
    have ⟨b1, e1, t1⟩ := open_place o1; have ⟨b2, e2, t2⟩ := open_place o2
    refine ⟨(a1.place _ _).trans (e1.trans (by rw [t1 (on (.inl rfl) nows)])), (a1.place _ _).trans (e2.trans (by rw [t2 (on (.inl rfl) nowt)])), (a1.crossed _ _).mpr ⟨s, t, rfl, rfl, C.because ti un ne bs bt ps pt rs rt n1 n2 nn es et⟩, fun v x name y => ?_⟩
    have n := on name (place_yes.mp ((a0.place v x).symm.trans y)).1
    show L.place (L.on me k) w p v x = _ ∨ L.place (L.on me k) w p v x = _
    rw [a1.place v x]
    by_cases o : a.open_ k v p x
    · have ⟨b, e, t⟩ := open_place o; exact .inr (by rw [e, t n])
    · exact .inl (place_yes.mpr ⟨n, o⟩)
  · intro s choice device
    have sh := screen_on law F C S me ti en
    have bet : ∀ X, choice X → a.Between h p X := fun X c => ⟨fun v n no => c.2.1 v ((sh.place v .manage).trans (place_yes.mpr ⟨n, no⟩)), fun v m => place_some.mp fun e => c.2.2.1 v m ((sh.place v .manage).trans e), fun v o => c.2.2.2 v ((sh.whose _).mpr o)⟩
    constructor
    · intro D X ne nd yes en dv ch
      have yes : ∀ d ∈ D, a.now h d p .manage ∧ ¬ a.open_ h d p .manage := fun d m => place_yes.mp ((sh.place d .manage).symm.trans (yes d m))
      cases D with
      | nil => exact absurd rfl ne
      | cons me' D =>
        refine (sh.can _ _).mpr (certain_can law F.whose.1 C ti (yes me' (.head _)).1 (yes me' (.head _)).2 ⟨nd, fun d m => yes d (.tail _ m)⟩ ?_ (bet X ch) dv)
        exact en.imp id fun all v o => all v fun e => place_some.mpr o ((sh.place v .manage).symm.trans e)
    · obtain ⟨D, inD⟩ := seen_ends (h := h) (p := p) F C (fun v => a.now h v p .manage ∨ a.open_ h v p .manage) fun v o => ⟨.manage, o, nofun⟩
      exact ⟨D, fun d m e => place_some.mpr ((inD d).mp m) ((sh.place d .manage).symm.trans e), fun dv X ch => (sh.can _ _).mpr (all_can law F.whose.1 C ti (fun v o => (inD v).mpr o) ch.1 (bet X ch) dv)⟩
  · intro before after was
    have ti1 : Timely (.record r :: h) := timely_with ti (fun u a => pr.new u ⟨.inl a.1, a.2⟩) pr.itself
    have a0 := screen_on law F C S me ti en; have a1 := screen_on law F C S me ti1 en'
    obtain ⟨q, op⟩ := op
    have op := place_open ((a0.place r.who .manage).symm.trans op)
    have was : ¬ a.open_ h v p x := was.elim (fun e => (place_yes.mp ((a0.place v x).symm.trans e)).2) fun e => (place_no.mp ((a0.place v x).symm.trans e)).2
    show L.place (L.on me _) w p v x = L.place (L.on me _) w p v x ∨ ∃ b, L.place (L.on me _) w p v x = _
    rw [a1.place v x, a0.place v x]
    by_cases o : a.open_ (.record r :: h) v p x
    · have ⟨b, e, _⟩ := open_place o; exact .inr ⟨b, e⟩
    · have same : a.now (.record r :: h) v p x ↔ a.now h v p x := Classical.byContradiction fun n => o (C.meanwhile ti op b lo near pr nv self name only was n)
      refine .inl ?_
      unfold Deciding.placeOf; rw [ite_eq_right o, ite_eq_right was, propext same]
end
end Ecrdt.One
