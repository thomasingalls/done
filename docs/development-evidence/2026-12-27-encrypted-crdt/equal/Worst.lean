import Keeps
/-! **The worst that late words can do when too few have confirmed.** `out_is_out` says that nothing happens where more than half of those who managed then are honest and have confirmed. This
    says what holds without anybody having confirmed anything: as long as those who sign the late words were never more than half of the managers, or were alone, the list that was
    there stays one of the possible ones. So they can open a quarrel and stop who manages from being changed. They cannot come back for certain, and nobody can be put out for certain by them. -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A T : S → Prop} {first : Who → Prop}

theorem idle_here {G : S → Prop} {asked : Who → Prop} {r : Roll S} : ∀ {b : List S}, (∀ v ∈ b, ¬ Works w G asked r v) → b.foldl (Roll.then_ w G asked) r = r
  | [], _ => rfl
  | a :: b, no => by rw [List.foldl_cons, show Roll.then_ w G asked r a = r from ite_eq_right (no a (.head _))]; exact idle_here fun v m => no v (.tail _ m)
/-- Changes made one after the other, of which only those are read that can matter. Then each does what it says. -/
theorem read_row {s : Point S} {G : S → Prop} {asked : Who → Prop} : ∀ (cs : List S) (r : Roll S), (∀ c ∈ cs, A c ∧ ¬ s.done c ∧ w.does c ≠ .nothing ∧ ∀ l, w.does c ≠ .these l) →
    cs.Pairwise (fun a b => w.after b a) → (∀ c ∈ cs, Full w s.roll c) → (∀ c ∈ cs, Full w r c) →
    (∀ p, r.has p → s.roll.has p ∨ ∃ g, Live w A s g ∧ w.lets g p ∧ ∀ c ∈ cs, w.knows c g) → ∀ o : List S, (∀ n, n ∈ o ↔ n ∈ cs ∧ Live w A s n) → o.Pairwise (fun a b => w.after b a) →
    (o.foldl (Roll.then_ w G asked) r).has = cs.foldl (fun L v => Plain w v L) r.has
  | [], r, _, _, _, _, _, o, all, _ => by
    cases o with | nil => rfl | cons a o => exact absurd ((all a).mp (.head _)).1 (by simp)
  | c :: cs, r, is, row, base, full, src, o, all, fits => by
    have ⟨ac, nc, dc, one⟩ := is c (.head _)
    have row := List.pairwise_cons.mp row
    have irr : ∀ {n}, ¬ w.after n n := fun a => a.2 a.1
    have only : ∀ n ∈ cs, n ≠ c := fun n m e => irr (e ▸ row.1 n m : w.after c c)
    rw [List.foldl_cons (l := cs)]
    by_cases lc : Live w A s c
    · -- it is the first that is read
      obtain ⟨o', rfl⟩ : ∃ o', o = c :: o' := by
        cases o with
        | nil => exact absurd ((all c).mpr ⟨.head _, lc⟩) (by simp)
        | cons a o =>
          have ma := (all a).mp (.head _)
          rcases List.mem_cons.mp ma.1 with e | m
          · exact ⟨o, by rw [e]⟩
          · have := (List.mem_cons.mp ((all c).mpr ⟨.head _, lc⟩)).resolve_left (only a m).symm
            exact absurd ((List.pairwise_cons.mp fits).1 c this).1 (row.1 a m).2
      have fits := List.pairwise_cons.mp fits
      rw [List.foldl_cons]
      have hp : (r.then_ w G asked c).has = Plain w c r.has := funext fun p => propext (then_plain one (full c (.head _)) p)
      rw [← hp]
      refine read_row cs _ (fun d m => is d (.tail _ m)) row.2 (fun d m => base d (.tail _ m)) (fun d m => ?_) (fun p h => ?_) o' (fun n => ?_) fits.2
      · unfold Roll.then_; split
        · exact with_full (row.1 d m).1 (full d (.tail _ m))
        · exact full d (.tail _ m)
      · rw [hp] at h; unfold Plain at h
        have old : r.has p → s.roll.has p ∨ ∃ g, Live w A s g ∧ w.lets g p ∧ ∀ d ∈ cs, w.knows d g := fun h => (src p h).imp id fun ⟨g, a, b, k⟩ => ⟨g, a, b, fun d m => k d (.tail _ m)⟩
        split at h
        · rename_i q d; exact h.elim old fun h => .inr ⟨c, lc, .inl (h.2 ▸ d), fun d m => (row.1 d m).1⟩
        · exact old h.1
        · exact old h
      · constructor
        · intro m
          have := (all n).mp (.tail _ m)
          exact ⟨(List.mem_cons.mp this.1).resolve_left fun e => irr (e ▸ fits.1 n m : w.after c c), this.2⟩
        · exact fun ⟨m, l⟩ => (List.mem_cons.mp ((all n).mpr ⟨.tail _ m, l⟩)).resolve_left (only n m)
    · -- whoever made it was not there
      have off : ¬ r.has (w.by_ c) := fun h => lc ((src _ h).elim (fun h => .on c ac nc dc ((base c (.head _)).1.mpr h)) fun ⟨g, lg, le, k⟩ => .through c g ac nc dc lg le (k c (.head _)))
      have same : Plain w c r.has = r.has := funext fun p => by unfold Plain; split <;> simp [off]
      rw [same]
      refine read_row cs r (fun d m => is d (.tail _ m)) row.2 (fun d m => base d (.tail _ m)) (fun d m => full d (.tail _ m)) (fun p h => (src p h).imp id fun ⟨g, a, b, k⟩ => ⟨g, a, b, fun d m => k d (.tail _ m)⟩) o (fun n => ?_) fits
      rw [all n]; exact ⟨fun ⟨m, l⟩ => ⟨(List.mem_cons.mp m).resolve_left fun e => lc (e ▸ l), l⟩, fun ⟨m, l⟩ => ⟨.tail _ m, l⟩⟩

