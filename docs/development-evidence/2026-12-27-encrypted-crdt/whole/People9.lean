import Devices
import Frank
import Layer4d
/-! **Something bad for each line about a person's own devices** (`Layer4d`). -/
namespace Ecrdt.One
open Ranks
section
variable {named : Who → Device → Prop} {secret : Who → Key} {code : List Fact → Who → Key → Prop} {a : Deciding} {g : Grouping}

/-! ## A list of devices that only grows

    Whoever's device was let in once is on the list for good, as in many programs that have a page "your devices" and a button on it that only hides one. All else is as `devices` says. -/
noncomputable def onceIn (named : Who → Device → Prop) (secret : Who → Key) (a : Deciding) : Deciding := { devices named secret a with acts := fun h w d => Mine.Known named secret h w (.inl d) }
/-- Her laptop (1) let in her phone (2), and puts it out after it was stolen. -/
def phone_ : Record := { name := 10, device := 1, who := 0, part := everywhere, body := .says (.letIn 2 5) }
def stolen_ : Record := { name := 30, device := 1, who := 0, part := everywhere, body := .says (.shut 2 [10]), heard := [10] }
def k_ : List Fact := [.record stolen_, .record phone_]
theorem mem_k {t : Record} (m : Here k_ t) : t = stolen_ ∨ t = phone_ := by have := m.1; simpa [k_] using this
theorem known_phone (first : named 0 1) {h : List Fact} (m : .record phone_ ∈ h) : Mine.Known named secret h 0 (.inl 2) := .letIn phone_ 2 5 ⟨⟨m, rfl⟩, rfl⟩ rfl rfl (.first 1 first)
/-- **What she puts out stays in.** -/
theorem onceIn_breaks_RIGHTS_30 (first : named 0 1) : ¬ RIGHTS_30 named code (onceIn named secret a) := fun line => by
  have only : ∀ {t}, Here [.record phone_] t → t = phone_ := fun m => by have := m.1; simpa using this
  refine ((line (h := [.record phone_]) (s := stolen_) (w := 0) (d := 2) (L := [10]) ⟨id, fun r m => by rw [only m]; decide⟩
    ⟨rfl, rfl, .first 1 first, fun t m _ _ => by rw [only m]; decide, by decide, fun r m => ?_⟩ rfl rfl).2 fun t o e => ?_).1.1 (known_phone first (.tail _ (.head _)))
  · have : r = phone_ := only (m.1.elim (fun i => ⟨i, m.2⟩) fun ⟨_, _, i⟩ => by simp at i)
    subst this; decide
  · rw [only o.1.1] at e; exact absurd e (by decide)
theorem stolen_story (first : named 0 1) : Stolen named code k_ 0 none 2 (· = 2) (fun _ => False) stolen_ where
  since t z l m b := by rcases mem_k m.1.1 with r | r <;> subst r <;> cases b
  said := ⟨⟨⟨.head _, rfl⟩, rfl⟩, rfl, _, rfl, rfl⟩
  puts := ⟨_, rfl⟩
  his := rfl
  hers := by decide
  first x e n := e
  lets t x k o m b e := by rcases mem_k m.1.1 with r | r <;> subst r <;> cases b; exact .inl ⟨rfl, by decide⟩
  came := .first _ first none_some
  held v L m b := by rcases mem_k m.1.1.1 with r | r <;> subst r <;> cases b
/-- **And the thief goes on with it.** (So what this line asks for, `Stolen`, does happen.) -/
theorem onceIn_breaks_RIGHTS_30_after (first : named 0 1) : ¬ RIGHTS_30_after named code (onceIn named secret a) := fun line =>
  (line ⟨id, fun r m => by rcases mem_k m with e | e <;> subst e <;> decide⟩ (stolen_story first)).1 2 rfl (known_phone first (.tail _ (.head _)))
