import Behind
import Alike
import Settles
import Acts
import Rest
/-! **The equal managers stand behind the interface of the whole library** (`Deciding`, as it is in `whole/Behind.lean`), whatever an application chooses.

    Everything that the rest of the model asks is answered from the rolls that can come out (`Rule.Comes`). An answer is *yes* if it is so whichever of two came first, or if it was so when
    everything was last fixed and still is in one case. It is *no* if it is so in no case. Otherwise nobody can say yet, and `may` and `out` are both false.

    **One list for the whole document.** Who manages is said about `everywhere`, unless a part has a list of its own (`own`). So two people who put each other out do not end up as managers of
    one part each. Whoever wants to confirm a change of managers says so in the part that the list is about, with `heardOf`, or with anything else that they sign there. Rights to
    read, add and so on are given and ended part by part, by whoever manages it.

    **And what somebody did stays part by part.** Alice puts Bob out, once for the whole document. His recipe in the kitchen notes stays if her ending honours it. She cannot name it there, because whoever reads what is said about everybody would
    learn how much he did in the kitchen. So her device first writes one list for each part, a `stop` of the same person in that part, with what stays. The ending names these lists (`Honoured`). By itself such a list does nothing. Where it takes several to put somebody out,
    something goes only if as many let it go (`Equal.Gone`).

    An application chooses `first`, who manages at the beginning, and `settlers`, who settle what came too late and let go of news. These two are for good (`settled`, `dropped`), and
    `Cannot.settling_needs_names` says why no manager's word can be that. And it chooses how many it takes (`takes`), and whether somebody owns the document (`owner`).

    Not in here, as in `ranked`: devices, agents, invitations. Each is a layer around a way of deciding. -/
namespace Ecrdt.One.Equals
open Ecrdt.Equal (Signed Roll Point Goes Next Ends Live Comes start Works)

/-- What a record says about who manages. A right to manage that is given with a list of people, in `place`, says that these manage, and takes more than half. -/
def _root_.Ecrdt.One.Record.managers (r : Record) : Ecrdt.Equal.Does := match r.body with
  | .says (.give q .manage _ l) => if l = [] then .in_ q else .these l
  | .says (.stop q .manage _) => .out q
  | .says (.hand q _ _) => .hand q
  | _ => .nothing
/-- What stays of what somebody did whom this word puts out: what an ending lists, and what comes with a signed list of managers for those who are not on it. -/
def _root_.Ecrdt.One.Record.stays (r : Record) : List Name := match r.body with | .says (.stop _ .manage l) => l | .says (.give _ .manage t (_ :: _)) => t | _ => []

structure Choice where
  first : List Who
  some : first ≠ []
  settlers : List Who := []
  own : Part → Bool := fun _ => false
  /-- How many managers have to say the same before one is let in or put out. -/
  takes : Nat := 1
  /-- Whose the document is, if it is anybody's. It has to be one of `first`. They can go, and cannot hand it on (`Handing`). -/
  owner : Option Who := none
/-- `n` leaves `m` standing: it lists it, or it names a list on which it stands, whoever wrote that. `R` are the records of the part that `m` is in. -/
def Leaves (R : Record → Prop) (n m : Record) : Prop := m.name ∈ n.stays ∨ ∃ d l, R d ∧ d.name ∈ n.stays ∧ d.body = .says (.stop m.who .manage l) ∧ m.name ∈ l
/-- Who made a record, and what it says about managers, under what the application chose. The part matters only for what an ending lets stand there. -/
def signed (c : Choice) (R : Record → Prop) : Signed Record where
  takes := c.takes
  owner := c.owner
  by_ := Record.who
  does := Record.managers
  knows n m := n = m ∨ n.heeds m
  self _ := .inl rfl
  -- Nobody can have named what was made by somebody who had already heard of it.
  spares n m := n = m ∨ Leaves R n m ∧ ((m = n ∨ m.heeds n) → n = m ∨ n.heeds m)
  spares_self _ := .inl rfl
  early := fun _ _ s k => s.elim .inl fun s => s.2 k
  own r := r.run = none
/-- The same, where nothing is asked about what stays. -/
abbrev people (c : Choice) : Signed Record := signed c fun _ => False
namespace Choice
variable (c : Choice)
/-- The list that says who manages this part. -/
def list (p : Part) : Part := if c.own p then p else everywhere
/-- Who manages is said where the list is. Everything else where it is about. -/
def saidIn (p : Part) (x : Right) : Part := if x = .manage then c.list p else p
section
/- `h` is what is here, and `p` the part that is asked about. -/
variable (h : List Fact) (p : Part)
/-- From here on nothing more is fixed. -/
def Last (t : Point Record) : Prop := Goes (signed c (At h p)) (At h (c.list p)) (start (signed c (At h p)) (· ∈ c.first)) t ∧ ∀ K, ¬ Next (signed c (At h p)) (At h (c.list p)) t K
/-- This can come out. -/
def End (t : Point Record) (e : Roll Record) : Prop := Ends (signed c (At h p)) t.roll (Live (signed c (At h p)) (At h (c.list p)) t) e
def Yes (P : Roll Record → Prop) : Prop := ∃ t, c.Last h p t ∧ (∃ e, c.End h p t e ∧ P e) ∧ ((∀ e, c.End h p t e → P e) ∨ P t.roll)
def Maybe (P : Roll Record → Prop) : Prop := ∃ t, c.Last h p t ∧ ∃ e, c.End h p t e ∧ P e
end

/-- An ending of this right that counts, by somebody who managed. -/
def Stops (R : Record → Prop) (e : Roll Record) (w : Who) (x : Right) (d : Record) (l : List Name) : Prop := R d ∧ e.kept d ∧ d.body = .says (.stop w x l)
def Gives (R : Record → Prop) (e : Roll Record) (w : Who) (x : Right) (g : Record) (t : List Name) : Prop := R g ∧ e.kept g ∧ ∃ l, g.body = .says (.give w x t l)
/-- Whoever manages may do anything. Anybody else has what a manager gave them, by one permission whose maker had heard of every ending (RIGHTS-39). `R` are the records of the part. -/
def has (R : Record → Prop) (w : Who) : Right → Roll Record → Prop
  | .manage, e => e.has w
  | x, e => e.has w ∨ ∃ g t, Gives R e w x g t ∧ ∀ d l, Stops R e w x d l → g = d ∨ g.heeds d
/-- The same for one record: it was made under that permission, or the permission openly takes it in, and every ending that the permission does not name honours it. -/
def for_ (R : Record → Prop) (r : Record) : Right → Roll Record → Prop
  | .manage, e => e.kept r
  | x, e => e.kept r ∨ ∃ g t, Gives R e r.who x g t ∧ (g.name ∈ r.under ∨ r.name ∈ t) ∧ ∀ d l, Stops R e r.who x d l → (g = d ∨ g.heeds d) ∨ r.name ∈ l
/-- They managed once. They began the document, or somebody who once managed let them in as a manager, whatever became of either since. `T` are the records of the list. -/
inductive Was (T : Record → Prop) : Who → Prop where
  | first (w) (h : w ∈ c.first) : Was T w
  | given (g w) (here : T g) (by_ : Was T g.who) (is : (people c).lets g w) : Was T w
/-- From here on the same can come out. -/
def SameEnd (h k : List Fact) (p : Part) : Prop := (∀ t, c.Last k p t ↔ c.Last h p t) ∧ ∀ t, c.Last h p t → ∀ e, c.End k p t e ↔ c.End h p t e
/-- In none of them does this word count. -/
def Unkept (h : List Fact) (p : Part) (x : Record) : Prop := ∀ t, c.Last h p t → ¬ t.roll.kept x ∧ ∀ e, c.End h p t e → ¬ e.kept x
end Choice
open Choice
/-- They did not begin the document, and nobody who could ever let them in as a manager, in any part. Whoever says that of themselves is still nobody. -/
def nobody (c : Choice) (h : List Fact) (w : Who) : Prop := ¬ c.Was (Here h) w
theorem was_up {c : Choice} {T U : Record → Prop} (up : ∀ r, T r → U r) {w : Who} (a : c.Was T w) : c.Was U w := by
  induction a with | first w m => exact .first w m | given g w t _ i ih => exact .given g w (up g t) ih i
/-- It says what somebody did there, and a word about managers names it, by somebody who may have had a say. So then it makes a difference, whoever wrote it. -/
def Named (c : Choice) (h : List Fact) (x : Record) : Prop := x.managers ≠ .nothing ∧ ∃ n, At h (c.list x.part) n ∧ x.name ∈ n.stays ∧ ¬ nobody c h n.who
/-- It neither gives this person this right nor ends it. -/
def Far (x : Record) (w : Who) (y : Right) : Prop := (∀ t l, x.body ≠ .says (.give w y t l)) ∧ ∀ l, x.body ≠ .says (.stop w y l)

