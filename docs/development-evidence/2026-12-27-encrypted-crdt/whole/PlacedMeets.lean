import PlacedLaws
import RanksMeet
/-! **What a device writes about rights has the force that it should have, where managers stand in ranks and the first place can change hands** (`Deciding.Writes`). It goes as in `RanksMeet`. New is what somebody has because they stand in the first place, or stood there. -/
namespace Ecrdt.One
open Ranks (places height seat gives past known target aboutRight more)
namespace Placed
variable {S : Succession} (G : S.Good) {g : Grouping} {T : Record → Prop}

/-! ## One permission more, that nobody has heard of yet -/
section
include G
theorem stands_but {ok ok' : Record → Prop} {s a : Record} {w k n} (gs : gives s = true) (same : ∀ q, lvl S q < top S a → About g q w k → q ≠ s → (ok q ↔ ok' q)) (ne : a ≠ s)
    (deaf : s.name ∉ a.heard) (x : Stands S g ok w k n a) : Stands S g ok' w k n a := by
  obtain ⟨ha, ab, al, cv, b, tb, all⟩ := x
  have no : ∀ {q}, gives q = false → q ≠ s := fun e f => by rw [f, gs] at e; cases e
  refine ⟨(same a (lower G ab al) ab ne).mp ha, ab, al, cv, b, tb.imp id fun ⟨c, hb, go⟩ => ⟨c, (same b (goesOn_lower G ab go) (go.about ab) fun e => deaf (e ▸ go.1)).mp hb, go⟩, fun d hd re => all d ?_ re⟩
  exact ⟨(same d re.1 hd.2.1 (no hd.2.2.1)).mpr hd.1, hd.2.1, hd.2.2.1, fun c hc abc alc ov => hd.2.2.2 c ((same c (Nat.lt_of_le_of_lt ov.2.1 re.1) abc (no alc)).mp hc) abc alc ov⟩
omit G in
theorem keeps_but {ok ok' : Record → Prop} {s : Record} {w k n} (gs : gives s = true) (same : ∀ m, from_ S w n = some m → ∀ j, k = some j → ∀ q, lvl S q < m → About g q w j → q ≠ s → (ok q ↔ ok' q)) (x : Keeps S g ok w k n) : Keeps S g ok' w k n := by
  obtain ⟨m, e, c⟩ := x
  have no : ∀ {q}, gives q = false → q ≠ s := fun e f => by rw [f, gs] at e; cases e
  refine ⟨m, e, c.imp id fun all j d ej hd l => all j d ej ?_ l⟩
  have sm := same m e j ej
  exact ⟨(sm d l hd.2.1 (no hd.2.2.1)).mpr hd.1, hd.2.1, hd.2.2.1, fun c hc abc alc ov => hd.2.2.2 c ((sm c (Nat.lt_of_le_of_lt ov.2.1 l) abc (no alc)).mp hc) abc alc ov⟩
section
variable {s : Record} (gs : gives s = true) (deaf : ∀ r, T r → s.name ∉ r.under ++ r.heard) (new : ¬ T s)
include gs deaf new
/-- **A new permission changes nothing for any other word**, unless it is one to manage and takes in words. -/
theorem new_permission (takes : known s = [] ∨ ∀ w, ¬ About g s w .manage) : ∀ q, q ≠ s → (Counts S g (more s T) q ↔ Counts S g T q) := by
  refine byHeight (S := S) fun q ih ne => ?_
  rw [counts_iff G, counts_iff G, more_but ne]
  have ke : ∀ {m}, from_ S q.who (some q) = some m → m ≤ lvl S q := fun e => lvl_from G e
  refine and_congr_right fun here => or_congr ⟨keeps_but gs fun m e j _ x l _ nx => ih x (Nat.lt_of_lt_of_le l (ke e)) nx, keeps_but gs fun m e j _ x l _ nx => (ih x (Nat.lt_of_lt_of_le l (ke e)) nx).symm⟩ (exists_congr fun a => and_congr_left fun wi => ?_)
  have ds := deaf q here.1
  have near : ∀ x, lvl S x < top S a → About g x q.who .manage → x ≠ s → (Counts S g (more s T) x ↔ Counts S g T x) := fun x l _ => ih x (Nat.lt_of_lt_of_le l wi.1)
  constructor <;> intro st
  · have na : a ≠ s := fun e => by
      subst e
      rcases takes with z | z
      · exact (st.2.2.2.1 q rfl).elim (fun m => ds (List.mem_append_left _ m)) fun m => by rw [z] at m; cases m
      · exact z _ st.2.1
    exact stands_but G gs near na (fun m => deaf a ((more_but na).mp st.1.here) (List.mem_append_right _ m)) st
  · exact stands_but G gs (fun x l ab n => (near x l ab n).symm) (fun e => new (e ▸ st.1.here)) (fun m => deaf a st.1.here (List.mem_append_right _ m)) st
