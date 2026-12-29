import Rest
/-! **One owner** (`Signed.owner`). Nobody else can put them out, and they are asked first what came first. Everybody else is equal. That cures the two cases in which equal managers can do nothing: two alone, and one bad
    manager with invented friends (`owner_fixes`, `two_with_owner`). An owner who is there ends every quarrel with one word (`owner_settles` in `Settles`).

    The price is that everybody has to trust the owner. Nobody can ever be rid of one who does not go (`owner_stays`), and that is so of a dead one, and of a thief who has their devices. They go by leaving
    (`Several.leaves`), and then all are equal (`all_equal_now`), or by handing over to somebody who agrees (`hands_over`). Once they have gone, and the others have confirmed it, they cannot come back
    (`fixed_row`). -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A B F T : S → Prop} {first L own : Who → Prop} {o : Who}

/-! ## Whoever owns it stays -/

/-- The owner is there and is the owner, and nobody has heard an offer from them. -/
structure Owns (w : Signed S) (B : S → Prop) (o : Who) (r : Roll S) : Prop where
  own : ∀ p, r.owner p ↔ p = o
  has : r.has o
  said : ∀ m, r.said m → B m
section
variable (never : ∀ n, B n → w.by_ n = o → w.does n ≠ .out o ∧ (∀ p, w.does n ≠ .hand p) ∧ ∀ l, w.does n = .these l → o ∈ l)
include never
theorem owns_step {asked : Who → Prop} {G : S → Prop} (gb : ∀ n, G n → B n) {r : Roll S} (i : Owns w B o r) {n : S} (bn : B n) : Owns w B o (r.then_ w G asked n) := by
  have says : ∀ m, (r.says w n).said m → B m := fun m s => s.elim (fun s => by rw [s.1]; exact bn) fun s => i.said m s.1
  unfold Roll.then_; split
  · rename_i wo
    unfold Works at wo; unfold Roll.with_
    split at wo <;> rename_i d
    · exact ⟨i.own, .inr i.has, fun m s => says m s.1⟩
    · rename_i p
      have ne : o ≠ p := by
        rintro rfl; have y := wo.1.2; rw [d] at y; exact (never n bn (y.2.2 ((i.own _).mpr rfl))).1 d
      exact ⟨fun q => ⟨fun h => (i.own q).mp h.2, fun e => ⟨e ▸ ne, (i.own q).mpr e⟩⟩, ⟨ne, i.has⟩, fun m s => says m s.1⟩
    · rename_i l
      have ol : o ∈ l := (wo.2.2.2 o ((i.own o).mpr rfl)).elim id fun ⟨u, gu, bu, du, _⟩ => (never u (gb u gu) bu).2.2 l du
      exact ⟨fun q => ⟨fun h => (i.own q).mp h.2, fun e => ⟨e ▸ ol, (i.own q).mpr e⟩⟩, ol, fun m s => says m s.1⟩
    · have y := wo.2; rw [d] at y; obtain ⟨_, m, s, ow, dm, _⟩ := y
      exact absurd dm ((never m (i.said m s) ((i.own _).mp ow)).2.1 _)
    · exact wo.elim
  · exact ⟨i.own, i.has, says⟩
/-- **Nobody can put out an owner, nor take their place** (RIGHTS-13), whatever anybody signs and however many they are. The owner is on every list that can come out, and it is theirs in all of them, as long as they
    do not leave, do not hand over, and do not sign a list without themselves. So nobody can ever be rid of one who is dead, or whose devices somebody has stolen. -/
