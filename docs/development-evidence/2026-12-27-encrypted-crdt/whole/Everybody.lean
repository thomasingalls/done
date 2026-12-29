import RowLines
import Layer1
/-! **The fourth layer is kept: one library, whatever an application chooses about people.** From the front: whoever left is taken off (`people`), whose device something is (`devices`), that it takes two to settle (`twoSettle`), room that managers raise (`raising`), people who came by an invitation (`entries`), and managers of either kind: in ranks with a first place that changes hands (`placed`), or all equal (`equal`), in every choice.

    `ForPeople` holds every line of this layer that is asked of both kinds. What is asked of one kind only stands beside it: who stands first and how that place goes on (`ForRanks`), and that all who manage are alike (`ForEquals`). `everybody` says that one library keeps them, together with all lines of the first layer. -/
namespace Ecrdt.One
/-- **All that is promised of people**, of whoever decides (`a`) and of a library (`L`). `named` and `code` say whose first device and whose secret something is, `who` may settle, and `least` records of everybody are kept in each part. -/
structure ForPeople (named : Who → Device → Prop) (code : List Fact → Who → Key → Prop) (who : List Who) (least : Nat) (a : Deciding) (L : Library) : Prop where
  -- What people can do, and who can give it to them.
  rights_4 : RIGHTS_4 a
  rights_17 : RIGHTS_17 a
  rights_17_can : RIGHTS_17_can a
  rights_18 : RIGHTS_18 named code a
  rights_20_devices : RIGHTS_20_devices named code a
  rights_20_first : RIGHTS_20_first named code
  rights_29 : RIGHTS_29 a
  cost_5_raise : COST_5_raise a least
  claim_8 : CLAIM_8 named code a
  -- Coming and going.
  rights_6 : RIGHTS_6 a
  rights_8 : RIGHTS_8 a
  rights_23 : RIGHTS_23 a
  rights_24 : RIGHTS_24 a
  rights_31_leaves : RIGHTS_31_leaves named code a
  rights_31_devices : RIGHTS_31_devices named code a
  rights_31_gone : RIGHTS_31_gone a
  rights_33 : RIGHTS_33 a
  rights_36 : RIGHTS_36 a
  rights_37 : RIGHTS_37 a
  -- One's own devices, and the recovery secret.
  rights_30 : RIGHTS_30 named code a
  rights_30_after : RIGHTS_30_after named code a
  rights_30_lets : RIGHTS_30_lets a
  rights_34_shown : RIGHTS_34_shown code a
  join_14 : JOIN_14 named code a
  join_14_keeps : JOIN_14_keeps named code a
  cheat_8 : CHEAT_8 a
  two_settle : TWO_SETTLE a who
  app_7 : APP_7 named code a L
  -- What people are told.
  screen : Screen a L
  secret_35_told : SECRET_35_told a L
  rights_14_told : RIGHTS_14_told a L
  rights_19 : RIGHTS_19 a L
  rights_41 : RIGHTS_41 a L
  rights_42 : RIGHTS_42 a L
  rights_44 : RIGHTS_44 a L
  rights_45 : RIGHTS_45 a L
  rights_45_devices : RIGHTS_45_devices a L
  rights_46 : RIGHTS_46 a L
/-- What is promised where somebody stands first (`F` is what the document says about that when it begins). `evid h` is what of `h` is evidence. -/
structure ForRanks (F : Founding) (g : Grouping) (evid : List Fact → List Fact) (a : Deciding) (L : Library) : Prop where
  rights_13_row : RIGHTS_13_row F g evid a
  rights_15 : RIGHTS_15 F evid a
  rights_34 : RIGHTS_34 F evid a
  rights_44_wished : RIGHTS_44_wished a L
/-- What is promised where all who manage are equal. -/
structure ForEquals (a : Deciding) (L : Library) : Prop where
  rights_40 : RIGHTS_40 a L
  rights_34_stays : RIGHTS_34_stays a
  rights_31_stops : RIGHTS_31_stops a

/-- Behind the step that asks for two, whoever may settle something says it so that it counts. -/
theorem placed_sure (F : Founding) (g : Grouping) : ∀ h s q l, s.body = .says (.settle q l) → Here h s → (raising (entries (Placed.placed F g))).may h s .settle → (raising (entries (Placed.placed F g))).counts h s := fun h s q l b hs m => by
  have m : (Placed.placed F g).may h s .settle := Or.resolve_right m fun z => nomatch z.guest
  refine .inl ⟨hs, ⟨_, b⟩, ?_⟩
  rw [ite_eq_right (by unfold Ranks.aboutRight; rw [b]; exact nofun)]
  exact ⟨fun v x e t => (by rw [b] at e; cases e; cases t; exact m), fun z => (by rcases z with ⟨_, _, _, e⟩ | ⟨_, e⟩ <;> rw [b] at e <;> cases e)⟩
