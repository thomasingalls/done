import Devices1
/-! **To let in a new phone, or a bot, costs nothing** (`RIGHTS_30_lets`). Whoever did it has one more device, or an agent, and nothing else is different for anybody.

    No line asked for that at first, and somebody wrote down a rule by which all that Alice ever did is gone on the day on which she lets in her new phone, and everybody whom she had let in is out. One library with that rule kept every line (`People18`). -/
namespace Ecrdt.One
namespace Mine
section
variable {named : Who → Device → Prop} {secret : Who → Key} {h : List Fact} {w : Who} {s : Record} {d : Device} {k : Key} {o : Option (List Right)}
/-- `s` lets `d` in, on a device of theirs, by somebody who had heard all that they had said about their devices. Nobody had named `s`, and nobody had signed anything for them on `d`. -/
structure Lets_ (named : Who → Device → Prop) (secret : Who → Key) (h : List Fact) (w : Who) (s : Record) (d : Device) (k : Key) (o : Option (List Right)) : Prop where
  here : s.doc = home
  part : s.part = everywhere
  who : s.who = w
  body : s.body = .says (.letIn d k o)
  in_ : In named secret h w s.device
  hears : ∀ t, Theirs named secret h w everywhere t → t.name ∈ s.heard
  itself : s.name ∉ s.heard
  deaf : ∀ t, Head h t → t.name ≠ s.name ∧ s.name ∉ t.heard
  fresh : ∀ r, Head h r → r.who = w → r.device ≠ d
