import Again
/-! Two histories in which the same things can still matter, and in which the same people went on from the same things, give the same answers. -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A B : S → Prop}

/-- As long as `P` holds the two look the same, and it goes on holding. -/
structure Alike (w : Signed S) (A B : S → Prop) (P : Point S → Prop) : Prop where
  live : ∀ t, P t → ∀ n, Live w B t n ↔ Live w A t n
  before : ∀ t, P t → ∀ c y, Live w A t c → Live w A t y → (Before w B t.roll c y ↔ Before w A t.roll c y)
  on : ∀ t K, P t → First w A t K → P (t.with_ w K)
variable {P : Point S → Prop} (h : Alike w A B P)
include h
theorem Alike.first {t : Point S} (p : P t) (K : S → Prop) : First w B t K ↔ First w A t K := by
  have lv := h.live t p
  exact ⟨fun k => ⟨k.some, fun n kn => (lv n).mp (k.live n kn), fun c y kc ly ny => (h.before t p c y ((lv c).mp (k.live c kc)) ly).mp (k.before c y kc ((lv y).mpr ly) ny), k.can, k.same⟩,
    fun k => ⟨k.some, fun n kn => (lv n).mpr (k.live n kn), fun c y kc ly ny => (h.before t p c y (k.live c kc) ((lv y).mp ly)).mpr (k.before c y kc ((lv y).mp ly) ny), k.can, k.same⟩⟩
