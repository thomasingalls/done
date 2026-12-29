import Coming5
import Ask
/-! **Stories of coming and going, worked out by a program that is proved right** (`Clerk.may_right`, `Clerk.now_right`). The program is for whatever stands behind, if that can be worked out as well. The stories are played with managers who are all equal.

    Alice is 0, Bob 1, Carol 2. Dana comes late, 6. Mallory is 5, and a stranger 9. -/
namespace Ecrdt.One

/-! ## The program -/

/-- What stands behind, worked out for these records and one part. -/
structure Clerk where
  rows : List Record
  part : Part
  /-- Where it is said who manages there. -/
  list : Part
  counts : Record → Bool
  may : Record → Right → Bool
  joint : Right → Right → Bool
namespace Clerk
variable (K : Clerk)
def there (q : Part) (r : Record) : Bool := K.rows.contains r && r.doc == home && r.part == q
def inv (i : Record) (x : Right) : Bool := K.there K.part i && K.counts i && x.guest && (match i.body with | .says (.invite _ l _) => l.contains x | _ => false) && K.may i x
def adm (s : Record) : Bool := K.there K.part s && K.counts s && match s.body with | .says (.admit ..) => true | _ => false
def wdr (s : Record) : Bool := K.there K.part s && K.counts s && match s.body with | .says (.withdraw ..) => true | _ => false
def onTime (i s : Record) : Bool := match i.body with | .says (.invite _ _ (some e)) => (match s.day with | some d => decide (d ≤ e) | none => false) | _ => true
def uses (i u : Record) : Bool := K.there K.part u && match i.body, u.body with | .says (.invite c _ _), .says (.useOf n c' _) => n == i.name && c == c' | _, _ => false
def names (i s : Record) (w : Who) : Bool := s.under.contains i.name && onTime i s && K.rows.any fun u => K.uses i u && u.who == w && s.under.contains u.name && s.body == .says (.admit u.name w)
def whos : List Who := K.rows.map (·.who)
def first (i s : Record) (w : Who) : Bool := K.names i s w && K.adm s && K.may s .manage && K.rows.all fun s' => K.whos.all fun w' => !(K.names i s' w' && K.adm s' && K.may s' .manage) || w' == w || !s.heard.contains s'.name
def chosen (i : Record) (w : Who) : Bool := K.rows.all fun s' => K.whos.all fun w' => !K.first i s' w' || w' == w || K.rows.any fun s => K.first i s w && decide (s.name < s'.name)
def withdrawn (i s : Record) (w : Who) : Bool := K.rows.any fun d => (match d.body with | .says (.withdraw n l) => n == i.name && !l.contains w | _ => false) && K.wdr d && (K.may d .manage || d.who == i.who && s.heard.contains d.name)
def enters (w : Who) (x : Right) (s : Record) : Bool := K.rows.any fun i => K.inv i x && K.adm s && K.names i s w && K.chosen i w && !K.withdrawn i s w
def ends (w : Who) (x : Right) (d : Record) : Option (List Name) := if K.there K.part d && K.counts d then match d.body with | .says (.stop v y l) => if v == w && K.joint x y then some l else none | _ => none else none
def gone (w : Who) (s : Record) : Bool := K.rows.any fun d => K.there K.list d && K.counts d && match d.body with
  | .says (.stop v .manage l) => v == w && !d.heard.contains s.name && (K.list == K.part || K.rows.all fun e => !(K.there K.part e && l.contains e.name && match e.body with | .says (.stop v .manage _) => v == w | _ => false) || !e.heard.contains s.name)
  | _ => false
def byEntry (r : Record) (x : Right) : Bool := K.rows.any fun s => K.enters r.who x s && r.under.contains s.name && !K.gone r.who s && K.rows.all fun d => match K.ends r.who x d with | some l => l.contains r.name | none => true
def inBy (w : Who) (x : Right) : Bool := K.rows.any fun s => K.enters w x s && !K.gone w s && K.rows.all fun d => (K.ends w x d).isNone

