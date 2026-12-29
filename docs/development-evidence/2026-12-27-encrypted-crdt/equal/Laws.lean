import Equals
/-! **What a device writes, where all managers are equal**, whatever an application chose: how many managers it takes, and whether somebody owns the document. Equal managers keep every law of `Deciding.Lawful` (`Equals.lean`). Here is what follows from a word
    about rights: all nine laws of `Deciding.Writes` (`equal_writes`). What an application is told about disputes goes on in `Open`. -/
namespace Ecrdt.One.Equals
open Ecrdt.Equal (Signed Roll Point Goes Next Ends Live Comes Most Works start Both Few Rest Full Own Row Level)
open Choice

/-! ## The same document with a few more words, whose makers had heard everything -/

section
variable {c : Choice} {h : List Fact} {p : Part}
theorem few_at (h : List Fact) (q : Part) : Few (At h q) := ⟨h.filterMap fun | .record r => some r | _ => none, fun n a => List.mem_filterMap.mpr ⟨.record n, a.1.1, rfl⟩⟩
/-- There is only so much that is here, so some number is greater than all these names. -/
theorem above (l : List Nat) : ∃ N, ∀ n ∈ l, n < N := by
  induction l with
  | nil => exact ⟨0, fun _ m => nomatch m⟩
  | cons a l ih => obtain ⟨N, h⟩ := ih; exact ⟨N + a + 1, fun n m => (List.mem_cons.mp m).elim (fun e => by omega) fun m => by have := h n m; omega⟩
theorem heeds_told {n m : Record} (k : n.heeds m) : m.name ∈ n.told := by unfold Record.told; exact List.mem_append_left _ (List.mem_append_left _ (k.elim (fun k => List.mem_append_left _ (List.mem_append_right _ k)) (List.mem_append_right _)))
theorem stays_told {n : Record} {m : Name} (k : m ∈ n.stays) : m ∈ n.told := by
  unfold Record.stays at k; unfold Record.told Record.honours Record.takesIn; split at k <;> rename_i b
  · rw [b]; simp [k]
  · rw [b]; simp [k]
  · cases k
theorem stays_none {n : Record} (d : n.managers = .nothing) : n.stays = [] := by
  unfold Record.managers at d; unfold Record.stays
  cases b : n.body with
  | does _ => rfl
  | says v =>
    rw [b] at d
    cases v with
    | give _ x _ l => cases x <;> first | rfl | (cases l <;> first | rfl | cases d)
    | stop _ x _ => cases x <;> first | rfl | cases d
    | _ => rfl
theorem ground_at (ti : Timely h) (R : Record → Prop) (q : Part) : Ecrdt.Equal.Grounded (signed c R) (At h q) := by
  obtain ⟨time, t⟩ := ti
  exact ⟨fun r => time r.name, fun n m a _ k => k.1.elim (fun e => absurd (.inl e.symm) k.2) fun k => t n a.1 _ (heeds_told k)⟩
/-- One thing more, that nobody had named. -/
theorem timely_more {s : Record} (ti : Timely h) (new : ∀ r, Here h r → r.name ≠ s.name ∧ s.name ∉ r.told) (self : s.name ∉ s.told) : Timely (.record s :: h) := by
  obtain ⟨time, t⟩ := ti
  obtain ⟨n, a⟩ := above (s.told.map time)
  refine ⟨fun m => if m = s.name then n else time m, fun r i m mm => ?_⟩
  rcases List.mem_cons.mp i.1 with e | e
  · cases e; have ne : m ≠ s.name := fun e => self (e ▸ mm)
    show (if m = s.name then n else time m) < if s.name = s.name then n else time s.name
    rw [ite_eq_right ne, ite_eq_left rfl]; exact a _ (List.mem_map.mpr ⟨m, mm, rfl⟩)
  · have ⟨x, y⟩ := new r ⟨e, i.2⟩; have ne : m ≠ s.name := fun e => y (e ▸ mm)
    show (if m = s.name then n else time m) < if r.name = s.name then n else time r.name
    rw [ite_eq_right ne, ite_eq_right x]; exact t r ⟨e, i.2⟩ m mm
theorem exists_end (c : Choice) (ti : Timely h) (p : Part) : ∃ t e, c.Last h p t ∧ c.End h p t e := by
  obtain ⟨e, t, g, stop, x⟩ := Ecrdt.Equal.exists_comes (w := signed c (At h p)) (few_at h (c.list p)) (ground_at ti _ _) (start (signed c (At h p)) (· ∈ c.first))
  exact ⟨t, e, ⟨g, stop⟩, x⟩

/-- These are new. Whoever signed them had heard every word that is said where the list is, and nobody had named them. Of what they let stand none is another of them. -/
structure New (c : Choice) (h : List Fact) (p : Part) (vs : List Record) : Prop where
  hears : ∀ v ∈ vs, ∀ t, At h (c.list p) t → t.isWord → t.name ∈ v.heard
  new : ∀ v ∈ vs, ∀ r, Here h r → r.name ≠ v.name ∧ v.name ∉ r.told
  apart : ∀ v ∈ vs, ∀ u ∈ vs, u.name ∉ v.stays
/-- Read as if they had heard of every act as well. That makes no difference to anything that is asked (`plus_resigned`). -/
def plus (c : Choice) (h : List Fact) (p : Part) (vs : List Record) : Signed Record where
  takes := c.takes
  owner := c.owner
  by_ := Record.who
  does := Record.managers
  knows n m := (n = m ∨ n.heeds m) ∨ m.managers = .nothing ∧ n ∈ vs ∧ At h (c.list p) m
  self _ := .inl (.inl rfl)
  spares n m := n = m ∨ Leaves (At h p) n m ∧ ((m = n ∨ m.heeds n) → n = m ∨ n.heeds m)
  spares_self _ := .inl rfl
  own r := r.run = none
  early := fun n m s k => s.elim (.inl ∘ .inl) fun s => k.elim (.inl ∘ s.2) fun k => by
    have none_ := stays_none k.1
    rcases s.1 with s | ⟨_, _, _, s, _⟩ <;> rw [none_] at s <;> cases s
