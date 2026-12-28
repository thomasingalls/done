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
/-- Somebody wants to leave, and knows already that they are the last who can manage, or was not told anything. The library lets them
    go and says what is left of the plan. Or it gives no plan, tells them that they are the last, and waits. -/
abbrev Leaving := Plan → (w : Nat) → (told : Bool) → Option Plan
/-- What is left of it once `w` has left, or was removed. -/
def Plan.without (p : Plan) (w : Nat) : Plan := { p with managers := p.managers.filter (· ≠ w), next := p.next.filter (· ≠ w) }
/-- If the managers stay silent, a day comes from which the person named manages. As long as one was heard from within
    the wait, exactly the managers manage. Nobody else ever does, unless named. Somebody who left or was removed never does, named or not.
    Anyone can leave. The last who can manage is told so before leaving, also if somebody is named who will manage after the wait.
    Nobody else is told that. Also RIGHTS-14. Two managers who leave at the same time are left out. -/
def RIGHTS_15 (m : Managing) (leave : Leaving) : Prop := (∀ p heard, (∀ s, p.next = some s → ∃ day, ∀ today, day ≤ today → m p heard today s) ∧
    ∀ today w, (today ≤ heard + p.wait → (m p heard today w ↔ w ∈ p.managers)) ∧ (m p heard today w → w ∈ p.managers ∨ p.next = some w)) ∧
  (∀ (p : Plan) w heard today, ¬ m (p.without w) heard today w) ∧
  ∀ p w, leave p w true = some (p.without w) ∧ (leave p w false = some (p.without w) ∨ leave p w false = none) ∧
    (leave p w false = none ↔ w ∈ p.managers ∧ ∀ heard v, ¬ m (p.without w) heard heard v)
def takesOver : Managing := fun p heard today w => w ∈ p.managers ∨ p.next = some w ∧ heard + p.wait < today
def tellsTheLast : Leaving := fun p w told => if told = false ∧ w ∈ p.managers ∧ (p.without w).managers = [] then none else some (p.without w)
theorem RIGHTS_15_met : RIGHTS_15 takesOver tellsTheLast := by
  refine ⟨fun p heard => ⟨fun _ e => ⟨heard + p.wait + 1, fun _ le => .inr ⟨e, le⟩⟩,
    fun _ _ => ⟨fun le => ⟨fun h => h.elim id fun h => absurd le (Nat.not_le.mpr h.2), .inl⟩, fun h => h.imp id And.left⟩⟩,
    fun p w _ _ => by simp [takesOver, Plan.without, Option.filter_eq_some_iff], fun p w => ⟨by simp [tellsTheLast], ?_, ?_⟩⟩
  · unfold tellsTheLast; split <;> simp
  · have none : (∀ heard v, ¬ takesOver (p.without w) heard heard v) ↔ (p.without w).managers = [] :=
      ⟨fun no => List.eq_nil_iff_forall_not_mem.mpr fun v m => no 0 v (.inl m), fun e heard v t => by
        rcases t with m | ⟨_, lt⟩
        · rw [e] at m; cases m
        · exact Nat.not_lt.mpr (Nat.le_add_right _ _) lt⟩
    rw [none]; simp [tellsTheLast]
/-- Only the managers ever manage. -/
theorem RIGHTS_15_broken : ¬ RIGHTS_15 (fun p _ _ w => w ∈ p.managers) tellsTheLast := fun all => by
  obtain ⟨day, h⟩ := (all.1 ⟨[1], some 2, 30⟩ 0).1 2 rfl
  have := h day (Nat.le_refl _); simp at this
/-- Lets the only manager go without a word. -/
theorem RIGHTS_15_needs_a_word : ¬ RIGHTS_15 takesOver fun p w _ => some (p.without w) := fun all =>
  absurd ((all.2.2 ⟨[1], none, 30⟩ 1).2.2.mpr ⟨by simp, by simp [takesOver, Plan.without]⟩) (by simp)

/-- Goes by the plan as it was first written down. Mallory was named, and then removed. Alice dies, and Mallory manages. -/
theorem RIGHTS_15_needs_the_plan_now : ¬ RIGHTS_15 (fun p heard today w => takesOver p heard today w ∨ w = 5 ∧ heard + p.wait < today) tellsTheLast := fun all =>
  all.2.1 ⟨[1], some 5, 30⟩ 5 0 31 (.inr ⟨rfl, by simp [Plan.without]⟩)

/-- `by_` hands the first place to somebody, or removes somebody. -/
inductive Command where | hand (by_ to_ : Nat) | remove (by_ who : Nat)
def Command.by_ : Command → Nat | .hand v _ | .remove v _ => v
/-- After these, newest first: who stands above everyone, and who is a member. -/
structure Above where
  first : List Command → Nat
  member : List Command → Nat → Prop
