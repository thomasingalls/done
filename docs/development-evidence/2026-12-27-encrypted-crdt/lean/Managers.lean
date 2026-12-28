/-! Whose word prevails when several people may let others in and put them out, each apart from the others, and when somebody is let back in.
    There is one right in one document here, such as the right to change a part and to let others into it. A second phone, a phone put back to an older
    state and a lost message all come to the same thing: a rule whose maker had not heard of another. No rule has a number, and none says when it was made.
    Left out: several parts, what is lent to a helper, and leaving by oneself, which `Roles` and `Members` have. That something was settled before, which
    FORGET-25 puts beyond any ending. And what becomes of rules that somebody made while they were out, if they stand first later on. -/
namespace Ecrdt.Managers

/-- The rule called `name`. In it `by_` gives `who` the right, or ends it. A name stands for one rule and all of it, and nobody can name a rule that does
    not exist yet. -/
structure Rule where
  name : Nat
  by_ : Nat
  /-- The permission of its maker under which it is made. Whoever stands first needs none. -/
  under : Nat := 0
  who : Nat
  allow : Bool
  /-- The rules about this right that its maker had heard of, all of them. A real rule names only the last ones, and which of those before them its maker
      lacked. It says so in its maker's own words, whatever those other rules say (RIGHTS-38). -/
  heard : List Nat := []
  /-- What an ending still honours of all that `who` had said, or what a permission openly takes in of it. -/
  known : List Nat := []
/-- Who has the right, from the rules that are here. `rank` is smaller for whoever stands higher, and 0 for whoever stands first. It was fixed at the
    start, and whoever took over from somebody, as was named beforehand, has their place in it. -/
abbrev Deciding := (rank : Nat → Nat) → List Rule → Nat → Prop
variable (rank : Nat → Nat)
/-- `a` gives `w` the right, and `d` ends it. Both are here, and both are from somebody who stands above `w`. -/
abbrev Gives (h : List Rule) (w : Nat) (a : Rule) : Prop := a ∈ h ∧ a.allow = true ∧ a.who = w ∧ rank a.by_ < rank w
abbrev Ends (h : List Rule) (w : Nat) (d : Rule) : Prop := d ∈ h ∧ d.allow = false ∧ d.who = w ∧ rank d.by_ < rank w
/-- `r` names the ending `d`, and whoever made `r` made `d` as well, or stands above whoever did. -/
def Lifts (r d : Rule) : Prop := d.name ∈ r.heard ∧ (r.by_ = d.by_ ∨ rank r.by_ < rank d.by_)
/-- The permission `a` names the ending `d`, and lifts it, or `b` does. Here `b` is an earlier permission for the same person that `a` names and goes on from, or
    `a` itself. Alice put Bob out, and later let him in again. Then Dave puts him out. Carol stands above Dave and below Alice, and can let him in, because Alice
    has settled herself what she had done. One earlier permission has to do for all endings that `a` cannot lift. -/
def Past (a b d : Rule) : Prop := d.name ∈ a.heard ∧ (Lifts rank a d ∨ Lifts rank b d)
/-- A rule counts if its maker stands first. Otherwise somebody above them let them in, by a permission that the rule cites or that lists the rule, and that
    permission counts. And for every ending of the maker's own right that counts, one of three things is true. That permission gets past it, if the rule cites
    it perhaps by an earlier one. Or the ending honours this rule. Or a later ending that counts has taken its place, which can honour more than the first one
    did, or less. -/
def Counts (h : List Rule) (r : Rule) : Prop :=
  rank r.by_ = 0 ∨ ∃ a, ∃ _ : Gives rank h r.by_ a, (a.name = r.under ∨ r.name ∈ a.known) ∧ Counts h a ∧
    ∃ b, (b = a ∨ a.name = r.under ∧ b.name ∈ a.heard ∧ ∃ _ : Gives rank h r.by_ b, Counts h b) ∧
      ∀ d, (_ : Ends rank h r.by_ d) → Counts h d → Past rank a b d ∨ r.name ∈ d.known ∨ ∃ c, ∃ _ : Ends rank h r.by_ c, Lifts rank c d ∧ Counts h c
