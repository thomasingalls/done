/-! What an application is told and may rely on, and what a device keeps.
    Each requirement is followed by one version that keeps it and one that does not. -/
namespace Ecrdt.Use

/-- An edit. Each statement below uses only some of this. `seen` lists earlier ones its author had seen, `needs` those it must not show without,
    and `under` is the permission it was made under. A `claim` asks for something exclusive, so somebody has to decide.
    With `given := some s` it is meant to count only if its author had seen everything about `s`. -/
structure Edit where
  name : Nat
  who : Nat := 0
  about : Nat := 0
  seen : List Nat := []
  needs : List Nat := []
  under : Option Nat := none
  claim : Bool := false
  given : Option Nat := none
  deriving DecidableEq, Repr

/-! ## What an edit can say -/

structure Note where (name title : Nat)
/-- Somebody points at one note, or asks for every note they see with a title. -/
inductive Ask where | this (name : Nat) | titled (title : Nat)
def meant (view : List Note) : Ask → List Nat
  | .this n => (view.filter (·.name == n)).map (·.name)
  | .titled t => (view.filter (·.title == t)).map (·.name)
/-- `say` makes a message from what the author sees. `act` says which notes it changes for somebody else. -/
structure Wire where
  Message : Type
  say : List Note → Ask → Message
  act : List Note → Message → List Nat
/-- Among the notes a reader has, exactly those the author meant are changed, whatever else either of them has. -/
def EDIT_6 (w : Wire) : Prop := ∀ mine theirs ask n, (∃ x ∈ theirs, x.name = n) → (n ∈ w.act theirs (w.say mine ask) ↔ n ∈ meant mine ask)
theorem EDIT_6_met : EDIT_6 ⟨List Nat, meant, fun theirs m => m.filter fun n => theirs.any (·.name == n)⟩ := fun mine theirs ask n here => by
  simp only [List.mem_filter, List.any_eq_true, beq_iff_eq, here, and_true]
/-- Sends only the title, and the reader takes the first note that has it. -/
def byTitle : Wire where
  Message := Option Nat
  say view ask := match ask with | .this n => (view.find? (·.name == n)).map (·.title) | .titled t => some t
  act view m := ((view.find? (some ·.title == m)).map (·.name)).toList
theorem EDIT_6_broken : ¬ EDIT_6 byTitle := fun all =>
  absurd ((all [⟨1, 7⟩, ⟨2, 7⟩] [⟨1, 7⟩, ⟨2, 7⟩] (.this 2) 2 (by simp)).mpr (by decide)) (by decide)

/-- What is left once every edit that lacks something is set aside. -/
def trim (h : List Edit) : List Edit := h.filter fun e => e.needs.all fun n => h.any (·.name == n)
theorem trim_iff {h : List Edit} {e : Edit} : e ∈ trim h ↔ e ∈ h ∧ ∀ n ∈ e.needs, ∃ x ∈ h, x.name = n := by simp [trim]
/-- Again and again, until nothing more goes. -/
def settle (h : List Edit) : List Edit := if (trim h).length < h.length then settle (trim h) else h
termination_by h.length
/-- Nothing shows without all it needs, so two halves that name each other never show apart. A group that is all here does show. -/
def APP_3 (shown : List Edit → List Edit) : Prop := ∀ h, (∀ e ∈ shown h, e ∈ h ∧ ∀ n ∈ e.needs, ∃ x ∈ shown h, x.name = n) ∧
  ∀ group : List Edit, (∀ e ∈ group, e ∈ h ∧ ∀ n ∈ e.needs, ∃ x ∈ group, x.name = n) → ∀ e ∈ group, e ∈ shown h
theorem APP_3_met : APP_3 settle := by
  intro h; induction h using settle.induct <;> grind [settle, trim, trim_iff, List.filter_sublist.eq_of_length_le]
/-- Shows each half as it comes. -/
theorem APP_3_broken : ¬ APP_3 id := fun all => by
  obtain ⟨x, m, e⟩ := ((all [{ name := 1, needs := [2] }]).1 _ (List.mem_singleton.mpr rfl)).2 2 (by simp)
  simp at m; subst m; exact absurd e (by decide)
/-- `h` holds the accepted edits. One made on that condition does not stand when another about its subject is there and neither author had seen
    the other's. An edit whose author had seen it is no reason, and without the condition nothing is. -/