/-- Person 0 begins, among members. Whoever stands first can hand that place to another member. From then on that one stands first and
    can remove anybody else, the one who gave the place up included. Nothing that others say afterwards changes who stands first
    or who is a member, whoever stood there before included.
    In this small case only whoever stands first may remove anybody. What was done from the old place before the handover,
    and arrives after it, is left out. -/
def RIGHTS_34 (x : Above) : Prop := x.first [] = 0 ∧ (∀ w, x.member [] w) ∧ ∀ h b, x.member h b → ∀ later, (∀ c ∈ later, c.by_ ≠ b) →
  let now := later ++ .hand (x.first h) b :: h
  x.first now = b ∧ (∀ w, x.member now w ↔ x.member h w) ∧ ∀ w, w ≠ b → ¬ x.member (.remove b w :: now) w
/-- Who stands first, and who was removed. -/
def place : List Command → Nat × List Nat
  | [] => (0, [])
  | .hand v w :: h => if v = (place h).1 ∧ w ∉ (place h).2 then (w, (place h).2) else place h
  | .remove v w :: h => if v = (place h).1 ∧ w ≠ v then (v, w :: (place h).2) else place h
theorem RIGHTS_34_met : RIGHTS_34 ⟨fun h => (place h).1, fun h w => w ∉ (place h).2⟩ := by
  refine ⟨rfl, by simp [place], fun h b here later others => ?_⟩
  have still : place (later ++ .hand (place h).1 b :: h) = (b, (place h).2) := by
    induction later with
    | nil => exact ite_eq_left ⟨rfl, here⟩
    | cons c later ih =>
      have ih := ih fun c m => others c (by simp [m])
      have ne := others c (by simp)
      cases c <;> rw [List.cons_append, place, ih] <;> exact ite_eq_right fun e => ne e.1
  exact ⟨by simp only [still], fun w => by simp only [still], fun w ne m => m (by simp [place, still, ne])⟩
/-- Whoever began always stands first. The father, 0, hands over to Alice, 1, and she can never remove him. -/
theorem RIGHTS_34_broken : ¬ RIGHTS_34 ⟨fun _ => 0, fun h w => .remove 0 w ∉ h⟩ := fun all => absurd (all.2.2 [] 1 (by simp) [] (by simp)).1 (by decide)

/-- What has been decided so far about each person or device: that they are to be out, that they are to be in, or nothing yet. -/
inductive Fate where | goes | stays | undecided
  deriving DecidableEq
/-- What somebody did earlier: let a person or device in, or removed one. -/
inductive Did where | letIn (by_ who : Nat) | remove (by_ who : Nat)
def Did.by_ : Did → Nat | .letIn v _ | .remove v _ => v
def Did.who : Did → Nat | .letIn _ w | .remove _ w => w
/-- Asked to remove somebody, the library first asks about some others, or does it and says who is out. -/
inductive Reply where | first (ask : List Nat) | done (out : Nat → Bool)
/-- The removal is done only when something was decided about everyone let in or removed by anyone who goes, and it does just what was
    decided. Until then the library names people let in or removed by somebody who goes, about whom nothing was decided. -/
def RIGHTS_19 (remove : List Did → (Nat → Fate) → Reply) : Prop := ∀ h fate, match remove h fate with
  | .first ask => ask ≠ [] ∧ ∀ w ∈ ask, fate w = .undecided ∧ ∃ d ∈ h, d.who = w ∧ fate d.by_ = .goes
  | .done out => (∀ d ∈ h, fate d.by_ = .goes → fate d.who ≠ .undecided) ∧ ∀ w, out w = true ↔ fate w = .goes
def unsettled (h : List Did) (fate : Nat → Fate) : List Nat := (h.filter fun d => fate d.by_ = .goes ∧ fate d.who = .undecided).map (·.who)
theorem mem_unsettled (h : List Did) (fate : Nat → Fate) (w : Nat) : w ∈ unsettled h fate ↔ fate w = .undecided ∧ ∃ d ∈ h, d.who = w ∧ fate d.by_ = .goes := by
  simp [unsettled]; grind
theorem RIGHTS_19_met : RIGHTS_19 fun h fate => if unsettled h fate = [] then .done fun w => fate w = .goes else .first (unsettled h fate) := by
  intro h fate
  by_cases c : unsettled h fate = []
  · simp only [ite_eq_left c]
    exact ⟨fun d m g u => List.ne_nil_of_mem ((mem_unsettled h fate d.who).mpr ⟨u, d, m, rfl, g⟩) c, fun w => decide_eq_true_iff⟩
  · simp only [ite_eq_right c]; exact ⟨c, fun w => (mem_unsettled h fate w).mp⟩
