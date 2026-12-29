import Behind
import Alike
import Settles
import Acts
/-! **The equal managers stand behind the interface of the whole library** (`Deciding`, as it is in `whole/Behind.lean`).

    Everything that the rest of the model asks is answered from the rolls that can come out (`Rule.Comes`). An answer is *yes* if it is so whichever of two came first, or if it was so when
    everything was last fixed and still is in one case. It is *no* if it is so in no case. Otherwise nobody can say yet, and `may` and `out` are both false.

    **One list for the whole document.** Who manages is said about `everywhere`, unless a part has a list of its own (`own`). So two people who put each other out do not end up as managers of
    one part each. Whoever wants to confirm a change of managers says so in the part that the list is about, with `heardOf`, or with anything else that they sign there. Rights to
    read, add and so on are given and ended part by part, by whoever manages it.

    An application chooses `first`, who manages at the beginning, and `settlers`, who settle what came too late and let go of news. These two are for good (`settled`, `dropped`), and
    `Cannot.settling_needs_names` says why no manager's word can be that.

    Not in here, as in `ranked`: devices, agents, handing over, invitations. Each is a layer around a way of deciding. -/
namespace Ecrdt.One
open Ecrdt.Equal (Signed Roll Point Goes Next Ends Live Comes start)

/-- What an ending says that it honours, it has heard of. -/
def Record.honours (r : Record) : List Name := match r.body with | .says (.stop _ _ l) => l | _ => []
/-- What a record says about who manages. A right to manage that is given with a list of people, in `place`, says that these manage, and takes more than half. -/
def Record.managers (r : Record) : Ecrdt.Equal.Does := match r.body with
  | .says (.give q .manage _ l) => if l = [] then .in_ q else .these l
  | .says (.stop q .manage _) => .out q
  | .says (.hand q _ _) => .hand q
  | _ => .nothing
/-- Whoever made this had heard of that. -/
def Record.knows (n m : Record) : Prop := n = m ∨ m.name ∈ n.heard ∨ m.name ∈ n.honours
structure Choice where
  first : List Who
  some : first ≠ []
  settlers : List Who := []
  own : Part → Bool := fun _ => false
  /-- How many managers have to say the same before one is let in or put out. -/
  takes : Nat := 1
  /-- Whose the document is, if it is anybody's. It has to be one of `first`. -/
  owner : Option Who := none
/-- Who made a record, and what it says about managers, under what the application chose. -/
def people (c : Choice) : Signed Record :=
  { takes := c.takes, owner := c.owner, by_ := Record.who, does := Record.managers, knows := Record.knows, self := fun _ => .inl rfl }
namespace Choice
variable (c : Choice)
/-- The list that says who manages this part. -/
def list (p : Part) : Part := if c.own p then p else everywhere
/-- From here on nothing more is fixed. -/
def Last (T : Record → Prop) (t : Point Record) : Prop := Goes (people c) T (start (people c) (· ∈ c.first)) t ∧ ∀ K, ¬ Next (people c) T t K
def Yes (T : Record → Prop) (P : Roll Record → Prop) : Prop := ∃ t, c.Last T t ∧ (∃ e, Ends (people c) t.roll (Live (people c) T t) e ∧ P e) ∧ ((∀ e, Ends (people c) t.roll (Live (people c) T t) e → P e) ∨ P t.roll)
def Maybe (T : Record → Prop) (P : Roll Record → Prop) : Prop := ∃ t, c.Last T t ∧ ∃ e, Ends (people c) t.roll (Live (people c) T t) e ∧ P e

/-- An ending of this right that counts, by somebody who managed. -/
def Stops (R : Record → Prop) (e : Roll Record) (w : Who) (x : Right) (d : Record) (l : List Name) : Prop := R d ∧ e.kept d ∧ d.body = .says (.stop w x l)
def Gives (R : Record → Prop) (e : Roll Record) (w : Who) (x : Right) (g : Record) (t : List Name) : Prop := R g ∧ e.kept g ∧ ∃ l, g.body = .says (.give w x t l)
/-- Whoever manages may do anything. Anybody else has what a manager gave them, by one permission whose maker had heard of every ending (RIGHTS-39). `R` are the records of the part. -/
def has (R : Record → Prop) (w : Who) : Right → Roll Record → Prop
  | .manage, e => e.has w
  | x, e => e.has w ∨ ∃ g t, Gives R e w x g t ∧ ∀ d l, Stops R e w x d l → g.knows d
/-- The same for one record: it was made under that permission, or the permission openly takes it in, and every ending that the permission does not name honours it. -/
def for_ (R : Record → Prop) (r : Record) : Right → Roll Record → Prop
  | .manage, e => e.kept r
  | x, e => e.kept r ∨ ∃ g t, Gives R e r.who x g t ∧ (g.name ∈ r.under ∨ r.name ∈ t) ∧ ∀ d l, Stops R e r.who x d l → g.knows d ∨ r.name ∈ l
/-- They managed once. They began the document, or somebody who once managed let them in as a manager, whatever became of either since. `T` are the records of the list. -/
inductive Was (T : Record → Prop) : Who → Prop where
  | first (w) (h : w ∈ c.first) : Was T w
  | given (g w) (here : T g) (by_ : Was T g.who) (is : (people c).lets g w) : Was T w
