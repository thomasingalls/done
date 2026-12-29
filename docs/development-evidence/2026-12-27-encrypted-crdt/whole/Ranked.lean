import Ranks
/-! **Managers in ranks stand behind the interface**, and keep each law that `Deciding.Lawful` asks for. What ranks mean is said in `Ranks`. What a device writes about rights is in `RanksMeet`.

    `ranked` has the three rights of the 116 statements. `ranks .each` has every right by itself, so somebody can add things and change nothing. All that is shown here holds for both.

    Left out: rules about every part at once, devices, lending, inviting, leaving, handing over, following somebody, taking an ending back, and raising a bound. Such a word counts if its maker had the right
    to say it, and nothing follows from it here. Each of these is a layer of its own around this one. No act is testimony, because heights decide. -/
namespace Ecrdt.One
open Ranks

/-- A word about a right that `r` takes, or about whose word decides that. Or something that `r` was made under, perhaps by way of others: once that is here, `r` can be refused where nobody could tell before. -/
def Ranks.HasSay (g : Grouping) (T : Record → Prop) (s r : Record) (x : Right) : Prop := (∃ k, g.of x = some k ∧ Concerns g (more s T) r.who k s) ∨ Traced T s r
/-- This ending counts, and every permission that they have for this puts them below whoever made it. -/
def Ranks.Reaching (g : Grouping) (T : Record → Prop) (d : Record) (w : Who) (x : Right) : Prop := w ≠ 0 ∧ ∃ k, g.of x = some k ∧ Ending g (Counts g T) w k d ∧
  ∀ r, Counts g T r → About g r w k → gives r = true → height d < seat r
/-- What an ending of this right has to honour: what they did in this part that is here and not shut out, also in a form that this release cannot read. What they said about somebody who came in, if it rests on that right as well (`Record.also`), so that whoever came in by it keeps it. What they said by that right that counts, but
    not what they lent. And whatever all the endings before it honour, if there are any, whether or not it is here. -/
def Ranks.Due (g : Grouping) (h : List Fact) (p : Part) (w : Who) (x : Right) (n : Name) : Prop := ∃ k, g.of x = some k ∧
  ((∃ r y, g.of y = some k ∧ r.name = n ∧ r.who = w ∧ r.part = p ∧ ¬ Shut g (At h p) w (some r) y ∧
      (Here h r ∧ (¬ r.isWord ∧ y.ofActs = true ∨ r.also y) ∨ (∃ m, .newer r y m ∈ h) ∧ r.doc = home ∧ .record r ∉ h)) ∨
    (∃ r v y, At h p r ∧ r.name = n ∧ r.who = w ∧ r.body = .says v ∧ v.takes = some y ∧ g.of y = some k ∧ (∀ u z, v ≠ .lend u z) ∧ Says g (At h p) r) ∨
    (∃ d, Ending g (Counts g (At h p)) w k d) ∧ ∀ d, Ending g (Counts g (At h p)) w k d → n ∈ known d)
open Classical in
noncomputable def ranks (g : Grouping) : Deciding where
  counts h s := Here h s ∧ Says g (At h s.part) s
  may h r x := Has g (At h r.part) r.who (some r) x
  out h r x := Shut g (At h r.part) r.who (some r) x
  now h w p x := Has g (At h p) w none x
  acts _ _ _ := True
  once h r := r.who = 0 ∨ ∃ k q, g.of .add = some k ∧ Backed g (At h r.part) q ∧ About g q r.who k ∧ gives q = true ∧ q.name ∈ r.under
  most _ _ _ := 100000
  say h s r x := s.part = r.part ∧ HasSay g (At h r.part) s r x
  tells _ _ := False
  ends h d w p x := d.part = p ∧ Reaching g (At h p) d w x
  cites h w p x := h.filterMap fun | .record r => if ∃ k, g.of x = some k ∧ Stands g (Counts g (At h p)) w k none r then some r.name else none | _ => none
  due h w p := Due g h p w
  joint x y := ∃ k, g.of x = some k ∧ g.of y = some k
  owner _ _ o := o = some 0
/-- The managers of the 116 statements. -/
noncomputable def ranked : Deciding := ranks .today

theorem Agree.at_ {p q : Part} {h k : List Fact} (s : Agree p h k) (n : Near p q) : At h q = At k q := by
  have one : ∀ {h k : List Fact}, Agree p h k → ∀ r, At h q r → At k q r := fun s r a => ⟨⟨(s (.record r) ⟨a.1.2, by rw [a.2]; exact n⟩).mp a.1.1, a.1.2⟩, a.2⟩
  exact funext fun r => propext ⟨one s r, one (fun f i => (s f i).symm) r⟩
