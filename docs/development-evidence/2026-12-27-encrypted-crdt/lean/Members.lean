/-! Joining, leaving, recovering, and what a newcomer receives. People, devices, items and texts are numbers.
    Each requirement is followed by one version that keeps it and one that does not. -/
namespace Ecrdt.Members

/-! ## Managing -/

/-- Fixed when the document starts: who manages it, who comes next, and after how many days without word from any manager. -/
structure Plan where
  managers : List Nat
  next : Option Nat
  wait : Nat
/-- Who manages, given the last day on which any manager was heard from, and today, by a clock the application trusts. -/
abbrev Managing := Plan → (heard today : Nat) → Nat → Prop
/-- If the managers stay silent, a day comes from which the person named manages. As long as one was heard from within
    the wait, exactly the managers manage. Nobody else ever does, unless named. -/
def RIGHTS_15 (m : Managing) : Prop := ∀ p heard, (∀ s, p.next = some s → ∃ day, ∀ today, day ≤ today → m p heard today s) ∧
  ∀ today w, (today ≤ heard + p.wait → (m p heard today w ↔ w ∈ p.managers)) ∧ (m p heard today w → w ∈ p.managers ∨ p.next = some w)
theorem RIGHTS_15_met : RIGHTS_15 fun p heard today w => w ∈ p.managers ∨ p.next = some w ∧ heard + p.wait < today := fun p heard =>
  ⟨fun _ e => ⟨heard + p.wait + 1, fun _ le => .inr ⟨e, le⟩⟩,
   fun _ _ => ⟨fun le => ⟨fun h => h.elim id fun h => absurd le (Nat.not_le.mpr h.2), .inl⟩, fun h => h.imp id And.left⟩⟩
/-- Only the managers ever manage. -/
theorem RIGHTS_15_broken : ¬ RIGHTS_15 fun p _ _ w => w ∈ p.managers := fun all => by
  obtain ⟨day, h⟩ := (all ⟨[1], some 2, 30⟩ 0).1 2 rfl
  have := h day (Nat.le_refl _); simp at this

/-- What has been decided so far about each person or device. -/
inductive Fate where | goes | stays | undecided
  deriving DecidableEq
/-- Asked to remove somebody, the library first asks about some others, or does it and says who is out. -/
inductive Reply where | first (ask : List Nat) | done (out : Nat → Bool)
/-- In `h`, a pair says that the first let the second in. The removal is done only when something was decided about everyone
    let in by anyone who goes, and it does just what was decided. Until then the library names people let in by somebody
    who goes, about whom nothing was decided. -/
def RIGHTS_19 (remove : List (Nat × Nat) → (Nat → Fate) → Reply) : Prop := ∀ h fate, match remove h fate with
  | .first ask => ask ≠ [] ∧ ∀ w ∈ ask, fate w = .undecided ∧ ∃ v, fate v = .goes ∧ (v, w) ∈ h
  | .done out => (∀ v w, (v, w) ∈ h → fate v = .goes → fate w ≠ .undecided) ∧ ∀ w, out w = true ↔ fate w = .goes
def unsettled (h : List (Nat × Nat)) (fate : Nat → Fate) : List Nat := (h.filter fun e => fate e.1 = .goes ∧ fate e.2 = .undecided).map (·.2)
theorem mem_unsettled (h : List (Nat × Nat)) (fate : Nat → Fate) (w : Nat) : w ∈ unsettled h fate ↔ fate w = .undecided ∧ ∃ v, fate v = .goes ∧ (v, w) ∈ h := by
  simp [unsettled]; grind
theorem RIGHTS_19_met : RIGHTS_19 fun h fate => if unsettled h fate = [] then .done fun w => fate w = .goes else .first (unsettled h fate) := by
  intro h fate
  by_cases c : unsettled h fate = []
  · simp only [ite_eq_left c]
    exact ⟨fun v w m g u => List.ne_nil_of_mem ((mem_unsettled h fate w).mpr ⟨u, v, g, m⟩) c, fun w => decide_eq_true_iff⟩
  · simp only [ite_eq_right c]; exact ⟨c, fun w => (mem_unsettled h fate w).mp⟩
/-- Removes the phone, and never mentions the laptop it let in. -/
theorem RIGHTS_19_broken : ¬ RIGHTS_19 fun _ fate => .done fun w => fate w = .goes := fun all =>
  (all [(1, 2)] fun w => if w = 1 then .goes else .undecided).1 1 2 (by simp) rfl rfl

/-! ## Being let in -/

/-- Signed by `by_`: a wish to have somebody in, or a word that somebody agrees. -/
inductive Wish where | add (by_ who : Nat) | agree (by_ who : Nat)
/-- `p h r w` says that `r`, who knows `h`, sees that `w` is a member or, if they are the same person, that they were asked.
    When agreement is required, nobody else sees a person who has not agreed in their own name.
    The person sees that they were asked, and once they agree everybody sees them. -/
