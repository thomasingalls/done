import Core
/-! **A step in front of any way of deciding that puts some of the evidence aside.** What is put aside is no evidence of anything, neither in what it does nor in what it says: the way of deciding behind it never hears of it. Which records are kept can go by everything that is here. So one more word can bring evidence, or take it away.

    `sieve_inner` is one proof for all of them: whatever stands behind it keeps all the laws, and so does the step with whatever stands behind it. What a step has to show for that is `Sieve.Good`, which speaks of the step alone. So such steps stand in a row, in any number (`sieve_inner` gives back what it asks for), but for one thing: the step that asks for devices
    stands in front of all others (`Deciding.Inner.acts`). -/
namespace Ecrdt.One

structure Sieve where
  /-- This record is evidence. -/
  keeps : List Fact → Record → Prop
  /-- What this device signs from now on is evidence of what this person does and says. -/
  acts : List Fact → Who → Device → Prop := fun _ _ _ => True
  /-- It was put aside because of something that is here, and not because something is missing. So nobody has to wait. -/
  gone : List Fact → Record → Prop := fun _ _ => False
  /-- As far as this step goes, this may be done by this right. An agent may do only what it was let in for. -/
  allows : List Fact → Record → Right → Prop := fun _ _ _ => True
namespace Sieve
variable (S : Sieve)
open Classical in
/-- What is left. -/
noncomputable def sift (h : List Fact) : List Fact := h.filter fun | .record r => decide (S.keeps h r) | .newer r _ _ => decide (S.keeps h r) | _ => true
/-- It is a word by which evidence comes or goes, for this document. -/
def Sways (s : Record) : Prop := s.doc = home ∧ ∃ v, s.body = .says v ∧ v.sways = true
/-- This record becomes evidence by one more word like this, or ceases to be. -/
def Turns (h : List Fact) (s t : Record) : Prop := ¬ ((S.keeps (.record s :: h) t ↔ S.keeps h t) ∧ (S.gone (.record s :: h) t ↔ S.gone h t) ∧ ∀ x, S.allows (.record s :: h) t x ↔ S.allows h t x)
/-- **What a word about somebody's devices can matter to**: that very record becomes evidence, or is none any more. Or it happens to another that could have a say about this one. -/
def Matters (a : Deciding) (h : List Fact) (s r : Record) : Prop := S.Turns h s r ∨ ∃ t, Head (.record s :: h) t ∧ (t = s ∨ S.Turns h s t) ∧
  ((∃ x l, .newer t x l ∈ .record s :: h) ∨ ∃ k : List Fact, (∀ f ∈ k, f ∈ .record s :: h) ∧ ((∃ x, t.isWord ∧ a.say k t r x) ∨ ¬ t.isWord ∧ a.tells k t))
/-- That way of deciding, once it has put aside what is no evidence. -/
noncomputable def front (a : Deciding) : Deciding where
  counts h s := S.keeps h s ∧ a.counts (S.sift h) s
  may h r x := (S.keeps h r ∧ S.allows h r x) ∧ a.may (S.sift h) r x
  out h r x := a.out (S.sift h) r x ∨ (S.gone h r ∨ S.keeps h r ∧ ¬ S.allows h r x) ∧ Rooted (Here h) r
  now h w p x := a.now (S.sift h) w p x
  acts := S.acts
  once h r := S.keeps h r ∧ a.once (S.sift h) r
  most h w p := a.most (S.sift h) w p
  say h s r x := a.say (S.sift h) s r x ∨ ((∃ v, s.body = .says v ∧ v.sways = true) ∧ S.Matters a h s r) ∨ Leans (.record s :: h) r s.name
  tells h x := a.tells (S.sift h) x
  ends h d w p x := a.ends (S.sift h) d w p x
  cites h w p x := a.cites (S.sift h) w p x
  due h w p x n := a.due (S.sift h) w p x n
  joint := a.joint
  first := a.first
  open_ h w p x := a.open_ (S.sift h) w p x
  sealsTo h me w p := a.sealsTo (S.sift h) me w p
  anyone := a.anyone
  saidIn := a.saidIn
  takes := a.takes
  owner h p o := a.owner (S.sift h) p o

/-- **What a step has to show, and nothing about the way of deciding behind it.** -/
structure Good : Prop where
  /-- It goes by what is said about that part and about every part. -/
  near : ∀ {p h k}, Agree p h k → ∀ r : Record, Near p r.part → (S.keeps h r ↔ S.keeps k r) ∧ (S.gone h r ↔ S.gone k r) ∧ ∀ x, S.allows h r x ↔ S.allows k r x
  device : ∀ {h k}, Agree everywhere h k → ∀ w d, S.acts h w d ↔ S.acts k w d
  /-- Only words about somebody's devices change anything, and only if they are evidence themselves. -/
  rest : ∀ {h s}, ¬ (Sways s ∧ S.keeps (.record s :: h) s) → (∀ r, ¬ S.Turns h s r) ∧ ∀ w d, S.acts (.record s :: h) w d ↔ S.acts h w d
  /-- And only for the person whose word it is. -/
  own : ∀ {h s t}, t.who ≠ s.who → ¬ S.Turns h s t
  /-- What is gone is put aside. -/
  gone : ∀ {h r}, S.gone h r → ¬ S.keeps h r
  /-- If it was signed on a device that is still theirs, and is put aside, something here is the reason. -/
  why : ∀ {h r}, S.acts h r.who r.device → ¬ S.keeps h r → S.gone h r
  /-- **A word that is for good stays evidence**, whatever comes later. -/
  lasts : ∀ {h k s v}, s.body = .says v → v.lasts = true → (∀ f ∈ h, f ∈ k) → S.keeps h s → S.keeps k s
  /-- What somebody signs on a device of theirs is evidence, if they had heard all that was said there about devices. But for what has to show a secret: that is evidence only if it is one of theirs. -/
  new : ∀ {h r}, S.acts h r.who r.device → (∀ t, Here h t → Sways t → Near r.part t.part → t.name ∈ r.heard) → r.shown = none → S.keeps h r ∧ ∀ x, S.allows h r x
  /-- It limits only what an agent does for somebody. -/
  alone : ∀ {h r}, r.run = none → S.keeps h r → ∀ x, S.allows h r x
  /-- It limits only what somebody does. -/
  does : ∀ {h r x}, x.ofActs = false → S.allows h r x
  /-- A word that is evidence was said by somebody themselves. -/
  word : ∀ {h s}, s.isWord → S.keeps h s → ∀ x, S.allows h s x
  /-- What a word says makes no difference to that, unless it is about devices or for good. -/
  mum : ∀ {h s v}, s.body = .says v → v.sways = false → v.lasts = false → (S.keeps h s ↔ S.keeps h s.mum)
  /-- And nobody but they can change whose device something is. -/
  other : ∀ {h s w d}, s.who ≠ w → (S.acts (.record s :: h) w d ↔ S.acts h w d)
  /-- Whoever has no device left can begin again. -/
  again : ∀ {h w}, Timely h → (∀ d, ¬ S.acts h w d) → ∃ b z l, b.who = w ∧ b.doc = home ∧ b.body = .says (.begin_ z l) ∧ S.acts (.record b :: h) w b.device ∧ Timely (.record b :: h)

variable {S} {a : Deciding} {h k : List Fact}
theorem mem_sift {f : Fact} : f ∈ S.sift h ↔ f ∈ h ∧ ∀ r, (f = .record r ∨ ∃ x l, f = .newer r x l) → S.keeps h r := by
  classical
  unfold sift; rw [List.mem_filter]
  refine and_congr_right fun _ => ?_
  cases f with
  | record r => rw [decide_eq_true_eq]; exact ⟨fun o r' e => by rcases e with e | ⟨_, _, e⟩ <;> cases e; exact o, fun o => o r (.inl rfl)⟩
  | newer r x l => rw [decide_eq_true_eq]; exact ⟨fun o r' e => by rcases e with e | ⟨_, _, e⟩ <;> cases e; exact o, fun o => o r (.inr ⟨x, l, rfl⟩)⟩
  | _ => exact ⟨fun _ r e => (by rcases e with e | ⟨_, _, e⟩ <;> cases e), fun _ => rfl⟩
theorem sift_sub : ∀ f ∈ S.sift h, f ∈ h := fun _ i => (mem_sift.mp i).1
theorem kept {r : Record} : .record r ∈ S.sift h ↔ .record r ∈ h ∧ S.keeps h r := by
  rw [mem_sift]; exact and_congr_right fun _ => ⟨fun o => o r (.inl rfl), fun o r' e => by rcases e with e | ⟨_, _, e⟩ <;> cases e; exact o⟩
theorem kept_newer {r : Record} {x l} : .newer r x l ∈ S.sift h ↔ .newer r x l ∈ h ∧ S.keeps h r := by
  rw [mem_sift]; exact and_congr_right fun _ => ⟨fun o => o r (.inr ⟨x, l, rfl⟩), fun o r' e => by rcases e with e | ⟨_, _, e⟩ <;> cases e; exact o⟩
