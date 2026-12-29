import Laws
/-! **What an ending has to name can always be written**, and writing it changes nothing. So the law `Spared` asks nobody for anything that they could not do: whoever manages can put somebody out and take away nothing of what is here, however
    many parts there are, and whoever reads one of them is told nothing about the others. -/
namespace Ecrdt.One.Equals
open Ecrdt.Equal (Roll)
open Choice
variable {c : Choice} {h : List Fact}

/-- Everything signed that is here, for whatever document. -/
def Any (h : List Fact) (r : Record) : Prop := .record r ∈ h ∨ ∃ x l, .newer r x l ∈ h
/-- There is a name that nobody has used. -/
theorem new_name (h : List Fact) : ∃ n : Name, ∀ r, Any h r → r.name < n ∧ ∀ m ∈ r.told, m < n := by
  obtain ⟨n, a⟩ := above (h.flatMap fun | .record r => r.name :: r.told | .newer r _ _ => r.name :: r.told | _ => [])
  refine ⟨n, fun r i => ?_⟩
  have all : ∀ m ∈ r.name :: r.told, m < n := fun m mm => a m (List.mem_flatMap.mpr (i.elim (fun i => ⟨_, i, mm⟩) fun ⟨_, _, i⟩ => ⟨_, i, mm⟩))
  exact ⟨all _ (.head _), fun m mm => all m (.tail _ mm)⟩
theorem head_more {s r : Record} (a : Head (.record s :: h) r) : Head h r ∨ r = s := by
  rcases a.1 with m | ⟨x, l, m⟩
  · exact (List.mem_cons.mp m).elim (fun e => .inr (by cases e; rfl)) fun m => .inl ⟨.inl m, a.2⟩
  · exact .inl ⟨.inr ⟨x, l, (List.mem_cons.mp m).resolve_left nofun⟩, a.2⟩
theorem one_more {s : Record} (one : OneHead h) (new : ∀ r, Head h r → r.name ≠ s.name) : OneHead (.record s :: h) := by
  refine ⟨fun r t a b e => ?_, fun r x y l m a b => one.2 r x y l m ((List.mem_cons.mp a).resolve_left nofun) ((List.mem_cons.mp b).resolve_left nofun)⟩
  rcases head_more a with a | a <;> rcases head_more b with b | b
  · exact one.1 r t a b e
  · exact absurd (e.trans (congrArg _ b)) (new r a)
  · exact absurd (e.symm.trans (congrArg _ a)) (new t b)
  · exact a.trans b.symm
/-- As a device writes it for whoever manages: it names what they have that right by, and every word that it has heard and that is near. -/
def write (c : Choice) (h : List Fact) (n : Name) (me : Who) (dev : Device) (p : Part) (w : Who) (l : List Name) : Record :=
  { name := n, device := dev, who := me, part := p, under := (equal c).cites h me p .manage, heard := h.filterMap fun | .record r => some r.name | _ => none, body := .says (.stop w .manage l) }
theorem written {n : Name} (new : ∀ r, Any h r → r.name < n ∧ ∀ m ∈ r.told, m < n) {me w : Who} {dev : Device} {p : Part} {l : List Name} (here : ∀ m ∈ l, ∃ r, Head h r ∧ r.name = m) :
    (equal c).Proper h (write c h n me dev p w l) .manage := by
  refine ⟨rfl, trivial, fun _ m => m, fun t a _ _ => List.mem_filterMap.mpr ⟨_, a.1, rfl⟩, fun m => ?_, fun r a => ⟨Nat.ne_of_lt (new r a.1).1, fun m => Nat.lt_irrefl _ ((new r a.1).2 _ m)⟩⟩
  suffices ∃ r, Any h r ∧ r.name = n from let ⟨r, a, e⟩ := this; Nat.lt_irrefl _ (e ▸ (new r a).1)
  have m : n ∈ (equal c).cites h me p .manage ++ (h.filterMap fun | .record r => some r.name | _ => none) ++ l ++ [] ++ [] := m
  simp only [List.mem_append, List.not_mem_nil, or_false] at m
  rcases m with (m | m) | m
  · obtain ⟨f, i, e⟩ := List.mem_filterMap.mp m
    split at e
    · split at e
      · split at e
        · exact ⟨_, .inl i, Option.some.inj e⟩
        · cases e
      · cases e
    · cases e
  · obtain ⟨f, i, e⟩ := List.mem_filterMap.mp m
    split at e
    · exact ⟨_, .inl i, Option.some.inj e⟩
    · cases e
  · obtain ⟨r, a, e⟩ := here n m; exact ⟨r, a.1, e⟩