/-- It says what is so. -/
structure Right_ (a : Deciding) : Prop where
  here : ∀ q r, At (K.rows.map .record) q r ↔ K.there q r = true
  counts : ∀ r ∈ K.rows, (a.counts (K.rows.map .record) r ↔ K.counts r = true)
  may : ∀ r ∈ K.rows, r.part = K.part → ∀ x, (a.may (K.rows.map .record) r x ↔ K.may r x = true)
  joint : ∀ x y, a.joint x y ↔ K.joint x y = true
  list : a.saidIn K.part .manage = K.list
section
variable {K} {a : Deciding} (R : K.Right_ a)
include R
theorem mem {q : Part} {r : Record} (z : At (K.rows.map .record) q r) : r ∈ K.rows := by have := (R.here q r).mp z; unfold there at this; simp at this; exact this.1.1
theorem in_part {q : Part} {r : Record} (z : At (K.rows.map .record) q r) : K.there q r = true := (R.here q r).mp z
theorem inv_right (i x) : (desk a (K.rows.map .record) K.part).inv i x ↔ K.inv i x = true := by
  unfold inv; simp only [Bool.and_eq_true]
  show _ ∧ _ ∧ _ ∧ _ ↔ _
  constructor
  · rintro ⟨z, c, ⟨g, c', l, u, b, m⟩, y⟩; exact ⟨⟨⟨⟨in_part R z, (R.counts i (mem R z)).mp c⟩, g⟩, by rw [b]; simpa using m⟩, (R.may i (mem R z) z.2 x).mp y⟩
  · rintro ⟨⟨⟨⟨z, c⟩, g⟩, m⟩, y⟩
    have z := (R.here _ _).mpr z
    refine ⟨z, (R.counts i (mem R z)).mpr c, ⟨g, ?_⟩, (R.may i (mem R z) z.2 x).mpr y⟩
    split at m
    · exact ⟨_, _, _, by assumption, by simpa using m⟩
    · cases m
theorem adm_right (s) : (desk a (K.rows.map .record) K.part).adm s ↔ K.adm s = true := by
  unfold adm; simp only [Bool.and_eq_true]
  constructor
  · rintro ⟨z, c, u, w, b⟩; exact ⟨⟨in_part R z, (R.counts s (mem R z)).mp c⟩, by rw [b]⟩
  · rintro ⟨⟨z, c⟩, m⟩
    have z := (R.here _ _).mpr z
    refine ⟨z, (R.counts s (mem R z)).mpr c, ?_⟩
    split at m
    · exact ⟨_, _, by assumption⟩
    · cases m
theorem str_right (s) : (desk a (K.rows.map .record) K.part).str s ↔ (K.adm s && K.may s .manage) = true := by
  rw [Bool.and_eq_true, ← adm_right R]
  exact and_congr_right fun z => R.may s (mem R z.1) z.1.2 _
theorem uses_right (i u) : (desk a (K.rows.map .record) K.part).Uses i u ↔ K.uses i u = true := by
  unfold uses; simp only [Bool.and_eq_true]
  constructor
  · rintro ⟨⟨z, _⟩, c, k, l, n, b, b'⟩; exact ⟨in_part R z, by rw [b, b']; simp⟩
  · rintro ⟨z, m⟩
    have z := (R.here _ _).mpr z
    split at m
    · rename_i c l e n c' k b b'; simp at m; obtain ⟨rfl, rfl⟩ := m; exact ⟨⟨z, _, _, _, b'⟩, _, _, _, _, b, b'⟩
    · cases m
omit R in
theorem time_right (i s : Record) : i.inTime s ↔ onTime i s = true := by
  unfold onTime Record.inTime
  split
  · rename_i c l e b
    constructor
    · intro f; obtain ⟨d, e', le⟩ := f _ _ _ b; rw [e']; simpa using le
    · intro m c' l' e' b'; rw [b] at b'; cases b'
      split at m
      · exact ⟨_, by assumption, by simpa using m⟩
      · cases m
  · rename_i no; exact ⟨fun _ => rfl, fun _ c l e b => absurd b (no c l e)⟩
