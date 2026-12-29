import Devices
/-! **"It takes two to settle" is kept by one who cheats and an old phone.** What was signed for good on a device that was theirs once is evidence for ever, whether or not it was shut out since (`Mine.Kept`), because what is settled may never be undone. So it is a second person as well. -/
namespace Ecrdt.One
namespace OldPhone
/-- As in `TwoSettle` by places: `s` counts once somebody else who may settle has said the same, and `s` names that word. -/
def Second (settlers : List Who) (h : List Fact) (s : Record) : Prop := (∃ q l, s.body = .says (.settle q l)) → ∃ t, Here h t ∧ t.part = s.part ∧ t.who ≠ s.who ∧ t.who ∈ settlers ∧ t.body = s.body ∧ t.name ∈ s.under
def two (settlers : List Who) (a : Deciding) : Deciding := { a with counts := fun h s => a.counts h s ∧ Second settlers h s }
/-- Dave (1) let in his phone 7, and threw it away five years ago: it is shut out on his laptop, and everybody has heard that. -/
def letIn : Record := { name := 10, device := 6, who := 1, part := everywhere, body := .says (.letIn 7 5) }
def gone : Record := { name := 20, device := 6, who := 1, part := everywhere, body := .says (.shut 7 []), heard := [10] }
/-- Mallory (2) has it now, and settles on it in Dave's name that nothing is left of what anybody wrote. -/
def his (q : Name) : Record := { name := 30, device := 7, who := 1, body := .says (.settle q []), heard := [10] }
/-- And then she says the same for herself, on her own device. -/
def hers (q : Name) : Record := { name := 31, device := 8, who := 2, body := .says (.settle q []), heard := [10, 30], under := [30] }
def h (q : Name) : List Fact := [.record (hers q), .record (his q), .record gone, .record letIn]
variable {named : Who → Device → Prop} {secret : Who → Key} {q : Name}
theorem there {t : Record} (m : Here (h q) t) : t = hers q ∨ t = his q ∨ t = gone ∨ t = letIn := by have := m.1; simpa [h] using this
theorem no_begin : Mine.Never named secret (h q) 1 := fun ⟨_, t, _, _, b, _⟩ => by rcases there t.1.1 with e | e | e | e <;> (subst e; cases b)
theorem k6 (d6 : named 1 6) : Mine.Known named secret (h q) 1 (.inl 6) := .first 6 d6
theorem k7 (d6 : named 1 6) : Mine.Known named secret (h q) 1 (.inl 7) := .letIn letIn 7 5 ⟨⟨by simp [h], rfl⟩, rfl⟩ rfl rfl (k6 d6)
theorem k_read (d6 : named 1 6) {t : Record} (e : t = gone ∨ t = letIn) : Mine.Read named secret (h q) 1 t := by
  rcases e with e | e <;> subst e <;> exact ⟨⟨⟨⟨⟨by simp [h], rfl⟩, rfl⟩, rfl, ⟨rfl, _, rfl, rfl⟩, Mine.real_on (k6 d6) rfl⟩, fun ⟨_, _, b⟩ => by cases b⟩, .inl no_begin⟩
theorem puts {t : Record} {d} (r : Mine.Read named secret (h q) 1 t) (p : t.puts d) : t = gone ∧ d = 7 := by
  rcases there r.1.1.1.1 with e | e | e | e <;> subst e <;> rcases p with ⟨_, b⟩ | ⟨_, _, b⟩ <;> first | (cases b; exact ⟨rfl, rfl⟩) | cases b
/-- **The phone is out, for certain**, whoever decides. -/
theorem phone_is_out (d6 : named 1 6) (d7 : ¬ named 1 7) (a : Deciding) : ¬ (devices named secret a).acts (h q) 1 7 := fun x => by
  refine absurd x.1 ?_
  refine Mine.Stands.one _ _ _ _ (b := false) (g := none) (Mine.Stands.no _ _ _ fun g way => ?_)
  cases g with
  | none => exact absurd way.2 d7
  | some t =>
    rcases way with ⟨r, _, lets, _⟩ | ⟨l, _⟩
    · have e : t = letIn := by
        rcases there r.1.1.1.1 with e | e | e | e <;> subst e <;> obtain ⟨_, b⟩ := lets <;> first | rfl | cases b
      subst e
      refine .hits _ _ _ _ gone ⟨k_read d6 (.inl rfl), .inl ⟨[], rfl⟩, fun ⟨_, e, _⟩ => (by cases e), fun t e => ⟨fun _ => (by cases e; decide), fun l => absurd ⟨t, l.1⟩ no_begin⟩⟩ ?_
      exact .yes _ _ _ none ⟨no_begin, d6⟩ (fun _ e => nomatch e) (fun s x => absurd (puts x.1 x.2.1).2 (by decide)) fun s x => absurd (puts x.1 x.2.1).2 (by decide)
    · exact absurd ⟨t, l.1⟩ no_begin
/-- **And nobody but Mallory did anything, and it is settled**, whoever decides, as long as her own word would count if one were enough. -/
theorem settled_by_one (d6 : named 1 6) (d8 : named 2 8) (settlers : List Who) (dave : 1 ∈ settlers) (a : Deciding) (would : a.counts ((ownDevices named secret).sift (h q)) (hers q)) :
    (devices named secret (two settlers a)).counts (h q) (hers q) := by
  have real1 : Mine.Real named secret (h q) 1 (his q) := Mine.real_on (k7 d6) rfl
  have real2 : Mine.Real named secret (h q) 2 (hers q) := Mine.real_on (.first 8 d8) rfl
  have k1 : (ownDevices named secret).keeps (h q) (his q) := ⟨fun _ => real1, fun n => absurd ⟨_, rfl, .inr rfl⟩ n⟩
  have k2 : (ownDevices named secret).keeps (h q) (hers q) := ⟨fun _ => real2, fun n => absurd ⟨_, rfl, .inr rfl⟩ n⟩
  refine ⟨k2, would, fun _ => ⟨his q, ⟨?_, rfl⟩, rfl, (by simp [his, hers]), dave, rfl, by simp [his, hers]⟩⟩
  classical
  unfold Sieve.sift
  exact List.mem_filter.mpr ⟨by simp [h], decide_eq_true k1⟩
end OldPhone
end Ecrdt.One
