import Breaks18
/-! **Bad ways of saying what shows.** `SET_2`, `SECRET_12` and `RIGHTS_1` speak of `OnView`, `Cuts` and `Wipes` themselves, and of no library. A library that keeps `TYPE_3` keeps what they say. So here another rule is put in the
    place of each of these definitions, and it breaks the line. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-- The three lines, with the rule left open: `V` says what is on view, `C` what a deletion covers, `H` which deletion hides something, `W` which erasure takes it away. -/
def SET_2_ (K : Nat → Kind) (V : Scene → Id → Prop) (C : Scene → Id → Id → Prop) : Prop := ∀ (c : Scene) r n e s b i k, OneThing c.there → (∀ r', c.there r' → r'.name = r.name → r' = r) → Did c r n e → e.does = .hide s →
  KindOf c i k → (K k).put = .nothing → (K k).moved = false →
  (c.may r .change → b ∈ s.alike → SameLabel c b i → ¬ KnewOf c i.act r.name → ¬ Lifted c ⟨r.name, n⟩ i → ¬ V c i) ∧
  (s.within = [] → s.alike = [] → s.between = [] → ∀ j, C c ⟨r.name, n⟩ j → j ∈ s.these)
def SECRET_12_ (K : Nat → Kind) (o : Placing) (V : Scene → Id → Prop) : Prop := ∀ (c : Scene) d i b, (b = i ∨ In K o c i b) → Buries K o c d b ∨ Replaces K o (c.readers d) (Stays K o (c.readers d)) d b → ¬ V c i
def RIGHTS_1_ (K : Nat → Kind) (H W : Scene → Id → Id → Prop) : Prop := ∀ (c : Scene) r n i y w k, c.there r → (∀ x, ¬ c.may r x) → In1 K c y i → MadeBy c.there y w k → w ≠ r.who → ¬ H c ⟨r.name, n⟩ i ∧ ¬ W c ⟨r.name, n⟩ i
def TYPE_12_ (K : Nat → Kind) (C : (Scope → Does) → Scene → Id → Id → Prop) : Prop := ∀ (c : Scene) r n e s j (how : Scope → Does), (∀ r', c.there r' → r'.name = r.name → r' = r) → r.effects[n]? = some e → (how = .hide ∨ how = .erase) → e.does = how s →
  C how c ⟨r.name, n⟩ j → j ∈ s.these ∨ (∃ b ∈ s.alike, SameLabel c b j) ∨ ∃ m, Lies1 K c j m ∧ ¬ KnewOf c m.at_.act r.name ∧ ((∃ b ∈ s.within, In1 K c j b) ∨ ∃ x ∈ s.between, IntoBox c x.1 m.spot.box)
theorem TYPE_12_is : TYPE_12 K o ↔ TYPE_12_ K (fun how c => Covers K o c how) := .rfl
theorem SET_2_is : SET_2 K o ↔ SET_2_ K (OnView K o) (Covers K o · .hide) := .rfl
theorem SECRET_12_is : SECRET_12 K o ↔ SECRET_12_ K o (OnView K o) := .rfl
theorem RIGHTS_1_is : RIGHTS_1 K o ↔ RIGHTS_1_ K (Cuts K o) (Wipes K o) := .rfl

/-- Something lies in a box only if it was put there. -/
theorem lain {c : Scene} {sk ok i m} (l : LiesIn K c sk ok i m) {b : Id} (bx : m.spot.box = some b) : Puts K c m ∧ m.item = i := by
  obtain ⟨l, l', t, sub, _, h⟩ := l
  obtain ⟨m0, mem, it, rfl | rfl⟩ := tree_mem l' h
  · exact ⟨(t.2 _).mp (sub.mem mem), it⟩
  · cases bx

/-! ## One scene

    Somebody makes a box, somebody puts a letter into it, and somebody deletes the box, not having seen the letter. -/
section
variable (u v w : Who)
def aBox : Record := { typed with who := u }
def aLine : Record := { inside with who := v }
def aCut : Record := { deletes 3 ⟨1, 0⟩ with who := w }
/-- Whoever made one of these three. `may` and `recalls` are left open. -/
def cutBox (may : Record → Right → Prop) (recalls : Who → Prop) : Scene :=
  { there := (· ∈ [aBox u, aLine v, aCut w]), ok := (· ∈ [aBox u, aLine v, aCut w]), once := fun _ => True, shut := fun _ _ => False, past := fun _ _ => False, recalls, knew := fun _ _ => False, may }