/-- From here on the same can come out. -/
def SameEnd (T T' : Record → Prop) : Prop := (∀ t, c.Last T' t ↔ c.Last T t) ∧ ∀ t, c.Last T t → ∀ e, Ends (people c) t.roll (Live (people c) T' t) e ↔ Ends (people c) t.roll (Live (people c) T t) e
/-- In none of them does this word count. -/
def Unkept (T : Record → Prop) (x : Record) : Prop := ∀ t, c.Last T t → ¬ t.roll.kept x ∧ ∀ e, Ends (people c) t.roll (Live (people c) T t) e → ¬ e.kept x
end Choice
open Choice
/-- Nothing here lets them in as a manager, in any part, and they did not begin the document. -/
def nobody (c : Choice) (h : List Fact) (w : Who) : Prop := w ∉ c.first ∧ ∀ g, Here h g → ¬ (people c).lets g w
/-- It neither gives this person this right nor ends it. -/
def Far (x : Record) (w : Who) (y : Right) : Prop := (∀ t l, x.body ≠ .says (.give w y t l)) ∧ ∀ l, x.body ≠ .says (.stop w y l)

/-- To settle is for those whom the beginning names. For everything else it is as the list has it. -/
def mayDo (c : Choice) (h : List Fact) (r : Record) : Right → Prop
  | .settle => r.who ∈ c.settlers
  | x => c.Yes (At h (c.list r.part)) (for_ (At h r.part) r x)
def shutOut (c : Choice) (h : List Fact) (r : Record) : Right → Prop
  | .settle => r.who ∉ c.settlers
  | x => ¬ c.Maybe (At h (c.list r.part)) (for_ (At h r.part) r x)
def equal (c : Choice) : Deciding where
  counts h s := Here h s ∧ ∃ m, s.body = .says m ∧ ∀ x, m.takes = Option.some x → mayDo c h s x
  may := mayDo c
  out := shutOut c
  now h w p x := match x with
    /- Whoever is in an open quarrel is still there. What they say about managers meanwhile waits. If nobody is there for certain or has stayed from before, it is whoever may be. -/
    | .manage => c.Yes (At h (c.list p)) (·.has w) ∨ (¬ ∃ v, c.Yes (At h (c.list p)) (·.has v)) ∧ (c.Maybe (At h (c.list p)) (·.has w) ∨ (¬ c.Maybe (At h (c.list p)) fun _ => True) ∧ w ∈ c.first)
    | .settle => w ∈ c.settlers
    | x => c.Yes (At h (c.list p)) (has (At h p) w x)
  acts _ _ _ := True
  once h r := c.Was (At h (c.list r.part)) r.who ∨ ∃ g t l, At h r.part g ∧ c.Was (At h (c.list r.part)) g.who ∧ g.body = .says (.give r.who .add t l)
  most _ _ _ := 100000
  /- A word concerns whoever it is about. One about who manages concerns everybody, and so does one whose maker had heard of one of two such words and not of the other. -/
  say h s r x := ¬ nobody c h s.who ∧ (s.part = c.list r.part ∧ ((people c).does s ≠ .nothing ∨ Ecrdt.Equal.Splits (people c) (At h (c.list r.part)) s) ∨ s.part = r.part ∧ ¬ Far s r.who x)
  /- **An act is testimony only where two changes of managers were made apart from each other, and its maker had heard of one of them and not of the other.** So most acts never are, and in
     a part whose managers are those of the whole document none is. Also a word tells something if it is about managers, or if it is itself open whether it counts. -/
  tells h x := ¬ nobody c h x.who ∧ (c.list x.part = x.part ∧ ((people c).does x ≠ .nothing ∨ Ecrdt.Equal.Splits (people c) (At h x.part) x) ∨
    (∃ w y, ¬ Far x w y) ∧ ¬ mayDo c h x .manage ∧ ¬ c.Unkept (At h (c.list x.part)) x)
  ends h d w p x := Here h d ∧ d.part = (if x = .manage then c.list p else p) ∧ ∃ l, d.body = .says (.stop w x l) ∧ (¬ c.Maybe (At h (c.list p)) fun e => ¬ e.kept d) ∧
    (¬ c.Maybe (At h (c.list p)) (has (At h p) w x)) ∧ ∀ r, r.who = w → r.part = p → r.name ∉ l → ¬ c.Maybe (At h (c.list p)) (for_ (At h p) r x)
  cites h w p x := h.filterMap fun | .record g => (match g.body with | .says (.give q y _ _) => if g.part = p ∧ q = w ∧ y = x then Option.some g.name else none | _ => none) | _ => none
  due h w p x n := ∃ r, (At h p r ∨ At h (c.list p) r) ∧ r.name = n ∧ r.who = w ∧ c.Yes (At h (c.list p)) (for_ (At h p) r x)

variable {c : Choice}
theorem at_eq {p : Part} {h k : List Fact} (g : Agree p h k) {q : Part} (n : Near p q) : At h q = At k q := funext fun r => propext
  ⟨fun ⟨x, e⟩ => ⟨⟨(g (.record r) ⟨x.2, e ▸ n⟩).mp x.1, x.2⟩, e⟩, fun ⟨x, e⟩ => ⟨⟨(g (.record r) ⟨x.2, e ▸ n⟩).mpr x.1, x.2⟩, e⟩⟩
theorem list_near (c : Choice) (p : Part) : Near p (c.list p) := by unfold Choice.list; split <;> simp [Near]
theorem at_else {h : List Fact} {x : Record} {p : Part} (no : x.part ≠ p) : At (.record x :: h) p = At h p := funext fun r => propext
  ⟨fun ⟨⟨m, a⟩, b⟩ => ⟨⟨(List.mem_cons.mp m).resolve_left fun q => no (by cases q; exact b), a⟩, b⟩, fun ⟨⟨m, a⟩, b⟩ => ⟨⟨.tail _ m, a⟩, b⟩⟩
theorem yes_maybe {T : Record → Prop} {P : Roll Record → Prop} (h : c.Yes T P) : c.Maybe T P := let ⟨t, l, e, _⟩ := h; ⟨t, l, e⟩

/-! ## What changes nothing: an act that is no testimony, and whatever is signed by somebody whom nobody ever let in -/

theorem list_list (c : Choice) (p : Part) : c.list (c.list p) = c.list p := by unfold Choice.list; split <;> simp_all
theorem at_more {h : List Fact} {x : Record} {p : Part} (d : x.doc = home) (e : x.part = p) : At (.record x :: h) p = fun n => n = x ∨ At h p n := funext fun r => propext
  ⟨fun ⟨⟨m, a⟩, b⟩ => (List.mem_cons.mp m).imp (fun q => by cases q; rfl) fun m => ⟨⟨m, a⟩, b⟩, fun q => q.elim (fun q => by subst q; exact ⟨⟨.head _, d⟩, e⟩) fun ⟨⟨m, a⟩, b⟩ => ⟨⟨.tail _ m, a⟩, b⟩⟩
theorem at_less {h : List Fact} {x : Record} {p : Part} (e : ¬ (x.doc = home ∧ x.part = p)) : At (.record x :: h) p = At h p := funext fun r => propext
  ⟨fun ⟨⟨m, a⟩, b⟩ => ⟨⟨(List.mem_cons.mp m).resolve_left fun q => e (by cases q; exact ⟨a, b⟩), a⟩, b⟩, fun ⟨⟨m, a⟩, b⟩ => ⟨⟨.tail _ m, a⟩, b⟩⟩
theorem dumb_mute {h : List Fact} {x : Record} {p : Part} (no : x.part = p → (people c).does x = .nothing ∧ ¬ Ecrdt.Equal.Splits (people c) (At h p) x) : c.SameEnd (At h p) (At (.record x :: h) p) := by
  by_cases e : x.doc = home ∧ x.part = p
  · have last := fun t => (Ecrdt.Equal.alike_dumb (no e.2).1 (no e.2).2).last (s := start (people c) (· ∈ c.first)) trivial t
    rw [at_more e.1 e.2]; exact ⟨fun t => (last t).1, fun t l => (last t).2 l.1⟩
  · rw [at_less e]; exact ⟨fun _ => .rfl, fun _ _ _ => .rfl⟩
theorem nobody_mute {h : List Fact} {x : Record} (no : nobody c h x.who) (p : Part) : c.SameEnd (At h p) (At (.record x :: h) p) ∧ c.Unkept (At h p) x := by
  have al := Ecrdt.Equal.alike_nobody (w := (people c)) (A := At h p) (x := x)
  have p0 : Ecrdt.Equal.Shut (people c) (At h p) (· = x) (start (people c) (· ∈ c.first)) ∧ ¬ (start (people c) (· ∈ c.first)).roll.kept x :=
    ⟨⟨Ecrdt.Equal.start_tidy _, Ecrdt.Equal.start_owned _, fun j e => e ▸ no.1, fun j e g l => e ▸ no.2 g l.here.1⟩, no.1⟩
  have last := fun t => al.last (s := start (people c) (· ∈ c.first)) p0 t
  refine ⟨?_, fun t l => ?_⟩
  · by_cases e : x.doc = home ∧ x.part = p
    · rw [at_more e.1 e.2]; exact ⟨fun t => (last t).1, fun t l => (last t).2 l.1⟩
    · rw [at_less e]; exact ⟨fun _ => Iff.rfl, fun _ _ _ => Iff.rfl⟩
  · let q := (al.goes p0 t).2 l.1
    exact ⟨q.2, fun e en k => (Ecrdt.Equal.ends_kept en k).elim q.2 fun ⟨g, lv, i⟩ => q.1.stay x rfl g lv i⟩
section
variable {h : List Fact} {x : Record}
/-- Whatever is so on the same rolls has the same answer. -/
theorem same_answer {T T' : Record → Prop} (se : c.SameEnd T T') {P Q : Roll Record → Prop} (same : ∀ t, c.Last T t → (P t.roll ↔ Q t.roll) ∧ ∀ e, Ends (people c) t.roll (Live (people c) T t) e → (P e ↔ Q e)) :
    (c.Yes T' P ↔ c.Yes T Q) ∧ (c.Maybe T' P ↔ c.Maybe T Q) := by
  have ⟨l, m⟩ := se
  have en : ∀ t, c.Last T t → ((∃ e, Ends (people c) t.roll (Live (people c) T' t) e ∧ P e) ↔ ∃ e, Ends (people c) t.roll (Live (people c) T t) e ∧ Q e) := fun t lt =>
    exists_congr fun e => by rw [m t lt e]; exact and_congr_right fun x' => (same t lt).2 e x'
  refine ⟨exists_congr fun t => ?_, exists_congr fun t => ?_⟩ <;> rw [l t] <;> refine and_congr_right fun lt => ?_
  · refine and_congr (en t lt) (or_congr (forall_congr' fun e => ?_) (same t lt).1)
    rw [m t lt e]; exact forall_congr' fun x' => (same t lt).2 e x'
  · exact en t lt
/-- Why this word has no effect on that right. It is about something else, or about another part, or it does not count. -/
def Idle (x : Record) (p : Part) (w : Who) (y : Right) (e : Roll Record) : Prop := Far x w y ∨ x.part ≠ p ∨ ¬ e.kept x
theorem gives_mute {p : Part} {e : Roll Record} {w : Who} {y : Right} (k : Idle x p w y e) (g : Record) (t : List Name) : Gives (At (.record x :: h) p) e w y g t ↔ Gives (At h p) e w y g t :=
  ⟨fun ⟨⟨⟨m, a⟩, q⟩, b, l, d⟩ => ⟨⟨⟨(List.mem_cons.mp m).resolve_left fun z => by cases z; exact k.elim (fun f => f.1 t l d) fun k => k.elim (fun k => k q) fun k => k b, a⟩, q⟩, b, l, d⟩,
    fun ⟨a, b, l, d⟩ => ⟨⟨⟨.tail _ a.1.1, a.1.2⟩, a.2⟩, b, l, d⟩⟩
theorem stops_mute {p : Part} {e : Roll Record} {w : Who} {y : Right} (k : Idle x p w y e) (d : Record) (l : List Name) : Stops (At (.record x :: h) p) e w y d l ↔ Stops (At h p) e w y d l :=
  ⟨fun ⟨⟨⟨m, a⟩, q⟩, b, i⟩ => ⟨⟨⟨(List.mem_cons.mp m).resolve_left fun z => by cases z; exact k.elim (fun f => f.2 l i) fun k => k.elim (fun k => k q) fun k => k b, a⟩, q⟩, b, i⟩,
    fun ⟨a, b, i⟩ => ⟨⟨⟨.tail _ a.1.1, a.1.2⟩, a.2⟩, b, i⟩⟩
theorem has_mute {p : Part} {w : Who} {y : Right} {e : Roll Record} (k : Idle x p w y e) : has (At (.record x :: h) p) w y e ↔ has (At h p) w y e := by
  cases y <;> simp only [Choice.has, gives_mute k, stops_mute k]
theorem for_mute {p : Part} (r : Record) {y : Right} {e : Roll Record} (k : Idle x p r.who y e) : for_ (At (.record x :: h) p) r y e ↔ for_ (At h p) r y e := by
  cases y <;> simp only [Choice.for_, gives_mute k, stops_mute k]
theorem may_mute {r : Record} {y : Right} (se : c.SameEnd (At h (c.list r.part)) (At (.record x :: h) (c.list r.part)))
    (idle : ∀ t, c.Last (At h (c.list r.part)) t → Idle x r.part r.who y t.roll ∧ ∀ e, Ends (people c) t.roll (Live (people c) (At h (c.list r.part)) t) e → Idle x r.part r.who y e) :
    (mayDo c (.record x :: h) r y ↔ mayDo c h r y) ∧ (shutOut c (.record x :: h) r y ↔ shutOut c h r y) := by
  have := same_answer se fun t l => ⟨for_mute (h := h) r (idle t l).1, fun e x' => for_mute (h := h) r ((idle t l).2 e x')⟩
  cases y <;> first | exact ⟨this.1, not_congr this.2⟩ | exact ⟨.rfl, .rfl⟩
theorem now_mute {w : Who} {p : Part} {y : Right} (se : c.SameEnd (At h (c.list p)) (At (.record x :: h) (c.list p)))
    (idle : ∀ t, c.Last (At h (c.list p)) t → Idle x p w y t.roll ∧ ∀ e, Ends (people c) t.roll (Live (people c) (At h (c.list p)) t) e → Idle x p w y e) :
    (equal c).now (.record x :: h) w p y ↔ (equal c).now h w p y := by
  have same := fun v => same_answer se (P := (·.has v)) (Q := (·.has v)) fun _ _ => ⟨.rfl, fun _ _ => .rfl⟩
  have any := (same_answer se (P := fun _ => True) (Q := fun _ => True) fun _ _ => ⟨.rfl, fun _ _ => .rfl⟩).2
  have this := (same_answer se fun t l => ⟨has_mute (h := h) (idle t l).1, fun e x' => has_mute (h := h) ((idle t l).2 e x')⟩).1
  cases y <;> first | (simp only [equal, same, any]; done) | exact .rfl | exact this
/-- Whoever once managed did not begin to by a word that lets nobody in. -/
theorem was_mute {p : Part} (k : nobody c h x.who ∨ (x.part = p → (people c).does x = .nothing)) (w : Who) : c.Was (At (.record x :: h) p) w ↔ c.Was (At h p) w := by
  have was : ∀ {w}, c.Was (At h p) w → w ∈ c.first ∨ ∃ g, Here h g ∧ (people c).lets g w := fun a => by cases a with | first _ m => exact .inl m | given g _ t _ i => exact .inr ⟨g, t.1, i⟩
  constructor
  · intro a; induction a with
    | first w m => exact .first w m
    | given g w t _ i ih =>
      refine .given g w ⟨⟨(List.mem_cons.mp t.1.1).resolve_left fun z => ?_, t.1.2⟩, t.2⟩ ih i
      cases z
      rcases k with k | k
      · exact (was ih).elim k.1 fun ⟨g, a, b⟩ => k.2 g a b
      · have := k t.2; rcases i with i | ⟨_, i, _⟩ <;> rw [this] at i <;> cases i
  · intro a; induction a with
    | first w m => exact .first w m
    | given g w t _ i ih => exact .given g w ⟨⟨.tail _ t.1.1, t.1.2⟩, t.2⟩ ih i
end
theorem act_does {x : Record} (act : ¬ x.isWord) : (people c).does x = .nothing := by
  show x.managers = _; unfold Record.managers; split
  · exact absurd ⟨_, ‹_›⟩ act
  · exact absurd ⟨_, ‹_›⟩ act
  · exact absurd ⟨_, ‹_›⟩ act
  · rfl
theorem act_far {x : Record} (act : ¬ x.isWord) (w : Who) (y : Right) : Far x w y := ⟨fun _ _ e => act ⟨_, e⟩, fun _ e => act ⟨_, e⟩⟩

/-- **Equal managers keep every law of the interface.** -/
theorem equal_lawful (c : Choice) : (equal c).Lawful where
  entitled := fun ⟨_, m, b, k⟩ e t => by rw [b] at e; cases e; exact k _ t
  here := fun ⟨a, m, b, _⟩ => ⟨a, m, b⟩
  near {p h k} g := by
    have e {q} (n : Near p q) : At h q = At k q := at_eq g n
    have l : At h (c.list p) = At k (c.list p) := e (list_near c p)
    have o : At h p = At k p := e (.inl rfl)
    refine ⟨fun s n => ?_, fun r q => ?_, fun w => ⟨rfl, fun x => ?_⟩⟩
    · have a : At h (c.list s.part) = At k (c.list s.part) := e (by rcases n with n | n <;> rw [n] <;> first | exact list_near c p | (unfold Choice.list; split <;> exact .inr rfl))
      have b : At h s.part = At k s.part := e n
      have m : mayDo c h s = mayDo c k s := by funext x; cases x <;> simp only [mayDo, a, b]
      show _ ∧ _ ↔ _ ∧ _; rw [m]
      exact and_congr_left fun _ => ⟨fun x => ⟨(g (.record s) ⟨x.2, n⟩).mp x.1, x.2⟩, fun x => ⟨(g (.record s) ⟨x.2, n⟩).mpr x.1, x.2⟩⟩
    · subst q; exact ⟨fun x => by cases x <;> simp only [equal, mayDo, shutOut, l, o, and_self], by simp only [equal, l, o]⟩
    · cases x <;> simp only [equal, l, o]
  device _ _ _ := .rfl
  one {h r x} m o := by cases x <;> first | exact o (yes_maybe m) | exact o m
  idle {h s} wo mute no := by
    by_cases home_ : s.doc = home
    · by_cases n : nobody c h s.who
      · have m := nobody_mute n
        exact ⟨fun r x => (may_mute (m _).1 fun t l => ⟨.inr (.inr ((m _).2 t l).1), fun e x' => .inr (.inr (((m _).2 t l).2 e x'))⟩).1,
          fun w p x => now_mute (m _).1 fun t l => ⟨.inr (.inr ((m _).2 t l).1), fun e x' => .inr (.inr (((m _).2 t l).2 e x'))⟩⟩
      · have ⟨m1, m2⟩ := not_or.mp fun t => mute ⟨n, t⟩
        have se : ∀ p, c.SameEnd (At h (c.list p)) (At (.record s :: h) (c.list p)) := fun p => dumb_mute fun e => by
          have := not_or.mp fun t => m1 ⟨by rw [e, list_list], t⟩
          rw [e] at this; exact ⟨Classical.not_not.mp this.1, this.2⟩
        -- it gives or ends nothing, or it counts nowhere
        have un : ∀ w y, Far s w y ∨ c.Unkept (At h (c.list s.part)) s := fun w y => (Classical.em _).imp id fun nf => Classical.byContradiction fun nu => m2 ⟨⟨w, y, nf⟩, fun may => ?_, nu⟩
        · have idle : ∀ p w y, ∀ t, c.Last (At h (c.list p)) t → Idle s p w y t.roll ∧ ∀ e, Ends (people c) t.roll (Live (people c) (At h (c.list p)) t) e → Idle s p w y e := fun p w y t l => by
            by_cases e : s.part = p
            · subst e; exact (un w y).elim (fun f => ⟨.inl f, fun _ _ => .inl f⟩) fun u => ⟨.inr (.inr (u t l).1), fun e x' => .inr (.inr ((u t l).2 e x'))⟩
            · exact ⟨.inr (.inl e), fun _ _ => .inr (.inl e)⟩
          exact ⟨fun r x => (may_mute (se _) (idle _ _ _)).1, fun w p x => now_mute (se _) (idle _ _ _)⟩
        · have same := (same_answer (se s.part) (P := (·.kept s)) (Q := (·.kept s)) fun _ _ => ⟨.rfl, fun _ _ => .rfl⟩).1
          obtain ⟨m, b⟩ := wo
          refine no ⟨⟨.head _, home_⟩, m, b, fun z t => ?_⟩
          have : z = .manage := by
            have : (∃ t l, m = .give w y t l) ∨ ∃ l, m = .stop w y l := Classical.byContradiction fun q => nf
              ⟨fun t l e => q (.inl ⟨t, l, by rw [b] at e; cases e; rfl⟩), fun l e => q (.inr ⟨l, by rw [b] at e; cases e; rfl⟩)⟩
            rcases this with ⟨_, _, rfl⟩ | ⟨_, rfl⟩ <;> (cases t; rfl)
          subst this; exact same.mpr may
    · have e : ∀ p, At (.record s :: h) p = At h p := fun p => at_less fun q => home_ q.1
      exact ⟨fun r x => by cases x <;> simp only [equal, mayDo, e], fun w p x => by cases x <;> simp only [equal, e]⟩
  quiet {h s r x} _ no := by
    by_cases n : nobody c h s.who
    · have m := nobody_mute n
      have a := may_mute (r := r) (y := x) (m _).1 fun t l => ⟨.inr (.inr ((m _).2 t l).1), fun e x' => .inr (.inr (((m _).2 t l).2 e x'))⟩
      refine ⟨a.1, a.2, fun _ => ?_⟩
      have w := was_mute (p := c.list r.part) (.inl n)
      show _ ∨ _ ↔ _ ∨ _
      simp only [w]
      refine or_congr .rfl (exists_congr fun g => exists_congr fun t => exists_congr fun l => ⟨fun ⟨i, b, d⟩ => ⟨⟨⟨(List.mem_cons.mp i.1.1).resolve_left fun z => ?_, i.1.2⟩, i.2⟩, b, d⟩,
        fun ⟨i, b, d⟩ => ⟨⟨⟨.tail _ i.1.1, i.1.2⟩, i.2⟩, b, d⟩⟩)
      cases z; cases b with | first _ m => exact n.1 m | given g _ t _ i => exact n.2 g t.1 i
    · have ⟨m1, m2⟩ := not_or.mp fun t => no ⟨n, t⟩
      have se : c.SameEnd (At h (c.list r.part)) (At (.record s :: h) (c.list r.part)) := dumb_mute fun e =>
        have := not_or.mp fun t => m1 ⟨e, t⟩; ⟨Classical.not_not.mp this.1, this.2⟩
      have idle : ∀ e : Roll Record, Idle s r.part r.who x e := fun e => (Classical.em (s.part = r.part)).elim (fun q => .inl (Classical.byContradiction fun f => m2 ⟨q, f⟩)) fun q => .inr (.inl q)
      have a := may_mute (r := r) (y := x) se fun t _ => ⟨idle _, fun e _ => idle e⟩
      refine ⟨a.1, a.2, fun ex => ?_⟩
      have w := was_mute (c := c) (h := h) (x := s) (p := c.list r.part) (.inr fun e => Classical.byContradiction fun q => m1 ⟨e, .inl q⟩)
      show _ ∨ _ ↔ _ ∨ _
      simp only [w]
      refine or_congr .rfl (exists_congr fun g => exists_congr fun t => exists_congr fun l => ⟨fun ⟨i, b, d⟩ => ⟨⟨⟨(List.mem_cons.mp i.1.1).resolve_left fun z => ?_, i.1.2⟩, i.2⟩, b, d⟩,
        fun ⟨i, b, d⟩ => ⟨⟨⟨.tail _ i.1.1, i.1.2⟩, i.2⟩, b, d⟩⟩)
      cases z; subst ex; exact m2 ⟨i.2, fun f => f.1 _ _ d⟩
  still {h x} act mute := by
    have none := act_does (c := c) act
    have se : ∀ p, c.SameEnd (At h (c.list p)) (At (.record x :: h) (c.list p)) := fun p => by
      by_cases n : nobody c h x.who
      · exact (nobody_mute n _).1
      · exact dumb_mute fun e => ⟨none, fun sp => mute ⟨n, .inl ⟨by rw [e, list_list], .inr (e ▸ sp)⟩⟩⟩
    have idle : ∀ p w y (e : Roll Record), Idle x p w y e := fun p w y e => .inl (act_far act w y)
    have may := fun r y => may_mute (r := r) (y := y) (se r.part) fun t _ => ⟨idle _ _ _ _, fun e _ => idle _ _ _ e⟩
    refine ⟨fun s => ?_, fun r => ⟨may r, ?_⟩, fun w p => ⟨rfl, fun y => now_mute (se p) fun t _ => ⟨idle _ _ _ _, fun e _ => idle _ _ _ e⟩⟩⟩
    · show _ ∧ _ ↔ _ ∧ _
      simp only [(may s _).1]
      refine and_congr_left fun ⟨_, b, _⟩ => ⟨fun ⟨i, d⟩ => ⟨(List.mem_cons.mp i).resolve_left fun q => act (by cases q; exact ⟨_, b⟩), d⟩, fun ⟨i, d⟩ => ⟨.tail _ i, d⟩⟩
    · show _ ∨ _ ↔ _ ∨ _
      simp only [was_mute (c := c) (h := h) (p := c.list r.part) (.inr fun _ => none)]
      exact or_congr .rfl (exists_congr fun g => exists_congr fun t => exists_congr fun l => ⟨fun ⟨i, b, d⟩ => ⟨⟨⟨(List.mem_cons.mp i.1.1).resolve_left fun z => by cases z; exact act ⟨_, d⟩, i.1.2⟩, i.2⟩, b, d⟩,
        fun ⟨i, b, d⟩ => ⟨⟨⟨.tail _ i.1.1, i.1.2⟩, i.2⟩, b, d⟩⟩)
  somebody h := by
    by_cases v : ∃ v, c.Yes (At h (c.list everywhere)) (·.has v)
    · obtain ⟨w, y⟩ := v; exact ⟨w, .inl y⟩
    · by_cases e : c.Maybe (At h (c.list everywhere)) fun _ => True
      · obtain ⟨t, l, e, x, _⟩ := e
        have first : ∃ p, (start (people c) (· ∈ c.first)).roll.has p := by
          cases f : c.first with | nil => exact absurd f c.some | cons a l => exact ⟨a, by simp [start, Ecrdt.Equal.opening]⟩
        obtain ⟨w, hw⟩ := Ecrdt.Equal.ends_somebody (Ecrdt.Equal.goes_somebody first l.1) x
        exact ⟨w, .inr ⟨v, .inl ⟨t, l, e, x, hw⟩⟩⟩
      · cases f : c.first with | nil => exact absurd f c.some | cons a l => exact ⟨a, .inr ⟨v, .inr ⟨e, by rw [f]; exact .head _⟩⟩⟩
  settled {h s q l} b x later := by
    obtain ⟨a, m, e, y⟩ := x
    rw [b] at e; cases e
    exact ⟨⟨List.mem_append_left _ a.1, a.2⟩, _, b, fun x t => by cases t; exact y .settle rfl⟩
  dropped {h s n} b x later := by
    obtain ⟨a, m, e, y⟩ := x
    rw [b] at e; cases e
    exact ⟨⟨List.mem_append_left _ a.1, a.2⟩, _, b, fun x t => by cases t; exact y .settle rfl⟩