/-- Dave says that he goes. -/
def goes_ : Record := { name := 5, device := 1, who := 0, part := everywhere, body := .says (.leave none []) }
/-- **Dave leaves, and his old tablet goes on for years**: leaving does not work, and does not last. -/
theorem onceIn_breaks_RIGHTS_31 (first : named 0 1) : ¬ RIGHTS_31_leaves named code (onceIn named secret a) ∧ ¬ RIGHTS_31_devices named code (onceIn named secret a) := by
  have only : ∀ {t}, Here [.record goes_] t → t = goes_ := fun m => by have := m.1; simpa using this
  refine ⟨fun line => ?_, fun line => ?_⟩
  · exact (line (h := []) (s := goes_) ⟨id, fun r m => nomatch m.1⟩ ⟨rfl, rfl, .first 1 first, fun t m => (nomatch m.1), by decide, fun r m => m.1.elim (fun i => nomatch i) fun ⟨_, _, i⟩ => nomatch i⟩ rfl rfl).2.1 1 (.first 1 first)
  · have since : Since named code [.record goes_] 0 none := fun t z n o b => by rw [only o.1.1] at b; cases b
    have od : OfDevices [.record goes_] 0 goes_ := ⟨⟨⟨.head _, rfl⟩, rfl⟩, rfl, _, rfl, rfl⟩
    have aw : Aware none goes_ := none_some
    have ti : Timely [.record goes_] := ⟨id, fun r m => by rw [only m]; decide⟩
    refine (line ti since od rfl aw (.inr ⟨.first _ first aw, fun v L o _ _ b => ?_⟩)).1 1 (.first 1 first)
    rw [only o.1.1] at b; cases b