termination_by rank r.by_
decreasing_by all_goals simp_all [Gives, Ends]
/-- Another ending of the right of `w` that counts has taken the place of `d`. -/
def Replaced (h : List Rule) (w : Nat) (d : Rule) : Prop := ∃ c, Ends rank h w c ∧ Lifts rank c d ∧ Counts rank h c
/-- `d` ended the right of `w` and counts, and nothing here that counts lifts it. -/
def Stays (h : List Rule) (w : Nat) (d : Rule) : Prop := Ends rank h w d ∧ Counts rank h d ∧ ∀ s ∈ h, s.who = w → Lifts rank s d → ¬ Counts rank h s
/-- Whoever stands first is in. Anybody else is in if one permission for them counts and gets past every ending of their right that counts, by itself and at
    most one earlier permission that counts, apart from the endings whose place another one has taken. -/
def isIn : Deciding := fun rank h w => rank w = 0 ∨ ∃ a, Gives rank h w a ∧ Counts rank h a ∧
  ∃ b, (b = a ∨ b.name ∈ a.heard ∧ Gives rank h w b ∧ Counts rank h b) ∧ ∀ d, Ends rank h w d → Counts rank h d → Past rank a b d ∨ Replaced rank h w d
/-- Exactly those are in whom `isIn` names. The rest follows from that, and is what people would ask for. Whoever has heard the same rules says the same,
    whatever came first. Whoever is out by an ending that counts stays out, whatever else is said by however many people who neither made that ending nor
    stand above its maker, and whatever is said about them by anybody at all who does not name it. And a further permission for somebody who is in never
    puts them out. Also the rest of RIGHTS-13.
    Three things follow that people may not expect. The theorems at the end play the first and the last.
    Carol, offline, throws Bob out in January. Alice stands above her, has not heard, and lets him in in February. When Carol's phone connects in March he
    is out, until one of them lets him in and names what Carol did. That does not bring back what he wrote since February, unless it lists it.
    Of two endings made apart both apply. So one permission has to name both, and only what both of them honour still counts.
    If Alice throws Carol out and does not list what Carol did to Bob, because she had not heard of it, he is in again. She is told (RIGHTS-9).
    Left out: that whoever else is concerned is told. -/
def RIGHTS_39 (x : Deciding) : Prop := ∀ rank h w,
  (x rank h w ↔ isIn rank h w) ∧ (∀ k, (∀ r, r ∈ h ↔ r ∈ k) → (x rank h w ↔ x rank k w)) ∧
  (∀ d more, Stays rank h w d → (∀ s ∈ more, s.by_ ≠ d.by_ ∧ rank d.by_ ≤ rank s.by_ ∨ s.who = w ∧ d.name ∉ s.heard) → ¬ x rank (more ++ h) w) ∧
  ∀ s : Rule, s.allow = true → s.who = w → x rank h w → x rank (s :: h) w

theorem byRank {rank : Nat → Nat} {P : Rule → Prop} (step : ∀ r, (∀ q, rank q.by_ < rank r.by_ → P q) → P r) (r : Rule) : P r :=
  (measure fun r : Rule => rank r.by_).wf.induction r step
theorem top {rank : Nat → Nat} {h : List Rule} {r : Rule} (z : rank r.by_ = 0) : Counts rank h r := by rw [Counts]; exact .inl z
/-- Whether a rule counts depends only on what people above its maker said, about its maker or about each other. -/
theorem same_counts {rank : Nat → Nat} {h k : List Rule} : ∀ r : Rule,
    (∀ q, rank q.by_ < rank r.by_ → q.who = r.by_ ∨ rank q.who < rank r.by_ → (q ∈ h ↔ q ∈ k)) → (Counts rank h r ↔ Counts rank k r) := by
  have one : ∀ {h k : List Rule} (r : Rule), (∀ q, rank q.by_ < rank r.by_ → q.who = r.by_ ∨ rank q.who < rank r.by_ → (q ∈ h ↔ q ∈ k)) →
      (∀ q, rank q.by_ < rank r.by_ → (Counts rank h q ↔ Counts rank k q)) → Counts rank h r → Counts rank k r := by
    intro h k r s ih c
    rw [Counts] at c ⊢
    have give : ∀ {a}, Gives rank h r.by_ a → Gives rank k r.by_ a := fun g => ⟨(s _ g.2.2.2 (.inl g.2.2.1)).mp g.1, g.2⟩
    have ends : ∀ {a}, Ends rank h r.by_ a → Ends rank k r.by_ a := fun g => ⟨(s _ g.2.2.2 (.inl g.2.2.1)).mp g.1, g.2⟩
    have back : ∀ {a}, Ends rank k r.by_ a → Ends rank h r.by_ a := fun g => ⟨(s _ g.2.2.2 (.inl g.2.2.1)).mpr g.1, g.2⟩
    refine c.imp id fun ⟨a, g, e, c, b, tb, all⟩ => ⟨a, give g, e, (ih a g.2.2.2).mp c, b, tb.imp id fun ⟨u, m, g, c⟩ => ⟨u, m, give g, (ih b g.2.2.2).mp c⟩, fun d q x => ?_⟩
    exact (all d (back q) ((ih d q.2.2.2).mpr x)).imp_right (Or.imp_right fun ⟨c, z, l, y⟩ => ⟨c, ends z, l, (ih c z.2.2.2).mp y⟩)
  refine byRank (rank := rank) fun r ih s => ?_
  have less : ∀ q, rank q.by_ < rank r.by_ → (Counts rank h q ↔ Counts rank k q) := fun q lt =>
    ih q lt fun p a b => s p (Nat.lt_trans a lt) (.inr (b.elim (fun e => e ▸ lt) fun b => Nat.lt_trans b lt))
  exact ⟨one r s less, one r (fun q a b => (s q a b).symm) fun q lt => (less q lt).symm⟩
