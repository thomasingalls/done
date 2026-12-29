import Hands
/-! **Managers in ranks whose first place can change hands stand behind the interface**, and keep each law that `Deciding.Lawful` asks for. What a device writes is in `PlacedMeets`, and what it says of itself in `PlacedFrank`. -/
namespace Ecrdt.One
open Ranks (places height seat gives past known target aboutRight more Traced)
namespace Placed

/-! ## The way of deciding -/
section
variable (F : Founding) (g : Grouping)
/-- They have this right there. To settle is for those whom the beginning names for it, and nobody can be given that. -/
def HasR (h : List Fact) (p : Part) (w : Who) (n : Option Record) (x : Right) : Prop := x = .settle ∧ w ∈ F.settlers ∨ x ≠ .settle ∧ Has (line F h p) g (At h p) w n x
/-- **What a word brings about that takes no right.** To hand the first place on, or to take it over, counts once that is confirmed and the place has not gone elsewhere before. Any other word that takes no right counts, and says no more than it says. (Whoever takes over another right is for the step in front that knows about that.) -/
def InForce (h : List Fact) (s : Record) : Prop := (Record.hands s ∨ ∃ n, s.body = .says (.takeOver n)) → s.part = everywhere ∧ Used F h s
def Counting_ (h : List Fact) (s : Record) : Prop := Here h s ∧ s.isWord ∧ if aboutRight s then Counts (line F h s.part) g (At h s.part) s else (∀ v x, s.body = .says v → v.takes = some x → HasR F g h s.part s.who (some s) x) ∧ InForce F h s
/-- Something here shuts it out. If neither is so, nobody can say yet. -/
def Shut (h : List Fact) (r : Record) (x : Right) : Prop := (x ≠ .settle → ∀ k, g.of x = some k → Barred (line F h r.part) g (At h r.part) (Rooted (Here h) r) r.who k (some r)) ∧ ¬ HasR F g h r.part r.who (some r) x
/-- One more word like this has a say: it changes who stands first, or what stays of those who stood there, or whether that record hands something over. Or it is about this right of theirs, or about whoever decides whether they have it. Or the record rests on it. -/
def HasSay (h : List Fact) (s r : Record) (x : Right) : Prop := (line F (.record s :: h) r.part ≠ line F h r.part ∨ ¬ (InForce F (.record s :: h) r ↔ InForce F h r)) ∨ (s.part = r.part ∧ ∃ k, g.of x = some k ∧ Concerns g (more s (At h r.part)) r.who k s) ∨ Leans (.record s :: h) r s.name
/-- This ending counts, whoever it is about does not stand in the first place now, and whatever they have this right by is below whoever ended it. -/
def Reaching (h : List Fact) (p : Part) (d : Record) (w : Who) (x : Right) : Prop := x ≠ .settle ∧ ∃ k, g.of x = some k ∧ Ending (line F h p) g (Counts (line F h p) g (At h p)) w k d ∧
  (∀ r, Counts (line F h p) g (At h p) r → About g r w k → gives r = true → lvl (line F h p) d < top (line F h p) r) ∧
  (∀ m, (line F h p).at_ w = some m → lvl (line F h p) d < m) ∧ ∀ r m, r.who = w → (line F h p).of_ r = some m → lvl (line F h p) d < m
/-- What an ending of this right has to honour (`Ranks.Due`). -/
def Due (h : List Fact) (p : Part) (w : Who) (x : Right) (n : Name) : Prop := ∃ k, g.of x = some k ∧
  ((∃ r y, g.of y = some k ∧ r.name = n ∧ r.who = w ∧ r.part = p ∧ ¬ Shut F g h r y ∧
      (Here h r ∧ (¬ r.isWord ∧ y.ofActs = true ∨ r.also y) ∨ (∃ m, .newer r y m ∈ h) ∧ r.doc = home ∧ .record r ∉ h)) ∨
    (∃ r v y, At h p r ∧ r.name = n ∧ r.who = w ∧ r.body = .says v ∧ v.takes = some y ∧ g.of y = some k ∧ (∀ u z, v ≠ .lend u z) ∧ Counting_ F g h r) ∨
    (∃ d, Ending (line F h p) g (Counts (line F h p) g (At h p)) w k d) ∧ ∀ d, Ending (line F h p) g (Counts (line F h p) g (At h p)) w k d → n ∈ known d)
open Classical in
/-- **Managers in ranks, whose first place can change hands.** `F` is what the document says about that when it begins. -/
noncomputable def placed : Deciding where
  counts := Counting_ F g
  may h r x := HasR F g h r.part r.who (some r) x
  out := Shut F g
  now h w p x := HasR F g h p w none x
  acts _ _ _ := True
  once h r := (∃ s ∈ stood F (all_ h), r.who = s.who ∧ ∀ n ∈ s.names, n ∈ r.under) ∨ ∃ k q, g.of .add = some k ∧ Backed (line F h r.part) g (At h r.part) q ∧ About g q r.who k ∧ gives q = true ∧ q.name ∈ r.under
  most _ _ _ := 100000
  say := HasSay F g
  tells _ _ := False
  ends h d w p x := d.part = p ∧ Reaching F g h p d w x
  cites h w p x := ((stood F (all_ h)).filter fun s => decide (s.who = w)).flatMap Stood.names ++
    h.filterMap fun | .record r => if ∃ k, g.of x = some k ∧ Stands (line F h p) g (Counts (line F h p) g (At h p)) w k none r then some r.name else none | _ => none
  due h w p := Due F g h p w
  joint x y := ∃ k, g.of x = some k ∧ g.of y = some k
  first := F.first :: F.settlers
  owner h _ o := ∃ s, (stood F (all_ h))[0]? = some s ∧ o = some s.who
end

/-! ## One word more -/

