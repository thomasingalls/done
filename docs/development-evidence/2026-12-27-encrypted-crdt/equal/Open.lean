import Laws
import Sure
import Apart
/-! **What an application is told, where all managers are equal**, whatever it chose: whose the document can be, who is there for certain, what depends on which of two came first, and that there is always a way out. This is what `Deciding.Frank` asks. That a dispute
    is shown, has a cause, and that mostly nothing is open stands in `Laws`. -/
namespace Ecrdt.One.Equals
open Ecrdt.Equal (Signed Roll Point Goes Next Ends Live Comes Most Works start Both Few Rest Full Row)
open Choice
section
variable {c : Choice} {h : List Fact} {p : Part}

/-- **The document is nobody's but theirs whose it was at the beginning, or to whom such a person handed it.** -/
theorem equal_heir {w : Who} (o : (equal c).owner h p (some w)) : (equal c).Heir h p w := by
  obtain ⟨t, l, e, x, a⟩ := o
  have b := (a w).mpr rfl
  clear a
  have st : Ecrdt.Equal.Heirs (signed c (At h p)) (At h (c.list p)) (fun q => c.owner = some q ∧ q ∈ c.first) (start (signed c (At h p)) (· ∈ c.first)).roll := ⟨fun _ o => .first _ o, fun _ s => s.elim⟩
  have z := (Ecrdt.Equal.heirs_ends (fun _ lv => lv.here) (Ecrdt.Equal.heirs_goes st l.1) x).1 w b
  clear b x l st
  induction z with
  | first q is =>
    refine .first q ((from_start (c := c) (h := []) (p := p) (fun _ a => nomatch a.1.1) _).2.mpr fun v => ⟨fun o => ?_, fun e => ?_⟩)
    · exact (show c.owner = some v from o.1) ▸ is.1.symm
    · cases e; exact is
  | handed m q here d _ ih =>
    have d : m.managers = .hand q := d
    unfold Record.managers at d
    split at d <;> rename_i b
    · split at d <;> cases d
    · cases d
    · cases d; exact .handed m q _ _ here.1 b ih
    · cases d