/-! ## How close the last three laws are

    A way of deciding keeps `idle`, `quiet` and `still` at once if it says that every word and every act may tell something. Then the laws promise nothing, and so nothing that is proved of the
    library from them does either. So this says when nothing is told. -/

/-- **In a part whose managers are those of the whole document no act is testimony.** With one list for all, that is every part. -/
theorem no_testimony {h : List Fact} {x : Record} (act : ¬ x.isWord) (other : c.list x.part ≠ x.part) : ¬ (equal c).tells h x :=
  fun t => t.2.elim (fun t => other t.1) fun t => let ⟨⟨w, y, f⟩, _⟩ := t; f (act_far act w y)
/-- **And where no two changes of managers were made apart, none is anywhere.** -/
theorem calm {h : List Fact} {x : Record} (act : ¬ x.isWord) (row : ∀ a b, At h x.part a → At h x.part b → (people c).does a ≠ .nothing → (people c).does b ≠ .nothing → (people c).knows a b ∨ (people c).knows b a) :
    ¬ (equal c).tells h x :=
  fun t => t.2.elim (fun t => t.2.elim (fun d => d (act_does act)) fun ⟨a, b, ha, hb, da, db, n1, n2, _⟩ => (row a b ha hb da db).elim n1 n2) fun t => let ⟨⟨w, y, f⟩, _⟩ := t; f (act_far act w y)
