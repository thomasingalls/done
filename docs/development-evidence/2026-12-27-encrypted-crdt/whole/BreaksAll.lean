import Breaks26
import Breaks31
/-! **Every statement can be broken**, so none of them says nothing. All in one place: the lines about a library, those about whoever decides, those about what shows, and the laws. -/
namespace Ecrdt.One

/-- **For each line about a library there is a library that breaks it**, for whoever decides, as long as somebody began the document. Two of them are shown where only one record of each person is kept (`narrow`). -/
theorem each_line_breaks {a : Deciding} (law : a.Lawful) (b : Begins a) : ∀ x : Line, ∃ (d : Deciding) (L : Library), d.Lawful ∧ (d = a ∨ d = narrow a) ∧ ¬ x.holds (fun _ => ledger) d ways L := by
  let K : Nat → Kind := fun _ => ledger
  have order := ways_lawful
  have m14 : MERGE_14 a (asMeant K a ways) := lines_MERGE_14
  have k8 : KNOW_8 K a ways (asMeant K a ways) := lines_KNOW_8
  have t3 : TYPE_3 K a ways (asMeant K a ways) := lines_TYPE_3 order
  have c7 : CHEAT_7 K a ways (asMeant K a ways) := lines_CHEAT_7
  have r1 : REG_1 K a ways (asMeant K a ways) := asMeant_line (K := K) law order .reg_1 (by decide)
  have e10 : EDIT_10 K a (asMeant K a ways) := asMeant_line (K := K) law order .edit_10 (by decide)
  have e16 : EDIT_16 K a ways (asMeant K a ways) := asMeant_line (K := K) law order .edit_16 (by decide)
  have t2 : TREE_2 K a ways (asMeant K a ways) := asMeant_line (K := K) law order .tree_2 (by decide)
  have k4 : KNOW_4 K a (asMeant K a ways) := asMeant_line (K := K) law order .know_4 (by decide)
  have s2 : SEQ_2 K a ways (asMeant K a ways) := asMeant_line (K := K) law order .seq_2 (by decide)
  have s40 : SECRET_40 a (asMeant K a ways) := asMeant_line (K := K) law order .secret_40 (by decide)
  have f25 : FORGET_25 a (asMeant K a ways) := asMeant_line (K := K) law order .forget_25 (by decide)
  have l3 : LOCAL_3 a (asMeant K a ways) := asMeant_line (K := K) law order .local_3 (by decide)
  have here : ∀ {x : Line} {L : Library}, ¬ x.holds K a ways L → ∃ (d : Deciding) (L : Library), d.Lawful ∧ (d = a ∨ d = narrow a) ∧ ¬ x.holds K d ways L := fun h => ⟨a, _, law, .inl rfl, h⟩
  have near_ : ∀ {x : Line} {L : Library}, ¬ x.holds K (narrow a) ways L → ∃ (d : Deciding) (L : Library), d.Lawful ∧ (d = a ∨ d = narrow a) ∧ ¬ x.holds K d ways L := fun h => ⟨narrow a, _, narrow_lawful law, .inr rfl, h⟩
  intro x
  cases x
  · exact here (noPoint_breaks_MERGE_14 (K := K) (o := ways) law b)
  · exact here (deletedNote_breaks_GO_1 (K := K) (o := ways) law b)
  · exact here (waitsForNews_breaks_RIGHTS_9 (K := K) (o := ways) law b)
  · exact here (anyPart_breaks_MERGE_12 (K := K) (a := a) (o := ways) law b)
  · exact near_ (firstCome_breaks_MERGE_2 (K := K) (o := ways) law b)
  · exact here (byWords_breaks_MERGE_13 (K := K) (a := a) (o := ways) law b)
  · exact here (nobodyStands_breaks_APP_6 (K := K) (o := ways) law b)
  · exact near_ (noBound_breaks_COST_5 (K := K) (o := ways) law b)
  · exact here (anyNumber_breaks_COST_8 (K := K) (o := ways) law b)
  · exact here (anySettles_breaks_FORGET_25 (K := K) (o := ways) law b)
  · exact here (soldEarly_breaks_KNOW_6 (K := K) (o := ways) law b)
  · exact here (nowFinal_breaks_KNOW_7 law b m14 f25)
  · exact here (countsPosts_breaks_EDIT_1 (K := K) (a := a) (o := ways))
  · exact here (byLabel_breaks_MERGE_6 k8 b)
  · exact here (twice_breaks_CLAIM_3 (K := K) (o := ways) law b)
  · exact here (anyUnreadable_breaks_EVOLVE_12 (K := K) (o := ways) law b)
  · exact here (anyMay_breaks_RIGHTS_5 (L := asMeant K a ways) b)
  · exact here (anyMay_breaks_RIGHTS_2 (L := asMeant K a ways))
  · exact here (nobodyManages_breaks_RIGHTS_14 (L := asMeant K a ways))
  · exact here (opensSoon_breaks_SECRET_40 law s40)
  · exact here (callsShut_breaks_GO_14 (L := asMeant K a ways))
  · exact here (sealsToAll_breaks_SECRET_26 (L := asMeant K a ways) law b)
  · exact here (othersEyes_breaks_CHEAT_7 m14 c7 law b)
  · exact here (unlocked_breaks_TEXT_1 (K := K) (a := a) (o := ways))
  · exact here (onlyShown_breaks_JOIN_2 (K := K) law order b)
  · exact here (poorCopy_breaks_JOIN_13 (K := K) (o := ways) law b)
  · exact here (noWords_breaks_JOIN_12 (K := K) (o := ways) law b)
  · exact here (toStrangers_breaks_SECRET_35 (K := K) law order b)
  · exact here (handsAll_breaks_SECRET_13 (K := K) (o := ways) b)
  · exact here (byWords_breaks_SECRET_7 (K := K) (o := ways) law b)
  · exact here (anyDocument_breaks_EDIT_17 k8 b)
  · exact here (showsDeleted_breaks_TYPE_3 m14 k8 law b)
  · exact here (callsDeleted_breaks_KNOW_8 k8 b)
  · exact here (worksAnyway_breaks_KNOW_4 m14 k4 law b)
  · exact here (creditsBringer_breaks_EDIT_10 m14 e10 t2 law b)
  · exact here (showsRefused_breaks_TYPE_1 m14 k8 law b)
  · exact here (boxesGo_breaks_TYPE_13 (K := K) (o := ways) law b nofun)
  · exact here (hasty_breaks_EDIT_16 (K := K) (o := ways) law b)
  · exact here (bothMoves_breaks_TREE_1 (K := K) (o := ways) law b)
  · exact here (bothGone_breaks_TREE_2 (K := K) (o := ways) law b)
  · exact here (oneValue_breaks_REG_1 (K := K) (o := ways) m14 law b)
  · exact here (upsideDown_breaks_SEQ_2 m14 t3 s2 law b)
  · exact here (byName_breaks_SEQ_3 m14 t3 law b)
  · exact here (byName_breaks_SEQ_8 m14 t3 law b)
  · exact here (paintsAll_breaks_MARK_2 m14 t3 law b)
  · exact here (takesAlong_breaks_MOVE_4 (K := K) (a := a) (o := ways))
  · exact here (sureOfAll_breaks_KNOW_19 (L := asMeant K a ways) law)
  · exact here (looksBack_breaks_CHEAT_1 (L := asMeant K a ways))
  · exact here (tidiesTooMuch_breaks_FORGET_5 l3 k8 law b)
  · exact here (crashBlind_breaks_LOCAL_3 l3 k8 b)
  · exact here (forgetsAnswers_breaks_LOCAL_2 (K := K) (a := a) (o := ways))
  · exact here (midnight_breaks_COST_18 (L := asMeant K a ways) (tw := fun _ q => q) m14 l3 (lines_KNOW_5 law) law b)
  · exact here (crossNews_breaks_GO_7 (L := asMeant K a ways))
  · exact here (asMeant_breaks_LOCAL_1 law b)
  · exact here (sealsBadly_breaks_SECRET_17 (L := asMeant K a ways))
  · exact here (asMeant_breaks_EDIT_15 law b)
  · exact here (lowMove_breaks_TYPE_2 (K := K) law order b)
  · exact here (seesAll_breaks_EDIT_14 (K := K) law order b)
  · exact here (lowValue_breaks_TYPE_14 (K := K) law order b)
  · exact here (asMeant_breaks_UNDO_7 law b)
  · exact here (emptyUndo_breaks_UNDO_2 (K := K) law order b)
  · exact here (cutOff_breaks_TYPE_5 (K := K) law order b)
  · exact here (twoKeys_breaks_MAP_1 m14 t3 r1 law b)
  · exact here (asMeant_breaks_SUM_1 law order b)
  · exact here (atTop_breaks_MOVE_1 m14 e16 t3 law b)
  · exact here (asMeant_breaks_SECRET_30 (o := ways) law b)
  · exact here (asMeant_breaks_KNOW_20 (K := K) (o := ways) law b)
  · exact here (asMeant_breaks_LOCAL_22 (K := K) (a := a) (o := ways))
  · exact here (vague_breaks_KNOW_5 (K := K) (o := ways) law)
  · exact here (remembersDamage_breaks_KNOW_3 (K := K) (a := a) (o := ways))
  · exact here (noConditions_breaks (K := K) (o := ways) law b).1
  · exact here (twice_breaks_CLAIM_1 (K := K) (o := ways) law b)
  · exact here (claimsBlock_breaks_CLAIM_5 (K := K) (o := ways) law b)
  · exact here (soldEarly_breaks_CLAIM_7 (K := K) (o := ways) law b)
  · exact here (gapsBlock_breaks_GO_3 (K := K) (o := ways) law b)
  · exact here (grudge_breaks_GO_4 (K := K) (o := ways) law b)
  · exact here (outNote_breaks_GO_5 (K := K) (o := ways) law b)
  · exact here (tooLate_breaks_GO_6 (K := K) (o := ways) law b)
  · exact here (clashStops_breaks_CHEAT_3 (K := K) (o := ways) law b)
  · exact here (waitsForNews_breaks_CHEAT_5 (K := K) (o := ways) law b)
  · exact here (noRights_breaks_RIGHTS_3 (K := K) (o := ways) law b)
