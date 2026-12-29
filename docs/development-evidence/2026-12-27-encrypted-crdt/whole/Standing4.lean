import Together
/-! **Whoever came to stand first stays in the line, whatever becomes of anybody's devices** (RIGHTS-34, RIGHTS-15). `Placed.stood_stays` says so of managers in ranks by themselves. With devices in front, what was signed can stop being evidence: somebody finds the phone of whoever stood there before, and writes on it that the laptop is out on which the successor was named. It holds all the same, because every word on which a place in the line rests is for good (`Word.lasts`). -/
namespace Ecrdt.One
namespace Placed
variable {F : Founding}

/-- By words like these the first place goes from one to the next, and by no others. -/
def Record.passes (r : Record) : Prop := (∃ x k l, r.body = .says (.hand x k l)) ∨ (∃ n, r.body = .says (.takeOver n)) ∨ (∃ n, r.body = .says (.agree n)) ∨ ∃ w d, r.body = .says (.follows .manage w d)
theorem passes_lasts {r : Record} (p : Record.passes r) : ∃ v, r.body = .says v ∧ v.lasts = true := by
  rcases p with ⟨_, _, _, b⟩ | ⟨_, b⟩ | ⟨_, b⟩ | ⟨_, _, b⟩ <;> exact ⟨_, b, rfl⟩
theorem yes_by {T U : Record → Prop} (up : ∀ r, T r → Record.passes r → U r) {n d w} (y : Yes T n d w) : Yes U n d w :=
  have ⟨a, e, t, w, b, z⟩ := y; ⟨a, e, up a t (.inr (.inr (.inl ⟨_, b⟩))), w, b, z⟩
/-- So nothing else is asked for. -/
theorem could_by {T U : Record → Prop} (up : ∀ r, T r → Record.passes r → U r) {l C x e} (c : Could F T l C x e) : Could F U l C x e := by
  refine ⟨c.1.imp (fun ⟨a, ⟨s, b, c, d, m⟩, ⟨k, i, bh, z⟩, y⟩ => ?_) fun ⟨a, b, N, c, s, d, i, j, k, wait, day, b1, b2, b3, m⟩ => ?_, c.2⟩
  · exact ⟨up _ a (.inl ⟨_, _, _, bh⟩), ⟨s, b, c, d, half_up (fun _ => And.imp (yes_by up) (wanted_of fun r t b => up r t (.inr (.inr (.inl ⟨_, b⟩))))) m⟩, ⟨k, i, bh, z⟩, y.imp id (yes_by up)⟩
  · exact ⟨up _ a (.inr (.inl ⟨_, b2⟩)), b, N, up _ c (.inr (.inr (.inr ⟨_, _, b1⟩))), s, d, i, j, k, wait, day, b1, b2, b3, half_up (fun _ => Or.imp id (yes_by up)) m.1, m.2.imp fun _ => And.imp id (And.imp id (yes_by up))⟩
theorem stood_by {T U : Record → Prop} (up : ∀ r, T r → Record.passes r → U r) (down : ∀ r, U r → Record.passes r → T r) : (∀ n, going F T n = going F U n) ∧ stood F T = stood F U ∧ ∀ l C x e, Could F T l C x e ↔ Could F U l C x e := by
  have same : ∀ l C x e, Could F T l C x e ↔ Could F U l C x e := fun l C x e => ⟨could_by up, could_by down⟩
  have nx : next F T = next F U := funext fun l => by
    have : Comes F T l = Comes F U l := by unfold Comes; rw [show Could F T l = Could F U l from funext fun C => funext fun x => funext fun e => propext (same l C x e)]
    unfold next; rw [this]
  have go : going F T = going F U := funext fun n => by induction n with
    | zero => rfl
    | succ n ih => unfold going; rw [nx, ih]
  exact ⟨fun n => congrFun go n, by unfold stood; rw [nx, go], same⟩

