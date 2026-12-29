import PlacedLate
import Layer4p
import Layer4c
import Devices1
import Standing4
import Letting
/-! **Every line about people, through every step of the row.** From the front: whoever left (`people`), everybody's own devices (`devices`), that it takes two to settle, that managers raise a bound, and people who came by an invitation. Behind that managers of either kind. Here is what each step does to the lines that do not follow from the laws alone. -/
namespace Ecrdt.One
section
variable {named : Who → Device → Prop} {secret : Who → Key} {a : Deciding}

/-! ## Whoever left -/

theorem left_not {h : List Fact} {w : Who} {d : Device} (on : (devices named secret a).acts h w d) : ¬ HasLeft named secret h w := fun l => l.2 d on
theorem left_else {h : List Fact} {s : Record} {w : Who} (ne : w ≠ s.who) : HasLeft named secret (.record s :: h) w ↔ HasLeft named secret h w := left_alike (Mine.alike_more fun x => ne x.1.symm)
theorem people_hands : SameHands (devices named secret a) (people named secret a) := ⟨people_manage, .rfl, rfl, rfl, rfl, rfl, people_proper, rfl, fun _ _ => .rfl⟩
theorem lone_stays {v : Word} (l : v.lone = true) : v.sways = false := by cases v <;> first | rfl | cases l
theorem people_clear (C : (devices named secret a).Clear) : (people named secret a).Clear where
  placed o := (C.placed o).imp people_had.mpr id
  keeps := C.keeps
  manned := have ⟨v, n⟩ := C.manned; ⟨v, people_manage.mpr n⟩
  said_near := C.said_near
  cites_near := C.cites_near
  decides ti n no oth en bt := by
    have ⟨ts, each, so⟩ := C.decides ti n.1 no ⟨oth.1, fun d m => ⟨(oth.2 d m).1.1, (oth.2 d m).2⟩⟩ (en.imp id fun f v o => f v (o.imp people_manage.mpr id)) ⟨fun v n => bt.1 v (people_manage.mpr n), fun v m => (bt.2.1 v m).imp And.left id, bt.2.2⟩
    exact ⟨ts, each, fun vs w => people_hands.reached.mpr (so vs (written_as people_proper rfl w))⟩
  together ti ne bt := by
    have ⟨ts, each, so⟩ := C.together ti ne ⟨fun v n => bt.1 v (people_manage.mpr n), fun v m => (bt.2.1 v m).imp And.left id, bt.2.2⟩
    exact ⟨ts, fun t m => ⟨(each t m).1.imp people_manage.mpr id, (each t m).2⟩, fun vs w => people_hands.reached.mpr (so vs (written_as people_proper rfl w))⟩
  meanwhile {h s y p v x w} ti op b lo near pr nv self name only no ne := by
    have l := left_more (named := named) (secret := secret) (h := h) (Sieve.no_sways fun u e => by rw [b] at e; cases e; exact lone_stays lo) v
    exact C.meanwhile ti op b lo near (people_proper pr) nv self name only no fun z => ne (and_congr z (or_congr .rfl (not_congr l)))
  goes_on {h s t p l m v x} ti un ne bs bt ps pt rs rt n1 n2 es et name n := by
    have l1 := left_more (named := named) (secret := secret) (h := h) (Sieve.stop_not bs) v
    have l2 := left_more (named := named) (secret := secret) (h := .record s :: h) (Sieve.stop_not bt) v
    exact ⟨C.goes_on ti un ne bs bt ps pt (people_proper rs) (people_proper rt) n1 n2 es et name n.1, n.2.imp id fun f z => f (l1.mp (l2.mp z))⟩
  because ti un ne bs bt ps pt rs rt := C.because ti un ne bs bt ps pt (people_proper rs) (people_proper rt)