theorem RIGHTS_39_met : RIGHTS_39 isIn := by
  intro rank h w
  have counts : ∀ {k k' : List Rule}, (∀ r, r ∈ k ↔ r ∈ k') → ∀ r, Counts rank k r ↔ Counts rank k' r := fun s r => same_counts r fun q _ _ => s q
  refine ⟨Iff.rfl, fun k s => by simp only [isIn, Replaced, Gives, Ends, s, counts s], ?_, ?_⟩
  · rintro d more ⟨e, c, no⟩ quiet (z | ⟨a, g, ca, b, tb, all⟩)
    · exact absurd e.2.2.2 (by omega)
    -- What is added says nothing about whoever made `d`, nor about anybody above them.
    have still : ∀ r : Rule, rank r.by_ ≤ rank d.by_ → (Counts rank (more ++ h) r ↔ Counts rank h r) := fun r le => same_counts r fun q lt about => by
      refine List.mem_append.trans (or_iff_right fun m => ?_)
      have := e.2.2.2
      rcases quiet q m with x | x
      · omega
      · rw [x.1] at about; rcases about with i | i
        · rw [i] at this; omega
        · omega
    have none : ∀ s ∈ more ++ h, s.who = w → Lifts rank s d → ¬ Counts rank (more ++ h) s := fun s m i l y => by
      rcases List.mem_append.mp m with m | m
      · rcases quiet s m with x | x
        · exact l.2.elim x.1 fun lt => by omega
        · exact x.2 l.1
      · exact no s m i l ((still s (l.2.elim (fun j => by rw [j]; exact Nat.le_refl _) Nat.le_of_lt)).mp y)
    rcases all d ⟨List.mem_append.mpr (.inr e.1), e.2⟩ ((still d (Nat.le_refl _)).mpr c) with l | ⟨c, q, l, y⟩
    · exact l.2.elim (fun l => none a g.1 g.2.2.1 l ca) fun l => tb.elim (fun e => none a g.1 g.2.2.1 (e ▸ l) ca) fun ⟨_, g, cb⟩ => none b g.1 g.2.2.1 l cb
    · exact none c q.1 q.2.2.1 l y
  · intro s al i x
    have old : ∀ r : Rule, rank r.by_ < rank w → (Counts rank (s :: h) r ↔ Counts rank h r) := fun r lt => same_counts r fun q _ about =>
      List.mem_cons.trans (or_iff_right fun e => by subst e; rw [i] at about; exact about.elim (fun j => Nat.lt_irrefl _ (j ▸ lt)) fun j => by omega)
    have ends : ∀ {d}, Ends rank (s :: h) w d → Ends rank h w d := fun e =>
      ⟨(List.mem_cons.mp e.1).resolve_left fun j => by simpa [j, al] using e.2.1, e.2⟩
    refine x.imp id fun ⟨a, g, c, b, tb, all⟩ => ⟨a, ⟨List.mem_cons_of_mem _ g.1, g.2⟩, (old a g.2.2.2).mpr c, b,
      tb.imp id fun ⟨m, g, c⟩ => ⟨m, ⟨List.mem_cons_of_mem _ g.1, g.2⟩, (old b g.2.2.2).mpr c⟩, fun d e y => ?_⟩
    exact (all d (ends e) ((old d e.2.2.2).mp y)).imp_right fun ⟨c, q, l, z⟩ => ⟨c, ⟨List.mem_cons_of_mem _ q.1, q.2⟩, l, (old c q.2.2.2).mpr z⟩