variable {u v w} {may : Record → Right → Prop} {recalls : Who → Prop}
theorem cutBox_flat : Flat0 (cutBox u v w may recalls) [aBox u, aLine v, aCut w] := ⟨fun _ => .rfl, fun _ => .rfl, fun _ _ => id, fun _ _ => id, by show [1, 2, 3].Nodup; decide⟩
theorem three {r : Record} (m : r ∈ [aBox u, aLine v, aCut w]) : r = aBox u ∨ r = aLine v ∨ r = aCut w := by simpa using m
theorem three_did {r : Record} {n : Nat} {e : Effect} (m : r ∈ [aBox u, aLine v, aCut w]) (g : r.effects[n]? = some e) :
    n = 0 ∧ (r = aBox u ∧ e = { does := .make 0 {} [5] } ∨ r = aLine v ∧ e = { does := .make 0 { box := some ⟨1, 0⟩ } } ∨ r = aCut w ∧ e = { does := .hide { these := [⟨1, 0⟩] } }) := by
  rcases three m with rfl | rfl | rfl <;> (cases n with | zero => cases g; simp | succ n => cases g)
theorem cutBox_still : still_ [aBox u, aLine v, aCut w] = true := rfl
theorem cutBox_put1 : Put [aBox u, aLine v, aCut w] ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := put_of (r := aBox u) (n := 0) (.head _) rfl rfl
theorem cutBox_put2 : Put [aBox u, aLine v, aCut w] ⟨⟨2, 0⟩, ⟨2, 0⟩, { box := some ⟨1, 0⟩ }, 0, [], true⟩ := put_of (r := aLine v) (n := 0) (.tail _ (.head _)) rfl rfl
theorem cutBox_puts {m : Putting} (p : Put [aBox u, aLine v, aCut w] m) : m = ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ ∨ m = ⟨⟨2, 0⟩, ⟨2, 0⟩, { box := some ⟨1, 0⟩ }, 0, [], true⟩ := by
  obtain ⟨r, mr, n, e, k, l, g, d, eq⟩ := p
  obtain ⟨rfl, ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩⟩ := three_did mr g
  · injection d with _ q _; rw [← q] at eq; exact .inl eq
  · injection d with _ q _; rw [← q] at eq; exact .inr eq
  · cases d
theorem cutBox_in : In1 K (cutBox u v w may recalls) ⟨2, 0⟩ ⟨1, 0⟩ := .here _ _ _ ((cutBox_flat.lies1 cutBox_still).mpr ⟨cutBox_put2, rfl⟩) rfl
theorem cutBox_in1 {x z : Id} (i : In1 K (cutBox u v w may recalls) x z) : x = ⟨2, 0⟩ ∧ z = ⟨1, 0⟩ := by
  have low : ∀ {x m z}, Lies1 K (cutBox u v w may recalls) x m → m.spot.box = some z → x = ⟨2, 0⟩ ∧ z = ⟨1, 0⟩ := fun l bx => by
    have ⟨p, e⟩ := (cutBox_flat.lies1 cutBox_still).mp l
    rcases cutBox_puts p with rfl | rfl
    · cases bx
    · cases bx; exact ⟨e.symm, rfl⟩
  induction i with
  | here _ _ _ l bx => exact low l bx
  | up _ _ _ _ l bx _ ih => have e1 := (low l bx).2; have e2 := ih.1; rw [e1] at e2; cases e2
/-- The one deletion covers the box, and nothing else is covered, in any scene with these records. -/
theorem cutBox_covers {W : Scene} (there : ∀ r, W.there r → r ∈ [aBox u, aLine v, aCut w]) {how : Scope → Does} (h : how = .hide ∨ how = .erase) {d i : Id} (cv : Covers K o W how d i) : how = .hide ∧ d = ⟨3, 0⟩ ∧ i = ⟨1, 0⟩ := by
  obtain ⟨r, n, e, s, eq, did, ho, cv⟩ := cv
  obtain ⟨rfl, ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩⟩ := three_did (there r did.1) did.2.2.1 <;> rcases h with rfl | rfl <;> cases ho
  refine ⟨rfl, eq, ?_⟩
  rcases cv with m | ⟨_, m, _⟩ | ⟨_, _, m, _⟩ | ⟨_, m, _⟩
  · exact List.mem_singleton.mp m
  · cases m
  · cases m
  · cases m
end

/-! ## Whatever somebody new does counts for what shows

    Going by all that counts, and by nothing else, was the rule until somebody found the hole. **A box was deleted, and Dana, who comes late, may not look at what was deleted. She signs a record that puts a line into it.** The kind of the box says
    that new work saves it. So the box is there again, with its title and all else that was in it, for her to read. No record of hers is wrong. -/

