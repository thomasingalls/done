import Goes3
import One
import Ranked
import Laws
/-! Small worlds in which mistakes can be shown. One person began a document and does a few things there, and nobody has said anything about rights yet. Whoever decides, that person may do
    everything and nobody else may do anything (`Begins`). So what is shown of a bad library is shown whoever decides, with ranks or without. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-- It says who may do what, or whose device something is. All other words say how things stand. -/
def Word.ofRights : Word → Bool
  | .give .. | .stop .. | .takeBack .. | .lend .. | .leave .. | .raise .. | .invite .. | .useOf .. | .admit .. | .withdraw .. | .agree _ | .vouch .. | .letIn .. | .shut .. | .begin_ .. | .renew .. | .hand .. |
    .follows .. | .takeOver _ => true
  | _ => false
/-- Nobody has said anything about rights. -/
def Still (h : List Fact) : Prop := ∀ s w, Here h s → s.body = .says w → w.ofRights = false
/-- **Person 0 began the document.** As long as nobody has said anything about rights, they may do everything, whatever they say of how things stand counts, and nobody else may do anything. Words that say
    nothing about rights leave rights and bounds alone. -/
structure Begins (a : Deciding) : Prop where
  may : ∀ {h r}, Still h → r.who = 0 → ∀ x, a.may h r x
  now : ∀ {h}, Still h → ∀ p x, a.now h 0 p x
  acts : ∀ h d, a.acts h 0 d
  says : ∀ {h s w}, Still h → Here h s → s.body = .says w → s.who = 0 → a.counts h s
  room : ∀ {h}, Still h → ∀ w p, 1000 ≤ a.most h w p
  others : ∀ {h}, Still h → ∀ r x, r.who ≠ 0 → ¬ a.may h r x
  reads : ∀ {h}, Still h → ∀ w p x, w ≠ 0 → ¬ a.now h w p x
  dumb : ∀ {h x}, Still h → ¬ x.isWord → ¬ a.tells h x
  mute : ∀ {h s w}, Still h → s.body = .says w → w.ofRights = false → ∀ r x, r.under = [] → ¬ a.say h s r x
  much : ∀ {h s w}, Still h → s.body = .says w → w.ofRights = false → ∀ v p, a.most (.record s :: h) v p = a.most h v p

theorem ranks_begins (g : Grouping) : Begins (ranks g) where
  may _ e _ := first_has e
  now _ _ _ := first_has rfl
  acts _ _ := trivial
  says {h s w} st he b e := ⟨he, ⟨w, b⟩, by rw [ite_eq_right (by rw [no_right b (st s w he b)]; exact Bool.false_ne_true)]; exact fun _ _ _ _ => first_has e⟩
  room _ _ _ := show 1000 ≤ 100000 by decide
  others {h} st r x ne al := no_rules st ne al
  reads {h} st w p x ne al := no_rules st ne al
  dumb _ _ t := t
  mute {h s w} st b n r x u := fun ⟨_, y⟩ => by
    rcases y with ⟨k, _, c⟩ | t
    · have go : ∀ {v k q}, Ranks.Concerns g (Ranks.more s (At h r.part)) v k q → q = s → False := fun c => by
        induction c with | about q is => rintro rfl; exact none_about b n is | decides q _ is => rintro rfl; exact none_about b n is
      exact go c rfl
    · cases t with | own _ m => rw [u] at m; cases m | on _ _ _ _ m => rw [u] at m; cases m
  much _ _ _ _ _ := rfl
where
  no_right {s : Record} {w : Word} (b : s.body = .says w) (n : w.ofRights = false) : Ranks.aboutRight s = false := by unfold Ranks.aboutRight; rw [b]; cases w <;> first | rfl | cases n
  none_about {s : Record} {w : Word} {v k} (b : s.body = .says w) (n : w.ofRights = false) : ¬ Ranks.About g s v k := fun ab => by have := ab.1; rw [no_target (no_right b n)] at this; cases this
  no_rules {h : List Fact} (st : Still h) {w : Who} {p : Part} {c : Option Record} {x : Right} (ne : w ≠ 0) (al : Ranks.Has g (At h p) w c x) : False := by
    obtain ⟨_, _, r, sd, _⟩ := al.resolve_left ne
    have hr := sd.1.here
    by_cases i : r.isWord
    · obtain ⟨v, b⟩ := i; exact none_about b (st r v hr.1 b) sd.2.1
    · have := sd.2.1.1; rw [no_target (act_about i)] at this; cases this