/-- Alice, 0, let Bob, 2, in. Her laptop throws him out. Her phone, put back to an older state, has not heard and lets him in again. -/
def first : Rule := { name := 1, by_ := 0, who := 2, allow := true }
def laptop : Rule := { name := 2, by_ := 0, who := 2, allow := false, heard := [1] }
def phone : Rule := { name := 5, by_ := 0, who := 2, allow := true, heard := [1] }
theorem laptop_stays : Stays id [laptop, first] 2 laptop := ⟨by simp [Ends, laptop], top rfl, by simp [Lifts, laptop, first]⟩
/-- Numbers the rules, and goes by the highest number. What the phone says happens to have the higher one, and Bob is back. -/
theorem RIGHTS_39_broken : ¬ RIGHTS_39 fun rank h w => rank w = 0 ∨ ∃ a, Gives rank h w a ∧ ∀ d, Ends rank h w d → d.name < a.name := fun all =>
  (all id [laptop, first] 2).2.2.1 laptop [phone] laptop_stays (by simp [phone, laptop]) (.inr ⟨phone, by simp [Gives, phone], by simp [Ends, laptop, first, phone]⟩)
/-- What a rule names, or what any rule that it names had named. -/
inductive Reaches (h : List Rule) : Rule → Nat → Prop where
  | own (r n) (m : n ∈ r.heard) : Reaches h r n
  | through (r s n) (m : s ∈ h) (i : s.name ∈ r.heard) (y : Reaches h s n) : Reaches h r n
/-- Counts what others had heard as heard. The laptop had thrown Bob out and then let Eve, 3, in. The relay shows the phone what was said about Eve and
    hides what was said about Bob. The phone's word names the rule about Eve, that one names Bob's ending, and Bob is back. -/
theorem RIGHTS_39_needs_its_own_word :
    ¬ RIGHTS_39 fun rank h w => rank w = 0 ∨ ∃ a, Gives rank h w a ∧ ∀ d, Ends rank h w d → Reaches h a d.name := fun all => by
  let eve : Rule := { name := 4, by_ := 0, who := 3, allow := true, heard := [1, 2] }
  let fooled : Rule := { phone with heard := [1, 4] }
  refine (all id [eve, laptop, first] 2).2.2.1 laptop [fooled] ⟨by simp [Ends, laptop], top rfl, by simp [Lifts, eve, laptop, first]⟩
    (by simp [fooled, phone, laptop]) (.inr ⟨fooled, by simp [Gives, fooled, phone], fun d e => ?_⟩)
  have : d = laptop := by
    obtain ⟨m, no, _⟩ := e; simp only [List.cons_append, List.nil_append, List.mem_cons, List.not_mem_nil, or_false] at m
    rcases m with rfl | rfl | rfl | rfl <;> first | rfl | cases no
  subst this; exact .through _ eve _ (by simp) (by simp [fooled, eve]) (.own _ _ (by simp [eve, laptop]))
/-- Asks who had heard and not who may. Carol, 1, whom Alice stands above, names what Alice did and lets Bob in again. -/
theorem RIGHTS_39_needs_somebody_above :
    ¬ RIGHTS_39 fun rank h w => rank w = 0 ∨ ∃ a, Gives rank h w a ∧ ∀ d, Ends rank h w d → d.name ∈ a.heard := fun all => by
  let carol : Rule := { name := 5, by_ := 1, under := 0, who := 2, allow := true, heard := [1, 2] }
  exact (all id [laptop, first] 2).2.2.1 laptop [carol] laptop_stays (by simp [carol, laptop])
    (.inr ⟨carol, by simp [Gives, carol], by simp [Ends, laptop, first, carol]⟩)