/-- **Whoever nobody ever spoke against is there for certain**, whatever others dispute among themselves, and however many it takes. -/
theorem equal_certain (ti : Timely h) {w : Who} {o : Option Record} (un : (equal c).Unopposed h p w o) : nowHas c h w p .manage ∧ ¬ open_ c h w p .manage := by
  let W := signed c (At h p)
  have safe : Ecrdt.Equal.Certain W (At h (c.list p)) (· ∈ c.first) (fun q => ¬ (equal c).Against h q) w o := by
    induction un with
    | first w is no =>
      refine .first w ?_ no
      have st := fun P => from_start (c := c) (h := []) (p := p) (fun _ a => nomatch a.1.1) P
      rcases is with y | ⟨_, y | ⟨n, _⟩⟩
      · exact (st _).1.mp y
      · exact (st _).2.mp y
      · exact absurd ((st _).2.mpr trivial) n
    | given g l w by_ each many nd heard knew _ no ih =>
      refine .given g l w by_ (fun s m => ?_) many nd (fun s m => .inr (heard s m)) (fun s m b e => .inr (knew s m b e)) ih no
      obtain ⟨cs, sp, t, b⟩ := each s m
      exact ⟨⟨((equal_lawful c).here cs).1, sp.trans (saidIn_manage c p)⟩, by show s.managers = _; unfold Record.managers; rw [b]; rfl⟩
  refine certain_now ti fun t e l x => safe.on (V := (equal c).Moves h) ?_ ?_ ?_ (fun t g n lv => ?_) ⟨t, l.1, l.2, x⟩
  · intro n q mo no d
    have d : n.managers = .out q := d
    unfold Record.managers at d
    split at d <;> rename_i b
    · split at d <;> cases d
    · cases d; exact no (.inl ⟨n, .manage, _, mo, rfl, b⟩)
    · cases d
    · cases d
  · intro n m l q vn vm ne dn dm no
    have say : ∀ {n : Record}, n.managers = .these l → ∃ q t, n.body = .says (.give q .manage t l) ∧ l ≠ [] := fun {n} d => by
      unfold Record.managers at d; split at d <;> rename_i b
      · split at d
        · cases d
        · cases d; exact ⟨_, _, b, ‹_›⟩
      all_goals cases d
    have ⟨q1, t1, b1, nl⟩ := say dn; have ⟨q2, t2, b2, _⟩ := say dm
    exact Classical.byContradiction fun out => no (.inr (.inl ⟨n, m, q1, q2, t1, t2, l, vn, vm, ne, b1, b2, nl, out⟩))
  · intro n m a b k k'
    obtain ⟨time, tl⟩ := ti
    refine k.elim id fun k => k'.elim Eq.symm fun k' => ?_
    have := tl n a.1 _ (heeds_told k); have := tl m b.1 _ (heeds_told k'); omega
  · have d : n.managers ≠ .nothing := lv.change
    refine ⟨lv.here.1, ?_, live_had g lv⟩
    unfold Record.managers at d
    cases b : n.body with
    | does _ => rw [b] at d; exact absurd rfl d
    | says v => refine ⟨v, rfl, ?_⟩; rw [b] at d; cases v <;> first | rfl | exact absurd rfl d

/-! ## What depends on which of two came first -/

/-- Nothing was open, and somebody who had heard everything says one thing more about managers. Then this is how things stand, and everything can be asked of it. -/
theorem after_one {s : Record} (ti : Timely h) (N : New c h p [s]) (it : s.name ∉ s.told) (d : s.doc = home) (e : s.part = c.list p) {t : Point Record} (l : c.Last h p t) (none_ : ∀ n, ¬ Live (signed c (At h p)) (At h (c.list p)) t n) :
    Timely (.record s :: h) ∧ ∃ t', c.Last (.record s :: h) p t' ∧ (∀ n, ¬ Live (signed c (At (.record s :: h) p)) (At (.record s :: h) (c.list p)) t' n) ∧ t'.roll = t.roll.step (plus c h p [s]) s := by
  have ⟨u, y⟩ := step_after l none_ N d e
  have ti' := timely_more ti (fun r a => N.new s (.head _) r a) it
  have ⟨t', l', n'⟩ := undisputed_rest ti' u
  exact ⟨ti', t', l', n', (rest_says l' n' (· = _)).1.mp ((y _).mpr rfl)⟩
/-- Who manages, where nothing is open. -/
theorem now_rest {t : Point Record} (l : c.Last h p t) (none_ : ∀ n, ¬ Live (signed c (At h p)) (At h (c.list p)) t n) (v : Who) : nowHas c h v p .manage ↔ t.roll.has v := by
  have y := fun P => rest_says l none_ P
  refine ⟨fun n => n.elim (y _).1.mp fun n => n.2.elim (y _).2.mp fun z => absurd ((y _).2.mpr trivial) z.1, fun n => .inl ((y _).1.mpr n)⟩
/-- To have heard of that one as well makes no difference to what somebody says about somebody else. -/
theorem step_hearing {w w' : Signed Record} {r : Roll Record} {n n' s : Record} {q u : Who} (dn : w.does n = .out u) (dn' : w'.does n' = .out u) (ds : w.does s = .out q) (ne : q ≠ u) (take : w'.takes = w.takes) (by_ : w'.by_ = w.by_) (does : w'.does = w.does) (same : w.by_ n' = w.by_ n)
    (may : r.may n' ↔ r.may n) (knows : ∀ m, r.said m → m ≠ s → w.does m ≠ .nothing → (w'.knows n' m ↔ w.knows n m)) (v : Who) : (r.step w' n').has v ↔ (r.step w n).has v := by
  have en : Ecrdt.Equal.Enough w' r n' ↔ Ecrdt.Equal.Enough w r n := by
    unfold Ecrdt.Equal.Enough; rw [take, by_, same]
    have : ∀ p, (p = w.by_ n ∨ ∃ m, r.said m ∧ w.by_ m = p ∧ w'.does m = w'.does n' ∧ w'.knows n' m) ↔ (p = w.by_ n ∨ ∃ m, r.said m ∧ w.by_ m = p ∧ w.does m = w.does n ∧ w.knows n m) := fun p => by
      refine or_congr .rfl (exists_congr fun m => ?_)
      rw [dn', dn, does]
      refine and_congr_right fun sm => and_congr_right fun _ => and_congr_right fun dm => knows m sm (fun e => ne ?_) (by rw [dm]; nofun)
      rw [e, ds] at dm; cases dm; rfl
    simp only [this]
  unfold Roll.step
  rw [(Ecrdt.Equal.then_out dn').1 v, (Ecrdt.Equal.then_out dn).1 v]
  refine and_congr_right fun _ => imp_congr_right fun _ => not_congr ?_
  unfold Works Ecrdt.Equal.May; rw [dn', dn, may, en, by_, same]
theorem equal_turns {s t : Record} {q u v : Who} {l m : List Name} (ti : Timely h) (un : (equal c).Undisputed h p) (bs : s.body = .says (.stop q .manage l)) (bt : t.body = .says (.stop u .manage m)) (ne : q ≠ u) (ps : s.part = c.list p) (pt : t.part = c.list p)
    (rs : (equal c).Proper h s .manage) (rt : (equal c).Proper h t .manage) (n1 : s.name ∉ t.told) (n2 : t.name ∉ s.told) (nn : s.name ≠ t.name) (os : ¬ (equal c).owner h p (some s.who)) (ot : ¬ (equal c).owner h p (some t.who))
    (diff : ¬ (nowHas c (.record (t.hearing s) :: .record s :: h) v p .manage ↔ nowHas c (.record (s.hearing t) :: .record t :: h) v p .manage)) : open_ c (.record t :: .record s :: h) v p .manage := by
  obtain ⟨t0, l0, none0⟩ := undisputed_rest ti un
  let W := plus c h p [s, t]
  have N : New c h p [s, t] := new_two rs rt ps pt n1 n2
  have rests : ∀ {vs}, New c h p vs → Rest (plus c h p vs) (At h (c.list p)) (· ∈ c.first) t0.roll := fun {vs} _ => ⟨t0, ((plus_last c h p vs t0).1.mpr l0).1, fun n lv => none0 n ((Ecrdt.Equal.re_live (plus_resigned c h p vs) n).mp lv), rfl⟩
  have rest := rests N
  have ds := stop_does bs; have dt := stop_does bt
  -- One of the two, and then the other one, whose maker had heard of the first.
  have row : ∀ {s' t' : Record} {q u : Who}, s' ∈ [s, t] → t' ∈ [s, t] → (equal c).Proper h s' .manage → (equal c).Proper h t' .manage → s'.part = c.list p → t'.part = c.list p → s'.managers = .out q → t'.managers = .out u → q ≠ u → s'.name ≠ t'.name → t'.name ∉ s'.told →
      (nowHas c (.record (t'.hearing s') :: .record s' :: h) v p .manage ↔ ((t0.roll.step W s').step W t').has v) := fun {s' t' q u} ms mt rs rt ps pt ds dt ne nn n2 => by
    have N1 : New c h p [s'] := new_one rs (.inl ps.symm)
    obtain ⟨ti1, t1, l1, none1, e1⟩ := after_one ti N1 rs.itself rs.here ps l0 none0
    have old : ∀ {q r}, At (.record s' :: h) q r → r = s' ∨ At h q r := fun a => (List.mem_cons.mp a.1.1).imp (fun e => by cases e; rfl) fun m => ⟨⟨m, a.1.2⟩, a.2⟩
    have here_ : ∀ r, Here h r → r.name ≠ t'.name ∧ t'.name ∉ r.told := fun r a => rt.new r ⟨.inl a.1, a.2⟩
    have stays : (t'.hearing s').stays = t'.stays := rfl
    have it : (t'.hearing s').name ∉ (t'.hearing s').told := fun m => by
      have : t'.name ∈ t'.under ++ (s'.name :: t'.heard) ++ t'.honours ++ t'.takesIn ++ t'.speaksOf := m
      simp only [List.mem_append, List.mem_cons] at this
      refine this.elim (fun x => x.elim (fun x => x.elim (fun x => x.elim (fun x => ?_) fun x => x.elim (fun e => nn e.symm) fun x => ?_) fun x => ?_) fun x => ?_) fun x => ?_ <;> exact rt.itself (by unfold Record.told; simp [x])
    have N2 : New c (.record s' :: h) p [t'.hearing s'] := by
      refine ⟨fun v mv r a wo => ?_, fun v mv r a => ?_, fun v mv x mx k => ?_⟩ <;> cases List.mem_singleton.mp mv
      · rcases old a with rfl | a
        · exact .head _
        · exact .tail _ (rt.hears r a.1 wo (.inl (a.2.trans pt.symm)))
      · rcases List.mem_cons.mp a.1 with e | m
        · cases e; exact ⟨nn, n2⟩
        · exact here_ r ⟨m, a.2⟩
      · cases List.mem_singleton.mp mx; exact rt.itself (stays_told (stays ▸ k))
    have N3 : New c h p [t'.hearing s'] := ⟨fun v mv r a wo => by cases List.mem_singleton.mp mv; exact .tail _ (rt.hears r a.1 wo (.inl (a.2.trans pt.symm))), fun v mv r a => by cases List.mem_singleton.mp mv; exact here_ r a,
      fun v mv x mx k => by cases List.mem_singleton.mp mv; cases List.mem_singleton.mp mx; exact rt.itself (stays_told (stays ▸ k))⟩
    obtain ⟨_, t2, l2, none2, e2⟩ := after_one ti1 N2 it rt.here pt l1 none1
    rw [now_rest l2 none2 v, e2, e1]
    have e3 : t0.roll.step (plus c h p [s']) s' = t0.roll.step W s' := Ecrdt.Equal.re_then (w := W) (v := plus c h p [s']) ⟨rfl, rfl, rfl, fun n m d => ⟨fun k => .inl (k.resolve_right fun k => d k.1), fun k => .inl (k.resolve_right fun k => d k.1)⟩, rfl⟩
      (fun _ => .rfl) (fun _ _ _ => .rfl) (fun _ _ _ => .rfl)
    rw [e3]
    refine step_hearing (w := W) (w' := plus c (.record s' :: h) p [t'.hearing s']) (n := t') (n' := t'.hearing s') (s := s') dt dt ds ne rfl rfl rfl rfl ?_ (fun m sm ne' d => ?_) v
    · have f1 := ((rests N3).full ((N3.after) _ (.head _))).1; have f2 := (rest.full (N.after t' mt)).1
      have o := fun m => (Ecrdt.Equal.then_out (w := W) (G := (· = s')) (asked := t0.roll.has) (r := t0.roll) (n := s') (q := q) ds).2.1 m
      exact (o _).trans (Iff.trans (and_congr (f1.trans f2.symm) .rfl) (o _).symm)
    · have a := rest.said ((Ecrdt.Equal.then_said sm).resolve_right ne')
      have k : m.name ∈ t'.heard := rt.hears m a.1 (does_word d) (.inl (a.2.trans pt.symm))
      exact ⟨fun _ => .inl (.inr (.inl k)), fun _ => .inl (.inr (.inl (.tail _ k)))⟩
  have own : c.End h p t0 t0.roll := (Ecrdt.Equal.ends_none none0).mpr rfl
  have nk : ∀ {x y : Record}, x ≠ y → y.name ∉ x.told → y.managers ≠ .nothing → ¬ W.knows x y := fun ne n d k => k.elim (fun k => k.elim ne fun k => n (heeds_told k)) fun k => d k.1
  have st : s ≠ t := fun e => nn (congrArg _ e)
  rw [row (by simp) (by simp) rs rt ps pt ds dt ne nn n2, row (by simp) (by simp) rt rs pt ps dt ds ne.symm nn.symm n1] at diff
  have ⟨⟨e1, x1, h1⟩, e2, x2, h2⟩ := rest.turned (x := s) (y := t) (N.after s (by simp)) (N.after t (by simp)) (nk st n2 (by rw [dt]; simp)) (nk st.symm n1 (by rw [ds]; simp)) ds dt ne (not_owner os l0 own) (not_owner ot l0 own) diff
  have ⟨more, list⟩ := at_all (h := h) (p := p) (c := c) (vs := [t, s]) fun v mv => (of_two.mp mv).elim (fun e => e ▸ ⟨rt.here, pt⟩) fun e => e ▸ ⟨rs.here, ps⟩
  have both : (fun n => At h (c.list p) n ∨ n ∈ [t, s]) = fun n => At h (c.list p) n ∨ n ∈ [s, t] := funext fun n => propext (or_congr .rfl (by simp [or_comm]))
  have comes := fun e => N.comes (h' := .record t :: .record s :: h) (us := [s, t]) (fun _ => id) (fun r => (more r).trans (or_congr .rfl (and_congr_left fun _ => by simp [or_comm]))) (list.trans both) (e := e)
  have f : (Both (At h (c.list p)) fun n => n = s ∨ n = t) = Both (At h (c.list p)) (· ∈ [s, t]) := funext fun n => propext (or_congr .rfl of_two.symm)
  rw [f] at x1 x2
  have ⟨u1, l1, y1⟩ := (comes e1).mp x1; have ⟨u2, l2, y2⟩ := (comes e2).mp x2
  by_cases k : ((t0.roll.step W s).step W t).has v
  · exact ⟨nofun, ⟨u1, l1, e1, y1, h1.mpr k⟩, fun z => z.2 ⟨u2, l2, e2, y2, fun k' => diff ⟨fun _ => h2.mp k', fun _ => k⟩⟩⟩
  · exact ⟨nofun, ⟨u2, l2, e2, y2, h2.mpr (Classical.byContradiction fun n => diff ⟨fun a => absurd a k, fun a => absurd a n⟩)⟩, fun z => z.2 ⟨u1, l1, e1, y1, fun k' => k (h1.mp k')⟩⟩

/-! ## There is always a way out -/

/-- Each of these says of somebody that they are in, one after the other, having heard all that came before. -/
def sayers (N : Nat) (q : Part) (on : Who → Device) : Nat → List (Who × Who) → List Record
  | _, [] => []
  | i, d :: l => { name := N + i, device := on d.1, who := d.1, part := q, heard := List.range (N + i), body := .says (.give d.2 .manage [] []) } :: sayers N q on (i + 1) l
theorem sayers_are {N : Nat} {q : Part} {on : Who → Device} : ∀ {l : List (Who × Who)} {i : Nat} {r : Record}, r ∈ sayers N q on i l →
    ∃ j, ∃ d ∈ l, i ≤ j ∧ r = { name := N + j, device := on d.1, who := d.1, part := q, heard := List.range (N + j), body := .says (.give d.2 .manage [] []) }
  | [], _, _, m => nomatch m
  | d :: l, i, r, m => (List.mem_cons.mp m).elim (fun e => ⟨i, d, .head _, Nat.le_refl _, e⟩) fun m => have ⟨j, d, md, l, e⟩ := sayers_are m; ⟨j, d, .tail _ md, by omega, e⟩
theorem sayers_all {N : Nat} {q : Part} {on : Who → Device} : ∀ {l : List (Who × Who)} {i : Nat} {d : Who × Who}, d ∈ l → ∃ r ∈ sayers N q on i l, r.who = d.1 ∧ r.managers = .in_ d.2
  | _ :: _, i, _, m => (List.mem_cons.mp m).elim (fun e => ⟨_, .head _, by rw [e]; exact ⟨rfl, rfl⟩⟩) fun m => have ⟨r, mr, e⟩ := sayers_all (i := i + 1) m; ⟨r, .tail _ mr, e⟩
theorem sayers_row {N : Nat} {q : Part} {on : Who → Device} {R : Who × Who → Who × Who → Prop} : ∀ {l : List (Who × Who)} {i : Nat}, l.Pairwise R →
    (sayers N q on i l).Pairwise fun a b => a.name < b.name ∧ a.name ∈ b.heard ∧ ∃ x y, R x y ∧ a.managers = .in_ x.2 ∧ b.managers = .in_ y.2
  | [], _, _ => .nil
  | d :: l, i, p => List.pairwise_cons.mpr ⟨fun r m => by
      have ⟨j, d', md, l, e⟩ := sayers_are m; subst e
      exact ⟨by show N + i < N + j; omega, List.mem_range.mpr (show N + i < N + j by omega), d, d', (List.pairwise_cons.mp p).1 d' md, rfl, rfl⟩, sayers_row (List.pairwise_cons.mp p).2⟩
/-- People who are named once can be numbered in that order. -/
theorem numbered {α : Type} [DecidableEq α] : ∀ {l : List α}, l.Nodup → ∃ f : α → Nat, l.Pairwise (fun a b => f a < f b) ∧ ∀ a ∈ l, ∀ b ∈ l, f a = f b → a = b
  | [], _ => ⟨fun _ => 0, .nil, fun _ m => nomatch m⟩
  | a :: l, nd => by
    have ⟨na, nd⟩ := List.nodup_cons.mp nd
    obtain ⟨f, p, one⟩ := numbered nd
    have at_ : ∀ {b}, b ∈ l → (if b = a then 0 else f b + 1) = f b + 1 := fun {b} m => ite_eq_right fun (e : b = a) => na (e ▸ m)
    refine ⟨fun b => if b = a then 0 else f b + 1, List.pairwise_cons.mpr ⟨fun b m => ?_, p.imp_of_mem fun {b d} mb md lt => ?_⟩, fun b mb d md e => ?_⟩
    · show (if a = a then _ else _) < if b = a then _ else _
      rw [ite_eq_left rfl, at_ m]; exact Nat.succ_pos _
    · show (if b = a then _ else _) < if d = a then _ else _
      rw [at_ mb, at_ md]; exact Nat.succ_lt_succ lt
    · have e : (if b = a then 0 else f b + 1) = if d = a then 0 else f d + 1 := e
      rcases List.mem_cons.mp mb with eb | mb <;> rcases List.mem_cons.mp md with ed | md
      · exact eb.trans ed.symm
      · rw [ite_eq_left eb, at_ md] at e; cases e
      · rw [at_ mb, ite_eq_left ed] at e; cases e
      · rw [at_ mb, at_ md] at e; exact one b mb d md (Nat.succ.inj e)
/-- **Those who may be on the list say of each other that they stay.** Then it is open no longer who manages, whatever had happened, and however many it takes. So a document is stuck only as long as one of them does not want to go on with the others, or cannot be
    found. -/
theorem equal_mends (on : Who → Device) (E : List Name) (ti : Timely h) :
    ∃ l : List Record, (∀ s ∈ l, s.doc = home ∧ (∀ n ∈ E, n ≠ s.name ∧ n ∈ s.heard) ∧ s.device = on s.who ∧ (nowHas c h s.who p .manage ∨ open_ c h s.who p .manage) ∧ ∃ v, s.body = .says (.give v .manage [] [])) ∧ ∀ w, ¬ open_ c (l.map .record ++ h) w p .manage := by
  classical
  -- All whom somebody could mean.
  obtain ⟨C, inC, nd, _⟩ := Ecrdt.Equal.exists_order (fun _ => 0) ((c.first ++ h.flatMap fun | .record r => (match r.body with | .says (.give q .manage _ l) => q :: l | _ => []) | _ => []).filter fun q => decide (c.Maybe h p (·.has q)))
  have inC : ∀ q, q ∈ C ↔ c.Maybe h p (·.has q) := fun q => by
    rw [inC, List.mem_filter, decide_eq_true_eq]
    refine ⟨And.right, fun m => ⟨?_, m⟩⟩
    obtain ⟨t, l, e, x, hq⟩ := m
    refine List.mem_append.mpr (((listed_source l x).1 q hq).imp id fun ⟨s, a, i⟩ => ?_)
    obtain ⟨u, t', l', b, o⟩ := lets_word i
    refine List.mem_flatMap.mpr ⟨.record s, a.1.1, ?_⟩
    simp only [b]; exact o.elim (fun e => e ▸ .head _) (.tail _)
  obtain ⟨f, up, one⟩ := numbered nd
  let pairs := C.flatMap fun q => C.map fun d => (d, q)
  have inP : ∀ x, x ∈ pairs ↔ x.1 ∈ C ∧ x.2 ∈ C := fun x => by
    simp only [pairs, List.mem_flatMap, List.mem_map]
    exact ⟨fun ⟨q, mq, d, md, e⟩ => e ▸ ⟨md, mq⟩, fun ⟨a, b⟩ => ⟨x.2, b, x.1, a, rfl⟩⟩
  have pw : pairs.Pairwise fun x y => f x.2 ≤ f y.2 := by
    refine List.pairwise_flatMap.mpr ⟨fun q _ => List.pairwise_map.mpr (nd.imp fun _ => Nat.le_refl _), up.imp fun {a b} lt x mx y my => ?_⟩
    obtain ⟨_, _, rfl⟩ := List.mem_map.mp mx; obtain ⟨_, _, rfl⟩ := List.mem_map.mp my; exact Nat.le_of_lt lt
  obtain ⟨N, lt'⟩ := above (E ++ h.flatMap fun | .record r => r.name :: r.told | _ => [])
  have lt : ∀ n ∈ h.flatMap fun | .record r => r.name :: r.told | _ => [], n < N := fun n m => lt' n (List.mem_append_right _ m)
  have old : ∀ r, Here h r → r.name < N ∧ ∀ n ∈ r.told, n < N := fun r a =>
    have m : ∀ n ∈ r.name :: r.told, n < N := fun n m => lt n (List.mem_flatMap.mpr ⟨.record r, a.1, m⟩); ⟨m _ (.head _), fun n mn => m n (.tail _ mn)⟩
  let us := sayers N (c.list p) on 0 pairs
  have are : ∀ v ∈ us, N ≤ v.name ∧ v.heard = List.range v.name ∧ v.told = List.range v.name ++ [] ++ [] ++ [] ∧ v.stays = [] ∧ v.doc = home ∧ v.part = c.list p ∧ v.device = on v.who ∧ v.who ∈ C ∧ ∃ q ∈ C, v.managers = .in_ q ∧ v.body = .says (.give q .manage [] []) := fun v m => by
    have ⟨j, d, md, _, e⟩ := sayers_are m; subst e
    exact ⟨Nat.le_add_right _ _, rfl, rfl, rfl, rfl, rfl, rfl, ((inP d).mp md).1, d.2, ((inP d).mp md).2, rfl, rfl⟩
  have told : ∀ v ∈ us, ∀ n ∈ v.told, n < v.name := fun v m n k => by rw [(are v m).2.2.1] at k; simpa using k
  have new : New c h p us := ⟨fun v m r a _ => by rw [(are v m).2.1]; exact List.mem_range.mpr (Nat.lt_of_lt_of_le (old r a.1).1 (are v m).1),
    fun v m r a => ⟨Nat.ne_of_lt (Nat.lt_of_lt_of_le (old r a).1 (are v m).1), fun k => Nat.lt_irrefl _ (Nat.lt_of_lt_of_le ((old r a).2 _ k) (are v m).1)⟩, fun v m u _ k => by rw [(are v m).2.2.2.1] at k; cases k⟩
  have said := sayers_row (N := N) (q := c.list p) (on := on) (i := 0) pw
  have ch : ∀ v ∈ us, v.managers ≠ .nothing := fun v m => by obtain ⟨_, _, _, _, _, _, _, _, _, _, e, _⟩ := are v m; rw [e]; nofun
  have row : Row (plus c h p us) (At h (c.list p)) us := ⟨new.after, said.imp_of_mem fun {a b} ma mb l => ⟨.inl (.inr (.inl l.2.1)), fun k => k.elim (fun k => k.elim (fun e => absurd (congrArg Record.name e) (Nat.ne_of_lt l.1)) fun k => Nat.lt_asymm l.1 (told a ma _ (heeds_told k))) fun k => ch b mb k.1⟩⟩
  have cover : ∀ Y, Ecrdt.Equal.Lists (plus c h p us) (At h (c.list p)) (· ∈ c.first) Y → ∀ q, Y q → q ∈ C := fun Y ⟨e, x, y⟩ q hq =>
    have ⟨t, l, z⟩ := plus_comes.mp x; (inC q).mpr ⟨t, l, e, z, (y q).mpr hq⟩
  have some_ : ∃ q, q ∈ c.first := by cases i : c.first with | nil => exact absurd i c.some | cons a l => exact ⟨a, .head _⟩
  have shows_ := Ecrdt.Equal.everybody (w := plus c h p us) (first := (· ∈ c.first)) (few_at h (c.list p)) (new.ground ti) some_ (C := C) cover (us := us) (fun v m => have ⟨_, _, _, _, _, _, _, _, q, mq, e, _⟩ := are v m; ⟨q, mq, e⟩)
    (fun d md q mq => have ⟨r, mr, e, e'⟩ := sayers_all (N := N) (q := c.list p) (on := on) (i := 0) ((inP (d, q)).mpr ⟨md, mq⟩); ⟨r, mr, e, e'⟩) row (.inr fun a v b e u mu u' mu' same => by
      have m : ∀ {x}, x ∈ a ∨ x = v ∨ x ∈ b → x ∈ us := fun {x} o => by rw [e]; simpa using o
      have s := said; rw [show sayers N (c.list p) on 0 pairs = a ++ v :: b from e] at s
      have ⟨_, s2, s3⟩ := List.pairwise_append.mp s
      obtain ⟨_, _, x, y, le, ex, ey⟩ := s3 u mu v (.head _)
      obtain ⟨_, _, x', y', le', ex', ey'⟩ := (List.pairwise_cons.mp s2).1 u' mu'
      obtain ⟨_, _, _, _, _, _, _, _, q, mq, eq, _⟩ := are v (m (.inr (.inl rfl))); obtain ⟨_, _, _, _, _, _, _, _, q', mq', eq', _⟩ := are u (m (.inl mu))
      have same : u.managers = u'.managers := same
      rw [eq'] at ex same; rw [eq] at ey ex'; rw [← same] at ey'
      have ex := (Ecrdt.Equal.Does.in_.inj ex); have ey := (Ecrdt.Equal.Does.in_.inj ey); have ex' := (Ecrdt.Equal.Does.in_.inj ex'); have ey' := (Ecrdt.Equal.Does.in_.inj ey')
      show v.managers = u.managers
      rw [eq, eq', one _ mq _ mq' (Nat.le_antisymm (by rw [ex', ey']; exact le') (by rw [ex, ey]; exact le))])
  have ⟨more, list⟩ := at_all (h := h) (p := p) (c := c) (vs := us) fun v m => ⟨(are v m).2.2.2.2.1, (are v m).2.2.2.2.2.1⟩
  have on_list : ∀ t e, c.Last (us.map .record ++ h) p t → c.End (us.map .record ++ h) p t e → ∀ q, e.has q ↔ q ∈ C := fun t e l x =>
    (shows_ e.has).mp ⟨e, (new.comes (fun _ => id) more list).mpr ⟨t, l, x⟩, fun _ => .rfl⟩
  refine ⟨us, fun s m => ?_, fun w o => ?_⟩
  · obtain ⟨a1, a2, _, _, d, _, dv, mc, q, _, _, b⟩ := are s m
    exact ⟨d, fun n i => have l := Nat.lt_of_lt_of_le (lt' n (List.mem_append_left _ i)) a1; ⟨Nat.ne_of_lt l, by rw [a2]; exact List.mem_range.mpr l⟩, dv, Classical.byContradiction fun no => off ti (fun n => no (.inl n)) (fun o => no (.inr o)) ((inC _).mp mc), q, b⟩
  · obtain ⟨_, ⟨t, l, e, x, k⟩, n⟩ := o
    exact n ⟨⟨t, l, e, x, k⟩, fun ⟨t', l', e', x', k'⟩ => k' ((on_list t' e' l' x' w).mpr ((on_list t e l x w).mp k))⟩
end
end Ecrdt.One.Equals
