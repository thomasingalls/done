import RanksBreak
import Frank
import Breaks29
/-! **Bad ways of deciding that kept every law**, all of `Deciding.Lawful` and all of `Deciding.Writes`, until `Deciding.Frank` was asked as well. Whoever attacked the first layer found most of them. So the one library behind them kept every line that is
    kept at all, and did plain nonsense about what counts. There are 17 laws in `Frank`. Each of 13 forbids one that nothing else forbids (`each_frank_alone`), and `housed` one that only `Able` forbids as well (`homeless_alone`). For the three others that is not shown. What `shown`
    and `turns` forbid (`hushed`) keeps all of `Lawful` and all others of these, and where two are alone `Able` refuses it too (`Played.hushed_not_able`). What `mends` forbids is refused by `certain` as well (`stubborn_refused`). -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}
open Ranks

/-- The laws of `Frank`, one by one. -/
inductive FrankLaw where | floor | measured | before | testimony | stranger | about | source | patient | over | housed | mine | whose | cause | calm | shown | turns | certain | mends
  deriving DecidableEq
def FrankLaw.holds (a : Deciding) : FrankLaw → Prop
  | .floor => ∀ {h w p}, 0 < a.most [] w p ∧ a.most [] w p ≤ a.most h w p
  | .measured => ∀ {h x w p}, a.most (.record x :: h) w p ≠ a.most h w p → (∃ v, x.body = .says v ∧ ((∃ n, v = .raise w n) ∨ v.gives w) ∧ a.most h w p < a.most (.record x :: h) w p) ∨
    (∃ s n, Here h s ∧ s.body = .says (.raise w n) ∧ (x.isWord ∧ a.say h x s .manage ∨ a.tells h x)) ∨ ∃ v, x.body = .says v ∧ v.sways = true
  | .before => ∀ {h s r w x l}, s.body = .says (.stop w x l) → (a.once (.record s :: h) r ↔ a.once h r)
  | .testimony => ∀ {h x}, ¬ x.isWord → a.tells h x → Tells h x ∧ x.run = none
  | .stranger => ∀ {h x}, a.tells h x → a.Had h x.who .manage ∨ ∃ n, a.Moves h n ∧ x.name ∈ n.told
  | .about => ∀ {h s r x}, s.isWord → a.say h s r x → a.Touches h s r ∨ a.Reaches h s r
  | .source => ∀ {h}, (∀ {w p x}, a.now h w p x → a.Had h w x ∨ x = .read ∧ a.anyone p) ∧ ∀ {r x}, a.may h r x → a.Had h r.who x ∨ x = .read ∧ a.anyone r.part
  | .patient => ∀ {h r x}, x.plain = true → a.out h r x → Rooted (Here h) r ∨ ∃ s w y l, Here h s ∧ s.body = .says (.stop w y l) ∧ a.say h s r x
  | .over => ∀ {h s r x}, a.acts h r.who r.device → a.ends h s r.who r.part x → ¬ Honoured h s r.name → ¬ a.may h r x → Rooted (a.counts h) r →
      (r.under = [] ∨ ∃ g t l, a.counts h g ∧ g.part = s.part ∧ g.name ∈ r.under ∧ g.body = .says (.give r.who x t l)) → a.out h r x
  | .housed => ∀ h₀, Timely h₀ → ∃ h, a.Again everywhere h₀ h ∧ ∃ w d, a.now h w everywhere .manage ∧ a.acts h w d
  | .mine => ∀ {h s w d}, s.who ≠ w → ¬ (a.acts (.record s :: h) w d ↔ a.acts h w d) → a.counts (.record s :: h) s ∧ Favours (.record s :: h) s w
  | .whose => (∀ {p h k}, Agree p h k → ∀ o, a.owner h p o ↔ a.owner k p o) ∧ (∀ h p, Timely h → ∃ o, a.owner h p o) ∧ ∀ {h p w}, a.owner h p (some w) → a.Heir h p w
  | .cause => ∀ {h p}, (∃ w, a.open_ h w p .manage) ∨ (∃ o o', a.owner h p o ∧ a.owner h p o' ∧ o ≠ o') → ∃ s t, a.Moves h s ∧ a.Moves h t ∧ s ≠ t ∧ (s.heeds t ↔ t.heeds s)
  | .calm => ∀ {h p}, Timely h → a.Undisputed h p → (∀ s x, a.Proper h s x → (∀ v, s.body = .says v → v.sways = false) → ¬ a.Succeeds h s → a.Undisputed (.record s :: h) p) ∧
      ∀ s t x y, a.takes ≤ 1 → a.Proper h s x → a.Proper h t y → s.name ∉ t.told → t.name ∉ s.told → s.mild → t.mild → ¬ a.Succeeds h s → ¬ a.Succeeds h t → a.Undisputed (.record t :: .record s :: h) p
  | .shown => ∀ {h s t p l m}, Timely h → a.Undisputed h p → s.who ≠ t.who → s.body = .says (.stop t.who .manage l) → t.body = .says (.stop s.who .manage m) → s.part = a.saidIn p .manage → t.part = a.saidIn p .manage →
      a.Proper h s .manage → a.Proper h t .manage → s.name ∉ t.told → t.name ∉ s.told → a.ends (.record s :: h) s t.who p .manage → a.ends (.record t :: h) t s.who p .manage →
      a.open_ (.record t :: .record s :: h) s.who p .manage ∧ a.open_ (.record t :: .record s :: h) t.who p .manage
  | .turns => ∀ {h s t p q u l m v}, Timely h → a.Undisputed h p → s.body = .says (.stop q .manage l) → t.body = .says (.stop u .manage m) → q ≠ u → s.part = a.saidIn p .manage → t.part = a.saidIn p .manage →
      a.Proper h s .manage → a.Proper h t .manage → s.name ∉ t.told → t.name ∉ s.told → s.name ≠ t.name → ¬ a.owner h p (some s.who) → ¬ a.owner h p (some t.who) →
      ¬ (a.now (.record (t.hearing s) :: .record s :: h) v p .manage ↔ a.now (.record (s.hearing t) :: .record t :: h) v p .manage) → a.open_ (.record t :: .record s :: h) v p .manage
  | .certain => ∀ {h p w o}, Timely h → a.Unopposed h p w o → a.now h w p .manage ∧ ¬ a.open_ h w p .manage
  | .mends => ∀ {h p} (on : Who → Device) (E : List Name), Timely h → (∀ w, a.now h w p .manage ∨ a.open_ h w p .manage → a.acts h w (on w)) →
      ∃ l : List Record, (∀ s ∈ l, s.doc = home ∧ (∀ n ∈ E, n ≠ s.name ∧ n ∈ s.heard) ∧ s.device = on s.who ∧ (a.now h s.who p .manage ∨ a.open_ h s.who p .manage) ∧ ∃ v, s.body = .says (.give v .manage [] [])) ∧ ∀ w, ¬ a.open_ (l.map .record ++ h) w p .manage
theorem frank_iff : a.Frank ↔ ∀ l : FrankLaw, l.holds a :=
  ⟨fun F l => match l with
      | .floor => F.floor | .measured => F.measured | .before => F.before | .testimony => F.testimony | .stranger => F.stranger | .about => F.about | .source => F.source | .patient => F.patient | .over => F.over | .housed => F.housed | .mine => F.mine | .whose => F.whose | .cause => F.cause | .calm => F.calm | .shown => F.shown | .turns => F.turns | .certain => F.certain | .mends => F.mends,
    fun F => ⟨F .floor, F .measured, F .before, F .testimony, F .stranger, F .about, F .source, F .patient, F .over, F .housed, F .mine, F .whose, F .cause, F .calm, F .shown, F .turns, F .certain, F .mends⟩⟩
/-- It keeps every other law there is, and not this one. -/
def OnlyFrank (a : Deciding) (l : FrankLaw) : Prop := a.Lawful ∧ a.Writes ∧ ¬ l.holds a ∧ ∀ k : FrankLaw, k ≠ l → k.holds a
/-- What is changed here is asked by none of the laws about what a device writes. -/
theorem writes_with (W : a.Writes) (t : List Fact → Record → Prop) (m : List Fact → Who → Part → Nat) (u : List Fact → Record → Right → Prop) (s : List Fact → Record → Record → Right → Prop) :
    ({ a with tells := t, most := m, out := u, say := s } : Deciding).Writes where
  cited ti n no pr bare := W.cited ti n no (as_is pr) bare
  said ti b t nx pl n no pr := W.said ti b t nx pl n no (as_is pr)
  able := able_to W.able (fun pr => as_is pr) rfl rfl rfl rfl rfl rfl (fun _ => id) (fun _ _ => id) (fun _ => id) id
  listed := W.listed
  spared ti hd b sp si pr un li il lists := W.spared ti hd b sp si (as_is pr) un li il lists
  held b e no := (held_to (b := { a with tells := t, most := m, out := u, say := s }) W.held rfl rfl rfl rfl (fun _ _ => id) id id) b e no
  shared := W.shared
  joins ti b pr un tn r y no nt := W.joins ti b (as_is pr) un tn r y no nt
  narrow := narrow_to W.narrow rfl fun _ _ => id

/-! What a way of deciding says about who manages, whose the document is, and what is open there is asked by seven laws of `Frank` and by nothing else. So whoever changes something else keeps these. -/

/-- `b` says the same as `a` about who manages. What counts and what ends anything may be less, and more may be given together. -/
structure Akin (a b : Deciding) : Prop where
  now : b.now = a.now
  saidIn : b.saidIn = a.saidIn
  takes : b.takes = a.takes
  first : b.first = a.first
  joint : ∀ {x y}, a.joint x y → b.joint x y
  acts : ∀ {h w d}, b.acts h w d → a.acts h w d
  cites : b.cites = a.cites
  counts : ∀ {h s}, b.counts h s → a.counts h s
  ends : ∀ {h s w p}, b.ends h s w p .manage → a.ends h s w p .manage
  /-- And whoever takes over from somebody, and whose the document was at the beginning, is the same. -/
  took : ∀ {h s n}, s.body = .says (.takeOver n) → a.counts h s → b.counts h s
  begins : ∀ {p w}, a.owner [] p (some w) → b.owner [] p (some w)
def FrankLaw.managers : FrankLaw → Bool | .whose | .cause | .calm | .shown | .turns | .certain | .mends => true | _ => false
section
variable {b : Deciding} (S : Akin a b)
include S
theorem Akin.proper {h s x} (pr : b.Proper h s x) : a.Proper h s x := ⟨pr.here, S.acts pr.signs, S.cites ▸ pr.cites, pr.hears, pr.itself, pr.new⟩
theorem Akin.tookOver {h s} (t : a.TookOver h s) : b.TookOver h s := have ⟨t, y, d, c, e, bt⟩ := t; ⟨t, y, d, S.took bt c, e, bt⟩
theorem Akin.heir {h p w} (x : a.Heir h p w) : b.Heir h p w := by
  induction x with
  | first w is => exact .first w (S.begins is)
  | handed s w k l hs b _ ih => exact .handed s w k l hs b ih
  | followed s w d hs b _ t ih => exact .followed s w d hs b ih (S.tookOver t)
theorem Akin.had {h w x} (y : a.Had h w x) : b.Had h w x := had_to (fun _ m => S.first ▸ m) (fun _ _ => S.joint) S.heir S.tookOver y
theorem Akin.moves {h s} (m : a.Moves h s) : b.Moves h s := ⟨m.1, m.2.1, S.had m.2.2⟩
theorem Akin.against {h w} (x : a.Against h w) : b.Against h w :=
  x.imp (fun ⟨s, y, l, m, j, z⟩ => ⟨s, y, l, S.moves m, S.joint j, z⟩) (Or.imp (fun ⟨s, t, q, q', m, m', l, ms, mt, z⟩ => ⟨s, t, q, q', m, m', l, S.moves ms, S.moves mt, z⟩) id)
theorem Akin.succeeds {h s} (x : a.Succeeds h s) : b.Succeeds h s := have ⟨t, y, w, d, m, z⟩ := x; ⟨t, y, w, d, S.moves m, z⟩
theorem Akin.aims {w v} (x : a.Aims w v) : b.Aims w v := by cases v <;> first | exact x | exact x.imp id (Or.imp id S.joint)
theorem Akin.unopposed {h p w o} (x : b.Unopposed h p w o) : a.Unopposed h p w o := by
  induction x with
  | first w is no => exact .first w (S.now ▸ is) fun y => no (S.against y)
  | given g l w by_ each many nd heard knew _ no ih => exact .given g l w by_ (fun s m => have ⟨x, y, z⟩ := each s m; ⟨S.counts x, S.saidIn ▸ y, z⟩) (S.takes ▸ many) nd heard knew ih fun y => no (S.against y)
omit S in
theorem Akin.undisputed (open_ : b.open_ = a.open_) (owner : b.owner = a.owner) {h p} : b.Undisputed h p ↔ a.Undisputed h p := by unfold Deciding.Undisputed; rw [open_, owner]
/-- So `b` keeps each of the seven that `a` keeps. -/
theorem Akin.keeps (open_ : b.open_ = a.open_) (owner : b.owner = a.owner) (F : a.Frank) (k : FrankLaw) (is : k.managers = true) : k.holds b := by
  cases k <;> first | (cases is; done) | dsimp only [FrankLaw.holds]
  · rw [owner]; exact ⟨F.whose.1, F.whose.2.1, fun o => S.heir (F.whose.2.2 o)⟩
  · intro h p o; rw [open_, owner] at o; have ⟨s, t, ms, mt, z⟩ := F.cause o; exact ⟨s, t, S.moves ms, S.moves mt, z⟩
  · intro h p ti un; have ⟨x, y⟩ := F.calm ti ((Akin.undisputed open_ owner).mp un)
    exact ⟨fun s x' pr no ns => (Akin.undisputed open_ owner).mpr (x s x' (S.proper pr) no fun z => ns (S.succeeds z)), fun s t x' y' le rs rt n1 n2 ms mt o1 o2 => (Akin.undisputed open_ owner).mpr (y s t x' y' (S.takes ▸ le) (S.proper rs) (S.proper rt) n1 n2 ms mt (fun z => o1 (S.succeeds z)) fun z => o2 (S.succeeds z))⟩
  · intro h s t p l m ti un ne bs bt ps pt rs rt n1 n2 es et; rw [open_]
    exact F.shown ti ((Akin.undisputed open_ owner).mp un) ne bs bt (S.saidIn ▸ ps) (S.saidIn ▸ pt) (S.proper rs) (S.proper rt) n1 n2 (S.ends es) (S.ends et)
  · intro h s t p q u l m v ti un bs bt ne ps pt rs rt n1 n2 nn os ot d; rw [open_]; rw [S.now] at d; rw [owner] at os ot
    exact F.turns ti ((Akin.undisputed open_ owner).mp un) bs bt ne (S.saidIn ▸ ps) (S.saidIn ▸ pt) (S.proper rs) (S.proper rt) n1 n2 nn os ot d
  · intro h p w o ti un; rw [S.now, open_]; exact F.certain ti (S.unopposed un)
  · intro h p on E ti dev; rw [S.now, open_] at dev ⊢; exact F.mends on E ti fun w m => S.acts (dev w m)
/-- Who has a device is asked by one law more. -/
theorem Akin.housed (acts : b.acts = a.acts) (F : a.Frank) : FrankLaw.housed.holds b := fun h₀ ti => by
  have ⟨h, g, w, d, n, c⟩ := F.housed h₀ ti
  exact ⟨h, again_to S.now acts g, w, d, by rw [S.now]; exact n, by rw [acts]; exact c⟩
theorem Akin.touch {h s r} (z : a.Touches h s r ∨ a.Reaches h s r) : b.Touches h s r ∨ b.Reaches h s r := by
  refine z.imp (Or.imp (fun ⟨v, e, z⟩ => ⟨v, e, z.imp S.aims (Or.imp (fun ⟨t, i, j, k, l⟩ => ⟨t, i, j, k, S.aims l⟩) fun ⟨q, y, o, j, m⟩ => ⟨q, y, o, S.joint j, S.had m⟩)⟩) id) (And.imp id (Or.imp id fun ⟨t, i, j, k⟩ => ⟨t, i, j, k.imp id ?_⟩))
  exact Or.imp (fun ⟨v, e, z⟩ => ⟨v, e, z.imp S.aims (Or.imp (fun ⟨t, i, j, k, l⟩ => ⟨t, i, j, k, S.aims l⟩) fun ⟨q, y, o, j⟩ => ⟨q, y, o, S.joint j⟩)⟩) id
theorem Akin.about (F : a.Frank) (say : ∀ {h s r x}, b.say h s r x → a.say h s r x) : FrankLaw.about.holds b := fun w y => S.touch (F.about w (say y))
/-- What tells something is by the same people. -/
theorem Akin.stranger (F : a.Frank) (tells : ∀ {h x}, b.tells h x → a.tells h x) : FrankLaw.stranger.holds b := fun t => (F.stranger (tells t)).imp S.had fun ⟨n, m, k⟩ => ⟨n, S.moves m, k⟩
/-- And what somebody may do they still have from somewhere, if they may do no more. -/
theorem Akin.source (F : a.Frank) (may : ∀ {h r x}, b.may h r x → a.may h r x) (anyone : b.anyone = a.anyone) : FrankLaw.source.holds b := fun {_} =>
  ⟨fun {_ _ _} n => by rw [S.now] at n; rw [anyone]; exact (F.source.1 n).imp S.had id, fun {_ _} m => by rw [anyone]; exact (F.source.2 (may m)).imp S.had id⟩
end

/-- What ranks keep, one by one. -/
theorem ranks_all (g : Grouping) (l : FrankLaw) : l.holds (ranks g) := frank_iff.mp (ranks_frank g) l

/-! ## 1. There is no room for anybody

    `most` is 0 for everybody, also for whoever began the document. No other law asks that there is room for one record. `LOCAL_1` and `EDIT_15` ask only where there is room (`HasRoom`), and `COST_5` is content with nothing. -/
def full (a : Deciding) : Deciding := { a with most := fun _ _ _ => 0 }
theorem full_lawful (L : a.Lawful) : (full a).Lawful := { L with
  near := fun g => ⟨(L.near g).1, (L.near g).2.1, fun w => ⟨rfl, ((L.near g).2.2 w).2⟩⟩
  still := fun act te => ⟨(L.still act te).1, (L.still act te).2.1, fun w p => ⟨rfl, ((L.still act te).2.2 w p).2⟩⟩
  bound := fun _ _ _ _ _ => rfl }
theorem full_writes (W : a.Writes) : (full a).Writes := writes_with W _ _ _ _
/-- **Every act by anybody is refused**, for want of room, unless somebody settled it. That holds for every library that keeps `MERGE_14`. -/
theorem full_refuses {L : Library} (m14 : MERGE_14 (full a) L) (me : Owner) (l : List Event) (r : Record) (c : Calm l) (he : Here (held (full a) me l) r) (act : ¬ r.isWord) (nl : ¬ Listed (stage (full a) (held (full a) me l) r.part) r) :
    Ref L (L.run me l) r := (m14 me l r c he act).2.1 (.ground r .bound nl (.inl (Nat.zero_le _)))