def RIGHTS_22 (p : List Wish → Nat → Nat → Prop) : Prop := ∀ h w,
  (.agree w w ∉ h → ∀ r, r ≠ w → ¬ p h r w) ∧ ∀ v, .add v w ∈ h → p h w w ∧ (.agree w w ∈ h → ∀ r, p h r w)
theorem RIGHTS_22_met : RIGHTS_22 fun h r w => (∃ v, .add v w ∈ h) ∧ (r = w ∨ .agree w w ∈ h) :=
  fun _ _ => ⟨fun no _ ne p => p.2.elim ne no, fun v m => ⟨⟨⟨v, m⟩, .inl rfl⟩, fun a _ => ⟨⟨v, m⟩, .inr a⟩⟩⟩
/-- Lists whoever was added. -/
theorem RIGHTS_22_broken : ¬ RIGHTS_22 fun h _ w => ∃ v, .add v w ∈ h := fun all => (all [.add 1 2] 2).1 (by simp) 3 (by decide) ⟨1, by simp⟩

/-- What a device has heard about numbered invitations, in the order it heard it. -/
inductive Heard where | invite (i : Nat) | withdraw (i : Nat) | join (i who : Nat)
/-- Used or withdrawn, as far as this device knows. -/
def Spent (h : List Heard) (i : Nat) : Prop := .withdraw i ∈ h ∨ ∃ w, .join i w ∈ h
/-- An invitation admits the first to use it, for good. Someone who tries it after the device knows that it was used or withdrawn,
    and who has tried no other that was ever issued, is never admitted. -/
def RIGHTS_23 (admits : List Heard → Nat → Prop) : Prop := ∀ h i v,
  (.invite i ∈ h → ¬ Spent h i → ∀ later, admits (h ++ .join i v :: later) v) ∧
  (Spent h i → .join i v ∉ h → ∀ later, (∀ j, .join j v ∈ h ++ later → .invite j ∈ h ++ later → j = i) → ¬ admits (h ++ later) v)
theorem RIGHTS_23_met : RIGHTS_23 fun h v => ∃ a b i, h = a ++ .join i v :: b ∧ .invite i ∈ h ∧ ¬ Spent a i := by
  refine fun h i v => ⟨fun m s later => ⟨h, later, i, rfl, by simp [m], s⟩, ?_⟩
  rintro s new later only ⟨a, b, j, e, known, fresh⟩
  have := only j (by simp [e]) known; subst this
  rcases List.append_eq_append_iff.mp e with ⟨c, rfl, _⟩ | ⟨c, rfl, e⟩
  · exact fresh (s.imp (fun m => by simp [m]) fun ⟨w, m⟩ => ⟨w, by simp [m]⟩)
  · cases c with
    | nil => exact fresh (by simpa using s)
    | cons x c => simp at e; exact new (by simp [e.1])
/-- Admits whoever has an invitation that was not withdrawn. -/
theorem RIGHTS_23_broken : ¬ RIGHTS_23 fun h v => ∃ i, .invite i ∈ h ∧ .withdraw i ∉ h ∧ .join i v ∈ h := fun all =>
  (all [.invite 1, .join 1 5] 1 6).2 (.inr ⟨5, by simp⟩) (by simp) [.join 1 6] (by simp) ⟨1, by simp⟩

/-! ## Shutting out and leaving -/

/-- A device is let in, a device says to shut one out, or a device says that its owner leaves. -/
inductive Say where | letIn (d : Nat) | shut (by_ d : Nat) | leave (by_ : Nat)
/-- Whether someone who knows these still seals what they write to a device. `owner` says whose a device is. -/
abbrev Sealing := (owner : Nat → Nat) → (admin : Nat) → List Say → Nat → Prop
/-- A device that is let in, that nobody shut out and whose owner has not left, is served, however many others its owner has. -/
def Welcomes (s : Sealing) (owner : Nat → Nat) (admin : Nat) : Prop := ∀ h d, (∀ v, .shut v d ∉ h) → (∀ v, .leave v ∈ h → owner v ≠ owner d) → s owner admin (.letIn d :: h) d
/-- The word of one device is enough to shut out another of the same person, and every other device stays as it was,
    the one that spoke included. The word of somebody else's device, unless the administrator's, shuts nobody out. -/
def RIGHTS_30 (s : Sealing) : Prop := ∀ owner admin, Welcomes s owner admin ∧
  ∀ h a b, a ≠ b → s owner admin h a → (owner a = owner b → ¬ s owner admin (.shut a b :: h) b) ∧
    (owner a ≠ owner b → owner a ≠ admin → s owner admin h b → s owner admin (.shut a b :: h) b) ∧
    ∀ d, d ≠ b → (s owner admin (.shut a b :: h) d ↔ s owner admin h d)
/-- Whoever knows from any one of a person's devices that the person left seals to none of their devices, unless it is
    let in again. Everybody else's devices stay as they were. -/
