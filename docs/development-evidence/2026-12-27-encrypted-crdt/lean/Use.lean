/-! What an application is told and may rely on, what a device keeps, and how one note is opened without the rest.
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

/-- Somebody's edit arrives on Carol's device, or the application brings one thing on her screen up to date.
    While she is composing a word there, it leaves that thing as it is. -/
inductive Meanwhile where | arrives (e : Edit) | shows (about : Nat)
/-- What her next edit says that she had seen. It is every edit that had arrived before the application last brought
    the thing it is about up to date, and no other. -/
def EDIT_14 (says : List Meanwhile → List Nat) : Prop := ∀ h n, n ∈ says h ↔ ∃ a b e, h = a ++ .shows e.about :: b ∧ .arrives e ∈ a ∧ e.name = n
def onScreen : (arrived : List Edit) → List Meanwhile → List Nat
  | _, [] => []
  | l, .arrives e :: h => onScreen (e :: l) h
  | l, .shows s :: h => (l.filter (·.about == s)).map (·.name) ++ onScreen l h
theorem on_screen (n : Nat) : ∀ h l, n ∈ onScreen l h ↔ ∃ a b e, h = a ++ .shows e.about :: b ∧ (e ∈ l ∨ .arrives e ∈ a) ∧ e.name = n := by
  intro h; induction h with
  | nil => simp [onScreen]
  | cons x h ih =>
    intro l; cases x with
    | arrives e =>
      rw [onScreen, ih]; constructor
      · rintro ⟨a, b, f, rfl, m, rfl⟩; exact ⟨.arrives e :: a, b, f, rfl, by simp at m ⊢; grind, rfl⟩
      · rintro ⟨a, b, f, eq, m, rfl⟩; cases a with
        | nil => simp at eq
        | cons y a => simp at eq; exact ⟨a, b, f, eq.2, by simp [← eq.1] at m ⊢; grind, rfl⟩
    | shows s =>
      simp only [onScreen, List.mem_append, List.mem_map, List.mem_filter, beq_iff_eq, ih]; constructor
      · rintro (⟨f, ⟨m, rfl⟩, rfl⟩ | ⟨a, b, f, rfl, m, rfl⟩)
        · exact ⟨[], h, f, rfl, .inl m, rfl⟩
        · exact ⟨.shows s :: a, b, f, rfl, by simpa using m, rfl⟩
      · rintro ⟨a, b, f, eq, m, rfl⟩; cases a with
        | nil => simp at eq m; exact .inl ⟨f, ⟨m, eq.1.symm⟩, rfl⟩
        | cons y a => simp at eq; exact .inr ⟨a, b, f, eq.2, by simpa [← eq.1] using m, rfl⟩
theorem EDIT_14_met : EDIT_14 (onScreen []) := fun h n => by simp [on_screen]
/-- Lists everything the device has received. Bob's price came in behind the field she was typing in. -/
theorem EDIT_14_broken : ¬ EDIT_14 (·.filterMap fun | .arrives e => some e.name | .shows _ => none) := fun all => by
  obtain ⟨a, b, e, eq, _⟩ := (all [.shows 1, .arrives { name := 5, about := 1 }] 5).mp (by simp)
  match a with | [] => simp_all | [_] => simp at eq | _ :: _ :: _ => simp at eq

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
/-- `e` was made on a condition about something. `x` is about that too, and neither author had seen the other's edit. -/
def Stops (x e : Edit) : Prop := e.given = some x.about ∧ x.name ≠ e.name ∧ x.name ∉ e.seen ∧ e.name ∉ x.seen
instance (x e) : Decidable (Stops x e) := by unfold Stops; infer_instance
/-- `x` stops one of `h`, that one stops the next, and so on as far as `y`. -/
def Leads (h : List Edit) : Edit → Edit → Prop := Relation.TransGen fun x y => x ∈ h ∧ Stops x y
/-- An edit fails if one that stands stops it. It fails only for that, or because one stands with which it lies in a circle, where each stops the next. -/
def Judged (h : List Edit) (stands : Edit → Prop) : Prop := ∀ e ∈ h,
  (¬ stands e → ∃ x ∈ h, stands x ∧ (Stops x e ∨ Leads h x e ∧ Leads h e x)) ∧ ∀ x ∈ h, Stops x e → stands x → ¬ stands e
/-- `h` holds the accepted edits. One made without a condition always stands. So does one that nothing stops, and of those that stop each other
    at least one does. It is the same one on every device that holds the same. -/
def APP_6 (stands : List Edit → Edit → Prop) : Prop := ∀ h, (∀ k, (∀ e, e ∈ h ↔ e ∈ k) → stands h = stands k) ∧ Judged h (stands h)
/-- Some edit is led to only by edits that it leads to itself. -/
theorem first_of (h : List Edit) : ∀ l : List Edit, l ≠ [] → ∃ m ∈ l, ∀ y ∈ l, Leads h y m → Leads h m y
  | [a], _ => ⟨a, by simp⟩
  | a :: b :: l, _ => by
    obtain ⟨m, i, lead⟩ := first_of h (b :: l) (by simp)
    have := @Relation.TransGen.trans _ fun x y => x ∈ h ∧ Stops x y
    unfold Leads at *; grind
/-- That one stands. Whatever it stops, or is stopped by, fails. Then the same is done with the rest. -/
theorem judging (h l : List Edit) (sub : ∀ e ∈ l, e ∈ h) : ∃ s : Edit → Prop, (∀ e, s e → e ∈ l) ∧
    ∀ e ∈ l, (¬ s e → ∃ x, s x ∧ (Stops x e ∨ Leads h x e ∧ Leads h e x)) ∧ ∀ x, Stops x e → s x → ¬ s e := by
  by_cases ne : l = []
  · exact ⟨fun _ => False, by simp [ne]⟩
  obtain ⟨m, i, lead⟩ := first_of h l ne
  obtain ⟨s, old, all⟩ := judging h (l.filter fun e => e ≠ m ∧ ¬ Stops m e ∧ ¬ Stops e m) (by grind)
  have one : ∀ x ∈ h, ∀ y, Stops x y → Leads h x y := fun x i y s => .single ⟨i, s⟩
  have self : ¬ Stops m m := by simp [Stops]
  exact ⟨fun e => e = m ∨ s e, by grind, by grind⟩
termination_by l.length
decreasing_by exact List.length_filter_lt_length_iff_exists.mpr ⟨m, i, by simp⟩
/-- Always takes the same one of the right answers. -/
theorem APP_6_met : APP_6 fun h => Classical.epsilon (Judged h) := by
  refine fun h => ⟨fun k same => ?_, ?_⟩
  · have : Judged h = Judged k := by unfold Judged Leads; simp only [same]
    simp only [this]
  · obtain ⟨s, old, all⟩ := judging h h fun _ => id
    exact Classical.epsilon_spec (p := Judged h) ⟨s, by grind [Judged]⟩
/-- One looks only once, on its author's device when the edit is made. In the other all that stop each other fail. Alice and Carol each give a job
    away if nobody has it, and nobody gets it. -/
theorem APP_6_broken : ¬ APP_6 (fun _ _ => True) ∧ ¬ APP_6 fun h e => ∀ x ∈ h, ¬ Stops x e :=
  ⟨fun all => absurd (((all [{ name := 1, about := 7, given := some 7 }, { name := 2, about := 7 }]).2 { name := 1, about := 7, given := some 7 }
      (by simp)).2 { name := 2, about := 7 }) (by simp [Stops]),
   fun all => absurd (((all [{ name := 1, about := 7, given := some 7 }, { name := 2, about := 7, given := some 7 }]).2 { name := 1, about := 7, given := some 7 }
      (by simp)).1) (by simp [Stops])⟩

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
/-- When there is a value to show, one is shown, and otherwise none. With it comes every other one that was made at the same time and not replaced
    since, and none that was made before or after it. -/
def APP_4 (field : List Edit → Option (Edit × List Edit)) : Prop := ∀ h, match field h with
  | none => ∀ e, ¬ Stands h e
  | some (e, others) => Stands h e ∧ (∀ x ∈ others, x ∈ h ∧ Apart x e) ∧ ∀ x, Stands h x → Apart x e → x ∈ others
theorem APP_4_met : APP_4 fun h => (current h).head?.map fun e => (e, (current h).filter (·.name != e.name)) := by
  intro h; dsimp only; have all := @current_iff h; generalize current h = l at *; cases l <;> grind [Stands, Apart]
/-- Shows one and keeps quiet about the other. -/
theorem APP_4_broken : ¬ APP_4 fun h => (current h).head?.map (·, []) := fun all => by
  simpa using (all [{ name := 1 }, { name := 2 }]).2.2 { name := 2 } (by simp [Stands]) (by simp [Apart])

/-- A change to the page an application has: a row is put in, and those below it move down, or a row goes. -/
inductive Change where | put (row : Nat) (e : Edit) | drop (row : Nat)
def Change.on (page : List Edit) : Change → List Edit
  | .put row e => page.insertIdx row e
  | .drop row => page.eraseIdx row
/-- `had` had arrived when the application was last told, and `new` has arrived since, however much that is. What it is told now,
    applied in order to the page it had, gives the page as it is now. Here a new row always comes last, and every reader may read everything. -/
def APP_10 (tell : (had new : List Edit) → List Change) : Prop := ∀ had new, (tell had new).foldl Change.on (current had) = current (had ++ new)
/-- Each row is counted on the page as the changes before it have left it. -/
def drops (goes : Edit → Bool) : (row : Nat) → List Edit → List Change
  | _, [] => []
  | row, e :: page => if goes e then .drop row :: drops goes row page else drops goes (row + 1) page
def puts : (row : Nat) → List Edit → List Change
  | _, [] => []
  | row, e :: new => .put row e :: puts (row + 1) new
theorem dropped (goes : Edit → Bool) (page) : ∀ top, (drops goes top.length page).foldl Change.on (top ++ page) = top ++ page.filter (!goes ·) := by
  induction page with
  | nil => simp [drops]
  | cons e page ih =>
    intro top; by_cases g : goes e
    · simp [drops, g, Change.on, List.eraseIdx_append_of_length_le, ih]
    · simpa [drops, g] using ih (top ++ [e])
theorem putIn (new) : ∀ top, (puts top.length new).foldl Change.on top = top ++ new := by
  induction new with
  | nil => simp [puts]
  | cons e new ih => intro top; simpa [puts, Change.on, List.insertIdx_length_self] using ih (top ++ [e])
/-- Tells which rows go, and then which come at the end. -/
def rows (had new : List Edit) : List Change :=
  let goes (e : Edit) := new.any (·.seen.contains e.name)
  drops goes 0 (current had) ++ puts ((current had).filter (!goes ·)).length (new.filter fun e => (had ++ new).all (!·.seen.contains e.name))
theorem APP_10_met : APP_10 rows := fun had new => by
  have := dropped (fun e => new.any (·.seen.contains e.name)) (current had) []
  simp only [List.length_nil, List.nil_append] at this
  simp only [rows, List.foldl_append, this, putIn]
  simp only [current, List.filter_filter, List.filter_append]
  congr 1; refine List.filter_congr fun e _ => ?_
  rw [List.all_append, List.not_any_eq_all_not, Bool.and_comm]
/-- Counts every row on the page as it was before. Once the first has gone, the next is one place off. -/
theorem APP_10_broken : ¬ APP_10 fun had new => (((current had).zipIdx.filter fun x => new.any (·.seen.contains x.1.name)).map fun x => .drop x.2) ++
    puts (current had).length (new.filter fun e => (had ++ new).all (!·.seen.contains e.name)) := fun all =>
  absurd (all [{ name := 1 }, { name := 2 }, { name := 3 }] [{ name := 4, seen := [1, 2] }]) (by decide)

/-- An edit as somebody is shown it, or word that it was erased or thrown out since. -/
inductive Line where | text (e : Edit) | gone (name : Nat)
/-- What a reader gets of these edits. Of what they may not read they get nothing. -/
def Shown (may : Nat → Bool) (gone : List Nat) (these : Edit → Prop) (l : Line) : Prop :=
  ∃ e, these e ∧ may e.name = true ∧ l = if e.name ∈ gone then .gone e.name else .text e
/-- A kept point, however it is written down, the text as it stood then, and the edits made since. -/
structure Keeper where
  Point : Type
  keep : List Edit → Point
  past : List Edit → Point → (may : Nat → Bool) → (gone : List Nat) → Line → Prop
  since : List Edit → Point → (may : Nat → Bool) → (gone : List Nat) → Line → Prop
/-- Whatever has arrived since, and in whatever order it is held, what stood at the kept point is what is shown for it, and the edits listed as made
    since are exactly the others, each with its author. `may` says what this person may read. Who may read what was deleted is for `SECRET_39`. That erased
    words leave the kept point as well is for SECRET-30. -/
