import Meets1
import Meets2
import Told
/-! All 114 statements at once, for the model, and for any library that answers as another one does that keeps them. So also for the quick one, and for the
    one that keeps the page as well. -/
namespace Ecrdt

/-- The 114 statements about a whole library. -/
structure Meets (L : Library) : Prop where
  EDIT_1 : Ecrdt.EDIT_1 L
  EDIT_2 : Ecrdt.EDIT_2 L
  EDIT_4 : Ecrdt.EDIT_4 L
  EDIT_7 : Ecrdt.EDIT_7 L
  EDIT_8 : Ecrdt.EDIT_8 L
  EDIT_9 : Ecrdt.EDIT_9 L
  EDIT_10 : Ecrdt.EDIT_10 L
  TYPE_1 : Ecrdt.TYPE_1 L
  UNDO_1 : Ecrdt.UNDO_1 L
  UNDO_4 : Ecrdt.UNDO_4 L
  UNDO_7 : Ecrdt.UNDO_7 L
  MERGE_1 : Ecrdt.MERGE_1 L
  MERGE_2 : Ecrdt.MERGE_2 L
  SEQ_1 : Ecrdt.SEQ_1 L
  MERGE_3 : Ecrdt.MERGE_3 L
  MERGE_4 : Ecrdt.MERGE_4 L
  MERGE_5 : Ecrdt.MERGE_5 L
  MERGE_6 : Ecrdt.MERGE_6 L
  MERGE_7 : Ecrdt.MERGE_7 L
  MERGE_8 : Ecrdt.MERGE_8 L
  MERGE_9 : Ecrdt.MERGE_9 L
  MERGE_10 : Ecrdt.MERGE_10 L
  MERGE_11 : Ecrdt.MERGE_11 L
  MERGE_12 : Ecrdt.MERGE_12 L
  MERGE_13 : Ecrdt.MERGE_13 L
  MERGE_14 : Ecrdt.MERGE_14 L
  KNOW_1 : Ecrdt.KNOW_1 L
  KNOW_2 : Ecrdt.KNOW_2 L
  KNOW_3 : Ecrdt.KNOW_3 L
  KNOW_4 : Ecrdt.KNOW_4 L
  KNOW_5 : Ecrdt.KNOW_5 L
  KNOW_6 : Ecrdt.KNOW_6 L
  KNOW_7 : Ecrdt.KNOW_7 L
  KNOW_8 : Ecrdt.KNOW_8 L
  KNOW_12 : Ecrdt.KNOW_12 L
  GO_1 : Ecrdt.GO_1 L
  GO_3 : Ecrdt.GO_3 L
  GO_4 : Ecrdt.GO_4 L
  GO_5 : Ecrdt.GO_5 L
  GO_6 : Ecrdt.GO_6 L
  GO_13 : Ecrdt.GO_13 L
  GO_14 : Ecrdt.GO_14 L
  GO_15 : Ecrdt.GO_15 L
  GO_16 : Ecrdt.GO_16 L
  GO_18 : Ecrdt.GO_18 L
  CHEAT_1 : Ecrdt.CHEAT_1 L
  CHEAT_2 : Ecrdt.CHEAT_2 L
  CHEAT_3 : Ecrdt.CHEAT_3 L
  CHEAT_4 : Ecrdt.CHEAT_4 L
  CHEAT_5 : Ecrdt.CHEAT_5 L
  CHEAT_6 : Ecrdt.CHEAT_6 L
  CHEAT_7 : Ecrdt.CHEAT_7 L
  CHEAT_8 : Ecrdt.CHEAT_8 L
  RIGHTS_1 : Ecrdt.RIGHTS_1 L
  RIGHTS_2 : Ecrdt.RIGHTS_2 L
  RIGHTS_3 : Ecrdt.RIGHTS_3 L
  RIGHTS_5 : Ecrdt.RIGHTS_5 L
  RIGHTS_6 : Ecrdt.RIGHTS_6 L
  RIGHTS_7 : Ecrdt.RIGHTS_7 L
  RIGHTS_8 : Ecrdt.RIGHTS_8 L
  RIGHTS_9 : Ecrdt.RIGHTS_9 L
  RIGHTS_10 : Ecrdt.RIGHTS_10 L
  EDIT_15 : Ecrdt.EDIT_15 L
  COST_23 : Ecrdt.COST_23 L
  RIGHTS_38 : Ecrdt.RIGHTS_38 L
  RIGHTS_36 : Ecrdt.RIGHTS_36 L
  RIGHTS_11 : Ecrdt.RIGHTS_11 L
  RIGHTS_33 : Ecrdt.RIGHTS_33 L
  RIGHTS_32 : Ecrdt.RIGHTS_32 L
  RIGHTS_12 : Ecrdt.RIGHTS_12 L
  RIGHTS_16 : Ecrdt.RIGHTS_16 L
  RIGHTS_17 : Ecrdt.RIGHTS_17 L
  RIGHTS_20 : Ecrdt.RIGHTS_20 L
  RIGHTS_24 : Ecrdt.RIGHTS_24 L
  SECRET_1 : Ecrdt.SECRET_1 L
  SECRET_2 : Ecrdt.SECRET_2 L
  SECRET_3 : Ecrdt.SECRET_3 L
  SECRET_4 : Ecrdt.SECRET_4 L
  SECRET_7 : Ecrdt.SECRET_7 L
  SECRET_8 : Ecrdt.SECRET_8 L
  SECRET_9 : Ecrdt.SECRET_9 L
  SECRET_13 : Ecrdt.SECRET_13 L
  SECRET_15 : Ecrdt.SECRET_15 L
  SECRET_17 : Ecrdt.SECRET_17 L
  SECRET_19 : Ecrdt.SECRET_19 L
  SECRET_35 : Ecrdt.SECRET_35 L
  SECRET_26 : Ecrdt.SECRET_26 L
  SECRET_30 : Ecrdt.SECRET_30 L
  JOIN_2 : Ecrdt.JOIN_2 L
  JOIN_3 : Ecrdt.JOIN_3 L
  GO_20 : Ecrdt.GO_20 L
  JOIN_8 : Ecrdt.JOIN_8 L
  JOIN_10 : Ecrdt.JOIN_10 L
  JOIN_12 : Ecrdt.JOIN_12 L
  JOIN_13 : Ecrdt.JOIN_13 L
  FORGET_1 : Ecrdt.FORGET_1 L
  FORGET_2 : Ecrdt.FORGET_2 L
  FORGET_3 : Ecrdt.FORGET_3 L
  FORGET_4 : Ecrdt.FORGET_4 L
  FORGET_5 : Ecrdt.FORGET_5 L
  FORGET_6 : Ecrdt.FORGET_6 L
  FORGET_8 : Ecrdt.FORGET_8 L
  FORGET_10 : Ecrdt.FORGET_10 L
  FORGET_11 : Ecrdt.FORGET_11 L
  FORGET_15 : Ecrdt.FORGET_15 L
  FORGET_16 : Ecrdt.FORGET_16 L
  FORGET_21 : Ecrdt.FORGET_21 L
  LOCAL_1 : Ecrdt.LOCAL_1 L
  LOCAL_6 : Ecrdt.LOCAL_6 L
  LOCAL_7 : Ecrdt.LOCAL_7 L
  LOCAL_8 : Ecrdt.LOCAL_8 L
  LOCAL_13 : Ecrdt.LOCAL_13 L
  EVOLVE_1 : Ecrdt.EVOLVE_1 L
  EVOLVE_5 : Ecrdt.EVOLVE_5 L
