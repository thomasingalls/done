import Devices
import Layer4d
/-! **What `devices` promises about a person's own devices, and about agents** (`Layer4d`), whatever stands behind it. -/
namespace Ecrdt.One
namespace Mine

/-! ## Comparing two readings -/
section
variable {T T' B B' : Record → Prop} {first first' : Device → Prop} {Ls Ls' : Record → Prop}
/-- What is read by one way of reading comes out the same by another, as long as they agree about all that is `Safe`: by which way it came in, and what speaks against it. -/
theorem sim (Safe : Device → Option Record → Prop) (way : ∀ {d n g}, Safe d n → (Way T B first Ls d n g ↔ Way T' B' first' Ls' d n g))
    (let_ : ∀ {d n t}, Safe d n → Way T B first Ls d n (some t) → (B t ↔ B' t) ∧ (¬ B t → Safe t.device (some t)))
    (hits : ∀ {d n g s}, Safe d n → Way T B first Ls d n g → (Hits T B Ls d n g s ↔ Hits T' B' Ls' d n g s)) (word : ∀ {s}, T s → Safe s.device (some s))
    {b : Bool} {A : List Record} {d : Device} {n : Option Record} {g : Option (Option Record)} (st : Stands T B first Ls b A d n g) : Safe d n → (∀ g', g = some g' → Way T B first Ls d n g') → ∀ A' : List Record, (∀ s, T s → (s ∈ A ↔ s ∈ A')) → Stands T' B' first' Ls' b A' d n g := by
  have more : ∀ {s : Record} {A A' : List Record}, (∀ s, T s → (s ∈ A ↔ s ∈ A')) → ∀ u, T u → (u ∈ s :: A ↔ u ∈ s :: A') := fun e u tu => by rw [List.mem_cons, List.mem_cons, e u tu]
  induction st with
  | yes A d n g wy on clean none_ i1 i2 =>
    intro sf _ A' e
    have hit : ∀ s, Hits T' B' Ls' d n g s → Hits T B Ls d n g s := fun s => (hits (s := s) sf wy).mpr
    refine .yes A' d n g ((way sf).mp wy) (fun t q nb => ?_) (fun s x m => clean s (hit s x) ((e s (hit s x).1).mpr m)) fun s x => ?_
    · subst q; have ⟨bb, s'⟩ := let_ sf wy; have nb := fun x => nb (bb.mp x); exact i1 t rfl nb (s' nb) (fun _ q => nomatch q) A' e
    · have x := hit s x; exact i2 s x (word x.1) (fun _ q => nomatch q) _ (more e)
  | no A d n all ih =>
    intro sf _ A' e
    refine .no A' d n fun g wy => ?_
    have wy := (way sf).mpr wy
    exact ih g wy sf (fun g' q => by cases q; exact wy) A' e
  | broken A d n t wy nb out ih =>
    intro sf _ A' e
    have ⟨bb, s'⟩ := let_ sf wy
    exact .broken A' d n t ((way sf).mp wy) (fun x => nb (bb.mpr x)) (ih (s' nb) (fun _ q => nomatch q) A' e)
  | hit A d n g s ag hs =>
    intro sf w A' e
    have x := (hits (s := s) sf (w g rfl)).mp ag
    exact .hit A' d n g s x ((e s ag.1).mp hs)
  | hits A d n g s ag hs ih =>
    intro sf w A' e
    have x := (hits (s := s) sf (w g rfl)).mp ag
    exact .hits A' d n g s x (ih (word ag.1) (fun _ q => nomatch q) _ (more e))
end

theorem no_way {P : Option Record → Prop} : ∀ g', (none : Option (Option Record)) = some g' → P g' := fun _ e => by cases e

/-! ## One more word that puts a device out -/

section
variable {named : Who → Device → Prop} {secret : Who → Key} {h : List Fact} {w : Who} {s : Record}
/-- It was signed on a device that was theirs once, by somebody who had heard all that they had ever said about their devices, and nobody had heard of it. -/
structure Fresh_ (named : Who → Device → Prop) (secret : Who → Key) (h : List Fact) (w : Who) (s : Record) : Prop where
  here : s.doc = home
  part : s.part = everywhere
  who : s.who = w
  puts : (∃ d l, s.body = .says (.shut d l)) ∨ ∃ k l, s.body = .says (.leave k l)
  on_ : Known named secret h w (.inl s.device)
  hears : ∀ t, Theirs named secret h w everywhere t → t.name ∈ s.heard
  deaf : ∀ t, Here h t → s.name ∉ t.heard ∧ t.name ≠ s.name
namespace Fresh_
theorem old {t} {p} (a : At (.record s :: h) p t) : t = s ∨ At h p t := (List.mem_cons.mp a.1.1).imp (fun e => by cases e; rfl) fun m => ⟨⟨m, a.1.2⟩, a.2⟩
variable (f : Fresh_ named secret h w s)
/-- It says so of this very device, by name. -/
def Shuts (s : Record) (d : Device) : Prop := s.puts d ∧ ¬ s.leaves
include f
theorem lets_none (d k o) : s.body ≠ .says (.letIn d k o) := fun e => by rcases f.puts with ⟨_, _, b⟩ | ⟨_, _, b⟩ <;> (rw [b] at e; cases e)
theorem known : Known named secret (.record s :: h) w = Known named secret h w := by
  refine funext fun x => propext ⟨fun o => ?_, known_up fun _ => .tail _⟩
  have ne : ∀ {b}, s.body = b → (∀ d l, b ≠ .says (.shut d l)) → (∀ k l, b ≠ .says (.leave k l)) → False := fun e n1 n2 => f.puts.elim (fun ⟨d, l, b⟩ => n1 d l (e.symm.trans b)) fun ⟨k, l, b⟩ => n2 k l (e.symm.trans b)
  induction o with
  | first d is => exact .first d is
  | secret => exact .secret
  | letIn r d k here by_ b _ ih => exact .letIn r d k ((old here).resolve_left fun e => ne (b := .says (.letIn d k)) (by rw [← e]; exact b) (fun _ _ q => nomatch q) fun _ _ q => nomatch q) by_ b ih
  | again r z l here by_ b _ ih => exact .again r z l ((old here).resolve_left fun e => ne (b := .says (.begin_ z l)) (by rw [← e]; exact b) (fun _ _ q => nomatch q) fun _ _ q => nomatch q) by_ b ih
  | renew r z z' here by_ b newer _ _ i1 i2 => exact .renew r z z' ((old here).resolve_left fun e => ne (b := .says (.renew z z')) (by rw [← e]; exact b) (fun _ _ q => nomatch q) fun _ _ q => nomatch q) by_ b newer i1 i2
theorem bare : s.shown = none := f.puts.elim (fun ⟨_, _, b⟩ => Mine.bare b trivial) fun ⟨_, _, b⟩ => Mine.bare b trivial
theorem sways : Sieve.Sways s := ⟨f.here, f.puts.elim (fun ⟨_, _, b⟩ => ⟨_, b, rfl⟩) fun ⟨_, _, b⟩ => ⟨_, b, rfl⟩⟩
theorem theirs (p t) : Theirs named secret (.record s :: h) w p t ↔ Theirs named secret h w p t ∨ p = everywhere ∧ t = s := by
  have r : ∀ t, Real named secret (.record s :: h) w t ↔ Real named secret h w t := fun t => by unfold Real; rw [f.known]
  constructor
  · rintro ⟨a, b, y, z⟩
    rcases old a with e | a
    · subst e; exact .inr ⟨a.2.symm.trans f.part, rfl⟩
    · exact .inl ⟨a, b, y, (r t).mp z⟩
  · rintro (⟨a, b, y, z⟩ | ⟨rfl, rfl⟩)
    · exact ⟨⟨⟨.tail _ a.1.1, a.1.2⟩, a.2⟩, b, y, (r t).mpr z⟩
    · exact ⟨⟨⟨.head _, f.here⟩, f.part⟩, f.who, f.sways, (r t).mpr (real_on f.on_ f.bare)⟩
theorem no_begin {t : Record} (e : t = s) {z l} : t.body ≠ .says (.begin_ z l) := fun b => by subst e; rcases f.puts with ⟨_, _, b'⟩ | ⟨_, _, b'⟩ <;> (rw [b'] at b; cases b)
theorem no_renew {t : Record} (e : t = s) {z l} : t.body ≠ .says (.renew z l) := fun b => by subst e; rcases f.puts with ⟨_, _, b'⟩ | ⟨_, _, b'⟩ <;> (rw [b'] at b; cases b)
theorem last : Last named secret (.record s :: h) w = Last named secret h w ∧ Never named secret (.record s :: h) w = Never named secret h w := by
  have bg : Begun named secret (.record s :: h) w = Begun named secret h w := funext fun b => propext (by
    unfold Begun Opens; simp only [f.known, f.theirs, true_and]
    constructor
    · rintro ⟨a, z, l, e, k, all⟩
      exact ⟨a.resolve_right fun q => f.no_begin q e, z, l, e, k, fun u z' x => all u z' (.inl x)⟩
    · rintro ⟨a, z, l, e, k, all⟩
      exact ⟨.inl a, z, l, e, k, fun u z' x o r lt => x.elim (fun x => all u z' x o r lt) fun q => absurd r (f.no_renew q)⟩)
  have lt : Later named secret (.record s :: h) w = Later named secret h w := funext fun z => funext fun z' => propext (by
    constructor <;> intro l <;> induction l with
    | self => exact .self
    | renew u y z' _ word on_ b newer ih =>
      first
      | exact .renew u y z' ih ((((f.theirs _ _).mp word)).resolve_right fun q => f.no_renew q.2 b) (f.known ▸ on_) b newer
      | exact .renew u y z' ih ((f.theirs _ _).mpr (.inl word)) (f.known ▸ on_) b newer)
  exact ⟨by unfold Last; rw [bg, lt], by unfold Never; rw [bg]⟩
/-- Whoever said it had heard of the last beginning, if there is one. -/
theorem read (some_ : Never named secret h w ∨ ∃ b, Last named secret h w b) (t) : Read named secret (.record s :: h) w t ↔ Read named secret h w t ∨ t = s ∧ ¬ s.leaves := by
  unfold Read; rw [f.last.1, f.last.2, f.theirs]
  constructor
  · rintro ⟨⟨a | ⟨_, e⟩, nl⟩, y⟩
    · exact .inl ⟨⟨a, nl⟩, y⟩
    · exact .inr ⟨e, e ▸ nl⟩
  · rintro (⟨⟨a, nl⟩, y⟩ | ⟨rfl, nl⟩)
    · exact ⟨⟨.inl a, nl⟩, y⟩
    · exact ⟨⟨.inr ⟨rfl, rfl⟩, nl⟩, some_.imp id fun ⟨b, l⟩ => ⟨b, l, f.hears b l.1.1⟩⟩
/-- No secret is any better or worse for it. -/
theorem opens (l z) : Opens named secret (.record s :: h) w l z ↔ Opens named secret h w l z := by
  unfold Opens; simp only [f.known, f.theirs, true_and]
  exact and_congr_right fun _ => ⟨fun all u z' x => all u z' (.inl x), fun all u z' x o r lt => x.elim (fun x => all u z' x o r lt) fun q => absurd r (f.no_renew q)⟩
theorem firstOf : FirstOf named secret (.record s :: h) w = FirstOf named secret h w := by unfold FirstOf; rw [f.last.2]
theorem saves {p : Part} (n m : Record) : Saves (Theirs named secret (.record s :: h) w p) n m ↔ Saves (Theirs named secret h w p) n m := by
  refine or_congr .rfl (and_congr_right fun ne => exists_congr fun d => ?_)
  rw [f.theirs]
  exact ⟨fun ⟨a, e, z⟩ => ⟨a.resolve_right fun ⟨_, q⟩ => ne (by rw [← e, q]; exact f.part), e, z⟩, fun ⟨a, z⟩ => ⟨.inl a, z⟩⟩
theorem letsBe {p : Part} (n : Record) (m) : LetsBe (Theirs named secret (.record s :: h) w p) n m ↔ LetsBe (Theirs named secret h w p) n m :=
  exists_congr fun r => and_congr_right fun _ => or_congr .rfl (f.saves n r)
/-- What lets a device in is no such word. -/
theorem read_lets (some_ : Never named secret h w ∨ ∃ b, Last named secret h w b) {t : Record} {d : Device} (r : Read named secret (.record s :: h) w t) (l : t.lets d) : Read named secret h w t :=
  ((f.read some_ _).mp r).resolve_right fun q => have ⟨k, b⟩ := l; f.lets_none _ k none (q.1 ▸ b)
/-- **Whatever this word does not touch stands as before**, or does not, also if one reads as if the word held (`A'` may have it). -/
theorem same {p : Part} {b A d n g} (some_ : Never named secret h w ∨ ∃ b, Last named secret h w b) (listed : ∀ t, Read named secret h w t → Shuts s t.device → LetsBe (Theirs named secret h w p) s (some t))
    (safe : Shuts s d → LetsBe (Theirs named secret h w p) s n) (gw : ∀ g', g = some g' → Way (Read named secret h w) (Last named secret h w) (FirstOf named secret h w) (Theirs named secret h w p) d n g')
    {A' : List Record} (e : ∀ u, Read named secret h w u → (u ∈ A ↔ u ∈ A')) (st : Says named secret h w (Theirs named secret h w p) b A d n g) : Says named secret (.record s :: h) w (Theirs named secret (.record s :: h) w p) b A' d n g := by
  refine sim (fun d n => Shuts s d → LetsBe (Theirs named secret h w p) s n) (fun {d n g} _ => ?_) (fun {d n t} _ wy => ⟨by rw [f.last.1], fun nb pt => listed t (wy.resolve_right fun x => nb x.1).1 pt⟩) (fun {d n g u} sf _ => ?_) (fun r pt => listed _ r pt) st safe gw A' e
  · cases g with
    | none => show FirstOf _ _ _ _ _ ↔ FirstOf _ _ _ _ _; rw [f.firstOf]
    | some t =>
      refine or_congr ?_ (by rw [f.last.1]; exact and_congr_right fun _ => or_congr .rfl (exists_congr fun r => and_congr_right fun _ => (f.saves t r).symm))
      rw [f.last.1]
      exact ⟨fun ⟨a, z⟩ => ⟨(f.read some_ t).mpr (.inl a), z⟩, fun ⟨a, nb, l, z⟩ => ⟨f.read_lets some_ a l, nb, l, z⟩⟩
  · unfold Hits; rw [f.read some_, f.letsBe, f.last.1]
    constructor
    · rintro ⟨r, z⟩; exact ⟨.inl r, z⟩
    · rintro ⟨r | ⟨e, nv⟩, pt, nl, z⟩
      · exact ⟨r, pt, nl, z⟩
      · subst e; exact absurd (sf ⟨pt, nv⟩) nl
/-- And the other way round. -/
theorem same' {p : Part} {b A d n g} (some_ : Never named secret h w ∨ ∃ b, Last named secret h w b) (listed : ∀ t, Read named secret h w t → Shuts s t.device → LetsBe (Theirs named secret h w p) s (some t))
    (safe : Shuts s d → LetsBe (Theirs named secret h w p) s n)
    (gw : ∀ g', g = some g' → Way (Read named secret (.record s :: h) w) (Last named secret (.record s :: h) w) (FirstOf named secret (.record s :: h) w) (Theirs named secret (.record s :: h) w p) d n g')
    {A' : List Record} (e : ∀ u, Read named secret (.record s :: h) w u → (u ∈ A ↔ u ∈ A')) (st : Says named secret (.record s :: h) w (Theirs named secret (.record s :: h) w p) b A d n g) : Says named secret h w (Theirs named secret h w p) b A' d n g := by
  refine sim (fun d n => Shuts s d → LetsBe (Theirs named secret h w p) s n) (fun {d n g} _ => ?_) (fun {d n t} _ wy => ⟨by rw [f.last.1], fun nb pt => ?_⟩) (fun {d n g u} sf _ => ?_) (fun {u} r pt => ?_) st safe gw A' e
  · cases g with
    | none => show FirstOf _ _ _ _ _ ↔ FirstOf _ _ _ _ _; rw [f.firstOf]
    | some t =>
      refine or_congr ?_ (by rw [f.last.1]; exact and_congr_right fun _ => or_congr .rfl (exists_congr fun r => and_congr_right fun _ => f.saves t r))
      rw [f.last.1]
      exact ⟨fun ⟨a, nb, l, z⟩ => ⟨f.read_lets some_ a l, nb, l, z⟩, fun ⟨a, z⟩ => ⟨(f.read some_ t).mpr (.inl a), z⟩⟩
  · have wy := wy.resolve_right fun x => nb x.1
    exact listed t (f.read_lets some_ wy.1 wy.2.2.1) pt
  · unfold Hits; rw [f.read some_, f.letsBe, f.last.1]
    constructor
    · rintro ⟨r | ⟨e, nv⟩, pt, nl, z⟩
      · exact ⟨r, pt, nl, z⟩
      · subst e; exact absurd (sf ⟨pt, nv⟩) nl
    · rintro ⟨r, z⟩; exact ⟨.inl r, z⟩
  · rcases (f.read some_ u).mp r with r | ⟨e, _⟩
    · exact listed u r pt
    · subst e; exact ⟨u, rfl, .inl rfl⟩
/-- What it signed itself stands, once it holds. So it does not matter whether it puts out the device on which it is said. -/
theorem holds (i : In named secret h w s.device) (some_ : Never named secret h w ∨ ∃ b, Last named secret h w b) (listed : ∀ t, Read named secret h w t → Shuts s t.device → LetsBe (Theirs named secret h w everywhere) s (some t))
    (p : Part) {A : List Record} (only : ∀ u ∈ A, u = s ∧ ¬ s.leaves) : Says named secret (.record s :: h) w (Theirs named secret (.record s :: h) w p) true A s.device (some s) none := by
  have i := stands_new i.1 fun t x => x.elim (fun x => f.hears t x.1.1.1) fun x => f.hears t x.1.1
  have st := f.same some_ listed (fun _ => ⟨s, rfl, .inl rfl⟩) no_way (A' := A) (fun u r => ⟨fun m => absurd m List.not_mem_nil, fun m => absurd (congrArg Record.name (only u m).1) (f.deaf u r.1.1.1.1).2⟩) i
  exact stands_lists (fun t r => r.1.1.1.2) st (fun u m => (f.read some_ u).mpr (.inr (only u m))) fun r e => by cases e; exact f.part
/-- **After it nobody is gone who was not**, but by this very word. -/
theorem gone (i : In named secret h w s.device) (some_ : Never named secret h w ∨ ∃ b, Last named secret h w b) (listed : ∀ t, Theirs named secret h w everywhere t → Shuts s t.device → LetsBe (Theirs named secret h w everywhere) s (some t)) {l : Record} (g : Gone named secret (.record s :: h) w l) : l = s ∧ s.leaves := by
  obtain ⟨th, hd, k, n, b, ho⟩ := g
  rcases (f.theirs _ _).mp th with th | ⟨_, e⟩
  · refine absurd ⟨th, f.last.1 ▸ hd, k, n, b, ho.imp (fun st => ?_) fun ⟨z, e, o⟩ => ⟨z, e, (f.opens l z).mp o⟩⟩ (i.2 l)
    exact f.same' some_ (fun t r => listed t r.1.1) (listed l th) no_way (fun _ _ => .rfl) st
  · exact ⟨e, k, n, e ▸ b⟩
end Fresh_
/-- As long as some device is in, there is a last beginning, or there never was one. -/
theorem in_some {d : Device} (i : In named secret h w d) : Never named secret h w ∨ ∃ b, Last named secret h w b := by
  cases i.1 with
  | yes _ _ _ g way _ _ _ =>
    cases g with
    | none => exact .inl way.1
    | some t => exact way.elim (fun x => x.1.2.imp id fun ⟨b, l, _⟩ => ⟨b, l⟩) fun x => .inr ⟨t, x.1⟩
/-- Whatever came to be theirs is known as theirs. -/
theorem came_known {d : Device} (c : Came named (Shows named secret) h w d) : Known named secret h w (.inl d) := by
  induction c with
  | first d is => exact .first d is
  | letIn s d k here by_ _ b ih => exact .letIn s d k here by_ b ih
  | again s z l here by_ b shows => exact .again s z l here by_ b shows
theorem saves_sways {d : Record} {n : Name} (m : n ∈ d.saves) : ∃ v, d.body = .says v ∧ v.sways = true := by
  unfold Record.saves at m; split at m <;> first | exact ⟨_, ‹_›, rfl⟩ | cases m
theorem onList {n m : Record} (e : m.who = w) : Vouched named (Shows named secret) h n m ↔ Saves (Theirs named secret h w m.part) n m := by
  refine or_congr .rfl (and_congr_right fun ne => exists_congr fun d => ?_)
  rw [e]
  constructor
  · rintro ⟨a, by_, c, z, i, j⟩; exact ⟨⟨a, by_, ⟨a.1.2, saves_sways j⟩, .inl (came_known c), z⟩, a.2, i, j⟩
  · rintro ⟨⟨a, by_, _, r⟩, _, i, j⟩; exact ⟨a, by_, came (r.1.resolve_right fun x => ne (a.2.symm.trans x.1.2)), r.2, i, j⟩

/-! ## Shutting out one's own device, or an agent's -/

section
variable {a : Deciding}
theorem signs_fresh (si : (devices named secret a).Speaks h s) (e : s.who = w) (b : (∃ d l, s.body = .says (.shut d l)) ∨ ∃ k l, s.body = .says (.leave k l)) : Fresh_ named secret h w s where
  here := si.here
  part := si.part
  who := e
  puts := b
  on_ := e ▸ in_known si.signs
  hears t x := si.hears t x.1.1 (Sieve.sways_word x.2.2.1) (.inr x.1.2)
  deaf t x := have ⟨n, z⟩ := si.new t ⟨.inl x.1, x.2⟩; ⟨fun m => z (by unfold Record.told; simp [m]), n⟩
variable (f : Fresh_ named secret h w s) (i : In named secret h w s.device) (all : ∀ t, OfDevices h w t → Fresh_.Shuts s t.device → t.name ∈ s.saves)
include all
theorem shut_listed (p : Part) (t) (r : Theirs named secret h w everywhere t) (x : Fresh_.Shuts s t.device) : LetsBe (Theirs named secret h w p) s (some t) :=
  ⟨t, rfl, .inr (.inl (all t ⟨r.1, r.2.1, r.2.2.1.2⟩ x))⟩
include f i
theorem shut_holds (p : Part) {A : List Record} (only : ∀ u ∈ A, u = s ∧ ¬ s.leaves) : Says named secret (.record s :: h) w (Theirs named secret (.record s :: h) w p) true A s.device (some s) none :=
  f.holds i (in_some i) (fun t r => shut_listed all _ t r.1.1) p only
theorem shut_gone {l : Record} (g : Gone named secret (.record s :: h) w l) : l = s ∧ s.leaves := f.gone i (in_some i) (shut_listed all _) g
/-- If it says that they are gone, that holds. -/
theorem leaves_gone (lv : s.leaves) : Gone named secret (.record s :: h) w s :=
  have ⟨k, n, b⟩ := lv
  ⟨(f.theirs _ _).mpr (.inr ⟨rfl, rfl⟩), fun b l => f.hears b (f.last.1 ▸ l).1.1, k, n, b, .inl (shut_holds f i all _ fun _ m => nomatch m)⟩
omit all in
/-- It speaks against whatever that device signed and it does not list. -/
theorem shut_hits {p : Part} {d : Device} (pd : Fresh_.Shuts s d) {n : Option Record} {g : Option Record} (nl : ¬ LetsBe (Theirs named secret (.record s :: h) w p) s n) (gw : ∀ t, g = some t → t ≠ s ∧ Theirs named secret (.record s :: h) w everywhere t) :
    Hits (Read named secret (.record s :: h) w) (Last named secret (.record s :: h) w) (Theirs named secret (.record s :: h) w p) d n g s := by
  refine ⟨(f.read (in_some i) s).mpr (.inr ⟨rfl, pd.2⟩), pd.1, nl, fun t e => ?_⟩
  have ⟨ne, th⟩ := gw t e
  have th := ((f.theirs _ _).mp th).resolve_right fun q => ne q.2
  exact ⟨fun _ => (f.deaf t th.1.1).1, fun _ => f.hears t th⟩
omit i all in
/-- By whatever way a device came in, it was not by this. -/
theorem way_not {p : Part} {d : Device} {n g} (wy : Way (Read named secret (.record s :: h) w) (Last named secret (.record s :: h) w) (FirstOf named secret (.record s :: h) w) (Theirs named secret (.record s :: h) w p) d n g) (t) (e : g = some t) : t ≠ s ∧ Theirs named secret (.record s :: h) w everywhere t := by
  subst e
  rcases wy with ⟨r, _, ⟨k, bt⟩, _⟩ | ⟨l, _⟩
  · exact ⟨fun q => f.lets_none _ k none (q ▸ bt), r.1.1⟩
  · obtain ⟨⟨th, z, l', bt, _⟩, _⟩ := l; exact ⟨fun q => f.no_begin q bt, th⟩
/-- **So the device is out, and what it signed and is not listed with it.** -/
theorem shut_out {p : Part} {d : Device} (pd : Fresh_.Shuts s d) {n : Option Record} (nl : ¬ LetsBe (Theirs named secret (.record s :: h) w p) s n) : ¬ Says named secret (.record s :: h) w (Theirs named secret (.record s :: h) w p) true [] d n none := fun st => by
  cases st with
  | yes _ _ _ g wy _ _ none_ => exact Stands.one _ _ _ _ (shut_holds f i all p fun u m => ⟨List.mem_singleton.mp m, pd.2⟩) (none_ s (shut_hits f i pd nl (way_not f wy)))
omit i in
/-- What it does not touch is as before. -/
theorem shut_same (some_ : Never named secret h w ∨ ∃ b, Last named secret h w b) {p : Part} {x : Device} {n : Option Record} (safe : Fresh_.Shuts s x → LetsBe (Theirs named secret h w p) s n) {β : Bool} {A : List Record} :
    Says named secret (.record s :: h) w (Theirs named secret (.record s :: h) w p) β A x n none ↔ Says named secret h w (Theirs named secret h w p) β A x n none :=
  ⟨f.same' some_ (fun t r => shut_listed all p t r.1.1) safe no_way fun _ _ => .rfl, f.same some_ (fun t r => shut_listed all p t r.1.1) safe no_way fun _ _ => .rfl⟩
/-- This is not by them on that device, or it is listed. -/
def Spared (named : Who → Device → Prop) (secret : Who → Key) (h : List Fact) (w : Who) (s r : Record) : Prop := s.puts r.device → Saves (Theirs named secret h w r.part) s r
omit all f i in
theorem spared_be {r : Record} (sp : Spared named secret h w s r) (e : Fresh_.Shuts s r.device) : LetsBe (Theirs named secret h w r.part) s (some r) := ⟨r, rfl, .inr (sp e.1)⟩
/-- Whoever was not gone is not gone, or lets this stand. -/
theorem shut_left {r : Record} (sp : Spared named secret h w s r) : Left named secret (.record s :: h) w r ↔ Left named secret h w r :=
  ⟨fun _ l g => absurd g (i.2 l), fun _ l g => by obtain ⟨e, k, n, b⟩ := shut_gone f i all g; subst e; exact (f.letsBe _ _).mpr ⟨r, rfl, .inr (sp (.inr ⟨k, n, b⟩))⟩⟩
theorem shut_stands {r : Record} (sp : Spared named secret h w s r) : StandsAs named secret (.record s :: h) w r ↔ StandsAs named secret h w r := by
  have sa : ∀ b', Saves (Theirs named secret (.record s :: h) w r.part) b' r ↔ Saves (Theirs named secret h w r.part) b' r := fun b' => f.saves b' r
  unfold StandsAs After; simp only [f.known, f.last.1, f.last.2, sa, shut_left f i all sp]
  exact and_congr_right fun _ => shut_same f all (in_some i) fun e => spared_be sp e
omit i all in
theorem lends_not {t : Record} {x : Device} {l : List Right} {p : Part} (th : Theirs named secret (.record s :: h) w p t) (le : t.lends x l) : Theirs named secret h w p t :=
  ((f.theirs p t).mp th).resolve_right fun q => have ⟨k, e⟩ := le; f.lets_none x k (some l) (q.2 ▸ e)
omit f i all in
/-- A word about their devices that was signed on that one is listed, if all of these are. -/
theorem shut_spared {t : Record} {p : Part} (every : ∀ t p, Theirs named secret h w p t → s.puts t.device → Saves (Theirs named secret h w p) s t) (th : Theirs named secret h w p t) : Spared named secret h w s t := fun e => by rw [th.1.2]; exact every t p th e
theorem shut_agent (every : ∀ t p, Theirs named secret h w p t → s.puts t.device → Saves (Theirs named secret h w p) s t) {r : Record} (sp : Spared named secret h w s r) :
    ByAgent named secret (.record s :: h) w r ↔ ByAgent named secret h w r := by
  have some_ := in_some i
  have sa : ∀ b', Saves (Theirs named secret (.record s :: h) w r.part) b' r ↔ Saves (Theirs named secret h w r.part) b' r := fun b' => f.saves b' r
  have safe : ∀ {t : Record}, Read named secret h w t → Fresh_.Shuts s t.device → LetsBe (Theirs named secret h w r.part) s (some t) := fun r' e => shut_listed all r.part _ r'.1.1 e
  unfold ByAgent After; simp only [f.last.1, f.last.2, sa, shut_left f i all sp]
  refine and_congr_right fun _ => and_congr_right fun _ => exists_congr fun t => exists_congr fun l => ⟨fun ⟨th, st, le, hd, cl⟩ => ?_, fun ⟨th, st, le, hd, cl⟩ => ?_⟩
  · have th := lends_not f th le
    refine ⟨th, (shut_stands f i all (shut_spared every th)).mp st, le, hd, fun u x => ?_⟩
    refine (shut_same f all some_ (safe x.1)).mp (cl u ⟨(f.read some_ u).mpr (.inl x.1), x.2.1, fun lb => x.2.2.1 ((f.letsBe u _).mp lb), x.2.2.2⟩)
  · refine ⟨(f.theirs _ _).mpr (.inl th), (shut_stands f i all (shut_spared every th)).mpr st, le, hd, fun u x => ?_⟩
    have nl : ¬ LetsBe (Theirs named secret h w r.part) u (some r) := fun lb => x.2.2.1 ((f.letsBe u _).mpr lb)
    have ru := ((f.read some_ u).mp x.1).resolve_right fun ⟨q, nv⟩ => by subst q; exact nl (spared_be sp ⟨x.2.1, nv⟩)
    exact (shut_same f all some_ (safe ru)).mpr (cl u ⟨ru, x.2.1, nl, x.2.2.2⟩)
theorem shut_lent (every : ∀ t p, Theirs named secret h w p t → s.puts t.device → Saves (Theirs named secret h w p) s t) {r : Record} {x : Right} :
    Lent named secret (.record s :: h) w r x ↔ Lent named secret h w r x := by
  refine exists_congr fun t => exists_congr fun l => ⟨fun ⟨th, st, le, z⟩ => ?_, fun ⟨th, st, le, z⟩ => ?_⟩
  · have th : Theirs named secret h w everywhere t ∨ Theirs named secret h w r.part t := th.imp (lends_not f · le) (lends_not f · le)
    exact ⟨th, (shut_stands f i all (th.elim (shut_spared every) (shut_spared every))).mp st, le, z⟩
  · exact ⟨th.imp (fun th => (f.theirs _ _).mpr (.inl th)) fun th => (f.theirs _ _).mpr (.inl th), (shut_stands f i all (th.elim (shut_spared every) (shut_spared every))).mpr st, le, z⟩
/-- **So whatever is listed is as good as before.** -/
theorem shut_turns (every : ∀ t p, Theirs named secret h w p t → s.puts t.device → Saves (Theirs named secret h w p) s t) {r : Record} (sp : r.who = w → Spared named secret h w s r) : ¬ (ownDevices named secret).Turns h s r := by
  by_cases e : r.who = w
  rotate_left
  · exact (ownDevices_good named secret).own fun q => e (q.trans f.who)
  have sp := sp e
  subst e
  have st := shut_stands f i all (r := r.mum) sp
  have ag := shut_agent f i all every sp
  have re : Real named secret (.record s :: h) r.who r ↔ Real named secret h r.who r := by unfold Real; rw [f.known]
  have ke : Kept named secret (.record s :: h) r ↔ Kept named secret h r := and_congr (imp_congr_right fun _ => re) (imp_congr_right fun _ => or_congr st ag)
  refine fun tr => tr ⟨ke, and_congr (or_congr (by rw [f.known]) (and_congr_right fun _ => exists_congr fun t => exists_congr fun l => ?_)) (not_congr ke), fun x => imp_congr_right fun _ => imp_congr_right fun _ => or_congr st (shut_lent f i all every)⟩
  rw [f.known]
  exact ⟨fun ⟨th, k, le, z⟩ => ⟨lends_not f th le, k, le, z⟩, fun ⟨th, z⟩ => ⟨(f.theirs _ _).mpr (.inl th), z⟩⟩
end
end
end Mine

/-- **If a word about somebody's devices leaves whatever else is here as it was, nothing changes for anybody.** -/
theorem devices_still (named : Who → Device → Prop) (secret : Who → Key) {a : Deciding} (I : a.Inner) {h : List Fact} {s : Record} {v : Word} (bv : s.body = .says v) (vs : v.sways = true) (hears : ∀ t, Here h t → t.isWord → Near s.part t.part → t.name ∈ s.heard)
    (new : ∀ r, Head h r → r.name ≠ s.name ∧ s.name ∉ r.told) (ks : (ownDevices named secret).keeps (.record s :: h) s) {w : Who} {P : Record → Prop} (still : ∀ r, (r.who = w → P r → Head h r) → ¬ (ownDevices named secret).Turns h s r) :
    let d := devices named secret a; let h' := .record s :: h; (∀ r x, (r.who = w → P r → Head h r) → (d.may h' r x ↔ d.may h r x)) ∧ ∀ q p x, d.now h' q p x ↔ d.now h q p x := by
  have same : ∀ p, Agree p ((ownDevices named secret).sift (.record s :: h)) (.record s :: (ownDevices named secret).sift h) := fun p g ig => by
    have one : ∀ {t}, Head h t → ((ownDevices named secret).keeps (.record s :: h) t ↔ (ownDevices named secret).keeps h t) := fun ht => (Sieve.still_same (still _ fun _ _ => ht)).1
    cases g with
    | record t =>
      rw [Sieve.kept, List.mem_cons, List.mem_cons, Sieve.kept]
      constructor
      · rintro ⟨e | m, k⟩
        · exact .inl e
        · exact .inr ⟨m, (one ⟨.inl m, ig.1⟩).mp k⟩
      · rintro (e | ⟨m, k⟩)
        · cases e; exact ⟨.inl rfl, ks⟩
        · exact ⟨.inr m, (one ⟨.inl m, ig.1⟩).mpr k⟩
    | newer t x l =>
      rw [Sieve.kept_newer, List.mem_cons, List.mem_cons, Sieve.kept_newer]
      constructor
      · rintro ⟨e | m, k⟩
        · cases e
        · exact .inr ⟨m, (one ⟨.inr ⟨x, l, m⟩, ig.1⟩).mp k⟩
      · rintro (e | ⟨m, k⟩)
        · cases e
        · exact ⟨.inr m, (one ⟨.inr ⟨x, l, m⟩, ig.1⟩).mpr k⟩
    | _ => exact ig.elim
  have ⟨sm, sn⟩ := I.silent (h := (ownDevices named secret).sift h) (s := s) bv vs (fun t a w n => hears t (Sieve.here_of a) w n) fun r a => new r (Sieve.head_of a)
  refine ⟨fun r x hr => ?_, fun q p x => (((I.lawful.near (same p)).2.2 q).2 x).trans (sn q p x)⟩
  have k := Sieve.still_same (still r hr)
  exact and_congr (and_congr k.1 (k.2.2 x)) ((((I.lawful.near (same r.part)).2.1 r rfl).1 x).1.trans (sm r x))
/-- **A word that puts one device out, or all of them.** What a word by which they are gone takes along it takes along without any list. One that puts one device out has to list what they had said there about their devices, or it may not hold. -/
theorem devices_out (named : Who → Device → Prop) (secret : Who → Key) {a : Deciding} (I : a.Inner) {h s w} (si : (devices named secret a).Speaks h s) (e : s.who = w) (b : (∃ d l, s.body = .says (.shut d l)) ∨ ∃ k l, s.body = .says (.leave k l)) :
    let d := devices named secret a; let h' := .record s :: h
    d.counts h' s ∧ ((∀ t, OfDevices h w t → Mine.Fresh_.Shuts s t.device → t.name ∈ s.saves) → (∀ x, s.puts x → ¬ d.acts h' w x) ∧ (∀ x, ¬ s.puts x → (d.acts h' w x ↔ d.acts h w x)) ∧
      (∀ r x, r.who = w → s.puts r.device → ¬ r.always → ¬ Vouched named (Mine.Shows named secret) h' s r → ¬ d.may h' r x) ∧
      ((∀ r, Head h r → r.who = w → s.puts r.device → Vouched named (Mine.Shows named secret) h' s r) → (∀ r x, (r.who = w → s.puts r.device → Head h r) → (d.may h' r x ↔ d.may h r x)) ∧ ∀ q p x, d.now h' q p x ↔ d.now h q p x)) := by
  have f := Mine.signs_fresh si e b
  have i : Mine.In named secret h w s.device := e ▸ si.signs
  have so := Mine.in_some i
  have ks : (ownDevices named secret).keeps (.record s :: h) s := ⟨fun _ => Mine.real_on (by rw [f.who, f.known]; exact f.on_) f.bare, fun na => absurd (b.elim (fun ⟨d, l, b⟩ => ⟨_, b, .inl rfl⟩) fun ⟨k, l, b⟩ => ⟨_, b, .inl rfl⟩) na⟩
  have hs : Here (.record s :: h) s := ⟨.head _, si.here⟩
  have ⟨v, bv, vs⟩ := f.sways.2
  refine ⟨⟨ks, I.free (Sieve.sift_here.mpr ⟨hs, ks⟩) bv vs⟩, fun all => ⟨fun x px => ?_, fun x xd => ?_, fun r x rw_ rd na nl => ?_, fun every => ?_⟩⟩
  · by_cases lv : s.leaves
    · exact fun j => j.2 s (Mine.leaves_gone f i all lv)
    · exact fun j => Mine.shut_out f i all ⟨px, lv⟩ (fun ⟨_, q, _⟩ => nomatch q) j.1
  · have nv : ¬ s.leaves := fun ⟨k, n, b⟩ => xd (.inr ⟨k, n, b⟩)
    exact and_congr (Mine.shut_same f all so fun q => absurd q.1 xd) ⟨fun _ => i.2, fun _ l g => nv (Mine.shut_gone f i all g).2⟩
  · -- whatever that device signed, itself or as an agent's
    intro m
    subst rw_
    have nl' : ∀ {r' : Record}, r'.name = r.name → r'.part = r.part → r' ≠ s → ¬ Mine.LetsBe (Mine.Theirs named secret (.record s :: h) r.who r.part) s (some r') := by
      rintro r' e1 e2 n1 ⟨q, eq, z⟩; cases eq
      rcases z with z | z
      · exact n1 z
      · refine nl ((Mine.onList (w := r.who) rfl).mpr ?_); unfold Mine.Saves at z ⊢; rwa [e1, e2] at z
    have nm : r.mum ≠ s := fun q => by rw [← q] at bv; cases bv; exact absurd vs (by decide)
    have nr : r ≠ s := fun q => na (q ▸ ⟨v, bv, .inl vs⟩)
    by_cases lv : s.leaves
    · have g := Mine.leaves_gone f i all lv
      rcases m.1.1.2 na with st | ag
      · exact nl' (r' := r.mum) rfl rfl nm (st.1.2.2 s g)
      · exact nl' (r' := r) rfl rfl nr (ag.2.1.2 s g)
    · rcases m.1.1.2 na with st | ⟨⟨ru, act⟩, _, t, l, th, _, le, hd, cl⟩
      · exact Mine.shut_out f i all ⟨rd, lv⟩ (nl' (r' := r.mum) rfl rfl nm) st.2
      · have x := cl s (Mine.shut_hits f i ⟨rd, lv⟩ (nl' rfl rfl nr) fun t' e => by cases e; exact ⟨fun q => (have ⟨k, e⟩ := le; f.lets_none _ k _ (q ▸ e)), th⟩)
        exact Mine.Stands.one _ _ _ _ (Mine.shut_holds f i all _ fun u m => ⟨List.mem_singleton.mp m, lv⟩) x
  · -- nothing else is evidence, or ceases to be
    have list : ∀ r, Head h r → r.who = w → Mine.Spared named secret h w s r := fun r hr rw_ rd => (f.saves s r).mp ((Mine.onList rw_).mp (every r hr rw_ rd))
    have words : ∀ t p, Mine.Theirs named secret h w p t → s.puts t.device → Mine.Saves (Mine.Theirs named secret h w p) s t := fun t p th td => by have := list t ⟨.inl th.1.1.1, th.1.1.2⟩ th.2.1 td; rwa [th.1.2] at this
    have still : ∀ r, (r.who = w → s.puts r.device → Head h r) → ¬ (ownDevices named secret).Turns h s r := fun r hr => Mine.shut_turns f i all words fun rw_ rd => list r (hr rw_ rd) rw_ rd
    exact devices_still named secret I bv vs si.hears si.new ks still
theorem devices_RIGHTS_30 (named : Who → Device → Prop) (secret : Who → Key) {a : Deciding} (I : a.Inner) : RIGHTS_30 named (Mine.Shows named secret) (devices named secret a) := by
  intro h s w d L ti si e b
  have ⟨c, o⟩ := devices_out named secret I si e (.inl ⟨d, L, b⟩)
  have pu : ∀ {x}, s.puts x ↔ x = d := fun {x} => ⟨fun p => by rcases p with ⟨_, e⟩ | ⟨_, _, e⟩ <;> rw [b] at e <;> cases e; rfl, fun e => .inl ⟨L, e ▸ b⟩⟩
  have sa : s.saves = L := by unfold Record.saves; rw [b]
  unfold Mine.Fresh_.Shuts at o
  simp only [pu, sa] at o
  exact ⟨c, fun all => have ⟨o1, o2, o3, o4⟩ := o fun t ot x => all t ot x.1; ⟨⟨o1 d rfl, o2⟩, o3, fun every => have ⟨m, n⟩ := o4 every; ⟨m, fun q p x _ => n q p x⟩⟩⟩
theorem devices_RIGHTS_31_leaves (named : Who → Device → Prop) (secret : Who → Key) {a : Deciding} (I : a.Inner) : RIGHTS_31_leaves named (Mine.Shows named secret) (devices named secret a) := by
  intro h s w k L ti si e b
  have ⟨c, o⟩ := devices_out named secret I si e (.inr ⟨k, L, b⟩)
  have pu : ∀ x, s.puts x := fun x => .inr ⟨k, L, b⟩
  have ⟨o1, _, o3, o4⟩ := o fun t ot x => absurd ⟨k, L, b⟩ x.2
  exact ⟨c, fun x => o1 x (pu x), fun r x rw_ => o3 r x rw_ (pu _), fun every => have ⟨m, n⟩ := o4 fun r hr rw_ _ => every r hr rw_; ⟨fun r x hr => m r x fun e _ => hr e, fun q p x _ => n q p x⟩⟩

/-! ## From where devices are counted -/

namespace Mine
section
variable {named : Who → Device → Prop} {secret : Who → Key} {h : List Fact} {w : Who} {b : Option Record}
theorem of_theirs {t : Record} {p : Part} (th : Theirs named secret h w p t) (e : p = everywhere) : OfDevices h w t := ⟨e ▸ th.1, th.2.1, th.2.2.1.2⟩
theorem theirs_of {t : Record} (o : OfDevices h w t) (k : Known named secret h w (.inl t.device)) (ns : t.shown = none) : Theirs named secret h w everywhere t := ⟨o.1, o.2.1, ⟨o.1.1.2, o.2.2⟩, real_on k ns⟩
theorem heard_told {r : Record} {n : Name} (m : n ∈ r.heard) : n ∈ r.told := by unfold Record.told; simp [m]
theorem saves_told {r : Record} {n : Name} (m : n ∈ r.saves) : n ∈ r.told := by
  unfold Record.told Record.speaksOf; unfold Record.saves at m
  split at m <;> rename_i b <;> first | (rw [b]; simp [m]) | cases m
/-- What puts a device out by name was signed on one that was theirs. -/
theorem puts_known {v : Record} {x : Device} (th : Theirs named secret h w everywhere v) (p : v.puts x) : Known named secret h w (.inl v.device) :=
  th.2.2.2.1.resolve_right fun ⟨_, _, _, b, _⟩ => by rcases p with ⟨_, e⟩ | ⟨_, _, e⟩ <;> (rw [b] at e; cases e)
theorem lets_bare {t : Record} {d : Device} (l : t.lets d) : t.shown = none := have ⟨_, b⟩ := l; bare b trivial
theorem puts_shut {v : Record} {x : Device} (p : v.puts x) (nl : ¬ v.leaves) : ∃ L, v.body = .says (.shut x L) := p.resolve_right nl
theorem renewed_later {z z' : Key} (r : Renewed named (Shows named secret) h w z z') : Later named secret h w z z' := by
  induction r with
  | self => exact .self
  | by_ u y z' _ word on_ b newer ih => exact .renew u y z' ih (theirs_of word (came_known on_) (bare b trivial)) (came_known on_) b newer
theorem showed_opens {l : Record} {z : Key} (s : Showed named (Shows named secret) h w l z) : Opens named secret h w l z := ⟨s.1, fun u z' th kn b lt => s.2 u z' (of_theirs th rfl) (came kn) b lt⟩
variable (si : Since named (Shows named secret) h w b) (ti : Timely h)
include si ti
/-- **The last new beginning is the one that is said to be**, and there is none if none is said to be. -/
theorem since_last : (∀ t, Last named secret h w t ↔ b = some t) ∧ (Never named secret h w ↔ b = none) := by
  cases b with
  | none =>
    have nv : Never named secret h w := fun ⟨c, th, z, l, e, k, _⟩ => si c z l (of_theirs th rfl) e k
    exact ⟨fun t => ⟨fun l => absurd ⟨t, l.1⟩ nv, fun e => by cases e⟩, fun _ => rfl, fun _ => nv⟩
  | some b =>
    obtain ⟨z, l, ob, e, sh, all⟩ := si
    obtain ⟨time, late⟩ := ti
    have bg : Begun named secret h w b := ⟨⟨ob.1, ob.2.1, ⟨ob.1.1.2, ob.2.2⟩, real_begin ⟨ob.1.1.2, ob.1.2⟩ e sh.1⟩, z, l, e, showed_opens sh⟩
    have la : Last named secret h w b := by
      refine ⟨bg, fun b' z1 z' l1 l' bg' e1 e2 _ m => ?_⟩
      have ⟨th, z2, l2, e2', o⟩ := bg'
      have a1 := late b' th.1.1 _ (heard_told m)
      rcases all b' z2 l2 (of_theirs th rfl) e2' o.1 with q | ⟨q, _⟩
      · rw [q] at a1; exact Nat.lt_irrefl _ a1
      · exact Nat.lt_asymm a1 (late b ob.1.1 _ (heard_told q))
    refine ⟨fun t => ⟨fun lt => ?_, fun q => by cases q; exact la⟩, fun nv => absurd ⟨b, bg⟩ nv, fun q => by cases q⟩
    have ⟨⟨th, z2, l2, e2, o⟩, no⟩ := lt
    rcases all t z2 l2 (of_theirs th rfl) e2 o.1 with q | ⟨q, r⟩
    · rw [q]
    · exact absurd q (no b z2 z l2 l bg e2 e (renewed_later r))
/-- What is read is what was said by somebody who had heard of it. -/
theorem since_read {t : Record} : Read named secret h w t ↔ (Theirs named secret h w everywhere t ∧ ¬ t.leaves) ∧ Aware b t := by
  have ⟨la, nv⟩ := since_last si ti
  refine and_congr_right fun _ => ⟨fun x c e => ?_, fun aw => ?_⟩
  · rcases x with n | ⟨c', l, m⟩
    · exact absurd (e.symm.trans (nv.mp n)) nofun
    · cases (e.symm.trans ((la c').mp l)); exact m
  · cases b with
    | none => exact .inl (nv.mpr rfl)
    | some c => exact .inr ⟨c, (la c).mpr rfl, aw c rfl⟩
omit si ti in
/-- What a word lets in needs that word, so it is no new beginning. -/
theorem lets_last {t : Record} {d : Device} (l : t.lets d) : ¬ Last named secret h w t := fun x => have ⟨_, z, l', e, _⟩ := x.1; have ⟨k, e'⟩ := l; by rw [e'] at e; cases e
/-- The three ways by which a device comes in: it needs no word, or the new beginning lists this, or a word that is read let it in. -/
theorem since_way {Ls : Record → Prop} {d : Device} {n : Option Record} {g : Option Record} (wy : Way (Read named secret h w) (Last named secret h w) (FirstOf named secret h w) Ls d n g) :
    (Starts named w b d ∧ ∀ t, g = some t → b = some t) ∨ (∃ c r, b = some c ∧ g = some c ∧ n = some r ∧ Saves Ls c r) ∨ ∃ t, g = some t ∧ Read named secret h w t ∧ ¬ Last named secret h w t ∧ t.lets d ∧ ∀ r, n = some r → t.name ∈ r.heard := by
  have ⟨la, nv⟩ := since_last si ti
  cases g with
  | none => have e := nv.mp wy.1; subst e; exact .inl ⟨wy.2, fun _ e => by cases e⟩
  | some t =>
    rcases wy with ⟨a, nb, l, hd⟩ | ⟨l, z⟩
    · exact .inr (.inr ⟨t, rfl, a, nb, l, hd⟩)
    · have e := (la t).mp l; subst e
      rcases z with ⟨e, _⟩ | ⟨r, e, sv⟩
      · exact .inl ⟨e, fun _ e => e⟩
      · exact .inr (.inl ⟨t, r, rfl, rfl, e, sv⟩)
theorem starts_way {Ls : Record → Prop} {d : Device} {n : Option Record} (is : Starts named w b d) (aw : ∀ r, n = some r → Aware b r) :
    ∃ g, Way (Read named secret h w) (Last named secret h w) (FirstOf named secret h w) Ls d n g ∧ ∀ t, g = some t → Last named secret h w t := by
  have ⟨la, nv⟩ := since_last si ti
  cases b with
  | none => exact ⟨none, ⟨nv.mpr rfl, is⟩, fun _ e => by cases e⟩
  | some c => exact ⟨some c, .inr ⟨(la c).mpr rfl, .inl ⟨is, fun r e => aw r e c rfl⟩⟩, fun t e => (la t).mpr e⟩
/-- Whoever had heard of the new beginning is not on its list. -/
theorem aware_new {u : Record} (ou : OfDevices h w u) (aw : Aware b u) (c) (e : b = some c) : u.name ∉ c.saves := fun m => by
  subst e
  obtain ⟨_, _, ob, _⟩ := si
  obtain ⟨time, late⟩ := ti
  exact Nat.lt_asymm (late u ou.1.1 _ (heard_told (aw c rfl))) (late c ob.1.1 _ (saves_told m))
omit si ti
/-- What is asked of each word may be less. -/
theorem _root_.Ecrdt.One.Arrived.imp {ok ok' : Record → Prop} (f : ∀ t, ok t → ok' t) {r : Record} (c : Arrived named h w b ok r) : Arrived named h w b ok' r := by
  induction c with
  | first r is since => exact .first r is since
  | by_ r t word lets heard since fine _ ih => exact .by_ r t word lets heard since (f t fine) ih
theorem _root_.Ecrdt.One.Arrived.aware {ok : Record → Prop} {r : Record} (c : Arrived named h w b ok r) : Aware b r := by cases c <;> assumption
include si
/-- Whoever came in like that has a device that was theirs. -/
theorem arrived_known {ok : Record → Prop} {r : Record} (c : Arrived named h w b ok r) : Known named secret h w (.inl r.device) := by
  induction c with
  | first r is _ =>
    cases b with
    | none => exact .first _ is
    | some c => obtain ⟨z, l, oc, e, sh, _⟩ := si; exact (show r.device = c.device from is) ▸ .again c z l oc.1 oc.2.1 e sh.1
  | by_ r t word lets _ _ _ _ ih => obtain ⟨k, b⟩ := lets; exact .letIn t _ k word.1 word.2.1 b ih
include ti
theorem arrived_read {ok : Record → Prop} {r : Record} (c : Arrived named h w b ok r) (o : OfDevices h w r) (nl : ¬ r.leaves) (ns : r.shown = none) : Read named secret h w r := (since_read si ti).mpr ⟨⟨theirs_of o (arrived_known si c) ns, nl⟩, c.aware⟩
/-- **A chain holds**, by which a device came in, or a word of hers was said, if whatever speaks against any word in it falls. -/
theorem chain_holds {p : Part} {ok : Record → Prop} {A : List Record}
    (falls : ∀ {r g v}, ok r → Hits (Read named secret h w) (Last named secret h w) (Theirs named secret h w p) r.device (some r) g v → v ∉ A ∧ Says named secret h w (Theirs named secret h w p) false (v :: A) v.device (some v) none)
    {r : Record} (c : Arrived named h w b ok r) (on : ok r) : Says named secret h w (Theirs named secret h w p) true A r.device (some r) none := by
  induction c with
  | first r is since =>
    have ⟨g, wy, la⟩ := starts_way (secret := secret) (Ls := Theirs named secret h w p) (n := some r) si ti is fun _ e => by cases e; exact since
    exact .yes _ _ _ g wy (fun t e nb => absurd (la t e) nb) (fun v x => (falls on x).1) fun v x => (falls on x).2
  | by_ r t word lets heard since fine rs ih =>
    have nl : ¬ t.leaves := fun ⟨k, n, e⟩ => by obtain ⟨_, e'⟩ := lets; rw [e'] at e; cases e
    refine .yes _ _ _ (some t) (.inl ⟨arrived_read si ti rs word nl (lets_bare lets), lets_last lets, lets, fun q e => by cases e; exact heard⟩) (fun t' e _ => ?_) (fun v x => (falls on x).1) fun v x => (falls on x).2
    cases e; exact ih fine
end
end Mine

/-! ## A thief who has one of her devices -/

namespace Mine
section
variable {named : Who → Device → Prop} {secret : Who → Key} {h : List Fact} {w : Who} {b : Option Record} {s : Record} {d : Device} {D E : Device → Prop} (st : Stolen named (Shows named secret) h w b d D E s) (ti : Timely h)
include st
theorem said_stays : ¬ s.leaves := fun ⟨k, n, e⟩ => by obtain ⟨L, b⟩ := st.puts; rw [b] at e; cases e
theorem stolen_let {p : Part} {u : Record} (e : u.part = everywhere) (du : D u.device) (un : u.name ∉ s.saves) : ¬ LetsBe (Theirs named secret h w p) s (some u) := by
  rintro ⟨r, q, z⟩; cases q
  rcases z with z | z
  · exact st.hers (z ▸ du)
  · exact z.elim un fun z => z.1 e
include ti
/-- What she said speaks against whatever he signed on that device, as long as she does not list it. -/
theorem stolen_hits {p : Part} {n g} (nl : ¬ LetsBe (Theirs named secret h w p) s n) (no : ∀ t, g = some t → b = some t ∨ s.name ∉ t.heard) : Hits (Read named secret h w) (Last named secret h w) (Theirs named secret h w p) d n g s :=
  have la := (since_last st.since ti).1
  ⟨arrived_read st.since ti st.came st.said (said_stays st) (have ⟨_, b⟩ := st.puts; bare b trivial), .inl st.puts, nl, fun t e => ⟨fun nb => (no t e).resolve_left fun q => nb ((la t).mpr q), fun l => st.came.aware t ((la t).mp l)⟩⟩
/-- **Nothing that he says about her devices stands**, once her word holds. -/
theorem his_falls {p : Part} {A : List Record} (hs : s ∈ A ∨ Says named secret h w (Theirs named secret h w p) true (s :: A) s.device (some s) none) :
    ∀ u, OfDevices h w u → (∀ c, b = some c → u.name ∉ c.saves) → D u.device → u.name ∉ s.saves → Says named secret h w (Theirs named secret h w p) false A u.device (some u) none := by
  obtain ⟨time, late⟩ := id ti
  suffices ∀ N u, time u.name < N → OfDevices h w u → (∀ c, b = some c → u.name ∉ c.saves) → D u.device → u.name ∉ s.saves → Says named secret h w (Theirs named secret h w p) false A u.device (some u) none from fun u => this _ u (Nat.lt_succ_self _)
  intro N; induction N with
  | zero => exact fun _ lt => absurd lt (Nat.not_lt_zero _)
  | succ N ih =>
    intro u lt ou nc du un
    have dead : ∀ {g}, u.device = d → (∀ t, g = some t → b = some t ∨ s.name ∉ t.heard) → Says named secret h w (Theirs named secret h w p) false A u.device (some u) (some g) := fun {g} e no => by
      have x := stolen_hits st ti (g := g) (stolen_let st (p := p) ou.1.2 du un) no
      rw [← e] at x
      exact hs.elim (.hit _ _ _ _ s x) (.hits _ _ _ _ s x)
    refine .no _ _ _ fun g wy => ?_
    rcases since_way st.since ti wy with ⟨is, e⟩ | ⟨c, r, e, _, q, sv⟩ | ⟨t, e, rt, nb, ⟨k, lt'⟩, hd⟩
    · exact dead (st.first _ du is) fun t q => .inl (e t q)
    · cases q; exact absurd (sv.resolve_right fun z => z.1 ou.1.2) (nc c e)
    · subst e
      have ot := of_theirs rt.1.1 rfl
      rcases st.lets t _ k none ot lt' du with ⟨e, no⟩ | ⟨dt, ut, nt⟩
      · exact dead e fun t' e => by cases e; exact .inr no
      · refine .broken _ _ _ t wy nb (ih t ?_ ot nt dt ut)
        have := late u ou.1.1 t.name (heard_told (hd u rfl)); omega
/-- What she does not list, by a device of his, stands no better. -/
theorem his_record {p : Part} {n : Option Record} {x : Device} (hs : Says named secret h w (Theirs named secret h w p) true [s] s.device (some s) none) (dx : D x) (nl : ¬ LetsBe (Theirs named secret h w p) s n)
    (old : x = d ∨ ∀ c r, b = some c → n = some r → ¬ Saves (Theirs named secret h w p) c r) : ¬ Says named secret h w (Theirs named secret h w p) true [] x n none := fun y => by
  cases y with
  | yes _ _ _ g wy on _ none_ =>
    have dead : x = d → (∀ t, g = some t → b = some t ∨ s.name ∉ t.heard) → False := fun e no => Stands.one _ _ _ _ hs (none_ s (e ▸ stolen_hits st ti nl no))
    rcases since_way st.since ti wy with ⟨is, e⟩ | ⟨c, r, e, eg, q, sv⟩ | ⟨t, e, rt, nb, ⟨k, lt⟩, _⟩
    · exact dead (st.first _ dx is) fun t q => .inl (e t q)
    · rcases old with old | old
      · exact dead old fun t q => .inl (e.trans (eg.symm.trans q))
      · exact old c r e q sv
    · subst e
      have ot := of_theirs rt.1.1 rfl
      rcases st.lets t _ k none ot lt dx with ⟨e, no⟩ | ⟨dt, ut, nt⟩
      · exact dead e fun t' e => by cases e; exact .inr no
      · exact Stands.one _ _ _ _ (on t rfl nb) (his_falls st ti (.inr hs) t ot nt dt ut)
/-- Whatever speaks against a word that hers uphold is his, and she does not list it. -/
theorem his_word {p : Part} {r v : Record} {g} (up : Upheld named (Shows named secret) h w b D s r) (x : Hits (Read named secret h w) (Last named secret h w) (Theirs named secret h w p) r.device (some r) g v) : D v.device ∧ v.name ∉ s.saves :=
  Classical.byContradiction fun no => by
    have ⟨rv, aw⟩ := (since_read st.since ti).mp x.1
    have ⟨L, e⟩ := puts_shut x.2.1 rv.2
    have m := up v L ⟨of_theirs rv.1 rfl, aw, came (puts_known rv.1 x.2.1), fun dv => Classical.byContradiction fun z => no ⟨dv, z⟩⟩ e
    exact x.2.2.1 ⟨r, rfl, .inr (.inl (by unfold Record.saves; rw [e]; exact m))⟩
/-- He signed it on one of his devices, and nothing stands of it. -/
theorem read_falls {p : Part} {A : List Record} (hs : s ∈ A ∨ Says named secret h w (Theirs named secret h w p) true (s :: A) s.device (some s) none) {v : Record} (rv : Read named secret h w v) (dv : D v.device) (un : v.name ∉ s.saves) : Says named secret h w (Theirs named secret h w p) false A v.device (some v) none :=
  have ⟨th, aw⟩ := (since_read st.since ti).mp rv
  his_falls st ti hs v (of_theirs th.1 rfl) (aware_new st.since ti (of_theirs th.1 rfl) aw) dv un
/-- **And her word holds**, whatever he says, as long as no word of his that is taken for granted puts out the device on which she said it, or one on which that rests. -/
theorem hers_holds {p : Part} {A : List Record} (sA : s ∈ A) (rest : ∀ v ∈ A, D v.device → v.name ∉ s.saves → ∀ y, v.puts y → y ≠ s.device ∧ ¬ E y) : Says named secret h w (Theirs named secret h w p) true A s.device (some s) none :=
  chain_holds (ok := fun r => (r.device = s.device ∨ E r.device) ∧ Upheld named (Shows named secret) h w b D s r) st.since ti (fun {r g v} on x => by
      have ⟨dv, un⟩ := his_word st ti on.2 x
      refine ⟨fun m => ?_, read_falls st ti (.inl (.tail _ sA)) x.1 dv un⟩
      have z := rest v m dv un r.device x.2.1
      exact on.1.elim z.1 z.2) (st.came.imp fun _ z => ⟨.inr z.1, z.2⟩) ⟨.inl rfl, st.held⟩
/-- What he says of these devices falls, if it is about none on which her word rests. -/
theorem elsewhere_falls {p : Part} {these : Device → Prop} (els : Elsewhere h w D E s these) {A : List Record} (hA : ∀ v ∈ A, D v.device → v.name ∈ s.saves) {v : Record} {y : Device} (rv : Read named secret h w v) (dv : D v.device) (un : v.name ∉ s.saves) (py : v.puts y) (ty : these y) :
    v ∉ A ∧ Says named secret h w (Theirs named secret h w p) false (v :: A) v.device (some v) none := by
  have ⟨l, e⟩ := puts_shut py rv.1.2
  have z := els v y l (of_theirs rv.1.1 rfl) dv un e ty
  refine ⟨fun m => un (hA v m dv), read_falls st ti (.inr (hers_holds st ti (.head _) fun u m du uu => ?_)) rv dv un⟩
  rcases List.mem_cons.mp m with q | m
  · exact absurd (q ▸ du) st.hers
  · rcases List.mem_cons.mp m with q | m
    · subst q; exact fun z' q => by rcases q with ⟨_, e'⟩ | ⟨_, _, e'⟩ <;> rw [e] at e' <;> cases e'; exact z
    · exact absurd (hA u m du) uu
theorem hers_alone (p : Part) : Says named secret h w (Theirs named secret h w p) true [s] s.device (some s) none := hers_holds st ti (.head _) fun _ m dv => absurd (List.mem_singleton.mp m ▸ dv) st.hers
/-- **And so nobody else of hers is out**, but whoever rests on the one that did it. -/
theorem others_stay {f : Record} {F : Device → Prop} (af : Arrived named h w b (fun t => F t.device ∧ Upheld named (Shows named secret) h w b D s t) f) (free : ∀ v, Hers named (Shows named secret) h w b D s v → ¬ v.puts f.device)
    (stays : ∀ t z l, OfDevices h w t → t.body = .says (.leave (some z) l) → Aware b t → ¬ Shows named secret h w z) (els : Elsewhere h w D E s fun y => y = f.device ∨ F y) : In named secret h w f.device := by
  have hers : ∀ {v}, Theirs named secret h w everywhere v → Aware b v → v.puts f.device → D v.device ∧ v.name ∉ s.saves := fun {v} th aw pv =>
    Classical.byContradiction fun no => free v ⟨of_theirs th rfl, aw, came (puts_known th pv), fun dv => Classical.byContradiction fun z => no ⟨dv, z⟩⟩ pv
  have hit : ∀ {g v}, Hits (Read named secret h w) (Last named secret h w) (Theirs named secret h w everywhere) f.device none g v → Says named secret h w (Theirs named secret h w everywhere) false [v] v.device (some v) none := fun {g v} y => by
    have ⟨rv, aw⟩ := (since_read st.since ti).mp y.1
    have ⟨dv, un⟩ := hers rv.1 aw y.2.1
    exact (elsewhere_falls st ti els (A := []) (fun _ m => nomatch m) y.1 dv un y.2.1 (.inl rfl)).2
  refine ⟨?_, fun l ⟨th, hd, k, n, e, ho⟩ => ?_⟩
  · cases af with
    | first _ is _ =>
      have ⟨g, wy, la⟩ := starts_way (secret := secret) (Ls := Theirs named secret h w everywhere) (n := none) st.since ti is fun _ e => by cases e
      exact .yes _ _ _ g wy (fun t e nb => absurd (la t e) nb) (fun _ _ => List.not_mem_nil) fun _ x => hit x
    | by_ _ t word lets heard _ fine rs =>
      have nl : ¬ t.leaves := fun ⟨k, n, e⟩ => by obtain ⟨_, e'⟩ := lets; rw [e'] at e; cases e
      refine .yes _ _ _ (some t) (.inl ⟨arrived_read st.since ti rs word nl (lets_bare lets), lets_last lets, lets, fun _ e => by cases e⟩) (fun t' e _ => ?_) (fun _ _ => List.not_mem_nil) fun _ x => hit x
      cases e
      exact chain_holds st.since ti (A := []) (fun {r g v} on x => have ⟨dv, un⟩ := his_word st ti on.2 x; elsewhere_falls st ti els (A := []) (fun _ m => nomatch m) x.1 dv un x.2.1 (.inr on.1)) rs fine
  · -- that she is gone, said by him
    have la := (since_last st.since ti).1
    have aw : Aware b l := fun c q => hd c ((la c).mpr q)
    have ol := of_theirs th rfl
    rcases ho with y | ⟨z, q, o⟩
    · have ⟨dl, un⟩ := hers th aw (.inr ⟨k, n, e⟩)
      exact his_record st ti (hers_alone st ti everywhere) dl (stolen_let st ol.1.2 dl un) (.inr fun c r q e sv => by cases e; exact aware_new st.since ti ol aw c q (sv.resolve_right fun z => z.1 ol.1.2)) y
    · exact stays l z n ol (q ▸ e) aw o.1
/-- **What she had put out before stays out.** -/
theorem stays_out {t : Record} {x : Device} {l : List Name} {F : Device → Prop} (ht : Hers named (Shows named secret) h w b D s t) (e : t.body = .says (.shut x l)) (at_ : Arrived named h w b (fun t => F t.device ∧ Upheld named (Shows named secret) h w b D s t) t)
    (up : Upheld named (Shows named secret) h w b D s t) (els : Elsewhere h w D E s fun y => y = t.device ∨ F y) (late : ∀ v, OfDevices h w v → v.lets x → t.name ∉ v.heard ∨ D v.device ∧ v.name ∉ s.saves) : ¬ In named secret h w x := fun i => by
  have la := (since_last st.since ti).1
  have holds : Says named secret h w (Theirs named secret h w everywhere) true [t] t.device (some t) none :=
    chain_holds (ok := fun r => (r.device = t.device ∨ F r.device) ∧ Upheld named (Shows named secret) h w b D s r) st.since ti (fun {r g v} on x => have ⟨dv, un⟩ := his_word st ti on.2 x
      elsewhere_falls st ti els (fun v m => List.mem_singleton.mp m ▸ ht.2.2.2) x.1 dv un x.2.1 on.1) (at_.imp fun _ z => ⟨.inr z.1, z.2⟩) ⟨.inl rfl, up⟩
  have rt : Read named secret h w t := arrived_read st.since ti at_ ht.1 (fun ⟨_, _, q⟩ => by rw [e] at q; cases q) (bare e trivial)
  have hits : ∀ {g}, (∀ u, g = some u → b = some u ∨ t.name ∉ u.heard) → Hits (Read named secret h w) (Last named secret h w) (Theirs named secret h w everywhere) x none g t := fun no =>
    ⟨rt, .inl ⟨l, e⟩, (fun ⟨_, e, _⟩ => by cases e), fun u e => ⟨fun nb => (no u e).resolve_left fun q => nb ((la u).mpr q), fun l => at_.aware u ((la u).mp l)⟩⟩
  cases i.1 with
  | yes _ _ _ g wy on _ none_ =>
    rcases since_way st.since ti wy with ⟨_, e⟩ | ⟨_, _, _, _, q, _⟩ | ⟨u, e, ru, nb, lt, _⟩
    · exact Stands.one _ _ _ _ holds (none_ t (hits fun u q => .inl (e u q)))
    · cases q
    · subst e
      rcases late u (of_theirs ru.1.1 rfl) lt with no | ⟨du, un⟩
      · exact Stands.one _ _ _ _ holds (none_ t (hits fun _ e => by cases e; exact .inr no))
      · exact Stands.one _ _ _ _ (on u rfl nb) (read_falls st ti (.inr (hers_alone st ti everywhere)) ru du un)
end
end Mine
/-- **What a thief signs changes nothing any more, but for the one device that did it**, whatever stands behind. -/
theorem devices_RIGHTS_30_after (named : Who → Device → Prop) (secret : Who → Key) (a : Deciding) : RIGHTS_30_after named (Mine.Shows named secret) (devices named secret a) := by
  intro h w b d D E s ti st
  refine ⟨fun x dx i => Mine.his_record st ti (Mine.hers_alone st ti everywhere) dx (fun ⟨_, e, _⟩ => by cases e) (.inr fun _ _ _ e => by cases e) i.1, fun r x rw_ dr na nl old m => ?_, fun f F af free stays els => Mine.others_stay st ti af free stays els,
    fun t x l F ht b at_ up els late => Mine.stays_out st ti ht b at_ up els late⟩
  subst rw_
  have nl' : ∀ {r' : Record}, r'.name = r.name → r'.part = r.part → r' ≠ s → ¬ Mine.LetsBe (Mine.Theirs named secret h r.who r.part) s (some r') := by
    rintro r' e1 e2 n1 ⟨q, eq, z⟩; cases eq
    rcases z with z | z
    · exact n1 z
    · refine nl ((Mine.onList (w := r.who) rfl).mpr ?_); unfold Mine.Saves at z ⊢; rwa [e1, e2] at z
  rcases m.1.1.2 na with y | ⟨⟨ru, act⟩, _, t, l, th, stt, ⟨k, le⟩, hd, cl⟩
  · exact Mine.his_record st ti (Mine.hers_alone st ti r.part) (x := r.mum.device) dr (nl' (r' := r.mum) rfl rfl fun e => by obtain ⟨L, b⟩ := st.puts; rw [← e] at b; cases b)
      (old.imp id fun old c r' q e sv => by cases e; exact old c q ((Mine.onList (w := r.who) rfl).mpr sv)) y.2
  · have rs : r ≠ s := fun e => act (have ⟨v, b, _⟩ := st.said.2.2; ⟨v, e ▸ b⟩)
    rcases st.lets t r.device k (some l) (Mine.of_theirs th rfl) le dr with ⟨e, no⟩ | ⟨dt, ut, nt⟩
    · have x := Mine.stolen_hits st ti (g := some t) (nl' (r' := r) rfl rfl rs) fun t' e => by cases e; exact .inr no
      rw [← e] at x
      exact Mine.Stands.one _ _ _ _ (Mine.hers_alone st ti r.part) (cl s x)
    · exact Mine.Stands.one _ _ _ _ stt.2 (Mine.his_falls st ti (.inr (Mine.hers_alone st ti t.part)) t (Mine.of_theirs th rfl) nt dt ut)

/-- **If each of two devices says that the other is out, both are**, whatever else is said on them, until one of them shows the recovery secret, and it is the true one (`JOIN_14`). -/
theorem both_out {named : Who → Device → Prop} {code : List Fact → Who → Key → Prop} {a : Deciding} (R : RIGHTS_30_after named code a) {h w b d d' D D' E E' s s'} (ti : Timely h)
    (one : Stolen named code h w b d D E s) (two : Stolen named code h w b d' D' E' s') : (∀ x, D x ∨ D' x → ¬ a.acts h w x) := fun x z => z.elim ((R ti one).1 x) ((R ti two).1 x)

/-! ## Leaving -/

/-- **Whoever left is gone**, whatever is signed on any of their devices, and with them whatever they did and do not list. -/
theorem devices_RIGHTS_31 (named : Who → Device → Prop) (secret : Who → Key) (a : Deciding) : RIGHTS_31_devices named (Mine.Shows named secret) (devices named secret a) := by
  intro h w b l k n ti si ol bl aw ways
  have la := (Mine.since_last si ti).1
  have g : Mine.Gone named secret h w l := by
    refine ⟨Mine.theirs_of ol (ways.elim (fun x => Mine.came_known x.1) fun x => Mine.arrived_known si x.1) (Mine.bare bl trivial), fun c q => aw c ((la c).mp q), k, n, bl, ?_⟩
    rcases ways with ⟨_, z, e, sh⟩ | ⟨ar, kl⟩
    · exact .inr ⟨z, e, Mine.showed_opens sh⟩
    · refine .inl (Mine.chain_holds si ti (fun {r g v} on x => absurd ?_ x.2.2.1) ar kl)
      have ⟨rv, av⟩ := (Mine.since_read si ti).mp x.1
      have ⟨L, e⟩ := Mine.puts_shut x.2.1 rv.2
      exact ⟨r, rfl, .inr (.inl (by unfold Record.saves; rw [e]; exact on v L (Mine.of_theirs rv.1 rfl) av (Mine.came (Mine.puts_known rv.1 x.2.1)) e))⟩
  refine ⟨fun x i => i.2 l g, fun r x rw_ na nl m => ?_⟩
  subst rw_
  have nl' : ∀ {r' : Record}, r'.name = r.name → r'.part = r.part → r' ≠ l → ¬ Mine.LetsBe (Mine.Theirs named secret h r.who r.part) l (some r') := by
    rintro r' e1 e2 n1 ⟨q, eq, z⟩; cases eq
    rcases z with z | z
    · exact n1 z
    · refine nl ((Mine.onList (w := r.who) rfl).mpr ?_); unfold Mine.Saves at z ⊢; rwa [e1, e2] at z
  rcases m.1.1.2 na with st | ag
  · exact nl' (r' := r.mum) rfl rfl (fun e => by rw [← e] at bl; cases bl) (st.1.2.2 l g)
  · exact nl' (r' := r) rfl rfl (fun e => na ⟨_, e ▸ bl, .inl rfl⟩) (ag.2.1.2 l g)

/-! ## The recovery secret -/

namespace Mine
section
variable {named : Who → Device → Prop} {secret : Who → Key} {h k : List Fact} {w : Who}
/-- Whoever never replaced one secret twice has them in a row. -/
theorem in_a_row (once : ∀ t t' y z₁ z₂, OfDevices h w t → OfDevices h w t' → Came named (Shows named secret) h w t.device → Came named (Shows named secret) h w t'.device → t.body = .says (.renew y z₁) → t'.body = .says (.renew y z₂) → y < z₁ → y < z₂ → z₁ = z₂)
    {r x y} (a : Later named secret h w r x) (b : Later named secret h w r y) : Later named secret h w x y ∨ Later named secret h w y x := by
  -- Along the row of `y`, the first step after `x` is the one that `x` takes.
  induction a with
  | self => exact .inl b
  | renew u m x rest word on_ bu newer ih =>
    rcases ih with m_y | y_m
    · -- `y` comes at or after `m`
      have step : ∀ {y}, Later named secret h w m y → y = m ∨ Later named secret h w x y := fun l => by
        induction l with
        | self => exact .inl rfl
        | renew u' n y' _ word' on' bu' newer' ih =>
          rcases ih with e | l
          · subst e
            have := once u u' n x y' (of_theirs word rfl) (of_theirs word' rfl) (came on_) (came on') bu bu' newer newer'
            exact .inr (this ▸ .self)
          · exact .inr (.renew u' n y' l word' on' bu' newer')
      rcases step m_y with e | l
      · subst e; exact .inr (.renew u y x .self word on_ bu newer)
      · exact .inl l
    · exact .inr (.renew u m x y_m word on_ bu newer)
theorem known_row {z : Key} (o : Known named secret h w (.inr z)) : Later named secret h w (secret w) z := by
  have go : ∀ {x}, Known named secret h w x → ∀ z, x = .inr z → Later named secret h w (secret w) z := fun o => by
    induction o with
    | first => exact fun _ e => by cases e
    | secret => exact fun _ e => by cases e; exact .self
    | letIn => exact fun _ e => by cases e
    | again => exact fun _ e => by cases e
    | renew s y z' here by_ b newer on_ _ _ ih => exact fun _ e => by cases e; exact .renew s y _ (ih y rfl) ⟨here, by_, ⟨here.1.2, _, b, rfl⟩, real_on on_ (bare b trivial)⟩ on_ b newer
  exact go o z rfl
theorem theirs_up {p : Part} {t : Record} (sub : ∀ f ∈ h, f ∈ k) (x : Theirs named secret h w p t) : Theirs named secret k w p t := ⟨⟨⟨sub _ x.1.1.1, x.1.1.2⟩, x.1.2⟩, x.2.1, x.2.2.1, real_up sub x.2.2.2⟩
theorem later_up (sub : ∀ f ∈ h, f ∈ k) {x y} (l : Later named secret h w x y) : Later named secret k w x y := by
  induction l with
  | self => exact .self
  | renew u y z' _ word on_ b newer ih => exact .renew u y z' ih (theirs_up sub word) (known_up sub on_) b newer
end
end Mine
/-- **She can always come back, and nothing that he signs undoes it**, whatever stands behind. -/
theorem devices_JOIN_14 (named : Who → Device → Prop) (secret : Who → Key) {a : Deciding} (I : a.Inner) : JOIN_14 named (Mine.Shows named secret) (devices named secret a) := by
  intro h w ti
  obtain ⟨z, kz, new⟩ := Mine.newest named secret h w
  refine ⟨z, kz, fun b L home_ part_ by_ says deaf hears used fresh => ⟨?_, fun more D => ?_⟩⟩
  · have hb : Here (.record b :: h) b := ⟨.head _, home_⟩
    have ks : (ownDevices named secret).keeps (.record b :: h) b := ⟨fun _ => Mine.real_begin ⟨home_, part_⟩ says (by rw [by_]; exact Mine.known_up (fun _ => .tail _) kz), fun na => absurd ⟨_, says, .inl rfl⟩ na⟩
    refine ⟨⟨ks, I.free (Sieve.sift_here.mpr ⟨hb, ks⟩) says rfl⟩, Mine.begins by_ home_ part_ says kz new (used.imp id Mine.came_known) fun t a m => ?_⟩
    exact (List.mem_cons.mp a.1.1).elim (fun e => by cases e; exact deaf m) fun i => (fresh t ⟨i, a.1.2⟩).1 m
  intro kk tk hers lets she secr once
  obtain ⟨time, late⟩ := tk
  have sub : ∀ f ∈ h, f ∈ kk := fun f m => List.mem_append_right _ (.tail _ m)
  have hb : At kk everywhere b := ⟨⟨List.mem_append_right _ (.head _), home_⟩, part_⟩
  have kzk := Mine.known_up (named := named) (secret := secret) (w := w) sub kz
  -- Whoever shows a secret of hers is she.
  have old : ∀ {y}, Mine.Known named secret kk w (.inr y) → Mine.Known named secret h w (.inr y) := by
    have go : ∀ {x}, Mine.Known named secret kk w x → ∀ y, x = .inr y → Mine.Known named secret h w (.inr y) := fun o => by
      induction o with
      | first => exact fun _ e => by cases e
      | secret => exact fun _ e => by cases e; exact .secret
      | letIn => exact fun _ e => by cases e
      | again => exact fun _ e => by cases e
      | renew s y z' here by_' b' newer _ shows _ ih =>
        intro _ e; cases e
        rcases secr s y ⟨here, by_', _, b', rfl⟩ (.inr (.inl ⟨_, b'⟩)) shows with e | ⟨m, c⟩
        · subst e; rw [says] at b'; cases b'
        · exact .renew s y _ ⟨m, here.2⟩ by_' b' newer (Mine.came_known c) (ih y rfl)
    exact fun {y} o => go o y rfl
  have thb : Mine.Theirs named secret kk w everywhere b := ⟨hb, by_, ⟨home_, _, says, rfl⟩, Mine.real_begin ⟨home_, part_⟩ says kzk⟩
  have bg : Mine.Begun named secret kk w b := by
    refine ⟨thb, z, L, says, kzk, fun u z' th kn e lt => ?_⟩
    rcases secr u z (Mine.of_theirs th rfl) (.inr (.inl ⟨z', e⟩)) kzk with q | ⟨m, c⟩
    · subst q; rw [says] at e; cases e
    · have kn := Mine.came_known c
      exact absurd lt (new u z' ⟨⟨m, th.1.2⟩, th.2.1, th.2.2.1, Mine.real_on kn (Mine.bare e trivial)⟩ kn e)
  have begun : ∀ {b'}, Mine.Begun named secret kk w b' → b' = b ∨ Here h b' := fun {b'} x => by
    obtain ⟨th, z', l, e, kz', _⟩ := x
    exact (secr b' z' (Mine.of_theirs th rfl) (.inl ⟨l, e⟩) kz').imp id And.left
  have la : Mine.Last named secret kk w b := ⟨bg, fun b' _ _ _ _ x _ _ _ => (begun x).elim (fun e => e ▸ deaf) fun m => (fresh _ m).1⟩
  have only_ : ∀ {b'}, Mine.Last named secret kk w b' → b' = b := fun {b'} x => by
    refine (begun x.1).elim id fun m => absurd ?_ (fresh _ m).2
    obtain ⟨⟨th, z', l, e, kz', _⟩, all⟩ := x
    -- Its secret is the same, or one that came before.
    have row : Mine.Later named secret kk w z' z := by
      rcases Mine.in_a_row once (Mine.known_row (old kz')) (Mine.known_row kz) with r | r
      · exact Mine.later_up sub r
      · have same : ∀ {y}, Mine.Later named secret h w z y → y = z := fun l => by
          induction l with
          | self => rfl
          | renew u y z' _ word on_ b newer ih => subst ih; exact absurd newer (new u z' word on_ b)
        rw [same r]; exact .self
    exact absurd (hears b' ⟨⟨m, th.1.2⟩, th.2.1, th.2.2.1.2⟩) (all b z' z l L bg e says row)
  have read : ∀ {t}, Mine.Read named secret kk w t → OfDevices kk w t ∧ b.name ∈ t.heard := fun r => ⟨Mine.of_theirs r.1.1 rfl, r.2.elim (fun n => absurd ⟨b, bg⟩ n) fun ⟨b', l, m⟩ => only_ l ▸ m⟩
  -- Nothing that he says stands.
  have falls : ∀ N u, time u.name < N → Mine.Read named secret kk w u → D u.device → ∀ A, Mine.Says named secret kk w (Mine.Theirs named secret kk w everywhere) false A u.device (some u) none := by
    intro N; induction N with
    | zero => exact fun _ lt => absurd lt (Nat.not_lt_zero _)
    | succ N ih =>
      intro u lt ru du A
      refine .no _ _ _ fun g wy => ?_
      cases g with
      | none => exact absurd ⟨b, bg⟩ wy.1
      | some t =>
        rcases wy with ⟨rt, nb, ⟨x, le⟩, hd⟩ | ⟨l, z⟩
        · have ⟨ot, hb'⟩ := read rt
          exact .broken _ _ _ t (.inl ⟨rt, nb, ⟨x, le⟩, hd⟩) nb (ih t (by have := late u ru.1.1.1.1 _ (Mine.heard_told (hd u rfl)); omega) rt (lets t _ x ot hb' le du) A)
        · have e := only_ l
          subst e
          rcases z with ⟨e, _⟩ | ⟨r, e, sv⟩
          · exact absurd du (e ▸ hers)
          · cases e
            have a1 := late u ru.1.1.1.1 _ (Mine.heard_told (read ru).2)
            exact absurd (sv.resolve_right fun z => z.1 ru.1.1.1.2) fun m => Nat.lt_asymm a1 (late t hb.1 _ (Mine.saves_told m))
  have hits : ∀ {d n g v}, Mine.Hits (Mine.Read named secret kk w) (Mine.Last named secret kk w) (Mine.Theirs named secret kk w everywhere) d n g v → Mine.Says named secret kk w (Mine.Theirs named secret kk w everywhere) false [v] v.device (some v) none := fun {d n g v} x => by
    have ⟨ov, m⟩ := read x.1
    exact falls _ v (Nat.lt_succ_self _) x.1 (Classical.byContradiction fun nd => she v d ov m nd x.2.1) _
  -- Nor is she gone because he says so.
  have stays : ∀ l, ¬ Mine.Gone named secret kk w l := fun l ⟨th, hd, k, n, e, ho⟩ => by
    have ol := Mine.of_theirs th rfl
    have m := hd b la
    have dl : D l.device := Classical.byContradiction fun nd => she l b.device ol m nd (.inr ⟨k, n, e⟩)
    rcases ho with y | ⟨z', q, o⟩
    · cases y with
      | yes _ _ _ g wy on _ _ =>
        cases g with
        | none => exact wy.1 ⟨b, bg⟩
        | some t =>
          rcases wy with ⟨rt, nb, ⟨x, le⟩, _⟩ | ⟨la', z⟩
          · have ⟨ot, m'⟩ := read rt
            exact Mine.Stands.one _ _ _ _ (on t rfl nb) (falls _ t (Nat.lt_succ_self _) rt (lets t _ x ot m' le dl) [])
          · have e' := only_ la'; subst e'
            rcases z with ⟨e', _⟩ | ⟨r, e', sv⟩
            · exact hers (e' ▸ dl)
            · cases e'; exact absurd (sv.resolve_right fun z => z.1 ol.1.2) fun m' => Nat.lt_asymm (late l ol.1.1 _ (Mine.heard_told m)) (late t hb.1 _ (Mine.saves_told m'))
    · rcases secr l z' ol (.inr (.inr ⟨n, q ▸ e⟩)) o.1 with q | ⟨m', _⟩
      · subst q; exact hers dl
      · exact (fresh _ m').1 m
  refine ⟨⟨.yes _ _ _ (some b) (.inr ⟨la, .inl ⟨rfl, fun _ e => by cases e⟩⟩) (fun t e nb => absurd (by cases e; exact la) nb) (fun _ _ => List.not_mem_nil) fun v x => hits x, stays⟩, fun x dx i => ?_⟩
  cases i.1 with
  | yes _ _ _ g wy on _ _ =>
    cases g with
    | none => exact wy.1 ⟨b, bg⟩
    | some t =>
      rcases wy with ⟨rt, nb, ⟨o, le⟩, _⟩ | ⟨l, z⟩
      · have ⟨ot, m⟩ := read rt
        exact Mine.Stands.one _ _ _ _ (on t rfl nb) (falls _ t (Nat.lt_succ_self _) rt (lets t x o ot m le dx) [])
      · have e := only_ l; subst e
        rcases z with ⟨e, _⟩ | ⟨_, e, _⟩
        · exact hers (e ▸ dx)
        · cases e

/-- **And she loses nothing by it**, if she lists what counts. -/
theorem devices_JOIN_14_keeps (named : Who → Device → Prop) (secret : Who → Key) {a : Deciding} (I : a.Inner) : JOIN_14_keeps named (Mine.Shows named secret) (devices named secret a) := by
  intro h w ti hd apart once
  obtain ⟨z, kz, new⟩ := Mine.newest named secret h w
  obtain ⟨time, late⟩ := ti
  classical
  -- What counts: every act that is evidence, and what lets in an agent, if that stands.
  let ev := fun r : Record => Head h r ∧ r.who = w ∧ (¬ r.always ∧ Mine.Kept named secret h r ∨ (∃ d l, r.lends d l) ∧ Mine.StandsAs named secret h w r)
  let L : List Name := h.filterMap fun | .record r | .newer r _ _ => if ev r then some r.name else none | _ => none
  have inL : ∀ {n}, n ∈ L ↔ ∃ r, ev r ∧ r.name = n := fun {n} => by
    refine List.mem_filterMap.trans ⟨fun ⟨f, m, e⟩ => ?_, fun ⟨r, i, e⟩ => ?_⟩
    · cases f with
      | record r => dsimp only at e; split at e <;> cases e; exact ⟨r, ‹_›, rfl⟩
      | newer r x l => dsimp only at e; split at e <;> cases e; exact ⟨r, ‹_›, rfl⟩
      | _ => cases e
    · rcases i.1.1 with m | ⟨x, l, m⟩
      · exact ⟨_, m, by dsimp only; rw [ite_eq_left i, e]⟩
      · exact ⟨_, m, by dsimp only; rw [ite_eq_left i, e]⟩
  have onL : ∀ {r}, Head h r → (r.name ∈ L ↔ ev r) := fun {r} hr => inL.trans ⟨fun ⟨r', i, e⟩ => hd.1 r' r i.1 hr e ▸ i, fun i => ⟨r, i, rfl⟩⟩
  refine ⟨z, L, kz, fun b home_ part_ by_ says deaf hears used0 fresh => ?_⟩
  have used : Mine.Unused named secret h w b.device := used0.imp (fun f r x => f r ⟨.inl x.1, x.2⟩) Mine.came_known
  have old : ∀ {t p}, At (.record b :: h) p t → t = b ∨ At h p t := fun a => (List.mem_cons.mp a.1.1).imp (fun e => by cases e; rfl) fun m => ⟨⟨m, a.1.2⟩, a.2⟩
  have sub : ∀ f ∈ h, f ∈ Fact.record b :: h := fun _ => .tail _
  have here_ : ∀ {t p}, At h p t → Head h t := fun a => ⟨.inl a.1.1, a.1.2⟩
  have notHeard : ∀ {r}, Head h r → b.name ∉ r.heard := fun hr m => (fresh _ hr).1 (Mine.heard_told m)
  have kn : ∀ {x}, Mine.Known named secret (.record b :: h) w x → Mine.Known named secret h w x ∨ x = .inl b.device := Mine.known_begun says used
  have knd : ∀ {r}, Head h r → r.who = w → (Mine.Known named secret (.record b :: h) w (.inl r.device) ↔ Mine.Known named secret h w (.inl r.device)) := fun hr rw_ => ⟨fun k => (kn k).elim id fun e => used0.elim (fun f => absurd (Sum.inl.inj e) (f _ hr rw_)) fun k => by rw [e]; exact Mine.came_known k, Mine.known_up sub⟩
  have knz : ∀ {y}, Mine.Known named secret (.record b :: h) w (.inr y) ↔ Mine.Known named secret h w (.inr y) := ⟨fun k => (kn k).resolve_right (fun e => by cases e), Mine.known_up sub⟩
  have rel : ∀ {r}, Head h r → r.who = w → (Mine.Real named secret (.record b :: h) w r ↔ Mine.Real named secret h w r) := fun hr rw_ => and_congr (or_congr (knd hr rw_) (and_congr_right fun _ => exists_congr fun _ => exists_congr fun _ => and_congr_right fun _ => knz)) (forall_congr' fun _ => imp_congr_right fun _ => knz)
  have thr : ∀ {t p}, Head h t → (Mine.Theirs named secret (.record b :: h) w p t ↔ Mine.Theirs named secret h w p t) := fun {t p} ht =>
    ⟨fun ⟨a, x, y, re⟩ => ⟨(old a).resolve_left fun e => (fresh _ ht).2 (by rw [e]), x, y, (rel ht x).mp re⟩, fun ⟨a, x, y, re⟩ => ⟨⟨⟨sub _ a.1.1, a.1.2⟩, a.2⟩, x, y, (rel ht x).mpr re⟩⟩
  have thb : Mine.Theirs named secret (.record b :: h) w everywhere b := ⟨⟨⟨.head _, home_⟩, part_⟩, by_, ⟨home_, _, says, rfl⟩, Mine.real_begin ⟨home_, part_⟩ says (knz.mpr kz)⟩
  have bsw : Sieve.Sways b := ⟨home_, _, says, rfl⟩
  have theirs_old : ∀ {t p}, Mine.Theirs named secret (.record b :: h) w p t → t = b ∨ Head h t ∧ Mine.Theirs named secret h w p t := fun x => (old x.1).imp id fun a => ⟨here_ a, (thr (here_ a)).mp x⟩
  have opens : Mine.Opens named secret (.record b :: h) w b z := ⟨knz.mpr kz, fun u z' th k e lt => by
    rcases theirs_old th with q | ⟨hu, th⟩
    · subst q; rw [says] at e; cases e
    · exact absurd lt (new u z' th ((knd hu th.2.1).mp k) e)⟩
  have bg : Mine.Begun named secret (.record b :: h) w b := ⟨thb, z, L, says, opens⟩
  have heardBy : ∀ {t}, Mine.Theirs named secret (.record b :: h) w everywhere t → b.name ∉ t.heard := fun x => (theirs_old x).elim (fun e => e ▸ deaf) fun x => notHeard x.1
  have la : Mine.Last named secret (.record b :: h) w b := ⟨bg, fun b' _ _ _ _ x _ _ _ => heardBy x.1⟩
  have only_ : ∀ {t}, Mine.Last named secret (.record b :: h) w t → t = b := fun {t} x => by
    refine (theirs_old x.1.1).elim id fun ⟨ht, th⟩ => ?_
    obtain ⟨⟨_, z', l, e, kz', _⟩, all⟩ := x
    have row : Mine.Later named secret (.record b :: h) w z' z := by
      rcases Mine.in_a_row once (Mine.known_row (knz.mp kz')) (Mine.known_row kz) with r | r
      · exact Mine.later_up sub r
      · have same : ∀ {y}, Mine.Later named secret h w z y → y = z := fun l => by
          induction l with
          | self => rfl
          | renew u y z' _ word on_ b newer ih => subst ih; exact absurd newer (new u z' word on_ b)
        rw [same r]; exact .self
    exact absurd (hears t th.1 ⟨_, e⟩) (all b z' z l L bg e says row)
  have none_ : ¬ Mine.Never named secret (.record b :: h) w := fun n => n ⟨b, bg⟩
  -- Nothing is read any more, and nobody is gone.
  have noRead : ∀ {t}, ¬ Mine.Read named secret (.record b :: h) w t := fun x => x.2.elim none_ fun ⟨b', l, m⟩ => heardBy x.1.1 (only_ l ▸ m)
  have noGone : ∀ {l}, ¬ Mine.Gone named secret (.record b :: h) w l := fun g => heardBy g.1 (g.2.1 b la)
  have sv : ∀ {r}, Head h r → (Mine.Saves (Mine.Theirs named secret (.record b :: h) w r.part) b r ↔ ev r) := fun {r} hr => by
    refine ⟨fun x => ?_, fun i => .inl (by unfold Record.saves; rw [says]; exact (onL hr).mpr i)⟩
    rcases x with m | ⟨ne, d, th, _, m, m'⟩
    · unfold Record.saves at m; rw [says] at m; exact (onL hr).mp m
    · rcases theirs_old th with q | ⟨hh, th⟩
      · subst q; exact absurd (th.1.2.symm.trans part_) ne
      · unfold Record.saves at m; rw [says] at m
        rcases ((onL hh).mp m).2.2 with ⟨na, _⟩ | ⟨⟨x, l, k, e⟩, _⟩
        · have ⟨_, v, e, y⟩ := th.2.2.1; exact absurd ⟨v, e, .inl y⟩ na
        · unfold Record.saves at m'; rw [e] at m'; cases m'
  have standsAs : ∀ {r}, Head h r → r.who = w → ∀ {r' : Record}, r'.name = r.name → r'.device = r.device → r'.part = r.part → r'.heard = r.heard → (Mine.StandsAs named secret (.record b :: h) w r' ↔ Mine.Known named secret h w (.inl r.device) ∧ ev r) := fun {r} hr rw_ {r'} e1 e2 e3 e4 => by
    have sv' : Mine.Saves (Mine.Theirs named secret (.record b :: h) w r'.part) b r' ↔ ev r := by
      refine .trans ?_ (sv hr); unfold Mine.Saves; rw [e1, e3]
    unfold Mine.StandsAs
    rw [e2, knd hr rw_]
    refine ⟨fun ⟨⟨k, af, _⟩, _⟩ => ⟨k, af.elim (fun n => absurd n none_) fun ⟨b', l, m⟩ => ?_⟩, fun ⟨k, i⟩ => ⟨⟨k, .inr ⟨b, la, .inr (sv'.mpr i)⟩, fun l g => absurd g noGone⟩, ?_⟩⟩
    · have e := only_ l; subst e
      exact m.elim (fun m => absurd (e4 ▸ m) (notHeard hr)) sv'.mp
    · exact .yes _ _ _ (some b) (.inr ⟨la, .inr ⟨r', rfl, sv'.mpr i⟩⟩) (fun t e nb => absurd (by cases e; exact la) nb) (fun s x => absurd x.1 noRead) fun s x => absurd x.1 noRead
  have lends_ev : ∀ {t d l}, Head h t → t.who = w → t.lends d l → (Mine.StandsAs named secret (.record b :: h) w t ↔ Mine.StandsAs named secret h w t) := fun {t d l} ht tw le => by
    rw [standsAs ht tw rfl rfl rfl rfl]
    refine ⟨fun ⟨_, i⟩ => i.2.2.elim (fun x => absurd (have ⟨k, e⟩ := le; ⟨_, e, .inl rfl⟩) x.1) And.right, fun x => ⟨x.1.1, ht, tw, .inr ⟨⟨d, l, le⟩, x⟩⟩⟩
  have agent : ∀ {r}, Head h r → ¬ r.always → (Mine.ByAgent named secret (.record b :: h) w r ↔ ev r ∧ Mine.ByAgent named secret h w r ∨ ev r ∧ (r.run ≠ none ∧ ¬ r.isWord) ∧ ∃ t l, Mine.Theirs named secret h w everywhere t ∧ Mine.StandsAs named secret h w t ∧ t.lends r.device l ∧ t.name ∈ r.heard) := fun {r} hr _ => by
    constructor
    · rintro ⟨ru, ⟨af, _⟩, t, l, th, st, le, m, _⟩
      have i : ev r := af.elim (fun n => absurd n none_) fun ⟨b', l, m⟩ => by
        have e := only_ l; subst e
        exact m.elim (fun m => absurd m (notHeard hr)) (sv hr).mp
      have ⟨ht, th⟩ := (theirs_old th).resolve_left fun q => by subst q; obtain ⟨k, e⟩ := le; rw [says] at e; cases e
      exact .inr ⟨i, ru, t, l, th, (lends_ev ht th.2.1 le).mp st, le, m⟩
    · intro x
      have ⟨i, ru, t, l, th, st, le, m⟩ : ev r ∧ (r.run ≠ none ∧ ¬ r.isWord) ∧ ∃ t l, Mine.Theirs named secret h w everywhere t ∧ Mine.StandsAs named secret h w t ∧ t.lends r.device l ∧ t.name ∈ r.heard :=
        x.elim (fun ⟨i, ru, _, t, l, th, st, le, m, _⟩ => ⟨i, ru, t, l, th, st, le, m⟩) id
      have ht := here_ th.1
      exact ⟨ru, ⟨.inr ⟨b, la, .inr ((sv hr).mpr i)⟩, fun l g => absurd g noGone⟩, t, l, (thr ht).mpr th, (lends_ev ht th.2.1 le).mpr st, le, m, fun s x => absurd x.1 noRead⟩
  have still : ∀ r, (r.who = w → True → Head h r) → ¬ (ownDevices named secret).Turns h b r := fun r hr => by
    by_cases e : r.who = w
    rotate_left
    · exact (ownDevices_good named secret).own fun q => e (q.trans by_)
    have hr := hr e trivial
    have mum := standsAs hr e (r' := r.mum) rfl rfl rfl rfl
    have ke : Mine.Kept named secret (.record b :: h) r ↔ Mine.Kept named secret h r := by
      by_cases al : r.always
      · exact ⟨fun k => ⟨fun _ => e ▸ (rel hr e).mp (e ▸ k.1 al), fun na => absurd al na⟩, fun k => ⟨fun _ => e ▸ (rel hr e).mpr (e ▸ k.1 al), fun na => absurd al na⟩⟩
      · have evk : ev r → Mine.Kept named secret h r := fun i => i.2.2.elim And.right fun ⟨⟨d, l, k, q⟩, _⟩ => absurd ⟨_, q, .inl rfl⟩ al
        refine ⟨fun k => evk ?_, fun k => ⟨fun x => absurd x al, fun _ => ?_⟩⟩
        · rcases k.2 al with x | x
          · rw [e] at x; exact (mum.mp x).2
          · rw [e] at x; exact ((agent hr al).mp x).elim And.left And.left
        · have i : ev r := ⟨hr, e, .inl ⟨al, k⟩⟩
          rw [e]
          rcases k.2 al with x | x
          · rw [e] at x; exact .inl (mum.mpr ⟨x.1.1, i⟩)
          · rw [e] at x; exact .inr ((agent hr al).mpr (.inl ⟨i, x⟩))
    have helped : Mine.Helped named secret (.record b :: h) r ↔ Mine.Helped named secret h r := and_congr_right fun _ => exists_congr fun t => exists_congr fun l => by
      rw [e]
      refine ⟨fun ⟨th, k, le, m⟩ => ?_, fun ⟨th, k, le, m⟩ => ⟨(thr (here_ th.1)).mpr th, Mine.known_up sub k, le, m⟩⟩
      have ⟨ht, th⟩ := (theirs_old th).resolve_left fun q => by subst q; obtain ⟨k, e⟩ := le; rw [says] at e; cases e
      exact ⟨th, (knd ht th.2.1).mp k, le, m⟩
    refine fun tr => tr ⟨ke, and_congr (or_congr (by rw [e]; exact knd hr e) helped) (not_congr ke), fun x => imp_congr_right fun _ => imp_congr_right fun act => ?_⟩
    rw [e]
    have al : ¬ r.always := fun ⟨v, q, _⟩ => act ⟨v, q⟩
    refine or_congr ⟨fun x => ?_, fun x => mum.mpr ⟨x.1.1, hr, e, .inl ⟨al, fun y => absurd y al, fun _ => .inl (e ▸ x)⟩⟩⟩ (exists_congr fun t => exists_congr fun l => ?_)
    · have ⟨k, i⟩ := mum.mp x
      rcases i.2.2 with ⟨_, y⟩ | ⟨⟨d, l, k, q⟩, _⟩
      · rcases y.2 al with y | ⟨_, _, t, l, th, _, le, _⟩
        · rwa [e] at y
        · rw [e] at th; exact absurd (Mine.came k) (apart t _ l (Mine.of_theirs th rfl) le)
      · exact absurd ⟨_, q⟩ act
    · refine ⟨fun ⟨th, st, le, z⟩ => ?_, fun ⟨th, st, le, z⟩ => ?_⟩
      · have nb : t ≠ b := fun q => by subst q; obtain ⟨k, e⟩ := le; rw [says] at e; cases e
        have th : (Mine.Theirs named secret h w everywhere t ∨ Mine.Theirs named secret h w r.part t) ∧ Head h t := th.elim (fun x => have y := (theirs_old x).resolve_left nb; ⟨.inl y.2, y.1⟩) fun x => have y := (theirs_old x).resolve_left nb; ⟨.inr y.2, y.1⟩
        exact ⟨th.1, (lends_ev th.2 (th.1.elim (·.2.1) (·.2.1)) le).mp st, le, z⟩
      · have ht : Head h t := th.elim (fun x => here_ x.1) fun x => here_ x.1
        exact ⟨th.imp (thr ht).mpr (thr ht).mpr, (lends_ev ht (th.elim (·.2.1) (·.2.1)) le).mpr st, le, z⟩
  have ks : (ownDevices named secret).keeps (.record b :: h) b := ⟨fun _ => by rw [by_]; exact thb.2.2.2, fun na => absurd ⟨_, says, .inl rfl⟩ na⟩
  have ⟨m, n⟩ := devices_still named secret I (w := w) (P := fun _ => True) says rfl (fun t a wd nr => hears t ⟨a, (part_ ▸ nr : Near everywhere t.part).elim id id⟩ wd) (fun r hr => ⟨(fresh r hr).2, (fresh r hr).1⟩) ks still
  refine ⟨Mine.begins by_ home_ part_ says kz new used fun t a i => ?_, fun r x hr => m r x fun e _ => hr e, fun q p x _ => n q p x⟩
  exact (List.mem_cons.mp a.1.1).elim (fun e => by cases e; exact deaf i) fun j => (fresh t ⟨.inl j, a.1.2⟩).1 (Mine.heard_told i)

/-! ## What no rule can do -/

/-- **Two of Alice's devices put each other out, and nobody can say who has which.** On her first phone (1) she let in a laptop (2), and then a tablet (3). The laptop says that the tablet is out. The tablet says that the phone is out, and what had come in by the phone with it, but for itself.

    If somebody stole the tablet, she said the first on her laptop, and he the second. So her phone is hers. If somebody stole the phone, and let in that laptop with it, she said the second on her tablet, and he the first. So the phone is not hers. The same four words are here both times. So one of the two thieves is out only if a thief can put out what the word about him rests on.
    `ownDevices` goes by the second: with the phone goes the laptop that rests on it. If it was the first after all, she begins again with her recovery secret. -/
theorem no_rule_for_both (named : Who → Device → Prop) (w : Who) (one : ∀ x, named w x ↔ x = 1) (code : List Fact → Who → Key → Prop) (a : Deciding) : ¬ RIGHTS_30_wished named code a := fun all => by
  let r (n : Name) (d : Device) (v : Word) (l : List Name) : Record := { name := n, who := w, device := d, part := everywhere, heard := l, body := .says v }
  let r1 := r 1 1 (.letIn 2 0) []; let r2 := r 2 1 (.letIn 3 0) [1]; let r3 := r 3 2 (.shut 3 []) [1, 2]; let r4 := r 4 3 (.shut 1 [2]) [1, 2]
  let h : List Fact := [.record r4, .record r3, .record r2, .record r1]
  have here : ∀ {t}, OfDevices h w t → t = r4 ∨ t = r3 ∨ t = r2 ∨ t = r1 := fun o => by
    have := o.1.1.1
    simpa [h] using this
  have of : ∀ {t : Record}, .record t ∈ h → t.doc = home → t.part = everywhere → t.who = w → (∃ v, t.body = .says v ∧ v.sways = true) → OfDevices h w t := fun a b c d e => ⟨⟨⟨a, b⟩, c⟩, d, e⟩
  have o1 : OfDevices h w r1 := of (by simp [h]) rfl rfl rfl ⟨_, rfl, rfl⟩
  have o2 : OfDevices h w r2 := of (by simp [h]) rfl rfl rfl ⟨_, rfl, rfl⟩
  have o3 : OfDevices h w r3 := of (by simp [h]) rfl rfl rfl ⟨_, rfl, rfl⟩
  have o4 : OfDevices h w r4 := of (by simp [h]) rfl rfl rfl ⟨_, rfl, rfl⟩
  have ti : Timely h := ⟨id, fun t ht n m => by
    have ht := ht.1
    simp only [h, List.mem_cons, Fact.record.injEq, List.not_mem_nil, or_false] at ht
    rcases ht with e | e | e | e <;> subst e
    · exact (show ∀ n ∈ r4.told, n < 4 by simp [r4, r, Record.told, Record.honours, Record.takesIn, Record.speaksOf]) n m
    · exact (show ∀ n ∈ r3.told, n < 3 by simp [r3, r, Record.told, Record.honours, Record.takesIn, Record.speaksOf]) n m
    · exact (show ∀ n ∈ r2.told, n < 2 by simp [r2, r, Record.told, Record.honours, Record.takesIn, Record.speaksOf]) n m
    · exact (show ∀ n ∈ r1.told, n < 1 by simp [r1, r, Record.told, Record.honours, Record.takesIn, Record.speaksOf]) n m⟩
  have puts : ∀ {t x}, OfDevices h w t → t.puts x → (t = r4 ∧ x = 1) ∨ (t = r3 ∧ x = 3) := fun {t x} o p => by
    rcases here o with e | e | e | e <;> subst e <;> rcases p with ⟨l, e⟩ | ⟨k, l, e⟩ <;> cases e
    · exact .inl ⟨rfl, rfl⟩
    · exact .inr ⟨rfl, rfl⟩
  have lets : ∀ {t x k o}, OfDevices h w t → t.body = .says (.letIn x k o) → (t = r2 ∧ x = 3) ∨ (t = r1 ∧ x = 2) := fun {t x k o} ot e => by
    rcases here ot with z | z | z | z <;> subst z <;> cases e
    · exact .inl ⟨rfl, rfl⟩
    · exact .inr ⟨rfl, rfl⟩
  have never : ∀ t z l, OfDevices h w t → t.body = .says (.begin_ z l) → ¬ code h w z := fun t z l o e => by
    rcases here o with z | z | z | z <;> subst z <;> cases e
  have aw : ∀ t, Aware none t := fun _ _ e => by cases e
  have shuts : ∀ {t x L}, OfDevices h w t → t.body = .says (.shut x L) → (t = r4 ∧ x = 1) ∨ (t = r3 ∧ x = 3) := fun o e => puts o (.inl ⟨_, e⟩)
  have A : Stolen named code h w none 3 (· = 3) (· = 1) r3 := {
    since := never
    said := o3
    puts := ⟨_, rfl⟩
    his := rfl
    hers := fun e => by cases e
    first := fun x e n => by have := (one x).mp n; omega
    lets := fun t x k o ot b e => by
      rcases lets ot b with ⟨z, y⟩ | ⟨z, y⟩ <;> subst z <;> subst y
      · exact .inl ⟨rfl, by simp [r2, r3, r]⟩
      · cases e
    came := .by_ _ r1 o1 ⟨_, rfl⟩ (by simp [r1, r3, r]) (aw _) ⟨rfl, fun v L hv e => by
      rcases shuts hv.1 e with ⟨z, y⟩ | ⟨z, y⟩ <;> subst z
      · have m := hv.2.2.2 rfl; cases m
      · cases y⟩ (.first _ ((one 1).mpr rfl) (aw _))
    held := fun v L hv e => by rcases shuts hv.1 e with ⟨_, y⟩ | ⟨_, y⟩ <;> cases y }
  have B : Stolen named code h w none 1 (fun x => x = 1 ∨ x = 2) (· = 1) r4 := {
    since := never
    said := o4
    puts := ⟨_, rfl⟩
    his := .inl rfl
    hers := fun e => by rcases e with e | e <;> cases e
    first := fun x _ n => (one x).mp n
    lets := fun t x k o ot b e => by
      rcases lets ot b with ⟨z, y⟩ | ⟨z, y⟩ <;> subst z <;> subst y
      · rcases e with e | e <;> cases e
      · exact .inr ⟨.inl rfl, by simp [r1, r4, r, Record.saves], fun _ e => by cases e⟩
    came := .by_ _ r2 o2 ⟨_, rfl⟩ (by simp [r2, r4, r]) (aw _) ⟨rfl, fun v L hv e => by
      rcases shuts hv.1 e with ⟨z, y⟩ | ⟨z, y⟩ <;> subst z
      · cases e; simp [r2, r]
      · cases y⟩ (.first _ ((one 1).mpr rfl) (aw _))
    held := fun v L hv e => by
      rcases shuts hv.1 e with ⟨z, y⟩ | ⟨z, y⟩ <;> subst z
      · cases y
      · have m := hv.2.2.2 (.inr rfl); simp [r3, r4, r, Record.saves] at m }
  refine (all ti B).1 1 (.inl rfl) ((all ti A).2 1 ((one 1).mpr rfl) (fun v hv p => ?_) fun v y l o d e => ?_)
  · rcases puts hv.1 p with ⟨z, y⟩ | ⟨z, y⟩ <;> subst z
    · have m := hv.2.2.2 rfl; cases m
    · cases y
  · rcases shuts o e with ⟨z, y⟩ | ⟨z, y⟩ <;> subst z <;> subst y
    · exact fun e => by cases e
    · cases d

/-! ## It does happen

    `no_rule_for_both` has two such thefts, of somebody who never began again. Here is one of somebody who did. -/

/-- Alice lost everything, and began again on a new phone (500). On that one she let in a new laptop (501), and now that is stolen, and she says so. So what is said of a thief is said of her as well. -/
theorem stolen_again (named : Who → Device → Prop) (code : List Fact → Who → Key → Prop) (w : Who) (known : ∀ h, code h w 7) : ∃ h b d D E s, Timely h ∧ Stolen named code h w (some b) d D E s := by
  let r (n : Name) (v : Word) (l : List Name) : Record := { name := n, who := w, device := 500, part := everywhere, heard := l, body := .says v }
  let b := r 1 (.begin_ 7 []) []; let l := r 2 (.letIn 501 3) [1]; let s := r 3 (.shut 501 []) [1, 2]
  let h : List Fact := [.record s, .record l, .record b]
  have here : ∀ {t}, OfDevices h w t → t = s ∨ t = l ∨ t = b := fun o => by have := o.1.1.1; simpa [h] using this
  refine ⟨h, b, 501, (· = 501), fun _ => False, s, ⟨id, fun t ht n m => ?_⟩, ?_⟩
  · have ht := ht.1
    simp only [h, List.mem_cons, Fact.record.injEq, List.not_mem_nil, or_false] at ht
    rcases ht with e | e | e <;> subst e
    · exact (show ∀ n ∈ s.told, n < 3 by simp [s, r, Record.told, Record.honours, Record.takesIn, Record.speaksOf]) n m
    · exact (show ∀ n ∈ l.told, n < 2 by simp [l, r, Record.told, Record.honours, Record.takesIn, Record.speaksOf]) n m
    · exact (show ∀ n ∈ b.told, n < 1 by simp [b, r, Record.told, Record.honours, Record.takesIn, Record.speaksOf]) n m
  exact {
    since := ⟨7, [], ⟨⟨⟨.tail _ (.tail _ (.head _)), rfl⟩, rfl⟩, rfl, _, rfl, rfl⟩, rfl, ⟨known h, fun u z' o _ e _ => by rcases here o with q | q | q <;> subst q <;> cases e⟩,
      fun t z' l' o e _ => by rcases here o with q | q | q <;> subst q <;> first | exact .inl rfl | cases e⟩
    said := ⟨⟨⟨.head _, rfl⟩, rfl⟩, rfl, _, rfl, rfl⟩
    puts := ⟨_, rfl⟩
    his := rfl
    hers := fun e => by cases e
    first := fun _ e _ => e
    lets := fun t x k o ot e _ => by
      rcases here ot with q | q | q <;> subst q <;> cases e
      exact .inl ⟨rfl, by simp [s, l, r]⟩
    came := .first _ rfl fun c e => by cases e; exact .head _
    held := fun v L hv e => by rcases here hv.1 with q | q | q <;> subst q <;> cases e }

/-! ## The rest -/

section
variable (named : Who → Device → Prop) (secret : Who → Key) {a : Deciding}
theorem devices_RIGHTS_20 (I : a.Inner) : RIGHTS_20_devices named (Mine.Shows named secret) (devices named secret a) :=
  have O := devices_owned (named := named) (secret := secret) I.lawful I.free
  ⟨O.1, fun {h s w} ne => ⟨fun _ => (ownDevices_good named secret).other ne, fun z => by
      have := (Mine.alike_more (named := named) (secret := secret) (h := h) (p := everywhere) fun x => ne x.1).known
      show Mine.Known named secret _ w _ ↔ Mine.Known named secret _ w _; rw [this]⟩, fun m no => (O.2.1 m).resolve_left no, O.2.2.1⟩
theorem devices_RIGHTS_34 (a : Deciding) : RIGHTS_34_shown (Mine.Shows named secret) (devices named secret a) := fun {h s k} c e => by
  have al : s.always := by
    unfold Record.shown at e; split at e
    · rename_i b; exact ⟨_, b, .inr rfl⟩
    · rename_i b; exact ⟨_, b, .inl rfl⟩
    · cases e
  exact (c.1.1 al).2 k e
theorem devices_RIGHTS_18 (I : a.Inner) : RIGHTS_18 named (Mine.Shows named secret) (devices named secret a) :=
  ⟨fun m no => ((devices_owned I.lawful I.free).2.1 m).resolve_left no, (devices_inner named secret I).2.2.1.held⟩
end
/-- Whoever decides counts people, and each of them said it in person. -/
theorem owned_CLAIM_8 {named : Who → Device → Prop} {code : List Fact → Who → Key → Prop} {a : Deciding} (O : a.Owned named code) : CLAIM_8 named code a := fun ⟨ds, need, left, sh, T, pos, l, nd, le, all⟩ =>
  ⟨ds, need, left, sh, l, T, pos, nd, le, fun d m => have ⟨i, _, s, c, e, b⟩ := all d m; ⟨i, s, c.1, e, b, e ▸ O.2.2.1 c.1⟩⟩
theorem aside_may {a : Deciding} (L : a.Lawful) {h k : List Fact} {r : Record} (x : Aside a h r k) (y : Right) : a.may k r y ↔ a.may h r y := by
  induction x with
  | here => exact .rfl
  | act k s _ is no ih => exact (((L.still is no).2.1 r).1 y).1.trans ih
  | word k s _ is _ no ih => exact (L.quiet is (no y)).1.trans ih
theorem aside_counts {a : Deciding} (L : a.Lawful) {h k : List Fact} {r : Record} (x : Aside a h r k) : a.counts k r ↔ a.counts h r := by
  induction x with
  | here => exact .rfl
  | act k s _ is no ih => exact ((L.still is no).1 r).trans ih
  | word k s _ is ne no ih => exact (L.steady is (fun e => ne e.symm) no).trans ih
/-- It follows from the laws, for whoever keeps them. -/
theorem lawful_CHEAT_8 {a : Deciding} (L : a.Lawful) (W : a.Writes) : CHEAT_8 a :=
  ⟨fun ti n no pr bare x => (aside_may L x _).mpr (W.cited ti n no pr bare), fun ti b t nx pl n no pr => have ⟨q, c⟩ := W.said ti b t nx pl n no pr; ⟨q, fun x => (aside_counts L x).mpr c⟩⟩
/-- And this from the lines about what is shown, for any library that keeps them. `same`: what is known of somebody's secrets follows from what is here, and not from its order. -/
theorem owned_APP_7 {K : Nat → Kind} {named : Who → Device → Prop} {code : List Fact → Who → Key → Prop} {a : Deciding} {L : Library} (O : a.Owned named code) (same : ∀ {h r w z}, Here h r → code (.record r :: h) w z → code h w z)
    (e10 : EDIT_10 K a L) (m14 : MERGE_14 a L) : APP_7 named code a L := by
  intro me l w p i v h s cl on rd pr cr
  have ⟨m, r, n, e, mk, mi, ma, atr, ge, z⟩ := e10 me l w p i cl on rd pr
  rcases z with ⟨k, sp, ls, de, c⟩ | ⟨b, sp, _, c⟩
  case inr => have c := cr.symm.trans c; injection c with c; injection c with _ c; injection c with _ c; cases c
  have c := cr.symm.trans c
  have rw_ : r.who = v := (by injection c with c; injection c with c _; exact c.symm)
  have ru : r.run = none := (by injection c with c; injection c with _ c; injection c with c _; exact c.symm)
  have came : a.once h r → Came named code h v r.device := fun o => rw_ ▸ O.2.2.2.1 atr.1 ru o
  have ok : Acc L s r → Came named code h v r.device ∨ Listed (stage a h p) r ∨ ∃ g u y t l, a.counts h g ∧ g.body = .says (.give u y t l) ∧ r.name ∈ t := fun ac => by
    have act : ¬ r.isWord := fun ⟨x, b⟩ => by simp [Record.effects, b] at ge
    have pe := atr.2
    have g := (m14 me l r cl atr.1 act).1 ac
    rw [pe] at g
    cases g with
    | settled _ _ l => exact .inr (.inl l)
    | fit _ _ clear _ _ _ _ _ _ =>
      rcases O.2.1 (clear.1 .add trivial).2 with c | ⟨⟨no, _⟩, _⟩ | t
      · exact .inl (rw_ ▸ came_up (fun f m => (List.mem_cons.mp m).elim (fun e => e ▸ atr.1.1) id) (fun _ _ => same atr.1) c)
      · exact absurd ru no
      · exact .inr (.inr t)
  obtain ⟨r', n', e', ma', _, _, _, z⟩ := mk.1
  have eq := ma.symm.trans ma'
  injection eq with en em
  have made : ∀ {q : Record}, At h p q → q.name = r.name → q = r := fun q e => on _ _ q.1 atr.1 e
  rcases z with ⟨k', l', de', it, y⟩ | ⟨b, de', _, _, did⟩
  · have ir : i.act = r.name := by rw [← mi, it, en]
    refine ⟨r, atr, ir.symm, rw_, ru, ?_⟩
    rcases y with did | ⟨th, _, on_, _⟩
    · have q := made did.1 en.symm; subst q
      exact ok did.2.1.2
    · have q := made th en.symm; subst q
      exact .inl (came on_.2)
  · have q := made did.1 en.symm; subst q
    have : some e = some e' := ge.symm.trans (em ▸ did.2.2.1)
    injection this with this; subst this
    exact absurd (de.symm.trans de') fun e => by cases e
theorem devices_APP_7 {K : Nat → Kind} (named : Who → Device → Prop) (secret : Who → Key) {a : Deciding} (I : a.Inner) {L : Library} (e10 : EDIT_10 K (devices named secret a) L) (m14 : MERGE_14 (devices named secret a) L) :
    APP_7 named (Mine.Shows named secret) (devices named secret a) L :=
  owned_APP_7 (devices_owned I.lawful I.free) (fun hr => Mine.known_up fun _ m => (List.mem_cons.mp m).elim (fun e => e ▸ hr.1) id) e10 m14
/-- **Whoever keeps the laws, and lets a step in front see to whose device something is, keeps all lines about devices and agents** with this step in front. -/
theorem devices_lines (named : Who → Device → Prop) (secret : Who → Key) {a : Deciding} (I : a.Inner) : ForDevices named (Mine.Shows named secret) (devices named secret a) :=
  have ⟨L, _, W, O⟩ := devices_inner named secret I
  { rights_18 := devices_RIGHTS_18 named secret I
    rights_20 := devices_RIGHTS_20 named secret I
    rights_30 := devices_RIGHTS_30 named secret I
    rights_30_after := devices_RIGHTS_30_after named secret a
    rights_31 := devices_RIGHTS_31_leaves named secret I
    rights_31_gone := devices_RIGHTS_31 named secret a
    join_14 := devices_JOIN_14 named secret I
    join_14_keeps := devices_JOIN_14_keeps named secret I
    rights_34 := devices_RIGHTS_34 named secret a
    claim_8 := owned_CLAIM_8 O
    cheat_8 := lawful_CHEAT_8 L W }
/-- For managers in ranks, and for managers who are all equal, whatever an application chooses. -/
theorem both_lines (named : Who → Device → Prop) (secret : Who → Key) : (∀ g, ForDevices named (Mine.Shows named secret) (devices named secret (ranks g))) ∧ ∀ c, ForDevices named (Mine.Shows named secret) (devices named secret (Equals.equal c)) :=
  ⟨fun g => devices_lines named secret (ranks_inner g), fun c => devices_lines named secret (equal_inner c)⟩
end Ecrdt.One
