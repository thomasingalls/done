import Breaks17
/-! Bad libraries for the rest of the rest of the first layer: gaps, faults of one's own and of others, late news, contradictions, splits, and reading. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-! ## What is needed for them -/

/-- An act that names nothing of `x`, needs nothing, claims nothing and takes its number from nothing has nothing to do with `x`. -/
theorem apart_if {S : Stage} {r x : Record} (needs : r.needs = []) (above : r.above = none) (claims : r.claims = none) (n : ¬ r.near x.name) (nb : ∀ e ∈ x.effects, ∀ b s, e.does ≠ .bring b s) : Apart S r x := by
  have un : ∀ {y}, Under S r y → y = r := fun u => by induction u with | self => rfl | more _ _ _ _ m ih => rw [ih, needs] at m; cases m
  have cl : ∀ {y}, Climbs S r y → y = r := fun u => by induction u with | self => rfl | up _ _ _ _ m ih => rw [ih, above] at m; cases m
  exact { taken := fun y c _ _ u e => by rw [un u, claims] at e; cases e
          terms := fun y c _ _ _ _ _ u e => by rw [un u, claims] at e; cases e
          unnamed := fun y u => ⟨by rw [un u]; exact n, fun k e b s g d => (nb e (List.mem_of_getElem? g) b s d).elim⟩
          climbs := fun y z u c e => by rw [un u] at c; rw [cl c, above] at e; cases e }
