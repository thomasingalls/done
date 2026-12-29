import World
/-! What one person's work shows, worked out. Things are made in things, and some are deleted or erased. Nothing was moved yet. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing} {J : List Fact → Part → Record → Verdict}

/-- A scene with these acts and no others. All of them count. -/
structure Flat0 (c : Scene) (T : List Record) : Prop where
  there : ∀ r, c.there r ↔ r ∈ T
  ok : ∀ r, c.ok r ↔ r ∈ T
  shut : ∀ r e, ¬ c.shut r e
  past : ∀ d i, ¬ c.past d i
  own : (T.map (·.name)).Nodup
/-- And whoever made one may do everything, and could have read anything. -/
structure Flat (c : Scene) (T : List Record) : Prop extends Flat0 c T where
  could : ∀ r ∈ T, ∀ d, CouldRead c r.who d
  may : ∀ r ∈ T, ∀ x, c.may r x
section
variable {h : List Fact} {p : Part} (al : soloActs h p = true) (law : a.Lawful) (b : Begins a)
include al law b
/-- Whatever library lets just these count shows just that. -/
theorem plain_of {k : List Fact} (sa : Same k h) {ok : Record → Prop} (is : ∀ r, ok r ↔ r ∈ actsOf h) : Flat (sceneWith a k p ok) (actsOf h) := by
  have ag := sa.agree p
  have at_ : At k p = At h p := congrArg Stage.there (stage_eq law ag)
  refine ⟨⟨fun r => ?_, is, fun r e ⟨_, _, _, ⟨_, s⟩, _⟩ => ?_, fun d i => ?_, (List.filter_sublist.map _).nodup (am_ (al_ al).1).2.1⟩, fun r m d => .inl ?_, fun r m x => ?_⟩
  · show At k p r ↔ _; rw [at_]; exact al_at al
  · have s := s.1.1; rw [stage_eq law ag] at s; exact al_silent al law s
  · rintro ⟨y, n, e, x, _, _, _, _, hx, _, bad, _⟩
    have ag : Agree p (asHeard y k) h := fun f u => by
      refine Iff.trans ?_ (sa f); unfold asHeard; rw [List.mem_filter]; refine and_iff_left_of_imp fun mf => ?_
      cases f with
      | record r => exact Bool.or_eq_true _ _ |>.mpr (.inl (by rw [decide_eq_false ((al_ al).2.1 r ⟨(sa _).mp mf, u.1⟩).1]; rfl))
      | _ => rfl
    rw [stage_eq law ag] at bad; rw [at_] at hx; exact not_both bad (al_good al law b ((al_at al).mp hx))
  · show a.now k r.who p .recall
    rw [(am_is (al_ al).1 m).who]; exact (((law.near ag).2.2 0).2 .recall).mpr (b.now (am_still (al_ al).1) p .recall)
  · show (stage a k p).may r x
    rw [stage_eq law ag]; exact ⟨(am_is (al_ al).1 m).part, b.may (am_still (al_ al).1) (am_is (al_ al).1 m).who x⟩
theorem al_plain (ok : ∀ r ∈ actsOf h, J h p r = .accepted) : Flat (sceneBy a J h p) (actsOf h) :=
  plain_of al law b (fun _ => .rfl) fun r => ⟨fun x => (al_at al).mp x.1, fun m => ⟨(al_at al).mpr m, ok r m⟩⟩
theorem al_plain_right : Flat (sceneBy a (right_ a) h p) (actsOf h) := al_plain al law b fun _ m => al_right al law b m
end

/-- Nothing but making, deleting and erasing, and whatever is made in something is made after it. -/
def still_ (T : List Record) : Bool := T.all fun r => r.effects.all fun e => match e.does with
  | .make _ s _ => s.box.all fun b => Nat.blt b.act r.name
  | .hide _ | .erase _ => true
  | _ => false
/-- This was made by one of these. -/
def Put (T : List Record) (m : Putting) : Prop := ∃ r ∈ T, ∃ n e k l, r.effects[n]? = some e ∧ e.does = .make k m.spot l ∧ m = ⟨⟨r.name, n⟩, ⟨r.name, n⟩, m.spot, r.line, e.saw, true⟩