def APP_6 (stands : List Edit → Edit → Bool) : Prop := ∀ h e, (e.given = none → stands h e = true) ∧ ∀ s, e.given = some s →
  (∀ x ∈ h, x.about = s → x ≠ e → x.name ∉ e.seen → e.name ∉ x.seen → stands h e = false) ∧
  ((∀ x ∈ h, x.about = s → x = e ∨ x.name ∈ e.seen ∨ e.name ∈ x.seen) → stands h e = true)
def upToDate (h : List Edit) (e : Edit) : Bool := h.all fun x => some x.about != e.given || x == e || e.seen.contains x.name || x.seen.contains e.name
theorem APP_6_met : APP_6 upToDate := by grind [APP_6, upToDate]
/-- Looks only once, on its author's device when it is made. -/
theorem APP_6_broken : ¬ APP_6 fun _ _ => true := fun all => absurd
  (((all [{ name := 2, about := 7 }] { name := 1, given := some 7 }).2 7 rfl).1 _ (List.mem_singleton.mpr rfl) rfl (by decide) (by simp) (by simp)) (by decide)

/-- On an edit: the key that signed it, whom it names, and whether it is marked as made by an agent for them.
    On a key: whose it is, and whether they gave it to an agent. -/
structure Tag where (key who : Nat) (agent : Bool) deriving DecidableEq
inductive Maker where | person (p : Nat) | agentOf (p : Nat) deriving DecidableEq
/-- Shown as a person's own only if it is unmarked and signed with a key they kept, and as their agent's only if the key is from them.
    A marked edit is shown as made by an agent for the person it names, if the key is from them, and a plain one as that person's own, if they kept the key. -/
def APP_7 (made : (keys : List Tag) → Tag → Option Maker) : Prop := ∀ keys e,
  (∀ p, made keys e = some (.person p) → e.agent = false ∧ ⟨e.key, p, false⟩ ∈ keys) ∧
  (∀ p, made keys e = some (.agentOf p) → ∃ a, ⟨e.key, p, a⟩ ∈ keys) ∧
  (e.agent = true → (∃ a, ⟨e.key, e.who, a⟩ ∈ keys) → made keys e = some (.agentOf e.who)) ∧
  (e.agent = false → ⟨e.key, e.who, false⟩ ∈ keys → made keys e = some (.person e.who))
theorem APP_7_met : APP_7 fun keys e => if e.agent then (if ∃ a, ⟨e.key, e.who, a⟩ ∈ keys then some (.agentOf e.who) else none)
    else if ⟨e.key, e.who, false⟩ ∈ keys then some (.person e.who) else none := by
  rintro keys ⟨k, w, a⟩; cases a <;> simp <;> grind
/-- Goes by the name on it, if the key has to do with that person. -/
theorem APP_7_broken : ¬ APP_7 fun keys e => if keys.any fun k => k.key == e.key && k.who == e.who then some (.person e.who) else none := fun all =>
  absurd ((all [⟨5, 1, true⟩] ⟨5, 1, true⟩).1 1 (by decide)).1 (by decide)

/-! ## What the application is told -/

/-- Here every edit is a new value for one thing, and replaces those its author had seen. Nobody has replaced `e`. -/
def Stands (h : List Edit) (e : Edit) : Prop := e ∈ h ∧ ∀ x ∈ h, e.name ∉ x.seen
def current (h : List Edit) : List Edit := h.filter fun e => h.all fun x => !x.seen.contains e.name
theorem current_iff {h : List Edit} {e : Edit} : e ∈ current h ↔ Stands h e := by simp [current, Stands]
/-- Neither author had seen the other's. -/
def Apart (a b : Edit) : Prop := a.name ≠ b.name ∧ a.name ∉ b.seen ∧ b.name ∉ a.seen
/-- When there is a value to show, one is shown. With it comes every other one that was made at the same time and not replaced since,
    and none that was made before or after it. -/
def APP_4 (field : List Edit → Option (Edit × List Edit)) : Prop := ∀ h, (∃ e, Stands h e) → ∃ e others, field h = some (e, others) ∧ Stands h e ∧
  (∀ x ∈ others, x ∈ h ∧ Apart x e) ∧ ∀ x, Stands h x → Apart x e → x ∈ others