def APP_9 (k : Keeper) : Prop := ∀ h now may gone l, (∀ e ∈ h, e ∈ now) →
  (k.past now (k.keep h) may gone l ↔ Shown may gone (Stands h) l) ∧ (k.since now (k.keep h) may gone l ↔ Shown may gone (fun e => e ∈ now ∧ e ∉ h) l)
theorem APP_9_met : APP_9 ⟨List Edit, id, fun _ p may gone => Shown may gone (Stands p), fun now p may gone => Shown may gone fun e => e ∈ now ∧ e ∉ p⟩ :=
  fun _ _ _ _ _ _ => ⟨Iff.rfl, Iff.rfl⟩
/-- One writes down only how many edits there were, and another device holds them in another order. The other shows Dana the page as it was,
    with the remark about her that was deleted before she came. -/
theorem APP_9_broken : ¬ APP_9 ⟨Nat, List.length, fun now n may gone => Shown may gone (Stands (now.take n)),
      fun now n may gone => Shown may gone (· ∈ now.drop n)⟩ ∧
    ¬ APP_9 ⟨List Edit, id, fun _ p _ gone => Shown (fun _ => true) gone (Stands p), fun now p may gone => Shown may gone fun e => e ∈ now ∧ e ∉ p⟩ := by
  constructor <;> intro all
  · obtain ⟨e, ⟨_, no⟩, _, eq⟩ := (all [{ name := 1 }] [{ name := 2 }, { name := 1 }] (fun _ => true) [] (.text { name := 1 }) (by simp)).2.mp
      ⟨{ name := 1 }, by simp, rfl, by simp⟩
    simp at eq; subst eq; simp at no
  · obtain ⟨_, _, no, _⟩ := (all [{ name := 1 }] [{ name := 1 }] (fun _ => false) [] (.text { name := 1 }) (by simp)).1.mp
      ⟨{ name := 1 }, by simp [Stands], rfl, by simp⟩
    cases no

/-- What stood on a page at one time, and who could read it then. -/
structure Moment where (page readers : List Nat)
/-- Who may look at what was deleted or replaced, as declared for a part. `readersThen` means whoever could read it while it stood there. -/
inductive Looks where | nobody | readersThen | everybody
/-- `past` is how a part was at each time before `now`. Something that is no longer on the page, and is still kept, is shown exactly to those whom the
    declaration names, as long as they may read the part now. What authors see of their own is left to `LOCAL_6`. -/
def SECRET_39 (looks : Looks → (past : List Moment) → (now : Moment) → (thing who : Nat) → Bool) : Prop := ∀ says past now n w, n ∉ now.page →
  (looks says past now n w = true ↔ w ∈ now.readers ∧ match says with
    | .nobody => False
    | .readersThen => ∃ m ∈ past, n ∈ m.page ∧ w ∈ m.readers
    | .everybody => ∃ m ∈ past, n ∈ m.page)
theorem SECRET_39_met : SECRET_39 fun says past now n w => now.readers.contains w && match says with
    | .nobody => false
    | .readersThen => past.any fun m => m.page.contains n && m.readers.contains w
    | .everybody => past.any (·.page.contains n) := by
  intro says past now n w _; cases says <;> simp
/-- Opens every old page to whoever may read the part. Alice writes that Bob is hopeless and deletes it at once, and Bob opens last night's page. -/
theorem SECRET_39_broken : ¬ SECRET_39 fun _ past now n w => now.readers.contains w && past.any (·.page.contains n) := fun all =>
  absurd ((all .nobody [⟨[5], [1, 2]⟩] ⟨[], [1, 2]⟩ 5 2 (by simp)).mp (by decide)).2 id

/-- Two things that are declared for a document. May later members read what was deleted, and how many days does writing last? -/
structure Terms where (shared : Bool) (lasts : Nat)
inductive Written where | thing (n : Nat) | terms (who : Nat) (t : Terms)
/-- What the document began with, or the last thing that somebody declared who `may`. -/
def declared (first : Terms) (may : Nat → Bool) (h : List Written) : Terms :=
  h.foldl (fun | was, .terms w t => if may w then t else was | was, _ => was) first
/-- `built` is what the application on this device would choose by itself. `says` is what the device says is declared, and `holds` what it goes by
    for one thing. -/
structure Rules where
  says : (built first : Terms) → (may : Nat → Bool) → List Written → Terms
  holds : (built first : Terms) → (may : Nat → Bool) → List Written → Nat → Terms
/-- `h` is in the order that counts, oldest first. Whatever its application would choose, every device says the same to everybody, which is what
    somebody entitled declared last. A thing goes by what was declared when it was written. Nothing said later alters that, except that somebody entitled
    may hide it from later members. These two declarations stand for all others. Who is entitled does not change here, and what somebody writes who has
    not heard of a change is left out. -/
def APP_13 (r : Rules) : Prop := ∀ built first may h, r.says built first may h = declared first may h ∧
  (∀ other, r.holds other first may h = r.holds built first may h) ∧
  (∀ n, .thing n ∉ h → r.holds built first may (h ++ [.thing n]) n = declared first may h) ∧
  ∀ n x, .thing n ∈ h → let was := r.holds built first may h n; let is := r.holds built first may (h ++ [x]) n
    is = was ∨ ∃ w t, x = .terms w t ∧ may w = true ∧ t.shared = false ∧ is = { was with shared := false }
/-- What was there before `n` was written. -/
def before (n : Nat) : List Written → List Written
  | [] => []
  | .thing m :: h => if m = n then [] else .thing m :: before n h
  | x :: h => x :: before n h
theorem APP_13_met : APP_13 ⟨fun _ => declared, fun _ first may h n => declared first may (before n h)⟩ := by
  refine fun _ first may h => ⟨rfl, fun _ => rfl, fun n no => ?_, fun n x yes => .inl ?_⟩ <;> dsimp only <;> congr 1 <;>
    induction h <;> grind [before, cases Written]
/-- One goes by the last word for everything. The club's past was hidden, in March it is declared shared, and Dana reads a remark that Alice was told no
    newcomer would see. The other goes by what the application on each device would choose. -/
theorem APP_13_broken : ¬ APP_13 ⟨fun _ => declared, fun _ first may h _ => declared first may h⟩ ∧
    ¬ APP_13 ⟨fun built _ _ _ => built, fun built _ _ _ _ => built⟩ := by
  constructor <;> intro all
  · have := (all ⟨false, 9⟩ ⟨false, 9⟩ (fun _ => true) [.thing 1]).2.2.2 1 (.terms 1 ⟨true, 9⟩) (by simp)
    simp [declared] at this
  · simpa [declared] using (all ⟨true, 9⟩ ⟨false, 9⟩ (fun _ => true) []).1

/-- Something in a shared document is sealed to some people, by somebody who goes by what they know. Or a person is removed. -/
inductive Shared where | sealedTo (n : Nat) (who : List Nat) | removed (who : Nat)
/-- It was sealed to this person, so they have been able to read it. -/
def Given (h : List Shared) (n w : Nat) : Prop := ∃ who, .sealedTo n who ∈ h ∧ w ∈ who
/-- Lists what is there now and was ever sealed to this person, whether before their removal or after it, and nothing else. -/
def APP_8 (list : (there : List Nat) → List Shared → (who : Nat) → List Nat) : Prop := ∀ there h w n, n ∈ list there h w ↔ n ∈ there ∧ Given h n w
def givenTo (w : Nat) (h : List Shared) : List Nat := h.flatMap fun | .sealedTo n who => if w ∈ who then [n] else [] | .removed _ => []
theorem mem_givenTo {w n : Nat} {h : List Shared} : n ∈ givenTo w h ↔ Given h n w := by
  simp only [givenTo, List.mem_flatMap, Given]; constructor
  · rintro ⟨s, m, i⟩; cases s <;> grind
  · rintro ⟨who, m, i⟩; exact ⟨_, m, by simp [i]⟩
/-- Collects all that was ever sealed to them, and leaves out what has gone. -/
theorem APP_8_met : APP_8 fun there h w => (givenTo w h).filter (· ∈ there) := fun there h w n => by simp [mem_givenTo, and_comm]
/-- Goes by who had the right, and stops at the removal. Carol had not heard of it, and sealed password 9 to him as well. -/
theorem APP_8_broken : ¬ APP_8 fun there h w => (givenTo w (h.takeWhile fun | .removed v => v != w | _ => true)).filter (· ∈ there) := fun all =>
  absurd ((all [8, 9] [.sealedTo 8 [1, 3], .removed 3, .sealedTo 9 [1, 3]] 3 9).mpr ⟨by simp, [1, 3], by simp⟩) (by decide)

/-- The library names some readers first. Or the thing is back, and it names readers to the application, if there are any to name. -/
inductive Reply where | first (readers : List Nat) | back (readers : List Nat)
/-- Something deleted is to come back. Somebody `asked` for it, or it comes back through a change by somebody who had not heard of the deletion.
    `readers` could read it once it is back, and `told` are those named already. Every other reader who was never given it is named. Whoever asked is told
    of them first, before it is back. If nobody asked, it is back and the application is told at once. "Never shown" is here "never sealed to them, as
    far as this device knows". -/
def UNDO_5 (reply : (asked : Bool) → (readers : List Nat) → List Shared → (n : Nat) → (told : List Nat) → Reply) : Prop := ∀ asked readers h n told,
  let new w := w ∈ readers ∧ ¬ Given h n w ∧ w ∉ told
  match reply asked readers h n told with
  | .first l => asked = true ∧ (∃ w, new w) ∧ ∀ w, w ∈ l ↔ new w
  | .back l => (asked = true → ∀ w, ¬ new w) ∧ ∀ w, w ∈ l ↔ new w
def neverGiven (readers : List Nat) (h : List Shared) (n : Nat) (told : List Nat) : List Nat :=
  readers.filter fun w => !(givenTo w h).contains n && !told.contains w
theorem UNDO_5_met : UNDO_5 fun asked readers h n told => let l := neverGiven readers h n told; if asked && !l.isEmpty then .first l else .back l := by
  intro asked readers h n told
  have all : ∀ w, w ∈ neverGiven readers h n told ↔ w ∈ readers ∧ ¬ Given h n w ∧ w ∉ told := by simp [neverGiven, mem_givenTo]
  dsimp only; generalize neverGiven readers h n told = l at all; cases asked <;> cases l <;> simp [← all]
/-- One sees that every reader may read it, and brings it back. Dana joined after it was deleted. The other names her to somebody who asks, and says
    nothing when a move that Carol made offline brings the folder back. -/
theorem UNDO_5_broken : ¬ UNDO_5 (fun _ _ _ _ _ => .back []) ∧ ¬ UNDO_5 fun asked readers h n told =>
    let l := neverGiven readers h n told; if asked && !l.isEmpty then .first l else .back [] :=
  ⟨fun all => by simpa [Given] using (all true [4] [.sealedTo 7 [1, 2]] 7 []).2 4, fun all => by simpa [Given] using (all false [4] [.sealedTo 7 [1, 2]] 7 []).2 4⟩

/-- Somebody deletes a note, having seen these letters in it. -/
structure Clearing where (name : Nat) (seen : List Nat)
/-- What is left of the note, and notices that a deletion took a letter its author had not seen. -/
structure Screen where (page : List Nat) (told : List (Nat × Nat))
/-- A letter that somebody saw who deleted the note is gone, unless something that none of them saw has brought the note back. Whether that
    can happen is for the type to say (`TYPE_13`). Any other letter is still on the page, or the application is told which one went and
    through which deletion. It is told so only of a letter that is gone and that the author of that deletion had not seen. Nothing else is on the page. -/
def KNOW_11 (f : List Nat → List Clearing → Screen) : Prop := ∀ typed clears, let s := f typed clears
  (∀ n ∈ s.page, n ∈ typed ∧ ((∃ c ∈ clears, n ∈ c.seen) → ∃ m ∈ typed, ∀ c ∈ clears, m ∉ c.seen)) ∧
  (∀ n ∈ typed, (∀ c ∈ clears, n ∉ c.seen) → n ∈ s.page ∨ ∃ c ∈ clears, (c.name, n) ∈ s.told) ∧
  ∀ d n, (d, n) ∈ s.told → n ∈ typed ∧ n ∉ s.page ∧ ∃ c ∈ clears, c.name = d ∧ n ∉ c.seen
/-- One version hides the whole note, and tells. -/
def hideAndTell (typed : List Nat) (clears : List Clearing) : Screen := if clears = [] then ⟨typed, []⟩ else
  ⟨[], clears.flatMap fun c => (typed.filter (· ∉ c.seen)).map (c.name, ·)⟩
