import PlacedWrites
import Frank
/-! **What managers in ranks say of themselves is so, also where the first place changes hands** (`Deciding.Frank`). As in `Frank`. New are whose the document is, and that nobody has anything because of the first place who did not get it from whoever stood there. -/
namespace Ecrdt.One
open Ranks (places height seat gives past known target aboutRight more)
namespace Placed
variable {F : Founding} {g : Grouping} {h : List Fact}

/-! ## Whoever stood in the first place got it from somebody who stood there -/

theorem stood_nil : stood F (all_ []) = [⟨none, F.first, F.confirm⟩] := by
  have no : ∀ {r}, ¬ all_ [] r := fun a => nomatch a.1.1
  have e : next F (all_ []) (going F (all_ []) 0) = none := next_none.mpr fun C x c => no (comes_there c)
  obtain ⟨n, en⟩ := stood_going (F := F) (T := all_ [])
  have := going_stuck e n
  rw [Nat.zero_add] at this; rw [en, this]; rfl
theorem owner_first (p : Part) : (placed F g).owner [] p (some F.first) := ⟨_, by rw [stood_nil]; rfl, rfl⟩
/-- Everybody who stood there once had every right, and it was theirs. -/
theorem stood_had : ∀ n, ∀ t ∈ going F (all_ h) n, (∀ x, (placed F g).Had h t.who x) ∧ ∀ p, (placed F g).Heir h p t.who
  | 0, t, m => by simp [going] at m; subst m; exact ⟨fun x => .first _ x (List.mem_cons_self ..), fun p => .first _ (owner_first p)⟩
  | n + 1, t, m => by
    have ih := stood_had n
    unfold going at m; split at m
    · rename_i u e
      rcases List.mem_cons.mp m with rfl | m
      · obtain ⟨C, b, c⟩ := next_some e
        have cc : Counting_ F g h C := used_counts ⟨n, _, c⟩
        rcases c.choose_spec.1.1 with c | c
        · obtain ⟨a, ⟨s, hd, _, by_, _⟩, ⟨k, l, bd, _⟩, _⟩ := c
          have giver : (∀ x, (placed F g).Had h C.who x) ∧ ∀ p, (placed F g).Heir h p C.who := by
            rcases by_ with e | ⟨pre, t', v, l', el, ev, _⟩
            · rw [e]; exact ih s (List.mem_of_mem_head? hd)
            · rw [← ev]; exact ih v (by rw [el]; simp)
          exact ⟨fun x => .given C _ x _ a.1 bd ⟨_, bd, rfl, everywhere, giver.2 _⟩ (fun _ e => nomatch e) (giver.1 x), fun p => .handed C _ k l a.1 bd (giver.2 p)⟩
        · obtain ⟨hC, vw, N, hN, s, hd, e, _, _, tk⟩ := c
          obtain ⟨wait, _, bN, bC, _⟩ := tk
          have giver := ih s (List.mem_of_mem_head? hd)
          rw [← e] at giver
          have took : (placed F g).TookOver h N := ⟨C, .manage, wait, cc, bN, bC⟩
          rw [vw] at bN
          exact ⟨fun x => .by_manager hN.1 bN ⟨_, bN, rfl, .inr (.inl rfl), took⟩ rfl (giver.1 _), fun p => .followed N _ wait hN.1 bN (giver.2 p) took⟩
      · exact ih t m
    · exact ih t m
theorem line_had {t : Stood} (m : t ∈ stood F (all_ h)) : (∀ x, (placed F g).Had h t.who x) ∧ ∀ p, (placed F g).Heir h p t.who := by
  obtain ⟨n, e⟩ := stood_going (F := F) (T := all_ h); exact stood_had n t (e ▸ m)
/-- Whoever began the document stands at the end of the line. -/
theorem started : ∃ pre, stood F (all_ h) = pre ++ [⟨none, F.first, F.confirm⟩] := by
  obtain ⟨n, e⟩ := stood_going (F := F) (T := all_ h)
  rw [e]
  have : [⟨none, F.first, F.confirm⟩] <:+ going F (all_ h) n := by have := going_way (F := F) (T := all_ h) 0 n; rwa [Nat.zero_add] at this
  obtain ⟨pre, e⟩ := this; exact ⟨pre, e.symm⟩

/-! ## Where a right comes from -/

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
theorem keeps_had {p w n k} (z : Keeps (line F h p) g (Counts (line F h p) g (At h p)) w k n) (own : ∀ c, n = some c → c.who = w) (x) : (placed F g).Had h w x := by
  obtain ⟨_, e, _⟩ := z
  obtain ⟨t, m, e⟩ := from_who e own
  exact e ▸ (line_had m).1 x
