import Behind
/-! **Managers who are all equal, behind the same interface.** This is the smallest version that has no ranks, lets edits decide a quarrel, and never leaves nobody. It is made only
    to see that the interface takes neither ranks nor silence for granted. It is no proposal. How equal managers are to be decided is being worked out elsewhere, and whatever comes of
    it has the same laws to keep.

    Here whoever began the document names managers, and all of them may do the same. One puts another out by an ending. If two put each other out apart, the ending falls of which others
    had heard second: somebody else signed something that names the other one and not this. If nobody would be left, all stay. -/
namespace Ecrdt.One.Equal

section
/- All of this goes by the records of one part. -/
variable (T : Record → Prop)
def named (w : Who) : Prop := w = 0 ∨ ∃ s t q, T s ∧ s.who = 0 ∧ s.body = .says (.give w .manage t q)
/-- `d` by a manager puts `w` out. -/
def puts (d : Record) (w : Who) : Prop := T d ∧ named T d.who ∧ d.who ≠ w ∧ ∃ l, d.body = .says (.stop w .manage l)
/-- Some other manager had heard of `e` when they signed something, and not of `d`. -/
def testified (e d : Record) : Prop := ∃ x, T x ∧ named T x.who ∧ x.who ≠ e.who ∧ x.who ≠ d.who ∧ e.name ∈ x.heard ∧ d.name ∉ x.heard
def beaten (d : Record) (w : Who) : Prop := ∃ e, puts T e d.who ∧ e.who = w ∧ e.name ∉ d.heard ∧ d.name ∉ e.heard ∧ testified T e d ∧ ¬ testified T d e
/-- Put out, and not let in again by a manager who had heard of that. -/
def isOut (w : Who) : Prop := ∃ d, puts T d w ∧ ¬ beaten T d w ∧ ∀ s t q, T s → named T s.who → s.body = .says (.give w .manage t q) → d.name ∉ s.heard
def manages (w : Who) : Prop := named T w ∧ (¬ isOut T w ∨ ∀ v, named T v → isOut T v)
/-- Whoever manages may do anything but settle. Anybody else has what a manager gave them, and nobody took back who had heard of that. Only whoever began the document settles, because
    nobody can put them out for good. -/
def has (w : Who) (x : Right) : Prop := if x = .settle then w = 0 else manages T w ∨ x ≠ .manage ∧ ∃ s t q, T s ∧ named T s.who ∧ s.body = .says (.give w x t q) ∧
  ∀ d l, T d → named T d.who → d.body = .says (.stop w x l) → d.name ∈ s.heard
/-- There is no quarrel here that this record could decide by what its maker had heard. -/
def Dumb (x : Record) : Prop := ∀ e d, puts T e d.who → puts T d e.who → e.name ∉ d.heard → d.name ∉ e.heard → named T x.who → e.name ∈ x.heard → d.name ∈ x.heard
/-- It names a manager, or puts one out. -/
def Word.rules : Word → Bool | .give _ x _ _ | .stop _ x _ => x == .manage | _ => false
end
/-- **An act is testimony only while two managers have put each other out apart**, and only if it names one of the two endings and not the other. So in quiet times nobody's work is said to
    hang on somebody else's. And a word about a right concerns whoever it is about, unless it is about managing. That concerns everybody. -/
def equal : Deciding where
  counts h s := Here h s ∧ s.isWord ∧ named (At h s.part) s.who ∧ ∀ w x, s.body = .says w → w.takes = some x → has (At h s.part) s.who x
  may h r x := has (At h r.part) r.who x
  out h r x := ¬ has (At h r.part) r.who x
  now h w p x := has (At h p) w x
  acts _ _ _ := True
  once h r := has (At h r.part) r.who .add ∨ named (At h r.part) r.who
  most _ _ _ := 100000
  say h s r x := s.part = r.part ∧ (¬ Dumb (At h s.part) s ∨ ∃ w, s.body = .says w ∧ (Word.rules w = true ∨ (∃ t q, w = .give r.who x t q) ∨ ∃ l, w = .stop r.who x l))
  tells h x := x.isWord ∧ named (At h x.part) x.who ∨ ¬ Dumb (At h x.part) x
  ends _ _ _ _ _ := False
  cites _ _ _ _ := []
  due _ _ _ _ _ := False

