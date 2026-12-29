import Right
/-! **The same history in two forms.** What was signed can be written down in another way, as `φ` says, so that it says the same about managers, and whoever made one of them had heard of the same. Then the same can come out. So what the program works out holds of the
    records of the whole library as well (`Ask`). -/
namespace Ecrdt.Equal
variable {S T : Type}

/-- `A` is what is here, and about `X` it is asked whether it counts. -/
structure Carried (w : Signed S) (v : Signed T) (A X : S → Prop) (φ : S → T) : Prop where
  sub : ∀ n, A n → X n
  inj : ∀ a b, A a → A b → φ a = φ b → a = b
  takes : v.takes = w.takes
  owner : v.owner = w.owner
  by_ : ∀ n, X n → v.by_ (φ n) = w.by_ n
  does : ∀ n, X n → v.does (φ n) = w.does n
  own : ∀ n, X n → (v.own (φ n) ↔ w.own n)
  knows : ∀ n m, X n → X m → w.does m ≠ .nothing → (v.knows (φ n) (φ m) ↔ w.knows n m)
  spares : ∀ n m, A n → X m → w.does n ≠ .nothing → (v.spares (φ n) (φ m) ↔ w.spares n m)
/-- Things stand the same in both. -/
structure Mirror (A X : S → Prop) (φ : S → T) (r : Roll S) (q : Roll T) : Prop where
  has : r.has = q.has
  owner : r.owner = q.owner
  may : ∀ n, X n → (r.may n ↔ q.may (φ n))
  clear : ∀ p n, X n → (r.clear p n ↔ q.clear p (φ n))
  kept : ∀ n, X n → (r.kept n ↔ q.kept (φ n))
  said : ∀ n, A n → (r.said n ↔ q.said (φ n))
  here : ∀ n, r.said n → A n
  there : ∀ t, q.said t → ∃ n, A n ∧ φ n = t
section
variable {w : Signed S} {v : Signed T} {A X : S → Prop} {φ : S → T} (C : Carried w v A X φ)
/-- The same things, in the other form. -/
def Img (φ : S → T) (G : S → Prop) (t : T) : Prop := ∃ n, G n ∧ φ n = t
theorem img_ex {G : S → Prop} {P : T → Prop} : (∃ t, Img φ G t ∧ P t) ↔ ∃ n, G n ∧ P (φ n) := ⟨fun ⟨_, ⟨n, g, e⟩, p⟩ => ⟨n, g, e ▸ p⟩, fun ⟨n, g, p⟩ => ⟨_, ⟨n, g, rfl⟩, p⟩⟩
theorem Mirror.ex {r : Roll S} {q : Roll T} (M : Mirror A X φ r q) {P : S → Prop} {Q : T → Prop} (same : ∀ n, A n → (P n ↔ Q (φ n))) : (∃ n, r.said n ∧ P n) ↔ ∃ t, q.said t ∧ Q t :=
  ⟨fun ⟨n, s, p⟩ => ⟨_, (M.said n (M.here n s)).mp s, (same n (M.here n s)).mp p⟩, fun ⟨t, s, p⟩ => by obtain ⟨n, a, rfl⟩ := M.there t s; exact ⟨n, (M.said n a).mpr s, (same n a).mpr p⟩⟩
