import Meant
import Said
/-! `asMeant` keeps the lines about what counts and about messages. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-! ## Reading off its answers -/
section
variable (me : Owner) {l : List Event} (c : Calm l)
include c
theorem verdict_is (r : Record) : (asMeant K a o).verdict ((asMeant K a o).run me l) r = answer (stage a (held a me l) r.part) r := by
  rw [ran]; show answer (stage a (held a me (remembers l)) r.part) r = _; rw [held_calm me c]
theorem look_is (w : Who) (p : Part) (i : Id) : (asMeant K a o).look ((asMeant K a o).run me l) w p i =
    lookAt K o (stage a (held a me l) p) (a.now (held a me l) w p .read) (sceneOf a (held a me l) p) i := by
  rw [ran]; show lookAt K o (stage a (held a me (remembers l)) p) _ _ i = _; rw [held_calm me c]
theorem page_is (w : Who) (p : Part) (b : Option Id) : (asMeant K a o).page ((asMeant K a o).run me l) w p b = pageAt K o (a.now (held a me l) w p .read) (sceneOf a (held a me l) p) b := by
  rw [ran]; show pageAt K o (a.now (held a me (remembers l)) w p .read) _ b = _; rw [held_calm me c]
theorem where_is (w : Who) (p : Part) (i : Id) : (asMeant K a o).where_ ((asMeant K a o).run me l) w p i = whereAt K o (a.now (held a me l) w p .read) (sceneOf a (held a me l) p) i := by
  rw [ran]; show whereAt K o (a.now (held a me (remembers l)) w p .read) _ i = _; rw [held_calm me c]
theorem field_is (w : Who) (p : Part) (b : Id) (k : Lock) : (asMeant K a o).field ((asMeant K a o).run me l) w p b k =
    fieldAt K o (a.now (held a me l) w p .read) (sceneOf a (held a me l) p) b k := by
  rw [ran]; show fieldAt K o (a.now (held a me (remembers l)) w p .read) _ b k = _; rw [held_calm me c]
theorem shows_is (w : Who) (p : Part) (i : Id) (n : Nat) : (asMeant K a o).shows ((asMeant K a o).run me l) w p i n =
    wordsAt K o (a.now (held a me l) w p .read) (sceneOf a (held a me l) p) (held a me l) w i n := by
  rw [ran]; show wordsAt K o (a.now (held a me (remembers l)) w p .read) _ _ w i n = _; rw [held_calm me c]
theorem gives_is (w : Who) (f : Fact) : f ∈ (asMeant K a o).gives ((asMeant K a o).run me l) w ↔ f ∈ held a me l ∧ Given K a o (held a me l) w f := by
  rw [ran]; show f ∈ gives_ K a o (held a me (remembers l)) w ↔ _; rw [held_calm me c]; classical
  unfold gives_; rw [List.mem_filter, decide_eq_true_eq]
end

/-! ## All answers follow from the evidence as a set -/

/-- What anybody can go by. Half a word, a secret and damage are not, and nor is what was made for another document. -/
def Useful : Fact → Prop | .record r | .newer r _ _ => r.doc = home | .content .. | .extract .. => True | _ => False
def Like (h k : List Fact) : Prop := ∀ f, Useful f → (f ∈ h ↔ f ∈ k)
theorem Same.like {h k : List Fact} (s : Same h k) : Like h k := fun f _ => s f
theorem Like.agree {h k : List Fact} (s : Like h k) (p : Part) : Agree p h k := fun f i => s f (by cases f <;> first | exact i.1 | exact i.elim)
theorem Like.more {h k : List Fact} (s : Like h k) (later : List Fact) : Like (h ++ later) (k ++ later) := fun f u => by rw [List.mem_append, List.mem_append, s f u]
theorem Like.here {h k : List Fact} (s : Like h k) : Here h = Here k := funext fun r => propext ⟨fun x => ⟨(s (.record r) x.2).mp x.1, x.2⟩, fun x => ⟨(s (.record r) x.2).mpr x.1, x.2⟩⟩
theorem content_eq {h k : List Fact} (s : Like h k) (c : Scene) (i : Id) (n : Nat) : ContentOf K c h i n = ContentOf K c k i n := by
  funext x; refine propext (exists_congr fun m => and_congr_right fun _ => and_congr_right fun _ => exists_congr fun lk => exists_congr fun salt => ?_)
  rw [s (.content m.at_ n x salt) trivial]
section
variable (law : a.Lawful) {h k : List Fact} (s : Like h k)
include law s
theorem words_eq (p : Part) (w : Who) (i : Id) (n : Nat) :
    wordsAt K o (a.now h w p .read) (sceneOf a h p) h w i n = wordsAt K o (a.now k w p .read) (sceneOf a k p) k w i n := by
  unfold wordsAt; rw [scene_eq law (s.agree p), reads_eq law (s.agree p), content_eq s]
theorem given_eq (w : Who) (f : Fact) : f ∈ h ∧ Given K a o h w f ↔ f ∈ k ∧ Given K a o k w f := by
  have n : ∀ p x, a.now h w p x = a.now k w p x := fun p x => reads_eq law (s.agree p) w x
  have g : Given K a o h w f = Given K a o k w f := by
    cases f with
    | content i m c t => exact propext (exists_congr fun p => exists_congr fun x => by rw [words_eq law s, scene_eq law (s.agree p)])
    | _ => simp only [Given, n]
  rw [g]; refine and_congr_left fun gk => s f ?_
  cases f <;> first | exact gk.1 | trivial | exact gk.elim