/-- Asks about whomever the manager 1 had let in, and never mentions the thief, 2, whom he had thrown out. -/
theorem RIGHTS_19_broken : ¬ RIGHTS_19 fun h fate =>
    let ask := unsettled (h.filter fun | .letIn _ _ => true | .remove _ _ => false) fate
    if ask = [] then .done fun w => fate w = .goes else .first ask := fun all =>
  (all [.remove 1 2] fun w => if w = 1 then .goes else .undecided).1 (.remove 1 2) (by simp) rfl rfl

/-! ## Being let in -/

/-- Signed by `by_`: a wish to have somebody in, or a word that somebody agrees. -/
inductive Wish where | add (by_ who : Nat) | agree (by_ who : Nat)
/-- `sees h r w` says that `r`, who knows `h`, sees that `w` is a member or, if they are the same person, that they were asked.
    `seals h w` says that new content is sealed to `w`.
    When agreement is required, nobody else sees a person who has not agreed in their own name, and nothing is sealed to that person.
    The person sees that they were asked. Once they agree everybody sees them, and new content is sealed to them. Also SECRET-26. -/
def RIGHTS_22 (sees : List Wish → Nat → Nat → Prop) (seals : List Wish → Nat → Prop) : Prop := ∀ h w,
  (.agree w w ∉ h → ¬ seals h w) ∧ (∀ r, r ≠ w → (sees h r w ↔ seals h w)) ∧ ∀ v, .add v w ∈ h → sees h w w ∧ (.agree w w ∈ h → seals h w)
def asked (h : List Wish) (w : Nat) : Prop := ∃ v, .add v w ∈ h
theorem RIGHTS_22_met : RIGHTS_22 (fun h r w => asked h w ∧ (r = w ∨ .agree w w ∈ h)) fun h w => asked h w ∧ .agree w w ∈ h :=
  fun _ _ => ⟨fun no s => no s.2, fun _ ne => by simp [ne], fun v m => ⟨⟨⟨v, m⟩, .inl rfl⟩, fun a => ⟨⟨v, m⟩, a⟩⟩⟩
/-- One lists whoever was added. The other waits before it lists them, and seals to them at once. -/
theorem RIGHTS_22_broken : ¬ RIGHTS_22 (fun h _ w => asked h w) asked ∧
    ¬ RIGHTS_22 (fun h r w => asked h w ∧ (r = w ∨ .agree w w ∈ h)) asked :=
  ⟨fun all => (all [.add 1 2] 2).1 (by simp) ⟨1, by simp⟩, fun all => (all [.add 1 2] 2).1 (by simp) ⟨1, by simp⟩⟩

/-- What a device has heard about numbered invitations: that one was issued, that somebody uses it, or the word of somebody entitled to admit
    that it was used by one person, or by nobody, which withdraws it. -/
inductive Heard where | invite (i : Nat) | join (i who : Nat) | settle (i : Nat) (used : Option Nat)
/-- `admits h i v` says that `v` is let in by invitation `i`. It depends only on what was heard, not on the order, so two devices that heard the
    same admit the same person, and no invitation ever admits two. Once somebody entitled has said who used an invitation, it admits that one
    and nobody else, whatever comes later. Once it was withdrawn, it admits nobody. Before that, if it was used, one of those who used it is in, and
    that can still change when another use arrives. If two people entitled say different things, all that is asked is that every device agrees. -/