/-- Holds an ending against somebody for good. Alice threw Bob out by mistake, and can never let him in again. -/
theorem RIGHTS_39_needs_a_way_back : ¬ RIGHTS_39 fun rank h w => rank w = 0 ∨ (∃ a, Gives rank h w a) ∧ ∀ d, ¬ Ends rank h w d := fun all => by
  let back : Rule := { phone with heard := [1, 2] }
  have := (all id [back, laptop, first] 2).1.mpr (.inr ⟨back, by simp [Gives, back, phone], top rfl, back, .inl rfl, by simp [Past, Lifts, Ends, back, phone, laptop, first]⟩)
  simp [Ends, back, phone, laptop, first] at this
/-- Wants every ending named, also one that was replaced. The laptop throws Bob out twice, the second time with a longer list. The phone hears of the second
    time only, names that, and lets him in again. As soon as the first one arrives, he is out. -/
theorem RIGHTS_39_needs_replacing : ¬ RIGHTS_39 fun rank h w => rank w = 0 ∨ ∃ a, Gives rank h w a ∧ ∀ d, Ends rank h w d → Lifts rank a d := fun all => by
  let longer : Rule := { laptop with name := 3, heard := [1, 2], known := [7] }
  let back : Rule := { phone with heard := [1, 3] }
  have := (all id [back, longer, laptop] 2).1.mpr (.inr ⟨back, by simp [Gives, back, phone], top rfl, back, .inl rfl, fun d e _ => by
    simp [Ends, back, longer, phone, laptop] at e
    rcases e.1 with rfl | rfl | rfl
    · simp at e
    · exact .inl (by simp [Past, Lifts, back, phone])
    · exact .inr ⟨longer, by simp [Ends, longer, laptop], by simp [Lifts, longer, laptop], top rfl⟩⟩)
  simp [Lifts, Gives, Ends, back, longer, phone, laptop] at this; grind
/-- Wants every permission to name the ending. Alice lets Bob in again and names it. Then the old permission that the relay kept arrives, and he is out. -/
theorem RIGHTS_39_needs_adding_up : ¬ RIGHTS_39 fun rank h w =>
    rank w = 0 ∨ (∃ a, Gives rank h w a) ∧ ∀ a, Gives rank h w a → ∀ d, Ends rank h w d → Lifts rank a d := fun all => by
  let back : Rule := { phone with heard := [2] }
  have := (all id [back, laptop] 2).2.2.2 first rfl rfl (.inr ⟨⟨back, by simp [Gives, back, phone]⟩, by simp [Gives, Lifts, Ends, back, phone, laptop]⟩)
  simp [Gives, Lifts, Ends, back, phone, laptop, first] at this
/-- Lets two permissions share the endings between them. Alice's laptop and her phone, apart, each throw Bob out, for two different reasons. Each lets him in
    again later and names only its own ending. He is in, and nobody who knew of both reasons wanted that. -/
theorem RIGHTS_39_needs_one_that_names_all : ¬ RIGHTS_39 fun rank h w =>
    rank w = 0 ∨ (∃ a, Gives rank h w a) ∧ ∀ d, Ends rank h w d → ∃ a, Gives rank h w a ∧ Lifts rank a d := fun all => by
  let other : Rule := { laptop with name := 3 }
  let one : Rule := { phone with name := 4, heard := [2] }
  let two : Rule := { phone with heard := [3] }
  have := (all id [two, one, other, laptop] 2).1.mp (.inr ⟨⟨one, by simp [Gives, one, phone]⟩, fun d e => by
    simp [Ends, two, one, other, phone, laptop] at e
    rcases e.1 with rfl | rfl | rfl | rfl
    · simp at e
    · simp at e
    · exact ⟨two, by simp [Gives, two, phone], by simp [Lifts, two, phone]⟩
    · exact ⟨one, by simp [Gives, one, phone], by simp [Lifts, one, phone]⟩⟩)
  obtain z | ⟨a, g, _, b, tb, lifts⟩ := this
  · cases z
  have x := lifts laptop (by simp [Ends, laptop]) (top rfl)
  have y := lifts other (by simp [Ends, other, laptop]) (top rfl)
  simp [Gives, Past, Lifts, Replaced, Ends, two, one, other, phone, laptop] at g x y; grind
/-- Asks that one permission lift every ending by itself. Alice, 0, once put Bob, 3, out and let him in again. Then Dave, 2, puts him out. Carol, 1, stands above
    Dave and names all of that. She cannot let him in, because Alice had once put him out. This was so here at first. -/