include C
theorem Carried.img {G : S → Prop} (sub : ∀ n, G n → A n) (n : S) (a : A n) : Img φ G (φ n) ↔ G n := ⟨fun ⟨m, g, e⟩ => C.inj m n (sub m g) a e ▸ g, fun g => ⟨n, g, rfl⟩⟩
section
variable {G : S → Prop} (sub : ∀ n, G n → A n) {asked : Who → Prop} {r : Roll S} {q : Roll T} (M : Mirror A X φ r q) {n : S} (an : A n)
include sub M an
theorem mirror_works : Works w G asked r n ↔ Works v (Img φ G) asked q (φ n) := by
  have xn := C.sub n an
  have off : Offered w r n ↔ Offered v q (φ n) := M.ex fun m am => by
    rw [C.by_ m (C.sub m am), C.does m (C.sub m am), C.by_ n xn, M.owner]
    exact and_congr_right fun _ => and_congr_right fun d => (C.knows n m xn (C.sub m am) (by rw [d]; nofun)).symm
  have en : w.does n ≠ .nothing → (Enough w r n ↔ Enough v q (φ n)) := fun ne => by
    unfold Enough; rw [C.by_ n xn, M.owner, M.has, C.takes]
    have : (fun p => p = w.by_ n ∨ ∃ m, r.said m ∧ w.by_ m = p ∧ w.does m = w.does n ∧ w.knows n m) = fun p => p = w.by_ n ∨ ∃ m, q.said m ∧ v.by_ m = p ∧ v.does m = v.does (φ n) ∧ v.knows (φ n) m := funext fun p => propext (or_congr .rfl (M.ex fun m am => by
      rw [C.by_ m (C.sub m am), C.does m (C.sub m am), C.does n xn]
      exact and_congr_right fun _ => and_congr_right fun d => (C.knows n m xn (C.sub m am) (d ▸ ne)).symm))
    rw [this]
  unfold Works May; rw [C.does n xn, C.by_ n xn, off, ← C.takes, ← M.has, ← M.owner]
  cases d : w.does n with
  | in_ p => exact and_congr (and_congr (M.may n xn) (M.clear p n xn)) (en (by rw [d]; nofun))
  | out p => exact and_congr (and_congr (M.may n xn) .rfl) (or_congr .rfl (en (by rw [d]; nofun)))
  | these l =>
    have s : (fun p => ∃ u, G u ∧ w.by_ u = p ∧ w.does u = .these l ∧ w.knows n u) = fun p => ∃ u, Img φ G u ∧ v.by_ u = p ∧ v.does u = .these l ∧ v.knows (φ n) u := funext fun p => propext ((exists_congr fun u => and_congr_right fun g => by
      have a := sub u g; rw [C.by_ u (C.sub u a), C.does u (C.sub u a)]
      exact and_congr_right fun _ => and_congr_right fun d => (C.knows n u xn (C.sub u a) (by rw [d]; nofun)).symm).trans img_ex.symm)
    have vo : Voices r = Voices q := by funext L s p; unfold Voices; rw [M.owner]
    dsimp only
    rw [show (fun p => asked p ∧ ∃ u, G u ∧ w.by_ u = p ∧ w.does u = .these l ∧ w.knows n u) = fun p => asked p ∧ ∃ u, Img φ G u ∧ v.by_ u = p ∧ v.does u = .these l ∧ v.knows (φ n) u from funext fun p => by rw [congrFun s p], s, vo]
    simp only [congrFun s]
  | hand p => exact and_congr (M.may n xn) .rfl
  | nothing => exact .rfl