open Model in
theorem Model.meets : Meets library :=
  ⟨EDIT_1, EDIT_2, EDIT_4, EDIT_7, EDIT_8, EDIT_9, EDIT_10, TYPE_1, UNDO_1, UNDO_4, UNDO_7, MERGE_1, MERGE_2, SEQ_1, MERGE_3, MERGE_4, MERGE_5,
    MERGE_6, MERGE_7, MERGE_8, MERGE_9, MERGE_10, MERGE_11, MERGE_12, MERGE_13, MERGE_14, KNOW_1, KNOW_2, KNOW_3, KNOW_4, KNOW_5, KNOW_6, KNOW_7,
    KNOW_8, KNOW_12, GO_1, GO_3, GO_4, GO_5, GO_6, GO_13, GO_14, GO_15, GO_16, GO_18, CHEAT_1, CHEAT_2, CHEAT_3, CHEAT_4, CHEAT_5, CHEAT_6, CHEAT_7,
    CHEAT_8, RIGHTS_1, RIGHTS_2, RIGHTS_3, RIGHTS_5, RIGHTS_6, RIGHTS_7, RIGHTS_8, RIGHTS_9, RIGHTS_10, EDIT_15, COST_23, RIGHTS_38, RIGHTS_36,
    RIGHTS_11, RIGHTS_33, RIGHTS_32, RIGHTS_12, RIGHTS_16, RIGHTS_17, RIGHTS_20, RIGHTS_24, SECRET_1, SECRET_2, SECRET_3, SECRET_4, SECRET_7,
    SECRET_8, SECRET_9, SECRET_13, SECRET_15, SECRET_17, SECRET_19, SECRET_35, SECRET_26, SECRET_30, JOIN_2, JOIN_3, GO_20, JOIN_8, JOIN_10, JOIN_12,
    JOIN_13, FORGET_1, FORGET_2, FORGET_3, FORGET_4, FORGET_5, FORGET_6, FORGET_8, FORGET_10, FORGET_11, FORGET_15, FORGET_16, FORGET_21, LOCAL_1,
    LOCAL_6, LOCAL_7, LOCAL_8, LOCAL_13, EVOLVE_1, EVOLVE_5⟩

