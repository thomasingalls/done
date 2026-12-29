import Rest
/-! **Who is there for certain, whose the document can be, and what depends on which of two came first**, in the words of the rule and for every choice.
    `Laws` says the same to the whole library. -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A : S → Prop} {first own : Who → Prop}

/-! ## Whose the document can be -/

/-- It was theirs from the beginning, or somebody handed it to them whose it was. -/
inductive Heir (w : Signed S) (A : S → Prop) (own : Who → Prop) : Who → Prop where
  | first (p) (is : own p) : Heir w A own p
  | handed (m p) (here : A m) (d : w.does m = .hand p) (by_ : Heir w A own (w.by_ m)) : Heir w A own p
/-- Whatever is said is here, and whoever owns it is an heir. -/
def Heirs (w : Signed S) (A : S → Prop) (own : Who → Prop) (r : Roll S) : Prop := (∀ p, r.owner p → Heir w A own p) ∧ ∀ m, r.said m → A m
theorem heirs_ends {G : S → Prop} {r e : Roll S} (sub : ∀ n, G n → A n) (h : Heirs w A own r) (x : Ends w r G e) : Heirs w A own e := by
  have say : ∀ n, G n → ∀ r', Heirs w A own r' → Heirs w A own (r'.says w n) := fun n g r' h => ⟨h.1, fun m s => s.elim (fun s => s.1 ▸ sub n g) fun s => h.2 m s.1⟩
  refine ends_keeps (fun n g r' h wo => ?_) say h x
  have k := say n g r' h
  unfold Works at wo; unfold Roll.with_; split at wo
  · exact ⟨k.1, fun m s => k.2 m s.1⟩
  · exact ⟨fun p o => k.1 p o.2, fun m s => k.2 m s.1⟩
  · exact ⟨fun p o => k.1 p o.2, fun m s => k.2 m s.1⟩
  · rename_i q d; have y := wo.2; rw [d] at y
    obtain ⟨e, m, sm, om, dm, _⟩ := y
    exact ⟨fun p o => .handed m p (h.2 m sm) (by rw [dm, e, show p = q from o]) (h.1 _ om), fun m s => k.2 m s.1⟩
  · exact k
theorem heirs_goes {s t : Point S} (h : Heirs w A own s.roll) (g : Goes w A s t) : Heirs w A own t.roll := by
  induction g with
  | here => exact h
  | on t K _ k ih =>
    have each := fun {e} (x : Ends w t.roll K e) => heirs_ends (fun n kn => (k.live n kn).here) ih x
    exact ⟨fun p ⟨_, x, o⟩ => (each x).1 p o, fun m s => let ⟨e, x⟩ := k.can; (each x).2 m (s e x)⟩

/-! ## Whoever nobody spoke against -/

/-- `no p` says that nobody who could have a say spoke against `p`. They began the document, or as many as it takes let them in, of whom the same is so, and each of whom had heard by what they are there. -/
inductive Certain (w : Signed S) (A : S → Prop) (first no : Who → Prop) : Who → Option S → Prop where
  | first (p) (is : first p) (h : no p) : Certain w A first no p none
  | given (g l p) (by_ : S → Option S) (each : ∀ s ∈ g :: l, A s ∧ w.does s = .in_ p) (many : w.takes ≤ l.length + 1) (nd : ((g :: l).map w.by_).Nodup) (heard : ∀ s ∈ l, w.knows g s)
      (knew : ∀ s ∈ g :: l, ∀ b, by_ s = some b → w.knows s b) (so : ∀ s ∈ g :: l, Certain w A first no (w.by_ s) (by_ s)) (h : no p) : Certain w A first no p (some g)
section
variable {no : Who → Prop} {V : S → Prop}
/-- Such a person lets in another. -/
def Giver (w : Signed S) (A : S → Prop) (first no : Who → Prop) (g : S) : Prop := A g ∧ ∃ o q, Certain w A first no (w.by_ g) o ∧ (∀ b, o = some b → w.knows g b) ∧ w.does g = .in_ q ∧ no q
theorem Certain.giver {p : Who} {g : S} (s : Certain w A first no p (some g)) : Giver w A first no g := by
  cases s with | given _ l _ by_ each _ _ _ knew so h => exact ⟨(each g (.head _)).1, by_ g, p, so g (.head _), knew g (.head _), (each g (.head _)).2, h⟩
/-- How things stand once `D` was read. Whoever is certain by something in `D` is on the list, and may do what they do by it. And if they let somebody in, that still stands. -/
structure Kept (w : Signed S) (A : S → Prop) (first no : Who → Prop) (D : S → Prop) (r : Roll S) : Prop where
  clear : ∀ p, no p → ∀ n, r.clear p n
  has : ∀ {p o}, Certain w A first no p o → (∀ g, o = some g → D g) → r.has p
  may : ∀ {p o}, Certain w A first no p o → (∀ g, o = some g → D g) → ∀ n, w.by_ n = p → (∀ g, o = some g → w.knows n g) → r.may n
  said : ∀ {p o}, Certain w A first no p o → (∀ g, o = some g → D g) → ∀ n, w.by_ n = p → (∀ g, o = some g → w.knows n g) → D n → ∀ q, no q → w.does n = .in_ q → r.said n
/-- With each thing, whatever its maker had heard from those was read as well. -/
def Down (w : Signed S) (A : S → Prop) (first no : Who → Prop) (D : S → Prop) : Prop := ∀ m, D m → ∀ g, Giver w A first no g → w.knows m g → D g
variable (outs : ∀ n p, V n → no p → w.does n ≠ .out p) (lists : ∀ n m l p, V n → V m → w.by_ n ≠ w.by_ m → w.does n = .these l → w.does m = .these l → no p → p ∈ l)
include outs lists
/-- One step more. -/
theorem certain_step {D G : S → Prop} {asked : Who → Prop} {r : Roll S} {n : S} (K : Kept w A first no D r) (down : Down w A first no D) (sub : ∀ m, G m → V m) (gn : G n) (new : ¬ D n)
    (before : ∀ g, Giver w A first no g → w.knows n g → g = n ∨ D g) : Kept w A first no (fun m => D m ∨ m = n) (r.then_ w G asked n) := by
  have vn := sub n gn
  -- Whoever is certain by this very thing: it does what it says.
  have works : ∀ {p o}, Certain w A first no p o → o = some n → no p ∧ w.does n = .in_ p ∧ r.may n ∧ Works w G asked r n := fun {p o} s => by
    induction s with
    | first => intro e; cases e
    | given g l p by_ each many nd heard knew so h ih =>
      intro e; cases e
      have d := (each n (.head _)).2
      have my : r.may n := by
        cases b : by_ n with
        | none => have s := so n (.head _); rw [b] at s; exact K.may s nofun n rfl nofun
        | some b' =>
          have s := so n (.head _); rw [b] at s
          rcases before b' s.giver (knew n (.head _) b' b) with e | db
          · exact (ih n (.head _) (b.trans (congrArg some e))).2.2.1
          · exact K.may s (fun _ e => by cases e; exact db) n rfl fun _ e => by cases e; exact knew n (.head _) b' b
      refine ⟨h, d, my, ?_⟩
      unfold Works May; rw [d]
      refine ⟨⟨my, K.clear p h n⟩, .inr ⟨(n :: l).map w.by_, nd, fun q mq => ?_, .inl (by simpa using many)⟩⟩
      obtain ⟨s, ms, rfl⟩ := List.mem_map.mp mq
      rcases List.mem_cons.mp ms with rfl | ml
      · exact .inl rfl
      have sf := so s ms
      have gs : Giver w A first no s := ⟨(each s ms).1, by_ s, p, sf, knew s ms, (each s ms).2, h⟩
      have ds : D s := (before s gs (heard s ml)).resolve_left fun e => (List.nodup_cons.mp nd).1 (List.mem_map.mpr ⟨s, ml, congrArg _ e⟩)
      refine .inr ⟨s, K.said sf (fun b e => ?_) s rfl (knew s ms) ds p h (each s ms).2, rfl, (each s ms).2.trans d.symm, heard s ml⟩
      exact down s ds b (by rw [e] at sf; exact sf.giver) (knew s ms b e)
  -- What was said by somebody like that is said still, and what this one says as well.
  have says_ : ∀ {m q}, w.does m = .in_ q → no q → r.said m ∨ m = n ∧ r.may n → (r.says w n).said m := fun {m q} d nq s => by
    rcases s with s | ⟨rfl, my⟩
    · refine .inr ⟨s, fun ⟨_, _, _, b⟩ => ?_⟩
      rw [d] at b; cases e : w.does n <;> rw [e] at b <;> first | exact b | (cases b; exact outs n q vn nq e)
    · exact .inl ⟨rfl, my, by rw [d]; exact K.clear q nq m⟩
  have two : ∀ {l}, w.does n = .these l → Works w G asked r n → ∀ p, no p → p ∈ l := fun {l} d wo p np => by
    unfold Works at wo; rw [d] at wo
    obtain ⟨_, ⟨_, yes, _, _, nd, m, _, two⟩, _⟩ := wo
    match yes, nd, m, two with
    | a :: b :: _, nd, m, _ =>
      obtain ⟨u, gu, rfl, du, _⟩ := (m a (.head _)).2; obtain ⟨v, gv, rfl, dv, _⟩ := (m b (.tail _ (.head _))).2
      exact lists u v l p (sub u gu) (sub v gv) (fun e => (List.nodup_cons.mp nd).1 (e ▸ .head _)) du dv np
  have certain_no : ∀ {p o}, Certain w A first no p o → no p := fun s => by cases s <;> assumption
  by_cases wo : Works w G asked r n
  · rw [then_works wo]
    -- What was so before is so after it.
    have clear' : ∀ p, no p → ∀ m, ((r.says w n).with_ w G asked n).clear p m := fun p np m => by
      have k : (r.says w n).clear p m := K.clear p np m
      unfold Roll.with_; cases d : w.does n with
      | out q => exact ⟨k, fun e => absurd (e ▸ d) (outs n p vn np)⟩
      | these l => exact ⟨k, .inl (two d wo p np)⟩
      | _ => exact k
    have has' : ∀ {p}, no p → r.has p → ((r.says w n).with_ w G asked n).has p := fun {p} np k => by
      unfold Roll.with_; cases d : w.does n with
      | in_ q => exact .inr k
      | out q => exact ⟨fun e => outs n p vn np (e ▸ d), k⟩
      | these l => exact two d wo p np
      | _ => exact k
    have may' : ∀ {m}, no (w.by_ m) → r.may m → ((r.says w n).with_ w G asked n).may m := fun {m} np k => by
      unfold Roll.with_; cases d : w.does n with
      | in_ q => exact .inr k
      | out q => exact ⟨fun e => outs n _ vn np (e ▸ d), k⟩
      | these l => exact ⟨two d wo _ np, .inl k⟩
      | _ => exact k
    have said' : ∀ {m q}, no (w.by_ m) → w.does m = .in_ q → no q → (r.says w n).said m → ((r.says w n).with_ w G asked n).said m := fun {m q} np dm nq k => by
      unfold Roll.with_; cases d : w.does n with
      | in_ p => exact ⟨k, fun e => by rw [dm] at e; cases e⟩
      | out p => exact ⟨k, fun e => outs n _ vn np (e ▸ d), fun f => by rw [dm, favours_in] at f; exact absurd d (f ▸ outs n q vn nq)⟩
      | these l => exact ⟨k, two d wo _ np, fun p => ⟨fun f => by rw [dm, favours_in] at f; exact f ▸ two d wo q nq, fun e => by rw [dm] at e; cases e⟩⟩
      | hand p => exact ⟨k, by rw [dm]; nofun, by rw [dm]; nofun⟩
      | nothing => exact k
    -- Either they were certain already, or this is what lets them in.
    have cases_ : ∀ {p o}, Certain w A first no p o → (∀ g, o = some g → D g ∨ g = n) → (∀ g, o = some g → D g) ∨ o = some n := fun {p o} _ h => by
      cases o with
      | none => exact .inl nofun
      | some g => exact (h g rfl).imp (fun d _ e => by cases e; exact d) fun e => congrArg some e
    refine ⟨clear', fun {p o} s h => ?_, fun {p o} s h m bm km => ?_, fun {p o} s h m bm km dm q nq d => ?_⟩
    · rcases cases_ s h with h | e
      · exact has' (certain_no s) (K.has s h)
      · unfold Roll.with_; rw [(works s e).2.1]; exact .inl rfl
    · rcases cases_ s h with h | e
      · exact may' (bm ▸ certain_no s) (K.may s h m bm km)
      · unfold Roll.with_; rw [(works s e).2.1]; exact .inl ⟨bm, km n e⟩
    · have np := bm ▸ certain_no s
      refine said' np d nq (says_ d nq ?_)
      rcases cases_ s h with h | e
      · exact dm.imp (fun dm => K.said s h m bm km dm q nq d) fun e => ⟨e, e ▸ K.may s h m bm km⟩
      · exact .inr ⟨dm.resolve_left fun dm => new (down m dm n (by rw [e] at s; exact s.giver) (km n e)), (works s e).2.2.1⟩
  · rw [then_not wo]
    have old : ∀ {p o}, Certain w A first no p o → (∀ g, o = some g → D g ∨ g = n) → ∀ g, o = some g → D g := fun s h g e => (h g e).resolve_right fun z => wo (works s (e.trans (congrArg some z))).2.2.2
    refine ⟨K.clear, fun s h => K.has s (old s h), fun s h => K.may s (old s h), fun {p o} s h m bm km dm q nq d => says_ d nq ?_⟩
    exact dm.imp (fun dm => K.said s (old s h) m bm km dm q nq d) fun e => ⟨e, e ▸ K.may s (old s h) m bm km⟩
variable (one : ∀ n m, A n → A m → w.knows n m → w.knows m n → n = m)
include one
/-- A whole order, or what of it is left. -/
theorem certain_read {G : S → Prop} {asked : Who → Prop} (sub : ∀ m, G m → A m ∧ V m) : ∀ (o : List S) {D : S → Prop} {r : Roll S}, Kept w A first no D r → Down w A first no D → (∀ n ∈ o, G n ∧ ¬ D n) → o.Nodup → (o.Pairwise fun a b => ¬ w.after a b) →
    (∀ n ∈ o, ∀ g, Giver w A first no g → w.knows n g → D g ∨ g ∈ o) → Kept w A first no (fun m => D m ∨ m ∈ o) (o.foldl (Roll.then_ w G asked) r)
  | [], _, _, K, _, _, _, _, _ => by simpa using K
  | n :: o, D, r, K, down, m, nd, row, all => by
    have ⟨p1, p2⟩ := List.pairwise_cons.mp row
    have ⟨n1, n2⟩ := List.nodup_cons.mp nd
    have bf : ∀ g, Giver w A first no g → w.knows n g → g = n ∨ D g := fun g gg k => by
      rcases all n (.head _) g gg k with d | mg
      · exact .inr d
      · refine (List.mem_cons.mp mg).imp id fun mg => absurd ⟨k, fun k' => ?_⟩ (p1 g mg)
        exact n1 (one n g (sub n (m n (.head _)).1).1 gg.1 k k' ▸ mg)
    have K' := certain_step outs lists (G := G) (asked := asked) K down (fun m g => (sub m g).2) (m n (.head _)).1 (m n (.head _)).2 bf
    have down' : Down w A first no fun m => D m ∨ m = n := fun a da g gg k => da.elim (fun da => .inl (down a da g gg k)) fun e => (bf g gg (e ▸ k)).symm
    have z := certain_read (asked := asked) sub o K' down' (fun a ma => ⟨(m a (.tail _ ma)).1, fun x => x.elim (m a (.tail _ ma)).2 fun e => n1 (e ▸ ma)⟩) n2 p2 fun a ma g gg k =>
      (all a (.tail _ ma) g gg k).elim (fun d => .inl (.inl d)) fun mg => (List.mem_cons.mp mg).elim (fun e => .inl (.inr e)) .inr
    rw [List.foldl_cons]; simpa only [List.mem_cons, or_assoc] using z
/-- **Whoever is certain is on every list that can come out**, whatever others dispute among themselves. -/
theorem Certain.on (voice : ∀ t, Goes w A (start w first) t → ∀ n, Live w A t n → V n) {e : Roll S} (c : Comes w A (start w first) e) {p : Who} {o : Option S} (s : Certain w A first no p o) : e.has p := by
  -- Whatever such people say is fixed already, or can still matter.
  have live : ∀ {t : Point S}, Kept w A first no t.done t.roll → ∀ {p o}, Certain w A first no p o → ∀ g, A g → w.by_ g = p → (∀ b, o = some b → w.knows g b) → w.does g ≠ .nothing → t.done g ∨ Live w A t g := fun {t} K {p o} s => by
    induction s with
    | first p is h => exact fun g a b _ ch => (Classical.em _).imp id fun nd => .on g a nd ch (K.may (.first p is h) nofun g b nofun)
    | given g0 l p by_ each many nd heard knew so h ih =>
      intro g a b k ch
      refine (Classical.em _).imp id fun ng => ?_
      have kg := k g0 rfl
      rcases ih g0 (.head _) g0 (each g0 (.head _)).1 rfl (knew g0 (.head _)) (by rw [(each g0 (.head _)).2]; nofun) with d | lv
      · exact .on g a ng ch (K.may (.given g0 l p by_ each many nd heard knew so h) (fun _ e => by cases e; exact d) g b k)
      · exact .through g g0 a ng ch lv (.inl (by rw [b]; exact (each g0 (.head _)).2)) kg
  have live' : ∀ {t : Point S}, Kept w A first no t.done t.roll → ∀ g, Giver w A first no g → t.done g ∨ Live w A t g := fun K g ⟨a, _, _, s, k, d, _⟩ => live K s g a rfl k (by rw [d]; nofun)
  have inv : ∀ {t : Point S}, Goes w A (start w first) t → Kept w A first no t.done t.roll ∧ Down w A first no t.done := fun {t} g => by
    induction g with
    | here => exact ⟨⟨fun _ _ _ => trivial, fun s h => by cases s with | first _ is => exact is | given g => exact (h g rfl).elim, fun s h n b _ => by cases s with | first _ is => exact (show first (w.by_ n) by rw [b]; exact is) | given g => exact (h g rfl).elim, fun _ _ _ _ _ d => d.elim⟩, fun _ d => d.elim⟩
    | on t K g k ih =>
      have ⟨J, down⟩ := ih
      have shut : ∀ m, K m → ∀ g, Giver w A first no g → w.knows m g → t.done g ∨ K g := fun m km g gg kn => (live' J g gg).imp id fun lv => Classical.byContradiction fun nk => by
        rcases k.before m g km lv nk with a | ⟨_, n⟩ | ⟨_, n, _⟩
        · exact a.2 kn
        · exact n (.own _ _ kn)
        · exact n (.own _ _ kn)
      have each : ∀ e, Ends w t.roll K e → Kept w A first no (fun m => t.done m ∨ K m) e := by
        rintro e ⟨o, ho, rfl⟩
        have z := certain_read outs lists one (G := K) (asked := t.roll.has) (fun m km => ⟨(k.live m km).here, voice t g m (k.live m km)⟩) o J down (fun n m => ⟨(ho.all n).mp m, (k.live n ((ho.all n).mp m)).new⟩) ho.once ho.fits
          fun n m g gg kn => (shut n ((ho.all n).mp m) g gg kn).imp id (ho.all g).mpr
        simpa only [ho.all] using z
      obtain ⟨e0, x0⟩ := k.can
      refine ⟨⟨fun p np n e x => (each e x).clear p np n, fun s h => ⟨e0, x0, (each e0 x0).has s h⟩, fun s h n b kn => .inl fun e x => (each e x).may s h n b kn, fun s h n b kn d q nq dn e x => (each e x).said s h n b kn d q nq dn⟩, fun m dm g gg kn => ?_⟩
      exact dm.elim (fun d => .inl (down m d g gg kn)) fun km => shut m km g gg kn
  obtain ⟨t, g, _, o', ho, rfl⟩ := c
  have ⟨J, down⟩ := inv g
  have z := certain_read outs lists one (G := Live w A t) (asked := t.roll.has) (fun m lv => ⟨lv.here, voice t g m lv⟩) o' J down (fun n m => ⟨(ho.all n).mp m, ((ho.all n).mp m).new⟩) ho.once ho.fits
    fun n _ g gg _ => (live' J g gg).imp id (ho.all g).mpr
  exact z.has s fun g e => (live' J g (by rw [e] at s; exact s.giver)).imp id (ho.all g).mpr
end
end Ecrdt.Equal