/-- Nor is one whose maker had heard of all the changes that are here. -/
theorem heard_all {h : List Fact} {x : Record} (act : ¬ x.isWord) (all : ∀ a, At h x.part a → (people c).does a ≠ .nothing → (people c).knows x a) : ¬ (equal c).tells h x :=
  fun t => t.2.elim (fun t => t.2.elim (fun d => d (act_does act)) fun ⟨_, b, _, hb, _, db, _, _, _, k⟩ => k (all b hb db)) fun t => let ⟨⟨w, y, f⟩, _⟩ := t; f (act_far act w y)

/-! ## What a device writes has the force that it should have

    These are two of the three laws of `Deciding.Writes`, one of them with two conditions more. -/

theorem kept_own {h : List Fact} {q : Part} {r : Record} (heard : ∀ s, At h q s → (people c).after r s) {t : Point Record} (l : c.Last (At h q) t) :
    Ecrdt.Equal.Own (people c) t.roll r ∧ ∀ e, Ends (people c) t.roll (Live (people c) (At h q) t) e → Ecrdt.Equal.Own (people c) e r :=
  have base := Ecrdt.Equal.goes_own heard (show Ecrdt.Equal.Own (people c) (start (people c) (· ∈ c.first)).roll r from Iff.rfl) l.1
  ⟨base, fun _ en => Ecrdt.Equal.ends_own (fun n lv => heard n lv.here) base en⟩