omit sub in
theorem mirror_gone {L : Who → Prop} {P : S → Prop} {Q : T → Prop} (pq : ∀ {R : S → Prop} {R' : T → Prop}, (∀ n, A n → (R n ↔ R' (φ n))) → ((∃ u, P u ∧ R u) ↔ ∃ u, Q u ∧ R' u)) (pn : P n ↔ Q (φ n)) {m : S} (xm : X m) (ne : w.does n ≠ .nothing) :
    Gone w L P r n m ↔ Gone v L Q q (φ n) (φ m) := by
  have xn := C.sub n an
  have : (fun p => ∃ u, P u ∧ w.by_ u = p ∧ w.does u = w.does n ∧ w.knows n u ∧ ¬ w.spares u m) = fun p => ∃ u, Q u ∧ v.by_ u = p ∧ v.does u = w.does n ∧ v.knows (φ n) u ∧ ¬ v.spares u (φ m) := funext fun p => propext (pq fun u a => by
    rw [C.by_ u (C.sub u a), C.does u (C.sub u a)]
    exact and_congr_right fun _ => and_congr_right fun d => and_congr (C.knows n u xn (C.sub u a) (d ▸ ne)).symm (not_congr (C.spares u m a xm (d ▸ ne)).symm))
  unfold Gone; rw [C.by_ n xn, C.by_ m xm, C.does n xn, C.takes, ← M.owner, ← pn, C.spares n m an xm ne, C.knows m n xm xn ne, this]
theorem mirror_with (ne : w.does n ≠ .nothing) : Mirror A X φ (r.with_ w G asked n) (q.with_ v (Img φ G) asked (φ n)) := by
  have xn := C.sub n an
  have k : ∀ m, X m → (v.knows (φ m) (φ n) ↔ w.knows m n) := fun m xm => C.knows m n xm xn ne
  have outs : ∀ {m} {u : Who} {P : Prop}, A m → ((w.does m = .out u → w.knows n m → P) ↔ (v.does (φ m) = .out u → v.knows (φ n) (φ m) → P)) := fun {m u P} am => by
    rw [C.does m (C.sub m am)]; exact imp_congr_right fun d => imp_congr_left (C.knows n m xn (C.sub m am) (by rw [d]; nofun)).symm
  have hereS : ∀ {P : S → Prop}, (∀ m, r.said m ∧ P m → A m) := fun m s => M.here m s.1
  have thereS : ∀ {P : T → Prop}, (∀ t, q.said t ∧ P t → ∃ n, A n ∧ φ n = t) := fun t s => M.there t s.1
  have g1 : ∀ m, X m → (Gone w r.has r.said r n m ↔ Gone v q.has q.said q (φ n) (φ m)) := fun m xm => by
    rw [← M.has]; exact mirror_gone C M an (fun same => M.ex same) (M.said n an) xm ne
  have g2 : ∀ m, X m → (Gone w asked (fun u => G u ∧ asked (w.by_ u)) r n m ↔ Gone v asked (fun u => Img φ G u ∧ asked (v.by_ u)) q (φ n) (φ m)) := fun m xm => by
    refine mirror_gone C M an (fun {R R'} same => ?_) ?_ xm ne
    · refine (exists_congr fun u => ?_).trans (img_ex (P := fun t => asked (v.by_ t) ∧ R' t)).symm |>.trans (exists_congr fun t => (and_assoc).symm)
      rw [and_assoc]; exact and_congr_right fun g => by rw [C.by_ u (C.sub u (sub u g)), same u (sub u g)]
    · exact and_congr (C.img sub n an).symm (by rw [C.by_ n xn])
  unfold Roll.with_; rw [C.does n xn]
  cases d : w.does n with
  | in_ u =>
    exact ⟨by dsimp only; rw [M.has], M.owner, fun m xm => by dsimp only; rw [C.by_ m xm, k m xm, M.may m xm], M.clear, fun m xm => by dsimp only; rw [C.by_ m xm, k m xm, M.kept m xm],
      fun m am => and_congr (M.said m am) (by rw [M.has]; exact outs am), hereS, thereS⟩
  | out u =>
    refine ⟨by dsimp only; rw [M.has], by dsimp only; rw [M.owner], fun m xm => by dsimp only; rw [C.by_ m xm, M.may m xm], fun p m xm => ?_, fun m xm => by dsimp only; rw [C.by_ m xm, M.kept m xm, g1 m xm], fun m am => ?_, hereS, thereS⟩
    · refine and_congr (M.clear p m xm) (imp_congr_right fun _ => ?_)
      rw [k m xm, C.by_ n xn, C.does m xm]
      exact or_congr .rfl (and_congr_right fun _ => and_congr_right fun d => (C.knows n m xn xm (by rw [d]; nofun)).symm)
    · refine and_congr (M.said m am) (by
        rw [C.by_ m (C.sub m am), C.does m (C.sub m am), M.has]
        exact and_congr_right fun _ => imp_congr_right fun f => and_congr_right fun _ => (C.knows n m xn (C.sub m am) (fun e => by rw [e] at f; exact f.elim nofun nofun)).symm)
  | these l =>
    refine ⟨rfl, by dsimp only; rw [M.owner], fun m xm => by dsimp only; rw [C.by_ m xm, k m xm, M.may m xm], fun p m xm => by dsimp only; rw [k m xm, M.clear p m xm], fun m xm => ?_, fun m am => ?_, hereS, thereS⟩
    · dsimp only; rw [g2 m xm, C.by_ m xm, k m xm, M.kept m xm, M.has]
    · refine and_congr (M.said m am) (by
        rw [C.by_ m (C.sub m am)]
        exact and_congr_right fun _ => forall_congr' fun u => and_congr (by rw [C.does m (C.sub m am)]) (outs am))
  | hand u =>
    exact ⟨M.has, rfl, M.may, M.clear, M.kept, fun m am => and_congr (M.said m am) (by rw [C.does m (C.sub m am)]), hereS, thereS⟩
  | nothing => exact absurd d ne
omit sub in
theorem mirror_says : Mirror A X φ (r.says w n) (q.says v (φ n)) := by
  have xn := C.sub n an
  have st : Stands w r n ↔ Stands v q (φ n) := by
    unfold Stands; rw [C.does n xn, C.by_ n xn, M.may n xn, ← M.owner]
    cases w.does n with
    | in_ p => exact and_congr .rfl (M.clear p n xn)
    | hand p => exact and_congr .rfl (and_congr .rfl (and_congr .rfl (M.clear p n xn)))
    | _ => exact .rfl
  have dr : ∀ m, X m → (Drops w r n m ↔ Drops v q (φ n) (φ m)) := fun m xm => by
    unfold Drops; rw [M.may n xn, C.does n xn, C.by_ m xm, ← M.has]
    refine and_congr_right fun _ => and_congr_right fun d => and_congr_right fun _ => and_congr (M.clear _ n xn) ?_
    rw [M.has]
    refine mirror_gone C M an (fun {R R'} same => ?_) (and_congr ⟨fun _ => .inl rfl, fun _ => .inl rfl⟩ (M.clear _ n xn)) xm (by rw [d]; nofun)
    constructor
    · rintro ⟨u, ⟨o, c⟩, y⟩
      have a : A u := o.elim (fun e => e ▸ an) (M.here u)
      exact ⟨φ u, ⟨o.imp (congrArg φ) (M.said u a).mp, (M.clear _ u (C.sub u a)).mp c⟩, (same u a).mp y⟩
    · rintro ⟨_, ⟨rfl | s, c⟩, y⟩
      · exact ⟨n, ⟨.inl rfl, (M.clear _ n xn).mpr c⟩, (same n an).mpr y⟩
      · obtain ⟨u, a, rfl⟩ := M.there _ s
        exact ⟨u, ⟨.inr ((M.said u a).mpr s), (M.clear _ u (C.sub u a)).mpr c⟩, (same u a).mpr y⟩
  refine ⟨M.has, M.owner, M.may, M.clear, fun m xm => and_congr (M.kept m xm) (not_congr (dr m xm)), fun m am => ?_, fun m s => s.elim (fun s => s.1 ▸ an) fun s => M.here m s.1, fun t s => s.elim (fun s => ⟨n, an, s.1.symm⟩) fun s => M.there t s.1⟩
  refine or_congr (and_congr ⟨fun e => e ▸ rfl, C.inj m n am an⟩ st) (and_congr (M.said m am) (not_congr ?_))
  rw [M.may n xn, C.by_ m (C.sub m am), C.by_ n xn, C.does n xn, C.does m (C.sub m am)]
  refine and_congr_right fun _ => and_congr_right fun _ => ⟨fun ⟨k, b⟩ => ⟨(C.knows n m xn (C.sub m am) ?_).mpr k, b⟩, fun ⟨k, b⟩ => ⟨(C.knows n m xn (C.sub m am) ?_).mp k, b⟩⟩
  all_goals intro e; rw [e] at b; revert b; cases w.does n <;> exact id
theorem mirror_then : Mirror A X φ (r.then_ w G asked n) (q.then_ v (Img φ G) asked (φ n)) := by
  have s := mirror_says C M an
  by_cases wo : Works w G asked r n
  · rw [then_works wo, then_works ((mirror_works C sub M an).mp wo)]
    exact mirror_with C sub s an fun e => by unfold Works at wo; rw [e] at wo; exact wo
  · rw [then_not wo, then_not fun x => wo ((mirror_works C sub M an).mpr x)]; exact s
end
theorem mirror_read {G : S → Prop} (sub : ∀ n, G n → A n) {asked : Who → Prop} : ∀ (o : List S) {r : Roll S} {q : Roll T}, (∀ n ∈ o, G n) → Mirror A X φ r q → Mirror A X φ (o.foldl (Roll.then_ w G asked) r) ((o.map φ).foldl (Roll.then_ v (Img φ G) asked) q)
  | [], _, _, _, M => M
  | n :: o, _, _, m, M => mirror_read sub o (fun a ma => m a (.tail _ ma)) (mirror_then C sub M (sub n (m n (.head _))))
/-- The same orders fit, and so the same can come out. -/
theorem mirror_ends {G : S → Prop} (sub : ∀ n, G n → A n) (ch : ∀ n, G n → w.does n ≠ .nothing) {r : Roll S} {q : Roll T} (M : Mirror A X φ r q) :
    (∀ e, Ends w r G e → ∃ e', Ends v q (Img φ G) e' ∧ Mirror A X φ e e') ∧ ∀ e', Ends v q (Img φ G) e' → ∃ e, Ends w r G e ∧ Mirror A X φ e e' := by
  classical
  have aft : ∀ {a b}, G a → G b → (w.after a b ↔ v.after (φ a) (φ b)) := fun {a b} ga gb =>
    and_congr (C.knows a b (C.sub a (sub a ga)) (C.sub b (sub b gb)) (ch b gb)).symm (not_congr (C.knows b a (C.sub b (sub b gb)) (C.sub a (sub a ga)) (ch a ga)).symm)
  have go : ∀ o, Reads w G o → Reads v (Img φ G) (o.map φ) := fun o h => by
    refine ⟨List.pairwise_map.mpr (h.once.imp_of_mem fun ma mb ne e => ne (C.inj _ _ (sub _ ((h.all _).mp ma)) (sub _ ((h.all _).mp mb)) e)), fun t => ?_, List.pairwise_map.mpr (h.fits.imp_of_mem fun ma mb n k => n ((aft ((h.all _).mp ma) ((h.all _).mp mb)).mpr k))⟩
    rw [List.mem_map]; exact exists_congr fun n => and_congr_left fun _ => h.all n
  constructor
  · rintro _ ⟨o, h, rfl⟩
    exact ⟨_, ⟨_, go o h, rfl⟩, M.has ▸ mirror_read C sub o (fun n m => (h.all n).mp m) M⟩
  · rintro _ ⟨o', h, rfl⟩
    -- Each of the other form comes from one of ours.
    have back : ∀ l : List T, (∀ t ∈ l, Img φ G t) → ∃ o : List S, o.map φ = l ∧ ∀ n ∈ o, G n := fun l => by
      induction l with
      | nil => exact fun _ => ⟨[], rfl, fun _ m => absurd m List.not_mem_nil⟩
      | cons t l ih =>
        intro m; obtain ⟨o, e, g⟩ := ih fun t mt => m t (.tail _ mt); obtain ⟨n, gn, en⟩ := m t (.head _)
        exact ⟨n :: o, by rw [List.map_cons, e, en], fun a ma => (List.mem_cons.mp ma).elim (fun e => e ▸ gn) (g a)⟩
    obtain ⟨o, rfl, g⟩ := back o' fun t m => (h.all t).mp m
    refine ⟨_, ⟨o, ⟨(List.pairwise_map.mp h.once).imp fun ne e => ne (congrArg φ e), fun n => ⟨g n, fun gn => ?_⟩, (List.pairwise_map.mp h.fits).imp_of_mem fun ma mb n k => n ((aft (g _ ma) (g _ mb)).mp k)⟩, rfl⟩, M.has ▸ mirror_read C sub o g M⟩
    obtain ⟨m, mm, e⟩ := List.mem_map.mp ((h.all (φ n)).mpr ⟨n, gn, rfl⟩)
    exact C.inj m n (sub m (g m mm)) (sub n gn) e ▸ mm

/-! ## And so from point to point -/

/-- The same is fixed, and things stand the same. -/
structure Same (A X : S → Prop) (φ : S → T) (t : Point S) (u : Point T) : Prop where
  done : ∀ n, A n → (t.done n ↔ u.done (φ n))
  roll : Mirror A X φ t.roll u.roll
variable {t : Point S} {u : Point T} (M : Same A X φ t u)
include M
theorem same_live : Live v (Img φ A) u = Img φ (Live w A t) := by
  have fro : ∀ n, Live w A t n → Live v (Img φ A) u (φ n) := fun n l => by
    induction l with
    | on n here new change may => exact .on _ ⟨n, here, rfl⟩ (fun d => new ((M.done n here).mpr d)) (by rwa [C.does n (C.sub n here)]) ((M.roll.may n (C.sub n here)).mp may)
    | through n g here new change more lets heard ih =>
      refine .through _ (φ g) ⟨n, here, rfl⟩ (fun d => new ((M.done n here).mpr d)) (by rwa [C.does n (C.sub n here)]) ih ?_ ((C.knows n g (C.sub n here) (C.sub g more.here) more.change).mpr heard)
      unfold Signed.lets at lets ⊢; rwa [C.does g (C.sub g more.here), C.by_ n (C.sub n here)]
  funext y; refine propext ⟨fun l => ?_, fun ⟨n, l, e⟩ => e ▸ fro n l⟩
  · induction l with
    | on y here new change may =>
      obtain ⟨n, a, rfl⟩ := here
      exact ⟨n, .on n a (fun d => new ((M.done n a).mp d)) (by rwa [C.does n (C.sub n a)] at change) ((M.roll.may n (C.sub n a)).mpr may), rfl⟩
    | through y g here new change _ lets heard ih =>
      obtain ⟨n, a, rfl⟩ := here; obtain ⟨m, lm, rfl⟩ := ih
      refine ⟨n, .through n m a (fun d => new ((M.done n a).mp d)) (by rwa [C.does n (C.sub n a)] at change) lm ?_ ((C.knows n m (C.sub n a) (C.sub m lm.here) lm.change).mp heard), rfl⟩
      unfold Signed.lets at lets ⊢; rwa [C.does m (C.sub m lm.here), C.by_ n (C.sub n a)] at lets
/-- Whoever names a change that matters names one that matters in the other form too. -/
theorem same_past {n m : S} (xn : X n) (xm : X m) (cm : w.does m ≠ .nothing) : Past w (Live w A t) n m ↔ Past v (Live v (Img φ A) u) (φ n) (φ m) := by
  constructor
  · intro p; induction p with
    | own n m k => exact .own _ _ ((C.knows n m xn xm cm).mpr k)
    | by_ n g m k l _ ih =>
      have xg := C.sub g l.here
      exact .by_ _ (φ g) _ ((C.knows n g xn xg l.change).mpr k) (by rw [same_live C M]; exact ⟨g, l, rfl⟩) (ih xg xm cm)
  · suffices ∀ {a b}, Past v (Live v (Img φ A) u) a b → ∀ n m, X n → X m → w.does m ≠ .nothing → a = φ n → b = φ m → Past w (Live w A t) n m from fun p => this p n m xn xm cm rfl rfl
    intro a b p; induction p with
    | own a b k => rintro n m xn xm cm rfl rfl; exact .own _ _ ((C.knows n m xn xm cm).mp k)
    | by_ a g b k l _ ih =>
      rintro n m xn xm cm rfl rfl
      rw [same_live C M] at l; obtain ⟨g, l, rfl⟩ := l
      have xg := C.sub g l.here
      exact .by_ _ g _ ((C.knows n g xn xg l.change).mp k) l (ih g m xg xm cm rfl rfl)
theorem same_before {a b : S} (la : Live w A t a) (lb : Live w A t b) : Before w A (Live w A t) t.roll a b ↔ Before v (Img φ A) (Live v (Img φ A) u) u.roll (φ a) (φ b) := by
  have xa := C.sub a la.here; have xb := C.sub b lb.here
  have k : ∀ n, X n → (v.knows (φ n) (φ a) ↔ w.knows n a) ∧ (v.knows (φ n) (φ b) ↔ w.knows n b) := fun n xn => ⟨C.knows n a xn xa la.change, C.knows n b xn xb lb.change⟩
  have went : ∀ p, (Went w A p a b ↔ Went v (Img φ A) p (φ a) (φ b)) ∧ (Went w A p b a ↔ Went v (Img φ A) p (φ b) (φ a)) := fun p => by
    constructor <;> refine (exists_congr fun n => and_congr_right fun an => ?_).trans img_ex.symm <;> rw [C.by_ n (C.sub n an), (k n (C.sub n an)).1, (k n (C.sub n an)).2, C.own n (C.sub n an)]
  have w1 : (fun p => Went w A p a b) = fun p => Went v (Img φ A) p (φ a) (φ b) := funext fun p => propext (went p).1
  have w2 : (fun p => Went w A p b a) = fun p => Went v (Img φ A) p (φ b) (φ a) := funext fun p => propext (went p).2
  unfold Before Signed.after Says Voices; rw [same_past C M xb xa la.change, same_past C M xa xb lb.change, (k b xb).1, (k a xa).2, M.roll.has, M.roll.owner]
  simp only [congrFun w1, congrFun w2]
theorem same_first {K : S → Prop} (sub : ∀ n, K n → Live w A t n) : First w A t K ↔ First v (Img φ A) u (Img φ K) := by
  have ks : ∀ n, K n → A n := fun n k => (sub n k).here
  have ⟨to, fro⟩ := mirror_ends C ks (fun n k => (sub n k).change) M.roll
  have lv := same_live C M
  constructor
  · intro h
    refine ⟨h.some.imp' φ fun n k => ⟨n, k, rfl⟩, fun _ ⟨n, k, e⟩ => by rw [lv]; exact ⟨n, sub n k, e⟩, fun c y ⟨a, ka, ea⟩ ly ny => ?_, ?_, fun e e' x x' p => ?_⟩
    · rw [lv] at ly; obtain ⟨b, lb, rfl⟩ := ly; subst ea
      exact (same_before C M (sub a ka) lb).mp (h.before a b ka lb fun kb => ny ⟨b, kb, rfl⟩)
    · obtain ⟨e, x⟩ := h.can; obtain ⟨e', x', _⟩ := to e x; exact ⟨e', x'⟩
    · obtain ⟨d, y, m⟩ := fro e x; obtain ⟨d', y', m'⟩ := fro e' x'; rw [← m.has, ← m'.has, ← m.owner, ← m'.owner]; exact h.same d d' y y' p
  · intro h
    refine ⟨let ⟨_, n, k, _⟩ := h.some; ⟨n, k⟩, sub, fun a b ka lb nb => ?_, ?_, fun e e' x x' p => ?_⟩
    · exact (same_before C M (sub a ka) lb).mpr (h.before _ _ ⟨a, ka, rfl⟩ (by rw [lv]; exact ⟨b, lb, rfl⟩) fun k => nb ((C.img ks b lb.here).mp k))
    · obtain ⟨e, x⟩ := h.can; obtain ⟨d, y, _⟩ := fro e x; exact ⟨d, y⟩
    · obtain ⟨d, y, m⟩ := to e x; obtain ⟨d', y', m'⟩ := to e' x'; rw [m.has, m'.has, m.owner, m'.owner]; exact h.same d d' y y' p
/-- Whatever comes first in the other form is one of ours, written in that form. -/
theorem same_from {K' : T → Prop} (h : ∀ y, K' y → Live v (Img φ A) u y) : ∃ K : S → Prop, (∀ n, K n → Live w A t n) ∧ Img φ K = K' := by
  have lv := same_live C M
  refine ⟨fun n => Live w A t n ∧ K' (φ n), fun _ => And.left, funext fun y => propext ⟨fun ⟨n, k, e⟩ => e ▸ k.2, fun k => ?_⟩⟩
  have := h y k; rw [lv] at this; obtain ⟨n, l, e⟩ := this; exact ⟨n, ⟨l, e ▸ k⟩, e⟩
theorem same_next {K : S → Prop} (sub : ∀ n, K n → Live w A t n) : Next w A t K ↔ Next v (Img φ A) u (Img φ K) := by
  constructor
  · intro h
    refine ⟨(same_first C M sub).mp h.toFirst, fun K' k => ?_⟩
    obtain ⟨L, sl, rfl⟩ := same_from C M k.live
    exact fun _ ⟨n, kn, e⟩ => ⟨n, h.least L ((same_first C M sl).mpr k) n kn, e⟩
  · intro h
    refine ⟨(same_first C M sub).mpr h.toFirst, fun L k n kn => ?_⟩
    exact (C.img (fun n l => (k.live n l).here) n (sub n kn).here).mp (h.least _ ((same_first C M k.live).mp k) _ ⟨n, kn, rfl⟩)
theorem same_with {K : S → Prop} (k : Next w A t K) : Same A X φ (t.with_ w K) (u.with_ v (Img φ K)) := by
  have ks : ∀ n, K n → A n := fun n kn => (k.live n kn).here
  have ⟨to, fro⟩ := mirror_ends C ks (fun n kn => (k.live n kn).change) M.roll
  have ex : ∀ {P : Roll S → Prop} {Q : Roll T → Prop}, (∀ e e', Mirror A X φ e e' → (P e ↔ Q e')) → ((∃ e, Ends w t.roll K e ∧ P e) ↔ ∃ e, Ends v u.roll (Img φ K) e ∧ Q e) := fun same =>
    ⟨fun ⟨e, x, p⟩ => let ⟨e', x', m⟩ := to e x; ⟨e', x', (same e e' m).mp p⟩, fun ⟨e', x', p⟩ => let ⟨e, x, m⟩ := fro e' x'; ⟨e, x, (same e e' m).mpr p⟩⟩
  have all : ∀ {P : Roll S → Prop} {Q : Roll T → Prop}, (∀ e e', Mirror A X φ e e' → (P e ↔ Q e')) → ((∀ e, Ends w t.roll K e → P e) ↔ ∀ e, Ends v u.roll (Img φ K) e → Q e) := fun same =>
    ⟨fun h e' x' => let ⟨e, x, m⟩ := fro e' x'; (same e e' m).mp (h e x), fun h e x => let ⟨e', x', m⟩ := to e x; (same e e' m).mpr (h e' x')⟩
  refine ⟨fun n a => or_congr (M.done n a) (C.img ks n a).symm, funext fun p => propext (ex fun _ _ m => by rw [m.has]), funext fun p => propext (ex fun _ _ m => by rw [m.owner]),
    fun n x => or_congr (all fun _ _ m => m.may n x) (and_congr (M.roll.may n x) (ex fun _ _ m => m.may n x)), fun p n x => all fun _ _ m => m.clear p n x,
    fun n x => or_congr (all fun _ _ m => m.kept n x) (and_congr (M.roll.kept n x) (ex fun _ _ m => m.kept n x)), fun n a => all fun _ _ m => m.said n a, fun n s => ?_, fun y s => ?_⟩
  · obtain ⟨e, x⟩ := k.can; obtain ⟨_, _, m⟩ := to e x; exact m.here n (s e x)
  · obtain ⟨e, x⟩ := k.can; obtain ⟨e', x', m⟩ := to e x; exact m.there y (s e' x')
omit M in
/-- **The last points are the same in both forms, and the same can come out from there.** -/
theorem same_last {s : Point S} {s' : Point T} (M : Same A X φ s s') : (∀ t, Goes w A s t ∧ (∀ K, ¬ Next w A t K) → ∃ u, (Goes v (Img φ A) s' u ∧ ∀ K, ¬ Next v (Img φ A) u K) ∧ Same A X φ t u) ∧
    ∀ u, Goes v (Img φ A) s' u ∧ (∀ K, ¬ Next v (Img φ A) u K) → ∃ t, (Goes w A s t ∧ ∀ K, ¬ Next w A t K) ∧ Same A X φ t u := by
  have to : ∀ {t}, Goes w A s t → ∃ u, Goes v (Img φ A) s' u ∧ Same A X φ t u := fun g => by
    induction g with
    | here => exact ⟨s', .here, M⟩
    | on t K _ k ih => obtain ⟨u, g, m⟩ := ih; exact ⟨_, .on u _ g ((same_next C m k.live).mp k), same_with C m k⟩
  have fro : ∀ {u}, Goes v (Img φ A) s' u → ∃ t, Goes w A s t ∧ Same A X φ t u := fun g => by
    induction g with
    | here => exact ⟨s, .here, M⟩
    | on u K _ k ih =>
      obtain ⟨t, g, m⟩ := ih; obtain ⟨L, sl, rfl⟩ := same_from C m k.live
      have k := (same_next C m sl).mpr k; exact ⟨_, .on t L g k, same_with C m k⟩
  refine ⟨fun t ⟨g, stop⟩ => ?_, fun u ⟨g, stop⟩ => ?_⟩
  · obtain ⟨u, g, m⟩ := to g
    exact ⟨u, ⟨g, fun K k => by obtain ⟨L, sl, rfl⟩ := same_from C m k.live; exact stop L ((same_next C m sl).mpr k)⟩, m⟩
  · obtain ⟨t, g, m⟩ := fro g
    exact ⟨t, ⟨g, fun K k => stop _ ((same_next C m k.live).mp k)⟩, m⟩
theorem same_ends : (∀ e, Ends w t.roll (Live w A t) e → ∃ e', Ends v u.roll (Live v (Img φ A) u) e' ∧ Mirror A X φ e e') ∧ ∀ e', Ends v u.roll (Live v (Img φ A) u) e' → ∃ e, Ends w t.roll (Live w A t) e ∧ Mirror A X φ e e' := by
  rw [same_live C M]; exact mirror_ends C (fun _ l => l.here) (fun _ l => l.change) M.roll
omit M in
theorem same_start (first : Who → Prop) : Same A X φ (start w first) (start v first) :=
  ⟨fun _ _ => .rfl, rfl, by show (fun p => w.owner = some p ∧ first p) = fun p => v.owner = some p ∧ first p; rw [C.owner], fun n x => by show first _ ↔ first _; rw [C.by_ n x], fun _ _ _ => .rfl, fun n x => by show first _ ↔ first _; rw [C.by_ n x], fun _ _ => .rfl, fun _ => False.elim, fun _ => False.elim⟩
end
end Ecrdt.Equal