open Classical in
/-- Only these. -/
noncomputable def passing (h : List Fact) : List Fact := h.filter fun | .record r => decide (Record.passes r) | _ => false
open Classical in
theorem mem_passing {h : List Fact} {r : Record} : all_ (passing h) r ↔ all_ h r ∧ Record.passes r := by
  unfold passing
  constructor
  · rintro ⟨⟨m, d⟩, p⟩; have ⟨a, b⟩ := List.mem_filter.mp m; exact ⟨⟨⟨a, d⟩, p⟩, of_decide_eq_true b⟩
  · rintro ⟨⟨⟨m, d⟩, p⟩, z⟩; exact ⟨⟨List.mem_filter.mpr ⟨m, decide_eq_true z⟩, d⟩, p⟩
theorem passing_same (h : List Fact) : (∀ n, going F (all_ h) n = going F (all_ (passing h)) n) ∧ stood F (all_ h) = stood F (all_ (passing h)) ∧ ∀ l C x e, Could F (all_ h) l C x e ↔ Could F (all_ (passing h)) l C x e :=
  stood_by (fun _ a p => mem_passing.mpr ⟨a, p⟩) fun _ a _ => (mem_passing.mp a).1

open Classical in
/-- **Whoever stood first stays in the line, whatever turns up**, with any step in front that lets words stay which are for good (`Sieve.Good.lasts`). As long as of two words for one place no more people say yes to both than may lie. -/
theorem first_stays {S : Sieve} (G : S.Good) {h k : List Fact} (sub : ∀ f ∈ h, f ∈ k) (one : OneName k) (once : SaysOnce F (S.sift k)) : stood F (all_ (S.sift h)) <:+ stood F (all_ (S.sift k)) := by
  rw [(passing_same (S.sift h)).2.1, (passing_same (S.sift k)).2.1]
  have same := passing_same (F := F) (S.sift k)
  have back : ∀ {r}, Here (passing (S.sift k)) r → Here k r := fun a => ⟨(Sieve.mem_sift.mp (List.mem_filter.mp a.1).1).1, a.2⟩
  refine (stood_stays (fun f m => ?_) (fun r t a b e => one r t (back a) (back b) e) (fun n C C' x x' e e' a b nn G' nd all => ?_)).1
  · unfold passing at m ⊢
    have ⟨a, b⟩ := List.mem_filter.mp m
    refine List.mem_filter.mpr ⟨?_, b⟩
    cases f with
    | record r =>
      obtain ⟨v, bv, l⟩ := passes_lasts (of_decide_eq_true b)
      have ⟨mh, kp⟩ := Sieve.mem_sift.mp a
      exact Sieve.mem_sift.mpr ⟨sub _ mh, fun r' o => by
        rcases o with o | ⟨_, _, o⟩ <;> cases o
        exact G.lasts bv l sub (kp r (.inl rfl))⟩
    | _ => cases b
  · rw [← same.1 n] at a b
    exact once n C C' x x' e e' ((same.2.2 _ _ _ _).mpr a) ((same.2.2 _ _ _ _).mpr b) nn G' nd fun d m => (all d m).imp (Or.imp (yes_by fun _ a _ => (mem_passing.mp a).1) id) (Or.imp (yes_by fun _ a _ => (mem_passing.mp a).1) id)
end Placed

/-- **For what an application gets, with devices in front**: whoever came to stand first, by a handing over or as a successor, stays in the line, whatever anybody signs later on any device, also that a laptop is out, or that somebody has gone. -/
theorem first_stays_with_devices (names : Who → Device → Prop) (secret : Who → Key) (F : Founding) {h k : List Fact} (sub : ∀ f ∈ h, f ∈ k) (one : OneName k) (once : Placed.SaysOnce F ((ownDevices names secret).sift k)) :
    Placed.stood F (Placed.all_ ((ownDevices names secret).sift h)) <:+ Placed.stood F (Placed.all_ ((ownDevices names secret).sift k)) := Placed.first_stays (ownDevices_good names secret) sub one once
end Ecrdt.One
