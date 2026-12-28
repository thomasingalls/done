import Table
import Tools
import Change
/-! The tables answer as the model does. -/
namespace Ecrdt.Quick
open Model (on clash wellMade lockOf someAct_iff someRule_iff everyRule_iff concerns_iff covers_iff granted_iff ending_iff lasts_iff stands_iff recalls_iff
  barred_iff out_iff on_iff heard_iff inOrder mem_inOrder verdict)
open Tables (count settle)

/-! ### Lists under keys, and names in order -/

section
variable {κ α : Type} [BEq κ] [Hashable κ] [LawfulBEq κ]
omit [LawfulBEq κ] in
theorem at_empty (k : κ) : Many.at ({} : Many κ α) k = [] := Std.HashMap.getD_empty
theorem at_insert {m : Many κ α} {k j : κ} {l : List α} : Many.at (m.insert k l) j = if k == j then l else m.at j := Std.HashMap.getD_insert
theorem getD_inPlace {m : Std.HashMap κ α} {d : α} {k j : κ} {f : α → α} : (inPlace m d k f).getD j d = if k == j then f (m.getD k d) else m.getD j d := by
  unfold inPlace; rw [Std.HashMap.getD_alter, Option.getD_some, ← Std.HashMap.getD_eq_getD_getElem?]
theorem at_filter {m : Many κ α} {p : κ → Bool} (k : κ) : Many.at (m.filter fun k _ => p k) k = if p k then m.at k else [] := by
  unfold Many.at; rw [Std.HashMap.getD_filter', Std.HashMap.getD_eq_getD_getElem?]; cases m[k]? <;> simp [Option.filter] <;> split <;> rfl
theorem mem_add {m : Many κ α} {x y : α} {k j : κ} : y ∈ (m.add x k).at j ↔ (y = x ∧ j = k) ∨ y ∈ m.at j := by
  unfold Many.add; rw [at_insert]
  by_cases e : k = j
  · subst e; simp
  · rw [ite_eq_right (by simpa using e)]; simp [show ¬ j = k from fun q => e q.symm]
theorem mem_addAll {x y : α} {j : κ} {ks : List κ} : ∀ {m : Many κ α}, y ∈ (m.addAll x ks).at j ↔ (y = x ∧ j ∈ ks) ∨ y ∈ m.at j := by
  unfold Many.addAll
  induction ks with
  | nil => simp
  | cons k ks ih => intro m; rw [List.foldl_cons, ih, mem_add, List.mem_cons, and_or_left]; exact ⟨fun q => by rcases q with q | q | q <;> simp [q], fun q => by rcases q with (q | q) | q <;> simp [q]⟩
/-- An index by what an act names stays one when an act is added. -/
theorem index_add {m : Many κ α} {S : α → Prop} {keys : α → List κ} (x : α) (old : ∀ n y, y ∈ m.at n ↔ S y ∧ n ∈ keys y) :
    ∀ n y, y ∈ (m.addAll x (keys x)).at n ↔ (y = x ∨ S y) ∧ n ∈ keys y := fun n y => by
  rw [mem_addAll, old, or_and_right]; exact or_congr (and_congr_right fun e => by rw [e]) Iff.rfl
end
theorem mem_names_insert {s : Names} {n m : Name} : m ∈ s.insert n ↔ m = n ∨ m ∈ s := by
  rw [Std.TreeSet.mem_insert, Nat.compare_eq_eq]; exact or_congr eq_comm Iff.rfl
theorem mem_names_erase {s : Names} {n m : Name} : m ∈ s.erase n ↔ m ≠ n ∧ m ∈ s := by
  rw [Std.TreeSet.mem_erase, Ne, Nat.compare_eq_eq]; exact and_congr (not_congr eq_comm) Iff.rfl
theorem not_mem_none {n : Name} : ¬ n ∈ (∅ : Names) := Std.TreeSet.not_mem_emptyc
theorem mem_addNames {n : Name} {l : List Name} : ∀ {s : Names}, n ∈ addNames s l ↔ n ∈ s ∨ n ∈ l := by
  unfold addNames
  induction l with
  | nil => simp
  | cons m l ih => intro s; rw [List.foldl_cons, ih, mem_names_insert, List.mem_cons]; exact ⟨fun q => by rcases q with (q | q) | q <;> simp [q], fun q => by rcases q with q | q | q <;> simp [q]⟩
theorem mem_sorted {n : Name} {l : List Name} : n ∈ sorted l ↔ n ∈ l := by
  unfold sorted; rw [Std.TreeSet.mem_toList, mem_addNames, or_iff_right not_mem_none]
theorem names_sorted (s : Names) : s.toList.Pairwise (· < ·) := s.ordered_toList.imp fun q => Nat.compare_eq_lt.mp q
theorem mem_listed {s : Names} {n : Name} : n ∈ s.toList ↔ n ∈ s := Std.TreeSet.mem_toList
/-- Two lists that go up, by whatever puts one thing before another, and that hold the same are the same list. -/
theorem one_order {α : Type} {up : α → α → Prop} (one : ∀ a b, up a b → ¬ up b a) :
    ∀ {a b : List α}, a.Pairwise up → b.Pairwise up → (∀ n, n ∈ a ↔ n ∈ b) → a = b
  | [], [], _, _, _ => rfl
  | [], y :: _, _, _, s => absurd ((s y).mpr List.mem_cons_self) List.not_mem_nil
  | x :: _, [], _, _, s => absurd ((s x).mp List.mem_cons_self) List.not_mem_nil
  | x :: a, y :: b, pa, pb, s => by
    rw [List.pairwise_cons] at pa pb
    have apart : ∀ {n m}, up n m → m ≠ n := fun u e => one _ _ u (e ▸ u)
    have e : x = y := by
      rcases List.mem_cons.mp ((s x).mp List.mem_cons_self) with e | m
      · exact e
      · rcases List.mem_cons.mp ((s y).mpr List.mem_cons_self) with e | m'
        · exact e.symm
        · exact absurd (pb.1 x m) (one _ _ (pa.1 y m'))
    subst e
    rw [one_order one pa.2 pb.2 fun n => ⟨fun m => ?_, fun m => ?_⟩]
    · exact (List.mem_cons.mp ((s n).mp (List.mem_cons_of_mem _ m))).resolve_left (apart (pa.1 n m))
    · exact (List.mem_cons.mp ((s n).mpr (List.mem_cons_of_mem _ m))).resolve_left (apart (pb.1 n m))
theorem same_sorted {a b : List Name} (pa : a.Pairwise (· < ·)) (pb : b.Pairwise (· < ·)) (s : ∀ n, n ∈ a ↔ n ∈ b) : a = b :=
  one_order (fun _ _ => Nat.lt_asymm) pa pb s
theorem listed_eq {s : Names} {l : List Name} (q : ∀ n, n ∈ s ↔ n ∈ l) : s.toList = inOrder l :=
  same_sorted (names_sorted s) (Model.inOrder_sorted l) fun n => by rw [mem_listed, q, mem_inOrder]
theorem sorted_eq (l : List Name) : sorted l = inOrder l := listed_eq fun n => by rw [mem_addNames]; simp
theorem highest_eq {s : Names} {l : List Name} (q : ∀ n, n ∈ s ↔ n ∈ l) : s.max? = l.max? := by
  cases e : l.max? with
  | none => rw [List.max?_eq_none_iff] at e; subst e
            rw [Std.TreeSet.max?_eq_none_iff, Std.TreeSet.isEmpty_iff_forall_not_mem]; exact fun n m => List.not_mem_nil ((q n).mp m)
  | some m =>
    have ⟨i, top⟩ := Model.highest.mp e
    rw [Std.TreeSet.max?_eq_some_iff_mem_and_forall]
    exact ⟨(q m).mpr i, fun k hk => by rw [Nat.isLE_compare]; exact top k ((q k).mp hk)⟩

/-! ### One right -/

/-- What is known of one right, in terms of which rules are here. For `Ruled h` the last line says `Ending h`. -/
structure RightOf (R : Rule → Prop) (w : Who) (p : Part) (k : Kind) (a : Right) : Prop where
  yes : ∀ q, q ∈ a.yes ↔ ∃ r, q = hold r ∧ R r ∧ About r w p k ∧ r.allow = true
  no : ∀ q, q ∈ a.no ↔ ∃ r, q = hold r ∧ R r ∧ About r w p k ∧ r.allow = false
  ends : ∀ q, q ∈ a.ends ↔ ∃ d, q = hold d ∧ R d ∧ About d w p k ∧ d.allow = false ∧ ∀ c, R c → About c w p k → c.allow = false → d.name ∉ c.heard
theorem hold_known {r : Rule} {n : Name} : (hold r).known.contains n = r.known.contains n := Std.HashSet.contains_ofList
theorem hold_heard {r : Rule} {n : Name} : (hold r).heard.contains n = r.heard.contains n := Std.HashSet.contains_ofList
theorem RightOf.of {R w p k yes no} (a : ∀ q, q ∈ yes ↔ ∃ r, q = hold r ∧ R r ∧ About r w p k ∧ r.allow = true)
    (b : ∀ q, q ∈ no ↔ ∃ r, q = hold r ∧ R r ∧ About r w p k ∧ r.allow = false) : RightOf R w p k (.of yes no) := by
  refine ⟨a, b, fun q => ?_⟩
  simp only [Right.of, List.mem_filter, List.all_eq_true, b]
  constructor
  · rintro ⟨⟨d, rfl, rd, ab, al⟩, all⟩
    refine ⟨d, rfl, rd, ab, al, fun c rc ac nc m => ?_⟩
    have := all _ ⟨c, rfl, rc, ac, nc⟩
    rw [hold_heard, Bool.not_eq_true', ← Bool.not_eq_true, List.contains_iff_mem] at this; exact this m
  · rintro ⟨d, rfl, rd, ab, al, all⟩
    refine ⟨⟨d, rfl, rd, ab, al⟩, ?_⟩
    rintro _ ⟨c, rfl, rc, ac, nc⟩
    rw [hold_heard, Bool.not_eq_true', ← Bool.not_eq_true, List.contains_iff_mem]; exact all c rc ac nc
theorem RightOf.none {R : Rule → Prop} {w p k} (no : ∀ r, R r → ¬ About r w p k) : RightOf R w p k {} :=
  ⟨fun q => by simpa using fun r _ hr ab => absurd ab (no r hr), fun q => by simpa using fun r _ hr ab => absurd ab (no r hr),
    fun q => by simpa using fun r _ hr ab => absurd ab (no r hr)⟩
/-- A rule about something else changes nothing here. -/
theorem RightOf.skip {R w p k a} (o : RightOf R w p k a) {r : Rule} (off : ¬ About r w p k) : RightOf (fun s => s = r ∨ R s) w p k a := by
  have only : ∀ s, (s = r ∨ R s) ∧ About s w p k ↔ R s ∧ About s w p k := fun s =>
    ⟨fun q => ⟨q.1.resolve_left fun e => off (e ▸ q.2), q.2⟩, fun q => ⟨.inr q.1, q.2⟩⟩
  refine ⟨fun q => ?_, fun q => ?_, fun q => ?_⟩
  · rw [o.yes]; exact exists_congr fun s => and_congr_right fun _ => by rw [← and_assoc, ← and_assoc, only]
  · rw [o.no]; exact exists_congr fun s => and_congr_right fun _ => by rw [← and_assoc, ← and_assoc, only]
  · rw [o.ends]
    exact exists_congr fun s => and_congr_right fun _ => ⟨fun ⟨a, b, c, d⟩ => ⟨.inr a, b, c, fun x rx ax => d x ((only x).mp ⟨rx, ax⟩).1 ax⟩,
      fun ⟨a, b, c, d⟩ => ⟨((only s).mp ⟨a, b⟩).1, b, c, fun x rx => d x (.inr rx)⟩⟩
theorem RightOf.add {R w p k a} (o : RightOf R w p k a) {r : Rule} (ab : About r w p k) : RightOf (fun s => s = r ∨ R s) w p k (a.add (hold r)) := by
  have grow : ∀ {l : List Held} {b}, r.allow = b → (∀ q, q ∈ l ↔ ∃ s, q = hold s ∧ R s ∧ About s w p k ∧ s.allow = b) →
      ∀ q, q ∈ hold r :: l ↔ ∃ s, q = hold s ∧ (s = r ∨ R s) ∧ About s w p k ∧ s.allow = b := fun e old q => by
    rw [List.mem_cons, old]
    exact ⟨fun m => m.elim (fun e' => ⟨r, e', .inl rfl, ab, e⟩) fun ⟨s, a, b, c⟩ => ⟨s, a, .inr b, c⟩,
      fun ⟨s, a, b, c⟩ => b.elim (fun e' => .inl (e' ▸ a)) fun b => .inr ⟨s, a, b, c⟩⟩
  have keep : ∀ {l : List Held} {b}, r.allow = !b → (∀ q, q ∈ l ↔ ∃ s, q = hold s ∧ R s ∧ About s w p k ∧ s.allow = b) →
      ∀ q, q ∈ l ↔ ∃ s, q = hold s ∧ (s = r ∨ R s) ∧ About s w p k ∧ s.allow = b := fun {l b} e old q => by
    rw [old]
    exact ⟨fun ⟨s, a, b, c⟩ => ⟨s, a, .inr b, c⟩, fun ⟨s, a, b', c⟩ => ⟨s, a, b'.resolve_left fun e' => (by have := c.2; rw [e', e] at this; cases b <;> cases this), c⟩⟩
  unfold Right.add; rw [show (hold r).rule = r from rfl]
  split
  · rename_i y
    refine ⟨grow y o.yes, keep y o.no, fun q => ?_⟩
    rw [show q ∈ ({ a with yes := hold r :: a.yes } : Right).ends ↔ q ∈ a.ends from Iff.rfl, o.ends]
    constructor
    · rintro ⟨d, e, rd, ad, al, all⟩
      exact ⟨d, e, .inr rd, ad, al, fun c rc ac nc => rc.elim (fun e' => by rw [e', y] at nc; cases nc) fun rc => all c rc ac nc⟩
    · rintro ⟨d, e, rd, ad, al, all⟩
      exact ⟨d, e, rd.resolve_left fun e' => (by rw [e', y] at al; cases al), ad, al, fun c rc => all c (.inr rc)⟩
  · rename_i y
    have y : r.allow = false := by simpa using y
    refine ⟨keep y o.yes, grow y o.no, fun q => ?_⟩
    have left : q ∈ a.ends.filter (fun d => !(hold r).heard.contains d.rule.name) ↔ ∃ d, q = hold d ∧ (R d ∧ About d w p k ∧ d.allow = false ∧
        ∀ c, R c → About c w p k → c.allow = false → d.name ∉ c.heard) ∧ d.name ∉ r.heard := by
      rw [List.mem_filter, o.ends, Bool.not_eq_true', ← Bool.not_eq_true, hold_heard, List.contains_iff_mem]
      exact ⟨fun ⟨⟨d, e, s⟩, n⟩ => ⟨d, e, s, by rw [e] at n; exact n⟩, fun ⟨d, e, s, n⟩ => ⟨⟨d, e, s⟩, by rw [e]; exact n⟩⟩
    have taken : (a.no.any fun c => c.heard.contains r.name) = true ↔ ∃ c, R c ∧ About c w p k ∧ c.allow = false ∧ r.name ∈ c.heard := by
      rw [List.any_eq_true]; simp only [o.no]
      exact ⟨fun ⟨_, ⟨c, e, s⟩, m⟩ => ⟨c, s.1, s.2.1, s.2.2, by rw [e, hold_heard, List.contains_iff_mem] at m; exact m⟩,
        fun ⟨c, a, b, d, m⟩ => ⟨_, ⟨c, rfl, a, b, d⟩, by rw [hold_heard, List.contains_iff_mem]; exact m⟩⟩
    have old : q ∈ a.ends.filter (fun d => !(hold r).heard.contains d.rule.name) → ∃ d, q = hold d ∧ (d = r ∨ R d) ∧ About d w p k ∧ d.allow = false ∧
        ∀ c, c = r ∨ R c → About c w p k → c.allow = false → d.name ∉ c.heard := fun m =>
      have ⟨d, e, ⟨rd, ad, nd, all⟩, no⟩ := left.mp m
      ⟨d, e, .inr rd, ad, nd, fun c rc ac nc => rc.elim (fun e => e ▸ no) fun rc => all c rc ac nc⟩
    dsimp only
    split
    · rename_i t
      refine ⟨old, fun ⟨d, e, rd, ad, nd, all⟩ => left.mpr ⟨d, e, ⟨rd.resolve_left fun e => ?_, ad, nd, fun c rc => all c (.inr rc)⟩, all r (.inl rfl) ab y⟩⟩
      obtain ⟨c, rc, ac, nc, m⟩ := taken.mp t; exact all c (.inr rc) ac nc (e ▸ m)
    · rename_i t
      rw [List.mem_cons]
      constructor
      · rintro (e | m)
        · exact ⟨r, e, .inl rfl, ab, y, fun c rc ac nc m => rc.elim (fun e => Nat.lt_irrefl _ (ab.1.2.2 _ (e ▸ m))) fun rc => t (taken.mpr ⟨c, rc, ac, nc, m⟩)⟩
        · exact old m
      · rintro ⟨d, e, rd, ad, nd, all⟩
        exact rd.elim (fun e' => .inl (e' ▸ e)) fun rd => .inr (left.mpr ⟨d, e, ⟨rd, ad, nd, fun c rc => all c (.inr rc)⟩, all r (.inl rfl) ab y⟩)

