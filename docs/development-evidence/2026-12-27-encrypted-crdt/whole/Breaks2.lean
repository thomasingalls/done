import Breaks1
/-! More bad libraries for what counts: words, conditions, notes that are out, and what waits. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-! ## 4. It lets something that it cannot read stop anything, whoever signed it

    Mallory sends a record in a form that nobody knows, and says that it takes back Alice's letter. **On every older device the letter waits for ever.** -/

def Unreadable (a : Deciding) (h : List Fact) (p : Part) (r : Record) : Prop := ¬ r.isWord ∧ ¬ Listed (stage a h p) r ∧ ¬ (right_ a h p r).isRefused = true ∧
  ∃ q, ∃ x : Right, ∃ ns, .newer q x ns ∈ h ∧ q.doc = home ∧ Near p q.part ∧ r.name ∈ ns
noncomputable abbrev anyUnreadable (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (Unreadable a) (.waiting .newer) a)
theorem Unreadable.local_ (law : a.Lawful) : Local (saying (Unreadable a) (.waiting .newer) a) := saying_local law fun {p h k} g => funext fun r => by
  unfold Unreadable; rw [stage_eq law g, congrFun (right_local law g) r]
  exact propext (and_congr_right fun _ => and_congr_right fun _ => and_congr_right fun _ => exists_congr fun q => exists_congr fun x => exists_congr fun ns =>
    ⟨fun ⟨i, d, n, m⟩ => ⟨(g (.newer q x ns) ⟨d, n⟩).mp i, d, n, m⟩, fun ⟨i, d, n, m⟩ => ⟨(g (.newer q x ns) ⟨d, n⟩).mpr i, d, n, m⟩⟩)
def Unreadable.world : List Fact := [.record typed, .newer { name := 2, who := 5 } .change [1]]
theorem Unreadable.here {s : Record} (x : Here world s) : s = typed := by have m := all_of rfl x; read_off m in Unreadable.world; exact m
theorem Unreadable.still : Still world := fun s w x e => by rw [here x] at e; cases e
theorem Unreadable.good (law : a.Lawful) (b : Begins a) : Good (stage a world 1) typed := by
  have silent : ∀ {q s}, ¬ (stage a world q).says s := fun c => by have ⟨x, ⟨_, w⟩⟩ := law.here c.1; rw [here x] at w; cases w
  refine typed_good law b still (by decide) (fun x y hx hy _ => (here hx).trans (here hy).symm) (fun ⟨q, x, ns, i, _, _, m, _⟩ => b.others still q x ?_ m) (fun ⟨_, _, _, c, _⟩ => silent c)
    fun _ ⟨_, _, _, ⟨_, s⟩, _⟩ => silent s.1.1
  simp [world] at i; rw [i.1]; decide
theorem anyUnreadable_breaks_EVOLVE_12 (law : a.Lawful) (b : Begins a) : ¬ EVOLVE_12 a (anyUnreadable K a o) := by
  intro line
  have st := Unreadable.still
  have ok : right_ a Unreadable.world 1 typed = .accepted := good_right (r := typed) ⟨id, fun r x n m => by rw [Unreadable.here x] at m; cases m⟩ (fun s x => by rw [Unreadable.here x]; rfl) ⟨.head _, rfl⟩ (Unreadable.good law b)
  have := (line mine (got Unreadable.world) typed (got_calm _) ((got_here _).mpr ⟨.head _, rfl⟩) typed_made.acts).2 (by
    rw [got_verdict _ (Unreadable.local_ law).evidence]
    exact saying_yes ⟨typed_made.acts, fun ⟨_, _, _, c, _⟩ => (by have ⟨x, ⟨_, w⟩⟩ := law.here c.1; rw [Unreadable.here x] at w; cases w), by rw [show typed.part = 1 from rfl, ok]; decide, _, _, _, .tail _ (.head _), rfl, .inl rfl, .head _⟩)
  obtain ⟨q, x, ns, i, _, _, m, _⟩ := this
  refine b.others (got_still st) q x ?_ m
  have := (got_same _ _).mp i
  simp [Unreadable.world] at this; rw [this.1]; decide