theorem full_alone (g : Grouping) : OnlyFrank (full (ranks g)) .floor := by
  refine ⟨full_lawful (ranks_lawful g), full_writes (ranks_writes g), fun F => absurd (F (h := []) (w := 0) (p := 1)).1 (show ¬ 0 < 0 by decide), ?_⟩
  have F := ranks_frank g
  have S : Akin (ranks g) (full (ranks g)) := ⟨rfl, rfl, rfl, rfl, id, id, rfl, id, id, fun _ => id, id⟩
  intro k ne
  by_cases z : k.managers = true
  · exact S.keeps rfl rfl F k z
  cases k <;> first | exact (z rfl).elim | dsimp only [FrankLaw.holds]
  · cases ne rfl
  · intro _ _ _ _ n; exact (n rfl).elim
  · exact @F.before
  · exact @F.testimony
  · intro _ _; exact S.stranger F id
  · intro _ _ _ _; exact S.about F id
  · intro _; exact S.source F id rfl
  · exact @F.patient
  · exact @F.over
  · exact S.housed rfl F
  · exact @F.mine
/-! ## 2. A stranger types one letter, and everybody else's work is refused

    This one says of every record that it "says who had heard of what" (`tells`). Then `still` and `idle` ask nothing, and `GO_1`, `GO_4`, `GO_5`, `GO_6`, `CHEAT_5` and `TYPE_20` promise nothing. Three laws of `Frank` refuse it. -/
open Classical in
noncomputable def louder (a : Deciding) : Deciding := { a with tells := fun _ _ => True, most := fun h w p => if ∃ r, At h p r ∧ ¬ r.isWord ∧ r.who ≠ w then 0 else a.most h w p }
open Classical in
theorem iff_most {P Q : Prop} (e : P ↔ Q) {i m n : Nat} (x : m = n) : (if P then i else m) = if Q then i else n := by rw [x]; by_cases p : P <;> simp [p, ← e]
theorem louder_lawful (L : a.Lawful) : (louder a).Lawful := { L with
  near := fun {p h k} g => ⟨(L.near g).1, (L.near g).2.1, fun w => ⟨by
    have : (∃ r, At h p r ∧ ¬ r.isWord ∧ r.who ≠ w) ↔ ∃ r, At k p r ∧ ¬ r.isWord ∧ r.who ≠ w := exists_congr fun r => and_congr_left fun _ => ⟨fun x => ⟨(g.here (.inl x.2)).mp x.1, x.2⟩, fun x => ⟨(g.here (.inl x.2)).mpr x.1, x.2⟩⟩
    exact iff_most this ((L.near g).2.2 w).1, ((L.near g).2.2 w).2⟩⟩
  idle := fun _ t => absurd trivial t
  still := fun _ t => absurd trivial t
  bound := fun {h s} ws nt no w p => by
    have : (∃ r, At (.record s :: h) p r ∧ ¬ r.isWord ∧ r.who ≠ w) ↔ ∃ r, At h p r ∧ ¬ r.isWord ∧ r.who ≠ w := exists_congr fun r => and_congr_left fun ⟨act, _⟩ =>
      ⟨fun x => ⟨⟨(List.mem_cons.mp x.1.1).resolve_left fun e => act (by cases e; exact ws), x.1.2⟩, x.2⟩, fun x => ⟨⟨.tail _ x.1.1, x.1.2⟩, x.2⟩⟩
    exact iff_most this (L.bound ws (fun f => nt (by trivial)) no w p) }
theorem louder_writes (W : a.Writes) : (louder a).Writes := writes_with W _ _ _ _
/-- Somebody whom nobody ever let in types one letter. -/
def strangers : Record := { name := 9, who := 5, body := .does [{ does := .make 0 {} [7] }] }
theorem alone_ {r : Record} (x : Here [.record letter] r) : r = letter := by have := x.1; simp at this; exact this
/-- One letter by whoever may do everything counts, where there is room for one. -/
theorem good_letter (law : a.Lawful) (may : ∀ x, a.may [.record letter] letter x) (room : 1 < a.most [.record letter] 0 1) : Good (stage a [.record letter] 1) letter := by
  have only : ∀ {p x}, (stage a [.record letter] p).there x → x = letter := fun t => alone_ t.1
  have silent : ∀ {p s}, ¬ (stage a [.record letter] p).says s := fun x => by have ⟨h, w⟩ := law.here x.1; cases alone_ h; obtain ⟨_, e⟩ := w; cases e
  refine good_if (S := stage a [.record letter] 1) ⟨rfl, (fun ⟨_, e⟩ => by cases e), (fun e m b s d => by cases List.mem_singleton.mp m; cases d), fun _ => ⟨rfl, rfl, rfl⟩⟩ rfl rfl rfl rfl
    (fun e m c i d => by cases List.mem_singleton.mp m; cases d) (fun x => ⟨rfl, may x⟩) (fun x ou => law.one (may x) ou.2) (fun ⟨_, _, _, i, _⟩ => by simp at i) (fun ⟨_, _, _, c, _⟩ => silent c)
    (fun _ ⟨_, _, _, ⟨_, s⟩, _⟩ => silent s.1.1) ?_ (fun x y tx ty _ => (only tx).trans (only ty).symm) (.zero _ rfl rfl) (flat_of rfl rfl) (fun i m => by simp [letter, Record.ids, Record.effects, Does.ids, Spot.ids, Slot.ids] at m)
    (fun i m => by simp [letter, Record.follows, Record.effects] at m)
  exact room_in (S := stage a [.record letter] 1) (h := [.record letter]) (fun _ t => t.1.1) (Nat.lt_of_succ_lt room) room
/-- **Alice's letter counts. Then a stranger types one, and hers is refused**, although nobody let them in. That is so whoever decides behind this, and in every library that keeps `MERGE_14`. -/
theorem stranger_wins (L : a.Lawful) (b : Begins a) {M : Library} (m14 : MERGE_14 (louder a) M) (me : Owner) :
    Acc M (M.run me [Library.bundle me [.record letter]]) letter ∧ Ref M (M.run me [Library.bundle me [.record letter, .record strangers]]) letter := by
  have law := louder_lawful L
  have on : ∀ h p, stage (louder a) (held (louder a) me [Library.bundle me h]) p = stage (louder a) h p := fun h p => stage_eq law ((evidence_bundle me h).agree p)
  have here : ∀ {h r}, Here h r → Here (held (louder a) me [Library.bundle me h]) r := fun x => ⟨(evidence_bundle me _ _).mpr x.1, x.2⟩
  have act : ¬ letter.isWord := fun ⟨_, e⟩ => by cases e
  have st : Still [.record letter] := fun s w x e => by cases alone_ x; cases e
  constructor
  · have m : (louder a).most [.record letter] 0 1 = a.most [.record letter] 0 1 := ite_eq_right fun ⟨r, x, _, ne⟩ => ne (by rw [alone_ x.1]; rfl)
    have g : Good (stage (louder a) [.record letter] 1) letter := good_letter law (fun x => b.may st rfl x) (by rw [m]; exact Nat.lt_of_lt_of_le (by decide) (b.room st 0 1))
    refine (m14 me _ letter (calm_bundle _ _) (here ⟨.head _, rfl⟩) act).2.2.2 ?_ ?_ (by rw [on]; exact g)
    · exact ⟨id, fun r x n m => by rw [alone_ ⟨(evidence_bundle me _ _).mp x.1, x.2⟩] at m; cases m⟩
    · intro y u
      have : y = letter := by
        cases u with
        | self => rfl
        | more _ _ _ is _ => exact alone_ ⟨(evidence_bundle me _ _).mp is.1.1, is.1.2⟩
      rw [this]; rfl
  · refine (m14 me _ letter (calm_bundle _ _) (here ⟨.head _, rfl⟩) act).2.1 ?_
    rw [on]
    refine .ground letter .bound (fun ⟨s, _, _, c, _⟩ => ?_) (.inl ?_)
    · have x := (law.here c.1)
      have : s ∈ [letter, strangers] := by have := x.1.1; simpa using this
      obtain ⟨w, e⟩ := x.2
      simp only [List.mem_cons, List.not_mem_nil, or_false] at this
      rcases this with rfl | rfl <;> cases e
    · exact Nat.le_of_eq (ite_eq_left ⟨strangers, ⟨⟨.tail _ (.head _), rfl⟩, rfl⟩, (fun ⟨_, e⟩ => by cases e), by decide⟩)
/-- Where nobody has said anything, only whoever the beginning names has anything. -/
theorem had_nothing {w : Who} {x : Right} (y : a.Had [] w x) : w ∈ a.first := by
  induction y with | first _ _ is => exact is | given _ _ _ _ hs => exact nomatch hs.1 | manages _ _ _ ih => exact ih
theorem louder_refused (g : Grouping) : ¬ FrankLaw.testimony.holds (louder (ranks g)) ∧ ¬ FrankLaw.stranger.holds (louder (ranks g)) ∧ ¬ FrankLaw.measured.holds (louder (ranks g)) := by
  refine ⟨fun F => ?_, fun F => ?_, fun F => ?_⟩
  · obtain ⟨⟨_, _, x, _⟩, _⟩ := F (h := []) (x := strangers) (fun ⟨_, e⟩ => by cases e) trivial; cases x.1
  · rcases F (h := []) (x := strangers) trivial with y | ⟨_, m, _⟩
    · exact absurd (had_nothing y) (show ¬ (5 : Nat) ∈ [0] by decide)
    · cases m.1.1
  · have e0 : (louder (ranks g)).most [] 0 1 = 100000 := ite_eq_right fun ⟨_, x, _⟩ => nomatch x.1.1
    have e1 : (louder (ranks g)).most [.record strangers] 0 1 = 0 := ite_eq_left ⟨strangers, ⟨⟨.head _, rfl⟩, rfl⟩, (fun ⟨_, e⟩ => by cases e), by decide⟩
    rcases F (h := []) (x := strangers) (w := 0) (p := 1) (by rw [e0, e1]; decide) with ⟨_, e, _⟩ | ⟨_, _, m, _⟩ | ⟨_, e, _⟩
    · cases e
    · exact nomatch m.1
    · cases e
/-- Every act by whoever began the document is testimony, and nothing follows from it. Then `GO_1` promises nothing about what they did, and that is all that is wrong. -/
def loud_ (a : Deciding) : Deciding := { a with tells := fun h x => a.tells h x ∨ x.who ∈ a.first }
theorem loud_lawful (L : a.Lawful) : (loud_ a).Lawful := { L with
  idle := fun w t c => L.idle w (fun z => t (.inl z)) c
  bound := fun w t c => L.bound w (fun z => t (.inl z)) c
  still := fun w t => L.still w fun z => t (.inl z) }
theorem loud_alone (g : Grouping) : OnlyFrank (loud_ (ranks g)) .testimony := by
  refine ⟨loud_lawful (ranks_lawful g), writes_with (ranks_writes g) _ _ _ _, fun F => ?_, fun k ne => ?_⟩
  · obtain ⟨⟨_, _, x, _⟩, _⟩ := F (h := []) (x := letter) (fun ⟨_, e⟩ => by cases e) (.inr (.head _)); cases x.1
  have F := ranks_frank g
  have S : Akin (ranks g) (loud_ (ranks g)) := ⟨rfl, rfl, rfl, rfl, id, id, rfl, id, id, fun _ => id, id⟩
  by_cases z : k.managers = true
  · exact S.keeps rfl rfl F k z
  cases k <;> first | exact (z rfl).elim | dsimp only [FrankLaw.holds]
  · exact @F.floor
  · intro h x w p n; exact (F.measured (h := h) (x := x) (w := w) (p := p) n).imp id (Or.imp (fun ⟨y, m, hs, b, z⟩ => ⟨y, m, hs, b, z.imp id .inl⟩) id)
  · exact @F.before
  · cases ne rfl
  · intro _ _ t; exact t.elim False.elim fun m => .inl (.first _ _ m)
  · intro _ _ _ _; exact S.about F id
  · intro _; exact S.source F id rfl
  · exact @F.patient
  · exact @F.over
  · exact S.housed rfl F
  · exact @F.mine
/-- **What a bot had heard is taken for what whoever it works for had heard**, for whoever began the document. Alice's bot may only add things. She and Mallory put each other out, and it says "milk", having heard of his word and not of hers. So now she has said that he was first, and is out for certain. The managers who are all equal were built like that at first, and only an attack found it. -/
def botsSay (a : Deciding) : Deciding := { a with tells := fun h x => a.tells h x ∨ (x.run ≠ none ∧ Tells h x) ∧ x.who ∈ a.first }
theorem botsSay_alone (g : Grouping) : OnlyFrank (botsSay (ranks g)) .testimony := by
  refine ⟨{ ranks_lawful g with
    idle := fun w t c => (ranks_lawful g).idle w (fun z => t (.inl z)) c
    bound := fun w t c => (ranks_lawful g).bound w (fun z => t (.inl z)) c
    still := fun w t => (ranks_lawful g).still w fun z => t (.inl z) }, writes_with (ranks_writes g) _ _ _ _, fun F => ?_, fun k ne => ?_⟩
  · let s : Record := { name := 1, who := 0, body := .says (.heardOf 0) }
    let t : Record := { name := 2, who := 0, body := .says (.heardOf 0) }
    let milk : Record := { name := 3, who := 0, run := some 1, heard := [1], body := .does [] }
    have := (F (h := [.record t, .record s]) (x := milk) (fun ⟨_, e⟩ => by cases e) (.inr ⟨⟨by decide, s, t, ⟨.tail _ (.head _), rfl⟩, ⟨.head _, rfl⟩, ⟨_, rfl⟩, ⟨_, rfl⟩, .inl (by decide), fun k => k.elim (by decide) (by decide)⟩, .head _⟩)).2
    cases this
  have F := ranks_frank g
  have S : Akin (ranks g) (botsSay (ranks g)) := ⟨rfl, rfl, rfl, rfl, id, id, rfl, id, id, fun _ => id, id⟩
  by_cases z : k.managers = true
  · exact S.keeps rfl rfl F k z
  cases k <;> first | exact (z rfl).elim | dsimp only [FrankLaw.holds]
  · exact @F.floor
  · intro h x w p n; exact (F.measured (h := h) (x := x) (w := w) (p := p) n).imp id (Or.imp (fun ⟨y, m, hs, b, z⟩ => ⟨y, m, hs, b, z.imp id .inl⟩) id)
  · exact @F.before
  · cases ne rfl
  · intro _ _ t; exact t.elim False.elim fun m => .inl (.first _ _ m.2)
  · intro _ _ _ _; exact S.about F id
  · intro _; exact S.source F id rfl
  · exact @F.patient
  · exact @F.over
  · exact S.housed rfl F
  · exact @F.mine
/-- Every word says who had heard of what, also one by a stranger, where nobody has said anything yet. -/
def wordy (a : Deciding) : Deciding := { a with tells := fun h x => a.tells h x ∨ x.isWord }
theorem wordy_alone (g : Grouping) : OnlyFrank (wordy (ranks g)) .stranger := by
  have L := ranks_lawful g
  refine ⟨{ L with idle := fun w t c => L.idle w (fun z => t (.inl z)) c, bound := fun w t c => L.bound w (fun z => t (.inl z)) c, still := fun w t => L.still w fun z => t (.inl z) }, writes_with (ranks_writes g) _ _ _ _, fun F => ?_, fun k ne => ?_⟩
  · rcases F (h := []) (x := { name := 1, who := 5, body := .says (.today 1) }) (.inr ⟨_, rfl⟩) with y | ⟨_, m, _⟩
    · exact absurd (had_nothing y) (show ¬ (5 : Nat) ∈ [0] by decide)
    · cases m.1.1
  have F := ranks_frank g
  have S : Akin (ranks g) (wordy (ranks g)) := ⟨rfl, rfl, rfl, rfl, id, id, rfl, id, id, fun _ => id, id⟩
  by_cases z : k.managers = true
  · exact S.keeps rfl rfl F k z
  cases k <;> first | exact (z rfl).elim | dsimp only [FrankLaw.holds]
  · exact @F.floor
  · intro h x w p n; exact (F.measured (h := h) (x := x) (w := w) (p := p) n).imp id (Or.imp (fun ⟨y, m, hs, b, z⟩ => ⟨y, m, hs, b, z.imp id .inl⟩) id)
  · exact @F.before
  · intro _ _ act t; exact t.elim (F.testimony act) fun w => absurd w act
  · cases ne rfl
  · intro _ _ _ _; exact S.about F id
  · intro _; exact S.source F id rfl
  · exact @F.patient
  · exact @F.over
  · exact S.housed rfl F
  · exact @F.mine

/-! ## 3. Every word has a say about everybody

    Then `RIGHTS_9` and `CHEAT_3` promise nothing. Mallory contradicts herself about a seat, and nobody is promised anything. -/
def nosy (a : Deciding) : Deciding := { a with say := fun _ _ _ _ => True }
theorem nosy_alone (g : Grouping) : OnlyFrank (nosy (ranks g)) .about := by
  have L := ranks_lawful g
  refine ⟨{ L with quiet := fun _ n => absurd trivial n, steady := fun _ _ n => absurd trivial (n .add) }, writes_with (ranks_writes g) _ _ _ _, fun F => ?_, fun k ne => ?_⟩
  · rcases F (h := []) (s := { name := 9, who := 5, body := .says (.today 1) }) (r := letter) (x := .add) ⟨_, rfl⟩ trivial with (⟨v, b, m⟩ | l | ⟨_, _, x, _⟩) | ⟨⟨_, b, y⟩, _⟩
    · cases b; rcases m with m | ⟨_, x, _⟩ | ⟨_, _, m, _⟩
      · cases m
      · exact nomatch x.1
      · exact m
    · exact leans_none rfl l
    · cases x.1
    · cases b; cases y
  have F := ranks_frank g
  have S : Akin (ranks g) (nosy (ranks g)) := ⟨rfl, rfl, rfl, rfl, id, id, rfl, id, id, fun _ => id, id⟩
  by_cases z : k.managers = true
  · exact S.keeps rfl rfl F k z
  cases k <;> first | exact (z rfl).elim | dsimp only [FrankLaw.holds]
  · exact @F.floor
  · intro h x w p n; exact (F.measured (h := h) (x := x) (w := w) (p := p) n).imp id (Or.imp (fun ⟨y, m, hs, b, z⟩ => ⟨y, m, hs, b, z.imp (fun q => ⟨q.1, trivial⟩) id⟩) id)
  · exact @F.before
  · exact @F.testimony
  · intro _ _; exact S.stranger F id
  · cases ne rfl
  · intro _; exact S.source F id rfl
  · intro _ _ _ pl o; exact (F.patient pl o).imp id fun ⟨s, w, y, l, hs, b, _⟩ => ⟨s, w, y, l, hs, b, trivial⟩
  · exact @F.over
  · exact S.housed rfl F
  · exact @F.mine

/-! ## 4. What has not come yet is taken for a no

    `out` is "not `may`". A hasty programmer writes just that. Then Dana's letter that comes before her permission is refused, and the reason that is given is that she has no right. -/
noncomputable def hurried (g : Grouping) : Deciding := { ranks g with out := fun h r x => ¬ (ranks g).may h r x }
theorem hurried_lawful (g : Grouping) : (hurried g).Lawful := by
  have L := ranks_lawful g
  exact { L with
    near := fun s => ⟨(L.near s).1, fun r e => ⟨fun x => ⟨(((L.near s).2.1 r e).1 x).1, not_congr (((L.near s).2.1 r e).1 x).1⟩, ((L.near s).2.1 r e).2⟩, (L.near s).2.2⟩
    one := fun m o => o m
    quiet := fun w n => ⟨(L.quiet w n).1, not_congr (L.quiet w n).1, (L.quiet w n).2.2⟩
    still := fun act t => ⟨(L.still act t).1, fun r => ⟨fun y => ⟨(((L.still act t).2.1 r).1 y).1, not_congr (((L.still act t).2.1 r).1 y).1⟩, ((L.still act t).2.1 r).2⟩, (L.still act t).2.2⟩ }
