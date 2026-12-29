import Standing2
/-! **Nobody settles for good alone** (RIGHTS-15, question 8). What is settled stays so whatever turns up later, also that the phone on which it was said had been stolen. So a word that settles counts only once a second person has said the same, who may settle as well and had heard the first one.

    **A recovery secret does not take the place of the second person.** It did at first, for whoever is alone. Then Alice's father, who had begun her health record and was put out years ago, turned back everything that was ever in it, with his own sheet and four words. And whoever had photographed a sheet that was replaced long ago could do the same (`oneSheet_breaks_TWO_SETTLE`). No rule can let somebody settle alone as long as nobody else is there, and not
    later: what counts where nothing else is here counts for good, whatever turns up (`alone_is_for_ever`). **So whoever is alone in a document settles nothing.** They need nothing settled, because only their own devices are asked (question 2). And a document that names fewer than two people who may settle never settles anything. The library says so when it begins.

    **Whom it protects from, and whom not.** From one person, and from one stolen phone or sheet. Not from one who may settle and has a phone that was ever that of another one, however long ago it was shut out: what was settled with it years ago has to stay, and nobody can tell that from something that is signed today with an old date (11.10 in `clashes.tsv`). So before a device lets go of anything because it is settled, it asks, if one of the two words was signed on a device that it
    knows to be out. That is no question of what counts. **Nor does it protect from two who may settle and were both put out.** Nobody who may settle can ever be put out of that. So a document names people for it whom it trusts for good.

    **Of two who say the same, the word of the second counts**, and names the first among its reasons (`under`). So the first one never begins to count by what somebody else signs, and what counts rests on nothing but words that are for good (`Deciding.Lasting`).

    This stands in front of any way of deciding, and changes nothing but which words that settle count, or that let go of news. Who may settle says the one behind. That is fixed when the document begins, and nobody can be given it later: whoever is named to settle if the others are silent is one of these from the first day, and nothing protects a settling but that it takes two. -/
namespace Ecrdt.One

/-- It settles something, or lets go of news. Both are for good. -/
def Record.settles (s : Record) : Prop := (∃ q l, s.body = .says (.settle q l)) ∨ ∃ n, s.body = .says (.letGo n)
/-- `t` is why `s` counts: the same by somebody else, who may settle, and `s` names it. -/
def Seconds (named : List Who) (t s : Record) : Prop := t.part = s.part ∧ t.who ≠ s.who ∧ t.who ∈ named ∧ t.body = s.body ∧ t.name ∈ s.under
def Second (named : List Who) (h : List Fact) (s : Record) : Prop := s.settles → ∃ t, Here h t ∧ Seconds named t s
/-- **It takes two to settle**, in front of `a`. -/
def twoSettle (named : List Who) (a : Deciding) : Deciding := { a with
  counts := fun h s => a.counts h s ∧ Second named h s
  say := fun h s r x => a.say h s r x ∨ r.settles ∧ Seconds named s r }
/-- What says nothing about rights but that something is settled, changes nobody's, and switches no other word on or off. -/
def Deciding.Mute (a : Deciding) : Prop := ∀ {h s}, s.settles → ¬ a.tells h s → (∀ r x, a.may (.record s :: h) r x ↔ a.may h r x) ∧ (∀ w p x, a.now (.record s :: h) w p x ↔ a.now h w p x) ∧ (∀ w p, a.most (.record s :: h) w p = a.most h w p) ∧ ∀ t, t ≠ s → (a.counts (.record s :: h) t ↔ a.counts h t)

section
variable {named : List Who} {a : Deciding} {h : List Fact}
local notation "b" => twoSettle named a
theorem settles_says {s : Record} (z : s.settles) : ∃ v, s.body = .says v ∧ v.lasts = true ∧ v.takes = some .settle ∧ v.sways = false := by
  rcases z with ⟨_, _, e⟩ | ⟨_, e⟩ <;> exact ⟨_, e, rfl, rfl, rfl⟩
theorem counts_both {s : Record} (n : ¬ s.settles) : (b).counts h s ↔ a.counts h s := and_iff_left fun z => absurd z n
theorem not_settles {s : Record} {v} (e : s.body = .says v) (n : v.takes ≠ some .settle) : ¬ s.settles := fun z => by obtain ⟨_, e', _, t, _⟩ := settles_says z; rw [e] at e'; cases e'; exact n t
theorem took_two {s : Record} : (b).TookOver h s ↔ a.TookOver h s :=
  exists_congr fun _ => exists_congr fun _ => exists_congr fun _ => ⟨fun ⟨c, z⟩ => ⟨c.1, z⟩, fun ⟨c, z⟩ => ⟨(counts_both (not_settles z.2 nofun)).mpr c, z⟩⟩