theorem ranked_begins : Begins ranked := ranks_begins .today
namespace Equals
open Ecrdt.Equal (Signed Roll Point Goes Next Ends Live Comes start)
/-- Somebody begins the document alone, manages, and settles. Whatever else an application chooses, how many it takes and whose it is, one who is alone needs nobody. -/
def one (takes : Nat := 1) (owner : Option Who := none) : Choice := { first := [0], some := by simp, settlers := [0], takes := takes, owner := owner }
theorem still_says {w : Word} (n : w.ofRights = false) {s : Record} (b : s.body = .says w) : s.managers = .nothing ∧ ∀ v x, Far s v x := by
  refine ⟨?_, fun v x => ⟨fun t l e => (by rw [b] at e; cases e; cases n), fun l e => (by rw [b] at e; cases e; cases n)⟩⟩
  unfold Record.managers; rw [b]; cases w <;> first | rfl | cases n
theorem still_does {h : List Fact} (st : Still h) : ∀ n, Here h n → n.managers = .nothing ∧ ∀ v x, Far n v x := fun n x =>
  if w : n.isWord then have ⟨v, b⟩ := w; still_says (st n v x b) b else ⟨act_does (c := one) w, act_far w⟩
theorem still_gives {h : List Fact} (st : Still h) {p : Part} {e : Roll Record} {w x g t} : ¬ Choice.Gives (At h p) e w x g t := fun ⟨a, _, l, d⟩ => ((still_does st g a.1).2 w x).1 t l d
variable (k : Nat) (o : Option Who)
theorem still_may {h : List Fact} (st : Still h) (r : Record) (x : Right) : (equal (one k o)).may h r x ↔ r.who = 0 := by
  have all := fun P => (from_start (c := one k o) (h := h) (p := r.part) (fun n a => (still_does st n a.1).1) P).1
  show mayDo (one k o) h r x ↔ _
  cases x <;> first | exact List.mem_singleton | exact (all _).trans List.mem_singleton | exact (all _).trans ⟨fun o => o.elim List.mem_singleton.mp fun ⟨_, _, g, _⟩ => (still_gives st g).elim, fun e => .inl (List.mem_singleton.mpr e)⟩
theorem still_now {h : List Fact} (st : Still h) (w : Who) (p : Part) (x : Right) : (equal (one k o)).now h w p x ↔ w = 0 := by
  have all := fun P => from_start (c := one k o) (h := h) (p := p) (fun n a => (still_does st n a.1).1) P
  show nowHas (one k o) h w p x ↔ _
  cases x <;> first | exact List.mem_singleton | exact (all _).1.trans ⟨fun o => o.elim List.mem_singleton.mp fun ⟨_, _, g, _⟩ => (still_gives st g).elim, fun e => .inl (List.mem_singleton.mpr e)⟩ | skip
  refine ⟨fun o => o.elim (fun y => List.mem_singleton.mp ((all _).1.mp y)) fun ⟨_, z⟩ => z.elim (fun m => List.mem_singleton.mp ((all _).2.mp m)) fun m => List.mem_singleton.mp m.2, fun e => .inl ((all _).1.mpr (List.mem_singleton.mpr e))⟩
theorem equal_begins : Begins (equal (one k o)) where
  may st e x := (still_may k o st _ x).mpr e
  now st p x := (still_now k o st 0 p x).mpr rfl
  acts _ _ := trivial
  says st he b e := ⟨he, _, b, fun x _ => (still_may k o st _ x).mpr e⟩
  room _ _ _ := show 1000 ≤ 100000 by decide
  others st r x ne al := ne ((still_may k o st r x).mp al)
  reads st w p x ne al := ne ((still_now k o st w p x).mp al)
  dumb {h x} st act t := by
    refine t.elim (fun t => t.1 (act_does (c := one) act)) fun t => t.2.elim (fun d => d (act_does act)) fun t => t.elim (fun ⟨_, a, _, ha, _, da, _⟩ => da (still_does st a ha.1).1) fun ⟨⟨w, y, f⟩, _⟩ => f (act_far act w y)
  mute {h s w} st b n r x u := fun q => by
    have ⟨d, f⟩ := still_says n b
    rcases q with ⟨_, t⟩ | ⟨_, t⟩ | l
    · exact t.elim (fun t => t.2.elim (fun q => q d) fun ⟨a, _, ha, _, da, _⟩ => da (still_does st a ha.1).1) fun t => t.2.elim (fun q => q d) fun q => q (f _ _)
    · exact t.1 d
    · exact leans_none u l
  much _ _ _ _ _ := rfl
