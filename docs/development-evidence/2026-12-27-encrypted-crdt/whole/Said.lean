import Core
/-! **One more word that does not concern a record changes nothing about it** (`no_word`). Together with `no_say` this is the whole of GO-1: these two lists are all that can change a
    verdict. RIGHTS-3, RIGHTS-9, RIGHTS-24, CHEAT-3, CHEAT-5 and GO-4 ask for nothing else, whoever decides.

    A word that says how things stand concerns only what it is about (`Regards`). So whatever anybody says about one seat, one closing or one point is nothing to whoever typed a letter there. -/
namespace Ecrdt.One
variable {a : Deciding} {h : List Fact}

/-- Two stages with the same records, which agree on whatever a verdict about `r` goes by. -/
structure Near_ (S T : Stage) (r : Record) : Prop where
  there : T.there = S.there
  told : ∀ y, Under S r y → ∀ t v, t.body = .says v → Regards S y t v → (T.says t ↔ S.says t)
  own : ∀ t u, S.there t ∨ S.says t ∨ T.says t → S.there u ∨ S.says u ∨ T.says u → t.name = u.name → t = u
  rights : ∀ y, Under S r y → ∀ x, Takes S y x → (T.may y x ↔ S.may y x) ∧ (T.out y x ↔ S.out y x)
  once : ∀ y z, Under S r y → S.there z → ¬ z.isWord → z.who = y.who → (T.once z ↔ S.once z)
  most : ∀ y, Under S r y → T.most y.who = S.most y.who
  clouded : ∀ y, Under S r y → (T.clouded y ↔ S.clouded y)
section
variable {S T : Stage} {r : Record} (n : Near_ S T r) {y : Record} (u : Under S r y)
include n u

/-! ## Settled, late and closed -/

theorem listed_same {z : Record} (c : Climbs S y z) : Listed T z ↔ Listed S z :=
  exists_congr fun s => exists_congr fun _ => exists_congr fun _ => and_congr_left fun ⟨b, m⟩ => n.told y u s _ b (.inl ⟨z, c, m⟩)
theorem behind_same : Behind T y ↔ Behind S y := by
  refine exists_congr fun s => exists_congr fun q => exists_congr fun l => ?_
  constructor
  · rintro ⟨x, b, no, m, al, y', e, c⟩
    exact ⟨(n.told y u s _ b (.inr (.inr ⟨q, rfl, no⟩))).mp x, b, no, m, al, (n.told y u m _ c (by rw [Regards, e]; exact no)).mp y', e, c⟩
  · rintro ⟨x, b, no, m, al, y', e, c⟩
    exact ⟨(n.told y u s _ b (.inr (.inr ⟨q, rfl, no⟩))).mpr x, b, no, m, al, (n.told y u m _ c (by rw [Regards, e]; exact no)).mpr y', e, c⟩
theorem closes_same {e : Effect} (me : e ∈ y.effects) (c : Record) : Closes T e c ↔ Closes S e c := by
  constructor
  · rintro ⟨x, no, b, hs, l, d, cov⟩
    have ic : InClosing y b hs := ⟨e, me, cov⟩
    have x' := (n.told y u c _ d ic).mp x
    exact ⟨x', fun o ho bo => no o ((n.told y u o _ bo ⟨c, b, hs, l, x', rfl, d, ic⟩).mpr ho) bo, b, hs, l, d, cov⟩
  · rintro ⟨x, no, b, hs, l, d, cov⟩
    have ic : InClosing y b hs := ⟨e, me, cov⟩
    exact ⟨(n.told y u c _ d ic).mpr x, fun o ho bo => no o ((n.told y u o _ bo ⟨c, b, hs, l, x, rfl, d, ic⟩).mp ho) bo, b, hs, l, d, cov⟩
theorem prefer_same {e : Effect} (me : e ∈ y.effects) {c : Record} (x : Closes S e c) : Preferred T c ↔ Preferred S c := by
  obtain ⟨x, _, b, hs, l, d, cov⟩ := x
  exact exists_congr fun s => and_congr_left fun bs => n.told y u s _ bs (.inl ⟨c, b, hs, l, x, rfl, d, e, me, cov⟩)