theorem at_here {h : List Fact} {s : Record} (d : s.doc = home) : At (.record s :: h) s.part = more s (At h s.part) := funext fun r => propext (by
  constructor
  · rintro ⟨⟨m, a⟩, b⟩; exact (List.mem_cons.mp m).imp (fun q => by cases q; rfl) fun m => ⟨⟨m, a⟩, b⟩
  · rintro (rfl | ⟨⟨m, a⟩, b⟩)
    · exact ⟨⟨.head _, d⟩, rfl⟩
    · exact ⟨⟨.tail _ m, a⟩, b⟩)
theorem at_other {h : List Fact} {s : Record} {p : Part} (no : ¬ (s.doc = home ∧ s.part = p)) : At (.record s :: h) p = At h p := funext fun r => propext
  ⟨fun ⟨⟨m, a⟩, b⟩ => ⟨⟨(List.mem_cons.mp m).resolve_left fun q => no (by cases q; exact ⟨a, b⟩), a⟩, b⟩, fun ⟨⟨m, a⟩, b⟩ => ⟨⟨.tail _ m, a⟩, b⟩⟩
variable {g : Grouping}
theorem no_target {s : Record} (n : aboutRight s = false) : target g s = none := by cases e : target g s with | none => rfl | some q => rw [target_right e] at n; cases n
theorem act_about {s : Record} (act : ¬ s.isWord) : aboutRight s = false := by
  cases e : s.body with | does l => unfold aboutRight; rw [e] | says w => exact absurd ⟨w, e⟩ act
/-- What a word does that counts, or not, to all the others in its part. -/
theorem same_unless {h : List Fact} {s : Record} (no : ¬ (Here (.record s :: h) s ∧ Says g (At (.record s :: h) s.part) s)) (w : s.isWord) (p : Part) (q) : Counts g (At (.record s :: h) p) q ↔ Counts g (At h p) q := by
  by_cases c : s.doc = home ∧ s.part = p
  · obtain ⟨d, rfl⟩ := c
    rw [at_here d] at no ⊢
    cases a : aboutRight s with
    | true => exact idle (fun k => no ⟨⟨.head _, d⟩, w, by rw [ite_eq_left a]; exact k⟩) q
    | false => exact aside (no_target a) q
  · rw [at_other c]
/-- A record that says nothing about any right leaves all of them alone. -/
theorem same_beside {h : List Fact} {s : Record} (n : aboutRight s = false) (p : Part) (q) : (Counts g (At (.record s :: h) p) q ↔ Counts g (At h p) q) ∧ (Backed g (At (.record s :: h) p) q ↔ Backed g (At h p) q) := by
  by_cases c : s.doc = home ∧ s.part = p
  · obtain ⟨d, rfl⟩ := c; rw [at_here d]; exact ⟨aside (no_target n) q, aside_backed (no_target n) q⟩
  · rw [at_other c]; exact ⟨.rfl, .rfl⟩
theorem shut_near {T U : Record → Prop} {w n x} (b : ∀ k, g.of x = some k → (Barred g T w k n ↔ Barred g U w k n)) (a : Has g T w n x ↔ Has g U w n x) : Shut g T w n x ↔ Shut g U w n x :=
  and_congr (forall_congr' fun k => forall_congr' (b k)) (not_congr a)
theorem shut_all {T U : Record → Prop} (c : ∀ q, Counts g T q ↔ Counts g U q) (b : ∀ q, Backed g T q ↔ Backed g U q) (w n x) : Shut g T w n x ↔ Shut g U w n x :=
  shut_near (fun _ _ => barred_near (fun q _ => c q) (fun q _ _ => b q) n) (has_all c w n x)
theorem first_has {T : Record → Prop} {w n x} (e : w = 0) : Has g T w n x := .inl e
/-- **Whoever stands first alone settles.** -/
theorem settles {T : Record → Prop} {w n} (y : Has g T w n .settle) : w = 0 := y.resolve_right fun ⟨_, e, _⟩ => by rw [g.settle] at e; cases e