end Equals

/-! ## What it takes to count -/

/-- An act that needs nothing, claims nothing and says nothing false counts, if its maker may do everything and nobody said anything against it. For any stage at all. -/
theorem good_if {S : Stage} {r : Record} (made : r.WellMade) (needs : r.needs = []) (whole : r.whole = false) (claims : r.claims = none) (undoes : r.undoes = false)
    (lifts : ∀ e ∈ r.effects, ∀ c i, e.does ≠ .lift c i) (may : ∀ x, S.may r x) (out : ∀ x, ¬ S.out r x) (sky : ¬ S.clouded r) (late : ¬ Behind S r) (off : ∀ e, ¬ ShutOff S r e) (over : ¬ Over S r)
    (own : ∀ x y, S.there x → S.there y → x.name = y.name → x = y) (level : Levelled S r) (flat : ¬ Raised S r) (known : ∀ i ∈ r.ids, ∃ x, S.there x ∧ x.name = i.act ∧ ∃ e, x.effects[i.nth]? = some e)
    (follows : ∀ i ∈ r.follows, ∃ x, S.there x ∧ x.name = i.act ∧ x.line < r.line) : Good S r := by
  refine .fit r made ⟨fun x _ => may x, fun g => ?_, fun c e => by rw [claims] at e; cases e⟩ sky (fun i mi => ?_) level (fun _ => r) (fun n mn => by rw [needs] at mn; cases mn) fun n mn => by rw [needs] at mn; cases mn
  · cases g with
    | untrue =>
      rintro (⟨i, mi, x, tx, e, le⟩ | rs | ⟨i, mi, x, tx, e, none_⟩ | ⟨g, mg, c, i, d, _⟩ | ⟨u, _⟩)
      · obtain ⟨y, ty, e', lt⟩ := follows i mi
        cases own _ _ tx ty (e.trans e'.symm); exact absurd lt (Nat.not_lt.mpr le)
      · exact flat rs
      · obtain ⟨y, ty, e', _, g⟩ := known i mi
        cases own _ _ tx ty (e.trans e'.symm); rw [none_] at g; cases g
      · exact lifts g mg c i d
      · rw [undoes] at u; cases u
    | right => exact fun ⟨x, _, ou⟩ => out x ou
    | late => exact late
    | bound => exact over
    | closed =>
      rintro (⟨ne, all⟩ | ⟨w, _⟩)
      · obtain ⟨e, me⟩ := List.exists_mem_of_ne_nil _ ne; exact off e (all e me)
      · rw [whole] at w; cases w
    | claim => exact fun ⟨c, e, _⟩ => by rw [claims] at e; cases e
  · obtain ⟨x, tx, e, g, ge⟩ := known i mi
    exact ⟨x, tx, i.nth, g, ge, .inl (by obtain ⟨act, nth⟩ := i; exact congrArg (Id.mk · nth) e.symm)⟩
theorem flat_of {S : Stage} {r : Record} (n : r.above = none) (z : r.line = 0) : ¬ Raised S r := fun rs => by
  cases rs with | start _ _ nz => exact nz z | jump _ _ e => rw [n] at e; cases e | on _ _ e => rw [n] at e; cases e
instance (r : Record) (n : Name) : Decidable (r.near n) := inferInstanceAs (Decidable (_ ∨ _))
/-- There is room for whoever has made few, where few are here. -/
theorem room_in {S : Stage} {h : List Fact} (sub : ∀ x, S.there x → .record x ∈ h) {r : Record} (count : r.count < S.most r.who) (few : h.length < S.most r.who) : ¬ Over S r := by
  rintro (le | ⟨l, nd, len, all⟩)
  · exact absurd le (Nat.not_le.mpr count)
  · have sub : l.map Fact.record ⊆ h := fun g mg => by obtain ⟨x, mx, rfl⟩ := List.mem_map.mp mg; exact sub x (all x mx).1
    have nd' : (l.map Fact.record).Nodup := List.pairwise_map.mpr (nd.imp fun {x y} ne e => ne (by cases e; rfl))
    have := nd'.length_le_of_subset sub
    rw [List.length_map, len] at this
    exact absurd this (Nat.not_le.mpr few)
theorem room_of {h : List Fact} {p : Part} {r : Record} (count : r.count < a.most h r.who p) (few : h.length < a.most h r.who p) : ¬ Over (stage a h p) r := room_in (S := stage a h p) (h := h) (fun _ t => t.1.1) count few
/-- Before anybody said anything about rights, whoever began the document may do it, and nobody shut them out. -/
theorem first_may (law : a.Lawful) (b : Begins a) {h : List Fact} (st : Still h) {r : Record} (who : r.who = 0) : (∀ x, (stage a h r.part).may r x) ∧ ∀ x, ¬ (stage a h r.part).out r x :=
  ⟨fun x => ⟨rfl, b.may st who x⟩, fun x ou => law.one (b.may st who x) ou.2⟩

/-- An act that nothing speaks against stands, if nothing here has a condition. -/
theorem good_right {h : List Fact} (gr : Grounded h) (free : ∀ s, Here h s → s.only = []) {r : Record} (x : Here h r) (g : Good (stage a h r.part) r) : right_ a h r.part r = .accepted := by
  obtain ⟨time, t⟩ := gr
  refine ((answer_good g ⟨x, rfl⟩).resolve_right fun z => z.1 (free_stands t _ r (Nat.le_refl _) ⟨⟨x, rfl⟩, g.made.acts, g⟩ fun y u => ?_)).1
  have : Here h y := by cases u with | self => exact x | more _ _ _ is => exact is.1
  exact free y this

/-! ## One person at work -/

def Body.acts : Body → Bool | .does _ => true | _ => false
theorem acts_iff {r : Record} : r.body.acts = true ↔ ¬ r.isWord := by
  cases b : r.body with
  | does l => exact ⟨fun _ ⟨w, e⟩ => (by rw [b] at e; cases e), fun _ => rfl⟩
  | says w => exact ⟨nofun, fun n => (n ⟨w, b⟩).elim⟩
/-- What a record says of itself holds, going by these acts alone. All are by person 0, in one part, and none has a condition or needs anything. This can be worked out. -/
def simple (T : List Record) (p : Part) (r : Record) : Bool :=
  r.who == 0 && r.doc == home && r.part == p && r.body.acts && r.needs == [] && !r.whole && r.claims == none && !r.undoes && decide (r.count < 1000) &&
  r.effects.all (fun e => match e.does with | .bring b _ => b.fits | .lift .. => false | .hide _ | .erase _ | .blank .. => r.only == [] | _ => true) &&
  (r.above == none && r.line == 0 || T.any fun y => r.above == some y.name && r.line == y.line + 1 && Nat.blt y.name r.name) &&
  r.ids.all (fun i => T.any fun x => x.name == i.act && (x.effects[i.nth]?).isSome) &&
  r.follows.all (fun i => T.any fun x => x.name == i.act && Nat.blt x.line r.line) &&
  (r.names ++ r.under ++ r.heard).all fun n => Nat.blt n r.name
structure Simple_ (p : Part) (T : List Record) (r : Record) : Prop where
  who : r.who = 0
  home : r.doc = Ecrdt.One.home
  part : r.part = p
  act : ¬ r.isWord
  needs : r.needs = []
  whole : r.whole = false
  claims : r.claims = none
  undoes : r.undoes = false
  count : r.count < 1000
  fits : ∀ e ∈ r.effects, ∀ b s, e.does = .bring b s → b.fits = true
  only : (∃ e ∈ r.effects, (∃ s, e.does = .hide s) ∨ e.does.erases = true) → r.only = []
  lifts : ∀ e ∈ r.effects, ∀ c i, e.does ≠ .lift c i
  line : r.above = none ∧ r.line = 0 ∨ ∃ y ∈ T, r.above = some y.name ∧ r.line = y.line + 1 ∧ Nat.lt y.name r.name
  ids : ∀ i ∈ r.ids, ∃ x ∈ T, x.name = i.act ∧ ∃ e, x.effects[i.nth]? = some e
  follows : ∀ i ∈ r.follows, ∃ x ∈ T, x.name = i.act ∧ x.line < r.line
  back : ∀ n ∈ r.names ++ r.under ++ r.heard, Nat.lt n r.name
theorem simple_ {T : List Record} {p : Part} {r : Record} (f : simple T p r = true) : Simple_ p T r := by
  unfold One.simple at f; simp only [Bool.and_eq_true] at f
  obtain ⟨⟨⟨⟨⟨⟨⟨⟨⟨⟨⟨⟨⟨f1, f2⟩, f3⟩, f4⟩, f5⟩, f7⟩, f8⟩, f9⟩, f10⟩, f11⟩, f12⟩, f13⟩, f14⟩, f15⟩ := f
  refine ⟨eq_of_beq f1, eq_of_beq f2, eq_of_beq f3, acts_iff.mp f4, eq_of_beq f5, by simpa using f7, eq_of_beq f8, by simpa using f9, of_decide_eq_true f10, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro e me b s d; have := List.all_eq_true.mp f11 e me; rw [d] at this; exact this
  · rintro ⟨e, me, h⟩
    have := List.all_eq_true.mp f11 e me
    cases d : e.does <;> rw [d] at this <;> first | exact eq_of_beq this | (rw [d] at h; rcases h with ⟨_, h⟩ | h <;> cases h)
  · intro e me c i d; have := List.all_eq_true.mp f11 e me; rw [d] at this; cases this
  · rcases Bool.or_eq_true _ _ |>.mp f12 with g | g
    · have ⟨g1, g2⟩ := Bool.and_eq_true _ _ |>.mp g; exact .inl ⟨eq_of_beq g1, eq_of_beq g2⟩
    · obtain ⟨y, my, g⟩ := List.any_eq_true.mp g; simp only [Bool.and_eq_true] at g; exact .inr ⟨y, my, eq_of_beq g.1.1, eq_of_beq g.1.2, Nat.blt_eq.mp g.2⟩
  · intro i mi; obtain ⟨x, mx, g⟩ := List.any_eq_true.mp (List.all_eq_true.mp f13 i mi); have ⟨g1, g2⟩ := Bool.and_eq_true _ _ |>.mp g
    exact ⟨x, mx, eq_of_beq g1, Option.isSome_iff_exists.mp g2⟩
  · intro i mi; obtain ⟨x, mx, g⟩ := List.any_eq_true.mp (List.all_eq_true.mp f14 i mi); have ⟨g1, g2⟩ := Bool.and_eq_true _ _ |>.mp g
    exact ⟨x, mx, eq_of_beq g1, Nat.blt_eq.mp g2⟩
  · intro n mn; exact Nat.blt_eq.mp (List.all_eq_true.mp f15 n mn)

def recordsOf (h : List Fact) : List Record := h.filterMap fun | .record r => if r.doc = home then some r else none | _ => none
def actsOf (h : List Fact) : List Record := (recordsOf h).filter fun r => r.body.acts
def readable (h : List Fact) : Bool := h.all fun | .newer .. => false | _ => true
theorem mem_records {h : List Fact} {r : Record} : r ∈ recordsOf h ↔ Here h r := by
  unfold recordsOf; rw [List.mem_filterMap]
  constructor
  · rintro ⟨f, m, e⟩; cases f <;> simp at e; obtain ⟨d, rfl⟩ := e; exact ⟨m, d⟩
  · exact fun x => ⟨_, x.1, by simp [x.2]⟩
theorem mem_acts {h : List Fact} {r : Record} : r ∈ actsOf h ↔ Here h r ∧ ¬ r.isWord := by unfold actsOf; rw [List.mem_filter, mem_records, acts_iff]
/-- Only person 0 has done anything here, and nobody has said anything about rights. **This can be worked out**, so for a small history it proves itself. -/
def solo (h : List Fact) (p : Part) : Bool :=
  (recordsOf h).all (fun s => (match s.body with | .says w => !w.ofRights | _ => true) && (s.names ++ s.under ++ s.heard).all fun n => Nat.blt n s.name) && decide (h.length < 1000) && decide ((recordsOf h).map (·.name)).Nodup && (actsOf h).all (simple (actsOf h) p)
/-- And nobody has said anything at all, and nothing is here that cannot be read. -/
def soloActs (h : List Fact) (p : Part) : Bool := solo h p && (recordsOf h).all (fun s => s.body.acts && s.only == []) && readable h
section
variable {h : List Fact} {p : Part}
theorem same_name : ∀ {T : List Record} {x y : Record}, (T.map (·.name)).Nodup → x ∈ T → y ∈ T → x.name = y.name → x = y
  | [], _, _, _, m, _, _ => nomatch m
  | z :: T, x, y, nd, mx, my, e => by
    have ⟨no, nd⟩ := List.nodup_cons.mp (by simpa using nd : (z.name :: T.map (·.name)).Nodup)
    rcases List.mem_cons.mp mx with e1 | m1 <;> rcases List.mem_cons.mp my with e2 | m2
    · exact e1.trans e2.symm
    · subst e1; exact absurd (e ▸ List.mem_map_of_mem m2) no
    · subst e2; exact absurd (e ▸ List.mem_map_of_mem m1) no
    · exact same_name nd m1 m2 e
section
variable (am : solo h p = true)
include am
theorem am_ : ((∀ s, Here h s → (∀ w, s.body = .says w → w.ofRights = false) ∧ ∀ n ∈ s.names ++ s.under ++ s.heard, Nat.lt n s.name) ∧ h.length < 1000) ∧ ((recordsOf h).map (·.name)).Nodup ∧ ∀ r ∈ actsOf h, Simple_ p (actsOf h) r := by
  unfold solo at am; simp only [Bool.and_eq_true] at am
  obtain ⟨⟨⟨a1, a2⟩, a3⟩, a4⟩ := am
  refine ⟨⟨fun s x => ?_, of_decide_eq_true a2⟩, of_decide_eq_true a3, fun r m => simple_ (List.all_eq_true.mp a4 r m)⟩
  have ⟨b1, b3⟩ : (match s.body with | .says w => !w.ofRights | _ => true) = true ∧ ((s.names ++ s.under ++ s.heard).all fun n => Nat.blt n s.name) = true := by
    have := List.all_eq_true.mp a1 s (mem_records.mpr x); simp only [Bool.and_eq_true] at this; exact this
  exact ⟨fun w b => by rw [b] at b1; simpa using b1, fun n m => Nat.blt_eq.mp (List.all_eq_true.mp b3 n m)⟩
theorem am_still : Still h := fun s w x => ((am_ am).1.1 s x).1 w
theorem am_ground : Grounded h := ⟨id, fun r x => ((am_ am).1.1 r x).2⟩
theorem am_one : OneName h := fun _ _ x y e => same_name (am_ am).2.1 (mem_records.mpr x) (mem_records.mpr y) e
theorem am_is {r : Record} (m : r ∈ actsOf h) : Simple_ p (actsOf h) r := (am_ am).2.2 r m
theorem am_at {r : Record} (m : r ∈ actsOf h) : At h p r := ⟨(mem_acts.mp m).1, (am_is am m).part⟩
/-- An act of theirs counts, whoever decides, unless something that was said about how things stand is against it. -/
theorem am_good (law : a.Lawful) (b : Begins a) {r : Record} (f : Simple_ p (actsOf h) r) (sky : ∀ q x ns, .newer q x ns ∈ h → r.name ∉ ns)
    (late : ¬ Behind (stage a h p) r) (off : ∀ e, ¬ ShutOff (stage a h p) r e) : Good (stage a h p) r := by
  have one := am_one am
  have tm : ∀ {y}, y ∈ actsOf h → (stage a h p).there y := am_at am
  have lev : ∀ n (y : Record), (y.above = none ∧ y.line = 0 ∨ ∃ x ∈ actsOf h, y.above = some x.name ∧ y.line = x.line + 1 ∧ Nat.lt x.name y.name) → Nat.lt y.name n → Levelled (stage a h p) y := by
    intro n; induction n with
    | zero => exact fun _ _ lt => absurd lt (Nat.not_lt_zero _)
    | succ n ih =>
      rintro y (⟨n0, z⟩ | ⟨x, mx, ab, ln, bk⟩) lt
      · exact .zero y n0 z
      · exact .next y x ab (tm mx) ln (ih x (am_is am mx).line (Nat.lt_of_lt_of_le bk (Nat.le_of_lt_succ lt)))
  have flat : ∀ y, Raised (stage a h p) y → (y.above = none ∧ y.line = 0 ∨ ∃ x ∈ actsOf h, y.above = some x.name ∧ y.line = x.line + 1 ∧ Nat.lt x.name y.name) → False := by
    intro y rs; induction rs with
    | start y n0 nz => rintro (⟨_, z⟩ | ⟨x, _, ab, _⟩); exact nz z; rw [n0] at ab; cases ab
    | jump y z ab is ne =>
      rintro (⟨n0, _⟩ | ⟨x, mx, ab', ln, _⟩)
      · rw [n0] at ab; cases ab
      · rw [ab] at ab'; exact ne (one _ _ is.1 (tm mx).1 (Option.some.inj ab') ▸ ln)
    | on y z ab is _ _ ih =>
      rintro (⟨n0, _⟩ | ⟨x, mx, ab', _, _⟩)
      · rw [n0] at ab; cases ab
      · rw [ab] at ab'; cases one _ _ is.1 (tm mx).1 (Option.some.inj ab'); exact ih (am_is am mx).line
  have mo := first_may law b (am_still am) f.who
  rw [f.part] at mo
  have big : 1000 ≤ a.most h r.who p := b.room (am_still am) r.who p
  refine good_if ⟨f.home, f.act, f.fits, fun h => ⟨f.needs, f.only h, f.whole⟩⟩ f.needs f.whole f.claims f.undoes f.lifts mo.1 mo.2 (fun ⟨_, _, _, i, _, _, _, mn, _⟩ => sky _ _ _ i mn) late off
    (room_of (Nat.lt_of_lt_of_le f.count big) (Nat.lt_of_lt_of_le (am_ am).1.2 big)) (fun x y tx ty => one x y tx.1 ty.1) (lev _ r f.line (Nat.lt_succ_self _)) (fun rs => flat r rs f.line)
    (fun i mi => ?_) fun i mi => ?_
  · obtain ⟨x, mx, q⟩ := f.ids i mi; exact ⟨x, tm mx, q⟩
  · obtain ⟨x, mx, q⟩ := f.follows i mi; exact ⟨x, tm mx, q⟩
/-- Where nobody says anything, each of these counts. It may have a condition. -/
theorem still_good (nw : ∀ s, Here h s → ¬ s.isWord) (nn : ∀ q x ns, .newer q x ns ∉ h) (law : a.Lawful) (b : Begins a) {r : Record} (m : r ∈ actsOf h) : Good (stage a h p) r := by
  have silent : ∀ {q s}, ¬ (stage a h q).says s := fun x => nw _ (law.here x.1).1 (law.here x.1).2
  exact am_good am law b (am_is am m) (fun q x ns i => (nn q x ns i).elim) (fun ⟨_, _, _, c, _⟩ => silent c) fun _ ⟨_, _, _, ⟨_, s⟩, _⟩ => silent s.1.1
end
section
variable (al : soloActs h p = true)
include al
theorem al_ : solo h p = true ∧ (∀ s, Here h s → ¬ s.isWord ∧ s.only = []) ∧ ∀ q x ns, .newer q x ns ∉ h := by
  unfold soloActs at al; simp only [Bool.and_eq_true] at al
  exact ⟨al.1.1, fun s x => (by have := List.all_eq_true.mp al.1.2 s (mem_records.mpr x); have ⟨h1, h2⟩ := Bool.and_eq_true _ _ |>.mp this; exact ⟨acts_iff.mp h1, eq_of_beq h2⟩), fun q x ns m => by have := List.all_eq_true.mp al.2 _ m; cases this⟩
theorem al_at {r : Record} : At h p r ↔ r ∈ actsOf h := ⟨fun x => mem_acts.mpr ⟨x.1, ((al_ al).2.1 r x.1).1⟩, am_at (al_ al).1⟩
theorem al_silent (law : a.Lawful) {q : Part} {s : Record} : ¬ (stage a h q).says s := fun x => ((al_ al).2.1 s (law.here x.1).1).1 (law.here x.1).2
/-- Each of these counts, whoever decides. -/
theorem al_good (law : a.Lawful) (b : Begins a) {r : Record} (m : r ∈ actsOf h) : Good (stage a h p) r :=
  still_good (al_ al).1 (fun s x => ((al_ al).2.1 s x).1) (al_ al).2.2 law b m
theorem al_right (law : a.Lawful) (b : Begins a) {r : Record} (m : r ∈ actsOf h) : right_ a h p r = .accepted := by
  have x := am_at (al_ al).1 m
  have := good_right (a := a) (am_ground (al_ al).1) (fun s x => ((al_ al).2.1 s x).2) x.1 (by rw [x.2]; exact al_good al law b m)
  rwa [x.2] at this
end
end
end Ecrdt.One
