/-! Joining, leaving, recovering, and what a newcomer receives. People, devices, items and texts are numbers.
    Each requirement is followed by one version that keeps it and one that does not. Where a removal says what still counts, nothing is taken
    to have been settled before. What was settled is beyond any removal, which is FORGET-25. -/
namespace Ecrdt.Members

/-! ## Managing -/

/-- Written down when the document starts: who manages it, the highest first, who takes over, and after how many days without word from any manager. -/
structure Plan where
  managers : List Nat
  next : Option Nat
  wait : Nat
/-- What is known since: who was removed by somebody else and is not back in (RIGHTS_39 in `Managers`), who left, and whom somebody who had left calls to
    manage, maybe themselves. -/
structure Since where
  removed : List Nat := []
  left : List Nat := []
  calls : List (Nat × Nat) := []
/-- Who manages, given the last day on which somebody who was a manager then was heard from, and today, by a clock the application trusts. -/
abbrev Managing := Plan → Since → (heard today : Nat) → Nat → Prop
/-- Whether the library lets `w` leave at once. If not, it tells them that they are the last who can manage, and asks again. -/
abbrev Leaving := Plan → Since → (heard today : Nat) → (w : Nat) → (told : Bool) → Bool
/-- The managers who are still there. -/
def Plan.here (p : Plan) (s : Since) : List Nat := p.managers.filter fun w => w ∉ s.removed ∧ w ∉ s.left
/-- Named beforehand, still there, and the wait is over. -/
abbrev Takes (p : Plan) (s : Since) (heard today w : Nat) : Prop := p.next = some w ∧ w ∉ s.removed ∧ w ∉ s.left ∧ heard + p.wait < today
/-- All who managed have left, and the highest whom nobody had removed calls `w`. -/
def Called (p : Plan) (s : Since) (w : Nat) : Prop := p.here s = [] ∧ ∃ v, p.managers.find? (· ∉ s.removed) = some v ∧ (v, w) ∈ s.calls
/-- `w` is the only manager who is still there, or has taken over from managers who are silent. -/
abbrev Last (p : Plan) (s : Since) (heard today w : Nat) : Prop := w ∈ p.here s ∧ p.here { s with left := w :: s.left } = [] ∨ Takes p s heard today w
/-- The managers manage as long as one of them was heard from within the wait. As soon as it is over, whoever is named manages too.
    If all managers left, also apart from each other, the highest of them can come back or name somebody. Nobody else ever manages.
    Anyone can leave. Whoever would leave nobody who is known to be able to manage is told so before, and nobody else is. Also the rest of RIGHTS-14.
    The same rule serves for whoever decides or settles. That whoever took over can remove the silent manager is RIGHTS_13 in `Roles`, and
    that a claim needs the word of both is CLAIM_2 there. Left out: whether silent managers still manage once the wait is over, that somebody
    who was called leaves again, what becomes of what whoever took over did once a manager is heard from again, and whether what was heard came
    from the manager or from a thief with a stolen phone. -/
def RIGHTS_15 (m : Managing) (goes : Leaving) : Prop := ∀ p s heard today w,
  (w ∈ p.here s ∧ today ≤ heard + p.wait ∨ Takes p s heard today w ∨ Called p s w → m p s heard today w) ∧
  (m p s heard today w → w ∈ p.here s ∨ Takes p s heard today w ∨ Called p s w) ∧
  goes p s heard today w true = true ∧ (s.calls = [] → (goes p s heard today w false = false ↔ Last p s heard today w))