section
variable {x : Record} (se : ∀ q, c.SameEnd h (.record x :: h) q)
include se
/-- **Such a list changes nothing.** What anybody may do is as before, and so is who manages, and what is open about that. -/
theorem list_may {w : Who} {l : List Name} (b : x.body = .says (.stop w .manage l)) (r : Record) (y : Right) : mayDo c (.record x :: h) r y ↔ mayDo c h r y := by
  by_cases m : y = .manage
  · subst m; exact (same_answer (se r.part) (P := (·.kept r)) (Q := (·.kept r)) fun _ _ => ⟨.rfl, fun _ _ => .rfl⟩).1
  · have far : Far x r.who y := ⟨fun t q k => (by rw [b] at k; cases k), fun q k => (by rw [b] at k; cases k; exact m rfl)⟩
    exact (may_mute (se r.part) fun _ _ => ⟨.inl far, fun _ _ => .inl far⟩).1
theorem list_now (v : Who) (q : Part) : (nowHas c (.record x :: h) v q .manage ↔ nowHas c h v q .manage) ∧ (open_ c (.record x :: h) v q .manage ↔ open_ c h v q .manage) := by
  have same := fun v => same_answer (se q) (P := (·.has v)) (Q := (·.has v)) fun _ _ => ⟨.rfl, fun _ _ => .rfl⟩
  have no := (same_answer (se q) (P := fun e => ¬ e.has v) (Q := fun e => ¬ e.has v) fun _ _ => ⟨.rfl, fun _ _ => .rfl⟩).2
  have any := (same_answer (se q) (P := fun _ => True) (Q := fun _ => True) fun _ _ => ⟨.rfl, fun _ _ => .rfl⟩).2
  constructor
  · simp only [nowHas, same, any]
  · show (_ ∧ c.Maybe _ q (·.has v) ∧ ¬ (c.Maybe _ q (·.has v) ∧ ¬ c.Maybe _ q fun e => ¬ e.has v)) ↔ (_ ∧ c.Maybe _ q (·.has v) ∧ ¬ (c.Maybe _ q (·.has v) ∧ ¬ c.Maybe _ q fun e => ¬ e.has v))
    rw [(same v).2, no]