theorem heir_two {p w} : (b).Heir h p w ↔ a.Heir h p w := by
  constructor <;> intro x
  · induction x with
    | first w is => exact .first w is
    | handed s w k l hs e _ ih => exact .handed s w k l hs e ih
    | followed s w d hs e _ t ih => exact .followed s w d hs e ih (took_two.mp t)
  · induction x with
    | first w is => exact .first w is
    | handed s w k l hs e _ ih => exact .handed s w k l hs e ih
    | followed s w d hs e _ t ih => exact .followed s w d hs e ih (took_two.mpr t)
theorem brings_two {s w x} : (b).Brings h s w x ↔ a.Brings h s w x := by
  refine exists_congr fun v => and_congr_right fun _ => ?_
  cases v <;> first | exact .rfl | exact and_congr .rfl (exists_congr fun _ => heir_two) | exact and_congr .rfl (and_congr .rfl took_two)
theorem had_two {w x} : (b).Had h w x ↔ a.Had h w x := by
  constructor <;> intro y
  · induction y with
    | first w x is => exact .first w x is
    | given s w x v hs e is _ _ t ih => exact .given s w x v hs e (brings_two.mp is) t ih
    | manages w x _ ih => exact .manages w x ih
  · induction y with
    | first w x is => exact .first w x is
    | given s w x v hs e is _ _ t ih => exact .given s w x v hs e (brings_two.mpr is) t ih
    | manages w x _ ih => exact .manages w x ih
theorem moves_two {s} : (b).Moves h s ↔ a.Moves h s := and_congr .rfl (and_congr .rfl had_two)
theorem against_two {w} : (b).Against h w ↔ a.Against h w := by
  unfold Deciding.Against; simp only [moves_two]; exact .rfl
theorem unopposed_two {p w o} (x : (b).Unopposed h p w o) : a.Unopposed h p w o := by
  induction x with
  | first w is no => exact .first w is fun y => no (against_two.mpr y)
  | given g l w by_ each many nd heard knew _ no ih => exact .given g l w by_ (fun s m => have ⟨x, y, z⟩ := each s m; ⟨x.1, y, z⟩) many nd heard knew ih fun y => no (against_two.mpr y)
theorem again_two {p k} (x : a.Again p h k) : (b).Again p h k := by
  induction x with
  | self => exact .self
  | more k c z l _ is none_ home_ says ih => exact .more k c z l ih is none_ home_ says
theorem second_up {k : List Fact} (up : ∀ {t}, Here h t → Here k t) {s} (z : Second named h s) : Second named k s := fun e => (z e).imp fun _ t => ⟨up t.1, t.2⟩
/-- One more record that is no reason for it. -/
theorem second_more {s r : Record} (no : ¬ (r.settles ∧ Seconds named s r)) : Second named (.record s :: h) r ↔ Second named h r :=
  ⟨fun z e => have ⟨t, ht, st⟩ := z e; ⟨t, ⟨(List.mem_cons.mp ht.1).resolve_left fun q => (by cases q; exact no ⟨e, st⟩), ht.2⟩, st⟩, second_up fun ht => ⟨.tail _ ht.1, ht.2⟩⟩
theorem second_word {s r : Record} (st : Seconds named s r) (e : r.settles) : ∃ v, s.body = .says v ∧ v.takes = some .settle := by
  obtain ⟨v, bv, _, t, _⟩ := settles_says e; exact ⟨v, st.2.2.2.1.trans bv, t⟩