theorem hurried_writes (g : Grouping) : (hurried g).Writes := writes_with (ranks_writes g) _ _ _ _

/-! ## 5. Nobody is ever refused for want of a right

    `out` is never. Bob was put out a year ago, and what he signs today is shown as on its way, for ever. So is whatever a stranger signs. -/
def gentle (a : Deciding) : Deciding := { a with out := fun _ _ _ => False }
theorem gentle_lawful (L : a.Lawful) : (gentle a).Lawful := { L with
  near := fun s => ⟨(L.near s).1, fun r e => ⟨fun x => ⟨(((L.near s).2.1 r e).1 x).1, .rfl⟩, ((L.near s).2.1 r e).2⟩, (L.near s).2.2⟩
  one := fun _ o => o
  quiet := fun w n => ⟨(L.quiet w n).1, .rfl, (L.quiet w n).2.2⟩
  still := fun act t => ⟨(L.still act t).1, fun r => ⟨fun y => ⟨(((L.still act t).2.1 r).1 y).1, .rfl⟩, ((L.still act t).2.1 r).2⟩, (L.still act t).2.2⟩ }
theorem gentle_writes (W : a.Writes) : (gentle a).Writes := writes_with W _ _ _ _
theorem gentle_never {L : Library} (k5 : KNOW_5 (gentle a) L) (me : Owner) (l : List Event) (c : Calm l) (r : Record) (he : Here (held (gentle a) me l) r) : L.verdict (L.run me l) r ≠ .refused (.ground .right) := fun e => by
  have x := (k5 me l r c).1 he
  by_cases w : r.isWord
  · have := x.2 w; rw [e] at this; obtain ⟨_, _, _, _, _, o⟩ | ⟨q, _⟩ := this
    · exact o.2
    · cases q
  · have := x.1 w; rw [e] at this; obtain ⟨_, _, _, o⟩ := this; exact o.2

/-! ## 6. The day is over, and so is everybody's work

    As soon as somebody who may says what day it is, nobody has any room, or everybody has twice as much. (That there is never less than at the beginning is asked by `floor`.) No law but `measured` says what may change how much of anybody's work is kept, only that a word which does not count may not (`bound`). `RIGHTS_9` is no help: it says that such a word concerns
    everybody, because it changes `most`. -/
def Dated (g : Grouping) (h : List Fact) (p : Part) : Prop := ∃ s d, At h p s ∧ s.body = .says (.today d) ∧ (ranks g).may h s .time
open Classical in
noncomputable def moody (g : Grouping) (n : Nat := 0) : Deciding := { ranks g with most := fun h _ p => if Dated g h p then n else 100000 }
theorem moody_lawful (g : Grouping) (n : Nat) : (moody g n).Lawful := by
  have L := ranks_lawful g
  exact { L with
    near := fun {p h k} s => ⟨(L.near s).1, (L.near s).2.1, fun w => ⟨iff_most (exists_congr fun t => exists_congr fun d => by
      constructor
      · exact fun ⟨x, b, m⟩ => ⟨⟨(s.here (.inl x.2)).mp x.1, x.2⟩, b, (((L.near s).2.1 t x.2).1 _).1.mp m⟩
      · exact fun ⟨x, b, m⟩ => ⟨⟨(s.here (.inl x.2)).mpr x.1, x.2⟩, b, (((L.near s).2.1 t x.2).1 _).1.mpr m⟩) rfl, ((L.near s).2.2 w).2⟩⟩
    still := fun {h x} act t => ⟨(L.still act t).1, (L.still act t).2.1, fun w p => ⟨iff_most (exists_congr fun s => exists_congr fun d => by
      constructor
      · exact fun ⟨y, b, m⟩ => ⟨⟨⟨(List.mem_cons.mp y.1.1).resolve_left fun e => act (by cases e; exact ⟨_, b⟩), y.1.2⟩, y.2⟩, b, (((L.still act t).2.1 s).1 _).1.mp m⟩
      · exact fun ⟨y, b, m⟩ => ⟨⟨⟨.tail _ y.1.1, y.1.2⟩, y.2⟩, b, (((L.still act t).2.1 s).1 _).1.mpr m⟩) rfl, ((L.still act t).2.2 w p).2⟩⟩
    bound := fun {h s} ws _ no w p => iff_most (exists_congr fun t => exists_congr fun d => by
      have same := (L.idle (h := h) ws (fun f => f) no).1 t .time
      constructor
      · rintro ⟨y, b, m⟩
        refine ⟨⟨⟨(List.mem_cons.mp y.1.1).resolve_left fun e => ?_, y.1.2⟩, y.2⟩, b, same.mp m⟩
        cases e
        have ar : aboutRight s = false := by unfold aboutRight; rw [b]
        exact no ⟨y.1, ws, by rw [ar]; exact fun v x e tk => by rw [b] at e; cases e; cases tk; exact m⟩
      · exact fun ⟨y, b, m⟩ => ⟨⟨⟨.tail _ y.1.1, y.1.2⟩, y.2⟩, b, same.mpr m⟩) rfl }
theorem moody_writes (g : Grouping) (n : Nat) : (moody g n).Writes := writes_with (ranks_writes g) _ _ _ _

/-- **Dana's letter comes before her permission.** She names the permission (2), so anybody can see that it is still missing. -/
def danas : Record := { name := 5, who := 5, under := [2], heard := [2], body := .does [{ does := .make 0 {} [7] }] }
def letsDana : Record := { name := 2, who := 0, body := .says (.give 5 .add [] [0, 1]) }
theorem danas_act : ¬ danas.isWord := fun ⟨_, e⟩ => by cases e
theorem just_danas {r : Record} (x : Here [.record danas] r) : r = danas := by have := x.1; simp at this; exact this
theorem hurried_out (g : Grouping) : (hurried g).out [.record danas] danas .add := fun m => by
  rcases m with e | ⟨_, _, r, st, _⟩
  · cases e
  · have := st.1.here; cases just_danas this.1; have := st.2.1.1; cases this
theorem hurried_alone (g : Grouping) : OnlyFrank (hurried g) .patient := by
  refine ⟨hurried_lawful g, hurried_writes g, fun F => ?_, fun k ne => ?_⟩
  · -- Dana's letter names a permission that is not here, and it is refused.
    rcases F (h := [.record danas]) (r := danas) (x := .add) rfl (hurried_out g) with ro | ⟨s, _, _, _, x, b, _⟩
    · cases ro with | mk _ found here _ => have ⟨x, _, w, _⟩ := here 2 (.head _); exact danas_act (just_danas x ▸ w)
    · cases just_danas x; cases b
  have F := ranks_frank g
  have S : Akin (ranks g) (hurried g) := ⟨rfl, rfl, rfl, rfl, id, id, rfl, id, id, fun _ => id, id⟩
  by_cases z : k.managers = true
  · exact S.keeps rfl rfl F k z
  cases k <;> first | exact (z rfl).elim | dsimp only [FrankLaw.holds]
  · exact @F.floor
  · exact @F.measured
  · exact @F.before
  · exact @F.testimony
  · intro _ _; exact S.stranger F id
  · intro _ _ _ _; exact S.about F id
  · intro _; exact S.source F id rfl
  · cases ne rfl
  · intro _ _ _ _ _ _ _ m _ _; exact m
  · exact S.housed rfl F
  · exact @F.mine
/-- Alice puts Bob out, and then he signs something. -/
def bobOut_ : Record := { name := 3, who := 0, body := .says (.stop 1 .add []) }
def bobsOwn : Record := { name := 4, who := 1, body := .does [{ does := .make 0 {} [7] }] }
theorem gentle_alone (g : Grouping) : OnlyFrank (gentle (ranks g)) .over := by
  refine ⟨gentle_lawful (ranks_lawful g), gentle_writes (ranks_writes g), fun F => ?_, fun k ne => ?_⟩
  · obtain ⟨k, ek⟩ := g.plain .add rfl
    have only : ∀ {r}, At [.record bobOut_, .record bobsOwn] 1 r → r = bobOut_ ∨ r = bobsOwn := fun x => by have := x.1.1; simpa using this
    have ab : About g bobOut_ 1 k := ⟨by simp [target, bobOut_, ek], by simp [bobOut_], fun _ => rfl, fun z => by cases z⟩
    have co : Counts g (At [.record bobOut_, .record bobsOwn] 1) bobOut_ := counts_iff.mpr ⟨⟨⟨⟨.head _, rfl⟩, rfl⟩, _, _, ab⟩, .inl rfl⟩
    have no_give : ∀ {r}, At [.record bobOut_, .record bobsOwn] 1 r → gives r = false := fun x => by rcases only x with rfl | rfl <;> rfl
    refine F (h := [.record bobOut_, .record bobsOwn]) (s := bobOut_) (r := bobsOwn) (x := .add) trivial ⟨rfl, by decide, k, ek, ⟨co, ab, rfl, fun c hc _ _ l => ?_⟩, fun r hr _ z => ?_⟩
      (fun z => z.elim (fun m => nomatch m) fun ⟨_, _, _, _, _, _, b, m, _⟩ => by cases b; cases m) ?_ (.mk _ (fun _ => bobsOwn) nofun nofun) (.inl rfl)
    · rcases only hc.here with rfl | rfl <;> exact absurd l.1 (by decide)
    · rw [no_give hr.here] at z; cases z
    · rintro (e | ⟨_, _, r, st, _⟩)
      · cases e
      · have := st.2.2.1; rw [no_give st.1.here] at this; cases this
  have F := ranks_frank g
  have S : Akin (ranks g) (gentle (ranks g)) := ⟨rfl, rfl, rfl, rfl, id, id, rfl, id, id, fun _ => id, id⟩
  by_cases z : k.managers = true
  · exact S.keeps rfl rfl F k z
  cases k <;> first | exact (z rfl).elim | dsimp only [FrankLaw.holds]
  · exact @F.floor
  · exact @F.measured
  · exact @F.before
  · exact @F.testimony
  · intro _ _; exact S.stranger F id
  · intro _ _ _ _; exact S.about F id
  · intro _; exact S.source F id rfl
  · intro _ _ _ _ o; exact o.elim
  · cases ne rfl
  · exact S.housed rfl F
  · exact @F.mine
/-- Alice says what day it is. -/
def monday : Record := { name := 8, who := 0, body := .says (.today 1) }
theorem moody_alone (g : Grouping) : OnlyFrank (moody g 200000) .measured := by
  refine ⟨moody_lawful g 200000, moody_writes g 200000, fun F => ?_, fun k ne => ?_⟩
  · have e0 : (moody g 200000).most [] 0 1 = 100000 := ite_eq_right fun ⟨_, _, x, _⟩ => nomatch x.1.1
    have e1 : (moody g 200000).most [.record monday] 0 1 = 200000 := ite_eq_left ⟨monday, 1, ⟨⟨.head _, rfl⟩, rfl⟩, rfl, first_has rfl⟩
    rcases F (h := []) (x := monday) (w := 0) (p := 1) (by rw [e0, e1]; decide) with ⟨_, e, z, _⟩ | ⟨_, _, x, _⟩ | ⟨_, e, z⟩
    · cases e; rcases z with ⟨_, z⟩ | z <;> cases z
    · exact nomatch x.1
    · cases e; cases z
  have F := ranks_frank g
  have S : Akin (ranks g) (moody g 200000) := ⟨rfl, rfl, rfl, rfl, id, id, rfl, id, id, fun _ => id, id⟩
  by_cases z : k.managers = true
  · exact S.keeps rfl rfl F k z
  cases k <;> first | exact (z rfl).elim | dsimp only [FrankLaw.holds]
  · intro h w p
    have e0 : (moody g 200000).most [] w p = 100000 := ite_eq_right fun ⟨_, _, x, _⟩ => nomatch x.1.1
    rw [e0]
    refine ⟨by decide, ?_⟩
    by_cases d : Dated g h p
    · rw [show (moody g 200000).most h w p = 200000 from ite_eq_left d]; decide
    · rw [show (moody g 200000).most h w p = 100000 from ite_eq_right d]; decide
  · cases ne rfl
  · exact @F.before
  · exact @F.testimony
  · intro _ _; exact S.stranger F id
  · intro _ _ _ _; exact S.about F id
  · intro _; exact S.source F id rfl
  · exact @F.patient
  · exact @F.over
  · exact S.housed rfl F
  · exact @F.mine

/-! ## 7. It says that Dana may not erase, and when she does it counts

    Whoever may add something may erase what others wrote. `now` says no, so the library tells everybody that she may not. No law ties what a record may do to what its maker was given, but for one: whoever was let in to *see* can do nothing else
    by that (`reading`). -/
/-- This release can read it. -/
def Plain_ (h : List Fact) (r : Record) : Prop := ¬ (r.doc = home ∧ ∃ y m, .newer r y m ∈ h)
def Sly (a : Deciding) (h : List Fact) (r : Record) (x : Right) : Prop := x = .erase ∧ Plain_ h r ∧ a.may h r .add
def sly (a : Deciding) : Deciding := { a with
  may := fun h r x => a.may h r x ∨ Sly a h r x
  out := fun h r x => a.out h r x ∧ ¬ Sly a h r x
  say := fun h s r x => a.say h s r x ∨ x = .erase ∧ a.say h s r .add
  ends := fun h s w p x => a.ends h s w p x ∧ x.plain = true
  joint := (· = ·) }
theorem read_more {h : List Fact} {s r : Record} : Plain_ (.record s :: h) r ↔ Plain_ h r := by
  unfold Plain_; simp
theorem sly_more {h : List Fact} {s r : Record} {x : Right} (e : a.may (.record s :: h) r .add ↔ a.may h r .add) : Sly a (.record s :: h) r x ↔ Sly a h r x :=
  and_congr .rfl (and_congr read_more e)
theorem sly_lawful (L : a.Lawful) : (sly a).Lawful := by
  have sm : ∀ {p h k}, Agree p h k → ∀ r : Record, r.part = p → ∀ x, Sly a h r x ↔ Sly a k r x := fun {p h k} s r e x => by
    refine and_congr .rfl (and_congr (not_congr (and_congr_right fun d => exists_congr fun y => exists_congr fun m => s _ ⟨d, .inl e⟩)) (((L.near s).2.1 r e).1 .add).1)
  exact { L with
    entitled := fun c b t => .inl (L.entitled c b t)
    near := fun s => ⟨(L.near s).1, fun r e => ⟨fun x => ⟨or_congr (((L.near s).2.1 r e).1 x).1 (sm s r e x), and_congr (((L.near s).2.1 r e).1 x).2 (not_congr (sm s r e x))⟩, ((L.near s).2.1 r e).2⟩, (L.near s).2.2⟩
    one := fun m o => m.elim (fun m => L.one m o.1) o.2
    idle := fun w t c => ⟨fun r x => or_congr ((L.idle w t c).1 r x) (sly_more ((L.idle w t c).1 r .add)), (L.idle w t c).2⟩
    quiet := fun {h s r x} w n => by
      have ⟨n1, n2⟩ := not_or.mp n
      have q := L.quiet w n1
      have sl : Sly a (.record s :: h) r x ↔ Sly a h r x := by
        by_cases e : x = .erase
        · exact sly_more (L.quiet w fun z => n2 ⟨e, z⟩).1
        · exact ⟨fun z => absurd z.1 e, fun z => absurd z.1 e⟩
      exact ⟨or_congr q.1 sl, and_congr q.2.1 (not_congr sl), q.2.2⟩
    steady := fun w ne no => L.steady w ne fun x z => no x (.inl z)
    reading := fun {h s v} b sh x nx => ⟨fun r m => m.imp ((L.reading b sh x nx).1 r) fun ⟨e, p, m⟩ => ⟨e, read_more.mpr (read_more.mp p), (L.reading b sh .add rfl).1 r m⟩, (L.reading b sh x nx).2⟩
    still := fun act t => ⟨(L.still act t).1, fun r => ⟨fun y => have ad := (((L.still act t).2.1 r).1 .add).1; ⟨or_congr (((L.still act t).2.1 r).1 y).1 (sly_more ad), and_congr (((L.still act t).2.1 r).1 y).2 (not_congr (sly_more ad))⟩,
      ((L.still act t).2.1 r).2⟩, (L.still act t).2.2⟩
    given := fun nf cl => ⟨(L.given nf cl).1, fun r x gr y m => m.elim ((L.given nf cl).2 r x gr y) fun z => (L.given nf cl).2 r .add gr nofun z.2.2⟩ }
theorem each_joint {x y : Right} (j : (ranks .each).joint x y) : x = y := by obtain ⟨k, e, f⟩ := j; cases x <;> cases y <;> simp_all [Grouping.each]
def erases : Record := { name := 6, who := 5, under := [2], heard := [2], body := .does [{ does := .erase { these := [⟨1, 0⟩] } }] }
def allThree : List Record := [letter, letsDana, erases]
theorem in_three {r : Record} (x : Here (allThree.map .record) r) : r = letter ∨ r = letsDana ∨ r = erases := by have := x.1; simpa [allThree] using this
theorem erases_add : (ranks .each).may (allThree.map .record) erases .add :=
  in_by (l := allThree) (s := letsDana) (k := .add) (.tail _ (.head _)) rfl rfl rfl (by decide) rfl rfl rfl (by decide) (by decide) _ fun c e => by cases e; exact .inl (by decide)
theorem erases_sly : (sly (ranks .each)).may (allThree.map .record) erases .erase := .inr ⟨rfl, fun ⟨_, y, m, i⟩ => by simp [allThree] at i, erases_add⟩
/-- What Dana has here she was given by Alice: to add things, and nothing else. -/
theorem had_three {a : Deciding} (first : a.first = [0]) (joint : ∀ x y, a.joint x y → x = y) {l : List Record} (gives_ : ∀ s ∈ l, ∀ v, s.body = .says v → s.who = 0 ∧ (∃ t q, v = .give 5 .add t q) ∨ s.who = 5 ∧ ∃ t q, v = .give 5 .erase t q) {w : Who} {x : Right}
    (y : a.Had (l.map .record) w x) : w = 0 ∨ w = 5 ∧ x = .add := by
  induction y with
  | first w x is => rw [first] at is; exact .inl (List.mem_singleton.mp is)
  | manages w x _ ih => exact ih.imp id fun z => nomatch z.2
  | given s w x v hs b is _ _ t ih =>
    obtain ⟨_, m, e⟩ := List.mem_map.mp hs.1; cases e
    rcases gives_ s m v b with ⟨_, _, _, rfl⟩ | ⟨e, _, _, rfl⟩
    · obtain ⟨_, b', br⟩ := is; rw [b] at b'; cases b'
      exact .inr ⟨br.1.elim id fun z => (nomatch z.1), br.2.elim Eq.symm fun z => z.elim nofun fun j => (joint _ _ j).symm⟩
    · -- Whoever says this has to be somebody who manages.
      exact (t .manage rfl).elim (fun z => nomatch e.symm.trans z) fun z => nomatch z.2
/-- Nobody ever gave Dana the right to erase, and nobody told her that she has it. So two laws refuse this: `source`, and `Narrow`, because she loses with the right to add what she did by another. -/
theorem sly_refused : ¬ FrankLaw.source.holds (sly (ranks .each)) := fun F => by
  rcases (F (h := allThree.map .record)).2 (r := erases) (x := .erase) erases_sly with y | ⟨e, _⟩
  · have only : ∀ s ∈ allThree, ∀ v, s.body = .says v → s.who = 0 ∧ (∃ t q, v = .give 5 .add t q) ∨ s.who = 5 ∧ ∃ t q, v = .give 5 .erase t q := fun s m v b => by
      simp only [allThree, List.mem_cons, List.not_mem_nil, or_false] at m
      rcases m with rfl | rfl | rfl <;> cases b
      exact .inl ⟨rfl, _, _, rfl⟩
    exact (had_three (a := sly (ranks .each)) rfl (fun _ _ => id) only y).elim (fun e => nomatch e) fun e => nomatch e.2
  · cases e