theorem stays_breaks_SECRET_12 (saves : (K 0).put ≠ .nothing) : ¬ SECRET_12_ K o (Stays K o) := fun line => by
  let may : Record → Right → Prop := fun _ _ => True
  let recalls : Who → Prop := (· = 0)
  let c := cutBox 0 5 0 may recalls
  have pl : Flat0 c [aBox 0, aLine 5, aCut 0] := cutBox_flat
  have there : ∀ r, c.there r → r ∈ [aBox 0, aLine 5, aCut 0] := fun _ => id
  have cuts : ∀ {d z}, Cuts K o c d z → d = ⟨3, 0⟩ ∧ z = ⟨1, 0⟩ := fun h => (cutBox_covers there (.inl rfl) h.1).2
  have none_ : ∀ z, ¬ In K o c ⟨1, 0⟩ z := fun z w => by
    obtain ⟨m, x, l, bx⟩ := w.first_
    have ⟨p, e⟩ := (pl.lies cutBox_still).mp l
    rcases cutBox_puts p with rfl | rfl
    · cases bx
    · cases e
  have unseen : ¬ SeenBy c ⟨3, 0⟩ ⟨2, 0⟩ := fun ⟨r, e, da, hr, g, se⟩ => by
    rcases three (there r hr) with rfl | rfl | rfl
    · cases da
    · cases da
    · cases g; rcases se with m | ⟨s, h | h, m⟩
      · cases m
      · cases h; cases List.mem_singleton.mp m
      · cases h
  -- Going by all that counts, the line saves the box.
  have stays : Stays K o c ⟨1, 0⟩ := by
    have here : ∃ m, Lies K o c ⟨1, 0⟩ m := ⟨_, (pl.lies cutBox_still).mpr ⟨cutBox_put1, rfl⟩⟩
    refine ⟨here, fun b hb => ?_⟩
    rcases hb with rfl | h
    · refine ⟨here, fun d h => absurd (congrFun (cutBox_covers there (.inr rfl) h.1).1 {}) nofun, .inr (.inr ⟨⟨⟨2, 0⟩, .new _ _ ⟨_, ⟨1, 0⟩, (pl.puts cutBox_still).mpr cutBox_put2, rfl, rfl, rfl, .inl rfl⟩ cutBox_in (fun d h => ?_) (fun d h => ?_) fun z i1 i2 => ?_⟩, 0,
        ⟨0, aBox 0, 0, _, .head _, rfl, .inl ⟨_, _, rfl, rfl, rfl⟩⟩, .inr ⟨saves, .inl rfl⟩⟩)⟩
      · rw [(cuts h).1]; exact unseen
      · cases (cuts h).2
      · rw [(cutBox_in1 i1).2] at i2; cases (cutBox_in1 i2).1
    · exact (none_ b h).elim
  -- If only those are heard who could have read it, the line is not there.
  have hidden : ∀ W : Scene, (∀ r, W.there r → r ∈ [aBox 0, aLine 5, aCut 0]) → (∀ r, W.ok r ↔ r = aBox 0 ∨ r = aCut 0) → W.there (aBox 0) → W.there (aCut 0) → (∀ r e, r = aBox 0 ∨ r = aCut 0 → ¬ W.shut r e) → (∀ d i, ¬ W.past d i) → (∀ r x, W.may r x) →
      Hides K o W ⟨3, 0⟩ ⟨1, 0⟩ := fun W th ok t1 t3 sh pa ma => by
    have off : ∀ {n e}, ¬ Did W (aLine 5) n e := fun d => by rcases (ok _).mp d.2.1 with e | e <;> exact nomatch congrArg Record.name e
    have does3 : Did W (aCut 0) 0 { does := .hide { these := [⟨1, 0⟩] } } := ⟨t3, (ok _).mpr (.inr rfl), rfl, sh _ _ (.inr rfl)⟩
    have lifted : ∀ d i, ¬ Lifted W d i := fun d i h => h.elim (fun ⟨r, n, e, did, l⟩ => by
      obtain ⟨_, ⟨_, rfl⟩ | ⟨_, rfl⟩ | ⟨_, rfl⟩⟩ := three_did (th r did.1) did.2.2.1 <;> cases l) (pa d i)
    have still : ∀ {i s r n e}, Did W r n e → e.does ≠ .put i s := fun did d => by
      obtain ⟨_, ⟨_, rfl⟩ | ⟨_, rfl⟩ | ⟨_, rfl⟩⟩ := three_did (th _ did.1) did.2.2.1 <;> cases d
    -- Nothing lies in the line itself, so nothing keeps it.
    have used : ∀ {b}, Used K W b → b ≠ ⟨2, 0⟩ := fun u => by
      induction u with
      | here r n e s b did at_ box =>
        rintro rfl
        obtain ⟨_, ⟨_, rfl⟩ | ⟨_, rfl⟩ | ⟨_, rfl⟩⟩ := three_did (th r did.1) did.2.2.1 <;> cases at_ <;> cases box
      | up r n e k s l b is does made box _ _ _ _ =>
        rintro rfl
        obtain ⟨_, ⟨_, rfl⟩ | ⟨_, rfl⟩ | ⟨_, rfl⟩⟩ := three_did (th r is) does <;> cases made <;> cases box
    -- And so no line was ever put anywhere.
    have boxless : ∀ {m b}, Puts K W m → m.spot.box = some b → False := fun {m b} p bx => by
      rcases p with ⟨⟨r, n, e, _, _, _, _, h⟩, _⟩ | ⟨⟨r, n, e, _, _, _, _, d, did⟩, _⟩
      · have t : W.there r ∧ r.effects[n]? = some e := by
          rcases h with ⟨_, _, _, _, h | h⟩ | ⟨_, _, _, _, h⟩
          · exact ⟨h.1, h.2.2.1⟩
          · exact ⟨h.1, h.2.1⟩
          · exact ⟨h.1, h.2.2.1⟩
        obtain ⟨rfl, ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩⟩ := three_did (th r t.1) t.2
        · rcases h with ⟨_, _, d, _⟩ | ⟨_, d, _⟩
          · injection d with _ q _; rw [← q] at bx; cases bx
          · cases d
        · rcases h with ⟨_, _, _, _, h | ⟨_, _, _, _, us⟩⟩ | ⟨_, d, _⟩
          · exact off h
          · exact used us rfl
          · cases d
        · rcases h with ⟨_, _, d, _⟩ | ⟨_, d, _⟩ <;> cases d
      · exact still did d
    have cut : Cuts K o W ⟨3, 0⟩ ⟨1, 0⟩ := ⟨⟨aCut 0, 0, _, _, rfl, does3, rfl, .inl (.head _)⟩, lifted _ _, fun r hr _ => .inl (ma r _)⟩
    refine ⟨⟨1, 0⟩, .inl rfl, cut, ?_⟩
    rintro (h | ⟨_, m, _, _, p, _, f, _⟩ | ⟨⟨y, sv⟩, _⟩)
    · exact h _ cut
    · rcases p with p | ⟨⟨r, n, e, _, _, _, _, d, did⟩, _⟩
      · obtain ⟨_, _, _, _, _, _, f', _⟩ := p.1; rw [f'] at f; cases f
      · exact still did d
    · cases sv with | new _ _ _ in_ =>
      obtain ⟨z, m, lz, bx⟩ := in_.last; exact boxless (lain lz bx).1 bx
  have could : ∀ d, d = (⟨3, 0⟩ : Id) → ∀ r, r ∈ [aBox 0, aLine 5, aCut 0] ∧ CouldRead c r.who d ↔ r = aBox 0 ∨ r = aCut 0 := fun d e r => by
    subst e; constructor
    · rintro ⟨m, cr⟩
      rcases three m with rfl | rfl | rfl
      · exact .inl rfl
      · rcases cr with h | h | ⟨r, hr, n, w⟩
        · cases h
        · exact h.elim
        · rcases three (there r hr) with rfl | rfl | rfl
          · cases n
          · cases n
          · cases w
      · exact .inr rfl
    · rintro (rfl | rfl)
      · exact ⟨.head _, .inl rfl⟩
      · exact ⟨.tail _ (.tail _ (.head _)), .inl rfl⟩
  refine line c ⟨3, 0⟩ ⟨1, 0⟩ ⟨1, 0⟩ (.inl rfl) (.inl ⟨?_, ?_⟩) stays
  · exact hidden (c.readers ⟨3, 0⟩) there (could _ rfl) (.head _) (.tail _ (.tail _ (.head _))) (fun _ _ _ => id) (fun _ _ => id) fun _ _ => trivial
  · refine hidden (c.world (HadRead K o c ⟨1, 0⟩ ⟨3, 0⟩)) there (fun r => ⟨fun ⟨m, hr⟩ => ?_, fun h => ⟨((could _ rfl r).mpr h).1, .inl ((could _ rfl r).mpr h).2⟩⟩) (.head _) (.tail _ (.tail _ (.head _))) (fun _ _ _ => id) (fun _ _ => id) fun _ _ => trivial
    rcases hr with cr | ⟨d', cr, no⟩
    · exact (could _ rfl r).mp ⟨m, cr⟩
    · rcases three m with rfl | rfl | rfl
      · exact .inl rfl
      · -- Dana could have read before her own line, and that is no deletion.
        refine (no ?_).elim
        have d2 : d'.act = 2 := by
          rcases cr with h | h | ⟨r, hr, n, w⟩
          · cases h
          · exact h.elim
          · rcases three (there r hr) with rfl | rfl | rfl
            · cases w
            · exact n.symm
            · cases w
        exact hidden ((c.readers ⟨3, 0⟩).without d') there (could _ rfl) (.head _) (.tail _ (.tail _ (.head _))) (fun r e ne h => h.elim id fun ⟨n, q, g⟩ => by
          have := congrArg Id.act q; rw [d2] at this; rcases ne with rfl | rfl <;> cases this) (fun _ _ => id) fun _ _ => trivial
      · exact .inr rfl