theorem at_cons {h : List Fact} {s r : Record} {p : Part} : At (.record s :: h) p r ↔ (r = s ∧ s.doc = home ∧ s.part = p) ∨ At h p r :=
  ⟨fun ⟨⟨m, d⟩, e⟩ => (List.mem_cons.mp m).imp (fun q => by cases q; exact ⟨rfl, d, e⟩) fun m => ⟨⟨m, d⟩, e⟩, fun a => a.elim (fun ⟨e, d, p⟩ => by subst e; exact ⟨⟨.head _, d⟩, p⟩) fun ⟨⟨m, d⟩, e⟩ => ⟨⟨.tail _ m, d⟩, e⟩⟩
section
variable {F : Founding} {g : Grouping} {h : List Fact}
theorem yes_up {T U : Record → Prop} (up : ∀ r, T r → U r) {n d w} (y : Yes T n d w) : Yes U n d w := y.imp fun a z => z.imp fun _ z => ⟨up a z.1, z.2⟩
theorem wanted_of {T U : Record → Prop} {n} (f : ∀ r, T r → r.body = .says (.agree n) → U r) {w x d} (y : Wanted T n w x d) : Wanted U n w x d :=
  y.imp id (.imp id fun ⟨a, y, b, c, e, g, i, j, k⟩ => ⟨a, y, f a b e, c, e, f y g j, i, j, k⟩)
theorem half_up {k : Nat} {l : List Who} {P Q : Who → Prop} (up : ∀ d, P d → Q d) (m : MoreThanHalf k l P) : MoreThanHalf k l Q := m.imp fun _ ⟨a, b, c⟩ => ⟨a, fun d m => ⟨(b d m).1, up d (b d m).2⟩, c⟩
theorem took_up {T U : Record → Prop} (up : ∀ n d w, Yes T n d w → Yes U n d w) {i A N V y e'} (t : Took T i A N V y e') : Took U i A N V y e' := by
  obtain ⟨a, b, c, d, e, m⟩ := t; exact ⟨a, b, c, d, e, half_up (fun _ => Or.imp id (up _ _ _)) m.1, m.2.imp fun _ => And.imp id (And.imp id (up _ _ _))⟩
theorem handed_up {T U : Record → Prop} (up : ∀ r, T r → U r) (l H x e) (t : Handed F T l H x e) : Handed F U l H x e := by
  obtain ⟨a, ⟨s, b, c, d, m⟩, z, y⟩ := t; exact ⟨up _ a, ⟨s, b, c, d, half_up (fun _ => And.imp (yes_up up) (wanted_of fun r a _ => up r a)) m⟩, z, y.imp id (yes_up up)⟩
theorem followed_up {T U : Record → Prop} (up : ∀ r, T r → U r) {i} (l V x e) (t : Followed T i l V x e) : Followed U i l V x e := by
  obtain ⟨a, b, N, c, s, d, i, j, k, z⟩ := t; exact ⟨up _ a, b, N, up _ c, s, d, i, j, k, took_up (fun _ _ _ => yes_up up) z⟩
theorem line_same {k : List Fact} {p} (e : ∀ n, going F (all_ k) n = going F (all_ h) n ∧ Comes F (all_ k) (going F (all_ k) n) = Comes F (all_ h) (going F (all_ h) n))
    (st : ∀ m s C r, (stood F (all_ h))[m]? = some s → Gave (stood F (all_ h)) m C → (Stays k p s C r ↔ Stays h p s C r)) : line F k p = line F h p := by
  have es := stood_same e
  have used : Used F k = Used F h := funext fun C => propext (exists_congr fun n => exists_congr fun x => by rw [(e n).2])
  have fixed : Fixed F k = Fixed F h := by unfold Fixed; rw [used]
  have said : Said F k p = Said F h p := funext fun m => funext fun r => propext (by
    unfold Said; rw [es, fixed]
    exact exists_congr fun s => and_congr_right fun a => and_congr_right fun _ => and_congr_right fun _ => or_congr .rfl (forall_congr' fun C => forall_congr' fun b => st m s C r a b))
  have stands : Stands_ F k = Stands_ F h := by unfold Stands_; rw [es]
  unfold line; rw [es, fixed, said, stands]
/-- Only these words can say who stands first, or what stays of somebody who stood there. -/
def Word.stands : Word → Bool | .hand .. | .takeOver _ | .follows .. | .agree _ | .stop _ .manage _ => true | _ => false
theorem line_plain {s : Record} (no : ∀ v, s.body = .says v → Word.stands v = false) (p) : line F (.record s :: h) p = line F h p := by
  have up : ∀ r, all_ h r → all_ (.record s :: h) r := fun r a => at_cons.mpr (.inr a)
  have down : ∀ {r v}, all_ (.record s :: h) r → r.body = .says v → Word.stands v = true → all_ h r := fun a b t => (at_cons.mp a).resolve_left fun ⟨e, _⟩ => by subst e; rw [no _ b] at t; cases t
  have yes : ∀ n d w, Yes (all_ (.record s :: h)) n d w → Yes (all_ h) n d w := fun n d w ⟨a, e, x, y, b, z⟩ => ⟨a, e, down x b rfl, y, b, z⟩
  refine line_same (going_less (handed_up up) (followed_up up) fun n C x _ e => ⟨fun ⟨a, ⟨t, b, c, q, m⟩, ⟨k, l, d⟩, y⟩ => ⟨down a d.1 rfl, ⟨t, b, c, q, half_up (fun _ => And.imp (yes _ _ _) (wanted_of fun _ a b => down a b rfl)) m⟩, ⟨k, l, d⟩, y.imp id (yes _ _ _)⟩,
    fun ⟨a, b, N, c, t, d, i, j, k, tk⟩ => ⟨down a tk.choose_spec.choose_spec.2.1 rfl, b, N, down c tk.choose_spec.choose_spec.1 rfl, t, d, i, j, k, took_up yes tk⟩⟩) fun m t C r _ _ => ?_
  refine forall_congr' fun x => forall_congr' fun k => forall_congr' fun l => forall_congr' fun _ => or_congr .rfl (exists_congr fun d => exists_congr fun m => ?_)
  constructor
  · rintro ⟨a, c1, c2, c3, c4, c5, b, z⟩
    exact ⟨⟨(List.mem_cons.mp a.1).resolve_left fun e => (by cases e; have := no _ b; cases this), a.2⟩, c1, c2, c3, c4, c5, b, z⟩
  · rintro ⟨a, z⟩; exact ⟨⟨.tail _ a.1, a.2⟩, z⟩
