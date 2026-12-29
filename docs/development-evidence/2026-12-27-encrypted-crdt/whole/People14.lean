import Layer4p
/-! **Something bad for each line about who stands where** (`Layer4p`), each a way of deciding with one mistake that somebody could make. -/
namespace Ecrdt.One
open Ranks
section
variable {g : Grouping}
theorem ranks_only {r t : Record} (m : Here [.record r] t) : t = r := by have := m.1; simpa using this
theorem fresh_nil {s : Record} : ∀ r, Head [] r → r.name ≠ s.name ∧ s.name ∉ r.told := fun _ m => m.1.elim (fun i => nomatch i) fun ⟨_, _, i⟩ => nomatch i

/-- **RIGHTS-4.** Whoever can show a signed permission is in. Who signed it is written down and never looked at. -/
noncomputable def signedPaper (g : Grouping) : Deciding := { ranks g with now := fun h w p x => (ranks g).now h w p x ∨ ∃ s t q, Here h s ∧ Near p s.part ∧ s.body = .says (.give w x t q) }
/-- **Mallory, who is nobody here, lets in her friend.** -/
def friend : Record := { name := 1, who := 5, body := .says (.give 6 .add [] [0, 1]) }
theorem signedPaper_breaks_RIGHTS_4 : ¬ RIGHTS_4 (signedPaper g) := fun line => by
  refine line.1 [.record friend] 1 (fun w => w = 5 ∨ w = 6) (fun w e m => ?_) (fun s w m _ _ _ => ?_) 6 .add (.inr rfl) (fun e => nomatch e) (.inr ⟨friend, _, _, ⟨.head _, rfl⟩, .inl rfl, rfl⟩)
  · have : w = 0 := by simpa [signedPaper, ranks] using m
    subst this; exact absurd e (by decide)
  · rw [ranks_only m]; exact .inl rfl

/-- **RIGHTS-17.** One list of members for the whole document. -/
noncomputable def oneListForAll (g : Grouping) : Deciding := { ranks g with now := fun h w _ x => ∃ q, (ranks g).now h w q x }
/-- **Bob may add things to the shopping list, and by that also to the diary.** -/
def bobShops : Record := { name := 2, who := 0, body := .says (.give 2 .add [] [0, 1]) }
theorem oneListForAll_breaks_RIGHTS_17 : ¬ RIGHTS_17 (oneListForAll .today) := fun line => by
  have f : Fair bobShops := ⟨by decide, by decide, by decide⟩
  have t : target .today bobShops = some (2, .add) := rfl
  have now : (ranks .today).now [.record bobShops] 2 1 .add := .inr ⟨.add, rfl, bobShops, ⟨counts_iff.mpr ⟨⟨⟨⟨.head _, rfl⟩, rfl⟩, 2, .add, t, f⟩, .inl rfl⟩, ⟨t, f⟩, rfl, (fun _ e => nomatch e), bobShops, .inl rfl, fun d e => by
    have := ranks_only e.1.here.1; subst this; exact nomatch e.2.2.1⟩, nofun⟩
  have ⟨q, n⟩ := ((line [] bobShops 2 (by decide)).2.1 2 .add).mp ⟨1, now⟩
  rcases n with e | ⟨_, _, r, st, _⟩
  · cases e
  · exact nomatch st.1.here.1.1

/-- **RIGHTS-29.** Whoever manages may say whether something shows, and it is written down as a wish. -/
noncomputable def noted (g : Grouping) : Deciding := { ranks g with counts := fun h s => (ranks g).counts h s ∧ ∀ i y, s.body ≠ .says (.shown i y) }
/-- **Two have said different things, and whatever anybody says now, it stays undecided.** -/
theorem noted_breaks_RIGHTS_29 : ¬ RIGHTS_29 (noted g) := fun line => by
  let s : Record := { name := 1, who := 0, body := .says (.shown ⟨9, 0⟩ true) }
  have pr : (noted g).Proper [] s .manage := ⟨rfl, trivial, fun n m => by simp [noted, ranks] at m, fun _ m => (nomatch m.1), by decide, fresh_nil⟩
  obtain ⟨q, all⟩ := line.2 [] s ⟨9, 0⟩ true ⟨id, fun _ m => nomatch m.1⟩ rfl (first_has rfl) id pr
  have never : ∀ {t y}, ¬ LastSaid (noted g) (.record (s.from_ q) :: []) s.part ⟨9, 0⟩ t y := fun z => z.2.1.2 _ _ z.2.2.1
  rcases (all False).mpr rfl with ⟨⟨_, z⟩, _⟩ | ⟨_, z⟩
  · exact never z
  · exact z

/-- **COST-5.** Of two words about how much is kept the newer one holds, as with everything else. -/
def newestHolds (a : Deciding) : Deciding := { a with most := fun h w p => (h.findSome? fun | .record s => (match s.body with | .says (.raise v n) => if v = w ∧ (s.part = p ∨ s.part = everywhere) then some n else none | _ => none) | _ => none).getD (a.most [] w p) }
/-- **A manager says that of Bob's nothing is kept, and all that he wrote is refused.** -/
theorem newestHolds_breaks_COST_5 {a : Deciding} {least : Nat} (some_ : 0 < least) : ¬ COST_5_raise (newestHolds a) least := fun line => by
  have := line.1 [.record { name := 1, who := 0, body := .says (.raise 2 0) }] 2 1
  have e : (newestHolds a).most [.record { name := 1, who := 0, body := .says (.raise 2 0) }] 2 1 = 0 := by simp [newestHolds, List.findSome?]
  rw [e] at this; exact absurd (Nat.lt_of_lt_of_le some_ this) (Nat.lt_irrefl _)