theorem sift_here {r : Record} : Here (S.sift h) r ↔ Here h r ∧ S.keeps h r := by unfold Here; rw [kept]; exact ⟨fun ⟨⟨a, b⟩, c⟩ => ⟨⟨a, c⟩, b⟩, fun ⟨⟨a, c⟩, b⟩ => ⟨⟨a, b⟩, c⟩⟩
theorem here_of {r : Record} (x : Here (S.sift h) r) : Here h r := (sift_here.mp x).1
theorem head_of {r : Record} (x : Head (S.sift h) r) : Head h r := ⟨x.1.imp (sift_sub _) fun ⟨x, l, m⟩ => ⟨x, l, sift_sub _ m⟩, x.2⟩
theorem head_kept {r : Record} (x : Head (S.sift h) r) : S.keeps h r := x.1.elim (fun m => (kept.mp m).2) fun ⟨_, _, m⟩ => (kept_newer.mp m).2
theorem sift_timely (t : Timely h) : Timely (S.sift h) := t.imp fun _ i r a => i r (here_of a)
theorem honoured_of {s : Record} {n : Name} (x : Honoured (S.sift h) s n) : Honoured h s n := x.imp id fun ⟨d, w, x, l, m, hd, z⟩ => ⟨d, w, x, l, m, here_of hd, z⟩
section
variable (G : S.Good)
include G
theorem sift_near {p : Part} (g : Agree p h k) : Agree p (S.sift h) (S.sift k) := fun f i => by
  rw [mem_sift, mem_sift, g f i]
  refine and_congr_right fun _ => forall_congr' fun r => forall_congr' fun e => (G.near g r ?_).1
  rcases e with e | ⟨_, _, e⟩ <;> subst e <;> exact i.2
omit G in
theorem still_same {s r : Record} (no : ¬ S.Turns h s r) : (S.keeps (.record s :: h) r ↔ S.keeps h r) ∧ (S.gone (.record s :: h) r ↔ S.gone h r) ∧ ∀ x, S.allows (.record s :: h) r x ↔ S.allows h r x := Classical.not_not.mp no
theorem same_all {s : Record} (no : ¬ Sways s) (r : Record) : (S.keeps (.record s :: h) r ↔ S.keeps h r) ∧ (S.gone (.record s :: h) r ↔ S.gone h r) ∧ ∀ x, S.allows (.record s :: h) r x ↔ S.allows h r x := still_same ((G.rest fun x => no x.1).1 r)
theorem same_keeps {s : Record} (no : ¬ Sways s) (r : Record) : S.keeps (.record s :: h) r ↔ S.keeps h r := (same_all G no r).1
theorem same_gone {s : Record} (no : ¬ Sways s) (r : Record) : S.gone (.record s :: h) r ↔ S.gone h r := (same_all G no r).2.1
theorem same_may {s : Record} (no : ¬ Sways s) (r : Record) (x : Right) : S.keeps (.record s :: h) r ∧ S.allows (.record s :: h) r x ↔ S.keeps h r ∧ S.allows h r x := and_congr (same_all G no r).1 ((same_all G no r).2.2 x)
theorem same_acts {s : Record} (no : ¬ Sways s) (w d) : S.acts (.record s :: h) w d ↔ S.acts h w d := (G.rest fun x => no x.1).2 w d
omit G in
open Classical in
theorem sift_as {s : Record} (same : ∀ r, S.keeps (.record s :: h) r ↔ S.keeps h r) : S.sift (.record s :: h) = if S.keeps h s then .record s :: S.sift h else S.sift h := by
  have rest : h.filter (fun | .record r => decide (S.keeps (.record s :: h) r) | .newer r _ _ => decide (S.keeps (.record s :: h) r) | _ => true) = S.sift h := by
    unfold sift; refine List.filter_congr fun f _ => ?_
    cases f <;> first | rfl | (simp only [same])
  unfold sift at rest ⊢; rw [List.filter_cons, rest]; simp only [same, decide_eq_true_eq]
/-- One more record that is no word about devices. Behind, it is one more, or nothing. -/
theorem sift_one {s : Record} (no : ¬ Sways s) (o : S.keeps h s) : S.sift (.record s :: h) = .record s :: S.sift h := by classical rw [sift_as (same_keeps G no), ite_eq_left o]
theorem sift_none {s : Record} (no : ¬ Sways s) (o : ¬ S.keeps h s) : S.sift (.record s :: h) = S.sift h := by classical rw [sift_as (same_keeps G no), ite_eq_right o]
theorem split {s : Record} (no : ¬ Sways s) {P : List Fact → Prop} (more : S.keeps h s → P (.record s :: S.sift h)) (none_ : ¬ S.keeps h s → P (S.sift h)) : P (S.sift (.record s :: h)) := by
  classical
  rw [sift_as (same_keeps G no)]; split
  · exact more ‹_›
  · exact none_ ‹_›
theorem sift_all : ∀ {l : List Fact}, (∀ f ∈ l, ∃ t, f = .record t ∧ S.keeps h t ∧ ¬ Sways t) → S.sift (l ++ h) = l ++ S.sift h ∧ ∀ r, S.keeps (l ++ h) r ↔ S.keeps h r
  | [], _ => ⟨rfl, fun _ => .rfl⟩
  | f :: l, all => by
    obtain ⟨t, rfl, o, no⟩ := all f (.head _)
    have ⟨i1, i2⟩ := sift_all fun f m => all f (.tail _ m)
    exact ⟨by rw [List.cons_append, sift_one G no ((i2 t).mpr o), i1]; rfl, fun r => (same_keeps G no r).trans (i2 r)⟩
end
theorem sways_word {s : Record} (y : Sways s) : s.isWord := have ⟨_, v, b, _⟩ := y; ⟨v, b⟩
theorem no_sways {s : Record} (no : ∀ v, s.body = .says v → v.sways = false) : ¬ Sways s := fun ⟨_, v, b, y⟩ => by rw [no v b] at y; cases y
theorem not_sways {s : Record} (no : ¬ ∃ v, s.body = .says v ∧ v.sways = true) : ¬ Sways s := fun x => no x.2

/-! ### What a word about devices can matter to

    It brings evidence, or takes some away, one record after another. As long as none of these has a say about something, that stays as it is. -/

theorem walk {R : List Fact → List Fact → Prop} {U : List Fact} {H : Fact → Prop} (refl : ∀ g, R g g) (symm : ∀ {g k}, R g k → R k g) (trans : ∀ {g k l}, R g k → R k l → R g l) (same : ∀ {g k}, Same g k → R g k)
    (step : ∀ {f g}, f ∈ U → (∀ e ∈ g, e ∈ U) → H f → R (f :: g) g) {A B : List Fact} (au : ∀ f ∈ A, f ∈ U) (bu : ∀ f ∈ B, f ∈ U) (diff : ∀ f, f ∈ A ∧ f ∉ B ∨ f ∈ B ∧ f ∉ A → H f) : R A B := by
  classical
  have adds : ∀ (l g : List Fact), (∀ f ∈ l, f ∈ U ∧ H f) → (∀ f ∈ g, f ∈ U) → R (l ++ g) g := by
    intro l g hl hg
    induction l with
    | nil => exact refl g
    | cons f l ih =>
      have more := ih fun e m => hl e (.tail _ m)
      exact trans (step (hl f (.head _)).1 (fun e m => (List.mem_append.mp m).elim (fun m => (hl e (.tail _ m)).1) (hg e)) (hl f (.head _)).2) more
  let c := A.filter fun f => decide (f ∈ B)
  have both : ∀ f, f ∈ c ↔ f ∈ A ∧ f ∈ B := fun f => by simp [c]
  have cu : ∀ f ∈ c, f ∈ U := fun f m => au f ((both f).mp m).1
  have left : R A c := by
    refine trans (same (k := (A.filter fun f => decide (f ∉ B)) ++ c) fun f => ?_) (adds _ c (fun f m => ?_) cu)
    · simp only [List.mem_append, both, List.mem_filter, decide_eq_true_eq]
      exact ⟨fun m => (Classical.em (f ∈ B)).elim (fun b => .inr ⟨m, b⟩) fun b => .inl ⟨m, b⟩, fun m => m.elim And.left And.left⟩
    · have ⟨m, b⟩ := List.mem_filter.mp m; exact ⟨au f m, diff f (.inl ⟨m, of_decide_eq_true b⟩)⟩
  have right : R B c := by
    refine trans (same (k := (B.filter fun f => decide (f ∉ A)) ++ c) fun f => ?_) (adds _ c (fun f m => ?_) cu)
    · simp only [List.mem_append, both, List.mem_filter, decide_eq_true_eq]
      exact ⟨fun m => (Classical.em (f ∈ A)).elim (fun b => .inr ⟨b, m⟩) fun b => .inl ⟨m, b⟩, fun m => m.elim And.left And.right⟩
    · have ⟨m, b⟩ := List.mem_filter.mp m; exact ⟨bu f m, diff f (.inr ⟨m, of_decide_eq_true b⟩)⟩
  exact trans left (symm right)
/-- It is a record for this document, and could have a say about `r`. -/
def Loud (a : Deciding) (U : List Fact) (r : Record) (f : Fact) : Prop := ∃ t, Head U t ∧ (f = .record t ∨ ∃ x l, f = .newer t x l) ∧
  ((∃ x l, .newer t x l ∈ U) ∨ ∃ k : List Fact, (∀ f ∈ k, f ∈ U) ∧ ((∃ x, t.isWord ∧ a.say k t r x) ∨ ¬ t.isWord ∧ a.tells k t))