theorem twoSettle_lawful (L : a.Lawful) (M : a.Mute) : (b).Lawful where
  entitled c e t := L.entitled c.1 e t
  here c := L.here c.1
  near {p h k} s := by
    have ⟨x, y, z⟩ := L.near s
    refine ⟨fun r n => and_congr (x r n) ?_, y, z⟩
    have here : ∀ {t}, Seconds named t r → (Here h t ↔ Here k t) := fun {t} st =>
      ⟨fun a => ⟨(s (.record t) ⟨a.2, st.1 ▸ n⟩).mp a.1, a.2⟩, fun a => ⟨(s (.record t) ⟨a.2, st.1 ▸ n⟩).mpr a.1, a.2⟩⟩
    exact forall_congr' fun _ => exists_congr fun t => ⟨fun ⟨a, st⟩ => ⟨(here st).mp a, st⟩, fun ⟨a, st⟩ => ⟨(here st).mpr a, st⟩⟩
  device := L.device
  one := L.one
  idle {h s} w t no := by
    by_cases e : s.settles
    · have ⟨x, y, _⟩ := M e t; exact ⟨x, y⟩
    · exact L.idle w t fun c => no ⟨c, fun z => absurd z e⟩
  quiet w no := L.quiet w (not_or.mp no).1
  steady {h s t} w ne no := and_congr (L.steady w ne fun x y => no x (.inl y)) (second_more (not_or.mp (no .add)).2)
  reading := L.reading
  still {h x} act t := by
    have ⟨y, z⟩ := L.still act t
    refine ⟨fun s => and_congr (y s) ?_, z⟩
    by_cases e : s.settles
    · exact second_more fun st => act (have ⟨v, q, _⟩ := second_word st.2 st.1; ⟨v, q⟩)
    · exact ⟨fun _ z => absurd z e, fun _ z => absurd z e⟩
  somebody := L.somebody
  settled e c later := ⟨L.settled e c.1 later, second_up (fun ht => ⟨List.mem_append_left _ ht.1, ht.2⟩) c.2⟩
  dropped e c later := ⟨L.dropped e c.1 later, second_up (fun ht => ⟨List.mem_append_left _ ht.1, ht.2⟩) c.2⟩
  bound {h s} w t no := by
    by_cases e : s.settles
    · exact (M e t).2.2.1
    · exact L.bound w t fun c => no ⟨c, fun z => absurd z e⟩
  given nf cl := L.given nf cl
  nearby := L.nearby
  apart := L.apart
  readers := L.readers
/-- What it says of itself is so. -/
theorem twoSettle_frank (F : a.Frank) : (b).Frank where
  floor := F.floor
  measured {h x w p} n := by
    rcases F.measured n with y | ⟨s, m, hs, e, sy⟩ | y
    · exact .inl y
    · exact .inr (.inl ⟨s, m, hs, e, sy.imp (And.imp id .inl) id⟩)
    · exact .inr (.inr y)
  before := F.before
  testimony := F.testimony
  stranger t := (F.stranger t).imp had_two.mpr fun ⟨n, m, i⟩ => ⟨n, moves_two.mpr m, i⟩
  about {h s r x} w sy := by
    rcases sy with y | ⟨e, st⟩
    · refine (F.about w y).imp (Or.imp_left fun ⟨v, e, z⟩ => ⟨v, e, z.imp id (.imp id fun ⟨q, y, o, j, d⟩ => ⟨q, y, o, j, had_two.mpr d⟩)⟩) id
    · exact .inl (.inr (.inl (.own _ st.2.2.2.2)))
  source {h} := ⟨fun n => (F.source.1 n).imp had_two.mpr id, fun n => (F.source.2 n).imp had_two.mpr id⟩
  patient pl o := (F.patient pl o).imp id fun ⟨s, w, y, l, hs, e, z⟩ => ⟨s, w, y, l, hs, e, .inl z⟩
  over ac e no m ro un := F.over ac e no m (rooted_up (fun _ x _ _ => x.1) ro) (un.imp id fun ⟨g, t, l, c, z⟩ => ⟨g, t, l, c.1, z⟩)
  housed h ti := have ⟨k, x, z⟩ := F.housed h ti; ⟨k, again_two x, z⟩
  mine ne n := have ⟨c, f⟩ := F.mine ne n; ⟨(counts_both fun e => by
    -- What gives somebody something settles nothing.
    obtain ⟨v, q, la, t, _⟩ := settles_says e
    obtain ⟨v', q', z⟩ := f
    rw [q] at q'; cases q'
    rcases z with z | ⟨_, _, _, q'', _⟩
    · cases v <;> first | exact z | (cases la; done) | (cases t; done)
    · subst q''; cases t).mpr c, f⟩
  whose := ⟨F.whose.1, F.whose.2.1, fun o => heir_two.mpr (F.whose.2.2 o)⟩
  cause o := have ⟨s, t, ms, mt, z⟩ := F.cause o; ⟨s, t, moves_two.mpr ms, moves_two.mpr mt, z⟩
  calm {h p} ti un := by
    have ⟨c1, c2⟩ := F.calm ti un
    have su : ∀ {s}, ¬ (b).Succeeds h s → ¬ a.Succeeds h s := fun no ⟨t, y, w, d, m, z⟩ => no ⟨t, y, w, d, moves_two.mpr m, z⟩
    exact ⟨fun s x pr sw no => c1 s x ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩ sw (su no),
      fun s t x y le rs rt n1 n2 ms mt us ut => c2 s t x y le ⟨rs.here, rs.signs, rs.cites, rs.hears, rs.itself, rs.new⟩ ⟨rt.here, rt.signs, rt.cites, rt.hears, rt.itself, rt.new⟩ n1 n2 ms mt (su us) (su ut)⟩
  shown ti un ne bs bt ps pt rs rt := F.shown ti un ne bs bt ps pt ⟨rs.here, rs.signs, rs.cites, rs.hears, rs.itself, rs.new⟩ ⟨rt.here, rt.signs, rt.cites, rt.hears, rt.itself, rt.new⟩
  turns ti un bs bt ne ps pt rs rt := F.turns ti un bs bt ne ps pt ⟨rs.here, rs.signs, rs.cites, rs.hears, rs.itself, rs.new⟩ ⟨rt.here, rt.signs, rt.cites, rt.hears, rt.itself, rt.new⟩
  certain ti un := F.certain ti (unopposed_two un)
  mends := F.mends