theorem anyUnreadable_keeps (law : a.Lawful) (order : o.Lawful) : let L := anyUnreadable K a o; Shows K a o L ∧ Steady K a o L ∧ ByPart a L ∧ Careful a L ∧ GO_1 a L := by
  have lo := Unreadable.local_ law
  refine ⟨shows_ law order, steady_ law lo.evidence, by_part law lo, refusing law order ⟨nofun, nofun, nofun⟩ (fun _ _ _ _ w => ⟨w.1, w.2.1⟩) (.inr fun _ _ _ _ w => w.2.2.1), going law lo.evidence fun h r x _ _ xa te _ _ old => ?_⟩
  refine and_congr_right fun _ => and_congr (not_congr (listed_act law xa te)) (and_congr (not_congr old.2) (exists_congr fun q => exists_congr fun y => exists_congr fun ns => and_congr_left fun _ => ?_))
  exact ⟨fun i => (List.mem_cons.mp i).resolve_left nofun, .tail _⟩

/-! ## 5. It takes a refused word for one that counts

    A removal by somebody who may remove nobody is shown as done. **Everything else is right**, so nobody loses anything by it, and only RIGHTS_5 notices. -/

noncomputable abbrev everyWord (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (fun _ _ r => r.isWord) .accepted a)
def everyWord.said : Record := { name := 1, who := 5, body := .says (.point []) }
theorem everyWord_breaks_RIGHTS_5 (law : a.Lawful) (b : Begins a) : ¬ RIGHTS_5 a (everyWord K a o) := by
  intro line
  have st : Still [.record everyWord.said] := fun s w x e => by have := x.1; simp at this; subst this; cases e; rfl
  have := ((line mine (got [.record everyWord.said]) (got_calm _)).2 everyWord.said ((got_here _).mpr ⟨.head _, rfl⟩) ⟨_, rfl⟩).mp (by
    unfold Acc; rw [got_verdict _ (saying_local law fun _ => rfl).evidence]; exact saying_yes ⟨_, rfl⟩)
  exact b.others (got_still st) everyWord.said .settle (by decide) (law.entitled this rfl rfl)
theorem everyWord_keeps (law : a.Lawful) (order : o.Lawful) : let L := everyWord K a o; Shows K a o L ∧ Steady K a o L ∧ ByPart a L ∧ Exact K a o L ∧ COST_5 a L ∧ COST_8 a L ∧ CLAIM_3 a L ∧ FORGET_25 a L ∧ KNOW_7 a L ∧ MOVE_4 a L := by
  have lo : Local (saying (fun _ _ r => r.isWord) .accepted a) := saying_local law fun _ => rfl
  have e : ∀ h p r, ¬ r.isWord → saying (fun _ _ r => r.isWord) .accepted a h p r = right_ a h p r := fun _ _ _ act => saying_no act
  exact ⟨shows_ law order, steady_ law lo.evidence, by_part law lo, acts_right law order lo.evidence e, over_COST_5 (fun h p r _ act nl ov => by rw [e h p r act]; exact right_over act nl ov) (saying_bound nofun),
    over_COST_8 fun h p r _ act _ ac => e h p r act ▸ ac, over_CLAIM_3 law (fun h p r _ act ac => (e h p r act).symm.trans ac) (fun h p r _ act ac => (e h p r act).symm.trans ac),
    over_FORGET_25 law (fun h p r x m li => (e h p r m.acts).trans (right_listed x m li)) fun h p r _ m be nl => by rw [e h p r m.acts]; exact bad_ref m.acts (.ground r .late nl be),
    over_KNOW_7 law (fun h p r x m li => (e h p r m.acts).trans (right_listed x m li)) (fun _ _ _ _ w _ => saying_yes w), over_MOVE_4 order fun h p r _ act ac => .inr (right_made act (e h p r act ▸ ac))⟩

/-! ## 6. It lets none of two that stop each other stand

    Alice and Bob each book the room, "only if nobody else has". **Both are turned down, and the room stays empty.** MERGE_14 does not notice, because a condition that failed is a reason. -/