/-- Another keeps what nobody who deleted the note had seen, and a third brings the whole note back for it. Then there is nothing to tell. -/
theorem KNOW_11_met : KNOW_11 hideAndTell ∧ KNOW_11 (fun typed clears => ⟨typed.filter fun n => ∀ c ∈ clears, n ∉ c.seen, []⟩) ∧
    KNOW_11 fun typed clears => ⟨if ∃ m ∈ typed, ∀ c ∈ clears, m ∉ c.seen then typed else [], []⟩ := by
  refine ⟨?_, ?_, ?_⟩ <;> intro typed clears <;> have := List.exists_mem_of_ne_nil clears <;> by_cases c : clears = [] <;> simp [hideAndTell, c] <;> grind
/-- Hides the whole note and says nothing. -/
theorem KNOW_11_broken : ¬ KNOW_11 fun typed clears => ⟨if clears.isEmpty then typed else [], []⟩ := fun all =>
  absurd ((all [5] [⟨1, []⟩]).2.1 5 (by simp) (by simp)) (by simp)

/-- What somebody answered about a piece of writing, that it goes or that it stays. -/
structure Answer where (who about : Nat) (goes : Bool) deriving DecidableEq
def silent (answers : List Answer) (who n : Nat) : Bool := answers.all fun a => a.who != who || a.about != n
/-- They say that it stays, and not also that it goes. -/
def keeps (answers : List Answer) (who n : Nat) : Bool := decide (⟨who, n, false⟩ ∈ answers ∧ ⟨who, n, true⟩ ∉ answers)
/-- Now `clears` are erasures of one text, `written` is what people wrote inside it, and `told` holds questions, each to somebody. All of it is on the
    page until somebody erases the text. Then what nobody who erased it had seen is off the page at once. Each of them is asked whether it goes too, until
    they answer. Once they have had long enough, which is `late`, the one named to settle such things is asked as well. It is back on the page if that
    person says that it stays, or says nothing and everybody who erased the text says so. No other word counts, and nobody is asked about anything else.
    What one of them had seen is gone, as SECRET-30 says. For things put into an erased container the type chooses, as in `TYPE_12`. -/
def SECRET_38 (f : (settler : Nat) → (late : Bool) → (written : List Nat) → List Clearing → List Answer → Screen) : Prop :=
  ∀ settler late written clears answers n, let s := f settler late written clears answers
  let fresh := n ∈ written ∧ ∀ c ∈ clears, n ∉ c.seen
  let stays w := keeps answers w n = true
  let open_ w := silent answers w n = true
  (n ∈ s.page ↔ fresh ∧ (clears = [] ∨ stays settler ∨ open_ settler ∧ ∀ c ∈ clears, stays c.name)) ∧
  ∀ d, (d, n) ∈ s.told ↔ fresh ∧ open_ settler ∧ ∃ c ∈ clears, open_ c.name ∧ (d = c.name ∨ late = true ∧ d = settler)
/-- `settles` says whether the word of the one named for it counts. -/
def askAndHide (settles : Bool) (settler : Nat) (late : Bool) (written : List Nat) (clears : List Clearing) (answers : List Answer) : Screen :=
  let fresh := written.filter fun n => clears.all fun c => !c.seen.contains n
  ⟨fresh.filter fun n => clears.isEmpty || settles && keeps answers settler n || silent answers settler n && clears.all fun c => keeps answers c.name n,
   (fresh.filter (silent answers settler)).flatMap fun n => clears.flatMap fun c =>
     if silent answers c.name n then (c.name, n) :: if late then [(settler, n)] else [] else []⟩
theorem SECRET_38_met : SECRET_38 (askAndHide true) := by
  intro settler late written clears answers n
  refine ⟨by simp [askAndHide]; grind, fun d => ?_⟩
  simp only [askAndHide, List.mem_flatMap, List.mem_filter]; cases late <;> simp <;> grind
/-- One shows what whoever erased the text had not seen, which is right after a deletion. The whole address is in Bob's correction. In the other only
    Alice can answer, and she has left for good. The club's telephone number, which Bob had put in, stays hidden for ever. -/
theorem SECRET_38_broken : ¬ SECRET_38 (fun _ _ written clears _ => ⟨written.filter fun n => ∀ c ∈ clears, n ∉ c.seen, []⟩) ∧
    ¬ SECRET_38 (askAndHide false) :=
  ⟨fun all => absurd ((all 9 false [5] [⟨1, []⟩] [] 5).1.mp (by simp)) (by decide),
   fun all => absurd ((all 9 true [5] [⟨1, []⟩] [⟨9, 5, false⟩] 5).1.mpr (by decide)) (by decide)⟩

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
/-- Something is `good` exactly when it is here, is fit by itself, and everything it rests on is good. -/
def Rests (fit : Edit → Bool) (h : List Edit) (good : Nat → Bool) : Prop :=
  ∀ n, good n = true ↔ ∃ e ∈ h, e.name = n ∧ fit e = true ∧ ∀ m ∈ base e, good m = true
theorem sound_rests (fit : Edit → Bool) (h) (o : Ordered h) : Rests fit h (sound fit h) := by
  have here (n) : sound fit h n = true → ∃ e ∈ h, e.name = n := by clear o; induction h <;> grind [sound]
  have each : ∀ e ∈ h, (sound fit h e.name = true ↔ fit e = true ∧ ∀ n ∈ base e, sound fit h n = true) := by
    clear here; induction h <;> grind [sound, Ordered]
  intro n; exact ⟨fun s => by obtain ⟨e, i, rfl⟩ := here n s; exact ⟨e, i, rfl, (each e i).mp s⟩, fun ⟨e, i, eq, f⟩ => eq ▸ (each e i).mpr f⟩
/-- An edit counts exactly when everything it rests on is here and counts and, if it is a claim, it was granted. So a claim that waits
    holds up what rests on it and nothing else, whoever made it. -/
def CLAIM_5 (counts : (granted : Nat → Bool) → List Edit → Nat → Bool) : Prop := ∀ granted h, Ordered h →
  Rests (fun e => !e.claim || granted e.name) h (counts granted h)
theorem CLAIM_5_met : CLAIM_5 fun granted => sound fun e => !e.claim || granted e.name := fun _ => sound_rests _
/-- Holds everything until every claim is granted. -/
theorem CLAIM_5_broken : ¬ CLAIM_5 fun granted h _ => h.all fun e => !e.claim || granted e.name := fun all => absurd
  ((all (fun _ => false) [{ name := 2 }, { name := 1, claim := true }] (by simp [Ordered, base]) 2).mpr ⟨{ name := 2 }, by simp [base]⟩) (by decide)
/-- `closed n` says that nothing can take back `n` by itself any more. A result is final when that is so
    and everything it rests on, permission included, is here and final too, and only then. -/
def CLAIM_7 (final : (closed : Nat → Bool) → List Edit → Nat → Bool) : Prop := ∀ closed h, Ordered h → Rests (closed ·.name) h (final closed h)
theorem CLAIM_7_met : CLAIM_7 fun closed => sound (closed ·.name) := fun _ => sound_rests _
/-- Looks at the sale alone, and not at the restock it came from. -/
theorem CLAIM_7_broken : ¬ CLAIM_7 fun closed _ n => closed n := fun all => by
  simpa [base] using (all (· == 2) [{ name := 2, needs := [1] }, { name := 1 }] (by simp [Ordered, base]) 2).mp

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

/-- A change to one item, which lies in one part. It states the day it was made. -/
structure Entry where (name item part day : Nat)
inductive Scope where | document | part (p : Nat) | item (i : Nat)
def Scope.has : Scope → Entry → Prop
  | .document, _ => True
  | .part p, e => e.part = p
  | .item i, e => e.item = i
/-- Closing something lists the entries that stay, and the closings that its author knew of. -/
structure Closing where (name : Nat) (of : Scope) (lists : List Nat) (knew : List Nat := [])
/-- `final` says that a result is final, `settle` which closing stands, and `reopen` opens one again. Whoever closes, erases, settles or
    calls something final here is entitled to, and nobody calls something final if they know of a closing that shuts it out. -/
inductive Fact where
  | entry (e : Entry)
  | final (entry : Nat)
  | close (c : Closing)
  | erase (entry : Nat)
  | settle (closing : Nat)
  | reopen (who closing : Nat)
/-- This closing is about `e`, and nobody who `may` has opened it again. -/
def Over (may : Nat → Bool) (h : List Fact) (e : Entry) (c : Closing) : Prop := .close c ∈ h ∧ c.of.has e ∧ ∀ who, may who = true → .reopen who c.name ∉ h
/-- It decides about `e`. Its author knew of no other closing about it. -/
def Shuts (may : Nat → Bool) (h : List Fact) (e : Entry) (c : Closing) : Prop := Over may h e c ∧ ∀ d, Over may h e d → d.name ∉ c.knew
/-- Which entries count, which can be read as part of it, and whose authors are told of which closing. `may` is declared, and says who can open a
    closing again. If nobody can, it is for good. -/
structure Book where
  counts : (may : Nat → Bool) → List Fact → Entry → Prop
  read : (may : Nat → Bool) → List Fact → Entry → Prop
  told : (may : Nat → Bool) → List Fact → Entry → Closing → Prop
/-- An entry that is here counts if it was called final, or if every closing that decides about it lists it. So it does if there is none. If there are some
    and none lists it, it does not count, whatever day it states. Erasing takes away what can be read, and just the same entries count. A closing by
    somebody who says that they knew of an earlier one alters nothing that was closed by that one. Shutting out devices and replacing secrets are left out. -/
def GO_23 (b : Book) : Prop := ∀ may h e,
  (.entry e ∈ h → .final e.name ∈ h ∨ (∀ c, Shuts may h e c → e.name ∈ c.lists) → b.counts may h e) ∧
  (.entry e ∉ h ∨ .final e.name ∉ h ∧ (∃ c, Shuts may h e c) ∧ (∀ c, Shuts may h e c → e.name ∉ c.lists) → ¬ b.counts may h e) ∧
  (b.read may h e ↔ b.counts may h e ∧ .erase e.name ∉ h) ∧
  ∀ k, (∀ x, (∀ n, x ≠ .erase n) → (x ∈ h ↔ x ∈ k)) → (b.counts may h e ↔ b.counts may k e)
/-- Of closings made apart, what any of them lists counts. Once one is settled on, that one alone decides. Two that are settled on for one entry are left
    out. A closing whose author hides that they knew of another passes for one made apart. Whoever made an entry that does not count is told of each such
    closing about it, and of no other. -/
def GO_25 (b : Book) : Prop := ∀ may h e, (∀ c, b.told may h e c ↔ .entry e ∈ h ∧ Shuts may h e c ∧ ¬ b.counts may h e) ∧
  (.entry e ∈ h → .final e.name ∉ h →
    ((∀ c, Shuts may h e c → .settle c.name ∉ h) → (∃ c, Shuts may h e c) → (b.counts may h e ↔ ∃ c, Shuts may h e c ∧ e.name ∈ c.lists)) ∧
    ∀ c, Shuts may h e c → .settle c.name ∈ h → (∀ d, Shuts may h e d → .settle d.name ∈ h → d = c) → (b.counts may h e ↔ e.name ∈ c.lists))
/-- `shuts` says which closings decide about an entry. -/
def book (shuts : (Nat → Bool) → List Fact → Entry → Closing → Prop) : Book :=
  let counts may h e := .entry e ∈ h ∧ (.final e.name ∈ h ∨ (∀ c, ¬ shuts may h e c) ∨
    ∃ c, shuts may h e c ∧ e.name ∈ c.lists ∧ (.settle c.name ∈ h ∨ ∀ d, shuts may h e d → .settle d.name ∉ h))
  ⟨counts, fun may h e => counts may h e ∧ .erase e.name ∉ h, fun may h e c => .entry e ∈ h ∧ shuts may h e c ∧ ¬ counts may h e⟩
theorem GO_23_met : GO_23 (book Shuts) := by
  refine fun may h e => ⟨by grind [book], by grind [book], Iff.rfl, fun k same => ?_⟩
  have shuts (c : Closing) : Shuts may h e c ↔ Shuts may k e c := by simp [Shuts, Over, same]
  simp [book, shuts, same]
theorem GO_25_met : GO_25 (book Shuts) := fun may h e => ⟨fun _ => Iff.rfl, by grind [book]⟩
/-- One goes by the day an entry states. In March a phone brings an expense that says January, and the agreed total changes. In the other the latest closing
    decides, and somebody closes the accounts again without the train ticket. -/