/-- To settle is for those whom the beginning names. For everything else it is as the list has it. -/
def mayDo (c : Choice) (h : List Fact) (r : Record) : Right → Prop
  | .settle => r.who ∈ c.settlers
  | x => c.Yes h r.part (for_ (At h r.part) r x)
def shutOut (c : Choice) (h : List Fact) (r : Record) : Right → Prop
  | .settle => r.who ∉ c.settlers
  | x => ¬ c.Maybe h r.part (for_ (At h r.part) r x)
/-- Who has this right from now on. -/
def nowHas (c : Choice) (h : List Fact) (w : Who) (p : Part) : Right → Prop
  /- Whoever is in an open quarrel is still there. What they say about managers meanwhile waits. If nobody is there for certain or has stayed from before, it is whoever may be. -/
  | .manage => c.Yes h p (·.has w) ∨ (¬ ∃ v, c.Yes h p (·.has v)) ∧ (c.Maybe h p (·.has w) ∨ (¬ c.Maybe h p fun _ => True) ∧ w ∈ c.first)
  | .settle => w ∈ c.settlers
  | x => c.Yes h p (has (At h p) w x)
/-- It may be so, as far as anybody can say. -/
def could (c : Choice) (h : List Fact) (w : Who) (p : Part) (x : Right) : Prop := c.Maybe h p (has (At h p) w x)
def sure (c : Choice) (h : List Fact) (w : Who) (p : Part) (x : Right) : Prop := could c h w p x ∧ ¬ c.Maybe h p fun e => ¬ has (At h p) w x e
/-- And it may not be. This is what is shown as undecided, and whoever is `sure` to manage can decide it (`Settles.alone`), or as many as it takes (`Settles.settle`). -/
def open_ (c : Choice) (h : List Fact) (w : Who) (p : Part) (x : Right) : Prop := x ≠ .settle ∧ could c h w p x ∧ ¬ sure c h w p x
open Classical in
/-- What somebody had heard when they signed `n`. -/
noncomputable def seen (h : List Fact) (n : Record) : List Fact := h.filter fun | .record r => decide (n = r ∨ n.heeds r) | _ => false
/-- **Whom `me` seals to.** Those who may read now. But if `me` ever signed something when they knew that somebody was out, then not that person, whatever turns up, until `me` has signed
    something when it was certain that they were in again. So a late claim that opens a quarrel brings nobody back to what those write who had heard of the removal. -/