def takesOver : Managing := fun p s heard today w => w ∈ p.here s ∨ Takes p s heard today w ∨ Called p s w
def tellsTheLast : Leaving := fun p s heard today w told => told || !decide (Last p s heard today w)
theorem RIGHTS_15_met : RIGHTS_15 takesOver tellsTheLast := fun _ _ _ _ _ =>
  ⟨fun x => x.imp And.left id, id, rfl, fun _ => by simp only [tellsTheLast, Bool.false_or, Bool.not_eq_false', decide_eq_true_eq]⟩
/-- Only the managers ever manage. The only one, 1, dies, and 2, whom he named, can never cut off his stolen phone. -/
theorem RIGHTS_15_broken : ¬ RIGHTS_15 (fun p s _ _ w => w ∈ p.here s) tellsTheLast := fun all =>
  absurd ((all ⟨[1], some 2, 30⟩ {} 0 31 2).1 (.inr (.inl (by simp [Takes])))) (by decide)
/-- The plan says 30 days, and 2 takes over a hundred years after that. -/
theorem RIGHTS_15_needs_the_day : ¬ RIGHTS_15 (fun p => takesOver { p with wait := p.wait + 36500 }) tellsTheLast := fun all =>
  absurd ((all ⟨[1], some 2, 30⟩ {} 0 31 2).1 (.inr (.inl (by simp [Takes])))) (by simp [takesOver, Takes, Called, Plan.here])
/-- Goes by the plan as it was first written down. Mallory, 5, was named, and then removed. Alice dies, and Mallory manages. -/
theorem RIGHTS_15_needs_the_plan_now : ¬ RIGHTS_15 (fun p s => takesOver p { s with removed := [] }) tellsTheLast := fun all =>
  absurd ((all ⟨[1], some 5, 30⟩ { removed := [5] } 0 31 5).2.1 (.inr (.inl (by simp [Takes])))) (by simp [Takes, Called, Plan.here])
/-- Asks only whether another manager is left. Alice dies, and Carol, 2, takes over. Then Carol leaves, and nobody tells her that she was the last. -/
theorem RIGHTS_15_needs_a_word : ¬ RIGHTS_15 takesOver fun p s _ _ w told => told || !decide (w ∈ p.here s ∧ p.here { s with left := w :: s.left } = []) :=
  fun all => absurd (((all ⟨[1], some 2, 30⟩ {} 0 31 2).2.2.2 rfl).mpr (.inr (by simp [Takes]))) (by decide)
/-- Alice and Bob are the only managers, and each leaves on the train. Alice tries to come back, and nobody can ever manage again. -/
theorem RIGHTS_15_needs_a_way_back : ¬ RIGHTS_15 (fun p s heard today w => w ∈ p.here s ∨ Takes p s heard today w) tellsTheLast := fun all =>
  absurd ((all ⟨[1, 2], none, 30⟩ { left := [1, 2], calls := [(1, 1)] } 0 0 1).1 (.inr (.inr ⟨by decide, 1, by decide, by simp⟩))) (by simp [Takes, Plan.here])

/-- The first place is handed to somebody. `known` lists what was said from the old place until then. -/
structure Handing where
  to_ : Nat
  known : List Nat
/-- `by_` hands the first place on, and shows their recovery secret with it or not. Everybody named for this confirms a handover. The person named
    to settle says which of several it is. Or `by_` removes somebody, in a statement called `n`. -/
inductive Command where | hand (by_ : Nat) (secret : Bool) (x : Handing) | confirm (x : Handing) | settle (x : Handing) | remove (n by_ who : Nat)
/-- Who stands above everyone, and who is out, if `start` stood there before these. -/
structure Above where
  first : (start : Nat) → List Command → Nat → Prop
  out : (start : Nat) → List Command → Nat → Prop
/-- Who stands first if this handover is the one that counts, or none does. -/
def now (start : Nat) (o : Option Handing) : Nat := (o.map (·.to_)).getD start
/-- Removed by whoever stands first now, or from the old place in a statement that the handover lists. -/
def Thrown (start : Nat) (h : List Command) (o : Option Handing) (w : Nat) : Prop :=
  w ≠ now start o ∧ ∃ n v, .remove n v w ∈ h ∧ (v = now start o ∨ v = start ∧ ∃ y, o = some y ∧ n ∈ y.known)
/-- Handed over with the recovery secret, and confirmed. -/
def Confirmed (start : Nat) (h : List Command) (y : Handing) : Prop := .hand start true y ∈ h ∧ .confirm y ∈ h
/-- Handed over with the recovery secret, and confirmed. Or none is confirmed, there are two, and it is the one that was settled on. -/
def Stands (start : Nat) (h : List Command) (y : Handing) : Prop :=
  Confirmed start h y ∨ (∀ z, ¬ Confirmed start h z) ∧ .hand start true y ∈ h ∧ .settle y ∈ h ∧ ∃ z, z ≠ y ∧ .hand start true z ∈ h
/-- It depends only on what was said, not on the order. Whoever stands first stays there until a handover with their recovery secret is confirmed.
    From then on they never stand first again, whatever anybody says, and a second handover counts for nothing unless it is confirmed too. As long
    as none is confirmed and there are two, the person named to settle can say which one it is. If two are confirmed, or two settled on,
    it is one of these, and every device takes the same. What the old place says and the handover does not list counts for nothing, and whoever
    stood there can be removed like anyone else. In this small case only whoever stands first removes anybody. Handing the place on once more is
    the same case again, with another `start`. Left out: who is named for this, that they really said it, and that whoever stands first now lets
    somebody back in whom the old place had removed. -/
def RIGHTS_34 (x : Above) : Prop := ∀ start h,
  (∀ k, (∀ c, c ∈ h ↔ c ∈ k) → ∀ w, (x.first start h w ↔ x.first start k w) ∧ (x.out start h w ↔ x.out start k w)) ∧
  ∃ o, (∀ y, o = some y → Stands start h y) ∧ (o = none → ∀ y, ¬ Stands start h y) ∧
    ∀ w, (x.first start h w ↔ w = now start o) ∧ (x.out start h w ↔ Thrown start h o w)
open Classical in
/-- One for which this is true, if there is any, and always the same one. -/
noncomputable def pick (P : Handing → Prop) : Option Handing := if c : ∃ y, P y then some c.choose else none
def place : Above := ⟨fun start h w => w = now start (pick (Stands start h)), fun start h w => Thrown start h (pick (Stands start h)) w⟩
theorem RIGHTS_34_met : RIGHTS_34 place := by
  refine fun start h => ⟨fun k s w => ?_, pick (Stands start h), fun y e => ?_, fun e y t => ?_, fun w => ⟨Iff.rfl, Iff.rfl⟩⟩
  · have same : Stands start h = Stands start k := funext fun y => by simp only [Stands, Confirmed, s]
    simp only [place, same, Thrown, s, and_self]
  · unfold pick at e; split at e <;> cases e; rename_i c; exact c.choose_spec
  · unfold pick at e; split at e; cases e; rename_i c; exact c ⟨y, t⟩
/-- Whoever began always stands first. The father, 0, hands over to Alice, 1, and she can never remove him. -/
theorem RIGHTS_34_broken : ¬ RIGHTS_34 { place with first := fun start _ w => w = start } := fun all => by
  obtain ⟨_ | y, some, none, is⟩ := (all 0 [.confirm ⟨1, []⟩, .hand 0 true ⟨1, []⟩]).2
  · exact none rfl ⟨1, []⟩ (.inl (by simp [Confirmed]))
  · have := some y rfl; simp [Stands, Confirmed] at this; subst this; exact absurd ((is 0).1.mp rfl) (by decide)
/-- Goes by the handover it heard of last. The father hands over to Alice on his phone and to his brother on his laptop, and devices follow
    different people for ever. -/
theorem RIGHTS_34_needs_one_answer : ¬ RIGHTS_34 { place with
    first := fun start h w => w = now start (h.findSome? fun | .hand _ true y => some y | _ => none) } := fun all =>
  absurd (((all 0 [.hand 0 true ⟨1, []⟩, .hand 0 true ⟨2, []⟩]).1 [.hand 0 true ⟨2, []⟩, .hand 0 true ⟨1, []⟩] (by simp [or_comm]) 1).1.mp
    (by decide)) (by decide)
/-- Does not ask for the recovery secret. A thief hands Alice's place to Mallory, 5, on her unlocked phone. -/
theorem RIGHTS_34_needs_the_secret : ¬ RIGHTS_34 { place with first := fun _ h w => ∃ y, .confirm y ∈ h ∧ w = y.to_ } := fun all => by
  obtain ⟨_ | y, some, _, is⟩ := (all 0 [.confirm ⟨5, []⟩, .hand 0 false ⟨5, []⟩]).2
  · exact absurd ((is 5).1.mp ⟨⟨5, []⟩, by simp, rfl⟩) (by decide)
  · have := some y rfl; simp [Stands, Confirmed] at this
/-- Counts no handover as soon as two are confirmed. The father had handed over to Alice. Years later he hands over to his brother, 2, Mum
    confirms that as well, and he stands first again himself. -/
theorem RIGHTS_34_needs_a_lasting_answer : ¬ RIGHTS_34 { place with first := fun start h w =>
    let two := ∃ y z, y ≠ z ∧ Confirmed start h y ∧ Confirmed start h z; w = start ∧ two ∨ place.first start h w ∧ ¬ two } := fun all => by
  obtain ⟨_ | y, some, none, is⟩ := (all 0 [.confirm ⟨2, []⟩, .hand 0 true ⟨2, []⟩, .confirm ⟨1, []⟩, .hand 0 true ⟨1, []⟩]).2
  · exact none rfl ⟨1, []⟩ (.inl (by simp [Confirmed]))
  · have e := (is 0).1.mp (.inl ⟨rfl, ⟨1, []⟩, ⟨2, []⟩, by simp, by simp [Confirmed], by simp [Confirmed]⟩)
    have := some y rfl; simp [Stands, Confirmed] at this
    rcases this with (rfl | rfl) | ⟨no, _⟩ <;> first | exact absurd e (by decide) | exact absurd rfl (no _ (.inl rfl)).2
/-- Goes on listening to the old place. Years after he handed over, the father removes Alice's doctor, 3. -/
theorem RIGHTS_34_needs_an_end : ¬ RIGHTS_34 { place with out := fun start h w => place.out start h w ∨ ∃ n, .remove n start w ∈ h } := fun all => by
  obtain ⟨_ | y, some, none, is⟩ := (all 0 [.remove 7 0 3, .confirm ⟨1, []⟩, .hand 0 true ⟨1, []⟩]).2
  · exact none rfl ⟨1, []⟩ (.inl (by simp [Confirmed]))
  · have := some y rfl; simp [Stands, Confirmed] at this; subst this
    have := (is 3).2.mp (.inr ⟨7, by simp⟩); simp [Thrown, now] at this

/-- Why something that somebody did cannot be taken back any more: the result was called final, the erasure is finished, a closing lists it,
    somebody whom the rules name said that it is settled, or it is a deletion too old to be undone. -/
inductive Lasting where | final | erased | closed | settled | tooOld
/-- Something that `by_` did. It may have given somebody their place. -/
structure Deed where
  by_ : Nat
  gives : Option Nat := none
  lasting : Option Lasting := none
/-- This gave `v` their place, or gave it to somebody from whom it came to `v`. -/
inductive Gave (h : List Deed) (v : Nat) : Deed → Prop where
  | place (d : Deed) (m : d ∈ h) (g : d.gives = some v) : Gave h v d
  | before (d b : Deed) (m : d ∈ h) (g : d.gives = some b.by_) (r : Gave h v b) : Gave h v d
/-- `goes h v w d` says that the removal itself takes `d` out, when `v` removes `w` with all that they did. That is everything `w` did except what
    cannot be taken back, and that by which `v` came to the place from which they do this. Left out: what others did that needs something
    of this, which is with RIGHTS-9, how anyone knows what cannot be taken back, and that somebody can choose that less goes, which is with RIGHTS-33. -/
def RIGHTS_37 (goes : List Deed → (by_ who : Nat) → Deed → Prop) : Prop := ∀ h v w d,
  goes h v w d ↔ d ∈ h ∧ d.by_ = w ∧ d.lasting = none ∧ ¬ Gave h v d
theorem RIGHTS_37_met : RIGHTS_37 fun h v w d => d ∈ h ∧ d.by_ = w ∧ d.lasting = none ∧ ¬ Gave h v d := fun _ _ _ _ => Iff.rfl
/-- The father, 0, handed over to Alice, 1. She removes him with all he did, the handover goes with it, and he stands first again. -/
theorem RIGHTS_37_broken : ¬ RIGHTS_37 fun h _ w d => d ∈ h ∧ d.by_ = w ∧ d.lasting = none := fun all =>
  ((all [⟨0, some 1, none⟩] 1 0 ⟨0, some 1, none⟩).mp (by simp)).2.2.2 (.place _ (by simp) rfl)
/-- Keeps only what gave her the place directly. The grandfather, 0, had handed it to the father, 1, and he to Alice, 2. She removes the
    grandfather with all he did, and the father never had anything to hand on. -/
theorem RIGHTS_37_needs_the_whole_way : ¬ RIGHTS_37 fun h v w d => d ∈ h ∧ d.by_ = w ∧ d.lasting = none ∧ d.gives ≠ some v := fun all =>
  ((all [⟨0, some 1, none⟩, ⟨1, some 2, none⟩] 2 0 ⟨0, some 1, none⟩).mp (by simp)).2.2.2
    (.before _ ⟨1, some 2, none⟩ (by simp) rfl (.place _ (by simp) rfl))
/-- Forgets that the accounts were closed. In March Mallory, 5, is thrown out with all he did, and the agreed total changes. -/
theorem RIGHTS_37_needs_the_closing : ¬ RIGHTS_37 fun h v w d => d ∈ h ∧ d.by_ = w ∧ (d.lasting = none ∨ d.lasting = some .closed) ∧ ¬ Gave h v d := fun all => by
  have := (all [⟨5, none, some .closed⟩] 0 5 ⟨5, none, some .closed⟩).mp ⟨by simp, rfl, .inr rfl, fun g => by cases g <;> simp_all⟩
  simp at this

/-- What has been decided so far about each person or device: that they are to be out, that they are to be in, or nothing yet. -/
inductive Fate where | goes | stays | undecided
  deriving DecidableEq
/-- What somebody did earlier: let a person or device in, or removed one. -/
inductive Did where | letIn (by_ who : Nat) | remove (by_ who : Nat)
def Did.by_ : Did → Nat | .letIn v _ | .remove v _ => v
def Did.who : Did → Nat | .letIn _ w | .remove _ w => w
/-- Asked to remove somebody, the library first shows what they did that has to be decided on, or does it, and `does` is what that means for each. -/
inductive Reply where | first (ask : List Did) | done (does : Nat → Fate)
/-- The removal is done only when something was decided about everyone let in or removed by anyone who goes. It does just what was decided, and
    changes nothing for anybody else. Until then the library shows all of these, each as what it was, about whom nothing was decided. It can show
    only what the remover's device knows of. What turns up later is with RIGHTS_18 in `Roles`. -/
def RIGHTS_19 (remove : List Did → (Nat → Fate) → Reply) : Prop := ∀ h fate, match remove h fate with
  | .first ask => ask ≠ [] ∧ ∀ d, d ∈ ask ↔ d ∈ h ∧ fate d.by_ = .goes ∧ fate d.who = .undecided
  | .done does => (∀ d ∈ h, fate d.by_ = .goes → fate d.who ≠ .undecided) ∧ does = fate
def unsettled (h : List Did) (fate : Nat → Fate) : List Did := h.filter fun d => fate d.by_ = .goes ∧ fate d.who = .undecided
theorem RIGHTS_19_met : RIGHTS_19 fun h fate => if unsettled h fate = [] then .done fate else .first (unsettled h fate) := by
  intro h fate
  by_cases c : unsettled h fate = []
  · simp only [ite_eq_left c]
    exact ⟨fun d m g u => List.ne_nil_of_mem (List.mem_filter.mpr ⟨m, decide_eq_true ⟨g, u⟩⟩) c, trivial⟩
  · simp only [ite_eq_right c]; exact ⟨c, fun d => by simp [unsettled]⟩
/-- Shows whom the manager 1 had let in, and never mentions the thief, 2, whom he had thrown out. -/
theorem RIGHTS_19_broken : ¬ RIGHTS_19 fun h fate =>
    let ask := unsettled (h.filter fun | .letIn _ _ => true | .remove _ _ => false) fate
    if ask = [] then .done fate else .first ask := fun all =>
  (all [.remove 1 2] fun w => if w = 1 then .goes else .undecided).1 (.remove 1 2) (by simp) rfl rfl
/-- Lets everybody in who is not to go. Carol, who stays, had thrown out a thief, 2. Alice removes Bob, 1, and the thief is a member again. -/
theorem RIGHTS_19_needs_the_others : ¬ RIGHTS_19 fun h fate =>
    if unsettled h fate = [] then .done fun w => if fate w = .goes then .goes else .stays else .first (unsettled h fate) := fun all => by
  have := congrFun (all [] fun w => if w = 1 then .goes else .undecided).2 2; simp at this

/-! ## Being let in -/

/-- Signed by `by_`: a wish to have somebody in, or a word that somebody agrees. -/
inductive Wish where | add (by_ who : Nat) | agree (by_ who : Nat)
def asked (h : List Wish) (w : Nat) : Prop := ∃ v, .add v w ∈ h
/-- `sees h r w` says that `r`, who knows `h`, sees that `w` is a member or, if they are the same person, that they were asked.
    `seals h w` says that new content is sealed to `w`.
    When agreement is required, new content is sealed to a person as soon as they were asked and have agreed in their own name, and not before. Until
    then nobody else sees them, and only the person sees that they were asked. Also SECRET-26. Whether whoever asked may do so is left to RIGHTS-20. -/
def RIGHTS_22 (sees : List Wish → Nat → Nat → Prop) (seals : List Wish → Nat → Prop) : Prop := ∀ h w,
  (seals h w ↔ asked h w ∧ .agree w w ∈ h) ∧ ∀ r, sees h r w ↔ asked h w ∧ (r = w ∨ .agree w w ∈ h)
theorem RIGHTS_22_met : RIGHTS_22 (fun h r w => asked h w ∧ (r = w ∨ .agree w w ∈ h)) fun h w => asked h w ∧ .agree w w ∈ h := fun _ _ => ⟨Iff.rfl, fun _ => Iff.rfl⟩
/-- One lists whoever was added. The other waits before it lists them, and seals to them at once. -/
theorem RIGHTS_22_broken : (∀ seals, ¬ RIGHTS_22 (fun h _ w => asked h w) seals) ∧ ∀ sees, ¬ RIGHTS_22 sees asked :=
  ⟨fun _ all => by have := (((all [.add 1 2] 2).2 3).mp ⟨1, by simp⟩).2; simp at this,
   fun _ all => by have := ((all [.add 1 2] 2).1.mp ⟨1, by simp⟩).2; simp at this⟩
/-- Asks for the agreement and forgets the invitation. Mallory, 5, signs "I agree", and everything written from then on is sealed to her. -/
theorem RIGHTS_22_needs_an_invitation (sees) : ¬ RIGHTS_22 sees fun h w => .agree w w ∈ h := fun all => by
  obtain ⟨⟨_, m⟩, _⟩ := (all [.agree 5 5] 5).1.mp (by simp); simp at m

/-- What a device has heard about numbered invitations. One was issued. Somebody uses it. Somebody entitled says who used it. Or somebody entitled withdraws
    it and lists in `known` who was let in by it as far as they knew, as the list in a removal says what still counts. -/
inductive Heard where | invite (i : Nat) | join (i who : Nat) | used (i who : Nat) | withdraw (i : Nat) (known : List Nat)
/-- Used it, and is on the list of everybody who withdrew it. And nobody has said who used it, or somebody has said that it was this one. -/
def Fits (h : List Heard) (i v : Nat) : Prop :=
  .invite i ∈ h ∧ .join i v ∈ h ∧ (∀ known, .withdraw i known ∈ h → v ∈ known) ∧ ((∀ u, .used i u ∉ h) ∨ .used i v ∈ h)
/-- `admits h i v` says that `v` is let in by invitation `i`. It depends only on what was heard, not on the order, so two devices that heard the
    same admit the same person, and no invitation ever admits two. Once it was withdrawn, it admits nobody whom that does not
    list. So whoever is in stays in if whoever withdraws it knows and lists them (`stays_in`). If one person withdraws it without having heard who used it,
    and another writes that down, nobody is in, because an ending prevails over what it did not know of (RIGHTS_39 in `Managers`). That person can still be
    let in by name.
    Once somebody entitled has said who used an invitation, it admits that one and nobody else. Before that, if it was used, one of those who used it is
    in, and that can still change when another use arrives. So `writes h i v` says that every device of somebody entitled that knows of a use and of no
    word about it writes down at once who is in. Others can see from this that the device could be reached, which SECRET-36 lets happen if it is
    listed beforehand. If two people entitled name different people, one of these is in. Who is entitled is left out. For withdrawing it is whoever made
    the invitation, or somebody above them. -/
def RIGHTS_23 (admits writes : List Heard → Nat → Nat → Prop) : Prop := ∀ h i,
  (∀ k, (∀ x, x ∈ h ↔ x ∈ k) → ∀ v, admits h i v ↔ admits k i v) ∧ (∀ v w, admits h i v → admits h i w → v = w) ∧ (∀ v, admits h i v → Fits h i v) ∧
  ((∃ v, Fits h i v) → ∃ v, admits h i v) ∧ ∀ v, writes h i v ↔ admits h i v ∧ ∀ u, .used i u ∉ h
/-- Of all who fit, the one with the smallest number. -/
def smallest (h : List Heard) (i v : Nat) : Prop := Fits h i v ∧ ∀ w, Fits h i w → v ≤ w
theorem RIGHTS_23_met : RIGHTS_23 smallest fun h i v => smallest h i v ∧ ∀ u, .used i u ∉ h := by
  refine fun h i => ⟨fun k s v => by simp only [smallest, Fits, s], fun v w a b => Nat.le_antisymm (a.2 w b.1) (b.2 v a.1), fun v a => a.1, fun ⟨v, f⟩ => ?_,
    fun _ => Iff.rfl⟩
  induction v using Nat.strongRecOn with
  | ind v ih =>
    by_cases c : ∃ w, w < v ∧ Fits h i w
    · obtain ⟨w, lt, f⟩ := c; exact ih w lt f
    · exact ⟨v, f, fun w f => Nat.not_lt.mp fun lt => c ⟨w, lt, f⟩⟩
theorem stays_in {admits writes} (all : RIGHTS_23 admits writes) {h i v} (a : admits h i v) : admits (.withdraw i [v] :: h) i v := by
  obtain ⟨x, y, z, u⟩ := (all h i).2.2.1 v a
  have ⟨w, b⟩ := (all (.withdraw i [v] :: h) i).2.2.2.1 ⟨v, .tail _ x, .tail _ y, fun k m => by simp at m; exact m.elim (by simp [·]) (z k), by simpa using u⟩
  have : w = v := by simpa using ((all _ i).2.2.1 w b).2.2.1 [v] (.head _)
  exact this ▸ b
/-- One goes by who came first. Alice's phone hears of Dana first and Bob's hears of Eve first. The other admits whoever has an invitation. -/
theorem RIGHTS_23_broken (writes) :
    ¬ RIGHTS_23 (fun h i v => .invite i ∈ h ∧ h.findSome? (fun | .join j w => if j = i then some w else none | _ => none) = some v) writes ∧
    ¬ RIGHTS_23 (fun h i v => .invite i ∈ h ∧ .join i v ∈ h) writes :=
  ⟨fun all => by have := ((all [.invite 1, .join 1 5, .join 1 6] 1).1 [.invite 1, .join 1 6, .join 1 5] (by simp [or_comm]) 5).mp (by simp); simp at this,
   fun all => absurd ((all [.invite 1, .join 1 5, .join 1 6] 1).2.1 5 6 (by simp) (by simp)) (by decide)⟩
/-- Leaves it open. Dana, 6, uses the invitation and is in. A year later a stranger, 5, finds it in the old chat, is in, and Dana is out. -/
theorem RIGHTS_23_needs_a_word : ¬ RIGHTS_23 smallest fun _ _ _ => False := fun all =>
  ((all [.invite 1, .join 1 6] 1).2.2.2.2 6).mpr
    ⟨⟨⟨by simp, by simp, by simp, .inl (by simp)⟩, fun w f => by have := f.2.1; simp at this; omega⟩, by simp⟩
/-- Holds on to whoever was written down. Alice hears that her invitation is in an open chat, and withdraws it. A stranger, 5, had used it a minute
    before, and Bob's phone had written that down by itself. The stranger is in, and Alice's screen says that the invitation is dead. -/
theorem RIGHTS_23_needs_the_withdrawal (writes) : ¬ RIGHTS_23 (fun h i v => .used i v ∈ h ∨ smallest h i v) writes := fun all => by
  have := ((all [.invite 1, .join 1 5, .used 1 5, .withdraw 1 []] 1).2.2.1 5 (.inl (by simp))).2.2.1 []; simp at this
/-- Ends it for everybody. Dana, 6, has been in for a year. Alice, who knows that, withdraws the old invitation, so that nobody else can use it, and Dana
    is out. -/
theorem RIGHTS_23_needs_the_list (writes) : ¬ RIGHTS_23 (fun h i v => smallest h i v ∧ ∀ known, .withdraw i known ∉ h) writes := fun all => by
  have ⟨_, a⟩ := (all [.invite 1, .join 1 6, .used 1 6, .withdraw 1 [6]] 1).2.2.2.1 ⟨6, by simp, by simp, by simp, .inr (by simp)⟩
  exact a.2 [6] (by simp)

/-! ## Shutting out and leaving -/

/-- What somebody's devices say. An agent acting for somebody is a device here too. A device or a person that is let in again has a new number, which
    nobody gives by accident, so nobody has to name what had ended before (RIGHTS_39 in `Managers`). A device has a greater one than the device that let it
    in. `start e d`: the owner of `d` begins on it for the `e`-th time. The first time somebody entitled had let that person in, and each later time the
    person shows their recovery secret there. Everything else that a device says has a name, `n`, which stands for one statement, and says, as `e`, which
    beginning was the last that it knew of. `known` lists what the device that is shut out had said and that still counts. `secret` says that the recovery
    secret was shown with it. -/
inductive Say where
  | start (e d : Nat)
  | letIn (e n by_ d : Nat)
  | shut (e n by_ d : Nat) (known : List Nat)
  | leave (e n by_ : Nat) (secret : Bool)
def Say.by_ : Say → Nat | .start _ v | .letIn _ _ v _ | .shut _ _ v _ _ | .leave _ _ v _ => v
def Say.time : Say → Nat | .start e _ | .letIn e _ _ _ | .shut e _ _ _ _ | .leave e _ _ _ => e
/-- Whether someone who heard these still seals what they write to a device. `owner` says whose a device is, or claims to be. -/
abbrev Sealing := (owner : Nat → Nat) → List Say → Nat → Prop
/-- The owner of `d` began for the `e`-th time, and not again since. -/
def Now (owner : Nat → Nat) (h : List Say) (d e : Nat) : Prop :=
  (∃ v, owner v = owner d ∧ .start e v ∈ h) ∧ ∀ e' v, owner v = owner d → .start e' v ∈ h → e' ≤ e
/-- What `v`, a device of the same person, says under the name `a` is against what `d` says under the name `n`, or, if `n` is `none`, against `d` being in.
    It shuts out `d` and does not list `n`, or it says that their owner leaves. -/
def Against (owner : Nat → Nat) (h : List Say) (e v a d : Nat) (n : Option Nat) : Prop :=
  owner v = owner d ∧ ((∃ k, .shut e a v d k ∈ h ∧ n ∉ k.map some) ∨ ∃ s, .leave e a v s ∈ h)
/-- The owner began on `d`, or one of the owner's own devices that came in like this let it in, and all that this needs is `ok`. -/
inductive CameIn (owner : Nat → Nat) (h : List Say) (e : Nat) (ok : Nat → Option Nat → Prop) : Nat → Option Nat → Prop where
  | start (d n) (m : .start e d ∈ h) (y : ok d n) : CameIn owner h e ok d n
  | letIn (v a d n) (m : .letIn e a v d ∈ h) (o : owner v = owner d) (lt : v < d) (w : CameIn owner h e ok v (some a)) (y : ok d n) : CameIn owner h e ok d n
/-- It came in like this, and nothing is said against it nor against any statement that it came in by. -/
abbrev Clear (owner : Nat → Nat) (h : List Say) (e : Nat) : Nat → Option Nat → Prop := CameIn owner h e fun d n => ∀ v a, ¬ Against owner h e v a d n
/-- What the next two and JOIN_14 have in common. The answer depends only on what was said, not on the order. Nothing is sealed to a device unless its owner
    began on it, or let it in from one of their own devices. That is the half of RIGHTS-20 about devices. As long as none of the owner's own
    devices says otherwise, it is in, whatever anybody else's say. That holds also if the device that let it in was shut out since, by itself or by
    another, and this is on the list. Whatever else a device says that is out changes nothing: it lets nobody in, shuts nobody out and makes nobody
    leave, except as RIGHTS_30 says about the one that shut it out. `void` stands for any such statements: each has something against it that
    nothing is said against, or comes from a device that nobody let in but by such statements. -/
def Welcomes (s : Sealing) (owner : Nat → Nat) (h : List Say) : Prop :=
  (∀ k, (∀ x, x ∈ h ↔ x ∈ k) → ∀ d, s owner h d ↔ s owner k d) ∧
  (∀ d, s owner h d → ∃ e, Now owner h d e ∧ CameIn owner h e (fun _ _ => True) d none) ∧
  (∀ e d, Now owner h d e → Clear owner h e d none → (∀ e' n v, owner v = owner d → .leave e' n v true ∉ h) → s owner h d) ∧
  ∀ e g a x, (x = .leave e a g false ∨ ∃ b, x = .letIn e a g b ∨ ∃ k, x = .shut e a g b k) → Now owner h g e →
    ∀ void : Nat → Option Nat → Prop, void g (some a) →
    (∀ d n, void d n → (∃ v b, Against owner h e v b d n ∧ Clear owner (x :: h) e v (some b)) ∨
      .start e d ∉ h ∧ ∀ v b, .letIn e b v d ∈ x :: h → owner v = owner d → v < d → void v (some b)) →
    ∀ d, s owner (x :: h) d ↔ s owner h d
/-- The word of one device that is in is enough to shut out another of the same person, and so is one that still counts because it was listed. Whoever
    says it stays in, by the third part of `Welcomes`, also if the other one had let it in. The list has to say so, and RIGHTS_19 is about how that
    list is made. If two that are in shut each other out apart, both are out, until the person begins again with the recovery secret. Then everything
    said before is over, and what is in is the device on which they begin and what it lets in. A device that was shut out can do the same to the one
    that shut it out, because nobody can tell whether it had heard. Left out: that somebody else removes the person, which is in `Roles`, three or
    more devices that shut each other out in a circle, and that an agent may be allowed less than a device. -/
def RIGHTS_30 (s : Sealing) : Prop := ∀ owner h, Welcomes s owner h ∧ ∀ e a b, Now owner h a e → owner a = owner b →
  (∀ n k, s owner h a ∨ Clear owner h e a (some n) → .shut e n a b k ∈ h → ¬ s owner h b) ∧
  ∀ n m k l, s owner h a → s owner h b → n ∉ l → m ∉ k → let both := .shut e n a b k :: .shut e m b a l :: h; ¬ s owner both a ∧ ¬ s owner both b
/-- If a device that is in says that its owner leaves, whoever knows it seals to none of that person's devices, whatever else is said, until the person
    begins again with the recovery secret. That holds also if another of their devices had shut it out apart from this. So a thief with one device can
    do it to them, but not for good. If the secret was shown with it, it is for good, and the person has to be let in again like anybody else, or
    comes back as RIGHTS_15 says. Everybody else's devices stay in, by the third part of `Welcomes`. Left out: whether what they did goes with them. -/
def RIGHTS_31 (s : Sealing) : Prop := ∀ owner h, Welcomes s owner h ∧ (∀ e n v secret, Now owner h v e → s owner h v →
    ∀ later, (∀ e' d, owner d = owner v → .start e' d ∉ later) → ∀ d, owner d = owner v → ¬ s owner (later ++ .leave e n v secret :: h) d) ∧
  ∀ e n v d, .leave e n v true ∈ h → owner v = owner d → ¬ s owner h d
/-- What follows: that what `d` says under the name `n` counts (`true`), or that it does not. For `none`, that `d` is in, or that it is out.
    It counts if the owner began on `d`, or a statement that counts let `d` in, and nothing that is against it counts. It does not count if something
    against it does, or if nothing that counts let `d` in. About two that shut each other out nothing follows, and then nothing is sealed to them. -/
inductive Sure (owner : Nat → Nat) (h : List Say) (e : Nat) : Bool → Nat → Option Nat → Prop where
  | start (d n) (m : .start e d ∈ h) (no : ∀ v a, Against owner h e v a d n → Sure owner h e false v (some a)) : Sure owner h e true d n
  | letIn (v a d n) (m : .letIn e a v d ∈ h) (o : owner v = owner d) (lt : v < d) (c : Sure owner h e true v (some a))
      (no : ∀ v a, Against owner h e v a d n → Sure owner h e false v (some a)) : Sure owner h e true d n
  | shut (v a d n) (w : Against owner h e v a d n) (c : Sure owner h e true v (some a)) : Sure owner h e false d n
  | never (d n) (no : .start e d ∉ h) (all : ∀ v a, .letIn e a v d ∈ h → owner v = owner d → v < d → Sure owner h e false v (some a)) : Sure owner h e false d n
def served : Sealing := fun owner h d => (∃ e, Now owner h d e ∧ Sure owner h e true d none) ∧ ∀ e n v, owner v = owner d → .leave e n v true ∉ h
theorem Sure.one {owner h e b d n} (x : Sure owner h e b d n) : ¬ Sure owner h e (!b) d n := by
  induction x with
  | start d n m _ ih => intro y; cases y with
    | shut v a _ _ w c => exact ih v a w c
    | never _ _ no => exact no m
  | letIn v a d n m o lt _ _ ic ih => intro y; cases y with
    | shut v a _ _ w c => exact ih v a w c
    | never _ _ _ all => exact ic (all v a m o lt)
  | shut v a d n w _ ih => intro y; cases y with
    | start _ _ _ no => exact ih (no v a w)
    | letIn _ _ _ _ _ _ _ _ no => exact ih (no v a w)
  | never d n no _ ih => intro y; cases y with
    | start _ _ m => exact no m
    | letIn v a _ _ m o lt c => exact ih v a m o lt c
/-- The same follows from two lists that differ only in statements that do not count. -/
theorem Sure.move {owner h k e} (a : ∀ d, .start e d ∈ h ↔ .start e d ∈ k)
    (b : ∀ v a d, .letIn e a v d ∈ h → .letIn e a v d ∈ k ∨ Sure owner h e false v (some a))
    (b' : ∀ v a d, .letIn e a v d ∈ k → .letIn e a v d ∈ h ∨ Sure owner k e false v (some a))
    (c : ∀ v a d n, Against owner h e v a d n → Against owner k e v a d n ∨ Sure owner h e false v (some a))
    (c' : ∀ v a d n, Against owner k e v a d n → Against owner h e v a d n ∨ Sure owner k e false v (some a)) {β d n} (x : Sure owner h e β d n) :
    Sure owner k e β d n := by
  induction x with
  | start d n m _ ih => exact .start d n ((a d).mp m) fun v j w => (c' v j d n w).elim (ih v j) id
  | letIn v j d n m o lt x _ ic ih =>
    exact .letIn v j d n ((b v j d m).resolve_right fun y => x.one y) o lt ic fun v j w => (c' v j d n w).elim (ih v j) id
  | shut v j d n w x ih => exact .shut v j d n ((c v j d n w).resolve_right fun y => x.one y) ih
  | never d n no _ ih => exact .never d n (fun m => no ((a d).mpr m)) fun v j m o lt => (b' v j d m).elim (ih v j · o lt) id
theorem Clear.sure {owner h e d n} (x : Clear owner h e d n) : Sure owner h e true d n := by
  induction x with
  | start d n m no => exact .start d n m fun v a w => absurd w (no v a)
  | letIn v a d n m o lt _ no ih => exact .letIn v a d n m o lt ih fun v a w => absurd w (no v a)
/-- Whatever a device that is in says counts. -/
theorem Sure.says {owner h e d} (x : Sure owner h e true d none) (n : Option Nat) : Sure owner h e true d n := by
  have weak : ∀ {v a}, Against owner h e v a d n → Against owner h e v a d none := fun w => ⟨w.1, w.2.imp (fun ⟨k, m, _⟩ => ⟨k, m, by simp⟩) id⟩
  cases x with
  | start _ _ m no => exact .start d n m fun v a w => no v a (weak w)
  | letIn v a _ _ m o lt c no => exact .letIn v a d n m o lt c fun v a w => no v a (weak w)
theorem Now.same {owner h k d e} (s : ∀ e d, .start e d ∈ h ↔ .start e d ∈ k) : Now owner h d e ↔ Now owner k d e := by simp only [Now, s]
theorem served.sure {owner h d v e} (n : Now owner h d e) (o : owner v = owner d) (x : served owner h v) : Sure owner h e true v none := by
  obtain ⟨⟨e', ⟨⟨b, ob, mb⟩, l'⟩, x⟩, _⟩ := x; obtain ⟨⟨a, oa, ma⟩, l⟩ := n
  cases Nat.le_antisymm (l' e a (oa.trans o.symm) ma) (l e' b (ob.trans o) mb); exact x
theorem Sure.way {owner h e β d n} (x : Sure owner h e β d n) : β = true → CameIn owner h e (fun _ _ => True) d n := by
  induction x with
  | start d n m => exact fun _ => .start d n m trivial
  | letIn v a d n m o lt _ _ ic => exact fun _ => .letIn v a d n m o lt (ic rfl) trivial
  | shut | never => exact fun e => by cases e
theorem welcomes (owner : Nat → Nat) (h : List Say) : Welcomes served owner h := by
  refine ⟨fun k s d => ?_, fun d ⟨⟨e, n, x⟩, _⟩ => ⟨e, n, x.way rfl⟩, fun e d n c no => ⟨⟨e, n, c.sure⟩, no⟩, fun e g a x is n void vg all d => ?_⟩
  · have go : ∀ {h k : List Say}, (∀ x, x ∈ h ↔ x ∈ k) → served owner h d → served owner k d := fun s ⟨⟨e, n, x⟩, no⟩ =>
      ⟨⟨e, (Now.same fun _ _ => s _).mp n, x.move (fun _ => s _) (fun _ _ _ m => .inl ((s _).mp m)) (fun _ _ _ m => .inl ((s _).mpr m))
        (fun _ _ _ _ w => .inl (by simpa only [Against, s] using w)) fun _ _ _ _ w => .inl (by simpa only [Against, s] using w)⟩,
        fun e n v o m => no e n v o ((s _).mpr m)⟩
    exact ⟨go s, go fun x => (s x).symm⟩
  · have starts : ∀ e d, .start e d ∈ x :: h ↔ .start e d ∈ h := by rcases is with rfl | ⟨_, rfl | ⟨_, rfl⟩⟩ <;> simp
    have good : ∀ e n v, .leave e n v true ∈ x :: h ↔ .leave e n v true ∈ h := by rcases is with rfl | ⟨_, rfl | ⟨_, rfl⟩⟩ <;> simp
    have lets : ∀ {e' v b d}, .letIn e' b v d ∈ x :: h → .letIn e' b v d ∈ h ∨ e' = e ∧ v = g ∧ b = a := by rcases is with rfl | ⟨_, rfl | ⟨_, rfl⟩⟩ <;> simp <;> grind
    have up : ∀ {e' v b d n}, Against owner h e' v b d n → Against owner (x :: h) e' v b d n :=
      fun w => ⟨w.1, w.2.imp (fun ⟨k, m, i⟩ => ⟨k, .tail _ m, i⟩) fun ⟨g, m⟩ => ⟨g, .tail _ m⟩⟩
    have down : ∀ {e' v b d n}, Against owner (x :: h) e' v b d n → Against owner h e' v b d n ∨ e' = e ∧ v = g ∧ b = a := by
      rintro e' v b d n ⟨o, m⟩; rcases is with rfl | ⟨_, rfl | ⟨_, rfl⟩⟩ <;> simp [Against, o] at m ⊢ <;> grind
    have not : ∀ d n, void d n → ¬ Clear owner (x :: h) e d n := fun d => by
      induction d using Nat.strongRecOn with
      | ind d ih =>
        intro n vd c
        rcases all d n vd with ⟨v, b, w, _⟩ | ⟨no, each⟩
        · cases c with | start _ _ _ y => exact y v b (up w) | letIn _ _ _ _ _ _ _ _ y => exact y v b (up w)
        · cases c with | start _ _ m => exact no ((starts _ _).mp m) | letIn v b _ _ m o lt c => exact ih v lt _ (each v b m o lt) c
    have less : ∀ {d n}, Clear owner (x :: h) e d n → Clear owner h e d n := fun c => by
      induction c with
      | start d n m no => exact .start d n ((starts _ _).mp m) fun v a w => no v a (up w)
      | letIn v b d n m o lt c no ih =>
        exact .letIn v b d n ((lets m).resolve_right fun ⟨_, i, j⟩ => not g (some a) vg (i ▸ j ▸ c)) o lt ih fun v a w => no v a (up w)
    have dead : ∀ d n, void d n → Sure owner h e false d n ∧ Sure owner (x :: h) e false d n := fun d => by
      induction d using Nat.strongRecOn with
      | ind d ih =>
        intro n vd
        rcases all d n vd with ⟨v, b, w, c⟩ | ⟨no, each⟩
        · exact ⟨.shut v b d n w (less c).sure, .shut v b d n (up w) c.sure⟩
        · exact ⟨.never d n no fun v b m o lt => (ih v lt _ (each v b (.tail _ m) o lt)).1,
            .never d n (by rwa [starts]) fun v b m o lt => (ih v lt _ (each v b m o lt)).2⟩
    have go := dead g (some a) vg
    simp only [served, Now.same starts, good]
    refine and_congr (exists_congr fun e' => and_congr Iff.rfl ⟨fun y => ?_, fun y => ?_⟩) Iff.rfl
    · exact y.move (starts e') (fun v b d m => (lets m).imp id fun ⟨i, j, l⟩ => by subst i j l; exact go.2) (fun _ _ _ m => .inl (.tail _ m))
        (fun v b d n w => (down w).imp id fun ⟨i, j, l⟩ => by subst i j l; exact go.2) fun _ _ _ _ w => .inl (up w)
    · exact y.move (fun d => (starts e' d).symm) (fun _ _ _ m => .inl (.tail _ m)) (fun v b d m => (lets m).imp id fun ⟨i, j, l⟩ => by subst i j l; exact go.2)
        (fun _ _ _ _ w => .inl (up w)) fun v b d n w => (down w).imp id fun ⟨i, j, l⟩ => by subst i j l; exact go.2
theorem RIGHTS_30_met : RIGHTS_30 served := by
  refine fun owner h => ⟨welcomes owner h, fun e a b now o => ⟨fun n k c m ib => ?_, fun n m k l ia ib nl mk => ?_⟩⟩
  · exact (Sure.shut a n b none ⟨o, .inl ⟨k, m, by simp⟩⟩ (c.elim (fun ia => (ia.sure now rfl).says _) Clear.sure)).one (ib.sure now o.symm)
  · intro both
    have ia := ia.sure now rfl; have ib := ib.sure now o.symm
    have now' : Now owner both a e := (Now.same (by simp [both])).mp now
    have wa : ∀ j, j ∉ l.map some → Against owner both e b m a j := fun j i => ⟨o.symm, .inl ⟨l, by simp [both], i⟩⟩
    have wb : ∀ j, j ∉ k.map some → Against owner both e a n b j := fun j i => ⟨o, .inl ⟨k, by simp [both], i⟩⟩
    have fresh : ∀ {v i d j}, Against owner both e v i d j → Against owner h e v i d j ∨ v = a ∧ i = n ∨ v = b ∧ i = m := by
      rintro v i d j ⟨o, w⟩; simp [both, Against, o] at w ⊢; grind
    have old : ∀ {v i d j}, Against owner h e v i d j → Against owner both e v i d j := fun w =>
      ⟨w.1, w.2.imp (fun ⟨k, m, i⟩ => ⟨k, by simp [both, m], i⟩) fun ⟨g, m⟩ => ⟨g, by simp [both, m]⟩⟩
    -- What follows with the two statements followed before, and nothing follows about the two themselves.
    have neither : ∀ {β d j}, Sure owner both e β d j → Sure owner h e β d j ∧ ¬ (d = a ∧ j = some n) ∧ ¬ (d = b ∧ j = some m) := fun x => by
      have apart : ∀ {d j}, Sure owner h e false d j → ¬ (d = a ∧ j = some n) ∧ ¬ (d = b ∧ j = some m) := fun s =>
        ⟨fun ⟨i, _⟩ => s.one (i ▸ ia.says _), fun ⟨i, _⟩ => s.one (i ▸ ib.says _)⟩
      have opposed : ∀ {d j}, (∀ v i, Against owner both e v i d j → ¬ (v = a ∧ some i = some n) ∧ ¬ (v = b ∧ some i = some m)) →
          ¬ (d = a ∧ j = some n) ∧ ¬ (d = b ∧ j = some m) := fun ih =>
        ⟨fun ⟨i, i'⟩ => (ih b m (i ▸ i' ▸ wa _ (by simpa using nl))).2 ⟨rfl, rfl⟩, fun ⟨i, i'⟩ => (ih a n (i ▸ i' ▸ wb _ (by simpa using mk))).1 ⟨rfl, rfl⟩⟩
      induction x with
      | start d j m _ ih => exact ⟨.start d j (by simpa [both] using m) fun v i w => (ih v i (old w)).1, opposed fun v i w => (ih v i w).2⟩
      | letIn v i d j m o lt _ _ ic ih => exact ⟨.letIn v i d j (by simpa [both] using m) o lt ic.1 fun v i w => (ih v i (old w)).1, opposed fun v i w => (ih v i w).2⟩
      | shut v i d j w _ ih =>
        have s := Sure.shut v i d j ((fresh w).resolve_right fun c => c.elim (fun c => ih.2.1 ⟨c.1, by simp [c.2]⟩) fun c => ih.2.2 ⟨c.1, by simp [c.2]⟩) ih.1
        exact ⟨s, apart s⟩
      | never d j no _ ih =>
        have s := Sure.never d j (fun m => no (by simp [both, m])) fun v i m o lt => (ih v i (by simp [both, m]) o lt).1
        exact ⟨s, apart s⟩
    have none : ∀ {d v i}, Against owner both e v i d none → Sure owner both e true d none → Sure owner both e false v (some i) := fun w x => by
      cases x with | start _ _ _ no => exact no _ _ w | letIn _ _ _ _ _ _ _ _ no => exact no _ _ w
    exact ⟨fun x => (neither (none (wa _ (by simp)) (x.sure now' rfl))).2.2 ⟨rfl, rfl⟩, fun x => (neither (none (wb _ (by simp)) (x.sure now' o.symm))).2.1 ⟨rfl, rfl⟩⟩
/-- Alice's first device, 1, and the one that it let in, 2. -/
def pair : List Say := [.letIn 0 5 1 2, .start 0 1]
theorem pair_in : Now (fun _ => 1) pair 1 0 ∧ served (fun _ => 1) pair 1 ∧ served (fun _ => 1) pair 2 :=
  have n : Now (fun _ => 1) pair 1 0 := by simp [Now, pair]
  have no : ∀ d n v a, ¬ Against (fun _ => 1) pair 0 v a d n := by simp [Against, pair]
  have w := (welcomes (fun _ => 1) pair).2.2.1 0
  ⟨n, w 1 n (.start 1 none (by simp [pair]) (no _ _)) (by simp [pair]),
    w 2 n (.letIn 1 5 2 none (by simp [pair]) rfl (by decide) (.start 1 _ (by simp [pair]) (no _ _)) (no _ _)) (by simp [pair])⟩
/-- No device can shut out another. Only the administrator can remove Alice's stolen phone, 2, and he is away until Monday. -/
theorem RIGHTS_30_broken : ¬ RIGHTS_30 fun owner h => served owner (h.filter fun | .shut .. => false | _ => true) := fun all =>
  ((all (fun _ => 1) (.shut 0 6 1 2 [] :: pair)).2 0 1 2 (by simp [Now, pair]) rfl).1 6 [] (.inl pair_in.2.1) (by simp) pair_in.2.2
/-- Whatever a device let in goes with it. Alice's phone, 1, was her first device and let in her laptop, 2. The phone is stolen. She shuts it out from
    the laptop, and is out herself. -/
theorem RIGHTS_30_needs_her_own_place : ¬ RIGHTS_30 fun _ h d => (∀ e n v k, .shut e n v d k ∉ h) ∧
    ∃ e, .start e d ∈ h ∨ ∃ n v, .letIn e n v d ∈ h ∧ ∀ e n u k, .shut e n u v k ∉ h := fun all => by
  have := ((all (fun _ => 1) (.shut 0 6 2 1 [5] :: pair)).1.2.2.1 0 2 (by simp [Now, pair])
    (.letIn 1 5 2 none (by simp [pair]) rfl (by decide) (.start 1 _ (by simp [pair]) (by simp [Against, pair]; grind)) (by simp [Against, pair])) (by simp [pair])).2
  simp [pair] at this; obtain ⟨_, _, _, ⟨_, _, rfl⟩, no⟩ := this; exact no 0 6 2 [5] rfl rfl rfl rfl rfl
/-- Goes through it in the order in which it was heard, and listens to a device only if it is in at that point. -/
def inOrder : List Say → Nat → Bool
  | [], _ => false
  | .start _ d :: h, x => x == d || inOrder h x
  | .letIn _ _ v d :: h, x => inOrder h x || x == d && inOrder h v
  | .shut _ _ v d _ :: h, x => inOrder h x && !(x == d && inOrder h v)
  | .leave _ _ v _ :: h, x => inOrder h x && !inOrder h v
/-- Alice's laptop, 1, and the thief with her phone, 2, shut each other out apart. Carol hears the laptop first. Dave hears the phone first, and goes
    on sealing everything to the thief. -/
theorem RIGHTS_30_needs_one_answer : ¬ RIGHTS_30 fun _ h d => inOrder h d = true := fun all => by
  have := ((all (fun _ => 1) (.shut 0 6 1 2 [] :: .shut 0 7 2 1 [] :: pair)).1.1 (.shut 0 7 2 1 [] :: .shut 0 6 1 2 [] :: pair) (by simp; grind) 1).mpr (by decide)
  revert this; decide
/-- Takes in whatever anybody adds. The relay, 9, adds "Bob's new phone", 13, and everybody seals to it. -/
theorem RIGHTS_30_needs_the_owner : ¬ RIGHTS_30 fun _ h d => ∃ e, .start e d ∈ h ∨ ∃ n v, .letIn e n v d ∈ h := fun all => by
  obtain ⟨_, _, w⟩ := (all (fun d => if d = 9 then 0 else 1) [.letIn 0 5 9 13, .start 0 1]).1.2.1 13 ⟨0, .inr ⟨5, 9, by simp⟩⟩
  cases w with
  | start _ _ m => simp at m
  | letIn v _ _ _ m o => simp at m; simp [m] at o
theorem RIGHTS_31_met : RIGHTS_31 served := by
  refine fun owner h => ⟨welcomes owner h, fun e n v secret now iv later no d od x => ?_, fun e n v d m o x => x.2 e n v o m⟩
  have none : ∀ {β d j}, Sure owner (later ++ .leave e n v secret :: h) e β d j → owner d = owner v → β = false ∧ ¬ Sure owner h e true d j := fun x => by
    have says : ∀ d j, owner d = owner v → Against owner (later ++ .leave e n v secret :: h) e v n d j := fun d j o => ⟨o.symm, .inr ⟨secret, by simp⟩⟩
    have still := (iv.sure now rfl).says (some n)
    induction x with
    | start d j _ _ ih => exact fun o => absurd still (ih v n (says d j o) rfl).2
    | letIn _ _ d j _ _ _ _ _ _ ih => exact fun o => absurd still (ih v n (says d j o) rfl).2
    | shut u _ d j w _ ih => exact fun o => absurd (ih (w.1.trans o)).1 (by simp)
    | never d j none _ ih => exact fun o => ⟨rfl, fun y => by
        cases y with
        | start _ _ m => exact none (by simp [m])
        | letIn u i _ _ m od lt c => exact (ih u i (by simp [m]) od lt (od.trans o)).2 c⟩
  have now' : Now owner (later ++ .leave e n v secret :: h) v e := ⟨now.1.imp fun _ m => ⟨m.1, by simp [m.2]⟩, fun e' d o m =>
    (List.mem_append.mp m).elim (fun m => absurd m (no e' d o)) fun m => now.2 e' d o (by simpa using m)⟩
  exact absurd (none (x.sure now' od) od).1 (by simp)
/-- Stops sealing only to the device that said so. -/
theorem RIGHTS_31_broken : ¬ RIGHTS_31 fun owner h d => served owner (h.filter fun | .leave .. => false | _ => true) d ∧ ∀ e n s, .leave e n d s ∉ h := fun all =>
  (all (fun _ => 1) pair).2.1 0 6 1 true pair_in.1 ⟨pair_in.2.1, by simp [pair]⟩ [] (by simp) 2 rfl ⟨pair_in.2.2, by simp [pair]⟩
/-- Holds it against the person for good, whoever said it. -/
def forGood : Sealing := fun owner h d => served owner h d ∧ ∀ e n v s, owner v = owner d → .leave e n v s ∉ h
/-- A thief says with Alice's phone that she leaves. She begins again on another one, 3, with her recovery secret, and nobody ever writes to her again. -/
theorem RIGHTS_31_needs_a_way_back : ¬ RIGHTS_31 forGood := fun all =>
  ((all (fun _ => 1) (.start 1 3 :: .leave 0 6 2 false :: pair)).1.2.2.1 1 3 (by simp [Now, pair]; omega) (.start 3 _ (by simp) (by simp [Against, pair]))
    (by simp [pair])).2 0 6 2 false rfl (by simp)

/-- That a member confirms knowing of the removal of `gone` that is called `name`, or that a relay says it passed the news on to them. -/
inductive Receipt where | confirms (who gone name : Nat) | passedOn (who gone name : Nat)
  deriving DecidableEq
/-- `members` are the others who remain. Whoever removed somebody is shown exactly those of them of whom no confirmation of this removal has come back.
    Each of these might still share things with the person who is gone. Assumed: whoever confirms does know.
    `sends` says what a member's device confirms at some moment, out of what it knows of and has not confirmed yet. If it sends an edit anyway, it
    confirms everything with it. If not, it confirms nothing unless its owner agreed to that, because it would show that the device is in use. -/
def RIGHTS_35 (unsure : (members : List Nat) → List Receipt → (gone name : Nat) → List Nat)
    (sends : (edits agreed : Bool) → (known : List (Nat × Nat)) → List (Nat × Nat)) : Prop :=
  (∀ members got gone name w, w ∈ unsure members got gone name ↔ w ∈ members ∧ .confirms w gone name ∉ got) ∧
  ∀ edits agreed known r, r ∈ sends edits agreed known ↔ r ∈ known ∧ (edits = true ∨ agreed = true)
def unheard (members : List Nat) (got : List Receipt) (gone name : Nat) : List Nat := members.filter fun w => .confirms w gone name ∉ got
def withEdits (edits agreed : Bool) (known : List (Nat × Nat)) : List (Nat × Nat) := if edits || agreed then known else []
theorem RIGHTS_35_met : RIGHTS_35 unheard withEdits := ⟨by simp [unheard], fun e a k r => by cases e <;> cases a <;> simp [withEdits]⟩
/-- Takes the relay's word. Mum removes the teenager, 3. The relay says that it told Dad, 2, and did not. -/
theorem RIGHTS_35_broken : ¬ RIGHTS_35 (fun members got gone name => members.filter fun w => .confirms w gone name ∉ got ∧ .passedOn w gone name ∉ got) withEdits :=
  fun all => absurd ((all.1 [2] [.passedOn 2 3 1] 3 1 2).mpr (by simp)) (by decide)
/-- Does not ask which removal was confirmed. Dad confirmed the one in March. The teenager was let back in and removed again in June, and Dad has not heard. -/
theorem RIGHTS_35_needs_the_name : ¬ RIGHTS_35 (fun members got gone _ =>
    members.filter fun w => got.all fun | .confirms v g _ => v != w || g != gone | _ => true) withEdits := fun all =>
  absurd ((all.1 [2] [.confirms 2 3 1] 3 2 2).mpr (by simp)) (by decide)
/-- Confirms as soon as the news is in. Alice's former husband sees that she had the calendar open at three in the morning. -/
theorem RIGHTS_35_needs_silence : ¬ RIGHTS_35 unheard fun _ _ known => known := fun all =>
  absurd ((all.2 false false [(3, 1)] (3, 1)).mp (by simp)).2 (by simp)

/-! ## Settling whether something is hidden -/

/-- Somebody says "hide this" or "show it", in a word called `name`. `heard` are the words about the same thing that they had heard of. -/
structure Word where
  name : Nat
  by_ : Nat
  hide : Bool
  heard : List Nat := []
/-- Written down beforehand: who can settle it, and whether it is hidden while people disagree. -/
structure Rules where
  settler : Nat
  meanwhile : Bool
/-- Which words weigh. None does that its own maker names in another one, because that is what they say now. And once the person named to settle has said
    anything, only theirs do. So their last word weighs alone, unless they spoke on two devices apart. Nobody can name a word that does not exist yet. -/
def Weighs (r : Rules) (h : List Word) (w : Word) : Prop :=
  w ∈ h ∧ (∀ l ∈ h, l.by_ = w.by_ → w.name ∉ l.heard) ∧ ((∃ l ∈ h, l.by_ = r.settler) → w.by_ = r.settler)
/-- `x r h` says that it is hidden from someone who knows these words. The same words give the same page. If the words that weigh agree, it is as they say.
    If they do not, the rules say what shows. That is so too if the person named said both, on two devices that had not heard of each other, until they say
    it once more. -/
def RIGHTS_29 (x : Rules → List Word → Prop) : Prop := ∀ r h, (∀ k, (∀ w, w ∈ h ↔ w ∈ k) → (x r h ↔ x r k)) ∧
  ((∀ w, Weighs r h w → w.hide = false) → ¬ x r h) ∧ ((∃ w, Weighs r h w) → (∀ w, Weighs r h w → w.hide = true) → x r h) ∧
  ((∃ w, Weighs r h w ∧ w.hide = true) → (∃ w, Weighs r h w ∧ w.hide = false) → (x r h ↔ r.meanwhile = true))
def decided (r : Rules) (h : List Word) : Prop := (∃ w, Weighs r h w ∧ w.hide = true) ∧ ((∀ w, Weighs r h w → w.hide = true) ∨ r.meanwhile = true)
theorem RIGHTS_29_met : RIGHTS_29 decided := fun r h => ⟨fun k s => by simp only [decided, Weighs, s], fun none ⟨⟨w, m, t⟩, _⟩ => by simp [none w m] at t,
  fun ⟨w, m⟩ all => ⟨⟨w, m, all w m⟩, .inl all⟩, fun a ⟨b, m, f⟩ => ⟨fun d => d.2.resolve_left fun all => by simp [all b m] at f, fun y => ⟨a, .inr y⟩⟩⟩
/-- Goes by whatever was heard last. -/
theorem RIGHTS_29_broken : ¬ RIGHTS_29 fun _ h => h.head?.map (·.hide) = some true := fun all =>
  absurd (((all ⟨1, true⟩ [⟨1, 2, true, []⟩, ⟨2, 2, false, []⟩]).1 [⟨2, 2, false, []⟩, ⟨1, 2, true, []⟩] (by simp [or_comm])).mp rfl) (by decide)
/-- Listens only to the person named to settle, 1. Bob, 2, says "hide this", nobody objects, and it stays on every page. -/
theorem RIGHTS_29_needs_everybody : ¬ RIGHTS_29 fun r h => decided r h ∧ ∃ w ∈ h, w.by_ = r.settler := fun all => by
  have := ((all ⟨1, false⟩ [⟨1, 2, true, []⟩]).2.2.1 ⟨⟨1, 2, true, []⟩, by simp [Weighs]⟩ (by simp [Weighs])).2; simp at this
/-- Takes any "hide this" of the person named, 1. They said it by mistake and then "show it", and it stays hidden for ever. -/
theorem RIGHTS_29_needs_the_last_word : ¬ RIGHTS_29 fun r h => decided r h ∨ ∃ w ∈ h, w.by_ = r.settler ∧ w.hide = true := fun all =>
  (all ⟨1, false⟩ [⟨2, 1, false, [1]⟩, ⟨1, 1, true, []⟩]).2.1 (by simp [Weighs]) (.inr (by simp))
/-- Holds what somebody said first against what they say now. Bob, 2, hides his own remark by mistake, and says "show it". Nobody disagrees, and it stays
    hidden until the person named to settle has time. -/
theorem RIGHTS_29_needs_a_change_of_mind : ¬ RIGHTS_29 fun r h => decided r (h.map fun w => { w with heard := [] }) := fun all =>
  (all ⟨1, true⟩ [⟨2, 2, false, [1]⟩, ⟨1, 2, true, []⟩]).2.1 (by simp [Weighs])
    ⟨⟨⟨1, 2, true, []⟩, by simp [Weighs]⟩, .inr rfl⟩
/-- Numbers the words, and takes the highest number of the person named. Her laptop hides a remark. Her phone, put back to an older state, has not heard and
    says "show it", under a higher number. The remark is on every page, and the rules had said that it is hidden while words disagree. -/
theorem RIGHTS_29_needs_what_was_heard :
    ¬ RIGHTS_29 fun r h => ∃ w ∈ h, w.by_ = r.settler ∧ w.hide = true ∧ ∀ l ∈ h, l.by_ = r.settler → l.name ≤ w.name := fun all => by
  have := ((all ⟨1, true⟩ [⟨5, 1, false, []⟩, ⟨2, 1, true, []⟩]).2.2.2 ⟨⟨2, 1, true, []⟩, by simp [Weighs]⟩ ⟨⟨5, 1, false, []⟩, by simp [Weighs]⟩).mpr rfl
  simp at this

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

/-- One of a person's devices, or a thief, says that `new` takes the place of the recovery secret shown with it, if one was shown. `inside` says
    whether the device was one of theirs when it did this. That is taken as given here, and RIGHTS-30 is about how it is known. -/
structure Swap where
  inside : Bool
  shown : Option Nat
  new : Nat
/-- A device of hers replaced the secret `s` by another one, and showed `s`. A code found on an old paper replaces nothing by itself. -/
def Replaces (a : Swap) (s new : Nat) : Prop := a.inside = true ∧ a.shown = some s ∧ a.new = new
/-- The first secret, or one that properly replaced such a secret. -/
inductive Issued (first : Nat) (h : List Swap) : Nat → Prop where
  | first : Issued first h first
  | next (a : Swap) (s new : Nat) (m : a ∈ h) (r : Replaces a s new) (old : Issued first h s) : Issued first h new
/-- Issued, and not replaced. If two of her devices each replaced it apart, both new ones are in force, until she replaces one by the other.
    Every new secret is taken to be new. -/
def InForce (first : Nat) (h : List Swap) (s : Nat) : Prop := Issued first h s ∧ ∀ a ∈ h, ∀ new, ¬ Replaces a s new
/-- `works first h shown` says that with this secret, or with none, a person can begin again after these replacements. Only a secret that is in force
    works, and it goes on working whatever others do, as long as nobody else shows it. Which ones are in force does not depend on the order in which
    the replacements arrived. Whoever begins again on any device is in, whatever others said before, and whatever they say later without a secret that
    works, unless the person had left for good and shown the secret with it. Assumed: that device never named a beginning before it came. So nobody
    who holds one of a person's devices can remove that person, make them leave or replace their secret for good. Left out: a thief who has the secret
    too. That includes a thief with one of her devices and an old secret that she had replaced. Such a thief can make another one that works, and hers
    goes on working. -/
def JOIN_14 (works : (first : Nat) → List Swap → (shown : Option Nat) → Prop) (s : Sealing) : Prop :=
  (∀ first h, (∀ now, InForce first h now → ∀ later, (∀ a ∈ later, a.shown ≠ some now) → works first (later ++ h) (some now)) ∧
    ∀ shown, works first h shown → ∃ now, shown = some now ∧ InForce first h now) ∧
  ∀ owner h, Welcomes s owner h ∧ ∀ e d, (∀ x ∈ h, x.by_ = d → x.time < e) → (∀ e' v, owner v = owner d → .start e' v ∈ h → e' < e) →
    (∀ e' n v, owner v = owner d → .leave e' n v true ∉ h) → s owner (.start e d :: h) d
def inForce (first : Nat) (h : List Swap) (shown : Option Nat) : Prop := ∃ now, shown = some now ∧ InForce first h now
theorem still_in_force {first : Nat} {h : List Swap} (l : List Swap) {s : Nat} (p : ∀ a ∈ l, a.shown ≠ some s) (f : InForce first h s) : InForce first (l ++ h) s := by
  have up : ∀ {s}, Issued first h s → Issued first (l ++ h) s := fun i => by
    induction i with
    | first => exact .first
    | next a s new m r _ ih => exact .next a s new (List.mem_append.mpr (.inr m)) r ih
  exact ⟨up f.1, fun a m => (List.mem_append.mp m).elim (fun m _ r => p a m r.2.1) (f.2 a)⟩
theorem begins_again (owner : Nat → Nat) (h : List Say) (e d : Nat) (new : ∀ x ∈ h, x.by_ = d → x.time < e)
    (last : ∀ e' v, owner v = owner d → .start e' v ∈ h → e' < e) (stays : ∀ e' n v, owner v = owner d → .leave e' n v true ∉ h) :
    served owner (.start e d :: h) d := by
  have says : ∀ x ∈ h, x.time = e → x.by_ ≠ d := fun x m t i => Nat.lt_irrefl e (t ▸ new x m i)
  have dead : ∀ v, v ≠ d → owner v = owner d → ∀ n, Sure owner (.start e d :: h) e false v n := fun v ne o => by
    induction v using Nat.strongRecOn with
    | ind v ih =>
      refine fun n => .never v n (fun m => ?_) fun u a m ou lt => ih u lt (says (.letIn e a u v) (by simpa using m) rfl) (ou.trans o) _
      simp [ne] at m; exact Nat.lt_irrefl _ (last e v o m)
  refine ⟨⟨e, ⟨⟨d, rfl, by simp⟩, fun e' v o m => ?_⟩, .start d none (by simp) fun v a ⟨o, m⟩ => dead v ?_ o _⟩, fun e' n v o m => stays e' n v o (by simpa using m)⟩
  · simp at m; exact m.elim (fun m => Nat.le_of_eq m.1) fun m => Nat.le_of_lt (last e' v o m)
  · rcases m with ⟨k, m, _⟩ | ⟨g, m⟩
    · exact says (.shut e a v d k) (by simpa using m) rfl
    · exact says (.leave e a v g) (by simpa using m) rfl
theorem JOIN_14_met : JOIN_14 inForce served :=
  ⟨fun _ _ => ⟨fun now f later p => ⟨now, rfl, still_in_force later p f⟩, fun _ w => w⟩, fun owner h => ⟨welcomes owner h, begins_again owner h⟩⟩
/-- Takes a replacement without the old secret. The thief's phone replaces it, and Alice's code is dead. -/
theorem JOIN_14_broken (s) : ¬ JOIN_14 (fun first h shown => shown = some ((h.head?.map (·.new)).getD first)) s := fun all => by
  have := (all.1 7 []).1 7 ⟨.first, by simp⟩ [⟨true, none, 8⟩] (by simp)
  simp at this
/-- Takes the replacement that arrived last. Alice's phone replaced 7 by 8, her laptop, offline, by 9, and she kept the paper with 9. -/
theorem JOIN_14_needs_both (s) : ¬ JOIN_14 (fun first h shown =>
    shown = some (h.foldr (fun a s => if a.shown = some first then a.new else s) first)) s := fun all => by
  have := (all.1 7 [⟨true, some 7, 8⟩, ⟨true, some 7, 9⟩]).1 9 ⟨.next ⟨true, some 7, 9⟩ 7 9 (by simp) ⟨rfl, rfl, rfl⟩ .first, by simp [Replaces]⟩ [] (by simp)
  simp at this
/-- Her code works, and it does not help her. The thief had said with her phone that she leaves, and that holds for good. -/
theorem JOIN_14_needs_a_way_back (works) : ¬ JOIN_14 works forGood := fun all =>
  ((all.2 (fun _ => 1) (.leave 0 6 2 false :: pair)).2 1 3 (by simp [Say.by_, pair]) (by simp [pair]) (by simp [pair])).2 0 6 2 false rfl (by simp)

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

/-- What an invitation includes of the past: what it says, and if it says nothing, what the application declared. `there` is what the members there can read. -/
abbrev Includes := (pastShared : Bool) → (said : Option (Nat → Bool)) → (there : Nat → Bool) → Nat → Bool
/-- Where the past is shared, someone invited without a word about it gets all that is kept, that the members there can read and that the inviter may
    share, and of what was deleted or replaced nothing else. Elsewhere such a person gets nothing that was deleted or replaced. An invitation that
    does say something is followed in both. -/
def SECRET_34 (says : Includes) : Prop := ∀ d there may,
  (∃ seen l, showsFirst d (says true none there) may seen = .sent l ∧ ∀ i ∈ d, i.old = false ∨ there i.name = true ∧ may i.name = true → i ∈ l) ∧
  (∀ shared seen l, showsFirst d (says shared none there) may seen = .sent l → ∀ i ∈ l, i.old = true → shared = true ∧ there i.name = true) ∧
  ∀ shared chosen, says shared (some chosen) there = chosen
theorem sent_is {d : List Item} {s m : Nat → Bool} {seen : List Nat} {l : List Item} (e : showsFirst d s m seen = .sent l) : l = d.filter (included s m) := by
  unfold showsFirst at e; dsimp only at e
  split at e <;> cases e; rfl
theorem SECRET_34_met : SECRET_34 fun shared said there n => (said.map (· n)).getD (shared && there n) := by
  refine fun d there may => ⟨?_, fun shared seen l e i m old => ?_, fun _ _ => rfl⟩
  · obtain ⟨seen, l, e, all⟩ := delivers d (fun n => true && there n) may
    exact ⟨seen, l, e, fun i m h => all i m (by simpa [included] using h)⟩
  · rw [sent_is e] at m
    have := (List.mem_filter.mp m).2
    simp [included, old] at this; exact this.1
/-- Hides the past everywhere, whatever the application declares. -/
theorem SECRET_34_broken : ¬ SECRET_34 fun _ said _ n => (said.map (· n)).getD false := fun all => by
  obtain ⟨_, l, e, h⟩ := (all [⟨1, true, 5⟩] (fun _ => true) (fun _ => true)).1
  have m := h ⟨1, true, 5⟩ (by simp) (.inr ⟨rfl, rfl⟩)
  rw [sent_is e] at m
  exact absurd m (by decide)
/-- Asks only what the inviter may share. A journalist releases a draft into a handbook. Nobody there can see the name that she had deleted in it.
    She invites Dana, and Dana gets the name. -/
theorem SECRET_34_needs_the_others : ¬ SECRET_34 fun shared said _ n => (said.map (· n)).getD shared := fun all =>
  absurd ((all [⟨1, true, 5⟩] (fun _ => false) (fun _ => true)).2.1 true [1] _ rfl ⟨1, true, 5⟩ (by decide) rfl).2 (by decide)

/-- What the next person admitted is given for a deleted text, by an admitter who knows of the deletion or does not. Where the application declares
    that its past is shared, they get it even so. -/
def handed (pastShared : Bool) (knows : Nat → Bool) (admitter text : Nat) : Option Nat := if knows admitter && !pastShared then none else some text
/-- When it says "certain", the next person admitted is given the same whatever the text was, whoever admits them. Where the past is not shared, it
    does say so once everyone who can admit has confirmed the deletion. Left out: that somebody brings the text back, or openly includes it in
    an invitation. -/
def SECRET_14 (certain : (pastShared : Bool) → (admitters confirmed : List Nat) → Bool) : Prop := ∀ shared admitters confirmed,
  (certain shared admitters confirmed = true → ∀ knows, (∀ a ∈ confirmed, knows a = true) → ∀ a ∈ admitters, ∀ x y, handed shared knows a x = handed shared knows a y) ∧
  (shared = false → (∀ a ∈ admitters, a ∈ confirmed) → certain shared admitters confirmed = true)
theorem SECRET_14_met : SECRET_14 fun shared admitters confirmed => !shared && admitters.all confirmed.contains := fun shared admitters confirmed =>
  ⟨fun c knows ok a m x y => by
    simp only [Bool.and_eq_true, List.all_eq_true] at c
    simp [handed, ok a (List.contains_iff_mem.mp (c.2 a m)), c.1],
   fun s all => by simpa [s] using all⟩
/-- Says so as soon as anybody else has heard of it. -/
theorem SECRET_14_broken : ¬ SECRET_14 fun shared _ confirmed => !shared && !confirmed.isEmpty := fun all =>
  absurd ((all false [1, 2] [1]).1 rfl (· == 1) (by simp) 2 (by simp) 5 6) (by decide)
/-- Does not ask what was declared. The team's handbook shares its past. Alice deletes a remark, reads "certain", and Dana joins and reads the remark. -/
theorem SECRET_14_needs_the_declaration : ¬ SECRET_14 fun _ admitters confirmed => admitters.all confirmed.contains := fun all =>
  absurd ((all true [1] [1]).1 rfl (fun _ => true) (by simp) 1 (by simp) 5 6) (by decide)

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
    may have, and nothing else. What they get is the same whatever else is inside. Assumed: whoever moves it may share what they have seen in it.
    Left out: what somebody puts in who knows of the move, and that the author of what waits is told. -/
def SECRET_37 {Note : Type} (m : Moving Note) : Prop := ∀ seen may said inside, let got := m.gives (m.note seen) may said
  (∀ i, i ∈ got inside ↔ i ∈ inside ∧ cleared seen may said i = true) ∧
  ∀ other, inside.filter (cleared seen may said) = other.filter (cleared seen may said) → got inside = got other
theorem SECRET_37_met : SECRET_37 ⟨id, fun seen may said inside => inside.filter (cleared seen may said)⟩ :=
  fun _ _ _ _ => ⟨fun _ => List.mem_filter, fun _ e => e⟩
/-- Writes down only that the folder moved, and gives whatever is in it. Mum had seen the Wi-Fi password, 1. Dad had just put in the bank login, 2. -/
theorem SECRET_37_broken : ¬ SECRET_37 ⟨fun _ => (), fun _ _ _ inside => inside⟩ := fun all =>
  absurd ((all [⟨1, false, 5⟩] (fun _ _ => true) [] [⟨1, false, 5⟩, ⟨2, false, 6⟩]).2 [⟨1, false, 5⟩] (by decide)) (by decide)
/-- Hands over whatever anybody names. Mallory, 9, who may share nothing, says "they may have the bank login". -/
theorem SECRET_37_needs_the_right : ¬ SECRET_37 ⟨id, fun seen _ said inside => inside.filter (cleared seen (fun _ _ => true) said)⟩ := fun all =>
  absurd (((all [] (fun _ _ => false) [(9, ⟨2, false, 6⟩)] [⟨2, false, 6⟩]).1 ⟨2, false, 6⟩).mp (by decide)).2 (by decide)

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
/-- The list is right. And for two polls that differ only in votes taken back, what a newcomer may read is the same, and so is the list. In this poll
    no permitted answer depends on such a vote, so the exception for permitted answers is left out. -/
def SECRET_6 (s : Sheet Content Fact Sight) : Prop := SECRET_5 s ∧
  ∀ a b, standing a = standing b → s.may .newcomer a = s.may .newcomer b ∧ s.list .newcomer a = s.list .newcomer b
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
  have same : ∀ h, poll.may .newcomer (standing h) = poll.may .newcomer h ∧ poll.list .newcomer (standing h) = poll.list .newcomer h := by
    intro h; induction h <;> grind [poll, standing]
  exact ⟨SECRET_5_met, fun a b e => ⟨by rw [← (same a).1, ← (same b).1, e], by rw [← (same a).2, ← (same b).2, e]⟩⟩
/-- Shows newcomers every vote, and says so. -/
def frank : Sheet (List Nat) (List Vote) (List Vote) where
  may | .relay, _ => [] | .newcomer, h => (h.filter (!·.back)).map (·.choice)
  list | .relay, _ => [] | .newcomer, h => h
  sees | .relay, _ => [] | .newcomer, h => h
/-- Its list is right, so only SECRET-6 objects. -/
theorem frank_is_listed : SECRET_5 frank := fun p a b => by cases p <;> simp [frank]; exact fun e => by rw [e]
theorem SECRET_6_broken : ¬ SECRET_6 frank := fun all => absurd (all.2 [⟨1, 7, true⟩] [⟨1, 8, true⟩] (by decide)).2 (by decide)
/-- Lists nothing, and calls the votes that were taken back something that newcomers may read. -/
theorem SECRET_6_needs_both : ¬ SECRET_6 { frank with may := fun | .relay, _ => [] | .newcomer, h => h, list := fun _ _ => () } := fun all =>
  absurd (all.2 [⟨1, 7, true⟩] [⟨1, 8, true⟩] (by decide)).1 (by decide)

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