/-- Every permission that counts goes back to whoever stands first. So nobody has one to whom nobody else ever gave anything. -/
theorem nobody_given {h : List Fact} {G : Who → Prop} (nf : ∀ w, G w → w ≠ 0) (cl : ∀ s w, Here h s → Favours h s w → G w → G s.who) :
    ∀ p r, Counts g (At h p) r → gives r = true → ∀ w k, About g r w k → ¬ G w := fun p => byHeight fun r ih c gs w k ab gw => by
    have ⟨⟨hr, _⟩, up⟩ := counts_iff.mp c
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
    · exact nf _ gm e
    · exact ih q (Nat.lt_of_lt_of_le (lower st.2.1 st.2.2.1) wi.1) st.1 st.2.2.1 _ _ st.2.1 gm
/-- Whoever was never let in has nothing, however many people they invent who let each other in. -/
theorem ranks_given (g : Grouping) {h : List Fact} {G : Who → Prop} (nf : ∀ w, G w → w ∉ (ranks g).first) (cl : ∀ s w, Here h s → Favours h s w → G w → G s.who) :
    (∀ w p x, G w → ¬ (ranks g).now h w p x) ∧ ∀ r x, G r.who → ¬ (ranks g).may h r x := by
  have nf : ∀ w, G w → w ≠ 0 := fun w gw e => nf w gw (by rw [e]; exact .head _)
  have none_ := nobody_given (g := g) nf cl
  have none' : ∀ p w n x, G w → ¬ Has g (At h p) w n x := fun p w n x gw i => i.elim (nf w gw) fun ⟨k, _, r, st, _⟩ => none_ p r st.1 st.2.2.1 w k st.2.1 gw
  exact ⟨fun w p x gw => none' p w none x gw, fun r x gw => none' _ _ _ x gw⟩