theorem RIGHTS_39_needs_going_on : ¬ RIGHTS_39 fun rank h w =>
    rank w = 0 ∨ ∃ a, Gives rank h w a ∧ Counts rank h a ∧ ∀ d, Ends rank h w d → Counts rank h d → Lifts rank a d ∨ Replaced rank h w d := fun all => by
  let carol : Rule := { name := 1, by_ := 0, who := 1, allow := true }
  let dave : Rule := { name := 2, by_ := 0, who := 2, allow := true }
  let once : Rule := { name := 4, by_ := 0, who := 3, allow := false, heard := [3] }
  let again : Rule := { name := 5, by_ := 0, who := 3, allow := true, heard := [3, 4] }
  let daves : Rule := { name := 6, by_ := 2, under := 2, who := 3, allow := false, heard := [3, 4, 5] }
  let back : Rule := { name := 7, by_ := 1, under := 1, who := 3, allow := true, heard := [3, 4, 5, 6] }
  let h := [back, daves, again, once, carol, dave]
  have cc : Counts id h back := by
    rw [Counts]; exact .inr ⟨carol, by simp [h, Gives, back, carol], .inl rfl, top rfl, _, .inl rfl, fun d e => by simp [h, Ends, back, daves, again, once, carol, dave] at e; grind⟩
  have cd : Counts id h daves := by
    rw [Counts]; exact .inr ⟨dave, by simp [h, Gives, daves, dave], .inl rfl, top rfl, _, .inl rfl, fun d e => by simp [h, Ends, back, daves, again, once, carol, dave] at e; grind⟩
  have := (all id h 3).1.mpr (.inr ⟨back, by simp [h, Gives, back], cc, again, .inr ⟨by simp [back, again], by simp [h, Gives, again], top rfl⟩, fun d e _ => .inl ?_⟩)
  · obtain z | ⟨a, g, _, lifts⟩ := this
    · cases z
    have x := lifts once (by simp [h, Ends, once]) (top rfl); have y := lifts daves (by simp [h, Ends, daves]) cd
    simp [h, Gives, Lifts, Replaced, Ends, back, daves, again, once, carol, dave] at g x y
    obtain ⟨rfl | rfl | rfl | rfl | rfl | rfl, al, wh, _⟩ := g <;> simp at al wh x y <;> grind
  · simp [h, Ends, back, daves, again, once, carol, dave] at e; simp [Past, Lifts, back, again]; grind

/-- Alice, 0, let Carol, 1, in, and Bob, 2. In January Carol throws him out, offline. -/
def alices : List Rule := [{ name := 2, by_ := 0, who := 2, allow := true }, { name := 1, by_ := 0, who := 1, allow := true }]
def january : Rule := { name := 3, by_ := 1, under := 1, who := 2, allow := false, heard := [2] }
/-- The first thing that people may not expect. In February Alice lets him in again without having heard of that, and he is out. In April she names what
    Carol did, and he is in. -/
theorem out_until_named :
    let february : Rule := { name := 4, by_ := 0, who := 2, allow := true, heard := [2] }
    let april : Rule := { name := 5, by_ := 0, who := 2, allow := true, heard := [2, 3, 4] }
    ¬ isIn id (february :: january :: alices) 2 ∧ isIn id (april :: february :: january :: alices) 2 := by
  intro february april
  have counts : Counts id (february :: january :: alices) january := by
    rw [Counts]
    exact .inr ⟨{ name := 1, by_ := 0, who := 1, allow := true }, by simp [Gives, alices, january], .inl rfl, top rfl, _, .inl rfl,
      fun d e => by simp [Ends, alices, january, february] at e; grind⟩
  refine ⟨(RIGHTS_39_met id _ 2).2.2.1 january [] ⟨by simp [Ends, january], counts, by simp [Lifts, alices, january, february]⟩ (by simp),
    .inr ⟨april, by simp [Gives, april], top rfl, _, .inl rfl, fun d e _ => .inl ?_⟩⟩
  simp [Ends, alices, january, february, april] at e; grind [Lifts, Past]