/-- If somebody's place rests on it, it holds. -/
theorem rests_ {s : Record} {m : Nat} {t : Stood} (a : (stood F (all_ (.record s :: h)))[m]? = some t) (b : s.who = t.who) (c : ∀ n ∈ t.names, n ∈ s.under) (f : Fixed F (.record s :: h) s) (k) :
    Keeps (line F (.record s :: h) s.part) g (Counts (line F (.record s :: h) s.part) g (At (.record s :: h) s.part)) s.who k (some s) :=
  have ⟨m', e⟩ := said_of (F := F) (h := .record s :: h) (p := s.part) ⟨_, a, b, c, .inl f⟩; ⟨m', e, .inl ⟨s, rfl, f⟩⟩
/-- **By a word that does not count nobody else comes to stand there.** -/
theorem idle_less {s : Record} (w : s.isWord) (no : ¬ Counting_ F g (.record s :: h) s) : ∀ n, going F (all_ (.record s :: h)) n = going F (all_ h) n ∧ Comes F (all_ (.record s :: h)) (going F (all_ (.record s :: h)) n) = Comes F (all_ h) (going F (all_ h) n) := by
  obtain ⟨v, bv⟩ := w
  by_cases dh : s.doc = home
  case neg =>
    have here : ∀ {r}, Here (.record s :: h) r → Here h r := fun a => ⟨(List.mem_cons.mp a.1).resolve_left fun e => (by cases e; exact dh a.2), a.2⟩
    have same : all_ (.record s :: h) = all_ h := funext fun r => propext ⟨fun a => ⟨here a.1, a.2⟩, fun a => at_cons.mpr (.inr a)⟩
    intro n; rw [same]; exact ⟨rfl, rfl⟩
  have hs : Here (.record s :: h) s := ⟨.head _, dh⟩
  have free : ∀ n, s.body ≠ .says (.agree n) := fun n b => no ⟨hs, ⟨_, b⟩, by
    rw [ite_eq_right (by unfold aboutRight; rw [b]; exact nofun)]
    exact ⟨fun v x e t => (by rw [b] at e; cases e; cases t), fun z => (by rcases z with ⟨_, _, _, e⟩ | ⟨_, e⟩ <;> rw [b] at e <;> cases e)⟩⟩
  have up : ∀ r, all_ h r → all_ (.record s :: h) r := fun r a => at_cons.mpr (.inr a)
  have yes : ∀ n d w, Yes (all_ (.record s :: h)) n d w → Yes (all_ h) n d w := fun n d w ⟨a, e, x, y, b, z⟩ => ⟨a, e, (at_cons.mp x).resolve_left fun ⟨e, _⟩ => free n (e ▸ b), y, b, z⟩
  exact going_less (F := F) (handed_up up) (followed_up up) fun n C x c e => ⟨fun ⟨a, ⟨t, b, c', q, m⟩, ⟨k, l', d⟩, y⟩ =>
      ⟨(at_cons.mp a).resolve_left fun ⟨eq, _, ps⟩ => no (by
          subst eq
          refine ⟨hs, ⟨_, d.1⟩, ?_⟩
          rw [ite_eq_right (by unfold aboutRight; rw [d.1]; exact nofun)]
          exact ⟨fun v x e t => (by rw [d.1] at e; cases e; cases t), fun _ => ⟨ps, n, x, c⟩⟩), ⟨t, b, c', q, half_up (fun _ => And.imp (yes _ _ _) (wanted_of fun _ a b => (at_cons.mp a).resolve_left fun ⟨e, _⟩ => free _ (e ▸ b))) m⟩, ⟨k, l', d⟩, y.imp id (yes _ _ _)⟩,
    fun ⟨a, b, N, hN, t, hd, d, u, f, tk⟩ => by
      obtain ⟨wait, day, bN, bC, dN, hal⟩ := tk
      refine ⟨(at_cons.mp a).resolve_left fun ⟨eq, _, ps⟩ => no ?_, b, N, (at_cons.mp hN).resolve_left fun ⟨eq, _, ps⟩ => no ?_, t, hd, d, u, f, wait, day, bN, bC, dN, half_up (fun _ => Or.imp id (yes _ _ _)) hal.1, hal.2.imp fun _ => And.imp id (And.imp id (yes _ _ _))⟩
      · subst eq
        refine ⟨hs, ⟨_, bC⟩, ?_⟩
        rw [ite_eq_right (by unfold aboutRight; rw [bC]; exact nofun)]
        exact ⟨fun v x e t => (by rw [bC] at e; cases e; cases t), fun _ => ⟨ps, n, x, c⟩⟩
      · subst eq
        refine ⟨hs, ⟨_, bN⟩, ?_⟩
        rw [ite_eq_right (by unfold aboutRight; rw [bN]; exact nofun)]
        refine ⟨fun v x e t' => ?_, fun z => (by rcases z with ⟨_, _, _, e⟩ | ⟨_, e⟩ <;> rw [bN] at e <;> cases e)⟩
        rw [bN] at e; cases e; cases t'
        obtain ⟨l, e⟩ : ∃ l, going F (all_ (.record N :: h)) n = t :: l := by cases e : going F (all_ (.record N :: h)) n with | nil => rw [e] at hd; cases hd | cons a l => rw [e] at hd; cases hd; exact ⟨l, rfl⟩
        obtain ⟨m, am⟩ := way_said e
        exact .inr ⟨nofun, .inl (rests_ am d (fun n i => u ▸ i) (.inl ⟨C, ⟨n, x, c⟩, bC, _, _, bN⟩) _)⟩⟩