def RIGHTS_31 (s : Sealing) : Prop := ∀ owner admin, Welcomes s owner admin ∧
  ∀ h a, s owner admin h a →
    (∀ later d, owner d = owner a → .letIn d ∉ later → ¬ s owner admin (later ++ .leave a :: h) d) ∧
    ∀ d, owner d ≠ owner a → (s owner admin (.leave a :: h) d ↔ s owner admin h d)
/-- Let in, not shut out by its owner's devices or the administrator's, and its owner has not left. -/
def served : Sealing := fun owner admin h d => .letIn d ∈ h ∧
  (∀ v, .shut v d ∈ h → owner v ≠ owner d ∧ owner v ≠ admin) ∧ ∀ v, .leave v ∈ h → owner v ≠ owner d
theorem welcomes (owner : Nat → Nat) (admin : Nat) : Welcomes served owner admin := fun h d no stay =>
  ⟨by simp, fun v m => absurd (by simpa using m) (no v), fun v m => stay v (by simpa using m)⟩
theorem RIGHTS_30_met : RIGHTS_30 served := by
  refine fun owner admin => ⟨welcomes owner admin, fun h a b ne _ =>
    ⟨fun o s => (s.2.1 a (by simp)).1 o, fun o n s => ⟨by simp [s.1], fun v m => ?_, fun v m => s.2.2 v (by simpa using m)⟩, fun d nd => by simp [served, nd]⟩⟩
  simp at m; rcases m with rfl | m
  · exact ⟨o, n⟩
  · exact s.2.1 v m
/-- Only the administrator can shut a device out. -/
theorem RIGHTS_30_broken : ¬ RIGHTS_30 fun owner admin h d => .letIn d ∈ h ∧ ∀ v, .shut v d ∈ h → owner v ≠ admin := fun all =>
  ((all (fun _ => 1) 0).2 [.letIn 1, .letIn 2] 1 2 (by decide) (by simp)).1 rfl (by simp)
theorem RIGHTS_31_met : RIGHTS_31 served := fun owner admin => ⟨welcomes owner admin,
  fun h a _ => ⟨fun later d o _ s => s.2.2 a (by simp) o.symm, fun d o => by simp [served, Ne.symm o]⟩⟩
/-- Stops sealing only to the device that said so. -/
theorem RIGHTS_31_broken : ¬ RIGHTS_31 fun _ _ h d => .letIn d ∈ h ∧ .leave d ∉ h := fun all =>
  ((all (fun _ => 1) 0).2 [.letIn 1, .letIn 2] 1 (by simp)).1 [] 2 rfl (by simp) (by simp)

/-! ## Settling whether something is hidden -/

/-- Somebody says "hide this" or "show it". A person's later words have greater numbers. -/
structure Word where
  by_ : Nat
  hide : Bool
  number : Nat
/-- Written down beforehand: who can settle it, and whether it is hidden while people disagree. -/
structure Rules where
  settler : Nat
  meanwhile : Bool
/-- `x r h` says that it is hidden from someone who knows these words. The same words give the same page.
    While people disagree and the person named is silent, the rules say what shows.
    Whatever was said, that person can settle it either way, and nobody else's word changes that. -/
def RIGHTS_29 (x : Rules → List Word → Prop) : Prop := ∀ r h, (∀ k, (∀ w, w ∈ h ↔ w ∈ k) → (x r h ↔ x r k)) ∧
  ((∀ w ∈ h, w.by_ ≠ r.settler) → (∃ w ∈ h, w.hide = true) → (∃ w ∈ h, w.hide = false) → (x r h ↔ r.meanwhile = true)) ∧
  ∀ b, ∃ w, w.by_ = r.settler ∧ ∀ later, (∀ l ∈ later, l.by_ ≠ r.settler) → (x r (later ++ w :: h) ↔ b = true)
/-- Other people's words weigh nothing beside the settler's, and the settler's last word weighs most. -/
def weight (r : Rules) (w : Word) : Nat := if w.by_ = r.settler then w.number + 1 else 0
def settled (r : Rules) (h : List Word) : Prop := ∃ w ∈ h, w.hide = true ∧
  ∀ l ∈ h, l.hide = false → weight r l < weight r w ∨ weight r l = weight r w ∧ r.meanwhile = true
theorem fresh (h : List Word) : ∃ n, ∀ w ∈ h, w.number < n := by
  induction h with
  | nil => exact ⟨0, by simp⟩
  | cons a h ih => obtain ⟨n, lt⟩ := ih; exact ⟨n + a.number + 1, by grind⟩