theorem APP_4_met : APP_4 fun h => (current h).head?.map fun e => (e, (current h).filter (·.name != e.name)) := by
  rintro h ⟨a, ha⟩; dsimp only; have all := @current_iff h; generalize current h = l at *; cases l with
  | nil => grind
  | cons e t => refine ⟨e, _, rfl, ?_⟩; grind [Stands, Apart]
/-- Shows one and keeps quiet about the other. -/
theorem APP_4_broken : ¬ APP_4 fun h => (current h).head?.map (·, []) := fun all => by
  obtain ⟨e, others, eq, _, _, all⟩ := all [{ name := 1 }, { name := 2 }] ⟨{ name := 1 }, by simp [Stands]⟩
  obtain ⟨rfl, rfl⟩ : { name := 1 } = e ∧ [] = others := by simpa [current] using eq
  exact absurd (all { name := 2 } (by simp [Stands]) (by simp [Apart])) (by simp)

/-- A kept point, however it is written down, the text as it stood then, and the edits made since. -/
structure Keeper where
  Point : Type
  keep : List Edit → Point
  past : List Edit → Point → Edit → Prop
  since : List Edit → Point → List Edit
/-- Whatever has arrived since, and in whatever order it is held, what stood at the kept point is what is shown for it,
    and the edits listed as made since are exactly the others, each with its author. -/
def APP_9 (k : Keeper) : Prop := ∀ h now, (∀ e ∈ h, e ∈ now) →
  (∀ e, k.past now (k.keep h) e ↔ Stands h e) ∧ ∀ e, e ∈ k.since now (k.keep h) ↔ e ∈ now ∧ e ∉ h
theorem APP_9_met : APP_9 ⟨List Edit, id, fun _ p => Stands p, fun now p => now.filter (· ∉ p)⟩ := fun _ _ _ => ⟨fun _ => Iff.rfl, by simp⟩
/-- Writes down only how many there were. Another device holds them in another order. -/
theorem APP_9_broken : ¬ APP_9 ⟨Nat, List.length, fun now n => Stands (now.take n), fun now n => now.drop n⟩ := fun all =>
  absurd ((all [{ name := 1 }] [{ name := 2 }, { name := 1 }] (by simp)).2 { name := 1 }) (by simp)

/-- The passwords in a shared list at one moment, and who could read it then. -/
structure Moment where (there readers : List Nat)
/-- Lists what is there now and was there at some moment when this person could read. -/
def APP_8 (list : (now : Moment) → (before : List Moment) → (who : Nat) → List Nat) : Prop := ∀ now before w n,
  n ∈ list now before w ↔ n ∈ now.there ∧ ∃ m ∈ now :: before, n ∈ m.there ∧ w ∈ m.readers
/-- Collects all that they could ever read, and leaves out what has gone. -/
theorem APP_8_met : APP_8 fun now before w => ((now :: before).flatMap fun m => if w ∈ m.readers then m.there else []).filter (· ∈ now.there) := by
  grind [APP_8]
/-- Goes by what they can read now, which after a removal is nothing. -/
theorem APP_8_broken : ¬ APP_8 fun now _ w => if w ∈ now.readers then now.there else [] := fun all =>
  absurd ((all ⟨[8], []⟩ [⟨[8], [3]⟩] 3 8).mpr (by simp)) (by simp)

/-- Somebody deletes a note, having seen these letters in it. -/
structure Clearing where (name : Nat) (seen : List Nat)
/-- What is left of the note, and notices that a deletion took a letter its author had not seen. -/
structure Screen where (page : List Nat) (told : List (Nat × Nat))
/-- A letter goes when somebody who saw it deletes the note. Any other letter is still on the page, or the application is told
    which one went and through which deletion. It is told so only of a letter that is gone and that the author of that deletion had not seen. -/
def KNOW_11 (f : List Nat → List Clearing → Screen) : Prop := ∀ typed clears, let s := f typed clears
  (∀ n ∈ typed, (∀ c ∈ clears, n ∈ c.seen → n ∉ s.page) ∧ ((∀ c ∈ clears, n ∉ c.seen) → n ∈ s.page ∨ ∃ c ∈ clears, (c.name, n) ∈ s.told)) ∧
  ∀ d n, (d, n) ∈ s.told → n ∈ typed ∧ n ∉ s.page ∧ ∃ c ∈ clears, c.name = d ∧ n ∉ c.seen