def Stopped (S : Stage) (r : Record) : Prop := Fit S r ∧ ∃ x, Fit S x ∧ Stops S x r
noncomputable abbrev nobodyStands (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (fun h p => Stopped (stage a h p)) (.refused .condition) a)
/-- The room is 1. Both put something in it, if nobody else does. -/
def Stopped.books (n : Name) : Record := { name := n, who := 0, only := [(⟨1, 0⟩, none)], body := .does [{ does := .make 0 { box := some ⟨1, 0⟩ } }] }
def Stopped.world : List Fact := [.record typed, .record (books 2), .record (books 3)]
theorem Stopped.here {s : Record} (x : Here world s) : s = typed ∨ s = books 2 ∨ s = books 3 := by
  have m := all_of rfl x; simpa [world, recordsOf, typed, books] using m
theorem Stopped.fit (law : a.Lawful) (b : Begins a) {r : Record} (m : r ∈ actsOf world) : Fit (stage a world 1) r := by
  have so : solo world 1 = true := by decide
  exact ⟨am_at so m, (am_is so m).act, still_good so (fun s x => by rcases here x with rfl | rfl | rfl <;> exact fun ⟨_, e⟩ => nomatch e) (fun q x ns i => by simp [world] at i) law b m⟩
/-- Whatever anybody here had seen is the room. -/
theorem Stopped.knew {S : Stage} (is : ∀ x, S.there x → Here world x) {x e : Record} (k : Knew S x e) : Here world x → e.name = 1 := by
  have seen : ∀ {x : Record} {n}, Here world x → n ∈ x.seen → n = 1 := fun {x n} hx m => by
    rcases here hx with rfl | rfl | rfl
    · cases m
    · exact List.mem_singleton.mp (show n ∈ [1] from m)
    · exact List.mem_singleton.mp (show n ∈ [1] from m)
  induction k with | sees x e s => exact fun hx => seen hx s | through x y e t _ _ ih => exact fun _ => ih (is y t)
theorem Stopped.stop (law : a.Lawful) {n m : Name} (hn : Here world (books n)) (hm : Here world (books m)) (ne : n ≠ m) (n1 : n ≠ 1) (m1 : m ≠ 1) : Stops (stage a world 1) (books n) (books m) := by
  refine ⟨fun ⟨_, _, _, c, _⟩ => ?_, .inl ⟨_, .head _, ?_⟩, ne, fun k => n1 (knew (S := stage a world 1) (fun _ t => t.1) k hm), fun k => m1 (knew (S := stage a world 1) (fun _ t => t.1) k hn)⟩
  · have ⟨x, ⟨_, w⟩⟩ := law.here c.1; rcases here x with rfl | rfl | rfl <;> cases w
  · show (⟨1, 0⟩ : Id) ∈ (books n).ids
    simp [Record.ids, Record.effects, books, Does.ids, Spot.ids, Slot.ids]