/-- No word that says nothing about rights, and nothing about how things stand, concerns a typed letter. -/
theorem typed_unmoved (law : a.Lawful) (b : Begins a) {g : List Fact} (st : Still g) {s : Record} {w : Word} (bd : s.body = .says w) (of : w.ofRights = false) (name : s.name ≠ 1)
    (dull : ∀ t v S, Here (.record s :: g) t → t.body = .says v → ¬ Regards S typed t v) (dull' : ∀ t v S, Here g t → t.body = .says v → ¬ Regards S typed t v) (plain : ∀ s, Here g s → ¬ s.isWord → s.under = []) (fine : ∀ q x ns, .newer q x ns ∉ g) : ¬ Concerns a g typed s := fun c => by
  have mu : ∀ r x, r.under = [] → ¬ a.say g s r x := b.mute st bd of
  cases c with
  | named y u n => rw [typed_under u] at n; exact n.elim name fun n => nomatch n
  | climbs y z u c n => rw [typed_under u] at c; rw [typed_climbs c] at n; cases n
  | right y x u _ s => rw [typed_under u] at s; exact mu typed x rfl s
  | room y z u is act who s => exact mu z .add (plain z is.1 act) s
  | most y _ ne => exact ne (b.much st bd of _ _)
  | stands y t v u _ bt ab ne =>
    rw [typed_under u] at ab
    exact ne ⟨fun c => (dull t v _ (law.here c).1 bt ab).elim, fun c => (dull' t v _ (law.here c).1 bt ab).elim⟩
  | terms y c _ _ _ _ _ u e => rw [typed_under u] at e; cases e
  | newer y q x ns _ i => exact fine q x ns i
theorem under_none {S : Stage} {r y : Record} (needs : r.needs = []) (u : Under S r y) : y = r := by induction u with | self => rfl | more _ _ _ _ m ih => rw [ih, needs] at m; cases m
/-- What a typed letter takes is the right to add something, and no more. -/
theorem typed_takes {S : Stage} {x : Right} (t : Takes S typed x) : x = .add := by
  cases x with
  | add => rfl
  | change =>
    obtain ⟨e, m, _, t⟩ := t; cases List.mem_singleton.mp m
    rcases t with ⟨i, mi, _⟩ | ⟨s, d, _⟩ | ⟨s, k, d, sl, _⟩
    · cases mi
    · cases d
    · cases d; cases sl
  | erase => obtain ⟨e, m, d, _⟩ := t; cases List.mem_singleton.mp m; cases d
  | «recall» => obtain ⟨e, m, c, i, d, _⟩ := t; cases List.mem_singleton.mp m; cases d
  | _ => exact t.elim
/-- Another letter of the same person, who had written so many before. -/
def with_more (n : Name) (k : Nat) : Record := { name := n, who := 0, count := k, body := .does [{ does := .make 0 {} [5] }] }
theorem more_acts {n k} : ¬ (with_more n k).isWord := fun ⟨_, e⟩ => nomatch e

/-! ## A gap holds up everything after it

    Bob's phone lost one record on the way. **Everything that he wrote since waits for it**, on every other device and for good, because nobody has it any more. -/

def Gap (h : List Fact) (p : Part) (r : Record) : Prop := ∃ n, n < r.count ∧ ∀ s, At h p s → s.who = r.who → s.count ≠ n
noncomputable abbrev gapsBlock (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (Held a Gap) (.waiting .missing) a)
theorem Gap.at_ (law : a.Lawful) {p : Part} {h k : List Fact} (g : Agree p h k) : Gap h p = Gap k p := funext fun r => by unfold Gap; rw [at_same law g]
theorem gapsBlock_keeps (law : a.Lawful) (order : o.Lawful) : let L := gapsBlock K a o; Shows K a o L ∧ Steady K a o L ∧ ByPart a L ∧ Careful a L ∧ EVOLVE_12 a L := Held.keeps law order (Gap.at_ law) ⟨nofun, nofun, nofun⟩ nofun
theorem Held.evidence {other : List Fact → Part → Record → Prop} {v : Verdict} (law : a.Lawful) (at_ : ∀ {p h k}, Agree p h k → other h p = other k p) : ByEvidence (saying (Held a other) v a) :=
  (saying_local law fun {p h k} g => funext fun r => by unfold Held; rw [stage_eq law g, congrFun (right_local law g) r, at_ g]).evidence
theorem gapsBlock_breaks_GO_3 (law : a.Lawful) (b : Begins a) : ¬ GO_3 a (gapsBlock K a o) := fun line => by
  have so1 : soloActs [.record (with_more 2 1)] 1 = true := by decide
  have so2 : soloActs [.record typed, .record (with_more 2 1)] 1 = true := by decide
  have ev := Held.evidence (v := .waiting .missing) law (Gap.at_ law)
  have ok1 := al_right (a := a) so1 law b (r := with_more 2 1) (by decide)
  have ok2 := al_right (a := a) so2 law b (r := with_more 2 1) (by decide)
  have lost : Acc (gapsBlock K a o) ((gapsBlock K a o).on mine ([typed].map .record ++ [.record (with_more 2 1)])) (with_more 2 1) := by
    unfold Acc; rw [show (gapsBlock K a o).verdict ((gapsBlock K a o).on mine ([typed].map .record ++ [.record (with_more 2 1)])) (with_more 2 1) = _ from got_verdict [.record typed, .record (with_more 2 1)] ev (with_more 2 1), saying_no fun w => ?_]
    · exact ok2
    · obtain ⟨n, lt, no⟩ := w.2.2.2; have : n = 0 := Nat.lt_one_iff.mp lt; subst this; exact no typed ⟨⟨.head _, rfl⟩, rfl⟩ rfl rfl
  have := line mine [.record (with_more 2 1)] (with_more 2 1) [typed] (am_ground (al_ so2).1) (am_one (al_ so2).1) ⟨.head _, rfl⟩ more_acts (fun y u => by rw [under_none rfl u]; rfl)
    ⟨⟨(fun w => (typed_made.acts w).elim), fun _ => ⟨b.dumb (am_still (al_ so1).1) typed_made.acts, apart_if rfl rfl rfl (by decide) fun e m b s d => by cases List.mem_singleton.mp m; cases d⟩⟩, trivial⟩ lost
  unfold Acc at this
  rw [show (gapsBlock K a o).verdict ((gapsBlock K a o).on mine [.record (with_more 2 1)]) (with_more 2 1) = _ from got_verdict _ ev (with_more 2 1),
    saying_yes ⟨more_acts, fun ⟨_, _, _, c, _⟩ => al_silent so1 law c, ok1, 0, by decide, fun s hs _ => by have := hs.1.1; simp at this; subst this; decide⟩] at this
  cases this

/-! ## Once somebody makes a mistake, nothing of theirs is taken

    One record of Alice's is refused, by a fault in her application. **From then on everything of hers is refused**, although she still has the right, and she would have to begin again as somebody else. -/

def Grudge (a : Deciding) (h : List Fact) (p : Part) (r : Record) : Prop := ∃ x, At h p x ∧ x.who = r.who ∧ x.name ≠ r.name ∧ ¬ x.isWord ∧ Bad (stage a h p) x
noncomputable abbrev grudge (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (Held a (Grudge a)) (.refused .rests) a)
theorem Grudge.at_ (law : a.Lawful) {p : Part} {h k : List Fact} (g : Agree p h k) : Grudge a h p = Grudge a k p := funext fun r => by unfold Grudge; rw [at_same law g, stage_eq law g]
theorem grudge_keeps (law : a.Lawful) (order : o.Lawful) : let L := grudge K a o; Shows K a o L ∧ Steady K a o L ∧ ByPart a L ∧ Careful a L ∧ EVOLVE_12 a L := Held.keeps law order (Grudge.at_ law) ⟨nofun, nofun, nofun⟩ nofun
/-- It says that it comes after six others, and names none of them. -/
def slip : Record := { with_more 3 1 with line := 7 }
theorem slip_acts : ¬ slip.isWord := fun ⟨_, e⟩ => nomatch e
theorem slip_bad {S : Stage} (silent : ∀ s, ¬ S.says s) : Bad S slip := .ground _ .untrue (fun ⟨_, _, _, c, _⟩ => silent _ c) (.inr (.inl (.start _ rfl (by decide))))
theorem grudge_breaks_GO_4 (law : a.Lawful) (b : Begins a) : ¬ GO_4 a (grudge K a o) := fun line => by
  have so1 : soloActs [.record typed] 1 = true := by decide
  have ev := Held.evidence (v := .refused .rests) law (Grudge.at_ law)
  have ⟨st, silent, nn⟩ := two_acts law slip_acts typed_made.acts
  have gr : Grounded [.record slip, .record typed] := two_ground (fun _ m => nomatch m) fun _ m => nomatch m
  have own : OneName [.record slip, .record typed] := two_one (by decide)
  have big := b.room st (a := a) 0 1
  have ok2 := (typed_counts law b st (by decide) own gr (fun s x => by rcases two_here x with rfl | rfl <;> rfl) nn (fun s c => (silent c).elim) ⟨.tail _ (.head _), rfl⟩).2
  have ok1 := al_right (a := a) so1 law b (r := typed) (by decide)
  have bad : Bad (stage a [.record slip, .record typed] 1) slip := slip_bad fun s => silent
  have := line mine [.record typed] typed slip gr own ⟨.head _, rfl⟩ typed_made.acts rfl (by
      unfold Ref; rw [show (grudge K a o).verdict ((grudge K a o).on mine (.record slip :: [.record typed])) slip = _ from got_verdict _ ev slip, saying_no fun w => ?_]
      · exact bad_ref slip_acts bad
      · have e := w.2.2.1; have q : (right_ a [.record slip, .record typed] 1 slip).isRefused = true := bad_ref slip_acts bad; rw [show right_ a _ 1 slip = _ from e] at q; cases q)
    ⟨(fun w => (slip_acts w).elim), fun _ => ⟨b.dumb (am_still (al_ so1).1) slip_acts, typed_apart (by decide) fun e m b s d => by cases List.mem_singleton.mp m; cases d⟩⟩
    (fun _ y u => by rw [typed_under u]; exact ⟨fun ov => (room_of (r := typed) (Nat.lt_of_lt_of_le (by decide) big) (Nat.lt_of_lt_of_le (by decide) big) ov).elim, fun _ e => nomatch e⟩) (fun y u => by rw [typed_under u]; rfl) (by
      unfold Acc; rw [show (grudge K a o).verdict ((grudge K a o).on mine [.record typed]) typed = _ from got_verdict _ ev typed, saying_no fun w => ?_]
      · exact ok1
      · obtain ⟨c, hc, _, n, _⟩ := w.2.2.2; have := hc.1.1; simp at this; subst this; exact n rfl)
  unfold Acc at this
  rw [show (grudge K a o).verdict ((grudge K a o).on mine (.record slip :: [.record typed])) typed = _ from got_verdict _ ev typed,
    saying_yes ⟨typed_made.acts, fun ⟨_, _, _, c, _⟩ => silent c, ok2, slip, ⟨⟨.head _, rfl⟩, rfl⟩, rfl, by decide, slip_acts, bad⟩] at this
  cases this

/-! ## A line is refused because of the note that it stands in

    `outNote` of `Breaks3` once more. Alice's application gave her note a wrong number, so the note is refused. **Bob's line in it is refused as well**, although there is nothing wrong with it and he did not say that it needs
    the note. -/

theorem outNote_breaks_GO_5 (law : a.Lawful) (b : Begins a) : ¬ GO_5 a (outNote K a o) := fun line => by
  have act : ¬ inside.isWord := fun ⟨_, e⟩ => nomatch e
  have actn : ¬ falseNote.isWord := fun ⟨_, e⟩ => nomatch e
  have ⟨_, silent, nn⟩ := two_acts law actn act
  have nw : ∀ s, Here [.record falseNote, .record inside] s → ¬ s.isWord := fun s x => by rcases two_here x with rfl | rfl; exact actn; exact act
  have gr : Grounded [.record falseNote, .record inside] := two_ground (fun n m => nomatch m) fun n m => by cases List.mem_singleton.mp (show n ∈ [1] from m); exact (by decide : (1 : Nat) < 2)
  have own : OneName [.record falseNote, .record inside] := two_one (by decide)
  have hi : Here [.record falseNote, .record inside] inside := ⟨.tail _ (.head _), rfl⟩
  have g := inside_good law b nw nn (by decide) own (n := falseNote) ⟨⟨.head _, rfl⟩, rfl⟩ rfl rfl
  have ok := good_right gr (fun s x => by rcases two_here x with rfl | rfl <;> rfl) (r := inside) hi g
  have nl : ¬ Listed (stage a [.record falseNote, .record inside] 1) inside := fun ⟨_, _, _, c, _⟩ => silent c
  obtain ⟨y, u, w⟩ := line.2 mine (got [.record falseNote, .record inside]) inside (got_calm _) (got_ground _ gr) ((got_here _).mpr hi) act (by
    unfold Ref; rw [got_verdict _ (OutNote.local_ law).evidence, saying_yes ⟨act, nl, ok, ⟨1, 0⟩, falseNote, ⟨_, .head _, _, rfl, rfl⟩, ⟨⟨.head _, rfl⟩, rfl⟩, rfl, by decide, badNote_bad law nw⟩]; rfl)
  rw [got_stage law] at u w; rw [under_none rfl u] at w
  rcases w with w | ⟨n, x, w⟩ | w
  · exact w g.made
  · exact not_both (.ground _ x n w) g
  · exact w rfl

/-! ## Whoever had not heard the news came too late

    Somebody says something, about anything. **What Bob typed at the same time is refused**, "too late", because he could not know of it. -/

def News (h : List Fact) (p : Part) (r : Record) : Prop := ∃ s, Here h s ∧ Near p s.part ∧ s.isWord ∧ s.name ∉ r.heard
theorem News.at_ {p : Part} {h k : List Fact} (g : Agree p h k) : News h p = News k p := funext fun _ => propext (exists_congr fun _ => ⟨fun ⟨x, n, y⟩ => ⟨(g.here n).mp x, n, y⟩, fun ⟨x, n, y⟩ => ⟨(g.here n).mpr x, n, y⟩⟩)
noncomputable abbrev tooLate (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (Held a News) (.refused (.ground .late)) a)
theorem tooLate_keeps (law : a.Lawful) (order : o.Lawful) : let L := tooLate K a o; Shows K a o L ∧ Steady K a o L ∧ ByPart a L ∧ Careful a L ∧ EVOLVE_12 a L := Held.keeps law order News.at_ ⟨nofun, nofun, nofun⟩ nofun
/-- A letter, and that somebody knows of some removal. -/
def told : List Fact := [.record Unheard.news, .record typed]
theorem told_here {s : Record} (x : Here told s) : s = Unheard.news ∨ s = typed := two_here x
theorem told_still : Still told := fun s w x e => by rcases told_here x with rfl | rfl <;> cases e; rfl
theorem told_ground : Grounded told := two_ground (fun _ m => nomatch m) fun _ m => nomatch m
theorem told_one : OneName told := two_one (by decide)
theorem told_good (law : a.Lawful) (b : Begins a) : Good (stage a told 1) typed ∧ right_ a told 1 typed = .accepted := by
  refine typed_counts law b told_still (by decide) told_one told_ground (fun s x => by rcases told_here x with rfl | rfl <;> rfl) (fun q x ns i => by simp [told] at i) (fun s c => ?_) ⟨.tail _ (.head _), rfl⟩
  rcases told_here (law.here c.1).1 with rfl | rfl <;> exact ⟨(fun _ _ e => nomatch e), fun _ _ _ e => nomatch e⟩
theorem told_unlisted (law : a.Lawful) {r : Record} : ¬ Listed (stage a told 1) r := fun ⟨_, _, _, c, bd, _⟩ => by rcases told_here (law.here c.1).1 with rfl | rfl <;> cases bd
theorem told_news : News told 1 typed := ⟨Unheard.news, ⟨.head _, rfl⟩, .inl rfl, ⟨_, rfl⟩, by decide⟩
theorem tooLate_breaks_GO_6 (law : a.Lawful) (b : Begins a) : ¬ GO_6 a (tooLate K a o) := fun line => by
  have so1 : soloActs [.record typed] 1 = true := by decide
  have ev := Held.evidence (v := .refused (.ground .late)) law (News.at_)
  have ⟨g, ok⟩ := told_good law b
  have clear : ∀ x, ¬ Against (stage a told 1) typed x := fun x w => not_both (.ground _ x (told_unlisted law) w) g
  rcases line mine [.record typed] typed Unheard.news told_ground told_one ⟨.head _, rfl⟩ typed_made.acts (fun y u => by rw [typed_under u]; exact ⟨rfl, rfl⟩) (typed_apart (by decide) fun e m => nomatch m)
    (fun y u => .inr ⟨_, rfl⟩) (fun w => (w ⟨_, rfl⟩).elim) (by
      unfold Ref; rw [show (tooLate K a o).verdict ((tooLate K a o).on mine (.record Unheard.news :: [.record typed])) typed = _ from got_verdict told ev typed, saying_yes ⟨typed_made.acts, told_unlisted law, ok, told_news⟩]; rfl) with h | ⟨_, y, u, h⟩
  · unfold Ref at h; rw [show (tooLate K a o).verdict ((tooLate K a o).on mine [.record typed]) typed = _ from got_verdict _ ev typed, saying_no fun w => ?_] at h
    · rw [show right_ a [.record typed] typed.part typed = _ from al_right (a := a) so1 law b (r := typed) (by decide)] at h; cases h
    · obtain ⟨s, x, _, w, _⟩ := w.2.2.2; exact ((al_ so1).2.1 s x).1 w
  · rw [typed_under u] at h
    rcases h with ⟨c, t, ou, _⟩ | ⟨h, _⟩ | ⟨h, _⟩ | ⟨h, _⟩
    · refine clear .right ⟨c, ?_, ou⟩
      rw [typed_takes t]; trivial
    · exact clear _ h
    · exact clear .late h
    · exact clear .bound h

/-! ## After a split, work from the other side waits

    `waitsForNews` of `Breaks2` once more. Two groups wrote apart for a week. **When they meet, all that either of them wrote waits**, because neither had heard what the other said. -/

theorem waitsForNews_breaks_CHEAT_5 (law : a.Lawful) (b : Begins a) : ¬ CHEAT_5 a (waitsForNews K a o) := fun line => by
  have so1 : soloActs [.record typed] 1 = true := by decide
  have ev := (Unheard.local_ law).evidence
  have ⟨g, ok⟩ := told_good law b
  have clear : ∀ x, ¬ Against (stage a told 1) typed x := fun x w => not_both (.ground _ x (told_unlisted law) w) g
  rcases line mine [.record typed] told typed (fun f m => .tail _ m) told_ground told_one ⟨.head _, rfl⟩ typed_made.acts (fun y u => by rw [typed_under u]; rfl)
    (fun x g m act sub => b.dumb (fun s w y e => told_still s w ⟨sub _ y.1, y.2⟩ e) act) (fun q x l i => by simp [told] at i) (by
      unfold Acc; rw [show (waitsForNews K a o).verdict ((waitsForNews K a o).on mine [.record typed]) typed = _ from got_verdict _ ev typed, saying_no fun w => ?_]
      · exact al_right (a := a) so1 law b (r := typed) (by decide)
      · obtain ⟨s, x, _, w, _⟩ := w.2.2.2; exact ((al_ so1).2.1 s x).1 w) (by
      unfold Acc; rw [show (waitsForNews K a o).verdict ((waitsForNews K a o).on mine told) typed = _ from got_verdict _ ev typed, saying_yes ⟨typed_made.acts, told_unlisted law, ok, told_news⟩]; exact nofun) with ⟨s, g, m, no, _, _, sub, c⟩ | ⟨y, u, h⟩
  · have e : s = Unheard.news := by simp [told] at m; exact m.resolve_right fun e => no (by rw [e]; exact .head _)
    subst e
    exact Unheard.apart law b (fun s w y e => told_still s w ⟨sub _ y.1, y.2⟩ e) (fun s y => (told_here ⟨sub _ y.1, y.2⟩).symm) (fun q x ns i => by have := sub _ i; simp [told] at this) c
  · rw [typed_under u] at h
    rcases h with h | h | ⟨c, t, n⟩ | ⟨c, e, _⟩
    · exact clear .bound h
    · exact clear .untrue h
    · rw [typed_takes t] at n; exact n trivial
    · cases e

/-! ## As soon as somebody contradicts themselves, nothing goes on

    Mallory says of one role twice what it may do, and not the same. **All work there waits**, also what has to do with neither. So one person can stop everybody with two words. -/

def Clash (h : List Fact) (p : Part) (_ : Record) : Prop := ∃ c d v w, Here h c ∧ Here h d ∧ Near p c.part ∧ Near p d.part ∧ c.who = d.who ∧ c.name ∉ d.heard ∧ d.name ∉ c.heard ∧ c.body = .says v ∧ d.body = .says w ∧ v.against w = true
theorem Clash.at_ {p : Part} {h k : List Fact} (g : Agree p h k) : Clash h p = Clash k p := funext fun _ => propext (exists_congr fun _ => exists_congr fun _ => exists_congr fun _ => exists_congr fun _ =>
  ⟨fun ⟨x, y, n, m, z⟩ => ⟨(g.here n).mp x, (g.here m).mp y, n, m, z⟩, fun ⟨x, y, n, m, z⟩ => ⟨(g.here n).mpr x, (g.here m).mpr y, n, m, z⟩⟩)
noncomputable abbrev clashStops (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (Held a Clash) (.waiting .rests) a)
theorem clashStops_keeps (law : a.Lawful) (order : o.Lawful) : let L := clashStops K a o; Shows K a o L ∧ Steady K a o L ∧ ByPart a L ∧ Careful a L ∧ EVOLVE_12 a L := Held.keeps law order Clash.at_ ⟨nofun, nofun, nofun⟩ nofun
/-- What may be done with the role 1. -/
def role (n : Name) (k : Nat) : Record := { name := n, who := 0, body := .says (.declare 1 k none) }
def twoRoles : List Fact := [.record (role 2 1), .record (role 3 2), .record typed]
theorem twoRoles_here {s : Record} (x : Here twoRoles s) : s = role 2 1 ∨ s = role 3 2 ∨ s = typed := by have := x.1; simpa [twoRoles] using this
theorem role_dull {S : Stage} {t : Record} {v : Word} (is : t = role 2 1 ∨ t = role 3 2 ∨ t = typed) (bd : t.body = .says v) : ¬ Regards S typed t v := by rcases is with rfl | rfl | rfl <;> cases bd <;> exact id
theorem clashStops_breaks_CHEAT_3 (law : a.Lawful) (b : Begins a) : ¬ CHEAT_3 a (clashStops K a o) := fun line => by
  have so1 : soloActs [.record typed] 1 = true := by decide
  have ev := Held.evidence (v := .waiting .rests) law (Clash.at_)
  have st : Still twoRoles := fun s w x e => by rcases twoRoles_here x with rfl | rfl | rfl <;> cases e <;> rfl
  have gr : Grounded twoRoles := ⟨id, fun r x n m => by rcases twoRoles_here x with rfl | rfl | rfl <;> cases m⟩
  have own : OneName twoRoles := fun x y hx hy e => by rcases twoRoles_here hx with rfl | rfl | rfl <;> rcases twoRoles_here hy with rfl | rfl | rfl <;> first | rfl | exact nomatch e
  have st2 : Still [.record (role 3 2), .record typed] := fun s w x => st s w ⟨.tail _ x.1, x.2⟩
  have ⟨g, ok⟩ := typed_counts law b st (by decide) own gr (fun s x => by rcases twoRoles_here x with rfl | rfl | rfl <;> rfl) (fun q x ns i => by simp [twoRoles] at i)
    (fun s c => by rcases twoRoles_here (law.here c.1).1 with rfl | rfl | rfl <;> exact ⟨(fun _ _ e => nomatch e), fun _ _ _ e => nomatch e⟩) ⟨.tail _ (.tail _ (.head _)), rfl⟩
  have := ((line mine [.record typed] (role 2 1) (role 3 2) gr own ⟨rfl, rfl, (fun n => nomatch n), (fun n => nomatch n), _, _, rfl, rfl, .inl rfl⟩).1 typed ⟨.head _, rfl⟩ typed_made.acts
    (typed_unmoved law b (am_still (al_ so1).1) rfl rfl (by decide) (fun t v S x bd => role_dull (twoRoles_here ⟨.tail _ x.1, x.2⟩) bd) (fun t v S x bd => role_dull (twoRoles_here ⟨.tail _ (.tail _ x.1), x.2⟩) bd)
      (fun s x _ => by rcases twoRoles_here ⟨.tail _ (.tail _ x.1), x.2⟩ with rfl | rfl | rfl <;> rfl) fun q x ns i => by simp at i)
    (typed_unmoved law b st2 rfl rfl (by decide) (fun t v S x bd => role_dull (twoRoles_here x) bd) (fun t v S x bd => role_dull (twoRoles_here ⟨.tail _ x.1, x.2⟩) bd)
      (fun s x _ => by rcases twoRoles_here ⟨.tail _ x.1, x.2⟩ with rfl | rfl | rfl <;> rfl) fun q x ns i => by simp at i) fun y u => by rw [typed_under u]; rfl).1.mpr
  unfold Acc at this
  rw [show (clashStops K a o).verdict ((clashStops K a o).on mine [.record typed]) typed = _ from got_verdict _ ev typed,
    show (clashStops K a o).verdict ((clashStops K a o).on mine (.record (role 2 1) :: .record (role 3 2) :: [.record typed])) typed = _ from got_verdict twoRoles ev typed, saying_no fun w => ?_,
    saying_yes ⟨typed_made.acts, fun ⟨_, _, _, c, bd, _⟩ => (by rcases twoRoles_here (law.here c.1).1 with rfl | rfl | rfl <;> cases bd), ok, role 2 1, role 3 2, _, _, ⟨.head _, rfl⟩, ⟨.tail _ (.head _), rfl⟩, .inl rfl, .inl rfl, rfl, (fun n => nomatch n), (fun n => nomatch n), rfl, rfl, rfl⟩] at this
  · cases this (al_right (a := a) so1 law b (r := typed) (by decide))
  · obtain ⟨c, _, _, _, x, _, _, _, _, _, _, bd, _⟩ := w.2.2.2; exact ((al_ so1).2.1 c x).1 ⟨_, bd⟩

/-! ## Whoever holds the document can write in it

    The library checks that a record is well made and signed, and leaves it to the screens who gets a cursor. **Dave was let in to read, and his edits count.** -/

def Anyone (S : Stage) (r : Record) : Prop := ¬ r.isWord ∧ Good { S with may := fun _ _ => True, out := fun _ _ => False } r
noncomputable abbrev noRights (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (fun h p => Anyone (stage a h p)) .accepted a)
def by_5 : Record := { typed with who := 5 }
theorem noRights_breaks_RIGHTS_3 (law : a.Lawful) (b : Begins a) : ¬ RIGHTS_3 a (noRights K a o) := fun line => by
  have act : ¬ by_5.isWord := fun ⟨_, e⟩ => nomatch e
  have here : ∀ s, Here [.record by_5] s → s = by_5 := fun s x => by have := x.1; simpa using this
  have st : Still [.record by_5] := fun s w x e => by rw [here s x] at e; cases e
  have silent : ∀ {q s}, ¬ (stage a [.record by_5] q).says s := fun c => by have ⟨x, w⟩ := law.here c.1; rw [here _ x] at w; exact act w
  have big := b.room st (a := a) 5 1
  have g : Good { stage a [.record by_5] 1 with may := fun _ _ => True, out := fun _ _ => False } by_5 :=
    good_if ⟨rfl, act, (fun e m b s d => by cases List.mem_singleton.mp m; cases d), fun _ => ⟨rfl, rfl, rfl⟩⟩ rfl rfl rfl rfl (fun e m c i d => by cases List.mem_singleton.mp m; cases d) (fun _ => trivial) (fun _ => id)
      (fun ⟨_, _, _, i, _⟩ => by simp at i) (fun ⟨_, _, _, c, _⟩ => silent c) (fun _ ⟨_, _, _, ⟨_, s⟩, _⟩ => silent s.1.1) (room_in (S := { stage a [.record by_5] 1 with may := fun _ _ => True, out := fun _ _ => False }) (h := [.record by_5]) (fun _ t => t.1.1) (Nat.lt_of_lt_of_le (by decide) big) (Nat.lt_of_lt_of_le (by decide) big))
      (fun x y tx ty _ => (here x tx.1).trans (here y ty.1).symm) (.zero _ rfl rfl) (flat_of rfl rfl) (fun i m => nomatch m) fun i m => nomatch m
  have := (line.1 mine (got [.record by_5]) by_5 (got_calm _) ((got_here _).mpr ⟨.head _, rfl⟩) act (by
    unfold Acc; rw [got_verdict _ (saying_stage law Anyone .accepted).evidence]; exact saying_yes ⟨act, g⟩) fun ⟨_, _, _, c, _⟩ => silent (by rw [got_stage law] at c; exact c)).1
  exact b.others (got_still st) by_5 .add (by decide) this
theorem noRights_keeps (law : a.Lawful) (order : o.Lawful) : let L := noRights K a o; Shows K a o L ∧ Steady K a o L ∧ ByPart a L ∧ RIGHTS_5 a L :=
  have lo := saying_stage law Anyone .accepted
  ⟨shows_ law order, steady_ law lo.evidence, by_part law lo, over_RIGHTS_5 fun h p r _ w => by rw [saying_no fun q => q.1 w]⟩
end Ecrdt.One