/-- What a device writes has the force that it should have. That is asked of no word that settles: this takes two (`two_settle`). -/
theorem twoSettle_writes (W : a.Writes) : (b).Writes where
  cited ti n no pr := W.cited ti n no ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩
  said {h s v x} ti e t nx pl n no pr := by
    have ⟨q, c⟩ := W.said ti e t nx pl n no ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩
    refine ⟨q, (counts_both fun z => ?_).mpr c⟩
    obtain ⟨v', e', _, t', _⟩ := settles_says z
    unfold Record.from_ at e'; rw [e] at e'
    cases v <;> first | (cases e'; cases t'; done) | (cases e'; rw [t] at t'; cases t'; exact nx rfl)
  able h p E ti := by
    have ⟨k, ag, me, n, d, rest⟩ := W.able h p E ti
    refine ⟨k, again_two ag, me, n, d, rest.imp id fun ⟨no, all⟩ => ⟨no, fun s w x D on by_ at_ nw pl pr oth en sign => ?_⟩⟩
    have ⟨a1, a2⟩ := all s w x D on by_ at_ nw pl ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩ oth en sign
    exact ⟨fun ns e ow side => a1 ns e ow (side.imp id fun no y => no (had_two.mpr y)), a2⟩
  listed := W.listed
  spared {h w p x s l} ti hd e sp si pr un li il lists := by
    have ⟨c1, c2, c3⟩ := W.spared ti hd e sp si ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩ un li (fun n m => (il n m).imp id (.imp id fun f d y m c dp bd => f d y m ((counts_both (not_settles bd nofun)).mpr c) dp bd)) lists
    refine ⟨c1, c2, fun r hr nl ln => and_congr (c3 r hr nl ln) (second_more fun ⟨z, st⟩ => ?_)⟩
    obtain ⟨v, q, o⟩ := second_word st z
    rw [e] at q; cases q; cases o
  held {h w p x s l} e en no := by
    have ⟨x1, xo, x2⟩ := W.held e en fun g c y => no g ((counts_both fun z => ?_).mpr c) (y.imp id fun ⟨u, z⟩ => ⟨u, brings_two.mpr z⟩)
    · exact ⟨x1, xo, fun r e1 e2 n nb br => x2 r e1 e2 n (fun t l c q => nb t l ((counts_both (not_settles q nofun)).mpr c) q) fun ⟨t, c, z⟩ => br ⟨t, (counts_both fun y => by
        obtain ⟨_, e', _, t', _⟩ := settles_says y
        rcases z with z | ⟨_, _, _, _, z, _⟩ <;> rw [z] at e' <;> cases e' <;> cases t').mpr c, z⟩⟩
    · obtain ⟨v, e', la, t', _⟩ := settles_says z
      rcases y with ⟨_, _, _, _, q⟩ | ⟨_, v', q, y⟩ <;> rw [q] at e' <;> cases e'
      · cases t'
      · cases v <;> first | exact y | (cases la; done) | (cases t'; done)
  shared := W.shared
  joins ti e pr := W.joins ti e ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩
  narrow := W.narrow
/-- **It can stand in front of whatever can have a step in front, and have others in front of itself.** -/
theorem twoSettle_inner (I : a.Inner) (M : a.Mute) : (b).Inner where
  lawful := twoSettle_lawful I.lawful M
  frank := twoSettle_frank I.frank
  writes := twoSettle_writes I.writes
  lasting {h k s} z c up := ⟨I.lasting z c.1 up, fun e => have ⟨t, ht, st⟩ := c.2 e
    ⟨t, by obtain ⟨v, bv, la, _⟩ := settles_says e; exact up t v ht (st.2.2.2.1.trans bv) la, st⟩⟩
  free {h s v} x e y := (counts_both fun z => by obtain ⟨_, e', _, _, n⟩ := settles_says z; rw [e] at e'; cases e'; rw [y] at n; cases n).mpr (I.free x e y)
  acts := I.acts
  place := I.place
  silent := I.silent

/-! ## What people notice -/

/-- **Settling for good takes a second person who may settle too** (RIGHTS-15, question 8). Whoever has one stolen phone, also that of whoever stands first, or of somebody who was named to settle if the others are silent, settles nothing on the first day and on no other. Nor does whoever has one recovery sheet, their own or somebody else's, also if they were put out years ago. And no news that somebody waits for is let go of by one alone. -/
def TWO_SETTLE (a : Deciding) (named : List Who) : Prop :=
  (∀ h s, s.settles → a.counts h s → ∃ t, Here h t ∧ Seconds named t s) ∧
  -- And two who want the same get it: whoever is second signs the same, and names the first.
  ∀ h s t q l, s.body = .says (.settle q l) → Here h t → t.body = s.body → t.part = s.part → t.who ≠ s.who → t.who ∈ named → a.may (.record s :: h) t .settle → t.name ∈ s.under → s.doc = home → a.may (.record s :: h) s .settle → a.counts (.record s :: h) s
theorem two_settle (sure : ∀ h s q l, s.body = .says (.settle q l) → Here h s → a.may h s .settle → a.counts h s) : TWO_SETTLE (b) named :=
  ⟨fun _ _ e c => c.2 e, fun _ s t q l e ht bt pt wt nt _ it hs m => ⟨sure _ s q l e ⟨.head _, hs⟩ m, fun _ => ⟨t, ⟨.tail _ ht.1, ht.2⟩, pt, wt, nt, bt, it⟩⟩⟩
omit named in
/-- **Why nobody can settle alone, not even while they are alone.** Whatever somebody settles with nothing here but their own words (`h`) stays settled in every later history, whoever is there by then, and whatever became of that person. That is the law `settled`. So whoever could do it on the first day can do it ten years after they were put out: they show just that, and nobody can tell when it was signed. -/
theorem alone_is_for_ever (L : a.Lawful) {w : Who} {h : List Fact} {s : Record} {q l} (_own : ∀ r, Here h r → r.who = w) (says : s.body = .says (.settle q l)) (c : a.counts h s) (later : List Fact) : a.counts (h ++ later) s := L.settled says c later
end

/-! ## Behind it: managers in ranks, and managers who are all equal -/

theorem Placed.placed_mute (F : Founding) (g : Grouping) : (Placed.placed F g).Mute := fun {h s} e _ => by
  obtain ⟨v, bv, la, t, _⟩ := settles_says e
  have n : Ranks.aboutRight s = false := by unfold Ranks.aboutRight; rw [bv]; cases v <;> first | rfl | (cases t; done)
  have k : ∀ v, s.body = .says v → Placed.Word.stands v = false := fun v' q => by rw [bv] at q; cases q; cases v <;> first | rfl | (cases t; done) | (cases la; done)
  have all := fun p w n' x => Placed.hasR_all (g := g) (Placed.line_plain (F := F) (h := h) k p) (fun q => (Placed.same_beside n k p q).1) w n' x
  refine ⟨fun r x => all _ _ _ x, fun w p x => all p w none x, fun _ _ => rfl, fun r ne => and_congr ?_ (and_congr_right fun _ => ?_)⟩
  · exact ⟨fun z => ⟨(List.mem_cons.mp z.1).resolve_left fun e => ne (by cases e; rfl), z.2⟩, fun z => ⟨.tail _ z.1, z.2⟩⟩
  cases Ranks.aboutRight r with
  | true => exact (Placed.same_beside n k r.part r).1
  | false => exact and_congr (forall_congr' fun v => forall_congr' fun x => forall_congr' fun _ => forall_congr' fun _ => all _ _ _ _) (Placed.inForce_plain k)
end Ecrdt.One