theorem Alike.next {t : Point S} (p : P t) (K : S → Prop) : Next w B t K ↔ Next w A t K :=
  ⟨fun k => ⟨(h.first p K).mp k.toFirst, fun K' k' => k.least K' ((h.first p K').mpr k')⟩, fun k => ⟨(h.first p K).mpr k.toFirst, fun K' k' => k.least K' ((h.first p K').mp k')⟩⟩
theorem Alike.goes {s : Point S} (p : P s) (t : Point S) : (Goes w B s t ↔ Goes w A s t) ∧ (Goes w A s t → P t) := by
  have keep : ∀ {t}, Goes w A s t → P t := fun g => by induction g with | here => exact p | on u K _ k ih => exact h.on u K ih k.toFirst
  refine ⟨⟨fun g => ?_, fun g => ?_⟩, keep⟩
  · induction g with | here => exact .here | on u K _ k ih => exact .on u K ih ((h.next (keep ih) K).mp k)
  · induction g with | here => exact .here | on u K g k ih => exact .on u K ih ((h.next (keep g) K).mpr k)
/-- The same last point, and the same can come out from there. -/
theorem Alike.last {s : Point S} (p : P s) (t : Point S) : (Goes w B s t ∧ (∀ K, ¬ Next w B t K) ↔ Goes w A s t ∧ ∀ K, ¬ Next w A t K) ∧
    (Goes w A s t → ∀ e, Ends w t.roll (Live w B t) e ↔ Ends w t.roll (Live w A t) e) := by
  have g := h.goes p t
  constructor
  · constructor
    · rintro ⟨x, stop⟩; have y := g.1.mp x; exact ⟨y, fun K k => stop K ((h.next (g.2 y) K).mpr k)⟩
    · rintro ⟨y, stop⟩; exact ⟨g.1.mpr y, fun K k => stop K ((h.next (g.2 y) K).mp k)⟩
  · intro y e; rw [show Live w B t = Live w A t from funext fun n => propext (h.live t (g.2 y) n)]
omit h
/-- Its maker had heard of one of two changes that were made apart from each other, and not of the other. Only so can anybody say which came first. -/
def Splits (w : Signed S) (A : S → Prop) (x : S) : Prop :=
  ∃ a b, A a ∧ A b ∧ w.does a ≠ .nothing ∧ w.does b ≠ .nothing ∧ ¬ w.knows a b ∧ ¬ w.knows b a ∧ w.knows x a ∧ ¬ w.knows x b
/-- One more thing that says nothing about managers, and nothing about which of two changes came first. -/
theorem alike_dumb {x : S} (no : w.does x = .nothing) (dumb : ¬ Splits w A x) : Alike w A (fun n => n = x ∨ A n) fun _ => True where
  live t _ n := by
    constructor
    · intro l; induction l with
      | on n here new change may => exact .on n (here.resolve_left fun e => change (e ▸ no)) new change may
      | through n g here new change _ lets heard ih => exact .through n g (here.resolve_left fun e => change (e ▸ no)) new change ih lets heard
    · intro l; induction l with
      | on n here new change may => exact .on n (.inr here) new change may
      | through n g here new change _ lets heard ih => exact .through n g (.inr here) new change ih lets heard
  before t _ c y lc ly := by
    have went : ∀ {c y}, Live w A t c → Live w A t y → ¬ w.knows c y → ¬ w.knows y c → ∀ p, Went w (fun n => n = x ∨ A n) p c y ↔ Went w A p c y := fun {c y} lc ly n1 n2 p =>
      ⟨fun ⟨m, i, b, k, r⟩ => ⟨m, i.resolve_left fun e => dumb ⟨c, y, lc.here, ly.here, lc.change, ly.change, n1, n2, e ▸ k, e ▸ r⟩, b, k, r⟩, fun ⟨m, i, r⟩ => ⟨m, .inr i, r⟩⟩
    unfold Before; refine or_congr .rfl (and_congr_right fun n1 => and_congr_right fun n2 => ?_)
    rw [says_congr (fun _ => .rfl) (fun _ => .rfl) (fun p _ => went lc ly n2 n1 p) fun p _ => went ly lc n1 n2 p]
  on _ _ _ _ := trivial
/-- What was once kept was so before, or its maker was let in. -/
theorem ends_kept {G : S → Prop} {r e : Roll S} (x : Ends w r G e) {m : S} (h : e.kept m) : r.kept m ∨ ∃ g, G g ∧ w.lets g (w.by_ m) := by
  refine ends_keeps (P := fun r' => ∀ m, r'.kept m → r.kept m ∨ ∃ g, G g ∧ w.lets g (w.by_ m)) (fun n gn r' ih _ m => ?_) (fun _ _ _ h => h) (fun p hp => .inl hp) x m h
  unfold Roll.with_; split
  · rename_i q e; rintro (⟨b, _⟩ | hp)
    · exact .inr ⟨n, gn, b ▸ .inl e⟩
    · exact ih m hp
  · exact fun ⟨hp, _⟩ => ih m hp
  · rename_i l e; rintro ⟨hp | ⟨b, _⟩, _⟩
    · exact ih m hp
    · exact .inr ⟨n, gn, .inr ⟨l, e, b⟩⟩
  · exact ih m
  · exact ih m
/-- One more thing by somebody whom nobody ever let in. -/
theorem alike_nobody {x : S} : Alike w A (fun n => n = x ∨ A n) fun t => Shut w A (· = x) t ∧ ¬ t.roll.kept x := by
  have eq : (fun n => n = x ∨ A n) = Both A (· = x) := funext fun n => propext Or.comm
  rw [eq]
  refine ⟨fun t h => shut_live h.1, fun t h c y _ _ => ?_, fun t K h k => ⟨shut_with h.1 k, ?_⟩⟩
  · have went : ∀ p, t.roll.has p → ∀ c y, Went w (Both A (· = x)) p c y ↔ Went w A p c y := fun p hp c y =>
      ⟨fun ⟨m, i, b, r⟩ => ⟨m, i.resolve_right fun j => h.1.out m j (b ▸ hp), b, r⟩, fun ⟨m, i, r⟩ => ⟨m, .inl i, r⟩⟩
    unfold Before; rw [says_congr (fun _ => .rfl) (fun _ => .rfl) (fun p hp => went p (hp.elim id (h.1.owned p)) c y) fun p hp => went p (hp.elim id (h.1.owned p)) y c]
  · have no : ∀ e, Ends w t.roll K e → ¬ e.kept x := fun e en k' => (ends_kept en k').elim h.2 fun ⟨g, kg, l⟩ => h.1.stay x rfl g (k.live g kg) l
    obtain ⟨e, en⟩ := k.can
    exact fun k' => k'.elim (fun a => no e en (a e en)) fun ⟨b, _⟩ => h.2 b
end Ecrdt.Equal