/-- Whoever says something about a right that counts once had the right to say it. -/
theorem counts_had {p : Part} : ∀ q, Counts (line F h p) g (At h p) q → (placed F g).Had h q.who .manage := by
  have G := line_good (F := F) h p
  refine byHeight (S := line F h p) fun q ih c => ?_
  rcases ((counts_iff G).mp c).2 with z | ⟨a, st, wi⟩
  · exact keeps_had z (fun _ e => by cases e; rfl) _
  · obtain ⟨y, t, l, b, ey⟩ := give_of st.2.1 st.2.2.1
    exact .by_manager st.1.here.1 b ⟨_, b, .inl rfl, .inr (.inr ⟨_, ey, g.manage⟩)⟩ rfl (ih a (Nat.lt_of_lt_of_le (lower G st.2.1 st.2.2.1) wi.1) st.1)
theorem hasR_source {w : Who} {p : Part} {n : Option Record} {x : Right} (own : ∀ c, n = some c → c.who = w) (i : HasR F g h p w n x) : (placed F g).Had h w x := by
  rcases i with ⟨_, m⟩ | ⟨_, z | ⟨k, ek, r, st, _⟩⟩
  · exact .first _ _ (List.mem_cons_of_mem _ m)
  · exact keeps_had z own x
  · obtain ⟨y, t, l, b, ey⟩ := give_of st.2.1 st.2.2.1
    exact .by_manager st.1.here.1 b ⟨_, b, .inl rfl, .inr (.inr ⟨k, ey, ek⟩)⟩ rfl (counts_had r st.1)
/-- Whoever ends that somebody manages speaks against them. -/
theorem ending_against {p : Part} {d : Record} {w : Who} (c : Counts (line F h p) g (At h p) d) (ab : About g d w .manage) (n : gives d = false) : (placed F g).Against h w := by
  obtain ⟨y, l, b, ey⟩ := stop_of ab n
  exact .inl ⟨d, y, l, ⟨c.here.1, ⟨_, b, rfl⟩, counts_had d c⟩, ⟨_, g.manage, ey⟩, b⟩
/-- **Whoever nobody ever spoke against, and who did not go, is there for certain.** -/
theorem placed_certain {p : Part} {w : Who} {o : Option Record} (un : (placed F g).Unopposed h p w o) : HasR F g h p w none .manage := by
  cases un with
  | first _ is no =>
    have w0 : w = F.first := by
      rcases is with ⟨e, _⟩ | ⟨_, ⟨_, e, _⟩ | ⟨_, _, r, st, _⟩⟩
      · cases e
      · obtain ⟨t, m, e⟩ := from_who e none_some; rw [stood_nil] at m; simp at m; subst m; exact e.symm
      · exact nomatch st.1.here.1.1
    subst w0
    obtain ⟨pre, e⟩ := started (F := F) (h := h)
    have at_ : (stood F (all_ h))[pre.length]? = some ⟨none, F.first, F.confirm⟩ := by rw [e, List.getElem?_append_right (Nat.le_refl _), Nat.sub_self]; rfl
    obtain ⟨k, ek⟩ := stands_at (F := F) (h := h) (p := p) ⟨_, at_, rfl, fun C ⟨n, s, u, _, a1, a2, a3, ⟨x, i, l, b⟩, wC, _⟩ => no (.inr (.inr ⟨C, (stood_all u (List.mem_of_getElem? a2) C a3).1, by rw [at_] at a1; cases a1; exact wC, .inr ⟨x, i, l, b⟩⟩))⟩
    exact .inr ⟨nofun, .inl ⟨k, ek, .inr fun j d ej en _ => absurd (ending_against en.1 (by rw [g.manage] at ej; cases ej; exact en.2.1) en.2.2.1) no⟩⟩
  | given q l _ by_ each _ _ _ _ _ no =>
    obtain ⟨c, sp, t, b⟩ := each q (.head _)
    have ar : aboutRight q = true := by unfold aboutRight; rw [b]
    have cq := c.2.2; rw [ite_eq_left ar, show q.part = p from sp] at cq
    have ab : About g q w .manage := ⟨by unfold target; rw [b]; simp [g.manage], cq.is.choose_spec.choose_spec.2⟩
    exact .inr ⟨nofun, .inr ⟨_, g.manage, q, ⟨cq, ab, by unfold gives; rw [b], none_some, q, .inl rfl, fun d en _ => absurd (ending_against en.1 en.2.1 en.2.2.1) no⟩, nofun⟩⟩

/-! ## It makes no difference which of two endings came first -/