theorem yes_mono {T : Record → Prop} {P Q : Roll Record → Prop} (up : ∀ t, c.Last T t → (P t.roll → Q t.roll) ∧ ∀ e, Ends (people c) t.roll (Live (people c) T t) e → P e → Q e) (y : c.Yes T P) : c.Yes T Q :=
  let ⟨t, l, ⟨e, en, k⟩, more⟩ := y; ⟨t, l, ⟨e, en, (up t l).2 e en k⟩, more.imp (fun a e en => (up t l).2 e en (a e en)) (up t l).1⟩
/-- **Whoever may do something can also show that they may**, managers and everybody else. Something new counts, if it is made by somebody who has that right now, names what gave it to them, and
    all that they had heard about the list. In the interface it is enough to have heard of the words that count (`Writes.cited`). Here it takes those that are open or refused too, and the
    wording of RIGHTS-38 has to say so. And changing who manages takes a place on the list that is not open. The interface has no word for that difference. -/
theorem equal_cited {h : List Fact} {w : Who} {p : Part} {r : Record} {x : Right} (now : (equal c).now h w p x) (certain : x = .manage → c.Yes (At h (c.list p)) (·.has w)) (by_ : r.who = w) (at_ : r.part = p)
    (under : ∀ n ∈ (equal c).cites h w p x, n ∈ r.under) (heard : ∀ s, At h (c.list p) s → (people c).after r s) : (equal c).may h r x := by
  subst at_ by_
  have up : ∀ e : Roll Record, Ecrdt.Equal.Own (people c) e r → e.has r.who → e.kept r := fun _ o h => o.mpr h
  have cited : ∀ {e : Roll Record} {y g t}, Gives (At h r.part) e r.who y g t → g.name ∈ (equal c).cites h r.who r.part y := by
    rintro e y g t ⟨a, _, l, d⟩
    exact List.mem_filterMap.mpr ⟨.record g, a.1.1, by dsimp only; rw [d]; simp [a.2]⟩
  have given : ∀ {y} {e : Roll Record}, y = x → Ecrdt.Equal.Own (people c) e r → (e.has r.who ∨ ∃ g t, Gives (At h r.part) e r.who y g t ∧ ∀ d l, Stops (At h r.part) e r.who y d l → (people c).knows g d) →
      e.kept r ∨ ∃ g t, Gives (At h r.part) e r.who y g t ∧ (g.name ∈ r.under ∨ r.name ∈ t) ∧ ∀ d l, Stops (At h r.part) e r.who y d l → (people c).knows g d ∨ r.name ∈ l := by
    rintro y e rfl o (h | ⟨g, t, gi, all⟩)
    · exact .inl (o.mpr h)
    · exact .inr ⟨g, t, gi, .inl (under _ (cited gi)), fun d l s => .inl (all d l s)⟩
  cases x
  case settle => exact now
  case manage => exact yes_mono (fun t l => ⟨(kept_own heard l).1.mpr, fun e en => ((kept_own heard l).2 e en).mpr⟩) (certain rfl)
  all_goals exact yes_mono (fun t l => ⟨given rfl (kept_own heard l).1, fun e en => given rfl ((kept_own heard l).2 e en)⟩) now