/-- One version hides the whole note, and tells. -/
def hideAndTell (typed : List Nat) (clears : List Clearing) : Screen := if clears = [] then ⟨typed, []⟩ else
  ⟨[], clears.flatMap fun c => (typed.filter (· ∉ c.seen)).map (c.name, ·)⟩
/-- Another keeps what nobody who deleted the note had seen, and then there is nothing to tell. -/
theorem KNOW_11_met : KNOW_11 hideAndTell ∧ KNOW_11 fun typed clears => ⟨typed.filter fun n => ∀ c ∈ clears, n ∉ c.seen, []⟩ := by
  constructor <;> intro typed clears <;> have := List.exists_mem_of_ne_nil clears <;> by_cases c : clears = [] <;> simp [hideAndTell, c] <;> grind
/-- Hides the whole note and says nothing. -/
theorem KNOW_11_broken : ¬ KNOW_11 fun typed clears => ⟨if clears.isEmpty then typed else [], []⟩ := fun all =>
  absurd (((all [5] [⟨1, []⟩]).1 5 (by simp)).2 (by simp)) (by simp)

inductive Check where | yes | no | unchecked deriving DecidableEq
def neighbours (page : List Nat) : List (Nat × Nat) := page.zip page.tail
/-- An insertion says that it goes between `a` and `b`. `page` is what its author had in front of them, if that is known here.
    Yes and no are both true of that page, and "unchecked" is said only when it is not known. -/
def KNOW_16 (place : (page : Option (List Nat)) → (a b : Nat) → Check) : Prop := ∀ page a b,
  (place page a b = .yes → ∃ p, page = some p ∧ (a, b) ∈ neighbours p) ∧ (place page a b = .no → ∃ p, page = some p ∧ (a, b) ∉ neighbours p) ∧
  (place page a b = .unchecked → page = none)
/-- Looks at the page if there is one, for whatever `near` asks. -/
def look (near : List Nat → Nat → Nat → Bool) (page : Option (List Nat)) (a b : Nat) : Check :=
  match page with | none => .unchecked | some p => if near p a b then .yes else .no
theorem KNOW_16_met : KNOW_16 (look fun p a b => (neighbours p).contains (a, b)) := by unfold KNOW_16 look; grind
/-- Finds both letters and says yes. -/
theorem KNOW_16_broken : ¬ KNOW_16 (look fun p a b => p.contains a && p.contains b) := fun all => by
  obtain ⟨p, e, near⟩ := (all (some [1, 2, 3]) 1 3).1 (by decide)
  cases e; exact absurd near (by decide)

/-! ## Waiting, and closing for good -/

/-- What an edit rests on directly: its author's permission, and what it needs. -/
def base (e : Edit) : List Nat := e.under.toList ++ e.needs
/-- Latest first. No name is used twice, and nothing rests on itself or on something later. -/
def Ordered : List Edit → Prop
  | [] => True
  | e :: h => (∀ x ∈ h, x.name ≠ e.name) ∧ (∀ x ∈ e :: h, e.name ∉ base x) ∧ Ordered h
/-- It is here, it is fit by itself, and so is everything under it. -/
def sound (fit : Edit → Bool) : List Edit → Nat → Bool
  | [], _ => false
  | e :: h, n => if e.name = n then fit e && (base e).all (sound fit h) else sound fit h n
theorem sound_iff (fit : Edit → Bool) : ∀ h, Ordered h → ∀ e ∈ h, (sound fit h e.name = true ↔ fit e = true ∧ ∀ n ∈ base e, sound fit h n = true) := by
  intro h; induction h <;> grind [sound, Ordered]
/-- An edit counts exactly when everything it rests on does and, if it is a claim, it was granted. So a claim that waits
    holds up what rests on it and nothing else, whoever made it. -/
def CLAIM_5 (counts : (granted : Nat → Bool) → List Edit → Nat → Bool) : Prop := ∀ granted h, Ordered h → ∀ e ∈ h,
  (counts granted h e.name = true ↔ (e.claim = true → granted e.name = true) ∧ ∀ n ∈ base e, counts granted h n = true)