variable (f : Lets_ named secret h w s d k o)
include f
namespace Lets_
omit f in
theorem old {t} {p} (a : At (.record s :: h) p t) : t = s ∨ At h p t := (List.mem_cons.mp a.1.1).imp (fun e => by cases e; rfl) fun m => ⟨⟨m, a.1.2⟩, a.2⟩
theorem not_ {v : Word} (n : ∀ d k o, v ≠ .letIn d k o) : s.body ≠ .says v := fun e => n d k o (by rw [f.body] at e; cases e; rfl)
theorem known {x} : Known named secret (.record s :: h) w x ↔ Known named secret h w x ∨ x = .inl d ∧ o = none := by
  have at_ : At (.record s :: h) everywhere s := ⟨⟨.head _, f.here⟩, f.part⟩
  have up := fun x => known_up (named := named) (secret := secret) (h := h) (k := .record s :: h) (w := w) (fun _ => .tail _) (x := x)
  constructor
  · intro y
    have dev : ∀ {t : Record}, At h everywhere t → t.who = w → Known named secret h w (.inl t.device) ∨ (.inl t.device : Device ⊕ Key) = .inl d ∧ o = none → Known named secret h w (.inl t.device) := fun a b y => y.resolve_right fun z => f.fresh _ ⟨.inl a.1.1, a.1.2⟩ b (Sum.inl.inj z.1)
    induction y with
    | first d is => exact .inl (.first d is)
    | secret => exact .inl .secret
    | letIn t d' k' here by_ b _ ih =>
      rcases old here with q | a
      · subst q; rw [f.body] at b; cases b; exact .inr ⟨rfl, rfl⟩
      · exact .inl (.letIn t d' k' a by_ b (dev a by_ ih))
    | again t z l here by_ b _ ih =>
      rcases old here with q | a
      · subst q; exact absurd b (f.not_ nofun)
      · exact .inl (.again t z l a by_ b (ih.resolve_right fun z => nomatch z.1))
    | renew t z z' here by_ b lt _ _ i1 i2 =>
      rcases old here with q | a
      · subst q; exact absurd b (f.not_ nofun)
      · exact .inl (.renew t z z' a by_ b lt (dev a by_ i1) (i2.resolve_right fun z => nomatch z.1))
  · rintro (y | ⟨rfl, rfl⟩)
    · exact up _ y
    · exact .letIn s d k at_ f.who f.body (up _ (in_known f.in_))
theorem key {z : Key} : Known named secret (.record s :: h) w (.inr z) ↔ Known named secret h w (.inr z) := f.known.trans (or_iff_left fun z => nomatch z.1)
theorem dev {x : Device} (ne : x ≠ d) : Known named secret (.record s :: h) w (.inl x) ↔ Known named secret h w (.inl x) := f.known.trans (or_iff_left fun z => ne (Sum.inl.inj z.1))
theorem real {r : Record} (ne : r.device ≠ d) : Real named secret (.record s :: h) w r ↔ Real named secret h w r := by unfold Real; simp only [f.key, f.dev ne]
theorem theirs (p t) : Theirs named secret (.record s :: h) w p t ↔ Theirs named secret h w p t ∨ p = everywhere ∧ t = s := by
  constructor
  · rintro ⟨a, by_, y, re⟩
    rcases old a with q | a
    · subst q; exact .inr ⟨a.2.symm.trans f.part, rfl⟩
    · exact .inl ⟨a, by_, y, (f.real (f.fresh t ⟨.inl a.1.1, a.1.2⟩ by_)).mp re⟩
  · rintro (⟨a, by_, y, re⟩ | ⟨rfl, rfl⟩)
    · exact ⟨⟨⟨.tail _ a.1.1, a.1.2⟩, a.2⟩, by_, y, (f.real (f.fresh t ⟨.inl a.1.1, a.1.2⟩ by_)).mpr re⟩
    · exact ⟨⟨⟨.head _, f.here⟩, f.part⟩, f.who, ⟨f.here, _, f.body, rfl⟩, real_on (known_up (fun _ => .tail _) (in_known f.in_)) (bare f.body trivial)⟩
theorem word {p t} {v : Word} (b : t.body = .says v) (n : ∀ d k o, v ≠ .letIn d k o) : Theirs named secret (.record s :: h) w p t ↔ Theirs named secret h w p t :=
  (f.theirs p t).trans (or_iff_left fun e => f.not_ n (e.2 ▸ b))
theorem opens (b z) : Opens named secret (.record s :: h) w b z ↔ Opens named secret h w b z := by
  unfold Opens; rw [f.key]
  refine and_congr .rfl (forall_congr' fun u => forall_congr' fun z' => ⟨fun x th kn e => x ((f.word e nofun).mpr th) (known_up (fun _ => .tail _) kn) e, fun x th kn e => ?_⟩)
  have th := (f.word e nofun).mp th
  exact x th ((f.dev (f.fresh u ⟨.inl th.1.1.1, th.1.1.2⟩ th.2.1)).mp kn) e
theorem begun : Begun named secret (.record s :: h) w = Begun named secret h w := funext fun b => propext ⟨fun ⟨t, z, l, e, x⟩ => ⟨(f.word e nofun).mp t, z, l, e, (f.opens b z).mp x⟩, fun ⟨t, z, l, e, x⟩ => ⟨(f.word e nofun).mpr t, z, l, e, (f.opens b z).mpr x⟩⟩
theorem later {z z'} : Later named secret (.record s :: h) w z z' ↔ Later named secret h w z z' := by
  constructor <;> intro y <;> induction y with
  | self => exact .self
  | renew u y z' _ word on_ b lt ih =>
    first
    | exact .renew u y z' ih ((f.word b nofun).mpr word) (known_up (fun _ => .tail _) on_) b lt
    | (have th := (f.word b nofun).mp word; exact .renew u y z' ih th ((f.dev (f.fresh u ⟨.inl th.1.1.1, th.1.1.2⟩ th.2.1)).mp on_) b lt)
theorem last : Last named secret (.record s :: h) w = Last named secret h w ∧ (Never named secret (.record s :: h) w ↔ Never named secret h w) := by
  refine ⟨funext fun b => ?_, by unfold Never; rw [f.begun]⟩
  unfold Last; rw [f.begun]; simp only [f.later]
theorem read (t) : Read named secret (.record s :: h) w t ↔ Read named secret h w t ∨ t = s := by
  have some_ : Never named secret h w ∨ ∃ b, Last named secret h w b := by
    cases f.in_.1 with
    | yes _ _ _ g way =>
      cases g with
      | none => exact .inl way.1
      | some t =>
        rcases way with ⟨⟨_, n | ⟨b, l, _⟩⟩, _⟩ | ⟨l, _⟩
        · exact .inl n
        · exact .inr ⟨b, l⟩
        · exact .inr ⟨t, l⟩
  unfold Read; rw [f.theirs, f.last.1, f.last.2]
  constructor
  · rintro ⟨⟨th | ⟨_, e⟩, nl⟩, z⟩
    · exact .inl ⟨⟨th, nl⟩, z⟩
    · exact .inr e
  · rintro (⟨⟨th, nl⟩, z⟩ | rfl)
    · exact ⟨⟨.inl th, nl⟩, z⟩
    · have nl : ¬ t.leaves := by rintro ⟨_, _, e⟩; exact f.not_ (v := .leave _ _) nofun e
      exact ⟨⟨.inr ⟨rfl, rfl⟩, nl⟩, some_.imp id fun ⟨b, l⟩ => ⟨b, l, f.hears b l.1.1⟩⟩
theorem saves {p : Part} (n m : Record) : Saves (Theirs named secret (.record s :: h) w p) n m ↔ Saves (Theirs named secret h w p) n m :=
  or_congr .rfl (and_congr_right fun ne => exists_congr fun u => ⟨fun ⟨x, y⟩ => ⟨((f.theirs p u).mp x).resolve_right fun e => ne (by rw [← y.1, e.2, f.part]), y⟩, fun ⟨x, y⟩ => ⟨(f.theirs p u).mpr (.inl x), y⟩⟩)
theorem letsBe {p : Part} (n : Record) (m) : LetsBe (Theirs named secret (.record s :: h) w p) n m ↔ LetsBe (Theirs named secret h w p) n m :=
  exists_congr fun r => and_congr_right fun _ => or_congr .rfl (f.saves n r)
theorem hits {p : Part} {x n g t} : Hits (Read named secret (.record s :: h) w) (Last named secret (.record s :: h) w) (Theirs named secret (.record s :: h) w p) x n g t ↔ Hits (Read named secret h w) (Last named secret h w) (Theirs named secret h w p) x n g t := by
  unfold Hits; rw [f.last.1, f.letsBe, f.read]
  refine ⟨fun ⟨r, p, z⟩ => ⟨r.resolve_right fun e => ?_, p, z⟩, fun ⟨r, z⟩ => ⟨.inl r, z⟩⟩
  subst e; rcases p with ⟨_, e⟩ | ⟨_, _, e⟩
  · exact f.not_ (v := .shut _ _) nofun e
  · exact f.not_ (v := .leave _ _) nofun e
/-- Whatever nobody signed who had heard of `s`, and any device but `d`, unless `d` is an agent's. -/
def Safe (s : Record) (d : Device) (o : Option (List Right)) (x : Device) (n : Option Record) : Prop := (∀ r, n = some r → s.name ∉ r.heard) ∧ (n = none → x ≠ d ∨ o ≠ none)
omit f in
theorem safe_some {x : Device} {r : Record} (hd : s.name ∉ r.heard) : Safe s d o x (some r) := ⟨fun _ e => Option.some.inj e ▸ hd, fun e => nomatch e⟩
theorem way {p : Part} {x n g} (sf : Safe s d o x n) : Way (Read named secret h w) (Last named secret h w) (FirstOf named secret h w) (Theirs named secret h w p) x n g ↔ Way (Read named secret (.record s :: h) w) (Last named secret (.record s :: h) w) (FirstOf named secret (.record s :: h) w) (Theirs named secret (.record s :: h) w p) x n g := by
  cases g with
  | none => unfold Way FirstOf; rw [f.last.2]
  | some t =>
    simp only [Way, f.last.1, f.read]
    refine or_congr ⟨fun ⟨r, z⟩ => ⟨.inl r, z⟩, fun ⟨r, z⟩ => ⟨r.resolve_right fun e => ?_, z⟩⟩ (and_congr_right fun _ => or_congr .rfl (exists_congr fun r => and_congr_right fun _ => (f.saves t r).symm))
    subst e
    cases n with
    | none => obtain ⟨_, e⟩ := z.2.1; rw [f.body] at e; cases e; exact (sf.2 rfl).elim (fun z => z rfl) fun z => z rfl
    | some r => exact sf.1 r rfl (z.2.2 r rfl)
theorem safe_old {t : Record} (th : Read named secret h w t) : Safe s d o t.device (some t) := (safe_some (f.deaf t ⟨.inl th.1.1.1.1.1, th.1.1.1.1.2⟩).2)
/-- **What stood stands, and what did not does not.** -/
theorem says {p : Part} {b A x n} (sf : Safe s d o x n) : Says named secret (.record s :: h) w (Theirs named secret (.record s :: h) w p) b A x n none ↔ Says named secret h w (Theirs named secret h w p) b A x n none := by
  constructor <;> intro st
  · refine sim (Safe s d o) (fun sf => (f.way sf).symm) (fun {x n t} sf wy => ⟨by rw [f.last.1], fun nb => ?_⟩) (fun _ _ => f.hits) (fun {t} r => ?_) st sf no_way A fun _ _ => .rfl
    · have wy := (f.way sf).mpr wy
      exact f.safe_old (wy.resolve_right fun z => nb (by rw [f.last.1]; exact z.1)).1
    · rcases (f.read t).mp r with r | e
      · exact f.safe_old r
      · subst e; exact (safe_some f.itself)
  · refine sim (Safe s d o) (fun sf => f.way sf) (fun {x n t} sf wy => ⟨by rw [f.last.1], fun nb => f.safe_old (wy.resolve_right fun z => nb z.1).1⟩) (fun _ _ => f.hits.symm) (fun r => f.safe_old r) st sf no_way A fun _ _ => .rfl
theorem gone (l) : Gone named secret (.record s :: h) w l ↔ Gone named secret h w l := by
  unfold Gone
  constructor
  · rintro ⟨th, aw, k, n, b, z⟩
    have th := (f.word b nofun).mp th
    rw [f.last.1] at aw
    exact ⟨th, aw, k, n, b, z.imp (f.says (safe_some (f.deaf l ⟨.inl th.1.1.1, th.1.1.2⟩).2)).mp fun ⟨z, e, op⟩ => ⟨z, e, (f.opens l z).mp op⟩⟩
  · rintro ⟨th, aw, k, n, b, z⟩
    rw [f.last.1]
    exact ⟨(f.word b nofun).mpr th, aw, k, n, b, z.imp (f.says (safe_some (f.deaf l ⟨.inl th.1.1.1, th.1.1.2⟩).2)).mpr fun ⟨z, e, op⟩ => ⟨z, e, (f.opens l z).mpr op⟩⟩
/-- **She has the device that she let in**, if it is no agent's, and every other one is hers or not as before. -/
theorem in_other {x : Device} (ne : x ≠ d ∨ o ≠ none) : In named secret (.record s :: h) w x ↔ In named secret h w x :=
  and_congr (f.says ⟨fun _ e => (nomatch e), fun _ => ne⟩) (forall_congr' fun l => not_congr (f.gone l))
theorem in_new (e : o = none) : In named secret (.record s :: h) w d := by
  subst e
  have rs : Read named secret (.record s :: h) w s := (f.read s).mpr (.inr rfl)
  have ns : ¬ Last named secret (.record s :: h) w s := by rintro ⟨⟨_, _, _, b, _⟩, _⟩; exact f.not_ (v := .begin_ _ _) nofun b
  have st : Says named secret (.record s :: h) w (Theirs named secret (.record s :: h) w everywhere) true [] s.device (some s) none := (f.says (safe_some f.itself)).mpr
    (stands_new f.in_.1 fun t z => f.hears t (z.elim (·.1.1.1) (·.1.1)))
  have no : ∀ t, ¬ Hits (Read named secret (.record s :: h) w) (Last named secret (.record s :: h) w) (Theirs named secret (.record s :: h) w everywhere) d none (some s) t := fun t x => by
    have x := f.hits.mp x
    exact (x.2.2.2 s rfl).1 (fun y => ns (f.last.1 ▸ y)) (f.hears t x.1.1.1)
  exact ⟨.yes _ _ _ (some s) (.inl ⟨rs, ns, ⟨k, f.body⟩, fun _ e => nomatch e⟩) (fun t e _ => by cases e; exact st) (fun t x => (no t x).elim) fun t x => (no t x).elim, fun l g => f.in_.2 l ((f.gone l).mp g)⟩
theorem stands {r : Record} (dv : r.device ≠ d) (hd : s.name ∉ r.heard) : StandsAs named secret (.record s :: h) w r ↔ StandsAs named secret h w r := by
  unfold StandsAs After Left
  rw [f.dev dv, f.last.1, f.last.2]; simp only [f.saves, f.gone, f.letsBe]
  exact and_congr .rfl (f.says (safe_some hd))
theorem old_word {t : Record} {p : Part} (hr : ¬ (t = s)) : Theirs named secret (.record s :: h) w p t ↔ Theirs named secret h w p t := (f.theirs p t).trans (or_iff_left fun e => hr e.2)
omit f in
theorem read_head {t : Record} (r : Read named secret h w t) : Head h t := ⟨.inl r.1.1.1.1.1, r.1.1.1.1.2⟩
theorem agent {r : Record} (hd : s.name ∉ r.heard) : ByAgent named secret (.record s :: h) w r ↔ ByAgent named secret h w r := by
  unfold ByAgent After Left
  rw [f.last.1, f.last.2]; simp only [f.saves, f.gone, f.letsBe]
  refine and_congr_right fun _ => and_congr_right fun _ => exists_congr fun t => exists_congr fun l => ?_
  constructor
  · rintro ⟨th, st, le, hr, z⟩
    have ne : t ≠ s := fun e => hd (e ▸ hr)
    have th := (f.old_word ne).mp th
    have ht : Head h t := ⟨.inl th.1.1.1, th.1.1.2⟩
    exact ⟨th, (f.stands (f.fresh t ht th.2.1) (f.deaf t ht).2).mp st, le, hr, fun u x => (f.says (safe_some (f.deaf u (read_head x.1)).2)).mp (by
      have y := f.hits.mpr x; rw [f.last.1] at y; have y := z u y; exact y)⟩
  · rintro ⟨th, st, le, hr, z⟩
    have ht : Head h t := ⟨.inl th.1.1.1, th.1.1.2⟩
    refine ⟨(f.theirs _ t).mpr (.inl th), (f.stands (f.fresh t ht th.2.1) (f.deaf t ht).2).mpr st, le, hr, fun u x => ?_⟩
    have x := f.hits.mp (by rw [f.last.1]; exact x)
    exact (f.says (safe_some (f.deaf u (read_head x.1)).2)).mpr (z u x)
theorem lent {r : Record} (hd : s.name ∉ r.heard) (x) : Lent named secret (.record s :: h) w r x ↔ Lent named secret h w r x := by
  refine exists_congr fun t => exists_congr fun l => ?_
  constructor
  · rintro ⟨th, st, le, hr, m⟩
    have ne : t ≠ s := fun e => hd (e ▸ hr)
    have th := th.imp (f.old_word ne).mp (f.old_word ne).mp
    have a : Here h t ∧ t.who = w := th.elim (fun z => ⟨z.1.1, z.2.1⟩) fun z => ⟨z.1.1, z.2.1⟩
    have ht : Head h t := ⟨.inl a.1.1, a.1.2⟩
    exact ⟨th, (f.stands (f.fresh t ht a.2) (f.deaf t ht).2).mp st, le, hr, m⟩
  · rintro ⟨th, st, le, hr, m⟩
    have a : Here h t ∧ t.who = w := th.elim (fun z => ⟨z.1.1, z.2.1⟩) fun z => ⟨z.1.1, z.2.1⟩
    have ht : Head h t := ⟨.inl a.1.1, a.1.2⟩
    exact ⟨th.imp (fun z => (f.theirs _ t).mpr (.inl z)) fun z => (f.theirs _ t).mpr (.inl z), (f.stands (f.fresh t ht a.2) (f.deaf t ht).2).mpr st, le, hr, m⟩
/-- **So nothing that is here becomes evidence, or ceases to be.** -/
theorem turns {r : Record} (hr : r.who = w → Head h r) : ¬ (ownDevices named secret).Turns h s r := by
  by_cases e : r.who = w
  rotate_left
  · exact (ownDevices_good named secret).own fun q => e (q.trans f.who)
  have old := hr e
  subst e
  have hd := (f.deaf r old).2
  have dv := f.fresh r old rfl
  have st := f.stands (r := r.mum) dv hd
  have ke : Kept named secret (.record s :: h) r ↔ Kept named secret h r := and_congr (imp_congr_right fun _ => f.real dv) (imp_congr_right fun _ => or_congr st (f.agent hd))
  refine fun tr => tr ⟨ke, and_congr (or_congr (f.dev dv) (and_congr_right fun _ => exists_congr fun t => exists_congr fun l => ?_)) (not_congr ke), fun x => imp_congr_right fun _ => imp_congr_right fun _ => or_congr st (f.lent hd x)⟩
  constructor
  · rintro ⟨th, kn, le, m⟩
    have th := (f.old_word fun e => hd (e ▸ m)).mp th
    exact ⟨th, (f.dev (f.fresh t ⟨.inl th.1.1.1, th.1.1.2⟩ th.2.1)).mp kn, le, m⟩
  · rintro ⟨th, kn, le, m⟩; exact ⟨(f.theirs _ t).mpr (.inl th), known_up (fun _ => .tail _) kn, le, m⟩
end Lets_
end
end Mine

theorem devices_RIGHTS_30_lets (named : Who → Device → Prop) (secret : Who → Key) {a : Deciding} (I : a.Inner) : RIGHTS_30_lets (devices named secret a) := by
  intro h s w d k o _ si e b fresh
  have it : s.name ∉ s.heard := fun m => si.itself (Mine.heard_told m)
  have f : Mine.Lets_ named secret h w s d k o := { here := si.here, part := si.part, who := e, body := b, in_ := e ▸ si.signs, itself := it, fresh := fresh
                                                    hears := fun t x => si.hears t x.1.1 (Sieve.sways_word x.2.2.1) (.inr x.1.2), deaf := fun t x => have ⟨n, z⟩ := si.new t x; ⟨n, fun m => z (Mine.heard_told m)⟩ }
  have ks : (ownDevices named secret).keeps (.record s :: h) s := ⟨fun _ => Mine.real_on (Mine.known_up (fun _ => .tail _) (Mine.in_known si.signs)) (Mine.bare b trivial), fun n => absurd ⟨_, b, .inl rfl⟩ n⟩
  have ⟨m, n⟩ := devices_still named secret I (w := w) (P := fun _ => True) b rfl si.hears si.new ks fun r hr => f.turns fun e => hr e trivial
  exact ⟨⟨ks, I.free (Sieve.sift_here.mpr ⟨⟨.head _, si.here⟩, ks⟩) b rfl⟩, ⟨fun x ne => f.in_other ne, f.in_new⟩, fun r x hr => m r x fun e _ => hr e, n⟩
end Ecrdt.One
