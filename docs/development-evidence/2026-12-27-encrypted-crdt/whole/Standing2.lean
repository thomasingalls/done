import Standing1
/-! **Whoever hands the first place on, or takes over, as they should, does it so that it counts**, whatever else is here. And whoever handed it on, says nothing any more from there that counts. -/
namespace Ecrdt.One
open Ranks (places height seat gives past known target aboutRight more)
namespace Placed
variable {F : Founding} {g : Grouping} {h : List Fact}

/-- `C` hands the first place on, or takes it over, and nobody had spoken of it before. `Y` are those who say yes to it. -/
structure Fits (h : List Fact) (C : Record) (Y : List Record) : Prop where
  here : C.doc = home ∧ C.part = everywhere
  new : ∀ r, Here h r → r.name ≠ C.name ∧ C.name ∉ r.told
  kind : Record.hands C ∨ ∃ n, C.body = .says (.takeOver n)
  yes : ∀ y ∈ Y, y.doc = home ∧ y.part = everywhere ∧ y.body = .says (.agree C.name)
/-- What is here then. -/
def after_ (h : List Fact) (C : Record) (Y : List Record) : List Fact := Y.map .record ++ .record C :: h
theorem all_after {C : Record} {Y : List Record} (f : Fits h C Y) {r} : all_ (after_ h C Y) r ↔ r ∈ Y ∨ r = C ∨ all_ h r := by
  constructor
  · rintro ⟨⟨m, d⟩, p⟩
    rcases List.mem_append.mp m with m | m
    · obtain ⟨y, my, e⟩ := List.mem_map.mp m; cases e; exact .inl my
    · rcases List.mem_cons.mp m with e | m
      · cases e; exact .inr (.inl rfl)
      · exact .inr (.inr ⟨⟨m, d⟩, p⟩)
  · rintro (m | rfl | a)
    · exact ⟨⟨List.mem_append_left _ (List.mem_map.mpr ⟨r, m, rfl⟩), (f.yes r m).1⟩, (f.yes r m).2.1⟩
    · exact ⟨⟨List.mem_append_right _ (.head _), f.here.1⟩, f.here.2⟩
    · exact ⟨⟨List.mem_append_right _ (.tail _ a.1.1), a.1.2⟩, a.2⟩