theorem equal_sure (c : Equals.Choice) : ∀ h s q l, s.body = .says (.settle q l) → Here h s → (raising (entries (Equals.equal c))).may h s .settle → (raising (entries (Equals.equal c))).counts h s := fun h s q l b hs m => by
  have m : (Equals.equal c).may h s .settle := Or.resolve_right m fun z => nomatch z.guest
  exact .inl ⟨hs, _, b, fun x t => by cases t; exact m⟩

section
variable (K : Nat → Kind) (names : Who → Device → Prop) (secret : Who → Key) (apart : FirstApart names secret)
omit K in
include apart in
/-- Where nothing was said yet somebody's secret is their first one. -/
theorem first_apart : RIGHTS_20_first names (Mine.Shows names secret) := ⟨apart.1, fun w v z a b => by
  have only : ∀ {w x}, Mine.Known names secret [] w x → ∀ z, x = .inr z → z = secret w := fun k => by
    cases k with
    | first _ _ => exact fun _ e => nomatch e
    | secret => exact fun _ e => (Sum.inr.inj e).symm
    | letIn _ _ _ m => exact nomatch m.1.1
    | again _ _ _ m => exact nomatch m.1.1
    | renew _ _ _ m => exact nomatch m.1.1
  exact apart.2 w v ((only a z rfl).symm.trans (only b z rfl))⟩
include apart in
/-- **Whatever stands behind, and says these things of itself, keeps all of it.** -/
theorem for_people {a : Deciding} {who : List Who} {least : Nat} {late : Bool} (I : a.Inner) (C : a.Clear) (H : a.Hands late) (R : RIGHTS_23 a) (T : TWO_SETTLE (people names secret a) who) (M : COST_5_raise (people names secret a) least) :
    let d := people names secret a; let L := asTold K d ways; Kept K d ways L ∧ KeptToo d L ∧ ForPeople names (Mine.Shows names secret) who least d L := by
  have ⟨law, F, W, O⟩ := people_laws names secret I
  have G := ownDevices_good names secret
  have c := people_clear (devices_clear names secret I C)
  have h : (people names secret a).Hands late := people_hands.hands (sieve_hands G I H)
  have ⟨k, k'⟩ := kept_before K law c ways_lawful
  have D := people_lines names secret I
  have S := lines_Screen (K := K) (o := ways) F c
  exact ⟨k, k', {
    rights_4 := rights_4 law F, rights_17 := rights_17 law, rights_17_can := rights_17_can W, rights_18 := D.rights_18, rights_20_devices := D.rights_20, rights_20_first := first_apart names secret apart, rights_29 := rights_29 law W, cost_5_raise := M, claim_8 := D.claim_8
    rights_6 := follow_RIGHTS_6 law W, rights_8 := follow_RIGHTS_8 law F W, rights_23 := people_RIGHTS_23 names secret (sieve_RIGHTS_23 G I R), rights_24 := follow_RIGHTS_24 law W, rights_31_leaves := D.rights_31, rights_31_devices := D.rights_31_gone
    rights_31_gone := people_RIGHTS_31 names secret I.lawful, rights_33 := follow_RIGHTS_33 W, rights_36 := follow_RIGHTS_36 W, rights_37 := follow_RIGHTS_37 law
    rights_30 := D.rights_30, rights_30_after := D.rights_30_after, rights_30_lets := people_RIGHTS_30_lets names secret I, rights_34_shown := D.rights_34, join_14 := D.join_14, join_14_keeps := D.join_14_keeps, cheat_8 := D.cheat_8, two_settle := T
    app_7 := owned_APP_7 O (fun hr => Mine.known_up fun _ m => (List.mem_cons.mp m).elim (fun e => e ▸ hr.1) id) k.edit_10 k.merge_14
    screen := S, secret_35_told := lines_SECRET_35_told law F c, rights_14_told := lines_RIGHTS_14_told law F c, rights_19 := lines_RIGHTS_19 law c, rights_41 := screen_RIGHTS_41 law F c S
    rights_42 := lines_RIGHTS_42 law F c h.half, rights_44 := screen_RIGHTS_44 law F c S h.worst, rights_45 := lines_RIGHTS_45 law c, rights_45_devices := lines_RIGHTS_45_devices law c, rights_46 := screen_RIGHTS_46 law F c S h.many }⟩