theorem shut_same {e : Effect} (me : e ∈ y.effects) : ShutOff T y e ↔ ShutOff S y e := by
  have cs := closes_same n u me
  have ss : ∀ c, Shuts T e c ↔ Shuts S e c := fun c => and_congr (cs c) (forall_congr' fun d => imp_congr (cs d) .rfl)
  have fs : Final T y ↔ Final S y := exists_congr fun s => and_congr_left fun b => n.told y u s _ b (Eq.refl _)
  refine and_congr .rfl (and_congr (not_congr (listed_same n u .self)) (and_congr (not_congr fs) (and_congr (exists_congr ss) (not_congr (exists_congr fun c => ?_)))))
  rw [ss c]
  refine and_congr_right fun sc => and_congr_right fun _ => or_congr (prefer_same n u me sc.1) (forall_congr' fun d => ?_)
  rw [ss d]; exact forall_congr' fun sd => not_congr (prefer_same n u me sd.1)

/-! ## Claims -/
section
variable {c : Claim} (cl : y.claims = some c)
include cl
/-- What a word says about the thing that is claimed is of its business. -/
theorem tell_terms {t : Record} {g ds need most sh} (b : t.body = .says (.terms g ds need most sh)) (same : t.name = c.terms ∨ Regarding S c.terms g) : T.says t ↔ S.says t := n.told y u t _ b ⟨c, cl, same⟩
theorem name_same (g : Id) : Regarding T c.terms g ↔ Regarding S c.terms g :=
  exists_congr fun t => exists_congr fun ds => exists_congr fun need => exists_congr fun most => exists_congr fun sh => and_congr_left fun ⟨e, b⟩ =>
    or_congr (by rw [n.there]) (tell_terms n u cl b (.inl e))
variable {g : Id} (base : Regarding S c.terms g)
include base
theorem about_same (m : Name) : Regarding T m g ↔ Regarding S m g :=
  exists_congr fun t => exists_congr fun ds => exists_congr fun need => exists_congr fun most => exists_congr fun sh => and_congr_left fun ⟨_, b⟩ =>
    or_congr (by rw [n.there]) (tell_terms n u cl b (.inr base))
theorem rival_same {z : Record} {m : Name} {k : Nat} (is : S.there z) (act : ¬ z.isWord) (cz : z.claims = some ⟨m, k⟩) (same : Regarding S m g) : Listed T z ↔ Listed S z :=
  exists_congr fun s => exists_congr fun _ => exists_congr fun _ => and_congr_left fun ⟨b, i⟩ => n.told y u s _ b (.inr (.inl ⟨z, c, g, k, is, act, cl, base, ⟨m, cz, same⟩, i⟩))
/-- The terms `m` that are about that thing hold on both sides, or on neither. -/
theorem terms_same {m : Name} (same : Regarding S m g) (ds : List Who) (need left : Nat) (sh : List (Who × Nat)) : Terms T m ds need left sh ↔ Terms S m ds need left sh := by
  obtain ⟨t, d1, n1, m1, s1, ht, et, bt⟩ := same
  have ht : S.there t ∨ S.says t ∨ T.says t := ht.imp id .inl
  have pref : ∀ {s d1 n1 m1 s1}, S.says s → s.body = .says (.terms g d1 n1 m1 s1) → (Preferred T s ↔ Preferred S s) := fun {s d1 n1 m1 s1} hs bs =>
    exists_congr fun p => and_congr_left fun bp => n.told y u p _ bp (.inr ⟨s, c, g, d1, n1, m1, s1, hs, rfl, cl, base, bs⟩)
  have holds : ∀ {s d1 n1 m1 s1}, S.says s → s.body = .says (.terms g d1 n1 m1 s1) → (Holds T s g ↔ Holds S s g) := fun {s d1 n1 m1 s1} hs bs => by
    refine forall_congr' fun t => forall_congr' fun d => forall_congr' fun n1 => forall_congr' fun m1 => forall_congr' fun s1 => ?_
    constructor
    · intro f ht pt bt; exact (f ((tell_terms n u cl bt (.inr base)).mpr ht) pt bt).imp id fun ⟨p, q⟩ => ⟨(pref hs bs).mp p, fun q' => q ((pref ht bt).mpr q')⟩
    · intro f ht pt bt; have ht' := (tell_terms n u cl bt (.inr base)).mp ht; exact (f ht' pt bt).imp id fun ⟨p, q⟩ => ⟨(pref hs bs).mpr p, fun q' => q ((pref ht' bt).mp q')⟩
  refine exists_congr fun s => exists_congr fun g' => exists_congr fun most => ?_
  constructor
  · rintro ⟨⟨hs, ps⟩, e, b, ho, rest⟩
    cases n.own s t (.inr (.inr hs)) ht (e.trans et.symm); rw [b] at bt; cases bt
    have hs' := (tell_terms n u cl b (.inr base)).mp hs
    exact ⟨⟨hs', ps⟩, e, b, (holds hs' b).mp ho, rest⟩
  · rintro ⟨⟨hs, ps⟩, e, b, ho, rest⟩
    cases n.own s t (.inr (.inl hs)) ht (e.trans et.symm); rw [b] at bt; cases bt
    exact ⟨⟨(tell_terms n u cl b (.inr base)).mpr hs, ps⟩, e, b, (holds hs b).mpr ho, rest⟩