theorem CLAIM_5_met : CLAIM_5 fun granted => sound fun e => !e.claim || granted e.name := by grind [CLAIM_5, sound_iff]
/-- Holds everything until every claim is granted. -/
theorem CLAIM_5_broken : ¬ CLAIM_5 fun granted h _ => h.all fun e => !e.claim || granted e.name := fun all => absurd
  ((all (fun _ => false) [{ name := 2 }, { name := 1, claim := true }] (by simp [Ordered, base]) { name := 2 } (by simp)).mpr ⟨by simp, by simp [base]⟩) (by decide)
/-- `closed n` says that nothing can take back `n` by itself any more. A result is final when that is so
    and everything it rests on, permission included, is final too, and only then. -/
def CLAIM_7 (final : (closed : Nat → Bool) → List Edit → Nat → Bool) : Prop := ∀ closed h, Ordered h → ∀ e ∈ h,
  (final closed h e.name = true ↔ closed e.name = true ∧ ∀ n ∈ base e, final closed h n = true)
theorem CLAIM_7_met : CLAIM_7 fun closed => sound (closed ·.name) := fun _ => sound_iff _
/-- Looks at the sale alone, and not at the restock it came from. -/
theorem CLAIM_7_broken : ¬ CLAIM_7 fun closed _ n => closed n := fun all => absurd
  (((all (· == 2) [{ name := 2, needs := [1] }, { name := 1 }] (by simp [Ordered, base]) { name := 2, needs := [1] } (by simp)).mp rfl).2 1 (by simp [base])) (by decide)

inductive Fate where | shown | refused | waitsFor (part : Nat)
/-- An edit is made in one part and uses items in some parts, perhaps its own. If the application is told that it shows, nothing it uses is blocked.
    If it is refused, it does tie two parts together. If it waits, a part that it uses and that is blocked is named. -/
def GO_17 (f : (blocked : Nat → Bool) → (part : Nat) → (uses : List Nat) → Fate) : Prop := ∀ blocked part uses, match f blocked part uses with
  | .shown => ∀ p ∈ uses, blocked p = false
  | .refused => ∃ p ∈ uses, p ≠ part
  | .waitsFor p => p ∈ uses ∧ blocked p = true
/-- A library may refuse ties or allow them. -/
theorem GO_17_met : ∀ refuseTies : Bool, GO_17 fun blocked part uses => if refuseTies && uses.any (· != part) then .refused else
    match uses.find? blocked with | some p => .waitsFor p | none => .shown := by grind [GO_17]
/-- Leaves the old text there and says nothing. -/
theorem GO_17_broken : ¬ GO_17 fun _ _ _ => .shown := fun all => absurd (all (· == 1) 2 [2, 1] 1 (by simp)) (by decide)

/-- An edit states the day it was made. Closing a document lists the edits that count. -/
inductive Fact where | edit (n day : Nat) | close (day : Nat) (covers : List Nat)
/-- Until a closing is here, every edit counts. After that none does unless it is listed, whatever day it states.
    Those listed still count, unless another closing says otherwise. -/
def GO_23 (counts : List Fact → Nat → Prop) : Prop := ∀ h n day, .edit n day ∈ h → ((∀ t c, .close t c ∉ h) → counts h n) ∧
  ∀ t c, .close t c ∈ h → (n ∉ c → ¬ counts h n) ∧ (n ∈ c → (∀ u d, .close u d ∈ h → d = c) → counts h n)
theorem GO_23_met : GO_23 fun h n => ∀ t c, .close t c ∈ h → n ∈ c := by grind [GO_23]
/-- Goes by the day an edit states. -/
theorem GO_23_broken : ¬ GO_23 fun h n => ∃ day, .edit n day ∈ h ∧ ∀ t c, .close t c ∈ h → day ≤ t := fun all =>
  ((all [.edit 9 1, .close 5 [1]] 9 1 (by simp)).2 5 [1] (by simp)).1 (by simp) ⟨1, by simp, by simp⟩

/-! ## What a device keeps -/

/-- A paste goes in whole if all of it is allowed and fits. If not, the answer is no and the document is as it was. -/
def LOCAL_4 (paste : (ok : Nat → Bool) → (room : Nat) → (doc new : List Nat) → List Nat × Bool) : Prop := ∀ ok room doc new, let r := paste ok room doc new
  (r.2 = false → r.1 = doc) ∧ (r.2 = true → r.1 = doc ++ new) ∧ (r.2 = true ↔ (∀ n ∈ new, ok n = true) ∧ doc.length + new.length ≤ room)