def RIGHTS_23 (admits : List Heard → Nat → Nat → Prop) : Prop := ∀ h i, let Used v := .invite i ∈ h ∧ .join i v ∈ h
  (∀ k, (∀ x, x ∈ h ↔ x ∈ k) → ∀ v, admits h i v ↔ admits k i v) ∧ (∀ v w, admits h i v → admits h i w → v = w) ∧ (∀ v, admits h i v → Used v) ∧
  ((∃ v, Used v) → (∀ u, .settle i u ∉ h) → ∃ v, admits h i v) ∧
  ∀ u, .settle i u ∈ h → (∀ u', .settle i u' ∈ h → u' = u) → ∀ v, admits h i v ↔ Used v ∧ u = some v
/-- Used it, and nobody said otherwise. -/
def Fits (h : List Heard) (i v : Nat) : Prop := .invite i ∈ h ∧ .join i v ∈ h ∧ ((∀ u, .settle i u ∉ h) ∨ .settle i (some v) ∈ h)
/-- Of all who fit, the one with the smallest number. -/
def smallest (h : List Heard) (i v : Nat) : Prop := Fits h i v ∧ ∀ w, Fits h i w → v ≤ w
theorem RIGHTS_23_met : RIGHTS_23 smallest := by
  refine fun h i => ⟨fun k s v => ?_, fun v w a b => Nat.le_antisymm (a.2 w b.1) (b.2 v a.1), fun v a => ⟨a.1.1, a.1.2.1⟩, fun ⟨v, x, y⟩ none => ?_,
    fun u m only v => ⟨fun a => ⟨⟨a.1.1, a.1.2.1⟩, ?_⟩, fun ⟨⟨x, y⟩, e⟩ => ?_⟩⟩
  · simp only [smallest, Fits, s]
  · induction v using Nat.strongRecOn with
    | ind v ih =>
      by_cases c : ∃ w, w < v ∧ .join i w ∈ h
      · obtain ⟨w, lt, j⟩ := c; exact ih w lt j
      · exact ⟨v, ⟨x, y, .inl none⟩, fun w f => Nat.not_lt.mp fun lt => c ⟨w, lt, f.2.1⟩⟩
  · exact a.1.2.2.elim (fun no => absurd m (no u)) fun s => (only _ s).symm
  · subst e
    exact ⟨⟨x, y, .inr m⟩, fun w f => f.2.2.elim (fun no => absurd m (no _)) fun s => by cases only _ s; exact Nat.le_refl _⟩
/-- One goes by who came first. Alice's phone hears of Dana first and Bob's hears of Eve first. The other admits whoever has an invitation. -/
theorem RIGHTS_23_broken : ¬ RIGHTS_23 (fun h i v => .invite i ∈ h ∧ h.findSome? (fun | .join j w => if j = i then some w else none | _ => none) = some v) ∧
    ¬ RIGHTS_23 fun h i v => .invite i ∈ h ∧ .join i v ∈ h :=
  ⟨fun all => by have := ((all [.invite 1, .join 1 5, .join 1 6] 1).1 [.invite 1, .join 1 6, .join 1 5] (by simp [or_comm]) 5).mp (by simp); simp at this,
   fun all => absurd ((all [.invite 1, .join 1 5, .join 1 6] 1).2.1 5 6 (by simp) (by simp)) (by decide)⟩

/-! ## Shutting out and leaving -/

/-- What one device has heard, newest first: that a device was let in, that a device says to shut one out, or that a device says that
    its owner leaves. An agent acting for somebody is a device here too. Whether a device was let in by somebody who may do so is not asked.
    Two devices that heard the same in another order may answer differently here. They agree only by means of the list that a removal
    carries, which is in `Roles`. -/
inductive Say where | letIn (d : Nat) | shut (by_ d : Nat) | leave (by_ : Nat)
/-- Whether someone who heard these still seals what they write to a device. `owner` says whose a device is. -/
abbrev Sealing := (owner : Nat → Nat) → (admin : Nat) → List Say → Nat → Prop
/-- A device that is let in is served, however many others its owner has, unless one of its owner's devices had shut it out or said
    that the owner leaves, or one of the administrator's had shut it out, and that one was served itself at the time. -/
def Welcomes (s : Sealing) (owner : Nat → Nat) (admin : Nat) : Prop := ∀ h d,
  (∀ a v b, h = a ++ .shut v d :: b → owner v = owner d ∨ owner v = admin → ¬ s owner admin b v) →
  (∀ a v b, h = a ++ .leave v :: b → owner v = owner d → ¬ s owner admin b v) → s owner admin (.letIn d :: h) d
/-- The word of one device is enough to shut out another of the same person, and every other device stays as it was,
    the one that spoke included. The word of somebody else's device, unless the administrator's, shuts nobody out.
    Nor does the word of a device that is out already, whoever it belongs to. -/
def RIGHTS_30 (s : Sealing) : Prop := ∀ owner admin, Welcomes s owner admin ∧ ∀ h a b, a ≠ b →
  (s owner admin h a → (owner a = owner b → ¬ s owner admin (.shut a b :: h) b) ∧
    (owner a ≠ owner b → owner a ≠ admin → s owner admin h b → s owner admin (.shut a b :: h) b) ∧
    ∀ d, d ≠ b → (s owner admin (.shut a b :: h) d ↔ s owner admin h d)) ∧
  (¬ s owner admin h a → ∀ d, s owner admin (.shut a b :: h) d ↔ s owner admin h d)
/-- Whoever knows from any one of a person's devices that the person left seals to none of their devices, unless it is
    let in again. Everybody else's devices stay as they were. A device that is out already cannot make its owner leave. -/
def RIGHTS_31 (s : Sealing) : Prop := ∀ owner admin, Welcomes s owner admin ∧ ∀ h a,
  (s owner admin h a → (∀ later d, owner d = owner a → .letIn d ∉ later → ¬ s owner admin (later ++ .leave a :: h) d) ∧
    ∀ d, owner d ≠ owner a → (s owner admin (.leave a :: h) d ↔ s owner admin h d)) ∧
  (¬ s owner admin h a → ∀ d, s owner admin (.leave a :: h) d ↔ s owner admin h d)
/-- Goes through it from the oldest on. A device is listened to only if it is served at that point. -/
def served (owner : Nat → Nat) (admin : Nat) : List Say → Nat → Prop
  | [], _ => False
  | .letIn d :: h, x => x = d ∨ served owner admin h x
  | .shut v d :: h, x => served owner admin h x ∧ ¬ (x = d ∧ served owner admin h v ∧ (owner v = owner d ∨ owner v = admin))
  | .leave v :: h, x => served owner admin h x ∧ ¬ (owner x = owner v ∧ served owner admin h v)
theorem welcomes (owner : Nat → Nat) (admin : Nat) : Welcomes served owner admin := fun _ _ _ _ => .inl rfl
theorem RIGHTS_30_met : RIGHTS_30 served := by
  refine fun owner admin => ⟨welcomes owner admin, fun h a b _ => ⟨fun s => ⟨fun o x => x.2 ⟨rfl, s, .inl o⟩,
    fun o n x => ⟨x, fun e => e.2.2.elim o n⟩, fun d ne => by simp [served, ne]⟩, fun s d => by simp [served, s]⟩⟩
/-- Only the administrator can shut a device out. -/
theorem RIGHTS_30_broken : ¬ RIGHTS_30 fun owner admin h d => .letIn d ∈ h ∧ ∀ v, .shut v d ∈ h → owner v ≠ admin := fun all =>
  (((all (fun _ => 1) 0).2 [.letIn 1, .letIn 2] 1 2 (by decide)).1 (by simp)).1 rfl (by simp)
theorem RIGHTS_31_met : RIGHTS_31 served := by
  refine fun owner admin => ⟨welcomes owner admin, fun h a => ⟨fun s => ⟨fun later d o => ?_, fun d o => by simp [served, o]⟩, fun s d => by simp [served, s]⟩⟩
  induction later with
  | nil => exact fun _ x => x.2 ⟨o, s⟩
  | cons w later ih =>
    intro no x
    have ih := ih fun m => no (by simp [m])
    cases w with
    | letIn e => exact x.elim (fun e => no (by simp [e])) ih
    | _ => exact ih x.1
/-- Stops sealing only to the device that said so. -/
theorem RIGHTS_31_broken : ¬ RIGHTS_31 fun _ _ h d => .letIn d ∈ h ∧ .leave d ∉ h := fun all =>
  (((all (fun _ => 1) 0).2 [.letIn 1, .letIn 2] 1).1 (by simp)).1 [] 2 rfl (by simp) (by simp)
/-- Does what any device says, whether it is out or not. -/
def obeys : Sealing := fun owner admin h d => .letIn d ∈ h ∧
  (∀ v, .shut v d ∈ h → owner v ≠ owner d ∧ owner v ≠ admin) ∧ ∀ v, .leave v ∈ h → owner v ≠ owner d
/-- Alice's laptop, 1, shuts out her stolen phone, 2. The thief then shuts out the laptop with it, or makes her leave. -/
theorem RIGHTS_30_needs_order : ¬ RIGHTS_30 obeys := fun all => by
  have := ((all (fun _ => 1) 0).2 [.shut 1 2, .letIn 1, .letIn 2] 2 1 (by decide)).2 (by simp [obeys]) 1
  simp [obeys] at this
theorem RIGHTS_31_needs_order : ¬ RIGHTS_31 obeys := fun all => by
  have := ((all (fun _ => 1) 0).2 [.shut 1 2, .letIn 1, .letIn 2] 2).2 (by simp [obeys]) 1
  simp [obeys] at this

/-- That a member confirms knowing of somebody's removal, or that a relay says it passed the news on to them. -/
inductive Receipt where | confirms (who gone : Nat) | passedOn (who gone : Nat)
  deriving DecidableEq
/-- Whom a member shares a secret with: the members, and also somebody who was removed, if this member does not know of it. -/
def sharesWith (members : List Nat) (gone : Nat) (knows : Nat → Bool) (w : Nat) : List Nat := if knows w then members else gone :: members
/-- `members` are the others who remain. Whoever removed somebody is shown every one of them who might still share things with that
    person, given what has come back. Nobody else is named, and nobody who confirmed. Assumed: whoever confirms does know. -/
def RIGHTS_35 (unsure : (members : List Nat) → List Receipt → (gone : Nat) → List Nat) : Prop := ∀ members got gone, gone ∉ members →
  (∀ knows, (∀ w, .confirms w gone ∈ got → knows w = true) → ∀ w ∈ members, gone ∈ sharesWith members gone knows w → w ∈ unsure members got gone) ∧
  ∀ w ∈ unsure members got gone, w ∈ members ∧ .confirms w gone ∉ got
theorem RIGHTS_35_met : RIGHTS_35 fun members got gone => members.filter fun w => .confirms w gone ∉ got := by
  refine fun members got gone out => ⟨fun knows ok w m s => List.mem_filter.mpr ⟨m, ?_⟩, fun w m => by simpa using m⟩
  refine decide_eq_true fun c => ?_
  rw [sharesWith, ite_eq_left (ok w c)] at s; exact out s
/-- Takes the relay's word. Mum removes the teenager, 3. The relay says that it told Dad, 2, and did not. -/
theorem RIGHTS_35_broken : ¬ RIGHTS_35 fun members got gone => members.filter fun w => .confirms w gone ∉ got ∧ .passedOn w gone ∉ got := fun all =>
  absurd ((all [2] [.passedOn 2 3] 3 (by decide)).1 (fun _ => false) (by simp) 2 (by simp) (by decide)) (by decide)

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
/-- `shown` is the recovery secret shown with the act, if any. `inside` says whether the device was one of hers when it did this. That is
    taken as given here, and RIGHTS-30 is about how it is known. -/
structure Act where
  by_ : Nat
  inside : Bool := true
  shown : Option Nat := none
  does : Deed
/-- Whether a device is in after these acts, newest first. The account began on device 0 with the secret `first`. -/
abbrev Account := (first : Nat) → List Act → Nat → Prop
/-- A device of hers replaced the secret `s` by another one, and showed `s`. A code found on an old paper replaces nothing by itself. -/
def Replaces (a : Act) (s new : Nat) : Prop := a.inside = true ∧ a.shown = some s ∧ a.does = .replace new
/-- The first secret, or one that properly replaced such a secret. -/
inductive Issued (first : Nat) (h : List Act) : Nat → Prop where
  | first : Issued first h first
  | next (a : Act) (s new : Nat) (m : a ∈ h) (r : Replaces a s new) (old : Issued first h s) : Issued first h new
/-- Issued, and not replaced. If two of her devices each replaced it apart, both new ones are in force, until she replaces one by the other.
    Every new secret is taken to be new. -/
def InForce (first : Nat) (h : List Act) (s : Nat) : Prop := Issued first h s ∧ ∀ a ∈ h, ∀ new, ¬ Replaces a s new
/-- Done by somebody who has no secret of hers that is in force, and who does not use an old one from inside. -/
def Powerless (first : Nat) (h : List Act) (a : Act) : Prop := ∀ s, a.shown = some s → ¬ InForce first h s ∧ (Issued first h s → a.inside = false)
/-- Whoever has a secret that is in force gets a device in, whatever was done before. Which ones are in force does not depend on the order in which
    the replacements arrived. Nothing that other devices do afterwards without a secret of hers puts that device out. Showing no secret, or
    one that is not in force, changes nothing. -/
def JOIN_14 (x : Account) : Prop := ∀ first n h,
  (∀ now, InForce first h now → ∀ later, (∀ a ∈ later, a.by_ ≠ n ∧ Powerless first h a) → x first (later ++ ⟨n, false, some now, .enter⟩ :: h) n) ∧
  ∀ shown, (∀ s, shown = some s → ¬ InForce first h s) → (x first (⟨n, false, shown, .enter⟩ :: h) n ↔ x first h n)
/-- `force` says which secrets work. Coming in with one puts every other device out, until it is let in again. -/
def within (force : Nat → List Act → Nat → Prop) (first : Nat) : List Act → Nat → Prop
  | [], d => d = 0
  | ⟨v, _, shown, .enter⟩ :: h, d => (∃ s, shown = some s ∧ force first h s) ∧ d = v ∨ (¬ ∃ s, shown = some s ∧ force first h s) ∧ within force first h d
  | ⟨v, _, _, .letIn w⟩ :: h, d => within force first h d ∨ d = w ∧ within force first h v
  | ⟨v, _, _, .shut w⟩ :: h, d => within force first h d ∧ ¬ (d = w ∧ within force first h v)
  | ⟨_, _, _, .replace _⟩ :: h, d => within force first h d
theorem powerless_changes_nothing {first : Nat} {h : List Act} (l : List Act) (p : ∀ a ∈ l, Powerless first h a ∨ ∀ s new, ¬ Replaces a s new) (s : Nat) :
    (Issued first (l ++ h) s ↔ Issued first h s) ∧ (InForce first (l ++ h) s ↔ InForce first h s) := by
  have none : ∀ a ∈ l, ∀ s, Issued first h s → ∀ new, ¬ Replaces a s new := fun a m s i new r =>
    (p a m).elim (fun p => by have := (p s r.2.1).2 i; rw [r.1] at this; cases this) fun no => no s new r
  have up : ∀ {s}, Issued first h s → Issued first (l ++ h) s := fun i => by
    induction i with
    | first => exact .first
    | next a s new m r _ ih => exact .next a s new (List.mem_append.mpr (.inr m)) r ih
  have down : ∀ {s}, Issued first (l ++ h) s → Issued first h s := fun i => by
    induction i with
    | first => exact .first
    | next a s new m r _ ih => exact (List.mem_append.mp m).elim (fun m => absurd r (none a m s ih new)) fun m => .next a s new m r ih
  exact ⟨⟨down, up⟩, fun ⟨i, no⟩ => ⟨down i, fun a m => no a (List.mem_append.mpr (.inr m))⟩,
    fun ⟨i, no⟩ => ⟨up i, fun a m => (List.mem_append.mp m).elim (fun m => none a m s i) (no a)⟩⟩
theorem JOIN_14_met : JOIN_14 (within InForce) := by
  refine fun first n h => ⟨fun now good later others => ?_, fun shown no => ?_⟩
  · suffices all : ∀ d, within InForce first (later ++ ⟨n, false, some now, .enter⟩ :: h) d ↔ d = n from (all n).mpr rfl
    induction later with
    | nil => intro d; simp [within, good]
    | cons a later ih =>
      have ih := ih fun a m => others a (by simp [m])
      have ⟨ne, p⟩ := others a (by simp)
      have same := fun s => (powerless_changes_nothing (first := first) (h := h) (later ++ [⟨n, false, some now, .enter⟩]) (fun b m => by
        simp at m; rcases m with m | rfl
        · exact .inl (others b (by simp [m])).2
        · exact .inr fun s new r => by cases r.2.2) s).2
      simp only [List.append_assoc, List.cons_append, List.nil_append] at same
      intro d
      obtain ⟨v, _, shown, deed⟩ := a
      have dead : ¬ ∃ s, shown = some s ∧ InForce first (later ++ ⟨n, false, some now, .enter⟩ :: h) s := fun ⟨s, e, f⟩ => (p s e).1 ((same s).mp f)
      dsimp only at ne
      cases deed <;> simp only [List.cons_append, within, dead, ih, ne] <;> simp
  · have dead : ¬ ∃ s, shown = some s ∧ InForce first h s := fun ⟨s, e, f⟩ => no s e f
    simp [within, dead]
/-- Takes a replacement without the old secret. The thief's phone replaces it, and Alice's code is dead. -/
theorem JOIN_14_broken : ¬ JOIN_14 (within fun first h s => ∀ new, h.findSome? (fun | ⟨_, _, _, .replace r⟩ => some r | _ => none) = new → s = new.getD first) := fun all => by
  have := (all 7 1 [⟨0, true, none, .replace 8⟩]).1 7 ⟨.first, by simp [Replaces]⟩ [] (by simp)
  simp [within] at this
/-- Takes the replacement that arrived last. Alice's phone replaced 7 by 8, her laptop, offline, by 9, and she kept the paper with 9. -/
theorem JOIN_14_needs_both : ¬ JOIN_14 (within fun first h s =>
    s = h.foldr (fun a s => match a.does with | .replace new => if a.shown = some first then new else s | _ => s) first) := fun all => by
  have := (all 7 3 [⟨1, true, some 7, .replace 8⟩, ⟨2, true, some 7, .replace 9⟩]).1 9
    ⟨.next ⟨2, true, some 7, .replace 9⟩ 7 9 (by simp) ⟨rfl, rfl, rfl⟩ .first, by simp [Replaces]⟩ [] (by simp)
  simp [within] at this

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

/-- What a draft is made of: a letter typed at the end, or the last one that shows deleted. -/
inductive Stroke where | type (c : Char) | back
  deriving DecidableEq
def stroke (l : List Char) : Stroke → List Char | .type c => c :: l | .back => l.tail
/-- The letters that show, the last one first. -/
def text (h : List Stroke) : List Char := h.foldl stroke []
/-- Takes away the last letter that shows, and leaves its place. -/
def blank : List (Option Char) → List (Option Char) | [] => [] | some _ :: l => none :: l | none :: l => none :: blank l
/-- The same with the places where a letter was deleted, and nothing about which letter it was. -/
def shape (h : List Stroke) : List (Option Char) := h.foldl (fun l => fun | .type c => some c :: l | .back => blank l) []
/-- Why new readers get an item: a draft is released to them, an item is moved to them, or either was done with its past, on request. -/
inductive Way where | release | move | withPast
/-- `r way h` is what they receive. They always get the text as it is. Any two drafts that end in the same text give the same.
    Any two items that moved give the same if they have the same text and the same places where something was deleted. -/
def SECRET_25 (r : Way → List Stroke → List Stroke) : Prop := (∀ way h, text (r way h) = text h) ∧ (∀ h k, text h = text k → r .release h = r .release k) ∧
  ∀ h k, shape h = shape k → r .move h = r .move k
/-- A deleted letter becomes a space that was typed and deleted. -/
def redone (l : List (Option Char)) : List Stroke := l.reverse.flatMap fun | some c => [.type c] | none => [.type ' ', .back]
theorem redone_text (l : List (Option Char)) : text (redone l) = l.filterMap id := by
  induction l with
  | nil => rfl
  | cons x l ih => cases x <;> simp_all [text, redone, stroke, List.foldl_append]
theorem shape_text (h : List Stroke) : (shape h).filterMap id = text h := by
  have tail : ∀ l : List (Option Char), (blank l).filterMap id = (l.filterMap id).tail := fun l => by
    induction l with | nil => rfl | cons x l ih => cases x <;> simp [blank, ih]
  suffices all : ∀ (s : List (Option Char)) t, s.filterMap id = t →
      (h.foldl (fun l => fun | .type c => some c :: l | .back => blank l) s).filterMap id = h.foldl stroke t from all [] [] rfl
  induction h with
  | nil => exact fun _ _ e => e
  | cons x h ih => intro s t e; cases x <;> exact ih _ _ (by simp [stroke, tail, e])
theorem SECRET_25_met : SECRET_25 fun | .release, h => redone ((text h).map some) | .move, h => redone (shape h) | .withPast, h => h :=
  ⟨fun way h => by cases way <;> simp [redone_text, shape_text], fun h k e => by simp [e], fun h k e => by simp [e]⟩
/-- One hands over the draft as it was typed. The other hands over the letters that show, and a deleted name with the item that moved. -/
theorem SECRET_25_broken : ¬ SECRET_25 (fun _ h => h) ∧ ¬ SECRET_25 fun | .release, h => redone ((text h).map some) | _, h => h :=
  ⟨fun all => absurd (all.2.1 [.type 'B', .back, .type 'x'] [.type 'x'] (by decide)) (by decide),
   fun all => absurd (all.2.2 [.type 'B', .back] [.type 'C', .back] (by decide)) (by decide)⟩

/-- What moving a folder does when more people can read it afterwards. `note` is what the move writes down, made from the items in it that
    the person moving it has seen. `gives` is what the new readers get out of what turns out to be `inside`. `said` holds who said
    of which item that they may have it, and `may` who is entitled to share what. -/
structure Moving (Note : Type) where
  note : (seen : List Item) → Note
  gives : Note → (may : Nat → Nat → Bool) → (said : List (Nat × Item)) → (inside : List Item) → List Item
/-- Seen by whoever moved it, just as it is, or shared by the word of somebody entitled to. -/
def cleared (seen : List Item) (may : Nat → Nat → Bool) (said : List (Nat × Item)) (i : Item) : Bool := seen.contains i || said.any fun s => s.2 == i && may s.1 i.name
/-- The new readers get every item inside that the person moving it had seen, and every one that somebody entitled to share it says they
    may have. What they get is the same whatever else is inside. Assumed: whoever moves it may share what they have seen in it.
    What somebody puts in who knows of the move is left out. -/
def SECRET_37 {Note : Type} (m : Moving Note) : Prop := ∀ seen may said inside, let got := m.gives (m.note seen) may said
  (∀ i ∈ inside, cleared seen may said i = true → i ∈ got inside) ∧
  ∀ other, inside.filter (cleared seen may said) = other.filter (cleared seen may said) → got inside = got other
theorem SECRET_37_met : SECRET_37 ⟨id, fun seen may said inside => inside.filter (cleared seen may said)⟩ :=
  fun _ _ _ _ => ⟨fun _ m c => List.mem_filter.mpr ⟨m, c⟩, fun _ e => e⟩
/-- Writes down only that the folder moved, and gives whatever is in it. Mum had seen the Wi-Fi password, 1. Dad had just put in the bank login, 2. -/
theorem SECRET_37_broken : ¬ SECRET_37 ⟨fun _ => (), fun _ _ _ inside => inside⟩ := fun all =>
  absurd ((all [⟨1, false, 5⟩] (fun _ _ => true) [] [⟨1, false, 5⟩, ⟨2, false, 6⟩]).2 [⟨1, false, 5⟩] (by decide)) (by decide)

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