section
variable {vs : List Record}
theorem plus_resigned (c : Choice) (h : List Fact) (p : Part) (vs : List Record) : Ecrdt.Equal.Resigned (signed c (At h p)) (plus c h p vs) := ⟨rfl, rfl, rfl, fun _ _ d => ⟨fun k => k.resolve_right fun k => d k.1, .inl⟩, rfl⟩
variable (N : New c h p vs)
include N
theorem New.after : ∀ v ∈ vs, ∀ n, At h (c.list p) n → (plus c h p vs).after v n := fun v mv n a => by
  have new := N.new v mv n a.1
  refine ⟨?_, ?_⟩
  · by_cases d : n.managers = .nothing
    · exact .inr ⟨d, mv, a⟩
    · exact .inl (.inr (.inl (N.hears v mv n a (does_word d))))
  · rintro ((e | k) | ⟨_, _, a'⟩)
    · exact new.1 (congrArg _ e)
    · exact new.2 (heeds_told k)
    · exact (N.new v mv v a'.1).1 rfl
omit N in
theorem New.ground (N : New c h p vs) (ti : Timely h) : Ecrdt.Equal.Grounded (plus c h p vs) (At h (c.list p)) := by
  obtain ⟨time, t⟩ := ti
  refine ⟨fun r => time r.name, fun n m a _ k => ?_⟩
  rcases k.1 with (e | k') | ⟨_, mn, _⟩
  · exact absurd (.inl (.inl e.symm)) k.2
  · exact t n a.1 _ (heeds_told k')
  · exact absurd rfl (N.new n mn n a.1).1
omit N in
/-- Before, it is the same. -/
theorem plus_last (c : Choice) (h : List Fact) (p : Part) (vs : List Record) (t : Point Record) :
    (Goes (plus c h p vs) (At h (c.list p)) (start (plus c h p vs) (· ∈ c.first)) t ∧ (∀ K, ¬ Next (plus c h p vs) (At h (c.list p)) t K) ↔ c.Last h p t) ∧
      (c.Last h p t → ∀ e, Ends (plus c h p vs) t.roll (Live (plus c h p vs) (At h (c.list p)) t) e ↔ c.End h p t e) :=
  have l := Ecrdt.Equal.re_last (plus_resigned c h p vs) (A := At h (c.list p)) (P := fun _ => True) (D := fun _ => True) (fun _ _ _ _ => trivial) (fun _ _ _ => .rfl) (fun _ _ _ _ => trivial) (s := start (signed c (At h p)) (· ∈ c.first)) trivial (fun _ _ => trivial) t
  ⟨l.1, fun x => l.2 x.1⟩
omit N in
theorem plus_comes {e : Roll Record} : Comes (plus c h p vs) (At h (c.list p)) (start (plus c h p vs) (· ∈ c.first)) e ↔ ∃ t, c.Last h p t ∧ c.End h p t e :=
  exists_congr fun t => ⟨fun ⟨g, stop, x⟩ => have l := (plus_last c h p vs t).1.mp ⟨g, stop⟩; ⟨l, ((plus_last c h p vs t).2 l e).mp x⟩,
    fun ⟨l, x⟩ => have y := (plus_last c h p vs t).1.mpr l; ⟨y.1, y.2, ((plus_last c h p vs t).2 l e).mpr x⟩⟩
/-- And after. `us` are those of them that are said where the list is, and `h'` is what is here then. -/
theorem New.last {h' : List Fact} {us : List Record} (sub : ∀ u ∈ us, u ∈ vs) (more : ∀ r, At h' p r ↔ At h p r ∨ r ∈ vs ∧ r.doc = home ∧ r.part = p) (list : At h' (c.list p) = Both (At h (c.list p)) (· ∈ us)) (t : Point Record) :
    (Goes (plus c h p vs) (Both (At h (c.list p)) (· ∈ us)) (start (plus c h p vs) (· ∈ c.first)) t ∧ (∀ K, ¬ Next (plus c h p vs) (Both (At h (c.list p)) (· ∈ us)) t K) ↔ c.Last h' p t) ∧
      (c.Last h' p t → ∀ e, Ends (plus c h p vs) t.roll (Live (plus c h p vs) (Both (At h (c.list p)) (· ∈ us)) t) e ↔ c.End h' p t e) := by
  have re : Ecrdt.Equal.Resigned (signed c (At h' p)) (plus c h p vs) := ⟨rfl, rfl, rfl, fun _ _ d => ⟨fun k => k.resolve_right fun k => d k.1, .inl⟩, rfl⟩
  have l := Ecrdt.Equal.re_last re (A := Both (At h (c.list p)) (· ∈ us)) (P := fun _ => True) (D := Both (At h (c.list p)) (· ∈ us)) (fun _ _ _ _ => trivial) (fun n l m => by
    refine or_congr .rfl (and_congr_left fun _ => or_congr .rfl (exists_congr fun d => exists_congr fun _ => and_congr_left fun z => ?_))
    rw [more d]
    refine ⟨.inl, fun x => x.resolve_right fun ⟨md, _⟩ => ?_⟩
    rcases l with a | mu
    · exact (N.new d md n a.1).2 (stays_told z.1)
    · exact N.apart n (sub n mu) d md z.1) (fun _ _ _ l => l.here) (s := Ecrdt.Equal.start (signed c (At h' p)) (· ∈ c.first)) trivial (fun _ => False.elim) t
  unfold Choice.Last Choice.End; rw [list]; exact ⟨l.1, fun x => l.2 x.1⟩
theorem New.comes {h' : List Fact} {us : List Record} (sub : ∀ u ∈ us, u ∈ vs) (more : ∀ r, At h' p r ↔ At h p r ∨ r ∈ vs ∧ r.doc = home ∧ r.part = p) (list : At h' (c.list p) = Both (At h (c.list p)) (· ∈ us)) {e : Roll Record} :
    Comes (plus c h p vs) (Both (At h (c.list p)) (· ∈ us)) (Ecrdt.Equal.start (plus c h p vs) (· ∈ c.first)) e ↔ ∃ t, c.Last h' p t ∧ c.End h' p t e :=
  exists_congr fun t => ⟨fun ⟨g, stop, x⟩ => have l := (N.last sub more list t).1.mp ⟨g, stop⟩; ⟨l, ((N.last sub more list t).2 l e).mp x⟩,
    fun ⟨l, x⟩ => have y := (N.last sub more list t).1.mpr l; ⟨y.1, y.2, ((N.last sub more list t).2 l e).mpr x⟩⟩
end

/-! ## Who is there for certain, and when nothing is open -/

theorem all_ends {P : Roll Record → Prop} (no : ¬ c.Maybe h p fun e => ¬ P e) {t : Point Record} {e : Roll Record} (l : c.Last h p t) (x : c.End h p t e) : P e := Classical.byContradiction fun n => no ⟨t, l, e, x, n⟩
/-- Whoever is there now, and whose place is not open, is on every list. -/
theorem certain (ti : Timely h) {v : Who} (n : nowHas c h v p .manage) (no : ¬ open_ c h v p .manage) {t : Point Record} {e : Roll Record} (l : c.Last h p t) (x : c.End h p t e) : e.has v := by
  have cd : c.Maybe h p (·.has v) := n.elim yes_maybe fun n => n.2.elim id fun z => let ⟨t, e, l, x⟩ := exists_end c ti p; absurd ⟨t, l, e, x, trivial⟩ z.1
  refine all_ends (fun m => no ⟨nofun, cd, fun s => s.2 m⟩) l x
theorem certain_now (ti : Timely h) {v : Who} (all : ∀ t e, c.Last h p t → c.End h p t e → e.has v) : nowHas c h v p .manage ∧ ¬ open_ c h v p .manage :=
  have ⟨t, e, l, x⟩ := exists_end c ti p
  ⟨.inl ⟨t, l, ⟨e, x, all t e l x⟩, .inl fun e x => all t e l x⟩, fun o => o.2.2 ⟨o.2.1, fun ⟨t, l, e, x, n⟩ => n (all t e l x)⟩⟩
/-- And whoever is not, and of whom nothing is open, is on none. -/
theorem off (ti : Timely h) {v : Who} (n : ¬ nowHas c h v p .manage) (no : ¬ open_ c h v p .manage) : ¬ c.Maybe h p (·.has v) := fun cd => by
  have ⟨t, e, l, x⟩ := exists_end c ti p
  have all : ∀ e, c.End h p t e → e.has v := fun e x => all_ends (P := (·.has v)) (fun m => no ⟨nofun, cd, fun s => s.2 m⟩) l x
  exact n (.inl ⟨t, l, ⟨e, x, all e x⟩, .inl all⟩)
theorem owner_one {t : Point Record} {e : Roll Record} (l : c.Last h p t) (x : c.End h p t e) : (∃ v, e.owner v ∧ ∀ u, e.owner u → u = v) ∨ ∀ v, ¬ e.owner v := by
  have s : Ecrdt.Equal.Single e := Ecrdt.Equal.ends_single (Ecrdt.Equal.goes_single (Ecrdt.Equal.start_single _) l.1) x
  exact (Classical.em (∃ v, e.owner v)).imp (fun ⟨v, o⟩ => ⟨v, o, fun u q => s u v q o⟩) fun n v o => n ⟨v, o⟩
/-- Not the owner, whichever it is. -/
theorem not_owner {v : Who} (no : ¬ (equal c).owner h p (some v)) {t : Point Record} {e : Roll Record} (l : c.Last h p t) (x : c.End h p t e) : ¬ e.owner v := fun o =>
  no ⟨t, l, e, x, fun u => ⟨fun q => ((owner_one l x).elim (fun ⟨_, _, one⟩ => by rw [one u q, one v o]) fun n => absurd o (n v)), fun q => by cases q; exact o⟩⟩
/-- **Where nothing is open about who manages, there is one way in which things stand**, and everything can be asked of that. -/
theorem undisputed_rest (ti : Timely h) (un : (equal c).Undisputed h p) : ∃ t, c.Last h p t ∧ (∀ n, ¬ Live (signed c (At h p)) (At h (c.list p)) t n) := by
  have ⟨t, e, l, x⟩ := exists_end c ti p
  refine ⟨t, l, fun n lv => ?_⟩
  have has_ : ∀ v e e', c.End h p t e → c.End h p t e' → e.has v → e'.has v := fun v e e' x x' hv => all_ends (P := (·.has v)) (fun m => un.1 v ⟨nofun, ⟨t, l, e, x, hv⟩, fun s => s.2 m⟩) l x'
  have own_ : ∀ v e e', c.End h p t e → c.End h p t e' → e.owner v → e'.owner v := fun v e e' x x' o => by
    have a : (equal c).owner h p (some v) := ⟨t, l, e, x, fun u => ⟨fun q => ((owner_one l x).elim (fun ⟨_, _, one⟩ => by rw [one u q, one v o]) fun n => absurd o (n v)), fun q => by cases q; exact o⟩⟩
    rcases owner_one l x' with ⟨w, ow, one⟩ | n
    · have b : (equal c).owner h p (some w) := ⟨t, l, e', x', fun u => ⟨fun q => by rw [one u q], fun q => by cases q; exact ow⟩⟩
      cases un.2 _ _ a b; exact ow
    · cases un.2 _ _ a (show (equal c).owner h p none from ⟨t, l, e', x', fun u => ⟨fun q => absurd q (n u), nofun⟩⟩)
  have f : Ecrdt.Equal.First (signed c (At h p)) (At h (c.list p)) t (Live (signed c (At h p)) (At h (c.list p)) t) :=
    ⟨⟨n, lv⟩, fun _ l => l, fun _ _ _ l nl => absurd l nl, ⟨e, x⟩, fun e e' x x' v => ⟨⟨has_ v e e' x x', has_ v e' e x' x⟩, ⟨own_ v e e' x x', own_ v e' e x' x⟩⟩⟩
  obtain ⟨K, k⟩ := Ecrdt.Equal.exists_next (few_at h _) f
  exact l.2 K k
/-- Then whatever is so may be so, and whatever may be so is so. -/
theorem rest_says {t : Point Record} (l : c.Last h p t) (none_ : ∀ n, ¬ Live (signed c (At h p)) (At h (c.list p)) t n) (P : Roll Record → Prop) : (c.Yes h p P ↔ P t.roll) ∧ (c.Maybe h p P ↔ P t.roll) := by
  have en : ∀ e, c.End h p t e ↔ e = t.roll := fun e => Ecrdt.Equal.ends_none none_
  constructor
  · refine ⟨fun ⟨u, k, ⟨e, x, y⟩, _⟩ => ?_, fun y => ⟨t, l, ⟨_, (en _).mpr rfl, y⟩, .inr y⟩⟩
    cases last_one l k; exact (en e).mp x ▸ y
  · refine ⟨fun ⟨u, k, e, x, y⟩ => ?_, fun y => ⟨t, l, _, (en _).mpr rfl, y⟩⟩
    cases last_one l k; exact (en e).mp x ▸ y
theorem rest_undisputed {t : Point Record} (l : c.Last h p t) (none_ : ∀ n, ¬ Live (signed c (At h p)) (At h (c.list p)) t n) : (equal c).Undisputed h p := by
  refine ⟨fun w o => o.2.2 ⟨o.2.1, fun m => ((rest_says l none_ _).2.mp m) ((rest_says l none_ _).2.mp o.2.1)⟩, fun o o' a b => ?_⟩
  have a := (rest_says l none_ _).2.mp a; have b := (rest_says l none_ _).2.mp b
  cases o with
  | some v => exact ((b v).mp ((a v).mpr rfl)).symm
  | none => cases o' with | none => rfl | some v => exact absurd ((a v).mp ((b v).mpr rfl)) nofun
/-- Whoever is on some list, or did something that counts, began the document, or somebody let them in. -/
theorem listed_source {t : Point Record} (l : c.Last h p t) {e : Roll Record} (en : c.End h p t e) :
    (∀ q, e.has q → q ∈ c.first ∨ ∃ s, At h (c.list p) s ∧ (people c).lets s q) ∧ ∀ m, e.kept m → m.who ∈ c.first ∨ ∃ s, At h (c.list p) s ∧ (people c).lets s m.who := by
  let G : Who → Prop := fun q => ¬ (q ∈ c.first ∨ ∃ s, At h (c.list p) s ∧ (people c).lets s q)
  have cl : ∀ s, At h (c.list p) s → ∀ q, (signed c (At h p)).lets s q → G q → G s.who := fun s a q i gp => absurd (.inr ⟨s, a, i⟩) gp
  have st : Clean G t.roll := clean_goes rfl cl (s := start (signed c (At h p)) (· ∈ c.first)) ⟨fun q hq gq => gq (.inl hq), fun _ m => m, fun m hm gq => gq (.inl hm)⟩ l.1
  have x := clean_ends rfl cl (fun n lv => lv.here) st en
  exact ⟨fun q hq => Classical.byContradiction (x.1 q hq), fun m hm => Classical.byContradiction (x.2.2 m hm)⟩
/-- As long as nobody has said anything about managers, everything is as it was in the beginning. -/
theorem from_start (no : ∀ n, At h (c.list p) n → n.managers = .nothing) (P : Roll Record → Prop) :
    (c.Yes h p P ↔ P (start (signed c (At h p)) (· ∈ c.first)).roll) ∧ (c.Maybe h p P ↔ P (start (signed c (At h p)) (· ∈ c.first)).roll) := by
  have dead : ∀ t n, ¬ Live (signed c (At h p)) (At h (c.list p)) t n := fun t n l => l.change (no n l.here)
  have last : ∀ t, c.Last h p t ↔ t = start (signed c (At h p)) (· ∈ c.first) := fun t =>
    ⟨fun l => l.1.first.resolve_right fun ⟨_, k, _⟩ => Ecrdt.Equal.no_next (dead _) _ k, fun e => e ▸ ⟨.here, Ecrdt.Equal.no_next (dead _)⟩⟩
  have ends : ∀ t e, c.End h p t e ↔ e = t.roll := fun t e => Ecrdt.Equal.ends_none (dead t)
  constructor
  · unfold Choice.Yes; simp only [last, ends, exists_eq_left, forall_eq]; exact ⟨And.left, fun p => ⟨p, .inl p⟩⟩
  · unfold Choice.Maybe; simp only [last, ends, exists_eq_left]
/-- **The managers of a part are those of its list**, whatever became of whose acts there. -/
theorem list_same {q : Part} (a : c.list p = c.list q) (P : (Who → Prop) → (Who → Prop) → Prop) : c.Maybe h p (fun e => P e.has e.owner) → c.Maybe h q fun e => P e.has e.owner := by
  rintro ⟨t, l, e, x, y⟩
  unfold Choice.Last at l; rw [a] at l
  obtain ⟨t', l', _, en⟩ := Ecrdt.Equal.level_last (resigned c (At h p) (At h q)) (s' := start (signed c (At h q)) (· ∈ c.first)) l rfl ⟨rfl, rfl, rfl, rfl, rfl⟩
  unfold Choice.End at x; rw [a] at x
  obtain ⟨e', x', lv⟩ := en e x
  exact ⟨t', l', e', x', by show P e'.has e'.owner; rw [← lv.has, ← lv.owner]; exact y⟩
/-- Whoever is there for certain is so for every part of that list. -/
theorem sure_same {q : Part} (ti : Timely h) (a : c.list p = c.list q) {v : Who} (y : nowHas c h v p .manage ∧ ¬ open_ c h v p .manage) : nowHas c h v q .manage ∧ ¬ open_ c h v q .manage :=
  certain_now ti fun t e l x => Classical.byContradiction fun n =>
    have ⟨_, l', _, x', n'⟩ := list_same (h := h) a.symm (fun z _ => ¬ z v) ⟨t, l, e, x, n⟩
    n' (certain ti y.1 y.2 l' x')
theorem undisputed_same {q : Part} (a : c.list p = c.list q) (un : (equal c).Undisputed h p) : (equal c).Undisputed h q := by
  have i : ∀ P : (Who → Prop) → (Who → Prop) → Prop, (c.Maybe h q (fun e => P e.has e.owner) → c.Maybe h p fun e => P e.has e.owner) ∧ (c.Maybe h p (fun e => P e.has e.owner) → c.Maybe h q fun e => P e.has e.owner) :=
    fun P => ⟨list_same a.symm P, list_same a P⟩
  refine ⟨fun w o => un.1 w ⟨nofun, (i fun x _ => x w).1 o.2.1, fun s => o.2.2 ⟨o.2.1, fun m => s.2 ((i fun x _ => ¬ x w).1 m)⟩⟩, fun o o' x y => un.2 o o' ((i fun _ x => ∀ v, x v ↔ o = some v).1 x) ((i fun _ x => ∀ v, x v ↔ o' = some v).1 y)⟩

/-! ## Whoever may do something can also show that they may, and whoever may say something can say it so that it counts -/

theorem new_one {s : Record} {x : Right} (pr : (equal c).Proper h s x) (a : Near s.part (c.list p)) : New c h p [s] where
  hears v m t ht wo := by cases List.mem_singleton.mp m; exact pr.hears t ht.1 wo (ht.2 ▸ a)
  new v m r hr := by cases List.mem_singleton.mp m; exact pr.new r ⟨.inl hr.1, hr.2⟩
  apart v m u mu := by cases List.mem_singleton.mp m; cases List.mem_singleton.mp mu; exact fun k => pr.itself (stays_told k)
/-- Whatever somebody does who had heard everything counts exactly where they are on the list. -/
theorem kept_own {r : Record} (N : New c h p [r]) {t : Point Record} (l : c.Last h p t) : (t.roll.kept r ↔ t.roll.has r.who) ∧ ∀ e, c.End h p t e → (e.kept r ↔ e.has r.who) :=
  have aft := N.after r (.head _)
  have y := (plus_last c h p [r] t).1.mpr l
  have base := Ecrdt.Equal.goes_own aft (show Own (plus c h p [r]) (start (plus c h p [r]) (· ∈ c.first)).roll r from Iff.rfl) y.1
  ⟨base, fun e x => Ecrdt.Equal.ends_own (fun n lv => aft n lv.here) base (((plus_last c h p [r] t).2 l e).mpr x)⟩
theorem yes_mono {P Q : Roll Record → Prop} (up : ∀ t, c.Last h p t → (P t.roll → Q t.roll) ∧ ∀ e, c.End h p t e → P e → Q e) (y : c.Yes h p P) : c.Yes h p Q :=
  let ⟨t, l, ⟨e, en, k⟩, more⟩ := y; ⟨t, l, ⟨e, en, (up t l).2 e en k⟩, more.imp (fun a e en => (up t l).2 e en (a e en)) (up t l).1⟩
/-- Managers and everybody else. It counts if it is made by somebody who has that right now, names what gave it to them, and all the words that they had heard. For who manages it takes somebody whose place is not open. Then what they say
    is not refused either, it waits (`equal_waits`). -/
theorem equal_cited (c : Choice) : (equal c).Cited := fun {h r x} ti n no pr _ => by
  have N := new_one pr (list_near c r.part)
  have cited : ∀ {e : Roll Record} {y g t}, Gives (At h r.part) e r.who y g t → g.name ∈ (equal c).cites h r.who r.part y := by
    rintro e y g t ⟨a, _, l, d⟩
    exact List.mem_filterMap.mpr ⟨.record g, a.1.1, by dsimp only; rw [d]; simp [a.2, a.1.2]⟩
  have given : ∀ {y} {e : Roll Record}, y = x → (e.kept r ↔ e.has r.who) → (e.has r.who ∨ ∃ g t, Gives (At h r.part) e r.who y g t ∧ ∀ d l, Stops (At h r.part) e r.who y d l → g = d ∨ g.heeds d) →
      e.kept r ∨ ∃ g t, Gives (At h r.part) e r.who y g t ∧ (g.name ∈ r.under ∨ r.name ∈ t) ∧ ∀ d l, Stops (At h r.part) e r.who y d l → (g = d ∨ g.heeds d) ∨ r.name ∈ l := by
    rintro y e rfl o (h | ⟨g, t, gi, all⟩)
    · exact .inl (o.mpr h)
    · exact .inr ⟨g, t, gi, .inl (pr.cites _ (cited gi)), fun d l s => .inl (all d l s)⟩
  cases x
  case settle => exact n
  case manage =>
    have ⟨t, e, l, y⟩ := exists_end c ti r.part
    have all := fun {e} (y : c.End h r.part t e) => ((kept_own N l).2 e y).mpr (certain ti n (no rfl) l y)
    exact ⟨t, l, ⟨e, y, all y⟩, .inl fun e y => all y⟩
  all_goals exact yes_mono (fun t l => ⟨given rfl (kept_own N l).1, fun e en => given rfl ((kept_own N l).2 e en)⟩) n
/-- **And what somebody signs about managers whose own place is open is not refused.** It waits. -/
theorem equal_waits {h : List Fact} {r : Record} (may_be : c.Maybe h r.part (·.has r.who)) (pr : (equal c).Proper h r .manage) : ¬ (equal c).out h r .manage := by
  obtain ⟨t, l, e, en, k⟩ := may_be
  exact fun out => out.1 ⟨t, l, e, en, ((kept_own (new_one pr (list_near c r.part)) l).2 e en).mpr k⟩
/-- The same record, said from another place, or with other names in the list of managers. -/
theorem from_same (s : Record) (q : List Nat) : (s.from_ q).told = s.told ∧ (s.from_ q).name = s.name ∧ (s.from_ q).who = s.who ∧ (s.from_ q).part = s.part ∧ (s.from_ q).doc = s.doc ∧ (s.from_ q).heard = s.heard := by
  refine ⟨?_, rfl, rfl, rfl, rfl, rfl⟩
  unfold Record.told Record.honours Record.takesIn Record.speaksOf Record.from_
  cases b : s.body with
  | does _ => rfl
  | says v => cases v <;> rfl
theorem from_proper {s : Record} {x : Right} (pr : (equal c).Proper h s x) (q : List Nat) : (equal c).Proper h (s.from_ q) x :=
  ⟨pr.here, trivial, pr.cites, pr.hears, by rw [(from_same s q).1]; exact pr.itself, pr.new⟩
theorem from_these (s : Record) (l : List Who) : (s.from_ []).managers ≠ .these l := by
  unfold Record.managers Record.from_
  cases b : s.body with
  | does _ => nofun
  | says v => cases v with
    | give _ x _ _ => cases x <;> nofun
    | stop _ x _ => cases x <;> nofun
    | _ => nofun
/-- One more word by somebody who had heard everything splits nothing. -/
theorem no_split {s : Record} (N : New c h p [s]) : ¬ Ecrdt.Equal.Splits (people c) (At h (c.list p)) s := fun ⟨_, b, _, hb, _, db, _, _, _, k⟩ => k.1 (.inr (.inl (N.hears s (.head _) b hb (does_word db))))
theorem at_both {s : Record} (d : s.doc = home) (e : s.part = p) : At (.record s :: h) p = Both (At h p) (· ∈ [s]) := by rw [at_more d e]; exact funext fun n => propext (Or.comm.trans (or_congr .rfl List.mem_singleton.symm))
theorem at_one {s : Record} (r : Record) : At (.record s :: h) p r ↔ At h p r ∨ r ∈ [s] ∧ r.doc = home ∧ r.part = p :=
  ⟨fun a => (List.mem_cons.mp a.1.1).elim (fun e => .inr ⟨by cases e; exact .head _, a.1.2, a.2⟩) fun m => .inl ⟨⟨m, a.1.2⟩, a.2⟩, fun a => a.elim (fun a => ⟨⟨.tail _ a.1.1, a.1.2⟩, a.2⟩) fun ⟨m, d, e⟩ => ⟨⟨by cases List.mem_singleton.mp m; exact .head _, d⟩, e⟩⟩
/-- Whatever somebody says who is there for certain counts, also if they put themselves out by it. -/
theorem own_counts {s : Record} (ti : Timely h) (N : New c h p [s]) (d : s.doc = home) (one : ∀ l, s.managers ≠ .these l) (sure : ∀ t e, c.Last h p t → c.End h p t e → e.has s.who) :
    c.Yes (.record s :: h) p (·.kept s) := by
  have few := few_at h (c.list p)
  let w := plus c h p [s]
  have go : ∀ us : List Record, (∀ u ∈ us, u ∈ [s]) → Row w (At h (c.list p)) us → At (.record s :: h) (c.list p) = Both (At h (c.list p)) (· ∈ us) → (∀ e, Comes w (Both (At h (c.list p)) (· ∈ us)) (start w (· ∈ c.first)) e → e.kept s) → c.Yes (.record s :: h) p (·.kept s) := fun us sub row list all => by
    obtain ⟨e, x⟩ := Ecrdt.Equal.exists_comes (w := w) (Ecrdt.Equal.few_both few (Ecrdt.Equal.few_list us)) (Ecrdt.Equal.ground_row few (N.ground ti) row) (start w (· ∈ c.first))
    have k := fun {e} x => all e ((N.comes sub at_one list).mpr x)
    obtain ⟨t, l, y⟩ := (N.comes sub at_one list).mp x
    exact ⟨t, l, ⟨e, y, k ⟨t, l, y⟩⟩, .inl fun e y => k ⟨t, l, y⟩⟩
  have on : ∀ e, Comes w (At h (c.list p)) (start w (· ∈ c.first)) e → e.has s.who := fun e x => have ⟨t, l, y⟩ := plus_comes.mp x; sure t e l y
  by_cases e : s.part = c.list p
  · have row : Row w (At h (c.list p)) [s] := ⟨N.after, by simp⟩
    exact go [s] (fun _ => id) row (at_both d e) (Ecrdt.Equal.own_word few row rfl one on)
  · refine go [] (fun _ m => nomatch m) ⟨fun _ m => (nomatch m), .nil⟩ (by rw [at_less fun k => e k.2]; exact funext fun n => propext ⟨.inl, fun k => k.resolve_right nofun⟩) fun e x => ?_
    rw [show Both (At h (c.list p)) (· ∈ ([] : List Record)) = At h (c.list p) from funext fun n => propext ⟨fun k => k.resolve_right nofun, .inl⟩] at x
    have ⟨t, l, y⟩ := plus_comes.mp x
    exact ((kept_own N l).2 e y).mpr (sure t e l y)
/-- A word that is not about managers, by somebody who had heard everything, changes nothing of what can come out. -/
theorem other_same {s : Record} (d : s.managers = .nothing) (N : ∀ p, s.part = c.list p → New c h p [s]) (p : Part) : c.SameEnd h (.record s :: h) p := dumb_mute (fun _ => no_stop d) fun e => ⟨d, no_split (N p e)⟩
theorem equal_said (c : Choice) : (equal c).Said := fun {h s v x} ti b t nx plain n no pr => by
  have pr' := from_proper pr []
  have sb := from_same s []
  refine ⟨[], ⟨.head _, pr.here⟩, ?_⟩
  -- it still says that
  obtain ⟨v', b', t', gs⟩ : ∃ v', (s.from_ []).body = .says v' ∧ v'.takes = some x ∧ (x ≠ .manage → ∀ w y, Far (s.from_ []) w y) := by
    unfold Record.from_; rw [b]
    cases v <;> first | exact ⟨_, rfl, t, fun ne => absurd (Option.some.inj t).symm ne⟩ | exact ⟨_, rfl, t, fun _ _ _ => ⟨nofun, nofun⟩⟩
  refine ⟨v', b', fun z e => ?_⟩
  cases t'.symm.trans e
  have N : New c h s.part [s.from_ []] := new_one pr' (list_near c s.part)
  cases x
  case settle => exact absurd rfl nx
  case manage => exact own_counts ti N pr.here (from_these s) fun t e l y => certain ti n (no rfl) l y
  all_goals
    have far := gs nofun
    have dn : (s.from_ []).managers = .nothing := by
      unfold Record.managers; split <;> rename_i b2
      · exact absurd b2 ((far _ _).1 _ _)
      · exact absurd b2 ((far _ _).2 _)
      · rw [b'] at b2; cases b2; cases t'
      · rfl
    exact (may_mute (other_same dn (fun q e => new_one pr' (by rw [← e]; exact .inl rfl)) _) fun t _ => ⟨.inl (far _ _), fun _ _ => .inl (far _ _)⟩).1.mpr (equal_cited c (r := s.from_ []) ti n nofun pr' (from_bare [] (takes_bare (by assumption) (by assumption))))

/-! ## There is somebody who can put anybody else out, and let anybody in -/

/-- They sign the same, one after the other. The names are drawn, so nobody can have named them. -/
def signers (N : Nat) (q : Part) (on : Who → Device) (b : Body) : Nat → List Who → List Record
  | _, [] => []
  | i, d :: D => { name := N + i, device := on d, who := d, part := q, heard := List.range (N + i), body := b } :: signers N q on b (i + 1) D
theorem signers_are {N : Nat} {q : Part} {on : Who → Device} {b : Body} : ∀ {D : List Who} {i : Nat} {r : Record}, r ∈ signers N q on b i D →
    ∃ j d, i ≤ j ∧ d ∈ D ∧ r = { name := N + j, device := on d, who := d, part := q, heard := List.range (N + j), body := b }
  | [], _, _, m => nomatch m
  | d :: D, i, r, m => (List.mem_cons.mp m).elim (fun e => ⟨i, d, Nat.le_refl _, .head _, e⟩) fun m => have ⟨j, d, l, md, e⟩ := signers_are m; ⟨j, d, by omega, .tail _ md, e⟩
theorem signers_all {N : Nat} {q : Part} {on : Who → Device} {b : Body} : ∀ {D : List Who} {i : Nat} {d : Who}, d ∈ D → ∃ r ∈ signers N q on b i D, r.who = d
  | _ :: _, i, _, m => (List.mem_cons.mp m).elim (fun e => ⟨_, .head _, e.symm⟩) fun m => have ⟨r, mr, e⟩ := signers_all (i := i + 1) m; ⟨r, .tail _ mr, e⟩
theorem signers_row {N : Nat} {q : Part} {on : Who → Device} {b : Body} : ∀ {D : List Who} {i : Nat}, (signers N q on b i D).Pairwise fun a b => a.name < b.name ∧ a.name ∈ b.heard
  | [], _ => .nil
  | d :: D, i => List.pairwise_cons.mpr ⟨fun r m => by have ⟨j, d, l, _, e⟩ := signers_are m; subst e; exact ⟨by show N + i < N + j; omega, List.mem_range.mpr (show N + i < N + j by omega)⟩, signers_row⟩
/-- Everybody of `D` says the same as this, having heard it and each other. -/
theorem together {s : Record} (pr : (equal c).Proper h s .manage) (at_ : s.part = c.list p) (ch : s.managers ≠ .nothing) (E : List Name) (D : List Who) (on : Who → Device) :
    ∃ vs : List Record, Agreeing E D on s (vs.map .record) ∧ New c h p (s :: vs) ∧ Row (plus c h p (s :: vs)) (At h (c.list p)) (s :: vs) ∧ (∀ d ∈ D, ∃ v ∈ vs, v.who = d) ∧ ∀ v ∈ vs, v.who ∈ D ∧ v.body = s.body ∧ v.doc = home ∧ v.part = c.list p := by
  obtain ⟨N, lt'⟩ := above (E ++ ((h.flatMap fun | .record r => r.name :: r.told | _ => []) ++ s.name :: s.told))
  have lt : ∀ n ∈ (h.flatMap fun | .record r => r.name :: r.told | _ => []) ++ s.name :: s.told, n < N := fun n m => lt' n (List.mem_append_right _ m)
  have old : ∀ r, Here h r → r.name < N ∧ ∀ n ∈ r.told, n < N := fun r a =>
    have m : ∀ n ∈ r.name :: r.told, n < N := fun n m => lt n (List.mem_append_left _ (List.mem_flatMap.mpr ⟨.record r, a.1, m⟩)); ⟨m _ (.head _), fun n mn => m n (.tail _ mn)⟩
  have mine : s.name < N ∧ ∀ n ∈ s.told, n < N := ⟨lt _ (List.mem_append_right _ (.head _)), fun n m => lt n (List.mem_append_right _ (.tail _ m))⟩
  let vs := signers N (c.list p) on s.body 0 D
  have are : ∀ v ∈ vs, N ≤ v.name ∧ v.heard = List.range v.name ∧ v.who ∈ D ∧ v.device = on v.who ∧ v.body = s.body ∧ v.doc = home ∧ v.part = c.list p := fun v m => by
    have ⟨j, d, _, md, e⟩ := signers_are m; subst e; exact ⟨Nat.le_add_right _ _, rfl, md, rfl, rfl, rfl, rfl⟩
  have stays : ∀ v : Record, v.body = s.body → v.stays = s.stays ∧ v.managers = s.managers := fun v e => by unfold Record.stays Record.managers; rw [e]; exact ⟨rfl, rfl⟩
  have new : New c h p (s :: vs) := by
    refine ⟨fun v m t a wo => ?_, fun v m r a => ?_, fun v m u mu k => ?_⟩
    · rcases List.mem_cons.mp m with rfl | m
      · exact pr.hears t a.1 wo (.inl (a.2.trans at_.symm))
      · have ⟨a1, a2, _⟩ := are v m; rw [a2]; exact List.mem_range.mpr (Nat.lt_of_lt_of_le (old t a.1).1 a1)
    · rcases List.mem_cons.mp m with rfl | m
      · exact pr.new r ⟨.inl a.1, a.2⟩
      · have a1 := (are v m).1; have ⟨b1, b2⟩ := old r a
        exact ⟨Nat.ne_of_lt (Nat.lt_of_lt_of_le b1 a1), fun k => Nat.lt_irrefl _ (Nat.lt_of_lt_of_le (b2 _ k) a1)⟩
    · have k : u.name ∈ s.stays := by rcases List.mem_cons.mp m with rfl | m; exact k; exact (stays v (are v m).2.2.2.2.1).1 ▸ k
      rcases List.mem_cons.mp mu with rfl | mu
      · exact pr.itself (stays_told k)
      · exact Nat.lt_irrefl _ (Nat.lt_of_lt_of_le (mine.2 _ (stays_told k)) (are u mu).1)
  refine ⟨vs, fun f m => ?_, new, ⟨new.after, ?_⟩, fun d m => signers_all m, fun v m => have ⟨_, _, a, _, b, d, e⟩ := are v m; ⟨a, b, d, e⟩⟩
  · obtain ⟨v, mv, rfl⟩ := List.mem_map.mp m
    have ⟨a1, a2, a3, a4, a5, _⟩ := are v mv
    exact ⟨v, rfl, a3, a4, .inr ⟨a5, by rw [a2]; exact List.mem_range.mpr (Nat.lt_of_lt_of_le mine.1 a1)⟩, fun n i => have l := Nat.lt_of_lt_of_le (lt' n (List.mem_append_left _ i)) a1; ⟨Nat.ne_of_lt l, by rw [a2]; exact List.mem_range.mpr l⟩⟩
  · have aft : ∀ {a b : Record}, a ∈ s :: vs → b ∈ vs → a.name < b.name → a.name ∈ b.heard → (∀ n ∈ a.told, n < b.name) → (plus c h p (s :: vs)).after b a := fun {a b} _ mb l k below =>
      ⟨.inl (.inr (.inl k)), fun k => k.elim (fun k => k.elim (fun e => absurd (congrArg Record.name e) (Nat.ne_of_lt l)) fun k => Nat.lt_irrefl _ (below _ (heeds_told k))) fun k => ch ((stays b (are b mb).2.2.2.2.1).2.symm.trans k.1)⟩
    refine List.pairwise_cons.mpr ⟨fun b mb => ?_, signers_row.imp_of_mem fun {a b} ma mb l => ?_⟩
    · have ⟨a1, a2, _⟩ := are b mb
      exact aft (.head _) mb (Nat.lt_of_lt_of_le mine.1 a1) (by rw [a2]; exact List.mem_range.mpr (Nat.lt_of_lt_of_le mine.1 a1)) fun n m => Nat.lt_of_lt_of_le (mine.2 n m) a1
    · have ⟨a1, a2, _, _, a5, _⟩ := are a ma
      refine aft (.tail _ ma) mb l.1 l.2 fun n m => ?_
      have e : a.under = [] := have ⟨_, _, _, _, e⟩ := signers_are ma; by rw [e]
      unfold Record.told at m; rw [e, a2] at m
      have m : n ∈ List.range a.name ∨ n ∈ s.honours ++ s.takesIn ++ s.speaksOf := by
        rw [show s.honours = a.honours by unfold Record.honours; rw [a5], show s.takesIn = a.takesIn by unfold Record.takesIn; rw [a5], show s.speaksOf = a.speaksOf by unfold Record.speaksOf; rw [a5]]
        simpa [or_assoc] using m
      rcases m with m | m
      · exact Nat.lt_trans (List.mem_range.mp m) l.1
      · have : n ∈ s.told := by unfold Record.told; simp only [List.mem_append] at m ⊢; exact m.imp (·.imp .inr id) id
        exact Nat.lt_of_lt_of_le (mine.2 n this) (are b mb).1
/-- After several words that are all said where the list is. -/
theorem at_all {vs : List Record} (e : ∀ v ∈ vs, v.doc = home ∧ v.part = c.list p) : (∀ r, At (vs.map .record ++ h) p r ↔ At h p r ∨ r ∈ vs ∧ r.doc = home ∧ r.part = p) ∧ At (vs.map .record ++ h) (c.list p) = Both (At h (c.list p)) (· ∈ vs) := by
  have mem : ∀ r, Fact.record r ∈ vs.map .record ++ h ↔ Fact.record r ∈ h ∨ r ∈ vs := fun r => by
    rw [List.mem_append, or_comm]; refine or_congr .rfl ⟨fun m => ?_, fun m => List.mem_map.mpr ⟨r, m, rfl⟩⟩
    obtain ⟨_, m, e⟩ := List.mem_map.mp m; cases e; exact m
  refine ⟨fun r => ⟨fun ⟨⟨m, d⟩, a⟩ => ((mem r).mp m).imp (fun m => ⟨⟨m, d⟩, a⟩) fun m => ⟨m, d, a⟩, fun x => x.elim (fun ⟨⟨m, d⟩, a⟩ => ⟨⟨(mem r).mpr (.inl m), d⟩, a⟩) fun ⟨m, d, a⟩ => ⟨⟨(mem r).mpr (.inr m), d⟩, a⟩⟩, funext fun r => propext ?_⟩
  exact ⟨fun ⟨⟨m, d⟩, a⟩ => ((mem r).mp m).imp (fun m => ⟨⟨m, d⟩, a⟩) id, fun x => x.elim (fun ⟨⟨m, d⟩, a⟩ => ⟨⟨(mem r).mpr (.inl m), d⟩, a⟩) fun m => ⟨⟨(mem r).mpr (.inr m), (e r m).1⟩, (e r m).2⟩⟩
theorem somebody_at (c : Choice) (h : List Fact) (p : Part) : ∃ w, nowHas c h w p .manage := by
  by_cases v : ∃ v, c.Yes h p (·.has v)
  · obtain ⟨w, y⟩ := v; exact ⟨w, .inl y⟩
  · by_cases e : c.Maybe h p fun _ => True
    · obtain ⟨t, l, e, x, _⟩ := e
      have first : ∃ p', (start (signed c (At h p)) (· ∈ c.first)).roll.has p' := by
        cases f : c.first with | nil => exact absurd f c.some | cons a l => exact ⟨a, by simp [start, Ecrdt.Equal.opening]⟩
      obtain ⟨w, hw⟩ := Ecrdt.Equal.ends_somebody (Ecrdt.Equal.goes_somebody first l.1) x
      exact ⟨w, .inr ⟨v, .inl ⟨t, l, e, x, hw⟩⟩⟩
    · cases f : c.first with | nil => exact absurd f c.some | cons a l => exact ⟨a, .inr ⟨v, .inr ⟨e, by rw [f]; exact .head _⟩⟩⟩
section
variable {me w : Who} {D : List Who} (ti : Timely h) (sure : ∀ d ∈ me :: D, nowHas c h d p .manage ∧ ¬ open_ c h d p .manage) (nd : (me :: D).Nodup) (en : (equal c).Enough h p me D) (nw : w ∉ me :: D)
  {s : Record} (by_ : s.who = me) (home_ : s.doc = home) (at_ : s.part = c.list p) {vs : List Record} (N : New c h p (s :: vs)) (row : Row (plus c h p (s :: vs)) (At h (c.list p)) (s :: vs))
  (each : ∀ d ∈ D, ∃ v ∈ vs, v.who = d) (are : ∀ v ∈ vs, v.who ∈ D ∧ v.body = s.body ∧ v.doc = home ∧ v.part = c.list p)
include ti sure nd en nw by_ home_ at_ N row each are
/-- **As many as it takes, or all who are there, say of somebody that they are in, or out.** Each of them is there for certain. Then it is so, however much is open besides. And of what somebody did whom they put out nothing counts that none of them lets stand. -/
theorem managers_agree : let k := vs.map Fact.record ++ .record s :: h
    (∃ t e, c.Last k p t ∧ c.End k p t e) ∧ ∀ t e, c.Last k p t → c.End k p t e → (s.managers = .in_ w → e.has w) ∧
      (s.managers = .out w → ¬ (equal c).owner h p (some w) → ¬ e.has w ∧ e.kept s ∧ ∀ r, r.who = w → (∀ v ∈ s :: vs, ¬ (plus c h p (s :: vs)).spares v r) → ¬ e.kept r) := by
  intro k
  let W := plus c h p (s :: vs)
  have all : ∀ v ∈ s :: vs, v.who ∈ me :: D ∧ v.managers = s.managers ∧ v.doc = home ∧ v.part = c.list p := fun v m => (List.mem_cons.mp m).elim (fun e => by subst e; exact ⟨by rw [by_]; exact .head _, rfl, home_, at_⟩) fun m =>
    have ⟨a, b, d, e⟩ := are v m; ⟨.tail _ a, by unfold Record.managers; rw [b], d, e⟩
  have every : ∀ d ∈ me :: D, ∃ v ∈ s :: vs, v.who = d := fun d m => (List.mem_cons.mp m).elim (fun e => ⟨s, .head _, by_.trans e.symm⟩) fun m => have ⟨v, mv, e⟩ := each d m; ⟨v, .tail _ mv, e⟩
  have few := few_at h (c.list p)
  have ⟨more, list⟩ := at_all (h := h) (p := p) (c := c) (vs := s :: vs) fun v m => (all v m).2.2
  have perm : ∀ r, At k p r ↔ At ((s :: vs).map .record ++ h) p r := fun r => and_congr_left fun _ => and_congr_left fun _ => by simp only [k, List.map_cons, List.mem_append, List.mem_cons]; exact ⟨fun x => x.elim (fun m => .inl (.inr m)) (Or.imp .inl id), fun x => x.elim (Or.elim · (fun e => .inr (.inl e)) .inl) fun m => .inr (.inr m)⟩
  have perm' : ∀ q, At k q = At ((s :: vs).map .record ++ h) q := fun q => funext fun r => propext (and_congr_left fun _ => and_congr_left fun _ => by simp only [k, List.map_cons, List.mem_append, List.mem_cons]; exact ⟨fun x => x.elim (fun m => .inl (.inr m)) (Or.imp .inl id), fun x => x.elim (Or.elim · (fun e => .inr (.inl e)) .inl) fun m => .inr (.inr m)⟩)
  have comes := fun e => N.comes (fun _ => id) (fun r => (perm r).trans (more r)) ((perm' _).trans list) (e := e)
  have on : ∀ e, Comes W (At h (c.list p)) (start W (· ∈ c.first)) e → ∀ d ∈ me :: D, e.has d := fun e x d m => have ⟨t, l, y⟩ := plus_comes.mp x; certain ti (sure d m).1 (sure d m).2 l y
  have enough : W.takes ≤ (me :: D).length ∨ (∀ e, Comes W (At h (c.list p)) (start W (· ∈ c.first)) e → ∀ d ∈ me :: D, e.owner d) ∨ ∀ e, Comes W (At h (c.list p)) (start W (· ∈ c.first)) e → ∀ q, e.has q → q ∈ me :: D :=
    en.imp (fun e => e) fun a => .inr fun e x q hq => a q (Classical.byContradiction fun no => have ⟨t, l, y⟩ := plus_comes.mp x; off ti (fun n => no (.inl n)) (fun o => no (.inr o)) ⟨t, l, e, y, hq⟩)
  refine ⟨have ⟨e, x⟩ := Ecrdt.Equal.exists_comes (w := W) (Ecrdt.Equal.few_both few (Ecrdt.Equal.few_list _)) (Ecrdt.Equal.ground_row few (N.ground ti) row) (start W (· ∈ c.first)); have ⟨t, l, y⟩ := (comes e).mp x; ⟨t, e, l, y⟩, fun t e l y => ?_⟩
  have x := (comes e).mpr ⟨t, l, y⟩
  constructor
  · intro d
    have ⟨_, _, res⟩ := Ecrdt.Equal.agree (w := W) (first := (· ∈ c.first)) (D := me :: D) (In := (· = w)) (Out := fun _ => False) few row nd (by simp)
      (enough.imp id (Or.imp id fun a => ⟨a, fun p q hp hq => hp.trans (hq.elim (·.symm) False.elim)⟩)) on (fun v m => (all v m).1) (fun v m => .inl ⟨w, rfl, (all v m).2.1.trans d⟩)
      (fun q e d' m => have ⟨v, mv, b⟩ := every d' m; ⟨v, mv, b, by rw [e]; exact (all v mv).2.1.trans d⟩) (fun _ => False.elim) (fun _ _ => id) (fun _ _ => id) (fun _ _ _ _ => id) e x
    exact (res w).1.mpr (.inl rfl)
  · intro d no
    have ⟨_, _, res⟩ := Ecrdt.Equal.agree (w := W) (first := (· ∈ c.first)) (D := me :: D) (In := fun _ => False) (Out := (· = w)) few row nd (by simp)
      (enough.imp id (Or.imp id fun a => ⟨a, fun _ _ => False.elim⟩)) on (fun v m => (all v m).1) (fun v m => .inr ⟨w, rfl, (all v m).2.1.trans d⟩)
      (fun _ => False.elim) (fun q e d' m => have ⟨v, mv, b⟩ := every d' m; ⟨v, mv, b, by rw [e]; exact (all v mv).2.1.trans d⟩) (fun _ => False.elim) (fun d m e => nw (e ▸ m))
      (fun e x q o k => have ⟨t, l, y⟩ := plus_comes.mp x; not_owner no l y (k ▸ o)) e x
    have out : ¬ e.has w := fun hw => ((res w).1.mp hw).elim id fun h => h.2 rfl
    have ⟨k1, k2⟩ := Ecrdt.Equal.thrown (w := W) (first := (· ∈ c.first)) few row (q := w) (D := me :: D) nd (by simp) (fun v m => (all v m).2.1.trans d) (fun v m e => nw (e ▸ (all v m).1)) (fun e x v m => on e x _ (all v m).1) (fun v m => (all v m).1) every enough
      (fun e x o => have ⟨t, l, y⟩ := plus_comes.mp x; not_owner no l y o) e x
    exact ⟨out, k1 s (.head _), k2 out⟩
end

theorem saidIn_manage (c : Choice) (p : Part) : (equal c).saidIn p .manage = c.list p := by show c.saidIn p .manage = _; exact ite_eq_left rfl
theorem saidIn_near (c : Choice) (p : Part) (x : Right) : Near (c.saidIn p x) (c.list p) := by 
  unfold Choice.saidIn; split
  · exact .inl rfl
  · exact list_near c p
/-- What somebody lets stand whom an ending does not honour. -/
theorem leaves_honoured {k : List Fact} {s v r : Record} {w : Who} {l : List Name} (up : ∀ d, At h p d → Here k d) (b : s.body = .says (.stop w .manage l)) (e : v.body = s.body) (rw_ : r.who = w) (x : Leaves (At h p) v r) : Honoured k s r.name := by
  have vs : v.stays = l := by unfold Record.stays; rw [e, b]
  have hs : s.honours = l := by unfold Record.honours; rw [b]
  rcases x with x | ⟨d, m, hd, dn, db, rm⟩
  · exact .inl (by rw [hs, ← vs]; exact x)
  · exact .inr ⟨d, w, .manage, l, m, up d hd, b, by rw [← vs]; exact dn, by rw [← rw_]; exact db, rm⟩
theorem in_does {s : Record} {w : Who} {t : List Name} {q : List Nat} (b : s.body = .says (.give w .manage t q)) : (s.from_ []).managers = .in_ w := by unfold Record.managers Record.from_; rw [b]; rfl
/-- **Where one is enough, an ending of a manager does end something**: whoever it is about is out for certain, and nothing that they did counts that it does not honour. -/
theorem one_ends {s : Record} {w : Who} {l : List Name} (ti : Timely h) (one : c.takes ≤ 1) (sure : nowHas c h s.who p .manage ∧ ¬ open_ c h s.who p .manage) (pr : (equal c).Proper h s .manage) (at_ : s.part = c.list p) (b : s.body = .says (.stop w .manage l))
    (ne : w ≠ s.who) (no : ¬ (equal c).owner h p (some w)) : (equal c).ends (.record s :: h) s w p .manage := by
  have N : New c h p [s] := new_one pr (.inl at_.symm)
  have row : Row (plus c h p [s]) (At h (c.list p)) [s] := ⟨N.after, .cons (fun _ m => nomatch m) .nil⟩
  have en : (equal c).Enough h p s.who [] := .inl one
  have ⟨⟨t, e, lt, x⟩, all⟩ := managers_agree (me := s.who) (w := w) (D := []) (s := s) (vs := []) ti (fun d m => by rw [List.mem_singleton.mp m]; exact sure) (by simp) en (by simpa using ne) rfl pr.here at_ N row
    (fun _ m => absurd m List.not_mem_nil) fun _ m => absurd m List.not_mem_nil
  have all : ∀ t e, c.Last (.record s :: h) p t → c.End (.record s :: h) p t e → _ := fun t e lt x => (all t e lt x).2 (stop_does b) no
  have none_ : ∀ r : Record, r.who = w → r.part = p → ¬ Honoured (.record s :: h) s r.name → ¬ c.Maybe (.record s :: h) p (·.kept r) := fun r rw_ _ nh ⟨t, lt, e, x, k⟩ => by
    refine (all t e lt x).2.2 r rw_ (fun v mv z => ?_) k
    cases List.mem_singleton.mp mv
    rcases z with e | ⟨z, _⟩
    · subst e; exact ne rw_.symm
    · exact nh (leaves_honoured (s := s) (fun d a => ⟨.tail _ a.1.1, a.1.2⟩) b rfl rw_ z)
  exact ⟨⟨.head _, pr.here⟩, at_.trans (saidIn_manage c p).symm, ⟨l, b⟩, ⟨nofun, ⟨t, lt, e, x, (all t e lt x).2.1⟩, fun ⟨t, lt, e, x, n⟩ => n (all t e lt x).2.1⟩, fun ⟨t, lt, e, x, z⟩ => (all t e lt x).1 z, none_⟩
/-- Whomever somebody lets in to manage who once could do that, they once had that right. -/
theorem had_lets {s : Record} {q : Who} (hs : Here h s) (i : (people c).lets s q) (m : (equal c).Had h s.who .manage) : (equal c).Had h q .manage :=
  have ⟨_, _, _, b, o⟩ := lets_word i; .by_manager hs b ⟨_, b, o.imp id fun m => ⟨rfl, m⟩, .inl rfl⟩ rfl m
/-- **Whoever is on some list, or did something that counts, was once let in by somebody who could do that**, or began the document. -/
theorem had_goes {t : Point Record} (g : Goes (signed c (At h p)) (At h (c.list p)) (start (signed c (At h p)) (· ∈ c.first)) t) : Clean (fun q => ¬ (equal c).Had h q .manage) t.roll :=
  clean_goes rfl (fun _ a _ i n m => n (had_lets a.1 i m)) (s := start (signed c (At h p)) (· ∈ c.first)) ⟨fun q hq n => n (.first q _ (List.mem_append_left _ hq)), fun _ m => m, fun _ hm n => n (.first _ _ (List.mem_append_left _ hm))⟩ g
theorem listed_had {t : Point Record} {e : Roll Record} (l : c.Last h p t) (x : c.End h p t e) : (∀ q, e.has q → (equal c).Had h q .manage) ∧ ∀ m, e.kept m → (equal c).Had h m.who .manage :=
  have z := clean_ends rfl (fun _ a _ i n m => n (had_lets a.1 i m)) (fun _ lv => lv.here) (had_goes l.1) x
  ⟨fun q hq => Classical.byContradiction (z.1 q hq), fun m hm => Classical.byContradiction (z.2.2 m hm)⟩
/-- **Whoever is there for certain can put out anybody but an owner, and let anybody in**, if enough others say the same. For the other rights one is always enough. -/
theorem equal_able (c : Choice) : (equal c).Able := fun h p E ti => ⟨h, .self, by
  by_cases ex : ∃ v, nowHas c h v p .manage ∧ ¬ open_ c h v p .manage
  rotate_left
  · obtain ⟨w, n⟩ := somebody_at c h p
    exact ⟨w, n, ⟨0, trivial⟩, .inl fun v nv => Classical.byContradiction fun no => ex ⟨v, nv, no⟩⟩
  obtain ⟨me, m1, m2⟩ := ex
  refine ⟨me, m1, ⟨0, trivial⟩, .inr ⟨m2, fun s w x D on by_ at_ nw pl pr oth en _ => ?_⟩⟩
  have pr' := from_proper pr []
  have near : Near s.part (c.list p) := by rw [show s.part = c.saidIn p x from at_]; exact saidIn_near c p x
  have N1 : New c h p [s.from_ []] := new_one pr' near
  have sure : ∀ d ∈ me :: D, nowHas c h d p .manage ∧ ¬ open_ c h d p .manage := fun d m => (List.mem_cons.mp m).elim (fun e => e ▸ ⟨m1, m2⟩) (oth.2 d)
  have on_me : ∀ t e, c.Last h p t → c.End h p t e → e.has me := fun t e l y => certain ti m1 m2 l y
  by_cases xm : x = .manage
  · subst xm
    have at' : s.part = c.list p := by rw [show s.part = c.saidIn p .manage from at_]; exact ite_eq_left rfl
    refine ⟨fun ns b own _ => ?_, fun t q b _ => ?_⟩
    · have b' : (s.from_ []).body = .says (.stop w .manage ns) := by unfold Record.from_; rw [b]
      have d := stop_does b'
      obtain ⟨vs, ag, N, row, each, are⟩ := together (c := c) (p := p) pr' at' (by rw [d]; simp) E D on
      obtain ⟨⟨t, e, l, y⟩, all⟩ := managers_agree (c := c) (s := s.from_ []) ti sure oth.1 (en rfl) nw by_ pr.here at' N row each are
      have all := fun t e l y => (all t e l y).2 d own
      refine ⟨[], vs.map .record, ag, ⟨List.mem_append_right _ (.head _), pr.here⟩, at_, ⟨ns, b'⟩, ⟨nofun, ⟨t, l, e, y, (all t e l y).2.1⟩, fun ⟨t, l, e, y, n⟩ => n (all t e l y).2.1⟩, fun ⟨t, l, e, y, hw⟩ => (all t e l y).1 hw, fun r rw_ _ nh ⟨t, l, e, y, k⟩ => ?_⟩
      refine (all t e l y).2.2 r rw_ (fun v mv x => ?_) k
      have ev : v.body = (s.from_ []).body := (List.mem_cons.mp mv).elim (fun e => by rw [e]) fun mv => (are v mv).2.1
      rcases x with e | ⟨x, _⟩
      · subst e; exact nw (by rw [← rw_]; exact (List.mem_cons.mp mv).elim (fun e => by rw [e]; rw [show (s.from_ []).who = me from by_]; exact .head _) fun mv => .tail _ (are v mv).1)
      · exact nh (leaves_honoured (fun d a => ⟨List.mem_append_right _ (.tail _ a.1.1), a.1.2⟩) b' ev rw_ x)
    · have d := in_does b
      obtain ⟨vs, ag, N, row, each, are⟩ := together (c := c) (p := p) pr' at' (by rw [d]; simp) E D on
      obtain ⟨⟨t, e, l, y⟩, all⟩ := managers_agree (c := c) (s := s.from_ []) ti sure oth.1 (en rfl) nw by_ pr.here at' N row each are
      exact ⟨[], vs.map .record, ag, .inl ⟨t, l, ⟨e, y, (all t e l y).1 d⟩, .inl fun e y => (all t e l y).1 d⟩, fun o => o.2.2 ⟨o.2.1, fun ⟨t, l, e, y, n⟩ => n ((all t e l y).1 d)⟩⟩
  · -- one is enough, and what is said is about no manager
    have at' : s.part = p := by rw [show s.part = c.saidIn p x from at_]; exact ite_eq_right xm
    have none_ : ∀ b : Body, (∃ ns, b = .says (.stop w x ns)) ∨ (∃ t q, b = .says (.give w x t q)) → (s.from_ []).body = b → (s.from_ []).managers = .nothing := by
      rintro _ (⟨_, rfl⟩ | ⟨_, _, rfl⟩) e <;> (unfold Record.managers; rw [e]; cases x <;> first | rfl | exact absurd rfl xm)
    have same := fun d => other_same (c := c) (s := s.from_ []) d (fun q e => new_one pr' (by rw [← e]; exact .inl rfl)) p
    have kept : ∀ t e, c.Last h p t → c.End h p t e → e.kept (s.from_ []) := fun t e l y => ((kept_own N1 l).2 e y).mpr (by rw [show (s.from_ []).who = me from by_]; exact on_me t e l y)
    have ⟨t0, e0, l0, y0⟩ := exists_end c ti p
    have here' : At (.record (s.from_ []) :: h) p (s.from_ []) := ⟨⟨.head _, pr.here⟩, at'⟩
    refine ⟨fun ns b _ side => ⟨[], [], fun _ m => (nomatch m), ?_⟩, fun t q b _ => ⟨[], [], fun _ m => (nomatch m), ?_⟩⟩
    · -- whoever was never let in to manage is on no list, and nothing that they did counts by that
      have side := side.resolve_left xm
      have never : ∀ {t e}, c.Last h p t → c.End h p t e → ¬ e.has w ∧ ∀ r : Record, r.who = w → ¬ e.kept r := fun {t e} l y =>
        have z := listed_had l y; ⟨fun hw => side (z.1 w hw), fun r e k => side (e ▸ z.2 r k)⟩
      have b' : (s.from_ []).body = .says (.stop w x ns) := by unfold Record.from_; rw [b]
      have se := same (none_ _ (.inl ⟨ns, rfl⟩) b')
      have back := fun {t e} (l : c.Last (.record (s.from_ []) :: h) p t) (y : c.End (.record (s.from_ []) :: h) p t e) => (have l := (se.1 t).mp l; ⟨l, (se.2 t l e).mp y⟩ : c.Last h p t ∧ c.End h p t e)
      have unheard : ∀ g, At (.record (s.from_ []) :: h) p g → (∃ t l, g.body = .says (.give w x t l)) → ¬ (g = s.from_ [] ∨ g.heeds (s.from_ [])) := fun g a ⟨_, _, bg⟩ k => by
        rcases List.mem_cons.mp a.1.1 with e | m
        · cases e; rw [b'] at bg; cases bg
        · have new := pr.new g ⟨.inl m, a.1.2⟩
          exact k.elim (fun e => new.1 (by rw [e]; rfl)) fun k => new.2 (heeds_told k)
      have has_ : ∀ e : Roll Record, e.kept (s.from_ []) → ¬ e.has w → ¬ has (At (.record (s.from_ []) :: h) p) w x e := fun e k no y => by
        have : e.has w ∨ ∃ g t, Gives (At (.record (s.from_ []) :: h) p) e w x g t ∧ ∀ d l, Stops (At (.record (s.from_ []) :: h) p) e w x d l → g = d ∨ g.heeds d := by cases x <;> first | exact y | exact absurd rfl xm
        rcases this with y | ⟨g, _, ⟨a, _, l, bg⟩, all⟩
        · exact no y
        · exact unheard g a ⟨_, l, bg⟩ (all _ ns ⟨here', k, b'⟩)
      refine ⟨⟨.head _, pr.here⟩, at_, ⟨ns, b'⟩, ⟨fun e => (by rw [e] at pl; cases pl), ⟨t0, (se.1 _).mpr l0, e0, (se.2 _ l0 _).mpr y0, kept _ _ l0 y0⟩, fun ⟨t, l, e, y, n⟩ => have ⟨l, y⟩ := back l y; n (kept _ _ l y)⟩,
        fun ⟨t, l, e, y, z⟩ => have ⟨l, y⟩ := back l y; has_ e (kept _ _ l y) (never l y).1 z, fun r rw_ rp nh ⟨t, l, e, y, z⟩ => ?_⟩
      have ⟨l, y⟩ := back l y
      have nn : r.name ∉ ns := fun m => nh (.inl (by unfold Record.honours; rw [b']; exact m))
      have : e.kept r ∨ ∃ g t, Gives (At (.record (s.from_ []) :: h) p) e r.who x g t ∧ (g.name ∈ r.under ∨ r.name ∈ t) ∧ ∀ d l, Stops (At (.record (s.from_ []) :: h) p) e r.who x d l → (g = d ∨ g.heeds d) ∨ r.name ∈ l := by
        cases x <;> first | exact z | exact absurd rfl xm
      rcases this with k | ⟨g, _, ⟨a, _, l', bg⟩, _, all⟩
      · exact (never l y).2 r rw_ k
      · exact (all _ ns ⟨here', kept _ _ l y, by rw [rw_]; exact b'⟩).elim (unheard g a ⟨_, l', by rw [← rw_]; exact bg⟩) nn
    · have b' : (s.from_ []).body = .says (.give w x t []) := by unfold Record.from_; rw [b]
      have se := same (none_ _ (.inr ⟨t, [], rfl⟩) b')
      have all : ∀ e : Roll Record, e.kept (s.from_ []) → e.has w ∨ ∃ g t, Gives (At (.record (s.from_ []) :: h) p) e w x g t ∧ ∀ d l, Stops (At (.record (s.from_ []) :: h) p) e w x d l → g = d ∨ g.heeds d := fun e k =>
        .inr ⟨_, t, ⟨here', k, [], b'⟩, fun d l' ⟨a, _, i⟩ => (List.mem_cons.mp a.1.1).elim (fun z => by cases z; exact .inl rfl) fun m => .inr (.inl (pr.hears d ⟨m, a.1.2⟩ ⟨_, i⟩ (.inl (a.2.trans at'.symm))))⟩
      have y : c.Yes (.record (s.from_ []) :: h) p (has (At (.record (s.from_ []) :: h) p) w x) := by
        cases x <;> first | exact absurd rfl xm |
          exact ⟨t0, (se.1 _).mpr l0, ⟨e0, (se.2 _ l0 _).mpr y0, all _ (kept _ _ l0 y0)⟩, .inl fun e y => all e (kept _ _ l0 ((se.2 _ l0 _).mp y))⟩
      refine ⟨(by cases x <;> first | exact absurd rfl xm | exact y | cases pl), fun o => o.2.2 ⟨o.2.1, fun ⟨t, l, e, y2, n⟩ => ?_⟩⟩
      have l := (se.1 t).mp l
      cases x <;> first | exact absurd rfl xm | exact n (all e (kept _ _ l ((se.2 _ l e).mp y2)))⟩

/-! ## What an ending has to honour, and what it holds against -/

/-- It can be written down. -/
theorem equal_listed (c : Choice) : (equal c).Listed := fun h w p x => by
  classical
  refine ⟨(h.filterMap fun | .record r => some r.name | .newer r _ _ => some r.name | _ => none).filter fun n => decide ((equal c).due h w p x n), fun n => ?_⟩
  rw [List.mem_filter]
  refine ⟨fun m => of_decide_eq_true m.2, fun d => ⟨List.mem_filterMap.mpr ?_, decide_eq_true d⟩⟩
  rcases d with ⟨r, ⟨a | ⟨x, l, a⟩, _⟩, _, rfl, _⟩ | ⟨_, d, a, rfl⟩
  · exact ⟨.record r, a, rfl⟩
  · exact ⟨.newer r x l, a, rfl⟩
  · exact ⟨.record d, a.1.1, rfl⟩
/-- **An ending holds against all that it does not honour.** Whoever is out by it is out for certain, and nothing that they did there counts that it neither lists nor finds on a list that it names. -/
theorem equal_held (c : Choice) : (equal c).Held := fun {h w p x s l} b e _ => by
  obtain ⟨_, _, _, ⟨ne, ⟨t, lt, e', en, _⟩, _⟩, no, all⟩ := e
  refine ⟨fun n => ?_, fun o => no o.2.1, fun r hr hp hn _ _ m => ?_⟩
  · cases x <;> first | exact absurd rfl ne | exact no (yes_maybe n) | exact n.elim (fun y => no (yes_maybe y)) fun y => y.2.elim no fun z => z.1 ⟨t, lt, e', en, trivial⟩
  · subst hp
    cases x <;> first | exact absurd rfl ne | exact all r hr rfl hn (yes_maybe m)
theorem equal_shared (c : Choice) : (equal c).Shared := fun {x y} j h s w p => by cases (show x = y from j); exact .rfl

/-! ## An ending that honours what it should takes nothing that is here, and whoever is let in again joins as things stand -/

theorem step_after {s : Record} {t : Point Record} (l : c.Last h p t) (none_ : ∀ n, ¬ Live (signed c (At h p)) (At h (c.list p)) t n) (N : New c h p [s]) (d : s.doc = home) (e : s.part = c.list p) :
    (equal c).Undisputed (.record s :: h) p ∧ ∀ P : Roll Record → Prop, c.Yes (.record s :: h) p P ↔ P (t.roll.step (plus c h p [s]) s) := by
  have y := (plus_last c h p [s] t).1.mpr l
  have rest : Rest (plus c h p [s]) (At h (c.list p)) (· ∈ c.first) t.roll := ⟨t, y.1, fun n lv => none_ n ((Ecrdt.Equal.re_live (plus_resigned c h p [s]) n).mp lv), rfl⟩
  obtain ⟨t', g, none', e'⟩ := rest.then_ (N.after s (.head _))
  rw [show Both (At h (c.list p)) (· = s) = Both (At h (c.list p)) (· ∈ [s]) from funext fun n => propext (or_congr .rfl List.mem_singleton.symm)] at g none'
  have l' := (N.last (fun _ => id) at_one (at_both d e) t').1.mp ⟨g, Ecrdt.Equal.no_next none'⟩
  have en : ∀ e, c.End (.record s :: h) p t' e ↔ e = t'.roll := fun e2 => ((N.last (fun _ => id) at_one (at_both d e) t').2 l' e2).symm.trans (Ecrdt.Equal.ends_none none')
  refine ⟨rest_undisputed l' fun n lv => none' n ?_, fun P => ?_⟩
  · refine (Ecrdt.Equal.re_live (v := plus c h p [s]) (w := signed c (At (.record s :: h) p)) ⟨rfl, rfl, rfl, fun _ _ d => ⟨fun k => k.resolve_right fun k => d k.1, .inl⟩, rfl⟩ n).mpr ?_
    rw [← at_both d e]; exact lv
  rw [← e']
  refine ⟨fun ⟨u, k, ⟨e, x, y⟩, _⟩ => ?_, fun y => ⟨t', l', ⟨_, (en _).mpr rfl, y⟩, .inr y⟩⟩
  cases last_one l' k; exact (en e).mp x ▸ y
/-- **Nothing was open, and somebody who had heard everything says one thing more about managers.** Then everything can be asked of the roll that comes after it. -/
theorem one_step {s : Record} (ti : Timely h) (un : (equal c).Undisputed h p) (N : New c h p [s]) (d : s.doc = home) (e : s.part = c.list p) :
    ∃ t, c.Last h p t ∧ (∀ n, ¬ Live (signed c (At h p)) (At h (c.list p)) t n) ∧ ∀ P : Roll Record → Prop, c.Yes (.record s :: h) p P ↔ P (t.roll.step (plus c h p [s]) s) := by
  obtain ⟨t, l, none_⟩ := undisputed_rest ti un
  exact ⟨t, l, none_, (step_after l none_ N d e).2⟩
theorem step_out {w : Signed Record} {r : Roll Record} {v m : Record} {q : Who} (d : w.does v = .out q) : ((r.step w v).kept m → r.kept m) ∧ (r.kept m → (w.by_ m = q → w.spares v m) → (r.step w v).kept m) := by
  have dr : r.kept m → (w.by_ m = q → w.spares v m) → (r.says w v).kept m := fun k s => ⟨k, fun x => x.2.2.2.2.1 (Ecrdt.Equal.again_asked x) (s (by have := x.2.1; rw [d] at this; cases this; rfl))⟩
  unfold Roll.step Roll.then_; split
  · unfold Roll.with_; rw [d]; exact ⟨fun k => k.1.1, fun k s => ⟨dr k s, fun e => Ecrdt.Equal.gone_not (e ▸ Ecrdt.Equal.works_asked ‹Works _ _ _ _ _› d) (s e)⟩⟩
  · exact ⟨fun k => k.1, dr⟩
theorem step_in {w : Signed Record} {r : Roll Record} {v m : Record} {q : Who} (d : w.does v = .in_ q) : (r.kept m → (r.step w v).kept m) ∧ ((r.step w v).kept m → r.kept m ∨ r.may v ∧ w.by_ m = q ∧ w.knows m v) := by
  have dr : (r.says w v).kept = r.kept := Ecrdt.Equal.drops_none fun _ p e => by rw [d] at e; cases e
  unfold Roll.step Roll.then_; split
  · rename_i wo; unfold Works Ecrdt.Equal.May at wo; rw [d] at wo
    unfold Roll.with_; rw [d]; dsimp only; rw [dr]; exact ⟨.inr, fun k => k.elim (fun k => .inr ⟨wo.1.1, k⟩) .inl⟩
  · rw [dr]; exact ⟨id, .inl⟩
/-- What is asked about one right goes by the roll, and by the permissions and endings that are here. -/
theorem for_steps {R R' : Record → Prop} {e e' : Roll Record} {r : Record} {y : Right} (k : e'.kept r → e.kept r) (old : ∀ g, R g → R' g ∧ (e'.kept g ↔ e.kept g)) (new : ∀ g, R' g → R g ∨ Far g r.who y) :
    (for_ R' r y e' → for_ R r y e) ∧ ((e.kept r → e'.kept r) → for_ R r y e → for_ R' r y e') := by
  have gives : ∀ g t, Gives R' e' r.who y g t ↔ Gives R e r.who y g t := fun g t =>
    ⟨fun ⟨a, b, l, x⟩ => have a := (new g a).resolve_right fun f => f.1 t l x; ⟨a, (old g a).2.mp b, l, x⟩, fun ⟨a, b, l, x⟩ => ⟨(old g a).1, (old g a).2.mpr b, l, x⟩⟩
  have stops : ∀ g l, Stops R' e' r.who y g l ↔ Stops R e r.who y g l := fun g l =>
    ⟨fun ⟨a, b, x⟩ => have a := (new g a).resolve_right fun f => f.2 l x; ⟨a, (old g a).2.mp b, x⟩, fun ⟨a, b, x⟩ => ⟨(old g a).1, (old g a).2.mpr b, x⟩⟩
  cases y <;> simp only [Choice.for_, gives, stops] <;> first | exact ⟨k, id⟩ | exact ⟨Or.imp k id, fun k' => Or.imp k' id⟩
theorem at_old {s : Record} {q : Part} (g : Record) : At (.record s :: h) q g → At h q g ∨ g = s := fun a => (List.mem_cons.mp a.1.1).elim (fun e => .inr (by cases e; rfl)) fun m => .inl ⟨⟨m, a.1.2⟩, a.2⟩
/-- Two histories in which this record may do the same. -/
theorem may_of {k : List Fact} {r : Record} {y : Right} (i : y ≠ .settle → (c.Yes k r.part (for_ (At k r.part) r y) → c.Yes h r.part (for_ (At h r.part) r y))) : mayDo c k r y → mayDo c h r y := by
  cases y <;> first | exact i nofun | exact id
theorem may_is {k : List Fact} {r : Record} {y : Right} (i : y ≠ .settle → (c.Yes k r.part (for_ (At k r.part) r y) ↔ c.Yes h r.part (for_ (At h r.part) r y))) : mayDo c k r y ↔ mayDo c h r y :=
  ⟨may_of fun ne => (i ne).mp, may_of fun ne => (i ne).mpr⟩
/-- A word counts if its maker may say it. -/
theorem counts_is {s r : Record} (hr : Here h r) (same : ∀ y, mayDo c (.record s :: h) r y ↔ mayDo c h r y) : (equal c).counts (.record s :: h) r ↔ (equal c).counts h r :=
  and_congr ⟨fun _ => hr, fun x => ⟨.tail _ x.1, x.2⟩⟩ (exists_congr fun _ => and_congr_right fun _ => forall_congr' fun y => imp_congr_right fun _ => same y)
/-- One ending more that lists at least what is due. Of what is here nothing changes, nor of what anybody else did, and of what is not here nothing comes back. -/
theorem equal_spares (c : Choice) {w : Who} {x : Right} {s : Record} {l : List Name} (ti : Timely h) (b : s.body = .says (.stop w x l)) (sp : s.part = p) (si : (equal c).saidIn p x = p) (pr : (equal c).Proper h s .manage) (un : x = .manage → (equal c).Undisputed h p)
    (li : ∀ n, (equal c).due h w p x n → n ∈ l)
    (lists : ∀ r, Head h r → r.who = w → r.part ≠ p → (equal c).saidIn r.part x = p → (∃ y, (equal c).may h r y) → ∃ d m, Here h d ∧ (equal c).acts h d.who d.device ∧ d.part = r.part ∧ d.body = .says (.stop w x m) ∧ ((equal c).may h r x → r.name ∈ m) ∧ (equal c).due h w p x d.name) (r : Record) (y : Right) :
    (Head h r ∨ r.who ≠ w → (mayDo c (.record s :: h) r y ↔ mayDo c h r y)) ∧ (mayDo c (.record s :: h) r y → mayDo c h r y) := by
  subst sp
  have hs : ∀ r, Head h r → ¬ (r = s ∨ r.heeds s) := fun r a k => have n := pr.new r a; k.elim (fun e => n.1 (congrArg _ e)) fun k => n.2 (heeds_told k)
  by_cases xm : x = .manage
  · subst xm
    have lp : c.list s.part = s.part := by have : c.saidIn s.part .manage = s.part := si; rwa [show c.saidIn s.part .manage = c.list s.part from ite_eq_left rfl] at this
    have d := stop_does b
    by_cases q : c.list r.part = s.part
    · have N : New c h r.part [s] := new_one pr (by rw [q]; exact .inl rfl)
      obtain ⟨t, lt, none_, after⟩ := one_step ti (undisputed_same (by rw [lp, q]) (un rfl)) N pr.here q.symm
      have st := fun m => step_out (w := plus c h r.part [s]) (r := t.roll) (v := s) (m := m) d
      have now := fun P => (rest_says lt none_ P).1
      -- whatever they did that counts stands on the list, or on one that it names
      have kept : ∀ m, Head h m → m.part = r.part → ((t.roll.step (plus c h r.part [s]) s).kept m ↔ t.roll.kept m) := by
        intro m a mp; refine ⟨(st m).1, fun k => (st m).2 k fun mw => ?_⟩
        have fine : ∀ y, y = .manage → c.Yes h m.part (for_ (At h m.part) m y) := by rintro _ rfl; rw [mp]; exact (now _).mpr k
        have stays : s.stays = l := by unfold Record.stays; rw [b]
        refine .inr ⟨?_, fun k => absurd k (hs m a)⟩
        by_cases z : m.part = s.part
        · exact .inl (by rw [stays]; exact li _ (.inl ⟨m, a, z, rfl, mw, by rw [← z]; exact fine _ rfl⟩))
        · obtain ⟨d, n, hd, _, dp, db, nm, du⟩ := lists m a mw z (by show c.saidIn m.part .manage = _; rw [show c.saidIn m.part .manage = c.list m.part from ite_eq_left rfl, mp, q]) ⟨Right.manage, fine _ rfl⟩
          exact .inr ⟨d, n, ⟨hd, dp.trans mp⟩, by rw [stays]; exact li _ du, by rw [show m.who = w from mw]; exact db, nm (fine _ rfl)⟩
      have kept' : Head h r ∨ r.who ≠ w → ((t.roll.step (plus c h r.part [s]) s).kept r ↔ t.roll.kept r) := fun a => a.elim (fun a => kept r a rfl) fun ne => ⟨(st r).1, fun k => (st r).2 k fun mw => absurd mw ne⟩
      have steps := for_steps (R := At h r.part) (R' := At (.record s :: h) r.part) (e := t.roll) (e' := t.roll.step (plus c h r.part [s]) s) (r := r) (y := y) (st r).1
        (fun g a => ⟨⟨⟨.tail _ a.1.1, a.1.2⟩, a.2⟩, kept g ⟨.inl a.1.1, a.1.2⟩ a.2⟩)
      by_cases ym : y = .manage
      · subst ym
        exact ⟨fun a => (after (·.kept r)).trans ((kept' a).trans (now (·.kept r)).symm), fun k => (now (·.kept r)).mpr ((st r).1 ((after (·.kept r)).mp k))⟩
      · have steps := steps fun g a => (at_old g a).imp id fun e => ⟨fun _ _ e' => (by rw [e, b] at e'; cases e'), fun _ e' => (by rw [e, b] at e'; cases e'; exact ym rfl)⟩
        exact ⟨fun a => may_is fun _ => (after _).trans (Iff.trans ⟨steps.1, steps.2 (kept' a).mpr⟩ (now _).symm), may_of fun _ k => (now _).mpr (steps.1 ((after _).mp k))⟩
    · -- another list, so nothing is said there
      have n1 : s.part ≠ r.part := fun e => q (by rw [← e]; exact lp)
      have a1 : At (.record s :: h) r.part = At h r.part := at_less fun k => n1 k.2
      have same : mayDo c (.record s :: h) r y ↔ mayDo c h r y := may_is fun _ => by rw [a1, (same_at (c := c) a1 (at_less fun k => q k.2.symm)).2.2.1]
      exact ⟨fun _ => same, same.mp⟩
  · have d : s.managers = .nothing := by unfold Record.managers; rw [b]; cases x <;> first | rfl | exact absurd rfl xm
    have se := other_same (c := c) d (fun q e => new_one pr (by rw [← e]; exact .inl rfl)) r.part
    by_cases f : Far s r.who y ∨ s.part ≠ r.part
    · have same := (may_mute se fun t _ => ⟨f.imp id .inl, fun _ _ => f.imp id .inl⟩).1
      exact ⟨fun _ => same, same.mp⟩
    · have ⟨f1, f2⟩ := not_or.mp f
      have f2 := Classical.not_not.mp f2
      have ⟨yx, rw_⟩ : y = x ∧ r.who = w := Classical.byContradiction fun no => f1 ⟨fun _ _ e => (by rw [b] at e; cases e), fun _ e => (by rw [b] at e; cases e; exact no ⟨rfl, rfl⟩)⟩
      subst yx
      by_cases ys : y = .settle
      · subst ys; exact ⟨fun _ => .rfl, id⟩
      -- pointwise: one ending more
      have less : ∀ e : Roll Record, for_ (At (.record s :: h) r.part) r y e → for_ (At h r.part) r y e := fun e => by
        have i : (e.kept r ∨ ∃ g t, Gives (At (.record s :: h) r.part) e r.who y g t ∧ (g.name ∈ r.under ∨ r.name ∈ t) ∧ ∀ d l, Stops (At (.record s :: h) r.part) e r.who y d l → (g = d ∨ g.heeds d) ∨ r.name ∈ l) →
            e.kept r ∨ ∃ g t, Gives (At h r.part) e r.who y g t ∧ (g.name ∈ r.under ∨ r.name ∈ t) ∧ ∀ d l, Stops (At h r.part) e r.who y d l → (g = d ∨ g.heeds d) ∨ r.name ∈ l := by
          refine Or.imp id fun ⟨g, t, ⟨a, k, l', bg⟩, z, all⟩ => ⟨g, t, ⟨(at_old g a).resolve_right fun e => (by rw [e, b] at bg; cases bg), k, l', bg⟩, z, fun d l' ⟨a, k, i⟩ => all d l' ⟨⟨⟨.tail _ a.1.1, a.1.2⟩, a.2⟩, k, i⟩⟩
        cases y <;> first | exact i | exact absurd rfl xm
      have more : r.name ∈ l → ∀ e : Roll Record, for_ (At h r.part) r y e → for_ (At (.record s :: h) r.part) r y e := fun rl e => by
        have i : (e.kept r ∨ ∃ g t, Gives (At h r.part) e r.who y g t ∧ (g.name ∈ r.under ∨ r.name ∈ t) ∧ ∀ d l, Stops (At h r.part) e r.who y d l → (g = d ∨ g.heeds d) ∨ r.name ∈ l) →
            e.kept r ∨ ∃ g t, Gives (At (.record s :: h) r.part) e r.who y g t ∧ (g.name ∈ r.under ∨ r.name ∈ t) ∧ ∀ d l, Stops (At (.record s :: h) r.part) e r.who y d l → (g = d ∨ g.heeds d) ∨ r.name ∈ l := by
          refine Or.imp id fun ⟨g, t, ⟨a, k, bg⟩, z, all⟩ => ⟨g, t, ⟨⟨⟨.tail _ a.1.1, a.1.2⟩, a.2⟩, k, bg⟩, z, fun d l' ⟨a, k, i⟩ => ?_⟩
          rcases at_old d a with a | e
          · exact all d l' ⟨a, k, i⟩
          · rw [e, b] at i; cases i; exact .inr rl
        cases y <;> first | exact i | exact absurd rfl xm
      have down : c.Yes (.record s :: h) r.part (for_ (At (.record s :: h) r.part) r y) → c.Yes h r.part (for_ (At h r.part) r y) := fun k =>
        yes_mono (fun t _ => ⟨less _, fun e _ => less e⟩) ((same_answer se fun _ _ => ⟨.rfl, fun _ _ => .rfl⟩).1.mp k)
      refine ⟨fun a => may_is fun _ => ⟨down, fun k => ?_⟩, may_of fun _ => down⟩
      have rl : r.name ∈ l := li _ (.inl ⟨r, a.resolve_right fun n => n rw_, f2.symm, rfl, rw_, by rw [f2]; exact k⟩)
      exact (same_answer se fun t _ => ⟨⟨less _, more rl _⟩, fun e _ => ⟨less e, more rl e⟩⟩).1.mpr k
theorem equal_spared (c : Choice) : (equal c).Spared := fun {_ _ _ _ _ _} ti _ b sp si pr un li _ lists => by
  have all := equal_spares c ti b sp si pr un li fun r a w n q m => have ⟨d, m, hd, ad, _, z⟩ := lists r a w n q (.inl m); ⟨d, m, hd, ad, z⟩
  exact ⟨fun r y i _ => (all r y).1 ((Classical.em (r.who = _)).imp (fun e => (i e).elim (fun i => ⟨.inl i.1.1, i.1.2⟩) fun ⟨⟨m, i⟩, d, _⟩ => ⟨.inr ⟨y, m, i⟩, d⟩) id), fun r y _ _ _ => (all r y).2, fun r hr _ _ => counts_is hr fun y => (all r y).1 (.inl ⟨.inl hr.1, hr.2⟩)⟩
theorem equal_joins (c : Choice) : (equal c).Joins := fun {h w x s t q} ti b pr un tn r y no nt => by
  have hs : ∀ r, At h r.part r → ¬ (r = s ∨ r.heeds s) := fun r a k => have n := pr.new r ⟨.inl a.1.1, a.1.2⟩; k.elim (fun e => n.1 (congrArg _ e)) fun k => n.2 (heeds_told k)
  by_cases xm : x = .manage
  · subst xm
    have nostop : ∀ v l, s.body ≠ .says (.stop v .manage l) := fun _ _ e => by rw [b] at e; cases e
    have far : ∀ y, y ≠ .manage → ∀ v, Far s v y := fun y ne v => ⟨fun _ _ e => (by rw [b] at e; cases e; exact ne rfl), fun _ e => (by rw [b] at e; cases e)⟩
    by_cases a : s.part = c.list r.part
    · have N : New c h r.part [s] := new_one pr (.inl a.symm)
      obtain ⟨t', lt, none_, after⟩ := one_step ti (undisputed_same (by rw [a, list_list]) (un rfl)) N pr.here a
      have now := fun P => (rest_says lt none_ P).1
      let W := plus c h r.part [s]
      have kept : ∀ m : Record, s.name ∉ m.told → ((t'.roll.step W s).kept m ↔ t'.roll.kept m) := fun m no => by
        by_cases th : ∃ l, s.managers = .these l
        · obtain ⟨l, d⟩ := th; rw [Ecrdt.Equal.step_these (w := W) d]
        · have d : s.managers = .in_ w := by unfold Record.managers at th ⊢; rw [b] at th ⊢; cases q with | nil => rfl | cons a q => exact absurd ⟨_, rfl⟩ th
          have st := step_in (w := W) (r := t'.roll) (v := s) (m := m) d
          refine ⟨fun k => (st.2 k).elim id fun ⟨may, _, kn⟩ => ?_, st.1⟩
          rcases kn with (e | k) | ⟨n, _⟩
          · subst e
            exact (kept_own N lt).1.mpr (Ecrdt.Equal.goes_tidy (Ecrdt.Equal.start_tidy _) lt.1 m may)
          · exact absurd (heeds_told k) no
          · rw [d] at n; cases n
      by_cases ym : y = .manage
      · subst ym; exact (after (·.kept r)).trans ((kept r no).trans (now (·.kept r)).symm)
      · have steps := for_steps (R := At h r.part) (R' := At (.record s :: h) r.part) (e := t'.roll) (e' := t'.roll.step W s) (r := r) (y := y) (kept r no).mp
          (fun g a => ⟨⟨⟨.tail _ a.1.1, a.1.2⟩, a.2⟩, kept g (pr.new g ⟨.inl a.1.1, a.1.2⟩).2⟩) fun g a => (at_old g a).imp id fun e => by rw [e]; exact far y ym _
        exact may_is fun _ => (after _).trans (Iff.trans ⟨steps.1, steps.2 (kept r no).mpr⟩ (now _).symm)
    · have se : c.SameEnd h (.record s :: h) r.part := dumb_mute (fun _ => nostop) fun e => absurd e a
      by_cases ym : y = .manage
      · subst ym; exact (same_answer se (P := (·.kept r)) (Q := (·.kept r)) fun _ _ => ⟨.rfl, fun _ _ => .rfl⟩).1
      · exact (may_mute se fun _ _ => ⟨.inl (far y ym _), fun _ _ => .inl (far y ym _)⟩).1
  · have d : s.managers = .nothing := by unfold Record.managers; rw [b]; cases x <;> first | rfl | exact absurd rfl xm
    have se := other_same (c := c) d (fun q e => new_one pr (by rw [← e]; exact .inl rfl)) r.part
    by_cases f : Far s r.who y ∨ s.part ≠ r.part
    · exact (may_mute se fun t _ => ⟨f.imp id .inl, fun _ _ => f.imp id .inl⟩).1
    · have ⟨f1, f2⟩ := not_or.mp f
      have yx : y = x := Classical.byContradiction fun no => f1 ⟨fun _ _ e => (by rw [b] at e; cases e; exact no rfl), fun _ e => (by rw [b] at e; cases e)⟩
      subst yx
      have same : ∀ e : Roll Record, for_ (At (.record s :: h) r.part) r y e ↔ for_ (At h r.part) r y e := fun e => by
        have i : (e.kept r ∨ ∃ g t, Gives (At (.record s :: h) r.part) e r.who y g t ∧ (g.name ∈ r.under ∨ r.name ∈ t) ∧ ∀ d l, Stops (At (.record s :: h) r.part) e r.who y d l → (g = d ∨ g.heeds d) ∨ r.name ∈ l) ↔
            e.kept r ∨ ∃ g t, Gives (At h r.part) e r.who y g t ∧ (g.name ∈ r.under ∨ r.name ∈ t) ∧ ∀ d l, Stops (At h r.part) e r.who y d l → (g = d ∨ g.heeds d) ∨ r.name ∈ l := by
          have st : ∀ d l, Stops (At (.record s :: h) r.part) e r.who y d l ↔ Stops (At h r.part) e r.who y d l := fun d l =>
            ⟨fun ⟨a, k, i⟩ => ⟨(at_old d a).resolve_right fun e => (by rw [e, b] at i; cases i), k, i⟩, fun ⟨a, k, i⟩ => ⟨⟨⟨.tail _ a.1.1, a.1.2⟩, a.2⟩, k, i⟩⟩
          simp only [st]
          refine or_congr .rfl (exists_congr fun g => exists_congr fun t2 => ⟨fun ⟨⟨a, k, l', bg⟩, z, all⟩ => ⟨⟨(at_old g a).resolve_right fun e => ?_, k, l', bg⟩, z, all⟩, fun ⟨⟨a, k, bg⟩, z, all⟩ => ⟨⟨⟨⟨.tail _ a.1.1, a.1.2⟩, a.2⟩, k, bg⟩, z, all⟩⟩)
          subst e; rw [b] at bg; cases bg
          exact z.elim (fun m => no (by unfold Record.told; simp [m])) nt
        cases y <;> first | exact i | exact absurd rfl xm
      exact may_is fun _ => (same_answer se fun _ _ => ⟨same _, fun e _ => same e⟩).1
/-- **Whoever ends a right, or gives one, need not have heard everything.** An ending takes only what that person did under it and what it does not list. A permission brings back only what it takes in or what names it. This is for every right but that to manage. -/
theorem equal_narrow (c : Choice) : (equal c).Narrow := fun {h s w x} nj _ => by
  have xm : x ≠ .manage := fun e => nj e
  have old : ∀ {q n}, n ≠ s → At (.record s :: h) q n → At (.record s.mum :: h) q n := fun ne a => ⟨⟨.tail _ ((List.mem_cons.mp a.1.1).resolve_left fun e => ne (by cases e; rfl)), a.1.2⟩, a.2⟩
  have back : ∀ {q n}, n ≠ s.mum → At (.record s.mum :: h) q n → At (.record s :: h) q n := fun ne a => ⟨⟨.tail _ ((List.mem_cons.mp a.1.1).resolve_left fun e => ne (by cases e; rfl)), a.1.2⟩, a.2⟩
  constructor
  · intro l b li r y nl _ m
    have ds : s.managers = .nothing := by unfold Record.managers; rw [b]; cases x <;> first | rfl | exact absurd rfl xm
    have hon : s.honours = l := by unfold Record.honours; rw [b]
    have se := mum_end (c := c) (h := h) ds (fun m hm d i => li m hm (does_word d) (hon ▸ i)) r.part
    have go : ∀ {y}, y ≠ .settle → ((r.who = w → r.part = s.part → x = y → r.name ∈ l)) → c.Yes (.record s.mum :: h) r.part (for_ (At (.record s.mum :: h) r.part) r y) → c.Yes (.record s :: h) r.part (for_ (At (.record s :: h) r.part) r y) := fun {y} _ nl m => by
      have m := (same_answer se fun _ _ => ⟨.rfl, fun _ _ => .rfl⟩).1.mp m
      have up : ∀ e : Roll Record, for_ (At (.record s.mum :: h) r.part) r y e → for_ (At (.record s :: h) r.part) r y e := fun e k => by
        have main : ∀ {z}, z = y → (∃ g t, Gives (At (.record s.mum :: h) r.part) e r.who z g t ∧ (g.name ∈ r.under ∨ r.name ∈ t) ∧ ∀ d l, Stops (At (.record s.mum :: h) r.part) e r.who z d l → (g = d ∨ g.heeds d) ∨ r.name ∈ l) →
            ∃ g t, Gives (At (.record s :: h) r.part) e r.who z g t ∧ (g.name ∈ r.under ∨ r.name ∈ t) ∧ ∀ d l, Stops (At (.record s :: h) r.part) e r.who z d l → (g = d ∨ g.heeds d) ∨ r.name ∈ l := by
          rintro z rfl ⟨g, t, ⟨a, k, l', bg⟩, cv, all⟩
          refine ⟨g, t, ⟨back (fun e => by subst e; cases bg) a, k, l', bg⟩, cv, fun d l' ⟨a, k, bd⟩ => ?_⟩
          by_cases ds : d = s
          · subst ds; rw [b] at bd; cases bd; exact .inr (nl rfl a.2.symm rfl)
          · exact all d l' ⟨old ds a, k, bd⟩
        cases y <;> first | exact k | exact k.imp id (main rfl)
      exact yes_mono (fun t _ => ⟨up _, fun e _ => up e⟩) m
    cases y <;> first | exact m | exact go nofun nl m
  · intro t q b _ _ r y no nt
    have ds : s.managers = .nothing := by unfold Record.managers; rw [b]; cases x <;> first | rfl | exact absurd rfl xm
    have hon : s.honours = [] := by unfold Record.honours; rw [b]
    have se := mum_end (c := c) (h := h) ds (fun m _ _ i => by rw [hon] at i; cases i) r.part
    have same : ∀ {y}, ∀ e : Roll Record, for_ (At (.record s :: h) r.part) r y e ↔ for_ (At (.record s.mum :: h) r.part) r y e := fun {y} e => by
      have st : ∀ z d l, Stops (At (.record s :: h) r.part) e r.who z d l ↔ Stops (At (.record s.mum :: h) r.part) e r.who z d l := fun z d l => and_congr_left fun ⟨_, bd⟩ =>
        ⟨old fun e => (by subst e; rw [b] at bd; cases bd), back fun e => (by subst e; cases bd)⟩
      have gv : ∀ z, (∃ g t, Gives (At (.record s :: h) r.part) e r.who z g t ∧ (g.name ∈ r.under ∨ r.name ∈ t) ∧ ∀ d l, Stops (At (.record s :: h) r.part) e r.who z d l → (g = d ∨ g.heeds d) ∨ r.name ∈ l) ↔
          ∃ g t, Gives (At (.record s.mum :: h) r.part) e r.who z g t ∧ (g.name ∈ r.under ∨ r.name ∈ t) ∧ ∀ d l, Stops (At (.record s.mum :: h) r.part) e r.who z d l → (g = d ∨ g.heeds d) ∨ r.name ∈ l := fun z => by
        simp only [st]
        refine exists_congr fun g => exists_congr fun t' => ⟨fun ⟨⟨a, k, l', bg⟩, cv, all⟩ => ⟨⟨old (fun e => ?_) a, k, l', bg⟩, cv, all⟩, fun ⟨⟨a, k, l', bg⟩, cv, all⟩ => ⟨⟨back (fun e => by subst e; cases bg) a, k, l', bg⟩, cv, all⟩⟩
        subst e; rw [b] at bg; cases bg
        exact cv.elim (fun m => no (by unfold Record.told; simp [m])) nt
      cases y <;> first | exact .rfl | exact or_congr .rfl (gv _)
    show mayDo c _ _ _ ↔ mayDo c _ _ _
    cases y <;> first | exact .rfl | exact (same_answer se fun _ _ => ⟨(same _).symm, fun e _ => (same e).symm⟩).1.symm

/-- **Equal managers keep all nine laws about what a device writes, whatever an application chose.** -/
theorem equal_writes (c : Choice) : (equal c).Writes := ⟨equal_cited c, equal_said c, equal_able c, equal_listed c, equal_spared c, equal_held c, equal_shared c, equal_joins c, equal_narrow c⟩

/-! ## What an application is told -/

/-- What is asked goes by what is here, and not by the order in which it came. -/
theorem undisputed_at {h k : List Fact} (a : At h p = At k p) (l : At h (c.list p) = At k (c.list p)) (u : (equal c).Undisputed k p) : (equal c).Undisputed h p := by
  have m := (same_at (c := c) a l).2.2.2
  refine ⟨fun w o => u.1 w ?_, fun o o' a b => u.2 o o' ?_ ?_⟩
  · have o : open_ c h w p .manage := o
    unfold open_ sure could at o; rw [m] at o; exact o
  · show c.Maybe _ _ _; rw [← m]; exact a
  · show c.Maybe _ _ _; rw [← m]; exact b
theorem of_two {α : Type} {x a b : α} : x ∈ [a, b] ↔ x = a ∨ x = b := by simp
/-- Two words that are said apart, each by somebody who had heard everything there was. -/
theorem new_two {s t : Record} {x y : Right} (rs : (equal c).Proper h s x) (rt : (equal c).Proper h t y) (ps : s.part = c.list p) (pt : t.part = c.list p) (n1 : s.name ∉ t.told) (n2 : t.name ∉ s.told) : New c h p [s, t] := by
  refine ⟨fun v mv u a wo => ?_, fun v mv r a => ?_, fun v mv u mu k => ?_⟩
  · rcases of_two.mp mv with rfl | rfl
    · exact rs.hears u a.1 wo (.inl (a.2.trans ps.symm))
    · exact rt.hears u a.1 wo (.inl (a.2.trans pt.symm))
  · rcases of_two.mp mv with rfl | rfl
    · exact rs.new r ⟨.inl a.1, a.2⟩
    · exact rt.new r ⟨.inl a.1, a.2⟩
  · have k := stays_told k
    rcases of_two.mp mv with rfl | rfl <;> rcases of_two.mp mu with rfl | rfl
    · exact rs.itself k
    · exact n2 k
    · exact n1 k
    · exact rt.itself k
/-- **A dispute is shown** (`Deciding.Frank.shown`), whatever was chosen. Nothing was open, two who manage put each other out, and each of the two words alone would have done it. Then the places of both are open. Where it takes two, one word alone does
    nothing, and where somebody owns the document nobody puts them out. So there nothing is open by this, and the law asks for nothing. -/
theorem equal_shown {s t : Record} {l m : List Name} (ti : Timely h) (un : (equal c).Undisputed h p) (ne : s.who ≠ t.who) (bs : s.body = .says (.stop t.who .manage l)) (bt : t.body = .says (.stop s.who .manage m))
    (ps : s.part = c.list p) (pt : t.part = c.list p) (rs : (equal c).Proper h s .manage) (rt : (equal c).Proper h t .manage) (n1 : s.name ∉ t.told) (n2 : t.name ∉ s.told)
    (es : (equal c).ends (.record s :: h) s t.who p .manage) (et : (equal c).ends (.record t :: h) t s.who p .manage) :
    open_ c (.record t :: .record s :: h) s.who p .manage ∧ open_ c (.record t :: .record s :: h) t.who p .manage := by
  have ds := stop_does bs; have dt := stop_does bt
  let W := plus c h p [s, t]
  have N : New c h p [s, t] := new_two rs rt ps pt n1 n2
  obtain ⟨t0, l0, none0⟩ := undisputed_rest ti un
  have y := (plus_last c h p [s, t] t0).1.mpr l0
  have rest : Rest W (At h (c.list p)) (· ∈ c.first) t0.roll := ⟨t0, y.1, fun n lv => none0 n ((Ecrdt.Equal.re_live (plus_resigned c h p [s, t]) n).mp lv), rfl⟩
  -- What each of the two would do alone.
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
  have ⟨⟨e1, x1, h1⟩, e2, x2, h2⟩ := rest.crossed (x := s) (y := t) (N.after s (by simp)) (N.after t (by simp)) (nk ne n2 (by rw [dt]; simp)) (nk ne.symm n1 (by rw [ds]; simp)) ds dt (a.2 b.1) (b.2 a.1) ne
  have ⟨more, list⟩ := at_all (h := h) (p := p) (c := c) (vs := [t, s]) fun v mv => (of_two.mp mv).elim (fun e => e ▸ ⟨rt.here, pt⟩) fun e => e ▸ ⟨rs.here, ps⟩
  have both : (fun n => At h (c.list p) n ∨ n ∈ [t, s]) = fun n => At h (c.list p) n ∨ n ∈ [s, t] := funext fun n => propext (or_congr .rfl (by simp [or_comm]))
  have comes := fun e => N.comes (h' := .record t :: .record s :: h) (us := [s, t]) (fun _ => id) (fun r => (more r).trans (or_congr .rfl (and_congr_left fun _ => by simp [or_comm]))) (list.trans both) (e := e)
  have f : (Both (At h (c.list p)) fun n => n = s ∨ n = t) = Both (At h (c.list p)) (· ∈ [s, t]) := funext fun n => propext (or_congr .rfl of_two.symm)
  rw [f] at x1 x2
  have ⟨u1, l1, y1⟩ := (comes e1).mp x1; have ⟨u2, l2, y2⟩ := (comes e2).mp x2
  have s1 : e1.has s.who := by rw [h1]; exact ⟨ne, a.1⟩
  have s2 : ¬ e2.has s.who := by rw [h2]; exact fun x => x.1 rfl
  have t1 : ¬ e1.has t.who := by rw [h1]; exact fun x => x.1 rfl
  have t2 : e2.has t.who := by rw [h2]; exact ⟨ne.symm, b.1⟩
  exact ⟨⟨nofun, ⟨u1, l1, e1, y1, s1⟩, fun z => z.2 ⟨u2, l2, e2, y2, s2⟩⟩, ⟨nofun, ⟨u2, l2, e2, y2, t2⟩, fun z => z.2 ⟨u1, l1, e1, y1, t1⟩⟩⟩
/-- **Whose the document is has an answer.** -/
theorem equal_whose (c : Choice) : (∀ {p h k}, Agree p h k → ∀ o, (equal c).owner h p o ↔ (equal c).owner k p o) ∧ ∀ h p, Timely h → ∃ o, (equal c).owner h p o := by
  refine ⟨fun {p h k} g o => ?_, fun h p ti => ?_⟩
  · show c.Maybe h p _ ↔ c.Maybe k p _; rw [(same_at (c := c) (at_eq g (.inl rfl)) (at_eq g (list_near c p))).2.2.2]
  · obtain ⟨t, e, l, x⟩ := exists_end c ti p
    rcases owner_one l x with ⟨v, ov, one⟩ | n
    · exact ⟨some v, t, l, e, x, fun u => ⟨fun q => by rw [one u q], fun q => by cases q; exact ov⟩⟩
    · exact ⟨none, t, l, e, x, fun u => ⟨fun q => absurd q (n u), nofun⟩⟩
/-- Whatever can still matter is about managers, by somebody who began the document or was once let in. -/
theorem live_had {t : Point Record} (g : Goes (signed c (At h p)) (At h (c.list p)) (start (signed c (At h p)) (· ∈ c.first)) t) {s : Record} (lv : Live (signed c (At h p)) (At h (c.list p)) t s) : (equal c).Had h s.who .manage := by
  induction lv with
  | on n _ _ _ may => exact Classical.byContradiction ((had_goes g).1 _ ((had_goes g).2.1 n may))
  | through n _ _ _ _ more lets _ ih => exact had_lets more.here.1 lets ih
theorem live_moves {t : Point Record} (l : c.Last h p t) {s : Record} (lv : Live (signed c (At h p)) (At h (c.list p)) t s) : (equal c).Moves h s := by
  refine ⟨lv.here.1, ?_, live_had l.1 lv⟩
  have d : s.managers ≠ .nothing := lv.change
  unfold Record.managers at d
  cases b : s.body with
  | does _ => rw [b] at d; exact absurd rfl d
  | says v => refine ⟨v, rfl, ?_⟩; rw [b] at d; cases v <;> first | rfl | exact absurd rfl d
/-- **If something is open, two people who could have a say in it said something apart.** -/
theorem equal_cause (o : (∃ w, open_ c h w p .manage) ∨ ∃ o o', (equal c).owner h p o ∧ (equal c).owner h p o' ∧ o ≠ o') : ∃ s t, (equal c).Moves h s ∧ (equal c).Moves h t ∧ s ≠ t ∧ (s.heeds t ↔ t.heeds s) := by
  have two : ∃ (t : Point Record) (e e' : Roll Record), c.Last h p t ∧ c.End h p t e ∧ c.End h p t e' ∧ e ≠ e' := by
    rcases o with ⟨w, _, cd, ns⟩ | ⟨o, o', ⟨t, l, e, x, a⟩, ⟨t', l', e', x', b⟩, ne⟩
    · obtain ⟨t', l', e', en', k'⟩ : c.Maybe h p fun e => ¬ has (At h p) w .manage e := Classical.byContradiction fun no => ns ⟨cd, no⟩
      obtain ⟨t, l, e, en, k⟩ := cd
      have q := last_one l l'; subst q; exact ⟨_, e, e', l, en, en', fun q => k' (q ▸ k)⟩
    · have q := last_one l l'; subst q; refine ⟨_, e, e', l, x, x', fun q => ne ?_⟩
      subst q
      cases o with
      | some v => exact ((b v).mp ((a v).mpr rfl)).symm
      | none => cases o' with | none => rfl | some v => exact absurd ((a v).mp ((b v).mpr rfl)) nofun
  obtain ⟨t, _, _, l, ⟨o, h1, rfl⟩, ⟨o', h2, rfl⟩, ne⟩ := two
  refine Classical.byContradiction fun none_ => ne ?_
  suffices o = o' by rw [this]
  refine List.Perm.eq_of_pairwise (le := fun a b => ¬ (people c).after a b) (fun a b ia ib n1 n2 => Classical.byContradiction fun ne => ?_) h1.fits h2.fits ((List.perm_ext_iff_of_nodup h1.once h2.once).mpr fun n => (h1.all n).trans (h2.all n).symm)
  exact none_ ⟨a, b, live_moves l ((h1.all a).mp ia), live_moves l ((h2.all b).mp ib), ne,
    fun k => Classical.byContradiction fun nk => n1 ⟨.inr k, fun z => z.elim (fun e => ne e.symm) nk⟩, fun k => Classical.byContradiction fun nk => n2 ⟨.inr k, fun z => z.elim ne nk⟩⟩
/-- Where the same can come out as before, nothing is open that was not. -/
theorem undisputed_of {k : List Fact} (same : ∀ (t : Point Record) (e : Roll Record), c.Last k p t → c.End k p t e → ∀ e', c.End k p t e' → e.has = e'.has ∧ e.owner = e'.owner) : (equal c).Undisputed k p := by
  refine ⟨fun w ⟨_, cd, ns⟩ => ns ⟨cd, fun ⟨t', l', e', x', n⟩ => ?_⟩, fun o o' ⟨t, l, e, x, a⟩ ⟨t', l', e', x', b⟩ => ?_⟩
  · obtain ⟨t, l, e, x, y⟩ := cd
    have q := last_one l l'; subst q; exact n (show e'.has w from (same _ e l x e' x').1 ▸ y)
  · have q := last_one l l'; subst q
    have eq := (same _ e l x e' x').2
    cases o with
    | some v => exact ((b v).mp (eq ▸ (a v).mpr rfl)).symm
    | none => cases o' with | none => rfl | some v => exact absurd ((a v).mp (eq ▸ (b v).mpr rfl)) nofun
theorem undisputed_same_end {k : List Fact} (se : c.SameEnd h k p) (un : (equal c).Undisputed h p) : (equal c).Undisputed k p := by
  have i : ∀ P : (Who → Prop) → (Who → Prop) → Prop, c.Maybe k p (fun e => P e.has e.owner) ↔ c.Maybe h p fun e => P e.has e.owner := fun P => (same_answer se fun _ _ => ⟨.rfl, fun _ _ => .rfl⟩).2
  exact ⟨fun w o => un.1 w ⟨nofun, (i fun x _ => x w).mp o.2.1, fun s => o.2.2 ⟨o.2.1, fun m => s.2 ((i fun x _ => ¬ x w).mp m)⟩⟩, fun o o' x y => un.2 o o' ((i fun _ x => ∀ v, x v ↔ o = some v).mp x) ((i fun _ x => ∀ v, x v ↔ o' = some v).mp y)⟩
/-- **By itself a list of what stays does nothing.** Only an ending that names it makes something of it. -/
theorem list_idle {x : Record} (un : ∀ n, At h (c.list p) n → x.name ∉ n.stays) (no : x.part ≠ c.list p) : c.SameEnd h (.record x :: h) p := by
  have l := fun t => Ecrdt.Equal.re_last (resigned c (At h p) (At (.record x :: h) p)) (A := At h (c.list p)) (P := fun _ => True) (D := At h (c.list p)) (fun _ _ _ _ => trivial) (fun n lv m =>
    or_congr .rfl (and_congr_left fun _ => or_congr .rfl (exists_congr fun d => exists_congr fun _ => and_congr_left fun z =>
      ⟨fun a => (at_old d a).resolve_right fun e => un n lv (e ▸ z.1), fun a => ⟨⟨.tail _ a.1.1, a.1.2⟩, a.2⟩⟩))) (fun _ _ _ l => l.here) (s := start (signed c (At h p)) (· ∈ c.first)) trivial (fun _ => False.elim) t
  unfold SameEnd Choice.Last Choice.End
  rw [at_less fun k => no k.2]; exact ⟨fun t => (l t).1, fun t k => (l t).2 k.1⟩
/-- **One word by somebody who had heard everything opens nothing, and two that were said apart open nothing either where one is enough**, unless one of them ends that somebody manages, or hands the document over. -/
theorem equal_calm (ti : Timely h) (un : (equal c).Undisputed h p) : (∀ s x, (equal c).Proper h s x → (equal c).Undisputed (.record s :: h) p) ∧
    ∀ s t x y, c.takes ≤ 1 → (equal c).Proper h s x → (equal c).Proper h t y → s.name ∉ t.told → t.name ∉ s.told → s.mild → t.mild → (equal c).Undisputed (.record t :: .record s :: h) p := by
  have one : ∀ s x, (equal c).Proper h s x → (equal c).Undisputed (.record s :: h) p := fun s x pr => by
    by_cases a : s.part = c.list p
    · obtain ⟨t, l, none_⟩ := undisputed_rest ti un
      exact (step_after l none_ (new_one pr (.inl a.symm)) pr.here a).1
    · exact undisputed_same_end (list_idle (fun n a k => (pr.new n ⟨.inl a.1.1, a.1.2⟩).2 (stays_told k)) a) un
  refine ⟨one, fun s t x y le rs rt n1 n2 ms mt => ?_⟩
  -- One of them is said elsewhere, or both where the list is.
  have apart : ∀ {s t : Record} {x y : Right}, (equal c).Proper h s x → (equal c).Proper h t y → t.name ∉ s.told → t.part ≠ c.list p → (equal c).Undisputed (.record t :: .record s :: h) p := fun {s t x y} rs rt n a =>
    undisputed_same_end (list_idle (fun g ag k => (at_old g ag).elim (fun ag => (rt.new g ⟨.inl ag.1.1, ag.1.2⟩).2 (stays_told k)) fun e => n (stays_told (e ▸ k))) a) (one s x rs)
  by_cases pt : t.part = c.list p
  rotate_left
  · exact apart rs rt n2 pt
  by_cases ps : s.part = c.list p
  rotate_left
  · have swap : ∀ q, At (.record t :: .record s :: h) q = At (.record s :: .record t :: h) q := fun q => funext fun r => propext (and_congr_left fun _ => and_congr_left fun _ => by
      simp only [List.mem_cons]; exact ⟨fun z => z.elim (fun e => .inr (.inl e)) (Or.imp id .inr), fun z => z.elim (fun e => .inr (.inl e)) (Or.imp id .inr)⟩)
    exact undisputed_at (swap p) (swap (c.list p)) (apart (s := t) (t := s) rt rs n1 ps)
  by_cases st : s = t
  · subst st
    have twice : ∀ q, At (.record s :: .record s :: h) q = At (.record s :: h) q := fun q => funext fun r => propext (and_congr_left fun _ => and_congr_left fun _ => by simp)
    exact undisputed_at (twice p) (twice (c.list p)) (one s x rs)
  let W := plus c h p [s, t]
  have N : New c h p [s, t] := new_two rs rt ps pt n1 n2
  obtain ⟨t0, l0, none0⟩ := undisputed_rest ti un
  have y := (plus_last c h p [s, t] t0).1.mpr l0
  have rest : Rest W (At h (c.list p)) (· ∈ c.first) t0.roll := ⟨t0, y.1, fun n lv => none0 n ((Ecrdt.Equal.re_live (plus_resigned c h p [s, t]) n).mp lv), rfl⟩
  have harm : ∀ {v : Record}, v.mild → Ecrdt.Equal.Harmless W v := fun {v} m => by
    constructor <;> intro q d <;> (have d : v.managers = _ := d; unfold Record.managers at d; split at d <;> rename_i b)
    · split at d <;> cases d
    · exact m _ b
    · cases d
    · cases d
    · split at d <;> cases d
    · cases d
    · exact m _ b
    · cases d
  have nk : ∀ {u v : Record}, u ≠ v → v.name ∉ u.told → ¬ (v.managers = .nothing ∧ u ∈ [s, t] ∧ At h (c.list p) v) → ¬ W.knows u v := fun ne n d k => k.elim (fun k => k.elim ne fun k => n (heeds_told k)) d
  have here : ∀ {v x}, (equal c).Proper h v x → ¬ At h (c.list p) v := fun pr a => (pr.new _ ⟨.inl a.1.1, a.1.2⟩).1 rfl
  have ⟨more, list⟩ := at_all (h := h) (p := p) (c := c) (vs := [t, s]) fun v mv => (of_two.mp mv).elim (fun e => e ▸ ⟨rt.here, pt⟩) fun e => e ▸ ⟨rs.here, ps⟩
  have both : (fun n => At h (c.list p) n ∨ n ∈ [t, s]) = fun n => At h (c.list p) n ∨ n ∈ [s, t] := funext fun n => propext (or_congr .rfl (by simp [or_comm]))
  have last := fun t' => N.last (h' := .record t :: .record s :: h) (us := [s, t]) (fun _ => id) (fun r => (more r).trans (or_congr .rfl (and_congr_left fun _ => by simp [or_comm]))) (list.trans both) t'
  have f : (Both (At h (c.list p)) fun n => n = s ∨ n = t) = Both (At h (c.list p)) (· ∈ [s, t]) := funext fun n => propext (or_congr .rfl of_two.symm)
  refine undisputed_of fun t' e l x e' x' => ?_
  have g := (last t').1.mpr l
  have b := rest.beside (x := s) (y := t) le (harm ms) (harm mt) (nk st n2 fun z => here rt z.2.2) (nk (fun e => st e.symm) n1 fun z => here rs z.2.2) (N.after s (by simp)) (N.after t (by simp)) (t := t')
  rw [f] at b
  exact b g.1 g.2 (((last t').2 l e).mpr x) (((last t').2 l e').mpr x')
end

/-! ## In the kitchen -/

/-- Alice began the document alone. -/
def alone : Choice := { first := [0], some := by simp }
def bobIn : Record := { name := 1, who := 0, part := everywhere, body := .says (.give 1 .manage [] []) }
/-- What Bob typed in the kitchen notes. -/
def typed : Record := { name := 5, who := 1, part := 1, under := [1], heard := [1] }
/-- What Alice's device writes there before it puts him out: what he typed stays. -/
def staysThere : Record := { name := 8, who := 0, part := 1, heard := [1], body := .says (.stop 1 .manage [5]) }
def bobOut (l : List Name) : Record := { name := 9, who := 0, part := everywhere, heard := [1], body := .says (.stop 1 .manage l) }
def kitchen : List Fact := [.record staysThere, .record typed, .record bobIn]
theorem kitchen_here {r : Record} (a : Head kitchen r) : r = staysThere ∨ r = typed ∨ r = bobIn := by
  rcases a.1 with m | ⟨_, _, m⟩ <;> simp [kitchen] at m; exact m
theorem kitchen_timely : Timely kitchen := ⟨id, fun r a n m => by
  rcases kitchen_here ⟨.inl a.1, a.2⟩ with rfl | rfl | rfl
  · exact (by decide : ∀ n ∈ staysThere.told, n < 8) n m
  · exact (by decide : ∀ n ∈ typed.told, n < 5) n m
  · exact (by decide : ∀ n ∈ bobIn.told, n < 1) n m⟩
theorem in_kitchen {r : Record} (a : At kitchen everywhere r) : r = bobIn := by rcases kitchen_here ⟨.inl a.1.1, a.1.2⟩ with rfl | rfl | rfl <;> first | rfl | cases a.2
/-- Alice and Bob manage, and nothing is open. -/
theorem kitchen_stands : (equal alone).Undisputed kitchen everywhere ∧ nowHas alone kitchen 0 everywhere .manage ∧ nowHas alone kitchen 1 everywhere .manage := by
  have none_ : ∀ {q r}, ¬ At [] q r := fun a => nomatch a.1.1
  have l : alone.Last [] everywhere (start (signed alone (At [] everywhere)) (· ∈ alone.first)) := ⟨.here, fun K k => have ⟨n, kn⟩ := k.some; none_ (k.live n kn).here⟩
  have N : New alone [] everywhere [bobIn] := ⟨fun _ _ _ a => (none_ a).elim, fun _ _ _ a => (nomatch a.1), fun v mv _ _ => by cases List.mem_singleton.mp mv; exact nofun⟩
  have ⟨un, now⟩ := step_after l (fun n lv => none_ lv.here) N rfl rfl
  have e : At kitchen everywhere = At [.record bobIn] everywhere := by exact (at_less (x := staysThere) (p := everywhere) fun k => nomatch k.2).trans (at_less (x := typed) (p := everywhere) fun k => nomatch k.2)
  have same := same_at (c := alone) (h := kitchen) (k := [.record bobIn]) (p := everywhere) e e
  have has_ : ∀ v, v = 1 ∨ v = 0 → alone.Yes [.record bobIn] everywhere (·.has v) := fun v z => (now (·.has v)).mpr (by
    have wo : Works (plus alone [] everywhere [bobIn]) (· = bobIn) (start (signed alone (At [] everywhere)) (· ∈ alone.first)).roll.has (start (signed alone (At [] everywhere)) (· ∈ alone.first)).roll bobIn :=
      ⟨⟨.head _, trivial⟩, Ecrdt.Equal.enough_one (Nat.le_refl 1) _ _⟩
    unfold Roll.step; rw [Ecrdt.Equal.then_works wo]; exact z.imp id fun e => by rw [e]; exact .head _)
  refine ⟨⟨fun w o => un.1 w ?_, fun o o' a b => un.2 o o' ?_ ?_⟩, .inl ?_, .inl ?_⟩
  · have o : open_ alone kitchen w everywhere .manage := o
    unfold open_ sure could at o; rw [same.2.2.2] at o; exact o
  · show alone.Maybe _ _ _; rw [← same.2.2.2]; exact a
  · show alone.Maybe _ _ _; rw [← same.2.2.2]; exact b
  · rw [same.2.2.1]; exact has_ 0 (.inr rfl)
  · rw [same.2.2.1]; exact has_ 1 (.inl rfl)
/-- What Bob typed counts there. -/
theorem typed_counts : ∀ y, y ≠ .settle → mayDo alone kitchen typed y := by
  have ⟨un, _, bob⟩ := kitchen_stands
  let k : List Fact := [.record staysThere, .record bobIn]
  have sub : ∀ r, Head k r → r = staysThere ∨ r = bobIn := fun r a => by rcases a.1 with m | ⟨_, _, m⟩ <;> simp [k] at m; exact m
  -- Without the list, and before he typed.
  have e : ∀ q, q ≠ 1 → At kitchen q = At [.record bobIn] q := fun q n =>
    (at_less (x := staysThere) (p := q) fun k => n k.2.symm).trans (at_less (x := typed) (p := q) fun k => n k.2.symm)
  have ti : Timely [.record bobIn] := ⟨id, fun r a n m => by cases List.mem_singleton.mp a.1; exact (by decide : ∀ n ∈ bobIn.told, n < 1) n m⟩
  have same := same_at (c := alone) (h := kitchen) (k := [.record bobIn]) (p := everywhere) (e _ (by decide)) (e _ (by decide))
  have there : ∀ t e, alone.Last [.record bobIn] 1 t → alone.End [.record bobIn] 1 t e → e.has 1 := fun t e' l x => by
    have : ¬ alone.Maybe [.record bobIn] everywhere fun e => ¬ e.has 1 := fun m => by
      rw [← same.2.2.2] at m; obtain ⟨t, l, e, x, n⟩ := m; exact n (certain kitchen_timely bob (un.1 1) l x)
    exact Classical.byContradiction fun n => this (list_same (c := alone) (p := 1) (q := everywhere) rfl (fun h _ => ¬ h 1) ⟨t, l, e', x, n⟩)
  have ⟨now, no⟩ := certain_now ti there
  have pr : (equal alone).Proper [.record bobIn] typed .manage := ⟨rfl, trivial, fun n m => by simp [equal, bobIn, typed, everywhere] at m, fun t a _ _ => by cases List.mem_singleton.mp a.1; exact .head _,
    by decide, fun r a => by rcases a.1 with m | ⟨_, _, m⟩ <;> cases List.mem_singleton.mp m; decide⟩
  have may := equal_cited alone (h := [.record bobIn]) (r := typed) (x := .manage) ti now (fun _ => no) pr rfl
  have mute : ¬ (equal alone).tells [.record bobIn] typed := no_testimony (fun ⟨_, e⟩ => nomatch e) (by decide)
  have may := (((equal_lawful alone).still (fun ⟨_, e⟩ => nomatch e) mute).2.1 typed).1 .manage |>.1.mpr may
  have se : alone.SameEnd [.record typed, .record bobIn] kitchen 1 := list_idle (x := staysThere) (fun n a => by
    have : n = bobIn := by have := a.1.1; simp at this; exact this.elim (fun e => by rw [e] at a; cases a.2) id
    subst this; exact nofun) (by decide)
  have k : alone.Yes kitchen 1 (·.kept typed) := (same_answer se (P := (·.kept typed)) (Q := (·.kept typed)) fun _ _ => ⟨.rfl, fun _ _ => .rfl⟩).1.mpr may
  intro y ne
  have : alone.Yes kitchen 1 (for_ (At kitchen 1) typed y) := yes_mono (fun _ _ => ⟨fun k => by cases y <;> first | exact k | exact .inl k, fun _ _ k => by cases y <;> first | exact k | exact .inl k⟩) k
  cases y <;> first | exact this | exact absurd rfl ne
theorem bobOut_proper {l : List Name} (no : 9 ∉ l) : (equal alone).Proper kitchen (bobOut l) .manage := by
  refine ⟨rfl, trivial, fun n m => ?_, fun t a _ n => ?_, ?_, fun r a => ?_⟩
  · simp [equal, kitchen, bobIn, typed, bobOut, staysThere] at m
  · rcases kitchen_here ⟨.inl a.1, a.2⟩ with rfl | rfl | rfl
    · exact absurd n (by show ¬ (1 = everywhere ∨ 1 = everywhere); decide)
    · exact absurd n (by show ¬ (1 = everywhere ∨ 1 = everywhere); decide)
    · exact .head _
  · intro m; unfold Record.told at m; simp [bobOut, Record.honours, Record.takesIn, Record.speaksOf] at m; exact no m
  · rcases kitchen_here a with rfl | rfl | rfl
    · exact (by decide : staysThere.name ≠ 9 ∧ 9 ∉ staysThere.told)
    · exact (by decide : typed.name ≠ 9 ∧ 9 ∉ typed.told)
    · exact (by decide : bobIn.name ≠ 9 ∧ 9 ∉ bobIn.told)
/-- **An ending of a manager does end something.** Alice puts Bob out. He is out for certain, and so is whatever he says from now on. -/
theorem bob_is_out {l : List Name} (no : 9 ∉ l) (p : Part) : (equal alone).ends (.record (bobOut l) :: kitchen) (bobOut l) 1 p .manage := by
  have ⟨un, al, _⟩ := kitchen_stands
  have hers : ¬ (equal alone).owner kitchen p (some 1) := fun ⟨_, lt, _, x, o⟩ =>
    have none_ := Ecrdt.Equal.start_nobody (w := signed alone (At kitchen p)) (show alone.owner = none from rfl) (· ∈ alone.first)
    Ecrdt.Equal.ends_nobody (Ecrdt.Equal.goes_nobody none_ lt.1) x 1 ((o 1).mpr rfl)
  exact one_ends kitchen_timely (Nat.le_refl 1) (sure_same (p := everywhere) (q := p) kitchen_timely rfl ⟨al, un.1 0⟩) (bobOut_proper no) rfl rfl (show (1 : Nat) ≠ 0 by decide) hers
/-- **She keeps what he typed in the kitchen**, although that is another part, and although nobody who reads what is said about managers is told what it was: her ending names the list that lies there. -/
theorem kitchen_stays : (equal alone).may (.record (bobOut [8]) :: kitchen) typed .add := by
  have heads : ∀ r, Head kitchen r → r.who = 1 → r = typed := fun r a w => by rcases kitchen_here a with rfl | rfl | rfl <;> first | rfl | cases w
  have listed : Lists alone kitchen 1 everywhere staysThere := ⟨⟨.head _, rfl⟩, by decide, rfl, [5], rfl, fun m mm => by
    cases List.mem_singleton.mp mm; exact ⟨typed, ⟨.inl (.tail _ (.head _)), rfl⟩, rfl, rfl, rfl, typed_counts .manage nofun⟩⟩
  have before : (equal alone).may kitchen typed .add := typed_counts .add nofun
  have pr := bobOut_proper (l := [8]) (by simp)
  have spared := equal_spared alone (h := kitchen) (w := 1) (p := everywhere) (x := .manage) (s := bobOut [8]) (l := [8])
  have one : OneHead kitchen := by
    refine ⟨fun r t a b e => ?_, fun _ _ _ _ _ m => by simp [kitchen] at m⟩
    rcases kitchen_here a with rfl | rfl | rfl <;> rcases kitchen_here b with rfl | rfl | rfl <;> first | rfl | cases e
  have due : ∀ n, n ∈ [8] ↔ (equal alone).due kitchen 1 everywhere .manage n := fun n => by
    refine ⟨fun m => ?_, fun d => ?_⟩
    · cases List.mem_singleton.mp m; exact .inr ⟨rfl, staysThere, listed, rfl⟩
    · rcases d with ⟨r, a, rp, _, rw_, _⟩ | ⟨_, d, li, rfl⟩
      · rw [heads r a rw_] at rp; exact absurd rp (by decide)
      · obtain ⟨hd, dp, _, l, b, _⟩ := li
        rcases kitchen_here ⟨.inl hd.1, hd.2⟩ with rfl | rfl | rfl
        · exact .head _
        · cases b
        · exact absurd rfl dp
  have at_ : (equal alone).saidIn everywhere .manage = everywhere := rfl
  have all := spared kitchen_timely one rfl rfl at_ pr (fun _ => kitchen_stands.1) (fun n => (due n).mpr) (fun n m => .inl ((due n).mp m)) fun r a w n _ _ => by
    have := heads r a w; subst this
    exact ⟨staysThere, [5], ⟨.head _, rfl⟩, trivial, fun t v a b y _ => (by rcases kitchen_here ⟨.inl a.1, a.2⟩ with rfl | rfl | rfl <;> cases b <;> (rcases y with y | ⟨_, y⟩ <;> cases y)), rfl, rfl, fun _ => .head _, .inr ⟨rfl, staysThere, listed, rfl⟩⟩
  exact (all.1 typed .add (fun _ => .inl ⟨⟨.tail _ (.head _), rfl⟩, .inl ⟨(fun ⟨_, e⟩ => nomatch e), rfl⟩⟩) fun ⟨g, _, _, hg, _, _, bg, _⟩ => by rcases kitchen_here ⟨.inl hg.1, hg.2⟩ with rfl | rfl | rfl <;> cases bg).mpr before
/-- **Or she throws out all that he did** (RIGHTS-33), although she had heard of it. Before, whatever she had heard of stayed, and nobody could throw it out. -/
theorem kitchen_gone : ∀ y, y ≠ .settle → ¬ (equal alone).may (.record (bobOut []) :: kitchen) typed y := fun y ys k => by
  have out := bob_is_out (l := []) (by simp) 1
  have none_ : ¬ Honoured (.record (bobOut []) :: kitchen) (bobOut []) typed.name := by
    rintro (m | ⟨_, _, _, _, _, _, b, m, _⟩)
    · cases m
    · cases b; cases m
  have no := out.2.2.2.2.2 typed rfl rfl none_
  have give : ∀ g, At (.record (bobOut []) :: kitchen) 1 g → ∀ x t l, g.body ≠ .says (.give 1 x t l) := fun g a x t l b => by
    rcases List.mem_cons.mp a.1.1 with e | m
    · cases e; cases b
    · rcases kitchen_here ⟨.inl m, a.1.2⟩ with rfl | rfl | rfl <;> first | (cases b; done) | exact absurd a.2 (by decide)
  have : alone.Yes (.record (bobOut []) :: kitchen) 1 (for_ (At (.record (bobOut []) :: kitchen) 1) typed y) := by cases y <;> first | exact k | exact absurd rfl ys
  obtain ⟨t, l, e, x, z⟩ := yes_maybe this
  have : e.kept typed ∨ ∃ g t, Gives (At (.record (bobOut []) :: kitchen) 1) e 1 y g t ∧ (g.name ∈ typed.under ∨ typed.name ∈ t) ∧ ∀ d l, Stops (At (.record (bobOut []) :: kitchen) 1) e 1 y d l → (g = d ∨ g.heeds d) ∨ typed.name ∈ l := by
    cases y <;> first | exact z | exact .inl z
  rcases this with k | ⟨g, _, ⟨a, _, _, b⟩, _⟩
  · exact no ⟨t, l, e, x, k⟩
  · exact give g a _ _ _ b
end Ecrdt.One.Equals