theorem names_right (i s w) : (desk a (K.rows.map .record) K.part).Names i s w ↔ K.names i s w = true := by
  unfold names; simp only [Bool.and_eq_true, List.any_eq_true, List.contains_iff_mem, beq_iff_eq]
  refine Iff.trans (and_congr .rfl (and_congr (time_right i s) .rfl)) ?_
  rw [← and_assoc]
  refine and_congr .rfl ⟨fun ⟨u, us, e, m, b⟩ => ⟨u, mem R us.1.1, ⟨⟨(uses_right R i u).mp us, e⟩, m⟩, b⟩, fun ⟨u, _, ⟨⟨us, e⟩, m⟩, b⟩ => ⟨u, (uses_right R i u).mpr us, e, m, b⟩⟩
theorem names_who {i s : Record} {w : Who} (n : (desk a (K.rows.map .record) K.part).Names i s w) : w ∈ K.whos := by
  obtain ⟨_, _, u, us, e, _⟩ := n; exact List.mem_map.mpr ⟨u, mem R us.1.1, e⟩
theorem first_right (i s w) : (desk a (K.rows.map .record) K.part).First i s w ↔ K.first i s w = true := by
  unfold first; simp only [Bool.and_eq_true, List.all_eq_true, Bool.or_eq_true, Bool.not_eq_true', beq_iff_eq]
  rw [← names_right R]
  constructor
  · rintro ⟨n, st, all⟩
    have st' := (str_right R s).mp st; rw [Bool.and_eq_true] at st'
    refine ⟨⟨⟨n, st'.1⟩, st'.2⟩, fun s' _ w' _ => ?_⟩
    by_cases c : (K.names i s' w' && K.adm s' && K.may s' .manage) = true
    · refine (Classical.em (w' = w)).elim (fun e => .inl (.inr e)) fun ne => .inr ?_
      simp only [Bool.and_eq_true] at c
      have := all s' w' ((names_right R _ _ _).mpr c.1.1) ((str_right R s').mpr (by rw [Bool.and_eq_true]; exact ⟨c.1.2, c.2⟩)) ne
      simpa using this
    · exact .inl (.inl (by simpa using c))
  · rintro ⟨⟨⟨n, st⟩, m⟩, all⟩
    refine ⟨n, (str_right R s).mpr (by rw [Bool.and_eq_true]; exact ⟨st, m⟩), fun s' w' n' st' ne => ?_⟩
    have x := (str_right R s').mp st'; rw [Bool.and_eq_true] at x
    rcases all s' (mem R st'.1.1) w' (names_who R n') with (y | y) | y
    · rw [(names_right R _ _ _).mp n', x.1, x.2] at y; cases y
    · exact absurd y ne
    · simpa using y
theorem chosen_right (i w) : (desk a (K.rows.map .record) K.part).Chosen i w ↔ K.chosen i w = true := by
  unfold chosen; simp only [Bool.and_eq_true, List.all_eq_true, List.any_eq_true, Bool.or_eq_true, Bool.not_eq_true', beq_iff_eq, decide_eq_true_eq]
  constructor
  · intro c s' _ w' _
    by_cases f : K.first i s' w' = true
    · refine (Classical.em (w' = w)).elim (fun e => .inl (.inr e)) fun ne => .inr ?_
      obtain ⟨s, f', l⟩ := c s' w' ((first_right R _ _ _).mpr f) ne
      exact ⟨s, mem R f'.2.1.1.1, (first_right R _ _ _).mp f', l⟩
    · exact .inl (.inl (by simpa using f))
  · intro c s' w' f ne
    rcases c s' (mem R f.2.1.1.1) w' (names_who R f.1) with (y | y) | ⟨s, _, f', l⟩
    · rw [(first_right R _ _ _).mp f] at y; cases y
    · exact absurd y ne
    · exact ⟨s, (first_right R _ _ _).mpr f', l⟩
theorem wdr_right (s) : (desk a (K.rows.map .record) K.part).wdr s ↔ K.wdr s = true := by
  unfold wdr; simp only [Bool.and_eq_true]
  constructor
  · rintro ⟨z, c, u, w, b⟩; exact ⟨⟨in_part R z, (R.counts s (mem R z)).mp c⟩, by rw [b]⟩
  · rintro ⟨⟨z, c⟩, m⟩
    have z := (R.here _ _).mpr z
    refine ⟨z, (R.counts s (mem R z)).mpr c, ?_⟩
    split at m
    · exact ⟨_, _, by assumption⟩
    · cases m
theorem withdrawn_right (i s w) : (desk a (K.rows.map .record) K.part).Withdrawn i s w ↔ K.withdrawn i s w = true := by
  unfold withdrawn; simp only [Bool.and_eq_true, List.any_eq_true, Bool.or_eq_true, beq_iff_eq, List.contains_iff_mem]
  constructor
  · rintro ⟨d, l, b, out, o⟩
    have wd : (desk a (K.rows.map .record) K.part).wdr d := o.elim (·.1) (·.2.1)
    refine ⟨d, mem R wd.1, ⟨by rw [b]; simpa using out, (wdr_right R d).mp wd⟩, o.imp (fun o => (R.may d (mem R wd.1) wd.1.2 _).mp o.2) fun o => ⟨o.1, o.2.2⟩⟩
  · rintro ⟨d, md, ⟨b, wd⟩, o⟩
    have wd := (wdr_right R d).mpr wd
    split at b
    · rename_i n l bd; simp at b; obtain ⟨rfl, out⟩ := b
      exact ⟨d, l, bd, out, o.imp (fun o => ⟨wd, (R.may d md wd.1.2 _).mpr o⟩) fun o => ⟨o.1, wd, o.2⟩⟩
    · cases b
theorem enters_right (w x s) : (desk a (K.rows.map .record) K.part).Enters w x s ↔ K.enters w x s = true := by
  unfold enters; simp only [Bool.and_eq_true, List.any_eq_true, Bool.not_eq_true']
  constructor
  · rintro ⟨i, iv, am, nm, ch, wi⟩
    exact ⟨i, mem R iv.1, ⟨⟨⟨(inv_right R _ _).mp iv, (adm_right R _).mp am⟩, (names_right R _ _ _).mp nm⟩, (chosen_right R _ _).mp ch⟩, by have := (not_congr (withdrawn_right R i s w)).mp wi; simpa using this⟩
  · rintro ⟨i, _, ⟨⟨⟨iv, am⟩, nm⟩, ch⟩, wi⟩
    exact ⟨i, (inv_right R _ _).mpr iv, (adm_right R _).mpr am, (names_right R _ _ _).mpr nm, (chosen_right R _ _).mpr ch, fun y => by rw [(withdrawn_right R i s w).mp y] at wi; cases wi⟩
theorem ends_right (w x d l) : (desk a (K.rows.map .record) K.part).ends w x d l ↔ K.ends w x d = some l := by
  unfold ends
  constructor
  · rintro ⟨z, c, y, b, j⟩
    rw [in_part R z, (R.counts d (mem R z)).mp c]; simp [b, (R.joint x y).mp j]
  · intro e
    split at e
    · rename_i c; simp only [Bool.and_eq_true] at c
      have z := (R.here _ _).mpr c.1
      split at e
      · rename_i v y l' b
        split at e
        · rename_i c'; simp at c' e; subst e; exact ⟨z, (R.counts d (mem R z)).mpr c.2, y, by rw [b, c'.1], (R.joint x y).mpr c'.2⟩
        · cases e
      · cases e
    · cases e
theorem gone_right (w s) : (desk a (K.rows.map .record) K.part).gone w s ↔ K.gone w s = true := by
  unfold gone; simp only [Bool.and_eq_true, List.any_eq_true]
  show (∃ d l, At _ (a.saidIn K.part .manage) d ∧ _) ↔ _
  rw [R.list]
  constructor
  · rintro ⟨d, l, z, c, b, no, f⟩
    refine ⟨d, mem R z, ⟨in_part R z, (R.counts d (mem R z)).mp c⟩, ?_⟩
    rw [b]; simp only [beq_self_eq_true, Bool.true_and, Bool.and_eq_true, Bool.or_eq_true, beq_iff_eq, List.all_eq_true]
    refine ⟨by simpa using no, (Classical.em (K.list = K.part)).imp id fun ne e me => ?_⟩
    by_cases y : (K.there K.part e && l.contains e.name && match e.body with | .says (.stop v .manage _) => v == w | _ => false) = true
    · simp only [Bool.and_eq_true] at y
      obtain ⟨⟨y1, y2⟩, y3⟩ := y
      split at y3
      · rename_i v m be; simp at y3 y2; subst y3
        have := f ne e m ((R.here _ _).mpr y1) y2 be
        simp [this]
      · cases y3
    · simp only [Bool.not_eq_true] at y; rw [y]; exact .inl rfl
  · rintro ⟨d, md, ⟨z, c⟩, m⟩
    have z := (R.here _ _).mpr z
    split at m
    · rename_i v l b
      simp only [Bool.and_eq_true, Bool.or_eq_true, beq_iff_eq, List.all_eq_true] at m
      obtain ⟨⟨rfl, no⟩, f⟩ := m
      refine ⟨d, l, z, (R.counts d md).mpr c, b, by simpa using no, fun ne e m' ze i be => ?_⟩
      rcases f.resolve_left ne e (mem R ze) with y | y
      · rw [in_part R ze, be] at y; simp [i] at y
      · simpa using y
    · cases m
/-- **What somebody may, by an invitation, for this record.** -/
theorem entry_right (r : Record) (rp : r.part = K.part) (x) : (entries a).may (K.rows.map .record) r x ↔ a.may (K.rows.map .record) r x ∨ K.byEntry r x = true := by
  refine or_congr .rfl ?_
  rw [rp]; unfold byEntry Entrance.ByEntry; simp only [Bool.and_eq_true, List.any_eq_true, List.all_eq_true, Bool.not_eq_true', List.contains_iff_mem]
  constructor
  · rintro ⟨s, e, m, g, z⟩
    refine ⟨s, mem R (enters_here e |> fun e => ⟨e.1, e.2.1⟩), ⟨⟨(enters_right R _ _ _).mp e, m⟩, by have := (not_congr (gone_right R r.who s)).mp g; simpa using this⟩, fun d _ => ?_⟩
    split
    · exact List.contains_iff_mem.mpr (z d _ ((ends_right R _ _ _ _).mpr (by assumption)))
    · rfl
  · rintro ⟨s, _, ⟨⟨e, m⟩, g⟩, z⟩
    refine ⟨s, (enters_right R _ _ _).mpr e, m, (fun y => by rw [(gone_right R r.who s).mp y] at g; cases g), fun d l o => ?_⟩
    have := z d (mem R o.1); rw [(ends_right R _ _ _ _).mp o] at this; exact List.contains_iff_mem.mp this
/-- And from now on. -/
theorem now_right (w x) : (entries a).now (K.rows.map .record) w K.part x ↔ a.now (K.rows.map .record) w K.part x ∨ K.inBy w x = true := by
  refine or_congr .rfl ?_
  unfold inBy Entrance.InBy; simp only [Bool.and_eq_true, List.any_eq_true, List.all_eq_true, Bool.not_eq_true', Option.isNone_iff_eq_none]
  constructor
  · rintro ⟨s, e, g, z⟩
    refine ⟨s, mem R (enters_here e |> fun e => ⟨e.1, e.2.1⟩), ⟨(enters_right R _ _ _).mp e, by have := (not_congr (gone_right R w s)).mp g; simpa using this⟩, fun d _ => ?_⟩
    cases c : K.ends w x d with
    | none => rfl
    | some l => exact absurd ((ends_right R _ _ _ _).mpr c) (z d l)
  · rintro ⟨s, _, ⟨e, g⟩, z⟩
    exact ⟨s, (enters_right R _ _ _).mpr e, (fun y => by rw [(gone_right R w s).mp y] at g; cases g), fun d l o => by have := z d (mem R o.1); rw [(ends_right R _ _ _ _).mp o] at this; cases this⟩
end
end Clerk

/-! ## The stories, with managers who are all equal -/

namespace Coming
open Equals (Choice equal)
open Equals.Ask (fine)
/-- What stands behind, for managers who are all equal. -/
def clerk (c : Choice) (rows : List Record) (p : Part) : Clerk where
  rows := rows
  part := p
  list := c.list p
  counts r := match r.body with | .says v => (match v.takes with | some x => Equals.Ask.may c rows r.part r x | none => true) | _ => false
  may r x := Equals.Ask.may c rows p r x
  joint x y := x == y
theorem clerk_right {c : Choice} {rows : List Record} {p : Part} (F : ∀ r ∈ rows, fine c rows r.part = true) (home_ : ∀ r ∈ rows, r.doc = home) : (clerk c rows p).Right_ (equal c) where
  here q r := by
    show At (Equals.Ask.here rows) q r ↔ _
    unfold Clerk.there; simp only [Bool.and_eq_true, List.contains_iff_mem, beq_iff_eq]
    exact ⟨fun z => ⟨⟨(Equals.Ask.here_iff home_).mp z.1, z.1.2⟩, z.2⟩, fun z => ⟨(Equals.Ask.here_iff home_).mpr z.1.1, z.2⟩⟩
  counts r m := by
    show (Here (Equals.Ask.here rows) r ∧ ∃ v, r.body = .says v ∧ ∀ x, v.takes = some x → (equal c).may (Equals.Ask.here rows) r x) ↔ (match r.body with | .says v => (match v.takes with | some x => Equals.Ask.may c rows r.part r x | none => true) | _ => false) = true
    rw [and_iff_right ((Equals.Ask.here_iff home_).mpr m)]
    split
    · rename_i v b
      split
      · rename_i x tk
        exact ⟨fun ⟨v', b', f⟩ => by rw [b] at b'; cases b'; exact (Equals.Ask.may_right (F r m) m rfl x).mp (f x tk), fun y => ⟨v, b, fun x' tk' => by rw [tk] at tk'; cases tk'; exact (Equals.Ask.may_right (F r m) m rfl x).mpr y⟩⟩
      · rename_i tk; exact ⟨fun _ => rfl, fun _ => ⟨v, b, fun x' tk' => by rw [tk] at tk'; cases tk'⟩⟩
    · rename_i no; exact ⟨fun ⟨v, b, _⟩ => absurd b (no v), fun e => by cases e⟩
  may r m rp x := Equals.Ask.may_right (by rw [← rp]; exact F r m) m rp x
  joint x y := by show x = y ↔ (x == y) = true; simp
  list := Equals.saidIn_manage c p
/-- They began the document together. -/
def three : Choice := { first := [0, 1, 2], some := by simp, settlers := [0] }
/-- In the notes, part 1: who may do this, by an invitation or otherwise. -/
def ok (rows : List Record) (w : Who) (x : Right) : Bool := Equals.Ask.now three rows 1 w x || (clerk three rows 1).inBy w x
theorem ok_right {rows : List Record} (F : ∀ r ∈ rows, fine three rows r.part = true) (F1 : fine three rows 1 = true) (home_ : ∀ r ∈ rows, r.doc = home) {w : Who} {x : Right} (n : x ≠ .manage) :
    (entries (equal three)).now (Equals.Ask.here rows) w 1 x ↔ ok rows w x = true := by
  unfold ok; rw [Bool.or_eq_true, ← Equals.Ask.now_right F1 n]
  exact Clerk.now_right (K := clerk three rows 1) (clerk_right F home_) w x

/-- Alice writes an invitation, to read and to add. -/
def link : Record := { name := 10, who := 0, part := 1, body := .says (.invite 77 [.read, .add] none) }
def danaUses : Record := { name := 20, who := 6, device := 6, part := 1, under := [10], heard := [10], body := .says (.useOf 10 77 60) }
def strangerUses : Record := { name := 21, who := 9, device := 9, part := 1, under := [10], heard := [10], body := .says (.useOf 10 77 90) }
/-- Whoever lets somebody in names the invitation and the use. -/
def letsIn (n : Name) (by_ : Who) (use : Name) (w : Who) (heard : List Name) : Record := { name := n, who := by_, part := 1, under := [10, use], heard := heard, body := .says (.admit use w) }
def withdraws (n : Name) (by_ : Who) (stays : List Who) (heard : List Name) : Record := { name := n, who := by_, part := 1, heard := heard, body := .says (.withdraw 10 stays) }
def ends_ (n : Name) (by_ w : Who) (x : Right) (stays heard : List Name) (p : Part := 1) : Record := { name := n, who := by_, part := p, heard := heard, body := .says (.stop w x stays) }
def gives (n : Name) (by_ w : Who) (x : Right) (takes heard : List Name) (p : Part := 1) : Record := { name := n, who := by_, part := p, heard := heard, body := .says (.give w x takes []) }

/-- She has used it, and nobody has said so yet. She may nothing. Bob says that it was she, and she reads and adds things, and changes nothing that others made. -/
example : ok [danaUses, link] 6 .read = false ∧ ok [letsIn 30 1 20 6 [10, 20], danaUses, link] 6 .read = true ∧ ok [letsIn 30 1 20 6 [10, 20], danaUses, link] 6 .add = true ∧ ok [letsIn 30 1 20 6 [10, 20], danaUses, link] 6 .change = false ∧ ok [letsIn 30 1 20 6 [10, 20], danaUses, link] 6 .erase = false := by decide
/-- A year later a stranger finds the link. Whoever lets him in has not heard of her, or says so. She stays, and he gets nothing: Bob had said it first by a smaller name. -/
example : let h := [letsIn 40 2 21 9 [10, 21], strangerUses, letsIn 30 1 20 6 [10, 20], danaUses, link]; ok h 6 .read = true ∧ ok h 9 .read = false := by decide
/-- The other way round he has the smaller name. Then he is in and she is out, on every device alike. That is told, and somebody has to decide. -/
example : let h := [letsIn 25 2 21 9 [10, 21], strangerUses, letsIn 30 1 20 6 [10, 20], danaUses, link]; ok h 6 .read = false ∧ ok h 9 .read = true := by decide
/-- Whoever had heard of her cannot let him in, whatever the names. -/
example : let h := [letsIn 25 2 21 9 [10, 20, 21, 30], strangerUses, letsIn 30 1 20 6 [10, 20], danaUses, link]; ok h 6 .read = true ∧ ok h 9 .read = false := by decide
/-- Alice hears that the link is in an open chat, and withdraws it. Bob had let the stranger in a minute before, and she had not heard of that. He is out. And Dana, whom she lists, stays. -/
example : let h := [withdraws 50 0 [] [10], letsIn 40 1 21 9 [10, 21], strangerUses, link]; ok h 9 .read = false := by decide
example : let h := [withdraws 50 0 [6] [10, 20, 30], letsIn 30 1 20 6 [10, 20], danaUses, link]; ok h 6 .read = true := by decide
/-- Dave, 3, may let people in, and does not manage. He withdraws Alice's link, or his own, and leaves out that Dana is in. She stays (RIGHTS-16). -/
example : let h := [{ withdraws 50 3 [] [10] with under := [5] }, letsIn 30 1 20 6 [10, 20], danaUses, link, gives 5 0 3 .admit [] []]; ok h 6 .read = true := by decide
example : let own := { link with who := 3, under := [5, 6, 7] }
    let h := [{ withdraws 50 3 [] [10] with under := [5] }, letsIn 30 1 20 6 [10, 20], danaUses, own, gives 7 0 3 .add [] [], gives 6 0 3 .read [] [], gives 5 0 3 .admit [] []]; ok h 6 .read = true := by decide
/-- He gives only what he has: he may let people in and read, and not add anything. So neither may she (RIGHTS-4). -/
example : let own := { link with who := 3, under := [5, 6] }
    let h := [letsIn 30 1 20 6 [10, 20], danaUses, own, gives 6 0 3 .read [] [], gives 5 0 3 .admit [] []]; ok h 6 .read = true ∧ ok h 6 .add = false := by decide
/-- **Alice put Dana out. Dana finds another link, and Dave, a friend, says that it was used by her.** She stays out. By name Alice can let her in again. -/
def again_ : List Record := [{ letsIn 70 3 61 6 [60, 61] with under := [60, 61, 5] }, { danaUses with name := 61, under := [60], body := .says (.useOf 60 78 60) }, { link with name := 60, body := .says (.invite 78 [.read, .add] none) },
  gives 5 0 3 .admit [] [], ends_ 51 0 6 .add [] [10, 20, 30], ends_ 50 0 6 .read [] [10, 20, 30], letsIn 30 1 20 6 [10, 20], danaUses, link]
example : ok again_ 6 .read = false ∧ ok again_ 6 .add = false ∧ ok (gives 80 0 6 .read [] [50, 51] :: again_) 6 .read = true := by decide
/-- **Alice and Carol put Bob out as somebody who manages**. He finds last year's link, and Dave lets him in. He may nothing. -/
example : let h := [{ letsIn 70 3 61 1 [10, 61] with under := [10, 61, 5] }, { danaUses with name := 61, who := 1, device := 1 }, link, gives 5 0 3 .admit [] [], ends_ 90 0 1 .manage [] [] everywhere]; ok h 1 .read = false ∧ ok h 1 .add = false := by decide
/-- Dana came in by the link, later managed, and does not any more. Whoever ended that had heard who had let her in, and wrote so in that part. She reads and adds things as before. -/
example : let h := [ends_ 91 0 6 .manage [90] [80] everywhere, ends_ 90 0 6 .manage [] [10, 20, 30], gives 80 0 6 .manage [] [] everywhere, letsIn 30 1 20 6 [10, 20], danaUses, link]; ok h 6 .read = true ∧ ok h 6 .add = true := by decide
/-- An invitation with a last day. Whoever lets her in states a day, and that is in time, or it does nothing. -/
example : let old := { link with body := .says (.invite 77 [.read] (some 100)) }
    ok [{ letsIn 30 1 20 6 [10, 20] with day := some 99 }, danaUses, old] 6 .read = true ∧ ok [{ letsIn 30 1 20 6 [10, 20] with day := some 101 }, danaUses, old] 6 .read = false ∧ ok [letsIn 30 1 20 6 [10, 20], danaUses, old] 6 .read = false := by decide
/-- The program says what is so, for one of them. -/
theorem dana_reads : (entries (equal three)).now (Equals.Ask.here [letsIn 30 1 20 6 [10, 20], danaUses, link]) 6 1 .read :=
  (ok_right (rows := [letsIn 30 1 20 6 [10, 20], danaUses, link]) (x := .read) (by decide) (by decide) (by decide) (by decide)).mpr (by decide)
end Coming
end Ecrdt.One