/-! ## Whoever may delete their own box takes what others put into it

    Dave may only add things. He deletes a box of his own, and **with it goes what Alice wrote in it**, although he may not touch that. -/

theorem anybodyCuts_breaks_RIGHTS_1 : ¬ RIGHTS_1_ K (fun c d i => Covers K o c .hide d i ∧ ¬ Lifted c d i) (Wipes K o) := fun line => by
  let c := cutBox 5 0 5 (fun r _ => r.who = 0) (fun _ => True)
  have pl : Flat0 c [aBox 5, aLine 0, aCut 5] := cutBox_flat
  exact (line c (aCut 5) 0 ⟨1, 0⟩ ⟨2, 0⟩ 0 0 (.tail _ (.tail _ (.head _))) (fun _ => (by decide : (5 : Nat) ≠ 0)) cutBox_in ⟨aLine 0, 0, _, .tail _ (.head _), rfl, .inl ⟨_, _, rfl, rfl, rfl⟩⟩ (by decide : (0 : Nat) ≠ 5)).1
    ⟨⟨aCut 5, 0, _, _, rfl, pl.did.mpr ⟨.tail _ (.tail _ (.head _)), rfl⟩, rfl, .inl (.head _)⟩, pl.lifted cutBox_still⟩

/-! ## A ban that lets through what came meanwhile, and a removal that takes too much

    Two lines with the label 7 lie in a box. The author of the second had not heard of the ban, and the author of the ban had not seen that line. -/