theorem at_eq {p : Part} {h k : List Fact} (g : Agree p h k) : At h p = At k p := funext fun r => propext
  ⟨fun ⟨x, e⟩ => ⟨⟨(g (.record r) ⟨x.2, .inl e⟩).mp x.1, x.2⟩, e⟩, fun ⟨x, e⟩ => ⟨⟨(g (.record r) ⟨x.2, .inl e⟩).mpr x.1, x.2⟩, e⟩⟩
theorem up_ {p q : Part} {h k : List Fact} (n : Near p q) (g : Agree p h k) : Agree q h k := fun f i => g f (by
  rcases n with e | e <;> rw [e] at i
  · exact i
  · cases f <;> simp_all [InPart, Near])
theorem named_up {T T' : Record → Prop} (up : ∀ r, T r → T' r) {w : Who} : named T w → named T' w := Or.imp id fun ⟨s, t, q, a, b⟩ => ⟨s, t, q, up s a, b⟩
section
/- One more record that decides no quarrel, and is no word by a manager about who manages, leaves everybody as they were. -/
variable {T : Record → Prop} {x : Record} (mute : Dumb T x) (no : ∀ w, x.body = .says w → named T x.who → Word.rules w = false)
include no
theorem named_same (w : Who) : named (fun r => r = x ∨ T r) w ↔ named T w := by
  refine ⟨Or.imp id fun ⟨s, t, q, a, b, c⟩ => ⟨s, t, q, a.resolve_left fun e => ?_, b, c⟩, named_up fun _ => .inr⟩
  subst e; exact absurd (no _ c (.inl b)) (by simp [Word.rules])
theorem not_new {s : Record} {w : Word} (a : s = x ∨ T s) (b : named (fun r => r = x ∨ T r) s.who) (c : s.body = .says w) (r : Word.rules w = true) : T s :=
  a.resolve_left fun e => by subst e; rw [no w c ((named_same no _).mp b)] at r; cases r
theorem puts_same (d : Record) (w : Who) : puts (fun r => r = x ∨ T r) d w ↔ puts T d w := by
  constructor
  · rintro ⟨a, b, c, l, e⟩; exact ⟨not_new no a b e (by simp [Word.rules]), (named_same no _).mp b, c, l, e⟩
  · rintro ⟨a, b, c, l, e⟩; exact ⟨.inr a, (named_same no _).mpr b, c, l, e⟩
include mute
theorem testified_same {e d : Record} (pe : puts T e d.who) (pd : puts T d e.who) (n1 : e.name ∉ d.heard) (n2 : d.name ∉ e.heard) :
    testified (fun r => r = x ∨ T r) e d ↔ testified T e d := by
  refine exists_congr fun y => ?_
  rw [named_same no]
  exact ⟨fun ⟨a, b, c, f, g, i⟩ => ⟨a.resolve_left fun q => i (by subst q; exact mute e d pe pd n1 n2 b g), b, c, f, g, i⟩, fun ⟨a, b⟩ => ⟨.inr a, b⟩⟩