/-- **RIGHTS-15, settling.** Managers in ranks with nothing in front: whoever stands first settles alone. **So does whoever has their phone.** -/
theorem ranks_break_TWO_SETTLE (named : List Who) : ¬ TWO_SETTLE (ranks g) named := fun line => by
  let s : Record := { name := 1, who := 0, body := .says (.settle none []) }
  obtain ⟨t, m, _, ne, _⟩ := line.1 [.record s] s (.inl ⟨_, _, rfl⟩) ⟨⟨.head _, rfl⟩, ⟨_, rfl⟩, fun _ _ _ _ => first_has rfl⟩
  have := ranks_only m; subst this
  exact ne rfl

/-! ## Whoever began it stands first, for ever

    That is how managers in ranks are without `placed`, and how many programs are: whoever opened the group owns it. -/
open Placed in
theorem none_there {r : Record} : ¬ Here [] r := fun m => nomatch m.1
/-- Alice's father began it. One person is asked, she herself or somebody else. -/
def fathers (asks : List Who) : Founding := { confirm := asks, code := fun _ _ => True }
/-- **He hands it to her (1), with his secret, and she says yes. It is still his.** -/
theorem ranks_break_RIGHTS_34 : ¬ RIGHTS_34 (fathers [1]) id (ranks g) := fun line => by
  let C : Record := { name := 1, who := 0, part := everywhere, body := .says (.hand 1 7 []) }
  let y : Record := { name := 2, who := 1, part := everywhere, day := some 3, body := .says (.agree 1) }
  have ⟨_, o, _⟩ := line.said [] ⟨none, 0, [1]⟩ C [y] 1 7 [] (by show (Placed.stood _ (Placed.all_ []))[0]? = _; rw [Placed.stood_nil]; rfl) ⟨⟨rfl, rfl⟩, fun _ m => absurd m none_there, .inl ⟨_, _, _, rfl⟩, fun _ m => by cases List.mem_singleton.mp m; exact ⟨rfl, rfl, rfl⟩⟩ rfl rfl rfl rfl trivial
    ⟨fun _ m => by cases List.mem_singleton.mp m; exact nofun, .inr ⟨y, .head _, rfl, fun z m => by cases List.mem_singleton.mp m; exact .inl rfl⟩, [1], by decide, fun d m => by cases List.mem_singleton.mp m; exact ⟨.head _, y, .head _, rfl⟩, by decide⟩ ⟨0, trivial⟩
  cases o 1
/-- **He named her to follow him, and dies. Bob (2) says yes, forty days later. Nothing comes of it**, and his phone is still first. -/
theorem ranks_break_RIGHTS_15 : ¬ RIGHTS_15 (fathers [2]) id (ranks g) := fun line => by
  let N : Record := { name := 1, who := 0, place := [0, 0], part := everywhere, day := some 0, body := .says (.follows .manage 1 30) }
  let V : Record := { name := 2, who := 1, part := everywhere, body := .says (.takeOver 1) }
  let y : Record := { name := 3, who := 2, part := everywhere, day := some 40, body := .says (.agree 2) }
  have only : ∀ {r}, Here [.record N] r → r = N := fun m => by have := m.1; simpa using this
  have st : Placed.stood (fathers [2]) (Placed.all_ [.record N]) = [⟨none, 0, [2]⟩] := by
    have no : Placed.next (fathers [2]) (Placed.all_ [.record N]) (Placed.going (fathers [2]) (Placed.all_ [.record N]) 0) = none := Placed.next_none.mpr fun C x c => by
      rcases c.choose_spec.1.1 with c | c
      · obtain ⟨a, _, ⟨_, _, b, _⟩, _⟩ := c; rw [only a.1] at b; cases b
      · obtain ⟨a, _, _, _, _, _, _, _, _, _, _, _, b, _⟩ := c; rw [only a.1] at b; cases b
    obtain ⟨n, en⟩ := Placed.stood_going (F := fathers [2]) (T := Placed.all_ [.record N])
    have := Placed.going_stuck no n; rw [Nat.zero_add] at this; rw [en, this]; rfl
  have ⟨_, o, _⟩ := line.takes [.record N] ⟨none, 0, [2]⟩ N V [y] 1 30 0 (fun a b x y _ => (only x).trans (only y).symm) (by show (Placed.stood _ _)[0]? = _; rw [show id [Fact.record N] = [Fact.record N] from rfl, st]; rfl) ⟨⟨.head _, rfl⟩, rfl⟩ rfl rfl rfl rfl rfl
    ⟨⟨rfl, rfl⟩, fun r m => by rw [only m]; decide, .inr ⟨_, rfl⟩, fun _ m => by cases List.mem_singleton.mp m; exact ⟨rfl, rfl, rfl⟩⟩ rfl rfl rfl (fun _ m => by cases List.mem_singleton.mp m; exact ⟨40, rfl, by decide⟩)
    ⟨[2], by decide, fun d m => by cases List.mem_singleton.mp m; exact ⟨.head _, .inr ⟨y, .head _, rfl⟩⟩, by decide⟩ ⟨2, .head _, by decide, y, .head _, rfl⟩ ⟨0, trivial⟩
  cases o 1
end
end Ecrdt.One