theorem ranks_lawful (g : Grouping) : (ranks g).Lawful where
  given nf cl := ⟨fun w p x gw _ => (ranks_given g nf cl).1 w p x gw, fun r x gr _ => (ranks_given g nf cl).2 r x gr⟩
  nearby {p h k} s w := by
    have now : ∀ x, Has g (At h p) w none x ↔ Has g (At k p) w none x := fun x => by rw [s.at_ (.inl rfl)]
    exact ⟨fun _ => .rfl, fun _ => now .read⟩
  readers := ⟨id, fun n _ => n⟩
  apart o := o.elim
  entitled {h s w x} c b t := by
    show Has g (At h s.part) s.who (some s) x
    have ⟨_, _, c⟩ := (c : Here h s ∧ Says g (At h s.part) s)
    split at c
    · rename_i a
      have m : x = .manage := by unfold aboutRight at a; rw [b] at a; cases w <;> first | (cases t; rfl) | cases a
      subst m
      exact (counts_iff.mp c).2.imp id fun ⟨r, st, _⟩ => ⟨.manage, g.manage, r, st, nofun⟩
    · exact c w x b t
  here x := ⟨x.1, x.2.1⟩
  near {p h k} s := by
    refine ⟨fun r n => ?_, fun r e => ?_, fun w => ⟨rfl, fun x => ?_⟩⟩
    · show _ ∧ Says g (At h r.part) r ↔ _ ∧ Says g (At k r.part) r; rw [s.at_ n]
      exact and_congr_left fun _ => ⟨fun x => ⟨(s (.record r) ⟨x.2, n⟩).mp x.1, x.2⟩, fun x => ⟨(s (.record r) ⟨x.2, n⟩).mpr x.1, x.2⟩⟩
    · have e := s.at_ (q := r.part) (.inl e); simp only [ranks, e, and_self, implies_true]
    · show Has g (At h p) w none x ↔ Has g (At k p) w none x; rw [s.at_ (.inl rfl)]
  device _ _ _ := .rfl
  one m o := o.2 m
  idle {h s} w _ no := have all := same_unless no w; ⟨fun r x => has_all (all r.part) _ _ x, fun w p x => has_all (all p) w none x⟩
  quiet {h s r x} _ no := by
    by_cases c : s.doc = home ∧ s.part = r.part
    · obtain ⟨d, e⟩ := c
      have no : ¬ HasSay g (At h r.part) s r x := fun q => no ⟨e, q⟩
      have ⟨far, off⟩ := not_or.mp no
      have T' : At (.record s :: h) r.part = more s (At h r.part) := by rw [← e]; exact at_here d
      -- What was once allowed under what `r` names is the same.
      have once : ∀ q, q.name ∈ r.under → (Backed g (more s (At h r.part)) q ↔ Backed g (At h r.part) q) := fun q m => by
        refine ⟨fun b => ?_, backed_mono fun _ => .inr⟩
        have ne : q ≠ s := fun e => off (.own r (e ▸ m))
        have wo : q.isWord := by cases b with | first _ _ is _ => exact about_word is.choose_spec.choose_spec | under _ _ _ is => exact about_word is.choose_spec.choose_spec
        exact backed_untraced b ne fun t => off (.on r q ((more_but ne).mp b.here) wo m t)
      have near : ∀ k, g.of x = some k → ∀ q, About g q r.who k → (Counts g (more s (At h r.part)) q ↔ Counts g (At h r.part) q) := fun k e q ab =>
        counts_far (fun c => far ⟨k, e, c⟩) q (.about q ab)
      have has : Has g (more s (At h r.part)) r.who (some r) x ↔ Has g (At h r.part) r.who (some r) x := by
        cases e : g.of x with
        | none => unfold Has; simp [e]
        | some k => exact has_near (near k e) x e _
      refine ⟨?_, ?_, fun _ => ?_⟩
      · show Has g (At (.record s :: h) r.part) _ _ _ ↔ _; rw [T']; exact has
      · show Shut g (At (.record s :: h) r.part) _ _ _ ↔ _; rw [T']
        refine shut_near (fun k e => ?_) has
        -- Nothing that `r` names is here now and was not before.
        refine or_congr (and_congr (exists_congr fun d => and_congr_left fun _ => ending_same (near k e)) (or_congr (granted_near (near k e) _) ?_)) (exists_congr fun q => ?_)
        · refine forall_congr' fun c => forall_congr' fun hc => forall_congr' fun m => forall_congr' fun mm => exists_congr fun q => exists_congr fun j => ?_
          cases hc
          exact and_congr_left fun q => once _ (q.2 ▸ mm)
        · constructor
          · rintro ⟨b, c, ab, al, cv⟩; exact ⟨(once q (cv r rfl)).mp b, fun x => c ((near k e q ab).mpr x), ab, al, cv⟩
          · rintro ⟨b, c, ab, al, cv⟩; exact ⟨(once q (cv r rfl)).mpr b, fun x => c ((near k e q ab).mp x), ab, al, cv⟩
      · show _ ∨ _ ↔ _ ∨ _; rw [T']
        exact or_congr .rfl (exists_congr fun k => exists_congr fun q => ⟨fun ⟨a, b, c, d, e⟩ => ⟨a, (once q e).mp b, c, d, e⟩, fun ⟨a, b, c, d, e⟩ => ⟨a, (once q e).mpr b, c, d, e⟩⟩)
    · have e : At (.record s :: h) r.part = At h r.part := at_other c
      simp only [ranks, e, and_self, implies_true]
  still {h x} act _ := by
    have same := fun p q => same_beside (g := g) (h := h) (act_about act) p q
    have ha : ∀ p w n y, Has g (At (.record x :: h) p) w n y ↔ Has g (At h p) w n y := fun p => has_all fun q => (same p q).1
    refine ⟨fun s => ?_, fun r => ⟨fun y => ⟨ha _ _ _ y, shut_all (fun q => (same _ q).1) (fun q => (same _ q).2) _ _ y⟩, ?_⟩, fun w p => ⟨rfl, fun y => ha p w none y⟩⟩
    · show _ ∧ Says g (At (.record x :: h) s.part) s ↔ _ ∧ Says g (At h s.part) s
      unfold Says
      have here : s.isWord → (Here (.record x :: h) s ↔ Here h s) := fun w =>
        ⟨fun ⟨i, d⟩ => ⟨(List.mem_cons.mp i).resolve_left fun q => act (by cases q; exact w), d⟩, fun ⟨i, d⟩ => ⟨.tail _ i, d⟩⟩
      simp only [ha, (same s.part s).1]
      exact ⟨fun ⟨a, w, z⟩ => ⟨(here w).mp a, w, z⟩, fun ⟨a, w, z⟩ => ⟨(here w).mpr a, w, z⟩⟩
    · show _ ∨ _ ↔ _ ∨ _; simp only [(same r.part _).2]
  somebody _ := ⟨0, .inl rfl⟩
  settled {h s q l} b c later := by
    have ⟨a, w, c⟩ := (c : Here h s ∧ Says g (At h s.part) s)
    have n : aboutRight s = false := by unfold aboutRight; rw [b]
    rw [n] at c
    refine ⟨⟨List.mem_append_left _ a.1, a.2⟩, w, ?_⟩
    rw [n]; intro v x e t; rw [b] at e; cases e; cases t; exact .inl (settles (c _ _ b rfl))
  bound _ _ _ _ _ := rfl
  dropped {h s m} b c later := by
    have ⟨a, w, c⟩ := (c : Here h s ∧ Says g (At h s.part) s)
    have n : aboutRight s = false := by unfold aboutRight; rw [b]
    rw [n] at c
    refine ⟨⟨List.mem_append_left _ a.1, a.2⟩, w, ?_⟩
    rw [n]; intro v x e t; rw [b] at e; cases e; cases t; exact .inl (settles (c _ _ b rfl))
  steady {h s t} w ne no := by
    by_cases c : s.doc = home ∧ s.part = t.part
    · obtain ⟨d, e⟩ := c
      have T' : At (.record s :: h) t.part = more s (At h t.part) := by rw [← e]; exact at_here d
      have no : ∀ x, ¬ HasSay g (At h t.part) s t x := fun x q => no x ⟨e, q⟩
      have here : Here (.record s :: h) t ↔ Here h t := ⟨fun ⟨m, d⟩ => ⟨(List.mem_cons.mp m).resolve_left fun q => ne (by cases q; rfl), d⟩, fun ⟨m, d⟩ => ⟨.tail _ m, d⟩⟩
      have near : ∀ x k, g.of x = some k → ∀ q, About g q t.who k → (Counts g (more s (At h t.part)) q ↔ Counts g (At h t.part) q) := fun x k e q ab =>
        counts_far (fun c => (not_or.mp (no x)).1 ⟨k, e, c⟩) q (.about q ab)
      show _ ∧ Says g (At (.record s :: h) t.part) t ↔ _ ∧ Says g (At h t.part) t
      rw [T']
      refine and_congr here (and_congr_right fun _ => ?_)
      split
      · rw [counts_iff, counts_iff, more_but ne]
        exact and_congr_right fun _ => or_congr .rfl (exists_congr fun a => and_congr_left fun _ => stands_same fun q _ ab => near .manage .manage g.manage q ab)
      · refine forall_congr' fun v => forall_congr' fun x => forall_congr' fun _ => forall_congr' fun _ => ?_
        cases e : g.of x with
        | none => unfold Has; simp [e]
        | some k => exact has_near (near x k e) x e _
    · have e : At (.record s :: h) t.part = At h t.part := at_other c
      have here : Here (.record s :: h) t ↔ Here h t := ⟨fun ⟨m, d⟩ => ⟨(List.mem_cons.mp m).resolve_left fun q => ne (by cases q; rfl), d⟩, fun ⟨m, d⟩ => ⟨.tail _ m, d⟩⟩
      show _ ∧ Says g (At (.record s :: h) t.part) t ↔ _ ∧ Says g (At h t.part) t; rw [e]; exact and_congr here .rfl
  reading {h s u} b su x sx := by
    -- If it is about any right, then about one to see something.
    have tg : ∀ {v j}, target g s = some (v, j) → ∃ y, y.sees = true ∧ g.of y = some j := fun {v j} e => by
      unfold target at e; rw [b] at e
      cases u <;> first | cases su | cases e | (obtain ⟨_, e', e''⟩ := Option.map_eq_some_iff.mp e; cases e''; exact ⟨_, su, e'⟩)
    have all : ∀ p v n, Has g (At (.record s :: h) p) v n x → Has g (At (.record s.mum :: h) p) v n x := fun p v n i => by
      by_cases c : s.doc = home ∧ s.part = p
      · obtain ⟨d, rfl⟩ := c
        rw [at_here d] at i
        have e : At (.record s.mum :: h) s.part = more s.mum (At h s.part) := at_here (s := s.mum) d
        rw [e]
        refine i.imp id fun ⟨k, e, r, st, z⟩ => ⟨k, e, r, ?_, z⟩
        have ne : ∀ v, ¬ Concerns g (more s (At h s.part)) v k s := fun v c => by
          cases c with
          | about _ a => obtain ⟨y, sy, e'⟩ := tg a.1; exact (g.sees x y sx sy).elim (fun z => z (e.trans e'.symm)) fun z => by rw [e] at z; cases z
          | decides _ v' a => obtain ⟨y, sy, e'⟩ := tg a.1; exact (g.sees .manage y rfl sy).elim (fun z => z (g.manage.trans e'.symm)) fun z => by rw [g.manage] at z; cases z
        have mum : target g s.mum = none := rfl
        exact stands_near (fun q _ ab => (counts_far (ne v) q (.about q ab)).trans (aside mum q).symm) st
      · rw [at_other c] at i; rw [at_other (s := s.mum) c]; exact i
    exact ⟨fun r => all _ _ _, fun v p => all _ _ _⟩
theorem ranked_lawful : ranked.Lawful := ranks_lawful _
end Ecrdt.One