theorem new_has (takes : known s = [] ∨ ∀ w, ¬ About g s w .manage) {w c y} (nc : s.name ∉ c.under) (nt : c.name ∉ known s) : Has S g (more s T) w (some c) y ↔ Has S g T w (some c) y := by
  have same := new_permission G (g := g) gs deaf new takes
  refine or_congr ⟨keeps_but gs fun _ _ _ _ x _ _ => same x, keeps_but gs fun _ _ _ _ x _ _ nx => (same x nx).symm⟩ (exists_congr fun k => and_congr_right fun _ => exists_congr fun a => and_congr_left fun _ => ?_)
  constructor <;> intro st
  · have na : a ≠ s := fun e => by subst e; exact (st.2.2.2.1 c rfl).elim nc nt
    exact stands_but G gs (fun x _ _ => same x) na (fun m => deaf a ((more_but na).mp st.1.here) (List.mem_append_right _ m)) st
  · exact stands_but G gs (fun x _ _ n => (same x n).symm) (fun e => new (e ▸ st.1.here)) (fun m => deaf a st.1.here (List.mem_append_right _ m)) st
end

/-! ## One ending more, that lists just what is due -/

/-- A word that is not about managing changes nothing for any other. -/
theorem others_count {s : Record} (no : ∀ w, ¬ About g s w .manage) : ∀ q, q ≠ s → (Counts S g (more s T) q ↔ Counts S g T q) := by
  refine byHeight (S := S) fun q ih ne => ?_
  rw [counts_iff G, counts_iff G, more_but ne]
  exact and_congr_right fun _ => or_congr (keeps_own G fun x l j ej ab => ih x l fun e => by cases ej; exact no _ (e ▸ ab)) (exists_congr fun a => and_congr_left fun wi => stands_same G fun x l ab => ih x (Nat.lt_of_lt_of_le l wi.1) fun e => no _ (e ▸ ab))
omit G in
/-- An ending that nobody has heard of has no other in its place. -/
theorem new_ending {s : Record} {w k} (c : Counts S g (more s T) s) (ab : About g s w k) (al : gives s = false) (deaf : ∀ r, T r → s.name ∉ r.under ++ r.heard) :
    Ending S g (Counts S g (more s T)) w k s := ⟨c, ab, al, fun q hq _ _ ov => by
  rcases hq.here with e | m
  · subst e; exact ab.2.1 (List.mem_append_right _ ov.1)
  · exact deaf q m (List.mem_append_right _ ov.1)⟩