end
theorem lives_eq {h : List Fact} (p : Part) (d : Device) (c : Content) : (d, c) ∈ livesOf a h p ↔ (∃ n, .live d p n c ∈ h ∧ ∀ m x, .live d p m x ∈ h → m ≤ n) ∧ ∃ w, a.acts h w d ∧ a.now h w p .add := by
  classical
  unfold livesOf; rw [List.mem_filterMap]
  constructor
  · rintro ⟨f, m, e⟩
    cases f <;> first | (cases e; done) | skip
    rename_i d' q n c'
    simp only at e; split at e
    · rename_i x; cases e; obtain ⟨rfl, x, y⟩ := x; exact ⟨⟨n, m, x⟩, y⟩
    · cases e
  · rintro ⟨⟨n, m, x⟩, y⟩; exact ⟨_, m, ite_eq_left ⟨rfl, x, y⟩⟩
/-- Whether a word is in force for good follows from the evidence as well. -/
theorem lasts_eq (law : a.Lawful) {h k : List Fact} (s : Like h k) (r : Record) : Lasts a h r = Lasts a k r := by
  unfold Lasts; rw [stage_eq law (s.agree r.part)]
  refine propext (or_congr .rfl (and_congr_right fun _ => forall_congr' fun more => ?_))
  exact (law.near ((s.more more).agree r.part)).1 r (.inl rfl)
/-- If two devices of one person hold the same of what anybody can go by, nothing that they answer differs. -/
theorem alike (law : a.Lawful) (s t : Owner × List Event) (same : Like (held a s.1 (remembers s.2)) (held a t.1 (remembers t.2))) (who : s.1.who = t.1.who := by rfl) : Alike (asMeant K a o) s t := by
  have g := same.agree
  have st := fun p => stage_eq law (g p)
  have sc := fun p => scene_eq law (g p)
  have rd := fun p w x => reads_eq law (g p) w x
  have hs := same.here
  have ac : ∀ w d, a.acts (held a s.1 (remembers s.2)) w d = a.acts (held a t.1 (remembers t.2)) w d := fun w d => propext (law.device (g everywhere) w d)
  refine ⟨?_, ?_, ?_, rfl, ?_, ?_, ?_, ?_, ?_, ?_, ?_, rfl, ?_, rfl, rfl, ?_, rfl, ?_, ?_, ?_, rfl, rfl, rfl, ?_, rfl, rfl⟩
  · funext r; show answer _ r = answer _ r; rw [st]
  · funext r; show isSo _ = isSo _; rw [lasts_eq law same]
  · funext i
    show (match pick (fun x : Record × Effect => Here (held a s.1 (remembers s.2)) x.1 ∧ _) with | some x => _ | none => _) = _
    simp only [hs, st, sc]; rfl
  · funext n m; show isSo _ = isSo _; simp only [Contradict, TooMuch, hs]
  · funext w p i; show lookAt K o _ _ _ i = lookAt K o _ _ _ i; rw [st, sc, rd]
  · funext w p i n; exact words_eq law same p w i n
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
  · intro w f; show f ∈ gives_ K a o _ w ↔ f ∈ gives_ K a o _ w
    classical
    unfold gives_; rw [List.mem_filter, List.mem_filter, decide_eq_true_eq, decide_eq_true_eq]; exact given_eq law same w f
theorem lines_MERGE_2 (law : a.Lawful) : MERGE_2 a (asMeant K a o) := by
  have all : ∀ me you l m, Calm l → Calm m → me.who = you.who → Same (held a me l) (held a you m) → Alike (asMeant K a o) (me, l) (you, m) := fun me you l m cl cm w s =>
    alike law _ _ (by show Like (held a me (remembers l)) (held a you (remembers m)); rw [held_calm me cl, held_calm you cm]; exact s.like) w
  refine ⟨fun me you l m cl cm w s => by rw [ran, ran]; exact all me you l m cl cm w s, fun me you l m cl cm s => ?_, fun _ _ _ _ _ _ _ => rfl⟩
  -- Nothing but whom it seals to goes by who somebody is.
  have x := all { me with who := you.who } you l m cl cm rfl s
  rw [ran, ran]; exact ⟨x.verdict, x.final, x.fate, x.look, x.shows, x.page, x.where_, x.field, x.marked, x.view, x.credits, x.may, x.open_⟩

/-! ## What counts -/
section
variable (law : a.Lawful) (me : Owner) (h : List Fact)
include law
theorem stage_on (p : Part) : stage a (held a me [Library.bundle me h]) p = stage a h p := stage_eq law ((evidence_bundle me h).agree p)
theorem verdict_on (r : Record) : (asMeant K a o).verdict ((asMeant K a o).on me h) r = answer (stage a h r.part) r := by
  unfold Library.on; rw [verdict_is me (calm_bundle me h), stage_on law]
end
theorem lines_MERGE_12 (law : a.Lawful) : MERGE_12 (asMeant K a o) := by
  intro me h p
  have g : Agree p (held a me [Library.bundle me h]) (held a me [Library.bundle me (onlyPart h p)]) := fun f i =>
    ((evidence_bundle me h).agree p f i).trans ((only_agrees h p f i).symm.trans ((evidence_bundle me (onlyPart h p)).agree p f i).symm)
  refine ⟨fun r e => ?_, fun w i => ⟨?_, ?_, fun b => ?_, fun k => ?_, fun m => ?_⟩⟩ <;> unfold Library.on
  · rw [verdict_is me (calm_bundle me _), verdict_is me (calm_bundle me _), e, stage_eq law g]
  · rw [look_is me (calm_bundle me _), look_is me (calm_bundle me _), scene_eq law g, reads_eq law g, stage_eq law g]
  · rw [where_is me (calm_bundle me _), where_is me (calm_bundle me _), scene_eq law g, reads_eq law g]
  · rw [page_is me (calm_bundle me _), page_is me (calm_bundle me _), scene_eq law g, reads_eq law g]
  · rw [field_is me (calm_bundle me _), field_is me (calm_bundle me _), scene_eq law g, reads_eq law g]
  · rw [ran, ran]; show isSo (a.now (held a me (remembers _)) w p .read ∧ _) = isSo (a.now (held a me (remembers _)) w p .read ∧ _)
    rw [held_calm me (calm_bundle me _), held_calm me (calm_bundle me _), scene_eq law g, reads_eq law g]
theorem lines_MERGE_13 (law : a.Lawful) : MERGE_13 (asMeant K a o) := by
  intro me h r; rw [verdict_on law, verdict_on law]
  refine congrArg (answer · r) (stage_eq law fun f i => ?_)
  rw [List.mem_filter]; cases f <;> simp_all [InPart]
theorem lines_TYPE_18 (law : a.Lawful) : TYPE_18 fun K => asMeant K a o := by
  intro K K' me h r; rw [verdict_on law, verdict_on law]

theorem Under.trans {S : Stage} {r y z : Record} (u : Under S r y) (v : Under S y z) : Under S r z := by
  induction v with | self => exact u | more _ x _ is n ih => exact .more _ x ih is n
theorem untouched {S : Stage} {x e : Record} (o : e.only = []) : ¬ Touches S x e := by
  rintro (⟨c, m, _⟩ | ⟨ne, _⟩)
  · rw [o] at m; cases m
  · exact ne o
/-- Whoever set no condition, and needs nothing that has one, stands. -/
theorem free_stands {h : List Fact} {p : Part} {time : Name → Nat} (t : Timed h time) : ∀ n (r : Record), time r.name ≤ n → Fit (stage a h p) r → (∀ y, Under (stage a h p) r y → y.only = []) →
    standing_ (stage a h p) r := by
  have j := right_answer (a := a) h p
  intro n; induction n with
  | zero =>
    intro r le fr free
    refine j.stands _ _ fr (fun x _ s => untouched (free r .self) s.2.1) fun m fm s => ?_
    have := needs_back t r m ⟨fr, s⟩; omega
  | succ n ih =>
    intro r le fr free
    refine j.stands _ _ fr (fun x _ s => untouched (free r .self) s.2.1) fun m fm s => ?_
    have lt := needs_back t r m ⟨fr, s⟩
    exact ih m (by omega) fm fun y v => free y ((Under.more r m .self fm.1 s.2.2).trans v)
theorem lines_MERGE_14 : MERGE_14 a (asMeant K a o) := by
  intro me l r h s S c he act
  show (Acc (asMeant K a o) s r → _) ∧ (_ → Ref (asMeant K a o) s r) ∧ (Ref (asMeant K a o) s r → _ ∨ _) ∧ (_ → _ → _ → Acc (asMeant K a o) s r)
  unfold Acc Ref
  rw [show (asMeant K a o).verdict s r = answer S r from verdict_is me c r]
  refine ⟨fun x => (answer_yes act x).1, fun b => by rw [answer_bad act b]; rfl, fun x => ?_, fun ⟨time, t⟩ free g => ?_⟩
  · by_cases b : Bad S r
    · exact .inl b
    by_cases g : Good S r
    · exact .inr ⟨g, (answer_good g ⟨he, rfl⟩).elim (fun q => by rw [q.1] at x; cases x) fun q => q.2.imp And.left And.left⟩
    · rw [answer_waits act b g] at x; cases x
  · exact ((answer_good g ⟨he, rfl⟩).resolve_right fun x => x.1 (free_stands t _ r (Nat.le_refl _) ⟨⟨he, rfl⟩, act, g⟩ free)).1
/-- One more record that changes neither what is good nor what is bad about `r` changes nothing about its verdict, where nothing has a condition. -/
theorem fares_same (law : a.Lawful) (me : Owner) {h : List Fact} {r x : Record} (ground : Grounded (.record x :: h)) (he : Here h r) (act : ¬ r.isWord)
    (new : ∀ y, Under (stage a h r.part) r y → x.name ∉ y.needs) (free : ∀ y, Under (stage a h r.part) r y → y.only = [])
    (same : (Good (stage a (.record x :: h) r.part) r ↔ Good (stage a h r.part) r) ∧ (Bad (stage a (.record x :: h) r.part) r ↔ Bad (stage a h r.part) r)) :
    let L := asMeant K a o; (Acc L (L.on me (.record x :: h)) r ↔ Acc L (L.on me h) r) ∧ (Ref L (L.on me (.record x :: h)) r ↔ Ref L (L.on me h) r) := by
  intro L; unfold Acc Ref
  rw [show L.verdict _ r = _ from verdict_on law me _ r, show L.verdict _ r = _ from verdict_on law me h r]
  obtain ⟨g, b⟩ := same
  obtain ⟨time, tm⟩ := ground
  have t' : Timed h time := fun r hr => tm r ⟨.tail _ hr.1, hr.2⟩
  have free' : ∀ y, Under (stage a (.record x :: h) r.part) r y → y.only = [] := by
    have : ∀ y, Under (stage a (.record x :: h) r.part) r y → Under (stage a h r.part) r y := by
      intro y u; induction u with
      | self => exact .self
      | more y z _ is n ih => exact .more y z ih ((at_more.2 is).resolve_left fun e => new y ih (e ▸ n)) n
    exact fun y u => free y (this y u)
  have he' : Here (.record x :: h) r := ⟨.tail _ he.1, he.2⟩
  by_cases bh : Bad (stage a h r.part) r
  · rw [answer_bad act bh, answer_bad act (b.mpr bh)]; exact ⟨⟨(fun h => nomatch h), (fun h => nomatch h)⟩, .rfl⟩
  by_cases gh : Good (stage a h r.part) r
  · have y1 := ((answer_good gh ⟨he, rfl⟩).resolve_right fun z => z.1 (free_stands t' _ r (Nat.le_refl _) ⟨⟨he, rfl⟩, act, gh⟩ free)).1
    have y2 := ((answer_good (g.mpr gh) ⟨he', rfl⟩).resolve_right fun z => z.1 (free_stands tm _ r (Nat.le_refl _) ⟨⟨he', rfl⟩, act, g.mpr gh⟩ free')).1
    rw [y1, y2]; exact ⟨.rfl, .rfl⟩
  · rw [answer_waits act bh gh, answer_waits act (fun q => bh (b.mp q)) fun q => gh (g.mp q)]; exact ⟨⟨(fun h => nomatch h), (fun h => nomatch h)⟩, .rfl⟩
theorem lines_GO_1 (law : a.Lawful) : GO_1 a (asMeant K a o) := fun me _ r _ ground he act xact mute q free =>
  fares_same law me ground he act (fun y u m => (q.unnamed y u).1 (.inr (needs_names m))) free (no_say_here law r.part xact mute q)
theorem lines_RIGHTS_9 (law : a.Lawful) : RIGHTS_9 a (asMeant K a o) := fun me _ _ _ ground one he act w no free =>
  fares_same law me ground he act (fun y u m => no (.named y u (.inr (needs_names m)))) free (no_word law one w no)
theorem lines_APP_6 : APP_6 a (asMeant K a o) := by
  intro me l p h s S c
  have j := right_answer (a := a) h p
  have same : ∀ e, Fit S e → (Acc (asMeant K a o) s e ↔ standing_ S e) := fun e he => by
    unfold Acc; rw [show (asMeant K a o).verdict s e = answer S e from (verdict_is me c e).trans (by rw [he.1.2])]
    rcases answer_good he.2.2 he.1 with ⟨x, y⟩ | ⟨y, ⟨x, _⟩ | ⟨x, _⟩⟩
    · exact ⟨fun _ => y, fun _ => x⟩
    all_goals exact ⟨fun z => absurd (x.symm.trans z) (by simp), fun z => absurd z y⟩
  refine ⟨fun e he => ?_, fun e he => ⟨fun ac nl n hn => ?_, fun na => ?_⟩⟩
  · have ⟨yes, no⟩ := j e he
    rw [same e he]
    refine ⟨fun h => ⟨fun x hx sx => fun ac => (yes h).1 x hx sx ((same x hx).mp ac), fun n hn => ⟨((yes h).2 n hn).1, (same n hn.2.1).mpr ((yes h).2 n hn).2⟩⟩, fun h => ?_⟩
    exact (no h).imp (fun ⟨x, hx, sx, r⟩ => ⟨x, hx, (same x hx).mpr sx, r⟩) (Or.imp (fun ⟨y, x, hy, st, r, hx, sx, r'⟩ => ⟨y, x, hy, st, r, hx, (same x hx).mpr sx, r'⟩)
      fun ⟨n, hn, r, no⟩ => ⟨n, hn, r, fun ac => no ((same n hn).mp ac)⟩)
  · cases he.2.2 with
    | settled _ _ l => exact absurd l nl
    | fit _ _ _ _ _ _ found here rest =>
      have ⟨x, z⟩ := here n hn
      have f : Fit S (found n) := ⟨x, (match rest n hn with | .settled _ m _ => m.acts | .fit _ m .. => m.acts), rest n hn⟩
      have sn := ((j e he).1 ((same e he).mp ac)).2 (found n) ⟨nl, f, z.symm ▸ hn⟩
      exact ⟨found n, f, z, (same _ f).mpr sn.2⟩
  · have := (answer_good he.2.2 he.1).resolve_left fun x => na ((same e he).mpr x.2)
    have e' : (asMeant K a o).verdict s e = answer S e := (verdict_is me c e).trans (by rw [he.1.2])
    rw [e']; exact this.2.imp And.left And.left
theorem bad_ref {S : Stage} {r : Record} (act : ¬ r.isWord) (b : Bad S r) : (answer S r).isRefused = true := by rw [answer_bad act b]; rfl
theorem listed_grows (law : a.Lawful) (me : Owner) (l m : List Event) {p : Part} {r : Record} (x : Listed (stage a (held a me l) p) r) : Listed (stage a (held a me (l ++ m)) p) r := by
  obtain ⟨s, q, ns, ⟨c, n⟩, b, i⟩ := x
  exact ⟨s, q, ns, ⟨good_up law (held_grows law me l m) (law.settled b c), n⟩, b, i⟩
theorem calm_append {l m : List Event} (c : Calm l) (d : Calm m) : Calm (l ++ m) := fun e i => (List.mem_append.mp i).elim (c e) (d e)
theorem quiet_append {l m : List Event} (c : Quiet l) (d : Quiet m) : Quiet (l ++ m) := fun e i => (List.mem_append.mp i).elim (c e) (d e)
theorem lines_FORGET_25 (law : a.Lawful) : FORGET_25 a (asMeant K a o) := by
  intro me l r h S made c he
  refine ⟨fun li more d => ?_, fun b nl => ?_⟩
  · unfold Acc; rw [verdict_is me (calm_append c d)]
    have li' := listed_grows law me l more li
    exact ((answer_good (.settled r made li') ⟨⟨held_grows law me l more _ he.1, he.2⟩, rfl⟩).resolve_right fun z => z.1 (.inl li')).1
  · unfold Ref; rw [verdict_is me c]; exact bad_ref made.acts (.ground r .late nl b)
theorem final_is (me : Owner) {l : List Event} (c : Calm l) (r : Record) : (asMeant K a o).final ((asMeant K a o).run me l) r = true ↔ Lasts a (held a me l) r := by
  rw [ran]; show isSo (Lasts a (held a me (remembers l)) r) = true ↔ _
  rw [held_calm me c]; exact so_iff
theorem lines_KNOW_6 : KNOW_6 a (asMeant K a o) :=
  ⟨fun me _ r c _ made => (final_is me c r).trans ⟨fun h => h.elim And.right fun h => absurd h.1 made.acts, fun f => .inl ⟨made.acts, f⟩⟩,
    fun me _ r c _ w => (final_is me c r).trans ⟨fun h => h.elim (fun h => absurd w h.1) And.right, fun f => .inr ⟨w, f⟩⟩⟩
theorem firm_grows (law : a.Lawful) (me : Owner) (l m : List Event) {p : Part} {r : Record} (x : Firm (stage a (held a me l) p) r) : Firm (stage a (held a me (l ++ m)) p) r := by
  induction x with
  | mk r made li un cl found here _ ih =>
    refine .mk r made (listed_grows law me l m li) (fun n i => ?_) (fun c e => ?_) found (fun n i => ⟨⟨⟨held_grows law me l m _ (here n i).1.1.1, (here n i).1.1.2⟩, (here n i).1.2⟩, (here n i).2⟩) ih
    obtain ⟨s, q, ns, ⟨c, near⟩, b, i⟩ := un n i
    · exact ⟨s, q, ns, ⟨good_up law (held_grows law me l m) (law.settled b c), near⟩, b, i⟩
    · have up : ∀ {t : Record}, At (held a me l) p t → At (held a me (l ++ m)) p t := fun x => ⟨⟨held_grows law me l m _ x.1.1, x.1.2⟩, x.2⟩
      obtain ⟨t, g, ds, need, most, sh, ht, lt, rest⟩ := cl c e
      exact ⟨t, g, ds, need, most, sh, up ht, listed_grows law me l m lt, rest.1, rest.2.1, rest.2.2.imp id fun ⟨pos, ws, nd, le, each⟩ =>
        ⟨pos, ws, nd, le, fun d hd => ⟨(each d hd).1, let ⟨s, hs, ls, rest⟩ := (each d hd).2; ⟨s, up hs, listed_grows law me l m ls, rest⟩⟩⟩⟩
theorem word_is (me : Owner) {l : List Event} (c : Calm l) {r : Record} (w : r.isWord) : Acc (asMeant K a o) ((asMeant K a o).run me l) r ↔ a.counts (held a me l) r := by
  unfold Acc; rw [verdict_is me c r]; unfold answer; rw [ite_eq_left w]
  by_cases y : (stage a (held a me l) r.part).says r
  · rw [ite_eq_left y]; exact ⟨fun _ => y.1, fun _ => rfl⟩
  · rw [ite_eq_right y]; refine ⟨fun z => ?_, fun z => absurd ⟨z, .inl rfl⟩ y⟩; split at z
    · cases z
    · split at z <;> cases z
theorem lines_KNOW_7 (law : a.Lawful) : KNOW_7 a (asMeant K a o) := by
  intro me l r c he f more d
  rcases (final_is me c r).mp f with ⟨act, f⟩ | ⟨w, up⟩
  · have ⟨made, li⟩ : r.WellMade ∧ Listed (stage a (held a me l) r.part) r := by cases f; exact ⟨‹_›, ‹_›⟩
    have g := lines_FORGET_25 (K := K) (a := a) (o := o) law me l r made c he
    have now_ := g.1 li [] (fun _ i => nomatch i); rw [List.append_nil] at now_
    exact ⟨now_, g.1 li more d, (final_is me (calm_append c d) r).mpr (.inl ⟨act, firm_grows law me l more f⟩)⟩
  · -- What is in force whatever comes is so for good.
    have go : ∀ later, a.counts (held a me (l ++ more) ++ later) r := fun later => good_up law (fun f i => List.mem_append_left _ (held_grows law me l more f i)) up
    have y := up []; rw [List.append_nil] at y
    have z := go []; rw [List.append_nil] at z
    exact ⟨(word_is me c w).mpr y, (word_is me (calm_append c d) w).mpr z, (final_is me (calm_append c d) r).mpr (.inr ⟨w, go⟩)⟩
theorem lines_EDIT_1 (law : a.Lawful) : EDIT_1 (asMeant K a o) := by
  intro me l m m' c im k k' names facts
  have c' : Quiet (l ++ [.comes m']) := quiet_append c fun e i => by cases List.mem_singleton.mp i; trivial
  rw [ran, ran]
  refine alike law _ _ (Same.like fun f => ?_)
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
theorem lines_MERGE_6 (law : a.Lawful) : MERGE_6 (asMeant K a o) := by
  intro me l who c
  let g : Event → Event := fun | .comes m => .comes { m with label := (who m).1, by_ := (who m).2 } | e => e
  have c' : Quiet (l.map g) := fun e i => by obtain ⟨x, ix, rfl⟩ := List.mem_map.mp i; have := c x ix; cases x <;> first | trivial | exact this.elim
  rw [ran, ran]
  refine alike law _ _ (Same.like fun f => ?_)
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
theorem lines_RIGHTS_5 : RIGHTS_5 a (asMeant K a o) := by
  intro me l h s c
  refine ⟨fun w p x => ?_, fun r he wd => ?_⟩
  · show ((asMeant K a o).may ((asMeant K a o).run me l) w p x = true ↔ _) ∧ ((asMeant K a o).open_ ((asMeant K a o).run me l) w p x = true ↔ _); rw [ran]
    show (isSo (a.now (held a me (remembers l)) w p x) = true ↔ _) ∧ (isSo (a.open_ (held a me (remembers l)) w p x) = true ↔ _); rw [held_calm me c]; exact ⟨so_iff, so_iff⟩
  · exact word_is me c wd
theorem lines_RIGHTS_14 (law : a.Lawful) : RIGHTS_14 (asMeant K a o) := by
  intro me l _; rw [ran]; obtain ⟨w, h⟩ := law.somebody (held a me (remembers l)); exact ⟨w, so_iff.mpr h⟩
theorem lines_EVOLVE_12 : EVOLVE_12 a (asMeant K a o) := by
  intro me l r h S s c he act
  rw [show (asMeant K a o).verdict s r = answer S r from verdict_is me c r]
  refine ⟨fun cl nl nb => ?_, fun e => ?_⟩
  · have cl : S.clouded r := cl
    have ng : ¬ Good S r := fun g => by cases g with | settled _ _ l => exact nl l | fit _ _ _ sky => exact sky cl
    rw [answer_waits act nb ng]; unfold whyWaits; rw [ite_eq_left cl]
  · by_cases b : Bad S r
    · rw [answer_bad act b] at e; cases e
    by_cases g : Good S r
    · rcases answer_good g ⟨he, rfl⟩ with ⟨x, _⟩ | ⟨_, ⟨x, _⟩ | ⟨x, _⟩⟩ <;> rw [x] at e <;> cases e
    rw [answer_waits act b g] at e
    have e := Verdict.waiting.inj e
    rcases wait_reason b g with ⟨_, cl⟩ | ⟨x, _⟩ | ⟨x, _⟩ | ⟨x, _⟩ | ⟨x, _⟩
    · exact cl
    all_goals rw [x] at e; cases e

/-! ## Counting -/

theorem last_of (l : List Record) (ne : l ≠ []) (own : ∀ x ∈ l, ∀ y ∈ l, x.name = y.name → x = y) :
    ∃ r ∈ l, ∀ x ∈ l, x ≠ r → x.count < r.count ∨ x.count = r.count ∧ Nat.lt x.name r.name := by
  induction l with
  | nil => exact absurd rfl ne
  | cons b l ih =>
    by_cases e : l = []
    · subst e; exact ⟨b, .head _, fun x m n => absurd (List.mem_singleton.mp m) n⟩
    obtain ⟨r, m, top⟩ := ih e fun x hx y hy => own x (.tail _ hx) y (.tail _ hy)
    by_cases c : b.count < r.count ∨ b.count = r.count ∧ Nat.lt b.name r.name
    · exact ⟨r, .tail _ m, fun x hx n => (List.mem_cons.mp hx).elim (fun e => e ▸ c) fun hx => top x hx n⟩
    · refine ⟨b, .head _, fun x hx n => ?_⟩
      have hx := (List.mem_cons.mp hx).resolve_left n
      by_cases xr : x = r
      · subst xr
        have : ¬ @Eq Nat x.name b.name := fun h => n (own x (.tail _ m) b (.head _) h)
        simp only [Nat.lt_eq] at c ⊢; omega
      · have := top x hx xr; simp only [Nat.lt_eq] at c this ⊢; omega
theorem lines_COST_5 : COST_5 a (asMeant K a o) := by
  intro me l w p h s S c one
  refine ⟨fun rs nd all => Classical.byContradiction fun big => ?_, fun r he hw lt low dist => ?_⟩
  · have ne : rs ≠ [] := by rintro rfl; exact big (Nat.zero_le _)
    obtain ⟨r, m, top⟩ := last_of rs ne fun x hx y hy e => one x y (all x hx).1.1 (all y hy).1.1 e
    have ⟨hr, rw_, act, _, nl, nr⟩ := all r m
    have bad : Bad S r := by
      refine .ground r .bound nl (.inr ⟨(rs.erase r).take (S.most r.who), ?_, ?_, ?_⟩)
      · exact (nd.erase r).sublist (List.take_sublist _ _)
      · rw [List.length_take, List.length_erase_of_mem m, rw_]; show min (a.most h w p) _ = a.most h w p; omega
      · intro x hx
        have mx := (List.Nodup.mem_erase_iff nd).mp (List.mem_of_mem_take hx)
        have ⟨x1, x3, x4, x5, _⟩ := all x mx.2
        exact ⟨x1, x4, x3.trans rw_.symm, x5, top x mx.2 mx.1⟩
    refine nr ?_; unfold Ref; rw [show (asMeant K a o).verdict s r = answer S r from (verdict_is me c r).trans (by rw [hr.2])]; exact bad_ref act bad
  · suffices no : ¬ Over S r from ⟨no, fun e => by
        have e := (show (asMeant K a o).verdict s r = answer S r from (verdict_is me c r).trans (by rw [he.2])).symm.trans e
        by_cases w : r.isWord
        · unfold answer at e; rw [ite_eq_left w] at e; repeat' split at e
          all_goals cases e
        · exact no (answer_ground he w e).2⟩
    rintro (c | ⟨rs, nd, len, all⟩)
    · rw [hw] at c; exact absurd lt (Nat.not_lt.mpr c)
    · rw [hw] at len
      have nd' : (rs.map (·.count)).Nodup := by
        refine List.pairwise_map.mpr (nd.imp_of_mem fun {x y} hx hy ne e => ne (dist x y (all x hx) (all y hy) e))
      have sub : (rs.map (·.count)) ⊆ List.range r.count := fun n m => by
        obtain ⟨x, hx, rfl⟩ := List.mem_map.mp m; exact List.mem_range.mpr (low x (all x hx))
      have := nd'.length_le_of_subset sub
      simp only [List.length_map, List.length_range] at this
      have : S.most w = a.most h w p := rfl
      omega
theorem lines_COST_8 : COST_8 a (asMeant K a o) := by
  intro me l r h S c he act ac nl all has
  have g := (answer_yes act ((verdict_is me c r).symm.trans ac)).1
  cases g with
  | settled _ _ l => exact absurd l nl
  | fit _ _ _ _ _ level => exact in_reach level all has

/-! ## Messages -/

theorem lines_SECRET_40 : SECRET_40 a (asMeant K a o) := by
  intro me l m ks h s c
  have e : (asMeant K a o).opens s m = isSo (Opens a ks h m) := by
    show (asMeant K a o).opens ((asMeant K a o).run me l) m = _; rw [ran]
    show isSo (Opens a (me.key :: typedKeys (remembers l)) (held a me (remembers l)) m) = _; rw [held_calm me c, (mail_quiet c.quiet).2]
  rw [e]
  refine ⟨so_iff, fun i no key => ⟨awaited a h m, ?_, ?_, fun n i => ?_⟩⟩
  · show _ ∈ (asMeant K a o).shut ((asMeant K a o).run me l); rw [ran]
    show _ ∈ ((mail (remembers l)).filter fun m => isSo (StillShut a (me.key :: typedKeys (remembers l)) (held a me (remembers l)) m)).map fun m => (m.by_, awaited a (held a me (remembers l)) m)
    rw [held_calm me c, (mail_quiet c.quiet).1, (mail_quiet c.quiet).2]
    exact List.mem_map.mpr ⟨m, List.mem_filter.mpr ⟨List.mem_filterMap.mpr ⟨_, i, rfl⟩, so_iff.mpr ⟨no, key⟩⟩, rfl⟩
  · classical
    intro none_
    refine no ⟨key, fun n mn => Classical.byContradiction fun q => ?_⟩
    have ⟨q1, q2⟩ := not_or.mp q; have ⟨_, q3⟩ := not_or.mp q2; have ⟨q3, _⟩ := not_or.mp q3
    have : n ∈ awaited a h m := List.mem_filter.mpr ⟨mn, decide_eq_true ⟨fun r hr e => q1 ⟨r, hr, e⟩, q3⟩⟩
    rw [none_] at this; cases this
  · classical
    have := List.mem_filter.mp i; exact ⟨this.1, (of_decide_eq_true this.2).1⟩
theorem lines_GO_14 : GO_14 a (asMeant K a o) := by
  classical
  intro me l d ns ks h c i; rw [ran] at i
  have i : (d, ns) ∈ ((mail (remembers l)).filter fun m => isSo (StillShut a (me.key :: typedKeys (remembers l)) (held a me (remembers l)) m)).map fun m => (m.by_, awaited a (held a me (remembers l)) m) := i
  rw [held_calm me c, (mail_quiet c.quiet).1, (mail_quiet c.quiet).2] at i
  obtain ⟨m, im, e⟩ := List.mem_map.mp i; cases e
  obtain ⟨im, sh⟩ := List.mem_filter.mp im; have ⟨no, key⟩ := so_iff.mp sh
  obtain ⟨x, ix, e⟩ := List.mem_filterMap.mp im
  refine ⟨m, by cases x <;> cases e; exact ix, rfl, no, key, fun n mn => ?_⟩
  have := List.mem_filter.mp mn; have t := of_decide_eq_true this.2; exact ⟨this.1, t.1, t.2⟩
theorem lines_SECRET_26 : SECRET_26 a (asMeant K a o) := by
  intro me l p d w h c; rw [ran]; show isSo (a.sealsTo (held a me (remembers l)) me.who w p ∧ a.acts (held a me (remembers l)) w d) = true ↔ _
  rw [held_calm me c]; exact so_iff
theorem lines_RIGHTS_2 (law : a.Lawful) : RIGHTS_2 a (asMeant K a o) := by
  intro me l G h s c nf cl
  have ⟨now, may⟩ := law.given nf cl
  have r5 := lines_RIGHTS_5 (K := K) (a := a) (o := o) me l c
  refine ⟨fun w p gw => ⟨fun x any => Bool.eq_false_iff.mpr fun y => now w p x gw any ((r5.1 w p x).1.mp y), fun any d => Bool.eq_false_iff.mpr fun y => ?_⟩, fun r he gr => ⟨fun act ac => ?_, fun v b t any ac => ?_⟩⟩
  · exact now w p .read gw (fun _ => any) (law.readers.1 ((lines_SECRET_26 me l p d w c).mp y).1)
  · have good := (answer_yes act ((verdict_is me c r).symm.trans ac)).1
    cases good with
    | settled _ _ li => exact li
    | fit _ _ clr => exact absurd (clr.1 .add trivial).2 (may r .add gr nofun)
  · obtain ⟨x, e⟩ := Option.ne_none_iff_exists'.mp t
    exact may r x gr (fun q => any (q ▸ e)) (law.entitled ((r5.2 r he ⟨v, b⟩).mp ac) b e)
theorem lines_CHEAT_1 : CHEAT_1 a (asMeant K a o) := by
  intro me l n m h c; rw [ran]
  show isSo (∃ r t, Here (held a me (remembers l)) r ∧ Here (held a me (remembers l)) t ∧ _) = true ↔ _; rw [held_calm me c]; exact so_iff
theorem lines_KNOW_19 : KNOW_19 a (asMeant K a o) := by
  intro me l p i w h c _; rw [show h = held a me (remembers l) from (held_calm me c).symm, ran]; exact so_iff
theorem lines_JOIN_13 (law : a.Lawful) : JOIN_13 a (asMeant K a o) := by
  refine ⟨fun me l _ => by rw [ran]; exact ⟨.head _, fun k m => .inl (List.mem_singleton.mp m)⟩, ?_⟩
  intro me you l c who k mk
  rw [ran] at mk ⊢
  have mk : k = me.key := List.mem_singleton.mp mk
  subst mk; rw [ran]
  refine alike law _ _ (Same.like fun f => ?_) who
  show f ∈ held a you (remembers [.key me.key, .comes ⟨0, 0, [me.key], [], held a me (remembers l)⟩]) ↔ f ∈ held a me (remembers l)
  show f ∈ evidence a [you.key, me.key] [⟨0, 0, [me.key], [], held a me (remembers l)⟩] ↔ _
  rw [mem_evidence]; simp only [List.mem_singleton, exists_eq_left]
  exact ⟨And.right, fun i => ⟨⟨0, ⟨me.key, by simp⟩, fun n m => nomatch m⟩, i⟩⟩
theorem lines_EDIT_17 (law : a.Lawful) : EDIT_17 a (asMeant K a o) := by
  constructor
  · intro me h k f no; unfold Library.on; rw [ran, ran]
    refine alike law _ _ fun x u => ?_
    show x ∈ held a me (remembers [Library.bundle me _]) ↔ x ∈ held a me (remembers [Library.bundle me _])
    rw [held_on me _ x, held_on me _ x]; simp only [List.mem_append, List.mem_cons]
    refine or_congr .rfl (or_iff_right fun e => ?_)
    subst e; cases x <;> first | exact no u | exact no | exact u
  · intro me h p d c; unfold Library.on; rw [ran]
    have s := held_on (a := a) me h
    refine (lives_eq (h := held a me (remembers [Library.bundle me h])) p d c).trans ?_
    simp only [s _]
    exact and_congr .rfl (exists_congr fun w => and_congr (law.device (s.agree everywhere) w d) (((law.near (s.agree p)).2.2 w).2 .add))
end Ecrdt.One