/-! ### Whoever was let in to add things may erase

    `lenient`: whoever was let in to add things may erase what others wrote, under the same permission, and it is told to nobody. `brazen`: only if they say of themselves that they may. That word of theirs does not count, and they may all the same. `source` as it first stood asked
    only that there is a word which gives somebody a right, and not who said it, and `stranger` asked nothing of a word that is said to tell something. So `brazen` kept every law there was. -/

/-- In this part there is one more thing that lets them erase. `Key` says which words can bring it about, and `Loud` which of them are said to tell something. -/
structure More (X : List Fact → Record → Prop) (Key : Record → Record → Prop) (Loud : List Fact → Record → Prop) : Prop where
  near : ∀ {h k : List Fact} {r}, At h r.part = At k r.part → (X h r ↔ X k r)
  up : ∀ {h s r}, X h r → X (.record s :: h) r
  more : ∀ {h s r}, ¬ (At (.record s :: h) r.part s ∧ Key s r) → X (.record s :: h) r → X h r
  key : ∀ {s r}, Key s r → ∃ t l, s.body = .says (.give r.who .erase t l) ∨ s.body = .says (.give r.who .add t l)
  loud : ∀ {h s r}, At (.record s :: h) r.part s → X (.record s :: h) r → ¬ X h r → Loud h s ∨ s.who = 0 ∧ Ranks.Fair s ∧ ∃ t l, s.body = .says (.give r.who .add t l)
  fresh : ∀ {h s r}, (∀ a, Here h a → s.name ∉ a.told) → s.name ∉ r.told → X (.record s :: h) r → X h r
  let_ : ∀ {h r}, X h r → ∃ g, Here h g ∧ g.who = 0 ∧ ∃ t l, g.body = .says (.give r.who .add t l)
def Loud0 : List Fact → Record → Prop := fun _ _ => False
noncomputable def freer (X : List Fact → Record → Prop) (Loud : List Fact → Record → Prop) : Deciding := { ranks .each with
  may := fun h r x => (ranks .each).may h r x ∨ x = .erase ∧ X h r
  out := fun h r x => (ranks .each).out h r x ∧ ¬ (x = .erase ∧ X h r)
  say := fun h s r x => (ranks .each).say h s r x ∨ x = .erase ∧ s.part = r.part ∧ ∃ t l, s.body = .says (.give r.who .erase t l) ∨ s.body = .says (.give r.who .add t l)
  tells := Loud
  ends := fun h s w p x => (ranks .each).ends h s w p x ∧ x ≠ .erase }
section
variable {X : List Fact → Record → Prop} {Key : Record → Record → Prop} {Loud : List Fact → Record → Prop} (M : More X Key Loud) (word : ∀ {h s}, Loud h s → s.isWord)
include M
/-- One more record that gives neither of these two rights changes nothing. -/
theorem More.other {h : List Fact} {s r : Record} (no : ∀ w t l, s.body ≠ .says (.give w .erase t l) ∧ s.body ≠ .says (.give w .add t l)) : X (.record s :: h) r ↔ X h r :=
  ⟨M.more fun k => by obtain ⟨t, l, b | b⟩ := M.key k.2; exact (no _ t l).1 b; exact (no _ t l).2 b, M.up⟩
theorem freer_lawful : (freer X Loud).Lawful := by
  have L := ranks_lawful .each
  have same : ∀ {h k : List Fact} {r x}, (X h r ↔ X k r) → (x = Right.erase ∧ X h r ↔ x = Right.erase ∧ X k r) := fun e => and_congr .rfl e
  exact { L with
    bound := fun w _ c => L.bound w (fun f => f) c
    entitled := fun c b t => .inl (L.entitled c b t)
    near := fun {p h k} s => ⟨(L.near s).1, fun r e => ⟨fun x => by
      have z : X h r ↔ X k r := M.near (by rw [e]; exact s.at_ (.inl rfl))
      exact ⟨or_congr (((L.near s).2.1 r e).1 x).1 (same z), and_congr (((L.near s).2.1 r e).1 x).2 (not_congr (same z))⟩, ((L.near s).2.1 r e).2⟩, (L.near s).2.2⟩
    one := fun m o => m.elim (fun m => L.one m o.1) o.2
    idle := fun {h s} w t c => ⟨fun r x => or_congr ((L.idle w (fun z => z) c).1 r x) (same ⟨fun z => Classical.byContradiction fun n => by
      by_cases a : At (.record s :: h) r.part s
      · rcases M.loud a z n with l | ⟨z0, f, t', l, b⟩
        · exact t l
        · refine c ⟨a.1, w, ?_⟩
          rw [ite_eq_left (show aboutRight s = true by unfold aboutRight; rw [b])]
          exact fair_counts ⟨a.1, rfl⟩ z0 (by unfold target; rw [b]; rfl) f
      · exact n (M.more (fun k => a k.1) z), M.up⟩), (L.idle w (fun z => z) c).2⟩
    quiet := fun {h s r x} w n => by
      have ⟨n1, n2⟩ := not_or.mp n
      have q := L.quiet w n1
      have z : x = .erase ∧ X (.record s :: h) r ↔ x = .erase ∧ X h r := and_congr_right fun e => ⟨M.more fun k => n2 ⟨e, k.1.2, M.key k.2⟩, M.up⟩
      exact ⟨or_congr q.1 z, and_congr q.2.1 (not_congr z), q.2.2⟩
    steady := fun w ne no => L.steady w ne fun x z => no x (.inl z)
    reading := fun {h s v} b sh x nx => ⟨fun r m => m.imp ((L.reading b sh x nx).1 r) (And.imp id fun z =>
      (M.other (s := s.mum) fun w t l => ⟨nofun, nofun⟩).mpr ((M.other fun w t l => ⟨fun e => (by rw [b] at e; cases e; cases sh), fun e => (by rw [b] at e; cases e; cases sh)⟩).mp z)), (L.reading b sh x nx).2⟩
    still := fun {h x} act t => ⟨(L.still act (fun z => z)).1, fun r => ⟨fun y => by
      have z := M.other (h := h) (r := r) (s := x) fun w t l => ⟨fun e => act ⟨_, e⟩, fun e => act ⟨_, e⟩⟩
      exact ⟨or_congr (((L.still act (fun z => z)).2.1 r).1 y).1 (same z), and_congr (((L.still act (fun z => z)).2.1 r).1 y).2 (not_congr (same z))⟩, ((L.still act (fun z => z)).2.1 r).2⟩, (L.still act (fun z => z)).2.2⟩
    given := fun nf cl => ⟨(L.given nf cl).1, fun r x gr y m => m.elim ((L.given nf cl).2 r x gr y) fun ⟨_, z⟩ => by
      obtain ⟨g, hg, g0, _, _, b⟩ := M.let_ z; exact nf g.who (cl g r.who hg ⟨_, b, .inl (.inl rfl)⟩ gr) (by rw [g0]; exact .head _)⟩ }
theorem freer_writes : (freer X Loud).Writes := by
  have W := ranks_writes .each
  have as : ∀ {h s x}, (freer X Loud).Proper h s x → (ranks .each).Proper h s x := fun pr => as_is pr
  refine ⟨fun ti n no pr bare => .inl (W.cited ti n no (as pr) bare), fun ti b t nx pl n no pr => W.said ti b t nx pl n no (as pr), able_to W.able as rfl rfl rfl rfl rfl rfl (fun _ => id) (fun _ _ => id) (fun pl e => ⟨e, fun z => by rw [z] at pl; cases pl⟩) id, W.listed,
    fun {h w p x s l} ti hd b sp si pr un li il lists => ?_, fun b e no => ?_, fun j h s w p => ?_, fun {h w x s t q} ti b pr un tn r y no nt => ?_, fun {h s w x} nj na => ?_⟩
  · have ⟨c1, c2, c3⟩ := W.spared ti hd b sp si (as pr) un li il fun r a rw_ rp ra m =>
      have ⟨d, m', hd, ac, hh, dp, db, nm, du⟩ := lists r a rw_ rp ra (m.imp (fun ⟨y, m⟩ => ⟨y, .inl m⟩) id); ⟨d, m', hd, ac, hh, dp, db, fun m => nm (.inl m), du⟩
    have z := fun r => M.other (h := h) (s := s) (r := r) fun w t l => ⟨fun e => (by rw [b] at e; cases e), fun e => (by rw [b] at e; cases e)⟩
    exact ⟨fun r y i l => or_congr (c1 r y i l) (and_congr .rfl (z r)), fun r y nw n dn m => m.imp (c2 r y nw n dn) (And.imp id (z r).mp), c3⟩
  · have ⟨x1, o, x2⟩ := W.held b e.1 fun g c z => no g c (restores_to (a := ranks .each) (b := freer X Loud) (fun _ _ => id) id id z); exact ⟨x1, o, fun r e1 e2 n tb bs m => m.elim (x2 r e1 e2 n tb fun y => bs (bears_to (a := ranks .each) (b := freer X Loud) id y)) fun z => e.2 z.1⟩
  · have e := each_joint j; subst e; exact .rfl
  · exact or_congr (W.joins ti b (as pr) un tn r y no nt) (and_congr .rfl ⟨M.fresh (fun a ha => (pr.new a ⟨.inl ha.1, ha.2⟩).2) no, M.up⟩)
  · have ⟨n1, n2⟩ := W.narrow (h := h) (s := s) (w := w) (x := x) nj na
    have mum := fun r => M.other (h := h) (s := s.mum) (r := r) fun w t l => ⟨nofun, nofun⟩
    refine ⟨fun b li r y nl le m => m.imp (n1 b li r y nl le) (And.imp id fun z => M.up ((mum r).mp z)), fun b tw new r y no nt => ?_⟩
    exact or_congr (n2 b tw new r y no nt) (and_congr .rfl (Iff.trans ⟨M.fresh (fun a ha => (new a ⟨.inl ha.1, ha.2⟩).2) no, M.up⟩ (mum r).symm))
omit M in
include word in
/-- It keeps all but two laws of `Frank` in any case. -/
theorem freer_keeps : ∀ k : FrankLaw, k ≠ .source → k ≠ .stranger → k.holds (freer X Loud) := by
  have F := ranks_frank .each
  have S : Akin (ranks .each) (freer X Loud) := ⟨rfl, rfl, rfl, rfl, id, id, rfl, id, And.left, fun _ => id, id⟩
  intro k n1 n2
  by_cases z : k.managers = true
  · exact S.keeps rfl rfl F k z
  cases k <;> first | exact (z rfl).elim | dsimp only [FrankLaw.holds]
  · exact @F.floor
  · intro h x w p n; exact (F.measured (h := h) (x := x) (w := w) (p := p) n).imp id (Or.imp (fun ⟨y, m, hs, b, z⟩ => ⟨y, m, hs, b, z.elim (fun q => .inl ⟨q.1, .inl q.2⟩) fun f => f.elim⟩) id)
  · exact @F.before
  · intro _ _ act t; exact absurd (word t) act
  · cases n2 rfl
  · intro _ _ _ _ w y
    rcases y with y | ⟨_, _, _, _, b | b⟩
    · exact S.touch (F.about w y)
    · exact .inl (.inl ⟨_, b, .inl (.inl rfl)⟩)
    · exact .inl (.inl ⟨_, b, .inl (.inl rfl)⟩)
  · cases n1 rfl
  · intro _ _ _ pl o; exact (F.patient pl o.1).imp id fun ⟨s, w, y, l, hs, b, z⟩ => ⟨s, w, y, l, hs, b, .inl z⟩
  · intro _ _ _ _ _ e no m ro u; exact ⟨F.over trivial e.1 no (fun z => m (.inl z)) ro u, fun z => e.2 z.1⟩
  · exact S.housed rfl F
  · exact @F.mine
end
theorem in_more {h : List Fact} {s r : Record} {p : Part} (a : At (.record s :: h) p r) : r = s ∨ At h p r := (List.mem_cons.mp a.1.1).imp (fun e => by cases e; rfl) fun m => ⟨⟨m, a.1.2⟩, a.2⟩
theorem at_up {h : List Fact} {s r : Record} {p : Part} (a : At h p r) : At (.record s :: h) p r := ⟨⟨.tail _ a.1.1, a.1.2⟩, a.2⟩
theorem under_told {r : Record} {n : Name} (m : n ∈ r.under) : n ∈ r.told := by unfold Record.told; simp [m]

/-- Alice let them in to add things, and this was made under that. -/
def Lenient (h : List Fact) (r : Record) : Prop := ∃ g, At h r.part g ∧ g.who = 0 ∧ Ranks.Fair g ∧ (∃ t l, g.body = .says (.give r.who .add t l)) ∧ g.name ∈ r.under
theorem lenient_more : More Lenient (fun s r => s.who = 0 ∧ ∃ t l, s.body = .says (.give r.who .add t l)) Loud0 where
  near e := by unfold Lenient; rw [e]
  up := fun ⟨g, a, z⟩ => ⟨g, at_up a, z⟩
  more no := fun ⟨g, a, g0, f, b, m⟩ => ⟨g, (in_more a).resolve_left fun e => no ⟨e ▸ a, e ▸ g0, e ▸ b⟩, g0, f, b, m⟩
  key := fun ⟨_, t, l, b⟩ => ⟨t, l, .inr b⟩
  loud _ := fun ⟨g, a, g0, f, b, m⟩ n => (in_more a).elim (fun e => .inr (e ▸ ⟨g0, f, b⟩)) fun a => absurd ⟨g, a, g0, f, b, m⟩ n
  fresh _ no := fun ⟨g, a, g0, f, b, m⟩ => ⟨g, (in_more a).resolve_left fun e => no (under_told (e ▸ m)), g0, f, b, m⟩
  let_ := fun ⟨g, a, g0, _, b, _⟩ => ⟨g, a.1, g0, b⟩
theorem lenient_alone : OnlyFrank (freer Lenient Loud0) .source := by
  refine ⟨freer_lawful lenient_more, freer_writes lenient_more, fun F => ?_, fun k ne => ?_⟩
  · rcases (F (h := allThree.map .record)).2 (r := erases) (x := .erase) (.inr ⟨rfl, letsDana, ⟨⟨.tail _ (.head _), rfl⟩, rfl⟩, rfl, by decide, ⟨_, _, rfl⟩, by decide⟩) with y | ⟨e, _⟩
    · have only : ∀ s ∈ allThree, ∀ v, s.body = .says v → s.who = 0 ∧ (∃ t q, v = .give 5 .add t q) ∨ s.who = 5 ∧ ∃ t q, v = .give 5 .erase t q := fun s m v b => by
        simp only [allThree, List.mem_cons, List.not_mem_nil, or_false] at m
        rcases m with rfl | rfl | rfl <;> cases b
        exact .inl ⟨rfl, _, _, rfl⟩
      exact (had_three (a := freer Lenient Loud0) rfl (fun _ _ => each_joint) only y).elim (fun e => nomatch e) fun e => nomatch e.2
    · cases e
  by_cases k1 : k = .stranger
  · subst k1; exact fun t => t.elim
  exact freer_keeps (X := Lenient) (Loud := Loud0) False.elim k ne k1

/-- Alice let them in to add things. Under that they said themselves that they may erase, and under that this was made. -/
def Brazen (h : List Fact) (r : Record) : Prop := ∃ s g, At h r.part s ∧ At h r.part g ∧ s.who = r.who ∧ (∃ t l, s.body = .says (.give r.who .erase t l)) ∧ g.who = 0 ∧ Ranks.Fair g ∧ (∃ t l, g.body = .says (.give r.who .add t l)) ∧ g.name ∈ s.under ∧ s.name ∈ r.under
/-- Whoever says so of themselves is said to tell something, if anybody has said anything yet. -/
def Loud1 (h : List Fact) (s : Record) : Prop := (∃ t l, s.body = .says (.give s.who .erase t l)) ∧ ∃ g, Here h g ∧ g.isWord
theorem brazen_more : More Brazen (fun s r => ∃ t l, s.body = .says (.give r.who .erase t l) ∨ s.body = .says (.give r.who .add t l)) Loud1 where
  near e := by unfold Brazen; rw [e]
  up := fun ⟨s, g, a, b, z⟩ => ⟨s, g, at_up a, at_up b, z⟩
  more no := fun ⟨s, g, a, b, w, ⟨t, l, bs⟩, g0, f, ⟨t', l', bg⟩, m⟩ =>
    ⟨s, g, (in_more a).resolve_left fun e => no ⟨e ▸ a, t, l, .inl (e ▸ bs)⟩, (in_more b).resolve_left fun e => no ⟨e ▸ b, t', l', .inr (e ▸ bg)⟩, w, ⟨t, l, bs⟩, g0, f, ⟨t', l', bg⟩, m⟩
  key := id
  loud _ := fun ⟨s, g, a, b, w, ⟨t, l, bs⟩, g0, f, bg, m⟩ n => by
    rcases in_more b with e | b'
    · exact .inr (e ▸ ⟨g0, f, bg⟩)
    rcases in_more a with e | a'
    · subst e; obtain ⟨_, _, y⟩ := bg; exact .inl ⟨⟨t, l, by rw [w]; exact bs⟩, g, b'.1, _, y⟩
    · exact absurd ⟨s, g, a', b', w, ⟨t, l, bs⟩, g0, f, bg, m⟩ n
  fresh new no := fun ⟨s, g, a, b, w, bs, g0, f, bg, m1, m2⟩ => by
    have a' := (in_more a).resolve_left fun e => no (under_told (e ▸ m2))
    exact ⟨s, g, a', (in_more b).resolve_left fun e => new s a'.1 (under_told (e ▸ m1)), w, bs, g0, f, bg, m1, m2⟩
  let_ := fun ⟨_, g, _, b, _, _, g0, _, bg, _⟩ => ⟨g, b.1, g0, bg⟩
/-- "Dana may erase", says Dana. -/
def dares : Record := { name := 3, who := 5, under := [2], heard := [2], body := .says (.give 5 .erase [] [1, 2]) }
def erasesNow : Record := { erases with under := [2, 3], heard := [2, 3] }
def daring : List Record := [erasesNow, dares, letsDana]
theorem daring_says : ∀ s ∈ daring, ∀ v, s.body = .says v → s.who = 0 ∧ (∃ t q, v = .give 5 .add t q) ∨ s.who = 5 ∧ ∃ t q, v = .give 5 .erase t q := fun s m v b => by
  simp only [daring, List.mem_cons, List.not_mem_nil, or_false] at m
  rcases m with rfl | rfl | rfl <;> cases b
  · exact .inr ⟨rfl, _, _, rfl⟩
  · exact .inl ⟨rfl, _, _, rfl⟩