theorem nobodyStands_breaks_APP_6 (law : a.Lawful) (b : Begins a) : ¬ APP_6 a (nobodyStands K a o) := by
  intro line
  have so : solo Stopped.world 1 = true := by decide
  have m2 : Stopped.books 2 ∈ actsOf Stopped.world := by decide
  have m3 : Stopped.books 3 ∈ actsOf Stopped.world := by decide
  have h2 := (mem_acts.mp m2).1; have h3 := (mem_acts.mp m3).1
  have off2 : Stopped (stage a Stopped.world 1) (Stopped.books 2) := ⟨Stopped.fit law b m2, _, Stopped.fit law b m3, Stopped.stop law h3 h2 (by decide) (by decide) (by decide)⟩
  have off3 : Stopped (stage a Stopped.world 1) (Stopped.books 3) := ⟨Stopped.fit law b m3, _, Stopped.fit law b m2, Stopped.stop law h2 h3 (by decide) (by decide) (by decide)⟩
  have ⟨j, _⟩ := line mine (got Stopped.world) 1 (got_calm _)
  rw [got_stage law] at j
  have acc : ∀ r, r.part = 1 → (Acc (nobodyStands K a o) ((nobodyStands K a o).run mine (got Stopped.world)) r ↔ saying (fun h p => Stopped (stage a h p)) (.refused .condition) a Stopped.world 1 r = .accepted) := fun r e => by
    unfold Acc; rw [got_verdict _ (saying_stage law _ _).evidence, e]
  have no : ∀ r, r.part = 1 → Stopped (stage a Stopped.world 1) r → ¬ Acc (nobodyStands K a o) ((nobodyStands K a o).run mine (got Stopped.world)) r := fun r e w q => by
    have := (acc r e).mp q; rw [saying_yes w] at this; cases this
  -- Nothing that tells against the room is left, so nobody is left who could have turned them down.
  have lone : ∀ {z}, Leads (Stops (stage a Stopped.world 1)) (Rests (stage a Stopped.world 1)) (Fit (stage a Stopped.world 1)) typed z → ¬ Fit (stage a Stopped.world 1) z := by
    have quiet : ∀ {z}, Fit (stage a Stopped.world 1) z → z.needs = [] := fun f => by rcases Stopped.here f.1.1 with rfl | rfl | rfl <;> rfl
    have one : ∀ {z}, ∀ {S}, ¬ Touches S typed z := by
      rintro z S (⟨⟨c, k⟩, _, t⟩ | ⟨_, _, _, t⟩)
      · cases k with
        | none => cases t
        | some k => obtain ⟨f, mf, ⟨s, sp, bx, _⟩ | ⟨d, i, l, _⟩⟩ := t <;> cases List.mem_singleton.mp mf; cases sp; cases bx; cases l
      · cases t
    intro z t; induction t with
    | single s => exact fun f => s.2.elim (fun s => one s.2.1) fun s => by have := s.2.2; rw [quiet f] at this; cases this
    | tail _ s ih => exact absurd s.1 ih
  rcases (j _ off2.1).2 (no _ rfl off2) with ⟨x, fx, ax, s⟩ | ⟨_, x, _, _, _, fx, ax, l, _⟩ | ⟨n, _, s, _⟩
  · rcases Stopped.here fx.1.1 with rfl | rfl | rfl
    · exact lone (.single ⟨fx, .inl s⟩) off2.1
    · exact no _ rfl off2 ax
    · exact no _ rfl off3 ax
  · rcases Stopped.here fx.1.1 with rfl | rfl | rfl
    · exact lone l off2.1
    · exact no _ rfl off2 ax
    · exact no _ rfl off3 ax
  · exact nomatch s.2.2
theorem nobodyStands_keeps (law : a.Lawful) (order : o.Lawful) : let L := nobodyStands K a o; Shows K a o L ∧ Steady K a o L ∧ ByPart a L ∧ Careful a L ∧ MERGE_14 a L ∧ GO_1 a L ∧ RIGHTS_9 a L ∧ EVOLVE_12 a L := by
  have lo := saying_stage law Stopped (.refused .condition)
  have none_ : ∀ {S : Stage} {r : Record}, r.only = [] → ¬ Stopped S r := fun o ⟨_, _, _, s⟩ => untouched o s.2.1
  refine ⟨shows_ law order, steady_ law lo.evidence, by_part law lo, refusing law order ⟨nofun, nofun, nofun⟩ (fun _ _ _ _ w => ⟨w.1.2.1, w.2.choose_spec.2.1⟩) (.inl rfl), over_MERGE_14 fun h p r x act => ?_, over_GO_1 law lo.evidence fun h r x _ _ _ _ _ _ un old => ?_,
    over_RIGHTS_9 law lo.evidence fun h r x _ _ _ _ _ _ un old => ?_, over_EVOLVE_12 fun h p r x act => ?_⟩
  · have ⟨u1, u2, u3, u4⟩ := right_MERGE_14 (a := a) x act
    by_cases w : Stopped (stage a h p) r
    · rw [saying_yes w]; exact ⟨nofun, fun bd => absurd w.1.2.2 (not_both bd), fun _ => .inr ⟨w.1.2.2, .inl rfl⟩, fun _ free _ => absurd w (none_ (free r .self))⟩
    · rw [saying_no w]; exact ⟨u1, u2, u3, u4⟩
  · rw [saying_no (none_ (un r .self)), saying_no (none_ (un r .self))]; exact old
  · rw [saying_no (none_ (un r .self)), saying_no (none_ (un r .self))]; exact old
  · by_cases w : Stopped (stage a h p) r
    · rw [saying_yes w]
      refine ⟨nofun, fun e => ?_⟩
      rcases answer_good w.1.2.2 w.1.1 with ⟨y, _⟩ | ⟨_, ⟨y, _⟩ | ⟨y, _⟩⟩ <;> rw [show right_ a h p r = _ from y] at e <;> cases e
    · rw [saying_no w]