theorem LOCAL_4_met : LOCAL_4 fun ok room doc new => if new.all ok && doc.length + new.length ≤ room then (doc ++ new, true) else (doc, false) := by
  intro ok room doc new; dsimp only; split <;> simp_all
/-- Puts letters in one at a time, and stops at the first that is not allowed or does not fit. -/
def byLetter (ok : Nat → Bool) (room : Nat) : (doc new : List Nat) → List Nat × Bool
  | doc, [] => (doc, true)
  | doc, n :: new => if ok n && doc.length < room then byLetter ok room (doc ++ [n]) new else (doc, false)
theorem LOCAL_4_broken : ¬ LOCAL_4 byLetter := fun all => absurd ((all (· < 9) 5 [1] [2, 9]).1 (by decide)) (by decide)

structure File where (place version : Nat) (intact : Bool) (text : Nat)
/-- `list` says which places hold part of the document, and the latest version of each. It can be lost too.
    `file` is what is found at a place, on this device or at a relay. -/
structure Store where (list : Option (List (Nat × Nat))) (file : Nat → Option File)
def fits (s : Store) (x : Nat × Nat) : Bool := (s.file x.1).any fun f => f.place == x.1 && f.version == x.2 && f.intact
inductive Opened where | page (texts : List Nat) | trouble (places : List Nat)
/-- A page is shown only when every listed part is there, undamaged, in its own place and of the latest version, and then it has all of them.
    Otherwise exactly the places at fault are named. A lost list is trouble too. -/
def LOCAL_5 (read : Store → Opened) : Prop := ∀ s, match read s with
  | .page texts => ∃ l, s.list = some l ∧ (∀ x ∈ l, fits s x = true) ∧ texts = l.filterMap fun x => (s.file x.1).map (·.text)
  | .trouble places => ∀ l, s.list = some l → places ≠ [] ∧ ∀ p, p ∈ places ↔ ∃ v, (p, v) ∈ l ∧ fits s (p, v) = false
theorem LOCAL_5_met : LOCAL_5 fun s => match s.list with
    | none => .trouble []
    | some l => if l.all (fits s) then .page (l.filterMap fun x => (s.file x.1).map (·.text)) else .trouble ((l.filter (!fits s ·)).map (·.1)) := by
  intro s; dsimp only; cases s.list with | none => simp | some l => by_cases c : l.all (fits s) <;> simp [c] <;> grind
/-- Shows whatever it can find. -/
theorem LOCAL_5_broken : ¬ LOCAL_5 fun s => .page ((s.list.getD []).filterMap fun x => (s.file x.1).map (·.text)) := fun all => by
  obtain ⟨l, e, fit, _⟩ := all ⟨some [(1, 1)], fun _ => none⟩
  cases e; exact absurd (fit (1, 1) (by simp)) (by decide)

/-- Writing that was refused or excluded, still on somebody's device. -/
structure Kept where (name author : Nat) deriving DecidableEq
inductive Event where | update | share (who : Nat) (what : Kept)
/-- Such writing goes out exactly when its author or a member chose to share it, still under its author's name and beside the name of whoever chose. -/
def LOCAL_9 (sent : (member : Nat → Bool) → List Kept → List Event → List (Kept × Nat)) : Prop := ∀ member kept events what who,
  (what, who) ∈ sent member kept events ↔ what ∈ kept ∧ .share who what ∈ events ∧ (who = what.author ∨ member who = true)
def chosen (member : Nat → Bool) (kept : List Kept) (events : List Event) : List (Kept × Nat) := kept.flatMap fun k =>
  (events.filterMap fun | .share who what => if what = k ∧ (who = k.author ∨ member who = true) then some who else none | .update => none).map (k, ·)
theorem LOCAL_9_met : LOCAL_9 chosen := by unfold LOCAL_9 chosen; grind
/-- An update sends it all again in its author's name. -/
theorem LOCAL_9_broken : ¬ LOCAL_9 fun member kept events => chosen member kept events ++
    events.flatMap fun | .update => kept.map fun k => (k, k.author) | _ => [] := fun all =>
  absurd ((all (fun _ => true) [⟨1, 7⟩] [.update] ⟨1, 7⟩ 7).mp (by simp)).2.1 (by simp)