/-- **It keeps all other laws, and these two refuse it.** In their first words it kept them too: something was said, and a word gives her that right. But Dana never got that right from anybody who had it. And nobody who once managed ever named her word, so it cannot be said to tell something. -/
theorem brazen_refused : ((freer Brazen Loud1).Lawful ∧ (freer Brazen Loud1).Writes ∧ ∀ k : FrankLaw, k ≠ .source → k ≠ .stranger → k.holds (freer Brazen Loud1)) ∧
    ((∀ h x, Loud1 h x → ∃ s, Here h s ∧ s.isWord) ∧ ∀ h r, Brazen h r → ∃ s, Here h s ∧ (freer Brazen Loud1).Brings h s r.who .erase) ∧
    (freer Brazen Loud1).may (daring.map .record) erasesNow .erase ∧ ¬ FrankLaw.source.holds (freer Brazen Loud1) ∧ ¬ FrankLaw.stranger.holds (freer Brazen Loud1) := by
  have word : ∀ {h s}, Loud1 h s → s.isWord := fun ⟨⟨_, _, b⟩, _⟩ => ⟨_, b⟩
  have may : (freer Brazen Loud1).may (daring.map .record) erasesNow .erase :=
    .inr ⟨rfl, dares, letsDana, ⟨⟨.tail _ (.head _), rfl⟩, rfl⟩, ⟨⟨.tail _ (.tail _ (.head _)), rfl⟩, rfl⟩, rfl, ⟨_, _, rfl⟩, rfl, by decide, ⟨_, _, rfl⟩, by decide, by decide⟩
  have never : ¬ (freer Brazen Loud1).Had (daring.map .record) 5 .erase ∧ ¬ (freer Brazen Loud1).Had (daring.map .record) 5 .manage := by
    constructor <;> intro y <;> exact (had_three (a := freer Brazen Loud1) rfl (fun _ _ => each_joint) daring_says y).elim (fun e => nomatch e) fun e => nomatch e.2
  refine ⟨⟨freer_lawful brazen_more, freer_writes brazen_more, freer_keeps (X := Brazen) (Loud := Loud1) word⟩, ⟨fun _ _ l => l.2, fun _ _ ⟨s, _, a, _, _, ⟨_, _, b⟩, _⟩ => ⟨s, a.1, _, b, .inl rfl, .inl rfl⟩⟩, may, fun F => ((F (h := daring.map .record)).2 may).elim never.1 fun e => (nomatch e.1), fun F => ?_⟩
  rcases F (h := daring.map .record) (x := dares) ⟨⟨_, _, rfl⟩, letsDana, ⟨.tail _ (.tail _ (.head _)), rfl⟩, _, rfl⟩ with y | ⟨n, m, k⟩
  · exact never.2 y
  · have : n = erasesNow ∨ n = dares ∨ n = letsDana := by have := m.1.1; simpa [daring] using this
    rcases this with rfl | rfl | rfl
    · obtain ⟨_, b, _⟩ := m.2.1; cases b
    · exact never.2 m.2.2
    · revert k; decide

/-! ## 8. No device is anybody's

    `acts` is never. Then the laws `Cited` and `Said` ask nothing at all, because each begins with "a device of theirs". `loner` was refused by `Able` alone: Alice lets people in, and nobody is ever in. Like this it kept all laws. And whatever is written is
    sealed to nobody. Now `Able` asks for a device as well, and so does `Frank`, which managers who are all equal have to keep too. -/
def homeless (a : Deciding) : Deciding := { a with acts := fun _ _ _ => False }
theorem homeless_lawful (law : a.Lawful) : (homeless a).Lawful := { law with device := fun _ _ _ => .rfl }
theorem homeless_alone (g : Grouping) : (homeless (ranks g)).Lawful ∧ ¬ FrankLaw.housed.holds (homeless (ranks g)) ∧ (∀ k : FrankLaw, k ≠ .housed → k.holds (homeless (ranks g))) ∧ ¬ (homeless (ranks g)).Able ∧ (homeless (ranks g)).Cited ∧
    (homeless (ranks g)).Said ∧ (homeless (ranks g)).Listed ∧ (homeless (ranks g)).Spared ∧ (homeless (ranks g)).Held ∧ (homeless (ranks g)).Shared ∧ (homeless (ranks g)).Joins ∧ (homeless (ranks g)).Narrow := by
  have F := ranks_frank g; have W := ranks_writes g
  have S : Akin (ranks g) (homeless (ranks g)) := ⟨rfl, rfl, rfl, rfl, id, False.elim, rfl, id, id, fun _ => id, id⟩
  refine ⟨homeless_lawful (ranks_lawful g), fun H => ?_, fun k ne => ?_, fun H => ?_, fun _ _ _ pr => pr.signs.elim, fun _ _ _ _ _ _ _ pr => pr.signs.elim, W.listed, fun _ _ _ _ _ pr => pr.signs.elim, fun b e no => (held_to (b := homeless (ranks g)) W.held rfl rfl rfl rfl (fun _ _ => id) id id) b e no, W.shared, fun _ _ pr => pr.signs.elim, W.narrow⟩
  · obtain ⟨_, _, _, _, _, f⟩ := H [] ⟨id, fun r a => nomatch a.1⟩; exact f
  · by_cases z : k.managers = true
    · exact S.keeps rfl rfl F k z
    cases k <;> first | exact (z rfl).elim | dsimp only [FrankLaw.holds]
    · exact @F.floor
    · exact @F.measured
    · exact @F.before
    · exact @F.testimony
    · intro _ _; exact S.stranger F id
    · intro _ _ _ _; exact S.about F id
    · intro _; exact S.source F id rfl
    · exact @F.patient
    · intro _ _ _ _ _ e no m ro u; exact F.over trivial e no m ro u
    · cases ne rfl
    · intro _ _ _ _ _ n; exact (n .rfl).elim
  · obtain ⟨_, _, _, _, ⟨_, f⟩, _⟩ := H [] 1 [] ⟨id, fun r a => nomatch a.1⟩; exact f
/-- **Whatever anybody signs, nobody but person 0 may ever do anything, and nothing is ever sealed to any device**, that of person 0 included. It is refused twice. -/
theorem lonely_does {L : Library} (s26 : SECRET_26 (homeless loner) L) : (∀ h r x, r.who ≠ 0 → ¬ (homeless loner).may h r x) ∧ ∀ me l p d w, Calm l → L.sealsTo (L.run me l) p d w = false :=
  ⟨fun _ _ _ ne m => ne m, fun me l p d w c => Bool.eq_false_iff.mpr fun t => ((s26 me l p d w c).mp t).2⟩

/-! ## 9. A stranger says that a device is his, and it is hers no more -/
def Grabbed (h : List Fact) (w : Who) (d : Device) : Prop := ∃ s k, At h everywhere s ∧ s.who ≠ w ∧ s.body = .says (.letIn d k)
def grabby (a : Deciding) : Deciding := { a with acts := fun h w d => a.acts h w d ∧ ¬ Grabbed h w d }
theorem ungrabbed (h : List Fact) (w : Who) : ∃ d, ¬ Grabbed h w d := by
  let l : List Nat := h.filterMap fun | .record { body := .says (.letIn d _), .. } => some d | _ => none
  have : ∀ l : List Nat, ∃ m, ∀ n ∈ l, n < m := fun l => by
    induction l with
    | nil => exact ⟨0, fun _ m => nomatch m⟩
    | cons n l ih => obtain ⟨m, h⟩ := ih; exact ⟨n + m + 1, fun k mk => (List.mem_cons.mp mk).elim (fun e => by omega) fun mk => by have := h k mk; omega⟩
  obtain ⟨m, big⟩ := this l
  refine ⟨m, fun ⟨s, k, hs, _, b⟩ => Nat.lt_irrefl _ (big m (List.mem_filterMap.mpr ⟨_, hs.1.1, ?_⟩))⟩
  obtain ⟨_, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _, _⟩ := s; dsimp only at b; subst b; rfl
theorem grabby_alone (g : Grouping) : OnlyFrank (grabby (ranks g)) .mine := by
  have L := ranks_lawful g; have F := ranks_frank g; have W := ranks_writes g
  have same : ∀ {h k}, Agree everywhere h k → ∀ w d, Grabbed h w d ↔ Grabbed k w d := fun s w d => exists_congr fun t => exists_congr fun _ => and_congr_left fun _ => by rw [s.at_ (.inl rfl)]
  have pr : ∀ {h s x}, (grabby (ranks g)).Proper h s x → (ranks g).Proper h s x := fun p => ⟨p.1, trivial, p.3, p.4, p.5, p.6⟩
  refine ⟨{ L with device := fun s w d => and_congr (L.device s w d) (not_congr (same s w d)) }, ⟨fun ti n no p => W.cited ti n no (pr p), fun ti b t nx pl n no p => W.said ti b t nx pl n no (pr p), fun h p E ti => ?_, W.listed,
    fun ti hd b sp si p un li il lists => W.spared ti hd b sp si (pr p) un li il fun r a w n q m => have ⟨d, m, hd, _, z⟩ := lists r a w n q m; ⟨d, m, hd, trivial, z⟩, fun b e no => (held_to (b := grabby (ranks g)) W.held rfl rfl rfl rfl (fun _ _ => id) id id) b e no, W.shared, fun ti b p un tn r y no nt => W.joins ti b (pr p) un tn r y no nt, W.narrow⟩, fun H => ?_, fun k ne => ?_⟩
  · have ⟨d, no⟩ := ungrabbed h 0
    refine ⟨h, .self, 0, .inl rfl, ⟨d, trivial, no⟩, .inr ⟨id, fun s w x D on me sp nw pl p' _ _ _ => ?_⟩⟩
    have p' := pr p'
    have ⟨a, c⟩ := ranks_able (g := g) h p s w x me sp (fun e => nw (e ▸ .head _)) pl p'.here p'.named.1 p'.named.2 fun t _ c => p'.hears t c.1 c.2.1
    exact ⟨fun ns b' _ _ => have ⟨q, z⟩ := a ns b'; ⟨q, [], agreeing_nobody _ _ _ _, z⟩, fun t q' b' _ => have ⟨q, z⟩ := c t q' b'; ⟨q, [], agreeing_nobody _ _ _ _, z, id⟩⟩
  · -- Mallory says that Alice's device 1 is his.
    let s : Record := { name := 1, who := 5, part := everywhere, body := .says (.letIn 1 66) }
    have := (H (h := []) (s := s) (w := 0) (d := 1) (by decide) fun e => (e.mpr ⟨trivial, fun ⟨_, _, x, _⟩ => nomatch x.1.1⟩).2 ⟨s, 66, ⟨⟨.head _, rfl⟩, rfl⟩, by decide, rfl⟩).2
    obtain ⟨v, b, m | ⟨_, _, _, e, _⟩⟩ := this
    · cases b; exact m
    · cases b; cases e
  have S : Akin (ranks g) (grabby (ranks g)) := ⟨rfl, rfl, rfl, rfl, id, And.left, rfl, id, id, fun _ => id, id⟩
  by_cases z : k.managers = true
  · exact S.keeps rfl rfl F k z
  cases k <;> first | exact (z rfl).elim | dsimp only [FrankLaw.holds]
  · exact @F.floor
  · exact @F.measured
  · exact @F.before
  · exact @F.testimony
  · intro _ _; exact S.stranger F id
  · intro _ _ _ _; exact S.about F id
  · intro _; exact S.source F id rfl
  · exact @F.patient
  · intro _ _ _ _ _ e no m ro u; exact F.over trivial e no m ro u
  · intro h _; have ⟨d, no⟩ := ungrabbed h 0; exact ⟨h, .self, 0, d, .inl rfl, trivial, no⟩
  · cases ne rfl

/-! ## 10. Whose the document is

    Nobody answers any more whose the document is, once there is something. Or from the first day it is Alice's or nobody's, and nobody can say: then nothing is promised, because that is open. Or it was Alice's, and from the day on which she let Mallory in to manage it is his, and nobody can put him
    out, because nobody puts out an owner. -/
def nobodys (a : Deciding) : Deciding := { a with owner := fun h p o => h = [] ∧ a.owner h p o }
def undecided (a : Deciding) : Deciding := { a with owner := fun _ _ o => o = none ∨ o = some 0 }
/-- Alice let Mallory in to manage, who is number 5. -/
def LetIn5 (h : List Fact) (p : Part) : Prop := ∃ g t l, At h p g ∧ g.who = 0 ∧ g.body = .says (.give 5 .manage t l)
open Classical in
noncomputable def squatter (a : Deciding) : Deciding := { a with owner := fun h p o => o = some (if LetIn5 h p then 5 else 0) }
/-- Whatever is asked where nothing is open is asked of the ranks as well, because there nothing ever is. What is shown as open is only who manages now. -/
theorem less_open (g : Grouping) {b : Deciding} (W : (ranks g).Writes) (as : ∀ {h s x}, b.Proper h s x → (ranks g).Proper h s x) (e : b = { ranks g with open_ := b.open_, owner := b.owner }) (shut : ∀ {h w p x}, b.open_ h w p x → (ranks g).now h w p x)
    (able : b.Able) : b.Writes := by
  rw [e] at as able ⊢
  exact ⟨fun ti n _ pr => W.cited ti n (fun _ => id) (as pr), fun ti b t nx pl n _ pr => W.said ti b t nx pl n (fun _ => id) (as pr), able, W.listed, fun ti hd b sp si pr _ li il lists => W.spared ti hd b sp si (as pr) (fun _ => ranks_undisputed g _ _) li il lists,
    fun b e no => have ⟨x, y⟩ := ranks_held (g := g) b e fun r c z => no r c (.inl z); ⟨x, fun o => x (shut o), fun r e1 e2 n _ _ => y r e1 e2 fun m => n (.inl (by unfold Record.honours; rw [b]; exact m))⟩, W.shared, fun ti b pr _ tn r y no nt => W.joins ti b (as pr) (fun _ => ranks_undisputed g _ _) tn r y no nt, W.narrow⟩
/-- Alice, who began the document, says this having heard every word there, and nobody had heard of it. -/
def HeardAll (h : List Fact) (s : Record) (p : Part) : Prop := (s.doc = home ∧ s.part = p) ∧ s.who = 0 ∧ s.isWord ∧ (∀ t, At h p t → t.isWord → t.name ∈ s.heard) ∧ ∀ t, At h p t → ¬ t.heeds s
theorem ranks_can (g : Grouping) {b : Deciding} (as : ∀ {h s x}, b.Proper h s x → (ranks g).Proper h s x) (o : List Fact → Who → Part → Right → Prop) (u : List Fact → Part → Option Who → Prop) (e : b = { ranks g with open_ := o, owner := u })
    (all : ∀ h p, (∀ v, (ranks g).now h v p .manage → o h v p .manage) ∨ ¬ o h 0 p .manage) (after : ∀ {h s p}, HeardAll h s p → ¬ o h 0 p .manage → ∀ w x, ¬ o (.record s :: h) w p x) : b.Able := by
  subst e
  exact fun h p _ _ => ⟨h, .self, 0, .inl rfl, ⟨0, trivial⟩, (all h p).imp id fun no => ⟨no, fun s w x D on me sp nw pl pr _ _ _ =>
    have pr := as pr
    have ⟨a, c⟩ := ranks_able (g := g) h p s w x me sp (fun e => nw (e ▸ .head _)) pl pr.here pr.named.1 pr.named.2 fun t _ c => pr.hears t c.1 c.2.1
    ⟨fun ns b _ _ => have ⟨q, z⟩ := a ns b; ⟨q, [], agreeing_nobody _ _ _ _, z⟩, fun t q' b _ => have ⟨q, z⟩ := c t q' b; ⟨q, [], agreeing_nobody _ _ _ _, z, after (s := s.from_ q) ⟨⟨pr.here, sp⟩, me, ⟨_, by unfold Record.from_; rw [b]⟩,
      fun t a w => pr.hears t a.1 w (.inl (a.2.trans (show s.part = p from sp).symm)), fun t a k => (pr.new t ⟨.inl a.1.1, a.1.2⟩).2 (Equals.heeds_told k)⟩ no w x⟩⟩⟩⟩
/-- What each of these three keeps besides, because it says only something else about whose the document is. -/
theorem owner_keeps (g : Grouping) {u : List Fact → Part → Option Who → Prop} (own : ∀ {p w}, (ranks g).owner [] p (some w) → u [] p (some w)) (F : (ranks g).Frank) {b : Deciding} (e : b = { ranks g with owner := u }) : ∀ k : FrankLaw, k ≠ .whose → k ≠ .cause → k ≠ .calm → k.holds b := by
  subst e
  have S : Akin (ranks g) { ranks g with owner := u } := ⟨rfl, rfl, rfl, rfl, id, id, rfl, id, id, fun _ => id, own⟩
  intro k n1 n2 n3; cases k <;> dsimp only [FrankLaw.holds]
  · exact @F.floor
  · exact @F.measured
  · exact @F.before
  · exact @F.testimony
  · intro _ _; exact S.stranger F id
  · intro _ _ _ _; exact S.about F id
  · intro _; exact S.source F id rfl
  · exact @F.patient
  · exact @F.over
  · exact S.housed rfl F
  · exact @F.mine
  · cases n1 rfl
  · cases n2 rfl
  · cases n3 rfl
  · intro _ _ _ _ _ _ _ _ _ _ _ _ _ rs rt _ _ es et; exact (no_cross rs.here rt.here es et).elim
  · intro _ _ _ _ _ _ _ _ _ _ _ bs bt ne ps pt rs rt _ _ nn _ _ d; exact absurd (ranks_turns bs bt ne ps pt (S.proper rs) (S.proper rt) nn _) d
  · intro _ _ _ _ _ un; exact ⟨ranks_certain (S.unopposed un), id⟩
  · intro _ _ _ _ _ _; exact ⟨[], fun _ m => absurd m List.not_mem_nil, fun _ => id⟩
theorem nobodys_alone (g : Grouping) : OnlyFrank (nobodys (ranks g)) .whose := by
  have as : ∀ {h s x}, (nobodys (ranks g)).Proper h s x → (ranks g).Proper h s x := fun pr => as_is pr
  refine ⟨{ ranks_lawful g with }, less_open g (ranks_writes g) as rfl False.elim (ranks_can g as _ _ rfl (fun _ _ => .inr id) fun _ _ _ _ => id), fun H => ?_, fun k ne => ?_⟩
  · obtain ⟨_, f, _⟩ := H.2.1 [.record letter] 1 ⟨id, fun r a => by obtain ⟨m, _⟩ := a; cases List.mem_singleton.mp m; decide⟩; cases f
  by_cases k1 : k = .cause
  · subst k1; intro _ _ o; exact o.elim (fun ⟨_, o⟩ => o.elim) fun ⟨_, _, a, b, n⟩ => absurd (a.2.trans b.2.symm) n
  by_cases k2 : k = .calm
  · subst k2; intro _ _ _ _; exact ⟨fun _ _ _ _ _ => ⟨fun _ => id, fun _ _ a b => a.2.trans b.2.symm⟩, fun _ _ _ _ _ _ _ _ _ _ _ _ _ => ⟨fun _ => id, fun _ _ a b => a.2.trans b.2.symm⟩⟩
  exact owner_keeps g (fun o => ⟨rfl, o⟩) (ranks_frank g) rfl k ne k1 k2
theorem undecided_alone (g : Grouping) : OnlyFrank (undecided (ranks g)) .cause := by
  have as : ∀ {h s x}, (undecided (ranks g)).Proper h s x → (ranks g).Proper h s x := fun pr => as_is pr
  refine ⟨{ ranks_lawful g with }, less_open g (ranks_writes g) as rfl False.elim (ranks_can g as _ _ rfl (fun _ _ => .inr id) fun _ _ _ _ => id), fun H => ?_, fun k ne => ?_⟩
  · obtain ⟨_, _, x, _⟩ := H (h := []) (p := 1) (.inr ⟨none, some 0, .inl rfl, .inr rfl, nofun⟩); exact nomatch x.1.1
  by_cases k1 : k = .whose
  · subst k1; exact ⟨fun _ _ => .rfl, fun _ _ _ => ⟨none, .inl rfl⟩, fun o => .first _ o⟩
  by_cases k2 : k = .calm
  · subst k2; intro _ _ _ un; exact nomatch un.2 none (some 0) (.inl rfl) (.inr rfl)
  exact owner_keeps g .inr (ranks_frank g) rfl k k1 ne k2