/-- With the managers of today, with every right by itself, and with managers who are all equal, however many of them it takes (`k`), and whether or not somebody owns the document (`o`). -/
theorem for_all_three : (∀ x : Line, ∃ d L, d.Lawful ∧ (d = ranked ∨ d = narrow ranked) ∧ ¬ x.holds (fun _ => ledger) d ways L) ∧ (∀ x : Line, ∃ d L, d.Lawful ∧ (d = ranks .each ∨ d = narrow (ranks .each)) ∧ ¬ x.holds (fun _ => ledger) d ways L) ∧
    ∀ k o, ∀ x : Line, ∃ d L, d.Lawful ∧ (d = Equals.equal (Equals.one k o) ∨ d = narrow (Equals.equal (Equals.one k o))) ∧ ¬ x.holds (fun _ => ledger) d ways L :=
  ⟨each_line_breaks ranked_lawful ranked_begins, each_line_breaks (ranks_lawful _) (ranks_begins _), fun k o => each_line_breaks (Equals.equal_lawful _) (Equals.equal_begins k o)⟩
/-- **The other seven, and one about all kinds of data at once.** None of them speaks of one library. -/
theorem others_break : (¬ TYPE_18 fun K => byKind K ranked ways) ∧ (∃ K, ¬ SET_2_ K (fun c i => (∃ m, Lies K ways c i m) ∧ ∀ r n e s, Did c r n e → e.does = .hide s → i ∉ s.these) (Covers K ways · .hide)) ∧
    (¬ TYPE_12_ (fun _ => ledger) (CoversByMaker fun _ => ledger)) ∧ ¬ SECRET_12_ (fun _ => ledger) ways (Stays (fun _ => ledger) ways) ∧ (¬ RIGHTS_1_ (fun _ => ledger) (fun c d i => Covers (fun _ => ledger) ways c .hide d i ∧ ¬ Lifted c d i) (Wipes (fun _ => ledger) ways)) ∧
    ¬ RIGHTS_30 ranked ∧ ¬ RIGHTS_34 ranked 0 (· = 2) ∧ ¬ FORGET_26 ranked :=
  ⟨byKind_breaks_TYPE_18 ranked_lawful ranked_begins, ⟨fun _ => { ledger with put := .nothing }, onlyNamed_breaks_SET_2 rfl rfl⟩, byMaker_breaks_TYPE_12, stays_breaks_SECRET_12 nofun, anybodyCuts_breaks_RIGHTS_1,
    ranks_break_RIGHTS_30 _, ranks_break_RIGHTS_34 _, always_counts_breaks_FORGET_26 ranked_lawful ranked_begins⟩
end Ecrdt.One
