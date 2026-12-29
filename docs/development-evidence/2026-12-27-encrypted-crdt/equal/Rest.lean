import Keeps
/-! **Where nothing is open, things go on step by step.** Whoever makes the next change has heard everything. Then what it does can be worked out from how things stand (`Roll.step`), whatever the application chose.
    How things stand is the list, whose it is, and what has been said and still waits for others. -/
namespace Ecrdt.Equal
variable {S : Type} {w : Signed S} {A V : S → Prop} {first L own : Who → Prop} {r : Roll S}

/-- Nothing is open, and this is how things stand. -/
def Rest (w : Signed S) (A : S → Prop) (first : Who → Prop) (r : Roll S) : Prop := ∃ t, Goes w A (start w first) t ∧ (∀ n, ¬ Live w A t n) ∧ t.roll = r
theorem Rest.shown (h : Rest w A first r) : Shown w A first r.has r.owner := let ⟨_, g, n, e⟩ := h; e ▸ rest_shown g n
theorem Rest.comes (h : Rest w A first r) {e : Roll S} : Comes w A (start w first) e ↔ e = r := let ⟨_, g, n, q⟩ := h; q ▸ rest_comes g n
theorem Shown.rest (few : Few A) (ground : Grounded w A) (h : Shown w A first L own) : ∃ r, Rest w A first r ∧ r.has = L ∧ r.owner = own :=
  let ⟨t, g, n, l, o⟩ := shown_rest few ground h; ⟨t.roll, ⟨t, g, n, rfl⟩, l, o⟩
theorem Rest.said (h : Rest w A first r) {m : S} (s : r.said m) : A m := let ⟨_, g, _, e⟩ := h; goes_done g m (goes_said (fun _ => False.elim) g m (e ▸ s))
theorem Rest.full (h : Rest w A first r) {v : S} (aft : ∀ n, A n → w.after v n) : Full w r v := let ⟨_, g, _, e⟩ := h; e ▸ goes_full (fun n a => (aft n a).1) (start_full first v) g
theorem Rest.owned (h : Rest w A first r) : Owned r := let ⟨_, g, _, e⟩ := h; e ▸ goes_owned (start_owned first) (start_tidy first) g
theorem Rest.tidy (h : Rest w A first r) : Tidy w r := let ⟨_, g, _, e⟩ := h; e ▸ goes_tidy (start_tidy first) g
/-- **The next change does what it does to how things stand, and nothing is open after it.** -/
theorem Rest.step (h : Rest w A first r) {v : S} (one : ∀ l, w.does v ≠ .these l) (aft : ∀ n, A n → w.after v n) : Rest w (Both A (· = v)) first (r.step w v) := by
  obtain ⟨t, g, none, rfl⟩ := h
  have fo : Follows w A (· = v) := fun n m a e => e ▸ aft n a
  have na : ¬ A v := fun a => (aft v a).2 (w.self v)
  have lv : ∀ n, Live w (Both A (· = v)) t n → n = v := fun n l => l.here.resolve_left fun a => none n (live_back fo.no l a)
  by_cases l : Live w (Both A (· = v)) t v
  · have f : First w (Both A (· = v)) t (· = v) := ⟨⟨v, rfl⟩, fun n e => e ▸ l, fun c y _ ly ny => absurd (lv y ly) ny, ⟨_, (ends_one _).mpr rfl⟩,
      fun e e' x x' p => by rw [(ends_one e).mp x, (ends_one e').mp x']; exact ⟨.rfl, .rfl⟩⟩
    have next : Next w (Both A (· = v)) t (· = v) := ⟨f, fun K' k n e => by obtain ⟨u, ku⟩ := k.some; exact e ▸ lv u (k.live u ku) ▸ ku⟩
    exact ⟨_, (goes_more fo g).on t _ next, live_gone f fun n h => lv n h, fix_one ..⟩
  · refine ⟨t, goes_more fo g, fun n h => l (lv n h ▸ h), ?_⟩
    exact (then_idle one fun d m => l (.on v (.inr rfl) (fun d => na (goes_done g v d)) d m)).symm
theorem Rest.row {vs : List S} : ∀ {A r}, Rest w A first r → (∀ v ∈ vs, ∀ l, w.does v ≠ .these l) → Row w A vs → Rest w (Both A (· ∈ vs)) first (vs.foldl (Roll.step w) r) := by
  induction vs with
  | nil => intro A r h _ _; rwa [show Both A (· ∈ ([] : List S)) = A from funext fun n => propext ⟨fun h => h.elim id (by simp), .inl⟩]
  | cons v vs ih =>
    intro A r h one row
    have p := List.pairwise_cons.mp row.row
    have := ih (h.step (one v (.head _)) (row.all v (.head _))) (fun u m => one u (.tail _ m)) ⟨fun u m n a => a.elim (row.all u (.tail _ m) n) fun e => e ▸ p.1 u m, p.2⟩
    rwa [show Both (Both A (· = v)) (· ∈ vs) = Both A (· ∈ v :: vs) from funext fun n => propext (by simp only [Both, List.mem_cons, or_assoc])] at this
/-- Nobody waits, if nobody waited, and what this says comes about at once or is about somebody else. -/
theorem Rest.calm (h : Rest w A first r) (q : Quiet w r) : Calm w A first := fun _ c => h.comes.mp c ▸ q
end Ecrdt.Equal