/-- That somebody who hands their place on has shown a secret of theirs is asked in front (`RIGHTS_34_shown`), so behind it every number is as good as any other. -/
def anyCode : Who → Key → Prop := fun _ _ => True
/-- **What an application gets with managers in ranks.** `F` is what the document says of its first place, and `g` which rights are given together. -/
noncomputable def withRanks (F : Founding) (g : Grouping) : Deciding := people names secret (standing { F with code := anyCode } g)
/-- **And with managers who are all equal**, in every choice. `who` may settle. -/
noncomputable def withEquals (who : List Who) (c : Equals.Choice) : Deciding := people names secret (standingEqual who c)
/-- **Nobody ever gets a document from whoever owns it**, where all are equal. -/
theorem never_handed (who : List Who) (c : Equals.Choice) : RIGHTS_34_stays (withEquals names secret who c) := fun h p w o => by
  have o : (Equals.equal c).owner (noHands.sift ((ownDevices names secret).sift h)) p (some w) := o
  obtain ⟨t, l, e, x, a⟩ := o
  have b := (a w).mpr rfl
  have st : Ecrdt.Equal.Heirs (Equals.signed c (At (noHands.sift ((ownDevices names secret).sift h)) p)) (At (noHands.sift ((ownDevices names secret).sift h)) (c.list p)) (fun q => c.owner = some q ∧ q ∈ c.first) (Ecrdt.Equal.start (Equals.signed c (At (noHands.sift ((ownDevices names secret).sift h)) p)) (· ∈ c.first)).roll := ⟨fun _ o => .first _ o, fun _ s => s.elim⟩
  have z := (Ecrdt.Equal.heirs_ends (fun _ lv => lv.here) (Ecrdt.Equal.heirs_goes st l.1) x).1 w b
  refine (Equals.owner_nil (c := c) (p := p)).mpr ?_
  clear a b x l st
  induction z with
  | first _ is => exact is
  | handed m q here d _ _ =>
    have d : m.managers = .hand q := d
    have no := (Sieve.sift_here.mp here.1).2
    unfold Record.managers at d
    split at d <;> rename_i b
    · split at d <;> cases d
    · cases d
    · cases d; exact absurd b (no _ _ _)
    · cases d
include apart in
/-- **One library keeps every line of the first layer and every line about people**, with managers in ranks, and with managers who are all equal in every choice, whatever kinds of data there are, and whoever has which first device and which first secret. If somebody owns the document where all are equal, they have to be among those who manage at first. -/
theorem everybody :
    (∀ (F : Founding) (g : Grouping), let d := withRanks names secret F g; ∃ L, Kept K d ways L ∧ KeptToo d L ∧ ForPeople names (Mine.Shows names secret) F.settlers 100000 d L ∧ ForRanks { F with code := anyCode } g (ownDevices names secret).sift d L) ∧
      ∀ (who : List Who) (c : Equals.Choice), (∀ o, c.owner = some o → o ∈ c.first) → let d := withEquals names secret who c; ∃ L, Kept K d ways L ∧ KeptToo d L ∧ ForPeople names (Mine.Shows names secret) who 100000 d L ∧ ForEquals d L := by
  refine ⟨fun F g => ?_, fun who c good => ?_⟩
  · have B := Placed.placed_ground { F with code := anyCode } g
    have P : (entries (Placed.placed { F with code := anyCode } g)).Plainly := entries_plainly (Placed.placed_plainly _ g)
    have R := people_like names secret { F with code := anyCode } g
    have ⟨k, k', p⟩ := for_people K names secret apart (who := F.settlers) (least := 100000) (standing_inner { F with code := anyCode } g) (standing_clear _ g) (standing_hands _ g) (behind_RIGHTS_23 _ B)
      (people_TWO_SETTLE names secret (two_settle (placed_sure _ g))) (people_COST_5 names secret (standing_inner { F with code := anyCode } g) (two_COST_5 _ P (entries_lawful B) fun _ _ _ => Nat.le_refl _))
    have ⟨law, Fr, _, _⟩ := people_laws names secret (standing_inner { F with code := anyCode } g)
    have cl := people_clear (devices_clear names secret (standing_inner { F with code := anyCode } g) (standing_clear _ g))
    have h : (withRanks names secret F g).Hands true := people_hands.hands (sieve_hands (ownDevices_good names secret) (standing_inner _ g) (standing_hands _ g))
    exact ⟨_, k, k', p, rights_13_row R, rights_15 R, rights_34 R, screen_RIGHTS_44_wished law Fr cl p.screen h.worst⟩
  · have B := Equals.equal_ground c
    have P : (entries (Equals.equal c)).Plainly := entries_plainly (Equals.equal_plainly c)
    have ⟨k, k', p⟩ := for_people K names secret apart (who := who) (least := 100000) (standingEqual_inner who c) (standingEqual_clear _ c) (standingEqual_hands _ c good) (sieve_RIGHTS_23 noHands_good (plainEqual_inner who c) (behind_RIGHTS_23 _ B))
      (people_TWO_SETTLE names secret (sieve_TWO_SETTLE noHands_good (two_settle (equal_sure c)) fun h s e k t _ b _ x k' l q => k x k' l (b ▸ q)))
      (people_COST_5 names secret (standingEqual_inner who c) (sieve_COST_5 noHands_good (standingEqual_inner who c).lawful (two_COST_5 _ P (entries_lawful B) fun _ _ _ => Nat.le_refl _)))
    have ⟨law, F, _, _⟩ := people_laws names secret (standingEqual_inner who c)
    have cl := people_clear (devices_clear names secret (standingEqual_inner who c) (standingEqual_clear who c))
    have al : (withEquals names secret who c).AllAlike := people_hands.alike (sieve_alike (ownDevices_good names secret) (standingEqual_inner who c) (standingEqual_alike who c))
    exact ⟨_, k, k', p, ⟨screen_RIGHTS_40 law F cl p.screen al.1 al.2.1, never_handed names secret who c, al.2.2⟩⟩
end
end Ecrdt.One