theorem RIGHTS_29_met : RIGHTS_29 settled := by
  refine fun r h => ⟨fun k s => by simp only [settled, s], fun quiet ⟨a, ha, ta⟩ ⟨b, hb, fb⟩ => ?_, fun b => ?_⟩
  · have none : ∀ w ∈ h, weight r w = 0 := fun w m => ite_eq_right (quiet w m)
    exact ⟨fun ⟨w, m, _, c⟩ => by have := c b hb fb; rw [none w m, none b hb] at this; simpa using this,
      fun m => ⟨a, ha, ta, fun l hl _ => .inr ⟨by rw [none l hl, none a ha], m⟩⟩⟩
  · obtain ⟨n, lt⟩ := fresh h
    refine ⟨⟨r.settler, b, n⟩, rfl, fun later other => ?_⟩
    have most : ∀ l ∈ later ++ ⟨r.settler, b, n⟩ :: h, l = ⟨r.settler, b, n⟩ ∨ weight r l < n + 1 := by grind [weight]
    have own : weight r ⟨r.settler, b, n⟩ = n + 1 := by simp [weight]
    constructor
    · rintro ⟨w, m, t, c⟩
      cases b with
      | true => rfl
      | false => have := c _ (List.mem_append.mpr (.inr List.mem_cons_self)) rfl; have := most w m; grind
    · rintro rfl; exact ⟨⟨r.settler, true, n⟩, by simp, rfl, fun l m f => .inl (by have := most l m; grind)⟩
/-- Goes by whatever was heard last. -/
theorem RIGHTS_29_broken : ¬ RIGHTS_29 fun _ h => h.head?.map (·.hide) = some true := fun all =>
  absurd (((all ⟨1, true⟩ [⟨2, true, 1⟩, ⟨2, false, 1⟩]).1 [⟨2, false, 1⟩, ⟨2, true, 1⟩] (by simp [or_comm])).mp rfl) (by decide)

/-! ## Beginning and recovering -/

/-- Each thing a newcomer's device starts from is given as a pair, the thing and who supplied it. `proved` says what the device
    checked for itself, and `right` why somebody may supply a thing, if they may.
    The library does not begin, or it begins and tells the newcomer what is taken on trust, from whom, and why. -/
abbrev Begin := (proved : Nat → Bool) → (right : Nat → Nat → Option Nat) → List (Nat × Nat) → Option (List (Nat × Nat × Nat))
/-- If it begins, it tells for every thing that was not proved who supplied it and why they may, and tells nothing false.
    It refuses to begin only over something neither proved nor supplied by anyone who may supply it. A spare copy from somebody else is no reason. -/
def JOIN_4 (b : Begin) : Prop := ∀ proved right supply, match b proved right supply with
  | some told => (∀ x v why, (x, v, why) ∈ told → (x, v) ∈ supply ∧ proved x = false ∧ right v x = some why) ∧
      ∀ x v, (x, v) ∈ supply → proved x = false → ∃ u why, (x, u, why) ∈ told
  | none => ∃ x v, (x, v) ∈ supply ∧ proved x = false ∧ ∀ u, (x, u) ∈ supply → right u x = none
def notices (proved : Nat → Bool) (right : Nat → Nat → Option Nat) (supply : List (Nat × Nat)) : List (Nat × Nat × Nat) :=
  supply.filterMap fun g => if proved g.1 then none else (right g.2 g.1).map (g.1, g.2, ·)
theorem mem_notices (proved right supply x v why) : (x, v, why) ∈ notices proved right supply ↔ (x, v) ∈ supply ∧ proved x = false ∧ right v x = some why := by
  simp [notices]; grind
theorem JOIN_4_met : JOIN_4 fun proved right supply =>
    if ∀ g ∈ supply, proved g.1 = false → ∃ u ∈ supply, u.1 = g.1 ∧ (right u.2 g.1).isSome then some (notices proved right supply) else none := by
  intro proved right supply
  by_cases c : ∀ g ∈ supply, proved g.1 = false → ∃ u ∈ supply, u.1 = g.1 ∧ (right u.2 g.1).isSome
  · simp only [ite_eq_left c, mem_notices]
    refine ⟨fun _ _ _ t => t, fun x v m p => ?_⟩
    obtain ⟨⟨y, u⟩, mu, e, some⟩ := c _ m p
    obtain ⟨why, w⟩ := Option.isSome_iff_exists.mp some
    dsimp only at e; subst e
    exact ⟨u, why, mu, p, w⟩
  · simp only [ite_eq_right c]
    simp only [Classical.not_forall] at c
    obtain ⟨⟨x, v⟩, m, p, no⟩ := c
    refine ⟨x, v, m, p, fun u mu => ?_⟩
    cases w : right u x with
    | none => rfl
    | some why => exact absurd ⟨(x, u), mu, rfl, by simp [w]⟩ no
/-- Begins, and says nothing. -/
theorem JOIN_4_broken : ¬ JOIN_4 fun _ _ _ => some [] := fun all => by
  obtain ⟨_, _, m⟩ := (all (fun _ => false) (fun _ _ => none) [(1, 2)]).2 1 2 (by simp) rfl; cases m

/-- What a device does to an account: comes in, lets one in, shuts one out, or replaces the recovery secret. -/
inductive Deed where | enter | letIn (d : Nat) | shut (d : Nat) | replace (secret : Nat)
/-- `shown` is the recovery secret shown with the act, if any. -/
structure Act where
  by_ : Nat
  shown : Option Nat := none
  does : Deed