namespace Quick.Answers
variable {Q M : Library} {of : M.State → Q.State} (a : Answers Q M of)
include a
theorem alike (s t) : Alike Q (of s) (of t) = Alike M s t := propext
  ⟨fun q => ⟨fun e => by simpa only [a.verdict] using q.verdict e, fun n => by simpa only [a.cell] using q.cell n, fun n c => by simpa only [a.shows] using q.shows n c,
      fun p => by simpa only [a.page] using q.page p, fun n w => by simpa only [a.credits] using q.credits n w, fun e => by simpa only [a.final] using q.final e,
      fun n => by simpa only [a.gap] using q.gap n, fun w => by simpa only [a.clashes] using q.clashes w, fun p => by simpa only [a.puzzled] using q.puzzled p,
      fun p w => by simpa only [a.sealedTo] using q.sealedTo p w, fun w f => by simpa only [a.give] using q.give w f,
      fun me w f => by simpa only [a.digest] using q.digest me w f⟩,
    fun q => ⟨fun e => by simpa only [a.verdict] using q.verdict e, fun n => by simpa only [a.cell] using q.cell n, fun n c => by simpa only [a.shows] using q.shows n c,
      fun p => by simpa only [a.page] using q.page p, fun n w => by simpa only [a.credits] using q.credits n w, fun e => by simpa only [a.final] using q.final e,
      fun n => by simpa only [a.gap] using q.gap n, fun w => by simpa only [a.clashes] using q.clashes w, fun p => by simpa only [a.puzzled] using q.puzzled p,
      fun p w => by simpa only [a.sealedTo] using q.sealedTo p w, fun w f => by simpa only [a.give] using q.give w f,
      fun me w f => by simpa only [a.digest] using q.digest me w f⟩⟩
theorem alikeFor (me s t) : AlikeFor Q me (of s) (of t) = AlikeFor M me s t := propext
  ⟨fun q => ⟨a.alike s t ▸ q.toAlike, fun e c => by simpa only [a.mine] using q.mine e c⟩,
    fun q => ⟨a.alike s t ▸ q.toAlike, fun e c => by simpa only [a.mine] using q.mine e c⟩⟩
theorem writing (me s t) : SameWriting Q me (of s) (of t) = SameWriting M me s t := by
  simp only [SameWriting, a.write, a.remove, a.bringBack, a.erase, a.dismiss, a.shut, a.discard, a.letIn]
theorem accepted (h e) : Accepted Q h e = Accepted M h e := by simp only [Accepted, a.on, a.verdict]
theorem refused : Refused Q = Refused M := by funext h e; simp only [Refused, a.on, a.verdict]
theorem ready (h e) : Ready Q h e = Ready M h e := by simp only [Ready, Accepted, a.on, a.verdict]
theorem lifted (h x n) : Lifted Q h x n = Lifted M h x n := by simp only [Lifted, Accepted, a.on, a.verdict, a.refused]
theorem shown (h n c) : Shown Q h n c = Shown M h n c := by simp only [Shown, Accepted, a.on, a.verdict, a.cell]
theorem erases (h x n) : Erases Q h x n = Erases M h x n := by simp only [Erases, Accepted, a.on, a.verdict]
theorem plain (h me n new e more) : Plain Q h me n new e more = Plain M h me n new e more := by simp only [Plain, Accepted, a.on, a.verdict]
theorem readable (s n may) : Readable Q (of s) n may = Readable M s n may := by simp only [Readable, a.cell]
end Quick.Answers