def labelled (n : Name) : Record := { name := n, who := 0, body := .does [{ does := .make 0 { box := some ⟨1, 0⟩ }, label := some 7 }] }
def ban (s : Scope) : Record := { name := 3, who := 0, body := .does [{ does := .hide s }] }
def banBox (s : Scope) : Scene :=
  { there := (· ∈ [typed, labelled 2, ban s, labelled 4]), ok := (· ∈ [typed, labelled 2, ban s, labelled 4]), once := fun _ => True, shut := fun _ _ => False, past := fun _ _ => False, recalls := fun _ => True,
    knew := fun _ _ => False, may := fun _ _ => True }
theorem banBox_flat {s} : Flat0 (banBox s) [typed, labelled 2, ban s, labelled 4] := ⟨fun _ => .rfl, fun _ => .rfl, fun _ _ => id, fun _ _ => id, by show [1, 2, 3, 4].Nodup; decide⟩
theorem banBox_did {s : Scope} {r : Record} {n : Nat} {e : Effect} (m : r ∈ [typed, labelled 2, ban s, labelled 4]) (g : r.effects[n]? = some e) :
    n = 0 ∧ (r = typed ∧ e = { does := .make 0 {} [5] } ∨ (r = labelled 2 ∨ r = labelled 4) ∧ e = { does := .make 0 { box := some ⟨1, 0⟩ }, label := some 7 } ∨ r = ban s ∧ e = { does := .hide s }) := by
  have : r = typed ∨ r = labelled 2 ∨ r = ban s ∨ r = labelled 4 := by simpa using m
  rcases this with rfl | rfl | rfl | rfl <;> (cases n with | zero => cases g; simp | succ n => cases g)
theorem banBox_thing {s : Scope} : OneThing (banBox s).there := fun i w k w' k' ⟨r, n, e, hr, g, d⟩ ⟨r', n', e', hr', g', d'⟩ => by
  have all : ∀ {r n e w k}, r ∈ [typed, labelled 2, ban s, labelled 4] → r.effects[n]? = some e → (∃ at_ l, e.does = .make k at_ l ∧ i = ⟨r.name, n⟩ ∧ w = r.who) ∨ (∃ b at_, e.does = .bring b at_ ∧ i = b.id ∧ w = b.maker ∧ k = b.kind ∧ b.fits = true) → w = 0 ∧ k = 0 :=
    fun {r n e w k} m g d => by
      obtain ⟨_, ⟨rfl, rfl⟩ | ⟨h, rfl⟩ | ⟨_, rfl⟩⟩ := banBox_did m g
      · rcases d with ⟨_, _, d, _, w⟩ | ⟨_, _, d, _⟩ <;> cases d; exact ⟨w, rfl⟩
      · rcases d with ⟨_, _, d, _, w⟩ | ⟨_, _, d, _⟩ <;> cases d; exact ⟨by rcases h with rfl | rfl <;> exact w, rfl⟩
      · rcases d with ⟨_, _, d, _, w⟩ | ⟨_, _, d, _⟩ <;> cases d
  have x := all hr g d; have y := all hr' g' d'
  exact ⟨x.1.trans y.1.symm, x.2.trans y.2.symm⟩