theorem sooner_same {z w : Record} {m : Name} {k j : Nat} (same : Regarding S m g) (z_ : z = y ∨ S.there z ∧ ¬ z.isWord ∧ Listed S z ∧ z.claims = some ⟨m, j⟩) (cw : w.claims = some ⟨m, k⟩) :
    Sooner T z w ↔ Sooner S z w := by
  unfold Sooner; rw [n.there]
  refine and_congr_right fun is => and_congr_right fun act => and_congr_right fun who => ?_
  rw [rival_same n u cl base is act cw same]
  rcases z_ with rfl | ⟨iz, az, lz, cz⟩
  · rw [listed_same n u .self, n.once z w u is act who]
  · have lz' := (rival_same n u cl base iz az cz same).mpr lz
    simp only [lz, lz', not_true_eq_false, false_and]
theorem share_same {z : Record} {m : Name} {j : Nat} (same : Regarding S m g) (z_ : z = y ∨ S.there z ∧ ¬ z.isWord ∧ Listed S z ∧ z.claims = some ⟨m, j⟩) : Shared T z ⟨m, j⟩ ↔ Shared S z ⟨m, j⟩ := by
  unfold Shared; simp only [terms_same n u cl base same]
  refine exists_congr fun ds => exists_congr fun need => exists_congr fun left => exists_congr fun sh => exists_congr fun much => and_congr_right fun _ => and_congr_right fun _ => ?_
  exact forall_congr' fun l => forall_congr' fun _ => imp_congr (forall_congr' fun x => forall_congr' fun _ => and_congr_left fun cw => sooner_same n u cl base same z_ cw) .rfl
omit base
theorem shared_same : Shared T y c ↔ Shared S y c := by
  constructor
  · rintro ⟨ds, need, left, sh, much, tm, rest⟩
    obtain ⟨g, r⟩ := terms_about tm
    have r := (name_same n u cl g).mp r
    exact (share_same n u cl r r (.inl rfl)).mp ⟨ds, need, left, sh, much, tm, rest⟩
  · rintro ⟨ds, need, left, sh, much, tm, rest⟩
    obtain ⟨g, r⟩ := terms_about tm
    exact (share_same n u cl r r (.inl rfl)).mpr ⟨ds, need, left, sh, much, tm, rest⟩
theorem spent_same (m : Name) (k : Nat) : Spent T c.terms m k ↔ Spent S c.terms m k := by
  constructor
  · rintro ⟨z, j, g, t, act, e, l, cz, r1, r2, no⟩
    have t := n.there ▸ t
    have r2 := (name_same n u cl g).mp r2; have r1 := (about_same n u cl r2 j).mp r1; have l := (rival_same n u cl r2 t act cz r1).mp l
    exact ⟨z, j, g, t, act, e, l, cz, r1, r2, fun s => no ((share_same n u cl r2 r1 (.inr ⟨t, act, l, cz⟩)).mpr s)⟩
  · rintro ⟨z, j, g, t, act, e, l, cz, r1, r2, no⟩
    exact ⟨z, j, g, n.there ▸ t, act, e, (rival_same n u cl r2 t act cz r1).mpr l, cz, (about_same n u cl r2 j).mpr r1, (name_same n u cl g).mpr r2,
      fun s => no ((share_same n u cl r2 r1 (.inr ⟨t, act, l, cz⟩)).mp s)⟩
theorem terms_own (ds : List Who) (need left : Nat) (sh : List (Who × Nat)) : Terms T c.terms ds need left sh ↔ Terms S c.terms ds need left sh := by
  constructor
  · intro tm; obtain ⟨g, r⟩ := terms_about tm; have r := (name_same n u cl g).mp r; exact (terms_same n u cl r r ..).mp tm
  · intro tm; obtain ⟨g, r⟩ := terms_about tm; exact (terms_same n u cl r r ..).mpr tm
theorem award_same (d : Who) (m : Name) (k : Nat) : Awarded T c.terms d m k ↔ Awarded S c.terms d m k := exists_congr fun s => and_congr_left fun ⟨_, b⟩ => n.told y u s _ b ⟨c, cl, rfl⟩
theorem quorum_same {P Q : Who → Prop} (e : ∀ d, P d ↔ Q d) : Quorum T c.terms P ↔ Quorum S c.terms Q := by unfold Quorum Sound; simp only [terms_own n u cl, award_same n u cl, e]
theorem won_same (m : Name) (k : Nat) : Won T c.terms m k ↔ Won S c.terms m k := quorum_same n u cl fun d => award_same n u cl d m k
theorem lost_same : Lost T y c ↔ Lost S y c := by
  unfold Lost
  refine or_congr ?_ (quorum_same n u cl fun d => exists_congr fun s => and_congr_left fun ⟨_, b⟩ => n.told y u s _ b (Eq.refl _))
  simp only [terms_own n u cl, shared_same n u cl, won_same n u cl, spent_same n u cl]
end

/-! ## Everything together -/

theorem ahead_same (z : Record) : Ahead T y z ↔ Ahead S y z := by
  unfold Ahead; rw [n.there]
  exact and_congr_right fun hz => and_congr_right fun act => and_congr_right fun hw => and_congr_left fun _ => n.once y z u hz act hw
omit u in
theorem takes_same (x : Right) : Takes T y x ↔ Takes S y x := by cases x <;> simp only [Takes, WritesOver, Other, n.there]
theorem levelled_same {z : Record} : Climbs S y z → (Levelled T z ↔ Levelled S z) := by
  intro c
  constructor <;> intro l
  · induction l with
    | settled z l => exact .settled z ((listed_same n u c).mp l)
    | zero z a b => exact .zero z a b
    | next z w a is one _ ih => have is := n.there ▸ is; exact .next z w a is one (ih (.up z w c is a))
  · induction l with
    | settled z l => exact .settled z ((listed_same n u c).mpr l)
    | zero z a b => exact .zero z a b
    | next z w a is one _ ih => exact .next z w a (n.there ▸ is) one (ih (.up z w c is a))
theorem raised_same {z : Record} : Climbs S y z → (Raised T z ↔ Raised S z) := by
  intro c
  constructor <;> intro l
  · induction l with
    | start z a b => exact .start z a b
    | jump z w a is ne => exact .jump z w a (n.there ▸ is) ne
    | on z w a is o _ ih => have is := n.there ▸ is; exact .on z w a is (fun l => o ((listed_same n u (.up z w c is a)).mpr l)) (ih (.up z w c is a))
  · induction l with
    | start z a b => exact .start z a b
    | jump z w a is ne => exact .jump z w a (n.there ▸ is) ne
    | on z w a is o _ ih => exact .on z w a (n.there ▸ is) (fun l => o ((listed_same n u (.up z w c is a)).mp l)) (ih (.up z w c is a))
theorem against_same (g : Ground) : Against T y g ↔ Against S y g := by
  cases g with
  | untrue => unfold Against Untrue Other; simp only [raised_same n u .self, n.there]
  | right => exact exists_congr fun x => by rw [takes_same n x]; exact and_congr_right fun t => (n.rights y u x t).2
  | late => exact behind_same n u
  | bound => unfold Against Over; rw [n.most y u]; simp only [ahead_same n u]
  | closed =>
    refine or_congr (and_congr_right fun _ => forall_congr' fun e => forall_congr' fun me => shut_same n u me) (and_congr_right fun _ => exists_congr fun e => and_congr_right fun me => shut_same n u me)
  | claim => exact exists_congr fun c => and_congr_right fun cl => lost_same n u cl
theorem clear_same : Clear T y ↔ Clear S y := by
  refine and_congr (forall_congr' fun x => ?_) (and_congr (forall_congr' fun g => not_congr (against_same n u g)) (forall_congr' fun c => forall_congr' fun cl => or_congr (won_same n u cl _ _) (shared_same n u cl)))
  rw [takes_same n x]; exact forall_congr' fun t => (n.rights y u x t).1