/-- The same record, but for what its maker had heard. -/
structure Twin (S : Succession) (r r' : Record) : Prop where
  name : r.name = r'.name
  who : r.who = r'.who
  under : r.under = r'.under
  place : r.place = r'.place
  body : r.body = r'.body
  fair : Fair r ↔ Fair r'
  of_ : S.of_ r = S.of_ r'
  fixed : S.fixed r ↔ S.fixed r'
section
variable {S : Succession}
theorem Twin.words {r r' : Record} (t : Twin S r r') : lvl S r = lvl S r' ∧ top S r = top S r' ∧ gives r = gives r' ∧ past r = past r' ∧ known r = known r' ∧ ∀ w k, About g r w k ↔ About g r' w k := by
  have pl : places r = places r' := by unfold places; rw [t.body, t.place]
  have hh : height r = height r' := by unfold height; rw [pl]
  exact ⟨by unfold lvl; rw [t.of_, hh], by unfold top seat; rw [pl], by unfold gives; rw [t.body], by unfold past; rw [t.body], by unfold known; rw [t.body], fun w k => by unfold About target; rw [t.body, t.fair]⟩
/-- Two sets of words in which each word of the one has its twin in the other. The permissions are the same, and of two words about the same right of the same person their twins had heard as much of each other. Then the same count. -/
theorem twins_count (G : S.Good) {T T' : Record → Prop} {R : Record → Record → Prop} (twin : ∀ {r r'}, R r r' → Twin S r r') (there : ∀ {r r'}, R r r' → T r ∧ T' r') (to : ∀ r, T r → ∃ r', R r r') (from' : ∀ r', T' r' → ∃ r, R r r')
    (perms : ∀ {r r'}, R r r' → gives r = true → r = r') (heard : ∀ {c c' d d'}, R c c' → R d d' → (∃ w k, About g c w k ∧ About g d w k) → (d.name ∈ c.heard ↔ d'.name ∈ c'.heard)) :
    (∀ r r', R r r' → (Counts S g T r ↔ Counts S g T' r')) ∧ (∀ w k, (∃ r, Stands S g (Counts S g T) w k none r) ↔ ∃ r, Stands S g (Counts S g T') w k none r) ∧ ∀ w k, Keeps S g (Counts S g T) w k none ↔ Keeps S g (Counts S g T') w k none := by
  have lifts : ∀ {w k c c' d d'}, R c c' → R d d' → About g c w k → About g d w k → (Lifts S c d ↔ Lifts S c' d') := fun {w k c c' d d'} x y ac ad => by
    unfold Lifts; rw [heard x y ⟨w, k, ac, ad⟩, ((twin x).words (g := g)).1, ((twin y).words (g := g)).1, (twin x).who, (twin y).who]
  -- The endings from above some height are twins, if that is known of all words from there.
  have ends_ : ∀ {w k d d' b}, (∀ r r', R r r' → lvl S r < b → (Counts S g T r ↔ Counts S g T' r')) → R d d' → lvl S d < b → (Ending S g (Counts S g T) w k d ↔ Ending S g (Counts S g T') w k d') := fun {w k d d' b} ih x lt => by
    have W := (twin x).words (g := g)
    constructor
    · intro ⟨c, ab, no, all⟩
      refine ⟨(ih _ _ x lt).mp c, (W.2.2.2.2.2 w k).mp ab, W.2.2.1 ▸ no, fun q' cq aq nq li => ?_⟩
      obtain ⟨q, y⟩ := from' q' cq.here
      have Y := (twin y).words (g := g)
      have aq' := (Y.2.2.2.2.2 w k).mpr aq
      have li' := (lifts y x aq' ab).mpr li
      exact all q ((ih _ _ y (Nat.lt_of_le_of_lt li'.2.1 lt)).mpr cq) aq' (Y.2.2.1.trans nq) li'
    · intro ⟨c, ab, no, all⟩
      have ab' := (W.2.2.2.2.2 w k).mpr ab
      refine ⟨(ih _ _ x lt).mpr c, ab', W.2.2.1.trans no, fun q cq aq nq li => ?_⟩
      obtain ⟨q', y⟩ := to q cq.here
      have Y := (twin y).words (g := g)
      exact all q' ((ih _ _ y (Nat.lt_of_le_of_lt li.2.1 lt)).mp cq) ((Y.2.2.2.2.2 w k).mp aq) (Y.2.2.1.symm.trans nq) ((lifts y x aq ab').mp li)
  -- What the two ask about: the same record, or nothing.
  let Same (n n' : Option Record) : Prop := (n = none ∧ n' = none) ∨ ∃ c c', n = some c ∧ n' = some c' ∧ Twin S c c'
  have keep : ∀ {w k n n'}, Same n n' → (∀ m, from_ S w n = some m → ∀ r r', R r r' → lvl S r < m → (Counts S g T r ↔ Counts S g T' r')) → (Keeps S g (Counts S g T) w k n ↔ Keeps S g (Counts S g T') w k n') := by
    intro w k n n' same ih
    have fr : from_ S w n = from_ S w n' := by rcases same with ⟨a, b⟩ | ⟨c, c', a, b, t⟩ <;> rw [a, b]; exact t.of_
    have fx : (∃ c, n = some c ∧ S.fixed c) ↔ ∃ c, n' = some c ∧ S.fixed c := by
      rcases same with ⟨a, b⟩ | ⟨c, c', a, b, t⟩
      · rw [a, b]
      · rw [a, b]; exact ⟨fun ⟨_, e, f⟩ => ⟨_, rfl, t.fixed.mp (by cases e; exact f)⟩, fun ⟨_, e, f⟩ => ⟨_, rfl, t.fixed.mpr (by cases e; exact f)⟩⟩
    have nm : ∀ {d d'}, known d = known d' → ((∃ c, n = some c ∧ c.name ∈ known d) ↔ ∃ c, n' = some c ∧ c.name ∈ known d') := fun {d d'} kd => by
      rcases same with ⟨a, b⟩ | ⟨c, c', a, b, t⟩
      · rw [a, b]; simp
      · rw [a, b, kd]; exact ⟨fun ⟨_, e, f⟩ => ⟨_, rfl, by cases e; rw [← t.name]; exact f⟩, fun ⟨_, e, f⟩ => ⟨_, rfl, by cases e; rw [t.name]; exact f⟩⟩
    unfold Keeps; rw [← fr]
    refine exists_congr fun m => and_congr_right fun e => or_congr fx ?_
    constructor
    · intro all j d' ej en l
      obtain ⟨d, x⟩ := from' d' en.1.here
      have W := (twin x).words (g := g)
      have l' : lvl S d < m := by rw [W.1]; exact l
      exact (nm W.2.2.2.2.1).mp (all j d ej ((ends_ (ih m e) x l').mpr en) l')
    · intro all j d ej en l
      obtain ⟨d', x⟩ := to d en.1.here
      have W := (twin x).words (g := g)
      exact (nm W.2.2.2.2.1).mpr (all j d' ej ((ends_ (ih m e) x l).mp en) (by rw [← W.1]; exact l))
  have stand : ∀ {a w k n n'}, (∀ r r', R r r' → lvl S r < top S a → (Counts S g T r ↔ Counts S g T' r')) → Same n n' → (Stands S g (Counts S g T) w k n a ↔ Stands S g (Counts S g T') w k n' a) := by
    intro a w k n n' ih same0
    have same : (∀ c, n = some c → ∃ c', n' = some c' ∧ c.name = c'.name ∧ c.under = c'.under) ∧ ∀ c', n' = some c' → ∃ c, n = some c ∧ c.name = c'.name ∧ c.under = c'.under := by
      rcases same0 with ⟨a, b⟩ | ⟨c, c', a, b, t⟩
      · rw [a, b]; exact ⟨none_some, none_some⟩
      · rw [a, b]; exact ⟨fun _ e => ⟨_, rfl, by cases e; exact ⟨t.name, t.under⟩⟩, fun _ e => ⟨_, rfl, by cases e; exact ⟨t.name, t.under⟩⟩⟩
    have cov : ∀ {q}, (Covers q n ↔ Covers q n') ∧ (CitedBy q n ↔ CitedBy q n') := fun {q} => by
      constructor <;> constructor <;> intro cv c e
      · obtain ⟨d, e, a, b⟩ := same.2 c e; rw [← a, ← b]; exact cv d e
      · obtain ⟨d, e, a, b⟩ := same.1 c e; rw [a, b]; exact cv d e
      · obtain ⟨d, e, a, b⟩ := same.2 c e; rw [← b]; exact cv d e
      · obtain ⟨d, e, a, b⟩ := same.1 c e; rw [b]; exact cv d e
    -- A permission is its own twin.
    have perm : ∀ {q}, gives q = true → lvl S q < top S a → (Counts S g T q ↔ Counts S g T' q) := fun {q} yes lt => by
      constructor <;> intro c
      · obtain ⟨q', x⟩ := to q c.here; cases perms x yes; exact (ih q q x lt).mp c
      · obtain ⟨q', x⟩ := from' q c.here
        have yes' : gives q' = true := ((twin x).words (g := g)).2.2.1.trans yes
        cases perms x yes'; exact (ih _ _ x lt).mpr c
    have reach : ∀ {d d'}, R d d' → ∀ q b, Reaches S d q b ↔ Reaches S d' q b := fun {d d'} x q b => by
      unfold Reaches Lifts; rw [((twin x).words (g := g)).1, (twin x).name, (twin x).who]
    have low : ∀ {b}, Through g (Counts S g T) a n b ∨ Through g (Counts S g T') a n' b → About g a w k → gives a = true → gives b = true ∧ lvl S b < top S a := fun {b} o ab yes => by
      rcases o with (rfl | ⟨_, _, go⟩) | (rfl | ⟨_, _, go⟩)
      · exact ⟨yes, lower G ab yes⟩
      · exact ⟨go.2.2.1, goesOn_lower G ab go⟩
      · exact ⟨yes, lower G ab yes⟩
      · exact ⟨go.2.2.1, goesOn_lower G ab go⟩
    constructor
    · intro ⟨ha, ab, yes, cv, b, tb, all⟩
      have ⟨yb, lb⟩ := low (.inl tb) ab yes
      refine ⟨(perm yes (lower G ab yes)).mp ha, ab, yes, cov.1.mp cv, b, tb.imp id fun ⟨ci, cb, go⟩ => ⟨cov.2.mp ci, (perm yb lb).mp cb, go⟩, fun d' en re => ?_⟩
      obtain ⟨d, x⟩ := from' d' en.1.here
      have re := (reach x a b).mpr re
      obtain ⟨c, e, m⟩ := all d ((ends_ ih x re.1).mpr en) re
      obtain ⟨c', e', nm, _⟩ := same.1 c e
      exact ⟨c', e', by rw [← nm, ← ((twin x).words (g := g)).2.2.2.2.1]; exact m⟩
    · intro ⟨ha, ab, yes, cv, b, tb, all⟩
      have ⟨yb, lb⟩ := low (.inr tb) ab yes
      refine ⟨(perm yes (lower G ab yes)).mpr ha, ab, yes, cov.1.mpr cv, b, tb.imp id fun ⟨ci, cb, go⟩ => ⟨cov.2.mpr ci, (perm yb lb).mpr cb, go⟩, fun d en re => ?_⟩
      obtain ⟨d', x⟩ := to d en.1.here
      obtain ⟨c', e', m⟩ := all d' ((ends_ ih x re.1).mp en) ((reach x a b).mp re)
      obtain ⟨c, e, nm, _⟩ := same.2 c' e'
      exact ⟨c, e, by rw [nm, ((twin x).words (g := g)).2.2.2.2.1]; exact m⟩
  have all : ∀ r r', R r r' → (Counts S g T r ↔ Counts S g T' r') := by
    refine byHeight (S := S) fun r ih r' x => ?_
    have W := (twin x).words (g := g)
    have sm : Same (some r) (some r') := .inr ⟨r, r', rfl, rfl, twin x⟩
    rw [counts_iff G, counts_iff G]
    refine and_congr (and_congr ⟨fun _ => (there x).2, fun _ => (there x).1⟩ (exists_congr fun w => exists_congr fun k => W.2.2.2.2.2 w k)) (or_congr ?_ (exists_congr fun a => ?_))
    · rw [← (twin x).who]; exact keep sm fun m e q q' y lt => ih q (Nat.lt_of_lt_of_le lt (lvl_from G e)) q' y
    have wi : Within S r a ↔ Within S r' a := by unfold Within; rw [W.1, W.2.2.2.1]
    rw [wi, (twin x).who]
    exact and_congr_left fun wi => stand (fun q q' y lt => ih q (Nat.lt_of_lt_of_le lt (W.1 ▸ wi.1)) q' y) sm
  exact ⟨all, fun w k => exists_congr fun a => stand (fun q q' y _ => all q q' y) (.inl ⟨rfl, rfl⟩), fun w k => keep (.inl ⟨rfl, rfl⟩) fun _ _ q q' y _ => all q q' y⟩
end
/-- **Two endings that were said apart, about two people.** Who manages is the same if the one maker had heard of the other word, or the other way round. -/
theorem placed_turns {s t : Record} {p : Part} {q u : Who} {l m : List Name} (bs : s.body = .says (.stop q .manage l)) (bt : t.body = .says (.stop u .manage m)) (ne : q ≠ u) (ps : s.part = p) (pt : t.part = p)
    (rs : (placed F g).Proper h s .manage) (rt : (placed F g).Proper h t .manage) (nn : s.name ≠ t.name) (v : Who) :
    (placed F g).now (.record (t.hearing s) :: .record s :: h) v p .manage ↔ (placed F g).now (.record (s.hearing t) :: .record t :: h) v p .manage := by
  -- Neither changes who stands first.
  have ln : ∀ {s t : Record} {q u l m}, s.body = .says (.stop q .manage l) → t.body = .says (.stop u .manage m) → (placed F g).Proper h s .manage → (placed F g).Proper h t .manage → line F (.record (t.hearing s) :: .record s :: h) p = line F h p := fun {s t q u l m} bs bt rs rt => by
    have n1 : ∀ r, Here h r → s.name ∉ r.speaksOf := fun r a => (untold_ (rs.new r ⟨.inl a.1, a.2⟩).2).1
    have n2 : ∀ r, Here (.record s :: h) r → (t.hearing s).name ∉ r.speaksOf := fun r a => by
      rcases List.mem_cons.mp a.1 with e | i
      · cases e; unfold Record.speaksOf; rw [bs]; exact List.not_mem_nil
      · exact (untold_ (rt.new r ⟨.inl i, a.2⟩).2).1
    exact ((new_same (F := F) (s := t.hearing s) bt rfl n2).1 p).trans ((new_same (F := F) bs rfl n1).1 p)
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
  have key := twins_count (g := g) (line_good (F := F) h p) (T := At (.record (t.hearing s) :: .record s :: h) p) (T' := At (.record (s.hearing t) :: .record t :: h) p) (R := R) ?twin ?there ?to ?from_ ?perms ?heard
  · show HasR F g _ _ _ _ _ ↔ HasR F g _ _ _ _ _
    unfold HasR Has
    rw [ln bs bt rs rt, ln bt bs rt rs]
    refine or_congr .rfl (and_congr .rfl (or_congr (key.2.2 v _) ?_))
    exact ⟨fun ⟨k, ek, r, st, _⟩ => have ⟨r', st'⟩ := (key.2.1 v k).mp ⟨r, st⟩; ⟨k, ek, r', st', nofun⟩, fun ⟨k, ek, r, st, _⟩ => have ⟨r', st'⟩ := (key.2.1 v k).mpr ⟨r, st⟩; ⟨k, ek, r', st', nofun⟩⟩
  case twin =>
    rintro r r' (⟨e, _⟩ | ⟨e, e'⟩ | ⟨e, e'⟩)
    · rw [e]; exact ⟨rfl, rfl, rfl, rfl, rfl, .rfl, rfl, .rfl⟩
    · rw [e, e']; exact ⟨rfl, rfl, rfl, rfl, rfl, heard_ nn, rfl, .rfl⟩
    · rw [e, e']; exact ⟨rfl, rfl, rfl, rfl, rfl, (heard_ nn.symm).symm, rfl, .rfl⟩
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
/-- Whether a word counts does not go by one that comes from no higher up. -/
theorem counts_low {S : Succession} (G : S.Good) {T : Record → Prop} {s : Record} : ∀ q, lvl S q < lvl S s → (Counts S g (more s T) q ↔ Counts S g T q) := fun q l =>
  above_stays G q (fun e => Nat.lt_irrefl _ (e ▸ l)) (Nat.le_of_lt l)
/-- **Where managers have ranks no two can put each other out**, each by a word that would do it alone, whoever stands first. -/
theorem no_cross {s t : Record} {p : Part} (rs : (placed F g).Proper h s .manage) (rt : (placed F g).Proper h t .manage) {l m} (bs : s.body = .says (.stop t.who .manage l)) (bt : t.body = .says (.stop s.who .manage m))
    (es : (placed F g).ends (.record s :: h) s t.who p .manage) (et : (placed F g).ends (.record t :: h) t s.who p .manage) : False := by
  have G := line_good (F := F) h p
  have one : ∀ {s t : Record} {l m}, (placed F g).Proper h s .manage → (placed F g).Proper h t .manage → s.body = .says (.stop t.who .manage l) → t.body = .says (.stop s.who .manage m) →
      (placed F g).ends (.record s :: h) s t.who p .manage → (placed F g).ends (.record t :: h) t s.who p .manage → lvl (line F h p) t ≤ lvl (line F h p) s → False := by
    rintro s t l m rs rt bs bt ⟨sp, _, k, ek, _, above, _, stood_⟩ ⟨tp, _, k', ek', en, _⟩ le
    rw [g.manage] at ek ek'; cases ek; cases ek'
    have l1 := (new_same (F := F) bs rfl fun r a => (untold_ (rs.new r ⟨.inl a.1, a.2⟩).2).1).1 p
    have l2 := (new_same (F := F) bt rfl fun r a => (untold_ (rt.new r ⟨.inl a.1, a.2⟩).2).1).1 p
    rw [l1] at above stood_; rw [l2] at en
    rw [show At (.record s :: h) p = more s (At h p) by rw [← sp]; exact at_here rs.here] at above
    rw [show At (.record t :: h) p = more t (At h p) by rw [← tp]; exact at_here rt.here] at en
    rcases ((counts_iff G).mp en.1).2 with ⟨m, e, _⟩ | ⟨a, st, wi⟩
    · have := lvl_from G e; have := stood_ t m rfl e; omega
    · have low := Nat.lt_of_lt_of_le (lower G st.2.1 st.2.2.1) wi.1
      have c := (counts_low G a (Nat.lt_of_lt_of_le low le)).mpr ((counts_low G a low).mp st.1)
      exact absurd (above a c st.2.1 st.2.2.1) (Nat.not_lt.mpr (Nat.le_trans wi.1 le))
  exact (Nat.le_total (lvl (line F h p) t) (lvl (line F h p) s)).elim (one rs rt bs bt es et) (one rt rs bt bs et es)

/-! ## All of it -/

/-- An ending says nothing about who stands first. -/
theorem stood_stop {s : Record} {w x l} (b : s.body = .says (.stop w x l)) : stood F (all_ (.record s :: h)) = stood F (all_ h) := by
  have up : ∀ {p} r, At h p r → At (.record s :: h) p r := fun r a => at_cons.mpr (.inr a)
  have down : ∀ {p r v}, At (.record s :: h) p r → r.body = .says v → (∀ w x l, v ≠ .stop w x l) → At h p r := fun a e n => (at_cons.mp a).resolve_left fun ⟨q, _⟩ => by subst q; rw [b] at e; cases e; exact n _ _ _ rfl
  have yes : ∀ {p n d w}, Yes (At (.record s :: h) p) n d w → Yes (At h p) n d w := fun ⟨a, e, x, y, b, z⟩ => ⟨a, e, down x b nofun, y, b, z⟩
  have agr : ∀ {p r n}, At (.record s :: h) p r → r.body = .says (.agree n) → At h p r := fun a e => down a e nofun
  have less := going_less (F := F) (T := all_ h) (U := all_ (.record s :: h)) (handed_up up) (followed_up up) fun n C x _ e => ⟨fun ⟨a, ⟨u, b, c, q, m⟩, ⟨k, l, d⟩, y⟩ => ⟨down a d.1 nofun, ⟨u, b, c, q, half_up (fun _ => And.imp yes (wanted_of fun _ a b => agr a b)) m⟩, ⟨k, l, d⟩, y.imp id yes⟩,
    fun ⟨a, b, N, c, u, d, i, j, k, tk⟩ => ⟨down a tk.choose_spec.choose_spec.2.1 nofun, b, N, down c tk.choose_spec.choose_spec.1 nofun, u, d, i, j, k, took_up (fun _ _ _ => yes) tk⟩⟩
  exact stood_same less
/-- What was once allowed was so whatever stays of the first place, and whatever ended since. -/
theorem backed_stop {s : Record} {w x l} (b : s.body = .says (.stop w x l)) {p : Part} {q : Record} (al : gives q = true) :
    Backed (line F (.record s :: h) p) g (At (.record s :: h) p) q ↔ Backed (line F h p) g (At h p) q := by
  have es := stood_stop (F := F) (h := h) b
  have el : (line F (.record s :: h) p).len = (line F h p).len := congrArg List.length es
  have eo : (line F (.record s :: h) p).once = (line F h p).once := by show (fun r => ∃ s ∈ stood F _, _) = fun r => ∃ s ∈ stood F _, _; rw [es]
  -- A permission puts nobody as high as the first place, so how high somebody stood there does not matter for it.
  have raw : ∀ {S : Succession} {r a : Record}, S.Good → Fair a → gives a = true → (Within S r a ↔ seat a ≤ height r ∧ (past r = true → past a = true)) := fun {S r a} G f al => by
    have lt := f.2 al
    unfold Within top
    by_cases z : height r = 0
    · refine iff_of_false (fun y => ?_) fun y => by omega
      have : lvl S r ≤ S.len := by
        cases e : S.of_ r with
        | none => rw [lvl_none e]; omega
        | some m => rw [lvl_of e z]; exact Nat.le_of_lt (G.of_lt e)
      omega
    · rw [lvl_low z]; exact and_congr (Nat.add_le_add_iff_left) .rfl
  have go : ∀ {S S' : Succession} {T U : Record → Prop}, S.Good → S'.Good → S.once = S'.once → (∀ r, gives r = true → T r → U r) → ∀ {q}, Backed S g T q → gives q = true → Backed S' g U q := fun {S S' T U} G G' eo up {q} bq => by
    induction bq with
    | first r hr is by_ => exact fun al => .first r (up r al hr) is (eo ▸ by_)
    | under r a hr is to yes cites wi _ ih => exact fun al => .under r a (up r al hr) is to yes cites ((raw G' to.2 yes).mpr ((raw G to.2 yes).mp wi)) (ih yes)
  refine ⟨fun y => go (line_good _ _) (line_good _ _) eo (fun r al a => (at_cons.mp a).resolve_left fun ⟨e, _⟩ => ?_) y al, fun y => go (line_good _ _) (line_good _ _) eo.symm (fun r _ a => at_cons.mpr (.inr a)) y al⟩
  subst e; unfold gives at al; rw [b] at al; cases al


/-- A word that has nothing to do with who stands first changes nothing about any handing over. -/
theorem inForce_plain {s : Record} (no : ∀ v, s.body = .says v → Word.stands v = false) {r : Record} : InForce F (.record s :: h) r ↔ InForce F h r := by
  have up : ∀ {p} r, At h p r → At (.record s :: h) p r := fun r a => at_cons.mpr (.inr a)
  have down : ∀ {p r v}, At (.record s :: h) p r → r.body = .says v → Word.stands v = true → At h p r := fun a b t => (at_cons.mp a).resolve_left fun ⟨e, _⟩ => by subst e; rw [no _ b] at t; cases t
  have yes : ∀ {p n d w}, Yes (At (.record s :: h) p) n d w → Yes (At h p) n d w := fun ⟨a, e, x, y, b, z⟩ => ⟨a, e, down x b rfl, y, b, z⟩
  have less := going_less (F := F) (T := all_ h) (U := all_ (.record s :: h)) (handed_up up) (followed_up up) fun n C x _ e => ⟨fun ⟨a, ⟨u, b, c, q, m⟩, ⟨k, l, d⟩, y⟩ => ⟨down a d.1 rfl, ⟨u, b, c, q, half_up (fun _ => And.imp yes (wanted_of fun _ a b => down a b rfl)) m⟩, ⟨k, l, d⟩, y.imp id yes⟩,
    fun ⟨a, b, N, c, u, d, i, j, k, tk⟩ => ⟨down a tk.choose_spec.choose_spec.2.1 rfl, b, N, down c tk.choose_spec.choose_spec.1 rfl, u, d, i, j, k, took_up (fun _ _ _ => yes) tk⟩⟩
  have used : Used F (.record s :: h) r ↔ Used F h r := exists_congr fun n => exists_congr fun y => by rw [(less n).2]
  unfold InForce; rw [used]
/-- Nothing is ever open about who manages, nor about whose it is. -/
theorem placed_undisputed (F : Founding) (g : Grouping) (h : List Fact) (p : Part) : (placed F g).Undisputed h p := ⟨fun _ => id, fun _ _ ⟨_, a, b⟩ ⟨_, a', b'⟩ => by rw [a] at a'; cases a'; exact b.trans b'.symm⟩
theorem placed_frank (F : Founding) (g : Grouping) : (placed F g).Frank where
  floor := ⟨by show 0 < 100000; decide, Nat.le_refl _⟩
  measured n := (n rfl).elim
  testimony _ t := t.elim
  stranger t := t.elim
  about {h s r x} w := by
    obtain ⟨v, b⟩ := w
    have moved : Word.stands v = true → (placed F g).Aims r.who v := fun z => by
      cases v <;> first | rfl | cases z | (rename_i y _; cases y <;> first | exact .inr (.inl rfl) | cases z)
    rintro (z | ⟨e, k, ek, c⟩ | t)
    · refine .inl (.inl ⟨v, b, .inl (moved (Classical.byContradiction fun no => ?_))⟩)
      have plain : ∀ v, s.body = .says v → Word.stands v = false := fun v' e => by rw [b] at e; cases e; exact Bool.not_eq_true _ ▸ no
      exact z.elim (fun z => z (line_plain plain _)) fun z => z (inForce_plain plain)
    · refine .inl (.inl ⟨v, b, .inl ?_⟩)
      have on : ∀ {u j}, About g s u j → (u = r.who ∨ j = .manage) → (placed F g).Aims r.who v := fun {u j} ab o => by
        have t := ab.1; unfold target at t; rw [b] at t
        cases v <;> first | (cases t; done) | (obtain ⟨_, x, q⟩ := Option.map_eq_some_iff.mp t; cases q; exact o.imp id fun o => .inr ⟨.manage, by rw [x, o], g.manage⟩)
      cases c with
      | about _ ab => exact on ab (.inl rfl)
      | decides _ _ ab => exact on ab (.inr rfl)
    · exact .inl (.inr (.inl t))
  source {h} := ⟨fun n => .inl (hasR_source (n := none) none_some n), fun n => .inl (hasR_source (fun _ e => by cases e; rfl) n)⟩
  patient {h r x} pl o := by
    obtain ⟨k, ek⟩ := g.plain x pl
    rcases o.1 (fun e => by subst e; cases pl) k ek with ⟨⟨d, en, _⟩, _⟩ | ⟨ro, _⟩
    · obtain ⟨y, l, b, _⟩ := stop_of en.2.1 en.2.2.1
      exact .inr ⟨d, _, y, l, en.1.here.1, b, .inr (.inl ⟨en.1.here.2, k, ek, .about d en.2.1⟩)⟩
    · exact .inl ro
  over {h s r x} _ e no may_ ro _ := by
    obtain ⟨sp, xs, k, ek, en, _⟩ := e
    refine ⟨fun _ k' e' => ?_, may_⟩
    rw [ek] at e'; cases e'
    obtain ⟨y, l, b, _⟩ := stop_of en.2.1 en.2.2.1
    exact .inr ⟨rooted_up (fun q c _ _ => c.1) ro, .inl ⟨s, en, fun c q m => by cases q; unfold known at m; rw [b] at m; exact no (.inl (by unfold Record.honours; rw [b]; exact m))⟩⟩
  housed h _ := by
    obtain ⟨t0, _, at0, _⟩ := now_first (F := F) h everywhere
    exact ⟨h, .self, t0.who, 0, .inr ⟨nofun, .inl ⟨0, at0, .inr fun _ d _ _ l => absurd l (Nat.not_lt_zero _)⟩⟩, trivial⟩
  mine _ n := (n .rfl).elim
  whose := ⟨fun {p h k} s o => by show (∃ _, _) ↔ ∃ _, _; rw [show all_ h = all_ k from s.at_ (.inr rfl)], fun h p _ => have ⟨t0, e, _⟩ := now_first (F := F) h p; ⟨_, t0, e, rfl⟩,
    fun {h p w} ⟨s, e, q⟩ => by cases q; exact (line_had (List.mem_of_getElem? e)).2 p⟩
  cause {h p} o := o.elim (fun ⟨_, o⟩ => o.elim) fun ⟨_, _, a, b, ne⟩ => absurd ((placed_undisputed F g h p).2 _ _ a b) ne
  calm _ _ := ⟨fun _ _ _ _ _ => placed_undisputed F g _ _, fun _ _ _ _ _ _ _ _ _ _ _ _ _ => placed_undisputed F g _ _⟩
  shown _ _ _ bs bt _ _ ps pt _ _ es et := (no_cross ps pt bs bt es et).elim
  turns _ _ bs bt ne ps pt rs rt _ _ nn _ _ d := absurd (placed_turns bs bt ne ps pt rs rt nn _) d
  certain _ un := ⟨placed_certain un, id⟩
  before {h s r w x l} b := by
    show _ ∨ _ ↔ _ ∨ _
    rw [stood_stop b]
    exact or_congr .rfl (exists_congr fun k => exists_congr fun q => and_congr_right fun _ => ⟨fun ⟨a, ab, al, m⟩ => ⟨(backed_stop b al).mp a, ab, al, m⟩, fun ⟨a, ab, al, m⟩ => ⟨(backed_stop b al).mpr a, ab, al, m⟩⟩)
  mends _ _ _ _ := ⟨[], fun _ m => absurd m List.not_mem_nil, fun _ => id⟩
end Placed
end Ecrdt.One