/-! ## 7. It waits for all the news

    A word is here that the author of a letter had not heard. "So something may be wrong with it", says the library, and waits. **From then on whoever says anything stops everybody's work**, and the more is said
    the longer it takes. -/

def Unheard (a : Deciding) (h : List Fact) (p : Part) (r : Record) : Prop := ¬ r.isWord ∧ ¬ Listed (stage a h p) r ∧ right_ a h p r = .accepted ∧ ∃ s, Here h s ∧ Near p s.part ∧ s.isWord ∧ s.name ∉ r.heard
noncomputable abbrev waitsForNews (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := judges K a o (saying (Unheard a) (.waiting .missing) a)
theorem Unheard.local_ (law : a.Lawful) : Local (saying (Unheard a) (.waiting .missing) a) := saying_local law fun {p h k} g => funext fun r => by
  unfold Unheard; rw [stage_eq law g, congrFun (right_local law g) r]
  exact propext (and_congr_right fun _ => and_congr_right fun _ => and_congr_right fun _ => exists_congr fun s => ⟨fun ⟨x, n, y⟩ => ⟨(g.here n).mp x, n, y⟩, fun ⟨x, n, y⟩ => ⟨(g.here n).mpr x, n, y⟩⟩)
/-- Somebody says that they know of some removal. That is about nobody's right, and says nothing of how things stand. -/
def Unheard.news : Record := { name := 2, who := 0, body := .says (.heardOf 9) }
/-- And it concerns nobody's letter. -/
theorem Unheard.apart (law : a.Lawful) (b : Begins a) {g : List Fact} (st : Still g) (only : ∀ s, Here g s → s = typed ∨ s = news) (fine : ∀ q x ns, .newer q x ns ∉ g) : ¬ Concerns a g typed news := by
  have mu : ∀ r x, r.under = [] → ¬ a.say g news r x := b.mute st rfl rfl
  have un : ∀ {S : Stage} {y}, Under S typed y → y = typed := fun u => by induction u with | self => rfl | more _ _ _ _ m ih => rw [ih] at m; cases m
  intro c; cases c with
  | named y u n => rw [un u] at n; rcases n with n | n <;> cases n
  | climbs y z u c n =>
    have : ∀ {z}, Climbs (stage a g typed.part) typed z → z = typed := fun c => by induction c with | self => rfl | up _ _ _ _ m ih => rw [ih] at m; cases m
    rw [un u] at c; rw [this c] at n; cases n
  | right y x u _ s => rw [un u] at s; exact mu typed x rfl s
  | room y z u is act who s => rcases only z is.1 with rfl | rfl; exact mu _ .add rfl s; exact act ⟨_, rfl⟩
  | most y _ ne => exact ne (b.much st rfl rfl _ _)
  | stands y t v u _ bd ab ne =>
    have quiet : ∀ {t}, (t = typed ∨ t = news) → t.body = .says v → False := fun e bd => by rcases e with rfl | rfl <;> cases bd; exact ab
    refine ne ⟨fun c => ?_, fun c => (quiet (only t (law.here c).1) bd).elim⟩
    have hx := (law.here c).1
    rcases List.mem_cons.mp hx.1 with e | m
    · cases e; exact (quiet (.inr rfl) bd).elim
    · exact (quiet (only t ⟨m, hx.2⟩) bd).elim
  | terms y c _ _ _ _ _ u e => rw [un u] at e; cases e
  | newer y q x ns _ i => exact fine q x ns i
theorem waitsForNews_breaks_RIGHTS_9 (law : a.Lawful) (b : Begins a) : ¬ RIGHTS_9 a (waitsForNews K a o) := by
  intro line
  have so : soloActs [.record typed] 1 = true := by decide
  have only : ∀ s, Here [.record typed] s → s = typed := fun s x => by have := x.1; simpa using this
  have lo := (Unheard.local_ law).evidence
  have := (line mine [.record typed] typed Unheard.news ⟨id, fun r x n m => by
      have := x.1; simp at this; rcases this with rfl | rfl <;> cases m⟩ (fun x y hx hy e => by
        have hx := hx.1; have hy := hy.1; simp at hx hy; rcases hx with rfl | rfl <;> rcases hy with rfl | rfl <;> first | rfl | cases e) ⟨.head _, rfl⟩ typed_made.acts ⟨_, rfl⟩
    (Unheard.apart law b (am_still (al_ so).1) (fun s x => .inl (only s x)) (al_ so).2.2) fun y u => by cases u with | self => rfl | more _ _ _ is => rw [only _ is.1]; rfl).1.mpr
  unfold Acc at this
  rw [show (waitsForNews K a o).verdict ((waitsForNews K a o).on mine [.record typed]) typed = _ from got_verdict _ lo typed,
    show (waitsForNews K a o).verdict ((waitsForNews K a o).on mine (.record Unheard.news :: [.record typed])) typed = _ from got_verdict _ lo typed] at this
  have ok := al_right (a := a) so law b (r := typed) (by decide)
  have st2 : Still [.record Unheard.news, .record typed] := fun s w x e => by have := x.1; simp at this; rcases this with rfl | rfl <;> cases e; rfl
  have silent : ∀ {s l q}, ¬ ((stage a [.record Unheard.news, .record typed] 1).says s ∧ s.body = .says (.settle q l)) := fun ⟨c, bd⟩ => by
    have := (law.here c.1).1.1; simp at this; rcases this with rfl | rfl <;> cases bd
  have ok2 : right_ a [.record Unheard.news, .record typed] 1 typed = .accepted := by
    refine good_right (r := typed) ⟨id, fun r x n m => by have := x.1; simp at this; rcases this with rfl | rfl <;> cases m⟩ (fun s x => by have := x.1; simp at this; rcases this with rfl | rfl <;> rfl) ⟨.tail _ (.head _), rfl⟩
      (typed_good law b st2 (by decide) (fun x y hx hy e => by
        have hx := hx.1; have hy := hy.1; simp at hx hy; rcases hx with rfl | rfl <;> rcases hy with rfl | rfl <;> first | rfl | cases e) (fun ⟨_, _, _, i, _⟩ => by simp at i) (fun ⟨_, _, _, c, bd, _⟩ => silent ⟨c, bd⟩) fun e ⟨_, _, _, ⟨c, s⟩, _⟩ => ?_)
    have ⟨x, _⟩ := law.here s.1.1.1; obtain ⟨_, _, _, bd, _⟩ := s.1.2.2
    have := x.1; simp at this; rcases this with rfl | rfl <;> cases bd
  have no : ¬ Unheard a [.record typed] typed.part typed := fun w => by obtain ⟨s, x, _, ⟨_, wd⟩, _⟩ := w.2.2.2; rw [only s x] at wd; cases wd
  rw [saying_no no,
    saying_yes ⟨typed_made.acts, fun ⟨_, _, _, c, bd, _⟩ => silent ⟨c, bd⟩, ok2, Unheard.news, ⟨.head _, rfl⟩, .inl rfl, ⟨_, rfl⟩, by decide⟩] at this
  exact nomatch this ok
theorem waitsForNews_keeps (law : a.Lawful) (order : o.Lawful) : let L := waitsForNews K a o; Shows K a o L ∧ Steady K a o L ∧ ByPart a L ∧ Careful a L ∧ GO_1 a L ∧ EVOLVE_12 a L := by
  have lo := Unheard.local_ law
  refine ⟨shows_ law order, steady_ law lo.evidence, by_part law lo, refusing law order ⟨nofun, nofun, nofun⟩ (fun _ _ _ _ w => ⟨w.1, w.2.1⟩) (.inr fun _ _ _ _ w => by rw [w.2.2.1]; decide), going law lo.evidence fun h r x _ _ xa te _ _ old => ?_,
    over_EVOLVE_12 fun h p r x act => ?_⟩
  · refine and_congr_right fun _ => and_congr (not_congr (listed_act law xa te)) (and_congr old.1 (exists_congr fun s => ⟨fun ⟨y, n, w, z⟩ => ⟨⟨(List.mem_cons.mp y.1).resolve_left fun e => xa (by cases e; exact w), y.2⟩, n, w, z⟩,
      fun ⟨y, z⟩ => ⟨⟨.tail _ y.1, y.2⟩, z⟩⟩))
  · by_cases w : Unheard a h p r
    · rw [saying_yes w, w.2.2.1]; exact ⟨nofun, nofun⟩
    · rw [saying_no w]
end Ecrdt.One