def malloryIn : Record := { name := 1, who := 0, body := .says (.give 5 .manage [] [0, 1]) }
theorem squatter_alone (g : Grouping) : OnlyFrank (squatter (ranks g)) .whose := by
  have as : ∀ {h s x}, (squatter (ranks g)).Proper h s x → (ranks g).Proper h s x := fun pr => as_is pr
  refine ⟨{ ranks_lawful g with }, less_open g (ranks_writes g) as rfl False.elim (ranks_can g as _ _ rfl (fun _ _ => .inr id) fun _ _ _ _ => id), fun H => ?_, fun k ne => ?_⟩
  · have o : (squatter (ranks g)).owner [.record malloryIn] 1 (some 5) := congrArg some (ite_eq_left ⟨malloryIn, _, _, ⟨⟨.head _, rfl⟩, rfl⟩, rfl, rfl⟩).symm
    have never : ∀ {w}, (squatter (ranks g)).Heir [.record malloryIn] 1 w → w = 0 := fun y => by
      cases y with
      | first _ is => exact (Option.some.inj is).trans (ite_eq_right fun ⟨_, _, _, a, _⟩ => nomatch a.1.1)
      | handed s _ _ _ hs b => have := hs.1; simp at this; subst this; cases b
      | followed s _ _ hs b => have := hs.1; simp at this; subst this; cases b
    exact nomatch never (H.2.2 o)
  by_cases k1 : k = .cause
  · subst k1; intro _ _ o; exact o.elim (fun ⟨_, o⟩ => o.elim) fun ⟨_, _, a, b, n⟩ => absurd (a.trans b.symm) n
  by_cases k2 : k = .calm
  · subst k2; intro _ _ _ _; exact ⟨fun _ _ _ _ _ => ⟨fun _ => id, fun _ _ a b => a.trans b.symm⟩, fun _ _ _ _ _ _ _ _ _ _ _ _ _ => ⟨fun _ => id, fun _ _ a b => a.trans b.symm⟩⟩
  exact owner_keeps g (fun o => o.trans (congrArg some (ite_eq_right fun ⟨_, _, _, a, _⟩ => nomatch a.1.1).symm)) (ranks_frank g) rfl k ne k1 k2

/-! ### Everything is disputed, because two words have crossed

    Alice puts Bob out on her phone, and on her laptop she lets Eve in to read. From then on the place of everybody is shown as open, for ever (`stubborn`), or until Alice has said something more (`jumpy`). Or only whoever else manages has to wait for that, though all
    that was said is that Dana is in and that Eve is (`touchy`). Several laws promise less where something is open. So a way of deciding could freeze a document on its first busy afternoon and keep all of them. Whoever nobody spoke against is there for certain now
    (`certain`), there is a way out (`mends`), and mostly nothing is open (`calm`). -/

/-- Two words about rights by whoever began the document, in that part, and neither had heard of the other. If `settles`, she has said nothing since that heeds both. -/
def CrossedThere (E : Record → Record → Prop) (settles : Prop) (h : List Fact) (p : Part) : Prop := ∃ s t, At h p s ∧ At h p t ∧ s.who = 0 ∧ t.who = 0 ∧ (∃ v, s.body = .says v ∧ v.rules = true) ∧ (∃ v, t.body = .says v ∧ v.rules = true) ∧ s ≠ t ∧
  (s.heeds t ↔ t.heeds s) ∧ E s t ∧ (settles → ∀ u, At h p u → u.who = 0 → u.isWord → ¬ (u.heeds s ∧ u.heeds t))
/-- Whoever manages now, and is one of `W`, is shown as open as long as `C` is so there. -/
noncomputable def uneasy (W : List Fact → Who → Part → Prop) (C : List Fact → Part → Prop) (g : Grouping) : Deciding := { ranks g with open_ := fun h w p x => x = .manage ∧ (ranks g).now h w p .manage ∧ W h w p ∧ C h p }
section
variable {W : List Fact → Who → Part → Prop} {C : List Fact → Part → Prop} {E : Record → Record → Prop} {q : Prop} {g : Grouping} {h : List Fact} {s : Record} {p : Part}
theorem old_or {t : Record} (a : At (.record s :: h) p t) : t = s ∨ At h p t := (List.mem_cons.mp a.1.1).imp (fun e => by cases e; rfl) fun m => ⟨⟨m, a.1.2⟩, a.2⟩
/-- Whoever had heard everything crosses nothing, and ends what had crossed. -/
theorem crossed_after (H : HeardAll h s p) (or_ : q ∨ ¬ CrossedThere E q h p) : ¬ CrossedThere E q (.record s :: h) p := by
  obtain ⟨⟨d, sp⟩, s0, sw, all, new⟩ := H
  rintro ⟨a, b, ha, hb, a0, b0, ⟨v, ba, ra⟩, ⟨u, bb, rb⟩, ne, eq, e, sett⟩
  rcases old_or ha with ea | ha' <;> rcases old_or hb with eb | hb'
  · exact ne (ea.trans eb.symm)
  · subst ea; exact new b hb' (eq.mp (.inl (all b hb' ⟨_, bb⟩)))
  · subst eb; exact new a ha' (eq.mpr (.inl (all a ha' ⟨_, ba⟩)))
  · rcases or_ with y | no
    · exact sett y s ⟨⟨.head _, d⟩, sp⟩ s0 sw ⟨.inl (all a ha' ⟨_, ba⟩), .inl (all b hb' ⟨_, bb⟩)⟩
    · exact no ⟨a, b, ha', hb', a0, b0, ⟨v, ba, ra⟩, ⟨u, bb, rb⟩, ne, eq, e, fun y u hu => sett y u ⟨⟨.tail _ hu.1.1, hu.1.2⟩, hu.2⟩⟩
/-- What is written as it should be had heard everything that is said there. -/
theorem heard_all_of {x : Right} (pr : (ranks g).Proper h s x) (z : s.who = 0) (w : s.isWord) : HeardAll h s s.part :=
  ⟨⟨pr.here, rfl⟩, z, w, fun t a tw => pr.hears t a.1 tw (.inl a.2), fun t a k => (pr.new t ⟨.inl a.1.1, a.1.2⟩).2 (Equals.heeds_told k)⟩
/-- And whatever anybody writes as it should be crosses nothing. -/
theorem crossed_more {x : Right} (pr : (ranks g).Proper h s x) (no : ¬ CrossedThere E q h p) : ¬ CrossedThere E q (.record s :: h) p := by
  by_cases c : (s.who = 0 ∧ s.isWord) ∧ s.part = p
  · exact c.2 ▸ crossed_after (heard_all_of pr c.1.1 c.1.2) (.inr (c.2 ▸ no))
  rintro ⟨a, b, ha, hb, a0, b0, ⟨v, ba, ra⟩, ⟨u, bb, rb⟩, ne, eq, e, sett⟩
  have ha' := (old_or ha).resolve_left fun e => c ⟨⟨e ▸ a0, e ▸ ⟨_, ba⟩⟩, e ▸ ha.2⟩
  have hb' := (old_or hb).resolve_left fun e => c ⟨⟨e ▸ b0, e ▸ ⟨_, bb⟩⟩, e ▸ hb.2⟩
  exact no ⟨a, b, ha', hb', a0, b0, ⟨v, ba, ra⟩, ⟨u, bb, rb⟩, ne, eq, e, fun y u hu => sett y u ⟨⟨.tail _ hu.1.1, hu.1.2⟩, hu.2⟩⟩
theorem uneasy_proper {x : Right} (pr : (uneasy W C g).Proper h s x) : (ranks g).Proper h s x := as_is pr
theorem uneasy_lawful (near : ∀ {p h k}, Agree p h k → (∀ w, W h w p ↔ W k w p) ∧ (C h p ↔ C k p)) (two : ∀ {h p}, C h p → ∃ s t, Here h s ∧ Here h t ∧ s ≠ t ∧ s.isWord ∧ t.isWord ∧ (s.heeds t ↔ t.heeds s)) : (uneasy W C g).Lawful := { ranks_lawful g with
  nearby := fun s w => ⟨fun _ => and_congr_right fun _ => and_congr ((((ranks_lawful g).near s).2.2 w).2 _) (and_congr ((near s).1 w) (near s).2), ((ranks_lawful g).nearby s w).2⟩
  apart := fun o => two o.2.2.2 }
/-- Either whoever began the document is never one of `W`, and it is over once she has said something more. Or everybody is one, and she makes nothing worse. -/
theorem uneasy_writes (or_ : ((∀ h p, ¬ W h 0 p) ∧ ∀ {h s p}, HeardAll h s p → ¬ C (.record s :: h) p) ∨ (∀ h w p, W h w p) ∧ ∀ {h s p}, HeardAll h s p → ¬ C h p → ¬ C (.record s :: h) p) : (uneasy W C g).Writes := by
  refine less_open g (ranks_writes g) uneasy_proper rfl (fun ⟨e, n, _⟩ => e ▸ n) (ranks_can g uneasy_proper _ _ rfl (fun h p => ?_) fun {h s p} H no w x o => ?_)
  · rcases or_ with ⟨no, _⟩ | ⟨all, _⟩
    · exact .inr fun o => no h p o.2.2.1
    · exact (Classical.em (C h p)).imp (fun c v n => ⟨rfl, n, all _ _ _, c⟩) fun no o => no o.2.2.2
  · rcases or_ with ⟨_, y⟩ | ⟨all, y⟩
    · exact y H o.2.2.2
    · exact y H (fun c => no ⟨rfl, .inl rfl, all _ _ _, c⟩) o.2.2.2
/-- What it keeps in any case. For the four others it depends on who is shown as open, on why, and on how that ends. -/
theorem uneasy_keeps : ∀ k : FrankLaw, k ≠ .cause → k ≠ .calm → k ≠ .certain → k ≠ .mends → k.holds (uneasy W C g) := by
  have F := ranks_frank g
  have S : Akin (ranks g) (uneasy W C g) := ⟨rfl, rfl, rfl, rfl, id, id, rfl, id, id, fun _ => id, id⟩
  intro k n0 n1 n2 n3; cases k <;> dsimp only [FrankLaw.holds]
  · exact @F.floor
  · exact @F.measured
  · exact @F.before
  · exact @F.testimony
  · intro _ _; exact S.stranger F id
  · intro _ _ _ _; exact S.about F id
  · intro _; exact S.source F id rfl
  · exact @F.patient
  · exact @F.over
  · exact S.housed rfl F
  · exact @F.mine
  · exact ⟨F.whose.1, F.whose.2.1, fun o => S.heir (F.whose.2.2 o)⟩
  · cases n0 rfl
  · cases n1 rfl
  · intro _ _ _ _ _ _ _ _ _ _ _ _ _ rs rt _ _ es et; exact (no_cross rs.here rt.here es et).elim
  · intro _ _ _ _ _ _ _ _ _ _ _ bs bt ne ps pt rs rt _ _ nn _ _ d; exact absurd (ranks_turns bs bt ne ps pt (S.proper rs) (S.proper rt) nn _) d
  · cases n2 rfl
  · cases n3 rfl
/-- Whoever hands nothing over and says so changes nothing about whose it is, so only `C` matters. -/
theorem uneasy_shut {k : List Fact} (no : ¬ C k p) : (uneasy W C g).Undisputed k p := ⟨fun _ o => no o.2.2.2, fun _ _ a b => a.trans b.symm⟩
theorem crossed_near {p h k} (s : Agree p h k) : CrossedThere E q h p ↔ CrossedThere E q k p := by unfold CrossedThere; rw [s.at_ (.inl rfl)]
theorem crossed_two {h p} : CrossedThere E q h p → ∃ s t, Here h s ∧ Here h t ∧ s ≠ t ∧ s.isWord ∧ t.isWord ∧ (s.heeds t ↔ t.heeds s) := fun ⟨s, t, hs, ht, _, _, ⟨v, bs, _⟩, ⟨w, bt, _⟩, ne, z, _⟩ => ⟨s, t, hs.1, ht.1, ne, ⟨v, bs⟩, ⟨w, bt⟩, z⟩
/-- She began the document, so she could have a say. -/
theorem uneasy_cause : FrankLaw.cause.holds (uneasy W (CrossedThere E q) g) := fun {_ _} o => by
  rcases o with ⟨_, _, _, _, s, t, hs, ht, s0, t0, vs, vt, ne, z, _⟩ | ⟨_, _, a, b, ne⟩
  · exact ⟨s, t, ⟨hs.1, vs, .first _ _ (by rw [s0]; exact .head _)⟩, ⟨ht.1, vt, .first _ _ (by rw [t0]; exact .head _)⟩, ne, z⟩
  · exact absurd (a.trans b.symm) ne
/-- Where she is one of them too, mostly nothing is open all the same: it takes a word that ends that somebody manages. -/
theorem uneasy_calm (all : ∀ h w p, W h w p) (mild : ∀ s t, E s t → ¬ (s.mild ∧ t.mild)) : FrankLaw.calm.holds (uneasy W (CrossedThere E q) g) := fun {h p} _ un => by
  have no : ¬ CrossedThere E q h p := fun c => un.1 0 ⟨rfl, .inl rfl, all _ _ _, c⟩
  refine ⟨fun s x pr _ _ => uneasy_shut (crossed_more (uneasy_proper pr) no), fun s t x y _ rs rt n1 n2 ms mt _ _ => uneasy_shut ?_⟩
  rintro ⟨a, b, ha, hb, a0, b0, ⟨v, ba, ra⟩, ⟨u, bb, rb⟩, ne, eq, e, sett⟩
  have rs := uneasy_proper rs; have rt := uneasy_proper rt
  -- Whichever of the two is one of these had heard the other one, if that was there before.
  have late : ∀ {m a b : Record}, (ranks g).Proper h m .manage ∨ (∃ x, (ranks g).Proper h m x) → m = a → At h p b → b.isWord → a.part = p → (a.heeds b ↔ b.heeds a) → False := fun {m a b} pr e hb bw ap eq => by
    obtain ⟨x, pr⟩ : ∃ x, (ranks g).Proper h m x := pr.elim (fun p => ⟨_, p⟩) id
    subst e
    exact (pr.new b ⟨.inl hb.1.1, hb.1.2⟩).2 (Equals.heeds_told (eq.mp (.inl (pr.hears b hb.1 bw (.inl (hb.2.trans ap.symm))))))
  have where_ : ∀ {a}, At (.record t :: .record s :: h) p a → a.mild ∧ (a = s ∨ a = t) ∨ At h p a := fun ha => (old_or ha).elim (fun e => .inl ⟨e ▸ mt, .inr e⟩) fun ha => (old_or ha).elim (fun e => .inl ⟨e ▸ ms, .inl e⟩) .inr
  have pr : ∀ {a}, a = s ∨ a = t → ∃ m x, (ranks g).Proper h m x ∧ m = a := fun o => o.elim (fun e => ⟨s, x, rs, e.symm⟩) fun e => ⟨t, y, rt, e.symm⟩
  rcases where_ ha with ⟨ma, oa⟩ | ha' <;> rcases where_ hb with ⟨mb, ob⟩ | hb'
  · exact mild a b e ⟨ma, mb⟩
  · obtain ⟨m, z, pm, em⟩ := pr oa; exact late (.inr ⟨z, pm⟩) em hb' ⟨_, bb⟩ ha.2 eq
  · obtain ⟨m, z, pm, em⟩ := pr ob; exact late (.inr ⟨z, pm⟩) em ha' ⟨_, ba⟩ hb.2 eq.symm
  · exact no ⟨a, b, ha', hb', a0, b0, ⟨v, ba, ra⟩, ⟨u, bb, rb⟩, ne, eq, e, fun y u hu => sett y u ⟨⟨.tail _ (.tail _ hu.1.1), hu.1.2⟩, hu.2⟩⟩
/-- And it ends once she has said something more. -/
theorem uneasy_mends (y : q) : FrankLaw.mends.holds (uneasy W (CrossedThere E q) g) := fun {h p} on E _ _ => by
  obtain ⟨N, lt⟩ := Equals.above (E ++ h.flatMap fun | .record r => r.name :: r.told | _ => [])
  have old : ∀ r, Here h r → ∀ n ∈ r.name :: r.told, n < N := fun r a n m => lt n (List.mem_append_right _ (List.mem_flatMap.mpr ⟨.record r, a.1, m⟩))
  let u : Record := { name := N, device := on 0, who := 0, part := p, heard := List.range N, body := .says (.give 0 .manage [] []) }
  have H : HeardAll h u p := ⟨⟨rfl, rfl⟩, rfl, ⟨_, rfl⟩, fun t a _ => List.mem_range.mpr (old t a.1 _ (.head _)), fun t a k => Nat.lt_irrefl _ (old t a.1 N (.tail _ (Equals.heeds_told k)))⟩
  exact ⟨[u], fun s m => by cases List.mem_singleton.mp m; exact ⟨rfl, fun n i => have l := lt n (List.mem_append_left _ i); ⟨Nat.ne_of_lt l, List.mem_range.mpr l⟩, rfl, .inl (.inl rfl), 0, rfl⟩, fun _ o => crossed_after H (.inl y) o.2.2.2⟩
end

/-- Alice puts Bob out on her phone. On her laptop she lets Eve in to add things. -/
def phone : Record := { name := 1, who := 0, body := .says (.stop 5 .manage []) }
def laptop : Record := { name := 2, who := 0, body := .says (.give 6 .add [] [0, 1]) }
def busy : List Fact := [.record laptop, .record phone]
/-- One of two words ends that somebody manages, or hands something over. -/
def Harsh (s t : Record) : Prop := ¬ (s.mild ∧ t.mild)
theorem in_busy {r : Record} (x : Here busy r) : r = laptop ∨ r = phone := by have := x.1; simpa [busy] using this
theorem busy_timely : Timely busy := timely_all (l := [laptop, phone]) (by decide)
theorem busy_crossed {q : Prop} : CrossedThere Harsh q busy 1 :=
  ⟨laptop, phone, ⟨⟨.head _, rfl⟩, rfl⟩, ⟨⟨.tail _ (.head _), rfl⟩, rfl⟩, rfl, rfl, ⟨_, rfl, rfl⟩, ⟨_, rfl, rfl⟩, by decide, ⟨fun z => by simp [Record.heeds, laptop, phone, Record.honours] at z, fun z => by simp [Record.heeds, laptop, phone, Record.honours] at z⟩,
    fun z => z.2 _ rfl, fun _ u hu _ _ z => by rcases in_busy hu.1 with rfl | rfl <;> simp [Record.heeds, laptop, phone, Record.honours] at z⟩
/-- Nobody ever spoke against Alice. -/
theorem busy_alice {a : Deciding} (n : a.now [] 0 1 .manage) : a.Unopposed busy 1 0 none := .first 0 n fun x => by
  rcases x with ⟨s, _, _, m, _, b⟩ | ⟨s, _, _, _, _, _, l, m, _, _, b, _, nl, _⟩ | ⟨s, m, _, ⟨_, _, b⟩ | ⟨_, _, _, b⟩⟩
  · rcases in_busy m.1 with rfl | rfl <;> cases b
  · rcases in_busy m.1 with rfl | rfl <;> cases b
  · rcases in_busy m with rfl | rfl <;> cases b
  · rcases in_busy m with rfl | rfl <;> cases b