theorem GO_23_broken : ¬ GO_23 (book fun may h e c => Shuts may h e c ∧ 1 < e.day) ∧
    ¬ GO_23 (book fun may h e c => Over may h e c ∧ ∀ d, Over may h e d → c.name ∉ d.knew) := by
  constructor <;> intro all
  · have := (all (fun _ => false) [.entry ⟨9, 9, 1, 1⟩, .close ⟨5, .document, [1], []⟩] ⟨9, 9, 1, 1⟩).2.1
    simp [book, Shuts, Over, Scope.has] at this
  · have := (all (fun _ => false) [.entry ⟨2, 2, 1, 1⟩, .close ⟨5, .document, [2], []⟩, .close ⟨6, .document, [], [5]⟩] ⟨2, 2, 1, 1⟩).1
    simp [book, Shuts, Over, Scope.has] at this; grind
/-- One takes nothing at all once something is closed, so an address in it can never be erased. In the other an erased expense no longer counts. -/
theorem GO_23_needs_erasing : ¬ GO_23 { book Shuts with read := fun may h e => (book Shuts).counts may h e ∧ (.erase e.name ∈ h → ∃ c, Shuts may h e c) } ∧
    ¬ GO_23 { book Shuts with counts := fun may h e => (book Shuts).counts may h e ∧ .erase e.name ∉ h } := by
  constructor <;> intro all
  · have := (all (fun _ => false) [.entry ⟨9, 9, 1, 1⟩, .close ⟨5, .document, [9], []⟩, .erase 9] ⟨9, 9, 1, 1⟩).2.2.1
    simp [book, Shuts, Over, Scope.has] at this
  · have := (all (fun _ => false) [.entry ⟨9, 9, 1, 1⟩, .erase 9] ⟨9, 9, 1, 1⟩).1
    simp [book, Shuts, Over] at this
/-- One counts only what every closing lists. Two treasurers close the accounts apart, and the train ticket and the hall are both gone.
    The other says nothing to somebody whose expense came too late. -/
theorem GO_25_broken : ¬ GO_25 { book Shuts with counts := fun may h e => .final e.name ∈ h ∨ ∀ c, Shuts may h e c → e.name ∈ c.lists } ∧
    ¬ GO_25 { book Shuts with told := fun _ _ _ _ => False } := by
  constructor <;> intro all
  · have := (all (fun _ => false) [.entry ⟨2, 2, 1, 1⟩, .close ⟨5, .document, [2], []⟩, .close ⟨6, .document, [3], []⟩] ⟨2, 2, 1, 1⟩).2 (by simp) (by simp)
    simp [Shuts, Over, Scope.has] at this
  · have := (all (fun _ => false) [.entry ⟨9, 9, 1, 1⟩, .close ⟨5, .document, [], []⟩] ⟨9, 9, 1, 1⟩).1 ⟨5, .document, [], []⟩
    simp [book, Shuts, Over, Scope.has] at this

/-- Work on an item takes effect in a document. Or its author is told that it did not, and has it still. Or the screen says "sent", and that is all. -/
inductive Landing where | takes (doc : Nat) | returned (work : Nat) | sent
/-- `moves` says which items moved to which documents, oldest first. After them `item` is in `d`, which is `doc` if it never moved. -/
def LiesIn (moves : List (Nat × Nat)) (doc item d : Nat) : Prop :=
  (∃ a b, moves = a ++ (item, d) :: b ∧ ∀ m ∈ b, m.1 ≠ item) ∨ (∀ m ∈ moves, m.1 ≠ item) ∧ d = doc
/-- Somebody works on an item in `doc`, where it was as far as they knew. That takes effect where the item is now, if they may write there.
    If not, they are told and still have their work. Who can then see it there is left to `SECRET_37`, and how it is checked there to MOVE-4. Left out is
    work on several items of which only some have moved. -/
def GO_24 (land : (moves : List (Nat × Nat)) → (may : (who doc : Nat) → Bool) → (who doc item work : Nat) → Landing) : Prop :=
  ∀ moves may who doc item work d, LiesIn moves doc item d →
    (may who d = true → land moves may who doc item work = .takes d) ∧ (may who d = false → land moves may who doc item work = .returned work)
def follow (moves : List (Nat × Nat)) (doc item : Nat) : Nat := moves.foldl (fun d m => if m.1 = item then m.2 else d) doc
theorem follow_iff {item d : Nat} (moves) : ∀ doc, LiesIn moves doc item d → follow moves doc item = d := by
  have still : ∀ (l : List (Nat × Nat)) (doc : Nat), (∀ m ∈ l, m.1 ≠ item) → follow l doc item = doc := by
    intro l; induction l with | nil => exact fun _ _ => rfl | cons m l ih => intro doc no; simp_all [follow]
  rintro doc (⟨a, b, rfl, no⟩ | ⟨no, rfl⟩)
  · simp only [follow, List.foldl_append, List.foldl_cons, ite_true]; exact still b d no
  · exact still moves _ no
theorem GO_24_met : GO_24 fun moves may who doc item work => let d := follow moves doc item; if may who d then .takes d else .returned work := by
  intro moves may who doc item work d lies; simp only [follow_iff moves doc lies]; exact ⟨fun y => by simp [y], fun n => by simp [n]⟩
/-- Puts it in the document it was made in, where the item no longer is. -/
theorem GO_24_broken : ¬ GO_24 fun moves may who doc item work =>
    if moves.any (·.1 == item) then .sent else if may who doc then .takes doc else .returned work := fun all =>
  absurd ((all [(5, 2)] (fun _ _ => true) 3 1 5 9 2 (.inl ⟨[], [], rfl, by simp⟩)).1 rfl) (by simp)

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
/-- What opening gives: the texts, and the places at fault. Or word that the list is lost. -/
inductive Opened where | page (texts : List Nat) (fault : List Nat) | lost
/-- What is shown is every listed part that is there, undamaged, in its own place and of the latest version, and nothing else.
    Every other place that is listed is named as being at fault. So one lost file never hides the rest, and is never passed over in silence.
    When the list is lost there is no page at all, and the application is told that. -/
def LOCAL_5 (read : Store → Opened) : Prop := ∀ s, match read s with
  | .page texts fault => ∃ l, s.list = some l ∧ texts = (l.filter (fits s)).filterMap (fun x => (s.file x.1).map (·.text)) ∧
      ∀ p, p ∈ fault ↔ ∃ v, (p, v) ∈ l ∧ fits s (p, v) = false
  | .lost => s.list = none
theorem LOCAL_5_met : LOCAL_5 fun s => match s.list with
    | none => .lost
    | some l => .page ((l.filter (fits s)).filterMap fun x => (s.file x.1).map (·.text)) ((l.filter (!fits s ·)).map (·.1)) := by
  intro s; dsimp only; cases s.list <;> simp
/-- One shows whatever it can find. The other shows nothing unless it finds everything, so a relay that loses one file blanks the document. -/
theorem LOCAL_5_broken : ¬ LOCAL_5 (fun s => .page ((s.list.getD []).filterMap fun x => (s.file x.1).map (·.text)) []) ∧
    ¬ LOCAL_5 fun s => match s.list with
      | none => .lost
      | some l => if l.all (fits s) then .page (l.filterMap fun x => (s.file x.1).map (·.text)) [] else .page [] ((l.filter (!fits s ·)).map (·.1)) := by
  constructor <;> intro all
  · obtain ⟨l, e, _, fault⟩ := all ⟨some [(1, 1)], fun _ => none⟩
    cases e; exact absurd ((fault 1).mpr ⟨1, by simp, by decide⟩) (by simp)
  · obtain ⟨l, e, t, _⟩ := all ⟨some [(1, 1), (2, 1)], fun p => if p = 1 then some ⟨1, 1, true, 5⟩ else none⟩
    cases e; revert t; decide

/-- Writing that was refused or excluded, still on somebody's device. -/
structure Kept where (name author : Nat) deriving DecidableEq
/-- Somebody asks to share such writing with everyone, or to show it to one person. -/
inductive Event where | update | share (who : Nat) (what : Kept) | show (who to : Nat) (what : Kept)
/-- Pairs of a piece of writing and a person. -/
abbrev Passed := (member : Nat → Bool) → List Kept → List Event → List (Kept × Nat)
/-- Such writing goes out to everyone exactly when its author or a member chose to share it, still under its author's name and beside the name of whoever
    chose. Before that, only those get to see it whom its author chose to show it to, and every member among them does. Whether others can be shown it
    is left out. -/
def LOCAL_9 (sent shown : Passed) : Prop := ∀ member kept events what who,
  ((what, who) ∈ sent member kept events ↔ what ∈ kept ∧ .share who what ∈ events ∧ (who = what.author ∨ member who = true)) ∧
  let asked := what ∈ kept ∧ .show what.author who what ∈ events
  ((what, who) ∈ shown member kept events → asked) ∧ (asked → member who = true → (what, who) ∈ shown member kept events)
def chosen : Passed := fun member kept events => kept.flatMap fun k => (events.filterMap fun
  | .share who what => if what = k ∧ (who = k.author ∨ member who = true) then some who else none | _ => none).map (k, ·)
def looks : Passed := fun _ kept events => kept.flatMap fun k => (events.filterMap fun
  | .show who to what => if what = k ∧ who = k.author then some to else none | _ => none).map (k, ·)
theorem LOCAL_9_met : LOCAL_9 chosen looks := fun _ _ _ _ _ => ⟨by unfold chosen; grind, by unfold looks; grind, fun a _ => by unfold looks; grind⟩
/-- In one an update sends it all again in its author's name. In the other Bob can only share his refused paragraph with everybody or keep it. -/
theorem LOCAL_9_broken : ¬ LOCAL_9 (fun member kept events => chosen member kept events ++
    events.flatMap fun | .update => kept.map fun k => (k, k.author) | _ => []) looks ∧ ¬ LOCAL_9 chosen fun _ _ _ => [] :=
  ⟨fun all => absurd ((all (fun _ => true) [⟨1, 7⟩] [.update] ⟨1, 7⟩ 7).1.mp (by simp)).2.1 (by simp),
   fun all => absurd ((all (fun _ => true) [⟨1, 7⟩] [.show 7 2 ⟨1, 7⟩] ⟨1, 7⟩ 2).2.2 (by simp) rfl) (by simp)⟩

inductive Standing where | counts | waiting | refused deriving DecidableEq
/-- With `hide` the device has to keep it from this person, for example because its time is up. -/
structure Held where (part author : Nat) (standing : Standing) (text : Nat) (hide : Bool := false)
/-- With or without a connection, the export has everything held here that the person may read or wrote themselves and that need not be hidden from them,
    each with its standing, and nothing else. So somebody who was cut off can still take their own words with them. -/
def LOCAL_15 (exported : (online : Bool) → (may : Nat → Bool) → (who : Nat) → List Held → List Held) : Prop := ∀ online may who held x,
  x ∈ exported online may who held ↔ x ∈ held ∧ x.hide = false ∧ (may x.part = true ∨ x.author = who)
def readable (may : Nat → Bool) (who : Nat) (x : Held) : Bool := !x.hide && (may x.part || x.author == who)
/-- Goes through what counts, then what waits, then what was refused. -/
theorem LOCAL_15_met : LOCAL_15 fun _ may who held => [.counts, .waiting, .refused].flatMap fun s => held.filter fun x => x.standing = s && readable may who x :=
  fun _ may who held x => by cases c : x.standing <;> simp [c, readable]
/-- One exports the page. Another goes only by the parts a person may still read, and keeps back Bob's own last paragraph. The third adds a note whose
    time was up last year. -/
theorem LOCAL_15_broken : ¬ LOCAL_15 (fun _ may who held => held.filter fun x => x.standing = .counts && readable may who x) ∧
    ¬ LOCAL_15 (fun _ may _ held => held.filter fun x => !x.hide && may x.part) ∧
    ¬ LOCAL_15 fun _ may who held => held.filter fun x => may x.part || x.author == who :=
  ⟨fun all => absurd ((all false (fun _ => true) 2 [⟨1, 2, .refused, 5, false⟩] ⟨1, 2, .refused, 5, false⟩).mpr (by simp)) (by simp),
   fun all => absurd ((all false (fun _ => false) 2 [⟨1, 2, .refused, 5, false⟩] ⟨1, 2, .refused, 5, false⟩).mpr (by simp)) (by simp),
   fun all => absurd ((all false (fun _ => true) 2 [⟨1, 2, .counts, 5, true⟩] ⟨1, 2, .counts, 5, true⟩).mp (by simp)).2.1 (by simp)⟩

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

/-! ## Opening one note without the rest -/

/-- What a device can hold of one part of a document.
    `word` is what edit `of` by `who` says about one place, such as a note, under its signature. `past` are all edits that its author had made in that part up
    to then, this one too, and `so` are those of them that changed this place. If it is one of those itself, then this is the edit. If not, it only says how
    things stand there. A real one names only the last of each, and is no longer after years. So a word counts as one thing below.
    `out` ends somebody's right to change the part. It names their last edits that it honours, and with them go all that those tell of. There are several if
    a device of theirs was put back to an earlier state. -/