/-- Whether a device is in after these acts, newest first. The account began on device 0 with the secret `first`. -/
abbrev Account := (first : Nat) → List Act → Nat → Bool
/-- The secret now. When `easy`, a device can replace it without showing it. -/
def secret (easy : Bool) (first : Nat) : List Act → Nat
  | [] => first
  | ⟨_, shown, .replace new⟩ :: h => if easy || shown == some (secret easy first h) then new else secret easy first h
  | _ :: h => secret easy first h
/-- Whoever has the secret that is in force, the first one or one that properly replaced it, gets a device in, whatever was done before.
    Nothing that other devices do afterwards without it puts that device out. Showing no secret, or a wrong one, changes nothing. -/
def JOIN_14 (x : Account) : Prop := ∀ first n h, let now := secret false first h
  (∀ later, (∀ a ∈ later, a.by_ ≠ n ∧ a.shown ≠ some now) → x first (later ++ ⟨n, some now, .enter⟩ :: h) n = true) ∧
  ∀ shown, shown ≠ some now → x first (⟨n, shown, .enter⟩ :: h) n = x first h n
/-- Coming in with the secret puts every other device out, until it is let in again. -/
def inside (easy : Bool) (first : Nat) : List Act → Nat → Bool
  | [], d => d == 0
  | ⟨v, shown, .enter⟩ :: h, d => if shown == some (secret easy first h) then d == v else inside easy first h d
  | ⟨v, _, .letIn w⟩ :: h, d => inside easy first h d || (d == w && inside easy first h v)
  | ⟨v, _, .shut w⟩ :: h, d => inside easy first h d && !(d == w && inside easy first h v)
  | ⟨_, _, .replace _⟩ :: h, d => inside easy first h d
theorem JOIN_14_met : JOIN_14 (inside false) := by
  refine fun first n h => ⟨fun later others => ?_, fun shown no => by simp [inside, no]⟩
  suffices all : secret false first (later ++ ⟨n, some (secret false first h), .enter⟩ :: h) = secret false first h ∧
      ∀ d, inside false first (later ++ ⟨n, some (secret false first h), .enter⟩ :: h) d = (d == n) by simp [all.2]
  induction later with
  | nil => simp [secret, inside]
  | cons a later ih =>
    obtain ⟨s, i⟩ := ih fun a m => others a (by simp [m])
    have := others a (by simp)
    obtain ⟨v, shown, deed⟩ := a; cases deed <;> simp_all [secret, inside]
/-- Lets the thief's phone replace the secret without showing the old one. -/
theorem JOIN_14_broken : ¬ JOIN_14 (inside true) := fun all => absurd ((all 7 1 [⟨0, none, .replace 8⟩]).1 [] (by simp)) (by decide)

/-- Each thing is a pair: the place where it is kept, and whether it is a way to open the document or else a sealed copy.
    The library answers twice: is there another copy, and is there another way to open it?
    Each answer is yes exactly when such a thing would be left if everything kept here were lost. -/
def JOIN_18 (answer : (here : Nat) → List (Nat × Bool) → Bool × Bool) : Prop := ∀ here things, let left := things.filter (·.1 ≠ here)
  ((answer here things).1 = true ↔ ∃ t ∈ left, t.2 = false) ∧ ((answer here things).2 = true ↔ ∃ t ∈ left, t.2 = true)
def another (opens : Bool) (here : Nat) (things : List (Nat × Bool)) : Bool := things.any fun t => t.2 == opens && t.1 != here
theorem JOIN_18_met : JOIN_18 fun here things => (another false here things, another true here things) := fun _ _ => by simp [another]
/-- Says "backed up" as soon as a copy is elsewhere. -/
theorem JOIN_18_broken : ¬ JOIN_18 fun here things => (another false here things, another false here things) := fun all =>
  absurd ((all 1 [(1, true), (2, false)]).2.mp (by decide)) (by simp)

/-! ## What a newcomer receives -/

/-- Something in the document. It is old if it was deleted or replaced. -/
structure Item where
  name : Nat
  old : Bool
  text : Nat
  deriving DecidableEq
/-- Asked to admit somebody, the library shows the inviter which old items are included, or sends these items. -/
inductive Step where | look (old : List Nat) | sent (items : List Item)
def Step.got : Step → Option (List Item) | .look _ => none | .sent l => some l
/-- `says` is what the invitation includes of the past, `may` is what the inviter may share of it,
    and `seen` is what the inviter has been shown so far. -/
abbrev Admit := List Item → (says may : Nat → Bool) → (seen : List Nat) → Step
/-- Current items always are, and old ones only if the invitation says so and the inviter may share them. -/
def included (says may : Nat → Bool) (i : Item) : Bool := !i.old || (says i.name && may i.name)
/-- After the inviter has looked, everything current arrives, and everything old that is both asked for and allowed. -/
def Delivers (a : Admit) : Prop := ∀ d says may, ∃ seen l, a d says may seen = .sent l ∧ ∀ i ∈ d, included says may i = true → i ∈ l
/-- Nothing old is sent that the inviter was not shown, and nothing that is included is left out without a word.
    What is shown is what will be sent, and having seen it is enough. -/
