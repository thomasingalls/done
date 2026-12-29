import People9
/-! **What each half of `Deciding.Owned` forbids.** Six mistakes by somebody who has devices in front, and forgets one thing. -/
namespace Ecrdt.One
open Ranks
section
variable {named : Who → Device → Prop} {secret : Who → Key} {code : List Fact → Who → Key → Prop} {g : Grouping}
/-- As long as nobody but device 13 itself said that 13 is Alice's, it never came to be hers. -/
theorem never13 {h : List Fact} (no : ¬ named 0 13) (none_ : ∀ s, At h everywhere s → s.device = 13 ∧ ∀ z l, s.body ≠ .says (.begin_ z l)) : ¬ Came named code h 0 13 := fun x => by
  have go : ∀ {d}, Came named code h 0 d → d = 13 → False := fun x => by
    induction x with
    | first _ is => rintro rfl; exact no is
    | letIn s d k m _ _ _ ih => exact fun _ => ih (none_ s m).1
    | again s z l m _ b _ => exact fun _ => (none_ s m).2 z l b
  exact go x rfl
theorem only {r t : Record} (m : Here [.record r] t) : t = r := by have := m.1; simpa using this

/-- 1. Mallory's device says "I am Alice's as well", in her name. **It is read who says it, and not on which device.** -/
def trusting (a : Deciding) : Deciding := { a with acts := fun h w d => a.acts h w d ∨ ∃ s k, Here h s ∧ s.who = w ∧ s.body = .says (.letIn d k) }
def mine_ : Record := { name := 1, device := 13, who := 0, part := everywhere, body := .says (.letIn 13 5) }
theorem trusting_breaks_Owned (no : ¬ named 0 13) (a : Deciding) : ¬ (trusting a).Owned named code := fun own =>
  never13 no (fun s m => by rw [only m.1]; exact ⟨rfl, nofun⟩) (own.1 (h := [.record mine_]) (w := 0) (d := 13) (.inr ⟨mine_, 5, ⟨.head _, rfl⟩, rfl, rfl⟩))

/-- 2. Words are looked at closely. **What somebody writes and deletes is taken as it comes**, because there is so much of it. -/
noncomputable def hurriedOnActs (named : Who → Device → Prop) (secret : Who → Key) (g : Grouping) : Deciding := { devices named secret (ranks g) with may := fun h r x => (devices named secret (ranks g)).may h r x ∨ ¬ r.isWord ∧ (ranks g).may h r x }
def deletesAll : Record := { name := 1, device := 13, who := 0, part := 1, body := .does [] }
theorem no_counts {h : List Fact} {s : Record} (acts : ∀ t, Here h t → ¬ t.isWord) : ¬ (ranks g).counts h s := fun c => acts s ((ranks_lawful g).here c).1 ((ranks_lawful g).here c).2
theorem hurriedOnActs_breaks_Owned (no : ¬ named 0 13) : ¬ (hurriedOnActs named secret g).Owned named code := fun own => by
  have act : ¬ deletesAll.isWord := fun ⟨_, b⟩ => by cases b
  rcases own.2.1 (h := []) (r := deletesAll) (x := .add) (.inr ⟨act, first_has rfl⟩) with c | c | ⟨s, _, _, _, _, c, _⟩
  · exact never13 no (fun s m => by rw [only m.1] at m; exact absurd m.2 (by decide)) c
  · exact c.1.1 rfl
  · exact nomatch (Sieve.sift_here.mp ((ranks_lawful g).here c.2).1).1.1