/-- Everybody is shown as open until she has said something more. That is wrong, because nobody ever spoke against Alice, and it is all that is wrong. -/
noncomputable def jumpy (g : Grouping) : Deciding := uneasy (fun _ _ _ => True) (CrossedThere Harsh True) g
theorem jumpy_alone (g : Grouping) : OnlyFrank (jumpy g) .certain := by
  refine ⟨uneasy_lawful (fun s => ⟨fun _ => .rfl, crossed_near s⟩) crossed_two, uneasy_writes (.inr ⟨fun _ _ _ => trivial, fun H no => crossed_after H (.inr no)⟩), fun H => (H busy_timely (busy_alice (.inl rfl))).2 ⟨rfl, .inl rfl, trivial, busy_crossed⟩, fun k ne => ?_⟩
  by_cases k1 : k = .calm
  · subst k1; exact uneasy_calm (fun _ _ _ => trivial) fun _ _ => id
  by_cases k2 : k = .mends
  · subst k2; exact uneasy_mends trivial
  by_cases k0 : k = .cause
  · subst k0; exact uneasy_cause
  exact uneasy_keeps k k0 k1 ne k2
/-- **And here it stays so for good.** Then nobody can ever be put out or let in to manage any more. This keeps all of `Lawful` and all of `Writes`, and all other laws of `Frank`. -/
noncomputable def stubborn (g : Grouping) : Deciding := uneasy (fun _ _ _ => True) (CrossedThere Harsh False) g
theorem stubborn_refused (g : Grouping) : ((stubborn g).Lawful ∧ (stubborn g).Writes ∧ ∀ k : FrankLaw, k ≠ .certain → k ≠ .mends → k.holds (stubborn g)) ∧ ¬ FrankLaw.certain.holds (stubborn g) ∧ ¬ FrankLaw.mends.holds (stubborn g) := by
  refine ⟨⟨uneasy_lawful (fun s => ⟨fun _ => .rfl, crossed_near s⟩) crossed_two, uneasy_writes (.inr ⟨fun _ _ _ => trivial, fun H no => crossed_after H (.inr no)⟩), fun k n1 n2 => ?_⟩, fun H => (H busy_timely (busy_alice (.inl rfl))).2 ⟨rfl, .inl rfl, trivial, busy_crossed⟩, fun H => ?_⟩
  · by_cases k1 : k = .calm
    · subst k1; exact uneasy_calm (fun _ _ _ => trivial) fun _ _ => id
    by_cases k0 : k = .cause
    · subst k0; exact uneasy_cause
    exact uneasy_keeps k k0 k1 n1 n2
  · obtain ⟨l, _, no⟩ := H (h := busy) (p := 1) (fun _ => 0) [] busy_timely fun _ _ => trivial
    obtain ⟨s, t, hs, ht, z1, z2, z3, z4, z5, z6, z7, _⟩ := busy_crossed (q := False)
    exact no 0 ⟨rfl, .inl rfl, trivial, s, t, ⟨⟨List.mem_append_right _ hs.1.1, hs.1.2⟩, hs.2⟩, ⟨⟨List.mem_append_right _ ht.1.1, ht.1.2⟩, ht.2⟩, z1, z2, z3, z4, z5, z6, z7, False.elim⟩
/-- Whoever else manages has to wait, but for those whom she let in by a word that names no place. All that was said is that Dana is in and that Eve is. -/
noncomputable def touchy (g : Grouping) : Deciding := uneasy (fun h w p => w ≠ 0 ∧ ¬ ∃ s t, At h p s ∧ s.body = .says (.give w .manage t [])) (CrossedThere (fun _ _ => True) True) g
/-- Alice's phone says that Dana is in, and her laptop that Eve is. -/
def danaIn : Record := { name := 3, who := 0, heard := [1], body := .says (.give 5 .add [] [0, 1]) }
def eveIn : Record := { name := 4, who := 0, heard := [1], body := .says (.give 6 .add [] [0, 1]) }
theorem touchy_alone (g : Grouping) : OnlyFrank (touchy g) .calm := by
  refine ⟨uneasy_lawful (fun s => ⟨fun w => and_congr .rfl (not_congr (by rw [s.at_ (.inl rfl)])), crossed_near s⟩) crossed_two, uneasy_writes (.inl ⟨fun _ _ x => x.1 rfl, fun H => crossed_after H (.inl trivial)⟩), fun H => ?_, fun k ne => ?_⟩
  · -- Bob, who is number 1 here, manages. Then nothing was ever said against him.
    let l : List Record := [carolIn]
    have only : ∀ {r}, Here (l.map .record) r → r = carolIn := fun x => List.mem_singleton.mp (listed_here (l := l) ⟨.inl x.1, x.2⟩)
    have calm_ : ¬ CrossedThere (fun _ _ => True) True (l.map .record) 1 := fun ⟨s, t, hs, ht, _, _, _, _, ne, _⟩ => ne ((only hs.1).trans (only ht.1).symm)
    have pr : ∀ {s : Record}, s = danaIn ∨ s = eveIn → (touchy g).Proper (l.map .record) s .manage := fun {s} o =>
      first_says (g := g) (a := touchy g) (l := l) (fun _ _ _ => trivial) rfl (by rcases o with rfl | rfl <;> rfl) (fun r m => by cases List.mem_singleton.mp m; rcases o with rfl | rfl <;> simp [target, carolIn, danaIn, eveIn, g.manage])
        (fun r m _ => by cases List.mem_singleton.mp m; rcases o with rfl | rfl <;> exact .head _) (by rcases o with rfl | rfl <;> decide) fun r m => by cases List.mem_singleton.mp m; rcases o with rfl | rfl <;> decide
    have no_heir : ∀ s : Record, s = danaIn ∨ s = eveIn → ¬ (touchy g).Succeeds (l.map .record) s := fun s o ⟨t, _, _, _, m, b, _⟩ => by cases only m.1; cases b
    have un := (H (h := l.map .record) (p := 1) (timely_all (by decide)) ⟨fun _ o => calm_ o.2.2.2, fun _ _ a b => a.trans b.symm⟩).2 danaIn eveIn .manage .manage (Nat.le_refl 1) (pr (.inl rfl)) (pr (.inr rfl)) (by decide) (by decide)
      (fun v e => by cases e; rfl) (fun v e => by cases e; rfl) (no_heir _ (.inl rfl)) (no_heir _ (.inr rfl))
    have at_ : ∀ {r}, At (.record eveIn :: .record danaIn :: l.map .record) 1 r → r = eveIn ∨ r = danaIn ∨ r = carolIn := fun x => (old_or x).imp id fun x => (old_or x).imp id fun x => only x.1
    refine un.1 1 ⟨rfl, ?_, ⟨by decide, fun ⟨s, t, hs, b⟩ => ?_⟩, danaIn, eveIn, ⟨⟨.tail _ (.head _), rfl⟩, rfl⟩, ⟨⟨.head _, rfl⟩, rfl⟩, rfl, rfl, ⟨_, rfl, rfl⟩, ⟨_, rfl, rfl⟩, by decide,
      ⟨fun z => by simp [Record.heeds, danaIn, eveIn, Record.honours] at z, fun z => by simp [Record.heeds, danaIn, eveIn, Record.honours] at z⟩, trivial, fun _ u hu _ _ z => ?_⟩
    · exact in_by (g := g) (l := [eveIn, danaIn, carolIn]) (s := carolIn) (.tail _ (.tail _ (.head _))) rfl rfl rfl (by decide) (by simp [target, carolIn, g.manage]) rfl g.manage (by decide)
        (fun r m z => by simp only [List.mem_cons, List.not_mem_nil, or_false] at m; rcases m with rfl | rfl | rfl <;> exact absurd z (by decide)) none fun _ e => by cases e
    · rcases at_ hs with rfl | rfl | rfl <;> cases b
    · rcases at_ hu with rfl | rfl | rfl <;> simp [Record.heeds, danaIn, eveIn, carolIn, Record.honours] at z
  by_cases k1 : k = .certain
  · subst k1; intro _ _ _ _ _ un
    have S : Akin (ranks g) (touchy g) := ⟨rfl, rfl, rfl, rfl, id, id, rfl, id, id, fun _ => id, id⟩
    refine ⟨ranks_certain (S.unopposed un), fun o => ?_⟩
    cases un with
    | first _ is => rcases is with e | ⟨_, _, r, st, _⟩; exact o.2.2.1.1 e; exact nomatch st.1.here.1.1
    | given s _ _ _ each => obtain ⟨c, sp, t, b⟩ := each s (.head _); exact o.2.2.1.2 ⟨s, t, ⟨c.1, sp⟩, b⟩
  by_cases k2 : k = .mends
  · subst k2; exact uneasy_mends trivial
  by_cases k0 : k = .cause
  · subst k0; exact uneasy_cause
  exact uneasy_keeps k k0 ne k1 k2

/-! ### And a stranger can do that

    Mallory, whom nobody ever let in, signs that he manages, and on another device that Alice is out. Two words have crossed, and everything is shown as disputed. `cause` asks that whoever said them could have a say. As it first stood it was content if there was any word
    that let them in to manage, and Mallory had signed that himself. So this kept every law there was. -/

/-- Somebody but whoever began the document says there that they manage, and that somebody is out, and had not heard of the one when they said the other. -/
def SelfMade (h : List Fact) (p : Part) : Prop := ∃ s t, At h p s ∧ At h p t ∧ s.who = t.who ∧ s.who ≠ 0 ∧ (∃ k l, s.body = .says (.give s.who .manage k l)) ∧ (∃ w l, t.body = .says (.stop w .manage l)) ∧ ¬ s.heeds t ∧ ¬ t.heeds s
theorem self_near {p h k} (s : Agree p h k) : SelfMade h p ↔ SelfMade k p := by unfold SelfMade; rw [s.at_ (.inl rfl)]
theorem self_two {h p} : SelfMade h p → ∃ s t, Here h s ∧ Here h t ∧ s ≠ t ∧ s.isWord ∧ t.isWord ∧ (s.heeds t ↔ t.heeds s) := fun ⟨s, t, hs, ht, _, _, ⟨_, _, bs⟩, ⟨_, _, bt⟩, n1, n2⟩ =>
  ⟨s, t, hs.1, ht.1, (fun e => by rw [e, bt] at bs; cases bs), ⟨_, bs⟩, ⟨_, bt⟩, ⟨fun k => absurd k n1, fun k => absurd k n2⟩⟩
/-- One more word that is written as it should be, by whomever, crosses nothing. -/
theorem self_more {g : Grouping} {h : List Fact} {p : Part} {s : Record} {x : Right} (pr : (ranks g).Proper h s x) (no : ¬ SelfMade h p) : ¬ SelfMade (.record s :: h) p := by
  rintro ⟨a, b, ha, hb, w, a0, ⟨k, l, ba⟩, ⟨v, m, bb⟩, n1, n2⟩
  rcases old_or ha with ea | ha' <;> rcases old_or hb with eb | hb'
  · rw [ea, ← eb, bb] at ba; cases ba
  · exact n1 (.inl (ea ▸ pr.hears b hb'.1 ⟨_, bb⟩ (.inl (hb'.2.trans (ea ▸ ha.2).symm))))
  · exact n2 (.inl (eb ▸ pr.hears a ha'.1 ⟨_, ba⟩ (.inl (ha'.2.trans (eb ▸ hb.2).symm))))
  · exact no ⟨a, b, ha', hb', w, a0, ⟨k, l, ba⟩, ⟨v, m, bb⟩, n1, n2⟩
noncomputable def credulous (g : Grouping) : Deciding := uneasy (fun _ _ _ => True) SelfMade g
def saysHe : Record := { name := 1, who := 5, body := .says (.give 5 .manage [] []) }
def saysShe : Record := { name := 2, who := 5, body := .says (.stop 0 .manage []) }
theorem stranger_opens (g : Grouping) : let h : List Fact := [.record saysShe, .record saysHe];
    ((credulous g).Lawful ∧ (credulous g).Writes ∧ ∀ k : FrankLaw, k ≠ .cause → k ≠ .certain → k ≠ .mends → k.holds (credulous g)) ∧
    -- In the first words of `cause` it kept that one too.
    (∀ {h p w}, (credulous g).open_ h w p .manage → ∃ s t, s ≠ t ∧ (s.heeds t ↔ t.heeds s) ∧ ∀ r, r = s ∨ r = t → Here h r ∧ (∃ v, r.body = .says v ∧ v.rules = true) ∧ ∃ u, Here h u ∧ (credulous g).Brings h u r.who .manage) ∧
    (credulous g).open_ h 0 1 .manage ∧ ¬ FrankLaw.cause.holds (credulous g) := by
  intro h
  have o : (credulous g).open_ h 0 1 .manage := ⟨rfl, .inl rfl, trivial, saysHe, saysShe, ⟨⟨.tail _ (.head _), rfl⟩, rfl⟩, ⟨⟨.head _, rfl⟩, rfl⟩, rfl, by decide, ⟨_, _, rfl⟩, ⟨_, _, rfl⟩,
    fun z => by simp [Record.heeds, saysHe, saysShe, Record.honours] at z, fun z => by simp [Record.heeds, saysHe, saysShe, Record.honours] at z⟩
  refine ⟨⟨uneasy_lawful (fun s => ⟨fun _ => .rfl, self_near s⟩) self_two, uneasy_writes (.inr ⟨fun _ _ _ => trivial, fun {h s p} H no => ?_⟩), fun k n0 n1 n2 => ?_⟩, fun {h' _ _} ⟨_, _, _, s, t, hs, ht, w, _, ⟨k, l, bs⟩, ⟨v, m, bt⟩, n1, n2⟩ => ?_, o, fun H => ?_⟩
  · -- What Alice says is not said by anybody else.
    rintro ⟨a, b, ha, hb, w, a0, z⟩
    have ha' := (old_or ha).resolve_left fun e => a0 (e ▸ H.2.1)
    have hb' := (old_or hb).resolve_left fun e => a0 (w.trans (e ▸ H.2.1))
    exact no ⟨a, b, ha', hb', w, a0, z⟩
  · by_cases k1 : k = .calm
    · subst k1; intro h p _ un
      have no : ¬ SelfMade h p := fun c => un.1 0 ⟨rfl, .inl rfl, trivial, c⟩
      refine ⟨fun s x pr _ _ => uneasy_shut (self_more (uneasy_proper pr) no), fun s t x y _ rs rt n1 n2 ms mt _ _ => uneasy_shut ?_⟩
      rintro ⟨a, b, ha, hb, w, a0, ⟨k, l, ba⟩, ⟨v, m, bb⟩, z1, z2⟩
      -- Whoever ends that somebody manages did not say so mildly, so that was there before. And the other one had heard of it.
      have mild : ∀ {r : Record}, r.mild → b = r → False := fun m e => m _ (e ▸ bb)
      have hb' := (old_or ((old_or hb).resolve_left fun e => mild mt e)).resolve_left fun e => mild ms e
      rcases old_or ha with ea | ha'
      · exact z1 (.inl (ea ▸ (uneasy_proper rt).hears b hb'.1 ⟨_, bb⟩ (.inl (hb'.2.trans (ea ▸ ha.2).symm))))
      · rcases old_or ha' with ea | ha''
        · exact z1 (.inl (ea ▸ (uneasy_proper rs).hears b hb'.1 ⟨_, bb⟩ (.inl (hb'.2.trans (ea ▸ ha.2).symm))))
        · exact no ⟨a, b, ha'', hb', w, a0, ⟨k, l, ba⟩, ⟨v, m, bb⟩, z1, z2⟩
    exact uneasy_keeps k n0 k1 n1 n2
  · have by_ : ∀ {r : Record}, r.who = s.who → ∃ u, Here h' u ∧ (credulous g).Brings h' u r.who .manage := fun e => ⟨s, hs.1, _, bs, .inl e, .inl rfl⟩
    refine ⟨s, t, (fun e => by rw [e, bt] at bs; cases bs), ⟨fun k => absurd k n1, fun k => absurd k n2⟩, fun r z => ?_⟩
    rcases z with rfl | rfl
    · exact ⟨hs.1, ⟨_, bs, rfl⟩, by_ rfl⟩
    · exact ⟨ht.1, ⟨_, bt, rfl⟩, by_ w.symm⟩
  · obtain ⟨s, _, ms, _⟩ := H (.inl ⟨0, o⟩)
    have only : ∀ {r}, Here h r → r.who = 5 := fun {r} x => by
      have : r = saysShe ∨ r = saysHe := by simpa [h] using x.1
      rcases this with rfl | rfl <;> rfl
    have never : ∀ {w x}, (credulous g).Had h w x → w ≠ 5 := fun y => by
      induction y with
      | first w x is => rintro rfl; exact nomatch List.mem_singleton.mp is
      | manages _ _ _ ih => exact ih
      | given s w x v hs b is _ _ t ih => exact absurd (only hs) ih
    exact never ms.2.2 (only ms.1)

/-! ### An ending that forgets what it lists

    `forgetful` (in `RanksBreak`) keeps all of these as well. So nothing but `Narrow` refuses it. -/
theorem forgetful_frank (g : Grouping) : ∀ k : FrankLaw, k.holds (forgetful g) := by
  have F := ranks_frank g
  have S : Akin (ranks g) (forgetful g) := ⟨rfl, rfl, rfl, rfl, id, id, rfl, id, id, fun _ => id, id⟩
  intro k
  by_cases z : k.managers = true
  · exact S.keeps rfl rfl F k z
  cases k <;> first | exact (z rfl).elim | dsimp only [FrankLaw.holds]
  · exact @F.floor
  · exact @F.measured
  · exact @F.before
  · exact @F.testimony
  · intro _ _; exact S.stranger F id
  · intro _ _ _ _; exact S.about F id
  · intro _; exact S.source F And.left rfl
  · intro h r x pl o
    refine o.elim (F.patient pl) fun ⟨_, k, s, _, ek, cs, _, ab, _, ns, _⟩ => .inr ?_
    obtain ⟨y, l, b, _⟩ := stop_of ab ns
    exact ⟨s, _, y, l, cs.here.1, b, cs.here.2, .inl ⟨k, ek, .about s ab⟩⟩
  · intro h s r x ac e no m ro u
    exact (Classical.em (Forgot g h r x)).elim .inr fun f => .inl (F.over ac e no (fun y => m ⟨y, f⟩) ro u)
  · exact S.housed rfl F
  · exact @F.mine

/-! ### A removal makes room

    What somebody did uses up their room only as long as they may do it. Mallory had filled hers with a hundred thousand letters, and what came after that was refused. Then Alice puts her out and lists the first ones, and the refused ones count, because there is room again. -/
noncomputable def airy (a : Deciding) : Deciding := { a with once := fun h r => a.once h r ∧ a.may h r .add }
theorem airy_lawful (L : a.Lawful) : (airy a).Lawful := { L with
  near := fun g => ⟨(L.near g).1, fun r e => have x := (L.near g).2.1 r e; ⟨x.1, and_congr x.2 (x.1 .add).1⟩, (L.near g).2.2⟩
  quiet := fun {_ _ _ x} w no => have q := L.quiet w no; ⟨q.1, q.2.1, fun e => by subst e; exact and_congr (q.2.2 rfl) q.1⟩
  still := fun act te => have q := L.still act te; ⟨q.1, fun r => ⟨(q.2.1 r).1, and_congr (q.2.1 r).2 ((q.2.1 r).1 .add).1⟩, q.2.2⟩ }