/-- The last one. Alice throws Carol out in February. If she lists what Carol did to Bob, he stays out. If she had not heard of it, he is in. -/
theorem falls_with_its_maker :
    let without (known : List Nat) : List Rule := { name := 6, by_ := 0, who := 1, allow := false, heard := [1, 2], known } :: january :: alices
    ¬ isIn id (without [3]) 2 ∧ isIn id (without []) 2 := by
  intro without
  have carol (known) : Counts id (without known) january ↔ 3 ∈ known := by
    rw [Counts]
    refine ⟨fun c => c.elim (fun z => by cases z) fun ⟨a, g, _, _, b, _, all⟩ => ?_, fun m => .inr
      ⟨{ name := 1, by_ := 0, who := 1, allow := true }, by simp [Gives, without, alices, january], .inl rfl, top rfl, _, .inl rfl, fun d e _ => .inr (.inl ?_)⟩⟩
    · have := all { name := 6, by_ := 0, who := 1, allow := false, heard := [1, 2], known } (by simp [Ends, without, january]) (top rfl)
      simp [Gives, Ends, Past, Lifts, without, alices, january] at g this; grind
    · simp [Ends, without, alices, january] at e ⊢; grind
  refine ⟨(RIGHTS_39_met id _ 2).2.2.1 january [] ⟨by simp [Ends, january], (carol _).mpr (by simp), by simp [Lifts, alices, january]⟩ (by simp),
    .inr ⟨{ name := 2, by_ := 0, who := 2, allow := true }, by simp [Gives, without, alices], top rfl, _, .inl rfl, fun d e c => ?_⟩⟩
  have : d = january := by simp [Ends, without, alices] at e; grind
  subst this; exact absurd ((carol _).mp c) (by simp)
/-- Where nobody names an ending, every ending that counts puts somebody out, and of what they said only that counts which each of them honours. That is
    what `Roles` says of removals. -/
theorem where_nobody_names {rank : Nat → Nat} {h : List Rule} (no : ∀ r ∈ h, ∀ d ∈ h, d.allow = false → d.name ∉ r.heard) :
    (∀ w, isIn rank h w ↔ rank w = 0 ∨ (∃ a, Gives rank h w a ∧ Counts rank h a) ∧ ∀ d, Ends rank h w d → ¬ Counts rank h d) ∧
    ∀ r, Counts rank h r ↔ rank r.by_ = 0 ∨ (∃ a, Gives rank h r.by_ a ∧ (a.name = r.under ∨ r.name ∈ a.known) ∧ Counts rank h a) ∧
      ∀ d, Ends rank h r.by_ d → Counts rank h d → r.name ∈ d.known := by
  have not : ∀ {r d w}, r ∈ h → Ends rank h w d → d.name ∉ r.heard := fun m e => no _ m _ e.1 e.2.1
  refine ⟨fun w => or_congr Iff.rfl ?_, fun r => ?_⟩
  · exact ⟨fun ⟨a, g, c, _, _, all⟩ => ⟨⟨a, g, c⟩, fun d e x => (all d e x).elim (fun q => not g.1 e q.1) fun ⟨_, q, l, _⟩ => not q.1 e l.1⟩,
      fun ⟨⟨a, g, c⟩, free⟩ => ⟨a, g, c, a, .inl rfl, fun d e x => absurd x (free d e)⟩⟩
  · rw [Counts]
    exact or_congr Iff.rfl ⟨fun ⟨a, g, u, c, _, _, all⟩ => ⟨⟨a, g, u, c⟩, fun d e x =>
        ((all d e x).resolve_left fun q => not g.1 e q.1).resolve_right fun ⟨_, q, l, _⟩ => not q.1 e l.1⟩,
      fun ⟨⟨a, g, u, c⟩, all⟩ => ⟨a, g, u, c, a, .inl rfl, fun d e x => .inr (.inl (all d e x))⟩⟩

/-! ## News that nobody can find -/

/-- What reaches a device: the ending called `n` of the right of `who`, or the word of `by_` that the ending called `n` is no longer awaited. Every ending
    counts here. -/
inductive News where | ended (n who : Nat) | letGo (by_ n : Nat)
/-- `opens may h names` says whether a device that has `h` opens a message whose sender had heard of these endings, and `out` who is out as far as it knows.
    `may` says who was named beforehand to let go of news. -/
structure Waiting where
  opens : (may : Nat → Bool) → List News → (names : List Nat) → Bool
  out : (may : Nat → Bool) → List News → (who : Nat) → Bool
