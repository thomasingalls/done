import Noise
/-! **The worst that late words can do when too few have confirmed.** `out_is_out` says that nothing happens where more than half of those who managed then are honest and have confirmed. This
    says what holds without anybody having confirmed anything: as long as those who sign the late words were never more than half of the managers, or were alone, the list that was
    there stays one of the possible ones. So they can open a quarrel and stop who manages from being changed. They cannot come back for certain, and nobody can be put out for certain by them.

    It holds whatever the application chose (`at_worst`). So it is also what somebody gets where it takes two who says again what an honest person had once wanted, or takes back his own word. -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A T : S → Prop} {first : Who → Prop}

theorem idle_here {G : S → Prop} {asked : Who → Prop} : ∀ {b : List S} (r : Roll S), (∀ v ∈ b, ¬ r.may v ∧ ¬ Works w G asked r v) → b.foldl (Roll.then_ w G asked) r = r
  | [], _, _ => rfl
  | a :: b, r, no => by
    have ⟨m, n⟩ := no a (.head _)
    have : Roll.then_ w G asked r a = r := by
      rw [then_not n, says_not m]
    rw [List.foldl_cons, this]; exact idle_here r fun v m => no v (.tail _ m)
/-- Who is let in by a change. -/
theorem then_has {G : S → Prop} {asked : Who → Prop} {r : Roll S} {v : S} {p : Who} (h : (r.then_ w G asked v).has p) : r.has p ∨ w.lets v p := by
  unfold Roll.then_ at h; split at h
  · unfold Roll.with_ at h; split at h
    · rename_i q d; exact h.elim (fun e => .inr (.inl (e ▸ d))) .inl
    · exact .inl h.2
    · rename_i l d; exact .inr (.inr ⟨l, d, h⟩)
    · exact .inl h
    · exact .inl h
  · exact .inl h
theorem Beside.skip {v : S} {b : List S} {r q : Roll S} (h : Beside w A T (v :: b) r q) : Beside w A T b r q :=
  ⟨h.has, h.owner, h.said, fun m s => ⟨(h.by_ m s).1.imp (fun k => ⟨k.1, fun u i => k.2 u (.tail _ i)⟩) id, (h.by_ m s).2⟩, h.only, h.tidy, h.owned, fun u m => h.full u (.tail _ m)⟩
/-- Changes made one after the other, of which only those are read that can matter. Then it is as if all had been read. -/
theorem read_row (new : ∀ n m, A n → T m → ¬ w.knows n m) {s : Point S} {G : S → Prop} {asked : Who → Prop} : ∀ (cs : List S) (r q : Roll S), (∀ c ∈ cs, A c ∧ ¬ s.done c ∧ w.does c ≠ .nothing ∧ ∀ l, w.does c ≠ .these l) →
    cs.Pairwise (fun a b => w.after b a) → (∀ c ∈ cs, Full w s.roll c) → Beside w A T cs r q →
    (∀ p, r.has p → s.roll.has p ∨ ∃ g, Live w A s g ∧ w.lets g p ∧ ∀ c ∈ cs, w.knows c g) → ∀ o : List S, (∀ n, n ∈ o ↔ n ∈ cs ∧ Live w A s n) → o.Pairwise (fun a b => w.after b a) →
    Beside w A T [] (o.foldl (Roll.then_ w G asked) r) (cs.foldl (Roll.step w) q)
  | [], r, q, _, _, _, h, _, o, all, _ => by
    cases o with | nil => exact h | cons a o => exact absurd ((all a).mp (.head _)).1 (by simp)
  | c :: cs, r, q, is, row, base, h, src, o, all, fits => by
    have ⟨ac, nc, dc, one⟩ := is c (.head _)
    have row := List.pairwise_cons.mp row
    have irr : ∀ {n}, ¬ w.after n n := fun a => a.2 a.1
    have only : ∀ n ∈ cs, n ≠ c := fun n m e => irr (e ▸ row.1 n m : w.after c c)
    have old : ∀ p, r.has p → s.roll.has p ∨ ∃ g, Live w A s g ∧ w.lets g p ∧ ∀ d ∈ cs, w.knows d g := fun p h => (src p h).imp id fun ⟨g, a, b, k⟩ => ⟨g, a, b, fun d m => k d (.tail _ m)⟩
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
      refine read_row new cs _ _ (fun d m => is d (.tail _ m)) row.2 (fun d m => base d (.tail _ m)) (h.step new ac row.1 one dc) (fun p h => ?_) o' (fun n => ?_) fits.2
      · exact (then_has h).elim (old p) fun l => .inr ⟨c, lc, l, fun d m => (row.1 d m).1⟩
      · constructor
        · intro m
          have := (all n).mp (.tail _ m)
          exact ⟨(List.mem_cons.mp this.1).resolve_left fun e => irr (e ▸ fits.1 n m : w.after c c), this.2⟩
        · exact fun ⟨m, l⟩ => (List.mem_cons.mp ((all n).mpr ⟨.tail _ m, l⟩)).resolve_left (only n m)
    · -- whoever made it was not there
      have off : ¬ r.has (w.by_ c) := fun h => lc ((src _ h).elim (fun h => .on c ac nc dc ((base c (.head _)).1.mpr h)) fun ⟨g, lg, le, k⟩ => .through c g ac nc dc lg le (k c (.head _)))
      have same : q.step w c = q := then_idle one fun _ m => off (by rw [h.has]; exact (h.full c (.head _)).2.1.mp m)
      rw [same]
      refine read_row new cs r q (fun d m => is d (.tail _ m)) row.2 (fun d m => base d (.tail _ m)) h.skip old o (fun n => ?_) fits
      rw [all n]; exact ⟨fun ⟨m, l⟩ => ⟨(List.mem_cons.mp m).resolve_left fun e => lc (e ▸ l), l⟩, fun ⟨m, l⟩ => ⟨.tail _ m, l⟩⟩