/-- And the lines about devices are kept with whoever left taken off. -/
theorem people_lines (named : Who → Device → Prop) (secret : Who → Key) (I : a.Inner) : ForDevices named (Mine.Shows named secret) (people named secret a) := by
  have ⟨L, F, W, O⟩ := people_laws named secret I
  have D := devices_lines named secret I
  have speaks : ∀ {h s}, (people named secret a).Speaks h s → (devices named secret a).Speaks h s := fun s => ⟨s.here, s.part, s.signs, s.hears, s.itself, s.new⟩
  -- What becomes of somebody else's rights, or of theirs as long as they have a device.
  have now_ : ∀ {h : List Fact} {s : Record} {w q : Who} {p : Part} {x : Right}, s.who = w → (q = w → (∃ d, (devices named secret a).acts h w d) ∧ ∃ d, (devices named secret a).acts (.record s :: h) w d) → ((devices named secret a).now (.record s :: h) q p x ↔ (devices named secret a).now h q p x) →
      ((people named secret a).now (.record s :: h) q p x ↔ (people named secret a).now h q p x) := fun {h s w q p x} e dv n => and_congr n (or_congr .rfl (not_congr (by
    by_cases qw : q = w
    · have ⟨⟨d, y⟩, d', y'⟩ := dv qw; subst qw; exact iff_of_false (left_not y') (left_not y)
    · exact left_else (e ▸ qw))))
  exact {
    rights_18 := ⟨D.rights_18.1, W.held⟩
    rights_20 := D.rights_20
    rights_30 := fun {h s w d l} ti si e b => by
      have ⟨c, z⟩ := D.rights_30 ti (speaks si) e b
      exact ⟨c, fun all => have ⟨x, y, t⟩ := z all; ⟨x, y, fun every => have ⟨m, n⟩ := t every; ⟨m, fun q p r dv => now_ e (fun qw => ⟨⟨_, e ▸ si.signs⟩, dv qw⟩) (n q p r dv)⟩⟩⟩
    rights_30_after := D.rights_30_after
    rights_31 := fun {h s w k l} ti si e b => by
      have ⟨c, x, y, t⟩ := D.rights_31 ti (speaks si) e b
      exact ⟨c, x, y, fun every => have ⟨m, n⟩ := t every; ⟨m, fun q p r ne => now_ e (fun qw => absurd qw ne) (n q p r ne)⟩⟩
    rights_31_gone := D.rights_31_gone
    join_14 := D.join_14
    join_14_keeps := fun {h w} ti hd ap on => by
      have ⟨z, l, c, all⟩ := D.join_14_keeps ti hd ap on
      exact ⟨z, l, c, fun b b1 b2 b3 b4 b5 b6 b7 b8 => have ⟨y, m, n⟩ := all b b1 b2 b3 b4 b5 b6 b7 b8; ⟨y, m, fun q p r dv => now_ b3 (fun qw => ⟨dv qw, _, y⟩) (n q p r dv)⟩⟩
    rights_34 := D.rights_34
    claim_8 := owned_CLAIM_8 O
    cheat_8 := lawful_CHEAT_8 L W }

/-- To let in a device costs nothing, with whoever left taken off as well. -/
theorem people_RIGHTS_30_lets (named : Who → Device → Prop) (secret : Who → Key) (I : a.Inner) : RIGHTS_30_lets (people named secret a) := fun {h s w d k o} ti si e b fresh => by
  have ⟨c, ⟨ot, nw⟩, m, n⟩ := devices_RIGHTS_30_lets named secret I ti ⟨si.here, si.part, si.signs, si.hears, si.itself, si.new⟩ e b fresh
  refine ⟨c, ⟨ot, nw⟩, m, fun q p x => and_congr (n q p x) (or_congr .rfl (not_congr ?_))⟩
  by_cases qw : q = w
  · subst qw
    have old : (devices named secret a).acts h q s.device := e ▸ si.signs
    -- They have a device before and after.
    have new_ : ∃ y, (devices named secret a).acts (.record s :: h) q y := by
      by_cases z : s.device ≠ d ∨ o ≠ none
      · exact ⟨_, (ot _ z).mpr old⟩
      · have ⟨_, z⟩ := not_or.mp z; exact ⟨d, nw (Classical.not_not.mp z)⟩
    have ⟨_, y⟩ := new_
    exact iff_of_false (left_not y) (left_not old)
  · exact left_else (e ▸ qw)

/-! ## Invitations, behind the other steps (RIGHTS-23) -/

section
variable {b : Deciding}
/-- **A step that changes nothing about invitations, about who may do what, nor about which words of these kinds count.** -/
theorem same_RIGHTS_23 (c : ∀ {h s v}, s.body = .says v → v.takes ≠ some .settle → (b.counts h s ↔ a.counts h s)) (m : b.may = a.may) (n : b.now = a.now) (f : b.first = a.first) (an : b.anyone = a.anyone) (j : b.joint = a.joint) (ac : b.acts = a.acts) (had : ∀ {h w x}, b.Had h w x ↔ a.Had h w x) (pr : ∀ {h s x}, b.Proper h s x → a.Proper h s x)
    (R : RIGHTS_23 a) : RIGHTS_23 b := by
  intro h i ti on ci bi
  have ad : ∀ {s v}, b.Admits h i s v ↔ a.Admits h i s v := fun {s v} =>
    ⟨fun ⟨u, k, y, l, e, hu, z⟩ => ⟨u, k, y, l, e, (c z.2.2.2.1 nofun).mp hu, z⟩, fun ⟨u, k, y, l, e, hu, z⟩ => ⟨u, k, y, l, e, (c z.2.2.2.1 nofun).mpr hu, z⟩⟩
  have only : ∀ {w}, b.OnlyBy h i w → a.OnlyBy h i w := fun o => ⟨f ▸ o.1, fun s v hs bs g tk => ad.mp (o.2 s v hs bs g fun y e => had.mpr (tk y e))⟩
  have ad_says : ∀ {s v}, b.Admits h i s v → ∃ u w, s.body = .says (.admit u w) := fun ⟨u, _, _, _, _, _, _, _, _, _, _, _, _, bs, _⟩ => ⟨_, _, bs⟩
  obtain ⟨k, l, e, bi'⟩ := bi
  obtain ⟨r1, r2, r3, r4, r5, r6, r7⟩ := R h i ti on ((c bi' nofun).mp ci) ⟨k, l, e, bi'⟩
  rw [n, an, m, j, ac]
  refine ⟨fun w p x o ne no => have ⟨g, e, s, cs, z⟩ := r1 w p x (only o) ne no; ⟨g, e, s, (c (ad_says (ad.mpr z)).choose_spec.choose_spec nofun).mpr cs, ad.mpr z⟩,
    fun w v p q x y s u ow ov ne cs ms ad' => r2 w v p q x y s u (only ow) (only ov) ne ((c (ad_says ad').choose_spec.choose_spec nofun).mp cs) ms (ad.mp ad'),
    fun w p x d l' o cd md dp bd => r3 w p x d l' (only o) ((c bd nofun).mp cd) md dp bd, fun w p x d l' pr' bd => r4 w p x d l' (pr pr') bd, fun w p x y d l' o cd dp bd => r5 w p x y d l' (only o) ((c bd nofun).mp cd) dp bd,
    fun w p x s u o cs ms ad' all => r6 w p x s u (only o) ((c (ad_says ad').choose_spec.choose_spec nofun).mp cs) ms (ad.mp ad') fun s' v c' m' d => all s' v ((c (ad_says (ad.mpr d)).choose_spec.choose_spec nofun).mpr c') m' (ad.mpr d),
    fun w x s k' l' e' b' m' g mi nn cs ad' all wd st dv => r7 w x s k' l' e' b' m' g mi nn ((c (ad_says ad').choose_spec.choose_spec nofun).mp cs) (ad.mp ad') (fun s' v c' m' d => all s' v ((c (ad_says (ad.mpr d)).choose_spec.choose_spec nofun).mpr c') m' (ad.mpr d))
      (fun d m'' c' b'' => wd d m'' ((c b'' nofun).mpr c') b'') (fun d y m'' c' b'' => st d y m'' ((c b'' nofun).mpr c') b'') dv⟩