theorem banBox_same {s : Scope} : SameLabel (banBox s) ⟨2, 0⟩ ⟨4, 0⟩ := ⟨labelled 2, 0, _, _, labelled 4, 0, _, _, 7, rfl, rfl, .tail _ (.head _), .tail _ (.tail _ (.tail _ (.head _))), rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩
theorem banBox_kind {s : Scope} : KindOf (banBox s) ⟨4, 0⟩ 0 := ⟨0, labelled 4, 0, _, .tail _ (.tail _ (.tail _ (.head _))), rfl, .inl ⟨_, _, rfl, rfl, rfl⟩⟩
theorem banBox_one {s : Scope} : ∀ r', (banBox s).there r' → r'.name = (ban s).name → r' = ban s := fun r' m e => by
  have : r' = typed ∨ r' = labelled 2 ∨ r' = ban s ∨ r' = labelled 4 := by simpa using (show r' ∈ [typed, labelled 2, ban s, labelled 4] from m)
  rcases this with rfl | rfl | rfl | rfl <;> first | rfl | cases e
/-- **It hides only what a deletion names.** So whoever adds something while its label is being banned gets round the ban. -/
theorem onlyNamed_breaks_SET_2 (put : (K 0).put = .nothing) (moved : (K 0).moved = false) : ¬ SET_2_ K (fun c i => (∃ m, Lies K o c i m) ∧ ∀ r n e s, Did c r n e → e.does = .hide s → i ∉ s.these) (Covers K o · .hide) := fun line => by
  let s : Scope := { alike := [⟨2, 0⟩] }
  have pl : Flat0 (banBox s) [typed, labelled 2, ban s, labelled 4] := banBox_flat
  have st : still_ [typed, labelled 2, ban s, labelled 4] = true := rfl
  have did : Did (banBox s) (ban s) 0 { does := .hide s } := pl.did.mpr ⟨.tail _ (.tail _ (.head _)), rfl⟩
  refine (line (banBox s) (ban s) 0 _ s ⟨2, 0⟩ ⟨4, 0⟩ 0 banBox_thing banBox_one did rfl banBox_kind put moved).1 trivial (.head _) banBox_same (fun k => ?_) (pl.lifted st)
    ⟨⟨_, (pl.lies st).mpr ⟨put_of (r := labelled 4) (n := 0) (.tail _ (.tail _ (.tail _ (.head _)))) rfl rfl, rfl⟩⟩, fun r n e s' did d => ?_⟩
  · have none_ : ∀ r, (banBox s).there r → r.saw = [] := fun r m => by
      have : r = typed ∨ r = labelled 2 ∨ r = ban s ∨ r = labelled 4 := by simpa using (show r ∈ [typed, labelled 2, ban s, labelled 4] from m)
      rcases this with rfl | rfl | rfl | rfl <;> rfl
    generalize (⟨4, 0⟩ : Id).act = q at k; cases k with
    | saw r _ m d => rw [none_ r m] at d; cases d
    | through r _ _ m d => rw [none_ r m] at d; cases d
  · obtain ⟨_, ⟨_, rfl⟩ | ⟨_, rfl⟩ | ⟨_, rfl⟩⟩ := banBox_did ((pl.there _).mp did.1) did.2.2.1 <;> cases d
    exact fun m => nomatch m
/-- **It takes all that has the same label**, also where the removal lists only what its author saw. So what somebody adds again meanwhile is gone. -/
theorem allAlike_breaks_SET_2 (put : (K 0).put = .nothing) (moved : (K 0).moved = false) : ¬ SET_2_ K (OnView K o) (fun c d i => Covers K o c .hide d i ∨ ∃ j, Covers K o c .hide d j ∧ SameLabel c j i) := fun line => by
  let s : Scope := { these := [⟨2, 0⟩] }
  have pl : Flat0 (banBox s) [typed, labelled 2, ban s, labelled 4] := banBox_flat
  have did : Did (banBox s) (ban s) 0 { does := .hide s } := pl.did.mpr ⟨.tail _ (.tail _ (.head _)), rfl⟩
  have := (line (banBox s) (ban s) 0 _ s ⟨2, 0⟩ ⟨4, 0⟩ 0 banBox_thing banBox_one did rfl banBox_kind put moved).2 rfl rfl rfl ⟨4, 0⟩ (.inr ⟨⟨2, 0⟩, ⟨ban s, 0, _, s, rfl, did, rfl, .inl (.head _)⟩, banBox_same⟩)
  cases List.mem_singleton.mp this

/-! ## A list that was once cleared swallows every old card that is moved into it

    Alice clears the list "Today", with whatever others are putting there meanwhile. A week later she drags an old card into it, knowing that she had cleared it. **It is gone at once, and no way of moving it helps**, if a clearing leaves alone only what was *made*
    by somebody who had heard of it, and not what was put there by them. That was the rule until somebody attacked it. -/
def sweep : Record := { name := 3, who := 0, body := .does [{ does := .hide { within := [⟨2, 0⟩] } }] }

section
variable {c : Scene} {r : Record} {e : Effect} {at_ : Spot} (hT : ∀ x, c.there x ↔ x = typed ∨ x = typed2 ∨ x = sweep ∨ x = r) (ok : ∀ x, c.there x → c.ok x) (shut : ∀ x e, ¬ c.shut x e)
  (name : r.name = 9) (eff : r.effects = [e]) (does : e.does = .put ⟨1, 0⟩ at_) (box : at_.box = some ⟨2, 0⟩)
include hT ok shut name eff does box

/-- The card lies in the list, whatever number and place the move gives it. -/
theorem swept_lies : Lies1 K c ⟨1, 0⟩ ⟨⟨9, 0⟩, ⟨1, 0⟩, at_, r.line, e.saw, false⟩ := by
  let P1 : Putting := ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩
  let P2 : Putting := ⟨⟨2, 0⟩, ⟨2, 0⟩, {}, 0, [], true⟩
  let P9 : Putting := ⟨⟨9, 0⟩, ⟨1, 0⟩, at_, r.line, e.saw, false⟩
  have effs : ∀ {x : Record} {n : Nat} {f : Effect}, c.there x → x.effects[n]? = some f → n = 0 ∧ (x = typed ∧ f = { does := .make 0 {} [5] } ∨ x = typed2 ∧ f = { does := .make 0 {} [5] } ∨
      x = sweep ∧ f = { does := .hide { within := [⟨2, 0⟩] } } ∨ x = r ∧ f = e) := fun {x n f} t g => by
    rcases (hT x).mp t with rfl | rfl | rfl | rfl
    · cases n with | zero => cases g; exact ⟨rfl, .inl ⟨rfl, rfl⟩⟩ | succ n => cases g
    · cases n with | zero => cases g; exact ⟨rfl, .inr (.inl ⟨rfl, rfl⟩)⟩ | succ n => cases g
    · cases n with | zero => cases g; exact ⟨rfl, .inr (.inr (.inl ⟨rfl, rfl⟩))⟩ | succ n => cases g
    · rw [eff] at g; cases n with | zero => cases g; exact ⟨rfl, .inr (.inr (.inr ⟨rfl, rfl⟩))⟩ | succ n => cases g
  have did : ∀ {x n f}, c.there x → x.effects[n]? = some f → Did c x n f := fun t g => ⟨t, ok _ t, g, shut _ _⟩
  have d1 : Did c typed 0 { does := .make 0 {} [5] } := did ((hT _).mpr (.inl rfl)) rfl
  have d2 : Did c typed2 0 { does := .make 0 {} [5] } := did ((hT _).mpr (.inr (.inl rfl))) rfl
  have d9 : Did c r 0 e := did ((hT _).mpr (.inr (.inr (.inr rfl)))) (by rw [eff]; rfl)
  have made : ∀ {m}, Made K c m → m = P1 ∨ m = P2 := fun {m} ⟨x, n, f, a1, l1, s1, f1, d⟩ => by
    obtain ⟨na, ni, ns, nl, nw, nf⟩ := m; dsimp only at a1 l1 s1 f1 d
    rcases d with ⟨_, _, d, it, h⟩ | ⟨b', d, _, _, h⟩
    · obtain ⟨rfl, ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩⟩ := effs (h.elim (·.1) (·.1)) (h.elim (·.2.2.1) (·.2.1))
      · cases d; rw [a1, l1, s1, f1, it]; exact .inl rfl
      · cases d; rw [a1, l1, s1, f1, it]; exact .inr rfl
      · cases d
      · rw [does] at d; cases d
    · obtain ⟨rfl, ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩⟩ := effs h.1 h.2.2.1
      · cases d
      · cases d
      · cases d
      · rw [does] at d; cases d
  have mk1 : Makes K c P1 := ⟨⟨typed, 0, _, rfl, rfl, rfl, rfl, .inl ⟨0, [5], rfl, rfl, .inl d1⟩⟩, fun n hn e => (made hn).imp id fun q => by rw [q] at e; cases e⟩
  have mk2 : Makes K c P2 := ⟨⟨typed2, 0, _, rfl, rfl, rfl, rfl, .inl ⟨0, [5], rfl, rfl, .inl d2⟩⟩, fun n hn e => (made hn).elim (fun q => by rw [q] at e; cases e) .inl⟩
  have p9 : Puts K c P9 := .inr ⟨⟨r, 0, e, by rw [name], rfl, rfl, rfl, does, d9⟩, P1, mk1, rfl⟩
  have puts : ∀ {m}, Puts K c m ↔ m = P1 ∨ m = P2 ∨ m = P9 := fun {m} => by
    constructor
    · rintro (h | ⟨⟨x, n, f, a1, l1, s1, f1, d, dd⟩, _⟩)
      · exact (made h.1).imp id .inl
      · obtain ⟨na, ni, ns, nl, nw, nf⟩ := m; dsimp only at a1 l1 s1 f1 d
        obtain ⟨rfl, ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩⟩ := effs dd.1 dd.2.2.1
        · cases d
        · cases d
        · cases d
        · rw [does] at d; cases d; rw [a1, l1, s1, f1, name]; exact .inr (.inr rfl)
    · rintro (rfl | rfl | rfl)
      · exact .inl mk1
      · exact .inl mk2
      · exact p9
  have low : ∀ n, n < 9 → Earlier (0, ⟨n, 0⟩) (r.line, ⟨9, 0⟩) := fun n lt => (Nat.eq_zero_or_pos r.line).elim (fun z => .inr ⟨z.symm, .inl lt⟩) .inl
  have turn : InTurn K c [P1, P2, P9] := by
    refine ⟨?_, fun m => ?_⟩
    · refine List.pairwise_cons.mpr ⟨fun m i => ?_, List.pairwise_cons.mpr ⟨fun m i => ?_, List.pairwise_singleton _ _⟩⟩
      · rcases List.mem_cons.mp i with rfl | i
        · exact .inr ⟨rfl, .inl (by decide : (1 : Nat) < 2)⟩
        · cases List.mem_singleton.mp i; exact low 1 (by decide)
      · cases List.mem_singleton.mp i; exact low 2 (by decide)
    · rw [puts]; simp
  have none_ : ∀ m, ¬ Undone c m := fun m ⟨_, x, n, f, s, d, hd, i, _⟩ => by
    obtain ⟨_, ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩⟩ := effs d.1 d.2.2.1
    · cases hd
    · cases hd
    · cases hd; cases i
    · rw [does] at hd; cases hd
  refine ⟨_, _, turn, .refl _, fun m => ⟨fun i => ⟨i, none_ m⟩, And.left⟩, ?_⟩
  have s1 : putIn never (fun _ => none) P1 = fun i => if i = (⟨1, 0⟩ : Id) then some P1 else none := by
    unfold putIn; rw [ite_eq_right (by rintro ⟨b, _, h, _⟩; cases h)]
  have s2 : putIn never (fun i => if i = (⟨1, 0⟩ : Id) then some P1 else none) P2 = fun i => if i = (⟨2, 0⟩ : Id) then some P2 else if i = (⟨1, 0⟩ : Id) then some P1 else none := by
    unfold putIn; rw [ite_eq_right (by rintro ⟨b, _, h, _⟩; cases h)]
  show ([P1, P2, P9].foldl (putIn never) fun _ => none) ⟨1, 0⟩ = some P9
  simp only [List.foldl_cons, List.foldl_nil, s1, s2]
  unfold putIn
  rw [ite_eq_right]
  · exact ite_eq_left rfl
  · rintro ⟨b, k, h, u⟩
    have : b = ⟨2, 0⟩ := by have h : at_.box = some b := h; rw [box] at h; cases h; rfl
    subst this
    cases k with
    | zero => cases u
    | succ k => simp [up, boxOf, P2] at u
end
/-- As the rule was: it goes by whoever made the thing. -/
def CoversByMaker (K : Nat → Kind) (how : Scope → Does) (c : Scene) (d i : Id) : Prop := ∃ r n e s, d = ⟨r.name, n⟩ ∧ Did c r n e ∧ e.does = how s ∧ (i ∈ s.these ∨ ¬ KnewOf c i.act r.name ∧ ∃ b ∈ s.within, In1 K c i b)
def dragged : Record := { name := 9, who := 0, line := 1, above := some 1, body := .does [{ does := .put ⟨1, 0⟩ { box := some ⟨2, 0⟩ }, saw := [⟨1, 0⟩, ⟨3, 0⟩] }] }
def sweptBox : Scene :=
  { there := fun x => x = typed ∨ x = typed2 ∨ x = sweep ∨ x = dragged, ok := fun _ => True, once := fun _ => True, shut := fun _ _ => False, past := fun _ _ => False, recalls := fun _ => True, knew := fun _ _ => False, may := fun _ _ => True }
theorem byMaker_breaks_TYPE_12 : ¬ TYPE_12_ K (CoversByMaker K) := fun line => by
  have lies := swept_lies (K := K) (c := sweptBox) (r := dragged) (e := { does := .put ⟨1, 0⟩ { box := some ⟨2, 0⟩ }, saw := [⟨1, 0⟩, ⟨3, 0⟩] }) (at_ := { box := some ⟨2, 0⟩ }) (fun _ => .rfl) (fun _ _ => trivial) (fun _ _ => id) rfl rfl rfl rfl
  have new : ¬ KnewOf sweptBox 1 3 := fun k => by
    have none_ : ∀ r, sweptBox.there r → r.name = 1 → r.saw = [] := fun r m e => by rcases m with rfl | rfl | rfl | rfl <;> first | rfl | cases e
    generalize q : (1 : Nat) = n at k; cases k with
    | saw r _ m d => rw [none_ r m q.symm] at d; cases d
    | through r _ _ m d => rw [none_ r m q.symm] at d; cases d
  have t3 : sweptBox.there sweep := .inr (.inr (.inl rfl))
  rcases line sweptBox sweep 0 _ { within := [⟨2, 0⟩] } ⟨1, 0⟩ .hide (fun r' m e => by rcases m with rfl | rfl | rfl | rfl <;> first | rfl | cases e) rfl (.inl rfl) rfl
    ⟨sweep, 0, _, _, rfl, ⟨t3, trivial, rfl, id⟩, rfl, .inr ⟨new, ⟨2, 0⟩, .head _, .here _ _ _ lies rfl⟩⟩ with m | ⟨_, m, _⟩ | ⟨m, l, no, _⟩
  · cases m
  · cases m
  · have := one_place l lies; subst this
    exact no (.saw dragged 3 (.inr (.inr (.inr rfl))) (.tail _ (.head _)))
end Ecrdt.One