/-- **A word that does not count changes nothing about who stands first**, nor about what stays of those who stood there. -/
theorem line_idle {s : Record} (w : s.isWord) (no : ¬ Counting_ F g (.record s :: h) s) (p) : line F (.record s :: h) p = line F h p := by
  have less := idle_less w no
  refine line_same less fun m t C r at_ af => forall_congr' fun x => forall_congr' fun k => forall_congr' fun l => forall_congr' fun bC => or_congr .rfl (exists_congr fun d => exists_congr fun m' => ?_)
  constructor
  · rintro ⟨a, c1, c2, c3, c4, c5, b, z⟩
    refine ⟨⟨(List.mem_cons.mp a.1).resolve_left fun e => ?_, a.2⟩, c1, c2, c3, c4, c5, b, z⟩
    cases e
    have L := line_good (F := F) (.record s :: h) s.part
    -- It is a list on which somebody's place rests.
    rw [← stood_same less] at at_ af
    obtain ⟨n, t', u, _, a1, a2, a3, _, a5, _⟩ := af
    rw [at_] at a1; cases a1
    obtain ⟨i, _, c⟩ := came a2 a3
    refine no ⟨a, ⟨_, b⟩, ?_⟩
    rw [ite_eq_left (by unfold aboutRight; rw [b])]
    have ab : About g s t.who .manage := ⟨by unfold target; rw [b]; simp [g.manage], c4⟩
    exact (counts_iff L).mpr ⟨⟨⟨a, rfl⟩, _, _, ab⟩, .inl (rests_ at_ c2 c3 (.inr ⟨C, x, k, l, m', ⟨i, _, c⟩, bC, c5, c2.trans a5.symm, by rw [b, c2]⟩) _)⟩
  · rintro ⟨a, z⟩; exact ⟨⟨.tail _ a.1, a.2⟩, z⟩
end

/-! ## The laws of what counts -/

theorem traced_leans {h : List Fact} {s r : Record} {p : Part} (e : p = r.part) : ∀ {n}, Traced (At h p) s n → (∀ m ∈ n.under, Leans (.record s :: h) r m) → Leans (.record s :: h) r s.name := fun {n} t => by
  induction t with
  | own n m => exact fun all => all _ m
  | on n a here word m _ ih => exact fun all => ih fun k mk => .on a k ⟨.tail _ here.1.1, here.1.2⟩ (.inl (here.2.trans e)) word (all _ m) mk
section
variable {F : Founding} {g : Grouping} {h : List Fact}
theorem at_same {s : Record} {p : Part} (no : ¬ (s.doc = home ∧ s.part = p)) : At (.record s :: h) p = At h p := at_other no
/-- What a word does that counts, or not, to all the others in its part. -/
theorem same_unless {s : Record} (w : s.isWord) (no : ¬ Counting_ F g (.record s :: h) s) (p : Part) (q) :
    Counts (line F (.record s :: h) p) g (At (.record s :: h) p) q ↔ Counts (line F h p) g (At h p) q := by
  rw [← line_idle w no p]
  have L := line_good (F := F) (.record s :: h) p
  by_cases c : s.doc = home ∧ s.part = p
  · obtain ⟨d, rfl⟩ := c
    unfold Counting_ at no
    rw [at_here d] at no ⊢
    cases a : aboutRight s with
    | true => exact idle L (fun k => no ⟨⟨.head _, d⟩, w, by rw [ite_eq_left a]; exact k⟩) q
    | false => exact aside L (no_target a) q
  · rw [at_other c]
/-- A record that says nothing about any right or place leaves all of them alone. -/
theorem same_beside {s : Record} (n : aboutRight s = false) (k : ∀ v, s.body = .says v → Word.stands v = false) (p : Part) (q) :
    (Counts (line F (.record s :: h) p) g (At (.record s :: h) p) q ↔ Counts (line F h p) g (At h p) q) ∧ (Backed (line F (.record s :: h) p) g (At (.record s :: h) p) q ↔ Backed (line F h p) g (At h p) q) := by
  rw [line_plain k p]
  by_cases c : s.doc = home ∧ s.part = p
  · obtain ⟨d, rfl⟩ := c; rw [at_here d]; exact ⟨aside (line_good h _) (no_target n) q, aside_backed (no_target n) q⟩
  · rw [at_other c]; exact ⟨.rfl, .rfl⟩
theorem hasR_all {k : List Fact} {p : Part} (l : line F k p = line F h p) (c : ∀ q, Counts (line F k p) g (At k p) q ↔ Counts (line F h p) g (At h p) q) (w n x) : HasR F g k p w n x ↔ HasR F g h p w n x := by
  unfold HasR; rw [l] at c ⊢; exact or_congr .rfl (and_congr .rfl (has_all c w n x))
/-- Nobody stands in the first place to whom nobody else ever gave anything. -/
theorem stood_given {G : Who → Prop} (nf : ¬ G F.first) (cl : ∀ s w, Here h s → Favours h s w → G w → G s.who) : ∀ n, ∀ t ∈ going F (all_ h) n, ¬ G t.who
  | 0, t, m => by simp [going] at m; subst m; exact nf
  | n + 1, t, m => by
    have ih := stood_given nf cl n
    unfold going at m; split at m
    · rename_i u e
      rcases List.mem_cons.mp m with rfl | m
      · obtain ⟨C, b, c⟩ := next_some e
        intro gw
        rcases c.choose_spec.1.1 with c | c
        · obtain ⟨a, ⟨s, hd, _, by_, _⟩, ⟨k, l, bd, _⟩, _⟩ := c
          have gh := cl C _ a.1 ⟨_, bd, .inl rfl⟩ gw
          rcases by_ with e | ⟨pre, t', v, l', el, ev, _⟩
          · exact ih s (List.mem_of_mem_head? hd) (e ▸ gh)
          · exact ih v (by rw [el]; simp) (ev ▸ gh)
        · obtain ⟨_, vw, N, hN, s, hd, e, _, _, wait, _, bN, _⟩ := c
          exact ih s (List.mem_of_mem_head? hd) (e ▸ cl N _ hN.1 ⟨_, bN, .inl vw.symm⟩ gw)
      · exact ih t m
    · exact ih t m
theorem from_who {p w n m} (e : from_ (line F h p) w n = some m) (own : ∀ c, n = some c → c.who = w) : ∃ t ∈ stood F (all_ h), t.who = w := by
  cases n with
  | none => obtain ⟨s, a, b, _⟩ := at_some e; exact ⟨s, List.mem_of_getElem? a, b.symm⟩
  | some c => obtain ⟨s, a, b, _⟩ := of_some e; exact ⟨s, List.mem_of_getElem? a, b.symm.trans (own c rfl)⟩
theorem not_first {G : Who → Prop} (nf : ¬ G F.first) (cl : ∀ s w, Here h s → Favours h s w → G w → G s.who) {p w n k} (gw : G w) (own : ∀ c, n = some c → c.who = w) : ¬ Keeps (line F h p) g (Counts (line F h p) g (At h p)) w k n := fun ⟨_, e, _⟩ => by
  obtain ⟨t, m, e⟩ := from_who e own
  obtain ⟨n, en⟩ := stood_going (F := F) (T := all_ h)
  exact stood_given nf cl n t (en ▸ m) (e ▸ gw)
/-- Every permission that counts goes back to somebody who stood in the first place. So nobody has one to whom nobody else ever gave anything. -/
theorem nobody_given {G : Who → Prop} (nf : ¬ G F.first) (cl : ∀ s w, Here h s → Favours h s w → G w → G s.who) :
    ∀ p r, Counts (line F h p) g (At h p) r → gives r = true → ∀ w k, About g r w k → ¬ G w := fun p => byHeight (S := line F h p) fun r ih c gs w k ab gw => by
    have G' := line_good (F := F) h p
    have ⟨⟨hr, _⟩, up⟩ := (counts_iff G').mp c
    have : ∃ y t l, r.body = .says (.give w y t l) := by
      have := ab.1; unfold target at this
      unfold gives at gs
      cases e : r.body with
      | does _ => rw [e] at gs; cases gs
      | says v =>
        rw [e] at gs this
        cases v <;> first | (cases gs; done) | (obtain ⟨_, _, q⟩ := Option.map_eq_some_iff.mp this; cases q; exact ⟨_, _, _, rfl⟩)
    obtain ⟨y, t, l, b⟩ := this
    have gm := cl r w hr.1 ⟨_, b, .inl (.inl rfl)⟩ gw
    rcases up with e | ⟨q, st, wi⟩
    · exact not_first nf cl gm (fun _ e => by cases e; rfl) e
    · exact ih q (Nat.lt_of_lt_of_le (lower G' st.2.1 st.2.2.1) wi.1) st.1 st.2.2.1 _ _ st.2.1 gm
theorem line_near {p : Part} {k : List Fact} (s : Agree p h k) : line F h p = line F k p := by
  have e : all_ h = all_ k := s.at_ (.inr rfl)
  refine line_same (fun n => by rw [e]; exact ⟨rfl, rfl⟩) fun m t C r _ _ => forall_congr' fun x => forall_congr' fun i => forall_congr' fun l => forall_congr' fun _ => or_congr .rfl (exists_congr fun d => exists_congr fun m => ?_)
  exact ⟨fun ⟨a, n, z⟩ => ⟨⟨(s (.record d) ⟨a.2, n⟩).mp a.1, a.2⟩, n, z⟩, fun ⟨a, n, z⟩ => ⟨⟨(s (.record d) ⟨a.2, n⟩).mpr a.1, a.2⟩, n, z⟩⟩
theorem hasR_near {p q : Part} {k : List Fact} (s : Agree p h k) (e : q = p) (w n x) : HasR F g h q w n x ↔ HasR F g k q w n x := by
  subst e; unfold HasR; rw [line_near s, s.at_ (.inl rfl)]
theorem near_far {p q : Part} {k : List Fact} (s : Agree p h k) (n : Near p q) : Agree q h k := fun f i => s f (by
  cases f <;> first | exact i.elim | exact ⟨i.1, by
    rcases n with e | e
    · subst e; exact i.2
    · subst e; exact .inr (i.2.elim id id)⟩)
theorem inForce_near {p : Part} {k : List Fact} (s : Agree p h k) {r : Record} : InForce F h r ↔ InForce F k r := by
  have u : Used F h r ↔ Used F k r := by unfold Used; rw [show all_ h = all_ k from s.at_ (.inr rfl)]
  unfold InForce; rw [u]
theorem counting_near {p : Part} {k : List Fact} (s : Agree p h k) {r : Record} (n : Near p r.part) : Counting_ F g h r ↔ Counting_ F g k r := by
  have s' := near_far s n
  unfold Counting_
  refine and_congr ⟨fun x => ⟨(s (.record r) ⟨x.2, n⟩).mp x.1, x.2⟩, fun x => ⟨(s (.record r) ⟨x.2, n⟩).mpr x.1, x.2⟩⟩ (and_congr .rfl ?_)
  rw [line_near s', s'.at_ (.inl rfl)]
  split
  · exact .rfl
  · exact and_congr (forall_congr' fun v => forall_congr' fun x => forall_congr' fun _ => forall_congr' fun _ => hasR_near s' rfl _ _ _) (inForce_near s)
theorem shut_near {p : Part} {k : List Fact} (s : Agree p h k) {r : Record} (e : r.part = p) (x) : Shut F g h r x ↔ Shut F g k r x := by
  subst e; unfold Shut; rw [hasR_near s rfl, line_near s, s.at_ (.inl rfl), propext (rooted_near s)]
/-- One word more that has no say. -/
theorem quiet_ {s r : Record} {x} (no : ¬ HasSay F g h s r x) :
    (HasR F g (.record s :: h) r.part r.who (some r) x ↔ HasR F g h r.part r.who (some r) x) ∧ (Shut F g (.record s :: h) r x ↔ Shut F g h r x) ∧
      ∀ q, q.name ∈ r.under → (Backed (line F (.record s :: h) r.part) g (At (.record s :: h) r.part) q ↔ Backed (line F h r.part) g (At h r.part) q) := by
  have ⟨l, no⟩ := not_or.mp no
  have ⟨far, off⟩ := not_or.mp no
  have l := Classical.not_not.mp (not_or.mp l).1
  have L := line_good (F := F) h r.part
  have rooted : Rooted (Here (.record s :: h)) r ↔ Rooted (Here h) r := rooted_past fun _ => off
  unfold Shut HasR
  rw [l]
  by_cases c : s.doc = home ∧ s.part = r.part
  · obtain ⟨d, e⟩ := c
    have T' : At (.record s :: h) r.part = more s (At h r.part) := by rw [← e]; exact at_here d
    have once : ∀ q, q.name ∈ r.under → (Backed (line F h r.part) g (more s (At h r.part)) q ↔ Backed (line F h r.part) g (At h r.part) q) := fun q m => by
      refine ⟨fun b => ?_, backed_mono fun _ => .inr⟩
      have ne : q ≠ s := fun e => off (.own _ (e ▸ m))
      have wo : q.isWord := by cases b with | first _ _ is _ => exact about_word is.choose_spec.choose_spec | under _ _ _ is => exact about_word is.choose_spec.choose_spec
      exact backed_untraced b ne fun t => off (traced_leans rfl (.on r q ((more_but ne).mp b.here) wo m t) fun _ => .own _)
    have near : ∀ k, g.of x = some k → ∀ q, About g q r.who k → (Counts (line F h r.part) g (more s (At h r.part)) q ↔ Counts (line F h r.part) g (At h r.part) q) := fun k e' q ab =>
      counts_far L (fun c => far ⟨e, k, e', c⟩) q (.about q ab)
    have has : Has (line F h r.part) g (more s (At h r.part)) r.who (some r) x ↔ Has (line F h r.part) g (At h r.part) r.who (some r) x := by
      cases e : g.of x with
      | none => unfold Has; rw [e]; exact or_congr keeps_free (by simp)
      | some k => exact has_near L (near k e) x e _
    rw [T', propext has, propext rooted]
    refine ⟨.rfl, and_congr_left fun _ => forall_congr' fun _ => forall_congr' fun k => forall_congr' fun ek => ?_, once⟩
    have f : Fallen (line F h r.part) g (more s (At h r.part)) r.who k (some r) ↔ Fallen (line F h r.part) g (At h r.part) r.who k (some r) := exists_congr fun q =>
      Iff.intro (fun ⟨b, c, ab, al, cv⟩ => ⟨(once q (cv r rfl)).mp b, fun x => c ((near k ek q ab).mpr x), ab, al, cv⟩) fun ⟨b, c, ab, al, cv⟩ => ⟨(once q (cv r rfl)).mpr b, fun x => c ((near k ek q ab).mp x), ab, al, cv⟩
    unfold Barred Ended; simp only [ending_same (near k ek), f, granted_near (near k ek)]
  · have e : At (.record s :: h) r.part = At h r.part := at_other c
    rw [e, propext rooted]; exact ⟨.rfl, .rfl, fun _ _ => .rfl⟩
end
theorem placed_lawful (F : Founding) (g : Grouping) : (placed F g).Lawful where
  given {h G} nf cl := by
    have n0 : ¬ G F.first := fun z => nf _ z (List.mem_cons_self ..)
    have ns : ∀ w, G w → w ∉ F.settlers := fun w z m => nf w z (List.mem_cons_of_mem _ m)
    have none_ : ∀ p w n x, G w → (∀ c, n = some c → c.who = w) → ¬ HasR F g h p w n x := fun p w n x gw own i => by
      rcases i with ⟨_, m⟩ | ⟨_, k | ⟨k, _, r, st, _⟩⟩
      · exact ns w gw m
      · exact not_first n0 cl gw own k
      · exact nobody_given n0 cl p r st.1 st.2.2.1 w k st.2.1 gw
    exact ⟨fun w p x gw _ => none_ p w none x gw none_some, fun r x gr _ => none_ _ _ _ x gr fun _ e => by cases e; rfl⟩
  nearby s w := ⟨fun _ => .rfl, fun _ => hasR_near s rfl _ _ _⟩
  readers := ⟨id, fun n _ => n⟩
  apart o := o.elim
  entitled {h s w x} c b t := by
    obtain ⟨_, _, c⟩ := c
    split at c
    · rename_i a
      have m : x = .manage := by unfold aboutRight at a; rw [b] at a; cases w <;> first | (cases t; rfl) | cases a
      subst m
      refine .inr ⟨nofun, ?_⟩
      unfold Has; rw [g.manage]
      exact ((counts_iff (line_good h _)).mp c).2.imp id fun ⟨r, st, _⟩ => ⟨.manage, rfl, r, st, nofun⟩
    · exact c.1 w x b t
  here x := ⟨x.1, x.2.1⟩
  near {p h k} s := by
    refine ⟨fun r n => counting_near s n, fun r e => ⟨fun x => ⟨hasR_near s e _ _ _, shut_near s e x⟩, ?_⟩, fun w => ⟨rfl, fun x => hasR_near s rfl _ _ _⟩⟩
    subst e
    show _ ∨ _ ↔ _ ∨ _; rw [line_near s, s.at_ (.inl rfl), show all_ h = all_ k from s.at_ (.inr rfl)]
  device _ _ _ := .rfl
  one m o := o.2 m
  idle {h s} w _ no := have all := same_unless w no; ⟨fun r x => hasR_all (line_idle w no _) (all r.part) _ _ x, fun w' p x => hasR_all (line_idle w no _) (all p) w' none x⟩
  quiet {h s r x} _ no := by
    have ⟨a, b, c⟩ := quiet_ no
    refine ⟨a, b, fun e => ?_⟩
    subst e
    have l : line F (.record s :: h) r.part = line F h r.part := Classical.not_not.mp (not_or.mp (not_or.mp no).1).1
    show _ ∨ _ ↔ _ ∨ _
    refine or_congr (by have := congrArg (fun S => S.once r) l; exact Eq.to_iff this) (exists_congr fun k => exists_congr fun q => ⟨fun ⟨a, b, z⟩ => ⟨a, (c q z.2.2).mp b, z⟩, fun ⟨a, b, z⟩ => ⟨a, (c q z.2.2).mpr b, z⟩⟩)
  still {h x} act _ := by
    have k : ∀ v, x.body = .says v → Word.stands v = false := fun v e => absurd ⟨v, e⟩ act
    have same := fun p q => same_beside (F := F) (g := g) (h := h) (act_about act) k p q
    have ln := fun p => line_plain (F := F) (h := h) k p
    have ha : ∀ p w n y, HasR F g (.record x :: h) p w n y ↔ HasR F g h p w n y := fun p => hasR_all (ln p) fun q => (same p q).1
    have hn : ∀ {r}, r.isWord → (Here (.record x :: h) r ↔ Here h r) := fun w => ⟨fun ⟨i, d⟩ => ⟨(List.mem_cons.mp i).resolve_left fun q => act (by cases q; exact w), d⟩, fun ⟨i, d⟩ => ⟨.tail _ i, d⟩⟩
    refine ⟨fun s => ?_, fun r => ⟨fun y => ⟨ha _ _ _ y, ?_⟩, ?_⟩, fun w p => ⟨rfl, fun y => ha p w none y⟩⟩
    · show _ ∧ _ ∧ _ ↔ _ ∧ _ ∧ _
      by_cases w : s.isWord
      case neg => exact ⟨fun z => absurd z.2.1 w, fun z => absurd z.2.1 w⟩
      refine and_congr (hn w) (and_congr .rfl ?_)
      simp only [ha, (same s.part s).1]
      split
      · exact .rfl
      refine and_congr .rfl ?_
      -- Nobody comes by an act, and nobody confirms by one.
      have less := going_less (F := F) (T := all_ h) (U := all_ (.record x :: h)) (handed_up fun r a => at_cons.mpr (.inr a)) (followed_up fun r a => at_cons.mpr (.inr a))
      have down : ∀ {p r}, r.isWord → At (.record x :: h) p r → At h p r := fun w a => ⟨(hn w).mp a.1, a.2⟩
      have yes : ∀ {p n d w'}, Yes (At (.record x :: h) p) n d w' → Yes (At h p) n d w' := fun ⟨a, e', b, c, d, e⟩ => ⟨a, e', down ⟨_, d⟩ b, c, d, e⟩
      have less := less fun n C z _ e => ⟨fun ⟨a, ⟨t, b, c, q, m⟩, ⟨k, l, d⟩, y⟩ => ⟨down ⟨_, d.1⟩ a, ⟨t, b, c, q, half_up (fun _ => And.imp yes (wanted_of fun _ a b => down ⟨_, b⟩ a)) m⟩, ⟨k, l, d⟩, y.imp id yes⟩,
        fun ⟨a, b, N, c, t, d, i, j, k, tk⟩ => ⟨down ⟨_, tk.choose_spec.choose_spec.2.1⟩ a, b, N, down ⟨_, tk.choose_spec.choose_spec.1⟩ c, t, d, i, j, k, took_up (fun _ _ _ => yes) tk⟩⟩
      have used : Used F (.record x :: h) s ↔ Used F h s := exists_congr fun n => exists_congr fun y => by rw [(less n).2]
      unfold InForce; rw [used]
    · show _ ∧ _ ↔ _ ∧ _
      refine and_congr (forall_congr' fun _ => forall_congr' fun k' => forall_congr' fun _ => ?_) (not_congr (ha _ _ _ y))
      have := same r.part
      rw [ln] at this ⊢
      exact barred_near (fun q _ => (this q).1) (fun q _ _ => (this q).2) (rooted_past fun w => absurd w act) _
    · show _ ∨ _ ↔ _ ∨ _
      refine or_congr (by have := congrArg (fun S => S.once r) (ln r.part); exact Eq.to_iff this) ?_
      simp only [(same r.part _).2]
  somebody h := by
    obtain ⟨s, _, e, _⟩ := now_first (F := F) h everywhere
    exact ⟨s.who, .inr ⟨nofun, .inl ⟨0, e, .inr fun _ d _ _ l => absurd l (Nat.not_lt_zero _)⟩⟩⟩
  settled {h s q l} b c later := by
    obtain ⟨a, w, c⟩ := c
    have n : aboutRight s = false := by unfold aboutRight; rw [b]
    rw [n] at c
    refine ⟨⟨List.mem_append_left _ a.1, a.2⟩, w, ?_⟩
    rw [n]
    refine ⟨fun v x e t => ?_, fun z => (by rcases z with ⟨_, _, _, e⟩ | ⟨_, e⟩ <;> rw [b] at e <;> cases e)⟩
    have := c.1 v x e t
    rw [b] at e; cases e; cases t
    exact this.imp id fun z => absurd rfl z.1
  bound _ _ _ _ _ := rfl
  dropped {h s m} b c later := by
    obtain ⟨a, w, c⟩ := c
    have n : aboutRight s = false := by unfold aboutRight; rw [b]
    rw [n] at c
    refine ⟨⟨List.mem_append_left _ a.1, a.2⟩, w, ?_⟩
    rw [n]
    refine ⟨fun v x e t => ?_, fun z => (by rcases z with ⟨_, _, _, e⟩ | ⟨_, e⟩ <;> rw [b] at e <;> cases e)⟩
    have := c.1 v x e t
    rw [b] at e; cases e; cases t
    exact this.imp id fun z => absurd rfl z.1
  steady {h s t} w ne no := by
    have ⟨a, _⟩ := not_or.mp (no .manage)
    have ⟨l, f⟩ := not_or.mp a
    have l := Classical.not_not.mp l
    have here : Here (.record s :: h) t ↔ Here h t := ⟨fun ⟨m, d⟩ => ⟨(List.mem_cons.mp m).resolve_left fun q => ne (by cases q; rfl), d⟩, fun ⟨m, d⟩ => ⟨.tail _ m, d⟩⟩
    show Counting_ F g _ t ↔ Counting_ F g _ t
    unfold Counting_
    refine and_congr here (and_congr_right fun _ => ?_)
    rw [propext (Classical.not_not.mp f), l]
    split
    · by_cases c : s.doc = home ∧ s.part = t.part
      · obtain ⟨d, e⟩ := c
        have L := line_good (F := F) h t.part
        have near : ∀ q, About g q t.who .manage → (Counts (line F h t.part) g (more s (At h t.part)) q ↔ Counts (line F h t.part) g (At h t.part) q) := fun q ab =>
          counts_far L (fun c => (not_or.mp (not_or.mp (no .manage)).2).1 ⟨e, .manage, g.manage, c⟩) q (.about q ab)
        rw [show At (.record s :: h) t.part = more s (At h t.part) by rw [← e]; exact at_here d, counts_iff L, counts_iff L, more_but ne]
        exact and_congr_right fun _ => or_congr (keeps_same fun _ _ j ej q _ ab => by cases ej; exact near q ab) (exists_congr fun a => and_congr_left fun _ => stands_same L fun q _ ab => near q ab)
      · rw [at_other c]
    · exact and_congr (forall_congr' fun v => forall_congr' fun x => forall_congr' fun _ => forall_congr' fun _ => (quiet_ (no x)).1) .rfl
  reading {h s u} b su x sx := by
    -- If it is about any right, then about one to see something.
    have tg : ∀ {v j}, target g s = some (v, j) → ∃ y, y.sees = true ∧ g.of y = some j := fun {v j} e => by
      unfold target at e; rw [b] at e
      cases u <;> first | cases su | cases e | (obtain ⟨_, e', e''⟩ := Option.map_eq_some_iff.mp e; cases e''; exact ⟨_, su, e'⟩)
    have l1 := fun p => line_plain (F := F) (h := h) (s := s) (fun v e => by rw [b] at e; cases e; cases u <;> first | rfl | cases su) p
    have l2 := fun p => line_plain (F := F) (h := h) (s := s.mum) (fun v e => by cases e; rfl) p
    have all : ∀ p v n, HasR F g (.record s :: h) p v n x → HasR F g (.record s.mum :: h) p v n x := fun p v n i => by
      by_cases c : s.doc = home ∧ s.part = p
      · obtain ⟨d, rfl⟩ := c
        have e : At (.record s.mum :: h) s.part = more s.mum (At h s.part) := at_here (s := s.mum) d
        have L := line_good (F := F) h s.part
        unfold HasR at i ⊢
        rw [at_here d, l1] at i
        rw [e, l2]
        refine i.imp id (And.imp id fun i => ?_)
        cases ek : g.of x with
        | none => unfold Has at i ⊢; rw [ek] at i ⊢; exact i.imp keeps_free.mp fun ⟨_, z, _⟩ => nomatch z
        | some k =>
          have ne : ∀ v, ¬ Concerns g (more s (At h s.part)) v k s := fun v c => by
            cases c with
            | about _ a => obtain ⟨y, sy, e'⟩ := tg a.1; exact (g.sees x y sx sy).elim (fun z => z (ek.trans e'.symm)) fun z => by rw [ek] at z; cases z
            | decides _ v' a => obtain ⟨y, sy, e'⟩ := tg a.1; exact (g.sees .manage y rfl sy).elim (fun z => z (g.manage.trans e'.symm)) fun z => by rw [g.manage] at z; cases z
          have mum : target g s.mum = none := rfl
          exact (has_near L (fun q ab => (counts_far L (ne v) q (.about q ab)).trans (aside L mum q).symm) x ek n).mp i
      · have e1 := at_other (h := h) c; have e2 := at_other (h := h) (s := s.mum) c
        unfold HasR at i ⊢; rw [e1, l1] at i; rw [e2, l2]; exact i
    exact ⟨fun r => all _ _ _, fun v p => all _ _ _⟩
end Placed
end Ecrdt.One