section
variable {h : List Fact} {w : Who} {p : Part} {k : Kind} {a : Right} (o : RightOf (Ruled h) w p k a)
include o
theorem any_yes {f : Held → Bool} {P : Rule → Prop} (e : ∀ r, f (hold r) = true ↔ P r) :
    a.yes.any f = true ↔ ∃ r, Ruled h r ∧ About r w p k ∧ r.allow = true ∧ P r := by
  rw [List.any_eq_true]; simp only [o.yes]
  exact ⟨fun ⟨_, ⟨r, q, s⟩, t⟩ => ⟨r, s.1, s.2.1, s.2.2, (e r).mp (q ▸ t)⟩, fun ⟨r, x, y, z, t⟩ => ⟨_, ⟨r, rfl, x, y, z⟩, (e r).mpr t⟩⟩
omit o in
theorem cover_iff {r : Rule} {n : Cited} : (hold r).covers n = true ↔ Covers r n := by
  rw [← covers_iff]; unfold Held.covers Model.covers; simp only [hold_known]; exact Iff.rfl
theorem last_iff {r : Rule} {n : Cited} : a.lasts n (hold r) = true ↔ ∀ d, Ending h w p k d → d.name ∈ r.heard ∨ ∃ c, n = some c ∧ c.act ∈ d.known := by
  unfold Right.lasts; rw [List.all_eq_true]
  have each : ∀ d : Rule, ((hold r).heard.contains (hold d).rule.name || n.any fun c => (hold d).known.contains c.act) = true ↔
      d.name ∈ r.heard ∨ ∃ c, n = some c ∧ c.act ∈ d.known := fun d => by
    simp only [Bool.or_eq_true, hold_heard, hold_known, List.contains_iff_mem, Option.any_eq_true, show (hold d).rule.name = d.name from rfl]
  constructor
  · intro all d hd; exact (each d).mp (all _ ((o.ends _).mpr ⟨d, rfl, hd⟩))
  · intro all q hq; obtain ⟨d, rfl, hd⟩ := (o.ends q).mp hq; exact (each d).mpr (all d hd)
theorem granted_eq (n) : (w == founder || a.granted n) = Model.granted h w p k n := by
  rw [Bool.eq_iff_iff, granted_iff, Bool.or_eq_true, beq_iff_eq, Right.granted, any_yes o fun r => cover_iff]; exact Iff.rfl
theorem stands_eq (n) : (w == founder || a.stands n) = Model.stands h w p k n := by
  rw [Bool.eq_iff_iff, stands_iff, Bool.or_eq_true, beq_iff_eq, Right.stands,
    any_yes o fun r => by rw [Bool.and_eq_true, cover_iff, last_iff o]]; exact Iff.rfl
theorem recalls_eq (n) (e : k = .read) : (w == founder || a.recalls n) = Model.recalls h w p n := by
  subst e
  rw [Bool.eq_iff_iff, recalls_iff, Bool.or_eq_true, beq_iff_eq, Right.recalls,
    any_yes o fun r => by rw [Bool.and_eq_true, Bool.and_eq_true, cover_iff, last_iff o]]
  exact or_congr Iff.rfl (exists_congr fun r => ⟨fun ⟨a, b, c, ⟨d, e⟩, f⟩ => ⟨⟨a, b, c, e, f⟩, d⟩, fun ⟨⟨a, b, c, e, f⟩, d⟩ => ⟨a, b, c, ⟨d, e⟩, f⟩⟩)
theorem ended_iff (n) : a.ended n = true ↔ ∃ d, Ending h w p k d ∧ ∀ c, n = some c → c.act ∉ d.known := by
  unfold Right.ended; rw [List.any_eq_true]; simp only [o.ends]
  have each : ∀ d : Rule, (n.all fun c => !(hold d).known.contains c.act) = true ↔ ∀ c, n = some c → c.act ∉ d.known := fun d => by
    simp only [hold_known]; cases n <;> simp
  exact ⟨fun ⟨_, ⟨d, q, s⟩, t⟩ => ⟨d, s, (each d).mp (q ▸ t)⟩, fun ⟨d, s, t⟩ => ⟨_, ⟨d, rfl, s⟩, (each d).mpr t⟩⟩
end

/-! ### Judging one act -/

/-- What a view shows is what the evidence `h` says. -/
structure Sees (v : View) (h : List Fact) : Prop where
  act : ∀ n p, v.act n p = Model.someAct h fun x => x.name == n && p x
  right : ∀ w p k, RightOf (Ruled h) w p k (v.right w p k)
  arrived : ∀ w p n, v.arrived w p n = Model.arrived h w p n
section
variable {v : View} {h : List Fact} (s : Sees v h)
include s
theorem Sees.granted (w p k n) : v.granted w p k n = Model.granted h w p k n := granted_eq (s.right w p k) n
theorem Sees.stands (w p k n) : v.stands w p k n = Model.stands h w p k n := stands_eq (s.right w p k) n
theorem Sees.recalls (w p n) : v.recalls w p n = Model.recalls h w p n := recalls_eq (s.right w p .read) n rfl
theorem Sees.barred (w p k n) : v.barred w p k n = Model.barred h w p k n := by
  unfold View.barred Model.barred
  rw [s.granted, show v.arrived w p = Model.arrived h w p from funext (s.arrived w p)]
  congr 1
  rw [Bool.eq_iff_iff, ended_iff (s.right w p k), someRule_iff]
  refine exists_congr fun d => ?_
  rw [Bool.and_eq_true, ← and_assoc, ending_iff]; exact and_congr_right fun _ => by cases n <;> simp
theorem Sees.out (e k) : v.out e k = Model.out h e k := by
  cases k <;> unfold View.out Model.out <;> simp only [s.barred, s.stands, s.recalls]
theorem Sees.known (n) : v.known n = Model.known h n := by
  unfold View.known Model.known; rw [s.act]; simp only [Bool.and_true]
theorem Sees.any (l : List Name) (p) : (l.any fun n => v.act n p) = Model.someAct h fun x => l.contains x.name && p x := by
  rw [Bool.eq_iff_iff, List.any_eq_true, someAct_iff]; simp only [s.act, someAct_iff, Bool.and_eq_true, beq_iff_eq, List.contains_iff_mem]
  exact ⟨fun ⟨n, m, x, sx, e, q⟩ => ⟨x, sx, e ▸ m, q⟩, fun ⟨x, sx, m, q⟩ => ⟨_, m, x, sx, rfl, q⟩⟩