theorem owner_stays (own : w.owner = some o) (hf : first o) {e : Roll S} (c : Comes w B (start w first) e) : e.has o ∧ ∀ p, e.owner p ↔ p = o := by
  obtain ⟨t, g, stop, x⟩ := c
  have ends : ∀ {G : S → Prop} {r e : Roll S}, (∀ n, G n → B n) → Owns w B o r → Ends w r G e → Owns w B o e := by
    rintro G r e gb i ⟨l, hl, rfl⟩
    have go : ∀ (l : List S) (r' : Roll S), (∀ n ∈ l, G n) → Owns w B o r' → Owns w B o (l.foldl (Roll.then_ w G r.has) r') := by
      intro l; induction l with
      | nil => exact fun _ _ i => i
      | cons a l ih => intro r' sub i; rw [List.foldl_cons]; exact ih _ (fun n m => sub n (.tail _ m)) (owns_step never gb i (gb a (sub a (.head _))))
    exact go l r (fun n m => (hl.all n).mp m) i
  have it : Owns w B o t.roll := by
    clear x stop
    induction g with
    | here => exact ⟨fun p => ⟨fun h => by have := h.1; rw [own] at this; cases this; rfl, fun e => by rw [e]; exact ⟨own, hf⟩⟩, hf, fun _ => False.elim⟩
    | on u K _ k ih =>
      obtain ⟨e, x⟩ := k.can
      have i := ends (fun n kn => (k.live n kn).here) ih x
      exact ⟨fun p => (k.toFirst.owner x p).trans (i.own p), (k.toFirst.has x o).mpr i.has, fun m s => i.said m (s e x)⟩
  have i := ends (fun n l => l.here) it x
  exact ⟨i.has, i.own⟩
theorem owns_steps : ∀ (cs : List S) (r : Roll S), (∀ c ∈ cs, B c) → Owns w B o r → Owns w B o (cs.foldl (Roll.step w) r)
  | [], _, _, i => i
  | c :: cs, r, sub, i => owns_steps cs _ (fun d m => sub d (.tail _ m)) (owns_step never (fun n e => by rw [show n = c from e]; exact sub c (.head _)) i (sub c (.head _)))
end

/-! ## What the owner has confirmed is fixed -/

section
variable {H : Who → Prop} {cs : List S} (few : Few (Both A T)) (changes : ∀ n, n ∈ cs ↔ A n ∧ w.does n ≠ .nothing) (one : ∀ c ∈ cs, ∀ l, w.does c ≠ .these l) (row : cs.Pairwise fun a b => w.after b a)
  (new : ∀ n m, A n → T m → ¬ w.knows n m)
include few changes one row new
/-- **What was confirmed stays, also where it takes several, and also with an owner** (E5). Changes were made one after the other. Each was confirmed by those who were asked then (`Firm`): by an owner who is honest, or by
    more than half, of whom not more than half are cheats, or one alone, where there is no owner, or where the owner had confirmed it too, whoever they are, or has said nothing. Then nothing that people sign who are not on the list changes anything. An owner who has left, or
    has handed over and was put out, is such a person.

    As long as somebody manages alone nobody else can confirm anything. They have to be honest then. -/
theorem fixed_row (conf : ∀ a c b, cs = a ++ c :: b → let r := a.foldl (Roll.step w) (start w first).roll
      Firm r H (fun p => ∃ m, A m ∧ w.by_ m = p ∧ w.knows m c ∧ w.own m) (fun _ => False) ∨ ∃ p, H p ∧ ∀ q, r.has q → q = p)
    (honest : ∀ m, T m → H (w.by_ m) → ∀ n, A n → w.knows m n) (out : ∀ m, T m → ¬ (cs.foldl (Roll.step w) (start w first).roll).has (w.by_ m)) :
    Shown w (Both A T) first (cs.foldl (Roll.step w) (start w first).roll).has (cs.foldl (Roll.step w) (start w first).roll).owner :=
  still_out few ((in_a_row_all cs (start w first) (fun c m => ⟨((changes c).mp m).1, id, ((changes c).mp m).2, one c m⟩) row (fun n l => (changes n).mpr ⟨l.here, l.change⟩) fun a c b e => conf a c b e).weaken
    fun r e => by rw [e]; exact ⟨rfl, rfl⟩) new honest out
/-- **One confirmation by the owner is enough, for good.** The owner is honest, and has signed something that names all that was done. Nobody else has confirmed anything. Then whoever is out can sign whatever they like,
    a year later, however many they are, and with whatever friends they had let in when they still managed. -/
theorem owner_fixes (own : w.owner = some o) (hf : first o) (never : ∀ n, A n → w.by_ n = o → w.does n ≠ .out o ∧ (∀ p, w.does n ≠ .hand p) ∧ ∀ l, w.does n = .these l → o ∈ l) {z : S} (az : A z) (his : w.by_ z = o) (self : w.own z)
    (all : ∀ c ∈ cs, w.knows z c) (out : ∀ m, T m → ¬ (cs.foldl (Roll.step w) (start w first).roll).has (w.by_ m)) : Shown w (Both A T) first (cs.foldl (Roll.step w) (start w first).roll).has (· = o) := by
  have i0 : Owns w A o (start w first).roll := ⟨fun p => ⟨fun h => by have := h.1; rw [own] at this; cases this; rfl, fun e => by rw [e]; exact ⟨own, hf⟩⟩, hf, fun _ => False.elim⟩
  have sub : ∀ {a b}, cs = a ++ b → ∀ c ∈ a, A c := fun e c m => ((changes c).mp (by rw [e]; exact List.mem_append_left _ m)).1
  have i := fun {a b} (e : cs = a ++ b) => owns_steps never a _ (sub e) i0
  have last := i (a := cs) (b := []) (by simp)
  have := fixed_row (H := (· = o)) few changes one row new (fun a c b e => .inl (.own (i e).own rfl ⟨z, az, his, all c (by rw [e]; simp), self⟩)) (fun m tm e => absurd last.has (by rw [← e]; exact out m tm)) out
  rwa [show (cs.foldl (Roll.step w) (start w first).roll).owner = (· = o) from funext fun p => propext (last.own p)] at this
end
/-- **Two share a document, and it is Alice's** (compare `Cannot.two_alone`). She puts Mallory out. A year later he says that he had put her out first, and that he had let in a friend, and whatever else he likes. He is out, and
    nothing is open. Nobody had to confirm anything. -/
theorem two_with_owner {alice mallory : Who} (ne : alice ≠ mallory) (own : w.owner = some alice) {x : S} (dx : w.does x = .out mallory) (bx : w.by_ x = alice) (few : Few T) (new : ∀ m, T m → ¬ w.knows x m)
    (his : ∀ m, T m → w.by_ m ≠ alice) (self : w.own x) : Shows w (Both (· = x) T) (· ∈ [alice, mallory]) (· = alice) := by
  have r1 : ([x].foldl (Roll.step w) (start w (· ∈ [alice, mallory])).roll).has = (· = alice) := by
    have wo : Works w (· = x) (start w (· ∈ [alice, mallory])).roll.has (start w (· ∈ [alice, mallory])).roll x := by
      have m : ∀ p, (start w (· ∈ [alice, mallory])).roll.owner p ↔ p = alice := fun p => by
        show w.owner = some p ∧ p ∈ _ ↔ _; rw [own]; exact ⟨fun h => (Option.some.inj h.1).symm, fun e => by rw [e]; simp⟩
      unfold Works May; rw [dx]
      exact ⟨⟨by show w.by_ x ∈ _; rw [bx]; simp, .inl (by simp [start, opening]), ⟨alice, ne, by simp [start, opening]⟩, fun o => absurd ((m _).mp o).symm ne⟩, .inr (.inl ((m _).mpr bx))⟩
    show ((start w (· ∈ [alice, mallory])).roll.step w x).has = _
    rw [show (start w (· ∈ [alice, mallory])).roll.step w x = _ from then_works wo]; unfold Roll.with_; rw [dx]
    funext p; simp only [Roll.says, start, opening, List.mem_cons, List.not_mem_nil, or_false, eq_iff_iff]
    exact ⟨fun h => h.2.resolve_right h.1, fun e => ⟨e ▸ ne, .inl e⟩⟩
  have := owner_fixes (w := w) (A := (· = x)) (cs := [x]) (first := (· ∈ [alice, mallory])) (few_both (few_one x) few) (fun n => by simp only [List.mem_singleton]; exact ⟨fun e => ⟨e, by rw [e, dx]; simp⟩, And.left⟩)
    (by simp [dx]) (by simp) (fun n m e t => (show n = x from e) ▸ new m t) own (by simp) (fun n e _ => by rw [show n = x from e, dx]; simp [ne.symm]) (z := x) rfl bx self (by simpa using w.self x)
    fun m t => by rw [r1]; exact his m t
  have s := shown_list this; rwa [r1] at s

/-- **Two whom an owner leaves behind are enough to be rid of the third.** Alice owns it, and has died, or is away and has said nothing. Bob puts out Mallory (`x`), and Carol has signed something since (`c`). Then whatever Mallory
    and anybody else signs who is not one of the three, a year later, the three are there and nothing is open. Alice is not counted. If she were, three of the four would have to confirm it, and there are only two. -/
theorem after_her {alice bob carol mallory : Who} (four : [alice, bob, carol, mallory].Nodup) (one : w.takes ≤ 1) (own : w.owner = some alice) {x c : S} (dx : w.does x = .out mallory) (dc : w.does c = .nothing) (bx : w.by_ x = bob)
    (bc : w.by_ c = carol) (kc : w.knows c x) (few : Few T) (new : ∀ m, T m → ¬ w.knows x m ∧ ¬ w.knows c m) (his : ∀ m, T m → w.by_ m ∉ [alice, bob, carol]) (they : w.own x ∧ w.own c) :
    Shows w (Both (· ∈ [x, c]) T) (· ∈ [alice, bob, carol, mallory]) (· ∈ [alice, bob, carol]) := by
  simp only [List.nodup_cons, List.mem_cons, List.not_mem_nil, or_false, not_or, not_false_eq_true, List.nodup_nil, and_true] at four
  obtain ⟨⟨h1, h2, h3⟩, ⟨h4, h5⟩, h6⟩ := four
  let r := (start w (· ∈ [alice, bob, carol, mallory])).roll
  have rh : ∀ p, r.has p ↔ p = alice ∨ p = bob ∨ p = carol ∨ p = mallory := fun p => by simp [r, start, opening]
  have m : ∀ p, r.owner p ↔ p = alice := fun p => by
    show w.owner = some p ∧ p ∈ _ ↔ _; rw [own]; exact ⟨fun h => (Option.some.inj h.1).symm, fun e => by rw [e]; simp⟩
  have wo : Works w (· = x) r.has r x := by
    unfold Works May; rw [dx]
    exact ⟨⟨(rh _).mpr (.inr (.inl bx)), .inl ((rh _).mpr (by simp)), ⟨bob, h5, (rh _).mpr (by simp)⟩, fun o => absurd ((m _).mp o).symm h3⟩, .inr (enough_one one _ _)⟩
  have r1 : ([x].foldl (Roll.step w) r).has = (· ∈ [alice, bob, carol]) := by
    show (r.step w x).has = _; rw [show r.step w x = _ from then_works wo]; unfold Roll.with_; rw [dx]
    funext p; show (p ≠ mallory ∧ r.has p) = _; rw [rh]; simp only [List.mem_cons, List.not_mem_nil, or_false, eq_iff_iff]
    exact ⟨fun ⟨a, b⟩ => b.imp id fun b => b.imp id fun b => b.resolve_right a, fun b => ⟨by rcases b with e | e | e <;> rw [e] <;> assumption, b.imp id fun b => b.imp id .inl⟩⟩
  have mem : ∀ {n}, n ∈ [x, c] → n = x ∨ n = c := fun k => by simpa using k
  have conf : Firm r (· ∈ [alice, bob, carol]) (fun p => ∃ n, n ∈ [x, c] ∧ w.by_ n = p ∧ w.knows n x ∧ w.own n) fun _ => False := by
    have silent : ¬ ∃ n, n ∈ [x, c] ∧ w.by_ n = alice ∧ w.knows n x ∧ w.own n := by
      rintro ⟨n, k, b, _⟩
      rcases mem k with rfl | rfl
      · exact h1 (b.symm.trans bx)
      · exact h2 (b.symm.trans bc)
    refine .inr ⟨fun o k => .inr ⟨by simp [(m o).mp k], id⟩, ⟨[bob, carol, mallory], [bob, carol], fun p => ⟨fun k => ?_, fun ⟨k, o⟩ => ?_⟩, by simp [h4, h5, h6], by simp [h4], fun p k => ?_, by simp, by simp⟩, ?_⟩
    · simp only [List.mem_cons, List.not_mem_nil, or_false] at k
      exact ⟨(rh p).mpr (.inr k), fun o => by have := (m p).mp o; subst this; exact (k.elim h1 fun k => k.elim h2 h3).elim⟩
    · rcases (rh p).mp k with e | k
      · subst e; exact absurd (o ((m _).mpr rfl)) silent
      · simpa using k
    · simp only [List.mem_cons, List.not_mem_nil, or_false] at k
      rcases k with rfl | rfl
      · exact ⟨⟨(rh _).mpr (by simp), fun o => absurd ((m _).mp o).symm h1⟩, x, by simp, bx, w.self x, they.1⟩
      · exact ⟨⟨(rh _).mpr (by simp), fun o => absurd ((m _).mp o).symm h2⟩, c, by simp, bc, kc, they.2⟩
    · rintro ⟨_, y, _, _, nd, k, _, two⟩
      have all : ∀ p ∈ y, p = mallory := fun p mp => by
        have ⟨⟨a, _⟩, b⟩ := k p mp; have b := b.resolve_left id
        simp only [List.mem_cons, List.not_mem_nil, or_false, not_or] at b
        exact (((rh p).mp a).resolve_left b.1 |>.resolve_left b.2.1).resolve_left b.2.2
      match y, nd, two with
      | a :: b :: _, nd, _ => exact (List.nodup_cons.mp nd).1 (by rw [all a (.head _), ← all b (.tail _ (.head _))]; exact .head _)
  have res := fixed_row (w := w) (A := (· ∈ [x, c])) (T := T) (cs := [x]) (first := (· ∈ [alice, bob, carol, mallory])) (H := (· ∈ [alice, bob, carol])) (few_both (few_list _) few)
    (fun n => ⟨fun e => by rw [List.mem_singleton.mp e, dx]; simp, fun ⟨k, d⟩ => (mem k).elim (fun e => by simp [e]) fun e => absurd (e ▸ dc) d⟩)
    (by simp [dx]) (by simp) (fun n u k t => (mem k).elim (fun e => e ▸ (new u t).1) fun e => e ▸ (new u t).2)
    (fun a u b e => by
      match a, e with
      | [], e => cases e; exact .inl conf
      | _ :: _, e => simp at e) (fun u t h => absurd h (his u t)) fun u t h => his u t (by rw [r1] at h; exact h)
  have s := shown_list res; rwa [r1] at s

/-! ## Handing over

    That is what the rule does. The library puts every word aside by which an owner hands on, because nobody else has to confirm it (`../whole/Handing.lean`). -/

/-- **An owner hands their place to somebody, who takes it** (RIGHTS-34). The offer alone changes nothing, and once it is taken the document is theirs. The old owner still manages, as everybody else does, and from then on can be put
    out. (An offer can be made long before it is needed, and taken when the owner has died, RIGHTS-15. Until it is taken the owner can take it back by making another, or one to themselves.) -/
theorem hands_over (few : Few A) (ground : Grounded w A) {p : Who} (h : Shown w A first L (· = o)) (on : L o) (lp : L p) (ne : p ≠ o) {x y : S} (ax : ∀ n, A n → w.after x n) (ay : ∀ n, A n → w.after y n) (yx : w.after y x)
    (bx : w.by_ x = o) (dx : w.does x = .hand p) (by_ : w.by_ y = p) (dy : w.does y = .hand p) : Shown w (Both A (· = x)) first L (· = o) ∧ Shown w (Both (Both A (· = x)) (· = y)) first L (· = p) := by
  obtain ⟨r, rest, hl, ho⟩ := h.rest few ground
  have one : ∀ {n p}, w.does n = .hand p → ∀ l, w.does n ≠ .these l := fun d l e => by rw [d] at e; cases e
  have w1 : ¬ Works w (· = x) r.has r x := by unfold Works May; rw [dx]; exact fun h => ne (h.2.1.symm.trans bx)
  have e1 : r.step w x = r.says w x := then_not w1
  have r1 := rest.step (one dx) ax
  have s1 := r1.shown; rw [e1] at s1
  have s1' : Shown w (Both A (· = x)) first L (· = o) := by rw [← hl, ← ho]; exact s1
  refine ⟨s1', ?_⟩
  have after : ∀ n, Both A (· = x) n → w.after y n := fun n h => h.elim (ay n) fun e => e ▸ yx
  have fy := r1.full after; rw [e1] at fy
  have w2 : Works w (· = y) (r.says w x).has (r.says w x) y := by
    unfold Works May; rw [dy]
    refine ⟨fy.1.mpr (by show r.has _; rw [hl, by_]; exact lp), by_, x, .inl ⟨rfl, ?_⟩, by show r.owner _; rw [ho, bx], by rw [dx, by_], yx.1⟩
    unfold Stands; rw [dx]; exact ⟨(rest.full ax).1.mpr (by rw [hl, bx]; exact on), by rw [bx]; exact ne, by rw [ho, bx], (rest.full ax).2 p⟩
  have s2 := (r1.step (one dy) after).shown
  rw [e1, show (r.says w x).step w y = _ from then_works w2] at s2
  unfold Roll.with_ at s2; rw [dy] at s2; rw [← hl]; exact s2
/-- **An offer is over when that person is put out**, like everything else that was said for them. Alice had offered her place to Mallory, or anybody had said whatever they like (`A`). Then she puts him out (`x`). Later she
    lets him in again (`y`), and he says that he takes it (`z`). He manages, as everybody else does, and it is still hers. -/
theorem offer_over (few : Few A) (ground : Grounded w A) {p : Who} (h : Shown w A first L (· = o)) (on : L o) (lp : L p) (ne : p ≠ o) {x y z : S} (ax : ∀ n, A n → w.after x n) (ay : ∀ n, Both A (· = x) n → w.after y n)
    (az : ∀ n, Both (Both A (· = x)) (· = y) n → w.after z n) (bx : w.by_ x = o) (dx : w.does x = .out p) (by_ : w.by_ y = o) (dy : w.does y = .in_ p) (dz : w.does z = .hand p) :
    Shown w (Both (Both (Both A (· = x)) (· = y)) (· = z)) first L (· = o) := by
  obtain ⟨r, rest, hl, ho⟩ := h.rest few ground
  have own : ∀ {q}, r.owner q ↔ q = o := by rw [ho]
  have fx := rest.full ax
  have w1 : Works w (· = x) r.has r x := by
    unfold Works May; rw [dx]
    exact ⟨⟨fx.1.mpr (by rw [hl, bx]; exact on), .inl (by rw [hl]; exact lp), ⟨o, ne.symm, by rw [hl]; exact on⟩, fun q => absurd (own.mp q) ne⟩, .inr (.inl (by rw [bx]; exact own.mpr rfl))⟩
  have r1 := rest.step (by rw [dx]; simp) ax
  have fy := r1.full ay
  have e1 : r.step w x = (r.says w x).with_ w (· = x) r.has x := then_works w1
  have h1 : (r.step w x).has = fun q => q ≠ p ∧ L q := by rw [e1]; unfold Roll.with_; rw [dx]; exact funext fun q => by rw [← hl]; rfl
  have o1 : ∀ q, (r.step w x).owner q ↔ q = o := fun q => by rw [e1]; unfold Roll.with_; rw [dx]; exact ⟨fun k => own.mp k.2, fun e => ⟨e ▸ ne.symm, own.mpr e⟩⟩
  have s1 : ∀ m, (r.step w x).said m → w.does m ≠ .hand p := fun m s d => by
    rw [e1] at s; unfold Roll.with_ at s; rw [dx] at s; exact (s.2.2 (.inr d)).1 (by show r.has p; rw [hl]; exact lp)
  have w2 : Works w (· = y) (r.step w x).has (r.step w x) y := by
    unfold Works May; rw [dy]; exact ⟨⟨fy.1.mpr (by rw [h1, by_]; exact ⟨ne.symm, on⟩), fy.2 p⟩, .inl (by rw [by_]; exact (o1 o).mpr rfl)⟩
  have r2 := r1.step (by rw [dy]; simp) ay
  have e2 : (r.step w x).step w y = ((r.step w x).says w y).with_ w (· = y) (r.step w x).has y := then_works w2
  have h2 : ((r.step w x).step w y).has = L := by
    rw [e2]; unfold Roll.with_; rw [dy]; refine funext fun q => propext ⟨fun k => ?_, fun k => ?_⟩
    · rcases k with e | k
      · exact e ▸ lp
      · rw [show ((r.step w x).says w y).has = (r.step w x).has from rfl, h1] at k; exact k.2
    · by_cases e : q = p
      · exact .inl e
      · exact .inr (by show (r.step w x).has q; rw [h1]; exact ⟨e, k⟩)
  have o2 : ((r.step w x).step w y).owner = (· = o) := by rw [e2]; unfold Roll.with_; rw [dy]; exact funext fun q => propext (o1 q)
  have w3 : ¬ Works w (· = z) ((r.step w x).step w y).has ((r.step w x).step w y) z := by
    unfold Works May; rw [dz]; rintro ⟨_, b, m, s, _, d, _⟩
    rw [b] at d; rw [e2] at s; unfold Roll.with_ at s; rw [dy] at s
    exact s.1.elim (fun e => by rw [e.1, dy] at d; cases d) fun k => s1 m k.1 d
  have r3 := r2.step (by rw [dz]; simp) az
  have := r3.shown; rw [show ((r.step w x).step w y).step w z = ((r.step w x).step w y).says w z from then_not w3] at this
  rw [← h2, ← o2]; exact this

/-! ## Once there is no owner any more -/

/-- The same document, if nobody had been chosen as its owner. -/
def Signed.free (w : Signed S) : Signed S := { w with owner := none }
theorem free_ends {r e : Roll S} {K : S → Prop} : Ends w.free r K e ↔ Ends w r K e := exists_congr fun _ => and_congr_left fun _ => ⟨fun h => ⟨h.once, h.all, h.fits⟩, fun h => ⟨h.once, h.all, h.fits⟩⟩
theorem free_live {t : Point S} (n : S) : Live w.free A t n ↔ Live w A t n := by
  constructor
  · intro l; induction l with | on n a b c d => exact .on n a b c d | through n g a b c _ d e ih => exact .through n g a b c ih d e
  · intro l; induction l with | on n a b c d => exact .on n a b c d | through n g a b c _ d e ih => exact .through n g a b c ih d e
theorem free_first {t : Point S} {K : S → Prop} : First w.free A t K ↔ First w A t K := by
  have lv := @free_live S w A t
  have eL : Live w.free A t = Live w A t := funext fun n => propext (lv n)
  have past : ∀ {L : S → Prop} {n m : S}, Past w.free L n m ↔ Past w L n m := by
    intro L n m; constructor <;> intro p <;> induction p with
    | own n m k => exact .own n m k
    | by_ n g m k l _ ih => exact .by_ n g m k l ih
  have bef : ∀ c y, Before w.free A (Live w.free A t) t.roll c y ↔ Before w A (Live w A t) t.roll c y := fun c y => by rw [eL]; unfold Before; rw [past, past]; exact .rfl
  constructor
  · exact fun h => ⟨h.some, fun n k => (lv n).mp (h.live n k), fun c y k l n => (bef c y).mp (h.before c y k ((lv y).mpr l) n), let ⟨e, x⟩ := h.can; ⟨e, free_ends.mp x⟩, fun e e' x x' => h.same e e' (free_ends.mpr x) (free_ends.mpr x')⟩
  · exact fun h => ⟨h.some, fun n k => (lv n).mpr (h.live n k), fun c y k l n => (bef c y).mpr (h.before c y k ((lv y).mp l) n), let ⟨e, x⟩ := h.can; ⟨e, free_ends.mpr x⟩, fun e e' x x' => h.same e e' (free_ends.mp x) (free_ends.mp x')⟩
