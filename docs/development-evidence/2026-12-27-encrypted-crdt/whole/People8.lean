import RanksBreak
import World
import Layer4c
/-! **Something bad for each line about coming and going** (`Layer4c`). Each is a way of deciding that somebody could really build, mostly managers in ranks with one mistake, and the story that shows it. -/
namespace Ecrdt.One
open Ranks
variable {g : Grouping}

/-! ## RIGHTS-6: it goes by what people say they had heard -/

/-- What this record says that its author knew. -/
def knewOf (r : Record) : Fact → Bool | .record s => decide (s.name ∈ r.under ++ r.heard) | _ => true
/-- It judges everything by the words that its author had heard, as they say it themselves. That looks fair to whoever was away. -/
noncomputable def believes (g : Grouping) : Deciding := { ranks g with may := fun h r x => (ranks g).may (h.filter (knewOf r)) r x }
/-- **Alice put Bob out. He signs whatever he likes for ever, and says that he had not heard.** -/
theorem believes_breaks_RIGHTS_6 : ¬ RIGHTS_6 (believes .today) := fun line => by
  let h : List Fact := [bobIn].map .record
  have e := (out_by (g := .today) (h := h) (s := bobOut) (x := .add) rfl rfl rfl (by decide) (by decide) rfl fun r a =>
    (by decide : ∀ r ∈ [bobIn], bobOut.name ∉ r.under ++ r.heard) r (listed_here (l := [bobIn]) a)).1
  have only : ∀ r, Here (.record bobOut :: h) r → r = bobOut ∨ r = bobIn := fun r a => by have := a.1; simpa [h] using this
  refine (line (.record bobOut :: h) bobOut 2 1 .add [] bobTypes rfl e (fun g' c _ m => ?_) rfl rfl (fun m => ?_) (fun t m c b => ?_) fun b => ?_).1 ?_
  · rcases only g' ((ranks_lawful .today).here c).1 with rfl | rfl <;> revert m <;> decide
  · rcases m with m | ⟨d, _, _, _, _, _, b, i, _⟩
    · cases m
    · cases b; cases i
  · rcases only t ((ranks_lawful .today).here c).1 with rfl | rfl <;> cases b
  · obtain ⟨t, c, z⟩ := b
    rcases only t ((ranks_lawful .today).here c).1 with rfl | rfl <;> rcases z with z | ⟨_, _, _, _, z, _⟩ <;> cases z
  · show (ranks .today).may ([bobIn].map .record) bobTypes .add
    exact in_by (s := bobIn) (k := .add) (.head _) rfl rfl rfl (by decide) rfl rfl rfl (by decide) (by decide) _ fun c e => by cases e; exact .inl (by decide)

/-! ## RIGHTS-8: whoever puts somebody out is not told what to list -/

/-- Carol lets Dana in. -/
def carolLets : Record := { name := 3, who := 1, under := [1], heard := [1], place := [1], body := .says (.give 4 .add [] [1, 2]) }
def carolOut : Record := { name := 9, who := 0, heard := [1, 3], body := .says (.stop 1 .manage []) }
/-- **Carol managed for years. She is put out, and with her goes everybody whom she had ever let in**, because `curt` never says what is due, so nothing is on the list. -/
theorem curt_breaks_RIGHTS_8 : ¬ RIGHTS_8 (curt .today) := fun line => by
  let l := [carolIn, carolLets]
  let h : List Fact := l.map .record
  have c : (ranks .today).counts h carolLets := ((counting (g := .today) (h := h) (p := 1) (q := carolLets) rfl).mpr
    (said_by (m := carolIn) (.head _) (.tail _ (.head _)) ⟨rfl, rfl⟩ ⟨rfl, rfl⟩ rfl (by decide) (by decide) rfl rfl rfl (by decide) (by decide) rfl (by decide))).1
  have new : ∀ r, Head h r → r.name ≠ carolOut.name ∧ carolOut.name ∉ r.under ++ r.heard := fun r a => (by decide : ∀ r ∈ l, r.name ≠ carolOut.name ∧ carolOut.name ∉ r.under ++ r.heard) r (listed_here a)
  have pr : (curt .today).Proper h carolOut .manage := first_says (g := .today) (fun _ _ _ => trivial) rfl rfl (by decide) (by decide) (by decide) (by decide)
  have mem : ∀ {r}, Head h r → r = carolIn ∨ r = carolLets := fun a => by have := listed_here (l := l) a; simpa [l] using this
  have hd : ∀ {r}, Here h r → Head h r := fun a => ⟨.inl a.1, a.2⟩
  have := ((line h carolOut 1 .manage [] (timely_all (by decide)) (one_head (by decide)) (fun r t a b e => one_named (l := carolOut :: l) (by decide) (listed_here (l := carolOut :: l) ⟨.inl a.1, a.2⟩) (listed_here (l := carolOut :: l) ⟨.inl b.1, b.2⟩) e) ⟨rfl, rfl, pr, fun _ => ranks_undisputed .today h 1, fun _ => False.elim, nofun, fun r a _ ne => ?_, fun y a => ?_⟩ (fun y ⟨m, v, z, hm, _, _, bm, _⟩ => ?_) (fun q y m i => ?_) fun _ _ => rfl).2.1 carolLets _ ⟨.tail _ (.head _), rfl⟩ rfl nofun).mpr c
  · exact (out_by (g := .today) (h := h) (s := carolOut) (x := .manage) rfl rfl rfl (by decide) (by decide) rfl fun r a => (new r a).2).2.2 carolLets rfl rfl nofun ((ranks_lawful .today).entitled this rfl rfl)
  · rcases mem a with rfl | rfl <;> exact absurd rfl ne
  · rcases mem (hd a) with rfl | rfl <;> decide
  · rcases mem (hd hm) with rfl | rfl <;> cases bm
  · obtain ⟨_, _, e⟩ := List.mem_map.mp i; cases e

/-! ## RIGHTS-24: work counts only under the newest list of members -/

/-- As in a chat where every change of members begins a new age: whoever writes has to have heard all that others said about rights here. -/
noncomputable def newAge (g : Grouping) : Deciding := { ranks g with may := fun h r x => (ranks g).may h r x ∧ ∀ s, Here h s → s.isWord → s.who ≠ r.who → s.name ∈ r.under ++ r.heard }
def danaIn_ : Record := { name := 8, who := 0, heard := [2, 5], body := .says (.give 4 .add [] [0, 2]) }
/-- **Alice lets Dana in, and what Bob writes on the train meanwhile is refused.** -/
theorem newAge_breaks_RIGHTS_24 : ¬ RIGHTS_24 (newAge .today) := fun line => by
  let l := [bobIn, bobTypes]
  have mem : ∀ {r}, Here (l.map .record) r → r = bobIn ∨ r = bobTypes := fun a => by have := listed_here (l := l) ⟨.inl a.1, a.2⟩; simpa [l] using this
  have pr : (newAge .today).Proper (l.map .record) danaIn_ .manage := first_says (g := .today) (fun _ _ _ => trivial) rfl rfl (by decide) (by decide) (by decide) (by decide)
  have was : (newAge .today).may (l.map .record) bobTypes .add := ⟨in_by (s := bobIn) (k := .add) (.head _) rfl rfl rfl (by decide) rfl rfl rfl (by decide) (by decide) _ fun c e => by cases e; exact .inl (by decide),
    fun s a w ne => by rcases mem a with rfl | rfl; exact .head _; exact absurd rfl ne⟩
  have := ((line.2.1 (l.map .record) danaIn_ 4 .add [] _ bobTypes .add (timely_all (by decide)) rfl pr nofun (.inl rfl) (by decide) nofun).mpr was).2 danaIn_ ⟨.head _, rfl⟩ ⟨_, rfl⟩ (by decide)
  revert this; decide

/-! ## RIGHTS-33: what had been read stays -/

/-- What whoever ends a right has read of that person stays, on the list or not. -/
noncomputable def asRead (g : Grouping) : Deciding := { ranks g with may := fun h r x => (ranks g).may h r x ∨ ∃ s l, Here h s ∧ s.part = r.part ∧ s.body = .says (.stop r.who x l) ∧ r.name ∈ s.heard }
/-- **A thief wrote as Bob for a week. Alice puts him out with everything, and it stays**, because she had seen it. -/
theorem asRead_breaks_RIGHTS_33 : ¬ RIGHTS_33 (asRead .today) := fun line => by
  let l := [bobIn, bobTypes]
  let h : List Fact := l.map .record
  have e := (out_by (g := .today) (h := h) (s := bobOut) (x := .add) rfl rfl rfl (by decide) (by decide) rfl fun r a =>
    (by decide : ∀ r ∈ l, bobOut.name ∉ r.under ++ r.heard) r (listed_here a)).1
  have only : ∀ r, Here (.record bobOut :: h) r → r = bobOut ∨ r = bobIn ∨ r = bobTypes := fun r a => by have := a.1; simpa [h, l] using this
  refine line.1 (.record bobOut :: h) bobOut 2 1 .add [] rfl e (fun g' c _ m => ?_) (fun t m c b => ?_) bobTypes rfl rfl (fun m => ?_) (fun b => ?_) (.inr ⟨bobOut, [], ⟨.head _, rfl⟩, rfl, rfl, by decide⟩)
  · rcases only g' ((ranks_lawful .today).here c).1 with rfl | rfl | rfl <;> revert m <;> decide
  · rcases only t ((ranks_lawful .today).here c).1 with rfl | rfl | rfl <;> cases b
  · rcases m with m | ⟨d, _, _, _, _, _, b, i, _⟩
    · cases m
    · cases b; cases i
  · obtain ⟨t, c, z⟩ := b
    rcases only t ((ranks_lawful .today).here c).1 with rfl | rfl | rfl <;> rcases z with z | ⟨_, _, _, _, z, _⟩ <;> cases z

/-! ## RIGHTS-36: whoever is in again pours everything in -/

/-- **Bob was out for a year and wrote on in his own copy. Alice lets him in again, and all of it is in the document.** -/
theorem flood_breaks_RIGHTS_36 : ¬ RIGHTS_36 (flood .today) := fun line => joins_too.2 fun {_ _ _ _ _ _} ti b pr un tn r y nu nt => line.1 _ _ _ _ _ _ ti b pr un tn r y nu nt

/-! ## RIGHTS-37: what is settled lasts as long as whoever settled it -/

/-- Whoever manages can settle, and it holds as long as they manage. -/
noncomputable def whileThere (g : Grouping) : Deciding := { ranks g with counts := fun h s => (∃ q l, s.body = .says (.settle q l)) ∧ Here h s ∧ (ranks g).now h s.who s.part .manage }
/-- Somebody whom nobody let in had put this there. Carol settled it when she closed the accounts. -/
def paid : Record := { name := 7, who := 6 }
def carolCloses : Record := { name := 3, who := 1, under := [1], heard := [1], body := .says (.settle none [7]) }
def carolGone : Record := { name := 9, who := 0, heard := [1, 3], body := .says (.stop 1 .manage [3]) }
/-- **Alice puts Carol out, and the accounts that Carol had closed are open again.** -/
theorem whileThere_breaks_RIGHTS_37 : ¬ RIGHTS_37 (whileThere .today) := fun line => by
  let l := [carolIn, carolCloses, paid]
  let h : List Fact := l.map .record
  have now : (ranks .today).now h 1 1 .manage := in_by (s := carolIn) (k := .manage) (.head _) rfl rfl rfl (by decide) rfl rfl rfl (by decide) (by decide) none fun _ e => by cases e
  have g := line h carolCloses none [7] paid [.record carolGone] ⟨rfl, (fun ⟨_, e⟩ => nomatch e), (fun e m => nomatch m), fun ⟨e, m, _⟩ => nomatch m⟩ ⟨⟨_, _, rfl⟩, ⟨.tail _ (.head _), rfl⟩, now⟩ (.inl rfl) rfl (.head _)
  have mem : ∀ {r}, Here (.record carolGone :: h) r → r = carolGone ∨ r = carolIn ∨ r = carolCloses ∨ r = paid := fun a => by have := a.1; simpa [h, l] using this
  have out := (out_by (g := .today) (h := h) (s := carolGone) (x := .manage) rfl rfl rfl (by decide) (by decide) rfl fun r a =>
    (by decide : ∀ r ∈ l, carolGone.name ∉ r.under ++ r.heard) r (listed_here a)).2.1
  cases g with
  | settled _ _ z =>
    obtain ⟨s, _, _, ⟨⟨⟨_, _, x⟩, a, n⟩, _⟩, _⟩ := z
    rcases mem a with rfl | rfl | rfl | rfl <;> first | exact out n | cases x
  | fit _ _ clear =>
    rcases (clear.1 .add trivial).2 with e | ⟨k, ek, r, st, _⟩
    · cases e
    · rcases mem st.1.here.1 with rfl | rfl | rfl | rfl
      · have := st.2.1.1; revert this; cases ek; decide
      · have := st.2.1.1; revert this; cases ek; decide
      · have := st.2.1.1; revert this; cases ek; decide
      · have := st.2.1.1; revert this; cases ek; decide

/-! ## RIGHTS-23: whoever has the link is in -/

/-- An invitation is enough: whoever used it is in. -/
noncomputable def byLink (g : Grouping) : Deciding := { ranks g with now := fun h w p x => (ranks g).now h w p x ∨ ∃ i u c l e k, Here h i ∧ Here h u ∧ i.part = p ∧ i.body = .says (.invite c l e) ∧ x ∈ l ∧ u.body = .says (.useOf i.name c k) ∧ u.who = w }
def link : Record := { name := 1, who := 0, body := .says (.invite 40 [.add] none) }
def stranger : Record := { name := 2, who := 9, heard := [1], body := .says (.useOf 1 40 41) }
/-- **A stranger finds the link a year later, and is in**, and nobody had said who they are. -/
theorem byLink_breaks_RIGHTS_23 : ¬ RIGHTS_23 (byLink .today) := fun line => by
  let l := [link, stranger]
  have mem : ∀ {r}, Here (l.map .record) r → r = link ∨ r = stranger := fun a => by have := listed_here (l := l) ⟨.inl a.1, a.2⟩; simpa [l] using this
  have cl : (ranks .today).counts (l.map .record) link := by
    refine ⟨⟨.head _, rfl⟩, ⟨_, rfl⟩, ?_⟩
    rw [show aboutRight link = false from rfl]; exact fun _ _ _ _ => first_has rfl
  have only : (byLink .today).OnlyBy (l.map .record) link 9 := ⟨by decide, fun s v a b gv _ => by
    rcases mem a with rfl | rfl <;> cases b <;> rcases gv with gv | gv <;> cases gv⟩
  have ⟨_, _, s, c, _, _, _, _, _, _, _, _, _, _, _, _, _, b, _⟩ := (line (l.map .record) link (timely_all (by decide)) (fun {r t} a b e => one_named (l := l) (by decide) (listed_here ⟨.inl a.1, a.2⟩) (listed_here ⟨.inl b.1, b.2⟩) e)
    cl ⟨_, _, _, rfl⟩).1 9 1 .add only (.inr ⟨link, stranger, _, _, _, _, ⟨.head _, rfl⟩, ⟨.tail _ (.head _), rfl⟩, rfl, rfl, .head _, rfl, rfl⟩) fun e => by cases e.1
  rcases mem ((ranks_lawful .today).here c).1 with rfl | rfl <;> cases b

/-! ## RIGHTS-31: whoever left is still sealed to -/

/-- Whoever leaves is out with their devices, and stays on the list of those who may read. -/
noncomputable def stillListed (g : Grouping) : Deciding := { ranks g with acts := fun h w _ => ¬ ∃ s k l, Here h s ∧ s.who = w ∧ s.body = .says (.leave k l) }
/-- **Bob has left, and everything is still sealed for him**, also the news about why. -/
def bobLeaves : Record := { name := 4, who := 2, part := everywhere, heard := [2], body := .says (.leave none []) }
theorem stillListed_breaks_RIGHTS_31 : ¬ RIGHTS_31_gone (stillListed .today) := fun line => by
  let l := [bobIn, bobLeaves]
  have c : (ranks .today).counts (l.map .record) bobLeaves := by
    refine ⟨⟨.tail _ (.head _), rfl⟩, ⟨_, rfl⟩, ?_⟩
    rw [show aboutRight bobLeaves = false from rfl]
    exact fun v x e t => by cases e; cases t
  refine (line (l.map .record) bobLeaves 2 _ _ c rfl rfl rfl (fun d a => a ⟨bobLeaves, _, _, ⟨.tail _ (.head _), rfl⟩, rfl, rfl⟩)).1 1 .add nofun ?_
  exact in_by (l := l) (s := bobIn) (k := .add) (.head _) rfl rfl rfl (by decide) rfl rfl rfl (by decide) (by decide) none fun _ e => by cases e
/-- **And managers in ranks keep the same line where nobody can leave at all**: whoever says that they leave goes on, on all their devices, so nothing is asked. -/
theorem nobody_leaves_keeps_RIGHTS_31 (g : Grouping) : RIGHTS_31_gone (ranks g) := fun _ _ _ _ _ _ _ _ _ no => absurd trivial (no 0)
end Ecrdt.One