omit u in
theorem good_same : ∀ {y : Record}, Under S r y → (Good T y ↔ Good S y) := by
  intro y u
  constructor <;> intro g
  · induction g with
    | settled y made l => exact .settled y made ((listed_same n u .self).mp l)
    | fit y made clear sky known level found here rest ih =>
      have here : ∀ m ∈ y.needs, S.there (found m) ∧ (found m).name = m := n.there ▸ here
      exact .fit y made ((clear_same n u).mp clear) (fun c => sky ((n.clouded y u).mpr c)) (n.there ▸ known) ((levelled_same n u .self).mp level) found here fun m i => ih m i (.more y _ u (here m i).1 (by rw [(here m i).2]; exact i))
  · induction g with
    | settled y made l => exact .settled y made ((listed_same n u .self).mpr l)
    | fit y made clear sky known level found here rest ih =>
      exact .fit y made ((clear_same n u).mpr clear) (fun c => sky ((n.clouded y u).mp c)) (n.there ▸ known) ((levelled_same n u .self).mpr level) found (n.there ▸ here)
        fun m i => ih m i (.more y _ u (here m i).1 (by rw [(here m i).2]; exact i))
omit u in
theorem bad_same : ∀ {y : Record}, Under S r y → (Bad T y ↔ Bad S y) := by
  intro y u
  constructor <;> intro b
  · induction b with
    | unmade y no => exact .unmade y no
    | ground y g o is => exact .ground y g (fun l => o ((listed_same n u .self).mpr l)) ((against_same n u g).mp is)
    | rests y z o need is _ only ih =>
      have is : S.there z := n.there ▸ is
      exact .rests y z (fun l => o ((listed_same n u .self).mpr l)) need is (ih (.more y z u is need)) fun w tw nw gw => only w (n.there ▸ tw) nw ((good_same n (.more y w u tw (nw ▸ need))).mpr gw)
  · induction b with
    | unmade y no => exact .unmade y no
    | ground y g o is => exact .ground y g (fun l => o ((listed_same n u .self).mp l)) ((against_same n u g).mpr is)
    | rests y z o need is _ only ih =>
      refine .rests y z (fun l => o ((listed_same n u .self).mp l)) need (n.there ▸ is) (ih (.more y z u is need)) fun w tw nw gw => ?_
      have tw : S.there w := n.there ▸ tw
      exact only w tw nw ((good_same n (.more y w u tw (nw ▸ need))).mp gw)