theorem free_next {t : Point S} {K : S → Prop} : Next w.free A t K ↔ Next w A t K :=
  ⟨fun h => ⟨free_first.mp h.toFirst, fun K' k => h.least K' (free_first.mpr k)⟩, fun h => ⟨free_first.mpr h.toFirst, fun K' k => h.least K' (free_first.mp k)⟩⟩
theorem free_with (t : Point S) (K : S → Prop) : t.with_ w.free K = t.with_ w K := by unfold Point.with_ Roll.fix; simp only [free_ends]
theorem free_goes {s t : Point S} : Goes w.free A s t ↔ Goes w A s t := by
  constructor
  · intro g; induction g with | here => exact .here | on u K _ k ih => rw [free_with]; exact .on u K ih (free_next.mp k)
  · intro g; induction g with | here => exact .here | on u K _ k ih => rw [← free_with]; exact .on u K ih (free_next.mpr k)
theorem free_comes {s : Point S} {e : Roll S} : Comes w.free A s e ↔ Comes w A s e := exists_congr fun t => and_congr free_goes (and_congr (forall_congr' fun _ => not_congr free_next) (by
  rw [show Live w.free A t = Live w A t from funext fun n => propext (free_live n)]; exact free_ends))
/-- **After an owner has left all are equal.** Nothing is open, nobody waits, and it is nobody's any more. Then it goes on as if the document had begun today with these people, and had never had an owner. -/
theorem all_equal_now (fewA : Few A) (fewF : Few F) (ground : Grounded w A) (h : Shown w A first L fun _ => False) (quiet : Calm w A first) (fo : Follows w A F) (X : Who → Prop) :
    Lists w (Both A F) first X ↔ Lists w.free F L X := by
  unfold Lists; rw [start_simple rfl L]
  exact (from_today fewA fewF ground h quiet fo fun h _ => ∀ p, h p ↔ X p).trans (exists_congr fun e => and_congr_left fun _ => free_comes.symm)
end Ecrdt.Equal
