import Goes1
import Answers
/-! What a library keeps if its verdict goes by one part and by nothing else (`Local`), whatever that verdict is. Then what needs only a verdict that lets nothing count that is not well made. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing} {J : List Fact → Part → Record → Verdict}

/-! ## Lines that do not ask for a verdict -/
theorem by_final (me : Owner) {l : List Event} (c : Calm l) (r : Record) : (judges K a o J).final ((judges K a o J).run me l) r = true ↔ Lasts a (held a me l) r := final_is (K := K) (o := o) me c r
theorem by_KNOW_6 : KNOW_6 a (judges K a o J) := lines_KNOW_6 (K := K) (o := o)
theorem by_SECRET_40 : SECRET_40 a (judges K a o J) := lines_SECRET_40 (K := K) (o := o)
theorem by_SECRET_26 : SECRET_26 a (judges K a o J) := lines_SECRET_26 (K := K) (o := o)
theorem by_RIGHTS_14 (law : a.Lawful) : RIGHTS_14 (judges K a o J) := lines_RIGHTS_14 (K := K) (o := o) law
theorem by_KNOW_19 : KNOW_19 a (judges K a o J) := lines_KNOW_19 (K := K) (o := o)
theorem by_CHEAT_1 : CHEAT_1 a (judges K a o J) := lines_CHEAT_1 (K := K) (o := o)
theorem by_GO_7 : GO_7 (judges K a o J) := lines_GO_7 (K := K) (a := a) (o := o)

/-! ## Lines that ask for the same answer to the same evidence -/
/-- It goes by the evidence as a set. So the order in which things came has no say. -/
def ByEvidence (J : List Fact → Part → Record → Verdict) : Prop := ∀ ⦃h k⦄, Like h k → ∀ p, J h p = J k p
/-- And in that only by the records and by what cannot be read. So nobody's words have a say. -/
def ByRecords (J : List Fact → Part → Record → Verdict) : Prop := ∀ ⦃h k⦄, (∀ p, Agree p h k) → ∀ p, J h p = J k p
/-- And in that only by one part. -/
def Local (J : List Fact → Part → Record → Verdict) : Prop := ∀ ⦃p h k⦄, Agree p h k → J h p = J k p
theorem Local.records (loc : Local J) : ByRecords J := fun _ _ g p => loc (g p)
theorem ByRecords.evidence (loc : ByRecords J) : ByEvidence J := fun _ _ s => loc fun p => s.agree p
theorem Local.evidence (loc : Local J) : ByEvidence J := fun _ _ s p => loc (s.agree p)
section
variable (law : a.Lawful) {h k : List Fact} {p : Part} (g : Agree p h k) (loc : J h p = J k p)
include law loc g
theorem sceneBy_eq : sceneBy a J h p = sceneBy a J k p := by
  have at_ : At h p = At k p := congrArg Stage.there (stage_eq law g)
  have ok : (fun r => At h p r ∧ J h p r = .accepted) = fun r => At k p r ∧ J k p r = .accepted := by rw [at_, loc]
  have once : (fun r => At h p r ∧ a.once h r) = fun r => At k p r ∧ a.once k r := by
    funext r; rw [at_]; exact propext (and_congr_right fun x => ((law.near g).2.1 r x.2).2)
  have rec_ : (fun w => a.now h w p .recall) = fun w => a.now k w p .recall := funext fun w => propext (((law.near g).2.2 w).2 .recall)
  have knew : KnewReader a h p = KnewReader a k p := by
    funext w n; refine propext (exists_congr fun r => ?_)
    rw [at_]; exact and_congr_right fun _ => and_congr_right fun _ => ((law.near (heard_agrees g r)).2.2 w).2 .read
  unfold sceneBy sceneWith; rw [ok, once, at_, past_eq law g rfl, rec_, knew, stage_eq law g]
end
section
variable (law : a.Lawful) (loc : ByEvidence J) {h k : List Fact} (s : Like h k)
include law loc s
theorem wordsBy_eq (p : Part) (w : Who) (i : Id) (n : Nat) :
    wordsAt K o (a.now h w p .read) (sceneBy a J h p) h w i n = wordsAt K o (a.now k w p .read) (sceneBy a J k p) k w i n := by
  unfold wordsAt; rw [sceneBy_eq law (s.agree p) (loc s p), reads_eq law (s.agree p), content_eq s]
theorem givenBy_eq (w : Who) (f : Fact) : f ∈ h ∧ GivenBy K a o J h w f ↔ f ∈ k ∧ GivenBy K a o J k w f := by
  have n : ∀ p x, a.now h w p x = a.now k w p x := fun p x => reads_eq law (s.agree p) w x
  have g : GivenBy K a o J h w f = GivenBy K a o J k w f := by
    cases f with
    | content i m c t => exact propext (exists_congr fun p => exists_congr fun x => by rw [wordsBy_eq law loc s, sceneBy_eq law (s.agree p) (loc s p)])
    | _ => simp only [GivenBy, n]
  rw [g]; refine and_congr_left fun gk => s f ?_
  cases f <;> first | exact gk.1 | trivial | exact gk.elim
end
theorem fateBy_eq {h k : List Fact} {p : Part} (loc : J h p = J k p) : fateBy K J h p = fateBy K J k p := by
  funext c r n e; unfold fateBy; rw [loc]