/-- Where no thing goes into something that lies in it, every putting can be carried out. If each thing is put once, the tree is just the list. -/
theorem tree_free {sk : Tree → Putting → Prop} (rank : Id → Nat) (l : List Putting) (deep : ∀ m ∈ l, ∀ b, m.spot.box = some b → rank b < rank m.item) (once : l.Pairwise fun m n => m.item ≠ n.item)
    (i : Id) (m : Putting) : treeOf sk l i = some m ↔ m ∈ l ∧ m.item = i := by
  have go : ∀ (l : List Putting) (t : Tree), (∀ m ∈ l, ∀ b, m.spot.box = some b → rank b < rank m.item) → l.Pairwise (fun m n => m.item ≠ n.item) → (∀ i m, t i = some m → m.item = i) →
      (∀ i m b, t i = some m → m.spot.box = some b → rank b < rank i) → (∀ i m, t i = some m → ∀ n ∈ l, n.item ≠ i) → ∀ i m, l.foldl (putIn sk) t i = some m ↔ t i = some m ∨ m ∈ l ∧ m.item = i := by
    intro l; induction l with
    | nil => intro t _ _ _ _ _ i m; simp
    | cons x l ih =>
      intro t deep once name low new i m
      have ⟨apart, once'⟩ := List.pairwise_cons.mp once
      have up_ : ∀ k y z, up (boxOf t) k y = some z → rank z ≤ rank y := by
        intro k; induction k with
        | zero => intro y z e; cases (Option.some.inj e); exact Nat.le_refl _
        | succ k ihk =>
          intro y z e
          simp only [up, boxOf] at e
          cases ty : t y with
          | none => rw [ty] at e; cases e
          | some n =>
            rw [ty] at e; simp only [Option.bind_some] at e
            cases bx : n.spot.box with
            | none => rw [bx] at e; cases e
            | some b => rw [bx] at e; exact Nat.le_of_lt (Nat.lt_of_le_of_lt (ihk b z e) (low y n b ty bx))
      have put : putIn sk t x = fun i => if i = x.item then some x else t i := by
        unfold putIn
        refine ite_eq_right fun ⟨b, k, bx, e⟩ => ?_
        exact absurd (up_ k b _ e) (Nat.not_le.mpr (deep x (.head _) b bx))
      rw [List.foldl_cons, put, ih _ (fun m mm => deep m (.tail _ mm)) once' ?_ ?_ ?_ i m]
      · by_cases e : i = x.item
        · subst e
          simp only [ite_true, Option.some.injEq, List.mem_cons]
          constructor
          · rintro (rfl | ⟨mm, e⟩)
            · exact .inr ⟨.inl rfl, rfl⟩
            · exact absurd e.symm (apart m mm)
          · rintro (t0 | ⟨rfl | mm, e⟩)
            · exact absurd rfl (new _ m t0 x (.head _))
            · exact .inl rfl
            · exact absurd e.symm (apart m mm)
        · simp only [ite_eq_right e, List.mem_cons]
          refine or_congr .rfl (and_congr_left fun mi => ⟨.inr, fun q => q.resolve_left fun q => e (q ▸ mi).symm⟩)
      · intro i m e; split at e
        · cases e; exact (‹i = _›).symm
        · exact name i m e
      · intro i m b e; split at e
        · rename_i q; cases e; subst q; exact deep _ (.head _) b
        · exact low i m b e
      · intro i m e n mn; split at e
        · rename_i q; subst q; exact (apart n mn).symm
        · exact new i m e n (.tail _ mn)
  refine (go l (fun _ => none) deep once (fun _ _ e => nomatch e) (fun _ _ _ e => nomatch e) (fun _ _ e => nomatch e) i m).trans (or_iff_right fun e => nomatch e)

theorem still_kinds {T : List Record} (st : still_ T = true) {r : Record} {n : Nat} {e : Effect} (m : r ∈ T) (g : r.effects[n]? = some e) : (∃ k s l, e.does = .make k s l ∧ ∀ b, s.box = some b → Nat.lt b.act r.name) ∨ (∃ s, e.does = .hide s) ∨ ∃ s, e.does = .erase s := by
  have := List.all_eq_true.mp (List.all_eq_true.mp st r m) e (List.mem_of_getElem? g)
  cases d : e.does with
  | make k s l =>
    refine .inl ⟨k, s, l, rfl, fun b q => ?_⟩; rw [d] at this; dsimp only at this; rw [q] at this; exact Nat.blt_eq.mp (by simpa using this)
  | hide s => exact .inr (.inl ⟨s, rfl⟩)
  | erase s => exact .inr (.inr ⟨s, rfl⟩)
  | _ => rw [d] at this; cases this
section
variable {c : Scene} {T : List Record} (pl : Flat0 c T) (st : still_ T = true)
include pl
theorem Flat0.real : c.Real := ⟨⟨T, fun r => (pl.there r).mp⟩, fun r s x y => same_name pl.own ((pl.there r).mp x) ((pl.there s).mp y)⟩
theorem Flat0.did {r : Record} {n : Nat} {e : Effect} : Did c r n e ↔ r ∈ T ∧ r.effects[n]? = some e :=
  ⟨fun d => ⟨(pl.there r).mp d.1, d.2.2.1⟩, fun ⟨m, g⟩ => ⟨(pl.there r).mpr m, (pl.ok r).mpr m, g, pl.shut r e⟩⟩
theorem Flat0.lifted {d i : Id} (st : still_ T = true) : ¬ Lifted c d i := fun h => h.elim (fun ⟨r, n, e, d, l⟩ => by
  have ⟨m, g⟩ := pl.did.mp d
  have := List.all_eq_true.mp (List.all_eq_true.mp st r m) e (List.mem_of_getElem? g); rw [l] at this; cases this) (pl.past d i)
include st
theorem Flat0.made {m : Putting} : Made K c m ↔ Put T m := by
  constructor
  · rintro ⟨r, n, e, a, l, s, f, h⟩
    have get : r ∈ T ∧ r.effects[n]? = some e := by
      rcases h with ⟨_, _, _, _, h | h⟩ | ⟨_, _, _, _, h⟩
      · exact pl.did.mp h
      · exact ⟨(pl.there r).mp h.1, h.2.1⟩
      · exact pl.did.mp h
    rcases h with ⟨k, ls, d, it, _⟩ | ⟨b, d, _⟩
    · refine ⟨r, get.1, n, e, k, ls, get.2, d, ?_⟩
      obtain ⟨at_, item, spot, line, saw, first⟩ := m; simp only at a l s f it; subst a l s f it; rfl
    · rcases still_kinds st get.1 get.2 with ⟨_, _, _, q, _⟩ | ⟨_, q⟩ | ⟨_, q⟩ <;> rw [q] at d <;> cases d
  · rintro ⟨r, mr, n, e, k, l, g, d, eq⟩
    refine ⟨r, n, e, congrArg Putting.at_ eq, congrArg Putting.line eq, congrArg Putting.saw eq, congrArg Putting.first eq, .inl ⟨k, l, d, congrArg Putting.item eq, .inl (pl.did.mpr ⟨mr, g⟩)⟩⟩
omit st in
theorem Flat0.put_one {m n : Putting} (x : Put T m) (y : Put T n) (e : m.item = n.item) : m = n := by
  obtain ⟨r, mr, i, f, k, l, g, d, eq⟩ := x; obtain ⟨r', mr', i', f', k', l', g', d', eq'⟩ := y
  rw [eq, eq'] at e
  obtain ⟨e1, e2⟩ := Id.mk.injEq _ _ _ _ ▸ e
  cases same_name pl.own mr mr' e1; subst e2; rw [g] at g'; cases g'; rw [d] at d'; injection d' with _ sp _
  rw [eq, eq', sp]
theorem Flat0.makes {m : Putting} : Makes K c m ↔ Put T m :=
  ⟨fun h => (pl.made st).mp h.1, fun h => ⟨(pl.made st).mpr h, fun _ hn e => .inl (pl.put_one ((pl.made st).mp hn) h e)⟩⟩
theorem Flat0.puts {m : Putting} : Puts K c m ↔ Put T m := by
  refine ⟨fun h => h.elim (pl.makes st).mp fun ⟨⟨r, n, e, _, _, _, _, d, did⟩, _⟩ => ?_, fun h => .inl ((pl.makes st).mpr h)⟩
  have ⟨mr, g⟩ := pl.did.mp did
  rcases still_kinds st mr g with ⟨_, _, _, q, _⟩ | ⟨_, q⟩ | ⟨_, q⟩ <;> rw [q] at d <;> cases d
/-- Everything lies where it was made. -/
theorem Flat0.lies_in {sk : Tree → Putting → Prop} {ok : Putting → Prop} (all : ∀ m, m.first = true → ok m) {i : Id} {m : Putting} : LiesIn K c sk ok i m ↔ Put T m ∧ m.item = i := by
  obtain ⟨l, t⟩ := in_turn (K := K) pl.real
  rw [lies_iff t]
  have same : l.filter (fun m => @decide (ok m) (Classical.propDecidable _)) = l := List.filter_eq_self.mpr fun m mm => by
    have := (pl.puts st).mp ((t.2 m).mp mm); obtain ⟨_, _, _, _, _, _, _, _, eq⟩ := this
    exact @decide_eq_true _ (Classical.propDecidable _) (all m (congrArg Putting.first eq))
  rw [same, tree_free (fun i => i.act) l ?_ ?_, t.2, pl.puts st]
  · intro m mm b bx
    obtain ⟨r, mr, n, e, k, ls, g, d, eq⟩ := (pl.puts st).mp ((t.2 m).mp mm)
    rcases still_kinds st mr g with ⟨_, _, _, q, low⟩ | ⟨_, q⟩ | ⟨_, q⟩ <;> rw [q] at d <;> cases d
    rw [congrArg Putting.item eq]; exact low b bx
  · refine (t.1.imp_of_mem fun {x y} mx my lt e => ?_)
    cases pl.put_one ((pl.puts st).mp ((t.2 x).mp mx)) ((pl.puts st).mp ((t.2 y).mp my)) e
    exact Earlier.once _ lt
omit pl st in
theorem Put.first {m : Putting} (h : Put T m) : m.first = true := by obtain ⟨_, _, _, _, _, _, _, _, eq⟩ := h; exact congrArg Putting.first eq
theorem Flat0.lies1 {i : Id} {m : Putting} : Lies1 K c i m ↔ Put T m ∧ m.item = i := pl.lies_in st fun m f u => by rw [u.1] at f; cases f
theorem Flat0.lies {i : Id} {m : Putting} : Lies K o c i m ↔ Put T m ∧ m.item = i :=
  pl.lies_in st fun m f => ⟨fun u => (by rw [u.1] at f; cases f), fun u => (by rw [u.moved.1] at f; cases f)⟩
end
theorem Flat.open_ {c : Scene} {T : List Record} (pl : Flat c T) : c.Open := fun r d x => pl.could r ((pl.ok r).mp x) d

/-! ## What is on view -/
theorem put_of {T : List Record} {r : Record} {n : Nat} {e : Effect} {k : Nat} {s : Spot} {l : List Lock} (m : r ∈ T) (g : r.effects[n]? = some e) (d : e.does = .make k s l) :
    Put T ⟨⟨r.name, n⟩, ⟨r.name, n⟩, s, r.line, e.saw, true⟩ := ⟨r, m, n, e, k, l, g, d, rfl⟩
/-- Whatever lies in something at some depth ends in something that lies right in it. -/
theorem Within.last {l : Id → Putting → Prop} {y b : Id} (w : Within l y b) : ∃ z m, l z m ∧ m.spot.box = some b := by
  induction w with | here i m b x y => exact ⟨i, m, x, y⟩ | up _ _ _ _ _ _ _ ih => exact ih
theorem Within.first_ {l : Id → Putting → Prop} {y b : Id} (w : Within l y b) : ∃ m x, l y m ∧ m.spot.box = some x := by
  cases w with | here _ m b x y => exact ⟨m, b, x, y⟩ | up _ m x _ h e => exact ⟨m, x, h, e⟩
/-- It lies in a field. -/
def Effect.inField (e : Effect) : Bool := match e.does.spot with | some s => (match s.slot with | .under _ => true | _ => false) | none => false
/-- Nothing but making, nothing in a field says that it saw anything there, and whatever something is made in was made. -/
def clean (T : List Record) : Bool := T.all fun r => r.effects.all fun e => (e.saw == [] || !e.inField) && match e.does with
  | .make _ s _ => s.box.all fun b => Nat.blt b.act r.name && T.any fun x => x.name == b.act && (x.effects[b.nth]?).isSome
  | _ => false
theorem clean_still {T : List Record} (cl : clean T = true) : still_ T = true := by
  refine List.all_eq_true.mpr fun r m => List.all_eq_true.mpr fun e g => ?_
  have := (Bool.and_eq_true _ _ |>.mp (List.all_eq_true.mp (List.all_eq_true.mp cl r m) e g)).2
  cases d : e.does with
  | make k s l =>
    rw [d] at this; dsimp only at this ⊢
    exact (match bx : s.box with | none => rfl | some b => by rw [bx] at this; exact (Bool.and_eq_true _ _ |>.mp this).1)
  | _ => first | rfl | (rw [d] at this; cases this)
theorem clean_make {T : List Record} (cl : clean T = true) {r : Record} {n : Nat} {e : Effect} (m : r ∈ T) (g : r.effects[n]? = some e) : (e.saw = [] ∨ e.inField = false) ∧ ∃ k s l, e.does = .make k s l ∧
    ∀ b, s.box = some b → ∃ n, Put T n ∧ n.item = b := by
  have key : ∀ (r : Record) (n : Nat) (e : Effect), r ∈ T → r.effects[n]? = some e → (e.saw = [] ∨ e.inField = false) ∧ ∃ k s l, e.does = .make k s l ∧ ∀ b, s.box = some b → ∃ x ∈ T, x.name = b.act ∧ ∃ f, x.effects[b.nth]? = some f := by
    intro r n e m g
    have ⟨a, this⟩ := Bool.and_eq_true _ _ |>.mp (List.all_eq_true.mp (List.all_eq_true.mp cl r m) e (List.mem_of_getElem? g))
    refine ⟨(Bool.or_eq_true _ _ |>.mp a).imp eq_of_beq (fun q => by simpa using q), ?_⟩
    cases d : e.does with
    | make k s l =>
      refine ⟨k, s, l, rfl, fun b q => ?_⟩; rw [d] at this; dsimp only at this; rw [q] at this
      simp only [Option.all_some, Bool.and_eq_true] at this
      obtain ⟨x, mx, h⟩ := List.any_eq_true.mp this.2; have ⟨h1, h2⟩ := Bool.and_eq_true _ _ |>.mp h
      exact ⟨x, mx, eq_of_beq h1, Option.isSome_iff_exists.mp h2⟩
    | _ => rw [d] at this; cases this
  obtain ⟨sa, k, s, l, d, bx⟩ := key r n e m g
  refine ⟨sa, k, s, l, d, fun b q => ?_⟩
  obtain ⟨x, mx, e1, f, gf⟩ := bx b q
  obtain ⟨_, k', s', l', d', _⟩ := key x _ f mx gf
  exact ⟨_, put_of mx gf d', by obtain ⟨act, nth⟩ := b; exact congrArg (Id.mk · nth) e1⟩
section
variable {c : Scene} {T : List Record} (pl : Flat c T)
include pl
theorem Flat.cuts (st : still_ T = true) {d i : Id} : Cuts K o c d i ↔ Covers K o c .hide d i :=
  ⟨And.left, fun h => ⟨h, pl.lifted st, fun r hr _ => .inl (pl.may r ((pl.there r).mp hr) _)⟩⟩
theorem Flat.wipes {d i : Id} : Wipes K o c d i ↔ Covers K o c .erase d i := ⟨And.left, fun h => ⟨h, fun r hr _ => .inl (pl.may r ((pl.there r).mp hr) _)⟩⟩
theorem Flat.no_move (st : still_ T = true) {b : Id} : ¬ MovedOn K o c b := fun ⟨_, m, _, _, p, _, f, _⟩ => by rw [((pl.puts st).mp p).first] at f; cases f
/-- Without deletions, and without values that replace others, all that was made is on view. -/
theorem Flat.shown (cl : clean T = true) {m : Putting} (hm : Put T m) : OnView K o c m.item := by
  have st := clean_still cl
  have no : ∀ {how d i}, (∀ s k t l, how s ≠ .make k t l) → ¬ Covers K o c how d i := fun ne ⟨r, n, e, s, _, did, d, _⟩ => by
    have ⟨mr, g⟩ := pl.did.mp did; obtain ⟨_, k, t, l, d', _⟩ := clean_make cl mr g; exact ne s k t l (d.symm.trans d')
  have cut : ∀ d b, ¬ Cuts K o c d b := fun d b h => no (how := .hide) (fun _ _ _ _ h => by cases h) h.1
  have wipe : ∀ d b, ¬ Wipes K o c d b := fun d b h => no (how := .erase) (fun _ _ _ _ h => by cases h) h.1
  have around : ∀ {i b}, In K o c i b → ∃ n, Lies K o c b n := fun {i b} w => by
    obtain ⟨z, n, lz, bx⟩ := w.last
    obtain ⟨pn, _⟩ := (pl.lies st).mp lz
    obtain ⟨r, mr, j, e, k, l, g, d, eq⟩ := pn
    obtain ⟨_, k', s', l', d', bs⟩ := clean_make cl mr g
    rw [d] at d'; injection d' with _ q _
    obtain ⟨n', pn', it⟩ := bs b (q ▸ bx)
    exact ⟨n', (pl.lies st).mpr ⟨pn', it⟩⟩
  have pass : ∀ u v, ¬ Passed K o c u v := by
    have none_ : ∀ (c' : Scene) (seen : Id → Prop) (u v : Id), (∀ i m k, Lies K o c' i m → m.spot.slot = .under k → m.saw = []) → ¬ Replaces K o c' seen u v := fun _ _ u _ sa ⟨_, m, n, k, lu, _, _, sl, mv⟩ => by
      rw [sa u m k lu sl] at mv; cases mv
    intro u v h
    have sa : ∀ i m k, Lies K o c i m → m.spot.slot = .under k → m.saw = [] := fun i m k' l sl => by
      obtain ⟨⟨r, mr, j, e, k, ls, g, d, eq⟩, _⟩ := (pl.lies st).mp l
      rw [congrArg Putting.saw eq]
      refine (clean_make cl mr g).1.resolve_right fun q => ?_
      unfold Effect.inField at q; rw [d] at q; dsimp only [Does.spot] at q; rw [sl] at q; cases q
    rcases h with h | h
    · exact none_ _ _ _ _ sa h
    · rw [pl.open_.same] at h; exact none_ _ _ _ _ sa h
  refine ⟨Stays.free pl.open_ ⟨⟨m, (pl.lies st).mpr ⟨hm, rfl⟩⟩, fun b hb => ⟨?_, fun d => wipe d b, .inl fun d => cut d b⟩⟩, fun b _ u => pass u b⟩
  exact hb.elim (fun e => ⟨m, (pl.lies st).mpr ⟨hm, e.symm⟩⟩) around
/-- What somebody deleted, and in which nothing lies, is not on view. -/
theorem Flat.gone (st : still_ T = true) {d i : Id} (cut : Covers K o c .hide d i) (empty : ∀ m, Put T m → m.spot.box ≠ some i) (x : Id) : ¬ LetsSee K o c i x := by
  rintro (h | h | ⟨⟨y, sv⟩, _⟩)
  · exact h d ((pl.cuts st).mpr cut)
  · exact pl.no_move st h
  · cases sv with | new _ _ _ in_ =>
    obtain ⟨z, m, lz, bx⟩ := in_.last; exact empty m ((pl.lies1 st).mp lz).1 bx
end
end Ecrdt.One