/-- What stands by a permission with the new ending stood by it before, or it is on the list. -/
theorem let_stand {s : Record} {w k c a} (ab : About g s w k) (al : gives s = false) (deaf : ∀ r, T r → s.name ∉ r.under ++ r.heard) (new : ¬ T s)
    (cn : ∀ q, q ≠ s → (Counts S g (more s T) q ↔ Counts S g T q)) (st : Stands S g (Counts S g (more s T)) w k (some c) a) :
    Stands S g (Counts S g T) w k (some c) a ∨ c.name ∈ known s ∧ Counts S g T a := by
  have na : a ≠ s := fun e => by have := st.2.2.1; rw [e, al] at this; cases this
  by_cases h : lvl S s < top S a ∧ Counts S g (more s T) s
  · obtain ⟨b, _, all⟩ := st.2.2.2.2
    obtain ⟨_, e, m⟩ := all s (new_ending h.2 ab al deaf) ⟨h.1, fun q => deaf a ((more_but na).mp st.1.here) (List.mem_append_right _ q.1)⟩
    cases e; exact .inr ⟨m, (cn a na).mp st.1⟩
  · refine .inl (stands_near G (fun q l _ => ?_) st)
    by_cases e : q = s
    · subst e; exact iff_of_false (fun c => h ⟨l, c⟩) fun c => new c.here
    · exact cn q e
omit G in
theorem let_keep {s : Record} {w k c} (ab : About g s w k) (al : gives s = false) (deaf : ∀ r, T r → s.name ∉ r.under ++ r.heard) (new : ¬ T s)
    (cn : ∀ q, q ≠ s → (Counts S g (more s T) q ↔ Counts S g T q)) (x : Keeps S g (Counts S g (more s T)) w (some k) (some c)) : Keeps S g (Counts S g T) w (some k) (some c) ∨ c.name ∈ known s ∧ ∃ m, S.of_ c = some m := by
  obtain ⟨m, e, f | all⟩ := x
  · exact .inl ⟨m, e, .inl f⟩
  by_cases h : lvl S s < m ∧ Counts S g (more s T) s
  · obtain ⟨_, e', i⟩ := all k s rfl (new_ending h.2 ab al deaf) h.1
    cases e'; exact .inr ⟨i, m, e⟩
  · refine .inl (keeps_near (fun m' e' j _ q l _ => ?_) ⟨m, e, .inr all⟩)
    rw [e] at e'; cases e'
    by_cases eq : q = s
    · subst eq; exact iff_of_false (fun c => h ⟨l, c⟩) fun c => new c.here
    · exact cn q eq
omit G in
/-- What stood goes on standing if it is on the list. -/
theorem let_go {s : Record} {w k c a} (al : gives s = false) (new : ¬ T s) (cn : ∀ q, q ≠ s → (Counts S g (more s T) q ↔ Counts S g T q))
    (li : c.name ∈ known s) (st : Stands S g (Counts S g T) w k (some c) a) : Stands S g (Counts S g (more s T)) w k (some c) a := by
  obtain ⟨ha, ab, al', cv, b, tb, all⟩ := st
  have old : ∀ {q}, Counts S g T q → Counts S g (more s T) q := fun {q} c => (cn q fun e => new (e ▸ c.here)).mpr c
  refine ⟨old ha, ab, al', cv, b, tb.imp id fun ⟨x, hb, go⟩ => ⟨x, old hb, go⟩, fun d en re => ?_⟩
  by_cases e : d = s
  · subst e; exact ⟨c, rfl, li⟩
  · exact all d ⟨(cn d e).mp en.1, en.2.1, en.2.2.1, fun c' hc' abc alc ov => en.2.2.2 c' (old hc') abc alc ov⟩ re
omit G in
theorem go_keep {s : Record} {w k c} (new : ¬ T s) (cn : ∀ q, q ≠ s → (Counts S g (more s T) q ↔ Counts S g T q))
    (li : c.name ∈ known s) (x : Keeps S g (Counts S g T) w k (some c)) : Keeps S g (Counts S g (more s T)) w k (some c) := by
  obtain ⟨m, e, z⟩ := x
  have old : ∀ {q}, Counts S g T q → Counts S g (more s T) q := fun {q} c => (cn q fun e => new (e ▸ c.here)).mpr c
  refine ⟨m, e, z.imp id fun all j d ej en l => ?_⟩
  by_cases ed : d = s
  · subst ed; exact ⟨c, rfl, li⟩
  · exact all j d ej ⟨(cn d ed).mp en.1, en.2.1, en.2.2.1, fun c' hc' abc alc ov => en.2.2.2 c' (old hc') abc alc ov⟩ l