/-- And what somebody signs about managers whose own place is open is not refused. It waits. -/
theorem equal_waits {h : List Fact} {w : Who} {p : Part} {r : Record} (may_be : c.Maybe (At h (c.list p)) (·.has w)) (by_ : r.who = w) (at_ : r.part = p)
    (heard : ∀ s, At h (c.list p) s → (people c).after r s) : ¬ (equal c).out h r .manage := by
  subst at_ by_
  obtain ⟨t, l, e, en, k⟩ := may_be
  exact fun out => out ⟨t, l, e, en, ((kept_own heard l).2 e en).mpr k⟩
/-- **An ending holds against all that it does not name.** -/
theorem equal_held {h : List Fact} {w : Who} {p : Part} {x : Right} {s : Record} {l : List Name} (b : s.body = .says (.stop w x l)) (ne : x ≠ .settle) (e : (equal c).ends h s w p x) :
    ¬ c.Maybe (At h (c.list p)) (has (At h p) w x) ∧ ∀ r, r.who = w → r.part = p → r.name ∉ l → ¬ (equal c).may h r x := by
  obtain ⟨_, _, l', b', _, no, all⟩ := e
  have : l' = l := by rw [b] at b'; cases b'; rfl
  subst this
  refine ⟨no, fun r hr hp hn m => ?_⟩
  subst hp
  cases x <;> first | exact absurd rfl ne | exact all r hr rfl hn (yes_maybe m)