/-- A message opens as soon as each ending that it names is here, or somebody named has said that it is no longer awaited. It opens on no other device. So
    what waited for news that is lost opens everywhere alike, and what also waits for something else stays shut. That word gives nobody a right and ends
    none. If the news turns up after all, it counts like any other. This is the second half of the line. The first is GO_14 in `Spec`.
    Whoever says that word takes a risk. Nobody can tell any more who was put out, and that person may be given what had waited. Left out: news that
    nobody has to wait for because it is settled, which is FORGET_26 in `Costs`, and that somebody is let back in, which is RIGHTS_39. -/
def GO_14 (x : Waiting) : Prop := ∀ may h,
  (∀ names, x.opens may h names = true ↔ ∀ n ∈ names, (∃ w, .ended n w ∈ h) ∨ ∃ v, may v = true ∧ .letGo v n ∈ h) ∧ ∀ w, x.out may h w = true ↔ ∃ n, .ended n w ∈ h
def came (h : List News) (n : Nat) : Bool := h.any fun | .ended m _ => m == n | _ => false
def given (may : Nat → Bool) (h : List News) (n : Nat) : Bool := h.any fun | .letGo v m => may v && m == n | _ => false
def ended (h : List News) (w : Nat) : Bool := h.any fun | .ended _ u => u == w | _ => false
def waiting : Waiting := ⟨fun may h names => names.all fun n => came h n || given may h n, fun _ => ended⟩
theorem mem_came {h : List News} {n : Nat} : came h n = true ↔ ∃ w, .ended n w ∈ h := by
  rw [came, List.any_eq_true]; exact ⟨fun ⟨x, m, e⟩ => by cases x <;> simp at e; exact ⟨_, e ▸ m⟩, fun ⟨w, m⟩ => ⟨_, m, by simp⟩⟩
theorem mem_given {may : Nat → Bool} {h : List News} {n : Nat} : given may h n = true ↔ ∃ v, may v = true ∧ .letGo v n ∈ h := by
  rw [given, List.any_eq_true]; exact ⟨fun ⟨x, m, e⟩ => by cases x <;> simp at e; exact ⟨_, e.1, e.2 ▸ m⟩, fun ⟨v, k, m⟩ => ⟨_, m, by simp [k]⟩⟩
theorem GO_14_met : GO_14 waiting := by
  refine fun may h => ⟨fun names => by simp [waiting, mem_came, mem_given], fun w => ?_⟩
  simp only [waiting, ended, List.any_eq_true]; exact ⟨fun ⟨x, m, e⟩ => by cases x <;> simp at e; exact ⟨_, e ▸ m⟩, fun ⟨w, m⟩ => ⟨_, m, by simp⟩⟩
/-- One waits for the news itself, whatever anybody says. Alice, 0, ended a right and told only Carol. Both phones are lost, and a week of Carol's writing
    stays shut for ever. The other takes anybody's word. Mallory, 6, says that the news about Bob is no longer awaited. Dave opens what was sealed around
    Bob, and gives it to him. -/
theorem GO_14_broken : ¬ GO_14 { waiting with opens := fun _ h names => names.all (came h) } ∧
    ¬ GO_14 { waiting with opens := fun _ => waiting.opens fun _ => true } :=
  ⟨fun all => absurd (((all (· == 0) [.letGo 0 4]).1 [4]).mpr (by simp)) (by decide),
   fun all => by have := ((all (· == 0) [.letGo 6 4]).1 [4]).mp (by decide); simp at this⟩
/-- Opens a message as soon as one ending that it names was let go of. Carol's also names a removal that is on its way, and nobody has let go of that. -/
theorem GO_14_needs_the_name : ¬ GO_14 { waiting with opens := fun may h names => names.all (came h) || names.any (given may h) } := fun all => by
  have := ((all (· == 0) [.letGo 0 4]).1 [4, 5]).mp (by decide); simp at this
/-- Pays no attention to it any more. Carol's phone turns up in a drawer, and with it the news that Bob, 2, is out. He stays in. -/
theorem GO_14_needs_the_late_news : ¬ GO_14 { waiting with out := fun may h w => h.any fun | .ended n u => u == w && !given may h n | _ => false } := fun all =>
  absurd (((all (· == 0) [.ended 4 2, .letGo 0 4]).2 2).mpr ⟨4, by simp⟩) (by decide)
end Ecrdt.Managers