/-- **An ending that lists the words that count and what all endings before it honour leaves every other word as it was.** -/
theorem dismissed {s : Record} {w k} (ab : About g s w k) (al : gives s = false) (deaf : ∀ r, T r → s.name ∉ r.under ++ r.heard) (new : ¬ T s)
    (lists : k = .manage → ∀ q, T q → q.who = w → (∃ v j, About g q v j) →
      (Counts S g T q → q.name ∈ known s) ∧ (q.name ∈ known s → Counts S g T q ∨ ∀ d, Ending S g (Counts S g T) w k d → q.name ∈ known d)) :
    ∀ q, q ≠ s → (Counts S g (more s T) q ↔ Counts S g T q) := by
  by_cases km : k = .manage
  case neg => exact others_count G fun v a => km (ab.one a).2
  subst km
  by_cases cs : Counts S g (more s T) s
  case neg => exact fun q _ => idle G cs q
  refine byHeight (S := S) fun q ih ne => ?_
  rw [counts_iff G, counts_iff G, more_but ne]
  refine and_congr_right fun here => ?_
  by_cases wq : w = q.who
  case neg =>
    exact or_congr (keeps_own G fun x l j ej abx => ih x l fun e => by cases ej; exact wq (ab.one (e ▸ abx)).1) (exists_congr fun a => and_congr_left fun wi => stands_same G fun x l abx => ih x (Nat.lt_of_lt_of_le l wi.1) fun e => wq (ab.one (e ▸ abx)).1)
  subst wq
  have ⟨l1, l2⟩ := lists rfl q here.1 rfl here.2
  have gives_ : ∀ {x}, gives x = true → x ≠ s := fun a e => by rw [e, al] at a; cases a
  have below : ∀ {a x}, Within S q a → lvl S x < top S a → lvl S x < lvl S q := fun wi lt => Nat.lt_of_lt_of_le lt wi.1
  -- If `s` had taken the place of `c`, it lists what counted or what all the endings before it honoured.
  have taken : ∀ {c}, lvl S c < lvl S q → Ending S g (Counts S g T) q.who .manage c → ¬ Counts S g T q →
      (∀ c', Counts S g (more s T) c' → About g c' q.who .manage → gives c' = false → Lifts S c' c → c' = s → q.name ∈ known s) →
      (Ending S g (Counts S g (more s T)) q.who .manage c → ∃ r, some q = some r ∧ r.name ∈ known c) → ∃ r, some q = some r ∧ r.name ∈ known c := fun {c} lt en nq inn go => by
    have hc := (ih c lt fun e => new (e ▸ en.1.here)).mpr en.1
    by_cases x : ∃ c', Counts S g (more s T) c' ∧ About g c' q.who .manage ∧ gives c' = false ∧ Lifts S c' c
    case neg => exact go ⟨hc, en.2.1, en.2.2.1, fun c' hc' abc alc ov => x ⟨c', hc', abc, alc, ov⟩⟩
    obtain ⟨c', hc', abc, alc, ov⟩ := x
    have e : c' = s := Classical.byContradiction fun ne => en.2.2.2 c' ((ih c' (Nat.lt_of_le_of_lt ov.2.1 lt) ne).mp hc') abc alc ov
    exact (l2 (inn c' hc' abc alc ov e)).elim (fun c => absurd c nq) fun ow => ⟨_, rfl, ow c en⟩
  constructor
  · intro h
    refine Classical.byContradiction fun no => ?_
    have nq : ¬ Counts S g T q := fun c => no ((counts_iff G).mp c).2
    rcases h with ⟨m, e, f | all⟩ | ⟨a, ⟨ha, aba, ala, cv, b, tb, all⟩, wi⟩
    · exact no (.inl ⟨m, e, .inl f⟩)
    · have le := lvl_from G e
      refine no (.inl ⟨m, e, .inr fun j c ej en l => ?_⟩)
      cases ej
      refine taken (Nat.lt_of_lt_of_le l le) en nq (fun c' hc' abc _ ov eq => ?_) fun en' => all _ c rfl en' l
      subst eq
      obtain ⟨_, hy, i⟩ := all _ c' rfl (new_ending hc' abc al deaf) (Nat.lt_of_le_of_lt ov.2.1 l)
      cases hy; exact i
    · refine no (.inr ⟨a, ⟨(ih a (below wi (lower G aba ala)) (gives_ ala)).mp ha, aba, ala, cv, b, tb.imp id fun ⟨c, hb, go⟩ =>
        ⟨c, (ih b (below wi (goesOn_lower G aba go)) (gives_ go.2.2.1)).mp hb, go⟩, fun c en re => ?_⟩, wi⟩)
      refine taken (below wi re.1) en nq (fun c' hc' abc _ ov eq => ?_) fun en' => all c en' re
      subst eq
      have ta : T a := (more_but (gives_ ala)).mp ha.here
      obtain ⟨_, hy, i⟩ := all c' (new_ending hc' abc al deaf) ⟨Nat.lt_of_le_of_lt ov.2.1 re.1, fun q => deaf a ta (List.mem_append_right _ q.1)⟩
      cases hy; exact i
  · intro h
    have cq : Counts S g T q := (counts_iff G).mpr ⟨here, h⟩
    rcases h with ⟨m, e, z⟩ | ⟨a, ⟨ha, aba, ala, cv, b, tb, all⟩, wi⟩
    · have le := lvl_from G e
      refine .inl ⟨m, e, z.imp id fun all j c ej en l => ?_⟩
      cases ej
      by_cases ec : c = s
      · subst ec; exact ⟨_, rfl, l1 cq⟩
      · have lt := Nat.lt_of_lt_of_le l le
        exact all _ c rfl ⟨(ih c lt ec).mp en.1, en.2.1, en.2.2.1, fun c' hc' abc alc ov => en.2.2.2 c' ((ih c' (Nat.lt_of_le_of_lt ov.2.1 lt) fun e => new (e ▸ hc'.here)).mpr hc') abc alc ov⟩ l
    · refine .inr ⟨a, ⟨(ih a (below wi (lower G aba ala)) (gives_ ala)).mpr ha, aba, ala, cv, b, tb.imp id fun ⟨c, hb, go⟩ =>
        ⟨c, (ih b (below wi (goesOn_lower G aba go)) (gives_ go.2.2.1)).mpr hb, go⟩, fun c en re => ?_⟩, wi⟩
      by_cases e : c = s
      · subst e; exact ⟨_, rfl, l1 cq⟩
      · exact all c ⟨(ih c (below wi re.1) e).mp en.1, en.2.1, en.2.2.1, fun c' hc' abc alc ov =>
          en.2.2.2 c' ((ih c' (Nat.lt_of_le_of_lt ov.2.1 (below wi re.1)) fun e => new (e ▸ hc'.here)).mpr hc') abc alc ov⟩ re