/-- 3. And here it is the other way round: **a word about rights is taken from any device**, "because it is signed". Mallory signs in Alice's name that Bob is out. -/
noncomputable def signedIsEnough (named : Who → Device → Prop) (secret : Who → Key) (g : Grouping) : Deciding := { devices named secret (ranks g) with counts := fun h s => (devices named secret (ranks g)).counts h s ∨ (ranks g).counts h s }
def bobOutHeSays : Record := { name := 1, device := 13, who := 0, body := .says (.today 3) }
theorem signedIsEnough_breaks_Owned (no : ¬ named 0 13) : ¬ (signedIsEnough named secret g).Owned named code := fun own => by
  have c : (ranks g).counts [.record bobOutHeSays] bobOutHeSays := ⟨⟨.head _, rfl⟩, ⟨_, rfl⟩, fun _ _ _ _ => first_has rfl⟩
  rcases own.2.2.1 (h := [.record bobOutHeSays]) (s := bobOutHeSays) (.inr c) with c | ⟨t, _, _, _, _, c, b, _⟩
  · exact never13 no (fun s m => by rw [only m.1] at m; exact absurd m.2 (by decide)) c
  · have : t = bobOutHeSays := c.elim (fun c => only (Sieve.sift_here.mp ((ranks_lawful g).here c.2).1).1) fun c => only ((ranks_lawful g).here c).1
    subst this; cases b

/-- 4. What is refused still uses up room. **So Mallory fills Alice's with a hundred thousand letters in her name**, and hers are refused. -/
noncomputable def countsAll (named : Who → Device → Prop) (secret : Who → Key) (g : Grouping) : Deciding := { devices named secret (ranks g) with once := (ranks g).once }
theorem countsAll_breaks_Owned (no : ¬ named 0 13) : ¬ (countsAll named secret g).Owned named code := fun own =>
  never13 no (fun s m => by rw [only m.1] at m; exact absurd m.2 (by decide)) (own.2.2.2.1 (h := [.record deletesAll]) (r := deletesAll) ⟨.head _, rfl⟩ rfl (.inl rfl))

/-- 5. A word that says that a device is out is obeyed at once, "to be on the safe side", whoever says it. **Mallory says that Alice's laptop is out**, his word does not count, and it is. -/
noncomputable def careful (named : Who → Device → Prop) (secret : Who → Key) (g : Grouping) : Deciding := { devices named secret (ranks g) with acts := fun h w d => (devices named secret (ranks g)).acts h w d ∧ ¬ ∃ s l, Here h s ∧ s.body = .says (.shut d l) }
def laptopOut : Record := { name := 1, device := 13, who := 0, part := everywhere, body := .says (.shut 1 []) }
theorem careful_breaks_Owned (hers : named 0 1) (no : ¬ named 0 13) : ¬ (careful named secret g).Owned named code := fun own => by
  have before : (careful named secret g).acts [] 0 1 := ⟨(devices_owned (ranks_lawful g) (ranks_inner g).free).2.2.2.2.2 hers (fun _ _ m => nomatch m.1), fun ⟨_, _, m, _⟩ => nomatch m.1⟩
  have not_ : ¬ (careful named secret g).counts [.record laptopOut] laptopOut := fun c => by
    rcases (devices_owned (named := named) (secret := secret) (ranks_lawful g) (ranks_inner g).free).2.2.1 (h := [.record laptopOut]) (s := laptopOut) c with c | ⟨t, _, _, _, _, c, b, _⟩
    · exact never13 no (fun s m => by rw [only m.1]; exact ⟨rfl, nofun⟩) c
    · have := only (Sieve.sift_here.mp ((ranks_lawful g).here c.2).1).1; subst this; cases b
  exact ((own.2.2.2.2.1 (h := []) (s := laptopOut) (w := 0) (d := 1) ⟨_, rfl⟩ not_).mpr before).2 ⟨laptopOut, [], ⟨.head _, rfl⟩, rfl⟩

/-- 6. Every device has to be let in, the first one as well. **So nobody ever has one.** -/
noncomputable def noFirst (named : Who → Device → Prop) (secret : Who → Key) (g : Grouping) : Deciding := { devices named secret (ranks g) with acts := fun h w d => (devices named secret (ranks g)).acts h w d ∧ ∃ s k, Here h s ∧ s.who = w ∧ s.body = .says (.letIn d k) }
theorem noFirst_breaks_Owned (hers : named 0 1) : ¬ (noFirst named secret g).Owned named code := fun own => by
  obtain ⟨_, _, _, m, _⟩ := own.2.2.2.2.2 (h := []) hers fun _ _ m => nomatch m.1
  exact nomatch m.1
end
end Ecrdt.One
