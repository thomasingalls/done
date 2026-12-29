import RanksMeet
import Open
/-! **What each way of deciding says of itself is so** (`Deciding.Frank`), for managers in ranks and for managers who are all equal. So where the lines of the first layer leave something out because a word has a say, or because an act is testimony, or
    because there is no room, that is because it is so, and not because whoever decides says yes to everything. -/
namespace Ecrdt.One
open Ranks

/-! ## Managers in ranks -/
section
variable {g : Grouping} {T : Record → Prop}
theorem concerns_up {U : Record → Prop} (up : ∀ r, T r → U r) {w k s} (c : Concerns g T w k s) : Concerns g U w k s := by
  induction c with
  | about r is => exact .about r is
  | decides r s is here _ ih => exact .decides r s is (up s here) ih
theorem stop_of {d : Record} {w k} (ab : About g d w k) (n : gives d = false) : ∃ y l, d.body = .says (.stop w y l) ∧ g.of y = some k := by
  have t := ab.1; unfold target at t; unfold gives at n
  cases e : d.body with
  | does _ => rw [e] at t; cases t
  | says v => rw [e] at t n; cases v <;> first | (cases t; done) | (cases n; done) | (obtain ⟨_, x, q⟩ := Option.map_eq_some_iff.mp t; cases q; exact ⟨_, _, rfl, x⟩)
theorem give_of {d : Record} {w k} (ab : About g d w k) (n : gives d = true) : ∃ y t l, d.body = .says (.give w y t l) ∧ g.of y = some k := by
  have t := ab.1; unfold target at t; unfold gives at n
  cases e : d.body with
  | does _ => rw [e] at t; cases t
  | says v => rw [e] at t n; cases v <;> first | (cases t; done) | (cases n; done) | (obtain ⟨_, x, q⟩ := Option.map_eq_some_iff.mp t; cases q; exact ⟨_, _, _, rfl, x⟩)
/-- Whoever says something about a right that counts once had the right to say it, from whoever let them in, and so on up to whoever stands first. -/
theorem counts_had {h : List Fact} {p : Part} : ∀ q, Counts g (At h p) q → (ranks g).Had h q.who .manage := by
  refine byHeight fun q ih c => ?_
  rcases (counts_iff.mp c).2 with e | ⟨a, st, wi⟩
  · exact .first _ _ (by rw [e]; exact .head _)
  · obtain ⟨y, t, l, b, ey⟩ := give_of st.2.1 st.2.2.1
    exact .by_manager st.1.here.1 b ⟨_, b, .inl rfl, .inr (.inr ⟨_, ey, g.manage⟩)⟩ rfl (ih a (Nat.lt_of_lt_of_le (lower st.2.1 st.2.2.1) wi.1) st.1)
/-- Whoever has something has it from the beginning, or somebody gave it to them who could. -/
theorem has_source {h : List Fact} {w : Who} {p : Part} {n : Option Record} {x : Right} (i : Has g (At h p) w n x) : (ranks g).Had h w x := by
  rcases i with e | ⟨k, ek, r, st, _⟩
  · exact .first _ _ (by rw [e]; exact .head _)
  · obtain ⟨y, t, l, b, ey⟩ := give_of st.2.1 st.2.2.1
    exact .by_manager st.1.here.1 b ⟨_, b, .inl rfl, .inr (.inr ⟨k, ey, ek⟩)⟩ rfl (counts_had r st.1)
/-- Whoever ends that somebody manages speaks against them. -/
theorem ending_against {h : List Fact} {p : Part} {d : Record} {w : Who} (c : Counts g (At h p) d) (ab : About g d w .manage) (n : gives d = false) : (ranks g).Against h w := by
  obtain ⟨y, l, b, ey⟩ := stop_of ab n
  exact .inl ⟨d, y, l, ⟨c.here.1, ⟨_, b, rfl⟩, counts_had d c⟩, ⟨_, g.manage, ey⟩, b⟩
/-- **Whoever nobody ever spoke against is there for certain.** -/
theorem ranks_certain {h : List Fact} {p : Part} {w : Who} {o : Option Record} (un : (ranks g).Unopposed h p w o) : Has g (At h p) w none .manage := by
  cases un with
  | first _ is _ =>
    rcases is with e | ⟨_, _, r, st, _⟩
    · exact .inl e
    · exact nomatch st.1.here.1.1
  | given q l _ by_ each _ _ _ _ _ no =>
    obtain ⟨c, sp, t, b⟩ := each q (.head _)
    have ar : aboutRight q = true := by unfold aboutRight; rw [b]
    have cq := c.2.2; rw [ite_eq_left ar, show q.part = p from sp] at cq
    have ab : About g q w .manage := ⟨by unfold target; rw [b]; simp [g.manage], cq.is.choose_spec.choose_spec.2⟩
    exact .inr ⟨_, g.manage, q, ⟨cq, ab, by unfold gives; rw [b], fun _ e => (by cases e), q, .inl rfl, fun d en _ => absurd (ending_against en.1 en.2.1 en.2.2.1) no⟩, nofun⟩

