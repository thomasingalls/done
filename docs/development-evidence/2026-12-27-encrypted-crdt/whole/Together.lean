import PlacedGround
import Handing
/-! **All of it in a row, for managers in ranks.** From the front: whose device something is, with shutting out, leaving and the recovery secret (`devices`). That it takes two to settle (`twoSettle`). That managers can raise how much is kept (`raising`). People who came by an invitation (`entries`). And managers in ranks, whose first place can be handed on and can pass to a successor (`placed`).

    Each of these was proved once, for whatever stands behind it. So the same holds for managers who are all equal as soon as they say `Mute` of themselves (what says that something is settled changes nobody's right). -/
namespace Ecrdt.One

theorem entries_plainly {a : Deciding} (P : a.Plainly) : (entries a).Plainly := fun r hs m => .inl (P r hs (m.resolve_right fun z => nomatch z.guest))
/-- What settles something says nothing about who came. -/
theorem settles_idle {s : Record} (e : s.settles) {a : Deciding} {x} : ¬ Counter a x s := fun c => by
  obtain ⟨v, b, _, t, _⟩ := settles_says e
  rcases c with c | c | ⟨_, _, _, b'⟩ | ⟨_, _, _, b', _⟩
  · obtain ⟨_, _, b', t'⟩ := Record.also_word c; rw [b] at b'; cases b'; rw [t] at t'; cases t'
  · obtain ⟨_, _, b', t'⟩ := Record.also_word c; rw [b] at b'; cases b'; rw [t] at t'; cases t'
  · rw [b] at b'; cases b'; cases t
  · rw [b] at b'; cases b'; cases t
theorem entries_mute {a : Deciding} (M : a.Mute) : (entries a).Mute := fun {h s} e nt => by
  have ⟨m, n, k, c⟩ := M e nt
  have ns : ∀ v l, s.body ≠ .says (.stop v .manage l) := fun v l q => by obtain ⟨_, b, _, t, _⟩ := settles_says e; rw [q] at b; cases b; cases t
  have like : ∀ {p w x}, (desk a (.record s :: h) p).Like (desk a h p) w x := fun {p w x} =>
    more_like (settles_idle e) (ns w) (fun t l _ b => c t fun q => ns w l (q ▸ b)) (fun t i _ => c t fun q => settles_idle e (q ▸ i)) fun t y _ _ _ _ => m t y
  refine ⟨fun r x => or_congr (m r x) (by_same fun _ => like), fun w p x => or_congr (n w p x) (in_same fun _ => like), k, fun t ne => or_congr (c t ne) (and_congr (here_beside ne) (exists_congr fun v => exists_congr fun x => and_congr_right fun _ => by_same fun _ => like))⟩
/-- **Managers in ranks, with everything of this layer that stands behind the devices.** -/
noncomputable def standing (F : Founding) (g : Grouping) : Deciding := twoSettle F.settlers (raising (entries (Placed.placed F g)))
theorem standing_inner (F : Founding) (g : Grouping) : (standing F g).Inner := by
  have B := Placed.placed_ground F g
  have P : (entries (Placed.placed F g)).Plainly := entries_plainly (Placed.placed_plainly F g)
  have M : (entries (Placed.placed F g)).Mute := entries_mute (Placed.placed_mute F g)
  exact twoSettle_inner (raising_inner (entries_inner B) P) (raising_mute (entries_inner B).lawful P M)
/-- **With devices in front all laws hold**, also that nobody does anything in somebody else's name. -/
theorem standing_with_devices (named : Who → Device → Prop) (secret : Who → Key) (F : Founding) (g : Grouping) :
    (devices named secret (standing F g)).Lawful ∧ (devices named secret (standing F g)).Frank ∧ (devices named secret (standing F g)).Writes ∧ (devices named secret (standing F g)).Owned named (Mine.Shows named secret) :=
  devices_inner named secret (standing_inner F g)

/-! ## Managers who are all equal -/
namespace Equals
open Ecrdt.Equal (Roll Point)
open Choice
theorem equal_mute (c : Choice) : (equal c).Mute := fun {h s} e nt => by
  obtain ⟨v, b, la, t, _⟩ := settles_says e
  have d : s.managers = .nothing := by unfold Record.managers; rw [b]; cases v <;> first | rfl | (cases la; done) | (cases t; done)
  have far : ∀ w y, Far s w y := fun w y => ⟨fun _ _ q => (by rw [b] at q; cases q; cases t), fun _ q => (by rw [b] at q; cases q; cases t)⟩
  have ⟨un, mute⟩ := not_or.mp nt
  -- Nobody reads it, or nothing in it says who came first.
  have se : ∀ p, c.SameEnd h (.record s :: h) p := fun p => by
    by_cases home_ : s.doc = home
    · by_cases n : nobody c h s.who
      · exact (nobody_mute n p fun _ => un).1
      · have ⟨_, m⟩ := not_or.mp fun t => mute ⟨n, t⟩
        have ⟨m1, _⟩ := not_or.mp m
        exact dumb_mute (fun _ => no_stop d) fun e => ⟨d, fun sp => m1 ⟨by rw [e, list_list], e ▸ sp⟩⟩
    · have e : ∀ p, At (.record s :: h) p = At h p := fun p => at_less fun q => home_ q.1
      have ⟨e1, e2, _⟩ := same_at (c := c) (e p) (e (c.list p))
      exact ⟨fun t => by rw [e1], fun t _ e => by rw [e2]⟩
  have may_ : ∀ r x, (equal c).may (.record s :: h) r x ↔ (equal c).may h r x := fun r x => (may_mute (se _) fun _ _ => ⟨.inl (far _ _), fun _ _ => .inl (far _ _)⟩).1
  exact ⟨may_, fun w p x => now_mute (se _) fun _ _ => ⟨.inl (far _ _), fun _ _ => .inl (far _ _)⟩, fun _ _ => rfl, fun r ne => counts_by (here_beside ne) fun _ y _ _ => may_ r y⟩
end Equals
/-- Managers who are all equal, with what stands in front of them in ranks as well. -/
noncomputable def plainEqual (named : List Who) (c : Equals.Choice) : Deciding := twoSettle named (raising (entries (Equals.equal c)))
/-- **Managers who are all equal, with all of this in front**: whatever an application chooses, how many it takes and whether somebody owns the document. Whoever owns it hands it to nobody (`noHands`). -/
noncomputable def standingEqual (named : List Who) (c : Equals.Choice) : Deciding := noHands.front (plainEqual named c)
theorem plainEqual_inner (named : List Who) (c : Equals.Choice) : (plainEqual named c).Inner := by
  have B := Equals.equal_ground c
  have P : (entries (Equals.equal c)).Plainly := entries_plainly (Equals.equal_plainly c)
  have M : (entries (Equals.equal c)).Mute := entries_mute (Equals.equal_mute c)
  exact twoSettle_inner (raising_inner (entries_inner B) P) (raising_mute (entries_inner B).lawful P M)
theorem standingEqual_inner (named : List Who) (c : Equals.Choice) : (standingEqual named c).Inner := Sieve.inner noHands_good noHands_between (plainEqual_inner named c)
theorem standingEqual_with_devices (names : Who → Device → Prop) (secret : Who → Key) (named : List Who) (c : Equals.Choice) :
    let a := devices names secret (standingEqual named c); a.Lawful ∧ a.Frank ∧ a.Writes ∧ a.Owned names (Mine.Shows names secret) := devices_inner names secret (standingEqual_inner named c)
end Ecrdt.One