omit G in
/-- Of two rights that go together one is there if the other is, but for looking at what was deleted. -/
theorem has_with {w n x y k} (ex : g.of x = some k) (ey : g.of y = some k) (nx : x = .recall → y = .recall) (h : Has S g T w n y) : Has S g T w n x := by
  refine h.imp (fun z => by rw [ex]; rw [ey] at z; exact z) fun ⟨j, e, r, st, z⟩ => ⟨k, ex, r, ?_, fun e => z (nx e)⟩
  rw [ey] at e; cases e; exact st
/-- Whatever the ending lists of somebody's keeps the right that it had, and gets none back, if that is how the list came about. -/
theorem kept {R : Prop} {s : Record} {w k} (ab : About g s w k) (al : gives s = false) (deaf : ∀ r, T r → s.name ∉ r.under ++ r.heard) (new : ¬ T s)
    (cn : ∀ q, q ≠ s → (Counts S g (more s T) q ↔ Counts S g T q)) (r : Record) (y : Right) :
    ((r.who = w → g.of y = some k → r.name ∈ known s) → Has S g T r.who (some r) y → Has S g (more s T) r.who (some r) y) ∧
    ((r.who = w → g.of y = some k → r.name ∈ known s → (Has S g T w (some r) y ∨ ¬ Barred S g T R w k (some r)) ∨ ∀ d, Ending S g (Counts S g T) w k d → r.name ∈ known d) →
      Has S g (more s T) r.who (some r) y → Has S g T r.who (some r) y) := by
  by_cases same : r.who = w ∧ g.of y = some k
  case neg =>
    have : Has S g (more s T) r.who (some r) y ↔ Has S g T r.who (some r) y := by
      have ne : ∀ {q j}, g.of y = some j → About g q r.who j → q ≠ s := fun ej aq e => same (by subst e; have := aq.one ab; exact ⟨this.1, ej.trans (congrArg some this.2)⟩)
      exact or_congr (keeps_same fun _ _ j ej q _ aq => cn q (ne ej aq)) (exists_congr fun j => and_congr_right fun ej => exists_congr fun a => and_congr_left fun _ => stands_same G fun q _ aq => cn q (ne ej aq))
    exact ⟨fun _ => this.mpr, fun _ => this.mp⟩
  obtain ⟨rfl, ey⟩ := same
  refine ⟨fun li => Or.imp (go_keep new cn (li rfl ey)) fun ⟨j, e, a, st, z⟩ => ?_, fun li => ?_⟩
  · rw [ey] at e; cases e; exact ⟨_, ey, a, let_go al new cn (li rfl ey) st, z⟩
  · -- Nothing had shut it out, or every ending before had honoured it.
    have go : (S.once r ∨ ∃ a, Counts S g T a ∧ About g a r.who k ∧ gives a = true ∧ Covers a (some r)) → r.name ∈ known s → Has S g T r.who (some r) y ∨ ∀ d, Ending S g (Counts S g T) r.who k d → r.name ∈ known d := fun gr m => by
      rcases li rfl ey m with (h | no) | ow
      · exact .inl h
      · refine .inr fun d en => Classical.byContradiction fun nk => no (.inl ⟨⟨d, en, fun c e => by cases e; exact nk⟩, gr.imp (fun o => ⟨r, rfl, o⟩) .inr⟩)
      · exact .inr ow
    rintro (z | ⟨j, e, a, st, z⟩)
    · rw [ey] at z
      rcases let_keep ab al deaf new cn z with z | ⟨i, m, e⟩
      · exact .inl (by rw [ey]; exact z)
      · exact (go (.inl (G.once e)) i).elim id fun all => .inl ⟨m, e, .inr fun j d ej en _ => ⟨r, rfl, all d (by rw [ey] at ej; cases ej; exact en)⟩⟩
    rw [ey] at e; cases e
    rcases let_stand G ab al deaf new cn st with st' | ⟨m, ca⟩
    · exact .inr ⟨_, ey, a, st', z⟩
    have ⟨_, aba, ala, cv, _⟩ := st
    exact (go (.inr ⟨a, ca, aba, ala, cv⟩) m).elim id fun all => .inr ⟨_, ey, a, ⟨ca, aba, ala, cv, a, .inl rfl, fun d en _ => ⟨r, rfl, all d en⟩⟩, z⟩