theorem out_same (w : Who) : isOut (fun r => r = x ∨ T r) w ↔ isOut T w := by
  refine exists_congr fun d => ?_
  rw [puts_same no]
  refine and_congr_right fun pd => and_congr (not_congr (exists_congr fun e => ?_)) (forall_congr' fun s => forall_congr' fun t => forall_congr' fun q => ?_)
  · rw [puts_same no]
    refine and_congr_right fun pe => and_congr_right fun ew => and_congr_right fun n1 => and_congr_right fun n2 => ?_
    subst ew
    rw [testified_same mute no pe pd n1 n2, testified_same mute no pd pe n2 n1]
  · rw [named_same no]
    exact ⟨fun f a b c => f (.inr a) b c, fun f a b c => f (not_new no a ((named_same no _).mpr b) c (by simp [Word.rules])) b c⟩
theorem manages_same (w : Who) : manages (fun r => r = x ∨ T r) w ↔ manages T w := by unfold manages; simp only [named_same no, out_same mute no]
theorem has_same (w : Who) (c : Right) (far : ∀ v, x.body = .says v → named T x.who → (∀ t q, v ≠ .give w c t q) ∧ ∀ l, v ≠ .stop w c l) : has (fun r => r = x ∨ T r) w c ↔ has T w c := by
  unfold has; split
  · exact .rfl
  · simp only [manages_same mute no, named_same no]
    refine or_congr .rfl (and_congr .rfl (exists_congr fun s => exists_congr fun t => exists_congr fun q => ?_))
    constructor
    · rintro ⟨a, b, e, f⟩
      exact ⟨a.resolve_left fun h => by subst h; exact (far _ e b).1 t q rfl, b, e, fun d l td nd bd => f d l (.inr td) nd bd⟩
    · rintro ⟨a, b, e, f⟩
      exact ⟨.inr a, b, e, fun d l td nd bd => f d l (td.resolve_left fun h => by subst h; exact (far _ bd nd).2 l rfl) nd bd⟩
end
theorem at_more {h : List Fact} {x : Record} (d : x.doc = home) (p : Part) (e : x.part = p) : At (.record x :: h) p = fun r => r = x ∨ At h p r := funext fun r => propext (by
  constructor
  · rintro ⟨⟨m, a⟩, b⟩; exact (List.mem_cons.mp m).imp (fun q => by cases q; rfl) fun m => ⟨⟨m, a⟩, b⟩
  · rintro (rfl | ⟨⟨m, a⟩, b⟩)
    · exact ⟨⟨.head _, d⟩, e⟩
    · exact ⟨⟨.tail _ m, a⟩, b⟩)
theorem at_else {h : List Fact} {x : Record} (p : Part) (no : ¬ (x.doc = home ∧ x.part = p)) : At (.record x :: h) p = At h p := funext fun r => propext
  ⟨fun ⟨⟨m, a⟩, b⟩ => ⟨⟨(List.mem_cons.mp m).resolve_left fun q => no (by cases q; exact ⟨a, b⟩), a⟩, b⟩, fun ⟨⟨m, a⟩, b⟩ => ⟨⟨.tail _ m, a⟩, b⟩⟩
theorem same_after {h : List Fact} {x : Record} (mute : Dumb (At h x.part) x) (no : ∀ w, x.body = .says w → named (At h x.part) x.who → Word.rules w = false) (p : Part) :
    (∀ w c, (x.part = p → ∀ v, x.body = .says v → named (At h x.part) x.who → (∀ t q, v ≠ .give w c t q) ∧ ∀ l, v ≠ .stop w c l) → (has (At (.record x :: h) p) w c ↔ has (At h p) w c)) ∧
    ∀ w, named (At (.record x :: h) p) w ↔ named (At h p) w := by
  by_cases c : x.doc = home ∧ x.part = p
  · obtain ⟨d, rfl⟩ := c
    rw [at_more d _ rfl]
    exact ⟨fun w c far => has_same mute no w c (far rfl), named_same no⟩
  · rw [at_else p c]; exact ⟨fun _ _ _ => .rfl, fun _ => .rfl⟩
/-- Naming somebody is what whoever began the document does, and nobody names themselves into it. -/
theorem named_before {h : List Fact} {x : Record} (n : named (At (.record x :: h) x.part) x.who) : named (At h x.part) x.who := by
  rcases n with n | ⟨s, t, q, a, b, c⟩
  · exact .inl n
  · rcases List.mem_cons.mp a.1.1 with e | m
    · cases e; exact .inl b
    · exact .inr ⟨s, t, q, ⟨⟨m, a.1.2⟩, a.2⟩, b, c⟩
/-- As long as no two managers put each other out, no act is testimony, whatever it says that its author had heard. So `GO_1` and all that rests on it hold in full here too. -/
theorem no_quarrel {h : List Fact} {x : Record} (act : ¬ x.isWord) (calm : ∀ e d, puts (At h x.part) e d.who → ¬ puts (At h x.part) d e.who) : ¬ equal.tells h x :=
  fun t => t.elim (fun t => act t.1) fun t => t fun e d pe pd => absurd pd (calm e d pe)
/-- **Managers without ranks keep the same laws**, though an edit can decide between them. -/
theorem equal_lawful : equal.Lawful where
  entitled c b t := c.2.2.2 _ _ b t
  here x := ⟨x.1, x.2.1⟩
  near {p h k} g := by
    refine ⟨fun s n => ?_, fun r e => ?_, fun w => ⟨rfl, fun x => ?_⟩⟩
    · have e := at_eq (up_ n g)
      show _ ∧ _ ∧ _ ↔ _ ∧ _ ∧ _; rw [e]
      exact and_congr_left fun _ => ⟨fun x => ⟨(g (.record s) ⟨x.2, n⟩).mp x.1, x.2⟩, fun x => ⟨(g (.record s) ⟨x.2, n⟩).mpr x.1, x.2⟩⟩
    · subst e; simp only [equal, at_eq g, and_self, implies_true]
    · simp only [equal, at_eq g]
  device _ _ _ := .rfl
  one m o := o m
  idle {h s} w tell _ := by
    have ⟨t1, t2⟩ := not_or.mp tell
    have := same_after (h := h) (x := s) (Classical.not_not.mp t2) fun _ _ n => absurd ⟨w, n⟩ t1
    exact ⟨fun r x => (this r.part).1 _ x fun _ _ _ n => absurd ⟨w, n⟩ t1, fun w' p x => (this p).1 w' x fun _ _ _ n => absurd ⟨w, n⟩ t1⟩
  quiet {h s r x} _ no := by
    by_cases e : s.part = r.part
    · have ⟨d, q⟩ := not_or.mp fun h => no ⟨e, h⟩
      have := same_after (h := h) (x := s) (Classical.not_not.mp d) fun w b _ => Bool.eq_false_iff.mpr fun z => q ⟨w, b, .inl z⟩
      have hs := (this r.part).1 r.who x fun _ v b _ => ⟨fun t p e => q ⟨v, b, .inr (.inl ⟨t, p, e⟩)⟩, fun l e => q ⟨v, b, .inr (.inr ⟨l, e⟩)⟩⟩
      exact ⟨hs, not_congr hs, fun z => by subst z; exact or_congr hs ((this r.part).2 _)⟩
    · have e : At (.record s :: h) r.part = At h r.part := at_else _ fun ⟨_, z⟩ => e z
      simp only [equal, e, and_self, implies_true]
  still {h x} act tell := by
    have dumb := Classical.not_not.mp (not_or.mp tell).2
    have nw : ∀ {w}, x.body ≠ .says w := fun b => act ⟨_, b⟩
    have := same_after (h := h) (x := x) dumb fun _ b => absurd b nw
    have hs : ∀ p w c, has (At (.record x :: h) p) w c ↔ has (At h p) w c := fun p w c => (this p).1 w c fun _ _ b => absurd b nw
    refine ⟨fun s => ?_, fun r => ⟨fun y => ⟨hs _ _ y, not_congr (hs _ _ y)⟩, or_congr (hs _ _ _) ((this r.part).2 _)⟩, fun w p => ⟨rfl, fun y => hs p w y⟩⟩
    show _ ∧ _ ∧ _ ∧ _ ↔ _ ∧ _ ∧ _ ∧ _
    simp only [(this s.part).2, hs]
    exact ⟨fun ⟨⟨i, d⟩, w, z⟩ => ⟨⟨(List.mem_cons.mp i).resolve_left fun q => act (by cases q; exact w), d⟩, w, z⟩, fun ⟨⟨i, d⟩, w, z⟩ => ⟨⟨.tail _ i, d⟩, w, z⟩⟩
  somebody h := by
    have man : ∀ w, manages (At h everywhere) w → has (At h everywhere) w .manage := fun w m => by unfold has; rw [ite_eq_right (by simp)]; exact .inl m
    by_cases c : ∃ w, named (At h everywhere) w ∧ ¬ isOut (At h everywhere) w
    · obtain ⟨w, a, b⟩ := c; exact ⟨w, man w ⟨a, .inl b⟩⟩
    · exact ⟨0, man 0 ⟨.inl rfl, .inr fun v n => Classical.byContradiction fun o => c ⟨v, n, o⟩⟩⟩
  settled {h s q l} b c later := by
    have z : s.who = 0 := by have := c.2.2.2 _ .settle b rfl; unfold has at this; rwa [ite_eq_left rfl] at this
    refine ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, c.2.1, .inl z, fun w x e t => ?_⟩
    rw [b] at e; cases e; cases t; unfold has; rw [ite_eq_left rfl]; exact z
  dropped {h s n} b c later := by
    have z : s.who = 0 := by have := c.2.2.2 _ .settle b rfl; unfold has at this; rwa [ite_eq_left rfl] at this
    refine ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, c.2.1, .inl z, fun w x e t => ?_⟩
    rw [b] at e; cases e; cases t; unfold has; rw [ite_eq_left rfl]; exact z
end Ecrdt.One.Equal