inductive Hold where | word (of who place : Nat) (so past : List Nat) | out (who : Nat) (last : List Nat)
  deriving DecidableEq
/-- A name stands for one edit, by one person, that says one thing about each place. -/
def OneName (h : List Hold) : Prop := ∀ f v w a b s t p q, .word f v a s p ∈ h → .word f w b t q ∈ h → v = w ∧ (a = b → s = t ∧ p = q)
/-- What edit `f` by `w` says about place `a` is here, and it tells of edit `n`. -/
def Tells (h : List Hold) (a w f n : Nat) : Prop := ∃ so past, .word f w a so past ∈ h ∧ n ∈ so
/-- Edit `n` by `w` stands in place `a`. It is here, and every ending of their right names an edit that tells of it. -/
def Shows (h : List Hold) (a w n : Nat) : Prop := Tells h a w n n ∧ ∀ last, .out w last ∈ h → ∃ f ∈ last, Tells h a w f n
/-- Edit `f` by `w` is known here, if only from what it says about some other place, and no other edit here tells of it. -/
def Newest (h : List Hold) (w f : Nat) : Prop :=
  (∃ b so past, .word f w b so past ∈ h) ∧ ∀ g b so past, .word g w b so past ∈ h → f ∈ past → g = f
/-- Something by `w` may still appear in place `a`. Edit `n` does not stand there now, and would if it came together with other things that can still come.
    And there is reason to expect it. The right of `w` has ended here, or something here tells of `n` in that place, or the newest edit of theirs that is
    known here will tell of it, once what it says about that place has come. -/
def Lacks (h : List Hold) (a w : Nat) : Prop := ∃ later n, OneName (h ++ later) ∧ Shows (h ++ later) a w n ∧ ¬ Shows h a w n ∧
  ((∃ last, .out w last ∈ h) ∨ ∃ f, Tells h a w f n ∨ Newest h w f ∧ Tells (h ++ later) a w f n)
/-- For each note and each person, a device says that something of theirs may be lacking there, exactly if that is so. So what somebody signs after they were
    put out hides nothing, and makes nothing seem to be lacking. If somebody passes on an edit without what it says about this note, that is noticed. And a
    device that has opened one note does not call the next one complete.
    If an ending names a last edit that is not here, nobody can tell what its author had changed, so something may be lacking in every note. Somebody who is
    in can bring that about for work of their own, by keeping back what their newest edit says, and only until they are put out. And if they leave an edit
    out of what they sign, that one stays hidden, and nobody else's. That an edit or an ending exists of which nothing here tells, nobody can know (rows 10
    and 21 of the limits). Assumed: a name stands for one edit, and whoever ends somebody's right may do that.
    Left out: letting somebody back in, and an edit here that names an ending which is not here (KNOW-12). -/
def KNOW_19 (lacks : List Hold → (place who : Nat) → Bool) : Prop := ∀ h a w, OneName h → (lacks h a w = true ↔ Lacks h a w)
/-- What edit `f` says about place `a` is not here, and it can still be one by `w`. -/
def Open (h : List Hold) (a w f : Nat) : Prop := ∀ v b so past, .word f v b so past ∈ h → v = w ∧ b ≠ a
/-- The same as `Lacks`, seen from what is here. Edit `n` does not stand there, and nothing here rules it out. -/
def Owed (h : List Hold) (a w n : Nat) : Prop := ¬ Shows h a w n ∧ (Tells h a w n n ∨ Open h a w n) ∧
  (∀ last, .out w last ∈ h → ∃ f ∈ last, Tells h a w f n ∨ Open h a w f) ∧ ((∃ last, .out w last ∈ h) ∨ (∃ f, Tells h a w f n) ∨ Newest h w n)
theorem Tells.more {h k : List Hold} (sub : ∀ x ∈ h, x ∈ k) {a w f n : Nat} : Tells h a w f n → Tells k a w f n := fun ⟨s, p, m, i⟩ => ⟨s, p, sub _ m, i⟩
theorem Open.not {h : List Hold} {a w f n : Nat} (o : Open h a w f) (t : Tells h a w f n) : False := by
  obtain ⟨_, _, m, _⟩ := t; exact (o _ _ _ _ m).2 rfl