/-! ## What an application shows, and who gets what is new

    Neither is asked by the interface as it is. Managers in ranks need the first for nothing, because there nothing is ever open. They need the second as much as these do. -/

/-- It may be so, as far as anybody can say. -/
def could (c : Choice) (h : List Fact) (w : Who) (p : Part) (x : Right) : Prop := c.Maybe (At h (c.list p)) (has (At h p) w x)
def sure (c : Choice) (h : List Fact) (w : Who) (p : Part) (x : Right) : Prop := could c h w p x ∧ ¬ c.Maybe (At h (c.list p)) fun e => ¬ has (At h p) w x e
/-- And it may not be. This is what is shown as undecided, and whoever is `sure` to manage can decide it (`Settles.alone`). -/
def open_ (c : Choice) (h : List Fact) (w : Who) (p : Part) (x : Right) : Prop := could c h w p x ∧ ¬ sure c h w p x
open Classical in
/-- What somebody had heard when they signed `n`. -/
noncomputable def seen (h : List Fact) (n : Record) : List Fact := h.filter fun | .record r => decide (n.knows r) | _ => false
/-- **Whom `me` seals to.** Those who may read now. But if `me` ever signed something when they knew that somebody was out, then not that person, whatever turns up, until `me` has signed
    something when it was certain that they were in again. So a late claim that opens a quarrel brings nobody back to what those write who had heard of the removal. -/
def sealsTo (c : Choice) (h : List Fact) (me w : Who) (p : Part) : Prop := (equal c).now h w p .read ∧
  ∀ n, Here h n → (n.part = p ∨ n.part = c.list p) → n.who = me → ¬ could c (seen h n) w p .read → ∃ n', Here h n' ∧ (n'.part = p ∨ n'.part = c.list p) ∧ n'.who = me ∧ (people c).after n' n ∧ sure c (seen h n') w p .read
theorem not_brought_back {h : List Fact} {me w : Who} {p : Part} {n : Record} (here : Here h n) (at_ : n.part = p) (by_ : n.who = me) (knew : ¬ could c (seen h n) w p .read)
    (since : ∀ n', Here h n' → n'.who = me → (people c).after n' n → ¬ sure c (seen h n') w p .read) : ¬ sealsTo c h me w p := fun s =>
  let ⟨n', a, _, b, d, e⟩ := s.2 n here (.inl at_) by_ knew; since n' a b d e
end Ecrdt.One