open Classical in
/-- Who is not counted, because they own it and are silent, makes no difference, if neither owner is among those who speak. -/
theorem most_moved {r r' : Roll S} (single : Single r) (single' : Single r') {L P late : Who → Prop} (on : ∀ o, r.owner o → L o) (no : ∀ o, r.owner o → ¬ late o) (no' : ∀ o, r'.owner o → ¬ late o)
    (nobody : (∀ p, ¬ r.owner p) → ∀ p, ¬ r'.owner p) (sub : ∀ p, P p → late p) (m : Most (Voices r' L P) P) : Most (Voices r L late) late := by
  have none : ∀ p, r'.owner p → ¬ P p := fun p o h => no' p o (sub p h)
  have yes : ∀ p, Voices r' L P p ∧ P p → Voices r L late p ∧ late p := fun p h => ⟨⟨h.1.1, fun _ => sub p h.2⟩, sub p h.2⟩
  by_cases x : ∃ o, r.owner o
  · obtain ⟨o, ho⟩ := x
    by_cases s : r'.owner o
    · rw [show Voices r' L P = Voices r L late from funext fun p => propext ⟨fun h => ⟨h.1, fun k => absurd (h.2 (single p o k ho ▸ s)) (none p (single p o k ho ▸ s))⟩,
        fun h => ⟨h.1, fun k => absurd (h.2 (single' p o k s ▸ ho)) (no p (single' p o k s ▸ ho))⟩⟩] at m
      exact m.mono fun p _ => sub p
    · obtain ⟨a, y, h1, h2, h3, h4, h5, h6⟩ := m
      have oa : o ∈ a := (h1 o).mpr ⟨on o ho, fun k => absurd k s⟩
      have len : (a.erase o).length + 1 = a.length := by
        rw [List.length_erase_of_mem oa]; have := List.length_pos_of_mem oa; omega
      have me : ∀ p, p ∈ a.erase o ↔ p ≠ o ∧ Voices r' L P p := fun p => by rw [h2.mem_erase_iff, h1]
      by_cases z : ∃ q, r'.owner q ∧ L q
      · obtain ⟨q, oq, lq⟩ := z
        have qo : q ≠ o := fun e => s (e ▸ oq)
        refine ⟨q :: a.erase o, y, fun p => ?_, List.nodup_cons.mpr ⟨fun k => none q oq (((me q).mp k).2.2 oq), h2.erase o⟩, h3, fun p k => yes p (h4 p k), by simp only [List.length_cons]; omega, h6⟩
        rw [List.mem_cons, me]
        exact ⟨fun h => h.elim (fun e => e ▸ ⟨lq, fun k => absurd (single q o k ho) qo⟩) fun ⟨n, k⟩ => ⟨k.1, fun k' => absurd (single p o k' ho) n⟩,
          fun h => Classical.or_iff_not_imp_left.mpr fun n => ⟨fun e => no o ho (e ▸ h.2 (e ▸ ho)), h.1, fun k => absurd (single' p q k oq) n⟩⟩
      · refine ⟨a.erase o, y, fun p => ?_, h2.erase o, h3, fun p k => yes p (h4 p k), by omega, h6⟩
        rw [me]; exact ⟨fun ⟨n, k⟩ => ⟨k.1, fun k' => absurd (single p o k' ho) n⟩, fun h => ⟨fun e => no o ho (e ▸ h.2 (e ▸ ho)), h.1, fun k => absurd ⟨p, k, h.1⟩ z⟩⟩
  · have x' : ∀ p, ¬ r.owner p := fun p h => x ⟨p, h⟩
    rw [voices_nobody (nobody x')] at m; rw [voices_nobody x']; exact m.mono fun p _ => sub p

section
/-- Those who sign the late words. -/
def By (w : Signed S) (T : S → Prop) (p : Who) : Prop := ∃ m, T m ∧ w.by_ m = p
/-- They cannot say what came first: the owner is none of them, and they are not more than half of the others, or are one alone. -/
def Weak (w : Signed S) (T : S → Prop) (r : Roll S) : Prop := (∀ o, r.owner o → ¬ By w T o) ∧ ¬ Most (Voices r r.has (By w T)) (By w T)
variable (few : Few (Both A T)) (ground : Grounded w (Both A T)) (new : ∀ n m, A n → T m → ¬ w.knows n m)
include few ground new
open Classical in
/-- All of `A` that can matter can be read first, and then whatever is late does nothing. -/
theorem late_last : ∀ (cs : List S) (s : Point S), (∀ c ∈ cs, A c ∧ ¬ s.done c ∧ w.does c ≠ .nothing ∧ ∀ l, w.does c ≠ .these l) → cs.Pairwise (fun a b => w.after b a) →
    (∀ n, Live w A s n → n ∈ cs) → Beside w A T cs s.roll s.roll → Single s.roll → Weak w T s.roll → Weak w T (cs.foldl (Roll.step w) s.roll) →
    (∀ m, T m → ¬ (cs.foldl (Roll.step w) s.roll).has (w.by_ m)) → ∀ G : S → Prop, (∀ n, G n → Live w (Both A T) s n) → (∀ n, Live w A s n → G n) →
    ∃ e, Ends w s.roll G e ∧ e.has = (cs.foldl (Roll.step w) s.roll).has ∧ e.owner = (cs.foldl (Roll.step w) s.roll).owner := by
  intro cs s is row live beside single weak weak' out G sub sup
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
  have h := read_row (w := w) new (G := G) (asked := s.roll.has) cs s.roll s.roll is row (fun c m => (beside.full c m).1) beside (fun p h => .inl h) a ma (row.sublist List.filter_sublist)
  rw [idle_here _ fun v mv => ?_]
  · exact ⟨h.has, h.owner⟩
  · have tv := ((hb.all v).mp mv).2
    have no : ¬ (a.foldl (Roll.then_ w G s.roll.has) s.roll).may v := fun m => out v tv (h.has ▸ h.tidy v m)
    refine ⟨no, ?_⟩
    unfold Works; split
    · exact fun h => no h.1.1
    · exact fun h => no h.1.1
    · rename_i l _
      intro x
      refine weak.2 (most_moved single ?_ beside.owned weak.1 (h.owner ▸ weak'.1) ?_ (fun p ⟨u, gu, bu, du, _⟩ => ?_) x.2.1)
      · exact read_keeps (P := Single) (fun _ _ r h _ => with_single (r := r.says w _) h) (fun _ _ _ h => h) _ single
      · exact fun n => read_keeps (P := fun r => ∀ p, ¬ r.owner p) (fun n _ r h x => by have := then_nobody (w := w) (G := G) (asked := s.roll.has) (n := n) h; rwa [then_works x] at this) (fun _ _ _ h => h) _ n
      · exact ⟨u, (sub u gu).here.resolve_left fun au => (is u (live u (back u gu au))).2.2.2 l du, bu⟩
    · exact fun h => no h.1
    · exact id
/-- From a point on. `cs` are the changes since, one after the other. -/
theorem worst_from : ∀ (cs : List S) (s : Point S), (∀ c ∈ cs, A c ∧ ¬ s.done c ∧ w.does c ≠ .nothing ∧ ∀ l, w.does c ≠ .these l) → cs.Pairwise (fun a b => w.after b a) →
    (∀ n, Live w A s n → n ∈ cs) → Beside w A T cs s.roll s.roll → Single s.roll → (∀ a b, cs = a ++ b → Weak w T (a.foldl (Roll.step w) s.roll)) →
    (∀ m, T m → ¬ (cs.foldl (Roll.step w) s.roll).has (w.by_ m)) →
    ∃ e, Comes w (Both A T) s e ∧ e.has = (cs.foldl (Roll.step w) s.roll).has ∧ e.owner = (cs.foldl (Roll.step w) s.roll).owner := by
  classical
  intro cs
  induction cs with
  | nil =>
    intro s is row live beside single weak out
    -- nothing of `A` is left, and nobody who comes late is there
    have none : ∀ n, ¬ Live w (Both A T) s n := by
      intro n l; induction l with
      | on n here fresh change may => exact here.elim (fun a => absurd (live n (.on n a fresh change may)) (by simp)) fun t => out n t (beside.tidy n may)
      | through _ _ _ _ _ _ _ _ ih => exact ih
    exact ⟨s.roll, (comes_none none).mpr rfl, rfl, rfl⟩
  | cons c cs ih =>
    intro s is row live beside single weak out
    have ⟨ac, nc, dc, one⟩ := is c (.head _)
    have rowc := List.pairwise_cons.mp row
    by_cases lc : Live w A s c
    · have rest : ∀ y, Live w A s y → y ≠ c → w.after y c := fun y ly ny => rowc.1 y ((List.mem_cons.mp (live y ly)).resolve_left ny)
      have whole := late_last few ground new (c :: cs) s is row live beside single (weak [] _ rfl) (weak _ [] (by simp)) out
      by_cases next : ∃ K, Next w (Both A T) s K
      · obtain ⟨K, k⟩ := next
        by_cases late : ∃ y, K y ∧ T y
        · -- something late is fixed. Then so is all of `A`, because nobody of those who can be asked says that it came first
          obtain ⟨y, ky, ty⟩ := late
          have sup : ∀ n, Live w A s n → K n := fun n ln => Classical.byContradiction fun nk => by
            have who : ∀ p, Went w (Both A T) p y n → By w T p := fun p ⟨m, hm, bm, kn, _⟩ => ⟨m, hm.resolve_left fun a => new m y a ty kn, bm⟩
            have weak := weak [] _ rfl
            rcases k.before y n ky (live_more ln) nk with a | a | ⟨_, _, ⟨⟨o, x⟩, h⟩ | ⟨_, yes, _⟩⟩
            · exact new n y ln.here ty a.1
            · exact a.1.no new (fun _ l => l.here) ln.here ty
            · exact weak.1 o x (who o (h o x).1)
            · obtain ⟨a, l, h1, h2, h3, h4, h5, h6⟩ := yes
              refine weak.2 ⟨a.filter fun p => decide (s.roll.owner p → By w T p), l, fun p => ?_, h2.sublist List.filter_sublist, h3, fun p m => ?_, ?_, h6⟩
              · rw [List.mem_filter, decide_eq_true_eq, h1]; exact ⟨fun h => ⟨h.1.1, h.2⟩, fun h => ⟨⟨h.1, fun o => absurd (h.2 o) (weak.1 p o)⟩, h.2⟩⟩
              · have := h4 p m; exact ⟨⟨this.1.1, fun _ => who p this.2⟩, who p this.2⟩
              · have := List.length_filter_le (fun p => decide (s.roll.owner p → By w T p)) a; omega
          obtain ⟨e, x, he, ho⟩ := whole K (fun n h => k.live n h) sup
          have has : (s.with_ w K).roll.has = ((c :: cs).foldl (Roll.step w) s.roll).has := by rw [← he]; exact funext fun p => propext (k.toFirst.has x p)
          have own : (s.with_ w K).roll.owner = ((c :: cs).foldl (Roll.step w) s.roll).owner := by rw [← ho]; exact funext fun p => propext (k.toFirst.owner x p)
          have tidy' := fix_tidy beside.tidy k.toFirst
          have none : ∀ n, ¬ Live w (Both A T) (s.with_ w K) n := by
            intro n l
            induction l with
            | on n here fresh change may =>
              rcases here with a | t
              · exact fresh (.inr (sup n (live_back new (live_less k.live k.can (.on n (.inl a) fresh change may)) a)))
              · exact out n t (has ▸ tidy' n may)
            | through _ _ _ _ _ _ _ _ ih => exact ih
          exact ⟨_, (comes_from (.on s K .here k) _).mpr ((comes_none none).mpr rfl), has, own⟩
        · -- it is the next change of `A`
          have inA : ∀ n, K n → A n := fun n h => (k.live n h).here.resolve_right fun t => late ⟨n, h, t⟩
          have kc : K c := Classical.byContradiction fun no => by
            obtain ⟨n, kn⟩ := k.some
            have a := rest n (live_back new (k.live n kn) (inA n kn)) fun e => no (e ▸ kn)
            rcases k.before n c kn (live_more lc) no with b | b | b
            · exact a.2 b.1
            · exact b.2 (.own _ _ a.1)
            · exact b.2.1 (.own _ _ a.1)
          have f : First w (Both A T) s (· = c) := by
            refine ⟨⟨c, rfl⟩, fun n e => e ▸ live_more lc, fun n y e ly ny => ?_, ⟨_, (ends_one _).mpr rfl⟩, fun e e' x x' p => by rw [(ends_one e).mp x, (ends_one e').mp x']; exact ⟨.rfl, .rfl⟩⟩
            rw [show n = c from e]
            by_cases ky : K y
            · exact .inl (rest y (live_back new ly (inA y ky)) ny)
            · exact k.before c y kc ly ky
          have eK : K = (· = c) := funext fun n => propext ⟨k.least _ f n, fun e => e ▸ kc⟩
          subst eK
          have step : (s.with_ w (· = c)).roll = s.roll.step w c := fix_one ..
          have more := ih (s.with_ w (· = c))
          rw [step] at more
          rw [List.foldl_cons]
          have i1 : ∀ d ∈ cs, A d ∧ ¬ (s.with_ w (· = c)).done d ∧ w.does d ≠ .nothing ∧ ∀ l, w.does d ≠ .these l := fun d m => by
            have := is d (.tail _ m); exact ⟨this.1, fun h => h.elim this.2.1 fun e => (rowc.1 d m).2 (e ▸ w.self d), this.2.2⟩
          have i2 : ∀ n, Live w A (s.with_ w (· = c)) n → n ∈ cs := fun n l => by
            have ls : Live w (Both A T) (s.with_ w (· = c)) n := live_more l
            exact (List.mem_cons.mp (live n (live_back new (live_less k.live k.can ls) l.here))).resolve_left fun e => l.new (.inr e)
          obtain ⟨e, x, he⟩ := more i1 rowc.2 i2 (beside.step new ac rowc.1 one dc) (step ▸ fix_single single k.toFirst) (fun a b e => weak (c :: a) b (by rw [e]; rfl)) out
          exact ⟨e, (comes_from (.on s _ .here k) e).mpr x, he⟩
      · obtain ⟨e, x, he⟩ := whole (Live w (Both A T) s) (fun _ h => h) fun _ => live_more
        exact ⟨e, (comes_stop (fun K k => next ⟨K, k⟩) e).mpr x, he⟩
    · have same : s.roll.step w c = s.roll := then_idle one fun _ m => lc (.on c ac nc dc m)
      rw [List.foldl_cons, same] at out ⊢
      refine ih s (fun d m => is d (.tail _ m)) rowc.2 (fun n l => (List.mem_cons.mp (live n l)).resolve_left fun e => lc (e ▸ l)) beside.skip single (fun a b e => ?_) out
      have := weak (c :: a) b (by rw [e]; rfl); rwa [List.foldl_cons, same] at this
variable (cs : List S) (changes : ∀ n, n ∈ cs ↔ A n ∧ w.does n ≠ .nothing) (one : ∀ c ∈ cs, ∀ l, w.does c ≠ .these l) (row : cs.Pairwise fun a b => w.after b a)
include changes one row
/-- **At worst it is open, whatever the application chose** (E5). Changes were made one after the other. Then late words turn up (`T`), by people who are not on the list, who say whatever they like. They say again what
    somebody honest had wanted, or take back their own words. If the owner is none of them, and if they were at no moment more than half of the others who managed then, or were one alone (`Weak`), then the list that
    was there is still a possible one, and it is still the same person's. Nothing had to be confirmed for that, and nobody has to be honest. -/
theorem at_worst (weak : ∀ a b, cs = a ++ b → Weak w T (a.foldl (Roll.step w) (start w first).roll)) (out : ∀ m, T m → ¬ (cs.foldl (Roll.step w) (start w first).roll).has (w.by_ m)) :
    ∃ e, Comes w (Both A T) (start w first) e ∧ e.has = (cs.foldl (Roll.step w) (start w first).roll).has ∧ e.owner = (cs.foldl (Roll.step w) (start w first).roll).owner :=
  worst_from few ground new cs (start w first) (fun c m => ⟨((changes c).mp m).1, id, ((changes c).mp m).2, one c m⟩) row (fun n l => (changes n).mpr ⟨l.here, l.change⟩) (.start first) (start_single first) weak out
variable (simple : w.Simple)
include simple
/-- **At worst it is open** (E5), said of the plain rule. Changes were made one after the other, and `L` is the list. Then late words turn up (`T`), by people who are not on it. If at no moment more than half of those
    who managed then, and at least two, are among those who sign them, then `L` is still one of the possible lists. So everybody on it is still there, at worst open, and none of those who
    are out is back for certain. Nothing had to be confirmed for that, and nobody has to be honest. -/
theorem at_worst_open (most : ∀ a b, cs = a ++ b → ¬ Most (a.foldl (fun L v => Plain w v L) first) fun p => ∃ m, T m ∧ w.by_ m = p)
    (out : ∀ m, T m → ¬ cs.foldl (fun L v => Plain w v L) first (w.by_ m)) : Lists w (Both A T) first (cs.foldl (fun L v => Plain w v L) first) := by
  have part : ∀ a b, cs = a ++ b → (a.foldl (Roll.step w) (start w first).roll).has = a.foldl (fun L v => Plain w v L) first ∧ ∀ p, ¬ (a.foldl (Roll.step w) (start w first).roll).owner p := fun a b e =>
    steps_plain simple.one a _ (start_nobody simple.nobody first) (fun c m => one c (e ▸ List.mem_append_left _ m)) (List.pairwise_append.mp (e ▸ row)).1 fun c _ => start_full first c
  have last := (part cs [] (by simp)).1
  obtain ⟨e, c, he, _⟩ := at_worst few ground new cs changes one row (first := first) (fun a b e => by
      have ⟨h, o⟩ := part a b e
      exact ⟨fun p x => absurd x (o p), by rw [voices_nobody o, h]; exact most a b e⟩) fun m tm => by rw [last]; exact out m tm
  exact ⟨e, c, fun p => by rw [he, last]⟩
/-- **Whoever began a document alone cannot take it back alone.** Everything else is as above, and all that turns up late is signed by one person, and by others who never managed. -/
theorem alone_takes_nothing (cheat : Who) (others : ∀ m, T m → w.by_ m = cheat ∨ ∀ a b, cs = a ++ b → ¬ a.foldl (fun L v => Plain w v L) first (w.by_ m))
    (out : ¬ cs.foldl (fun L v => Plain w v L) first cheat) : Lists w (Both A T) first (cs.foldl (fun L v => Plain w v L) first) := by
  refine at_worst_open few ground new cs changes one row simple (fun a b e ⟨_, yes, _, _, nd, v, _, two⟩ => ?_) fun m tm => (others m tm).elim (fun e => e ▸ out) fun no => no cs [] (by simp)
  have all : ∀ p ∈ yes, p = cheat := fun p mp => by
    obtain ⟨on, m, tm, b'⟩ := v p mp
    exact b' ▸ (others m tm).resolve_right fun no => no a b e (b' ▸ on)
  match yes, nd, two with
  | x :: y :: _, nd, _ => exact (List.nodup_cons.mp nd).1 (by rw [all x (.head _), ← all y (.tail _ (.head _))]; exact .head _)
end
end Ecrdt.Equal