end
theorem behind_RIGHTS_23 (named' : List Who) (B : a.Ground) : RIGHTS_23 (twoSettle named' (raising (entries a))) :=
  same_RIGHTS_23 (fun e t => counts_both (not_settles e t)) rfl rfl rfl rfl rfl rfl had_two (fun pr => ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩)
    (same_RIGHTS_23 (a := entries a) (b := raising (entries a)) (fun _ _ => .rfl) rfl rfl rfl rfl rfl rfl had_raise (fun pr => ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩) (entries_RIGHTS_23 B))

/-! ## The first place, behind the other steps -/

theorem behind_like (F : Founding) (g : Grouping) : LikeRanks F g id (standing F g) where
  counts {h s v} b t nl := (counts_both (not_settles b t)).trans ((entries_counts fun w x e => by rw [b] at e; cases e; exact nl w x rfl))
  now _ n := .inl n
  owner := .rfl
  more _ := .inl rfl
  lasts sub one once := (Placed.stood_stays sub one once).1
theorem people_like (named : Who → Device → Prop) (secret : Who → Key) (F : Founding) (g : Grouping) : LikeRanks F g (ownDevices named secret).sift (people named secret (standing F g)) where
  counts {h s v} b t nl := by
    refine Iff.trans ⟨And.right, fun c => ?_⟩ ((behind_like F g).counts b t nl)
    exact ⟨(Sieve.sift_here.mp ((standing_inner F g).lawful.here c).1).2, c⟩
  now on n := ⟨(behind_like F g).now (.inr ⟨0, (standing_inner F g).acts _ _ _⟩) n, on.imp id fun ⟨_, y⟩ => left_not (a := standing F g) y⟩
  owner := .rfl
  more {h s} no := by
    classical
    by_cases k : (ownDevices named secret).keeps h s
    · exact .inl (Sieve.sift_one (ownDevices_good named secret) no k)
    · exact .inr (Sieve.sift_none (ownDevices_good named secret) no k)
  lasts sub one once := first_stays_with_devices named secret F sub one once