end

/-- What a word that does not concern a record leaves as it was. First it is one more record that has no say. And then nothing that a verdict about `r` goes by follows from what it says. -/
theorem word_parts (law : a.Lawful) {r s : Record} (one : OneName (.record s :: h)) (w : s.isWord) (no : ¬ Concerns a h r s) :
    NoSay (stage a h r.part) r s ∧ Near_ ((stage a h r.part).with_ (At (.record s :: h) r.part)) (stage a (.record s :: h) r.part) r := by
  have eff : s.effects = [] := by obtain ⟨v, e⟩ := w; unfold Record.effects; rw [e]
  let S := stage a h r.part
  let M := S.with_ (At (.record s :: h) r.part)
  -- That it is here makes no difference, because nothing names it and it is no act.
  have p : Apart S r s := ⟨⟨fun _ _ _ _ _ _ _ act => absurd w act,
    fun y c g ds need most sh u cl b => ⟨fun e => no (.terms y c g ds need most sh u cl b (.inl e)), fun e => no (.terms y c g ds need most sh u cl b (.inr e))⟩⟩,
    fun y u => ⟨fun m => no (.named y u m), fun n e b at_ g _ => by rw [eff] at g; cases g⟩, fun y z u c e => no (.climbs y z u c e)⟩
  have q : NoSay S r s := { p with room := fun y u x => x.1 w }
  have up : ∀ z, S.there z → M.there z := fun _ => at_more.1
  have new : ∀ z, M.there z → S.there z ∨ Apart S r z := fun z t => (at_more.2 t).elim (fun e => .inr (e ▸ p)) .inl
  refine ⟨q, ?_⟩
  have under : ∀ {y : Record}, Under M r y → Under S r y := fun {y} u => by
    induction u with
    | self => exact .self
    | more y x _ is n ih => exact .more y x ih ((at_more.2 is).resolve_left fun e => (q.unnamed y ih).1 (.inr (e ▸ needs_names n))) n
  have climb : ∀ {y z : Record}, Under S r y → Climbs M y z → Climbs S y z := fun {y z} u c => by
    induction c with
    | self => exact .self
    | up z x _ is n ih => exact .up z x ih ((at_more.2 is).resolve_left fun e => q.climbs y z u ih (e ▸ n)) n
  have back : ∀ {t}, At (.record s :: h) r.part t → ¬ t.isWord → S.there t := fun {t} x act => (at_more.2 x).resolve_left fun e => act (e ▸ w)
  -- And neither does what it says.
  have near : Near_ M (stage a (.record s :: h) r.part) r := by
    refine ⟨rfl, fun y u t v b g => ?_, fun t u ht hu e => ?_, fun y u x tk => ?_, fun y z u hz act e => ?_, fun y u => ?_, fun y u => ?_⟩
    · refine and_congr_left fun near => Classical.byContradiction fun ne => no (.stands y t v (under u) near b ?_ ne)
      have ab : ∀ {c g}, y.claims = some c → (Regarding M c.terms g → Regarding S c.terms g) := fun cl => (terms_more up (no_rival new) (under u) cl _).mp
      have cl' : ∀ {c g}, y.claims = some c → Regarding S c.terms g → ∀ m, Regarding M m g → Regarding S m g := fun cl base m => (about_more up (no_rival new) (under u) cl base m).mp
      cases v with
      | settle p l => exact g.imp (fun ⟨z, c, i⟩ => ⟨z, climb (under u) c, i⟩) (Or.imp (fun ⟨z, c, g, k, hz, act, cl, base, ⟨m, cz, same⟩, i⟩ =>
          have base := ab cl base
          ⟨z, c, g, k, back hz act, act, cl, base, ⟨m, cz, cl' cl base m same⟩, i⟩) id)
      | point | close | reopen | final | award | lapse => exact g
      | prefer m => exact g.imp id fun ⟨d, c, g, ds, need, most, sh, x1, x2, cl, base, x3⟩ => ⟨d, c, g, ds, need, most, sh, x1, x2, cl, ab cl base, x3⟩
      | terms => obtain ⟨c, cl, e⟩ := g; exact ⟨c, cl, e.imp id (ab cl)⟩
      | _ => exact g
    · have here : ∀ {t}, M.there t ∨ M.says t ∨ (stage a (.record s :: h) r.part).says t → Here (.record s :: h) t := fun x =>
        x.elim (·.1) fun x => x.elim (fun x => have y := (law.here x.1).1; ⟨.tail _ y.1, y.2⟩) fun x => (law.here x.1).1
      exact one t u (here ht) (here hu) e
    · have tk : Takes S y x := (takes_more up new (under u) x).mp tk
      have := law.quiet (r := y) (x := x) w fun say => no (.right y x (under u) tk say)
      exact ⟨and_congr_right fun _ => this.1, and_congr_right fun _ => this.2.1⟩
    · refine and_congr_right fun _ => ?_
      have := law.quiet (r := z) (x := .add) w fun say => no (.room y z (under u) (back hz act) act e say)
      exact or_congr (this.2.2 rfl) this.1
    · exact Classical.byContradiction fun ne => no (.most y (under u) ne)
    · refine exists_congr fun p => exists_congr fun x => exists_congr fun ns => ?_
      have m : .newer p x ns ∈ h → y.name ∈ ns ∧ (x.reaches = true ∨ p.who = y.who) → (a.may (.record s :: h) p x ↔ a.may h p x) := fun i t => (law.quiet (r := p) (x := x) w fun say => no (.newer y p x ns (under u) i t.1 t.2 say)).1
      exact ⟨fun ⟨i, d, n, y, t⟩ => have i := (List.mem_cons.mp i).resolve_left (by simp); ⟨i, d, n, (m i t).mp y, t⟩, fun ⟨i, d, n, y, t⟩ => ⟨.tail _ i, d, n, (m i t).mpr y, t⟩⟩
  exact near
/-- **One more word that does not concern a record changes nothing about it**, whoever says it and whoever decides. -/
theorem no_word (law : a.Lawful) {r s : Record} (one : OneName (.record s :: h)) (w : s.isWord) (no : ¬ Concerns a h r s) :
    (Good (stage a (.record s :: h) r.part) r ↔ Good (stage a h r.part) r) ∧ (Bad (stage a (.record s :: h) r.part) r ↔ Bad (stage a h r.part) r) := by
  have ⟨q, near⟩ := word_parts law one w no
  have there := no_say q (T := At (.record s :: h) r.part) (fun _ => at_more.1) fun _ => at_more.2
  exact ⟨(good_same near .self).trans there.1, (bad_same near .self).trans there.2⟩
/-- And for each reason to refuse something, it is there after the word just if it was there before. -/
theorem word_keeps (law : a.Lawful) {r s : Record} (one : OneName (.record s :: h)) (w : s.isWord) (no : ¬ Concerns a h r s) :
    let S := stage a h r.part; let T := stage a (.record s :: h) r.part
    (∀ y, Under T r y ↔ Under S r y) ∧ ∀ y, Under S r y → (∀ g, Against T y g ↔ Against S y g) ∧ (∀ x, Takes T y x ↔ Takes S y x) ∧ ∀ c, y.claims = some c → (Shared T y c ↔ Shared S y c) := by
  intro S T
  have ⟨q, near⟩ := word_parts law one w no
  have up : ∀ z, S.there z → At (.record s :: h) r.part z := fun _ => at_more.1
  have new : ∀ z, At (.record s :: h) r.part z → S.there z ∨ Apart S r z := fun z t => (at_more.2 t).elim (fun e => .inr (e ▸ q.toApart)) .inl
  have fits := no_room q (T := At (.record s :: h) r.part) fun _ => at_more.2
  have u1 : ∀ {y}, Under S r y → Under T r y := fun u => by
    induction u with | self => exact .self | more y x _ is n ih => exact .more y x ih (up x is) n
  have u2 : ∀ {y}, Under T r y → Under S r y := fun u => by
    induction u with
    | self => exact .self
    | more y x _ is n ih => exact .more y x ih ((at_more.2 is).resolve_left fun e => (q.unnamed y ih).1 (.inr (e ▸ needs_names n))) n
  have um : ∀ {y}, Under S r y → Under (S.with_ (At (.record s :: h) r.part)) r y := fun u => by
    induction u with | self => exact .self | more y x _ is n ih => exact .more y x ih (up x is) n
  refine ⟨fun y => ⟨u2, u1⟩, fun y u => ⟨fun g => (against_same near (um u) g).trans ⟨against_down up new u fits, against_up up new u⟩, fun x => (takes_same near x).trans (takes_more up new u x),
    fun c cl => (shared_same near (um u) cl).trans ⟨shared_down up, (fits y u).2 c cl⟩⟩⟩
end Ecrdt.One