theorem loud_step {U g : List Fact} {f : Fact} {r : Record} (gu : ∀ e ∈ g, e ∈ U) (fu : f ∈ U) (no : ¬ Loud a U r f) {R : List Fact → List Fact → Prop} (same : (∀ p, Agree p (f :: g) g) → R (f :: g) g)
    (word : ∀ t, f = .record t → t.isWord → (∀ x, ¬ a.say g t r x) → R (f :: g) g) (act : ∀ t, f = .record t → ¬ t.isWord → ¬ a.tells g t → R (f :: g) g) : R (f :: g) g := by
  by_cases e : ∃ t, t.doc = home ∧ (f = .record t ∨ ∃ x l, f = .newer t x l)
  · obtain ⟨t, d, rfl | ⟨x, l, rfl⟩⟩ := e
    · have no := fun z => no ⟨t, ⟨.inl fu, d⟩, .inl rfl, .inr ⟨g, gu, z⟩⟩
      by_cases w : t.isWord
      · exact word t rfl w fun x y => no (.inl ⟨x, w, y⟩)
      · exact act t rfl w fun y => no (.inr ⟨w, y⟩)
    · exact absurd ⟨t, ⟨.inr ⟨x, l, fu⟩, d⟩, .inr ⟨x, l, rfl⟩, .inl ⟨x, l, fu⟩⟩ no
  · refine same fun p f' i => ⟨fun m => (List.mem_cons.mp m).resolve_left fun q => e ?_, .tail _⟩
    subst q; cases f' with
    | record t => exact ⟨t, i.1, .inl rfl⟩
    | newer t x l => exact ⟨t, i.1, .inr ⟨x, l, rfl⟩⟩
    | _ => exact i.elim
/-- Nothing that comes or goes by this word has a say about `r`. -/
theorem quiet_turn {s r : Record} (no : ¬ S.Matters a h s r) : ∀ f, f ∈ S.sift (.record s :: h) ∧ f ∉ S.sift h ∨ f ∈ S.sift h ∧ f ∉ S.sift (.record s :: h) → ¬ Loud a (.record s :: h) r f := by
  intro f m ⟨t, ht, e, z⟩
  refine no (.inr ⟨t, ht, ?_, z⟩)
  refine Classical.byContradiction fun nt => ?_
  have ⟨ne, nt⟩ := not_or.mp nt
  have k := (still_same nt).1
  rcases e with rfl | ⟨x, l, rfl⟩
  · rcases m with ⟨m, n⟩ | ⟨m, n⟩
    · have ⟨m, o⟩ := kept.mp m; exact n (kept.mpr ⟨(List.mem_cons.mp m).resolve_left fun q => ne (by cases q; rfl), k.mp o⟩)
    · have ⟨m, o⟩ := kept.mp m; exact n (kept.mpr ⟨.tail _ m, k.mpr o⟩)
  · rcases m with ⟨m, n⟩ | ⟨m, n⟩
    · have ⟨m, o⟩ := kept_newer.mp m; exact n (kept_newer.mpr ⟨(List.mem_cons.mp m).resolve_left nofun, k.mp o⟩)
    · have ⟨m, o⟩ := kept_newer.mp m; exact n (kept_newer.mpr ⟨.tail _ m, k.mpr o⟩)
/-- So whoever does not live by a word of somebody notices nothing when that person changes their devices. -/
theorem quiet_may (L : a.Lawful) {s r : Record} (no : ¬ S.Matters a h s r) (x : Right) :
    (a.may (S.sift (.record s :: h)) r x ↔ a.may (S.sift h) r x) ∧ (a.out (S.sift (.record s :: h)) r x ↔ a.out (S.sift h) r x) ∧ (x = .add → (a.once (S.sift (.record s :: h)) r ↔ a.once (S.sift h) r)) := by
  refine walk (R := fun g k => (a.may g r x ↔ a.may k r x) ∧ (a.out g r x ↔ a.out k r x) ∧ (x = .add → (a.once g r ↔ a.once k r))) (U := .record s :: h) (H := fun f => ¬ Loud a (.record s :: h) r f)
    (fun _ => ⟨.rfl, .rfl, fun _ => .rfl⟩) (fun e => ⟨e.1.symm, e.2.1.symm, fun q => (e.2.2 q).symm⟩) (fun e f => ⟨e.1.trans f.1, e.2.1.trans f.2.1, fun q => (e.2.2 q).trans (f.2.2 q)⟩) (fun {g k} e => ?_) (fun {f g} fu gu nl => ?_) sift_sub (fun f m => .tail _ (sift_sub f m)) (quiet_turn no)
  · have ⟨m, o⟩ := (L.near (p := r.part) fun f _ => e f).2.1 r rfl
    exact ⟨(m x).1, (m x).2, fun _ => o⟩
  · refine loud_step gu fu nl (R := fun g k => (a.may g r x ↔ a.may k r x) ∧ (a.out g r x ↔ a.out k r x) ∧ (x = .add → (a.once g r ↔ a.once k r))) (fun e => ?_) (fun t q w n => ?_) fun t q w n => ?_
    · have ⟨m, o⟩ := (L.near (e r.part)).2.1 r rfl; exact ⟨(m x).1, (m x).2, fun _ => o⟩
    · subst q; exact L.quiet w (n x)
    · subst q; have ⟨m, o⟩ := (L.still w n).2.1 r; exact ⟨(m x).1, (m x).2, fun _ => o⟩

/-! ## The laws of the interface -/

/-- The same for whether another word counts. -/
theorem quiet_counts (L : a.Lawful) {s r : Record} (no : ¬ S.Matters a h s r) (ne : r ≠ s) : a.counts (S.sift (.record s :: h)) r ↔ a.counts (S.sift h) r := by
  refine walk (R := fun g k => a.counts g r ↔ a.counts k r) (U := .record s :: h) (H := fun f => f ≠ .record r ∧ ¬ Loud a (.record s :: h) r f) (fun _ => .rfl) (fun e => e.symm) (fun e f => e.trans f) (fun {g k} e => (L.near (p := r.part) fun f _ => e f).1 r (.inl rfl))
    (fun {f g} fu gu nl => ?_) sift_sub (fun f m => .tail _ (sift_sub f m)) fun f m => ⟨fun e => ?_, quiet_turn no f m⟩
  · exact loud_step gu fu nl.2 (R := fun g k => a.counts g r ↔ a.counts k r) (fun e => (L.near (e r.part)).1 r (.inl rfl)) (fun t q w n => by subst q; exact L.steady w (fun e => nl.1 (e ▸ rfl)) n) fun t q w n => by subst q; exact (L.still w n).1 r
  · subst e
    have k := (still_same fun z => no (.inl z)).1
    rcases m with ⟨m, n⟩ | ⟨m, n⟩
    · have ⟨m, o⟩ := kept.mp m; exact n (kept.mpr ⟨(List.mem_cons.mp m).resolve_left fun q => ne (by cases q; rfl), k.mp o⟩)
    · have ⟨m, o⟩ := kept.mp m; exact n (kept.mpr ⟨.tail _ m, k.mpr o⟩)