end
/-- What was written, with what was here before. -/
def with_ (ds : List Record) (h : List Fact) : List Fact := ds.map .record ++ h
/-- **The lists for all these parts, one after the other.** `me` writes each as a device does. Nothing changes by it, and afterwards whatever `w` did in one of these parts that counts stands on the list there. -/
theorem lists_written (c : Choice) {p : Part} {me w : Who} (dev : Device) (ne : me ≠ w) (at_ : c.list p = p) (ti : Timely h) (one : OneHead h) : ∀ qs : List Part, (∀ q ∈ qs, q ≠ p ∧ c.list q = p) →
    ∃ ds : List Record, (∀ d ∈ ds, d.who = me ∧ d.device = dev ∧ d.doc = home ∧ d.part ∈ qs ∧ ∃ m, d.body = .says (.stop w .manage m)) ∧ Timely (with_ ds h) ∧ OneHead (with_ ds h) ∧
      (∀ r y, mayDo c (with_ ds h) r y ↔ mayDo c h r y) ∧ (∀ v q, (nowHas c (with_ ds h) v q .manage ↔ nowHas c h v q .manage) ∧ (open_ c (with_ ds h) v q .manage ↔ open_ c h v q .manage)) ∧
      ((equal c).Undisputed h p → (equal c).Undisputed (with_ ds h) p) ∧ (∀ o, (equal c).owner (with_ ds h) p o ↔ (equal c).owner h p o) ∧
      (∀ r, Head (with_ ds h) r → r.who = w → Head h r) ∧
      ∀ q ∈ qs, ∃ d m, Here (with_ ds h) d ∧ d.who = me ∧ d.device = dev ∧ d.part = q ∧ d.body = .says (.stop w .manage m) ∧ (∀ t, Here h t → t.name ∈ d.heard) ∧
        ∀ n, n ∈ m ↔ ∃ r, Head h r ∧ r.part = q ∧ r.name = n ∧ r.who = w ∧ mayDo c h r .manage
  | [], _ => ⟨[], fun _ m => absurd m List.not_mem_nil, ti, one, fun _ _ => .rfl, fun _ _ => ⟨.rfl, .rfl⟩, id, fun _ => .rfl, fun _ a _ => a, fun _ m => absurd m List.not_mem_nil⟩
  | q :: qs, all => by
    obtain ⟨ds, shape, t, o, may, now, un, own, old, has_⟩ := lists_written c dev ne at_ ti one qs fun q m => all q (.tail _ m)
    have ⟨qp, ql⟩ := all q (.head _)
    obtain ⟨m, mm⟩ := equal_listed c h w q .manage
    have mm : ∀ n, n ∈ m ↔ ∃ r, Head h r ∧ r.part = q ∧ r.name = n ∧ r.who = w ∧ mayDo c h r .manage := fun n => (mm n).trans ⟨fun k => k.elim (fun ⟨r, a, e, f, g, y⟩ => ⟨r, a, e, f, g, by subst e; exact y⟩)
      fun ⟨_, d, li, _⟩ => absurd (li.2.2.1 ▸ list_list c d.part : c.list q = q) fun e => qp (e.symm.trans ql), fun ⟨r, a, e, f, g, y⟩ => .inl ⟨r, a, e, f, g, by subst e; exact y⟩⟩
    obtain ⟨n, new⟩ := new_name (with_ ds h)
    have up : ∀ r, Head h r → Head (with_ ds h) r := fun r a => ⟨a.1.imp (List.mem_append_right _) fun ⟨x, l, i⟩ => ⟨x, l, List.mem_append_right _ i⟩, a.2⟩
    let d := write c (with_ ds h) n me dev q w m
    have pr : (equal c).Proper (with_ ds h) d .manage := written new fun n i => let ⟨r, a, _, e, _⟩ := (mm n).mp i; ⟨r, up r a, e⟩
    have se : ∀ q', c.SameEnd (with_ ds h) (.record d :: with_ ds h) q' := fun q' => list_idle (fun n a k => (pr.new n ⟨.inl a.1.1, a.1.2⟩).2 (stays_told k)) fun e => qp (by
      have : c.list q = q := by have : q = c.list q' := e; rw [this]; exact list_list c q'
      exact this.symm.trans ql)
    refine ⟨d :: ds, ?_, timely_more t (fun r a => pr.new r ⟨.inl a.1, a.2⟩) pr.itself, one_more o fun r a => (pr.new r a).1, fun r y => (list_may se rfl r y).trans (may r y),
      fun v q' => ⟨(list_now se v q').1.trans (now v q').1, (list_now se v q').2.trans (now v q').2⟩, fun u => undisputed_same_end (se p) (un u), fun o => ?_, fun r a rw_ => ?_, ?_⟩
    · intro e i; rcases List.mem_cons.mp i with rfl | i
      · exact ⟨rfl, rfl, rfl, .head _, m, rfl⟩
      · have ⟨a, b, c, e, f⟩ := shape e i; exact ⟨a, b, c, .tail _ e, f⟩
    · exact ((same_answer (se p) (P := fun e => ∀ v, e.owner v ↔ o = some v) (Q := fun e => ∀ v, e.owner v ↔ o = some v) fun _ _ => ⟨.rfl, fun _ _ => .rfl⟩).2).trans (own o)
    · exact (head_more a).elim (fun a => old r a rw_) fun e => absurd (by rw [← rw_, e]; rfl : me = w) ne
    · intro q' i; rcases List.mem_cons.mp i with rfl | i
      · exact ⟨d, m, ⟨.head _, rfl⟩, rfl, rfl, rfl, rfl, fun t a => List.mem_filterMap.mpr ⟨.record t, List.mem_append_right _ a.1, rfl⟩, mm⟩
      · have ⟨e, m, a, r⟩ := has_ q' i; exact ⟨e, m, ⟨.tail _ a.1, a.2⟩, r⟩
/-- **Whoever manages can put somebody out and take away nothing of what is here**, in however many parts it lies. `me` writes one list for each part in which `w` did something, and then the ending, which names these lists. All that anybody did
    counts as before. And where one manager is enough `w` is out by it, in every part that goes by this list of managers, and nothing counts that they sign from now on. -/
theorem nothing_lost (c : Choice) {p : Part} {me w : Who} (dev : Device) (ne : me ≠ w) (at_ : c.list p = p) (ti : Timely h) (one : OneHead h) (un : (equal c).Undisputed h p) :
    ∃ (ds : List Record) (s : Record), (∀ d ∈ s :: ds, d.who = me ∧ d.device = dev ∧ ∃ l, d.body = .says (.stop w .manage l)) ∧ s.part = p ∧
      (∀ r y, Here h r → ¬ r.isWord → y.ofActs = true → ((equal c).may (.record s :: with_ ds h) r y ↔ (equal c).may h r y)) ∧
      (c.takes ≤ 1 → (equal c).now h me p .manage → ¬ (equal c).owner h p (some w) → ∀ q, c.list q = p → (equal c).ends (.record s :: with_ ds h) s w q .manage) := by
  classical
  obtain ⟨ds, shape, t, o, may, now, un', own, old, has_⟩ := lists_written c dev ne at_ ti one
    ((h.filterMap fun | .record r => some r.part | .newer r _ _ => some r.part | _ => none).filter fun q => decide (q ≠ p ∧ c.list q = p)) fun q m => of_decide_eq_true (List.mem_filter.mp m).2
  obtain ⟨l, li⟩ := equal_listed c (with_ ds h) w p .manage
  obtain ⟨n, new⟩ := new_name (with_ ds h)
  let s := write c (with_ ds h) n me dev p w l
  have pr : (equal c).Proper (with_ ds h) s .manage := written new fun n i => ((li n).mp i).elim (fun ⟨r, a, _, e, _⟩ => ⟨r, a, e⟩) fun ⟨_, d, a, e⟩ => ⟨d, ⟨.inl a.1.1, a.1.2⟩, e⟩
  have up : ∀ r, Here h r → Here (with_ ds h) r := fun r a => ⟨List.mem_append_right _ a.1, a.2⟩
  have said : ∀ q, c.saidIn q .manage = c.list q := fun q => ite_eq_left rfl
  have sp := equal_spares c (s := s) t rfl rfl ((said p).trans at_) pr (fun _ => un' un) (fun n => (li n).mpr) fun r a rw_ rp ra _ => by
    have a' := old r a rw_
    obtain ⟨d, m', hd, _, _, dp, db, knew, all⟩ := has_ r.part (List.mem_filter.mpr ⟨List.mem_filterMap.mpr (a'.1.elim (fun i => ⟨_, i, rfl⟩) fun ⟨x, l, i⟩ => ⟨_, i, rfl⟩), decide_eq_true ⟨rp, (said _).symm.trans ra⟩⟩)
    have ra : c.list r.part = p := (said _).symm.trans ra
    refine ⟨d, m', hd, trivial, dp, db, fun m => (all _).mpr ⟨r, a', rfl, rfl, rw_, (may r .manage).mp m⟩, .inr ⟨rfl, d, ⟨hd, by rw [dp]; exact rp, by rw [dp]; exact ra, m', db, fun k i => ?_⟩, rfl⟩⟩
    obtain ⟨r', b, e, f, g, y⟩ := (all k).mp i
    refine ⟨r', ⟨b.1.imp (List.mem_append_right _) fun ⟨x, l, i⟩ => ⟨x, l, List.mem_append_right _ i⟩, b.2⟩, e.trans dp.symm, f, g, ?_⟩
    have := (may r' .manage).mpr y; rw [dp, ← e]; exact this
  refine ⟨ds, s, fun d m => ?_, rfl, fun r y a _ _ => ((sp r y).1 (.inl ⟨.inl (up r a).1, a.2⟩)).trans (may r y), fun le hers not_ q ql => ?_⟩
  · rcases List.mem_cons.mp m with rfl | m
    · exact ⟨rfl, rfl, l, rfl⟩
    · have ⟨a, b, _, _, e⟩ := shape d m; exact ⟨a, b, e⟩
  · have sure : nowHas c (with_ ds h) me p .manage ∧ ¬ open_ c (with_ ds h) me p .manage := ⟨(now me p).1.mpr hers, (un' un).1 me⟩
    have same : c.list p = c.list q := at_.trans ql.symm
    refine one_ends (p := q) t le (sure_same t same sure) pr ql.symm rfl ne.symm fun x => not_ ((own _).mp ?_)
    exact list_same same.symm (fun _ x => ∀ v, x v ↔ some w = some v) x
end Ecrdt.One.Equals
