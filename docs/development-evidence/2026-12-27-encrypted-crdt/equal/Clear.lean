import Telling1
/-! **Managers who are all equal can end what is undecided, and it is shown truly who can** (`Deciding.Clear`), whatever an application chose. The laws say it of whoever decides. Here it is proved with what this folder knows: `Settles.settle` (whoever is certain, and as many as it takes, end it as they like), and
    `everybody` (all say that all stay). -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A : S → Prop} {first : Who → Prop}
/-- **Some of those who are there leave**, one after the other, each by their own word, and somebody stays. Whatever it takes otherwise, and whoever owned it, that is so then. -/
theorem leavers {C : List Who} {us : List S} (few : Few A) (row : Row w A us) (all : ∀ e, Comes w A (start w first) e → ∀ p, e.has p ↔ p ∈ C) (each : ∀ v ∈ us, w.does v = .out (w.by_ v)) (stays : ∃ q ∈ C, ∀ v ∈ us, w.by_ v ≠ q) :
    ∀ e, Comes w (Both A (· ∈ us)) (start w first) e → ∀ p, e.has p ↔ p ∈ C ∧ ∀ v ∈ us, w.by_ v ≠ p := by
  classical
  obtain ⟨t, g, stop⟩ := exists_last (w := w) few (start w first)
  have comes : ∀ {e}, Ends w t.roll (Live w A t) e → Comes w A (start w first) e := fun x => ⟨t, g, stop, x⟩
  let I := fun (rem : List S) (r : Roll S) => (∃ a, us = a ++ rem) ∧ (∀ v ∈ rem, Full w r v) ∧ ∀ p, r.has p ↔ p ∈ C ∧ ∀ v ∈ us, v ∉ rem → w.by_ v ≠ p
  have res := chain (w := w) (I := I) (t := t) (vs := us) ?step few stop (goes_done g) row (fun v m l e => by rw [each v m] at e; cases e) ?fix ?base
  · exact fun e c p => by
      obtain ⟨_, _, h⟩ := res e ((comes_from (goes_more row.follows g) e).mp c)
      exact (h p).trans (and_congr_right fun _ => ⟨fun h v m => h v m (by simp), fun h v m _ => h v m⟩)
  case step =>
    rintro v rem G asked r one ⟨⟨a, ea⟩, full, has⟩
    have mv : v ∈ us := by rw [ea]; simp
    have pw := List.pairwise_cons.mp (List.pairwise_append.mp (ea ▸ row.row)).2.1
    have nv : v ∉ rem := fun m => (pw.1 v m).2 (w.self v)
    have d := each v mv
    have full' := (full v (.head _)).1
    -- What is still to come, with this one done.
    have next : ∀ p, (p ∈ C ∧ ∀ u ∈ us, u ∉ rem → w.by_ u ≠ p) ↔ p ≠ w.by_ v ∧ p ∈ C ∧ ∀ u ∈ us, u ∉ v :: rem → w.by_ u ≠ p := fun p =>
      ⟨fun ⟨a, b⟩ => ⟨(b v mv nv).symm, a, fun u mu nu => b u mu fun m => nu (.tail _ m)⟩, fun ⟨n, a, b⟩ => ⟨a, fun u mu nu => if e : u = v then e ▸ n.symm else b u mu fun m => (List.mem_cons.mp m).elim e nu⟩⟩
    refine ⟨⟨a ++ [v], by rw [ea]; simp⟩, fun u mu => then_full (pw.1 u mu).1 (full u (.tail _ mu)), fun p => ?_⟩
    rw [next p]
    by_cases on : r.has (w.by_ v)
    · obtain ⟨q, qc, qn⟩ := stays
      have hq : r.has q := (has q).mpr ⟨qc, fun u mu _ => qn u mu⟩
      have wo : Works w G asked r v := by unfold Works May; rw [d]; exact ⟨⟨full'.mpr on, .inl on, ⟨q, (qn v mv).symm, hq⟩, fun _ => rfl⟩, .inl rfl⟩
      rw [then_works wo]; unfold Roll.with_; rw [d]
      exact and_congr_right fun _ => has p
    · have no : ¬ r.may v := fun m => on (full'.mp m)
      rw [then_not (show ¬ Works w G asked r v by unfold Works May; rw [d]; exact fun h => no h.1.1), says_not no]
      exact ⟨fun h => ⟨fun e => on (e ▸ h), (has p).mp h⟩, fun h => (has p).mpr h.2⟩
  case fix =>
    rintro rem r K can same h
    obtain ⟨e, x⟩ := can
    refine ⟨(h e x).1, fun v m => full_fix ⟨e, x⟩ same fun e x => (h e x).2.1 v m, fun p => ⟨fun ⟨e, x, k⟩ => ((h e x).2.2 p).mp k, fun k => ⟨e, x, ((h e x).2.2 p).mpr k⟩⟩⟩
  case base =>
    exact fun e x => ⟨⟨[], rfl⟩, fun v m => ends_full (fun n l => (row.all v m n l.here).1) (goes_full (fun n a => (row.all v m n a).1) (start_full first v) g) x, fun p => (all e (comes x) p).trans ⟨fun h => ⟨h, fun v m n => absurd m n⟩, And.left⟩⟩
/-- **Somebody whose place is open says one thing more**, having heard everything. On a list on which they are not it does nothing. So what could come out there still can. Unless they leave, or are not the first to sign that list, nothing is fixed by it either. -/
theorem after_open (few : Few A) {s : S} (aft : ∀ n, A n → w.after s n) {t : Point S} (g : Goes w A (start w first) t) (stop : ∀ K, ¬ Next w A t K) {e e1 : Roll S} (x : Ends w t.roll (Live w A t) e) (off : ¬ e.has (w.by_ s))
    (x1 : Ends w t.roll (Live w A t) e1) (on : e1.has (w.by_ s)) (only : ∀ l, w.does s = .these l → ∀ u, A u → w.does u = .these l → w.by_ u = w.by_ s) :
    (w.does s ≠ .out (w.by_ s) → (∀ K, ¬ Next w (Both A (· = s)) t K) ∧ Ends w t.roll (Live w (Both A (· = s)) t) e) ∧
      ∃ t' e', Goes w (Both A (· = s)) (start w first) t' ∧ (∀ K, ¬ Next w (Both A (· = s)) t' K) ∧ Ends w t'.roll (Live w (Both A (· = s)) t') e' ∧ e'.has = e.has := by
  classical
  have fo : Follows w A (· = s) := fun n m a k => by rw [k]; exact aft n a
  have full : ∀ {e}, Ends w t.roll (Live w A t) e → Full w e s := fun x => ends_full (fun n l => (aft n l.here).1) (goes_full (fun n a => (aft n a).1) (start_full first s) g) x
  have g' := goes_more fo g
  have ns : ¬ A s := fun a => (aft s a).2 (w.self s)
  -- What is read together, with this one or without.
  have more : ∀ {K : S → Prop}, (∀ n, K n → Live w (Both A (· = s)) t n) → (∀ n, Live w A t n → K n) → (∀ n, K n ↔ Live w A t n ∨ (n = s ∧ K s)) := fun {K} sub sup n =>
    ⟨fun k => (sub n k).here.elim (fun a => .inl (live_back fo.no (sub n k) a)) fun e => .inr ⟨e, e ▸ k⟩, fun k => k.elim (sup n) fun k => k.1 ▸ k.2⟩
  have reads : ∀ {K : S → Prop} {o : List S}, (∀ n, K n → Live w (Both A (· = s)) t n) → (∀ n, Live w A t n → K n) → Reads w (Live w A t) o →
      (if K s then Ends w t.roll K ((o.foldl (Roll.then_ w (Live w A t) t.roll.has) t.roll).then_ w K t.roll.has s) else Ends w t.roll K (o.foldl (Roll.then_ w (Live w A t) t.roll.has) t.roll)) := by
    intro K o sub sup ho
    have all := more sub sup
    have same := read_same all (asked := t.roll.has) (o := o) (fun n mn v k => by rw [k.1]; exact (aft n ((ho.all n).mp mn).here).2) t.roll
    split
    · rename_i ks
      refine ⟨o ++ [s], join_order all (fun n l k => ns (k.1 ▸ l.here)) (fun r v l k => by rw [k.1]; exact aft r l.here) ho ⟨by simp, fun n => by simp [ks], by simp⟩, ?_⟩
      rw [List.foldl_append, same]; rfl
    · rename_i ks
      exact ⟨o, ⟨ho.once, fun n => (ho.all n).trans ((all n).trans ⟨fun k => k.resolve_right fun k => ks k.2, .inl⟩).symm, ho.fits⟩, same.symm⟩
  -- One alone signs no list that works.
  have single : ∀ {K : S → Prop} {asked r l}, (∀ n, K n → Live w (Both A (· = s)) t n) → w.does s = .these l → ¬ Works w K asked r s := fun {K asked r l} sub d wo => by
    unfold Works at wo; rw [d] at wo
    obtain ⟨_, ⟨all, yes, _, _, ny, my, _, two⟩, _⟩ := wo
    have one : ∀ p ∈ yes, p = w.by_ s := fun p m => by
      obtain ⟨u, ku, b, du, _⟩ := (my p m).2
      exact b.symm.trans ((sub u ku).here.elim (fun a => only l d u a du) fun e => congrArg _ e)
    match yes, ny, two, one with
    | a :: b :: _, ny, _, one => exact (List.nodup_cons.mp ny).1 ((one a (.head _)).trans (one b (.tail _ (.head _))).symm ▸ .head _)
  have dumb : ∀ {K : S → Prop} {asked}, (∀ n, K n → Live w (Both A (· = s)) t n) → e.then_ w K asked s = e := fun {K asked} sub => by
    have no : ¬ e.may s := fun m => off ((full x).1.mp m)
    have nw : ¬ Works w K asked e s := fun wo => by
      cases d : w.does s with
      | these l => exact single sub d wo
      | nothing => unfold Works at wo; rw [d] at wo; exact wo
      | hand q => unfold Works May at wo; rw [d] at wo; exact no wo.1
      | _ => unfold Works May at wo; rw [d] at wo; exact no wo.1.1
    rw [then_not nw, says_not no]
  -- What came out before without them comes out again.
  have again : ∀ {K : S → Prop}, (∀ n, K n → Live w (Both A (· = s)) t n) → (∀ n, Live w A t n → K n) → Ends w t.roll K e := fun {K} sub sup => by
    obtain ⟨o, ho, rfl⟩ := x
    have r := reads sub sup ho
    split at r
    · rwa [dumb sub] at r
    · exact r
  -- And something in which they are there, unless they leave.
  have still : ∀ {K : S → Prop}, (∀ n, K n → Live w (Both A (· = s)) t n) → (∀ n, Live w A t n → K n) → (K s → w.does s ≠ .out (w.by_ s)) → ∃ e', Ends w t.roll K e' ∧ e'.has (w.by_ s) := fun {K} sub sup stay => by
    obtain ⟨o, ho, rfl⟩ := x1
    have r := reads sub sup ho
    split at r
    · rename_i ks
      refine ⟨_, r, ?_⟩
      generalize ho' : o.foldl (Roll.then_ w (Live w A t) t.roll.has) t.roll = r1 at on
      unfold Roll.then_; split
      · rename_i wo
        unfold Roll.with_; split
        · exact .inr on
        · rename_i q d; exact ⟨fun e => stay ks (by rw [d, e]), on⟩
        · rename_i l d; exact absurd wo (single sub d)
        · exact on
        · exact on
      · exact on
    · exact ⟨_, r, on⟩
  have next_sub : ∀ {K}, Next w (Both A (· = s)) t K → (∀ n, K n → Live w (Both A (· = s)) t n) ∧ ∀ n, Live w A t n → K n := fun k => ⟨k.live, first_all few fo stop k.toFirst⟩
  have open_ : ∀ {K}, Next w (Both A (· = s)) t K → K s ∧ w.does s = .out (w.by_ s) := fun {K} k => Classical.byContradiction fun no => by
    have ⟨sub, sup⟩ := next_sub k
    obtain ⟨e', x', h'⟩ := still sub sup fun ks d => no ⟨ks, d⟩
    exact off ((k.same e' e x' (again sub sup) _).1.mp h')
  refine ⟨fun stay => ⟨fun K k => stay (open_ k).2, again (fun _ => id) fun _ => live_more⟩, ?_⟩
  by_cases nx : ∃ K, Next w (Both A (· = s)) t K
  · obtain ⟨K, k⟩ := nx
    have ⟨sub, sup⟩ := next_sub k
    have none_ := live_gone k.toFirst fun n l => l.here.elim (fun a => sup n (live_back fo.no l a)) fun e => e ▸ (open_ k).1
    refine ⟨t.with_ w K, (t.with_ w K).roll, .on t K g' k, no_next none_, (ends_none none_).mpr rfl, funext fun p => propext ⟨fun ⟨e', x', h'⟩ => (k.same e' e x' (again sub sup) p).1.mp h', fun h => ⟨e, again sub sup, h⟩⟩⟩
  · exact ⟨t, e, g', fun K k => nx ⟨K, k⟩, again (fun _ => id) fun _ => live_more, rfl⟩
/-- **Two put each other out, apart, and each of the two words alone would have done it.** Nothing was open before, and nothing more is fixed now. And for everybody there is a case in which they are still there, if they were, with all that they did. -/
theorem goes_between {t0 : Point S} (g0 : Goes w A (start w first) t0) (none : ∀ n, ¬ Live w A t0 n) {x y : S} (ax : ∀ n, A n → w.after x n) (ay : ∀ n, A n → w.after y n) (nxy : ¬ w.knows x y) (nyx : ¬ w.knows y x)
    (dx : w.does x = .out (w.by_ y)) (dy : w.does y = .out (w.by_ x)) (wx : Works w (· = x) t0.roll.has t0.roll x) (wy : Works w (· = y) t0.roll.has t0.roll y) (ne : w.by_ x ≠ w.by_ y) :
    (∀ K, ¬ Next w (Both A fun n => n = x ∨ n = y) t0 K) ∧ ∀ u, ∃ e, Ends w t0.roll (Live w (Both A fun n => n = x ∨ n = y) t0) e ∧ (t0.roll.has u → e.has u) ∧ ∀ m, (e.kept m → t0.roll.kept m) ∧ (w.by_ m = u → t0.roll.kept m → e.kept m) := by
  have h : Rest w A first t0.roll := ⟨t0, g0, none, rfl⟩
  have mx : t0.roll.may x := by unfold Works May at wx; rw [dx] at wx; exact wx.1.1
  have my : t0.roll.may y := by unfold Works May at wy; rw [dy] at wy; exact wy.1.1
  have nox : ¬ t0.roll.owner (w.by_ x) := fun o => by unfold Works May at wy; rw [dy] at wy; exact ne (wy.1.2.2.2 o).symm
  have noy : ¬ t0.roll.owner (w.by_ y) := fun o => by unfold Works May at wx; rw [dx] at wx; exact ne (wx.1.2.2.2 o)
  let F := fun n => n = x ∨ n = y
  have fo : Follows w A F := fun n m a f => f.elim (fun e => e ▸ ax n a) fun e => e ▸ ay n a
  have na : ∀ n, F n → ¬ A n := fun n f a => (fo n n a f).2 (w.self n)
  have nn : x ≠ y := fun e => nxy (e ▸ w.self y)
  have live : ∀ n, Live w (Both A F) t0 n ↔ F n := fun n => ⟨fun l => l.here.resolve_left fun a => none n (live_back fo.no l a), fun f =>
    .on n (.inr f) (fun d => na n f (goes_done g0 n d)) (f.elim (fun e => by rw [e, dx]; nofun) fun e => by rw [e, dy]; nofun) (f.elim (fun e => e ▸ mx) fun e => e ▸ my)⟩
  -- The first of the two works, and the second then has no say.
  have read : ∀ {G : S → Prop} {x y : S}, w.does x = .out (w.by_ y) → w.does y = .out (w.by_ x) → Works w (· = x) t0.roll.has t0.roll x → w.by_ x ≠ w.by_ y → let e := [x, y].foldl (Roll.then_ w G t0.roll.has) t0.roll
      (∀ p, e.has p ↔ p ≠ w.by_ y ∧ t0.roll.has p) ∧ ∀ m, (e.kept m → t0.roll.kept m) ∧ (w.by_ m ≠ w.by_ y → t0.roll.kept m → e.kept m) := by
    intro G x y dx dy wx ne e
    have wx : Works w G t0.roll.has t0.roll x := ((then_out dx).2.2 (· = x)).1.mp wx
    have e1 : t0.roll.then_ w G t0.roll.has x = (t0.roll.says w x).with_ w G t0.roll.has x := then_works wx
    have ny : ¬ (t0.roll.then_ w G t0.roll.has x).may y := by rw [e1]; unfold Roll.with_; rw [dx]; exact fun k => k.1 rfl
    have ey : e = t0.roll.then_ w G t0.roll.has x := by
      show Roll.then_ w G t0.roll.has (Roll.then_ w G t0.roll.has t0.roll x) y = _
      rw [then_not (fun k => ny (by unfold Works May at k; rw [dy] at k; exact k.1.1)), says_not ny]
    rw [ey, e1]; unfold Roll.with_; rw [dx]
    exact ⟨fun p => .rfl, fun m => ⟨fun k => k.1.1, fun n k => ⟨⟨k, fun d => n (Does.out.inj (dx.symm.trans d.2.1)).symm⟩, fun e => absurd e n⟩⟩⟩
  have open_ : ∀ {c c' : S}, F c → F c' → ¬ w.knows c c' → ¬ w.knows c' c → ¬ t0.roll.owner (w.by_ c) → ¬ Before w (Both A F) (Live w (Both A F) t0) t0.roll c c' := by
    rintro c c' fc fc' n1 n2 no (b | b | ⟨_, _, s⟩)
    · exact n2 b.1
    · exact n2 (b.1.two fo.no (fun _ l => l.here) (fun n f => by rcases f with rfl | rfl <;> rcases fc with rfl | rfl <;> rcases fc' with rfl | rfl <;> first | exact .inl rfl | exact .inr rfl | exact absurd (w.self _) n1) fc rfl rfl)
    · have went : ∀ p, Went w (Both A F) p c c' → p = w.by_ c := by
        rintro p ⟨m, a | fm, b, k, nk⟩
        · exact absurd k (fo m c a fc).2
        · have : m = c := by
            rcases fm with rfl | rfl <;> rcases fc with rfl | rfl
            · rfl
            · exact absurd k nxy
            · exact absurd k nyx
            · rfl
          exact b ▸ this ▸ rfl
      rcases s with ⟨⟨o, ho⟩, s⟩ | ⟨_, ⟨_, yes, _, _, nd, m, _, two⟩, _⟩
      · exact no (went o (s o ho).1 ▸ ho)
      · match yes, nd, m, two with
        | a :: b :: _, nd, m, _ => exact (List.nodup_cons.mp nd).1 (by rw [went a (m a (.head _)).2, ← went b (m b (.tail _ (.head _))).2]; exact .head _)
  have ends : ∀ {K : S → Prop}, (∀ n, K n ↔ F n) → Ends w t0.roll K ([x, y].foldl (Roll.then_ w K t0.roll.has) t0.roll) ∧ Ends w t0.roll K ([y, x].foldl (Roll.then_ w K t0.roll.has) t0.roll) := fun k =>
    ⟨⟨_, (two_orders nn nxy nyx k _).mpr (.inl rfl), rfl⟩, ⟨_, (two_orders nn nxy nyx k _).mpr (.inr rfl), rfl⟩⟩
  refine ⟨fun K k => ?_, fun u => ?_⟩
  · obtain ⟨n, kn⟩ := k.some
    have kx : K x := Classical.byContradiction fun no => by
      have ky : K y := ((live n).mp (k.live n kn)).elim (fun e => absurd (e ▸ kn) no) fun e => e ▸ kn
      exact open_ (.inr rfl) (.inl rfl) nyx nxy noy (k.before y x ky ((live x).mpr (.inl rfl)) no)
    have ky : K y := Classical.byContradiction fun no => open_ (.inl rfl) (.inr rfl) nxy nyx nox (k.before x y kx ((live y).mpr (.inr rfl)) no)
    have ⟨xe, xe'⟩ := ends (K := K) fun n => ⟨fun h => (live n).mp (k.live n h), fun f => f.elim (fun e => e ▸ kx) fun e => e ▸ ky⟩
    exact (((read dx dy wx ne).1 _).mp ((k.same _ _ xe xe' (w.by_ y)).1.mpr (((read dy dx wy ne.symm).1 _).mpr ⟨ne.symm, h.tidy y my⟩))).1 rfl
  · have ⟨xe, xe'⟩ := ends live
    by_cases e : u = w.by_ y
    · have r := read (G := Live w (Both A F) t0) dy dx wy ne.symm
      exact ⟨_, xe', fun k => (r.1 u).mpr ⟨fun e' => ne (e'.symm.trans e), k⟩, fun m => ⟨(r.2 m).1, fun b k => (r.2 m).2 (fun e' => ne (e'.symm.trans (b.trans e))) k⟩⟩
    · have r := read (G := Live w (Both A F) t0) dx dy wx ne
      exact ⟨_, xe, fun k => (r.1 u).mpr ⟨e, k⟩, fun m => ⟨(r.2 m).1, fun b k => (r.2 m).2 (fun e' => e (b.symm.trans e')) k⟩⟩
end Ecrdt.Equal
namespace Ecrdt.One.Equals
open Ecrdt.Equal (Signed Roll Point Goes Next Ends Live Comes Works start Both Few Row Full)
open Choice
section
variable {c : Choice} {h : List Fact} {p : Part}

/-! ## What was written as it should be, read as the rule reads it -/

/-- What stays is not listed in these. -/
def Bare (ts : List Draft) : Prop := ∀ t ∈ ts, ∃ q, t.says = .give q .manage [] [] ∨ t.says = .stop q .manage []
theorem bare_staff {ts : List Draft} (b : Bare ts) : ∀ t ∈ ts, t.says.staff := fun t m => let ⟨q, e⟩ := b t m; ⟨q, e.imp id fun e => ⟨[], e⟩⟩
/-- What is known of records that were written one after the other. -/
structure Wrote (c : Choice) (h : List Fact) (p : Part) (ts : List Draft) (vs : List Record) : Prop where
  are : ∀ v ∈ vs, v.doc = home ∧ v.part = c.list p ∧ ∃ t ∈ ts, v.who = t.by_ ∧ v.body = .says t.says
  every : ∀ t ∈ ts, ∃ v ∈ vs, v.who = t.by_ ∧ v.body = .says t.says
  hears : ∀ v ∈ vs, ∀ t, At h (c.list p) t → t.isWord → t.name ∈ v.heard
  new : ∀ v ∈ vs, ∀ r, Head h r → r.name ≠ v.name ∧ v.name ∉ r.told
  itself : ∀ v ∈ vs, v.name ∉ v.told
  row : vs.Pairwise fun b a => a.name ∈ b.heard ∧ b.name ∉ a.told ∧ a.name ≠ b.name
  same : vs.map (·.body) = ts.map fun t => .says t.says
theorem wrote {ts : List Draft} {vs : List Record} (w : (equal c).Written p h ts vs) : Wrote c h p ts vs := by
  induction w with
  | none => exact ⟨fun _ m => (nomatch m), fun _ m => (nomatch m), fun _ m => (nomatch m), fun _ m => (nomatch m), fun _ m => (nomatch m), .nil, rfl⟩
  | more t s ts vs _ who at_ b pr ih =>
    have at_ : s.part = c.list p := at_.trans (saidIn_manage c p)
    have there : ∀ v ∈ vs, Here (vs.map .record ++ h) v := fun v m => ⟨List.mem_append_left _ (List.mem_map.mpr ⟨v, m, rfl⟩), (ih.are v m).1⟩
    refine ⟨fun v m => ?_, fun u m => ?_, fun v m r a wo => ?_, fun v m r a => ?_, fun v m => ?_, List.pairwise_cons.mpr ⟨fun v m => ⟨?_, (pr.new v ⟨.inl (there v m).1, (there v m).2⟩).2, (pr.new v ⟨.inl (there v m).1, (there v m).2⟩).1⟩, ih.row⟩, by rw [List.map_cons, List.map_cons, b, ih.same]⟩
    · rcases List.mem_cons.mp m with rfl | m
      · exact ⟨pr.here, at_, t, .head _, who, b⟩
      · have ⟨x, y, u, mu, z⟩ := ih.are v m; exact ⟨x, y, u, .tail _ mu, z⟩
    · rcases List.mem_cons.mp m with rfl | m
      · exact ⟨s, .head _, who, b⟩
      · have ⟨v, mv, z⟩ := ih.every u m; exact ⟨v, .tail _ mv, z⟩
    · rcases List.mem_cons.mp m with rfl | m
      · exact pr.hears r ⟨List.mem_append_right _ a.1.1, a.1.2⟩ wo (.inl (a.2.trans at_.symm))
      · exact ih.hears v m r a wo
    · rcases List.mem_cons.mp m with rfl | m
      · exact pr.new r ⟨a.1.imp (List.mem_append_right _) fun ⟨x, l, i⟩ => ⟨x, l, List.mem_append_right _ i⟩, a.2⟩
      · exact ih.new v m r a
    · rcases List.mem_cons.mp m with rfl | m
      · exact pr.itself
      · exact ih.itself v m
    · have ⟨_, e, u, _, _, b'⟩ := ih.are v m
      exact pr.hears v (there v m) ⟨_, b'⟩ (.inl (e.trans at_.symm))
section
variable {ts : List Draft} {vs : List Record} (W : Wrote c h p ts vs) (ba : Bare ts)
include W
theorem Wrote.timely (ti : Timely h) : Timely (vs.map .record ++ h) := by
  induction vs generalizing ts with
  | nil => exact ti
  | cons s vs ih =>
    have ⟨r1, r2⟩ := List.pairwise_cons.mp W.row
    have ih : Timely (vs.map .record ++ h) := by
      -- Fewer were written, by fewer drafts. Only what is about these records is needed.
      have go : ∀ us : List Record, (∀ v ∈ us, ∀ r, Head h r → r.name ≠ v.name ∧ v.name ∉ r.told) → (∀ v ∈ us, v.name ∉ v.told) → us.Pairwise (fun b a => a.name ∈ b.heard ∧ b.name ∉ a.told ∧ a.name ≠ b.name) → Timely (us.map .record ++ h) := by
        intro us; induction us with
        | nil => exact fun _ _ _ => ti
        | cons u us iu =>
          intro n i r
          have ⟨r1, r2⟩ := List.pairwise_cons.mp r
          refine timely_more (iu (fun v m => n v (.tail _ m)) (fun v m => i v (.tail _ m)) r2) (fun x a => ?_) (i u (.head _))
          rcases List.mem_append.mp a.1 with m | m
          · obtain ⟨_, m, e⟩ := List.mem_map.mp m; cases e; exact ⟨(r1 x m).2.2, (r1 x m).2.1⟩
          · exact n u (.head _) x ⟨.inl m, a.2⟩
      exact go vs (fun v m => W.new v (.tail _ m)) (fun v m => W.itself v (.tail _ m)) r2
    refine timely_more ih (fun x a => ?_) (W.itself s (.head _))
    rcases List.mem_append.mp a.1 with m | m
    · obtain ⟨_, m, e⟩ := List.mem_map.mp m; cases e; exact ⟨(r1 x m).2.2, (r1 x m).2.1⟩
    · exact W.new s (.head _) x ⟨.inl m, a.2⟩
include ba
theorem Wrote.says : ∀ v ∈ vs, v.stays = [] ∧ v.managers ≠ .nothing := fun v m => by
  have ⟨_, _, t, mt, _, b⟩ := W.are v m
  obtain ⟨q, e | e⟩ := ba t mt <;> (rw [e] at b; unfold Record.stays Record.managers; rw [b]; exact ⟨rfl, nofun⟩)
theorem Wrote.fresh : New c h p vs.reverse where
  hears v m := W.hears v (List.mem_reverse.mp m)
  new v m r a := W.new v (List.mem_reverse.mp m) r ⟨.inl a.1, a.2⟩
  apart v m u _ k := by rw [(W.says ba v (List.mem_reverse.mp m)).1] at k; cases k
/-- One after the other, the oldest first. -/
theorem Wrote.in_row : Row (plus c h p vs.reverse) (At h (c.list p)) vs.reverse :=
  ⟨(W.fresh ba).after, by
    refine List.pairwise_reverse.mpr (W.row.imp_of_mem fun {b a} mb ma l => ⟨.inl (.inr (.inl l.1)), fun k => ?_⟩)
    exact k.elim (fun k => k.elim (fun e => l.2.2 (congrArg _ e)) fun k => l.2.1 (heeds_told k)) fun k => (W.says ba b mb).2 k.1⟩
theorem Wrote.comes {e : Roll Record} : Comes (plus c h p vs.reverse) (Both (At h (c.list p)) (· ∈ vs.reverse)) (start (plus c h p vs.reverse) (· ∈ c.first)) e ↔ ∃ t, c.Last (vs.map .record ++ h) p t ∧ c.End (vs.map .record ++ h) p t e := by
  have ⟨more, list⟩ := at_all (h := h) (p := p) (c := c) (vs := vs) fun v m => ⟨(W.are v m).1, (W.are v m).2.1⟩
  exact (W.fresh ba).comes (us := vs.reverse) (fun _ => id) (fun r => (more r).trans (or_congr .rfl (and_congr List.mem_reverse.symm .rfl))) (list.trans (congrArg _ (funext fun n => propext List.mem_reverse.symm)))
end
/-- Whoever is there now may be there. -/
theorem now_maybe (ti : Timely h) {v : Who} (n : nowHas c h v p .manage) : c.Maybe h p (·.has v) :=
  n.elim yes_maybe fun n => n.2.elim id fun z => let ⟨t, e, l, x⟩ := exists_end c ti p; absurd ⟨t, l, e, x, trivial⟩ z.1
/-- One list, and nothing is open. -/
theorem just_these {k : List Fact} (ti : Timely k) {X : List Who} (all : ∀ t e, c.Last k p t → c.End k p t e → ∀ v, e.has v ↔ v ∈ X) : (equal c).Reached k p (.these X) := fun v => by
  by_cases m : v ∈ X
  · have ⟨a, b⟩ := certain_now (c := c) (p := p) ti (v := v) fun t e l x => (all t e l x v).mpr m; exact ⟨b, fun _ => m, fun _ => a⟩
  · have no : ¬ c.Maybe k p (·.has v) := fun ⟨t, l, e, x, i⟩ => m ((all t e l x v).mp i)
    exact ⟨fun o => no o.2.1, fun n => absurd (now_maybe ti n) no, fun i => absurd i m⟩
/-- Everybody who may be on the list. -/
theorem all_who_may (c : Choice) (h : List Fact) (p : Part) : ∃ C : List Who, C.Nodup ∧ ∀ q, q ∈ C ↔ c.Maybe h p (·.has q) := by
  classical
  obtain ⟨C, inC, nd, _⟩ := Ecrdt.Equal.exists_order (fun _ => 0) ((c.first ++ h.flatMap fun | .record r => (match r.body with | .says (.give q .manage _ l) => q :: l | _ => []) | _ => []).filter fun q => decide (c.Maybe h p (·.has q)))
  refine ⟨C, nd, fun q => ?_⟩
  rw [inC, List.mem_filter, decide_eq_true_eq]
  refine ⟨And.right, fun m => ⟨?_, m⟩⟩
  obtain ⟨t, l, e, x, hq⟩ := m
  refine List.mem_append.mpr (((listed_source l x).1 q hq).imp id fun ⟨s, a, i⟩ => ?_)
  obtain ⟨u, t', l', b, o⟩ := lets_word i
  refine List.mem_flatMap.mpr ⟨.record s, a.1.1, ?_⟩
  simp only [b]; exact o.elim (fun e => e ▸ .head _) (.tail _)
theorem maybe_there (ti : Timely h) {v : Who} : c.Maybe h p (·.has v) ↔ nowHas c h v p .manage ∨ open_ c h v p .manage :=
  ⟨fun m => Classical.byContradiction fun no => off ti (fun n => no (.inl n)) (fun o => no (.inr o)) m, fun o => o.elim (now_maybe ti) (·.2.1)⟩

/-! ## The laws -/

theorem equal_placed {w : Who} {x : Right} (o : open_ c h w p x) : (equal c).Had h w x := by
  obtain ⟨_, ⟨t, l, e, y, i⟩, _⟩ := o
  have ⟨a, b⟩ := listed_had l y
  have main : e.has w ∨ (∃ g t, Choice.Gives (At h p) e w x g t) → (equal c).Had h w x := fun i => i.elim (fun i => .manages _ _ (a w i)) fun ⟨g, t, ag, kg, l, bg⟩ => .by_manager ag.1 bg ⟨_, bg, .inl rfl, .inl rfl⟩ rfl (b g kg)
  cases x <;> first | exact a w i | exact main (i.imp id fun ⟨g, t, k, _⟩ => ⟨g, t, k⟩)
/-- **Whoever is certain ends it, as they like**, if they are as many as it takes. -/
theorem equal_decides {me : Who} {D X : List Who} (ti : Timely h) (nm : nowHas c h me p .manage) (no : ¬ open_ c h me p .manage) (oth : (equal c).Others h p me D) (en : (equal c).Enough h p me D) (bt : (equal c).Between h p X) :
    ∃ ts : List Draft, (∀ t ∈ ts, t.by_ ∈ me :: D ∧ t.says.staff) ∧ ∀ vs, (equal c).Written p h ts vs → (equal c).Reached (vs.map .record ++ h) p (.these X) := by
  classical
  have sure : ∀ d ∈ me :: D, nowHas c h d p .manage ∧ ¬ open_ c h d p .manage := fun d m => (List.mem_cons.mp m).elim (fun e => e ▸ ⟨nm, no⟩) (oth.2 d)
  rcases en with en | all
  · obtain ⟨C, _, inC⟩ := all_who_may c h p
    let say : Who → Word := fun q => if q ∈ X then .give q .manage [] [] else .stop q .manage []
    let ts : List Draft := C.flatMap fun q => (me :: D).map fun d => ⟨d, say q⟩
    have inT : ∀ t, t ∈ ts ↔ ∃ q ∈ C, ∃ d ∈ me :: D, t = ⟨d, say q⟩ := fun t => by
      simp only [ts, List.mem_flatMap, List.mem_map]; exact exists_congr fun q => and_congr_right fun _ => exists_congr fun d => and_congr_right fun _ => eq_comm
    have ba : Bare ts := fun t m => by
      obtain ⟨q, _, d, _, rfl⟩ := (inT t).mp m
      by_cases i : q ∈ X
      · exact ⟨q, .inl (ite_eq_left i)⟩
      · exact ⟨q, .inr (ite_eq_right i)⟩
    refine ⟨ts, fun t m => ⟨?_, bare_staff ba t m⟩, fun vs w => ?_⟩
    · obtain ⟨q, _, d, md, rfl⟩ := (inT t).mp m; exact md
    have W := wrote w
    have does : ∀ v ∈ vs, ∃ q ∈ C, v.who ∈ me :: D ∧ ((q ∈ X ∧ v.managers = .in_ q) ∨ q ∉ X ∧ v.managers = .out q) := fun v m => by
      have ⟨_, _, t, mt, by_, b⟩ := W.are v m
      obtain ⟨q, mq, d, md, rfl⟩ := (inT t).mp mt
      refine ⟨q, mq, by rw [by_]; exact md, ?_⟩
      by_cases i : q ∈ X
      · rw [show (Draft.mk d (say q)).says = _ from ite_eq_left i] at b; exact .inl ⟨i, by unfold Record.managers; rw [b]; rfl⟩
      · rw [show (Draft.mk d (say q)).says = _ from ite_eq_right i] at b; exact .inr ⟨i, by unfold Record.managers; rw [b]⟩
    have said : ∀ q ∈ C, ∀ d ∈ me :: D, ∃ v ∈ vs.reverse, v.who = d ∧ (q ∈ X → v.managers = .in_ q) ∧ (q ∉ X → v.managers = .out q) := fun q mq d md => by
      obtain ⟨v, mv, by_, b⟩ := W.every _ ((inT _).mpr ⟨q, mq, d, md, rfl⟩)
      refine ⟨v, List.mem_reverse.mpr mv, by_, fun i => ?_, fun i => ?_⟩
      · rw [show (Draft.mk d (say q)).says = _ from ite_eq_left i] at b; unfold Record.managers; rw [b]; rfl
      · rw [show (Draft.mk d (say q)).says = _ from ite_eq_right i] at b; unfold Record.managers; rw [b]
    have inX : ∀ q ∈ X, q ∈ C := fun q m => (inC q).mpr ((maybe_there ti).mpr (bt.2.1 q m))
    have end_ : ∀ {e}, Comes (plus c h p vs.reverse) (At h (c.list p)) (start (plus c h p vs.reverse) (· ∈ c.first)) e → ∃ t, c.Last h p t ∧ c.End h p t e := plus_comes.mp
    have res := Ecrdt.Equal.settle (w := plus c h p vs.reverse) (first := (· ∈ c.first)) (X := X) (C := C) (few_at h (c.list p)) ((W.fresh ba).ground ti)
      (fun Y ⟨e, x, y⟩ q hq => have ⟨t, l, z⟩ := end_ x; (inC q).mpr ⟨t, l, e, z, (y q).mpr hq⟩) (W.in_row ba)
      (fun v m => have ⟨q, mq, _, d⟩ := does v (List.mem_reverse.mp m); d.elim (fun ⟨i, d⟩ => .inl ⟨q, i, d⟩) fun ⟨i, d⟩ => .inr ⟨q, ⟨mq, i⟩, d⟩)
      (D := me :: D) oth.1 (by simp) (.inl en) (fun d m Y ⟨e, x, y⟩ => have ⟨t, l, z⟩ := end_ x; (y d).mp (certain ti (sure d m).1 (sure d m).2 l z)) (fun d m => bt.1 d (sure d m).1 (sure d m).2)
      (fun e x q o => have ⟨t, l, z⟩ := end_ x; bt.2.2 q (Classical.byContradiction fun n => not_owner n l z o)) (fun v m => have ⟨_, _, a, _⟩ := does v (List.mem_reverse.mp m); a)
      (fun q m d md => have ⟨v, mv, b, i, _⟩ := said q (inX q m) d md; ⟨v, mv, b, i m⟩) (fun q m nm d md => have ⟨v, mv, b, _, i⟩ := said q m d md; ⟨v, mv, b, i nm⟩)
    exact just_these (W.timely ti) fun t e l x => (res e.has).mp ⟨e, (W.comes ba).mpr ⟨t, l, x⟩, fun _ => .rfl⟩
  · -- All who are there are certain, and so nothing is open.
    refine ⟨[], fun _ m => (nomatch m), fun vs w => ?_⟩
    cases w
    exact fun v => ⟨fun o => (sure v (all v (.inr o))).2 o, fun n => bt.1 v n (sure v (all v (.inl n))).2, fun m => (sure v (all v (bt.2.1 v m))).1⟩
theorem written_two {ts1 : List Draft} : ∀ {ts2 : List Draft} {vs : List Record}, (equal c).Written p h (ts2 ++ ts1) vs → ∃ vs1 vs2, vs = vs2 ++ vs1 ∧ (equal c).Written p h ts1 vs1 ∧ (equal c).Written p (vs1.map .record ++ h) ts2 vs2
  | [], vs, w => ⟨vs, [], rfl, w, .none⟩
  | t :: ts2, _, .more _ s _ vs before by_ at_ b pr => by
    obtain ⟨vs1, vs2, rfl, a, z⟩ := written_two before
    exact ⟨vs1, s :: vs2, rfl, a, .more t s ts2 vs2 z by_ at_ b (by rw [← List.append_assoc, ← List.map_append]; exact pr)⟩
/-- **All who may be there can end it together**, whatever has happened and however many it takes: they say of each other that they stay. Then nothing is open, and whoever is not to stay leaves. -/
theorem equal_together {X : List Who} (ti : Timely h) (ne : X ≠ []) (bt : (equal c).Between h p X) :
    ∃ ts : List Draft, (∀ t ∈ ts, (nowHas c h t.by_ p .manage ∨ open_ c h t.by_ p .manage) ∧ t.says.staff) ∧ ∀ vs, (equal c).Written p h ts vs → (equal c).Reached (vs.map .record ++ h) p (.these X) := by
  classical
  obtain ⟨C, nd, inC⟩ := all_who_may c h p
  obtain ⟨f, up, one⟩ := numbered nd
  let pairs := C.flatMap fun q => C.map fun d => (d, q)
  have inP : ∀ x, x ∈ pairs ↔ x.1 ∈ C ∧ x.2 ∈ C := fun x => by
    simp only [pairs, List.mem_flatMap, List.mem_map]
    exact ⟨fun ⟨q, mq, d, md, e⟩ => e ▸ ⟨md, mq⟩, fun ⟨a, b⟩ => ⟨x.2, b, x.1, a, rfl⟩⟩
  have pw : pairs.Pairwise fun x y => f x.2 ≤ f y.2 := by
    refine List.pairwise_flatMap.mpr ⟨fun q _ => List.pairwise_map.mpr (nd.imp fun _ => Nat.le_refl _), up.imp fun {a b} lt x mx y my => ?_⟩
    obtain ⟨_, _, rfl⟩ := List.mem_map.mp mx; obtain ⟨_, _, rfl⟩ := List.mem_map.mp my; exact Nat.le_of_lt lt
  let ts1 : List Draft := (pairs.map fun x => ⟨x.1, .give x.2 .manage [] []⟩).reverse
  let ts2 : List Draft := (C.filter (· ∉ X)).map fun q => ⟨q, .stop q .manage []⟩
  have in1 : ∀ t, t ∈ ts1 ↔ ∃ d ∈ C, ∃ q ∈ C, t = ⟨d, .give q .manage [] []⟩ := fun t => by
    simp only [ts1, List.mem_reverse, List.mem_map]
    exact ⟨fun ⟨x, m, e⟩ => ⟨x.1, ((inP x).mp m).1, x.2, ((inP x).mp m).2, e.symm⟩, fun ⟨d, md, q, mq, e⟩ => ⟨(d, q), (inP _).mpr ⟨md, mq⟩, e.symm⟩⟩
  have in2 : ∀ t, t ∈ ts2 ↔ ∃ q ∈ C, q ∉ X ∧ t = ⟨q, .stop q .manage []⟩ := fun t => by
    simp only [ts2, List.mem_map, List.mem_filter, decide_eq_true_eq]
    exact ⟨fun ⟨q, m, e⟩ => ⟨q, m.1, m.2, e.symm⟩, fun ⟨q, m, n, e⟩ => ⟨q, ⟨m, n⟩, e.symm⟩⟩
  have ba1 : Bare ts1 := fun t m => let ⟨_, _, q, _, e⟩ := (in1 t).mp m; ⟨q, .inl (by rw [e])⟩
  have ba2 : Bare ts2 := fun t m => let ⟨q, _, _, e⟩ := (in2 t).mp m; ⟨q, .inr (by rw [e])⟩
  have there : ∀ q ∈ C, nowHas c h q p .manage ∨ open_ c h q p .manage := fun q m => (maybe_there ti).mp ((inC q).mp m)
  refine ⟨ts2 ++ ts1, fun t m => ?_, fun vs wr => ?_⟩
  · rcases List.mem_append.mp m with m | m
    · obtain ⟨q, mq, _, rfl⟩ := (in2 t).mp m; exact ⟨there q mq, bare_staff ba2 _ m⟩
    · obtain ⟨d, md, _, _, rfl⟩ := (in1 t).mp m; exact ⟨there d md, bare_staff ba1 _ m⟩
  obtain ⟨vs1, vs2, rfl, w1, w2⟩ := written_two wr
  have W1 := wrote w1; have W2 := wrote w2
  have t1 := W1.timely ti
  have some_ : ∃ q, q ∈ c.first := by cases i : c.first with | nil => exact absurd i c.some | cons a l => exact ⟨a, .head _⟩
  -- First they all stay.
  have first_ : ∀ t e, c.Last (vs1.map .record ++ h) p t → c.End (vs1.map .record ++ h) p t e → ∀ q, e.has q ↔ q ∈ C := by
    have does : ∀ v ∈ vs1, ∃ q ∈ C, v.managers = .in_ q := fun v m => by
      have ⟨_, _, t, mt, _, b⟩ := W1.are v m
      obtain ⟨_, _, q, mq, rfl⟩ := (in1 t).mp mt; exact ⟨q, mq, by unfold Record.managers; rw [b]; rfl⟩
    have order : vs1.reverse.Pairwise fun a b => ∃ x y, a.managers = .in_ x ∧ b.managers = .in_ y ∧ f x ≤ f y := by
      have e : vs1.reverse.map (·.body) = pairs.map fun x => .says (.give x.2 .manage [] []) := by
        rw [List.map_reverse, W1.same]; simp only [ts1, List.map_reverse, List.reverse_reverse, List.map_map]; rfl
      have q : (vs1.reverse.map (·.body)).Pairwise fun a b => ∃ x y, a = .says (.give x .manage [] []) ∧ b = .says (.give y .manage [] []) ∧ f x ≤ f y := by
        rw [e]; exact List.pairwise_map.mpr (pw.imp fun {x y} l => ⟨x.2, y.2, rfl, rfl, l⟩)
      exact (List.pairwise_map.mp q).imp fun ⟨x, y, a, b, l⟩ => ⟨x, y, by unfold Record.managers; rw [a]; rfl, by unfold Record.managers; rw [b]; rfl, l⟩
    have shows_ := Ecrdt.Equal.everybody (w := plus c h p vs1.reverse) (first := (· ∈ c.first)) (few_at h (c.list p)) ((W1.fresh ba1).ground ti) some_ (C := C)
      (fun Y ⟨e, x, y⟩ q hq => have ⟨t, l, z⟩ := plus_comes.mp x; (inC q).mpr ⟨t, l, e, z, (y q).mpr hq⟩) (us := vs1.reverse) (fun v m => does v (List.mem_reverse.mp m))
      (fun d md q mq => by
        obtain ⟨v, mv, b, e⟩ := W1.every _ ((in1 _).mpr ⟨d, md, q, mq, rfl⟩)
        exact ⟨v, List.mem_reverse.mpr mv, b, by show v.managers = _; unfold Record.managers; rw [e]; rfl⟩) (W1.in_row ba1) (.inr fun a v b e u mu u' mu' same => by
        rw [e] at order
        have ⟨_, s2, s3⟩ := List.pairwise_append.mp order
        obtain ⟨x, y, ex, ey, le⟩ := s3 u mu v (.head _)
        obtain ⟨x', y', ex', ey', le'⟩ := (List.pairwise_cons.mp s2).1 u' mu'
        have same : u.managers = u'.managers := same
        have m : ∀ z, z ∈ a ∨ z = v ∨ z ∈ b → z ∈ vs1 := fun z o => List.mem_reverse.mp (by rw [e]; simpa using o)
        obtain ⟨q, mq, eq⟩ := does v (m v (.inr (.inl rfl))); obtain ⟨q', mq', eq'⟩ := does u (m u (.inl mu))
        have a1 := Ecrdt.Equal.Does.in_.inj (eq.symm.trans ey); have a2 := Ecrdt.Equal.Does.in_.inj (eq.symm.trans ex')
        have a3 := Ecrdt.Equal.Does.in_.inj (eq'.symm.trans ex); have a4 := Ecrdt.Equal.Does.in_.inj (eq'.symm.trans (same.trans ey'))
        show v.managers = u.managers
        rw [eq, eq', one q mq q' mq' (Nat.le_antisymm (by rw [a2, a4]; exact le') (by rw [a1, a3]; exact le))])
    exact fun t e l x => (shows_ e.has).mp ⟨e, (W1.comes ba1).mpr ⟨t, l, x⟩, fun _ => .rfl⟩
  -- Then some leave.
  have leaves : ∀ v ∈ vs2, v.managers = .out v.who ∧ v.who ∈ C ∧ v.who ∉ X := fun v m => by
    have ⟨_, _, t, mt, by_, b⟩ := W2.are v m
    obtain ⟨q, mq, nq, rfl⟩ := (in2 t).mp mt
    have by_ : v.who = q := by_
    exact ⟨by unfold Record.managers; rw [b, by_], by_ ▸ mq, by_ ▸ nq⟩
  have inX : ∀ q ∈ X, q ∈ C := fun q m => (inC q).mpr ((maybe_there ti).mpr (bt.2.1 q m))
  have left_ := Ecrdt.Equal.leavers (w := plus c (vs1.map .record ++ h) p vs2.reverse) (first := (· ∈ c.first)) (C := C) (few_at _ (c.list p)) (W2.in_row ba2)
    (fun e x => have ⟨t, l, z⟩ := plus_comes.mp x; first_ t e l z) (fun v m => (leaves v (List.mem_reverse.mp m)).1) (by
      cases i : X with
      | nil => exact absurd i ne
      | cons a l => exact ⟨a, inX a (i ▸ .head _), fun v m e => (leaves v (List.mem_reverse.mp m)).2.2 ((show v.who = a from e) ▸ i ▸ .head _)⟩)
  rw [List.map_append, List.append_assoc]
  refine just_these (W2.timely t1) fun t e l x q => (left_ e ((W2.comes ba2).mpr ⟨t, l, x⟩) q).trans ⟨fun ⟨a, b⟩ => Classical.byContradiction fun n => ?_, fun m => ⟨inX q m, fun v mv e => (leaves v (List.mem_reverse.mp mv)).2.2 ((show v.who = q from e) ▸ m)⟩⟩
  obtain ⟨v, mv, by_, _⟩ := W2.every _ ((in2 _).mpr ⟨q, a, n, rfl⟩)
  exact b v (List.mem_reverse.mpr mv) by_
/-- Whatever is so in every case is so now, and whatever is so now may be so. -/
theorem now_all (ti : Timely h) {v : Who} {x : Right} (nx : x ≠ .settle) (all : ∀ t e, c.Last h p t → c.End h p t e → has (At h p) v x e) : nowHas c h v p x := by
  have ⟨t, e, l, y⟩ := exists_end c ti p
  have yes : c.Yes h p (has (At h p) v x) := ⟨t, l, ⟨e, y, all t e l y⟩, .inl fun e y => all t e l y⟩
  cases x <;> first | exact absurd rfl nx | exact .inl yes | exact yes
theorem maybe_now (ti : Timely h) {v : Who} {x : Right} (nx : x ≠ .settle) (n : nowHas c h v p x) : c.Maybe h p (has (At h p) v x) := by
  cases x <;> first | exact absurd rfl nx | exact now_maybe ti n | exact yes_maybe n
/-- **Whoever is in an open quarrel changes nobody's rights alone.** -/
theorem equal_meanwhile {s : Record} {y : Right} {v : Who} {x : Right} {w : Word} (ti : Timely h) (op : open_ c h s.who p .manage) (b : s.body = .says w) (near : Near p s.part) (pr : (equal c).Proper h s y)
    (self : x = .manage ∨ ∀ l, w ≠ .stop s.who .manage l) (only : ∀ q t l, w = .give q .manage t l → l ≠ [] → ∀ r, Here h r → r.who ≠ s.who → ∀ q' t', r.body ≠ .says (.give q' .manage t' l))
    (no : ¬ open_ c h v p x) (ne : ¬ (nowHas c (.record s :: h) v p x ↔ nowHas c h v p x)) : open_ c (.record s :: h) v p x := by
  have nx : x ≠ .settle := fun e => ne (by rw [e]; exact .rfl)
  have ti' : Timely (.record s :: h) := timely_more ti (fun r a => pr.new r ⟨.inl a.1, a.2⟩) pr.itself
  obtain ⟨_, ⟨t, l, e1, x1, on⟩, ns⟩ := op
  have ⟨e, xe, off⟩ : ∃ e, c.End h p t e ∧ ¬ e.has s.who := Classical.byContradiction fun z => ns ⟨⟨t, l, e1, x1, on⟩, fun ⟨t', l', e, x, k⟩ => z ⟨e, last_one l l' ▸ x, k⟩⟩
  -- There is still a case in which it is as if nothing had been said.
  have ⟨t', e', l', xe', same⟩ : ∃ t' e', c.Last (.record s :: h) p t' ∧ c.End (.record s :: h) p t' e' ∧ (has (At (.record s :: h) p) v x e' ↔ has (At h p) v x e) := by
    have mute : has (At (.record s :: h) p) v x e ↔ has (At h p) v x e := by
      refine has_mute ?_
      rcases near with at_ | at_
      · exact .inr (.inr fun k => off (((kept_own (new_one pr (at_ ▸ list_near c p)) l).2 e xe).mp k))
      · by_cases ep : s.part = p
        · exact .inr (.inr fun k => off (((kept_own (new_one pr (ep ▸ list_near c p)) l).2 e xe).mp k))
        · exact .inr (.inl ep)
    have idle : c.SameEnd h (.record s :: h) p → ∃ t' e', c.Last (.record s :: h) p t' ∧ c.End (.record s :: h) p t' e' ∧ (has (At (.record s :: h) p) v x e' ↔ has (At h p) v x e) := fun se => ⟨t, e, (se.1 t).mpr l, (se.2 t l e).mpr xe, mute⟩
    by_cases d : s.managers = .nothing
    · exact idle (other_same d (fun q e => new_one pr (e ▸ .inl rfl)) p)
    by_cases at_ : s.part = c.list p
    · have N : New c h p [s] := new_one pr (.inl at_.symm)
      have ⟨g, stop⟩ := (plus_last c h p [s] t).1.mpr l
      have ends := (plus_last c h p [s] t).2 l
      have last := N.last (fun _ => id) at_one (at_both pr.here at_)
      have eq : Both (At h (c.list p)) (· ∈ [s]) = Both (At h (c.list p)) (· = s) := funext fun n => propext (or_congr .rfl List.mem_singleton)
      rw [eq] at last
      have ⟨one, two⟩ := Ecrdt.Equal.after_open (w := plus c h p [s]) (few_at h (c.list p)) (N.after s (.head _)) g stop ((ends e).mpr xe) off ((ends e1).mpr x1) on fun m d u a du => Classical.byContradiction fun nu => by
        have d : s.managers = .these m := d; have du : u.managers = .these m := du
        unfold Record.managers at d du; rw [b] at d
        have ub : ∃ q' t', u.body = .says (.give q' .manage t' m) := by
          split at du <;> first | (cases du; done) | (split at du <;> cases du; exact ⟨_, _, ‹_›⟩)
        obtain ⟨q', t', ub⟩ := ub
        have sb : ∃ q t', w = .give q .manage t' m ∧ m ≠ [] := by
          split at d <;> first | (cases d; done) | (rename_i e; cases e; split at d <;> cases d; exact ⟨_, _, rfl, ‹_›⟩)
        obtain ⟨q, t'', wb, mn⟩ := sb
        exact only q t'' m wb mn u a.1 nu q' t' ub
      by_cases lv : s.managers = .out s.who
      · -- Whoever leaves: the list is as it was in that case.
        have xm : x = .manage := self.resolve_right fun f => by
          unfold Record.managers at lv; rw [b] at lv
          split at lv <;> first | (cases lv; done) | (split at lv <;> cases lv; done) | (rename_i e; cases e; cases lv; exact f _ rfl)
        subst xm
        obtain ⟨t', e', g', stop', x', h'⟩ := two
        have l' := (last t').1.mp ⟨g', stop'⟩
        exact ⟨t', e', l', ((last t').2 l' e').mp x', by show e'.has v ↔ e.has v; rw [h']⟩
      · have ⟨stop', x'⟩ := one lv
        have l' := (last t).1.mp ⟨Ecrdt.Equal.goes_more (fun n m a k => by rw [k]; exact N.after s (.head _) n a) g, stop'⟩
        exact ⟨t, e, l', ((last t).2 l' e).mp x', mute⟩
    · exact idle (list_idle (fun n a k => (pr.new n ⟨.inl a.1.1, a.1.2⟩).2 (stays_told k)) at_)
  -- So it is as it was, or it is open.
  have unsure : ∀ {k : List Fact}, c.Maybe k p (has (At k p) v x) → c.Maybe k p (fun e => ¬ has (At k p) v x e) → open_ c k v p x := fun a b => ⟨nx, a, fun s => s.2 b⟩
  by_cases q : has (At h p) v x e
  · have now_ : nowHas c h v p x := now_all ti nx fun t0 e0 l0 x0 => Classical.byContradiction fun n => no (unsure ⟨t, l, e, xe, q⟩ ⟨t0, l0, e0, x0, n⟩)
    refine unsure ⟨t', l', e', xe', same.mpr q⟩ (Classical.byContradiction fun n => ne ⟨fun _ => now_, fun _ => now_all ti' nx fun t0 e0 l0 x0 => Classical.byContradiction fun k => n ⟨t0, l0, e0, x0, k⟩⟩)
  · have not_ : ¬ nowHas c h v p x := fun n => no (unsure (maybe_now ti nx n) ⟨t, l, e, xe, q⟩)
    exact unsure (maybe_now ti' nx (Classical.byContradiction fun n => ne ⟨fun a => absurd a n, fun a => absurd a not_⟩)) ⟨t', l', e', xe', fun k => q (same.mp k)⟩
/-- **And those who were there go on**, while two have put each other out: whoever could read, write or manage still can. -/
theorem equal_goes_on {s t : Record} {l m : List Name} {v : Who} {x : Right} (ti : Timely h) (un : (equal c).Undisputed h p) (ne : s.who ≠ t.who) (bs : s.body = .says (.stop t.who .manage l)) (bt : t.body = .says (.stop s.who .manage m))
    (ps : s.part = c.list p) (pt : t.part = c.list p) (rs : (equal c).Proper h s .manage) (rt : (equal c).Proper h t .manage) (n1 : s.name ∉ t.told) (n2 : t.name ∉ s.told)
    (es : (equal c).ends (.record s :: h) s t.who p .manage) (et : (equal c).ends (.record t :: h) t s.who p .manage) (n : nowHas c h v p x) : nowHas c (.record t :: .record s :: h) v p x := by
  have ds := stop_does bs; have dt := stop_does bt
  by_cases nx : x = .settle
  · subst nx; exact n
  let W := plus c h p [s, t]
  have N : New c h p [s, t] := new_two rs rt ps pt n1 n2
  obtain ⟨t0, l0, none0⟩ := undisputed_rest ti un
  have y := (plus_last c h p [s, t] t0).1.mpr l0
  have none' : ∀ n, ¬ Live W (At h (c.list p)) t0 n := fun n lv => none0 n ((Ecrdt.Equal.re_live (plus_resigned c h p [s, t]) n).mp lv)
  have alone : ∀ {v : Record} {q : Who}, (equal c).Proper h v .manage → v.part = c.list p → v.managers = .out q → (equal c).ends (.record v :: h) v q p .manage →
      t0.roll.has v.who ∧ (t0.roll.has q → Works W (· = v) t0.roll.has t0.roll v) := fun {v q} pr pa d e => by
    have N1 : New c h p [v] := new_one pr (.inl pa.symm)
    obtain ⟨t1, l1, none1, after⟩ := one_step ti un N1 pr.here pa
    cases last_one l0 l1
    obtain ⟨_, _, _, ⟨_, _, k⟩, no, _⟩ := e
    have kept : (t0.roll.step (plus c h p [v]) v).kept v := Classical.byContradiction fun n => k (yes_maybe ((after fun e => ¬ e.kept v).mpr n))
    refine ⟨(kept_own N1 l1).1.mp ((step_out (w := plus c h p [v]) d).1 kept), fun hq => ?_⟩
    have wo : Works (plus c h p [v]) (· = v) t0.roll.has t0.roll v := Classical.byContradiction fun n => no (yes_maybe ((after (·.has q)).mpr (by
      show (Roll.step _ _ _).has q; unfold Roll.step; rw [Ecrdt.Equal.then_not n]; exact hq)))
    exact (Ecrdt.Equal.re_works (plus_resigned c h p [s, t])).mpr ((Ecrdt.Equal.re_works (plus_resigned c h p [v])).mp wo)
  have a := alone rs ps ds es; have b := alone rt pt dt et
  have nk : ∀ {u v : Record}, u.who ≠ v.who → v.name ∉ u.told → v.managers ≠ .nothing → ¬ W.knows u v := fun ne n d k => k.elim (fun k => k.elim (fun e => ne (congrArg _ e)) fun k => n (heeds_told k)) fun k => d k.1
  have ⟨stop, case⟩ := Ecrdt.Equal.goes_between (w := W) (first := (· ∈ c.first)) y.1 none' (x := s) (y := t) (N.after s (by simp)) (N.after t (by simp)) (nk ne n2 (by rw [dt]; simp)) (nk ne.symm n1 (by rw [ds]; simp)) ds dt (a.2 b.1) (b.2 a.1) ne
  have ⟨more, list⟩ := at_all (h := h) (p := p) (c := c) (vs := [t, s]) fun v mv => (of_two.mp mv).elim (fun e => e ▸ ⟨rt.here, pt⟩) fun e => e ▸ ⟨rs.here, ps⟩
  have both : (fun n => At h (c.list p) n ∨ n ∈ [t, s]) = fun n => At h (c.list p) n ∨ n ∈ [s, t] := funext fun n => propext (or_congr .rfl (by simp [or_comm]))
  have last := N.last (h' := .record t :: .record s :: h) (us := [s, t]) (fun _ => id) (fun r => (more r).trans (or_congr .rfl (and_congr_left fun _ => by simp [or_comm]))) (list.trans both) t0
  have f : (Both (At h (c.list p)) fun n => n = s ∨ n = t) = Both (At h (c.list p)) (· ∈ [s, t]) := funext fun n => propext (or_congr .rfl of_two.symm)
  rw [f] at stop case
  have fo : Ecrdt.Equal.Follows W (At h (c.list p)) (· ∈ [s, t]) := fun r v a m => N.after v m r a
  have l' : c.Last (.record t :: .record s :: h) p t0 := last.1.mp ⟨Ecrdt.Equal.goes_more fo y.1, stop⟩
  -- Whatever was so when everything was last fixed, and is so in one case, is so now.
  have so : ∀ P : Roll Record → Prop, P t0.roll → (∃ e, c.End (.record t :: .record s :: h) p t0 e ∧ P e) → c.Yes (.record t :: .record s :: h) p P := fun P a b => ⟨t0, l', b, .inr a⟩
  by_cases hv : t0.roll.has v
  · obtain ⟨e, xe, he, _⟩ := case v
    have go : ∀ P : Roll Record → Prop, (∀ r : Roll Record, r.has v → P r) → c.Yes (.record t :: .record s :: h) p P := fun P i => so P (i _ hv) ⟨e, (last.2 l' e).mp xe, i _ (he hv)⟩
    cases x <;> first | exact absurd rfl nx | exact .inl (go _ fun _ => id) | exact go _ fun _ => .inl
  have nm : x ≠ .manage := fun e => by subst e; exact hv ((now_rest l0 none0 v).mp n)
  have old : has (At h p) v x t0.roll := by
    have := n; cases x <;> first | exact absurd rfl nx | exact absurd rfl nm | exact (rest_says l0 none0 _).1.mp this
  have split_ : ∀ {R : Record → Prop} {r : Roll Record}, has R v x r ↔ r.has v ∨ ∃ g t, Choice.Gives R r v x g t ∧ ∀ d l, Choice.Stops R r v x d l → g = d ∨ g.heeds d := by cases x <;> first | exact absurd rfl nm | exact .rfl
  obtain ⟨g, tk, gv, all⟩ := (split_.mp old).resolve_left hv
  obtain ⟨e, xe, _, kept⟩ := case g.who
  -- The two words speak of managing, and so of no right but that.
  have here_ : ∀ r, At (.record t :: .record s :: h) p r → At h p r ∨ r = t ∨ r = s := fun r a => ((more r).mp a).imp id fun k => of_two.mp k.1
  have main : ∀ r : Roll Record, r.kept g → (∀ d, r.kept d → t0.roll.kept d) → has (At (.record t :: .record s :: h) p) v x r := fun r kg kd => split_.mpr (.inr ⟨g, tk, ⟨(more g).mpr (.inl gv.1), kg, gv.2.2⟩, fun d l ⟨ad, k, bd⟩ =>
    all d l ⟨(here_ d ad).resolve_right fun z => by rcases z with rfl | rfl; · rw [bt] at bd; cases bd; exact nm rfl
                                                    · rw [bs] at bd; cases bd; exact nm rfl, kd d k, bd⟩⟩)
  have yes := so _ (main t0.roll gv.2.1 fun _ => id) ⟨e, (last.2 l' e).mp xe, main e ((kept g).2 rfl gv.2.1) fun d => (kept d).1⟩
  cases x <;> first | exact absurd rfl nx | exact absurd rfl nm | exact yes
end
/-- **Managers who are all equal keep all of this**, whatever an application chose. -/
theorem equal_clear (c : Choice) : (equal c).Clear where
  placed o := .inl (equal_placed o)
  keeps _ _ _ := trivial
  manned {h p} := somebody_at c h p
  said_near p x := by
    show Near p (c.saidIn p x); unfold Choice.saidIn; split
    · exact list_near c p
    · exact .inl rfl
  cites_near {p h k} ag w x n := by
    have one : ∀ {h k : List Fact}, Agree p h k → n ∈ (equal c).cites h w p x → n ∈ (equal c).cites k w p x := fun {h k} ag m => by
      obtain ⟨f, mf, z⟩ := List.mem_filterMap.mp m
      cases f with
      | record r =>
        refine List.mem_filterMap.mpr ⟨.record r, ?_, z⟩
        dsimp only at z
        split at z
        · split at z
          · rename_i c; exact (ag (.record r) ⟨c.1, .inl c.2.1⟩).mp mf
          · cases z
        · cases z
      | _ => cases z
    exact ⟨one ag, one fun f i => (ag f i).symm⟩
  decides ti n no oth en bt := equal_decides ti n no oth en bt
  together ti ne bt := equal_together ti ne bt
  meanwhile ti op b _ near pr _ self _ only no ne := equal_meanwhile ti op b near pr self only no ne
  because {h s t p l m} ti un ne bs bt ps pt rs rt n1 n2 nn es et := by
    have st : s ≠ t := fun e => ne (congrArg _ e)
    have ns : .record s ∉ h := fun m => (rs.new s ⟨.inl m, rs.here⟩).1 rfl
    have nt : .record t ∉ h := fun m => (rt.new t ⟨.inl m, rt.here⟩).1 rfl
    have o := (equal_shown ti un ne bs bt (by rw [← saidIn_manage]; exact ps) (by rw [← saidIn_manage]; exact pt) rs rt n1 n2 es et).1
    have ti' := timely_more ti (fun r a => rs.new r ⟨.inl a.1, a.2⟩) rs.itself
    -- With that one word more nothing is open, because its maker had heard everything.
    have pr : (equal c).Proper (.record s :: h) (t.hearing s) .manage := by
      refine ⟨rt.here, trivial, fun n m => rt.cites n ?_, fun u a w near => ?_, fun m => ?_, fun r a => ?_⟩
      · have : (equal c).cites (.record s :: h) t.who t.part .manage = (equal c).cites h t.who t.part .manage := by
          show List.filterMap _ _ = List.filterMap _ _; rw [List.filterMap_cons]; simp only [bs]
        exact this ▸ m
      · rcases List.mem_cons.mp a.1 with e | i
        · cases e; exact .head _
        · exact .tail _ (rt.hears u ⟨i, a.2⟩ w near)
      · have : (t.hearing s).told = t.under ++ (s.name :: t.heard) ++ t.honours ++ t.takesIn ++ t.speaksOf := rfl
        rw [this] at m
        have m : t.name ∈ t.under ++ (s.name :: t.heard) ++ t.honours ++ t.takesIn ++ t.speaksOf := m
        have : t.name ∈ t.told := by unfold Record.told; simp only [List.mem_append, List.mem_cons] at m ⊢; exact m.elim (Or.elim · (Or.elim · (Or.elim · (.inl ∘ .inl ∘ .inl ∘ .inl) fun k => .inl (.inl (.inl (.inr (k.resolve_left nn.symm))))) (.inl ∘ .inl ∘ .inr)) (.inl ∘ .inr)) .inr
        exact rt.itself this
      · by_cases e : r = s
        · subst e; exact ⟨nn, n2⟩
        · exact rt.new r ⟨a.1.imp (fun m => (List.mem_cons.mp m).resolve_left fun k => e (by cases k; rfl)) fun ⟨x, l, m⟩ => ⟨x, l, (List.mem_cons.mp m).resolve_left nofun⟩, a.2⟩
    have u1 := ((equal_calm (c := c) (p := p) ti un).1 s _ rs)
    have u2 := ((equal_calm (c := c) (p := p) ti' u1).1 (t.hearing s) _ pr)
    refine ⟨⟨.tail _ (.head _), rs.here⟩, ⟨.head _, rt.here⟩, ⟨by rw [ps]; exact saidIn_manage c p ▸ list_near c p, by rw [pt]; exact saidIn_manage c p ▸ list_near c p⟩, st, ⟨_, bs⟩, ⟨_, bt⟩, fun k => n2 (heeds_told k), fun k => n1 (heeds_told k), _, o, .inl ?_⟩
    rw [(ifHeard_last ns nt st).1]; exact u2.1 _
  goes_on ti un ne bs bt ps pt rs rt n1 n2 es et _ n := equal_goes_on ti un ne bs bt (by rw [← saidIn_manage]; exact ps) (by rw [← saidIn_manage]; exact pt) rs rt n1 n2 es et n
end Ecrdt.One.Equals