theorem Owed.lacks {h : List Hold} {a w n : Nat} (one : OneName h) : Owed h a w n → Lacks h a w := by
  -- Every edit whose word about this place can still come may tell of `n`, and of nothing else.
  rintro ⟨no, own, ends, why⟩
  let names := n :: h.flatMap fun | .out _ last => last | _ => []
  have ⟨later, mem⟩ : ∃ later : List Hold, ∀ x, x ∈ later ↔ ∃ f ∈ names, Open h a w f ∧ x = .word f w a [n] [] := by
    classical exact ⟨(names.filter fun f => decide (Open h a w f)).map fun f => .word f w a [n] [], fun x => by
      simp only [List.mem_map, List.mem_filter, decide_eq_true_eq, and_assoc, eq_comm (b := x)]⟩
  have come {f} (i : f ∈ names) (o : Open h a w f) : Tells (h ++ later) a w f n :=
    ⟨[n], [], List.mem_append_right _ ((mem _).mpr ⟨f, i, o, rfl⟩), by simp⟩
  have sub : ∀ x ∈ h, x ∈ h ++ later := fun _ => List.mem_append_left _
  refine ⟨later, n, ?_, ⟨own.elim (·.more sub) (come List.mem_cons_self), fun last m => ?_⟩, no, ?_⟩
  · have mix {f v v' b c s t p q} (m : .word f v b s p ∈ h) (m' : .word f v' c t q ∈ later) : v = v' ∧ b ≠ c := by
      obtain ⟨g, _, o, e⟩ := (mem _).mp m'; cases e; exact o _ _ _ _ m
    intro f v v' b c s t p q m m'
    rcases List.mem_append.mp m with m | m <;> rcases List.mem_append.mp m' with m' | m'
    · exact one _ _ _ _ _ _ _ _ _ m m'
    · have ⟨e, no⟩ := mix m m'; exact ⟨e, (absurd · no)⟩
    · have ⟨e, no⟩ := mix m' m; exact ⟨e.symm, fun e => absurd e.symm no⟩
    · obtain ⟨_, _, _, e⟩ := (mem _).mp m; obtain ⟨_, _, _, e'⟩ := (mem _).mp m'; cases e; cases e'; exact ⟨rfl, fun _ => ⟨rfl, rfl⟩⟩
  · have m : .out w last ∈ h := (List.mem_append.mp m).resolve_right fun m => by obtain ⟨_, _, _, e⟩ := (mem _).mp m; cases e
    obtain ⟨f, i, t⟩ := ends last m
    exact ⟨f, i, t.elim (·.more sub) (come (.tail _ (List.mem_flatMap.mpr ⟨_, m, i⟩)))⟩
  · refine why.imp id fun why => ?_
    rcases why with ⟨f, t⟩ | new
    · exact ⟨f, .inl t⟩
    · exact ⟨n, own.imp id fun o => ⟨new, come List.mem_cons_self o⟩⟩
/-- If nothing here tells of what could come, then an edit whose word about this place is not here could stand there itself. -/
theorem Lacks.owed {h : List Hold} {a w : Nat} : Lacks h a w → ∃ n, Owed h a w n := by
  rintro ⟨later, n, all, ⟨own, ends⟩, no, why⟩
  have said {f k} (t : Tells (h ++ later) a w f k) : Tells h a w f k ∨ Open h a w f := by
    obtain ⟨s, p, m, i⟩ := t
    refine Classical.or_iff_not_imp_left.mpr fun no v b s' p' m' => ?_
    have ⟨e, r⟩ := all f v w b a s' s p' p (List.mem_append_left _ m') m
    exact ⟨e, fun e' => no ⟨s', p', e ▸ e' ▸ m', (r e').1 ▸ i⟩⟩
  have ends (last) (m : .out w last ∈ h) : ∃ f ∈ last, Tells h a w f n ∨ Open h a w f :=
    have ⟨f, i, t⟩ := ends last (List.mem_append_left _ m); ⟨f, i, said t⟩
  rcases why with out | ⟨f, t | ⟨new, t⟩⟩
  · exact ⟨n, no, said own, ends, .inl out⟩
  · exact ⟨n, no, said own, ends, .inr (.inl ⟨f, t⟩)⟩
  · rcases said t with t | o
    · exact ⟨n, no, said own, ends, .inr (.inl ⟨f, t⟩)⟩
    · by_cases out : ∃ last, .out w last ∈ h
      · exact ⟨n, no, said own, ends, .inl out⟩
      · exact ⟨f, fun s => o.not s.1, .inr o, fun last m => absurd ⟨last, m⟩ out, .inr (.inr new)⟩
theorem Tells.iff {h : List Hold} {a w f n : Nat} :
    (h.any fun | .word g v b so _ => g == f && v == w && b == a && so.contains n | _ => false) = true ↔ Tells h a w f n := by
  simp only [List.any_eq_true, Tells]
  exact ⟨fun ⟨x, m, e⟩ => by cases x <;> simp at e; obtain ⟨⟨⟨rfl, rfl⟩, rfl⟩, e⟩ := e; exact ⟨_, _, m, e⟩, fun ⟨s, p, m, e⟩ => ⟨_, m, by simpa using e⟩⟩
theorem Open.iff {h : List Hold} {a w f : Nat} : (h.all fun | .word g v b _ _ => g != f || v == w && b != a | _ => true) = true ↔ Open h a w f := by
  simp only [List.all_eq_true]
  exact ⟨fun all v b s p m => by simpa using all _ m, fun all x m => by cases x <;> simp; grind [Open]⟩
theorem Newest.iff {h : List Hold} {w f : Nat} : (h.any (fun | .word g v _ _ _ => g == f && v == w | _ => false) &&
    h.all fun | .word g v _ _ past => v != w || !past.contains f || g == f | _ => true) = true ↔ Newest h w f := by
  simp only [Newest, Bool.and_eq_true, List.any_eq_true, List.all_eq_true]
  refine and_congr ⟨fun ⟨x, m, e⟩ => ?_, fun ⟨b, s, p, m⟩ => ⟨_, m, by simp⟩⟩ ⟨fun all g b s p m i => ?_, fun all x m => ?_⟩
  · cases x <;> simp at e; obtain ⟨rfl, rfl⟩ := e; exact ⟨_, _, _, m⟩
  · simpa [i] using all _ m
  · cases x <;> simp; grind
instance {h a w f n} : Decidable (Tells h a w f n) := decidable_of_iff _ Tells.iff
instance {h a w f} : Decidable (Open h a w f) := decidable_of_iff _ Open.iff
instance {h w f} : Decidable (Newest h w f) := decidable_of_iff _ Newest.iff
/-- The last edits that each ending of the right of `w` names. -/
def endings (h : List Hold) (w : Nat) : List (List Nat) := h.filterMap fun | .out v last => if v = w then some last else none | _ => none
theorem mem_endings {h : List Hold} {w : Nat} {l : List Nat} : l ∈ endings h w ↔ .out w l ∈ h := by
  simp only [endings, List.mem_filterMap]
  exact ⟨fun ⟨x, m, e⟩ => by cases x <;> simp at e; obtain ⟨rfl, rfl⟩ := e; exact m, fun m => ⟨_, m, by simp⟩⟩
def Hold.names : Hold → List Nat | .word f _ _ so _ => f :: so | .out _ last => last
/-- Looks at each edit that anything here names. -/
def lacking (h : List Hold) (a w : Nat) : Bool := (h.flatMap Hold.names).any fun n =>
  !decide (Tells h a w n n ∧ ∀ last ∈ endings h w, ∃ f ∈ last, Tells h a w f n) && decide ((Tells h a w n n ∨ Open h a w n) ∧
    (∀ last ∈ endings h w, ∃ f ∈ last, Tells h a w f n ∨ Open h a w f) ∧
    (endings h w ≠ [] ∨ (∃ f ∈ h.flatMap Hold.names, Tells h a w f n) ∨ Newest h w n))
theorem Tells.named {h : List Hold} {a w f n : Nat} (t : Tells h a w f n) : f ∈ h.flatMap Hold.names ∧ n ∈ h.flatMap Hold.names := by
  obtain ⟨_, _, m, i⟩ := t; exact ⟨List.mem_flatMap.mpr ⟨_, m, by simp [Hold.names]⟩, List.mem_flatMap.mpr ⟨_, m, by simp [Hold.names, i]⟩⟩
theorem lacking_iff {h : List Hold} {a w : Nat} : lacking h a w = true ↔ ∃ n, Owed h a w n := by
  have some_ : endings h w ≠ [] ↔ ∃ last, .out w last ∈ h :=
    ⟨fun ne => have ⟨l, m⟩ := List.exists_mem_of_ne_nil _ ne; ⟨l, mem_endings.mp m⟩, fun ⟨_, m⟩ => List.ne_nil_of_mem (mem_endings.mpr m)⟩
  have by_ (n) : n ∈ h.flatMap Hold.names → Owed h a w n → lacking h a w = true := fun i ⟨no, own, ends, why⟩ => by
    refine List.any_eq_true.mpr ⟨n, i, ?_⟩
    simp only [Bool.and_eq_true, Bool.not_eq_true', decide_eq_false_iff_not, decide_eq_true_eq, mem_endings, some_]
    exact ⟨no, own, ends, why.imp id (·.imp (fun ⟨f, t⟩ => ⟨f, t.named.1, t⟩) id)⟩
  constructor
  · intro l
    obtain ⟨n, _, l⟩ := List.any_eq_true.mp l
    simp only [Bool.and_eq_true, Bool.not_eq_true', decide_eq_false_iff_not, decide_eq_true_eq, mem_endings, some_] at l
    exact ⟨n, l.1, l.2.1, l.2.2.1, l.2.2.2.imp id (·.imp (fun ⟨f, _, t⟩ => ⟨f, t⟩) id)⟩
  · rintro ⟨n, owed⟩
    by_cases o : n ∈ h.flatMap Hold.names
    · exact by_ n o owed
    · -- Nothing here names it. Then each ending names an edit that says nothing here about this place, and the first of those could stand there too.
      obtain ⟨_, _, ends, ⟨last, m⟩ | ⟨f, t⟩ | ⟨⟨_, _, _, m⟩, _⟩⟩ := owed
      · have ends (last) (m) := have ⟨f, i, t⟩ := ends last m; (⟨f, i, t.resolve_left fun t => o t.named.2⟩ : ∃ f ∈ last, Open h a w f)
        obtain ⟨f, j, o⟩ := ends last m
        exact by_ f (List.mem_flatMap.mpr ⟨_, m, j⟩) ⟨fun s => o.not s.1, .inr o, fun l m => have ⟨g, j, o⟩ := ends l m; ⟨g, j, .inr o⟩, .inl ⟨_, m⟩⟩
      · exact absurd t.named.2 o
      · exact absurd (List.mem_flatMap.mpr ⟨_, m, by simp [Hold.names]⟩) o
theorem KNOW_19_met : KNOW_19 lacking := fun _ _ _ one => ⟨fun l => have ⟨_, o⟩ := lacking_iff.mp l; o.lacks one, fun l => lacking_iff.mpr l.owed⟩
/-- `h` with only those words that are `ok`. -/
def Hold.only (h : List Hold) (ok : (of place : Nat) → (so : List Nat) → Bool) : List Hold := h.filter fun | .word f _ b so _ => ok f b so | _ => true
/-- Alice writes "do not pay" in note 1. Mallory, 6, deletes the "not" with edit 2 and is put out, and Alice honours that edit. Then Mallory signs that she
    never touched note 1. Dana opens it without edit 2. The first version believes whatever was signed last. It says that nothing is lacking, and Dana reads
    "do not pay". The second knows who is out and believes them all the same. Mallory signs that she had changed every note, and each of them says for ever
    that something is lacking. The third looks only at the edits in the note. Bob, 2, deleted the "not" and went on in another note, and only there he says
    so. The last does not mind that Bob's newest edit came without what it says about note 1. -/
theorem KNOW_19_broken : ¬ KNOW_19 (fun h => lacking (h.filter fun | .out .. => false | _ => true)) ∧
    ¬ KNOW_19 (fun h a w => lacking h a w || lacking (h.filter fun | .out .. => false | _ => true) a w) ∧
    ¬ KNOW_19 (fun h a => lacking (Hold.only h fun f b so => b == a && so.contains f) a) ∧ ¬ KNOW_19 (fun h a => lacking (Hold.only h fun _ b _ => b == a) a) := by
  have (l) (all : KNOW_19 l) (h w) (one : OneName h) := (all h 1 w one).trans (KNOW_19_met h 1 w one).symm
  refine ⟨fun all => ?_, fun all => ?_, fun all => ?_, fun all => ?_⟩
  · exact absurd (this _ all [.word 1 1 1 [1] [1], .out 6 [2], .word 3 6 1 [] [3]] 6 (by simp [OneName]; grind)) (by decide)
  · exact absurd (this _ all [.word 1 1 1 [1] [1], .out 6 [], .word 3 6 1 [9] [9, 3]] 6 (by simp [OneName]; grind)) (by decide)
  · exact absurd (this _ all [.word 1 1 1 [1] [1], .word 3 2 1 [2] [2, 3]] 2 (by simp [OneName]; grind)) (by decide)
  · exact absurd (this _ all [.word 1 1 1 [1] [1], .word 3 2 2 [3] [2, 3]] 2 (by simp [OneName]; grind)) (by decide)

/-- What `w` says is true. Each edit of theirs tells of itself, of no later one, and of all that was told by those of which it tells. It says rightly
    which of them changed a place. None of them is somebody else's, and nor is any that an ending of their right names. -/
def Truthful (h : List Hold) (w : Nat) : Prop := ∃ (time : Nat → Nat) (changed : (edit place : Nat) → Prop),
  (∀ last, .out w last ∈ h → ∀ f ∈ last, ∀ v b so past, .word f v b so past ∈ h → v = w) ∧
  ∀ f a so past, .word f w a so past ∈ h → f ∈ past ∧ (∀ n, n ∈ so ↔ n ∈ past ∧ changed n a) ∧
    ∀ n ∈ past, (n = f ∨ time n < time f) ∧ ∀ v b s p, .word n v b s p ∈ h → v = w ∧ ∀ m ∈ p, m ∈ past
/-- `w` works on one device, so that of two edits by them one tells of the other. They are put out once at most, by an ending that names one last edit or
    none. And everything is here once. -/
def Plain (h : List Hold) (w : Nat) : Prop := h.Nodup ∧ (∀ last other, .out w last ∈ h → .out w other ∈ h → last = other ∧ last.length ≤ 1) ∧
  ∀ f g a b s t p q, .word f w a s p ∈ h → .word g w b t q ∈ h → f ∈ q ∨ g ∈ p
def Hold.who : Hold → Nat | .word _ w _ _ _ => w | .out w _ => w
/-- `comes` is what comes along when somebody opens one place, such as a note, through a device that holds `h`. Whoever opens some places one after the other
    gets in each of them exactly the edits that count there, whoever cheated. If something is lacking there, they can tell that just as well as whoever gave
    it to them (`KNOW_19`). And they are not told so of somebody who tells the truth if it is not so.
    What comes of one person's stays within a fixed multiple of one more than their edits in that place, whatever anybody else does. `there` lists those,
    also the ones that are only told of. How often they wrote elsewhere makes no difference. How large the multiple may be is for measuring. Somebody whose
    device was put back to an earlier state has two newest edits, and then what both say comes. How much a cheat can add of their own is for COST-5.
    Left out: what an edit needs from elsewhere, because it is one act with something else or by a declared link. Opening a whole part is `MERGE_12`. -/
def APP_5 (comes : List Hold → (place : Nat) → List Hold) : Prop := ∃ c, ∀ h a, OneName h →
  (∀ opened : List Nat, a ∈ opened → let got := opened.flatMap (comes h)
    (∀ x ∈ got, x ∈ h) ∧ ∀ w, (∀ n, Shows got a w n ↔ Shows h a w n) ∧
      (Lacks h a w → Lacks got a w) ∧ (Truthful h w → Lacks got a w → Lacks h a w)) ∧
  ∀ w, Plain h w → ∀ there : List Nat, (∀ f so past, .word f w a so past ∈ h → ∀ n ∈ so, n ∈ there) →
    ((comes h a).filter (·.who == w)).length ≤ c * (there.length + 1)
def Hold.of (f : Nat) : Hold → Bool | .word g .. => g == f | _ => false
def Hold.at_ (a : Nat) : Hold → Bool | .word _ _ b _ _ => b == a | _ => false
/-- What edit `f` says of place `a`. If that is not here, anything that it says. -/
def pick (h : List Hold) (a f : Nat) : Option Hold := (h.find? fun x => x.of f && x.at_ a).or (h.find? (·.of f))
/-- The first word here by `w` that tells of edit `n` in place `a`. -/
def teller (h : List Hold) (a w n : Nat) : Option Hold := h.find? fun | .word _ v b so _ => v == w && b == a && so.contains n | _ => false
/-- All endings. Each edit in this place. What the edits that an ending names say of it. What everybody's newest edit says of it, or if that is not here,
    anything by which that edit is known. And for each edit there that is not here, one word that tells of it. -/
def comes (h : List Hold) (a : Nat) : List Hold := h.filter fun x => match x with
  | .out .. => true
  | .word f w b so _ => b == a && (so.contains f || (endings h w).any (·.contains f)) || decide (Newest h w f) && pick h a f == some x ||
    so.any fun n => decide (Open h a w n) && teller h a w n == some x
theorem found {h : List Hold} {ok : Hold → Bool} {x : Hold} (m : x ∈ h) (y : ok x = true) : ∃ x ∈ h, ok x = true ∧ h.find? ok = some x := by
  cases e : h.find? ok with
  | none => exact absurd y (List.find?_eq_none.mp e _ m)
  | some x => exact ⟨x, List.mem_of_find?_eq_some e, List.find?_some e, rfl⟩
theorem pick_at {h : List Hold} (one : OneName h) {a f v so past} (m : .word f v a so past ∈ h) : pick h a f = some (.word f v a so past) := by
  obtain ⟨x, i, k, e⟩ := found (ok := fun x => x.of f && x.at_ a) m (by simp [Hold.of, Hold.at_])
  cases x <;> simp [Hold.of, Hold.at_] at k; obtain ⟨rfl, rfl⟩ := k
  have ⟨w, s⟩ := one _ _ _ _ _ _ _ _ _ i m
  rw [pick, e, w, (s rfl).1, (s rfl).2]; rfl
theorem pick_some {h : List Hold} (one : OneName h) {a f v b so past} (m : .word f v b so past ∈ h) :
    ∃ b so past, pick h a f = some (.word f v b so past) ∧ .word f v b so past ∈ h := by
  by_cases here : ∃ w s p, .word f w a s p ∈ h
  · obtain ⟨w, s, p, i⟩ := here; obtain ⟨rfl, _⟩ := one _ _ _ _ _ _ _ _ _ i m; exact ⟨_, _, _, pick_at one i, i⟩
  · obtain ⟨x, i, k, e⟩ := found (ok := (·.of f)) m (by simp [Hold.of])
    have none : h.find? (fun x => x.of f && x.at_ a) = none := List.find?_eq_none.mpr fun x mx => by
      cases x <;> simp [Hold.of, Hold.at_]; rintro rfl rfl; exact here ⟨_, _, _, mx⟩
    cases x <;> simp [Hold.of] at k; subst k; obtain ⟨rfl, _⟩ := one _ _ _ _ _ _ _ _ _ i m
    exact ⟨_, _, _, by rw [pick, none, e]; rfl, i⟩
/-- Everybody has a newest edit. -/
theorem above {h : List Hold} {w f b so past} (p : Truthful h w) (m : .word f w b so past ∈ h) :
    ∃ g, Newest h w g ∧ ∀ c s q, .word g w c s q ∈ h → ∀ n ∈ past, n ∈ q := by
  obtain ⟨time, _, -, all⟩ := p
  have ⟨top, high⟩ : ∃ top, ∀ x ∈ h, ∀ f v b s p, x = .word f v b s p → time f ≤ top := by
    clear m all; induction h with
    | nil => exact ⟨0, by simp⟩
    | cons x h ih => obtain ⟨t, u⟩ := ih; exact ⟨t + match x with | .word f .. => time f | _ => 0, by grind⟩
  have go : ∀ k f b so past, .word f w b so past ∈ h → top ≤ time f + k → ∃ g, Newest h w g ∧ ∀ c s q, .word g w c s q ∈ h → ∀ n ∈ past, n ∈ q := by
    intro k; induction k with
    | zero => ?_
    | succ k ih => ?_
    all_goals
      intro f b so past m far
      by_cases new : Newest h w f
      · exact ⟨f, new, fun c s q m' n i => ((all _ _ _ _ m').2.2 f (all _ _ _ _ m').1).2 _ _ _ _ m |>.2 n i⟩
      obtain ⟨g, c, s, q, m', i, ne⟩ : ∃ g c s q, .word g w c s q ∈ h ∧ f ∈ q ∧ g ≠ f := Classical.byContradiction fun no =>
        new ⟨⟨_, _, _, m⟩, fun g c s q m' i => Classical.byContradiction fun ne => no ⟨g, c, s, q, m', i, ne⟩⟩
      have ⟨le, up⟩ := (all _ _ _ _ m').2.2 f i
      have := high _ m' _ _ _ _ _ rfl
      have := le.resolve_left (Ne.symm ne)
    · omega
    · obtain ⟨g', new, u⟩ := ih g c s q m' (by omega)
      exact ⟨g', new, fun c s q m' n i => u c s q m' n ((up _ _ _ _ m).2 n i)⟩
  exact go top f b so past m (by omega)
/-- If each thing in `l` belongs to something in `r`, and no two to the same, then there are no more of them. -/
theorem few {A B : Type} [DecidableEq A] (r : List B) (R : B → A → Prop) : ∀ l : List A, l.Nodup → (∀ x ∈ l, ∃ n ∈ r, R n x) →
    (∀ x ∈ l, ∀ y ∈ l, ∀ n, R n x → R n y → x = y) → l.length ≤ r.length := by
  induction r with
  | nil => intro l _ all _; cases l with | nil => simp | cons x l => obtain ⟨n, m, _⟩ := all x List.mem_cons_self; cases m
  | cons n r ih =>
    intro l once all one
    by_cases some_ : ∃ x ∈ l, R n x
    · obtain ⟨x, m, t⟩ := some_
      have := ih (l.erase x) (once.erase x) (fun y my => by
        have ⟨ne, my⟩ := (once.mem_erase_iff).mp my
        obtain ⟨k, i, u⟩ := all y my
        rcases List.mem_cons.mp i with rfl | i
        · exact absurd (one y my x m _ u t) ne
        · exact ⟨k, i, u⟩) fun y my z mz => one y (List.mem_of_mem_erase my) z (List.mem_of_mem_erase mz)
      rw [List.length_erase_of_mem m] at this; simp only [List.length_cons]; omega
    · have := ih l once (fun y my => by
        obtain ⟨k, i, u⟩ := all y my
        rcases List.mem_cons.mp i with rfl | i
        · exact absurd ⟨y, my, u⟩ some_
        · exact ⟨k, i, u⟩) one
      simp only [List.length_cons]; omega
theorem APP_5_met : APP_5 comes := by
  refine ⟨3, fun h a one => ⟨fun opened here => ?_, fun w ⟨once, outs, line⟩ there told => ?_⟩⟩
  · intro got
    have sub : ∀ x ∈ got, x ∈ h := fun x m => by obtain ⟨_, _, m⟩ := List.mem_flatMap.mp m; exact (List.mem_filter.mp m).1
    have in_ {x} (m : x ∈ comes h a) : x ∈ got := List.mem_flatMap.mpr ⟨a, here, m⟩
    have out {w last} : .out w last ∈ got ↔ .out w last ∈ h := ⟨sub _, fun m => in_ (List.mem_filter.mpr ⟨m, rfl⟩)⟩
    refine ⟨sub, fun w => ?_⟩
    have own {n} : Tells h a w n n → Tells got a w n n := fun ⟨s, p, m, i⟩ => ⟨s, p, in_ (List.mem_filter.mpr ⟨m, by simp [i]⟩), i⟩
    have named {last f so past} (o : .out w last ∈ h) (i : f ∈ last) (m : .word f w a so past ∈ h) : .word f w a so past ∈ got :=
      in_ (List.mem_filter.mpr ⟨m, by simp only [Bool.or_eq_true, Bool.and_eq_true]; exact .inl (.inl ⟨by simp, .inr <|
        List.any_eq_true.mpr ⟨last, mem_endings.mpr o, by simpa using i⟩⟩)⟩)
    have shows (n) : Shows got a w n ↔ Shows h a w n :=
      ⟨fun ⟨t, all⟩ => ⟨t.more sub, fun last o => have ⟨f, i, t⟩ := all last (out.mpr o); ⟨f, i, t.more sub⟩⟩,
       fun ⟨t, all⟩ => ⟨own t, fun last o => have ⟨f, i, s, p, m, j⟩ := all last (out.mp o); ⟨f, i, s, p, named (out.mp o) i m, j⟩⟩⟩
    have less {f} (o : Open h a w f) : Open got a w f := fun v b s p m => o v b s p (sub _ m)
    have known {f b so past} (new : Newest h w f) (m : .word f w b so past ∈ h) :
        ∃ b so past, pick h a f = some (.word f w b so past) ∧ .word f w b so past ∈ got := by
      obtain ⟨b, s, p, e, m'⟩ := pick_some one (a := a) m
      exact ⟨b, s, p, e, in_ (List.mem_filter.mpr ⟨m', by simp [new, e]⟩)⟩
    refine ⟨shows, fun l => ?_, fun p l => ?_⟩
    · obtain ⟨n, no, self, ends, why⟩ := l.owed
      refine Owed.lacks (n := n) (fun f v w a b s t p q m m' => one f v w a b s t p q (sub _ m) (sub _ m'))
        ⟨fun s => no ((shows n).mp s), self.imp own less, fun last o => ?_, ?_⟩
      · obtain ⟨f, i, t⟩ := ends last (out.mp o)
        exact ⟨f, i, t.imp (fun ⟨s, p, m, j⟩ => ⟨s, p, named (out.mp o) i m, j⟩) less⟩
      · rcases why with ⟨last, o⟩ | t | new
        · exact .inl ⟨last, out.mpr o⟩
        · obtain ⟨f, s, p, m, i⟩ := t
          rcases self with t | o
          · exact .inr (.inl ⟨n, own t⟩)
          · obtain ⟨x, mx, k, e⟩ := found (ok := fun | .word _ v b so _ => v == w && b == a && so.contains n | _ => false) m (by simp [i])
            cases x <;> simp at k; obtain ⟨⟨rfl, rfl⟩, j⟩ := k; change teller .. = _ at e
            refine .inr (.inl ⟨_, _, _, in_ (List.mem_filter.mpr ⟨mx, ?_⟩), j⟩)
            simp only [Bool.or_eq_true]; exact .inr (List.any_eq_true.mpr ⟨n, j, by simp [o, e]⟩)
        · obtain ⟨⟨_, _, _, m⟩, all⟩ := id new
          obtain ⟨b, s, p, _, m⟩ := known new m
          exact .inr (.inr ⟨⟨_, _, _, m⟩, fun g b s p m => all g b s p (sub _ m)⟩)
    · obtain ⟨_, changed, lasts, all⟩ := id p
      obtain ⟨n, no, self, ends, why⟩ := l.owed
      -- What an edit of theirs tells of here, but does not say itself, is not here at all.
      have real {f} (t : Tells h a w f n) (o : Open got a w n) : Open h a w n := by
        obtain ⟨s, q, m, i⟩ := t
        intro v b s' q' m'
        have ⟨_, so, up⟩ := all _ _ _ _ m
        obtain ⟨rfl, _⟩ := (up n ((so n).mp i).1).2 _ _ _ _ m'
        refine ⟨rfl, fun e => ?_⟩; subst e
        have ⟨self, so', _⟩ := all _ _ _ _ m'
        exact o.not (own ⟨_, _, m', (so' n).mpr ⟨self, ((so n).mp i).2⟩⟩)
      have ends (last) (o : .out w last ∈ h) : ∃ f ∈ last, Tells h a w f n ∨ Open h a w f := by
        obtain ⟨f, i, t⟩ := ends last (out.mpr o)
        refine ⟨f, i, t.imp (·.more sub) fun open_ v b s q m => ?_⟩
        obtain rfl := lasts last o f i v b s q m
        exact ⟨rfl, fun e => by subst e; exact (open_ _ _ _ _ (named o i m)).2 rfl⟩
      have no : ¬ Shows h a w n := fun s => no ((shows n).mpr s)
      by_cases any : ∃ last, .out w last ∈ h
      · obtain ⟨last, o⟩ := id any
        by_cases t : ∃ f, Tells h a w f n
        · obtain ⟨f, t⟩ := t
          exact Owed.lacks (n := n) one ⟨no, self.imp (·.more sub) (real t), ends, .inl any⟩
        · have ends (last) (o) := have ⟨f, i, u⟩ := ends last o; (⟨f, i, u.resolve_left fun u => t ⟨f, u⟩⟩ : ∃ f ∈ last, Open h a w f)
          obtain ⟨f, _, open_⟩ := ends last o
          exact Owed.lacks (n := f) one ⟨fun s => open_.not s.1, .inr open_, fun l o => have ⟨g, i, u⟩ := ends l o; ⟨g, i, .inr u⟩, .inl any⟩
      · have none {last} (o : .out w last ∈ h) : False := any ⟨last, o⟩
        have self := self.resolve_left fun t => no ⟨t.more sub, fun _ o => (none o).elim⟩
        rcases why.resolve_left fun ⟨_, o⟩ => none (out.mp o) with ⟨f, t⟩ | new
        · exact Owed.lacks (n := n) one ⟨no, .inr (real (t.more sub) self), ends, .inr (.inl ⟨f, t.more sub⟩)⟩
        · obtain ⟨⟨b, s, q, m⟩, only⟩ := id new
          obtain ⟨g, newest_, up⟩ := above p (sub _ m)
          obtain ⟨_, _, _, m'⟩ := newest_.1
          obtain ⟨c, s', q', e, m'⟩ := known newest_ m'
          obtain rfl := only _ _ _ _ m' (up _ _ _ (sub _ m') n (all _ _ _ _ (sub _ m)).1)
          refine Owed.lacks (n := g) one ⟨no, .inr fun v b' s q m'' => ?_, ends, .inr (.inr newest_)⟩
          obtain ⟨rfl, _⟩ := one _ _ _ _ _ _ _ _ _ m'' (sub _ m')
          refine ⟨rfl, fun e' => ?_⟩; subst e'
          rw [pick_at one m''] at e; cases e
          exact (self _ _ _ _ m').2 rfl
  · -- Each thing of theirs that comes is their ending, or a last edit that it names, or their newest edit, or belongs to an edit there, as itself or as told.
    let R : Nat × Nat → Hold → Prop := fun
      | (0, _), .out .. => True
      | (1, _), .word f _ b _ _ => b = a ∧ ∃ last, .out w last ∈ h ∧ f ∈ last
      | (2, _), x@(.word f _ _ _ _) => Newest h w f ∧ pick h a f = some x
      | (3, k), .word f _ b _ _ => b = a ∧ f = k
      | (4, k), x@(.word ..) => teller h a w k = some x
      | _, _ => False
    have := few ([(0, 0), (1, 0), (2, 0)] ++ (there.map (3, ·) ++ there.map (4, ·))) R ((comes h a).filter (·.who == w)) ((once.filter _).filter _)
      (fun x i => ?_) (fun x ix y iy n rx ry => ?_)
    · simp only [List.length_append, List.length_map, List.length_cons, List.length_nil] at this; omega
    · have ⟨i, e⟩ := List.mem_filter.mp i
      have ⟨m, keep⟩ := List.mem_filter.mp i
      cases x with
      | out => exact ⟨(0, 0), by simp, trivial⟩
      | word f v b so past =>
        obtain rfl : v = w := by simpa [Hold.who] using e
        simp only [Bool.or_eq_true, Bool.and_eq_true, beq_iff_eq, List.any_eq_true, decide_eq_true_eq, List.contains_iff_mem, mem_endings] at keep
        rcases keep with (⟨rfl, j | j⟩ | j) | ⟨n, j, _, t⟩
        · exact ⟨(3, f), by simpa using told _ _ _ m f j, rfl, rfl⟩
        · exact ⟨(1, 0), by simp, rfl, j⟩
        · exact ⟨(2, 0), by simp, j⟩
        · have k := List.find?_some t; simp at k; obtain ⟨rfl, _⟩ := k
          exact ⟨(4, n), by simpa using told _ _ _ m n j, t⟩
    · have ⟨ix, ex⟩ := List.mem_filter.mp ix; have ⟨iy, ey⟩ := List.mem_filter.mp iy
      have mx := (List.mem_filter.mp ix).1; have my := (List.mem_filter.mp iy).1
      obtain ⟨t, n⟩ := n
      have same {f v w p q s t} (m : .word f v a s p ∈ h) (m' : .word f w a t q ∈ h) : Hold.word f v a s p = .word f w a t q := by
        have ⟨e, e'⟩ := one _ _ _ _ _ _ _ _ _ m m'; rw [e, (e' rfl).1, (e' rfl).2]
      rcases t with _ | _ | _ | _ | _ | _ <;> cases x <;> cases y <;> simp only [R] at rx ry <;>
        simp only [Hold.who, beq_iff_eq] at ex ey <;> subst ex <;> subst ey
      · rw [(outs _ _ mx my).1]
      · obtain ⟨rfl, l, o, i⟩ := rx; obtain ⟨rfl, k, o', j⟩ := ry
        have ⟨e, short⟩ := outs _ _ o o'; subst e
        match l, short with | [z], _ => simp at i j; subst i; subst j; exact same mx my
      · obtain ⟨new, e⟩ := rx; obtain ⟨new', e'⟩ := ry
        have := (line _ _ _ _ _ _ _ _ mx my).elim (fun i => (new.2 _ _ _ _ my i).symm) fun i => new'.2 _ _ _ _ mx i
        subst this; rw [e] at e'; exact Option.some.inj e'
      · obtain ⟨rfl, rfl⟩ := rx; obtain ⟨rfl, rfl⟩ := ry; exact same mx my
      · rw [rx] at ry; exact Option.some.inj ry
/-- `n` edits by Alice in other notes, and what each of them says of note 1. -/
def busy (n : Nat) : List Hold := (List.range n).map fun i => .word i 1 1 [] (List.range (i + 1))
/-- One brings what every edit says of the note. Alice wrote in other notes every day for years, and all of that comes along with a note of five letters.
    The next brings only the edits in the note. What Bob's last edit says is left out, and Dana does not learn that he deleted something here which has not
    come. The last gives what it has about the note, and does not say that Bob went on elsewhere and that it lacks what he said there about this note. -/
theorem APP_5_broken : ¬ APP_5 (fun h a => Hold.only h fun _ b _ => b == a) ∧ ¬ APP_5 (fun h a => Hold.only h fun f b so => b == a && so.contains f) ∧
    ¬ APP_5 fun h a => Hold.only (comes h a) fun _ b _ => b == a := by
  have told {comes} (all : APP_5 comes) (h got) (e : comes h 1 = got) (one : OneName h) (one' : OneName got) (l : lacking h 1 2 = true) : lacking got 1 2 = true := by
    have ⟨_, all⟩ := all
    have := (((all h 1 one).1 [1] (by decide)).2 2).2.1 ((KNOW_19_met _ _ _ one).mp l)
    simp only [List.flatMap_cons, List.flatMap_nil, List.append_nil, e] at this; exact (KNOW_19_met _ _ _ one').mpr this
  refine ⟨fun ⟨c, all⟩ => ?_, fun all => ?_, fun all => ?_⟩
  · have mem {f v b s p} : .word f v b s p ∈ busy (c + 1) → f < c + 1 ∧ v = 1 ∧ b = 1 ∧ s = [] ∧ p = List.range (f + 1) := by
      simp only [busy, List.mem_map, List.mem_range, Hold.word.injEq]; grind
    have := (all (busy (c + 1)) 1 (fun f v w a b s t p q m m' => by simp [mem m, mem m'])).2 1 ⟨?_, by simp [busy], fun f g a b s t p q m m' => ?_⟩
      [] (fun f so past m => by simp [mem m])
    · have all_ (ok : Hold → Bool) (y : ∀ i, ok (.word i 1 1 [] (List.range (i + 1))) = true) : (busy (c + 1)).filter ok = busy (c + 1) :=
        List.filter_eq_self.mpr fun x m => by obtain ⟨i, _, rfl⟩ := List.mem_map.mp m; exact y i
      simp only [Hold.only] at this; rw [all_ _ fun _ => rfl, all_ _ fun _ => rfl] at this; simp [busy] at this; omega
    · rw [busy, List.nodup_iff_pairwise_ne, List.pairwise_map]
      exact (List.nodup_iff_pairwise_ne.mp List.nodup_range).imp fun ne e => ne (Hold.word.inj e).1
    · simp only [mem m, mem m', List.mem_range]; omega
  · exact absurd (told all [.word 3 2 1 [2] [2, 3]] [] (by decide) (by simp [OneName]; grind) (by simp [OneName]) (by decide)) (by decide)
  · exact absurd (told all [.word 1 2 1 [1] [1], .word 3 2 2 [3] [1, 3]] [.word 1 2 1 [1] [1]] (by decide) (by simp [OneName]; grind)
      (by simp [OneName]; grind) (by decide)) (by decide)

/-- What a device can hold about some items. `titled` is signed: somebody gave `item` a title, which `lock` stands for. `inList` says whether they did that
    in the list or in the item. An item without a title has an empty one. `opened` is a title that can be read, brought by anybody, and `words` is what
    the item has inside. -/
inductive Piece where | titled (item lock : Nat) (inList : Bool) | opened (item title : Nat) | words (item text : Nat)
inductive Label where | title (t : Nat) | missing
  deriving DecidableEq
/-- `brings` is what comes along when somebody asks for the list and opens no item. `list` is what the list shows, row by row, and `above` what stands
    above an item that is opened. `fits` says whether a lock stands for a title, which every reader can check. -/
structure Titles where
  brings : List Piece → List Piece
  list : (fits : (lock title : Nat) → Bool) → List Piece → List (Nat × Label)
  above : (fits : (lock title : Nat) → Bool) → List Piece → (item : Nat) → Label
/-- `lock` is the title given last to `item`. `held` is in the order that counts, latest first. Which of two given at once comes first is for REG-1. -/
def LastTitle (held : List Piece) (item lock : Nat) : Prop :=
  ∃ newer b older, held = newer ++ .titled item lock b :: older ∧ ∀ k c, .titled item k c ∉ newer
theorem LastTitle.here {held : List Piece} {i l : Nat} : LastTitle held i l → ∃ b, .titled i l b ∈ held := fun ⟨_, b, _, e, _⟩ => ⟨b, by simp [e]⟩
/-- The list comes along without anything that is inside the items, and shows the same rows in the same order as if all had come. It has one row for each
    item, and a row shows what stands above that item when it is opened. That is the title given last, wherever it was given. If that has not come, or what
    came is not what was signed, both say that it is missing, and neither makes one up.
    Assumed: nobody finds two titles for one lock. For `KNOW_19` a title and the words inside are two places, so a device can tell whether a later title is
    lacking. Left out: in which order the rows stand, and who may read the items. -/
def APP_14 (t : Titles) : Prop := ∀ fits held, (∀ l a b, fits l a = true → fits l b = true → a = b) →
  (∀ p ∈ t.brings held, p ∈ held ∧ ∀ i x, p ≠ .words i x) ∧ t.list fits (t.brings held) = t.list fits held ∧ ((t.list fits held).map (·.1)).Nodup ∧
  (∀ i s, (i, s) ∈ t.list fits held ↔ (∃ l b, .titled i l b ∈ held) ∧ s = t.above fits held i) ∧
  ∀ i x, t.above fits held i = .title x ↔ ∃ l, LastTitle held i l ∧ .opened i x ∈ held ∧ fits l x = true
/-- The last lock for its title, and then a title that fits it. -/
def heading (fits : (lock title : Nat) → Bool) (held : List Piece) (i : Nat) : Label :=
  match held.findSome? fun | .titled j l _ => if j = i then some l else none | _ => none with
  | none => .missing
  | some l => match held.findSome? fun | .opened j x => if j = i ∧ fits l x = true then some x else none | _ => none with
    | some x => .title x
    | none => .missing
def namesOf (held : List Piece) : List Nat := (held.filterMap fun | .titled i _ _ => some i | _ => none).foldr List.insert []
def titles : Titles := ⟨fun held => held.filter fun | .words .. => false | _ => true,
  fun fits held => (namesOf held).map fun i => (i, heading fits held i), heading⟩
theorem mem_namesOf {held : List Piece} {i : Nat} : i ∈ namesOf held ↔ ∃ l b, .titled i l b ∈ held := by
  have : ∀ l : List Nat, i ∈ l.foldr List.insert [] ↔ i ∈ l := by intro l; induction l <;> simp_all
  simp only [namesOf, this, List.mem_filterMap]
  exact ⟨fun ⟨p, m, e⟩ => by cases p <;> simp at e; subst e; exact ⟨_, _, m⟩, fun ⟨_, _, m⟩ => ⟨_, m, rfl⟩⟩
theorem APP_14_met : APP_14 titles := by
  refine fun fits held bind => ⟨fun p m => ?_, ?_, ?_, fun i s => ?_, fun i x => ?_⟩
  · have ⟨m, w⟩ := List.mem_filter.mp m; exact ⟨m, fun i x e => by subst e; cases w⟩
  · have found {B : Type} (f : Piece → Option B) (no : ∀ i x, f (.words i x) = none) :
        (titles.brings held).findSome? f = held.findSome? f := by
      simp only [titles]; induction held with | nil => rfl | cons p l ih => cases p <;> simp_all [List.findSome?_cons]
    have names : namesOf (titles.brings held) = namesOf held := by
      simp only [namesOf, titles, List.filterMap_filter]; congr 2; funext p; cases p <;> rfl
    show (namesOf _).map _ = (namesOf _).map _
    rw [names]; refine List.map_congr_left fun i _ => ?_
    simp only [heading]; rw [found _ (by simp)]; split
    · rfl
    · rw [found _ (by simp)]
  · have : ∀ l : List Nat, (l.foldr List.insert []).Nodup := by intro l; induction l <;> grind [List.insert]
    simpa [titles, Function.comp_def, namesOf] using this _
  · simp only [titles, List.mem_map, Prod.mk.injEq, mem_namesOf]
    exact ⟨fun ⟨_, m, a, b⟩ => by subst a; exact ⟨m, b.symm⟩, fun ⟨m, b⟩ => ⟨i, m, rfl, b.symm⟩⟩
  · have lock (l) : (held.findSome? fun | .titled j l _ => if j = i then some l else none | _ => none) = some l ↔ LastTitle held i l := by
      rw [List.findSome?_eq_some_iff]
      constructor
      · rintro ⟨newer, p, older, e, f, no⟩
        cases p <;> simp at f; obtain ⟨rfl, rfl⟩ := f; exact ⟨newer, _, older, e, fun k c m => by simpa using no _ m⟩
      · rintro ⟨newer, b, older, e, no⟩
        exact ⟨newer, _, older, e, by simp, fun p m => by cases p <;> simp; rintro rfl; exact no _ _ m⟩
    simp only [titles, heading]; split
    · refine ⟨(nomatch ·), fun ⟨l, last, _⟩ => ?_⟩
      rw [(lock l).mpr last] at *; simp_all
    · have last := (lock _).mp ‹_›
      have only {k} (o : LastTitle held i k) := Option.some.inj (((lock _).mpr last).symm.trans ((lock k).mpr o))
      split
      · obtain ⟨p, m, f⟩ := List.exists_of_findSome?_eq_some ‹_›
        cases p <;> simp at f; obtain ⟨⟨rfl, ok⟩, rfl⟩ := f
        exact ⟨fun h => by cases h; exact ⟨_, last, m, ok⟩, fun ⟨k, o, _, ok'⟩ => by cases only o; rw [bind _ _ _ ok ok']⟩
      · refine ⟨(nomatch ·), fun ⟨k, o, m, ok⟩ => ?_⟩
        cases only o; have := List.findSome?_eq_none_iff.mp ‹_› _ m; simp [ok] at this
/-- In one the list is a note of its own, with the titles typed in. Mallory changes a line there, and Alice's note "Doctor" is called "Old, delete" in the
    list and still "Doctor" inside. Bob sees only the list and deletes it. The second puts "Untitled" above a note
    whose words have come and whose title has not. The third shows whatever title somebody brings, without looking at what was signed. The last fetches all
    the notes to find out what they are called. -/
theorem APP_14_broken :
    ¬ APP_14 { titles with list := fun fits held => titles.list fits (held.filter fun | .titled _ _ b => b | _ => true),
                           above := fun fits held => titles.above fits (held.filter fun | .titled _ _ b => !b | _ => true) } ∧
    ¬ APP_14 { titles with above := fun fits held i => if (namesOf held).contains i then titles.above fits held i else .title 0 } ∧
    ¬ APP_14 ⟨titles.brings, fun _ => titles.list fun _ _ => true, fun _ => titles.above fun _ _ => true⟩ ∧ ¬ APP_14 { titles with brings := id } := by
  have same : ∀ l a b : Nat, (l == a) = true → (l == b) = true → a = b := by simp +contextual
  refine ⟨fun all => ?_, fun all => ?_, fun all => ?_, fun all => ?_⟩
  · have := ((all (· == ·) [.titled 1 20 true, .titled 1 10 false, .opened 1 10, .opened 1 20] same).2.2.2.1 1 (.title 20)).mp (by decide)
    exact absurd this.2 (by decide)
  · obtain ⟨_, last, _⟩ := ((all (· == ·) [.words 1 5] same).2.2.2.2 1 0).mp (by decide)
    have := last.here; simp at this
  · obtain ⟨_, last, _, ok⟩ := ((all (· == ·) [.titled 1 10 false, .opened 1 20] same).2.2.2.2 1 20).mp (by decide)
    have := last.here; simp at this ok; omega
  · exact ((all (· == ·) [.words 1 5] same).1 (.words 1 5) (by simp)).2 1 5 rfl
end Ecrdt.Use