/-- She begins again on a new device, having heard all. -/
def again_ (z : Key) : Record := { name := 50, device := 9, who := 0, part := everywhere, body := .says (.begin_ z []), heard := [10] }
/-- **She begins again with her secret, and the thief's device is still hers.** -/
theorem onceIn_breaks_JOIN_14 (first : named 0 1) : ¬ JOIN_14 named code (onceIn named secret a) := fun line => by
  have only : ∀ {t}, Here [.record phone_] t → t = phone_ := fun m => by have := m.1; simpa using this
  obtain ⟨z, _, all⟩ := line (h := [.record phone_]) (w := 0) ⟨id, fun r m => by rw [only m]; decide⟩
  have two : ∀ {t}, Here [.record (again_ z), .record phone_] t → t = again_ z ∨ t = phone_ := fun m => by have := m.1; simpa using this
  have := (all (again_ z) [] rfl rfl rfl rfl (by simp [again_]) (fun t o => by rw [only o.1.1]; exact .head _) (.inl fun r m _ => by rw [only m]; simp [again_, phone_]) fun r m => by rw [only m]; exact ⟨by simp [phone_], by simp [again_, phone_]⟩).2 [] (· = 2)
    ⟨id, fun r m => by rcases two m with e | e <;> subst e <;> simp [Record.told, Record.honours, Record.takesIn, Record.speaksOf, again_, phone_]⟩ (by simp [again_]) (fun t x o m hd lt _ => ?_) (fun t x m hd _ p => ?_) (fun t z' m sh _ => ?_) fun t t' y z₁ z₂ m _ _ _ e => ?_
  · exact this.2 2 rfl (known_phone first (.tail _ (.head _)))
  · rcases two m.1.1 with e | e <;> subst e
    · cases lt
    · exact nomatch hd
  · rcases two m.1.1 with e | e <;> subst e <;> rcases p with ⟨_, b'⟩ | ⟨_, _, b'⟩ <;> cases b'
  · rcases two m.1.1 with e | e
    · exact .inl e
    · subst e; rcases sh with ⟨_, b'⟩ | ⟨_, b'⟩ | ⟨_, b'⟩ <;> cases b'
  · rw [only m.1.1] at e; cases e

/-! ## Any number will do -/
/-- On her stolen phone somebody hands her place to himself, and shows a number that he makes up. -/
def handsOn : Record := { name := 1, who := 0, part := everywhere, body := .says (.hand 5 99 []) }
/-- **Nobody looks whether that was her recovery secret.** -/
theorem ranks_break_RIGHTS_34_shown (no : ¬ code [.record handsOn] 0 99) : ¬ RIGHTS_34_shown code (ranks g) := fun line =>
  no (line (h := [.record handsOn]) (s := handsOn) ⟨⟨.head _, rfl⟩, ⟨_, rfl⟩, by rw [show aboutRight handsOn = false from rfl]; exact fun v x e t => by cases e; cases t⟩ rfl)

/-! ## Whoever begins again is somebody new

    That is how it is in many programs: the account is back, and it is empty. -/
noncomputable def newPerson (named : Who → Device → Prop) (secret : Who → Key) (a : Deciding) : Deciding := { devices named secret a with now := fun h w p x => (devices named secret a).now h w p x ∧ ¬ ∃ b z l, Here h b ∧ b.who = w ∧ b.body = .says (.begin_ z l) }
/-- **Alice loses her only phone, and begins again with her secret. She is in, and has to be let in to everything once more**, and if she had begun the document nobody can. -/
theorem newPerson_breaks_JOIN_14_keeps (first : named 0 1) : ¬ JOIN_14_keeps named code (newPerson named secret (ranks g)) := fun line => by
  obtain ⟨z, L, _, all⟩ := line (h := []) (w := 0) ⟨id, fun _ m => nomatch m.1⟩ ⟨fun _ _ m => (m.1.elim (fun i => nomatch i) fun ⟨_, _, i⟩ => nomatch i), fun _ _ _ _ _ i => nomatch i⟩ (fun _ _ _ o => nomatch o.1.1.1) fun _ _ _ _ _ o => nomatch o.1.1.1
  let b : Record := { name := 50, device := 9, who := 0, part := everywhere, body := .says (.begin_ z L) }
  have k := (all b rfl rfl rfl rfl (fun m => nomatch m) (fun _ m => nomatch m.1.1) (.inl fun _ m _ => m.1.elim (fun i => nomatch i) fun ⟨_, _, i⟩ => nomatch i) fun _ m => m.1.elim (fun i => nomatch i) fun ⟨_, _, i⟩ => nomatch i).2.2 0 1 .add fun _ => ⟨1, (devices_inner named secret (ranks_inner g)).2.2.2.2.2.2.2.2 first (fun _ _ m => nomatch m.1)⟩
  exact (k.mpr ⟨first_has rfl, fun ⟨_, _, _, m, _⟩ => nomatch m.1⟩).2 ⟨b, z, L, ⟨.head _, rfl⟩, rfl, rfl⟩

/-! ## Nobody asks whose device it is

    Managers in ranks, or equal ones, with nothing in front. -/
/-- **Mallory's device signs in Alice's name**, and is hers. -/
theorem ranks_break_RIGHTS_20 (no : ¬ named 0 13) : ¬ RIGHTS_20_devices named code (ranks g) := fun line => by
  have x := line.1 (h := []) (w := 0) (d := 13) trivial
  generalize q : 13 = d at x
  cases x with
  | first _ is => subst q; exact no is
  | letIn _ _ _ m => exact nomatch m.1.1
  | again _ _ _ m => exact nomatch m.1.1

/-- Alice says who may approve an expense: she herself, and one is enough. -/
def terms_ : Record := { name := 2, device := 1, who := 0, body := .says (.terms ⟨9, 0⟩ [0] 1 1 []) }
/-- **Mallory approves of her own expense, on her own device, in Alice's name.** -/
def approves : Record := { name := 3, device := 13, who := 0, body := .says (.award 2 7 1) }
theorem ranks_break_CLAIM_8 (no : ¬ named 0 13) : ¬ CLAIM_8 named code (ranks g) := fun line => by
  let h : List Fact := [.record approves, .record terms_]
  have mem : ∀ {t}, Here h t → t = approves ∨ t = terms_ := fun m => by have := m.1; simpa [h] using this
  have c : ∀ {t}, Here h t → (ranks g).counts h t := fun m => by
    rcases mem m with e | e <;> subst e <;> exact ⟨m, ⟨_, rfl⟩, fun _ _ _ _ => first_has rfl⟩
  have ct : (ranks g).counts h terms_ := c ⟨.tail _ (.head _), rfl⟩
  have ca : (ranks g).counts h approves := c ⟨.head _, rfl⟩
  have aw : ∀ {d n m}, Awarded (stage (ranks g) h 1) 2 d n m → n = 7 ∧ m = 1 := fun ⟨s, cs, _, b⟩ => by
    rcases mem ((ranks_lawful g).here cs.1).1 with e | e <;> subst e <;> cases b; exact ⟨rfl, rfl⟩
  have won : Won (stage (ranks g) h 1) 2 7 1 := by
    refine ⟨[0], 1, 1, [], ⟨terms_, ⟨9, 0⟩, 1, ⟨⟨ct, .inl rfl⟩, by decide⟩, rfl, rfl, fun t _ _ _ _ m _ b => ?_, .nil, rfl⟩, by decide, [0], by decide, by decide, fun d m => ⟨m, fun l nd all => ?_, approves, ⟨ca, .inl rfl⟩, (List.mem_singleton.mp m).symm, rfl⟩⟩
    · rcases mem ((ranks_lawful g).here m.1).1 with e | e <;> subst e <;> cases b; exact .inl rfl
    · match l, nd, all with
      | [], _, _ => exact Nat.zero_le _
      | [x], _, all => have := (aw (all x (.head _))).2; simp [this]
      | x :: y :: _, nd, all =>
        have e := (aw (all x (.head _))).1.trans (aw (all y (.tail _ (.head _)))).1.symm
        exact absurd (List.mem_map.mpr ⟨y, .head _, e.symm⟩) (List.nodup_cons.mp nd).1
  obtain ⟨_, _, _, _, people, _, pos, nd, many, all⟩ := line won
  cases people with
  | nil => exact absurd (Nat.lt_of_lt_of_le pos many) (Nat.lt_irrefl _)
  | cons d _ =>
    obtain ⟨_, s, cs, _, b, came | ⟨t, _, _, _, _, cq, bt, _⟩⟩ := all d (.head _)
    · rcases mem ((ranks_lawful g).here cs).1 with e | e <;> subst e <;> cases b
      rename_i w; subst w
      generalize q : approves.device = x at came
      cases came with
      | first _ is => subst q; exact no is
      | letIn s' _ _ m _ _ b' => rcases mem m.1 with e | e <;> subst e <;> cases b'
      | again s' _ _ m _ b' => rcases mem m.1 with e | e <;> subst e <;> cases b'
    · rcases mem ((ranks_lawful g).here cq).1 with e | e <;> subst e <;> cases bt

/-! ## RIGHTS-18: the bot goes on -/

/-- Whoever's agent it is, it may do what it was let in for. Nobody asks whether that person still may. -/
noncomputable def botsStay (g : Grouping) : Deciding := { ranks g with may := fun h r x => (ranks g).may h r x ∨ r.run ≠ none ∧ ∃ t k l, Here h t ∧ t.who = r.who ∧ t.body = .says (.letIn r.device k (some l)) ∧ x ∈ l }
def bobMay : Record := { name := 2, who := 0, body := .says (.give 2 .add [] [0, 1]) }
def bobsBot : Record := { name := 3, who := 2, device := 21, part := everywhere, body := .says (.letIn 22 8 (some [.add])) }
def bobIsOut : Record := { name := 9, who := 0, heard := [2, 3], body := .says (.stop 2 .add []) }
/-- **Bob is out, and his bot keeps posting.** -/
theorem botsStay_breaks_RIGHTS_18 : ¬ RIGHTS_18 named code (botsStay .today) := fun line => by
  let post : Record := { name := 12, who := 2, device := 22, run := some 1, heard := [3] }
  let h : List Fact := [.record bobsBot, .record bobMay]
  have mem : ∀ {t}, Here (.record bobIsOut :: h) t → t = bobIsOut ∨ t = bobsBot ∨ t = bobMay := fun m => by have := m.1; simpa [h] using this
  have f : Fair bobIsOut := ⟨by decide, by decide, by decide⟩
  have t : target .today bobIsOut = some (2, .add) := rfl
  have e : (botsStay .today).ends (.record bobIsOut :: h) bobIsOut 2 1 .add := by
    refine ⟨rfl, ?_⟩
    show Reaching .today (At (.record bobIsOut :: h) bobIsOut.part) bobIsOut 2 .add
    rw [at_here rfl]
    refine ⟨by decide, .add, rfl, new_ending (counts_iff.mpr ⟨⟨.inl rfl, 2, .add, t, f⟩, .inl rfl⟩) ⟨t, f⟩ rfl fun r a => ?_, fun r _ ab ar => by rw [f.2.1 rfl]; exact Nat.lt_of_le_of_lt (Nat.zero_le _) (lower ab ar)⟩
    have : r = bobsBot ∨ r = bobMay := by have := a.1.1; simpa [h] using this
    rcases this with e | e <;> subst e <;> decide
  have no : ∀ {t}, (ranks .today).counts (.record bobIsOut :: h) t → t = bobIsOut ∨ t = bobsBot ∨ t = bobMay := fun c => mem ((ranks_lawful .today).here c).1
  refine (line.2 (l := []) rfl e fun g' c z => ?_).2.2 post rfl rfl (fun m => ?_) (fun t l c b => ?_) (fun ⟨t, c, z⟩ => ?_) (.inr ⟨nofun, bobsBot, _, _, ⟨.tail _ (.head _), rfl⟩, rfl, rfl, .head _⟩)
  · rcases no c with e | e | e <;> subst e <;> decide
  · rcases m with m | ⟨d, _, _, _, _, _, b, i, _⟩
    · cases m
    · cases b; cases i
  · rcases no c with e | e | e <;> subst e <;> cases b
  · rcases no c with e | e | e <;> subst e <;> rcases z with z | ⟨_, _, _, _, z, _⟩ <;> cases z

/-! ## CHEAT-8: whoever contradicts their own chain is refused

    Each record of a device names the one before it, so that nobody can deny anything. Of two that stand at the same place in one chain neither counts, because only a cheat signs two. -/
def chained (a : Deciding) : Deciding := { a with may := fun h r x => a.may h r x ∧ ∀ t, Here h t → t.who = r.who → t.device = r.device → t.count = r.count → t = r }
/-- What her phone had written on Sunday, and what it writes on Monday, after it was put back to Saturday. -/
def sunday : Record := { name := 1, who := 0, body := .does [], count := 3 }
def monday_ : Record := { name := 2, who := 0, body := .does [], count := 3 }
/-- **Alice restored her phone from a backup, and nothing that she writes counts any more**, nor what she had written before. -/
theorem chained_breaks_CHEAT_8 : ¬ CHEAT_8 (chained (ranks g)) := fun line => by
  have pr : (chained (ranks g)).Proper [] monday_ .add := ⟨rfl, trivial, fun n m => by simp [chained, ranks] at m, fun _ m => (nomatch m.1), by decide, fun _ m => m.1.elim (fun i => nomatch i) fun ⟨_, _, i⟩ => nomatch i⟩
  have := (line.1 (h := []) (k := [.record sunday]) (r := monday_) (x := .add) ⟨id, fun _ m => nomatch m.1⟩ (first_has rfl) nofun pr rfl (.act _ _ .here (fun ⟨_, b⟩ => by cases b) id)).2 sunday ⟨.head _, rfl⟩ rfl rfl rfl
  exact absurd (congrArg Record.name this) (by decide)
end
end Ecrdt.One