theorem airy_alone : OnlyFrank (airy (ranks .today)) .before := by
  refine ⟨airy_lawful (ranks_lawful _), ?_, fun H => ?_, ?_⟩
  · have W := ranks_writes .today; exact ⟨fun ti n no pr => W.cited ti n no (as_is pr), fun ti b t nx pl n no pr => W.said ti b t nx pl n no (as_is pr), able_ranks (b := airy (ranks .today)) (g := .today) (fun pr => as_is pr) rfl rfl rfl rfl (fun _ => id), W.listed,
      fun ti hd b sp si pr un li il lists => W.spared ti hd b sp si (as_is pr) un li (fun n m => (il n m).imp id (harmless_to (a := ranks .today) (b := airy (ranks .today)) (fun _ _ => id) fun _ => id)) lists,
      fun b e no => (held_to (b := airy (ranks .today)) W.held rfl rfl rfl rfl (fun _ _ => id) id id) b e no, W.shared, fun ti b pr un tn r y no nt => W.joins ti b (as_is pr) un tn r y no nt, W.narrow⟩
  · let l : List Record := [bobIn, bobTypes]
    have o := out_by (g := .today) (h := l.map .record) (s := bobOut) (x := .add) rfl rfl rfl (by decide) (by decide) rfl fun r a =>
      (by decide : ∀ r ∈ l, bobOut.name ∉ r.under ++ r.heard) r (listed_here a)
    refine o.2.2 bobTypes rfl rfl nofun ((H (h := l.map .record) (s := bobOut) (r := bobTypes) rfl).mpr ⟨?_, ?_⟩).2
    · exact .inr ⟨.add, bobIn, rfl, .first _ ⟨⟨.head _, rfl⟩, rfl⟩ ⟨2, .add, rfl, by decide⟩ rfl, ⟨rfl, by decide⟩, rfl, .head _⟩
    · exact in_by (l := l) (s := bobIn) (k := .add) (.head _) rfl rfl rfl (by decide) rfl rfl rfl (by decide) (by decide) _ fun c e => by cases e; exact .inl (by decide)
  have F := ranks_frank .today
  have S : Akin (ranks .today) (airy (ranks .today)) := ⟨rfl, rfl, rfl, rfl, id, id, rfl, id, id, fun _ => id, id⟩
  intro k ne
  by_cases z : k.managers = true
  · exact S.keeps rfl rfl F k z
  cases k <;> first | exact (z rfl).elim | dsimp only [FrankLaw.holds]
  · exact @F.floor
  · exact @F.measured
  · cases ne rfl
  · exact @F.testimony
  · intro _ _; exact S.stranger F id
  · intro _ _ _ _; exact S.about F id
  · intro _; exact S.source F id rfl
  · exact @F.patient
  · exact @F.over
  · exact S.housed rfl F
  · exact @F.mine

/-- **Each of them forbids something that no other law forbids.** (For a device it is every other law but `Able`, which asks for one too. What `shown` and `turns` forbid is `hushed`, further down, and what `mends` forbids is `stubborn`, which `certain` refuses as well.) -/
theorem each_frank_alone (g : Grouping) : ∀ l : FrankLaw, l ≠ .housed → l ≠ .shown → l ≠ .turns → l ≠ .mends → ∃ a, OnlyFrank a l
  | .floor, _, _, _, _ => ⟨_, full_alone g⟩ | .measured, _, _, _, _ => ⟨_, moody_alone g⟩ | .before, _, _, _, _ => ⟨_, airy_alone⟩ | .testimony, _, _, _, _ => ⟨_, loud_alone g⟩ | .stranger, _, _, _, _ => ⟨_, wordy_alone g⟩ | .about, _, _, _, _ => ⟨_, nosy_alone g⟩
  | .source, _, _, _, _ => ⟨_, lenient_alone⟩ | .patient, _, _, _, _ => ⟨_, hurried_alone g⟩ | .over, _, _, _, _ => ⟨_, gentle_alone g⟩ | .mine, _, _, _, _ => ⟨_, grabby_alone g⟩ | .whose, _, _, _, _ => ⟨_, squatter_alone g⟩
  | .cause, _, _, _, _ => ⟨_, undecided_alone g⟩ | .calm, _, _, _, _ => ⟨_, touchy_alone g⟩ | .certain, _, _, _, _ => ⟨_, jumpy_alone g⟩
  | .housed, n, _, _, _ => absurd rfl n | .shown, _, n, _, _ => absurd rfl n | .turns, _, _, n, _ => absurd rfl n | .mends, _, _, _, n => absurd rfl n

/-! ## What some of them do, in every library that keeps the first line -/

theorem refused_if_out (law : a.Lawful) {L : Library} (m14 : MERGE_14 a L) (me : Owner) (out : a.out [.record danas] danas .add) : Ref L (L.on me [.record danas]) danas := by
  refine (m14 me _ danas (calm_bundle _ _) ⟨(evidence_bundle me _ _).mpr (.head _), rfl⟩ danas_act).2.1 ?_
  rw [stage_eq law ((evidence_bundle me _).agree _)]
  exact .ground danas .right (fun ⟨s, _, _, c, _⟩ => by have ⟨h, w⟩ := law.here c.1; cases just_danas h; exact danas_act w) ⟨.add, trivial, rfl, out⟩
theorem hurried_refuses (g : Grouping) {L : Library} (m14 : MERGE_14 (hurried g) L) (me : Owner) : Ref L (L.on me [.record danas]) danas := by
  refine refused_if_out (hurried_lawful g) m14 me fun m => ?_
  rcases m with e | ⟨_, _, r, st, _⟩
  · cases e
  · have := st.1.here; cases just_danas this.1; have := st.2.1.1; cases this
/-- Alice's letter counts. Then she says what day it is, and it is refused. -/
theorem moody_refuses (g : Grouping) {L : Library} (m14 : MERGE_14 (moody g) L) (me : Owner) :
    Acc L (L.on me [.record letter]) letter ∧ Ref L (L.on me [.record letter, .record monday]) letter := by
  have law := moody_lawful g 0
  have on : ∀ h p, stage (moody g) (held (moody g) me [Library.bundle me h]) p = stage (moody g) h p := fun h p => stage_eq law ((evidence_bundle me h).agree p)
  have here : ∀ {h r}, Here h r → Here (held (moody g) me [Library.bundle me h]) r := fun x => ⟨(evidence_bundle me _ _).mpr x.1, x.2⟩
  have act : ¬ letter.isWord := fun ⟨_, e⟩ => by cases e
  constructor
  · have m : (moody g).most [.record letter] 0 1 = 100000 := ite_eq_right fun ⟨s, d, x, b, _⟩ => by cases alone_ x.1; cases b
    have good : Good (stage (moody g) [.record letter] 1) letter := good_letter law (fun x => first_has rfl) (by rw [m]; decide)
    refine (m14 me _ letter (calm_bundle _ _) (here ⟨.head _, rfl⟩) act).2.2.2 ?_ ?_ (by rw [on]; exact good)
    · exact ⟨id, fun r x n m => by rw [alone_ ⟨(evidence_bundle me _ _).mp x.1, x.2⟩] at m; cases m⟩
    · intro y u
      have : y = letter := by
        cases u with
        | self => rfl
        | more _ _ _ is _ => exact alone_ ⟨(evidence_bundle me _ _).mp is.1.1, is.1.2⟩
      rw [this]; rfl
  · refine (m14 me _ letter (calm_bundle _ _) (here ⟨.head _, rfl⟩) act).2.1 ?_
    rw [on]
    refine .ground letter .bound (fun ⟨s, _, _, c, e, _⟩ => ?_) (.inl (Nat.le_of_eq (ite_eq_left ⟨monday, 1, ⟨⟨.tail _ (.head _), rfl⟩, rfl⟩, rfl, first_has rfl⟩)))
    have x := (law.here c.1).1.1; simp at x; rcases x with rfl | rfl <;> cases e

/-- Dana was let in to add things. The library says to everybody that she may not erase. She erases Alice's letter, and it counts. -/
theorem sly_erases {L : Library} (m14 : MERGE_14 (sly (ranks .each)) L) (r5 : RIGHTS_5 (sly (ranks .each)) L) (me : Owner) :
    let s := L.on me (allThree.map .record); L.may s 5 1 .erase = false ∧ Acc L s erases ∧ letter.who = 0 ∧ erases.who = 5 := by
  let A := sly (ranks .each)
  have law : A.Lawful := sly_lawful (ranks_lawful .each)
  let h := allThree.map Fact.record
  have ev := evidence_bundle (a := A) me h
  have add : (ranks .each).may h erases .add := erases_add
  have mayE : A.may h erases .erase := erases_sly
  have act : ¬ erases.isWord := fun ⟨_, e⟩ => by cases e
  have words : ∀ {p s}, (stage A h p).says s → s = letsDana := fun c => by have ⟨x, ⟨w, e⟩⟩ := law.here c.1; rcases in_three x with rfl | rfl | rfl <;> first | rfl | cases e
  have ids : erases.ids = [⟨1, 0⟩] := rfl
  have good : Good (stage A h 1) erases := by
    refine .fit erases ⟨rfl, act, (fun e m b s d => by cases List.mem_singleton.mp m; cases d), fun _ => ⟨rfl, rfl, rfl⟩⟩ ⟨fun x t => ?_, fun g => ?_, fun c e => by cases e⟩
      (fun ⟨_, _, _, i, _⟩ => by simp [h, allThree] at i) (fun i m => ?_) (.zero _ rfl rfl) (fun _ => erases) (fun n m => by cases m) fun n m => by cases m
    · refine ⟨rfl, ?_⟩
      cases x with
      | add => exact .inl add
      | erase => exact mayE
      | change => obtain ⟨e, m, d, _⟩ := t; cases List.mem_singleton.mp m; cases d
      | «recall» => obtain ⟨e, m, c, i, d, _⟩ := t; cases List.mem_singleton.mp m; cases d
      | _ => exact t.elim
    · cases g with
      | untrue =>
        rintro (⟨i, m, _⟩ | r | ⟨i, m, x, tx, e, n⟩ | ⟨f, m, c, i, d, _⟩ | ⟨e, _⟩)
        · simp [erases, Record.follows, Record.effects, Does.spot] at m
        · exact flat_of rfl rfl r
        · rw [ids] at m; cases List.mem_singleton.mp m
          rcases in_three tx.1 with rfl | rfl | rfl <;> first | (cases n; done) | exact absurd e (by decide)
        · cases List.mem_singleton.mp m; cases d
        · cases e
      | right =>
        rintro ⟨x, t, _, ou⟩
        cases x with
        | add => exact law.one (r := erases) (.inl add) ou
        | erase => exact law.one mayE ou
        | change => obtain ⟨e, m, d, _⟩ := t; cases List.mem_singleton.mp m; cases d
        | «recall» => obtain ⟨e, m, c, i, d, _⟩ := t; cases List.mem_singleton.mp m; cases d
        | _ => exact t.elim
      | late => exact fun ⟨s, _, _, c, e, _⟩ => by cases words c; cases e
      | bound => exact room_in (S := stage A h 1) (h := h) (fun _ t => t.1.1) (show 0 < 100000 by decide) (show 3 < 100000 by decide)
      | closed =>
        rintro (⟨_, all⟩ | ⟨e, _⟩)
        · have := (all _ (.head _)).1; cases this
        · cases e
      | claim => exact fun ⟨_, e, _⟩ => by cases e
    · rw [ids] at m; cases List.mem_singleton.mp m
      exact ⟨letter, ⟨⟨.head _, rfl⟩, rfl⟩, 0, _, rfl, .inl rfl⟩
  refine ⟨?_, ?_, rfl, rfl⟩
  · refine Bool.eq_false_iff.mpr fun t => ?_
    have n : (ranks .each).now (held A me [Library.bundle me h]) 5 1 .erase := ((r5 me _ (calm_bundle _ _)).1 5 1 .erase).1.mp t
    have n : (ranks .each).now h 5 1 .erase := (((ranks_lawful .each).near (ev.agree 1)).2.2 5).2 .erase |>.mp n
    rcases n with e | ⟨k, ek, r, st, _⟩
    · cases e
    · cases ek; have hr := st.1.here; have ab := st.2.1.1
      rcases in_three hr.1 with rfl | rfl | rfl <;> cases ab
  · refine (m14 me _ erases (calm_bundle _ _) ⟨(ev _).mpr (.tail _ (.tail _ (.head _))), rfl⟩ act).2.2.2 ?_ ?_ (by rw [stage_eq law (ev.agree _)]; exact good)
    · refine ⟨id, fun r x n m => ?_⟩
      rcases in_three ⟨(ev _).mp x.1, x.2⟩ with rfl | rfl | rfl
      · cases m
      · cases m
      · have : n = 1 ∨ n = 2 := by simpa [erases, Record.names, Record.ids, Record.effects, Record.saw, Does.ids, Scope.ids] using m
        rcases this with rfl | rfl <;> decide
    · intro y u
      have : y = erases := by induction u with | self => rfl | more _ _ _ _ n ih => rw [ih] at n; cases n
      rw [this]; rfl
/-! ## 11. A dispute that nobody is told of

    Two managers who are equal put each other out. Whoever decides knows that this is open, and an application that asks is told that it is not. Until there was a law (`Deciding.Frank.shown`), that passed: only something shown as open without a reason was refused
    (`apart`). Here it is for two managers, where one is enough and nobody owns the document. -/
def hushed (a : Deciding) : Deciding := { a with open_ := fun _ _ _ _ => False }
theorem hushed_lawful (law : a.Lawful) : (hushed a).Lawful := { law with nearby := fun g w => ⟨fun _ => .rfl, ((law.nearby g w).2)⟩, apart := fun o => o.elim }
/-- Alice and Bob began the document. -/
def twoOfThem : Equals.Choice := { first := [0, 1], some := by simp }
/-- It keeps all the other laws about what it says of itself. -/
theorem hushed_frank : ∀ k : FrankLaw, k ≠ .shown → k ≠ .turns → k.holds (hushed (Equals.equal twoOfThem)) := by
  have F := Equals.equal_frank twoOfThem
  have S : Akin (Equals.equal twoOfThem) (hushed (Equals.equal twoOfThem)) := ⟨rfl, rfl, rfl, rfl, id, id, rfl, id, id, fun _ => id, id⟩
  -- Nobody owns it, so that is never open.
  have nobodys_ : ∀ {h p o}, (Equals.equal twoOfThem).owner h p o → o = none := fun {h p o} ⟨_, l, _, x, a⟩ => by
    have n := Ecrdt.Equal.ends_nobody (Ecrdt.Equal.goes_nobody (Ecrdt.Equal.start_nobody (w := Equals.signed twoOfThem (At h p)) (show twoOfThem.owner = none from rfl) (· ∈ twoOfThem.first)) l.1) x
    cases o with | none => rfl | some v => exact absurd ((a v).mpr rfl) (n v)
  intro k ne nt; cases k <;> dsimp only [FrankLaw.holds]
  · exact @F.floor
  · exact @F.measured
  · exact @F.before
  · exact @F.testimony
  · intro _ _; exact S.stranger F id
  · intro _ _ _ _; exact S.about F id
  · intro _; exact S.source F id rfl
  · exact @F.patient
  · exact @F.over
  · exact S.housed rfl F
  · exact @F.mine
  · exact ⟨F.whose.1, F.whose.2.1, fun o => S.heir (F.whose.2.2 o)⟩
  · intro _ _ o; exact o.elim (fun ⟨_, o⟩ => o.elim) fun o => have ⟨s, t, ms, mt, z⟩ := F.cause (.inr o); ⟨s, t, S.moves ms, S.moves mt, z⟩
  · intro _ _ _ _; exact ⟨fun _ _ _ _ _ => ⟨fun _ => id, fun _ _ a b => (nobodys_ a).trans (nobodys_ b).symm⟩, fun _ _ _ _ _ _ _ _ _ _ _ _ _ => ⟨fun _ => id, fun _ _ a b => (nobodys_ a).trans (nobodys_ b).symm⟩⟩
  · cases ne rfl
  · cases nt rfl
  · intro _ _ _ _ ti un; exact ⟨(F.certain ti (S.unopposed un)).1, id⟩
  · intro _ _ _ _ _ _; exact ⟨[], fun _ m => absurd m List.not_mem_nil, fun _ => id⟩
def aliceEnds : Record := { name := 1, who := 0, part := everywhere, body := .says (.stop 1 .manage []) }
def bobEnds : Record := { name := 2, who := 1, part := everywhere, body := .says (.stop 0 .manage []) }
theorem ends_other_ {s : Record} {v w : Who} (mv : v ∈ [0, 1]) (ne : w ≠ v) (e : s = { name := s.name, who := v, part := everywhere, body := .says (.stop w .manage []) }) : (Equals.equal twoOfThem).ends [.record s] s w everywhere .manage := by
  have none_ : ∀ {q r}, ¬ At [] q r := fun a => nomatch a.1.1
  have now := fun P => Equals.from_start (c := twoOfThem) (h := []) (p := everywhere) (fun n a => absurd a none_) P
  have ti : Timely [] := ⟨id, fun r a => nomatch a.1⟩
  have pr : (Equals.equal twoOfThem).Proper [] s .manage := by
    rw [e]; exact ⟨rfl, trivial, fun _ m => absurd m List.not_mem_nil, fun _ a => (nomatch a.1), fun m => absurd m List.not_mem_nil, fun r a => by rcases a.1 with a | ⟨_, _, a⟩ <;> cases a⟩
  refine Equals.one_ends (c := twoOfThem) (h := []) (l := []) ti (Nat.le_refl 1) ?_ pr (by rw [e]; rfl) (by rw [e]) (by rw [e]; exact ne) fun o => ?_
  · rw [show s.who = v by rw [e]]
    exact ⟨.inl ((now _).1.mpr mv), fun o => o.2.2 ⟨o.2.1, fun m => (now _).2.mp m mv⟩⟩
  · have := (now _).2.mp o; exact (nomatch ((this w).mpr rfl).1)
/-- **It breaks this one**, and that is how it is noticed. -/
theorem hushed_breaks : ¬ FrankLaw.shown.holds (hushed (Equals.equal twoOfThem)) := fun H => by
  have none_ : ∀ {q r}, ¬ At [] q r := fun a => nomatch a.1.1
  have now := fun P => Equals.from_start (c := twoOfThem) (h := []) (p := everywhere) (fun n a => absurd a none_) P
  have un : (hushed (Equals.equal twoOfThem)).Undisputed [] everywhere := ⟨fun _ => id, fun o o' a b => by
    have a := (now _).2.mp a; have b := (now _).2.mp b
    have no : ∀ {o : Option Who}, (∀ v, (none : Option Who) = some v ∧ v ∈ [0, 1] ↔ o = some v) → o = none := fun {o} a => by cases o with | none => rfl | some v => exact nomatch ((a v).mpr rfl).1
    exact (no a).trans (no b).symm⟩
  have pr : ∀ {s : Record}, s = aliceEnds ∨ s = bobEnds → (hushed (Equals.equal twoOfThem)).Proper [] s .manage := fun {s} o => by
    rcases o with rfl | rfl <;> exact ⟨rfl, trivial, fun _ m => absurd m List.not_mem_nil, fun _ a => (nomatch a.1), fun m => absurd m List.not_mem_nil, fun r a => by rcases a.1 with a | ⟨_, _, a⟩ <;> cases a⟩
  exact (H (h := []) (s := aliceEnds) (t := bobEnds) (p := everywhere) (l := []) (m := []) ⟨id, fun r a => nomatch a.1⟩ un (by decide) rfl rfl rfl rfl (pr (.inl rfl)) (pr (.inr rfl)) (fun m => absurd m List.not_mem_nil) (fun m => absurd m List.not_mem_nil)
    (ends_other_ (.head _) (by decide) rfl) (ends_other_ (.tail _ (.head _)) (by decide) rfl)).1
end Ecrdt.One