def sealsTo (c : Choice) (h : List Fact) (me w : Who) (p : Part) : Prop := nowHas c h w p .read ∧
  ∀ n, Here h n → (n.part = p ∨ n.part = c.list p) → n.who = me → ¬ could c (seen h n) w p .read → ∃ n', Here h n' ∧ (n'.part = p ∨ n'.part = c.list p) ∧ n'.who = me ∧ (people c).after n' n ∧ sure c (seen h n') w p .read
/-- A list for another part, of what this person did there and still counts. -/
def Lists (c : Choice) (h : List Fact) (w : Who) (p : Part) (d : Record) : Prop :=
  Here h d ∧ d.part ≠ p ∧ c.list d.part = p ∧ ∃ l, d.body = .says (.stop w .manage l) ∧ ∀ m ∈ l, ∃ r, Head h r ∧ r.part = d.part ∧ r.name = m ∧ r.who = w ∧ c.Yes h d.part (·.kept r)
def equal (c : Choice) : Deciding where
  counts h s := Here h s ∧ ∃ m, s.body = .says m ∧ ∀ x, m.takes = Option.some x → mayDo c h s x
  may := mayDo c
  /- **What has not come yet is no ground.** Dana was let in by Alice, and types a letter. Bob's phone gets the letter first. It names the permission that is missing, so it waits. -/
  out h r x := shutOut c h r x ∧ (x = .settle ∨ Rooted (Here h) r)
  now := nowHas c
  acts _ _ _ := True
  once h r := c.Was (At h (c.list r.part)) r.who ∨ ∃ g t l, At h r.part g ∧ c.Was (At h (c.list r.part)) g.who ∧ g.body = .says (.give r.who .add t l)
  most _ _ _ := 100000
  /- A word concerns whoever it is about. One about who manages concerns everybody, and so does one whose maker had heard of one of two such words and not of the other. In a part that has no list of its own a word about who manages
     says what stays there of what somebody did, and that can be a permission that others go by. -/
  say h s r x := ¬ nobody c h s.who ∧ (s.part = c.list r.part ∧ ((people c).does s ≠ .nothing ∨ Ecrdt.Equal.Splits (people c) (At h (c.list r.part)) s) ∨ s.part = r.part ∧ ((people c).does s ≠ .nothing ∨ ¬ Far s r.who x)) ∨
    s.part = r.part ∧ Named c h s ∨ Leans (.record s :: h) r s.name
  /- **An act is testimony only where two changes of managers were made apart from each other, and its maker had heard of one of them and not of the other.** So most acts never are, and in
     a part whose managers are those of the whole document none is. Also a word tells something if it is about managers, or if it is itself open whether it counts. -/
  tells h x := Named c h x ∨ ¬ nobody c h x.who ∧ ((people c).does x ≠ .nothing ∨ c.list x.part = x.part ∧ Ecrdt.Equal.Splits (people c) (At h x.part) x ∨ (∃ w y, ¬ Far x w y) ∧ ¬ mayDo c h x .manage ∧ ¬ c.Unkept h x.part x)
  /- Nobody ends the right to settle. And where nothing at all can come out, nothing ends anything. That is so only if somebody named what did not exist yet. -/
  ends h d w p x := Here h d ∧ d.part = c.saidIn p x ∧ (∃ l, d.body = .says (.stop w x l)) ∧ (x ≠ .settle ∧ c.Maybe h p (·.kept d) ∧ ¬ c.Maybe h p fun e => ¬ e.kept d) ∧
    (¬ c.Maybe h p (has (At h p) w x)) ∧ ∀ r, r.who = w → r.part = p → ¬ Honoured h d r.name → ¬ c.Maybe h p (for_ (At h p) r x)
  cites h w p x := h.filterMap fun | .record g => (match g.body with | .says (.give q y _ _) => if g.doc = home ∧ g.part = p ∧ q = w ∧ y = x then Option.some g.name else none | _ => none) | _ => none
  /- What they did in this part that counts. And if it ends that they manage, the lists of what they did in others. -/
  due h w p x n := (∃ r, Head h r ∧ r.part = p ∧ r.name = n ∧ r.who = w ∧ c.Yes h p (for_ (At h p) r x)) ∨ x = .manage ∧ ∃ d, Lists c h w p d ∧ d.name = n
  first := c.first ++ c.settlers
  open_ := open_ c
  sealsTo := sealsTo c
  saidIn := c.saidIn
  takes := c.takes
  owner h p o := c.Maybe h p fun e => ∀ v, e.owner v ↔ o = Option.some v

variable {c : Choice}
theorem at_eq {p : Part} {h k : List Fact} (g : Agree p h k) {q : Part} (n : Near p q) : At h q = At k q := funext fun r => propext
  ⟨fun ⟨x, e⟩ => ⟨⟨(g (.record r) ⟨x.2, e ▸ n⟩).mp x.1, x.2⟩, e⟩, fun ⟨x, e⟩ => ⟨⟨(g (.record r) ⟨x.2, e ▸ n⟩).mpr x.1, x.2⟩, e⟩⟩
theorem list_near (c : Choice) (p : Part) : Near p (c.list p) := by unfold Choice.list; split <;> simp [Near]
theorem list_list (c : Choice) (p : Part) : c.list (c.list p) = c.list p := by unfold Choice.list; split <;> simp_all
/-- The answers for a part follow from its own records and those of its list. -/
theorem same_at {h k : List Fact} {p : Part} (a : At h p = At k p) (l : At h (c.list p) = At k (c.list p)) : c.Last h p = c.Last k p ∧ c.End h p = c.End k p ∧ c.Yes h p = c.Yes k p ∧ c.Maybe h p = c.Maybe k p := by
  have e1 : c.Last h p = c.Last k p := by unfold Choice.Last; rw [a, l]
  have e2 : c.End h p = c.End k p := by unfold Choice.End; rw [a, l]
  exact ⟨e1, e2, by unfold Choice.Yes; rw [e1, e2], by unfold Choice.Maybe; rw [e1, e2]⟩
theorem yes_maybe {h : List Fact} {p : Part} {P : Roll Record → Prop} (y : c.Yes h p P) : c.Maybe h p P := let ⟨t, l, e, _⟩ := y; ⟨t, l, e⟩
theorem last_one {h : List Fact} {p : Part} {t t' : Point Record} (l : c.Last h p t) (l' : c.Last h p t') : t = t' := (l.1.either l'.1).elim (fun i => (i.stops l.2).symm) fun i => i.stops l'.2

/-! ## What changes nothing: an act that is no testimony, and whatever is signed by somebody whom nobody ever let in -/

theorem at_more {h : List Fact} {x : Record} {p : Part} (d : x.doc = home) (e : x.part = p) : At (.record x :: h) p = fun n => n = x ∨ At h p n := funext fun r => propext
  ⟨fun ⟨⟨m, a⟩, b⟩ => (List.mem_cons.mp m).imp (fun q => by cases q; rfl) fun m => ⟨⟨m, a⟩, b⟩, fun q => q.elim (fun q => by subst q; exact ⟨⟨.head _, d⟩, e⟩) fun ⟨⟨m, a⟩, b⟩ => ⟨⟨.tail _ m, a⟩, b⟩⟩
theorem at_less {h : List Fact} {x : Record} {p : Part} (e : ¬ (x.doc = home ∧ x.part = p)) : At (.record x :: h) p = At h p := funext fun r => propext
  ⟨fun ⟨⟨m, a⟩, b⟩ => ⟨⟨(List.mem_cons.mp m).resolve_left fun q => e (by cases q; exact ⟨a, b⟩), a⟩, b⟩, fun ⟨⟨m, a⟩, b⟩ => ⟨⟨.tail _ m, a⟩, b⟩⟩
/-- Under two readings of what stays, nothing else differs. -/
theorem resigned (c : Choice) (R R' : Record → Prop) : Ecrdt.Equal.Resigned (signed c R) (signed c R') := ⟨rfl, rfl, rfl, fun _ _ _ => .rfl, rfl⟩
theorem stop_does {x : Record} {v : Who} {l : List Name} (b : x.body = .says (.stop v .manage l)) : x.managers = .out v := by unfold Record.managers; rw [b]
theorem no_stop {x : Record} (d : x.managers = .nothing) (v : Who) (l : List Name) : x.body ≠ .says (.stop v .manage l) := fun b => by rw [stop_does b] at d; cases d
/-- A record that ends nobody's right to manage is no list. -/
theorem no_list {h : List Fact} {x : Record} {p : Part} (no : x.part = p → ∀ v l, x.body ≠ .says (.stop v .manage l)) : signed c (At (.record x :: h) p) = signed c (At h p) := by
  have : ∀ n m, Leaves (At (.record x :: h) p) n m ↔ Leaves (At h p) n m := fun n m => or_congr .rfl (exists_congr fun d => exists_congr fun l => ⟨fun ⟨⟨⟨i, a⟩, b⟩, z⟩ =>
    ⟨⟨⟨(List.mem_cons.mp i).resolve_left fun e => (by cases e; exact no b _ _ z.2.1), a⟩, b⟩, z⟩, fun ⟨⟨⟨i, a⟩, b⟩, z⟩ => ⟨⟨⟨.tail _ i, a⟩, b⟩, z⟩⟩)
  unfold signed; congr 1; funext n m; rw [this n m]
theorem dumb_mute {h : List Fact} {x : Record} {p : Part} (none_ : x.part = p → ∀ v l, x.body ≠ .says (.stop v .manage l)) (no : x.part = c.list p → x.managers = .nothing ∧ ¬ Ecrdt.Equal.Splits (people c) (At h (c.list p)) x) : c.SameEnd h (.record x :: h) p := by
  unfold SameEnd Choice.Last Choice.End
  rw [no_list none_]
  by_cases e : x.doc = home ∧ x.part = c.list p
  · have last := fun t => (Ecrdt.Equal.alike_dumb (w := signed c (At h p)) (no e.2).1 (no e.2).2).last (s := start (signed c (At h p)) (· ∈ c.first)) trivial t
    rw [at_more e.1 e.2]; exact ⟨fun t => (last t).1, fun t l => (last t).2 l.1⟩
  · rw [at_less e]; exact ⟨fun _ => .rfl, fun _ _ _ => .rfl⟩
/-- Whoever nobody let in is on no roll, and nothing that matters lets them in. -/
theorem nobody_shut {h : List Fact} {v : Who} (no : nobody c h v) (w : Signed Record) (hb : w.by_ = Record.who) (hd : w.does = Record.managers) {q : Part} {J : Record → Prop} (by_ : ∀ j, J j → j.who = v) :
    Ecrdt.Equal.Shut w (At h q) J (start w (· ∈ c.first)) := by
  -- Whatever can matter was signed by somebody who once managed.
  have was : ∀ {g}, Live w (At h q) (start w (· ∈ c.first)) g → c.Was (Here h) g.who := fun l => by
    induction l with
    | on n _ _ _ may => have may : w.by_ n ∈ c.first := may; rw [hb] at may; exact .first _ may
    | through n g _ _ _ more lets _ ih => exact .given g _ more.here.1 ih (by unfold Signed.lets at lets ⊢; rwa [hd, hb] at lets)
  refine ⟨Ecrdt.Equal.start_tidy _, Ecrdt.Equal.start_owned _, fun j e => by rw [hb]; show ¬ j.who ∈ _; rw [by_ j e]; exact fun m => no (.first _ m), fun j e g l => ?_⟩
  rw [hb, by_ j e]; intro i; refine no (.given g _ l.here.1 (was l) ?_); unfold Signed.lets at i ⊢; rwa [hd] at i
theorem nobody_mute {h : List Fact} {x : Record} (no : nobody c h x.who) (p : Part) (un : x.part = p → ¬ Named c h x) : c.SameEnd h (.record x :: h) p ∧ c.Unkept h p x := by
  let w := signed c (At h p); let w' := signed c (At (.record x :: h) p)
  -- One more record, read in the new way.
  have step1 : ∀ t, (Goes w' (At (.record x :: h) (c.list p)) (start w' (· ∈ c.first)) t ∧ (∀ K, ¬ Next w' (At (.record x :: h) (c.list p)) t K) ↔ Goes w' (At h (c.list p)) (start w' (· ∈ c.first)) t ∧ ∀ K, ¬ Next w' (At h (c.list p)) t K) ∧
      (Goes w' (At h (c.list p)) (start w' (· ∈ c.first)) t → ∀ e, Ends w' t.roll (Live w' (At (.record x :: h) (c.list p)) t) e ↔ Ends w' t.roll (Live w' (At h (c.list p)) t) e) := fun t => by
    by_cases e : x.doc = home ∧ x.part = c.list p
    · rw [at_more e.1 e.2]
      exact (Ecrdt.Equal.alike_nobody (w := w') (A := At h (c.list p)) (x := x)).last ⟨nobody_shut no w' rfl rfl fun _ => congrArg _, fun m => no (.first _ m)⟩ t
    · rw [at_less e]; exact ⟨.rfl, fun _ _ => .rfl⟩
  -- And the two ways differ only in what somebody lets stand who has no say.
  have step2 := Ecrdt.Equal.re_last (w := w) (v := w') (resigned c _ _) (A := At h (c.list p)) (P := Ecrdt.Equal.Shut w (At h (c.list p)) (nobody c h ·.who)) (D := fun n => At h (c.list p) n ∧ ¬ nobody c h n.who) (fun _ _ s k => Ecrdt.Equal.shut_with s k) (fun n ⟨here, ne⟩ m => by
      refine or_congr .rfl (and_congr_left fun _ => or_congr .rfl (exists_congr fun d => exists_congr fun _ => ⟨fun ⟨⟨⟨i, a⟩, b⟩, z⟩ => ⟨⟨⟨(List.mem_cons.mp i).resolve_left fun q => (by
          cases q; exact un b ⟨by rw [stop_does z.2.1]; simp, n, by rw [b]; exact here, z.1, ne⟩), a⟩, b⟩, z⟩,
        fun ⟨⟨⟨i, a⟩, b⟩, z⟩ => ⟨⟨⟨.tail _ i, a⟩, b⟩, z⟩⟩)))
    (fun t s n l => ⟨l.here, fun e => by
      cases l with
      | on _ here new change may => exact s.out n e (s.tidy n may)
      | through _ g _ _ _ more lets _ => exact s.stay n e g more lets⟩)
    (s := start w (· ∈ c.first)) ⟨Ecrdt.Equal.start_tidy _, Ecrdt.Equal.start_owned _, fun j e m => e (.first _ m), fun j e g l i => (nobody_shut e w rfl rfl (J := (·.who = j.who)) fun _ => id).stay j rfl g l i⟩ (fun _ => False.elim)
  refine ⟨⟨fun t => (step1 t).1.trans (step2 t).1, fun t l e => ((step1 t).2 ((step2 t).1.mpr l).1 e).trans ((step2 t).2 l.1 e)⟩, fun t l => ?_⟩
  have al := Ecrdt.Equal.alike_nobody (w := w) (A := At h (c.list p)) (x := x)
  let q := (al.goes (s := start w (· ∈ c.first)) ⟨nobody_shut no w rfl rfl fun _ => congrArg _, fun m => no (.first _ m)⟩ t).2 l.1
  exact ⟨q.2, fun e en k => (Ecrdt.Equal.ends_kept en k).elim q.2 fun ⟨g, lv, i⟩ => q.1.stay x rfl g lv i⟩
section
variable {h k : List Fact} {x : Record} {p : Part}
/-- Whatever is so on the same rolls has the same answer. -/
theorem same_answer (se : c.SameEnd h k p) {P Q : Roll Record → Prop} (same : ∀ t, c.Last h p t → (P t.roll ↔ Q t.roll) ∧ ∀ e, c.End h p t e → (P e ↔ Q e)) : (c.Yes k p P ↔ c.Yes h p Q) ∧ (c.Maybe k p P ↔ c.Maybe h p Q) := by
  have ⟨l, m⟩ := se
  have en : ∀ t, c.Last h p t → ((∃ e, c.End k p t e ∧ P e) ↔ ∃ e, c.End h p t e ∧ Q e) := fun t lt =>
    exists_congr fun e => by rw [m t lt e]; exact and_congr_right fun x' => (same t lt).2 e x'
  refine ⟨exists_congr fun t => ?_, exists_congr fun t => ?_⟩ <;> rw [l t] <;> refine and_congr_right fun lt => ?_
  · refine and_congr (en t lt) (or_congr (forall_congr' fun e => ?_) (same t lt).1)
    rw [m t lt e]; exact forall_congr' fun x' => (same t lt).2 e x'
  · exact en t lt
/-- Why this word has no effect on that right. It is about something else, or about another part, or it does not count. -/
def Idle (x : Record) (p : Part) (w : Who) (y : Right) (e : Roll Record) : Prop := Far x w y ∨ x.part ≠ p ∨ ¬ e.kept x
theorem gives_mute {e : Roll Record} {w : Who} {y : Right} (k : Idle x p w y e) (g : Record) (t : List Name) : Gives (At (.record x :: h) p) e w y g t ↔ Gives (At h p) e w y g t :=
  ⟨fun ⟨⟨⟨m, a⟩, q⟩, b, l, d⟩ => ⟨⟨⟨(List.mem_cons.mp m).resolve_left fun z => by cases z; exact k.elim (fun f => f.1 t l d) fun k => k.elim (fun k => k q) fun k => k b, a⟩, q⟩, b, l, d⟩,
    fun ⟨a, b, l, d⟩ => ⟨⟨⟨.tail _ a.1.1, a.1.2⟩, a.2⟩, b, l, d⟩⟩
theorem stops_mute {e : Roll Record} {w : Who} {y : Right} (k : Idle x p w y e) (d : Record) (l : List Name) : Stops (At (.record x :: h) p) e w y d l ↔ Stops (At h p) e w y d l :=
  ⟨fun ⟨⟨⟨m, a⟩, q⟩, b, i⟩ => ⟨⟨⟨(List.mem_cons.mp m).resolve_left fun z => by cases z; exact k.elim (fun f => f.2 l i) fun k => k.elim (fun k => k q) fun k => k b, a⟩, q⟩, b, i⟩,
    fun ⟨a, b, i⟩ => ⟨⟨⟨.tail _ a.1.1, a.1.2⟩, a.2⟩, b, i⟩⟩
theorem has_mute {w : Who} {y : Right} {e : Roll Record} (k : Idle x p w y e) : has (At (.record x :: h) p) w y e ↔ has (At h p) w y e := by
  cases y <;> simp only [Choice.has, gives_mute k, stops_mute k]
theorem for_mute (r : Record) {y : Right} {e : Roll Record} (k : Idle x p r.who y e) : for_ (At (.record x :: h) p) r y e ↔ for_ (At h p) r y e := by
  cases y <;> simp only [Choice.for_, gives_mute k, stops_mute k]
theorem may_mute {r : Record} {y : Right} (se : c.SameEnd h (.record x :: h) r.part)
    (idle : ∀ t, c.Last h r.part t → Idle x r.part r.who y t.roll ∧ ∀ e, c.End h r.part t e → Idle x r.part r.who y e) :
    (mayDo c (.record x :: h) r y ↔ mayDo c h r y) ∧ (shutOut c (.record x :: h) r y ↔ shutOut c h r y) := by
  have := same_answer se fun t l => ⟨for_mute (h := h) r (idle t l).1, fun e x' => for_mute (h := h) r ((idle t l).2 e x')⟩
  cases y <;> first | exact ⟨this.1, not_congr this.2⟩ | exact ⟨.rfl, .rfl⟩
theorem now_mute {w : Who} {y : Right} (se : c.SameEnd h (.record x :: h) p) (idle : ∀ t, c.Last h p t → Idle x p w y t.roll ∧ ∀ e, c.End h p t e → Idle x p w y e) :
    nowHas c (.record x :: h) w p y ↔ nowHas c h w p y := by
  have same := fun v => same_answer se (P := (·.has v)) (Q := (·.has v)) fun _ _ => ⟨.rfl, fun _ _ => .rfl⟩
  have any := (same_answer se (P := fun _ => True) (Q := fun _ => True) fun _ _ => ⟨.rfl, fun _ _ => .rfl⟩).2
  have this := (same_answer se fun t l => ⟨has_mute (h := h) (idle t l).1, fun e x' => has_mute (h := h) ((idle t l).2 e x')⟩).1
  cases y <;> first | (simp only [nowHas, same, any]; done) | exact .rfl | exact this
/-- Whoever once managed did not begin to by a word that lets nobody in. -/
theorem was_mute (k : nobody c h x.who ∨ (x.part = p → (people c).does x = .nothing)) (w : Who) : c.Was (At (.record x :: h) p) w ↔ c.Was (At h p) w := by
  constructor
  · intro a; induction a with
    | first w m => exact .first w m
    | given g w t _ i ih =>
      refine .given g w ⟨⟨(List.mem_cons.mp t.1.1).resolve_left fun z => ?_, t.1.2⟩, t.2⟩ ih i
      cases z
      rcases k with k | k
      · exact k (was_up (fun _ t => t.1) ih)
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

/-- A word that has no say in it changes nothing about this right. -/
theorem may_quiet {h : List Fact} {s r : Record} {x : Right} (no : ¬ (equal c).say h s r x) : (mayDo c (.record s :: h) r x ↔ mayDo c h r x) ∧ (shutOut c (.record s :: h) r x ↔ shutOut c h r x) := by
  have ⟨no, rest⟩ := not_or.mp no
  by_cases n : nobody c h s.who
  · have m := nobody_mute n r.part fun e z => rest (.inl ⟨e, z⟩)
    exact may_mute m.1 fun t l => ⟨.inr (.inr (m.2 t l).1), fun e x' => .inr (.inr ((m.2 t l).2 e x'))⟩
  · have ⟨m1, m2⟩ := not_or.mp fun t => no ⟨n, t⟩
    have se : c.SameEnd h (.record s :: h) r.part := dumb_mute (fun e => no_stop (Classical.byContradiction fun d => m2 ⟨e, .inl d⟩)) fun e =>
      have := not_or.mp fun t => m1 ⟨e, t⟩; ⟨Classical.not_not.mp this.1, this.2⟩
    have idle : ∀ e : Roll Record, Idle s r.part r.who x e := fun e => (Classical.em (s.part = r.part)).elim (fun q => .inl (Classical.byContradiction fun f => m2 ⟨q, .inr f⟩)) fun q => .inr (.inl q)
    exact may_mute se fun t _ => ⟨idle _, fun e _ => idle e⟩
/-- Two histories with the same changes of managers, and in which the same people went on from the same of them. -/
theorem same_changes {w : Signed Record} {first : List Who} {A B : Record → Prop} (ch : ∀ n, w.does n ≠ .nothing → (B n ↔ A n))
    (went : ∀ q a b, A a → A b → w.does a ≠ .nothing → w.does b ≠ .nothing → (Ecrdt.Equal.Went w B q a b ↔ Ecrdt.Equal.Went w A q a b)) (t : Point Record) :
    (Goes w B (start w (· ∈ first)) t ∧ (∀ K, ¬ Next w B t K) ↔ Goes w A (start w (· ∈ first)) t ∧ ∀ K, ¬ Next w A t K) ∧
      (Goes w A (start w (· ∈ first)) t → ∀ e, Ends w t.roll (Live w B t) e ↔ Ends w t.roll (Live w A t) e) := by
  have al : Ecrdt.Equal.Alike w A B fun _ => True := by
    have lives : ∀ (t : Point Record) n, Live w B t n ↔ Live w A t n := fun t n => by
      constructor <;> intro l <;> induction l with
      | on n here new change may => first | exact .on n ((ch n change).mp here) new change may | exact .on n ((ch n change).mpr here) new change may
      | through n g here new change _ lets heard ih => first | exact .through n g ((ch n change).mp here) new change ih lets heard | exact .through n g ((ch n change).mpr here) new change ih lets heard
    refine ⟨fun t _ n => lives t n, fun t _ a b la lb => ?_, fun _ _ _ _ => trivial⟩
    · unfold Ecrdt.Equal.Before
      rw [show Live w B t = Live w A t from funext fun n => propext (lives t n), Ecrdt.Equal.says_congr (fun _ => .rfl) (fun _ => .rfl) (fun q _ => went q a b la.here lb.here la.change lb.change) fun q _ => went q b a lb.here la.here lb.change la.change]
  exact al.last (s := start w (· ∈ first)) trivial t
/-- **A word that is not about managers, and the same record if it said nothing: the same can come out.** What its maker had heard is testimony all the same. If it honours a change of managers, it says that its maker had heard of it. -/
theorem mum_end {h : List Fact} {s : Record} (ds : s.managers = .nothing) (hs : ∀ m, Here h m → m.managers ≠ .nothing → m.name ∈ s.honours → m.name ∈ s.heard) (p : Part) : c.SameEnd (.record s :: h) (.record s.mum :: h) p := by
  have dm : s.mum.managers = .nothing := rfl
  have old : ∀ {q n}, n ≠ s → n ≠ s.mum → (At (.record s :: h) q n ↔ At (.record s.mum :: h) q n) := fun {q n} n1 n2 =>
    ⟨fun a => ⟨⟨.tail _ ((List.mem_cons.mp a.1.1).resolve_left fun e => n1 (by cases e; rfl)), a.1.2⟩, a.2⟩, fun a => ⟨⟨.tail _ ((List.mem_cons.mp a.1.1).resolve_left fun e => n2 (by cases e; rfl)), a.1.2⟩, a.2⟩⟩
  have ne : ∀ {n : Record}, n.managers ≠ .nothing → n ≠ s ∧ n ≠ s.mum := fun d => ⟨fun e => d (e ▸ ds), fun e => d (e ▸ dm)⟩
  have knows : ∀ {m : Record}, At (.record s :: h) (c.list p) m → m.managers ≠ .nothing → ((s = m ∨ s.heeds m) ↔ (s.mum = m ∨ s.mum.heeds m)) := fun {m} a d => by
    have ⟨n1, n2⟩ := ne d
    show (s = m ∨ m.name ∈ s.heard ∨ m.name ∈ s.honours) ↔ (s.mum = m ∨ m.name ∈ s.heard ∨ m.name ∈ [])
    simp only [n1.symm, n2.symm, false_or, List.not_mem_nil, or_false]
    exact ⟨fun k => k.elim id (hs m ⟨(List.mem_cons.mp a.1.1).resolve_left fun e => n1 (by cases e; rfl), a.1.2⟩ d), .inl⟩
  unfold SameEnd Choice.Last Choice.End
  have re : signed c (At (.record s.mum :: h) p) = signed c (At (.record s :: h) p) := by rw [no_list (x := s) fun _ => no_stop ds, no_list (x := s.mum) fun _ => no_stop dm]
  rw [re]
  have all := fun t => same_changes (w := signed c (At (.record s :: h) p)) (first := c.first) (A := At (.record s :: h) (c.list p)) (B := At (.record s.mum :: h) (c.list p)) (fun n d => (old (ne d).1 (ne d).2).symm)
    (fun q a b' ia ib da db => by
      have k1 := knows ia da; have k2 := knows ib db
      constructor
      · rintro ⟨m, i, by_, x1, x2⟩
        rcases List.mem_cons.mp i.1.1 with z | z
        · cases z; exact ⟨s, ⟨⟨.head _, i.1.2⟩, i.2⟩, by_, k1.mpr x1, fun y => x2.1 (k2.mp y), x2.2⟩
        · exact ⟨m, ⟨⟨.tail _ z, i.1.2⟩, i.2⟩, by_, x1, x2⟩
      · rintro ⟨m, i, by_, x1, x2⟩
        rcases List.mem_cons.mp i.1.1 with z | z
        · cases z; exact ⟨s.mum, ⟨⟨.head _, i.1.2⟩, i.2⟩, by_, k1.mp x1, fun y => x2.1 (k2.mpr y), x2.2⟩
        · exact ⟨m, ⟨⟨.tail _ z, i.1.2⟩, i.2⟩, by_, x1, x2⟩) t
  exact ⟨fun t => (all t).1, fun t l => (all t).2 l.1⟩
/-- A word that only lets somebody see something, and the same record if it said nothing: whatever is not about seeing something is the same. What its maker had heard is testimony all the same. -/
theorem seen_only {h : List Fact} {s : Record} {v : Word} (b : s.body = .says v) (sh : v.shows = true) {x : Right} (sx : x.sees = false) (p : Part) :
    c.SameEnd (.record s :: h) (.record s.mum :: h) p ∧ ∀ w e, (has (At (.record s :: h) p) w x e ↔ has (At (.record s.mum :: h) p) w x e) ∧
      ∀ r : Record, r.who = w → (for_ (At (.record s :: h) p) r x e ↔ for_ (At (.record s.mum :: h) p) r x e) := by
  have ds : s.managers = .nothing := by
    unfold Record.managers; rw [b]; cases v <;> first | rfl | cases sh | (rename_i w y t l; cases y <;> first | rfl | cases sh)
  have dm : s.mum.managers = .nothing := rfl
  have old : ∀ {q n}, n ≠ s → n ≠ s.mum → (At (.record s :: h) q n ↔ At (.record s.mum :: h) q n) := fun {q n} n1 n2 =>
    ⟨fun a => ⟨⟨.tail _ ((List.mem_cons.mp a.1.1).resolve_left fun e => n1 (by cases e; rfl)), a.1.2⟩, a.2⟩, fun a => ⟨⟨.tail _ ((List.mem_cons.mp a.1.1).resolve_left fun e => n2 (by cases e; rfl)), a.1.2⟩, a.2⟩⟩
  have hs : s.honours = [] := by unfold Record.honours; rw [b]; cases v <;> first | rfl | cases sh
  refine ⟨mum_end ds (fun m _ _ i => by rw [hs] at i; cases i) p, fun w e => ?_⟩
  · have gv : ∀ w g t, Gives (At (.record s :: h) p) e w x g t ↔ Gives (At (.record s.mum :: h) p) e w x g t := fun w g t => and_congr_left fun ⟨_, l, d⟩ =>
      old (fun z => by subst z; rw [b] at d; cases d; rw [show Word.shows _ = x.sees from rfl, sx] at sh; cases sh) fun z => by subst z; cases d
    have st : ∀ w d l, Stops (At (.record s :: h) p) e w x d l ↔ Stops (At (.record s.mum :: h) p) e w x d l := fun w d l => and_congr_left fun ⟨_, i⟩ =>
      old (fun z => by subst z; rw [b] at i; cases i; cases sh) fun z => by subst z; cases i
    refine ⟨?_, fun r _ => ?_⟩
    · cases x <;> simp only [Choice.has, gv, st]
    · cases x <;> simp only [Choice.for_, gv, st]

/-! ## Whoever was never let in has nothing -/

section
variable {w : Signed Record} (hb : w.by_ = Record.who) {T : Record → Prop} {G : Who → Prop} (cl : ∀ s, T s → ∀ p, w.lets s p → G p → G s.who)
/-- Nobody of `G` is on the list, and nothing that they did counts. -/
def Clean (G : Who → Prop) (r : Roll Record) : Prop := (∀ p, r.has p → ¬ G p) ∧ (∀ m, r.may m → r.has m.who) ∧ ∀ m, r.kept m → ¬ G m.who
include hb cl
theorem clean_ends {K : Record → Prop} (sub : ∀ n, K n → T n) {r e : Roll Record} (h : Clean G r) (x : Ends w r K e) : Clean G e := by
  refine Ecrdt.Equal.ends_keeps (P := Clean G) (fun n kn r' ih wo => ?_) (fun _ _ _ i => ⟨i.1, i.2.1, fun m k => i.2.2 m k.1⟩) h x
  have ⟨a, b, k⟩ := ih
  have by_ : ∀ n, w.by_ n = n.who := fun n => congrFun hb n
  have tn := sub n kn
  have td := Ecrdt.Equal.works_tidy (w := w) (r := r') (fun m y => by rw [by_]; exact b m y) wo
  refine ⟨?_, fun m y => by have := td m y; rwa [by_] at this, ?_⟩ <;> (unfold Works at wo; unfold Roll.with_)
  · split at wo
    · rename_i q d; rintro p (rfl | hp)
      · exact fun gp => a _ (b n wo.1.1) (cl n tn _ (.inl d) gp)
      · exact a p hp
    · exact fun p hp => a p hp.2
    · rename_i l d; intro p hp gp
      obtain ⟨_, ⟨_, yes, _, _, _, v, _, two⟩, _⟩ := wo
      match yes, v, two with
      | q :: _, v, _ => obtain ⟨as_, u, ku, bu, du, _⟩ := v q (.head _); exact h.1 q as_.1 (bu ▸ by_ u ▸ cl u (sub u ku) p (.inr ⟨l, du, hp⟩) gp)
    · exact a
    · exact wo.elim
  · split at wo
    · rename_i q d; rintro m (⟨e, _⟩ | hm)
      · exact fun gp => a _ (b n wo.1.1) (cl n tn _ (.inl d) (e ▸ (by_ m).symm ▸ gp))
      · exact k m hm.1
    · exact fun m hm => k m hm.1.1
    · rename_i l d; rintro m ⟨hm | ⟨hp, _⟩, _⟩ gp
      · exact k m hm.1 gp
      · obtain ⟨_, ⟨_, yes, _, _, _, v, _, two⟩, _⟩ := wo
        match yes, v, two with
        | q :: _, v, _ => obtain ⟨as_, u, ku, bu, du, _⟩ := v q (.head _); exact h.1 q as_.1 (bu ▸ by_ u ▸ cl u (sub u ku) _ (.inr ⟨l, du, hp⟩) ((by_ m).symm ▸ gp))
    · exact fun m hm => k m hm.1
    · exact wo.elim
theorem clean_goes {s t : Point Record} (h : Clean G s.roll) (g : Goes w T s t) : Clean G t.roll := by
  induction g with
  | here => exact h
  | on t K _ k ih =>
    have one := fun {e} (x : Ends w t.roll K e) => clean_ends hb cl (fun n kn => (k.live n kn).here) ih x
    have by_ : ∀ n, w.by_ n = n.who := fun n => congrFun hb n
    exact ⟨fun p ⟨_, x, hp⟩ => (one x).1 p hp, fun m y => by have := Ecrdt.Equal.fix_tidy (w := w) (fun m y => by rw [by_]; exact ih.2.1 m y) k.toFirst m y; rwa [by_] at this,
      fun m hm => hm.elim (fun a => let ⟨e, x⟩ := k.can; (one x).2.2 m (a e x)) fun ⟨_, _, x, hm⟩ => (one x).2.2 m hm⟩
end
theorem lets_word {R : Record → Prop} {s : Record} {p : Who} (l : (signed c R).lets s p) : ∃ q t l, s.body = .says (.give q .manage t l) ∧ (p = q ∨ p ∈ l) := by
  have : s.managers = .in_ p ∨ ∃ l, s.managers = .these l ∧ p ∈ l := l
  unfold Record.managers at this; split at this
  · rename_i q t l' b; split at this
    · exact this.elim (fun e => by cases e; exact ⟨_, _, _, b, .inl rfl⟩) fun ⟨_, e, _⟩ => by cases e
    · exact this.elim (fun e => by cases e) fun ⟨_, e, m⟩ => by cases e; exact ⟨_, _, _, b, .inr m⟩
  · exact this.elim (fun e => by cases e) fun ⟨_, e, _⟩ => by cases e
  · exact this.elim (fun e => by cases e) fun ⟨_, e, _⟩ => by cases e
  · exact this.elim (fun e => by cases e) fun ⟨_, e, _⟩ => by cases e
theorem equal_given {h : List Fact} {G : Who → Prop} (nf : ∀ w, G w → w ∉ (equal c).first) (cl : ∀ s w, Here h s → Favours h s w → G w → G s.who) :
    (∀ w p x, G w → ¬ (equal c).now h w p x) ∧ ∀ r x, G r.who → ¬ (equal c).may h r x := by
  have nf1 : ∀ w, G w → w ∉ c.first := fun w g m => nf w g (List.mem_append_left _ m)
  have nf2 : ∀ w, G w → w ∉ c.settlers := fun w g m => nf w g (List.mem_append_right _ m)
  have clean : ∀ p t, c.Last h p t → Clean G t.roll ∧ ∀ e, c.End h p t e → Clean G e := fun p t l => by
    have cl' : ∀ s, At h (c.list p) s → ∀ q, (signed c (At h p)).lets s q → G q → G s.who := fun s a q i gp => have ⟨_, _, _, b, g⟩ := lets_word i; cl s q a.1 ⟨_, b, .inl (g.imp id fun m => ⟨rfl, m⟩)⟩ gp
    have : Clean G t.roll := clean_goes rfl cl' (s := start (signed c (At h p)) (· ∈ c.first)) ⟨fun p hp gp => nf1 p gp hp, fun _ m => m, fun m hm gp => nf1 _ gp hm⟩ l.1
    exact ⟨this, fun e en => clean_ends rfl cl' (fun n lv => lv.here) this en⟩
  have off : ∀ {w p}, G w → ¬ c.Maybe h p (·.has w) := fun {w p} gw ⟨t, l, e, en, hw⟩ => ((clean _ t l).2 e en).1 w hw gw
  have none_ : ∀ {w p x g t e}, G w → (∃ t', c.Last h p t' ∧ c.End h p t' e) → ¬ Gives (At h p) e w x g t := fun gw ⟨t', l, en⟩ ⟨a, k, _, d⟩ =>
    ((clean _ t' l).2 _ en).2.2 _ k (cl _ _ a.1 ⟨_, d, .inl (.inl rfl)⟩ gw)
  constructor
  · intro w p x gw n
    cases x with
    | settle => exact nf2 w gw n
    | manage => exact n.elim (fun y => off gw (yes_maybe y)) fun y => y.2.elim (off gw) fun z => nf1 w gw z.2
    | _ =>
      obtain ⟨t, l, e, en, hw | ⟨g, _, gi, _⟩⟩ := yes_maybe n
      · exact off gw ⟨t, l, e, en, hw⟩
      · exact none_ gw ⟨t, l, en⟩ gi
  · intro r x gw n
    cases x with
    | settle => exact nf2 _ gw n
    | manage => obtain ⟨t, l, e, en, k⟩ := yes_maybe n; exact ((clean _ t l).2 e en).2.2 r k gw
    | _ =>
      obtain ⟨t, l, e, en, k | ⟨g, _, gi, _⟩⟩ := yes_maybe n
      · exact ((clean _ t l).2 e en).2.2 r k gw
      · exact none_ gw ⟨t, l, en⟩ gi

/-- Where of any two changes of managers one maker had heard of the other, and not the other way round, there is one order, and so one way in which things can stand. -/
theorem in_a_row {h : List Fact} {p : Part} (row : ∀ a b, At h (c.list p) a → At h (c.list p) b → a.managers ≠ .nothing → b.managers ≠ .nothing → a ≠ b → ¬ (a.heeds b ↔ b.heeds a)) {t t' : Point Record} {e e' : Roll Record}
    (l : c.Last h p t) (l' : c.Last h p t') (x : c.End h p t e) (y : c.End h p t' e') : e = e' := by
  have := last_one l l'
  subst this
  obtain ⟨o, h, rfl⟩ := x; obtain ⟨o', h', rfl⟩ := y
  suffices o = o' by rw [this]
  refine List.Perm.eq_of_pairwise (le := fun a b => ¬ (people c).after a b) (fun a b ia ib n1 n2 => Classical.byContradiction fun ne => ?_) h.fits h'.fits ((List.perm_ext_iff_of_nodup h.once h'.once).mpr fun n => (h.all n).trans (h'.all n).symm)
  have la := (h.all a).mp ia; have lb := (h'.all b).mp ib
  refine row a b la.here lb.here la.change lb.change ne ⟨fun k => Classical.byContradiction fun nk => n1 ⟨.inr k, fun z => z.elim (fun e => ne e.symm) nk⟩, fun k => Classical.byContradiction fun nk => n2 ⟨.inr k, fun z => z.elim ne nk⟩⟩
theorem does_word {x : Record} (d : x.managers ≠ .nothing) : x.isWord := Classical.byContradiction fun nw => d (act_does (c := ⟨[0], by simp, [], fun _ => false, 1, none⟩) nw)
/-- Two different things can come out only if two changes of managers were said apart. -/
theorem said_apart {h : List Fact} {p : Part} {t t' : Point Record} {e e' : Roll Record} (l : c.Last h p t) (l' : c.Last h p t') (x : c.End h p t e) (y : c.End h p t' e') (ne : e ≠ e') :
    ∃ s t, Here h s ∧ Here h t ∧ s ≠ t ∧ s.isWord ∧ t.isWord ∧ (s.heeds t ↔ t.heeds s) :=
  Classical.byContradiction fun none_ => ne (in_a_row (fun a b ha hb da db ne same => none_ ⟨a, b, ha.1, hb.1, ne, does_word da, does_word db, same⟩) l l' x y)
/-- **Equal managers keep every law of the interface.** -/
theorem equal_lawful (c : Choice) : (equal c).Lawful where
  entitled := fun ⟨_, m, b, k⟩ e t => by rw [b] at e; cases e; exact k _ t
  here := fun ⟨a, m, b, _⟩ => ⟨a, m, b⟩
  near {p h k} g := by
    have e {q} (n : Near p q) : At h q = At k q := at_eq g n
    have l : At h (c.list p) = At k (c.list p) := e (list_near c p)
    have o : At h p = At k p := e (.inl rfl)
    have ⟨_, _, y, m⟩ := same_at (c := c) o l
    refine ⟨fun s n => ?_, fun r q => ?_, fun w => ⟨rfl, fun x => ?_⟩⟩
    · have a : At h (c.list s.part) = At k (c.list s.part) := e (by rcases n with n | n <;> rw [n] <;> first | exact list_near c p | (unfold Choice.list; split <;> exact .inr rfl))
      have b : At h s.part = At k s.part := e n
      have m : mayDo c h s = mayDo c k s := by funext x; cases x <;> simp only [mayDo, (same_at (c := c) b a).2.2.1, b]
      show _ ∧ _ ↔ _ ∧ _; rw [m]
      exact and_congr_left fun _ => ⟨fun x => ⟨(g (.record s) ⟨x.2, n⟩).mp x.1, x.2⟩, fun x => ⟨(g (.record s) ⟨x.2, n⟩).mpr x.1, x.2⟩⟩
    · subst q; exact ⟨fun x => by cases x <;> simp only [equal, mayDo, shutOut, y, m, o, rooted_near g, and_self], by simp only [equal, l, o]⟩
    · cases x <;> simp only [equal, nowHas, y, m, o]
  device _ _ _ := .rfl
  one {h r x} m o := by have o := o.1; cases x <;> first | exact o (yes_maybe m) | exact o m
  idle {h s} wo mute no := by
    have ⟨un, mute⟩ := not_or.mp mute
    by_cases home_ : s.doc = home
    · by_cases n : nobody c h s.who
      · have m := fun p => nobody_mute n p fun _ => un
        exact ⟨fun r x => (may_mute (m _).1 fun t l => ⟨.inr (.inr ((m _).2 t l).1), fun e x' => .inr (.inr (((m _).2 t l).2 e x'))⟩).1,
          fun w p x => now_mute (m _).1 fun t l => ⟨.inr (.inr ((m _).2 t l).1), fun e x' => .inr (.inr (((m _).2 t l).2 e x'))⟩⟩
      · have ⟨d, m⟩ := not_or.mp fun t => mute ⟨n, t⟩
        have ⟨m1, m2⟩ := not_or.mp m
        have d : s.managers = .nothing := Classical.not_not.mp d
        have se : ∀ p, c.SameEnd h (.record s :: h) p := fun p => dumb_mute (fun _ => no_stop d) fun e => ⟨d, fun sp => m1 ⟨by rw [e, list_list], e ▸ sp⟩⟩
        -- it gives or ends nothing, or it counts nowhere
        have un : ∀ w y, Far s w y ∨ c.Unkept h s.part s := fun w y => (Classical.em _).imp id fun nf => Classical.byContradiction fun nu => m2 ⟨⟨w, y, nf⟩, fun may => ?_, nu⟩
        · have idle : ∀ p w y, ∀ t, c.Last h p t → Idle s p w y t.roll ∧ ∀ e, c.End h p t e → Idle s p w y e := fun p w y t l => by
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
      have y := fun p => same_at (c := c) (e p) (e (c.list p))
      exact ⟨fun r x => by cases x <;> simp only [equal, mayDo, e, (y _).2.2.1], fun w p x => by cases x <;> simp only [equal, nowHas, e, (y _).2.2.1, (y _).2.2.2]⟩
  quiet {h s r x} _ no := by
    have a := may_quiet no
    have ⟨no, rest⟩ := not_or.mp no
    refine ⟨a.1, and_congr a.2 (or_congr .rfl (rooted_past fun _ l => rest (.inr l))), fun ex => ?_⟩
    show _ ∨ _ ↔ _ ∨ _
    by_cases n : nobody c h s.who
    · have w := was_mute (p := c.list r.part) (.inl n)
      simp only [w]
      refine or_congr .rfl (exists_congr fun g => exists_congr fun t => exists_congr fun l => ⟨fun ⟨i, b, d⟩ => ⟨⟨⟨(List.mem_cons.mp i.1.1).resolve_left fun z => ?_, i.1.2⟩, i.2⟩, b, d⟩,
        fun ⟨i, b, d⟩ => ⟨⟨⟨.tail _ i.1.1, i.1.2⟩, i.2⟩, b, d⟩⟩)
      cases z; exact n (was_up (fun _ t => t.1) b)
    · have ⟨m1, m2⟩ := not_or.mp fun t => no ⟨n, t⟩
      have w := was_mute (c := c) (h := h) (x := s) (p := c.list r.part) (.inr fun e => Classical.byContradiction fun q => m1 ⟨e, .inl q⟩)
      simp only [w]
      refine or_congr .rfl (exists_congr fun g => exists_congr fun t => exists_congr fun l => ⟨fun ⟨i, b, d⟩ => ⟨⟨⟨(List.mem_cons.mp i.1.1).resolve_left fun z => ?_, i.1.2⟩, i.2⟩, b, d⟩,
        fun ⟨i, b, d⟩ => ⟨⟨⟨.tail _ i.1.1, i.1.2⟩, i.2⟩, b, d⟩⟩)
      cases z; subst ex; exact m2 ⟨i.2, .inr fun f => f.1 _ _ d⟩
  steady {h s t} _ ne no := by
    refine and_congr ⟨fun ⟨m, d⟩ => ⟨(List.mem_cons.mp m).resolve_left fun q => ne (by cases q; rfl), d⟩, fun ⟨m, d⟩ => ⟨.tail _ m, d⟩⟩ ?_
    exact exists_congr fun m => and_congr_right fun _ => forall_congr' fun x => forall_congr' fun _ => (may_quiet (no x)).1
  reading {h s v} b sh x sx := by
    refine ⟨fun r => ?_, fun w p => ?_⟩
    · have ⟨se, rest⟩ := seen_only (c := c) (h := h) b sh sx r.part
      have same := (same_answer se fun t _ => ⟨((rest r.who t.roll).2 r rfl).symm, fun e _ => ((rest r.who e).2 r rfl).symm⟩).1
      cases x <;> first | exact id | exact same.mpr
    · have ⟨se, rest⟩ := seen_only (c := c) (h := h) b sh sx p
      have all := fun v => (same_answer se (P := (·.has v)) (Q := (·.has v)) fun _ _ => ⟨.rfl, fun _ _ => .rfl⟩)
      have any := (same_answer se (P := fun _ => True) (Q := fun _ => True) fun _ _ => ⟨.rfl, fun _ _ => .rfl⟩).2
      have same := (same_answer se fun t _ => ⟨(rest w t.roll).1.symm, fun e _ => (rest w e).1.symm⟩).1
      cases x <;> first | exact id | (cases sx; done) | exact same.mpr | (simp only [equal, nowHas, all, any]; exact id)
  bound _ _ _ _ _ := rfl
  given nf cl := ⟨fun w p x gw _ => (equal_given nf cl).1 w p x gw, fun r x gr _ => (equal_given nf cl).2 r x gr⟩
  nearby {p h k} g w := by
    have e {q} (n : Near p q) : At h q = At k q := at_eq g n
    have l : At h (c.list p) = At k (c.list p) := e (list_near c p)
    have o : At h p = At k p := e (.inl rfl)
    have ⟨_, _, y, m⟩ := same_at (c := c) o l
    refine ⟨fun x => by simp only [equal, open_, sure, could, m, o], fun me => ?_⟩
    have seen_ : ∀ n q, Near p q → At (seen h n) q = At (seen k n) q := fun n q near => funext fun r => propext (by
      have := congrFun (e near) r
      have a : ∀ h : List Fact, At (seen h n) q r ↔ At h q r ∧ (n = r ∨ n.heeds r) := fun h => by
        show (_ ∈ h.filter _ ∧ _) ∧ _ ↔ ((_ ∧ _) ∧ _) ∧ _; simp only [List.mem_filter, decide_eq_true_eq]
        exact ⟨fun ⟨⟨⟨x, y⟩, z⟩, u⟩ => ⟨⟨⟨x, z⟩, u⟩, y⟩, fun ⟨⟨⟨x, z⟩, u⟩, y⟩ => ⟨⟨⟨x, y⟩, z⟩, u⟩⟩
      rw [a, a, this])
    have cd : ∀ n, could c (seen h n) w p .read ↔ could c (seen k n) w p .read := fun n => by unfold could; rw [(same_at (c := c) (seen_ n p (.inl rfl)) (seen_ n _ (list_near c p))).2.2.2, seen_ n p (.inl rfl)]
    have sr : ∀ n, sure c (seen h n) w p .read ↔ sure c (seen k n) w p .read := fun n => by unfold sure could; rw [(same_at (c := c) (seen_ n p (.inl rfl)) (seen_ n _ (list_near c p))).2.2.2, seen_ n p (.inl rfl)]
    have here : ∀ n : Record, n.part = p ∨ n.part = c.list p → (Here h n ↔ Here k n) := fun n i =>
      have near : Near p n.part := i.elim .inl fun e => e ▸ list_near c p
      ⟨fun x => ⟨(g (.record n) ⟨x.2, near⟩).mp x.1, x.2⟩, fun x => ⟨(g (.record n) ⟨x.2, near⟩).mpr x.1, x.2⟩⟩
    show _ ∧ _ ↔ _ ∧ _
    refine and_congr (by simp only [nowHas, y, o]) (forall_congr' fun n => ⟨fun f hn pn me_ no => ?_, fun f hn pn me_ no => ?_⟩)
    · obtain ⟨n', a, b, c', d, y⟩ := f ((here n pn).mpr hn) pn me_ fun x => no ((cd n).mp x)
      exact ⟨n', (here n' b).mp a, b, c', d, (sr n').mp y⟩
    · obtain ⟨n', a, b, c', d, y⟩ := f ((here n pn).mp hn) pn me_ fun x => no ((cd n).mpr x)
      exact ⟨n', (here n' b).mpr a, b, c', d, (sr n').mpr y⟩
  readers := ⟨And.left, fun n none_ => ⟨n, fun r hr _ e => absurd e (none_ r hr)⟩⟩
  apart {h w p x} op := by
    obtain ⟨_, cd, ns⟩ := op
    obtain ⟨t', l', e', en', k'⟩ : c.Maybe h p fun e => ¬ has (At h p) w x e := Classical.byContradiction fun no => ns ⟨cd, no⟩
    obtain ⟨t, l, e, en, k⟩ := cd
    exact said_apart l l' en en' fun q => k' (q ▸ k)
  still {h x} act mute := by
    have none := act_does (c := c) act
    have se : ∀ p, c.SameEnd h (.record x :: h) p := fun p => by
      by_cases n : nobody c h x.who
      · exact (nobody_mute n _ fun _ z => z.1 none).1
      · exact dumb_mute (fun _ => no_stop none) fun e => ⟨none, fun sp => mute (.inr ⟨n, .inr (.inl ⟨by rw [e, list_list], e ▸ sp⟩)⟩)⟩
    have idle : ∀ p w y (e : Roll Record), Idle x p w y e := fun p w y e => .inl (act_far act w y)
    have may := fun r y => may_mute (r := r) (y := y) (se r.part) fun t _ => ⟨idle _ _ _ _, fun e _ => idle _ _ _ e⟩
    refine ⟨fun s => ?_, fun r => ⟨fun y => ⟨(may r y).1, and_congr (may r y).2 (or_congr .rfl (rooted_past fun w => absurd w act))⟩, ?_⟩, fun w p => ⟨rfl, fun y => now_mute (se p) fun t _ => ⟨idle _ _ _ _, fun e _ => idle _ _ _ e⟩⟩⟩
    · show _ ∧ _ ↔ _ ∧ _
      simp only [(may s _).1]
      refine and_congr_left fun ⟨_, b, _⟩ => ⟨fun ⟨i, d⟩ => ⟨(List.mem_cons.mp i).resolve_left fun q => act (by cases q; exact ⟨_, b⟩), d⟩, fun ⟨i, d⟩ => ⟨.tail _ i, d⟩⟩
    · show _ ∨ _ ↔ _ ∨ _
      simp only [was_mute (c := c) (h := h) (p := c.list r.part) (.inr fun _ => none)]
      exact or_congr .rfl (exists_congr fun g => exists_congr fun t => exists_congr fun l => ⟨fun ⟨i, b, d⟩ => ⟨⟨⟨(List.mem_cons.mp i.1.1).resolve_left fun z => by cases z; exact act ⟨_, d⟩, i.1.2⟩, i.2⟩, b, d⟩,
        fun ⟨i, b, d⟩ => ⟨⟨⟨.tail _ i.1.1, i.1.2⟩, i.2⟩, b, d⟩⟩)
  somebody h := by
    by_cases v : ∃ v, c.Yes h everywhere (·.has v)
    · obtain ⟨w, y⟩ := v; exact ⟨w, .inl y⟩
    · by_cases e : c.Maybe h everywhere fun _ => True
      · obtain ⟨t, l, e, x, _⟩ := e
        have first : ∃ p, (start (signed c (At h everywhere)) (· ∈ c.first)).roll.has p := by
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
  fun t => t.elim (fun t => t.1 (act_does (c := c) act)) fun t => t.2.elim (fun d => d (act_does act)) fun t => t.elim (fun t => other t.1) fun t => let ⟨⟨w, y, f⟩, _⟩ := t; f (act_far act w y)
/-- **And where no two changes of managers were made apart, none is anywhere.** -/
theorem calm {h : List Fact} {x : Record} (act : ¬ x.isWord) (row : ∀ a b, At h x.part a → At h x.part b → (people c).does a ≠ .nothing → (people c).does b ≠ .nothing → (people c).knows a b ∨ (people c).knows b a) :
    ¬ (equal c).tells h x :=
  fun t => t.elim (fun t => t.1 (act_does (c := c) act)) fun t => t.2.elim (fun d => d (act_does act)) fun t => t.elim (fun ⟨_, a, b, ha, hb, da, db, n1, n2, _⟩ => (row a b ha hb da db).elim n1 n2) fun t => let ⟨⟨w, y, f⟩, _⟩ := t; f (act_far act w y)
/-- Nor is one whose maker had heard of all the changes that are here. -/
theorem heard_all {h : List Fact} {x : Record} (act : ¬ x.isWord) (all : ∀ a, At h x.part a → (people c).does a ≠ .nothing → (people c).knows x a) : ¬ (equal c).tells h x :=
  fun t => t.elim (fun t => t.1 (act_does (c := c) act)) fun t => t.2.elim (fun d => d (act_does act)) fun t => t.elim (fun ⟨_, _, b, _, hb, _, db, _, _, _, k⟩ => k.1 (all b hb db)) fun t => let ⟨⟨w, y, f⟩, _⟩ := t; f (act_far act w y)

/-! ## Who gets what is new -/

theorem not_brought_back {h : List Fact} {me w : Who} {p : Part} {n : Record} (here : Here h n) (at_ : n.part = p) (by_ : n.who = me) (knew : ¬ could c (seen h n) w p .read)
    (since : ∀ n', Here h n' → n'.who = me → (people c).after n' n → ¬ sure c (seen h n') w p .read) : ¬ sealsTo c h me w p := fun s =>
  let ⟨n', a, _, b, d, e⟩ := s.2 n here (.inl at_) by_ knew; since n' a b d e
end Ecrdt.One.Equals