/-! ## It takes two to settle, and managers raise a bound -/

/-- Whatever puts evidence aside, and lets everything through that settles something, leaves it at that. -/
theorem sieve_TWO_SETTLE {S : Sieve} (G : S.Good) {who : List Who} (T : TWO_SETTLE a who) (keep : ∀ h s, s.settles → S.keeps (.record s :: h) s → ∀ t, Here h t → t.body = s.body → a.may (S.sift (.record s :: h)) t .settle → S.keeps h t) : TWO_SETTLE (S.front a) who := by
  refine ⟨fun h s e c => ?_, fun h s t q l b ht bt pt wt nt mt it hs m => ?_⟩
  · have ⟨t, ht, z⟩ := T.1 _ s e c.2; exact ⟨t, Sieve.here_of ht, z⟩
  · have ns : ¬ Sieve.Sways s := Sieve.no_sways fun v e => by rw [b] at e; cases e; rfl
    have ks := (Sieve.same_keeps G ns s).mp m.1.1
    have e := Sieve.sift_one G ns ks
    have kt := keep h s (.inl ⟨q, l, b⟩) m.1.1 t ht bt mt.2
    have m' : a.may (S.sift _) s .settle := m.2
    have mt' : a.may (S.sift _) t .settle := mt.2
    refine ⟨m.1.1, ?_⟩
    rw [e] at m' mt' ⊢
    exact T.2 _ s t q l b (Sieve.sift_here.mpr ⟨ht, kt⟩) bt pt wt nt mt' it hs m'
theorem people_TWO_SETTLE (named : Who → Device → Prop) (secret : Who → Key) {who : List Who} (T : TWO_SETTLE a who) : TWO_SETTLE (people named secret a) who := by
  have G := ownDevices_good named secret
  refine ⟨fun h s e c => ?_, fun h s t q l b ht bt pt wt nt mt it hs m => ?_⟩
  · have ⟨t, ht, z⟩ := T.1 _ s e c.2; exact ⟨t, Sieve.here_of ht, z⟩
  · have ns : ¬ Sieve.Sways s := Sieve.no_sways fun v e => by rw [b] at e; cases e; rfl
    have ks := (Sieve.same_keeps G ns s).mp m.1.1
    have kt := (Sieve.same_keeps G ns t).mp mt.1.1
    have e := Sieve.sift_one G ns ks
    have m' : a.may (Sieve.sift _ _) s .settle := m.2
    have mt' : a.may (Sieve.sift _ _) t .settle := mt.2
    refine ⟨m.1.1, ?_⟩
    rw [e] at m' mt' ⊢
    exact T.2 _ s t q l b (Sieve.sift_here.mpr ⟨ht, kt⟩) bt pt wt nt mt' it hs m'
/-- The same for the room that managers raise. -/
theorem sieve_COST_5 {S : Sieve} (G : S.Good) (L : (S.front a).Lawful) {least : Nat} (C : COST_5_raise a least) : COST_5_raise (S.front a) least := by
  refine ⟨fun h w p => C.1 _ w p, fun h s w n p b hd nr m => ?_, fun h s w n p b t no v => L.bound ⟨_, b⟩ t (fun c => no (L.entitled c b rfl)) v p⟩
  have ns : ¬ Sieve.Sways s := Sieve.no_sways fun v e => by rw [b] at e; cases e; rfl
  have e := Sieve.sift_one G ns ((Sieve.same_keeps G ns s).mp m.1.1)
  have m' : a.may (S.sift _) s .manage := m.2
  show n ≤ a.most (S.sift _) w p
  rw [e] at m' ⊢
  exact C.2.1 _ s w n p b hd nr m'
theorem people_COST_5 (named : Who → Device → Prop) (secret : Who → Key) (I : a.Inner) {least : Nat} (C : COST_5_raise a least) : COST_5_raise (people named secret a) least :=
  have C := sieve_COST_5 (ownDevices_good named secret) (devices_inner named secret I).1 C; ⟨C.1, C.2.1, C.2.2⟩
theorem two_COST_5 (who : List Who) (P : a.Plainly) (La : a.Lawful) {least : Nat} (le : ∀ h w p, least ≤ a.most h w p) : COST_5_raise (twoSettle who (raising a)) least :=
  have C := cost_5_raise La P le; ⟨C.1, C.2.1, C.2.2⟩
end
end Ecrdt.One