def SECRET_11 (a : Admit) : Prop := Delivers a ∧ ∀ d says may seen, match a d says may seen with
  | .sent l => (∀ i ∈ l, i.old = true → i.name ∈ seen) ∧ ∀ i ∈ d, included says may i = true → i ∈ l
  | .look old => ∃ l, a d says may old = .sent l ∧ ∀ n ∈ old, ∃ i ∈ l, i.old = true ∧ i.name = n
/-- The document with nothing behind the names of the items that are not included. -/
def without (says may : Nat → Bool) (d : List Item) : List Item := d.map fun i => if included says may i then i else { i with text := 0 }
/-- What a newcomer receives is the same whatever stood in the old items that the invitation leaves out
    or the inviter may not share. -/
def SECRET_12 (a : Admit) : Prop := Delivers a ∧ ∀ d d' says may seen, without says may d = without says may d' →
  (a d says may seen).got = (a d' says may seen).got
def showsFirst : Admit := fun d says may seen =>
  let l := d.filter (included says may)
  let old := (l.filter (·.old)).map (·.name)
  if old.all seen.contains then .sent l else .look old
theorem enough (l : List Nat) : l.all l.contains = true := by simp
theorem delivers : Delivers showsFirst := fun _ _ _ => ⟨_, _, ite_eq_left (enough _), fun _ m o => List.mem_filter.mpr ⟨m, o⟩⟩
theorem SECRET_11_met : SECRET_11 showsFirst := by
  refine ⟨delivers, fun d says may seen => ?_⟩
  by_cases c : (((d.filter (included says may)).filter (·.old)).map (·.name)).all seen.contains = true
  · simp only [showsFirst, ite_eq_left c]
    exact ⟨fun i m o => List.contains_iff_mem.mp (List.all_eq_true.mp c _ (List.mem_map_of_mem (List.mem_filter.mpr ⟨m, o⟩))), fun i m o => List.mem_filter.mpr ⟨m, o⟩⟩
  · simp only [showsFirst, ite_eq_right c]
    refine ⟨_, ite_eq_left (enough _), fun n m => ?_⟩
    obtain ⟨i, m, e⟩ := List.mem_map.mp m
    have := List.mem_filter.mp m; exact ⟨i, this.1, this.2, e⟩
/-- Sends at once. -/
theorem SECRET_11_broken : ¬ SECRET_11 fun d says may _ => .sent (d.filter (included says may)) := fun all =>
  absurd ((all.2 [⟨1, true, 5⟩] (fun _ => true) (fun _ => true) []).1 ⟨1, true, 5⟩ (by decide) rfl) (by simp)
theorem SECRET_12_met : SECRET_12 showsFirst := by
  refine ⟨delivers, fun d d' says may seen same => ?_⟩
  have part : ∀ l, (without says may l).filter (included says may) = l.filter (included says may) := by
    intro l; induction l <;> grind [without, included]
  unfold showsFirst; rw [← part d, ← part d', same]
/-- Goes by the invitation, whatever the inviter may share. -/
theorem SECRET_12_broken : ¬ SECRET_12 fun d says _ seen => showsFirst d says (fun _ => true) seen := fun all =>
  absurd (all.2 [⟨1, true, 5⟩] [⟨1, true, 6⟩] (fun _ => true) (fun _ => false) [1] (by decide)) (by decide)

/-- What an invitation includes of the past: what it says, and if it says nothing, all of it where the application declares that its past is shared,
    and none of it elsewhere. -/
abbrev Includes := (pastShared : Bool) → (said : Option (Nat → Bool)) → Nat → Bool
/-- Where the past is shared, someone invited without a word about it gets all that is kept and the inviter may share. Elsewhere such a person
    gets nothing that was deleted or replaced. An invitation that does say something is followed in both. -/
def SECRET_34 (says : Includes) : Prop := ∀ d may,
  (∃ seen l, showsFirst d (says true none) may seen = .sent l ∧ ∀ i ∈ d, i.old = false ∨ may i.name = true → i ∈ l) ∧
  (∀ seen l, showsFirst d (says false none) may seen = .sent l → ∀ i ∈ l, i.old = false) ∧ ∀ shared chosen, says shared (some chosen) = chosen
theorem sent_is {d : List Item} {s m : Nat → Bool} {seen : List Nat} {l : List Item} (e : showsFirst d s m seen = .sent l) : l = d.filter (included s m) := by
  unfold showsFirst at e; dsimp only at e
  split at e <;> cases e; rfl
theorem SECRET_34_met : SECRET_34 fun shared said n => (said.map (· n)).getD shared := by
  refine fun d may => ⟨?_, fun seen l e i m => ?_, fun _ _ => rfl⟩
  · obtain ⟨seen, l, e, all⟩ := delivers d (fun _ => true) may
    exact ⟨seen, l, e, fun i m h => all i m (by simpa [included] using h)⟩
  · rw [sent_is e] at m
    have := (List.mem_filter.mp m).2
    simpa [included] using this
/-- Hides the past everywhere, whatever the application declares. -/
theorem SECRET_34_broken : ¬ SECRET_34 fun _ said n => (said.map (· n)).getD false := fun all => by
  obtain ⟨_, l, e, h⟩ := (all [⟨1, true, 5⟩] (fun _ => true)).1
  have m := h ⟨1, true, 5⟩ (by simp) (.inr rfl)
  rw [sent_is e] at m
  exact absurd m (by decide)

/-- What the next person admitted is given for a deleted text, by an admitter who knows of the deletion or does not. -/
def handed (knows : Nat → Bool) (admitter text : Nat) : Option Nat := if knows admitter then none else some text
/-- When it says "certain", the next person admitted is given the same whatever the text was, whoever admits them.
    It does say so once everyone who can admit has confirmed the deletion. -/
def SECRET_14 (certain : (admitters confirmed : List Nat) → Bool) : Prop := ∀ admitters confirmed,
  (certain admitters confirmed = true → ∀ knows, (∀ a ∈ confirmed, knows a = true) → ∀ a ∈ admitters, ∀ x y, handed knows a x = handed knows a y) ∧
  ((∀ a ∈ admitters, a ∈ confirmed) → certain admitters confirmed = true)
theorem SECRET_14_met : SECRET_14 fun admitters confirmed => admitters.all confirmed.contains := fun admitters confirmed =>
  ⟨fun c knows ok a m x y => by simp [handed, ok a (List.contains_iff_mem.mp (List.all_eq_true.mp c a m))],
   fun all => List.all_eq_true.mpr fun a m => List.contains_iff_mem.mpr (all a m)⟩
/-- Says so as soon as anybody else has heard of it. -/
theorem SECRET_14_broken : ¬ SECRET_14 fun _ confirmed => !confirmed.isEmpty := fun all =>
  absurd ((all [1, 2] [1]).1 rfl (· == 1) (by simp) 2 (by simp) 5 6) (by decide)

/-- What a draft is made of: a letter typed, or the last one deleted. -/
inductive Stroke where | type (c : Char) | back
  deriving DecidableEq
def stroke (l : List Char) : Stroke → List Char | .type c => l ++ [c] | .back => l.dropLast
def text (h : List Stroke) : List Char := h.foldl stroke []
/-- `r ask h` is what new readers receive when an item is moved or released to them. `ask` says that its past was asked for.
    They always get the text as it is. Unless more was asked for, any two drafts that end in the same text give the same. -/
def SECRET_25 (r : (ask : Bool) → List Stroke → List Stroke) : Prop := (∀ ask h, text (r ask h) = text h) ∧ ∀ h k, text h = text k → r false h = r false k
theorem typed (l acc : List Char) : (l.map Stroke.type).foldl stroke acc = acc ++ l := by
  induction l generalizing acc with
  | nil => simp
  | cons c l ih => simp [stroke, ih]
theorem SECRET_25_met : SECRET_25 fun ask h => if ask then h else (text h).map .type :=
  ⟨fun ask h => by cases ask <;> simp [text, typed], fun h k e => by simp [e]⟩
/-- Hands over the draft as it was typed. -/
theorem SECRET_25_broken : ¬ SECRET_25 fun _ h => h := fun all => absurd (all.2 [.type 'B', .back, .type 'x'] [.type 'x'] (by decide)) (by decide)

/-! ## What is listed beforehand -/

/-- A vote in a poll. One that was taken back is withheld from newcomers. -/
structure Vote where
  who : Nat
  choice : Nat
  back : Bool
  deriving DecidableEq
inductive Party where | relay | newcomer
/-- What the author of a type publishes: the content each party may read, permitted answers included, and the list of
    everything else each can learn. `sees` is what the party really gets. -/
structure Sheet (Content Fact Sight : Type) where
  may : Party → List Vote → Content
  list : Party → List Vote → Fact
  sees : Party → List Vote → Sight
variable {Content Fact Sight : Type}
/-- What a party gets tells apart exactly the polls that its permitted content and its list tell apart. -/
def SECRET_5 (s : Sheet Content Fact Sight) : Prop := ∀ p a b, s.sees p a = s.sees p b ↔ s.may p a = s.may p b ∧ s.list p a = s.list p b
/-- The poll with nothing behind the votes that were taken back. -/
def standing (h : List Vote) : List Vote := h.map fun v => if v.back then { v with choice := 0 } else v
/-- The list is right, and for a newcomer it is the same for two polls that differ only in votes taken back,
    unless a permitted answer already tells them apart. -/
def SECRET_6 (s : Sheet Content Fact Sight) : Prop := SECRET_5 s ∧
  ∀ a b, standing a = standing b → s.may .newcomer a = s.may .newcomer b → s.list .newcomer a = s.list .newcomer b
/-- A relay may read nothing, and learns who voted. A newcomer may read the choices that stand, and learns who made them
    and who took one back. -/
def poll : Sheet (List Nat) (List (Nat × Bool)) (List (Nat × Option Nat)) where
  may | .relay, _ => [] | .newcomer, h => (h.filter (!·.back)).map (·.choice)
  list | .relay, h => h.map fun v => (v.who, false) | .newcomer, h => h.map fun v => (v.who, v.back)
  sees | .relay, h => h.map fun v => (v.who, none) | .newcomer, h => h.map fun v => (v.who, if v.back then none else some v.choice)
theorem SECRET_5_met : SECRET_5 poll := by
  intro p a
  induction a with
  | nil => intro b; cases p <;> cases b <;> simp [poll]
  | cons v a ih => intro b; cases b with
    | nil => cases p <;> simp [poll]
    | cons w b => have := ih b; cases p <;> simp only [poll] at * <;> grind
/-- Tells people only that the relay learns how many voted. -/
theorem SECRET_5_broken : ¬ SECRET_5 { poll with list := fun _ h => h.map fun _ => (0, false) } := fun all =>
  absurd ((all .relay [⟨1, 7, false⟩] [⟨2, 7, false⟩]).mpr (by decide)) (by decide)
theorem SECRET_6_met : SECRET_6 poll := by
  have same : ∀ h, poll.list .newcomer (standing h) = poll.list .newcomer h := by intro h; induction h <;> grind [poll, standing]
  exact ⟨SECRET_5_met, fun a b e _ => by rw [← same a, ← same b, e]⟩
/-- Shows newcomers every vote, and says so. -/
def frank : Sheet (List Nat) (List Vote) (List Vote) where
  may | .relay, _ => [] | .newcomer, h => (h.filter (!·.back)).map (·.choice)
  list | .relay, _ => [] | .newcomer, h => h
  sees | .relay, _ => [] | .newcomer, h => h
/-- Its list is right, so only SECRET-6 objects. -/
theorem frank_is_listed : SECRET_5 frank := fun p a b => by cases p <;> simp [frank]; exact fun e => by rw [e]
theorem SECRET_6_broken : ¬ SECRET_6 frank := fun all => absurd (all.2 [⟨1, 7, true⟩] [⟨1, 8, true⟩] (by decide) (by decide)) (by decide)

/-! ## Erasing -/

/-- What can be got at on a device: readable text or anything made from it, sealed text, what opens sealed text wherever
    that is kept, and what lets its holder act as a member. -/
inductive Stored where | clear (doc text : Nat) | locked (doc text : Nat) | opener (doc : Nat) | pass (doc : Nat)
def Stored.doc : Stored → Nat | .clear d _ | .locked d _ | .opener d | .pass d => d
/-- What it destroys when a document is erased, and whether it says "complete" about what is then left. -/
structure Eraser where
  removes : (doc : Nat) → Stored → Bool
  complete : (doc : Nat) → List Stored → Bool
/-- What is left, some things having refused to go. -/
def Eraser.left (e : Eraser) (doc : Nat) (stuck : Stored → Bool) (disk : List Stored) : List Stored := disk.filter fun t => !e.removes doc t || stuck t
/-- When it says "complete", whoever holds the device can neither read the document nor act in it.
    It says so whenever nothing refused to go. Other documents are left alone. -/
def SECRET_29 (e : Eraser) : Prop := ∀ doc disk,
  (∀ stuck, let left := e.left doc stuck disk; e.complete doc left = true → .opener doc ∉ left ∧ (∀ t, .clear doc t ∉ left) ∧ .pass doc ∉ left) ∧
  e.complete doc (e.left doc (fun _ => false) disk) = true ∧ ∀ t ∈ disk, t.doc ≠ doc → t ∈ e.left doc (fun _ => false) disk
def telltale (doc : Nat) : Stored → Bool | .clear d _ | .opener d | .pass d => d == doc | .locked _ _ => false
theorem SECRET_29_met : SECRET_29 ⟨telltale, fun doc left => left.all (!telltale doc ·)⟩ := by
  refine fun doc disk => ⟨fun stuck c => ?_, by simp [Eraser.left], fun t m o => by cases t <;> simp_all [Eraser.left, telltale, Stored.doc]⟩
  have := List.all_eq_true.mp c
  refine ⟨fun m => ?_, fun t m => ?_, fun m => ?_⟩ <;> have := this _ m <;> simp [telltale] at this
/-- Destroys the words, and leaves what opens the copy kept elsewhere and the right to act. -/
theorem SECRET_29_broken : ¬ SECRET_29 ⟨fun doc => fun | .clear d _ => d == doc | _ => false, fun _ _ => true⟩ := fun all =>
  ((all 1 [.pass 1]).1 (fun _ => false) rfl).2.2 (by simp [Eraser.left])
end Ecrdt.Members