/-- Says what a statement asks of the one library as what it asks of the other. -/
local macro "carry" a:ident x:ident m:ident : tactic => `(tactic| (
  have q := $(Lean.mkIdentFrom x (m.getId ++ x.getId))
  unfold $x
  simp only [($a).start, ($a).goOn, ($a).after, ($a).on, ($a).live, ($a).take, ($a).forget, ($a).alike, ($a).alikeFor, ($a).writing, ($a).ready, ($a).lifted, ($a).shown,
    ($a).erases, ($a).plain, ($a).readable, Accepted, Refused, Waits, Live, Denied, ($a).verdict, ($a).cell, ($a).shows, ($a).page,
    ($a).credits, ($a).final, ($a).gap, ($a).clashes, ($a).puzzled, ($a).pack, ($a).give, ($a).sealedTo, ($a).holds, ($a).digest, ($a).dismiss, ($a).discard,
    ($a).shut, ($a).letIn, ($a).write, ($a).remove, ($a).bringBack, ($a).erase, ($a).wire, ($a).mine]
  exact q))
/-- **A library that answers as another does, step by step, keeps what the other keeps.** -/
theorem Quick.Answers.meets {Q M : Library} {of : M.State → Q.State} (a : Quick.Answers Q M of) (m : Meets M) : Meets Q where
  EDIT_1 := by carry a EDIT_1 m
  EDIT_2 := by carry a EDIT_2 m
  EDIT_4 := by carry a EDIT_4 m
  EDIT_7 := by carry a EDIT_7 m
  EDIT_8 := by carry a EDIT_8 m
  EDIT_9 := by carry a EDIT_9 m
  EDIT_10 := by carry a EDIT_10 m
  TYPE_1 := by carry a TYPE_1 m
  UNDO_1 := by carry a UNDO_1 m
  UNDO_4 := by carry a UNDO_4 m
  UNDO_7 := by carry a UNDO_7 m
  MERGE_1 := by carry a MERGE_1 m
  MERGE_2 := by carry a MERGE_2 m
  SEQ_1 := by carry a SEQ_1 m
  MERGE_3 := by carry a MERGE_3 m
  MERGE_4 := by carry a MERGE_4 m
  MERGE_5 := by carry a MERGE_5 m
  MERGE_6 := by carry a MERGE_6 m
  MERGE_7 := by carry a MERGE_7 m
  MERGE_8 := by carry a MERGE_8 m
  MERGE_9 := by carry a MERGE_9 m
  MERGE_10 := by carry a MERGE_10 m
  MERGE_11 := by carry a MERGE_11 m
  MERGE_12 := by carry a MERGE_12 m
  MERGE_13 := by carry a MERGE_13 m
  MERGE_14 := by carry a MERGE_14 m
  KNOW_1 := by carry a KNOW_1 m
  KNOW_2 := by carry a KNOW_2 m
  KNOW_3 := by carry a KNOW_3 m
  KNOW_4 := by carry a KNOW_4 m
  KNOW_5 := by carry a KNOW_5 m
  KNOW_6 := by carry a KNOW_6 m
  KNOW_7 := by carry a KNOW_7 m
  KNOW_8 := by carry a KNOW_8 m
  KNOW_12 := by carry a KNOW_12 m
  GO_1 := by carry a GO_1 m
  GO_3 := by carry a GO_3 m
  GO_4 := by carry a GO_4 m
  GO_5 := by carry a GO_5 m
  GO_6 := by carry a GO_6 m
  GO_13 := by carry a GO_13 m
  GO_14 := by carry a GO_14 m
  GO_15 := by carry a GO_15 m
  GO_16 := by carry a GO_16 m
  GO_18 := by carry a GO_18 m
  CHEAT_1 := by carry a CHEAT_1 m
  CHEAT_2 := by carry a CHEAT_2 m
  CHEAT_3 := by carry a CHEAT_3 m
  CHEAT_4 := by carry a CHEAT_4 m
  CHEAT_5 := by carry a CHEAT_5 m
  CHEAT_6 := by carry a CHEAT_6 m
  CHEAT_7 := by carry a CHEAT_7 m
  CHEAT_8 := by carry a CHEAT_8 m
  RIGHTS_1 := by carry a RIGHTS_1 m
  RIGHTS_2 := by carry a RIGHTS_2 m
  RIGHTS_3 := by carry a RIGHTS_3 m
  RIGHTS_5 := by carry a RIGHTS_5 m
  RIGHTS_6 := by carry a RIGHTS_6 m
  RIGHTS_7 := by carry a RIGHTS_7 m
  RIGHTS_8 := by carry a RIGHTS_8 m
  RIGHTS_9 := by carry a RIGHTS_9 m
  RIGHTS_10 := by carry a RIGHTS_10 m
  EDIT_15 := by carry a EDIT_15 m
  COST_23 := by carry a COST_23 m
  RIGHTS_38 := by carry a RIGHTS_38 m
  RIGHTS_36 := by carry a RIGHTS_36 m
  RIGHTS_11 := by carry a RIGHTS_11 m
  RIGHTS_33 := by carry a RIGHTS_33 m
  RIGHTS_32 := by carry a RIGHTS_32 m
  RIGHTS_12 := by carry a RIGHTS_12 m
  RIGHTS_16 := by carry a RIGHTS_16 m
  RIGHTS_17 := by carry a RIGHTS_17 m
  RIGHTS_20 := by carry a RIGHTS_20 m
  RIGHTS_24 := by carry a RIGHTS_24 m
  SECRET_1 := by carry a SECRET_1 m
  SECRET_2 := by carry a SECRET_2 m
  SECRET_3 := by carry a SECRET_3 m
  SECRET_4 := by carry a SECRET_4 m
  SECRET_7 := by carry a SECRET_7 m
  SECRET_8 := by carry a SECRET_8 m
  SECRET_9 := by carry a SECRET_9 m
  SECRET_13 := by carry a SECRET_13 m
  SECRET_15 := by carry a SECRET_15 m
  SECRET_17 := by carry a SECRET_17 m
  SECRET_19 := by carry a SECRET_19 m
  SECRET_35 := by carry a SECRET_35 m
  SECRET_26 := by carry a SECRET_26 m
  JOIN_2 := by carry a JOIN_2 m
  JOIN_3 := by carry a JOIN_3 m
  GO_20 := by carry a GO_20 m
  JOIN_10 := by carry a JOIN_10 m
  JOIN_12 := by carry a JOIN_12 m
  JOIN_13 := by carry a JOIN_13 m
  FORGET_1 := by carry a FORGET_1 m
  FORGET_2 := by carry a FORGET_2 m
  FORGET_3 := by carry a FORGET_3 m
  FORGET_4 := by carry a FORGET_4 m
  FORGET_5 := by carry a FORGET_5 m
  FORGET_6 := by carry a FORGET_6 m
  FORGET_8 := by carry a FORGET_8 m
  FORGET_10 := by carry a FORGET_10 m
  FORGET_11 := by carry a FORGET_11 m
  FORGET_15 := by carry a FORGET_15 m
  FORGET_16 := by carry a FORGET_16 m
  FORGET_21 := by carry a FORGET_21 m
  LOCAL_1 := by carry a LOCAL_1 m
  LOCAL_6 := by carry a LOCAL_6 m
  LOCAL_7 := by carry a LOCAL_7 m
  LOCAL_8 := by carry a LOCAL_8 m
  LOCAL_13 := by carry a LOCAL_13 m
  EVOLVE_1 := by carry a EVOLVE_1 m
  EVOLVE_5 := by carry a EVOLVE_5 m
  JOIN_8 s p f := by
    obtain ⟨s, rfl⟩ := a.onto s
    rw [a.take, a.holds, a.holds]; exact m.JOIN_8 s p f
  SECRET_30 steps n x me := by
    have q := m.SECRET_30 steps n x me
    simp only [a.start, a.live, a.forget, a.erases, a.holds, a.pack, a.give]
    exact fun one e w => have r := q one e w; ⟨r.1, r.2.1, fun g => congrArg of (r.2.2 g)⟩
/-- **The quick library keeps all 114.** -/
theorem Quick.meets : Meets Quick.library := Quick.answers.meets Model.meets
/-- **So does the one that keeps the page and says what changed**, on the device of anybody. -/
theorem Quick.Told.meets (me : Who) : Meets (Quick.Told.library me) := have ⟨_, a⟩ := Quick.Told.answers me; a.meets Quick.meets

/-- The model, except that it keeps only the act that came first under each name. That would be simpler. -/
def keepFirst (s : List Fact) (p : Parcel) : List Fact := p.facts.foldl (fun s f => match f with
  | .said x => if Model.known s x.name then s else s ++ [f]
  | _ => s ++ [f]) s
/-- But then two devices that heard two acts of one name in two orders show two pages for good, and `MERGE_2` does not assume that this cannot be. Here one
    of the founder's makes an item in one part, and the other in another. So the quick library keeps both. -/
theorem keepFirst_breaks : ¬ MERGE_2 { Model.library with take := keepFirst } := fun all =>
  let a : Fact := .said { name := 1, author := founder, makes := true }
  let b : Fact := .said { name := 1, author := founder, part := 1, makes := true }
  absurd ((all [{ facts := [a, b] }] [{ facts := [b, a] }] fun f => by simp [unpack, or_comm]).1 0) (by decide)
end Ecrdt