theorem alikeBy (law : a.Lawful) (loc : ByEvidence J) (s t : Owner × List Event) (same : Like (held a s.1 (remembers s.2)) (held a t.1 (remembers t.2))) (who : s.1.who = t.1.who) : Alike (judges K a o J) s t := by
  have g := same.agree
  have st := fun p => stage_eq law (g p)
  have lo := fun p => loc same p
  have sc := fun p => sceneBy_eq law (g p) (loc same p)
  have rd := fun p w x => reads_eq law (g p) w x
  have hs := same.here
  have ac : ∀ w d, a.acts (held a s.1 (remembers s.2)) w d = a.acts (held a t.1 (remembers t.2)) w d := fun w d => propext (law.device (g everywhere) w d)
  refine ⟨?_, ?_, ?_, rfl, ?_, ?_, ?_, ?_, ?_, ?_, ?_, rfl, ?_, rfl, rfl, ?_, rfl, ?_, ?_, ?_, rfl, rfl, rfl, ?_, rfl, rfl⟩
  · funext r; exact congrFun (lo r.part) r
  · funext r; show isSo _ = isSo _; rw [lasts_eq law same]
  · funext i
    show (match pick (fun x : Record × Effect => Here (held a s.1 (remembers s.2)) x.1 ∧ x.1.name = i.act ∧ x.1.effects[i.nth]? = some x.2) with
      | some x => fateBy K J (held a s.1 (remembers s.2)) x.1.part (sceneBy a J (held a s.1 (remembers s.2)) x.1.part) x.1 i.nth x.2 | none => .notYet) = _
    simp only [hs, sc, fun p => fateBy_eq (K := K) (lo p)]; rfl
  · funext n m; show isSo _ = isSo _; simp only [Contradict, TooMuch, hs]
  · funext w p i; show lookBy K o J (held a s.1 (remembers s.2)) p _ _ i = lookBy K o J (held a t.1 (remembers t.2)) p _ _ i; unfold lookBy; rw [lo, sc, rd]
  · funext w p i n; exact wordsBy_eq law loc same p w i n
  · funext w p b; show pageAt K o _ _ b = pageAt K o _ _ b; rw [sc, rd]
  · funext w p i; show whereAt K o _ _ i = whereAt K o _ _ i; rw [sc, rd]
  · funext w p b k; show fieldAt K o _ _ b k = fieldAt K o _ _ b k; rw [sc, rd]
  · funext w p m x; show isSo _ = isSo _; rw [sc, rd]
  · funext p i; show pick _ = pick _; rw [sc]
  · funext p i w; show isSo _ = isSo _
    have cn : ∀ s', a.counts (held a s.1 (remembers s.2)) s' = a.counts (held a t.1 (remembers t.2)) s' := fun s' => propext ((law.near (g s'.part)).1 s' (.inl rfl))
    have cl : ∀ (later : List Fact) s', a.counts (held a s.1 (remembers s.2) ++ later) s' = a.counts (held a t.1 (remembers t.2) ++ later) s' := fun later s' =>
      propext ((law.near ((same.more later).agree s'.part)).1 s' (.inl rfl))
    have ex : ∀ (later : List Fact) f v q b so past, (Fact.extract f v q (.trail b so past) ∈ held a s.1 (remembers s.2) ++ later) = (Fact.extract f v q (.trail b so past) ∈ held a t.1 (remembers t.2) ++ later) :=
      fun later f v q b so past => propext (same.more later _ trivial)
    have ex0 : ∀ f v q b so past, (Fact.extract f v q (.trail b so past) ∈ held a s.1 (remembers s.2)) = (Fact.extract f v q (.trail b so past) ∈ held a t.1 (remembers t.2)) :=
      fun f v q b so past => propext (same _ trivial)
    have hl : ∀ later, Here (held a s.1 (remembers s.2) ++ later) = Here (held a t.1 (remembers t.2) ++ later) := fun later => (same.more later).here
    simp only [StillStands, TellsOf, Newest, OneName, hs, cn, cl, hl, ex, ex0]
  · funext w p x; show isSo _ = isSo _; rw [rd]
  · funext w p x; show isSo _ = isSo _; rw [propext ((law.nearby (g p) w).1 x)]
  · funext p d w; show isSo _ = isSo _; rw [who, propext ((law.nearby (g p) w).2 t.1.who), ac]
  · intro w f; show f ∈ givesBy K a o J _ w ↔ f ∈ givesBy K a o J _ w
    classical
    unfold givesBy; rw [List.mem_filter, List.mem_filter, decide_eq_true_eq, decide_eq_true_eq]; exact givenBy_eq law loc same w f
/-! ## Lines that ask for the same answer to the same evidence, also of a library that answers something else

    All that these need is that whoever holds the same answers the same (`Telling`). -/
/-- That library, with some answers changed. -/
noncomputable abbrev retold (K : Nat → Kind) (a : Deciding) (o : Placing) (J : List Fact → Part → Record → Verdict) (A : Answers (Owner × List Event)) : Library := (judges K a o J).re A
/-- Two devices of one person that hold the same of what anybody can go by answer alike. And whose device it is makes no difference, but for whom it seals to. -/
structure Telling (K : Nat → Kind) (a : Deciding) (o : Placing) (J : List Fact → Part → Record → Verdict) (A : Answers (Owner × List Event)) : Prop where
  all : ∀ s t : Owner × List Event, Like (held a s.1 (remembers s.2)) (held a t.1 (remembers t.2)) → s.1.who = t.1.who → Alike (retold K a o J A) s t
  who : ∀ (me : Owner) (w : Who) (l : List Event), Common (retold K a o J A) ({ me with who := w }, l) (me, l)
section
variable {A : Answers (Owner × List Event)}
theorem re_ran (me : Owner) (l : List Event) : (retold K a o J A).run me l = (me, l) := goes_ran (K := K) (a := a) (o := o) (J := J) (H := kept_ a) me l
theorem re_MERGE_2 (_ : a.Lawful) (tell : Telling K a o J A) : MERGE_2 a (retold K a o J A) := by
  have all : ∀ me you l m, Calm l → Calm m → me.who = you.who → Same (held a me l) (held a you m) → Alike (retold K a o J A) (me, l) (you, m) := fun me you l m cl cm w s =>
    tell.all _ _ (by show Like (held a me (remembers l)) (held a you (remembers m)); rw [held_calm me cl, held_calm you cm]; exact s.like) w
  refine ⟨fun me you l m cl cm w s => by rw [re_ran, re_ran]; exact all me you l m cl cm w s, fun me you l m cl cm s => ?_, fun _ _ _ _ _ _ _ => rfl⟩
  have x := all { me with who := you.who } you l m cl cm rfl s
  have ⟨y1, y2, y3, y4, y5, y6, y7, y8, y9, y10, y11, y12, y13⟩ := tell.who me you.who l
  rw [re_ran, re_ran]
  exact ⟨y1.symm.trans x.verdict, y2.symm.trans x.final, y3.symm.trans x.fate, y4.symm.trans x.look, y5.symm.trans x.shows, y6.symm.trans x.page, y7.symm.trans x.where_, y8.symm.trans x.field, y9.symm.trans x.marked, y10.symm.trans x.view,
    y11.symm.trans x.credits, y12.symm.trans x.may, y13.symm.trans x.open_⟩
theorem re_EDIT_1 (law : a.Lawful) (tell : Telling K a o J A) : EDIT_1 (retold K a o J A) := by
  intro me l m m' c im k k' names facts
  have c' : Quiet (l ++ [.comes m']) := quiet_append c fun e i => by cases List.mem_singleton.mp i; trivial
  rw [re_ran, re_ran]
  refine tell.all _ _ (Same.like fun f => ?_) rfl
  show f ∈ held a me (remembers (l ++ [.comes m'])) ↔ f ∈ held a me (remembers l)
  rw [held_quiet me c', held_quiet me c]
  refine ⟨fun i => ?_, held_grows law me l _ f⟩
  -- Whatever has opened so far was here already, so the message opens no earlier than the one that it repeats.
  have im : m ∈ mail l := List.mem_filterMap.mpr ⟨_, im, rfl⟩
  have rounds_ : ∀ n, ∀ f ∈ openedBy a (me.key :: typedKeys (l ++ [.comes m'])) (mail (l ++ [.comes m'])) n, f ∈ held a me l := by
    intro n; induction n with
    | zero => exact fun _ i => nomatch i
    | succ n ih =>
      intro f i; obtain ⟨x, ix, op, xf⟩ := mem_opened.mp i
      have op' : Opens a (me.key :: typedKeys l) (held a me l) x := opens_up law (fun x i => by simpa [typedKeys] using i) ih op
      rw [mail_append] at ix
      rcases List.mem_append.mp ix with ix | ix
      · exact mem_evidence.mpr ⟨x, ix, (open_iff law _ _).mp op', xf⟩
      · cases (List.mem_singleton.mp ix : x = m')
        exact mem_evidence.mpr ⟨m, im, (open_iff law _ _).mp ⟨⟨me.key, k, .inl (.head _)⟩, fun n i => (op'.2 n (names ▸ i)).imp id fun q => q.imp (fun ⟨r, i, y⟩ => ⟨r, (facts _).mp i, y⟩) fun q => q.imp id fun ⟨y, z⟩ => ⟨y, fun r i => z r ((facts _).mpr i)⟩⟩, (facts f).mp xf⟩
  unfold held at i; obtain ⟨n, e⟩ := all_open law _ _ ; exact rounds_ n f ((e f).mp i)
theorem re_MERGE_6 (_ : a.Lawful) (tell : Telling K a o J A) : MERGE_6 (retold K a o J A) := by
  intro me l who c
  let g : Event → Event := fun | .comes m => .comes { m with label := (who m).1, by_ := (who m).2 } | e => e
  have c' : Quiet (l.map g) := fun e i => by obtain ⟨x, ix, rfl⟩ := List.mem_map.mp i; have := c x ix; cases x <;> first | trivial | exact this.elim
  rw [re_ran, re_ran]
  refine tell.all _ _ (Same.like fun f => ?_) rfl
  show f ∈ held a me (remembers (l.map g)) ↔ f ∈ held a me (remembers l)
  rw [held_quiet me c', held_quiet me c]; unfold held
  have ks : typedKeys (l.map g) = typedKeys l := by unfold typedKeys; rw [List.filterMap_map]; congr 1; funext x; cases x <;> rfl
  have ms : mail (l.map g) = (mail l).map fun m => { m with label := (who m).1, by_ := (who m).2 } := by
    unfold mail; rw [List.filterMap_map, List.map_filterMap]; congr 1; funext x; cases x <;> rfl
  have rd : ∀ n, openedBy a (me.key :: typedKeys l) ((mail l).map fun m => { m with label := (who m).1, by_ := (who m).2 }) n = openedBy a (me.key :: typedKeys l) (mail l) n := by
    intro n; induction n with
    | zero => rfl
    | succ n ih => unfold openedBy; rw [ih, List.filter_map, List.flatMap_map]; rfl
  rw [ks, ms, mem_evidence, mem_evidence]; simp only [rd]
  constructor
  · rintro ⟨x, ix, op, xf⟩; obtain ⟨y, iy, rfl⟩ := List.mem_map.mp ix; exact ⟨y, iy, op, xf⟩
  · rintro ⟨y, iy, op, xf⟩; exact ⟨_, List.mem_map_of_mem iy, op, xf⟩
theorem re_JOIN_13 (_ : a.Lawful) (tell : Telling K a o J A) : JOIN_13 a (retold K a o J A) := by
  refine ⟨fun me l _ => by rw [re_ran]; exact ⟨.head _, fun k m => .inl (List.mem_singleton.mp m)⟩, ?_⟩
  intro me you l c who k mk
  rw [re_ran] at mk ⊢
  have mk : k = me.key := List.mem_singleton.mp mk
  subst mk; rw [re_ran]
  refine tell.all _ _ (Same.like fun f => ?_) who
  show f ∈ held a you (remembers [.key me.key, .comes ⟨0, 0, [me.key], [], held a me (remembers l)⟩]) ↔ f ∈ held a me (remembers l)
  show f ∈ evidence a [you.key, me.key] [⟨0, 0, [me.key], [], held a me (remembers l)⟩] ↔ _
  rw [mem_evidence]; simp only [List.mem_singleton, exists_eq_left]
  exact ⟨And.right, fun i => ⟨⟨0, ⟨me.key, by simp⟩, fun n m => nomatch m⟩, i⟩⟩
theorem re_EDIT_17 (law : a.Lawful) (tell : Telling K a o J A) : EDIT_17 a (retold K a o J A) := by
  constructor
  · intro me h k f no; unfold Library.on; rw [re_ran, re_ran]
    refine tell.all _ _ (fun x u => ?_) rfl
    show x ∈ held a me (remembers [Library.bundle me _]) ↔ x ∈ held a me (remembers [Library.bundle me _])
    rw [held_on me _ x, held_on me _ x]; simp only [List.mem_append, List.mem_cons]
    refine or_congr .rfl (or_iff_right fun e => ?_)
    subst e; cases x <;> first | exact no u | exact no | exact u
  · intro me h p d c; unfold Library.on; rw [re_ran]
    have s := held_on (a := a) me h
    refine (lives_eq (h := held a me (remembers [Library.bundle me h])) p d c).trans ?_
    simp only [s _]
    exact and_congr .rfl (exists_congr fun w => and_congr (law.device (s.agree everywhere) w d) (((law.near (s.agree p)).2.2 w).2 .add))
theorem re_FORGET_5 (_ : a.Lawful) (tell : Telling K a o J A) : FORGET_5 K a o (retold K a o J A) := by
  intro me l q m
  have cm : Calm m := fun e i => by have ⟨i, t⟩ := List.mem_filter.mp i; have := q e i; cases e <;> first | trivial | exact this.elim | cases t
  refine ⟨cm, fun _ => False, fun _ x => x.elim, Alike.but ?_ _, fun _ x => x.elim⟩
  rw [re_ran, re_ran]; refine tell.all _ _ ?_ rfl
  show Like (held a me (remembers l)) (held a me (remembers m))
  rw [held_quiet me q, show held a me (remembers m) = _ from held_filter me q _ (fun _ => rfl) fun _ => rfl]; exact fun _ _ => .rfl
theorem re_came (me : Owner) (l : List Event) : asCame (retold K a o J A) me l = l.filter fun e => !e.asked := replaced_none (did_none (fun _ _ _ _ _ x => by cases x) me) [] l
theorem re_LOCAL_3 (law : a.Lawful) (tell : Telling K a o J A) : LOCAL_3 a (retold K a o J A) := by
  have same : ∀ me l, remembers (asCame (retold K a o J A) me l) = remembers l := fun me l => by rw [re_came, remembers_filter asked_dumb]
  have quiet : ∀ l, Quiet (remembers l) ∧ remembers (remembers l) = remembers l := fun l => brings_quiet (disk_brings l {} (fun _ i => nomatch i) fun _ i => nomatch i)
  have all : ∀ me l, Alike (retold K a o J A) ((retold K a o J A).run me l) ((retold K a o J A).run me (remembers l)) := fun me l => by
    rw [re_ran, re_ran]; refine tell.all _ _ ?_ rfl
    show Like (held a me (remembers l)) (held a me (remembers (remembers l)))
    rw [(quiet l).2]; exact fun _ _ => .rfl
  refine ⟨fun me l _ => ?_, fun me l _ => ?_, fun me l _ => ⟨held a me (remembers l), fun f i => ?_, ?_⟩⟩
  · exact ⟨(quiet l).1, all me l⟩
  · intro m; rw [show m = remembers l from same me l]; exact ⟨(quiet l).1, (all me l).but _⟩
  · rw [re_came, held_unasked]; exact held_remembers law me l f i
  · unfold Library.on; rw [re_ran, re_ran]
    exact (tell.all (me, l) (me, [Library.bundle me (held a me (remembers l))]) (Same.like (held_on me _).symm) rfl).common
theorem re_LOCAL_2 (law : a.Lawful) (tell : Telling K a o J A) : LOCAL_2 (retold K a o J A) := by
  refine ⟨fun me l m no => ?_, fun _ _ m i => absurd (show m ∈ ([] : List Message) from i) (by simp), fun me l w n q d => ?_, fun _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ x => nomatch x⟩
  · rw [re_ran, re_ran]
    refine ⟨fun f hf => ?_, fun n hn => ?_⟩
    · have hf : f ∈ held a me (remembers l) := so_iff.mp hf
      refine so_iff.mpr ?_
      show f ∈ held a me (remembers (l ++ .saved :: m ++ [.crash]))
      have := disk_keeps (remembers l) m ((l.foldl Disk.step {}).step .saved) (fun x i => (no x i).2.1) (List.prefix_refl _) ⟨by simp [Disk.step], List.prefix_refl _⟩
      have e : remembers (l ++ .saved :: m ++ [.crash]) = (m.foldl Disk.step ((l.foldl Disk.step {}).step .saved)).stored.headD [] := by
        unfold remembers; rw [List.foldl_append, List.foldl_append]; rfl
      rw [e]; obtain ⟨t, et⟩ := this.2.2
      rw [← et]; exact held_grows law me _ t f hf
    · have ans : ∀ k : List Event, (retold K a o J A).answered (me, k) n = if k.any (fun | .asks _ m _ _ => m == n | _ => false) then some (.no .noPermissionYet) else none := fun _ => rfl
      rw [ans] at hn; rw [ans, ans]
      have : l.any (fun | .asks _ m _ _ => m == n | _ => false) = true := Classical.byContradiction fun x => hn (by rw [ite_eq_right x])
      rw [ite_eq_left this, ite_eq_left]; simp only [List.any_append, List.any_cons, this, Bool.true_or]
  · have st : (retold K a o J A).step ((retold K a o J A).run me l) (.asks w n q d) = (me, l ++ [.asks w n q d]) := by rw [re_ran]; rfl
    intro s t; rw [show t = (me, l ++ [.asks w n q d]) from st, show s = (me, l) from re_ran me l]
    have ans : ∀ k : List Event, (retold K a o J A).answered (me, k) n = if k.any (fun | .asks _ m _ _ => m == n | _ => false) then some (.no .noPermissionYet) else none := fun _ => rfl
    have now_ : (retold K a o J A).answered (me, l ++ [.asks w n q d]) n = some (.no .noPermissionYet) := by rw [ans, ite_eq_left]; simp
    refine ⟨fun x => ⟨tell.all _ _ ?_ rfl, ?_⟩, fun _ => ⟨now_, fun _ _ x => nomatch x⟩⟩
    · show Like (held a me (remembers (l ++ [.asks w n q d]))) (held a me (remembers l))
      rw [show remembers (l ++ [.asks w n q d]) = remembers l by unfold remembers; rw [List.foldl_append]; rfl]; exact fun _ _ => .rfl
    · rw [now_]; rw [ans] at x ⊢
      exact (ite_eq_left (Classical.byContradiction fun y => x (ite_eq_right y))).symm

end
theorem by_MERGE_2 (law : a.Lawful) (loc : ByEvidence J) : MERGE_2 a (judges K a o J) := re_MERGE_2 (K := K) (o := o) (J := J) (A := (judges K a o J).answers) law ⟨alikeBy law loc, fun _ _ _ => ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩⟩
theorem by_EDIT_1 (law : a.Lawful) (loc : ByEvidence J) : EDIT_1 (judges K a o J) := re_EDIT_1 (K := K) (o := o) (J := J) (A := (judges K a o J).answers) law ⟨alikeBy law loc, fun _ _ _ => ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩⟩
theorem by_MERGE_6 (law : a.Lawful) (loc : ByEvidence J) : MERGE_6 (judges K a o J) := re_MERGE_6 (K := K) (o := o) (J := J) (A := (judges K a o J).answers) law ⟨alikeBy law loc, fun _ _ _ => ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩⟩
theorem by_JOIN_13 (law : a.Lawful) (loc : ByEvidence J) : JOIN_13 a (judges K a o J) := re_JOIN_13 (K := K) (o := o) (J := J) (A := (judges K a o J).answers) law ⟨alikeBy law loc, fun _ _ _ => ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩⟩
theorem by_EDIT_17 (law : a.Lawful) (loc : ByEvidence J) : EDIT_17 a (judges K a o J) := re_EDIT_17 (K := K) (o := o) (J := J) (A := (judges K a o J).answers) law ⟨alikeBy law loc, fun _ _ _ => ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩⟩
theorem by_FORGET_5 (law : a.Lawful) (loc : ByEvidence J) : FORGET_5 K a o (judges K a o J) := re_FORGET_5 (K := K) (o := o) (J := J) (A := (judges K a o J).answers) law ⟨alikeBy law loc, fun _ _ _ => ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩⟩
theorem by_LOCAL_3 (law : a.Lawful) (loc : ByEvidence J) : LOCAL_3 a (judges K a o J) := re_LOCAL_3 (K := K) (o := o) (J := J) (A := (judges K a o J).answers) law ⟨alikeBy law loc, fun _ _ _ => ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩⟩
theorem by_LOCAL_2 (law : a.Lawful) (loc : ByEvidence J) : LOCAL_2 (judges K a o J) := re_LOCAL_2 (K := K) (o := o) (J := J) (A := (judges K a o J).answers) law ⟨alikeBy law loc, fun _ _ _ => ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩⟩

/-! ## What counts -/
theorem verdictBy_on (_ : a.Lawful) (loc : ByEvidence J) (me : Owner) (h : List Fact) (r : Record) : (judges K a o J).verdict ((judges K a o J).on me h) r = J h r.part r := by
  unfold Library.on; rw [by_verdict me (calm_bundle me h).quiet]; exact congrFun (loc (evidence_bundle me h).like _) r
theorem by_MERGE_12 (law : a.Lawful) (loc : Local J) : MERGE_12 (judges K a o J) := by
  intro me h p
  have g : Agree p (held a me [Library.bundle me h]) (held a me [Library.bundle me (onlyPart h p)]) := fun f i =>
    ((evidence_bundle me h).agree p f i).trans ((only_agrees h p f i).symm.trans ((evidence_bundle me (onlyPart h p)).agree p f i).symm)
  refine ⟨fun r e => ?_, fun w i => ⟨?_, ?_, fun b => ?_, fun k => ?_, fun m => ?_⟩⟩ <;> unfold Library.on
  · rw [by_verdict me (calm_bundle me _).quiet, by_verdict me (calm_bundle me _).quiet, e]; exact congrFun (loc g) r
  · rw [by_look me (calm_bundle me _).quiet, by_look me (calm_bundle me _).quiet, sceneBy_eq law g (loc g), reads_eq law g]; unfold lookBy; rw [loc g]
  · rw [by_where me (calm_bundle me _).quiet, by_where me (calm_bundle me _).quiet, sceneBy_eq law g (loc g), reads_eq law g]
  · rw [by_page me (calm_bundle me _).quiet, by_page me (calm_bundle me _).quiet, sceneBy_eq law g (loc g), reads_eq law g]
  · rw [by_field me (calm_bundle me _).quiet, by_field me (calm_bundle me _).quiet, sceneBy_eq law g (loc g), reads_eq law g]
  · rw [by_marked me (calm_bundle me _).quiet, by_marked me (calm_bundle me _).quiet, sceneBy_eq law g (loc g), reads_eq law g]
theorem by_MERGE_13 (law : a.Lawful) (loc : ByRecords J) : MERGE_13 (judges K a o J) := by
  intro me h r; rw [verdictBy_on law loc.evidence, verdictBy_on law loc.evidence]
  refine congrFun (loc (fun p f i => ?_) _) r
  rw [List.mem_filter]; cases f <;> simp_all [InPart]
theorem by_TEXT_1 (law : a.Lawful) (loc : ByEvidence J) : TEXT_1 a (judges K a o J) := by
  intro me you l m w v p i n x y cl cm s one open_ sx sy
  have cx := ((by_CHEAT_7 (K := K) (a := a) (o := o) (J := J) me l w p i n cl).1 x sx).2
  have cy := ((by_CHEAT_7 (K := K) (a := a) (o := o) (J := J) you m v p i n cm).1 y sy).2
  rw [by_scene me cl.quiet p] at cx; rw [by_scene you cm.quiet p, ← sceneBy_eq law (s.agree p) (loc s.like p), ← content_eq s.like] at cy
  obtain ⟨g, mg, ig, lk, salt, ⟨r, e, hr, nr, er, d⟩, ex, mx⟩ := cx; obtain ⟨g', mg', ig', lk', salt', ⟨r', e', hr', nr', er', d'⟩, ey, my⟩ := cy
  cases makes_one mg mg' (ig.trans ig'.symm)
  cases one r r' hr.1 hr'.1 (nr.trans nr'.symm); rw [er] at er'; cases er'
  have : lk = lk' := by
    rcases d with ⟨_, _, _, d, t⟩ | ⟨_, _, d, t⟩ <;> rcases d' with ⟨_, _, _, d', t'⟩ | ⟨_, _, d', t'⟩ <;> rw [d] at d' <;> cases d' <;> rw [t] at t' <;> exact Option.some.inj t'
  subst this
  exact open_ g.at_ n x y salt salt' mx my (ex.symm.trans ey)
theorem pageBy_on (law : a.Lawful) (loc : ByEvidence J) (me : Owner) (h : List Fact) (w : Who) (p : Part) (b : Option Id) :
    (judges K a o J).page ((judges K a o J).on me h) w p b = pageAt K o (a.now h w p .read) (sceneBy a J h p) b := by
  unfold Library.on; rw [by_page me (calm_bundle me h).quiet, sceneBy_eq law ((evidence_bundle me h).agree p) (loc (evidence_bundle me h).like p), reads_eq law ((evidence_bundle me h).agree p)]
theorem by_JOIN_2 (law : a.Lawful) (loc : Local J) : JOIN_2 a (judges K a o J) := by
  intro me you l w p h g cl
  have mem : ∀ f, f ∈ g ↔ f ∈ h ∧ GivenBy K a o J h w f := by_gives me cl.quiet w
  refine ⟨fun rd => ?_, fun r i ne => ?_⟩
  · have giv : ∀ r : Record, r.doc = home → Near p r.part → r.doc = home ∧ ((∃ x, a.now h w r.part x) ∨ r.part = everywhere ∧ ∃ q x, a.now h w q x) := fun r d n =>
      ⟨d, n.elim (fun e => .inl ⟨.read, by rw [e]; exact rd⟩) fun e => .inr ⟨e, p, .read, rd⟩⟩
    have ag : Agree p g h := fun f i => by
      rw [mem]; refine and_iff_left ?_
      cases f with
      | record r => exact giv r i.1 i.2
      | newer r _ _ => exact giv r i.1 i.2
      | _ => exact i.elim
    refine ⟨fun r e => ?_, fun b => ?_⟩
    · rw [verdictBy_on law loc.evidence, by_verdict me cl.quiet, e]; exact congrFun (loc ag) r
    · rw [pageBy_on law loc.evidence, by_page me cl.quiet, sceneBy_eq law ag (loc ag), reads_eq law ag]
  · exact .inl (((mem _).mp i).2.2.resolve_right fun x => ne x.1)

theorem by_SECRET_7 (law : a.Lawful) (loc : ByRecords J) : SECRET_7 (judges K a o J) := by
  intro me h w i n g denied s t
  have ag : ∀ p, Agree p (h.map (swap i n g)) h := fun p f u => swap_other fun c k e => by rw [e] at u; exact u
  have sc := fun p => sceneBy_eq law (ag p) (loc ag p); have rd := fun p w x => reads_eq law (ag p) w x
  -- The device has all of this and nothing else, so one may look at the list itself.
  have words : ∀ (h : List Fact) p j m, (judges K a o J).shows ((judges K a o J).on me h) w p j m = wordsAt K o (a.now h w p .read) (sceneBy a J h p) h w j m := fun h p j m => by
    unfold Library.on; rw [by_shows me (calm_bundle me h).quiet, wordsBy_eq law loc.evidence (evidence_bundle me h).like]
  have giv : ∀ (h : List Fact) f, f ∈ (judges K a o J).gives ((judges K a o J).on me h) w ↔ f ∈ h ∧ GivenBy K a o J h w f := fun h f => by
    unfold Library.on; rw [by_gives me (calm_bundle me h).quiet, givenBy_eq law loc.evidence (evidence_bundle me h).like]
  -- The words of `j` lie behind that lock if what made or brought it here is `i`.
  have cont : ∀ (c : Scene) j m, ¬ (m = n ∧ ∃ g, Makes K c g ∧ g.item = j ∧ g.at_ = i) → ContentOf K c (h.map (swap i n g)) j m = ContentOf K c h j m := fun c j m ne => by
    funext x; refine propext (exists_congr fun q => and_congr_right fun mk => and_congr_right fun it => exists_congr fun lk => exists_congr fun salt => ?_)
    rw [swap_other (f := .content q.at_ m x salt) fun c' k' e => ne (by cases e; exact ⟨rfl, q, mk, it, rfl⟩)]
  have some_ : ∀ (c : Scene) j g', Makes K c g' → g'.item = j → g'.at_ = i → (∃ x, ContentOf K c (h.map (swap i n g)) j n x) → ∃ x, ContentOf K c h j n x := fun c j g' mk it at_ ⟨x, q, mq, iq, lk, salt, lock, z, m⟩ => by
    cases makes_one mk mq (it.trans iq.symm); rw [at_] at m
    obtain ⟨d, s, m', eq⟩ := swap_one m
    exact ⟨d, g', mk, it, lk, s, lock, by rw [z, eq], at_ ▸ m'⟩
  have none_ : ∀ p j g', Makes K (sceneBy a J h p) g' → g'.item = j → g'.at_ = i →
      a.now h w p .read ∧ (Speaks K o (sceneBy a J h p) j ∨ MayLook K o (sceneBy a J h p) w j) ∧ ¬ Blanked K o (sceneBy a J h p) j n → ¬ ∃ c, ContentOf K (sceneBy a J h p) h j n c := fun p j g' mk it at_ ok ex => by
    obtain ⟨c, e, m⟩ := pick_there ex
    obtain ⟨q, mq, iq, lk, salt, lock, z, m⟩ := m
    cases makes_one mk mq (it.trans iq.symm)
    refine denied c salt ((giv h _).mpr ⟨at_ ▸ m, p, g', mk, at_, ?_⟩)
    unfold wordsAt; rw [it, ite_eq_left ok, e]
  have w1 : ∀ p j m, wordsAt K o (a.now (h.map (swap i n g)) w p .read) (sceneBy a J (h.map (swap i n g)) p) (h.map (swap i n g)) w j m =
      wordsAt K o (a.now h w p .read) (sceneBy a J h p) h w j m := fun p j m => by
    rw [sc p, rd p]; unfold wordsAt
    by_cases ne : m = n ∧ ∃ g, Makes K (sceneBy a J h p) g ∧ g.item = j ∧ g.at_ = i
    · obtain ⟨rfl, g', mk, it, at_⟩ := ne
      split
      · have n1 := none_ p j g' mk it at_ ‹_›
        rw [Option.eq_none_iff_forall_ne_some.mpr fun x e => n1 (some_ _ j g' mk it at_ ⟨x, pick_some e⟩), Option.eq_none_iff_forall_ne_some.mpr fun x e => n1 ⟨x, pick_some e⟩]
      · rfl
    · rw [cont _ j m ne]
  refine ⟨fun p j m => (words _ p j m).trans ((w1 p j m).trans (words h p j m).symm), fun f => ?_, ?_, ?_⟩
  · rw [giv, giv]
    have ge : GivenBy K a o J (h.map (swap i n g)) w f = GivenBy K a o J h w f := by
      cases f with
      | content j m c k => exact propext (exists_congr fun p => exists_congr fun q => by rw [w1, sc p])
      | _ => simp only [GivenBy, fun p x => rd p w x]
    rw [ge]
    by_cases ne : ∃ c k, f = .content i n c k
    · obtain ⟨c, k, rfl⟩ := ne
      refine ⟨fun ⟨m, p, g', mk, at_, q⟩ => ?_, fun x => absurd ((giv h _).mpr x) (denied c k)⟩
      unfold wordsAt at q; split at q
      · split at q
        · exact absurd ⟨_, pick_some ‹_›⟩ (none_ p _ g' mk rfl at_ ‹_›)
        · cases q
      · cases q
    · rw [swap_other fun c k e => ne ⟨c, k, e⟩]
  · funext r; exact (verdictBy_on law loc.evidence me _ r).trans ((congrFun (loc ag r.part) r).trans (verdictBy_on law loc.evidence me h r).symm)
  · funext p b; exact (pageBy_on law loc.evidence me _ w p b).trans ((by rw [sc p, rd p] : pageAt K o _ _ b = _).trans (pageBy_on law loc.evidence me h w p b).symm)

/-! ## Three lists, to be named in one word -/

/-- The lines that a library keeps **however it judges**. -/
structure Shows (K : Nat → Kind) (a : Deciding) (o : Placing) (L : Library) : Prop where
  type_3 : TYPE_3 K a o L
  reg_1 : REG_1 K a o L
  know_8 : KNOW_8 K a o L
  know_4 : KNOW_4 K a L
  tree_1 : TREE_1 a L
  tree_2 : TREE_2 K a o L
  type_1 : TYPE_1 K a L
  type_13 : TYPE_13 K a o L
  seq_2 : SEQ_2 K a o L
  seq_3 : SEQ_3 K a o L
  seq_8 : SEQ_8 K a o L
  mark_2 : MARK_2 K a o L
  edit_10 : EDIT_10 K a L
  cheat_7 : CHEAT_7 K a o L
  secret_13 : SECRET_13 K a L
  know_6 : KNOW_6 a L
  secret_40 : SECRET_40 a L
  secret_26 : SECRET_26 a L
  rights_14 : RIGHTS_14 L
  know_19 : KNOW_19 a L
  cheat_1 : CHEAT_1 a L
  go_7 : GO_7 L
/-- The lines that a library keeps if it judges the same evidence the same. -/
structure Steady (K : Nat → Kind) (a : Deciding) (o : Placing) (L : Library) : Prop where
  merge_2 : MERGE_2 a L
  edit_1 : EDIT_1 L
  merge_6 : MERGE_6 L
  join_13 : JOIN_13 a L
  edit_17 : EDIT_17 a L
  text_1 : TEXT_1 a L
  forget_5 : FORGET_5 K a o L
  local_3 : LOCAL_3 a L
  local_2 : LOCAL_2 L
theorem shows_ (law : a.Lawful) (order : o.Lawful) : Shows K a o (judges K a o J) :=
  ⟨by_TYPE_3 order, by_REG_1, by_KNOW_8, by_KNOW_4, by_TREE_1 order, by_TREE_2 order, by_TYPE_1 order, by_TYPE_13 order, by_SEQ_2 order, by_SEQ_3 order, by_SEQ_8 order, by_MARK_2, by_EDIT_10 order,
    by_CHEAT_7, by_SECRET_13, by_KNOW_6, by_SECRET_40, by_SECRET_26, by_RIGHTS_14 law, by_KNOW_19, by_CHEAT_1, by_GO_7⟩
theorem steady_ (law : a.Lawful) (loc : ByEvidence J) : Steady K a o (judges K a o J) :=
  ⟨by_MERGE_2 law loc, by_EDIT_1 law loc, by_MERGE_6 law loc, by_JOIN_13 law loc, by_EDIT_17 law loc, by_TEXT_1 law loc, by_FORGET_5 law loc, by_LOCAL_3 law loc, by_LOCAL_2 law loc⟩
/-- The lines that a library keeps if it judges by one part, and by nothing in it that is sealed. -/
structure ByPart (a : Deciding) (L : Library) : Prop where
  merge_12 : MERGE_12 L
  merge_13 : MERGE_13 L
  join_2 : JOIN_2 a L
  secret_7 : SECRET_7 L
theorem by_part (law : a.Lawful) (loc : Local J) : ByPart a (judges K a o J) := ⟨by_MERGE_12 law loc, by_MERGE_13 law loc.records, by_JOIN_2 law loc, by_SECRET_7 law loc.records⟩
end Ecrdt.One