theorem Sees.crosses (e) : v.crosses e = Model.crosses h e := by
  unfold View.crosses Model.crosses
  rw [s.any, Bool.eq_iff_iff, Bool.or_eq_true, Option.any_eq_true, someAct_iff, someAct_iff]
  simp only [s.act, someAct_iff, Bool.or_eq_true, Bool.and_eq_true, beq_iff_eq]
  constructor
  · rintro (⟨x, sx, q⟩ | ⟨n, u, x, sx, e', q⟩)
    · exact ⟨x, sx, .inl q⟩
    · exact ⟨x, sx, .inr ⟨e' ▸ u, q⟩⟩
  · rintro ⟨x, sx, q | ⟨u, q⟩⟩
    · exact .inl ⟨x, sx, q⟩
    · exact .inr ⟨_, u, x, sx, rfl, q⟩
theorem Sees.peeks (e) : v.peeks e = Model.peeks h e := by unfold View.peeks Model.peeks; rw [s.any, s.recalls]
end

/-- One step of the model, whatever is said about the acts that this one needs. -/
def step (h : List Fact) (ok bad : Name → Bool) (e : Edit) : Verdict :=
  if e.doc != home then .refused .elsewhere
  else if !wellMade e then .refused .malformed
  else if Model.crosses h e then .refused .falseClaim
  else if Model.out h e .write then .refused .notAllowed
  else if e.needs.any fun n => bad n && !ok n then .refused .restsOnRefused
  else if !Model.granted h e.author e.part .write e.cited || Model.peeks h e then .waiting .noPermissionYet
  else if e.covers.all (Model.known h) && e.needs.all ok then .accepted
  else .waiting .missing
theorem Sees.next {v : View} {h : List Fact} (s : Sees v h) (ok bad) (e) : next v ok bad e = step h ok bad e := by
  unfold Quick.next step; rw [s.crosses, s.out, s.granted, s.peeks, show v.known = Model.known h from funext s.known]
/-- Only an act that is well made asks about others, and then only about those that it needs. -/
theorem step_only {h ok bad ok' bad'} {e : Edit} (q : wellMade e = true → ∀ n ∈ e.needs, ok n = ok' n ∧ bad n = bad' n) :
    step h ok bad e = step h ok' bad' e := by
  unfold step
  by_cases wm : wellMade e = true
  · have q := q wm
    have a : (e.needs.any fun n => bad n && !ok n) = e.needs.any fun n => bad' n && !ok' n := by
      rw [Bool.eq_iff_iff, List.any_eq_true, List.any_eq_true]
      exact exists_congr fun n => and_congr_right fun m => by rw [(q n m).1, (q n m).2]
    have b : e.needs.all ok = e.needs.all ok' := by
      rw [Bool.eq_iff_iff, List.all_eq_true, List.all_eq_true]; exact forall_congr' fun n => forall_congr' fun m => by rw [(q n m).1]
    rw [a, b]
  · rw [show (!wellMade e) = true by simpa using wm]; rfl
/-- An act of this name counts, or one is refused, going by the whole model. -/
def okAt (h : List Fact) (n : Name) : Bool := Model.someAct h fun x => x.name == n && verdict h x == .accepted
def badAt (h : List Fact) (n : Name) : Bool := Model.someAct h fun x => x.name == n && (verdict h x).isRefused
theorem backwards {e : Edit} (wm : wellMade e = true) : ∀ n ∈ e.names, n < e.name := by
  unfold wellMade at wm; simp only [Bool.and_eq_true, List.all_eq_true, decide_eq_true_eq] at wm; exact wm.1.1.1.1
theorem any_act {h : List Fact} {p q : Edit → Bool} (e : ∀ x, Said h x → p x = q x) : Model.someAct h p = Model.someAct h q := by
  rw [Bool.eq_iff_iff, someAct_iff, someAct_iff]; exact exists_congr fun x => and_congr_right fun s => by rw [e x s]
theorem on_name {x : Edit} {n : Name} {a b : Bool} (e : x.name = n → a = b) : (x.name == n && a) = (x.name == n && b) := by
  by_cases q : x.name = n
  · rw [e q]
  · rw [show (x.name == n) = false by simpa using q]; rfl
/-- The model does not mind being given more steps than it needs. -/
theorem judge_enough (h : List Fact) : ∀ m e, e.name < m → ∀ k, e.name < k → Model.judge k h e = verdict h e := by
  intro m
  induction m with
  | zero => intro e lt; exact absurd lt (Nat.not_lt_zero _)
  | succ m ih =>
    intro e lt k lk
    obtain ⟨k, rfl⟩ : ∃ j, k = j + 1 := ⟨k - 1, (Nat.succ_pred_eq_of_pos (Nat.zero_lt_of_lt lk)).symm⟩
    refine step_only (h := h) (ok := fun n => Model.someAct h fun x => x.name == n && Model.judge k h x == .accepted)
      (bad := fun n => Model.someAct h fun x => x.name == n && (Model.judge k h x).isRefused)
      (ok' := fun n => Model.someAct h fun x => x.name == n && Model.judge e.name h x == .accepted)
      (bad' := fun n => Model.someAct h fun x => x.name == n && (Model.judge e.name h x).isRefused) fun wm n hn => ?_
    have lt' := backwards wm n (needs_names hn)
    have same : ∀ x : Edit, x.name = n → Model.judge k h x = Model.judge e.name h x := fun x nx => by
      subst nx
      rw [ih x (Nat.lt_of_lt_of_le lt' (Nat.le_of_lt_succ lt)) k (Nat.lt_of_lt_of_le lt' (Nat.le_of_lt_succ lk)),
        ih x (Nat.lt_of_lt_of_le lt' (Nat.le_of_lt_succ lt)) e.name lt']
    exact ⟨any_act fun x _ => on_name fun nx => by rw [same x nx], any_act fun x _ => on_name fun nx => by rw [same x nx]⟩
/-- So one step from the verdicts on what an act needs is the verdict on it. -/
theorem verdict_step (h : List Fact) (e : Edit) : verdict h e = step h (okAt h) (badAt h) e := by
  refine step_only (h := h) (ok := fun n => Model.someAct h fun x => x.name == n && Model.judge e.name h x == .accepted)
    (bad := fun n => Model.someAct h fun x => x.name == n && (Model.judge e.name h x).isRefused) fun wm n hn => ?_
  have lt := backwards wm n (needs_names hn)
  have same : ∀ x : Edit, x.name = n → Model.judge e.name h x = verdict h x := fun x nx => judge_enough h _ x (Nat.lt_succ_self _) _ (nx ▸ lt)
  exact ⟨any_act fun x _ => on_name fun nx => by rw [same x nx], any_act fun x _ => on_name fun nx => by rw [same x nx]⟩

/-! ### What the tables hold, apart from the verdicts

    `S` says which acts are here, and `R` which rules. -/

structure ActsIn (S : Edit → Prop) (t : Tables) : Prop where
  acts : ∀ n x, x ∈ (t.acts.at n).map (·.1) ↔ S x ∧ x.name = n
  single : ∀ n, ((t.acts.at n).map (·.1)).Nodup
  needers : ∀ n x, x ∈ t.needers.at n ↔ S x ∧ n ∈ x.needs
  coverers : ∀ n x, x ∈ t.coverers.at n ↔ S x ∧ n ∈ x.covers
  hiders : ∀ n x, x ∈ t.hiders.at n ↔ S x ∧ n ∈ x.hides
  erasers : ∀ n x, x ∈ t.erasers.at n ↔ S x ∧ n ∈ x.erases
  reversers : ∀ n x, x ∈ t.reversers.at n ↔ S x ∧ n ∈ x.reverses
  returners : ∀ n x, x ∈ t.returners.at n ↔ S x ∧ n ∈ x.returns
  citers : ∀ n x, x ∈ t.citers.at n ↔ S x ∧ n ∈ x.permits
  theirs : ∀ n x, x ∈ t.theirs.at n ↔ S x ∧ n = (x.author, x.part)
  erasures : ∀ x, x ∈ t.erasures ↔ S x ∧ x.erases ≠ [] ∧ wellMade x = true
  cutters : ∀ n x, x ∈ t.cutters.at n ↔ S x ∧ x.hides ≠ [] ∧ n = (x.author, x.part)
  leaning : ∀ x, x ∈ t.leaning ↔ S x ∧ x.hides ≠ [] ∧ x.needs ≠ []
  top : ∀ x, S x → x.name ≤ t.top
  twice : t.twice = false ↔ ∀ x y, S x → S y → x.name = y.name → x = y
  counting : ∀ p n, n ∈ t.counting.getD p ∅ ↔ ∃ x, (x, Verdict.accepted) ∈ t.acts.at n ∧ x.part = p
structure RulesIn (R : Rule → Prop) (t : Tables) : Prop where
  rules : ∀ n r, r ∈ t.rules.at n ↔ R r ∧ r.On r.part ∧ r.name = n
  rights : ∀ w p k, RightOf R w p k (t.right w p k)
  refused : ∀ p w, w ∈ t.refused.at p ↔ (t.right w p .write).no ≠ []
  news : ∀ p n, n ∈ t.news.getD p ∅ ↔ ∃ r, R r ∧ r.On p ∧ r.name = n
  said : ∀ n q, q ∈ t.said.at n ↔ ∃ r, q = hold r ∧ R r ∧ n = (r.by_, r.who, r.part)
  clashing : ∀ w, w ∈ t.clashing ↔ ∃ r d, R r ∧ R d ∧ r.by_ = w ∧ clash r d = true
/-- Whatever is lacking now was lacking when the act or the rule came that mentions it. -/
structure Lacks (S : Edit → Prop) (R : Rule → Prop) (t : Tables) : Prop where
  act : ∀ n x, x ∈ t.lacking.at n → S x
  acts : ∀ n x, S x → (x.after = some n ∨ n ∈ x.names) ∧ (∀ y, S y → y.name ≠ n) ∨ n ∈ x.heard ∧ (∀ r, R r → r.On x.part → r.name ≠ n) → x ∈ t.lacking.at n
  rule : ∀ n r, r ∈ t.lackingRule.at n → R r ∧ r.On r.part ∧ n ∈ r.heard
  rules : ∀ n r, R r → r.On r.part → n ∈ r.heard → (∀ d, R d → d.On r.part → d.name ≠ n) → r ∈ t.lackingRule.at n
/-- Everything is written down where it should be. Nothing is said yet about the verdicts. -/
structure Filed (t : Tables) (h : List Fact) : Prop where
  log : t.log.toList = h.eraseDups
  here : ∀ f, f ∈ t.here ↔ f ∈ h
  acts : ActsIn (Said h) t
  rules : RulesIn (Ruled h) t
  lacks : Lacks (Said h) (Ruled h) t
  contents : ∀ n l q, q ∈ t.contents.at (n, l) ↔ lockOf q.1 q.2 = l ∧ Fact.content n q.1 q.2 ∈ h
  strange : ∀ p x, x ∈ t.strange.at p ↔ Newer h x ∧ x.part = p

theorem Filed.empty : Filed {} [] := by
  have s : ∀ x, ¬ Said [] x := fun x q => by cases q.1
  have r : ∀ x, ¬ Ruled [] x := fun x q => by cases q.1
  constructor
  · rfl
  · simp
  · constructor <;> intros <;> first | exact absurd ‹_› (s _) | simp [s, at_empty]
  · have none : ∀ w p k, ({} : Tables).right w p k = {} := fun _ _ _ => Std.HashMap.getD_empty
    refine ⟨?_, fun w p k => ?_, ?_, ?_, ?_, ?_⟩
    · intros; simp [r, at_empty]
    · rw [none]; exact .none fun x q => absurd q (r x)
    · intros; rw [none]; simp [at_empty]
    all_goals intros; simp [r, at_empty]
  · constructor <;> intros <;> simp_all [at_empty]
  · intros; simp [at_empty]
  · intros; simp [at_empty, Newer]

section
variable {S : Edit → Prop} {R : Rule → Prop} {t : Tables}
theorem act_iff (a : ActsIn S t) {n : Name} {p : Edit → Bool} : t.act n p = true ↔ ∃ x, S x ∧ x.name = n ∧ p x = true := by
  unfold Tables.act
  rw [show (t.acts.at n).any (fun q => p q.1) = ((t.acts.at n).map (·.1)).any p by rw [List.any_map]; rfl, List.any_eq_true]
  simp only [a.acts, and_assoc]
theorem tells_heard (a : RulesIn R t) {p n} : t.heard p n = true ↔ ∃ r, R r ∧ r.On p ∧ r.name = n := by
  unfold Tables.heard; rw [List.any_eq_true]; simp only [a.rules, beq_iff_eq]
  exact ⟨fun ⟨r, ⟨x, y, z⟩, e⟩ => ⟨r, x, e ▸ y, z⟩, fun ⟨r, x, y, z⟩ => ⟨r, ⟨x, y.2.1.symm ▸ y, z⟩, y.2.1⟩⟩
theorem ActsIn.file (a : ActsIn S t) (x : Edit) (new : ¬ S x) : ActsIn (fun y => y = x ∨ S y) (t.fileAct x) where
  acts n y := by
    show y ∈ ((t.acts.add (x, .waiting .missing) x.name).at n).map (·.1) ↔ _
    have old := a.acts n y
    simp only [List.mem_map, mem_add, or_and_right, exists_or] at old ⊢
    rw [old]
    refine or_congr ⟨?_, ?_⟩ Iff.rfl
    · rintro ⟨_, ⟨rfl, e⟩, rfl⟩; exact ⟨rfl, e.symm⟩
    · rintro ⟨rfl, e⟩; exact ⟨_, ⟨rfl, e.symm⟩, rfl⟩
  single n := by
    show ((Many.at (t.acts.insert x.name _) n).map (·.1)).Nodup
    rw [at_insert]; split
    · rename_i e; rw [beq_iff_eq] at e; subst e
      exact List.nodup_cons.mpr ⟨fun m => new ((a.acts _ x).mp m).1, a.single _⟩
    · exact a.single n
  needers := index_add x a.needers
  coverers := index_add x a.coverers
  hiders := index_add x a.hiders
  erasers := index_add x a.erasers
  reversers := index_add x a.reversers
  returners := index_add x a.returners
  citers := index_add x a.citers
  theirs n y := by
    show y ∈ (t.theirs.add x _).at n ↔ _
    rw [mem_add, a.theirs, or_and_right]; exact or_congr (and_congr_right fun e => by rw [e]) Iff.rfl
  erasures y := by
    show y ∈ (if _ then t.erasures else x :: t.erasures) ↔ _
    have old := a.erasures y
    split
    · rename_i no
      rw [old, or_and_right]; refine (or_iff_right ?_).symm
      rintro ⟨rfl, ne, wm⟩; rw [wm] at no; simp [ne] at no
    · rename_i yes
      rw [List.mem_cons, old, or_and_right]; refine or_congr ⟨fun e => ⟨e, ?_⟩, And.left⟩ Iff.rfl
      rw [Bool.or_eq_true, not_or, List.isEmpty_iff] at yes; exact e ▸ ⟨yes.1, by simpa using yes.2⟩
  cutters n y := by
    show y ∈ (if _ then t.cutters else t.cutters.add x (x.author, x.part)).at n ↔ _
    have old := a.cutters n y
    split
    · rename_i no; rw [List.isEmpty_iff] at no
      rw [old, or_and_right]; exact (or_iff_right fun ⟨e, ne, _⟩ => ne (e ▸ no)).symm
    · rename_i yes; rw [List.isEmpty_iff] at yes
      rw [mem_add, old, or_and_right]; exact or_congr (and_congr_right fun e => by subst e; simp [yes]) Iff.rfl
  leaning y := by
    show y ∈ (if _ then t.leaning else x :: t.leaning) ↔ _
    have old := a.leaning y
    split
    · rename_i no
      rw [old, or_and_right]; refine (or_iff_right ?_).symm
      rintro ⟨rfl, a, b⟩; simp [a, b] at no
    · rename_i yes
      rw [Bool.or_eq_true, not_or, List.isEmpty_iff, List.isEmpty_iff] at yes
      rw [List.mem_cons, old, or_and_right]; exact or_congr ⟨fun e => ⟨e, e ▸ yes⟩, And.left⟩ Iff.rfl
  top y sy := sy.elim (fun e => e ▸ Nat.le_max_right _ _) fun sy => Nat.le_trans (a.top y sy) (Nat.le_max_left _ _)
  twice := by
    simp only [Tables.fileAct, Bool.or_eq_false_iff, Bool.not_eq_false', List.isEmpty_iff, a.twice]
    have none : t.acts.at x.name = [] ↔ ∀ w, S w → w.name ≠ x.name := by
      constructor
      · intro e w sw q; have m := (a.acts _ w).mpr ⟨sw, q⟩; rw [e] at m; cases m
      · intro all; cases e : t.acts.at x.name with
        | nil => rfl
        | cons q l => have := (a.acts x.name q.1).mp (by rw [e]; exact List.mem_cons_self); exact absurd this.2 (all _ this.1)
    rw [none]
    constructor
    · rintro ⟨one, free⟩ y z (rfl | sy) (rfl | sz) e
      · rfl
      · exact absurd e.symm (free z sz)
      · exact absurd e (free y sy)
      · exact one y z sy sz e
    · exact fun one => ⟨fun y z sy sz => one y z (.inr sy) (.inr sz), fun w sw e => new (one w x (.inr sw) (.inl rfl) e ▸ sw)⟩
  counting p n := by
    show n ∈ t.counting.getD p ∅ ↔ ∃ y, (y, _) ∈ (t.acts.add (x, .waiting .missing) x.name).at n ∧ _
    rw [a.counting]; refine exists_congr fun y => and_congr_left fun _ => ?_
    rw [mem_add]; exact (or_iff_right fun q => by cases q.1).symm
theorem RulesIn.file (a : RulesIn R t) {r : Rule} : RulesIn (fun s => s = r ∨ R s) (if on r r.part then (t.fileSaid (hold r)).fileRule (hold r) else t.fileSaid (hold r)) := by
  have old : ∀ w, w ∈ (t.fileSaid (hold r)).clashing ↔ ∃ s d, (s = r ∨ R s) ∧ (d = r ∨ R d) ∧ s.by_ = w ∧ clash s d = true := fun w => by
    have flip : ∀ {s d : Rule}, clash s d = true → clash d s = true := fun {s d} q => by
      unfold clash at *; simp only [Bool.and_eq_true, beq_iff_eq, bne_iff_ne] at *
      obtain ⟨⟨⟨⟨⟨⟨a, b⟩, c⟩, d⟩, e⟩, f⟩, g⟩ := q; exact ⟨⟨⟨⟨⟨⟨a.symm, b.symm⟩, c.symm⟩, d.symm⟩, Ne.symm e⟩, g⟩, f⟩
    have same : ∀ {s d : Rule}, clash s d = true → (s.by_, s.who, s.part) = (d.by_, d.who, d.part) := fun {s d} q => by
      unfold clash at q; simp only [Bool.and_eq_true, beq_iff_eq] at q; rw [q.1.1.1.1.1.1, q.1.1.1.1.1.2, q.1.1.1.1.2]
    have now : (t.said.at (r.by_, r.who, r.part)).any (hold r).clash = true ↔ ∃ d, R d ∧ clash r d = true := by
      have sets : ∀ d, (hold r).clash (hold d) = clash r d := fun d => by unfold Held.clash clash; rw [hold_heard, hold_heard]; rfl
      rw [List.any_eq_true]; simp only [a.said]
      exact ⟨fun ⟨_, ⟨d, e, q⟩, c⟩ => ⟨d, q.1, by rw [← sets, ← e]; exact c⟩, fun ⟨d, q, c⟩ => ⟨_, ⟨d, rfl, q, same c⟩, by rw [sets]; exact c⟩⟩
    have no : ¬ clash r r = true := fun q => by simp [clash] at q
    show w ∈ (if _ then t.clashing.insert r.by_ else t.clashing) ↔ _
    have grow : w ∈ t.clashing → ∃ s d, (s = r ∨ R s) ∧ (d = r ∨ R d) ∧ s.by_ = w ∧ clash s d = true := fun m => by
      obtain ⟨s, d, x, y, z⟩ := (a.clashing w).mp m; exact ⟨s, d, .inr x, .inr y, z⟩
    split
    · rename_i c
      rw [Std.HashSet.mem_insert, beq_iff_eq]
      constructor
      · rintro (e | m)
        · obtain ⟨d, rd, q⟩ := now.mp c; exact ⟨r, d, .inl rfl, .inr rd, e, q⟩
        · exact grow m
      · rintro ⟨s, d, rfl | rs, rfl | rd, e, q⟩
        · exact .inl e
        · exact .inl e
        · have := same q; exact .inl (by rw [← e]; exact (congrArg (·.1) this).symm)
        · exact .inr ((a.clashing w).mpr ⟨s, d, rs, rd, e, q⟩)
    · rename_i c
      refine ⟨grow, ?_⟩
      rintro ⟨s, d, rfl | rs, rfl | rd, e, q⟩
      · exact absurd q no
      · exact absurd (now.mpr ⟨d, rd, q⟩) c
      · exact absurd (now.mpr ⟨s, rs, flip q⟩) c
      · exact (a.clashing w).mpr ⟨s, d, rs, rd, e, q⟩
  have said : ∀ n q, q ∈ (t.said.add (hold r) (r.by_, r.who, r.part)).at n ↔ ∃ s, q = hold s ∧ (s = r ∨ R s) ∧ n = (s.by_, s.who, s.part) := fun n q => by
    rw [mem_add, a.said]
    exact ⟨fun m => m.elim (fun ⟨e, k⟩ => ⟨r, e, .inl rfl, k⟩) fun ⟨s, e, m, k⟩ => ⟨s, e, .inr m, k⟩,
      fun ⟨s, e, m, k⟩ => m.elim (fun m => .inl (by rw [← m]; exact ⟨e, k⟩)) fun m => .inr ⟨s, e, m, k⟩⟩
  split
  · rename_i o
    have o : r.On r.part := (on_iff r _).mp o
    have right : ∀ w p k, ((t.fileSaid (hold r)).fileRule (hold r)).right w p k =
        if ((r.who, r.part, r.kind) == (w, p, k)) = true then (t.right r.who r.part r.kind).add (hold r) else t.right w p k := fun w p k =>
      Std.HashMap.getD_insert
    refine ⟨fun n s => ?_, fun w p k => ?_, fun p w => ?_, fun p n => ?_, said, old⟩
    · show s ∈ (t.rules.add r r.name).at n ↔ _
      rw [mem_add, a.rules, or_and_right]
      exact or_congr ⟨fun ⟨e, q⟩ => ⟨e, e ▸ o, e ▸ q.symm⟩, fun ⟨e, _, q⟩ => ⟨e, e ▸ q.symm⟩⟩ Iff.rfl
    · rw [right]; split
      · rename_i e; rw [beq_iff_eq] at e; cases e
        exact (a.rights ..).add ⟨o, rfl, rfl⟩
      · rename_i e
        have off : ¬ About r w p k := fun ab => e (by rw [beq_iff_eq, ab.1.2.1, ab.2.1, ab.2.2])
        exact (a.rights w p k).skip off
    · -- The first refusal of the right to change that part is the moment to write this down.
      show w ∈ (if (!r.allow && r.kind == .write && (t.right r.who r.part .write).no.isEmpty) = true then t.refused.add r.who r.part else t.refused).at p ↔ _
      rw [right]
      have added : ((t.right r.who r.part r.kind).add (hold r)).no ≠ [] ↔ r.allow = false ∨ (t.right r.who r.part r.kind).no ≠ [] := by
        unfold Right.add; cases e : r.allow <;> simp [hold, e]
      by_cases e : (r.who, r.part, r.kind) = (w, p, Kind.write)
      · rw [ite_eq_left (beq_iff_eq.mpr e), added]
        obtain ⟨rfl, q⟩ := Prod.mk.inj e; obtain ⟨rfl, k⟩ := Prod.mk.inj q
        rw [k]; have old := a.refused r.part r.who
        split
        · rename_i c; simp only [Bool.and_eq_true, Bool.not_eq_true'] at c
          rw [mem_add]; exact ⟨fun _ => .inl c.1.1, fun _ => .inl ⟨rfl, rfl⟩⟩
        · rename_i c; rw [old]; simp at c ⊢; grind
      · rw [ite_eq_right fun q => e (beq_iff_eq.mp q), ← a.refused]
        split
        · rename_i c; simp only [Bool.and_eq_true, beq_iff_eq] at c
          rw [mem_add]; exact or_iff_right fun q => e (by rw [q.1, q.2, c.1.2])
        · exact Iff.rfl
    · show n ∈ (t.news.insert r.part _).getD p ∅ ↔ _
      rw [Std.HashMap.getD_insert]
      split
      · rename_i e; rw [beq_iff_eq] at e; subst e
        rw [mem_names_insert]
        refine (or_congr Iff.rfl (a.news _ _)).trans ?_
        exact ⟨fun q => q.elim (fun e => ⟨r, .inl rfl, o, e.symm⟩) fun ⟨s, a, b⟩ => ⟨s, .inr a, b⟩,
          fun ⟨s, a, b, c⟩ => a.elim (fun e => .inl (e ▸ c.symm)) fun a => .inr ⟨s, a, b, c⟩⟩
      · rename_i e
        rw [a.news]
        exact ⟨fun ⟨s, a, b⟩ => ⟨s, .inr a, b⟩, fun ⟨s, a, b, c⟩ => ⟨s, a.resolve_left fun q => e (by rw [beq_iff_eq, ← q]; exact b.2.1), b, c⟩⟩
  · rename_i o
    have off : ∀ p, ¬ r.On p := fun p q => o ((on_iff r _).mpr (q.2.1.symm ▸ q))
    refine ⟨fun n s => ?_, fun w p k => (a.rights w p k).skip fun ab => off p ab.1, a.refused, fun p n => ?_, said, old⟩
    · show s ∈ t.rules.at n ↔ _
      rw [a.rules, or_and_right]; exact (or_iff_right fun q => off _ (q.1 ▸ q.2.1)).symm
    · show n ∈ t.news.getD p ∅ ↔ _
      rw [a.news]; exact exists_congr fun s => ⟨fun q => ⟨.inr q.1, q.2⟩, fun q => ⟨q.1.resolve_left fun e => off p (e ▸ q.2.1), q.2⟩⟩
theorem Lacks.fileAct (l : Lacks S R t) (a : ActsIn S t) (b : RulesIn R t) (x : Edit) : Lacks (fun y => y = x ∨ S y) R (t.fileAct x) where
  act n y m := (mem_addAll.mp m).imp And.left (l.act n y)
  acts n y sy q := by
    refine mem_addAll.mpr (sy.imp (fun e => ⟨e, ?_⟩) fun sy => l.acts n y sy (q.imp (fun q => ⟨q.1, fun z sz => q.2 z (.inr sz)⟩) id))
    subst e
    simp only [List.mem_append, List.mem_filter, Option.mem_toList, Bool.not_eq_true', ← Bool.not_eq_true, act_iff a, tells_heard b]
    exact q.imp (fun q => ⟨q.1, fun ⟨z, sz, e, _⟩ => q.2 z (.inr sz) e⟩) fun q => ⟨q.1, fun ⟨r, rr, o, e⟩ => q.2 r rr o e⟩
  rule := l.rule
  rules := l.rules
theorem Lacks.fileRule (l : Lacks S R t) (b : RulesIn R t) (r : Rule) :
    Lacks S (fun s => s = r ∨ R s) (if on r r.part then (t.fileSaid (hold r)).fileRule (hold r) else t.fileSaid (hold r)) := by
  have acts : ∀ n x, S x → (x.after = some n ∨ n ∈ x.names) ∧ (∀ y, S y → y.name ≠ n) ∨ n ∈ x.heard ∧ (∀ s, (s = r ∨ R s) → s.On x.part → s.name ≠ n) →
      x ∈ t.lacking.at n := fun n x sx q => l.acts n x sx (q.imp id fun q => ⟨q.1, fun s rs => q.2 s (.inr rs)⟩)
  split
  · rename_i o
    have o : r.On r.part := (on_iff r _).mp o
    refine ⟨l.act, acts, fun n s m => ?_, fun n s rs os hn q => ?_⟩
    · refine (mem_addAll.mp m).elim (fun ⟨e, m⟩ => ⟨.inl e, e ▸ o, ?_⟩) fun m => have q := l.rule n s m; ⟨.inr q.1, q.2⟩
      rw [e]; exact (List.mem_filter.mp m).1
    · refine mem_addAll.mpr (rs.imp (fun e => ⟨e, ?_⟩) fun rs => l.rules n s rs os hn fun d rd => q d (.inr rd))
      subst e
      rw [List.mem_filter, Bool.not_eq_true', ← Bool.not_eq_true, show (t.fileSaid (hold s)).heard (hold s).rule.part n = t.heard s.part n from rfl, tells_heard b]
      exact ⟨hn, fun ⟨d, rd, od, e⟩ => q d (.inr rd) od e⟩
  · rename_i o
    refine ⟨l.act, acts, fun n s m => have q := l.rule n s m; ⟨.inr q.1, q.2⟩, fun n s rs os hn q => ?_⟩
    exact l.rules n s (rs.resolve_left fun e => o ((on_iff r _).mpr (e ▸ os))) os hn fun d rd => q d (.inr rd)
end

theorem said_more {h : List Fact} {x : Edit} (d : x.doc = home) : Said (h ++ [.said x]) = fun y => y = x ∨ Said h y := by
  funext y; unfold Said; rw [List.mem_append, List.mem_singleton, Fact.said.injEq]
  exact propext ⟨fun ⟨m, e⟩ => m.elim (fun m => .inr ⟨m, e⟩) .inl, fun q => q.elim (fun e => ⟨.inr e, e ▸ d⟩) fun ⟨m, e⟩ => ⟨.inl m, e⟩⟩
theorem ruled_more {h : List Fact} {r : Rule} (d : r.doc = home) : Ruled (h ++ [.rule r]) = fun s => s = r ∨ Ruled h s := by
  funext y; unfold Ruled; rw [List.mem_append, List.mem_singleton, Fact.rule.injEq]
  exact propext ⟨fun ⟨m, e⟩ => m.elim (fun m => .inr ⟨m, e⟩) .inl, fun q => q.elim (fun e => ⟨.inr e, e ▸ d⟩) fun ⟨m, e⟩ => ⟨.inl m, e⟩⟩
theorem said_still {h : List Fact} {f : Fact} (no : ∀ x, f = .said x → x.doc ≠ home) : Said (h ++ [f]) = Said h := by
  funext y; unfold Said; rw [List.mem_append, List.mem_singleton]
  exact propext ⟨fun ⟨m, e⟩ => ⟨m.resolve_right fun q => no y q.symm e, e⟩, fun ⟨m, e⟩ => ⟨.inl m, e⟩⟩
theorem ruled_still {h : List Fact} {f : Fact} (no : ∀ r, f = .rule r → r.doc ≠ home) : Ruled (h ++ [f]) = Ruled h := by
  funext y; unfold Ruled; rw [List.mem_append, List.mem_singleton]
  exact propext ⟨fun ⟨m, e⟩ => ⟨m.resolve_right fun q => no y q.symm e, e⟩, fun ⟨m, e⟩ => ⟨.inl m, e⟩⟩
theorem doc_eq {n : Nat} (d : n = home) : (n == home) = true := beq_iff_eq.mpr d
theorem doc_ne {n : Nat} (d : n ≠ home) : (n == home) = false := by simpa using d

/-- Writing one new fact down leaves everything written down where it should be. -/
theorem Filed.file {t : Tables} {h : List Fact} (i : Filed t h) {f : Fact} (new : f ∉ h) : Filed (t.file f) (h ++ [f]) := by
  have done : ∀ s : Tables, s = t.fileFact f → s.log = t.log → s.here = t.here → ActsIn (Said (h ++ [f])) s → RulesIn (Ruled (h ++ [f])) s →
      Lacks (Said (h ++ [f])) (Ruled (h ++ [f])) s → (∀ n l q, q ∈ s.contents.at (n, l) ↔ lockOf q.1 q.2 = l ∧ Fact.content n q.1 q.2 ∈ h ++ [f]) →
      (∀ p x, x ∈ s.strange.at p ↔ Newer (h ++ [f]) x ∧ x.part = p) → Filed (t.file f) (h ++ [f]) := by
    rintro _ rfl l e a b c d g
    refine ⟨?_, fun g => ?_, { a with }, { b with }, { c with }, d, g⟩
    · show ((t.fileFact f).log.push f).toList = _
      rw [l, Array.toList_push, i.log, List.eraseDups_append]; simp [List.removeAll, new, List.eraseDups_cons]
    · show g ∈ (t.fileFact f).here.insert f ↔ _
      rw [e, Std.HashSet.mem_insert, i.here, List.mem_append, List.mem_singleton, beq_iff_eq, or_comm, eq_comm (a := f)]
  have contents : (∀ n c k, f ≠ .content n c k) → ∀ n l q, q ∈ t.contents.at (n, l) ↔ lockOf q.1 q.2 = l ∧ Fact.content n q.1 q.2 ∈ h ++ [f] := fun no n l q => by
    rw [i.contents, List.mem_append, List.mem_singleton]; exact and_congr_right fun _ => (or_iff_left fun e => no _ _ _ e.symm).symm
  have strange : (∀ x, f = .newer x → x.doc ≠ home) → ∀ p x, x ∈ t.strange.at p ↔ Newer (h ++ [f]) x ∧ x.part = p := fun no p x => by
    rw [i.strange]; unfold Newer; rw [List.mem_append, List.mem_singleton]
    exact and_congr_left fun _ => and_congr_left fun d => (or_iff_left fun e => no x e.symm d).symm
  cases f with
  | said x =>
    have r := ruled_still (h := h) (f := .said x) fun _ q => by cases q
    by_cases d : x.doc = home
    · refine done (t.fileAct x) (by simp only [Tables.fileFact, doc_eq d]; rfl) rfl rfl ?_ ?_ ?_ (contents fun _ _ _ q => by cases q) (strange fun _ q => by cases q)
      · rw [said_more d]; exact i.acts.file x fun s => new s.1
      · rw [r]; exact { i.rules with }
      · rw [said_more d, r]; exact i.lacks.fileAct i.acts i.rules x
    · have a := said_still (h := h) (f := .said x) fun _ q => by cases q; exact d
      exact done t (by simp only [Tables.fileFact, doc_ne d]; rfl) rfl rfl (a ▸ i.acts) (r ▸ i.rules) (a ▸ r ▸ i.lacks)
        (contents fun _ _ _ q => by cases q) (strange fun _ q => by cases q)
  | rule x =>
    have a := said_still (h := h) (f := .rule x) fun _ q => by cases q
    by_cases d : x.doc = home
    · refine done (if on x x.part then (t.fileSaid (hold x)).fileRule (hold x) else t.fileSaid (hold x)) (by simp only [Tables.fileFact, bne, doc_eq d]; rfl)
        (by split <;> rfl) (by split <;> rfl) ?_ ?_ ?_ (by split <;> exact contents fun _ _ _ q => by cases q) (by split <;> exact strange fun _ q => by cases q)
      · rw [a]; split <;> exact { i.acts with }
      · rw [ruled_more d]; exact i.rules.file
      · rw [a, ruled_more d]; exact i.lacks.fileRule i.rules x
    · have r := ruled_still (h := h) (f := .rule x) fun _ q => by cases q; exact d
      exact done t (by simp only [Tables.fileFact, bne, doc_ne d]; rfl) rfl rfl (a ▸ i.acts) (r ▸ i.rules) (a ▸ r ▸ i.lacks)
        (contents fun _ _ _ q => by cases q) (strange fun _ q => by cases q)
  | content n c k =>
    have a := said_still (h := h) (f := .content n c k) fun _ q => by cases q
    have r := ruled_still (h := h) (f := .content n c k) fun _ q => by cases q
    refine done { t with contents := t.contents.add (c, k) (n, lockOf c k) } rfl rfl rfl (a ▸ { i.acts with }) (r ▸ { i.rules with }) (a ▸ r ▸ { i.lacks with })
      (fun m l q => ?_) (strange fun _ q => by cases q)
    show q ∈ (t.contents.add (c, k) (n, lockOf c k)).at (m, l) ↔ _
    rw [mem_add, i.contents, List.mem_append, List.mem_singleton, Fact.content.injEq, Prod.mk.injEq]; obtain ⟨d, s⟩ := q; grind
  | newer x =>
    have a := said_still (h := h) (f := .newer x) fun _ q => by cases q
    have r := ruled_still (h := h) (f := .newer x) fun _ q => by cases q
    by_cases d : x.doc = home
    · refine done { t with strange := t.strange.add x x.part } (by simp only [Tables.fileFact, doc_eq d]; rfl) rfl rfl (a ▸ { i.acts with }) (r ▸ { i.rules with })
        (a ▸ r ▸ { i.lacks with }) (contents fun _ _ _ q => by cases q) fun p y => ?_
      show y ∈ (t.strange.add x x.part).at p ↔ _
      rw [mem_add, i.strange]; unfold Newer; rw [List.mem_append, List.mem_singleton, Fact.newer.injEq, or_comm, or_and_right, or_and_right]
      exact or_congr Iff.rfl ⟨fun ⟨e, e'⟩ => ⟨⟨e, e ▸ d⟩, by rw [e]; exact e'.symm⟩, fun ⟨⟨e, _⟩, e'⟩ => ⟨e, by rw [← e]; exact e'.symm⟩⟩
    · exact done t (by simp only [Tables.fileFact, doc_ne d]; rfl) rfl rfl (a ▸ i.acts) (r ▸ i.rules) (a ▸ r ▸ i.lacks)
        (contents fun _ _ _ q => by cases q) (strange fun _ q => by cases q; exact d)
  | draft x c =>
    have a := said_still (h := h) (f := .draft x c) fun _ q => by cases q
    have r := ruled_still (h := h) (f := .draft x c) fun _ q => by cases q
    exact done t rfl rfl rfl (a ▸ i.acts) (r ▸ i.rules) (a ▸ r ▸ i.lacks) (contents fun _ _ _ q => by cases q) (strange fun _ q => by cases q)
  | junk n =>
    have a := said_still (h := h) (f := .junk n) fun _ q => by cases q
    have r := ruled_still (h := h) (f := .junk n) fun _ q => by cases q
    exact done t rfl rfl rfl (a ▸ i.acts) (r ▸ i.rules) (a ▸ r ▸ i.lacks) (contents fun _ _ _ q => by cases q) (strange fun _ q => by cases q)
/-- What is here already does not have to be written down again. -/
theorem Filed.again {t : Tables} {h : List Fact} (i : Filed t h) {f : Fact} (old : f ∈ h) : Filed t (h ++ [f]) := by
  have m : ∀ g, g ∈ h ++ [f] ↔ g ∈ h := fun g => by
    rw [List.mem_append, List.mem_singleton]; exact or_iff_left_of_imp fun e => e ▸ old
  have a : Said (h ++ [f]) = Said h := funext fun x => by unfold Said; rw [m]
  have r : Ruled (h ++ [f]) = Ruled h := funext fun x => by unfold Ruled; rw [m]
  refine ⟨?_, fun g => by rw [m, i.here], a ▸ i.acts, r ▸ i.rules, a ▸ r ▸ i.lacks, fun n l q => by rw [m, i.contents], fun p x => ?_⟩
  · rw [i.log, List.eraseDups_append]; simp [List.removeAll, old]
  · rw [i.strange]; unfold Newer; rw [m]

/-! ### Working the verdicts out -/

theorem Filed.sees {t : Tables} {h : List Fact} (i : Filed t h) : Sees t.view h where
  act n p := by
    rw [Bool.eq_iff_iff, someAct_iff]; simp only [Bool.and_eq_true, beq_iff_eq]; exact act_iff i.acts
  right := i.rules.rights
  arrived w p n := by
    show t.arrived w p n = _
    unfold Tables.arrived Model.arrived
    rw [Bool.eq_iff_iff, List.any_eq_true, someRule_iff]; simp only [i.rules.rules, Bool.and_eq_true, beq_iff_eq, on_iff]
    exact exists_congr fun r => ⟨fun ⟨⟨a, b, c⟩, d, e⟩ => ⟨a, ⟨d ▸ b, e⟩, c⟩, fun ⟨a, ⟨b, e⟩, c⟩ => ⟨⟨a, b.2.1.symm ▸ b, c⟩, b.2.1, e⟩⟩
/-- What is written beside `x` is one step from what is written beside the acts that it needs. -/
def Steady (h : List Fact) (t : Tables) (x : Edit) : Prop := ∀ v, (x, v) ∈ t.acts.at x.name → v = step h t.ok t.bad x
theorem ok_by {t s : Tables} {n : Name} (e : t.acts.at n = s.acts.at n) : t.ok n = s.ok n ∧ t.bad n = s.bad n := by
  unfold Tables.ok Tables.bad; rw [e]; exact ⟨rfl, rfl⟩
/-- What `judge` writes under one name. -/
def redo (h : List Fact) (t : Tables) (l : List (Edit × Verdict)) : List (Edit × Verdict) := l.map fun q => (q.1, step h t.ok t.bad q.1)
theorem mem_count {n : Name} {l : List (Edit × Verdict)} {p : Part} {m : Name} : ∀ (ps : List Part) (c : Std.HashMap Part Names),
    m ∈ (ps.foldl (count n l) c).getD p ∅ ↔
      if p ∈ ps ∧ m = n then ∃ q ∈ l, q.1.part = p ∧ q.2 = .accepted else m ∈ c.getD p ∅ := by
  intro ps
  induction ps with
  | nil => intro c; simp
  | cons a ps ih =>
    intro c
    have some : (l.any fun q => q.1.part == p && q.2 == .accepted) = true ↔ ∃ q ∈ l, q.1.part = p ∧ q.2 = .accepted := by
      simp only [List.any_eq_true, Bool.and_eq_true, beq_iff_eq]
    rw [List.foldl_cons, ih]
    by_cases e : m = n
    · subst e
      by_cases inn : p ∈ ps
      · rw [ite_eq_left ⟨inn, rfl⟩, ite_eq_left ⟨List.mem_cons_of_mem _ inn, rfl⟩]
      · rw [ite_eq_right fun q => inn q.1]
        unfold count; rw [getD_inPlace]
        by_cases ap : a = p
        · subst ap
          rw [ite_eq_left (beq_self_eq_true _), ite_eq_left (show a ∈ a :: ps ∧ m = m from ⟨List.mem_cons_self, rfl⟩), ← some]
          split
          · rename_i q; rw [q, mem_names_insert]; simp
          · rename_i q; rw [Bool.not_eq_true] at q; rw [q, mem_names_erase]; simp
        · rw [ite_eq_right (by simpa using ap), ite_eq_right fun q => (List.mem_cons.mp q.1).elim (fun e => ap e.symm) inn]
    · rw [ite_eq_right fun q => e q.2, ite_eq_right fun q => e q.2]
      unfold count; rw [getD_inPlace]
      split
      · rename_i ap; rw [beq_iff_eq] at ap; subst ap
        split
        · rw [mem_names_insert]; exact or_iff_right e
        · rw [mem_names_erase]; exact and_iff_right e
      · exact Iff.rfl
theorem judge_right {t : Tables} {h : List Fact} (i : Filed t h) (n : Name) :
    Filed (t.judge n).1 h ∧ (t.judge n).1.acts.at n = redo h t (t.acts.at n) ∧ (∀ m, m ≠ n → (t.judge n).1.acts.at m = t.acts.at m) ∧
      ((t.judge n).2 = false → (t.judge n).1 = t) ∧ (t.judge n).1.top = t.top := by
  have now : ((t.acts.at n).map fun q => (q.1, next t.view t.ok t.bad q.1)) = redo h t (t.acts.at n) :=
    List.map_congr_left fun q _ => by rw [i.sees.next]
  unfold Tables.judge; simp only [now]
  split
  · rename_i same
    refine ⟨i, ?_, fun _ _ => rfl, fun _ => rfl, rfl⟩
    rw [beq_iff_eq] at same
    generalize t.acts.at n = l at same
    unfold redo at same ⊢
    induction l with
    | nil => rfl
    | cons q l ih =>
      simp only [List.map_cons, List.cons.injEq] at same ⊢
      exact ⟨by rw [same.1], ih same.2⟩
  · have here : Many.at (t.acts.insert n (redo h t (t.acts.at n))) n = redo h t (t.acts.at n) := by rw [at_insert, ite_eq_left (beq_self_eq_true _)]
    have there : ∀ m, m ≠ n → Many.at (t.acts.insert n (redo h t (t.acts.at n))) m = t.acts.at m := fun m ne => by
      rw [at_insert, ite_eq_right (by simpa using Ne.symm ne)]
    have fst : (redo h t (t.acts.at n)).map (·.1) = (t.acts.at n).map (·.1) := by unfold redo; rw [List.map_map]; rfl
    refine ⟨⟨i.log, i.here, { i.acts with acts := fun m x => ?_, single := fun m => ?_, counting := fun p m => ?_ }, { i.rules with }, { i.lacks with }, i.contents, i.strange⟩,
      here, there, fun q => (by cases q), rfl⟩
    · show x ∈ (Many.at (t.acts.insert n _) m).map _ ↔ _
      by_cases e : m = n
      · subst e; rw [here, fst]; exact i.acts.acts m x
      · rw [there m e]; exact i.acts.acts m x
    · show ((Many.at (t.acts.insert n _) m).map _).Nodup
      by_cases e : m = n
      · subst e; rw [here, fst]; exact i.acts.single m
      · rw [there m e]; exact i.acts.single m
    · show m ∈ (List.foldl _ t.counting _).getD p ∅ ↔ ∃ x, _ ∈ Many.at (t.acts.insert n _) m ∧ _
      rw [mem_count]
      by_cases e : m = n
      · subst e; rw [here]
        split
        · exact ⟨fun ⟨q, m, a, b⟩ => ⟨q.1, by rw [← b]; exact m, a⟩, fun ⟨x, m, a⟩ => ⟨_, m, a, rfl⟩⟩
        · rename_i no
          have no : ∀ x v, (x, v) ∈ redo h t (t.acts.at m) → x.part ≠ p := fun x v q a =>
            no ⟨List.mem_map.mpr ⟨_, q, a⟩, rfl⟩
          rw [i.acts.counting]
          refine ⟨fun ⟨x, q, a⟩ => ?_, fun ⟨x, q, a⟩ => absurd a (no _ _ q)⟩
          exact absurd a (no x _ (List.mem_map.mpr ⟨_, q, rfl⟩))
      · rw [ite_eq_right fun q => e q.2, there m e]; exact i.acts.counting p m

/-- The loop comes to an end with everything steady. It judges under each name at most once, and under no name to which nothing leads.
    `P` is anything that is true of the names to begin with, and of whatever needs an act of which it is true. -/
theorem settle_right {h : List Fact} {P : Name → Prop} (up : ∀ y, Said h y → ∀ n ∈ y.needs, P n → P y.name) (top : Name) :
    ∀ k (t : Tables) (todo : Names) (low : Name) (done : List Name), top + 1 - low ≤ k → Filed t h → t.top ≤ top → (∀ n ∈ todo, low ≤ n ∧ n ≤ top) →
      (∀ x, Said h x → x.name ∉ todo → Steady h t x) → (∀ n ∈ todo, P n) → (∀ n ∈ done, P n ∧ n < low) → done.Pairwise (· > ·) →
      Filed (settle top t todo low done).1 h ∧ (∀ x, Said h x → Steady h (settle top t todo low done).1 x) ∧
        (∀ n ∈ (settle top t todo low done).2, P n) ∧ (settle top t todo low done).2.Pairwise (· > ·) := by
  intro k
  induction k with
  | zero =>
    intro t todo low done le i high range steady ptodo pdone order
    unfold settle
    split
    · rename_i none
      rw [Std.TreeSet.min?_eq_none_iff, Std.TreeSet.isEmpty_iff_forall_not_mem] at none
      exact ⟨i, fun x sx => steady x sx (none _), fun n m => (pdone n m).1, order⟩
    · rename_i n first
      rw [Std.TreeSet.min?_eq_some_iff_mem_and_forall] at first
      have := range n first.1
      exact absurd (Nat.sub_pos_of_lt (Nat.lt_succ_of_le (Nat.le_trans this.1 this.2))) (Nat.not_lt.mpr le)
  | succ k ih =>
    intro t todo low done le i high range steady ptodo pdone order
    unfold settle
    split
    · rename_i none
      rw [Std.TreeSet.min?_eq_none_iff, Std.TreeSet.isEmpty_iff_forall_not_mem] at none
      exact ⟨i, fun x sx => steady x sx (none _), fun n m => (pdone n m).1, order⟩
    · rename_i n first
      rw [Std.TreeSet.min?_eq_some_iff_mem_and_forall] at first
      have fits := range n first.1
      have pn := ptodo n first.1
      have least : ∀ m ∈ todo, n ≤ m := fun m hm => Nat.isLE_compare.mp (first.2 m hm)
      rw [dite_eq_left fits]
      have le' : top + 1 - (n + 1) ≤ k := by
        have a : top + 1 - (n + 1) ≤ top - low := by rw [Nat.add_sub_add_right]; exact Nat.sub_le_sub_left fits.1 _
        exact Nat.le_trans a (by rw [Nat.succ_sub (Nat.le_trans fits.1 fits.2)] at le; exact Nat.le_of_succ_le_succ le)
      have j := judge_right i n
      have rest : ∀ m ∈ todo.erase n, n + 1 ≤ m ∧ m ≤ top := fun m hm => by
        rw [mem_names_erase] at hm
        exact ⟨Nat.lt_of_le_of_ne (least m hm.2) (Ne.symm hm.1), (range m hm.2).2⟩
      have pdone' : ∀ m ∈ n :: done, P m ∧ m < n + 1 := fun m hm => (List.mem_cons.mp hm).elim (fun e => by rw [e]; exact ⟨pn, Nat.lt_succ_self _⟩)
        fun hm => ⟨(pdone m hm).1, Nat.lt_of_lt_of_le (pdone m hm).2 (Nat.le_succ_of_le fits.1)⟩
      have order' : (n :: done).Pairwise (· > ·) := List.pairwise_cons.mpr ⟨fun m hm => Nat.lt_of_lt_of_le (pdone m hm).2 fits.1, order⟩
      -- What does not need the act judged now is as steady as before, and so is that act itself.
      have still : ∀ x, Said h x → (x.name = n ∨ x.name ∉ todo) → (wellMade x = true → n ∈ x.needs → (t.judge n).1 = t) → Steady h (t.judge n).1 x := by
        intro x sx known free v m
        have same : step h (t.judge n).1.ok (t.judge n).1.bad x = step h t.ok t.bad x := step_only fun wm m hm => by
          by_cases e : m = n
          · subst e; rw [free wm hm]; exact ⟨rfl, rfl⟩
          · exact ok_by (j.2.2.1 m e)
        rw [same]
        by_cases e : x.name = n
        · rw [e, j.2.1] at m
          obtain ⟨q, _, e⟩ := List.mem_map.mp m; cases e; rfl
        · rw [j.2.2.1 _ e] at m; exact steady x sx (known.resolve_left e) v m
      cases c : t.judge n with
      | mk s changed =>
        rw [c] at j still
        cases changed with
        | true =>
          refine ih s _ (n + 1) (n :: done) le' j.1 (Nat.le_trans (Nat.le_of_eq j.2.2.2.2) high) (fun m hm => ?_) (fun x sx no => ?_) (fun m hm => ?_) pdone' order'
          · rcases mem_addNames.mp hm with hm | hm
            · exact rest m hm
            · obtain ⟨a, b⟩ := List.mem_filter.mp hm
              obtain ⟨y, my, rfl⟩ := List.mem_map.mp a
              exact ⟨of_decide_eq_true b, Nat.le_trans (Nat.le_trans (j.1.acts.top y ((j.1.acts.needers n y).mp my).1) (Nat.le_of_eq j.2.2.2.2)) high⟩
          · refine still x sx ?_ fun wm hn => absurd (mem_addNames.mpr (.inr ?_)) no
            · by_cases e : x.name = n
              · exact .inl e
              · exact .inr fun hm => no (mem_addNames.mpr (.inl (mem_names_erase.mpr ⟨e, hm⟩)))
            · exact List.mem_filter.mpr ⟨List.mem_map.mpr ⟨x, (j.1.acts.needers n x).mpr ⟨sx, hn⟩, rfl⟩, decide_eq_true (backwards wm n (needs_names hn))⟩
          · rcases mem_addNames.mp hm with hm | hm
            · exact ptodo m (mem_names_erase.mp hm).2
            · obtain ⟨y, my, rfl⟩ := List.mem_map.mp (List.mem_filter.mp hm).1
              have q := (j.1.acts.needers n y).mp my; exact up y q.1 n q.2 pn
        | false =>
          refine ih s _ (n + 1) (n :: done) le' j.1 (Nat.le_trans (Nat.le_of_eq j.2.2.2.2) high) rest (fun x sx no => ?_)
            (fun m hm => ptodo m (mem_names_erase.mp hm).2) pdone' order'
          refine still x sx ?_ fun _ _ => j.2.2.2.1 rfl
          by_cases e : x.name = n
          · exact .inl e
          · exact .inr fun hm => no (mem_names_erase.mpr ⟨e, hm⟩)
/-- `t` came from `s`, and whatever differs under some name in the acts was noted. What was noted since is one of `new`. -/
structure Noting (s t : Tables) (new : Name → Prop) : Prop where
  rest : ∀ n, (∀ b, (n, b) ∉ t.fresh) → (∀ b, (n, b) ∉ s.fresh) ∧ t.acts.at n = s.acts.at n
  /-- Where nothing says that an act had counted, whatever counted there still counts. -/
  keep : ∀ n, (n, true) ∉ t.fresh → (n, true) ∉ s.fresh ∧ ∀ x, (x, Verdict.accepted) ∈ s.acts.at n → (x, Verdict.accepted) ∈ t.acts.at n
  only : ∀ q ∈ t.fresh, q ∈ s.fresh ∨ new q.1
theorem Noting.trans {r s t : Tables} {p q : Name → Prop} (a : Noting r s p) (b : Noting s t q) : Noting r t fun n => p n ∨ q n where
  rest n no := have x := b.rest n no; have y := a.rest n x.1; ⟨y.1, x.2.trans y.2⟩
  keep n no := have x := b.keep n no; have y := a.keep n x.1; ⟨y.1, fun z m => x.2 z (y.2 z m)⟩
  only n m := (b.only n m).elim (fun m => (a.only n m).imp id .inl) fun m => .inr (.inr m)
theorem Noting.none {s t : Tables} {p} (a : t.acts = s.acts) (f : t.fresh = s.fresh) : Noting s t p where
  rest n no := ⟨f ▸ no, by rw [a]⟩
  keep n no := ⟨f ▸ no, fun x m => a ▸ m⟩
  only n m := .inl (f ▸ m)
theorem judge_noting (t : Tables) (n : Name) : Noting t (t.judge n).1 (· = n) := by
  unfold Tables.judge; dsimp only; split
  · exact .none rfl rfl
  · have other : ∀ m l, m ≠ n → Many.at (t.acts.insert n l) m = t.acts.at m := fun m l ne => by rw [at_insert, ite_eq_right (by simpa using Ne.symm ne)]
    refine ⟨fun m no => ⟨fun b q => no b (List.mem_cons_of_mem _ q), other m _ fun e => by subst e; exact no _ List.mem_cons_self⟩, fun m no => ?_,
      fun q m => (List.mem_cons.mp m).symm.imp id fun e => by rw [e]⟩
    refine ⟨fun q => no (List.mem_cons_of_mem _ q), fun x q => ?_⟩
    by_cases e : m = n
    · subst e; refine absurd (List.mem_cons.mpr (.inl ?_)) no
      rw [(List.any_eq_true (p := fun q => q.2 == Verdict.accepted)).mpr ⟨_, q, beq_self_eq_true _⟩]
    · exact (other m _ e).symm ▸ q
theorem settle_noting (top : Name) (t : Tables) (todo : Names) (low : Name) (done : List Name) :
    Noting t (settle top t todo low done).1 (· ∈ (settle top t todo low done).2) ∧ ∀ n ∈ done, n ∈ (settle top t todo low done).2 := by
  fun_induction settle top t todo low done with
  | case1 => exact ⟨.none rfl rfl, fun _ => id⟩
  | case2 t todo low done n first fits s e ih | case3 t todo low done n first fits s e ih =>
    refine ⟨?_, fun m q => ih.2 m (List.mem_cons_of_mem _ q)⟩
    have j := judge_noting t n
    rw [e] at j
    have k := j.trans ih.1
    exact ⟨k.rest, k.keep, fun m q => (k.only m q).imp id fun q => q.elim (fun e => e ▸ ih.2 _ List.mem_cons_self) id⟩
  | case4 => exact ⟨.none rfl rfl, fun _ => id⟩

/-- The verdict that is written beside an act is the model's. -/
def Judged (t : Tables) (h : List Fact) : Prop := ∀ n x v, (x, v) ∈ t.acts.at n → v = verdict h x
theorem entries {t : Tables} {h : List Fact} (i : Filed t h) {n : Name} (all : ∀ x v, (x, v) ∈ t.acts.at n → v = verdict h x) (f : Edit × Verdict → Bool) :
    (t.acts.at n).any f = Model.someAct h fun x => x.name == n && f (x, verdict h x) := by
  rw [Bool.eq_iff_iff, List.any_eq_true, someAct_iff]; simp only [Bool.and_eq_true, beq_iff_eq]
  constructor
  · rintro ⟨⟨x, v⟩, m, q⟩
    have here := (i.acts.acts n x).mp (List.mem_map.mpr ⟨_, m, rfl⟩)
    exact ⟨x, here.1, here.2, all x v m ▸ q⟩
  · rintro ⟨x, sx, nx, q⟩
    obtain ⟨⟨y, v⟩, m, e⟩ := List.mem_map.mp ((i.acts.acts n x).mpr ⟨sx, nx⟩)
    cases e; exact ⟨_, m, all y v m ▸ q⟩
theorem ok_right {t : Tables} {h : List Fact} (i : Filed t h) {n : Name} (all : ∀ x v, (x, v) ∈ t.acts.at n → v = verdict h x) :
    t.ok n = okAt h n ∧ t.bad n = badAt h n := ⟨entries i all (·.2 == .accepted), entries i all (·.2.isRefused)⟩
theorem judged_of_steady {t : Tables} {h : List Fact} (i : Filed t h) (all : ∀ x, Said h x → Steady h t x) : Judged t h := by
  have main : ∀ k n, n < k → ∀ x v, (x, v) ∈ t.acts.at n → v = verdict h x := by
    intro k
    induction k with
    | zero => intro n lt; exact absurd lt (Nat.not_lt_zero _)
    | succ k ih =>
      intro n lt x v m
      have here := (i.acts.acts n x).mp (List.mem_map.mpr ⟨_, m, rfl⟩)
      rw [verdict_step, all x here.1 v (here.2.symm ▸ m)]
      refine step_only fun wm c hc => ok_right i (ih c (Nat.lt_of_lt_of_le ?_ (Nat.le_of_lt_succ lt)))
      exact here.2 ▸ backwards wm c (needs_names hc)
  exact fun n => main (n + 1) n (Nat.lt_succ_self _)

/-! ### Every question is answered as the model does -/

/-- The tables say all that the evidence says, verdicts included. -/
structure Fits (t : Tables) (h : List Fact) : Prop extends Filed t h where
  right : Judged t h

theorem index_any {κ} [BEq κ] [Hashable κ] [LawfulBEq κ] {h : List Fact} {m : Many κ Edit} {keys : Edit → List κ}
    (all : ∀ n x, x ∈ m.at n ↔ Said h x ∧ n ∈ keys x) {f g : Edit → Bool} (n : κ) (same : ∀ x, Said h x → n ∈ keys x → f x = g x) :
    (m.at n).any f = Model.someAct h fun x => (keys x).contains n && g x := by
  rw [Bool.eq_iff_iff, List.any_eq_true, someAct_iff]; simp only [all, Bool.and_eq_true, List.contains_iff_mem, and_assoc]
  exact exists_congr fun x => and_congr_right fun s => and_congr_right fun k => by rw [same x s k]

theorem once_filter (p : Fact → Bool) (h : List Fact) : h.eraseDups.filter p = (h.filter p).eraseDups := by
  have main : ∀ k (h : List Fact), h.length ≤ k → h.eraseDups.filter p = (h.filter p).eraseDups := by
    intro k
    induction k with
    | zero => intro h le; rw [List.length_eq_zero_iff.mp (Nat.le_zero.mp le)]; rfl
    | succ k ih =>
      intro h le
      cases h with
      | nil => rfl
      | cons f h =>
        have q := ih (h.filter fun g => !g == f) (Nat.le_trans (List.length_filter_le _ _) (Nat.le_of_succ_le_succ le))
        rw [List.eraseDups_cons, List.filter_cons, List.filter_cons, q, List.filter_filter]
        cases c : p f with
        | true =>
          rw [ite_eq_left rfl, ite_eq_left rfl, List.eraseDups_cons, List.filter_filter]; simp only [Bool.and_comm]
        | false =>
          rw [ite_eq_right (by simp), ite_eq_right (by simp)]
          congr 1; refine List.filter_congr fun g _ => ?_
          by_cases e : g = f
          · subst e; simp [c]
          · simp [e]
  exact main _ h (Nat.le_refl _)

/-- Going down from `x`, no name is left out that something on the list needs. -/
theorem below_right {t : Tables} {h : List Fact} (i : Filed t h) : ∀ k (todo : Names) (found : List Name) (high : Name), high ≤ k → (∀ n ∈ todo, n < high) →
    (∀ n ∈ found, high ≤ n) → found.Pairwise (· < ·) →
    (∀ n ∈ found, ∀ z, Said h z → z.name = n → wellMade z = true → ∀ m ∈ z.needs, m ∈ found ∨ m ∈ todo) →
    (t.below todo found high).Pairwise (· < ·) ∧ (∀ n, n ∈ found ∨ n ∈ todo → n ∈ t.below todo found high) ∧
      ∀ n ∈ t.below todo found high, ∀ z, Said h z → z.name = n → wellMade z = true → ∀ m ∈ z.needs, m ∈ t.below todo found high := by
  intro k
  induction k with
  | zero =>
    intro todo found high le less _ order closed
    have no : ∀ n, n ∉ todo := fun n m => absurd (Nat.lt_of_lt_of_le (less n m) le) (Nat.not_lt_zero _)
    have e : todo.max? = none := by rw [Std.TreeSet.max?_eq_none_iff, Std.TreeSet.isEmpty_iff_forall_not_mem]; exact no
    unfold Tables.below; rw [e]
    exact ⟨order, fun n m => m.resolve_right (no n), fun n hn z sz nz wm m hm => (closed n hn z sz nz wm m hm).resolve_right (no m)⟩
  | succ k ih =>
    intro todo found high le less more order closed
    unfold Tables.below
    split
    · rename_i e
      rw [Std.TreeSet.max?_eq_none_iff, Std.TreeSet.isEmpty_iff_forall_not_mem] at e
      exact ⟨order, fun n m => m.resolve_right (e n), fun n hn z sz nz wm m hm => (closed n hn z sz nz wm m hm).resolve_right (e m)⟩
    · rename_i n e
      rw [Std.TreeSet.max?_eq_some_iff_mem_and_forall] at e
      have most : ∀ m ∈ todo, m ≤ n := fun m hm => Nat.isLE_compare.mp (e.2 m hm)
      have lt := less n e.1
      rw [dite_eq_left lt]
      have grown : ∀ (l : List (Edit × Verdict)) (s : Names) (m : Name),
          m ∈ l.foldl (fun s q => addNames s q.1.needs) s ↔ m ∈ s ∨ ∃ q ∈ l, m ∈ q.1.needs := fun l => by
        induction l with
        | nil => simp
        | cons q l ih => intro s m; rw [List.foldl_cons, ih, mem_addNames, or_assoc]; simp
      have todo' : ∀ m, m ∈ ((t.acts.at n).filter (wellMade ·.1)).foldl (fun s q => addNames s q.1.needs) (todo.erase n) ↔
          (m ≠ n ∧ m ∈ todo) ∨ ∃ z, Said h z ∧ z.name = n ∧ wellMade z = true ∧ m ∈ z.needs := fun m => by
        rw [grown, mem_names_erase]
        refine or_congr Iff.rfl ⟨fun ⟨q, a, b⟩ => ?_, fun ⟨z, sz, nz, wm, b⟩ => ?_⟩
        · have a := List.mem_filter.mp a
          have here := (i.acts.acts n q.1).mp (List.mem_map.mpr ⟨_, a.1, rfl⟩); exact ⟨q.1, here.1, here.2, a.2, b⟩
        · obtain ⟨q, m, rfl⟩ := List.mem_map.mp ((i.acts.acts n z).mpr ⟨sz, nz⟩)
          exact ⟨q, List.mem_filter.mpr ⟨m, wm⟩, b⟩
      have r := ih (((t.acts.at n).filter (wellMade ·.1)).foldl (fun s q => addNames s q.1.needs) (todo.erase n)) (n :: found) n (Nat.le_of_lt_succ (Nat.lt_of_lt_of_le lt le)) (fun m hm => ?_) (fun m hm => ?_) ?_ fun a ha z sz nz wm m hm => ?_
      · refine ⟨r.1, fun m hm => r.2.1 m ?_, r.2.2⟩
        by_cases mn : m = n
        · exact .inl (mn ▸ List.mem_cons_self)
        · exact hm.imp (List.mem_cons_of_mem _) fun hm => (todo' m).mpr (.inl ⟨mn, hm⟩)
      · rcases (todo' m).mp hm with ⟨ne, hm⟩ | ⟨z, _, nz, wm, hm⟩
        · exact Nat.lt_of_le_of_ne (most m hm) ne
        · exact nz ▸ backwards wm m (needs_names hm)
      · exact (List.mem_cons.mp hm).elim (fun e => Nat.le_of_eq e.symm) fun hm => Nat.le_trans (Nat.le_of_lt lt) (more m hm)
      · exact List.pairwise_cons.mpr ⟨fun m hm => Nat.lt_of_lt_of_le lt (more m hm), order⟩
      · rcases List.mem_cons.mp ha with e | ha
        · exact .inr ((todo' m).mpr (.inr ⟨z, sz, nz.trans e, wm, hm⟩))
        · by_cases mn : m = n
          · exact .inl (mn ▸ List.mem_cons_self)
          · exact (closed a ha z sz nz wm m hm).imp (List.mem_cons_of_mem _) fun hm => (todo' m).mpr (.inl ⟨mn, hm⟩)
/-- What `x` rests on, in order, with nothing left out. -/
structure Closed (h : List Fact) (x : Edit) (low : List Name) : Prop where
  order : low.Pairwise (· < ·)
  first : wellMade x = true → ∀ n ∈ x.needs, n ∈ low
  rest : ∀ z, Said h z → z.name ∈ low → wellMade z = true → ∀ m ∈ z.needs, m ∈ low
theorem under_right {t : Tables} {h : List Fact} (i : Filed t h) (x : Edit) : Closed h x (t.under x) := by
  have r := below_right i x.name (addNames ∅ (x.needs.filter (· < x.name))) [] x.name (Nat.le_refl _)
    (fun n m => of_decide_eq_true (List.mem_filter.mp ((mem_addNames.mp m).resolve_left not_mem_none)).2) (by simp) List.Pairwise.nil (by simp)
  exact ⟨r.1, fun wm n m => r.2.1 n (.inr (mem_addNames.mpr (.inr (List.mem_filter.mpr ⟨m, decide_eq_true (backwards wm n (needs_names m))⟩)))),
    fun z sz m => r.2.2 _ m z sz rfl⟩
open Tables.pass (okIn badIn)
/-- One pass in order of name works out the verdicts of another history `g` with the same acts, for these names. -/
theorem pass_right {t : Tables} {h g : List Fact} (i : Filed t h) (same : ∀ x, Said g x ↔ Said h x) {v : View} (s : Sees v g) :
    ∀ (names : List Name) (done : Many Name Verdict) (B : Name → Prop), names.Pairwise (· < ·) → (∀ b, B b → ∀ n ∈ names, b < n) →
      (∀ b, B b → okIn done b = okAt g b ∧ badIn done b = badAt g b) →
      (∀ z, Said h z → z.name ∈ names → wellMade z = true → ∀ m ∈ z.needs, B m ∨ m ∈ names) → ∀ n, B n ∨ n ∈ names →
      let r := names.foldl (fun done n => done.insert n ((t.acts.at n).map fun q => next v (okIn done) (badIn done) q.1)) done
      okIn r n = okAt g n ∧ badIn r n = badAt g n := by
  intro names
  induction names with
  | nil => intro done B _ _ all _ n m; exact all n (m.resolve_right List.not_mem_nil)
  | cons a names ih =>
    intro done B order less all closed n m
    rw [List.pairwise_cons] at order
    refine ih _ (fun b => b = a ∨ B b) order.2 (fun b hb n hn => ?_) (fun b hb => ?_) (fun z sz hz wm m hm => ?_) n ?_
    · exact hb.elim (fun e => e ▸ order.1 n hn) fun hb => less b hb n (List.mem_cons_of_mem _ hn)
    · by_cases e : b = a
      · subst e
        have each : ∀ q ∈ t.acts.at b, next v (okIn done) (badIn done) q.1 = verdict g q.1 := fun q hq => by
          have here := (i.acts.acts b q.1).mp (List.mem_map.mpr ⟨_, hq, rfl⟩)
          rw [s.next, verdict_step]
          refine step_only fun wm c hc => all c ?_
          rcases closed q.1 here.1 (here.2 ▸ List.mem_cons_self) wm c hc with q | q
          · exact q
          · have lt := here.2 ▸ backwards wm c (needs_names hc)
            exact (List.mem_cons.mp q).elim (fun e => absurd e (Nat.ne_of_lt lt)) fun q => absurd lt (Nat.lt_asymm (order.1 c q))
        have one : ∀ f : Verdict → Bool, ((Many.at (done.insert b ((t.acts.at b).map fun q => next v (okIn done) (badIn done) q.1)) b).any f) =
            Model.someAct g fun x => x.name == b && f (verdict g x) := fun f => by
          rw [at_insert, ite_eq_left (beq_self_eq_true _), List.any_map, Bool.eq_iff_iff, List.any_eq_true, someAct_iff]
          simp only [Bool.and_eq_true, beq_iff_eq, same, Function.comp]
          constructor
          · rintro ⟨q, hq, e⟩
            have here := (i.acts.acts b q.1).mp (List.mem_map.mpr ⟨_, hq, rfl⟩); exact ⟨q.1, here.1, here.2, each q hq ▸ e⟩
          · rintro ⟨x, sx, nx, e⟩
            obtain ⟨q, hq, rfl⟩ := List.mem_map.mp ((i.acts.acts b x).mpr ⟨sx, nx⟩); exact ⟨q, hq, (each q hq).symm ▸ e⟩
        exact ⟨one (· == .accepted), one (·.isRefused)⟩
      · unfold okIn badIn; rw [at_insert, ite_eq_right (by simpa using Ne.symm e)]; exact all b (hb.resolve_left e)
    · rcases closed z sz (List.mem_cons_of_mem _ hz) wm m hm with q | q
      · exact .inl (.inr q)
      · exact (List.mem_cons.mp q).imp .inl id
    · exact m.elim (fun m => .inl (.inr m)) fun m => (List.mem_cons.mp m).imp .inl id
theorem viewBy_sees {t : Tables} {h : List Fact} (i : Filed t h) (y : Edit) : Sees (t.viewBy y.part (.ofList y.told)) (heardBy y h) where
  act n p := (i.sees.act n p).trans (Model.act_same (fun x => Model.said_by.symm) fun _ => rfl)
  right w p k := by
    show RightOf _ w p k (if p == y.part then _ else {})
    split
    · rename_i e
      rw [beq_iff_eq] at e; subst e
      have o := i.rules.rights w y.part k
      have cut : ∀ {l : List Held} {b}, (∀ q, q ∈ l ↔ ∃ r, q = hold r ∧ Ruled h r ∧ About r w y.part k ∧ r.allow = b) → ∀ q,
          q ∈ l.filter (fun r => (Std.HashSet.ofList y.told).contains r.rule.name) ↔ ∃ r, q = hold r ∧ Ruled (heardBy y h) r ∧ About r w y.part k ∧ r.allow = b := by
        intro l b all q
        rw [List.mem_filter, all, Std.HashSet.contains_ofList, List.contains_iff_mem]
        constructor
        · rintro ⟨⟨r, rfl, rr, ab, al⟩, m⟩; exact ⟨r, rfl, Model.ruled_by.mpr ⟨rr, m, ab.1.2.1⟩, ab, al⟩
        · rintro ⟨r, rfl, rr, ab, al⟩; have rr := Model.ruled_by.mp rr; exact ⟨⟨r, rfl, rr.1, ab, al⟩, rr.2.1⟩
      exact .of (cut o.yes) (cut o.no)
    · rename_i e
      exact .none fun r rr ab => e (by rw [beq_iff_eq, ← ab.1.2.1]; exact (Model.ruled_by.mp rr).2.2)
  arrived w p n := by
    show (p == y.part && (Std.HashSet.ofList y.told).contains n && t.arrived w p n) = _
    rw [show t.arrived w p n = _ from i.sees.arrived w p n, Std.HashSet.contains_ofList, Bool.eq_iff_iff]
    unfold Model.arrived
    simp only [Bool.and_eq_true, someRule_iff, beq_iff_eq, List.contains_iff_mem, Model.ruled_by, on_iff]
    constructor
    · rintro ⟨⟨rfl, m⟩, r, rr, ⟨o, e⟩, rfl⟩; exact ⟨r, ⟨rr, m, o.2.1⟩, ⟨o, e⟩, rfl⟩
    · rintro ⟨r, ⟨rr, m, e'⟩, ⟨o, e⟩, rfl⟩; exact ⟨⟨o.2.1.symm.trans e', m⟩, r, rr, ⟨o, e⟩, rfl⟩
theorem noHole_right {t : Tables} {h : List Fact} (i : Filed t h) (y : Edit) : t.noHole y.part y.told (.ofList y.told) = Model.noHole h y := by
  unfold Tables.noHole Model.noHole
  rw [Bool.eq_iff_iff, everyRule_iff]
  simp only [List.all_eq_true, Std.HashSet.contains_ofList, Bool.or_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, Bool.and_eq_true, bne_iff_ne, on_iff,
    List.contains_iff_mem, i.rules.rules, tells_heard i.rules, heard_iff]
  constructor
  · intro all r rr
    by_cases c : r.On y.part ∧ r.name ∈ y.told
    · exact .inr fun n hn => ((all r.name c.2 r ⟨rr, c.1.2.1.symm ▸ c.1, rfl⟩).resolve_left (· c.1.2.1) n hn).symm
    · exact .inl c
  · rintro all m hm r ⟨rr, o, rfl⟩
    by_cases e : r.part = y.part
    · exact .inr fun n hn => ((all r rr).resolve_left (· ⟨e ▸ o, hm⟩) n hn).symm
    · exact .inl e
/-- The tables tell rightly whether somebody went on past a deletion of this item. -/
theorem wentPast_right {t : Tables} {h : List Fact} (i : Filed t h) (counts : ∀ y, Said h y → t.counts y = Model.ok h y) (n : Name) (x : Edit) {low : List Name}
    (c : Closed h x low) : (t.later n).any (t.wentPast x low) = true ↔ ∃ y, Said h y ∧ Model.ok h y = true ∧ Model.wentPast h y x n = true := by
  have each : ∀ y : Edit, ∀ z : Tables.Later, z.part = y.part → z.view = t.viewBy y.part (.ofList y.told) →
      z.fair () = (z.view.stands y.author y.part .read none && t.noHole y.part y.told (.ofList y.told)) → (t.wentPast x low z = true ↔
        y.part = x.part ∧ Model.noHole h y = true ∧ (verdict (heardBy y h) x).isRefused = true ∧ Model.stands (heardBy y h) y.author y.part .read none = true) := by
    intro y z a b f
    have s := viewBy_sees i y
    have p := pass_right i (fun x => Model.said_by) s low {} (fun _ => False) c.order (fun _ f => f.elim) (fun _ f => f.elim)
      (fun z sz hz wm m hm => .inr (c.rest z sz hz wm m hm))
    have e : next (t.viewBy y.part (.ofList y.told)) (okIn (t.pass (t.viewBy y.part (.ofList y.told)) low)) (badIn (t.pass (t.viewBy y.part (.ofList y.told)) low)) x =
        verdict (heardBy y h) x := by
      rw [s.next, verdict_step]; exact step_only fun wm n hn => p n (.inr (c.first wm n hn))
    unfold Tables.wentPast
    simp only [f, a, b, e, s.stands, noHole_right i, Bool.and_eq_true, beq_iff_eq]
    exact ⟨fun ⟨⟨a, b⟩, c, d⟩ => ⟨a, d, b, c⟩, fun ⟨a, d, b, c⟩ => ⟨⟨a, b⟩, c, d⟩⟩
  unfold Tables.later Model.wentPast
  rw [List.any_eq_true]
  simp only [List.mem_map, Std.HashSet.mem_toList, Std.HashSet.mem_ofList, List.contains_iff_mem, List.mem_filter, List.mem_append, i.acts.needers, i.acts.returners,
    Bool.and_eq_true, Bool.or_eq_true, beq_iff_eq]
  constructor
  · rintro ⟨_, ⟨_, ⟨y, ⟨m, o⟩, rfl⟩, rfl⟩, q⟩
    have sy : Said h y := m.elim And.left And.left
    have q := (each y _ rfl rfl rfl).mp q
    exact ⟨y, sy, counts y sy ▸ o, ⟨⟨⟨m.imp And.right And.right, q.1⟩, q.2.1⟩, q.2.2.1⟩, q.2.2.2⟩
  · rintro ⟨y, sy, o, ⟨⟨⟨m, a⟩, b⟩, c⟩, d⟩
    exact ⟨_, ⟨_, ⟨y, ⟨m.imp (⟨sy, ·⟩) (⟨sy, ·⟩), (counts y sy).symm ▸ o⟩, rfl⟩, rfl⟩, (each y _ rfl rfl rfl).mpr ⟨a, b, c, d⟩⟩
/-- If nobody whose work a deletion rests on was ever refused that right, no history with fewer rules refuses the deletion. -/
theorem steady_past {t : Tables} {h : List Fact} (i : Filed t h) {x : Edit} {low : List Name} (c : Closed h x low) (no : t.shaky x low = false) (y : Edit) :
    ∀ z, Bad (heardBy y h) z → Good h z → (z = x ∨ Said h z ∧ z.name ∈ low) → False := by
  unfold Tables.shaky at no
  rw [Bool.or_eq_false_iff, Bool.not_eq_false', List.isEmpty_iff] at no
  have free : ∀ n ∈ low, (t.acts.at n).length ≤ 1 ∧ ∀ z, Said h z → z.name = n → (t.right z.author z.part .write).no = [] := fun n hn => by
    have q := no.2
    rw [← Bool.not_eq_true, List.any_eq_true] at q
    refine ⟨Nat.le_of_not_lt fun lt => q ⟨n, hn, by simp [lt]⟩, fun z sz nz => ?_⟩
    refine Classical.byContradiction fun ne => q ⟨n, hn, ?_⟩
    rw [Bool.or_eq_true]; exact .inr ((act_iff i.acts).mpr ⟨z, sz, nz, by simpa using ne⟩)
  have ender : ∀ z : Edit, (t.right z.author z.part .write).no = [] → ¬ Barred (heardBy y h) z.author z.part .write z.cited := by
    rintro z none ⟨⟨d, ⟨hd, ab, al, _⟩, _⟩, _⟩
    have := ((i.rules.rights z.author z.part .write).no (hold d)).mpr ⟨d, rfl, (Model.ruled_by.mp hd).1, ab, al⟩
    rw [none] at this; cases this
  intro z b
  induction b with
  | unmade z f => exact fun g _ => f g.wellMade
  | crosses z f => exact fun g _ => f fun w sw => g.isStraight w (Model.said_by.mp sw)
  | denied z o =>
    intro g w
    refine ender z ?_ o.1
    rcases w with rfl | ⟨sz, m⟩
    · exact no.1
    · exact (free _ m).2 z sz rfl
  | rests z w need sw _ _ ih =>
    intro g m
    have wm := ((Model.wellMade_iff z).mpr g.wellMade).2
    have inn : w.name ∈ low := m.elim (fun e => c.first (e ▸ wm) _ (e ▸ need)) fun m => c.rest z m.1 m.2 wm _ need
    obtain ⟨u, su, nu, gu⟩ := g.isMet _ need
    have sw := Model.said_by.mp sw
    -- Only one act has this name, so the one that is refused there is the one that counts here.
    have e : u = w := by
      have a := (i.acts.acts w.name u).mpr ⟨su, nu⟩
      have b := (i.acts.acts w.name w).mpr ⟨sw, rfl⟩
      have l := (free _ inn).1
      generalize t.acts.at w.name = l' at a b l
      match l', l with
      | [q], _ => simp only [List.map_cons, List.map_nil, List.mem_singleton] at a b; exact a.trans b.symm
    exact ih (e ▸ gu) (.inr ⟨sw, inn⟩)

section
variable {t : Tables} {h : List Fact} (i : Fits t h)
include i
theorem Fits.act (n p) : t.act n p = Model.someAct h fun x => x.name == n && p x := i.sees.act n p
theorem Fits.known (n) : t.view.known n = Model.known h n := i.sees.known n
theorem Fits.heard (p n) : t.heard p n = Model.heard h p n := by rw [Bool.eq_iff_iff, tells_heard i.rules, heard_iff]; exact Iff.rfl
theorem Fits.judged {x : Edit} (s : Said h x) : t.judged x = verdict h x := by
  obtain ⟨⟨_, v⟩, m, e⟩ := List.mem_map.mp ((i.acts.acts x.name x).mpr ⟨s, rfl⟩)
  cases e; rename_i x
  unfold Tables.judged
  split
  · rename_i y w e; rw [e, List.mem_singleton] at m; cases m; exact i.right x.name x v (e ▸ List.mem_singleton.mpr rfl)
  · cases e : (t.acts.at x.name).find? (·.1 == x) with
    | none => exact absurd (beq_self_eq_true x) (List.find?_eq_none.mp e _ m)
    | some q =>
      have a := List.find?_some e; rw [beq_iff_eq] at a
      exact i.right x.name x q.2 (by have m := List.mem_of_find?_eq_some e; cases q; cases a; exact m)
theorem Fits.counts {x : Edit} (s : Said h x) : t.counts x = Model.ok h x := by unfold Tables.counts Model.ok; rw [i.judged s]
theorem Fits.made (n p) : t.made n p = Model.made h n fun x => p (x, verdict h x) := by
  unfold Tables.made Model.made
  rw [entries i.toFiled (fun x v m => i.right n x v m)]; simp only [Bool.and_assoc]
/-- For an act that is not here as well: one step from the table is the verdict. -/
theorem Fits.asked (e) : next t.view t.ok t.bad e = verdict h e := by
  rw [i.sees.next, verdict_step]; exact step_only fun _ n _ => ok_right i.toFiled fun x v m => i.right n x v m
theorem Fits.erased (n) : t.erased n = Model.erased h n := index_any i.acts.erasers n fun _ s _ => i.counts s
theorem Fits.hides (n) {x : Edit} (s : Said h x) (m : n ∈ x.hides) : t.hides n (t.later n) x = Model.hides h n x := by
  have c := under_right i.toFiled x
  unfold Tables.hides Tables.stays Model.hides
  rw [i.counts s, List.contains_iff_mem.mpr m, Bool.true_and]
  cases g : Model.ok h x with
  | false => rfl
  | true =>
    rw [Bool.true_and, Bool.true_and, ← Bool.not_or]; congr 1
    rw [index_any i.acts.reversers (x.name, n) fun _ s _ => i.counts s, Bool.eq_iff_iff, Bool.or_eq_true, someAct_iff, someAct_iff]
    have past : t.shaky x (t.under x) = true ∧ (t.later n).any (t.wentPast x (t.under x)) = true ↔ ∃ y, Said h y ∧ Model.ok h y = true ∧ Model.wentPast h y x n = true := by
      rw [wentPast_right i.toFiled (fun _ => i.counts) n x c]
      refine and_iff_right_of_imp fun ⟨y, _, _, q⟩ => Classical.byContradiction fun no => ?_
      exact steady_past i.toFiled c (by simpa using no) y x (Model.past_iff.mp q).2.2.2.1 ((Model.ok_iff ..).mp g) (.inl rfl)
    simp only [Bool.and_eq_true, Bool.or_eq_true, and_or_left, exists_or]
    exact or_congr (exists_congr fun y => and_congr_right fun _ => and_comm) past
omit i in
/-- To stop at the first that hides the item, and to work out who came later only once, changes nothing. -/
theorem hiddenBy_eq (n) : ∀ (l : List Edit) (later : Option (List Tables.Later)), (∀ a, later = some a → a = t.later n) → t.hiddenBy n later l = l.any (t.hides n (t.later n))
  | [], _, _ => by unfold Tables.hiddenBy; rfl
  | x :: l, later, e => by
    have rest := fun q => hiddenBy_eq n l (some (t.later n)) q
    obtain rfl | rfl : later = none ∨ later = some (t.later n) := by cases later with | none => exact .inl rfl | some b => exact .inr (by rw [e b rfl])
    all_goals
      unfold Tables.hiddenBy; rw [List.any_cons, Tables.hides]; dsimp only
      rw [hiddenBy_eq n l _ e]; try rw [rest fun a q => (Option.some.inj q).symm]
      cases t.stays n x <;> cases t.shaky x (t.under x) <;> cases (t.later n).any (t.wentPast x (t.under x)) <;> rfl
theorem Fits.hidden (n) : t.hidden n = Model.hidden h n := by
  unfold Tables.hidden Model.hidden
  rw [hiddenBy_eq n _ _ (fun _ q => by cases q), index_any i.acts.hiders n fun x s m => i.hides n s m]
  exact any_act fun x _ => by unfold Model.hides; cases x.hides.contains n <;> rfl
theorem Fits.cell (n) : t.cell n = Model.cell h n := by
  unfold Tables.cell Model.cell; rw [i.made, i.made, i.made, i.erased, i.hidden]; rfl
theorem Fits.shows (n c) : t.shows n c = Model.shows h n c := by
  unfold Tables.shows Model.shows; rw [i.cell]; congr 1
  rw [Bool.eq_iff_iff, Model.holds_iff, i.made, Model.made_iff]
  simp only [List.any_eq_true, i.contents, Bool.and_eq_true, beq_iff_eq, Model.accepted_iff]
  exact ⟨fun ⟨x, sx, nx, mkd, g, q, ⟨l, m⟩, e⟩ => ⟨q.2, e ▸ m, x, sx, nx, mkd, e ▸ l.symm, g⟩, fun ⟨s, m, x, sx, nx, mkd, l, g⟩ => ⟨x, sx, nx, mkd, g, (c, s), ⟨l.symm, m⟩, rfl⟩⟩
theorem Fits.counting (p n) : n ∈ t.counting.getD p ∅ ↔ ∃ x, Said h x ∧ x.name = n ∧ x.part = p ∧ Model.ok h x = true := by
  rw [i.acts.counting]
  constructor
  · rintro ⟨x, m, e⟩
    have here := (i.acts.acts n x).mp (List.mem_map.mpr ⟨_, m, rfl⟩)
    exact ⟨x, here.1, here.2, e, beq_iff_eq.mpr (i.right n x _ m).symm⟩
  · rintro ⟨x, sx, nx, px, o⟩
    obtain ⟨⟨_, v⟩, m, e⟩ := List.mem_map.mp ((i.acts.acts n x).mpr ⟨sx, nx⟩)
    cases e; rename_i x; exact ⟨x, by rw [← beq_iff_eq.mp o, ← i.right n x v m]; exact m, px⟩
theorem Fits.page (p) : t.page p = Model.page h p := by
  refine same_sorted ((names_sorted _).filter _) (Model.inOrder_sorted _) fun n => ?_
  unfold Tables.page
  rw [List.mem_filter, mem_listed, i.counting, Model.mem_page, Bool.and_eq_true, i.cell, i.made, Model.made_iff]
  simp only [Bool.and_eq_true, beq_iff_eq, Model.accepted_iff]
  exact ⟨fun ⟨_, ⟨x, sx, nx, mkd, px, g⟩, c⟩ => ⟨c, x, sx, nx, mkd, px, g⟩, fun ⟨c, x, sx, nx, mkd, px, g⟩ => ⟨⟨x, sx, nx, px, (Model.ok_iff ..).mpr g⟩, ⟨x, sx, nx, mkd, px, g⟩, c⟩⟩
theorem Fits.credits (n w) : t.credits n w = Model.credits h n w := i.made ..
theorem Fits.final (e) : t.final e = Model.final h e := by
  unfold Tables.final Model.final; rw [i.sees.crosses, show t.view.known = Model.known h from funext i.known]
theorem Fits.gap (n) : t.gap n = Model.gap h n := by
  unfold Tables.gap Model.gap
  rw [Bool.eq_iff_iff, Bool.or_eq_true, Bool.or_eq_true, List.any_eq_true, List.any_eq_true, someAct_iff, someRule_iff]
  refine or_congr (exists_congr fun x => ?_) (exists_congr fun r => ?_)
  · rw [i.sees.stands, i.known, i.heard]
    constructor
    · rintro ⟨m, q⟩; have sx := i.lacks.act n x m; rw [i.judged sx] at q; exact ⟨sx, q⟩
    · rintro ⟨sx, q⟩; rw [i.judged sx]; refine ⟨i.lacks.acts n x sx ?_, q⟩
      simp only [Bool.and_eq_true, Bool.or_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, Model.known_iff, heard_iff, beq_iff_eq, List.contains_iff_mem] at q
      exact q.2.imp (fun q => ⟨q.2, fun y sy e => q.1 ⟨y, sy, e⟩⟩) fun q => ⟨q.2, fun r rr o e => q.1 ⟨r, rr, o, e⟩⟩
  · simp only [i.heard, Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, on_iff, heard_iff, List.contains_iff_mem]
    exact ⟨fun ⟨m, q⟩ => have l := i.lacks.rule n r m; ⟨l.1, ⟨l.2.1, q⟩, l.2.2⟩,
      fun ⟨rr, ⟨o, q⟩, m⟩ => ⟨i.lacks.rules n r rr o m fun d rd od e => q ⟨d, rd, od, e⟩, q⟩⟩
theorem Fits.clashes (w) : t.clashing.contains w = Model.clashes h w := by
  rw [Bool.eq_iff_iff, Std.HashSet.contains_iff_mem, i.rules.clashing]
  unfold Model.clashes; rw [someRule_iff]; simp only [Bool.and_eq_true, beq_iff_eq, someRule_iff]
  exact ⟨fun ⟨r, d, a, b, c, e⟩ => ⟨r, a, c, d, b, e⟩, fun ⟨r, a, c, d, b, e⟩ => ⟨r, d, a, b, c, e⟩⟩
theorem Fits.puzzled (p) : t.puzzled p = Model.puzzled h p := by
  rw [Bool.eq_iff_iff, Model.puzzled_iff]; unfold Tables.puzzled; rw [List.any_eq_true]
  simp only [i.strange, i.sees.granted, i.sees.out, Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true, granted_iff, out_iff, Unreadable]
  exact exists_congr fun x => ⟨fun ⟨⟨n, e⟩, g, o⟩ => ⟨⟨n, e ▸ g, o⟩, e⟩, fun ⟨⟨n, g, o⟩, e⟩ => ⟨⟨n, e⟩, e ▸ g, o⟩⟩
theorem Fits.holdsIn (w p) : t.holdsIn w p = Model.holdsIn h w p := by unfold Tables.holdsIn Model.holdsIn; rw [i.sees.stands, i.sees.stands]
theorem Fits.contains (f) : t.here.contains f = h.contains f := by rw [Bool.eq_iff_iff, Std.HashSet.contains_iff_mem, i.here, List.contains_iff_mem]
theorem Fits.digest (me you f) : t.digest me you f = Model.digest me h you f := by
  unfold Tables.digest Model.digest; rw [i.contains]; simp only [i.holdsIn]
theorem Fits.released (w f) : t.released w f = Model.released h w f := by
  cases f <;> simp only [Tables.released, Model.released, i.holdsIn, i.made, i.cell, i.sees.stands, i.sees.recalls]
  exact Model.made_same (fun _ => Iff.rfl) _ fun x => by simp only [Model.ok, Bool.and_assoc]
theorem Fits.give (w) : t.give w = Model.give h w := by
  unfold Tables.give Model.give; rw [i.log, show t.released w = Model.released h w from funext (i.released w)]; exact once_filter _ h

/-! ### One's own words, and tidying up -/

theorem Fits.erasedBy (me n) : t.erasedBy me n = Model.erasedBy h me n := by
  unfold Tables.erasedBy Model.erasedBy
  rw [index_any i.acts.erasers n fun x _ _ => rfl]
  exact any_act fun x _ => by rw [Bool.eq_iff_iff]; simp only [Bool.and_eq_true]; exact ⟨fun ⟨a, b, c⟩ => ⟨⟨b, a⟩, c⟩, fun ⟨⟨b, a⟩, c⟩ => ⟨a, b, c⟩⟩
theorem Fits.ownWords (me n) : t.ownWords me n = Model.ownWords h me n := by unfold Tables.ownWords Model.ownWords; rw [i.made, i.erasedBy]
theorem Fits.mine (me e c) : t.mine me e c = Model.mine me h e c := by
  unfold Tables.mine Model.mine; rw [i.erasedBy, Bool.eq_iff_iff, Bool.and_eq_true, Bool.and_eq_true]
  simp only [Bool.and_eq_true, beq_iff_eq]
  refine and_congr_right fun ⟨⟨d, _⟩, _⟩ => ?_
  rw [Bool.or_eq_true, List.any_eq_true]
  simp only [Bool.and_eq_true, Std.HashSet.contains_iff_mem, i.here, List.any_eq_true, i.contents, beq_iff_eq]
  constructor
  · rintro (⟨⟨mkd, s⟩, q, ⟨b, m⟩, a⟩ | m)
    · refine ⟨_, m, ?_⟩
      simp only [Bool.and_eq_true, beq_iff_eq, someAct_iff]; exact ⟨⟨⟨⟨trivial, a⟩, b⟩, mkd⟩, e, ⟨s, d⟩, rfl⟩
    · exact ⟨_, m, by simp⟩
  · rintro ⟨f, m, q⟩
    cases f with
    | content n a s =>
      simp only [Bool.and_eq_true, beq_iff_eq, someAct_iff] at q
      obtain ⟨⟨⟨⟨rfl, rfl⟩, l⟩, mkd⟩, x, sx, rfl⟩ := q
      exact .inl ⟨⟨mkd, sx.1⟩, (a, s), ⟨l, m⟩, rfl⟩
    | draft x a => simp only [Bool.and_eq_true, beq_iff_eq] at q; obtain ⟨rfl, rfl⟩ := q; exact .inr m
    | _ => cases q
theorem Fits.gone (n) : t.gone.contains n = Model.goneForGood h n := by
  have grown : ∀ (l : List Edit) (s : Std.HashSet Name), n ∈ l.foldl (fun s x =>
      if x.author == founder && x.needs.isEmpty && x.undoes.isNone && x.covers.all fun m => t.act m (·.part == x.part) then s.insertMany x.erases else s) s ↔
      n ∈ s ∨ ∃ x ∈ l, n ∈ x.erases ∧ (x.author == founder && x.needs.isEmpty && x.undoes.isNone && x.covers.all fun m => t.act m (·.part == x.part)) = true := fun l => by
    induction l with
    | nil => simp
    | cons x l ih =>
      intro s; rw [List.foldl_cons, ih]
      split
      · rename_i q; rw [Std.HashSet.mem_insertMany_list, List.contains_iff_mem, or_assoc]; simp only [List.mem_cons, exists_eq_or_imp, q, and_true]
      · rename_i q; simp only [List.mem_cons, exists_eq_or_imp, q, and_false, false_or, Bool.false_eq_true]
  rw [Bool.eq_iff_iff, Std.HashSet.contains_iff_mem]; unfold Tables.gone Model.goneForGood
  rw [grown, someAct_iff]
  simp only [i.acts.erasures, i.act, Std.HashSet.not_mem_empty, false_or, Bool.and_eq_true, List.contains_iff_mem, List.all_eq_true, someAct_iff, and_assoc]
  refine exists_congr fun x => and_congr_right fun _ => ?_
  exact ⟨fun ⟨_, wm, e, a, b, c, d⟩ => ⟨a, e, b, c, wm, d⟩, fun ⟨a, e, b, c, wm, d⟩ => ⟨fun z => (by rw [z] at e; cases e), wm, e, a, b, c, d⟩⟩
theorem Fits.kept (me) : t.kept me t.gone = Model.kept h me := by
  funext f
  cases f with
  | content n c s => show (!_ || _) = (!_ || _); rw [i.gone, i.ownWords]
  | draft e c => show (_ && (!_ || (_ && !_))) = (_ && (!_ || (_ && !_))); rw [i.gone, i.erasedBy]
  | _ => rfl
/-- Tidying up leaves tables that fit what the model keeps. -/
theorem Fits.forget (me) : Fits (t.forget me) (Model.forget me h) := by
  have keep : ∀ f, foreign f = false → (∀ n c s, f ≠ .content n c s) → (∀ e c, f ≠ .draft e c) → (∀ n, f ≠ .junk n) → (f ∈ Model.forget me h ↔ f ∈ h) := by
    intro f a b c d
    rw [Model.mem_forget]; refine and_iff_left_of_imp fun _ => ?_
    cases f <;> first | (simp [Model.kept, a]; done) | exact absurd rfl (b _ _ _) | exact absurd rfl (c _ _) | exact absurd rfl (d _)
  have a : Said (Model.forget me h) = Said h := funext fun x => propext <| and_congr_left fun d => keep _ (by simp [foreign, d]) (by simp) (by simp) (by simp)
  have r : Ruled (Model.forget me h) = Ruled h := funext fun x => propext <| and_congr_left fun d => keep _ (by simp [foreign, d]) (by simp) (by simp) (by simp)
  have o : ∀ x, Newer (Model.forget me h) x ↔ Newer h x := fun x => and_congr_left fun d => keep _ (by simp [foreign, d]) (by simp) (by simp) (by simp)
  have same : verdict (Model.forget me h) = verdict h := funext fun e => Model.verdict_same (fun x => by rw [a]) (fun x => by rw [r]) e
  have right : Judged t (Model.forget me h) := by unfold Judged; rw [same]; exact i.right
  have log : (t.log.filter (t.kept me t.gone)).toList = (Model.forget me h).eraseDups := by
    rw [Array.toList_filter, i.log, i.kept]; exact once_filter _ h
  have mem : ∀ f, f ∈ (t.log.filter (t.kept me t.gone)).toList ↔ f ∈ Model.forget me h := fun f => by rw [log, List.mem_eraseDups]
  unfold Tables.forget
  dsimp only
  split
  · rename_i q
    rw [beq_iff_eq] at q
    have e : (t.log.filter (t.kept me t.gone)) = t.log := Array.toList_inj.mp (by
      rw [Array.toList_filter]
      exact List.filter_eq_self.mpr (List.length_filter_eq_length_iff.mp (by rw [← Array.toList_filter, Array.length_toList, Array.length_toList]; exact q)))
    rw [e] at log mem
    have all : ∀ f, f ∈ Model.forget me h ↔ f ∈ h := fun f => by rw [← mem, i.log, List.mem_eraseDups]
    exact ⟨⟨log, fun f => by rw [i.here, all], a ▸ i.acts, r ▸ i.rules, a ▸ r ▸ i.lacks, fun n l q => by rw [i.contents, all], fun p x => by rw [i.strange, o]⟩, right⟩
  · refine ⟨⟨log, fun f => ?_, a ▸ { i.acts with }, r ▸ { i.rules with }, a ▸ r ▸ { i.lacks with }, fun n l q => ?_, fun p x => by rw [o]; exact i.strange p x⟩, right⟩
    · show f ∈ Std.HashSet.ofList _ ↔ _
      rw [Std.HashSet.mem_ofList, List.contains_iff_mem, mem]
    · refine (iff_of_eq (congrArg (q ∈ ·) (at_filter (m := t.contents) (p := fun k => !t.gone.contains k.1 || t.ownWords me k.1) (n, l)))).trans ?_
      rw [Model.mem_forget, ← and_assoc, ← i.contents, ← i.kept, show t.kept me t.gone (.content n q.1 q.2) = (!t.gone.contains n || t.ownWords me n) from rfl]
      cases (!t.gone.contains n || t.ownWords me n) <;> simp

/-! ### What it writes -/

theorem Fits.news (p) : t.newsOf p = Model.news h p := listed_eq fun n => by
  rw [i.rules.news, Model.names_of]
  simp only [Model.mem_rules, on_iff, and_assoc]
theorem Fits.honoured (w p k) : t.honoured w p k = Model.honoured h w p k := by
  unfold Tables.honoured Model.honoured
  rw [sorted_eq]; refine Model.inOrder_same fun n => ?_
  rw [List.mem_append, List.mem_append, Model.names_of]
  refine or_congr ?_ ?_
  · simp only [List.mem_map, List.mem_filter, i.acts.theirs, i.sees.out, Prod.mk.injEq, Model.mem_acts, Bool.and_eq_true, beq_iff_eq, and_assoc]
    exact exists_congr fun x => and_congr_right fun _ => ⟨fun ⟨a, b, c⟩ => ⟨a.symm, b.symm, c⟩, fun ⟨a, b, c⟩ => ⟨a.symm, b.symm, c⟩⟩
  · have ends := (i.rules.rights w p k).ends
    have before : ∀ d, d ∈ (Model.rules h).filter (Model.ending h w p k) ↔ hold d ∈ (t.right w p k).ends := fun d => by
      rw [List.mem_filter, Model.mem_rules, ending_iff, ends]
      exact ⟨fun q => ⟨d, rfl, q⟩, fun ⟨e, q, r⟩ => by rw [show d = e from congrArg (·.rule) q]; exact r⟩
    have all : ∀ q ∈ (t.right w p k).ends, ∃ d, q = hold d := fun q m => ((ends q).mp m).imp fun _ => And.left
    generalize (t.right w p k).ends = l at before all
    rw [List.mem_filter, List.mem_flatMap, List.all_eq_true]
    simp only [before, List.contains_iff_mem]
    cases l with
    | nil => simp
    | cons q l =>
      obtain ⟨d, rfl⟩ := all q List.mem_cons_self
      show n ∈ d.known.filter _ ↔ _
      rw [List.mem_filter, List.all_eq_true]
      constructor
      · rintro ⟨m, r⟩
        refine ⟨⟨d, List.mem_cons_self, m⟩, fun c hc => ?_⟩
        rcases List.mem_cons.mp hc with e | hc
        · rw [show c = d from congrArg (·.rule) e]; exact m
        · have := r _ hc; rw [hold_known, List.contains_iff_mem] at this; exact this
      · rintro ⟨_, r⟩
        refine ⟨r d List.mem_cons_self, fun c hc => ?_⟩
        obtain ⟨c, rfl⟩ := all c (List.mem_cons_of_mem _ hc)
        rw [hold_known, List.contains_iff_mem]; exact r c (List.mem_cons_of_mem _ hc)
theorem Fits.rule (w p k allow new known) : t.rule w p k allow new known = Model.rule h w p k allow new known := by
  unfold Tables.rule Model.rule; rw [i.news]
theorem Fits.partOf (n) : t.partOf n = Model.partOf h n := by
  unfold Tables.partOf Model.partOf
  rw [Model.highest_same (b := ((Model.acts h).filter (·.name == n)).map (·.part)) fun p => ?_]
  simp only [List.mem_map, List.mem_filter, Model.mem_acts, beq_iff_eq, ← i.acts.acts]
  exact ⟨fun ⟨q, m, e⟩ => ⟨q.1, ⟨q, m, rfl⟩, e⟩, fun ⟨_, ⟨q, m, e'⟩, e⟩ => ⟨q, m, e' ▸ e⟩⟩
theorem Fits.current (w p k also) : t.current w p k also = Model.current h w p k also := by
  unfold Tables.current Model.current
  have o := i.rules.rights w p k
  refine Model.highest_same fun n => ?_
  simp only [List.mem_map, List.mem_filter, o.yes, Model.mem_rules, Bool.and_eq_true, concerns_iff]
  constructor
  · rintro ⟨_, ⟨⟨r, rfl, a, b, c⟩, l, d⟩, e⟩; exact ⟨r, ⟨a, ⟨⟨b, c⟩, (lasts_iff ..).mpr ((last_iff o).mp l)⟩, d⟩, e⟩
  · rintro ⟨r, ⟨a, ⟨⟨b, c⟩, l⟩, d⟩, e⟩; exact ⟨_, ⟨⟨r, rfl, a, b, c⟩, (last_iff o).mpr ((lasts_iff ..).mp l), d⟩, e⟩
theorem Fits.last (p) : t.last p = Model.last h p := highest_eq fun n => by
  rw [i.counting, Model.names_of]; simp only [Model.mem_acts, Bool.and_eq_true, beq_iff_eq]
  exact exists_congr fun x => ⟨fun ⟨a, b, c, d⟩ => ⟨⟨a, c, d⟩, b⟩, fun ⟨⟨a, c, d⟩, b⟩ => ⟨a, b, c, d⟩⟩
theorem Fits.deed (me item new) : t.deed me item new = Model.act me h item new := by
  unfold Tables.deed Model.act; simp only [i.partOf, i.current, i.news]
theorem Fits.write (me item new) : t.write me item new = Model.write me h item new := by
  unfold Tables.write Model.write; rw [i.deed, i.partOf, i.last]
theorem Fits.remove (me item new) : t.remove me item new = Model.remove me h item new := by unfold Tables.remove Model.remove; rw [i.deed]
theorem Fits.erase (me item new) : t.erase me item new = Model.erase me h item new := by unfold Tables.erase Model.erase; rw [i.deed]
theorem Fits.bringBack (me item new) : t.bringBack me item new = Model.bringBack me h item new := by
  unfold Tables.bringBack Model.bringBack
  simp only [i.deed, i.current, sorted_eq]
  rw [Model.inOrder_same (b := ((Model.acts h).filter (Model.hides h item)).map (·.name)) fun n => ?_]
  rw [Model.names_of, Model.names_of]
  refine exists_congr fun x => and_congr_left fun _ => ?_
  rw [i.acts.hiders, Model.mem_acts, and_assoc]
  refine and_congr_right fun s => ⟨fun ⟨m, q⟩ => i.hides item s m ▸ q, fun q => ?_⟩
  have m := (Model.hides_iff.mp q).1; exact ⟨m, (i.hides item s m).symm ▸ q⟩
end
end Ecrdt.Quick