/-- An ending of one right takes only what that person did under it and what it does not list. -/
theorem narrow_ {s r : Record} {w x y l} (hs : ¬ T s) (no : ∀ v, ¬ About g s v .manage) (b : s.body = .says (.stop w x l)) (li : ∀ k, r.who = w → g.of x = some k → g.of y = some k → r.name ∈ l) (m : Has S g T r.who (some r) y) : Has S g (more s T) r.who (some r) y := by
  have same := others_count G (T := T) no
  have up : ∀ {q}, Counts S g T q → Counts S g (more s T) q := fun {q} c => (same q fun e => hs (e ▸ c.here)).mpr c
  have of_s : ∀ {v k}, About g s v k → v = w ∧ g.of x = some k := fun {v k} ab => by
    have t := ab.1; unfold target at t; rw [b] at t; obtain ⟨_, e, q⟩ := Option.map_eq_some_iff.mp t; cases q; exact ⟨rfl, e⟩
  have kn : ∀ {j}, g.of y = some j → About g s r.who j → r.name ∈ known s := fun ey ab => by
    have ⟨rw_, ex⟩ := of_s ab; unfold known; rw [b]; exact li _ rw_ ex ey
  refine m.imp (fun ⟨m, e, z⟩ => ⟨m, e, z.imp id fun all j d ej en l => ?_⟩) fun ⟨k, ek, a, ⟨ha, ab, al, cv, b', tb, all⟩, pa⟩ => ⟨k, ek, a, ⟨up ha, ab, al, cv, b', tb.imp id fun ⟨c, hb, z⟩ => ⟨c, up hb, z⟩, fun e en re => ?_⟩, pa⟩
  · by_cases es : d = s
    · subst es; exact ⟨r, rfl, kn ej en.2.1⟩
    · exact all j d ej ⟨(same d es).mp en.1, en.2.1, en.2.2.1, fun q hq => en.2.2.2 q (up hq)⟩ l
  · by_cases es : e = s
    · subst es; exact ⟨r, rfl, kn ek en.2.1⟩
    · exact all e ⟨(same e es).mp en.1, en.2.1, en.2.2.1, fun q hq => en.2.2.2 q (up hq)⟩ re