/-- Of any other word nothing changes. -/
theorem could_other {C : Record} {Y : List Record} (f : Fits h C Y) {l C' x e} (ne : C' ≠ C) : Could F (all_ (after_ h C Y)) l C' x e ↔ Could F (all_ h) l C' x e := by
  have up : ∀ r, all_ h r → all_ (after_ h C Y) r := fun r a => (all_after f).mpr (.inr (.inr a))
  refine ⟨fun ⟨c, fr⟩ => ⟨?_, fr⟩, fun ⟨c, fr⟩ => ⟨c.imp (handed_up up _ _ _ _) (followed_up up _ _ _ _), fr⟩⟩
  have old : ∀ {r v}, all_ (after_ h C Y) r → r.body = .says v → v ≠ .agree C.name → r ≠ C → all_ h r := fun {r v} a b n nc => by
    rcases (all_after f).mp a with m | e | a
    · rw [(f.yes r m).2.2] at b; cases b; exact absurd rfl n
    · exact absurd e nc
    · exact a
  have yes : ∀ {d w}, all_ h C' → Yes (all_ (after_ h C Y)) C'.name d w → Yes (all_ h) C'.name d w := fun hC ⟨a, e, x, y, b, z⟩ =>
    ⟨a, e, old x b (fun q => (f.new C' hC.1).1 (by injection q)) (fun q => by subst q; rcases f.kind with ⟨_, _, _, k⟩ | ⟨_, k⟩ <;> rw [k] at b <;> cases b), y, b, z⟩
  rcases c with ⟨a, ⟨s, b, c, d, m⟩, ⟨k, i, z⟩, y⟩ | ⟨a, b, N, c, s, d, i, j, k, wait, day, b1, b2, b3, m⟩
  · have a' := old a z.1 nofun ne
    exact .inl ⟨a', ⟨s, b, c, d, half_up (fun _ => And.imp (yes a') (wanted_of fun _ a b => old a b (fun q => (f.new C' a'.1).1 (by injection q)) (fun q => by subst q; rcases f.kind with ⟨_, _, _, k⟩ | ⟨_, k⟩ <;> rw [k] at b <;> cases b))) m⟩, ⟨k, i, z⟩, y.imp id (yes a')⟩
  · have a' := old a b2 nofun ne
    refine .inr ⟨a', b, N, old c b1 nofun (fun q => by subst q; rcases f.kind with ⟨_, _, _, k⟩ | ⟨_, k⟩ <;> rw [k] at b1 <;> cases b1), s, d, i, j, k, wait, day, b1, b2, b3, half_up (fun _ => Or.imp id (yes a')) m.1, m.2.imp fun _ => And.imp id (And.imp id (yes a'))⟩
theorem comes_other {C : Record} {Y : List Record} (f : Fits h C Y) {l} (no : ∀ x e, ¬ Could F (all_ (after_ h C Y)) l C x e) : Comes F (all_ (after_ h C Y)) l = Comes F (all_ h) l := by
  have e : Could F (all_ (after_ h C Y)) l = Could F (all_ h) l := by
    funext C' x e
    by_cases q : C' = C
    · subst q; exact propext (iff_of_false (no x e) fun c => (f.new C' (c.1.elim (·.1) (·.1)).1).1 rfl)
    · exact propext (could_other f q)
  unfold Comes; rw [e]
/-- **Whoever is confirmed comes next**, and nobody else, and all who stood there before stand there as before. -/
theorem comes_next {C : Record} {Y : List Record} (f : Fits h C Y) {x} (c : ∃ e, Could F (all_ (after_ h C Y)) (stood F (all_ h)) C x e)
    (no : ∀ s l l' x e, stood F (all_ h) = l' ++ s :: l → l' ≠ [] → ¬ Could F (all_ (after_ h C Y)) (s :: l) C x e) :
    stood F (all_ (after_ h C Y)) = ⟨some C, x, asksAfter (stood F (all_ h)) C⟩ :: stood F (all_ h) := by
  obtain ⟨n, en⟩ := stood_going (F := F) (T := all_ h)
  have ⟨st, _⟩ := ends_ (F := F) h
  -- Up to there nothing changes.
  have way : ∀ m, going F (all_ (after_ h C Y)) m = going F (all_ h) m ∨ going F (all_ (after_ h C Y)) m = ⟨some C, x, asksAfter (stood F (all_ h)) C⟩ :: stood F (all_ h) := by
    intro m
    induction m with
    | zero => exact .inl rfl
    | succ m ih =>
      rcases ih with e | e
      · unfold going next; rw [e]
        by_cases top : going F (all_ h) m = stood F (all_ h)
        · -- Here nobody came, and now it is this one.
          refine .inr ?_
          have none_ : ∀ C' y, ¬ Comes F (all_ h) (stood F (all_ h)) C' y := next_none.mp st
          have only : ∀ C' y e, Could F (all_ (after_ h C Y)) (stood F (all_ h)) C' y e → C' = C ∧ y = x := fun C' y e z => by
            by_cases q : C' = C
            · subst q; exact ⟨rfl, could_who z c.choose_spec⟩
            · obtain ⟨B, w, b⟩ := best_ex ⟨C', y, e, (could_other f q).mp z⟩; exact absurd b (none_ B w)
          have b : Comes F (all_ (after_ h C Y)) (stood F (all_ h)) C x := by
            obtain ⟨B, y, b⟩ := best_ex ⟨C, x, c⟩
            obtain ⟨rfl, rfl⟩ := only B y b.choose b.choose_spec.1; exact b
          rw [top]
          have : nextOf (Comes F (all_ (after_ h C Y)) (stood F (all_ h))) (stood F (all_ h)) = some ⟨some C, x, asksAfter (stood F (all_ h)) C⟩ := by
            have ex : ∃ q : Record × Who, Comes F (all_ (after_ h C Y)) (stood F (all_ h)) q.1 q.2 := ⟨⟨C, x⟩, b⟩
            unfold nextOf; rw [dite_eq_left ex]
            have z := only _ _ _ ex.choose_spec.choose_spec.1
            rw [z.1, z.2]
          rw [this]
        · refine .inl ?_
          have suf := (ends_ (F := F) h).2 m
          obtain ⟨pre, ep⟩ := suf
          have pn : pre ≠ [] := fun z => top (by rw [z] at ep; exact ep)
          cases el : going F (all_ h) m with
          | nil => exact absurd el (going_ne m)
          | cons s l => rw [comes_other f fun y e => no s l pre y e (by rw [← ep, el]) pn]
      · refine .inr ?_
        -- And after this one nobody comes: nobody had spoken of it.
        have : next F (all_ (after_ h C Y)) (⟨some C, x, asksAfter (stood F (all_ h)) C⟩ :: stood F (all_ h)) = none := next_none.mpr fun C' y b => by
          have nc : C' ≠ C := fun q => by subst q; exact b.choose_spec.1.2 _ (.head _) C' rfl rfl
          have z := (could_other f nc).mp b.choose_spec.1
          rcases z.1 with ⟨a, ⟨s, hd, un, _⟩, _⟩ | ⟨_, _, N, a, s, hd, _, un, _⟩
          · cases hd; exact (f.new _ a.1).2 (by unfold Record.told; rw [un]; simp [Stood.names])
          · cases hd; exact (f.new _ a.1).2 (by unfold Record.told; rw [un]; simp [Stood.names])
        unfold going; rw [e, this]
  -- It ends, and not where it ended before.
  have ⟨st', _⟩ := ends_ (F := F) (after_ h C Y)
  obtain ⟨m, em⟩ := stood_going (F := F) (T := all_ (after_ h C Y))
  rcases way m with e | e
  · exfalso
    rw [em, e] at st'
    by_cases top : going F (all_ h) m = stood F (all_ h)
    · rw [top] at st'
      obtain ⟨B, y, b⟩ := best_ex ⟨C, x, c⟩
      exact next_none.mp st' B y b
    · have suf := (ends_ (F := F) h).2 m
      obtain ⟨pre, ep⟩ := suf
      have pn : pre ≠ [] := fun z => top (by rw [z] at ep; exact ep)
      cases el : going F (all_ h) m with
      | nil => exact absurd el (going_ne m)
      | cons s l =>
        have : next F (all_ h) (going F (all_ h) m) = none := by
          unfold next at st' ⊢; rw [el] at st' ⊢; rw [comes_other f fun y e => no s l pre y e (by rw [← ep, el]) pn] at st'; exact st'
        -- Then it had ended there before as well.
        rcases Nat.le_total m n with l1 | l1
        · obtain ⟨k, q⟩ := Nat.exists_eq_add_of_le l1; exact top (by rw [en, q, going_stuck this])
        · obtain ⟨k, q⟩ := Nat.exists_eq_add_of_le l1; exact top (by rw [en] at st ⊢; rw [q, going_stuck st])
  · rw [em, e]
/-- No two who stood there came by words of one name. -/
theorem names_apart {s t : Stood} {l l' : List Stood} (e : stood F (all_ h) = l' ++ s :: l) (m : t ∈ l') : t.names ≠ s.names := by
  obtain ⟨n, en⟩ := stood_going (F := F) (T := all_ h)
  have nd := going_once (F := F) (T := all_ h) n
  rw [← en, e, List.filterMap_append, List.filterMap_cons] at nd
  intro q
  -- Whoever came by no word is the last.
  obtain ⟨pre, ep⟩ := started (F := F) (h := h)
  cases bt : t.by_ with
  | none =>
    have : ∀ u ∈ pre, u.by_ ≠ none := by
      have go : ∀ n pre, going F (all_ h) n = pre ++ [⟨none, F.first, F.confirm⟩] → ∀ u ∈ pre, u.by_ ≠ none := fun n => by
        induction n with
        | zero => intro pre e u m; have := congrArg List.length e; simp [going] at this; subst this; cases m
        | succ n ih =>
          intro pre e u m
          unfold going at e; split at e
          · rename_i a ea
            cases pre with
            | nil => cases m
            | cons b pre =>
              rw [List.cons_append] at e
              injection e with e1 e2
              rcases List.mem_cons.mp m with rfl | m
              · obtain ⟨C, hb, _⟩ := next_some ea; rw [← e1, hb]; exact nofun
              · exact ih pre e2 u m
          · exact ih pre e u m
      exact go n pre (en ▸ ep)
    -- So `t`, which others stand below, came by a word.
    have mem : t ∈ pre := by
      have ee : l' ++ s :: l = pre ++ [⟨none, F.first, F.confirm⟩] := e ▸ ep
      obtain ⟨a, b, rfl⟩ := List.append_of_mem m
      have len := congrArg List.length ee
      simp only [List.length_append, List.length_cons, List.length_nil] at len
      have : (pre ++ [⟨none, F.first, F.confirm⟩])[a.length]? = some t := by rw [← ee, List.append_assoc, List.getElem?_append_right (Nat.le_refl _)]; simp
      rw [List.getElem?_append_left (by omega)] at this
      exact List.mem_of_getElem? this
    exact this t mem bt
  | some D =>
    cases bs : s.by_ with
    | none => rw [Stood.names, bt, Stood.names, bs] at q; cases q
    | some E =>
      rw [Stood.names, bt, Stood.names, bs] at q
      have q : D.name = E.name := by simpa using q
      rw [bs] at nd
      have := (List.nodup_append.mp nd).2.2 D.name (List.mem_filterMap.mpr ⟨t, m, by rw [bt]; rfl⟩) E.name (.head _)
      exact this q

/-! ## Handing over -/

/-- `Y` say yes to `C`: whoever gets the place, unless that is whoever hands it on, and more than half of those who are asked. -/
structure Confirms (k : Nat) (asks : List Who) (C : Record) (x : Who) (Y : List Record) : Prop where
  day : ∀ y ∈ Y, y.day ≠ none
  /-- Whoever gets the place says yes first, and everybody else had heard of that. -/
  own : x = C.who ∨ ∃ y ∈ Y, y.who = x ∧ ∀ z ∈ Y, z.who = x ∨ y.name ∈ z.heard
  half : MoreThanHalf k asks fun d => ∃ y ∈ Y, y.who = d
/-- A day on which all of them had said yes. -/
theorem last_day (Y : List Record) (d : ∀ y ∈ Y, y.day ≠ none) : ∃ e, ∀ y ∈ Y, ∃ f, y.day = some f ∧ f ≤ e := by
  induction Y with
  | nil => exact ⟨0, fun _ m => nomatch m⟩
  | cons y Y ih =>
    obtain ⟨e, all⟩ := ih fun y m => d y (.tail _ m)
    obtain ⟨f, ef⟩ := Option.ne_none_iff_exists'.mp (d y (.head _))
    refine ⟨max e f, fun z m => ?_⟩
    rcases List.mem_cons.mp m with rfl | m
    · exact ⟨f, ef, Nat.le_max_right _ _⟩
    · obtain ⟨f', e', l⟩ := all z m; exact ⟨f', e', Nat.le_trans l (Nat.le_max_left _ _)⟩
/-- Then the line is one longer. -/
theorem handing_line {s0 : Stood} (e0 : (stood F (all_ h))[0]? = some s0) {C : Record} {Y : List Record} (f : Fits h C Y) (who : C.who = s0.who) (un : C.under = s0.names) {x k l} (b : C.body = .says (.hand x k l)) (sec : F.code C.who k) (y : Confirms F.liars s0.asks C x Y) :
    stood F (all_ (after_ h C Y)) = ⟨some C, x, asksAfter (stood F (all_ h)) C⟩ :: stood F (all_ h) := by
  obtain ⟨e, days⟩ := last_day Y y.day
  have yes : ∀ {d}, (∃ y ∈ Y, y.who = d) → Yes (all_ (after_ h C Y)) C.name d (· ≤ e) := fun ⟨z, m, w⟩ => have ⟨f', q, l⟩ := days z m; ⟨z, f', (all_after f).mpr (.inl m), w, (f.yes z m).2.2, q, l⟩
  obtain ⟨l0, el⟩ : ∃ l0, stood F (all_ h) = s0 :: l0 := by cases q : stood F (all_ h) with | nil => rw [q] at e0; cases e0 | cons a l => rw [q] at e0; cases e0; exact ⟨l, rfl⟩
  have could : Could F (all_ (after_ h C Y)) (stood F (all_ h)) C x e := by
    refine ⟨.inl ⟨(all_after f).mpr (.inr (.inl rfl)), ⟨s0, by rw [el]; rfl, un, .inl who, half_up (fun d z => ⟨yes z, ?_⟩) y.half⟩, ⟨k, l, b, sec⟩, y.own.imp id fun ⟨y, m, w, _⟩ => yes ⟨y, m, w⟩⟩, fun t m D bD => (f.new D (stood_all t m D bD).1).1⟩
    rcases y.own with o | ⟨y0, m0, w0, all⟩
    · exact .inl o
    · obtain ⟨z, mz, wz⟩ := z
      rcases all z mz with q | q
      · exact .inr (.inl (wz.symm.trans q))
      · exact .inr (.inr ⟨z, y0, (all_after f).mpr (.inl mz), wz, (f.yes z mz).2.2, (all_after f).mpr (.inl m0), w0, (f.yes y0 m0).2.2, q⟩)
  exact comes_next f ⟨e, could⟩ fun s l' pre z e' est pn c => by
    -- It names the place of whoever stands there now, and no other.
    have : s0 ∈ pre := by cases pre with | nil => exact absurd rfl pn | cons a pre => rw [el] at est; cases est; exact .head _
    rcases c.1 with ⟨_, ⟨_, hd, u, _⟩, _⟩ | ⟨_, _, _, _, _, _, _, _, _, _, _, _, bV, _⟩
    · cases hd; exact names_apart est this (un ▸ u)
    · rw [b] at bV; cases bV
/-- **Whoever stands first can hand that place over**, with their recovery secret, to anybody. As soon as those have said yes who are asked, it is theirs, and the word counts. -/
theorem handing_works {s0 : Stood} (e0 : (stood F (all_ h))[0]? = some s0) {C : Record} {Y : List Record} (f : Fits h C Y) (who : C.who = s0.who) (un : C.under = s0.names) {x k l} (b : C.body = .says (.hand x k l)) (sec : F.code C.who k) (y : Confirms F.liars s0.asks C x Y) :
    (placed F g).counts (after_ h C Y) C ∧ (∀ p, (placed F g).owner (after_ h C Y) p (some x)) ∧ ∀ p r, r ≠ .settle → (placed F g).now (after_ h C Y) x p r := by
  have line_ := handing_line e0 f who un b sec y
  have used : Used F (after_ h C Y) C := by
    obtain ⟨m, _, c⟩ := came (F := F) (h := after_ h C Y) (m := 0) (by rw [line_]; rfl) rfl
    exact ⟨m, _, c⟩
  have own : ∀ p, (placed F g).owner (after_ h C Y) p (some x) := fun p => ⟨_, by rw [line_]; rfl, rfl⟩
  refine ⟨used_counts used, own, fun p r nr => .inr ⟨nr, .inl ?_⟩⟩
  obtain ⟨t0, a, at0, _⟩ := now_first (F := F) (after_ h C Y) p
  rw [line_] at a; cases a
  exact ⟨0, at0, .inr fun _ d _ _ l => absurd l (Nat.not_lt_zero _)⟩
/-- **Whoever was named takes over**, once more than half of those have said yes who are asked, each on a day that is late enough, and at least one other than themselves. What whoever stood there did goes on counting. -/
theorem taking_works (one : OneName h) {s0 : Stood} (e0 : (stood F (all_ h))[0]? = some s0) {N : Record} (hN : all_ h N) (who : N.who = s0.who) (un : N.under = s0.names) (st : seat N = 0) {x wait day} (bN : N.body = .says (.follows .manage x wait)) (dN : N.day = some day)
    {V : Record} {Y : List Record} (f : Fits h V Y) (vw : V.who = x) (b : V.body = .says (.takeOver N.name)) (days : ∀ y ∈ Y, ∃ e, y.day = some e ∧ day + wait ≤ e) (half : MoreThanHalf F.liars s0.asks fun d => d = x ∨ ∃ y ∈ Y, y.who = d) (other : ∃ d ∈ s0.asks, d ≠ x ∧ ∃ y ∈ Y, y.who = d) :
    (placed F g).counts (after_ h V Y) V ∧ (∀ p, (placed F g).owner (after_ h V Y) p (some x)) ∧ ∀ p r, r ≠ .settle → (placed F g).now (after_ h V Y) x p r := by
  obtain ⟨e, last⟩ := last_day Y fun y m => by obtain ⟨_, q, _⟩ := days y m; rw [q]; exact nofun
  have yes : ∀ {d}, (∃ y ∈ Y, y.who = d) → Yes (all_ (after_ h V Y)) V.name d fun a => day + wait ≤ a ∧ a ≤ e := fun ⟨z, m, w⟩ => by
    obtain ⟨f', q, l⟩ := last z m; obtain ⟨f2, q2, l2⟩ := days z m
    rw [q] at q2; cases q2
    exact ⟨z, f', (all_after f).mpr (.inl m), w, (f.yes z m).2.2, q, l2, l⟩
  obtain ⟨l0, el⟩ : ∃ l0, stood F (all_ h) = s0 :: l0 := by cases q : stood F (all_ h) with | nil => rw [q] at e0; cases e0 | cons a l => rw [q] at e0; cases e0; exact ⟨l, rfl⟩
  have could : Could F (all_ (after_ h V Y)) (stood F (all_ h)) V x e := by
    refine ⟨.inr ⟨(all_after f).mpr (.inr (.inl rfl)), vw, N, (all_after f).mpr (.inr (.inr hN)), s0, by rw [el]; rfl, who, un, st, wait, day, by rw [vw]; exact bN, b, dN, half_up (fun _ z => z.imp (fun z => z.trans vw.symm) yes) half, other.imp fun _ z => ⟨z.1, by rw [vw]; exact z.2.1, yes z.2.2⟩⟩, fun t m D bD => ?_⟩
    exact (f.new D (stood_all t m D bD).1).1
  have line_ := comes_next f ⟨e, could⟩ fun s l' pre z e' est pn c => by
    have : s0 ∈ pre := by cases pre with | nil => exact absurd rfl pn | cons a pre => rw [el] at est; cases est; exact .head _
    rcases c.1 with ⟨_, _, ⟨_, _, bV, _⟩, _⟩ | ⟨_, _, N', hN', _, hd, _, u, _, _, _, b1, bV, _⟩
    · rw [b] at bV; cases bV
    · cases hd
      -- The naming is known by its name.
      have : N' = N := by
        rw [b] at bV
        have nm : N'.name = N.name := by injection bV with q; injection q with q; exact q.symm
        rcases (all_after f).mp hN' with m | q | a
        · rw [(f.yes _ m).2.2] at b1; cases b1
        · subst q; rw [b] at b1; cases b1
        · exact one _ _ a.1 hN.1 nm
      subst this; exact names_apart est (by assumption) (un ▸ u)
  have used : Used F (after_ h V Y) V := by
    obtain ⟨m, _, c⟩ := came (F := F) (h := after_ h V Y) (m := 0) (by rw [line_]; rfl) rfl
    exact ⟨m, _, c⟩
  have own : ∀ p, (placed F g).owner (after_ h V Y) p (some x) := fun p => ⟨_, by rw [line_]; rfl, rfl⟩
  refine ⟨used_counts used, own, fun p r nr => .inr ⟨nr, .inl ?_⟩⟩
  obtain ⟨t0, a, at0, _⟩ := now_first (F := F) (after_ h V Y) p
  rw [line_] at a; cases a
  exact ⟨0, at0, .inr fun _ d _ _ l => absurd l (Nat.not_lt_zero _)⟩

/-! ## And nothing comes back -/

/-- **Nobody gets the first place by themselves, and nobody follows too early.** Whoever stands there now began the document, or more than half of those who were asked have said yes, and if they came as a successor, each of these on a day that is at least as many days after they were named as that word says. -/
theorem nobody_early {s : Stood} {l : List Stood} (e : stood F (all_ h) = s :: l) : (s.by_ = none ∧ s.who = F.first ∧ l = []) ∨ ∃ C t l', s.by_ = some C ∧ l = t :: l' ∧ (placed F g).counts h C ∧
    ((∃ k m, C.body = .says (.hand s.who k m) ∧ F.code C.who k ∧ MoreThanHalf F.liars t.asks fun d => Yes (all_ h) C.name d fun _ => True) ∨
      ∃ N wait day, all_ h N ∧ N.who = t.who ∧ N.body = .says (.follows .manage s.who wait) ∧ N.day = some day ∧ C.who = s.who ∧ C.body = .says (.takeOver N.name) ∧
        (MoreThanHalf F.liars t.asks fun d => d = s.who ∨ Yes (all_ h) C.name d (day + wait ≤ ·)) ∧ ∃ d ∈ t.asks, d ≠ s.who ∧ Yes (all_ h) C.name d (day + wait ≤ ·)) := by
  have got : (stood F (all_ h))[0]? = some s := by rw [e]; rfl
  have more_ : ∀ {n d w w'}, (∀ a, w a → w' a) → Yes (all_ h) n d w → Yes (all_ h) n d w' := fun i ⟨a, e, b, c, d, f, z⟩ => ⟨a, e, b, c, d, f, i _ z⟩
  cases bs : s.by_ with
  | none =>
    refine .inl ⟨rfl, ?_⟩
    obtain ⟨pre, ep⟩ := started (F := F) (h := h)
    cases pre with
    | nil => rw [e] at ep; cases ep; exact ⟨rfl, rfl⟩
    | cons a pre =>
      -- Then somebody else is the last, who came by no word either.
      rw [e] at ep; injection ep with e1 e2
      exact absurd (by unfold Stood.names; rw [bs]) (names_apart (t := s) (s := ⟨none, F.first, F.confirm⟩) (l := []) (l' := s :: pre) (by rw [e, e2]; rfl) (.head _))
  | some C =>
    obtain ⟨n, en, c⟩ := came got bs
    rw [e] at en; simp only [Nat.zero_add, List.drop_succ_cons, List.drop_zero] at en
    rw [en] at c
    have cc : Counting_ F g h C := used_counts ⟨n, _, by rw [en]; exact c⟩
    refine .inr ?_
    rcases c.choose_spec.1.1 with ⟨_, ⟨t, hd, _, _, m⟩, ⟨k, i, b, sec⟩, _⟩ | ⟨_, cw, N, hN, t, hd, nw, _, _, wait, day, b1, b2, b3, m⟩
    · obtain ⟨l', el⟩ : ∃ l', l = t :: l' := by cases l with | nil => cases hd | cons a l => cases hd; exact ⟨l, rfl⟩
      exact ⟨C, t, l', rfl, el, cc, .inl ⟨k, i, b, sec, half_up (fun _ z => more_ (fun _ _ => trivial) z.1) m⟩⟩
    · obtain ⟨l', el⟩ : ∃ l', l = t :: l' := by cases l with | nil => cases hd | cons a l => cases hd; exact ⟨l, rfl⟩
      exact ⟨C, t, l', rfl, el, cc, .inr ⟨N, wait, day, hN, nw, by rw [← cw]; exact b1, b3, cw, b2, half_up (fun _ z => z.imp (fun z => z.trans cw) (more_ (fun _ => And.left))) m.1, m.2.imp fun _ z => ⟨z.1, by rw [← cw]; exact z.2.1, more_ (fun _ => And.left) z.2.2⟩⟩⟩
/-- **Nothing that the old place says counts, unless whoever handed it on lets it stay** (RIGHTS-34). They stood there only once (`only`), and handed it on by `H`. What they say without the list of `H`, and under no permission that somebody else gave them, does not count, however old it says that it is. What they settled is for good, and a word on which somebody's place rests stays (`Bears`). -/
theorem old_place {m : Nat} {s : Stood} {H : Record} (at_ : (stood F (all_ h))[m]? = some s) (gave : Gave (stood F (all_ h)) m H) (only : ∀ i t, (stood F (all_ h))[i]? = some t → t.who = s.who → i = m)
    {u : Record} {v x} (uw : u.who = s.who) (b : u.body = .says v) (t : v.takes = some x) (xs : x ≠ .settle) (no : ¬ Stays h u.part s H u) (nb : ¬ (placed F g).Bears h u)
    (perm : ∀ a, (placed F g).counts h a → a.name ∈ u.under ∨ u.name ∈ known a → ∀ y t q, a.body ≠ .says (.give u.who y t q)) : ¬ (placed F g).counts h u := by
  intro c
  have may := (placed_lawful F g).entitled c b t
  rcases may with ⟨e, _⟩ | ⟨_, ⟨_, e, _⟩ | ⟨k, _, a, st, _⟩⟩
  · exact xs e
  · obtain ⟨t', a, w, _, z⟩ := of_some e
    have := only _ t' a (w.symm.trans uw); subst this
    rw [at_] at a; cases a
    exact z.elim (fun f => nb (fixed_bears f)) fun all => no (all H gave)
  · obtain ⟨y, t', l, ba, _⟩ := give_of st.2.1 st.2.2.1
    have ar := Ranks.target_right st.2.1.1
    refine perm a ⟨st.1.here.1, ⟨_, ba⟩, by rw [ite_eq_left ar, show a.part = u.part from st.1.here.2]; exact st.1⟩ (st.2.2.2.1 u rfl) y t' l ba
end Placed
end Ecrdt.One