/-- An edit takes a while to arrive. `opened` is the document on screen at that moment. The answer is a document and an edit. -/
structure Filing where
  Pending : Type
  start : (opened edit : Nat) → Pending
  store : (opened : Nat) → Pending → Nat × Nat
  send : (opened : Nat) → Pending → Nat × Nat
/-- Whatever is on screen by then, it is stored in and sent to the document it was made in, and is the same edit. -/
def LOCAL_13 (f : Filing) : Prop := ∀ before after edit, f.store after (f.start before edit) = (before, edit) ∧ f.send after (f.start before edit) = (before, edit)
theorem LOCAL_13_met : LOCAL_13 ⟨Nat × Nat, Prod.mk, fun _ p => p, fun _ p => p⟩ := fun _ _ _ => ⟨rfl, rfl⟩
/-- Files it under the document on screen when it has arrived. -/
theorem LOCAL_13_broken : ¬ LOCAL_13 ⟨Nat, fun _ e => e, Prod.mk, Prod.mk⟩ := fun all => absurd (all 1 2 5).1 (by decide)

inductive Standing where | counts | waiting | refused deriving DecidableEq
structure Held where (part : Nat) (standing : Standing) (text : Nat)
/-- With or without a connection, the export has everything held here that the person may read, each with its standing, and nothing else. -/
def LOCAL_15 (exported : (online : Bool) → (may : Nat → Bool) → List Held → List Held) : Prop := ∀ online may held x,
  x ∈ exported online may held ↔ x ∈ held ∧ may x.part = true
/-- Goes through what counts, then what waits, then what was refused. -/
theorem LOCAL_15_met : LOCAL_15 fun _ may held => [.counts, .waiting, .refused].flatMap fun s => held.filter fun x => x.standing = s && may x.part :=
  fun _ may held x => by cases c : x.standing <;> simp [c]
/-- Exports the page. -/
theorem LOCAL_15_broken : ¬ LOCAL_15 fun _ may held => held.filter fun x => x.standing = .counts && may x.part := fun all =>
  absurd ((all false (fun _ => true) [⟨1, .refused, 5⟩] ⟨1, .refused, 5⟩).mpr (by simp)) (by simp)

/-- A sealed copy of some writing, who holds it, and which key opens it. -/
structure Copy where (holder writing key : Nat)
structure Key where (holder key : Nat)
def Readable (copies : List Copy) (keys : List Key) (w : Nat) : Prop := ∃ c ∈ copies, c.writing = w ∧ ∃ k ∈ keys, k.key = c.key
/-- `copies` and `keys` are those known to exist, on devices and at relays. The warning is there exactly when the writing can be read now,
    and could not be from what is left without this device. -/
def LOCAL_20 (warn : List Copy → List Key → (device writing : Nat) → Bool) : Prop := ∀ copies keys d w, warn copies keys d w = true ↔
  Readable copies keys w ∧ ¬ Readable (copies.filter (·.holder ≠ d)) (keys.filter (·.holder ≠ d)) w
/-- A copy and its key are both with somebody `safe`. -/
def opens (copies : List Copy) (keys : List Key) (safe : Nat → Bool) (w : Nat) : Bool :=
  copies.any fun c => safe c.holder && c.writing == w && keys.any fun k => safe k.holder && k.key == c.key
theorem LOCAL_20_met : LOCAL_20 fun copies keys d w => opens copies keys (fun _ => true) w && !opens copies keys (decide <| · ≠ d) w := fun copies keys d w => by
  rw [Bool.and_eq_true, Bool.not_eq_true', ← Bool.not_eq_true]
  simp only [opens, Readable, List.any_eq_true, List.mem_filter, Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq, true_and, and_assoc]
/-- Content as soon as somebody else has a copy, though nobody else can open it. -/
theorem LOCAL_20_broken : ¬ LOCAL_20 fun copies _ d w => !copies.any fun c => c.writing == w && c.holder != d := fun all =>
  absurd ((all [⟨1, 5, 3⟩, ⟨9, 5, 3⟩] [⟨1, 3⟩] 1 5).mpr (by simp [Readable])) (by decide)
end Ecrdt.Use