theorem lawful (G : S.Good) (L : a.Lawful) (free : a.Free) (last : a.Lasting) : (S.front a).Lawful := by
  -- A word about devices that is evidence counts. So if one more word does not count, it changes nothing about what is evidence.
  have counted : ∀ {h s}, ¬ (S.front a).counts (.record s :: h) s → ∀ r, (S.keeps (.record s :: h) r ↔ S.keeps h r) ∧ (S.gone (.record s :: h) r ↔ S.gone h r) ∧ ∀ x, S.allows (.record s :: h) r x ↔ S.allows h r x := fun {h s} no r =>
    still_same ((G.rest fun ⟨⟨d, v, b, y⟩, o⟩ => no ⟨o, free ⟨kept.mpr ⟨.head _, o⟩, d⟩ b y⟩).1 r)
  have split' : ∀ {h s}, ¬ (S.front a).counts (.record s :: h) s → ∀ {P : List Fact → Prop}, (¬ a.counts (.record s :: S.sift h) s → P (.record s :: S.sift h)) → P (S.sift h) → P (S.sift (.record s :: h)) := fun {h s} no P x y => by
    classical
    have c := fun r => (counted no r).1
    have e := sift_as c
    rw [e]; split
    · refine x fun z => no ⟨(c s).mpr ‹_›, ?_⟩
      rw [e, ite_eq_left ‹_›]; exact z
    · exact y
  -- What this step says of one record, if nothing about that changed.
  have out_ : ∀ {h k r x} {P Q : Prop}, (S.keeps h r ↔ S.keeps k r) ∧ (S.gone h r ↔ S.gone k r) ∧ (∀ x, S.allows h r x ↔ S.allows k r x) → (Rooted (Here h) r ↔ Rooted (Here k) r) → (P ↔ Q) →
      ((P ∨ (S.gone h r ∨ S.keeps h r ∧ ¬ S.allows h r x) ∧ Rooted (Here h) r) ↔ (Q ∨ (S.gone k r ∨ S.keeps k r ∧ ¬ S.allows k r x) ∧ Rooted (Here k) r)) := fun {_ _ _ x _ _} e ro pq =>
    or_congr pq (and_congr (or_congr e.2.1 (and_congr e.1 (not_congr (e.2.2 x)))) ro)
  exact {
    entitled := fun c b t => ⟨⟨c.1, G.word ⟨_, b⟩ c.1 _⟩, L.entitled c.2 b t⟩
    here := fun c => have ⟨x, w⟩ := L.here c.2; ⟨here_of x, w⟩
    near := fun {p h k} g => by
      have ⟨c, m, w⟩ := L.near (sift_near G g)
      exact ⟨fun s n => and_congr (G.near g s n).1 (c s n), fun r e => have n := G.near g r (.inl e)
        ⟨fun x => ⟨and_congr (and_congr n.1 (n.2.2 x)) ((m r e).1 x).1, out_ n (rooted_near (e ▸ g)) ((m r e).1 x).2⟩, and_congr n.1 (m r e).2⟩, w⟩
    device := G.device
    one := fun m o => o.elim (L.one m.2) fun x => x.1.elim (fun g => G.gone g m.1.1) fun k => k.2 m.1.2
    idle := fun {h s} w t no => by
      have all := split' no (P := fun g => (∀ r x, a.may g r x ↔ a.may (S.sift h) r x) ∧ ∀ w p x, a.now g w p x ↔ a.now (S.sift h) w p x) (fun c => L.idle w t c) ⟨fun _ _ => .rfl, fun _ _ _ => .rfl⟩
      exact ⟨fun r x => and_congr (and_congr (counted no r).1 ((counted no r).2.2 x)) (all.1 r x), all.2⟩
    quiet := fun {h s r x} w no => by
      have ⟨no, nl⟩ := not_or.mp no; have ⟨nl, ng⟩ := not_or.mp nl
      have ro : Rooted (Here (.record s :: h)) r ↔ Rooted (Here h) r := rooted_past fun _ => ng
      by_cases sw : ∃ v, s.body = .says v ∧ v.sways = true
      · have nm := fun m => nl ⟨sw, m⟩
        have k := still_same fun z => nm (.inl z)
        have ⟨m, o, c⟩ := quiet_may L nm x
        exact ⟨and_congr (and_congr k.1 (k.2.2 x)) m, out_ k ro o, fun e => and_congr k.1 (c e)⟩
      · have n := not_sways sw
        have k := same_all G n (h := h) r
        have all := split G n (h := h) (P := fun g => (a.may g r x ↔ a.may (S.sift h) r x) ∧ (a.out g r x ↔ a.out (S.sift h) r x) ∧ (x = .add → (a.once g r ↔ a.once (S.sift h) r)))
          (fun _ => L.quiet w no) fun _ => ⟨.rfl, .rfl, fun _ => .rfl⟩
        exact ⟨and_congr (and_congr k.1 (k.2.2 x)) all.1, out_ k ro all.2.1, fun e => and_congr k.1 (all.2.2 e)⟩
    steady := fun {h s t} w ne no => by
      by_cases sw : ∃ v, s.body = .says v ∧ v.sways = true
      · have nm := fun m => no .add (.inr (.inl ⟨sw, m⟩))
        exact and_congr (still_same fun z => nm (.inl z)).1 (quiet_counts L nm ne)
      · have n := not_sways sw
        exact and_congr (same_keeps G n t) (split G n (h := h) (P := fun g => a.counts g t ↔ a.counts (S.sift h) t) (fun _ => L.steady w ne fun x y => no x (.inl y)) fun _ => .rfl)
    reading := fun {h s v} b sh x sx => by
      have n : ¬ Sways s := no_sways fun u e => by rw [b] at e; cases e; cases v <;> first | rfl | cases sh
      have n' : ¬ Sways s.mum := no_sways fun u e => by cases e; rfl
      have all : (∀ r, a.may (S.sift (.record s :: h)) r x → a.may (S.sift (.record s.mum :: h)) r x) ∧ ∀ w p, a.now (S.sift (.record s :: h)) w p x → a.now (S.sift (.record s.mum :: h)) w p x := by
        have mum := G.mum (h := h) b (by cases v <;> first | rfl | cases sh) (by cases v <;> first | rfl | cases sh)
        by_cases o : S.keeps h s
        · rw [sift_one G n o, sift_one G n' (mum.mp o)]; exact L.reading b sh x sx
        · rw [sift_none G n o, sift_none G n' fun z => o (mum.mpr z)]; exact ⟨fun _ => id, fun _ _ => id⟩
      exact ⟨fun r m => ⟨(same_may G n' r x).mpr ((same_may G n r x).mp m.1), all.1 r m.2⟩, all.2⟩
    still := fun {h x} act t => by
      have n : ¬ Sways x := fun ⟨_, v, b, _⟩ => act ⟨v, b⟩
      have all := split G n (h := h) (P := fun g => (∀ s, a.counts g s ↔ a.counts (S.sift h) s) ∧ (∀ r, (∀ y, (a.may g r y ↔ a.may (S.sift h) r y) ∧ (a.out g r y ↔ a.out (S.sift h) r y)) ∧ (a.once g r ↔ a.once (S.sift h) r)) ∧
          ∀ w p, a.most g w p = a.most (S.sift h) w p ∧ ∀ y, a.now g w p y ↔ a.now (S.sift h) w p y)
        (fun _ => L.still act t) fun _ => ⟨fun _ => .rfl, fun _ => ⟨fun _ => ⟨.rfl, .rfl⟩, .rfl⟩, fun _ _ => ⟨rfl, fun _ => .rfl⟩⟩
      exact ⟨fun s => and_congr (same_keeps G n s) (all.1 s), fun r => ⟨fun y => ⟨and_congr (same_may G n r y) ((all.2.1 r).1 y).1, out_ (same_all G n r) (rooted_past fun w => absurd w act) ((all.2.1 r).1 y).2⟩,
        and_congr (same_keeps G n r) (all.2.1 r).2⟩, all.2.2⟩
    somebody := fun _ => L.somebody _
    settled := fun b c later => ⟨G.lasts b rfl (fun _ => List.mem_append_left _) c.1, last (.inl ⟨_, _, b⟩) c.2 fun t v ht bt y =>
      sift_here.mpr ⟨⟨List.mem_append_left _ (here_of ht).1, ht.2⟩, G.lasts bt y (fun _ => List.mem_append_left _) (sift_here.mp ht).2⟩⟩
    dropped := fun b c later => ⟨G.lasts b rfl (fun _ => List.mem_append_left _) c.1, last (.inr ⟨_, b⟩) c.2 fun t v ht bt y =>
      sift_here.mpr ⟨⟨List.mem_append_left _ (here_of ht).1, ht.2⟩, G.lasts bt y (fun _ => List.mem_append_left _) (sift_here.mp ht).2⟩⟩
    bound := fun {h s} w t no v p => split' no (P := fun g => a.most g v p = a.most (S.sift h) v p) (fun c => L.bound w t c v p) rfl
    given := fun nf cl => have x := L.given nf fun s w hs f gw => cl s w (here_of hs) (by
        obtain ⟨v, b, i⟩ := f; exact ⟨v, b, i.imp id fun ⟨c, l, u, e, t, k, ht, z⟩ => ⟨c, l, u, e, t, k, here_of ht, z⟩⟩) gw
      ⟨x.1, fun r x' gr y m => x.2 r x' gr y m.2⟩
    nearby := fun g w => L.nearby (sift_near G g) w
    apart := fun o => have ⟨s, t, hs, ht, z⟩ := L.apart o; ⟨s, t, here_of hs, here_of ht, z⟩
    readers := ⟨L.readers.1, fun n no => L.readers.2 n fun s x => no s (here_of x)⟩ }

/-! ## What it says of itself is so -/

theorem leans_sub {h k : List Fact} (up : ∀ f ∈ h, f ∈ k) {r : Record} {n} (l : Leans h r n) : Leans k r n := by
  induction l with
  | own n m => exact .own n m
  | on g n here near word _ m ih => exact .on g n ⟨up _ here.1, here.2⟩ near word ih m
section
variable (L : a.Lawful)
include L
theorem counts_up {s : Record} (c : a.counts (S.sift h) s) : (S.front a).counts h s := ⟨(sift_here.mp (L.here c).1).2, c⟩
theorem took_up {s : Record} (t : a.TookOver (S.sift h) s) : (S.front a).TookOver h s := have ⟨t, y, d, c, z⟩ := t; ⟨t, y, d, counts_up L c, z⟩
theorem heir_up {p : Part} {w : Who} (x : a.Heir (S.sift h) p w) : (S.front a).Heir h p w := by
  induction x with
  | first w is => exact .first w is
  | handed s w k l hs b _ ih => exact .handed s w k l (here_of hs) b ih
  | followed s w d hs b _ took ih => exact .followed s w d (here_of hs) b ih (took_up L took)
/-- What a word brings behind it brings in front. -/
theorem brings_up {s : Record} {w : Who} {x : Right} (b : a.Brings (S.sift h) s w x) : (S.front a).Brings h s w x := by
  obtain ⟨v, b, z⟩ := b
  refine ⟨v, b, ?_⟩
  cases v <;> first | exact z | exact ⟨z.1, z.2.imp fun _ => heir_up L⟩ | exact ⟨z.1, z.2.1, took_up L z.2.2⟩ | exact ⟨let ⟨t, c, k, ht, y⟩ := z.1; ⟨t, c, k, here_of ht, y⟩, z.2⟩
theorem had_up {w : Who} {x : Right} (y : a.Had (S.sift h) w x) : (S.front a).Had h w x := by
  induction y with
  | first w x is => exact .first w x is
  | given s w x v hs b is _ _ t ih => exact .given s w x v (here_of hs) b (brings_up L is) t ih
  | manages w x _ ih => exact .manages w x ih
theorem moves_up {s : Record} (m : a.Moves (S.sift h) s) : (S.front a).Moves h s := ⟨here_of m.1, m.2.1, had_up L m.2.2⟩
theorem spoke_up {w : Who} (x : a.Against (S.sift h) w) : (S.front a).Against h w :=
  x.imp (fun ⟨s, y, l, m, z⟩ => ⟨s, y, l, moves_up L m, z⟩) (.imp (fun ⟨s, t, q, q', m, m', l, ms, mt, z⟩ => ⟨s, t, q, q', m, m', l, moves_up L ms, moves_up L mt, z⟩) fun ⟨s, hs, z⟩ => ⟨s, here_of hs, z⟩)
theorem succeeds_up {s : Record} (x : a.Succeeds (S.sift h) s) : (S.front a).Succeeds h s :=
  have ⟨t, y, w, d, m, b, z⟩ := x; ⟨t, y, w, d, moves_up L m, b, z.imp id fun ⟨v, hv, z⟩ => ⟨v, here_of hv, z⟩⟩
/-- Whoever nobody spoke against at all, nobody spoke against who has a say behind it. -/
theorem unopposed_down {p : Part} {w : Who} {o : Option Record} (x : (S.front a).Unopposed h p w o) : a.Unopposed (S.sift h) p w o := by
  induction x with
  | first w is no => exact .first w is fun y => no (spoke_up L y)
  | given g l w by_ each many nd heard knew _ no ih => exact .given g l w by_ (fun s m => have ⟨x, y, z⟩ := each s m; ⟨x.2, y, z⟩) many nd heard knew ih fun y => no (spoke_up L y)
end
/-- Written as it should be in front, it is so behind. -/
theorem proper (acts : ∀ h w d, a.acts h w d) {s : Record} {x : Right} (pr : (S.front a).Proper h s x) : a.Proper (S.sift h) s x :=
  ⟨pr.here, acts _ _ _, pr.cites, fun t a w n => pr.hears t (here_of a) w n, pr.itself, fun r a => pr.new r (head_of a)⟩
theorem proper_all (G : S.Good) {s : Record} {x : Right} (pr : (S.front a).Proper h s x) (ns : s.shown = none) : S.keeps h s ∧ ∀ x, S.allows h s x := G.new pr.signs (fun t a w n => pr.hears t a (sways_word w) n) ns
theorem proper_kept (G : S.Good) {s : Record} {x : Right} (pr : (S.front a).Proper h s x) (ns : s.shown = none) : S.keeps h s := (proper_all G pr ns).1
theorem stop_bare {s : Record} {w x l} (b : s.body = .says (.stop w x l)) : s.shown = none := takes_bare b rfl
theorem give_bare {s : Record} {w x t l} (b : s.body = .says (.give w x t l)) : s.shown = none := takes_bare b rfl
theorem mild_bare {s : Record} (m : s.mild) : s.shown = none := by
  unfold Record.shown; split
  · rename_i b; exact (m _ b).elim
  · rename_i b; exact nomatch (show true = false from m _ b)
  · rfl
theorem agree_bare {s : Record} {n : Name} (b : s.body = .says (.agree n)) : s.shown = none := by unfold Record.shown; rw [b]
/-- An ending, or a permission, is no word about devices. -/
theorem stop_not {s : Record} {w x l} (b : s.body = .says (.stop w x l)) : ¬ Sways s := no_sways fun _ e => by rw [b] at e; cases e; rfl
theorem give_not {s : Record} {w x t l} (b : s.body = .says (.give w x t l)) : ¬ Sways s := no_sways fun _ e => by rw [b] at e; cases e; rfl

/-! ### Whoever has no device left begins again -/

/-- Everybody whom a record names, or who made it. -/
def named_by (r : Record) : List Who := r.who :: match r.body with | .says (.give w _ _ l) => w :: l | .says (.lend w _) | .says (.admit _ w) | .says (.hand w _ _) | .says (.follows _ w _) => [w] | _ => []
def people (h : List Fact) : List Who := h.flatMap fun | .record r => named_by r | _ => []
theorem mem_people {w : Who} {r : Record} (i : Here h r) (m : w ∈ named_by r) : w ∈ people h := List.mem_flatMap.mpr ⟨_, i.1, m⟩
theorem favours_people {s : Record} {w : Who} (i : Here h s) (f : Favours h s w) : w ∈ people h := by
  obtain ⟨v, b, g | ⟨_, _, _, _, t, _, ht, e, _⟩⟩ := f
  · refine mem_people i ?_
    unfold named_by; rw [b]
    refine .tail _ ?_
    cases v <;> first | (cases g; done) | (rcases g with rfl | ⟨_, g⟩; exact .head _; exact .tail _ g) | (cases g; exact .head _)
  · exact mem_people ht (by rw [← e]; exact .head _)
/-- Whoever manages is named somewhere, or was there from the beginning. -/
theorem manager_named {b : Deciding} (L : b.Lawful) {w : Who} {p : Part} (n : b.now h w p .manage) : w ∈ b.first ++ people h := by
  refine Classical.byContradiction fun no => (L.given (h := h) (G := (· ∉ b.first ++ people h)) (fun v nv m => nv (List.mem_append_left _ m)) (fun s v hs f nv => absurd (List.mem_append_right _ (favours_people hs f)) nv)).1 w p .manage no nofun n
/-- **As long as somebody can be found who should act and has no device, they begin again, and in the end somebody is found who has one.** There are only so many people. -/
theorem finds (G : S.Good) (L : a.Lawful) (free : a.Free) (last : a.Lasting) {p : Part} (pick : List Fact → Who → Prop) (some_ : ∀ k, Timely k → ∃ w, pick k w ∧ (S.front a).now k w p .manage) (h) (ti : Timely h) :
    ∃ k, (S.front a).Again p h k ∧ Timely k ∧ ∃ w, pick k w ∧ (S.front a).now k w p .manage ∧ ∃ d, S.acts k w d := by
  have law := lawful G L free last
  -- `M` are all who can ever be asked, and `l` those of them who had no device.
  have go : ∀ (l : List Who) k, (S.front a).Again p h k → Timely k → (∀ w ∈ people k, w ∈ a.first ++ people h) → (∀ w ∈ a.first ++ people h, (∀ d, ¬ S.acts k w d) → w ∈ l) →
      ∃ k, (S.front a).Again p h k ∧ Timely k ∧ ∃ w, pick k w ∧ (S.front a).now k w p .manage ∧ ∃ d, S.acts k w d := by
    intro l; induction hn : l.length generalizing l with
    | zero =>
      intro k ag tk sub all
      obtain ⟨w, pw, nw⟩ := some_ k tk
      refine ⟨k, ag, tk, w, pw, nw, Classical.byContradiction fun no => ?_⟩
      have m : w ∈ a.first ++ people h := (List.mem_append.mp (manager_named law nw)).elim (List.mem_append_left _) (sub w)
      have := all w m fun d x => no ⟨d, x⟩
      rw [List.eq_nil_of_length_eq_zero hn] at this; cases this
    | succ n ih =>
      intro k ag tk sub all
      obtain ⟨w, pw, nw⟩ := some_ k tk
      by_cases dev : ∃ d, S.acts k w d
      · exact ⟨k, ag, tk, w, pw, nw, dev⟩
      have dev : ∀ d, ¬ S.acts k w d := fun d x => dev ⟨d, x⟩
      have m : w ∈ a.first ++ people h := (List.mem_append.mp (manager_named law nw)).elim (List.mem_append_left _) (sub w)
      obtain ⟨b, z, ns, bw, bh, bb, ba, bt⟩ := G.again tk dev
      refine ih (l.erase w) (by rw [List.length_erase_of_mem (all w m dev)]; omega) (.record b :: k) (.more k b z ns ag (bw ▸ nw) (bw ▸ dev) bh bb) bt (fun v mv => ?_) fun v mv no => ?_
      · rcases List.mem_append.mp (show v ∈ named_by b ++ people k from mv) with e | e
        · unfold named_by at e; rw [bb] at e; rw [List.mem_singleton.mp e, bw]; exact m
        · exact sub v e
      · have ne : v ≠ w := fun e => no b.device (e ▸ ba)
        exact (List.mem_erase_of_ne ne).mpr (all v mv fun d x => no d ((G.other (bw ▸ ne.symm)).mpr x))
  exact go (a.first ++ people h) h .self ti (fun _ => List.mem_append_right _) fun _ m _ => m

/-- The names of all that is here. -/
def names (h : List Fact) : List Name := h.filterMap fun | .record r => some r.name | _ => none
theorem mem_names {r : Record} (i : Here h r) : r.name ∈ names h := List.mem_filterMap.mpr ⟨_, i.1, rfl⟩
/-- Behind it nobody has to begin again. -/
theorem no_again (acts : ∀ h w d, a.acts h w d) {p : Part} (g : a.Again p h k) : k = h := by
  cases g with | self => rfl | more _ b _ _ _ _ no => exact absurd (acts _ _ 0) (no 0)
theorem tells_up {h k : List Fact} (up : ∀ f ∈ h, f ∈ k) {t : Record} (x : Tells h t) : Tells k t := have ⟨u, v, hu, hv, z⟩ := x; ⟨u, v, ⟨up _ hu.1, hu.2⟩, ⟨up _ hv.1, hv.2⟩, z⟩
theorem could_up {h k : List Fact} (up : ∀ f ∈ h, f ∈ k) {t r : Record} (x : a.Could h t r) : (S.front a).Could k t r :=
  x.imp (fun ⟨v, b, y⟩ => ⟨v, b, y.imp id (Or.imp (fun ⟨u, hu, w, l, y⟩ => ⟨u, ⟨up _ hu.1, hu.2⟩, w, leans_sub up l, y⟩) id)⟩) (Or.imp (leans_sub up) (tells_up up))
/-- What has a say behind, whatever is here of it, could have one in front. -/
theorem say_could (F : a.Frank) {h k : List Fact} {t r : Record} {x : Right} (up : ∀ f ∈ k, f ∈ h) (th : .record t ∈ h) (w : t.isWord) (y : a.say k t r x) :
    (S.front a).Could h t r ∨ r.who = t.who ∨ ∃ u, Head h u ∧ u.who = t.who ∧ ((∃ x l, .newer u x l ∈ h) ∨ (S.front a).Could h u r) := by
  have up' : ∀ f ∈ Fact.record t :: k, f ∈ h := fun f m => (List.mem_cons.mp m).elim (fun e => e ▸ th) (up f)
  rcases F.about w y with z | ⟨_, z | ⟨u, hu, wu, z⟩⟩
  · refine .inl (could_up (S := S) (a := a) up' ?_)
    exact z.imp (fun ⟨v, b, y⟩ => ⟨v, b, y.imp id (Or.imp (fun ⟨u, hu, w, l, y⟩ => ⟨u, ⟨.tail _ hu.1, hu.2⟩, w, l, y⟩) fun ⟨q, y, o, j, _⟩ => ⟨q, y, o, j⟩)⟩) (Or.imp id (tells_up fun _ => .tail _))
  · exact .inr (.inl z)
  · exact .inr (.inr ⟨u, ⟨hu.1.imp (up' _) fun ⟨x, l, m⟩ => ⟨x, l, up' _ m⟩, hu.2⟩, wu, z.imp (fun ⟨x, l, m⟩ => ⟨x, l, up _ m⟩) (could_up up')⟩)
theorem frank (G : S.Good) (I : a.Inner) : (S.front a).Frank where
  floor := I.frank.floor
  measured {h x w p} n := by
    by_cases sw : ∃ v, x.body = .says v ∧ v.sways = true
    · exact .inr (.inr sw)
    · have no := not_sways sw
      have n : a.most (S.sift (.record x :: h)) w p ≠ a.most (S.sift h) w p := n
      by_cases o : S.keeps h x
      · rw [sift_one G no o] at n
        show (∃ v, _ ∧ _ ∧ a.most _ _ _ < a.most (S.sift (.record x :: h)) _ _) ∨ _
        rw [sift_one G no o]
        refine (I.frank.measured n).imp id (.imp (fun ⟨s, n, hs, b, y⟩ => ⟨s, n, here_of hs, b, y.imp (And.imp id .inl) id⟩) id)
      · rw [sift_none G no o] at n; exact absurd rfl n
  before {h s r w x l} b := and_congr (same_keeps G (stop_not b) r) (split G (stop_not b) (h := h) (P := fun g => a.once g r ↔ a.once (S.sift h) r) (fun _ => I.frank.before b) fun _ => .rfl)
  testimony act t := have ⟨⟨s, u, hs, hu, z⟩, me⟩ := I.frank.testimony act t; ⟨⟨s, u, here_of hs, here_of hu, z⟩, me⟩
  stranger t := (I.frank.stranger t).imp (had_up I.lawful) fun ⟨n, m, k⟩ => ⟨n, moves_up I.lawful m, k⟩
  about {h s r x} w say := by
    rcases say with y | ⟨sw, ma⟩ | l
    · have up : ∀ {n}, Leans (.record s :: S.sift h) r n → Leans (.record s :: h) r n := leans_sub fun f i => (List.mem_cons.mp i).elim (fun e => e ▸ .head _) fun i => .tail _ (sift_sub f i)
      have hs : ∀ f ∈ Fact.record s :: S.sift h, f ∈ Fact.record s :: h := fun f i => (List.mem_cons.mp i).elim (fun e => e ▸ .head _) fun i => .tail _ (sift_sub f i)
      rcases I.frank.about w y with ((⟨v, b, y⟩ | y | ⟨u, t, hu, ht, z⟩) | ⟨sw, y⟩)
      · exact .inl (.inl ⟨v, b, y.imp id (Or.imp (fun ⟨t, ht, tw, lt, y⟩ => ⟨t, here_of ht, tw, up lt, y⟩) fun ⟨q, y, e, j, hh⟩ => ⟨q, y, e, j, had_up I.lawful hh⟩)⟩)
      · exact .inl (.inr (.inl (up y)))
      · exact .inl (.inr (.inr ⟨u, t, here_of hu, here_of ht, z⟩))
      · exact .inr ⟨sw, y.imp id fun ⟨u, hu, wu, z⟩ => ⟨u, ⟨hu.1.imp (hs _) fun ⟨x, l, m⟩ => ⟨x, l, hs _ m⟩, hu.2⟩, wu, z.imp (fun ⟨x, l, m⟩ => ⟨x, l, sift_sub _ m⟩) (could_up hs)⟩⟩
    · refine .inr ⟨sw, ?_⟩
      rcases ma with tr | ⟨t, ht, own, z⟩
      · exact .inl (Classical.byContradiction fun ne => G.own ne tr)
      · have tw : t.who = s.who := own.elim (fun e => e ▸ rfl) fun tr => Classical.byContradiction fun ne => G.own ne tr
        have nw : ∀ {u : Record} {x l}, .newer u x l ∈ Fact.record s :: h → .newer u x l ∈ h := fun m => (List.mem_cons.mp m).resolve_left nofun
        rcases z with ⟨x, l, m⟩ | ⟨k, up, z⟩
        · exact .inr ⟨t, ht, tw, .inl ⟨x, l, nw m⟩⟩
        · rcases ht.1 with th | ⟨x, l, m⟩
          · rcases z with ⟨x, wt, y⟩ | ⟨nt, y⟩
            · rcases say_could (S := S) I.frank up th wt y with z | z | ⟨u, hu, wu, z⟩
              · exact .inr ⟨t, ht, tw, .inr z⟩
              · exact .inl (z.trans tw)
              · exact .inr ⟨u, hu, wu.trans tw, z.imp (fun ⟨x, l, m⟩ => ⟨x, l, nw m⟩) id⟩
            · exact .inr ⟨t, ht, tw, .inr (.inr (.inr (tells_up up (I.frank.testimony nt y).1)))⟩
          · exact .inr ⟨t, ht, tw, .inl ⟨x, l, nw m⟩⟩
    · exact .inl (.inr (.inl l))
  source := ⟨fun n => (I.frank.source.1 n).imp (had_up I.lawful) id, fun m => (I.frank.source.2 m.2).imp (had_up I.lawful) id⟩
  patient pl o := o.elim (fun o => (I.frank.patient pl o).imp (rooted_up fun _ x _ _ => here_of x) fun ⟨s, w, y, l, hs, b, z⟩ => ⟨s, w, y, l, here_of hs, b, .inl z⟩) fun o => .inl o.2
  over {h s r x} ac e no m ro un := by
    by_cases o : S.keeps h r ∧ S.allows h r x
    · exact .inl (I.frank.over (I.acts _ _ _) e (fun z => no (honoured_of z)) (fun z => m ⟨o, z⟩) (rooted_up (fun _ x _ _ => x.2) ro) (un.imp id fun ⟨g, t, l, c, z⟩ => ⟨g, t, l, c.2, z⟩))
    · exact .inr ⟨(Classical.em (S.keeps h r)).elim (fun k => .inr ⟨k, fun l => o ⟨k, l⟩⟩) fun k => .inl (G.why ac k), rooted_up (fun _ x _ _ => here_of (I.lawful.here x.2).1) ro⟩
  housed h ti := have ⟨k, ag, _, w, _, n, d, y⟩ := finds G I.lawful I.free I.lasting (fun _ _ => True) (fun k _ => have ⟨w, n⟩ := I.lawful.somebody (S.sift k); ⟨w, trivial, n⟩) h ti; ⟨k, ag, w, d, n, y⟩
  mine ne n := (n (G.other ne)).elim
  whose := ⟨fun g o => I.frank.whose.1 (sift_near G g) o, fun _ p t => I.frank.whose.2.1 _ p (sift_timely t), fun o => heir_up I.lawful (I.frank.whose.2.2 o)⟩
  cause o := have ⟨s, u, hs, hu, z⟩ := I.frank.cause o; ⟨s, u, moves_up I.lawful hs, moves_up I.lawful hu, z⟩
  calm {h p} ti un := by
    have ⟨c1, c2⟩ := I.frank.calm (sift_timely ti) un
    refine ⟨fun s x pr no nt => ?_, fun s t x y le rs rt n1 n2 ms mt ns nt => ?_⟩
    · have u := c1 s x (proper I.acts pr) no fun z => nt (succeeds_up I.lawful z)
      by_cases k : S.keeps h s
      · rw [← sift_one G (no_sways no) k] at u; exact u
      · -- It shows a secret that is not theirs, and is no evidence.
        show a.Undisputed (S.sift (.record s :: h)) p
        rw [sift_none G (no_sways no) k]; exact un
    · have mild : ∀ {r : Record}, r.mild → ¬ Sways r := fun m => no_sways fun v b => by have := m v b; cases v <;> first | rfl | exact this
      have u := c2 s t x y le (proper I.acts rs) (proper I.acts rt) n1 n2 ms mt (fun z => ns (succeeds_up I.lawful z)) fun z => nt (succeeds_up I.lawful z)
      rw [← sift_one G (mild ms) (proper_kept G rs (mild_bare ms)), ← sift_one G (mild mt) ((same_keeps G (mild ms) t).mpr (proper_kept G rt (mild_bare mt)))] at u; exact u
  shown {h s t p l m} ti un ne bs bt ps pt rs rt n1 n2 es et := by
    have os := proper_kept G rs (stop_bare bs); have ot := proper_kept G rt (stop_bare bt)
    have es : a.ends (S.sift (.record s :: h)) s t.who p .manage := es
    have et : a.ends (S.sift (.record t :: h)) t s.who p .manage := et
    rw [sift_one G (stop_not bs) os] at es; rw [sift_one G (stop_not bt) ot] at et
    show a.open_ (S.sift _) _ _ _ ∧ a.open_ (S.sift _) _ _ _
    rw [sift_one G (stop_not bt) ((same_keeps G (stop_not bs) t).mpr ot), sift_one G (stop_not bs) os]
    exact I.frank.shown (sift_timely ti) un ne bs bt ps pt (proper I.acts rs) (proper I.acts rt) n1 n2 es et
  turns {h s t p q u l m v} ti un bs bt ne ps pt rs rt n1 n2 nn os ot d := by
    have ks := proper_kept G rs (stop_bare bs); have kt := proper_kept G rt (stop_bare bt)
    have two : ∀ {x y : Record}, S.keeps h x → S.keeps h y → ¬ Sways x → ¬ Sways y → S.sift (.record x :: .record y :: h) = .record x :: .record y :: S.sift h := fun ox oy lx ly => by
      rw [sift_one G lx ((same_keeps G ly _).mpr ox), sift_one G ly oy]
    have hs : S.keeps h (s.hearing t) := (G.new (r := s.hearing t) rs.signs (fun u a w n => .tail _ (rs.hears u a (sways_word w) n)) (stop_bare (s := s.hearing t) bs)).1
    have ht : S.keeps h (t.hearing s) := (G.new (r := t.hearing s) rt.signs (fun u a w n => .tail _ (rt.hears u a (sways_word w) n)) (stop_bare (s := t.hearing s) bt)).1
    show a.open_ (S.sift _) _ _ _
    rw [two kt ks (stop_not bt) (stop_not bs)]
    refine I.frank.turns (sift_timely ti) un bs bt ne ps pt (proper I.acts rs) (proper I.acts rt) n1 n2 nn os ot fun k => d ?_
    show a.now (S.sift _) _ _ _ ↔ a.now (S.sift _) _ _ _
    rw [two (x := t.hearing s) (y := s) ht ks (stop_not (s := t.hearing s) bt) (stop_not bs), two (x := s.hearing t) (y := t) hs kt (stop_not (s := s.hearing t) bs) (stop_not bt)]; exact k
  certain ti un := I.frank.certain (sift_timely ti) (unopposed_down I.lawful un)
  mends {h p} on E ti dev := by
    -- They have to have heard of everything that is here, and not only of what is evidence.
    have ⟨l, each, no⟩ := I.frank.mends (h := S.sift h) (p := p) on (E ++ names h) (sift_timely ti) fun _ _ => I.acts _ _ _
    refine ⟨l, fun s m => have ⟨a, b, z⟩ := each s m; ⟨a, fun n i => b n (List.mem_append_left _ i), z⟩, fun w => ?_⟩
    show ¬ a.open_ (S.sift _) _ _ _
    rw [(sift_all G fun f m => ?_).1]; exact no w
    obtain ⟨s, ms, rfl⟩ := List.mem_map.mp m
    obtain ⟨_, hears, d, at_, v, b⟩ := each s ms
    exact ⟨s, rfl, (G.new (by rw [d]; exact dev _ at_) (fun t a _ _ => (hears _ (List.mem_append_right _ (mem_names a))).2) (by unfold Record.shown; rw [b])).1, no_sways fun u e => by rw [b] at e; cases e; rfl⟩

/-! ## And what a device writes has the force that it should have -/

theorem writes (G : S.Good) (I : a.Inner) : (S.front a).Writes where
  cited ti n no pr ns := ⟨⟨(proper_all G pr ns).1, (proper_all G pr ns).2 _⟩, I.writes.cited (sift_timely ti) n no (proper I.acts pr) ns⟩
  said {h s v x} ti b t nx pl n no pr := by
    have ⟨q, c⟩ := I.writes.said (sift_timely ti) b t nx pl n no (proper I.acts pr)
    have o : S.keeps h (s.from_ q) := (G.new (r := s.from_ q) pr.signs (fun u a w n => pr.hears u a (sways_word w) n) (from_bare q (takes_bare b t))).1
    have ns : ¬ Sways (s.from_ q) := no_sways fun u e => by unfold Record.from_ at e; rw [b] at e; cases v <;> first | (cases e; rfl) | (cases t; done)
    exact ⟨q, (same_keeps G ns _).mpr o, by rw [sift_one G ns o]; exact c⟩
  able h₀ p E ti₀ := by
    -- Whoever can do this behind has a device, or begins again.
    obtain ⟨h, ag, ti, me, ⟨n, rest⟩, _, d, y⟩ := finds G I.lawful I.free I.lasting (p := p) (fun k me => a.now (S.sift k) me p .manage ∧ ((∀ v, a.now (S.sift k) v p .manage → a.open_ (S.sift k) v p .manage) ∨ ¬ a.open_ (S.sift k) me p .manage ∧
      ∀ s w x D on, s.who = me → s.part = a.saidIn p x → w ∉ me :: D → x.plain = true → a.Proper (S.sift k) s .manage → a.Others (S.sift k) p me D → (x = .manage → a.Enough (S.sift k) p me D) → (∀ d ∈ D, a.acts (S.sift k) d (on d)) →
        (∀ ns, s.body = .says (.stop w x ns) → ¬ a.owner (S.sift k) p (some w) → (x = .manage ∨ ¬ a.Had (S.sift k) w .manage) →
          ∃ q l, Agreeing (E ++ names k) D on (s.from_ q) l ∧ a.ends (l ++ .record (s.from_ q) :: S.sift k) (s.from_ q) w p x) ∧
        ∀ t q', s.body = .says (.give w x t q') → (x = .manage ∨ ∃ d, a.acts (S.sift k) w d) → ∃ q l, Agreeing (E ++ names k) D on (s.from_ q) l ∧ a.now (l ++ .record (s.from_ q) :: S.sift k) w p x ∧ ¬ a.open_ (l ++ .record (s.from_ q) :: S.sift k) w p x))
      (fun k tk => have ⟨k', g, me, n, _, z⟩ := I.writes.able (S.sift k) p (E ++ names k) (sift_timely tk); by have e := no_again I.acts g; subst e; exact ⟨me, ⟨n, z⟩, n⟩) h₀ ti₀
    refine ⟨h, ag, me, n, ⟨d, y⟩, rest.imp id fun ⟨no, all⟩ => ⟨no, fun s w x D on by_ at_ nw pl pr oth en sign => ?_⟩⟩
    have ⟨a1, a2⟩ := all s w x D on by_ at_ nw pl (proper I.acts pr) oth en fun _ _ => I.acts _ _ _
    -- They all sign on devices of theirs, having heard everything, and say nothing about devices.
    have go : ∀ {q l}, s.shown = none → ¬ Sways (s.from_ q) → Agreeing (E ++ names h) D on (s.from_ q) l → S.sift (l ++ .record (s.from_ q) :: h) = l ++ .record (s.from_ q) :: S.sift h := fun {q l} sb nl ag => by
      have o : S.keeps h (s.from_ q) := (G.new (r := s.from_ q) pr.signs (fun u a w n => pr.hears u a (sways_word w) n) (from_bare q sb)).1
      rw [(sift_all G fun f m => ?_).1, sift_one G nl o]
      obtain ⟨t, e, td, dv, b, hears⟩ := ag f m
      refine ⟨t, e, (same_keeps G nl t).mpr (G.new (by rw [dv]; exact sign _ td) (fun u a _ _ => (hears _ (List.mem_append_right _ (mem_names a))).2) (b.elim agree_bare fun ⟨b, _⟩ => by have := from_bare q sb; unfold Record.shown at this ⊢; rwa [b])).1, ?_⟩
      rcases b with b | ⟨b, _⟩
      · exact no_sways fun u e => by rw [b] at e; cases e; rfl
      · exact fun ⟨_, u, e, y⟩ => nl ⟨pr.here, u, b ▸ e, y⟩
    refine ⟨fun ns b ow side => ?_, fun t q' b _ => ?_⟩
    · have ⟨q, l, ag, e⟩ := a1 ns b ow (side.imp id fun no x => no (had_up I.lawful x))
      refine ⟨q, l, fun f m => have ⟨t, a, b, c, d, e⟩ := ag f m; ⟨t, a, b, c, d, fun n i => e n (List.mem_append_left _ i)⟩, ?_⟩
      show a.ends (S.sift _) _ _ _ _
      rw [go (stop_bare b) (stop_not (w := w) (x := x) (l := ns) (by unfold Record.from_; rw [b])) ag]; exact e
    · have ⟨q, l, ag, e⟩ := a2 t q' b (.inr ⟨0, I.acts _ _ _⟩)
      refine ⟨q, l, fun f m => have ⟨t, a, b, c, d, e⟩ := ag f m; ⟨t, a, b, c, d, fun n i => e n (List.mem_append_left _ i)⟩, ?_⟩
      show a.now (S.sift _) _ _ _ ∧ ¬ a.open_ (S.sift _) _ _ _
      rw [go (give_bare b) (give_not (w := w) (x := x) (t := t) (l := q) (by unfold Record.from_; rw [b])) ag]; exact e
  listed h w p x := I.writes.listed (S.sift h) w p x
  spared {h w p x s l} ti hd b sp si pr un li il lists := by
    have no := stop_not b
    have o := proper_kept G pr (stop_bare b)
    have own := same_keeps (h := h) G no
    have hd' : OneHead (S.sift h) := ⟨fun r t a b => hd.1 r t (head_of a) (head_of b), fun r x y l m a b => hd.2 r x y l m (sift_sub _ a) (sift_sub _ b)⟩
    have ⟨c1, c2, c3⟩ := I.writes.spared (sift_timely ti) hd' b sp si (proper I.acts pr) un li (fun n m => (il n m).imp id fun f => f.imp (fun f r a => f r (head_of a)) fun f d y m c => f d y m (counts_up I.lawful c)) fun r a w n q m =>
      have ⟨d, m', hd, ad, hears, dp, bd, i, z⟩ := lists r (head_of a) w n q (by
        by_cases ru : r.run = none
        · exact m.imp (fun ⟨y, m⟩ => ⟨y, ⟨head_kept a, G.alone ru (head_kept a) y⟩, m⟩) id
        · exact .inr ru)
      ⟨d, m', sift_here.mpr ⟨hd, (G.new ad (fun t a ⟨_, v, b, y⟩ n => hears t v a b (.inl y) n) (stop_bare bd)).1⟩, I.acts _ _ _, fun t v a b y n => hears t v (here_of a) b y n, dp, bd,
        fun m => i ⟨⟨head_kept a, (Classical.em (x.ofActs = true)).elim (fun e => absurd ((I.place e).symm.trans q) n) fun e => G.does (Bool.eq_false_iff.mpr e)⟩, m⟩, z⟩
    have lent : ∀ {r}, ((S.front a).Lent h w p x r → r.name ∈ l) → a.Lent (S.sift h) w p x r → r.name ∈ l := fun no ⟨g, v, z, hg, y1, y2, y3, y4, y5⟩ => no ⟨g, v, z, here_of hg, y1, y2, y3, y4, leans_sub sift_sub y5⟩
    have e := sift_one G no o
    refine ⟨fun r y i nt => ?_, fun r y nw no' il' m => ?_, fun r hr nl nt => ?_⟩
    · show (S.keeps _ r ∧ S.allows _ r y) ∧ a.may (S.sift _) r y ↔ (S.keeps h r ∧ S.allows h r y) ∧ _
      rw [e]
      by_cases q : S.keeps h r
      · exact and_congr (same_may G no r y) (c1 r y (fun e => (i e).imp (fun ⟨x, y⟩ => ⟨sift_here.mpr ⟨x, q⟩, y⟩) fun ⟨⟨m, x⟩, d, y⟩ => ⟨⟨m, kept_newer.mpr ⟨x, q⟩⟩, d, fun z => y (sift_sub _ z)⟩) (lent nt))
      · exact ⟨fun z => absurd ((own r).mp z.1.1) q, fun z => absurd z.1.1 q⟩
    · have m : (S.keeps _ r ∧ S.allows _ r y) ∧ a.may (S.sift _) r y := m
      rw [e] at m
      exact ⟨(same_may G no r y).mp m.1, c2 r y nw (fun t a => no' t (head_of a)) il' m.2⟩
    · show S.keeps _ r ∧ a.counts (S.sift _) r ↔ S.keeps h r ∧ _
      rw [e]
      by_cases q : S.keeps h r
      · exact and_congr (own r) (c3 r (sift_here.mpr ⟨hr, q⟩) nl (lent nt))
      · exact ⟨fun z => absurd ((own r).mp z.1) q, fun z => absurd z.1 q⟩
  held {h w p x s l} b e no := by
    have ⟨x1, xo, x2⟩ := I.writes.held b e fun g c y => no g (counts_up I.lawful c) (y.imp id fun ⟨n, y⟩ => ⟨n, brings_up I.lawful y⟩)
    exact ⟨x1, xo, fun r e1 e2 n nt br m => x2 r e1 e2 (fun z => n (honoured_of z)) (fun t l c => nt t l (counts_up I.lawful c)) (fun ⟨t, c, z⟩ => br ⟨t, counts_up I.lawful c, z⟩) m.2⟩
  shared j h s w p := I.writes.shared j _ s w p
  joins {h w x s t q} ti b pr un tn r y nu nt := by
    have no := give_not b
    show (S.keeps _ r ∧ S.allows _ r y) ∧ a.may (S.sift _) r y ↔ _ ∧ _
    rw [sift_one G no (proper_kept G pr (give_bare b))]
    exact and_congr (same_may G no r y) (I.writes.joins (sift_timely ti) b (proper I.acts pr) un (tn.imp_right fun ⟨x, y⟩ => ⟨x, fun m hm => y m (here_of hm)⟩) r y nu nt)
  narrow {h s w x} nj na := by
    have ⟨n1, n2⟩ := I.writes.narrow (h := S.sift h) (s := s) (w := w) (x := x) nj na
    have lm : ¬ Sways s.mum := no_sways fun u e => by cases e; rfl
    constructor
    · intro l b li r y nl le m
      have no := stop_not b
      have m : (S.keeps _ r ∧ S.allows _ r y) ∧ a.may (S.sift _) r y := m
      refine ⟨(same_may G no r y).mpr ((same_may G lm r y).mp m.1), ?_⟩
      have m := m.2
      show a.may (S.sift _) r y
      have mum := G.mum (h := h) b rfl rfl
      by_cases o : S.keeps h s
      · rw [sift_one G no o]; rw [sift_one G lm (mum.mp o)] at m
        exact n1 b (fun m hm => li m (here_of hm)) r y nl (fun g hg gw k => le g (here_of hg) gw (leans_sub (fun f i => (List.mem_cons.mp i).elim (fun e => e ▸ .head _) fun i => .tail _ (sift_sub f i)) k)) m
      · rw [sift_none G no o]; rwa [sift_none G lm fun z => o (mum.mpr z)] at m
    · intro t q b tn new r y nu nt
      have no := give_not b
      have mum := G.mum (h := h) b rfl rfl
      show (S.keeps _ r ∧ S.allows _ r y) ∧ a.may (S.sift _) r y ↔ (S.keeps _ r ∧ S.allows _ r y) ∧ a.may (S.sift _) r y
      refine and_congr ((same_may G no r y).trans (same_may G lm r y).symm) ?_
      by_cases o : S.keeps h s
      · rw [sift_one G no o, sift_one G lm (mum.mp o)]; exact n2 b (fun m hm => tn m (here_of hm)) (fun r a => new r (head_of a)) r y nu nt
      · rw [sift_none G no o, sift_none G lm fun z => o (mum.mpr z)]

/-! ## And others can stand in front of it -/

/-- What a sieve has to show besides, so that another step can stand in front of it. **It never asks whose device something is**, because the step in front of all others has done that, and it lets every word through that says so. Whether it keeps a word that is for good follows from words that are for good. -/
structure Between (S : Sieve) : Prop where
  acts : ∀ h w d, S.acts h w d
  sways : ∀ {h s v}, Here h s → s.body = .says v → v.sways = true → S.keeps h s
  /-- And such a word changes nothing here. -/
  mute : ∀ {h s v}, s.body = .says v → v.sways = true → ∀ t, ¬ S.Turns h s t
  lasts : ∀ {h k s v}, s.body = .says v → v.lasts = true → S.keeps h s → (∀ t v, Here h t → t.body = .says v → v.lasts = true → Here k t) → S.keeps k s
/-- **With such a sieve in front of it a way of deciding gives on all that a step in front may ask of it.** So they stand in a row, in any number. -/
theorem inner (G : S.Good) (B : S.Between) (I : a.Inner) : (S.front a).Inner where
  lawful := lawful G I.lawful I.free I.lasting
  frank := frank G I
  writes := writes G I
  lasting {h k s} b c up := by
    have b' : ∃ v, s.body = .says v ∧ v.lasts = true := b.elim (fun ⟨_, _, b⟩ => ⟨_, b, rfl⟩) fun ⟨_, b⟩ => ⟨_, b, rfl⟩
    obtain ⟨v, bs, y⟩ := b'
    exact ⟨B.lasts bs y c.1 up, I.lasting b c.2 fun t v ht bt y => sift_here.mpr ⟨up t v (here_of ht) bt y, B.lasts bt y (sift_here.mp ht).2 up⟩⟩
  free i b y := ⟨B.sways i b y, I.free (sift_here.mpr ⟨i, B.sways i b y⟩) b y⟩
  acts := B.acts
  place := I.place
  silent {h s v} b y hears new := by
    have k := fun t => still_same (B.mute (h := h) (s := s) b y t)
    have ⟨m, n⟩ := I.silent (h := S.sift h) b y (fun t a => hears t (here_of a)) fun r a => new r (head_of a)
    have e := sift_as (S := S) (h := h) (s := s) fun r => (k r).1
    have both : (∀ r x, a.may (S.sift (.record s :: h)) r x ↔ a.may (S.sift h) r x) ∧ ∀ w p x, a.now (S.sift (.record s :: h)) w p x ↔ a.now (S.sift h) w p x := by
      classical
      rw [e]; split
      · exact ⟨m, n⟩
      · exact ⟨fun _ _ => .rfl, fun _ _ _ => .rfl⟩
    exact ⟨fun r x => and_congr (and_congr (k r).1 ((k r).2.2 x)) (both.1 r x), both.2⟩
end Sieve
end Ecrdt.One