section
variable (few : Few (Both A T)) (ground : Grounded w (Both A T)) (new : ∀ n m, A n → T m → ¬ w.knows n m)
include few ground new
open Classical in
/-- All of `A` that can matter can be read first, and then whatever is late does nothing. -/
theorem late_last : ∀ (cs : List S) (s : Point S), (∀ c ∈ cs, A c ∧ ¬ s.done c ∧ w.does c ≠ .nothing ∧ ∀ l, w.does c ≠ .these l) → cs.Pairwise (fun a b => w.after b a) →
    (∀ n, Live w A s n → n ∈ cs) → (∀ c ∈ cs, Full w s.roll c) → Tidy w s.roll → ¬ Most s.roll.has (fun p => ∃ m, T m ∧ w.by_ m = p) →
    (∀ m, T m → ¬ cs.foldl (fun L v => Plain w v L) s.roll.has (w.by_ m)) → ∀ G : S → Prop, (∀ n, G n → Live w (Both A T) s n) → (∀ n, Live w A s n → G n) →
    ∃ e, Ends w s.roll G e ∧ e.has = cs.foldl (fun L v => Plain w v L) s.roll.has := by
  intro cs s is row live full tidy most out G sub sup
  have back : ∀ n, G n → A n → Live w A s n := fun n g a => live_back new (sub n g) a
  obtain ⟨b, hb⟩ := exists_reads (w := w) few ground (G := fun n => G n ∧ T n) fun n g => .inr g.2
  have row_nd : cs.Nodup := row.imp fun {a b} h e => by subst e; exact h.2 h.1
  let a := cs.filter fun n => decide (Live w A s n)
  have ma : ∀ n, n ∈ a ↔ n ∈ cs ∧ Live w A s n := fun n => by simp [a]
  have reads : Reads w G (a ++ b) := by
    refine ⟨List.nodup_append.mpr ⟨row_nd.sublist List.filter_sublist, hb.once, fun x xa y yb e => ?_⟩, fun n => ?_, List.pairwise_append.mpr ⟨?_, hb.fits, fun x xa y yb k => ?_⟩⟩
    · exact new x y (is x ((ma x).mp xa).1).1 ((hb.all y).mp yb).2 (e ▸ w.self x)
    · rw [List.mem_append, ma, hb.all]
      exact ⟨fun h => h.elim (fun h => sup n h.2) And.left, fun g => (sub n g).here.imp (fun an => ⟨live n (back n g an), back n g an⟩) fun t => ⟨g, t⟩⟩
    · exact (row.sublist List.filter_sublist).imp fun {a b} h k => h.2 k.1
    · exact new x y (is x ((ma x).mp xa).1).1 ((hb.all y).mp yb).2 k.1
  refine ⟨_, ⟨_, reads, rfl⟩, ?_⟩
  rw [List.foldl_append]
  have ha := read_row (w := w) (G := G) (asked := s.roll.has) cs s.roll is row full full (fun p h => .inl h) a ma (row.sublist List.filter_sublist)
  have ta : Tidy w (a.foldl (Roll.then_ w G s.roll.has) s.roll) := read_keeps (P := Tidy w) (fun _ _ _ h x => works_tidy h x) _ tidy
  rw [idle_here fun v mv => ?_]
  · exact ha
  · have tv := ((hb.all v).mp mv).2
    have no : ¬ (a.foldl (Roll.then_ w G s.roll.has) s.roll).may v := fun m => out v tv (ha ▸ ta v m)
    unfold Works; split
    · exact fun h => no h.1
    · exact fun h => no h.1
    · rename_i l _
      exact fun h => most (h.2.mono fun p _ ⟨u, gu, bu, du, _⟩ => ⟨u, (sub u gu).here.resolve_left fun au => (is u (live u (back u gu au))).2.2.2 l du, bu⟩)
    · exact id