/-! ### Where managers have ranks it makes no difference which of two endings came first -/

/-- The same record, but for what its maker had heard. -/
structure Twin (r r' : Record) : Prop where
  name : r.name = r'.name
  who : r.who = r'.who
  under : r.under = r'.under
  place : r.place = r'.place
  body : r.body = r'.body
  fair : Fair r ↔ Fair r'
theorem Twin.words {r r' : Record} (t : Twin r r') : places r = places r' ∧ height r = height r' ∧ seat r = seat r' ∧ gives r = gives r' ∧ past r = past r' ∧ known r = known r' ∧ ∀ w k, About g r w k ↔ About g r' w k := by
  have pl : places r = places r' := by unfold places; rw [t.body, t.place]
  exact ⟨pl, by unfold height; rw [pl], by unfold seat; rw [pl], by unfold gives; rw [t.body], by unfold past; rw [t.body], by unfold known; rw [t.body], fun w k => by unfold About target; rw [t.body, t.fair]⟩
/-- Two sets of words in which each word of the one has its twin in the other. The permissions are the same, and of two words about the same right of the same person their twins had heard as much of each other. Then the same count. -/
theorem twins_count {T T' : Record → Prop} {R : Record → Record → Prop} (twin : ∀ {r r'}, R r r' → Twin r r') (there : ∀ {r r'}, R r r' → T r ∧ T' r') (to : ∀ r, T r → ∃ r', R r r') (from' : ∀ r', T' r' → ∃ r, R r r')
    (perms : ∀ {r r'}, R r r' → gives r = true → r = r') (heard : ∀ {c c' d d'}, R c c' → R d d' → (∃ w k, About g c w k ∧ About g d w k) → (d.name ∈ c.heard ↔ d'.name ∈ c'.heard)) :
    (∀ r r', R r r' → (Counts g T r ↔ Counts g T' r')) ∧ ∀ w k, (∃ r, Stands g (Counts g T) w k none r) ↔ ∃ r, Stands g (Counts g T') w k none r := by
  -- The endings that reach a seat are twins, if that is known of all words from above it.
  have stand : ∀ {a w k n n'}, (∀ r r', R r r' → height r < seat a → (Counts g T r ↔ Counts g T' r')) → ((∀ c, n = some c → ∃ c', n' = some c' ∧ c.name = c'.name ∧ c.under = c'.under) ∧ ∀ c', n' = some c' → ∃ c, n = some c ∧ c.name = c'.name ∧ c.under = c'.under) →
      (Stands g (Counts g T) w k n a ↔ Stands g (Counts g T') w k n' a) := by
    intro a w k n n' ih same
    have cov : ∀ {q}, (Covers q n ↔ Covers q n') ∧ (CitedBy q n ↔ CitedBy q n') := fun {q} => by
      constructor <;> constructor <;> intro cv c e
      · obtain ⟨d, e, a, b⟩ := same.2 c e; rw [← a, ← b]; exact cv d e
      · obtain ⟨d, e, a, b⟩ := same.1 c e; rw [a, b]; exact cv d e
      · obtain ⟨d, e, a, b⟩ := same.2 c e; rw [← b]; exact cv d e
      · obtain ⟨d, e, a, b⟩ := same.1 c e; rw [b]; exact cv d e
    -- A permission is its own twin.
    have perm : ∀ {q}, gives q = true → height q < seat a → (Counts g T q ↔ Counts g T' q) := fun {q} yes lt => by
      constructor <;> intro c
      · obtain ⟨q', x⟩ := to q c.here; cases perms x yes; exact (ih q q x lt).mp c
      · obtain ⟨q', x⟩ := from' q c.here
        have yes' : gives q' = true := ((twin x).words (g := g)).2.2.2.1.trans yes
        cases perms x yes'; exact (ih _ _ x lt).mpr c
    have lifts : ∀ {c c' d d'}, R c c' → R d d' → About g c w k → About g d w k → (Lifts c d ↔ Lifts c' d') := fun {c c' d d'} x y ac ad => by
      unfold Lifts; rw [heard x y ⟨w, k, ac, ad⟩, ((twin x).words (g := g)).2.1, ((twin y).words (g := g)).2.1, (twin x).who, (twin y).who]
    have ends_ : ∀ {d d'}, R d d' → height d < seat a → (Ending g (Counts g T) w k d ↔ Ending g (Counts g T') w k d') := fun {d d'} x lt => by
      have W := (twin x).words (g := g)
      constructor
      · intro ⟨c, ab, no, all⟩
        refine ⟨(ih _ _ x lt).mp c, (W.2.2.2.2.2.2 w k).mp ab, W.2.2.2.1 ▸ no, fun q' cq aq nq li => ?_⟩
        obtain ⟨q, y⟩ := from' q' cq.here
        have Y := (twin y).words (g := g)
        have aq' := (Y.2.2.2.2.2.2 w k).mpr aq
        have li' := (lifts y x aq' ab).mpr li
        exact all q ((ih _ _ y (Nat.lt_of_le_of_lt li'.2.1 lt)).mpr cq) aq' (Y.2.2.2.1.trans nq) li'
      · intro ⟨c, ab, no, all⟩
        have ab' := (W.2.2.2.2.2.2 w k).mpr ab
        refine ⟨(ih _ _ x lt).mpr c, ab', W.2.2.2.1.trans no, fun q cq aq nq li => ?_⟩
        obtain ⟨q', y⟩ := to q cq.here
        have Y := (twin y).words (g := g)
        exact all q' ((ih _ _ y (Nat.lt_of_le_of_lt li.2.1 lt)).mp cq) ((Y.2.2.2.2.2.2 w k).mp aq) (Y.2.2.2.1.symm.trans nq) ((lifts y x aq ab').mp li)
    have reach : ∀ {d d'}, R d d' → ∀ q b, Reaches d q b ↔ Reaches d' q b := fun {d d'} x q b => by
      unfold Reaches Lifts; rw [((twin x).words (g := g)).2.1, (twin x).name, (twin x).who]
    have low : ∀ {b}, Through g (Counts g T) a n b ∨ Through g (Counts g T') a n' b → About g a w k → gives a = true → gives b = true ∧ height b < seat a := fun {b} o ab yes => by
      rcases o with (rfl | ⟨_, _, go⟩) | (rfl | ⟨_, _, go⟩)
      · exact ⟨yes, lower ab yes⟩
      · exact ⟨go.2.2.1, goesOn_lower ab go⟩
      · exact ⟨yes, lower ab yes⟩
      · exact ⟨go.2.2.1, goesOn_lower ab go⟩
    constructor
    · intro ⟨ha, ab, yes, cv, b, tb, all⟩
      have ⟨yb, lb⟩ := low (.inl tb) ab yes
      refine ⟨(perm yes (lower ab yes)).mp ha, ab, yes, cov.1.mp cv, b, tb.imp id fun ⟨ci, cb, go⟩ => ⟨cov.2.mp ci, (perm yb lb).mp cb, go⟩, fun d' en re => ?_⟩
      obtain ⟨d, x⟩ := from' d' en.1.here
      have re := (reach x a b).mpr re
      obtain ⟨c, e, m⟩ := all d ((ends_ x re.1).mpr en) re
      obtain ⟨c', e', nm, _⟩ := same.1 c e
      exact ⟨c', e', by rw [← nm, ← ((twin x).words (g := g)).2.2.2.2.2.1]; exact m⟩
    · intro ⟨ha, ab, yes, cv, b, tb, all⟩
      have ⟨yb, lb⟩ := low (.inr tb) ab yes
      refine ⟨(perm yes (lower ab yes)).mpr ha, ab, yes, cov.1.mpr cv, b, tb.imp id fun ⟨ci, cb, go⟩ => ⟨cov.2.mpr ci, (perm yb lb).mpr cb, go⟩, fun d en re => ?_⟩
      obtain ⟨d', x⟩ := to d en.1.here
      obtain ⟨c', e', m⟩ := all d' ((ends_ x re.1).mp en) ((reach x a b).mp re)
      obtain ⟨c, e, nm, _⟩ := same.2 c' e'
      exact ⟨c, e, by rw [nm, ((twin x).words (g := g)).2.2.2.2.2.1]; exact m⟩
  have all : ∀ r r', R r r' → (Counts g T r ↔ Counts g T' r') := by
    refine byHeight fun r ih r' x => ?_
    have W := (twin x).words (g := g)
    rw [counts_iff, counts_iff]
    refine and_congr (and_congr ⟨fun _ => (there x).2, fun _ => (there x).1⟩ (exists_congr fun w => exists_congr fun k => W.2.2.2.2.2.2 w k)) (or_congr (by rw [(twin x).who]) (exists_congr fun a => ?_))
    have wi : Within r a ↔ Within r' a := by unfold Within; rw [W.2.1, W.2.2.2.2.1]
    rw [wi, (twin x).who]
    exact and_congr_left fun wi => stand (fun q q' y lt => ih q (Nat.lt_of_lt_of_le lt (W.2.1 ▸ wi.1)) q' y)
      ⟨fun c e => by cases e; exact ⟨r', rfl, (twin x).name, (twin x).under⟩, fun c e => by cases e; exact ⟨r, rfl, (twin x).name, (twin x).under⟩⟩
  exact ⟨all, fun w k => exists_congr fun a => stand (fun q q' y _ => all q q' y) ⟨fun c e => (by cases e), fun c e => (by cases e)⟩⟩
/-- **Two endings that were said apart, about two people.** Who manages is the same if the one maker had heard of the other word, or the other way round. -/
theorem ranks_turns {h : List Fact} {s t : Record} {p : Part} {q u : Who} {l m : List Name} (bs : s.body = .says (.stop q .manage l)) (bt : t.body = .says (.stop u .manage m)) (ne : q ≠ u) (ps : s.part = p) (pt : t.part = p)
    (rs : (ranks g).Proper h s .manage) (rt : (ranks g).Proper h t .manage) (nn : s.name ≠ t.name) (v : Who) :
    (ranks g).now (.record (t.hearing s) :: .record s :: h) v p .manage ↔ (ranks g).now (.record (s.hearing t) :: .record t :: h) v p .manage := by
  let R : Record → Record → Prop := fun r r' => r = r' ∧ At h p r ∨ r = s ∧ r' = s.hearing t ∨ r = t.hearing s ∧ r' = t
  have at_ : ∀ {a b : Record} {r}, a.doc = home → a.part = p → b.doc = home → b.part = p → (At (.record a :: .record b :: h) p r ↔ r = a ∨ r = b ∨ At h p r) := fun {a b r} da pa db pb => by
    subst pa; rw [at_here da, ← pb, at_here (h := h) db]; exact .rfl
  have heard_ : ∀ {s t : Record}, s.name ≠ t.name → (Fair s ↔ Fair (s.hearing t)) := fun {s t} nn => by
    unfold Fair
    have : s.name ∈ (s.hearing t).under ++ (s.hearing t).heard ↔ s.name ∈ s.under ++ s.heard := by
      show s.name ∈ s.under ++ t.name :: s.heard ↔ _
      simp only [List.mem_append, List.mem_cons, nn, false_or]
    exact and_congr (not_congr this.symm) .rfl
  have one := fun r => at_ (a := t.hearing s) (b := s) (r := r) rt.here pt rs.here ps
  have two := fun r => at_ (a := s.hearing t) (b := t) (r := r) rs.here ps rt.here pt
  have key := twins_count (g := g) (T := At (.record (t.hearing s) :: .record s :: h) p) (T' := At (.record (s.hearing t) :: .record t :: h) p) (R := R) ?twin ?there ?to ?from_ ?perms ?heard
  · exact or_congr .rfl ⟨fun ⟨k, ek, r, st, _⟩ => have ⟨r', st'⟩ := (key.2 v k).mp ⟨r, st⟩; ⟨k, ek, r', st', nofun⟩, fun ⟨k, ek, r, st, _⟩ => have ⟨r', st'⟩ := (key.2 v k).mpr ⟨r, st⟩; ⟨k, ek, r', st', nofun⟩⟩
  case twin =>
    rintro r r' (⟨e, _⟩ | ⟨e, e'⟩ | ⟨e, e'⟩)
    · rw [e]; exact ⟨rfl, rfl, rfl, rfl, rfl, .rfl⟩
    · rw [e, e']; exact ⟨rfl, rfl, rfl, rfl, rfl, heard_ nn⟩
    · rw [e, e']; exact ⟨rfl, rfl, rfl, rfl, rfl, (heard_ nn.symm).symm⟩
  case there =>
    intro r r' x
    rcases x with ⟨e, a⟩ | ⟨e, e'⟩ | ⟨e, e'⟩
    · exact ⟨(one r).mpr (.inr (.inr a)), (two r').mpr (.inr (.inr (e ▸ a)))⟩
    · exact ⟨(one r).mpr (.inr (.inl e)), (two r').mpr (.inl e')⟩
    · exact ⟨(one r).mpr (.inl e), (two r').mpr (.inr (.inl e'))⟩
  case to =>
    intro r a
    rcases (one r).mp a with e | e | a
    · exact ⟨t, .inr (.inr ⟨e, rfl⟩)⟩
    · exact ⟨_, .inr (.inl ⟨e, rfl⟩)⟩
    · exact ⟨r, .inl ⟨rfl, a⟩⟩
  case from_ =>
    intro r a
    rcases (two r).mp a with e | e | a
    · exact ⟨s, .inr (.inl ⟨rfl, e⟩)⟩
    · exact ⟨_, .inr (.inr ⟨rfl, e⟩)⟩
    · exact ⟨r, .inl ⟨rfl, a⟩⟩
  case perms =>
    rintro r r' (⟨e, _⟩ | ⟨e, _⟩ | ⟨e, _⟩) y
    · exact e
    · rw [e] at y; unfold gives at y; rw [bs] at y; cases y
    · rw [e] at y; unfold gives at y; rw [show (t.hearing s).body = t.body from rfl, bt] at y; cases y
  case heard =>
    have fs : ∀ {r}, At h p r → r.name ≠ s.name := fun a => (rs.new _ ⟨.inl a.1.1, a.1.2⟩).1
    have ft : ∀ {r}, At h p r → r.name ≠ t.name := fun a => (rt.new _ ⟨.inl a.1.1, a.1.2⟩).1
    have whom : ∀ {r : Record} {q w k l}, r.body = .says (.stop q .manage l) → About g r w k → w = q := fun b ab => by
      have := ab.1; unfold target at this; rw [b] at this; obtain ⟨_, _, e⟩ := Option.map_eq_some_iff.mp this; cases e; rfl
    rintro c c' d d' x y ⟨w, k, ac, ad⟩
    rcases x with ⟨e, a⟩ | ⟨e, e'⟩ | ⟨e, e'⟩ <;> rcases y with ⟨f, a'⟩ | ⟨f, f'⟩ | ⟨f, f'⟩
    · rw [← e, ← f]
    · rw [← e, f, f']; exact .rfl
    · rw [← e, f, f']; exact .rfl
    · rw [← f, e, e']; show d.name ∈ s.heard ↔ d.name ∈ t.name :: s.heard; simp [ft a']
    · rw [e, e', f, f']; show s.name ∈ s.heard ↔ s.name ∈ t.name :: s.heard; simp [nn]
    · rw [e] at ac; rw [f] at ad; exact absurd ((whom bs ac).symm.trans (whom (r := t.hearing s) bt ad)) ne
    · rw [← f, e, e']; show d.name ∈ s.name :: t.heard ↔ d.name ∈ t.heard; simp [fs a']
    · rw [e] at ac; rw [f] at ad; exact absurd ((whom bs ad).symm.trans (whom (r := t.hearing s) bt ac)) ne
    · rw [e, e', f, f']; show t.name ∈ s.name :: t.heard ↔ t.name ∈ t.heard; simp [nn.symm]
/-- **What is refused for want of a right was put out by somebody.** Nothing that is only missing is ever the ground. -/
theorem barred_ended {w : Who} {k : Right} {n : Option Record} (b : Barred g T w k n) : ∃ d, T d ∧ (∃ v y l, d.body = .says (.stop v y l)) ∧ Concerns g T w k d := by
  rcases b with ⟨⟨d, en, _⟩, _⟩ | ⟨q, bq, nc, ab, _, _⟩
  · obtain ⟨y, l, b, _⟩ := stop_of en.2.1 en.2.2.1
    exact ⟨d, en.1.here, ⟨_, y, l, b⟩, .about d en.2.1⟩
  · refine Classical.byContradiction fun no => nc ?_
    have go : ∀ {q}, Backed g T q → Concerns g T w k q → Counts g T q := fun {q} bq => by
      induction bq with
      | first q here is by_ => exact fun _ => counts_iff.mpr ⟨⟨here, is⟩, .inl by_⟩
      | under q p here is to yes cites within _ ih =>
        intro c
        refine counts_iff.mpr ⟨⟨here, is⟩, .inr ⟨p, ⟨ih (.decides p q to here c), to, yes, fun c e => .inl (cites c e), p, .inl rfl, fun d en => ?_⟩, within⟩⟩
        obtain ⟨y, l, b, _⟩ := stop_of en.2.1 en.2.2.1
        exact absurd ⟨d, en.1.here, ⟨_, y, l, b⟩, .decides d q en.2.1 here c⟩ no
    exact go bq (.about q ab)
theorem traced_leans {h : List Fact} {p : Part} {s : Record} {n : Record} (t : Traced (At h p) s n) : ∀ r : Record, r.part = p → (n = r ∨ Here h n ∧ n.part = p ∧ n.isWord ∧ Leans h r n.name) → Leans h r s.name := by
  induction t with
  | own n m => exact fun r _ i => i.elim (fun e => .own _ (e ▸ m)) fun ⟨a, b, c, d⟩ => .on n _ a (.inl (b.trans (by assumption : r.part = p).symm)) c d m
  | on n a ha wa m _ ih =>
    exact fun r e i => ih r e (.inr ⟨ha.1, ha.2, wa, i.elim (fun q => .own _ (q ▸ m)) fun ⟨x, b, c, d⟩ => .on n _ x (.inl (b.trans e.symm)) c d m⟩)
theorem leans_up {h k : List Fact} (up : ∀ f ∈ h, f ∈ k) {r : Record} {n} (l : Leans h r n) : Leans k r n := by
  induction l with
  | own n m => exact .own n m
  | on g' n here near word _ m ih => exact .on g' n ⟨up _ here.1, here.2⟩ near word ih m
/-- Whether a word counts does not go by one that comes from no higher up. -/
theorem counts_low {s : Record} : ∀ q, height q < height s → (Counts g (more s T) q ↔ Counts g T q) := by
  refine byHeight fun q ih l => ?_
  rw [counts_iff, counts_iff, more_but fun e => Nat.lt_irrefl _ (e ▸ l)]
  exact and_congr_right fun _ => or_congr .rfl (exists_congr fun a => and_congr_left fun wi => stands_same fun x lx _ => have lx := Nat.lt_of_lt_of_le lx wi.1; ih x lx (Nat.lt_trans lx l))
/-- **Where managers have ranks no two can put each other out**, each by a word that would do it alone. Whoever comes from higher up does it, and the other does not. So nothing has to be shown as open. -/
theorem no_cross {h : List Fact} {s t : Record} {p : Part} (hs : s.doc = home) (ht : t.doc = home) (es : (ranks g).ends (.record s :: h) s t.who p .manage) (et : (ranks g).ends (.record t :: h) t s.who p .manage) : False := by
  have one : ∀ {s t : Record}, s.doc = home → t.doc = home → (ranks g).ends (.record s :: h) s t.who p .manage → (ranks g).ends (.record t :: h) t s.who p .manage → height t ≤ height s → False := by
    rintro s t hs ht ⟨rfl, nt, k, ek, _, above⟩ ⟨tp, _, k', ek', en, _⟩ le
    rw [g.manage] at ek ek'; cases ek; cases ek'
    rw [at_here hs] at above; rw [← tp, at_here ht] at en
    obtain ⟨a, st, wi⟩ := (counts_iff.mp en.1).2.resolve_left nt
    have low := Nat.lt_of_lt_of_le (lower st.2.1 st.2.2.1) wi.1
    have c := (counts_low a (Nat.lt_of_lt_of_le low le)).mpr ((counts_low a low).mp st.1)
    rw [tp] at c
    exact absurd (above a c st.2.1 st.2.2.1) (Nat.not_lt.mpr (Nat.le_trans wi.1 le))
  exact (Nat.le_total (height t) (height s)).elim (one hs ht es et) (one ht hs et es)
/-- Where managers have ranks nothing is ever open about who manages. -/
theorem ranks_undisputed (g : Grouping) (h : List Fact) (p : Part) : (ranks g).Undisputed h p := ⟨fun _ => id, fun _ _ a b => a.trans b.symm⟩
/-- Nobody was ever let in by an ending. -/
theorem ranks_backed {h : List Fact} {s q : Record} {p : Part} {w : Who} {x : Right} {l : List Name} (b : s.body = .says (.stop w x l)) (bq : Backed g (At (.record s :: h) p) q) (yes : gives q = true) : Backed g (At h p) q := by
  have ne : ∀ {r : Record}, gives r = true → r ≠ s := fun y e => by rw [e] at y; unfold gives at y; rw [b] at y; cases y
  have old : ∀ {r : Record}, r ≠ s → At (.record s :: h) p r → At h p r := fun n z => ⟨⟨(List.mem_cons.mp z.1.1).resolve_left fun e => n (by cases e; rfl), z.1.2⟩, z.2⟩
  induction bq with
  | first r here is by_ => exact .first r (old (ne yes) here) is by_
  | under r a here is to y cites within _ ih => exact .under r a (old (ne yes) here) is to y cites within (ih y)
theorem ranks_frank (g : Grouping) : (ranks g).Frank where
  floor := ⟨by show 0 < 100000; decide, Nat.le_refl _⟩
  measured n := (n rfl).elim
  before {h s r w x l} b := or_congr .rfl (exists_congr fun k => exists_congr fun q => and_congr_right fun _ => ⟨fun ⟨a, c, d, e⟩ => ⟨ranks_backed b a d, c, d, e⟩, fun ⟨a, c, d, e⟩ => ⟨backed_mono (fun _ z => ⟨⟨.tail _ z.1.1, z.1.2⟩, z.2⟩) a, c, d, e⟩⟩)
  testimony _ t := t.elim
  stranger t := t.elim
  about {h s r x} w := fun say => .inl <| by
    unfold Deciding.Touches; revert say
    rintro ⟨e, ⟨k, ek, c⟩ | t⟩
    · obtain ⟨v, b⟩ := w
      refine .inl ⟨v, b, .inl ?_⟩
      have on : ∀ {u j}, About g s u j → (u = r.who ∨ j = .manage) → (ranks g).Aims r.who v := fun {u j} ab o => by
        have t := ab.1; unfold target at t; rw [b] at t
        cases v <;> first | (cases t; done) | (obtain ⟨_, x, q⟩ := Option.map_eq_some_iff.mp t; cases q; exact o.imp id fun o => .inr ⟨.manage, by rw [x, o], g.manage⟩)
      cases c with
      | about _ ab => exact on ab (.inl rfl)
      | decides _ _ ab => exact on ab (.inr rfl)
    · exact .inr (.inl (leans_up (fun _ => .tail _) (traced_leans t r rfl (.inl rfl))))
  source {h} := ⟨fun n => .inl (has_source n), fun n => .inl (has_source n)⟩
  patient {h r x} pl o := by
    obtain ⟨k, ek⟩ := g.plain x pl
    obtain ⟨d, hd, ⟨v, y, l, b⟩, c⟩ := barred_ended (o.1 k ek)
    exact .inr ⟨d, v, y, l, hd.1, b, hd.2, .inl ⟨k, ek, concerns_up (fun _ => .inr) c⟩⟩
  over {h s r x} _ e no may_ _ un := by
    obtain ⟨sp, _, k, ek, en, _⟩ := e
    refine ⟨fun k' e' => ?_, may_⟩
    rw [ek] at e'; cases e'
    obtain ⟨y, l, b, _⟩ := stop_of en.2.1 en.2.2.1
    refine .inl ⟨⟨s, en, fun c q m => ?_⟩, ?_⟩
    · cases q; unfold known at m; rw [b] at m; exact no (.inl (by unfold Record.honours; rw [b]; exact m))
    · rcases un with u | ⟨p, t, l', c, pp, m, bp⟩
      · exact .inr fun c q m mm => by cases q; rw [u] at mm; cases mm
      · refine .inl (.inr ⟨p, ?_⟩)
        have ar : aboutRight p = true := by unfold aboutRight; rw [bp]
        have c := c.2.2; rw [ite_eq_left ar, pp, sp] at c
        refine ⟨c, ⟨by unfold target; rw [bp]; simp [ek], c.is.choose_spec.choose_spec.2⟩, by unfold gives; rw [bp], fun c' q => by cases q; exact .inl m⟩
  housed h _ := ⟨h, .self, 0, 0, .inl rfl, trivial⟩
  mine _ n := (n .rfl).elim
  whose := ⟨fun _ _ => .rfl, fun _ _ _ => ⟨_, rfl⟩, fun o => .first _ o⟩
  cause o := o.elim (fun ⟨_, o⟩ => o.elim) fun ⟨_, _, a, b, ne⟩ => absurd (a.trans b.symm) ne
  calm _ _ := ⟨fun _ _ _ _ _ => ranks_undisputed g _ _, fun _ _ _ _ _ _ _ _ _ _ _ _ _ => ranks_undisputed g _ _⟩
  shown _ _ _ _ _ _ _ ps pt _ _ es et := (no_cross ps.here pt.here es et).elim
  turns _ _ bs bt ne ps pt rs rt _ _ nn _ _ d := absurd (ranks_turns bs bt ne ps pt rs rt nn _) d
  certain _ un := ⟨ranks_certain un, id⟩
  mends _ _ _ _ := ⟨[], fun _ m => absurd m List.not_mem_nil, fun _ => id⟩
end

/-! ## Managers who are all equal -/
namespace Equals
open Ecrdt.Equal (Roll Point Goes Next Ends Live Most Works start Few Both)
open Choice
variable {c : Choice}
theorem equal_frank (c : Choice) : (equal c).Frank where
  floor := ⟨by show 0 < 100000; decide, Nat.le_refl _⟩
  measured n := (n rfl).elim
  before {h s r w x l} b := by
    have no : ∀ q, ¬ (people c).lets s q := fun q i => by
      have d : s.managers = .out w ∨ s.managers = .nothing := by unfold Record.managers; rw [b]; cases x <;> first | exact .inl rfl | exact .inr rfl
      rcases i with i | ⟨_, i, _⟩ <;> (have i : s.managers = _ := i; rcases d with d | d <;> (rw [d] at i; cases i))
    have was : ∀ {p v}, c.Was (At (.record s :: h) p) v ↔ c.Was (At h p) v := fun {p v} => ⟨fun a => by
      induction a with
      | first v m => exact .first v m
      | given g v t _ i ih => exact .given g v ⟨⟨(List.mem_cons.mp t.1.1).resolve_left fun e => by cases e; exact no _ i, t.1.2⟩, t.2⟩ ih i, was_up fun _ z => ⟨⟨.tail _ z.1.1, z.1.2⟩, z.2⟩⟩
    refine or_congr was (exists_congr fun g => exists_congr fun t => exists_congr fun l' => ⟨fun ⟨z, u, d⟩ => ⟨⟨⟨(List.mem_cons.mp z.1.1).resolve_left fun e => ?_, z.1.2⟩, z.2⟩, was.mp u, d⟩, fun ⟨z, u, d⟩ => ⟨⟨⟨.tail _ z.1.1, z.1.2⟩, z.2⟩, was.mpr u, d⟩⟩)
    cases e; rw [b] at d; cases d
  testimony {h x} act t := by
    rcases t with t | ⟨_, d | ⟨_, s, t, hs, ht, ds, dt, _, _, ks, kt, me⟩ | ⟨⟨w, y, f⟩, _⟩⟩
    · exact absurd (act_does (c := c) act) t.1
    · exact absurd (act_does act) d
    · exact ⟨⟨s, t, hs.1, ht.1, does_word ds, does_word dt, ks.resolve_left fun e => act (e ▸ does_word ds), fun z => kt (.inr z)⟩, me⟩
    · exact absurd (act_far act w y) f
  stranger {h x} t := by
    have had : ∀ {w}, ¬ nobody c h w → (equal c).Had h w .manage := fun {w} n => by
      have a := Classical.not_not.mp n
      induction a with
      | first w m => exact .first _ _ (List.mem_append_left _ m)
      | given g w hg b i ih => exact had_lets hg i (ih fun z => z b)
    rcases t with ⟨_, n, hn, m, wn⟩ | t
    · refine .inr ⟨n, ⟨hn.1, ?_, had wn⟩, stays_told m⟩
      have d : n.managers ≠ .nothing := fun d => by rw [stays_none d] at m; cases m
      unfold Record.managers at d
      cases b : n.body with
      | does _ => rw [b] at d; exact absurd rfl d
      | says v => refine ⟨v, rfl, ?_⟩; rw [b] at d; cases v <;> first | rfl | exact absurd rfl d
    · exact .inl (had t.1)
  about {h s r x} w say := .inl <| by
    unfold Deciding.Touches
    have aims : s.managers ≠ .nothing → ∃ v, s.body = .says v ∧ ((equal c).Aims r.who v ∨ (∃ t, Here h t ∧ t.isWord ∧ Leans (.record s :: h) r t.name ∧ (equal c).Aims t.who v) ∨ ∃ q y, v.over q y ∧ (equal c).joint y .admit ∧ (equal c).Had h q .manage) := fun d => by
      obtain ⟨v, b⟩ := w
      refine ⟨v, b, .inl ?_⟩
      unfold Record.managers at d; rw [b] at d
      cases v <;> first | (exact absurd rfl d) | (rename_i y _ _; cases y <;> first | exact .inr (.inl rfl) | exact absurd rfl d) | (rename_i y _; cases y <;> first | exact .inr (.inl rfl) | exact absurd rfl d) | exact rfl
    rcases say with ⟨_, ⟨_, d | ⟨u, t, hu, ht, du, dt, _, _, ku, kt⟩⟩ | ⟨_, d | f⟩⟩ | ⟨_, n⟩ | l
    · exact .inl (aims d)
    · by_cases e : s = u
      · subst e; exact .inl (aims du)
      · exact .inr (.inr ⟨u, t, hu.1, ht.1, does_word du, does_word dt, ku.resolve_left e, fun z => kt.1 (.inr z)⟩)
    · exact .inl (aims d)
    · have : (∃ t l, s.body = .says (.give r.who x t l)) ∨ ∃ l, s.body = .says (.stop r.who x l) := Classical.byContradiction fun q => f ⟨fun t l e => q (.inl ⟨t, l, e⟩), fun l e => q (.inr ⟨l, e⟩)⟩
      rcases this with ⟨t, l, e⟩ | ⟨l, e⟩ <;> exact .inl ⟨_, e, .inl (.inl rfl)⟩
    · exact .inl (aims n.1)
    · exact .inr (.inl l)
  source {h} := by
    have gave : ∀ {p t e w x s k}, c.Last h p t → c.End h p t e → Choice.Gives (At h p) e w x s k → (equal c).Had h w x := fun l en ⟨a, k, _, b⟩ => .by_manager a.1 b ⟨_, b, .inl rfl, .inl rfl⟩ rfl ((listed_had l en).2 _ k)
    refine ⟨fun {w p x} n => .inl ?_, fun {r x} n => .inl ?_⟩
    · have on : c.Maybe h p (·.has w) → (equal c).Had h w x := fun ⟨_, l, _, en, hw⟩ => .manages _ _ ((listed_had l en).1 w hw)
      cases x with
      | settle => exact .first _ _ (List.mem_append_right _ n)
      | manage => exact n.elim (fun y => on (yes_maybe y)) fun y => y.2.elim on fun z => .first _ _ (List.mem_append_left _ z.2)
      | _ =>
        obtain ⟨t, l, e, en, hw | ⟨g, _, gi, _⟩⟩ := yes_maybe n
        · exact on ⟨t, l, e, en, hw⟩
        · exact gave l en gi
    · cases x with
      | settle => exact .first _ _ (List.mem_append_right _ n)
      | manage => obtain ⟨_, l, _, en, k⟩ := yes_maybe n; exact (listed_had l en).2 r k
      | _ =>
        obtain ⟨_, l, _, en, k | ⟨_, _, gi, _⟩⟩ := yes_maybe n
        · exact .manages _ _ ((listed_had l en).2 r k)
        · exact gave l en gi
  patient {h r x} pl o := .inl (o.2.resolve_left fun e => by rw [e] at pl; cases pl)
  over {h s r x} _ e no _ ro _ := by
    obtain ⟨_, _, _, ⟨ns, _⟩, _, all⟩ := e
    have := all r rfl rfl no
    refine ⟨?_, .inr (rooted_up (fun g k _ _ => ((equal_lawful c).here k).1) ro)⟩
    cases x <;> first | exact absurd rfl ns | exact this
  housed h _ := ⟨h, .self, _, 0, ((equal_lawful c).somebody h).choose_spec, trivial⟩
  mine _ n := (n .rfl).elim
  whose := ⟨(equal_whose c).1, (equal_whose c).2, equal_heir⟩
  cause := equal_cause
  calm ti un := have ⟨a, b⟩ := equal_calm ti un; ⟨fun s x pr _ _ => a s x pr, fun s t x y le ps pt n1 n2 ms mt _ _ => b s t x y le ps pt n1 n2 ms mt⟩
  shown ti un ne bs bt ps pt rs rt n1 n2 es et := equal_shown ti un ne bs bt (ps.trans (saidIn_manage c _)) (pt.trans (saidIn_manage c _)) rs rt n1 n2 es et
  turns ti un bs bt ne ps pt rs rt n1 n2 nn os ot d := equal_turns ti un bs bt ne (ps.trans (saidIn_manage c _)) (pt.trans (saidIn_manage c _)) rs rt n1 n2 nn os ot d
  certain ti un := equal_certain ti un
  mends on E ti _ := equal_mends on E ti
end Equals
end Ecrdt.One