/-- It names what its maker has the right to manage by, and claims no higher place. So it counts. -/
theorem speaks {s : Record} (fair : Fair s) (is : ∃ q, target g s = some q)
    (may : (∃ m, S.of_ s = some m ∧ ∀ d, Ending S g (Counts S g T) s.who .manage d → ¬ lvl S d < m) ∨ ∃ a, Stands S g (Counts S g T) s.who .manage none a ∧ a.name ∈ s.under ∧ top S a ≤ lvl S s ∧ past s = false) : Counts S g (more s T) s := by
  obtain ⟨⟨w, k⟩, e⟩ := is
  refine (counts_iff G).mpr ⟨⟨.inl rfl, w, k, e, fair⟩, may.imp (fun ⟨m, e, no⟩ => ?_) fun ⟨a, st, m, le, pa⟩ => ⟨a, (above_stands G le).mpr (stands_cited st m), le, fun z => by rw [pa] at z; cases z⟩⟩
  exact (keeps_own (ok := Counts S g T) G fun q lt _ _ _ => (above_stays G q (fun e => by subst e; omega) (by omega)).symm).mp ⟨m, e, .inr fun j d ej en l => by cases ej; exact absurd l (no d en)⟩
where
  stands_cited {ok : Record → Prop} {w k a r} (st : Stands S g ok w k none a) (m : a.name ∈ r.under) : Stands S g ok w k (some r) a := by
    obtain ⟨ha, ab, al, _, b, tb, all⟩ := st
    refine ⟨ha, ab, al, fun c e => by cases e; exact .inl m, b, tb.imp id fun ⟨_, z⟩ => ⟨fun c e => by cases e; exact m, z⟩, fun d hd re => ?_⟩
    obtain ⟨_, e, _⟩ := all d hd re; cases e
end
end Placed
end Ecrdt.One