/-- From a point on. `cs` are the changes since, one after the other. -/
theorem worst_from : ∀ (cs : List S) (s : Point S), (∀ c ∈ cs, A c ∧ ¬ s.done c ∧ w.does c ≠ .nothing ∧ ∀ l, w.does c ≠ .these l) → cs.Pairwise (fun a b => w.after b a) →
    (∀ n, Live w A s n → n ∈ cs) → (∀ c ∈ cs, Full w s.roll c) → Tidy w s.roll →
    (∀ a b, cs = a ++ b → ¬ Most (a.foldl (fun L v => Plain w v L) s.roll.has) fun p => ∃ m, T m ∧ w.by_ m = p) →
    (∀ m, T m → ¬ cs.foldl (fun L v => Plain w v L) s.roll.has (w.by_ m)) → ∃ e, Comes w (Both A T) s e ∧ e.has = cs.foldl (fun L v => Plain w v L) s.roll.has := by
  classical
  intro cs
  induction cs with
  | nil =>
    intro s is row live full tidy most out
    -- nothing of `A` is left, and nobody who comes late is there
    have none : ∀ n, ¬ Live w (Both A T) s n := by
      intro n l; induction l with
      | on n here fresh change may => exact here.elim (fun a => absurd (live n (.on n a fresh change may)) (by simp)) fun t => out n t (tidy n may)
      | through _ _ _ _ _ _ _ _ ih => exact ih
    exact ⟨s.roll, (comes_none none).mpr rfl, rfl⟩
  | cons c cs ih =>
    intro s is row live full tidy most out
    have ⟨ac, nc, dc, one⟩ := is c (.head _)
    have rowc := List.pairwise_cons.mp row
    by_cases lc : Live w A s c
    · have rest : ∀ y, Live w A s y → y ≠ c → w.after y c := fun y ly ny => rowc.1 y ((List.mem_cons.mp (live y ly)).resolve_left ny)
      have whole := late_last few ground new (c :: cs) s is row live full tidy (most [] _ rfl) out
      by_cases next : ∃ K, Next w (Both A T) s K
      · obtain ⟨K, k⟩ := next
        by_cases late : ∃ y, K y ∧ T y
        · -- something late is fixed. Then so is all of `A`, because nobody of those who can be asked says that it came first
          obtain ⟨y, ky, ty⟩ := late
          have sup : ∀ n, Live w A s n → K n := fun n ln => Classical.byContradiction fun nk => by
            rcases k.before y n ky (live_more ln) nk with a | ⟨_, _, yes, _⟩
            · exact new n y ln.here ty a.1
            · exact most [] _ rfl (yes.mono fun p _ ⟨m, hm, bm, kn, _⟩ => ⟨m, hm.resolve_left fun a => new m y a ty kn, bm⟩)
          obtain ⟨e, x, he⟩ := whole K (fun n h => k.live n h) sup
          have has : (s.with_ w K).roll.has = (c :: cs).foldl (fun L v => Plain w v L) s.roll.has := by rw [← he]; exact funext fun p => propext (k.toFirst.has x p)
          have tidy' := fix_tidy tidy k.toFirst
          have none : ∀ n, ¬ Live w (Both A T) (s.with_ w K) n := by
            intro n l
            induction l with
            | on n here fresh change may =>
              rcases here with a | t
              · exact fresh (.inr (sup n (live_back new (live_less k.live k.can (.on n (.inl a) fresh change may)) a)))
              · exact out n t (has ▸ tidy' n may)
            | through _ _ _ _ _ _ _ _ ih => exact ih
          exact ⟨_, (comes_from (.on s K .here k) _).mpr ((comes_none none).mpr rfl), has⟩
        · -- it is the next change of `A`
          have inA : ∀ n, K n → A n := fun n h => (k.live n h).here.resolve_right fun t => late ⟨n, h, t⟩
          have kc : K c := Classical.byContradiction fun no => by
            obtain ⟨n, kn⟩ := k.some
            have a := rest n (live_back new (k.live n kn) (inA n kn)) fun e => no (e ▸ kn)
            rcases k.before n c kn (live_more lc) no with b | b
            · exact a.2 b.1
            · exact b.2.1 a.1
          have f : First w (Both A T) s (· = c) := by
            refine ⟨⟨c, rfl⟩, fun n e => e ▸ live_more lc, fun n y e ly ny => ?_, ⟨_, (ends_one _).mpr rfl⟩, fun e e' x x' p => by rw [(ends_one e).mp x, (ends_one e').mp x']⟩
            rw [show n = c from e]
            by_cases ky : K y
            · exact .inl (rest y (live_back new ly (inA y ky)) ny)
            · exact k.before c y kc ly ky
          have eK : K = (· = c) := funext fun n => propext ⟨k.least _ f n, fun e => e ▸ kc⟩
          subst eK
          have hasc : (s.with_ w (· = c)).roll.has = Plain w c s.roll.has := funext fun p => propext ((k.toFirst.has ((ends_one _).mpr rfl) p).trans (then_plain one (full c (.head _)) p))
          have more := ih (s.with_ w (· = c))
          rw [hasc] at more
          rw [List.foldl_cons]
          have i1 : ∀ d ∈ cs, A d ∧ ¬ (s.with_ w (· = c)).done d ∧ w.does d ≠ .nothing ∧ ∀ l, w.does d ≠ .these l := fun d m => by
            have := is d (.tail _ m); exact ⟨this.1, fun h => h.elim this.2.1 fun e => (rowc.1 d m).2 (e ▸ w.self d), this.2.2⟩
          have i2 : ∀ n, Live w A (s.with_ w (· = c)) n → n ∈ cs := fun n l => by
            have ls : Live w (Both A T) (s.with_ w (· = c)) n := live_more l
            exact (List.mem_cons.mp (live n (live_back new (live_less k.live k.can ls) l.here))).resolve_left fun e => l.new (.inr e)
          obtain ⟨e, x, he⟩ := more i1 rowc.2 i2 (fun d m => fix_full k.toFirst (fun n e => e ▸ (rowc.1 d m).1) (full d (.tail _ m))) (fix_tidy tidy k.toFirst)
            (fun a b e => by have := most (c :: a) b (by rw [e]; rfl); rwa [List.foldl_cons] at this) out
          exact ⟨e, (comes_from (.on s _ .here k) e).mpr x, he⟩
      · obtain ⟨e, x, he⟩ := whole (Live w (Both A T) s) (fun _ h => h) fun _ => live_more
        exact ⟨e, (comes_stop (fun K k => next ⟨K, k⟩) e).mpr x, he⟩
    · have off : ¬ s.roll.has (w.by_ c) := fun h => lc (.on c ac nc dc ((full c (.head _)).1.mpr h))
      have same : Plain w c s.roll.has = s.roll.has := funext fun p => by unfold Plain; split <;> simp [off]
      rw [List.foldl_cons, same] at out ⊢
      refine ih s (fun d m => is d (.tail _ m)) rowc.2 (fun n l => (List.mem_cons.mp (live n l)).resolve_left fun e => lc (e ▸ l)) (fun d m => full d (.tail _ m)) tidy (fun a b e => ?_) out
      have := most (c :: a) b (by rw [e]; rfl); rwa [List.foldl_cons, same] at this
/-- **At worst it is open** (E5). Changes were made one after the other, and `L` is the list. Then late words turn up (`T`), by people who are not on it. If at no moment more than half of those
    who managed then, and at least two, are among those who sign them, then `L` is still one of the possible lists. So everybody on it is still there, at worst open, and none of those who
    are out is back for certain. Nothing had to be confirmed for that, and nobody has to be honest. -/
theorem at_worst_open (cs : List S) (changes : ∀ n, n ∈ cs ↔ A n ∧ w.does n ≠ .nothing) (one : ∀ c ∈ cs, ∀ l, w.does c ≠ .these l) (row : cs.Pairwise fun a b => w.after b a)
    (most : ∀ a b, cs = a ++ b → ¬ Most (a.foldl (fun L v => Plain w v L) first) fun p => ∃ m, T m ∧ w.by_ m = p)
    (out : ∀ m, T m → ¬ cs.foldl (fun L v => Plain w v L) first (w.by_ m)) : Lists w (Both A T) first (cs.foldl (fun L v => Plain w v L) first) := by
  obtain ⟨e, c, he⟩ := worst_from few ground new cs (start w first) (fun c m => ⟨((changes c).mp m).1, id, ((changes c).mp m).2, one c m⟩) row (fun n l => (changes n).mpr ⟨l.here, l.change⟩)
    (fun c _ => start_full first c) (start_tidy first) most out
  exact ⟨e, c, fun p => by rw [he]; exact .rfl⟩
/-- **Whoever began a document alone cannot take it back alone.** Everything else is as above, and all that turns up late is signed by one person, and by others who never managed. -/
theorem alone_takes_nothing (cs : List S) (changes : ∀ n, n ∈ cs ↔ A n ∧ w.does n ≠ .nothing) (one : ∀ c ∈ cs, ∀ l, w.does c ≠ .these l) (row : cs.Pairwise fun a b => w.after b a) (cheat : Who)
    (others : ∀ m, T m → w.by_ m = cheat ∨ ∀ a b, cs = a ++ b → ¬ a.foldl (fun L v => Plain w v L) first (w.by_ m))
    (out : ¬ cs.foldl (fun L v => Plain w v L) first cheat) : Lists w (Both A T) first (cs.foldl (fun L v => Plain w v L) first) := by
  refine at_worst_open few ground new cs changes one row (fun a b e ⟨_, yes, _, _, nd, v, _, two⟩ => ?_) fun m tm => (others m tm).elim (fun e => e ▸ out) fun no => no cs [] (by simp)
  have all : ∀ p ∈ yes, p = cheat := fun p mp => by
    obtain ⟨on, m, tm, b'⟩ := v p mp
    exact b' ▸ (others m tm).resolve_right fun no => no a b e (b' ▸ on)
  match yes, nd, two with
  | x :: y :: _, nd, _ => exact (List.nodup_cons.mp nd).1 (by rw [all x (.head _), ← all y (.tail _ (.head _))]; exact .head _)
end
end Ecrdt.Equal
