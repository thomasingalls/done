import Small
/-! **What the attacks on the fourth layer got, as rules that somebody could write.** Two people who had built nothing of it found each of these in the library, or in the way in which it decides who may do what. Each stands here as it was, and something refuses it now. (Others are in `Small`, `Breaks30` and `People18`.) -/
namespace Ecrdt.One.Small
open Equals (Choice equal)
open Equals.Ask (here fine)

/-! ## One person settles for good, with a sheet of paper -/

/-- A word that settles counts also if its maker shows a recovery secret and lists it. That was meant for whoever is alone. -/
def oneSheet (named : List Who) (a : Deciding) : Deciding := { a with
  counts := fun h s => a.counts h s ∧ (s.settles → ∃ t, Here h t ∧ (Seconds named t s ∨ t.part = s.part ∧ t.who = s.who ∧ ∃ z l, t.body = .says (.begin_ z l) ∧ s.name ∈ l)) }
/-- **Mallory (5) was named to settle when the club began, and was thrown out years ago.** He signs that nothing of all that is here stays, and shows his own sheet. Nobody else is needed, nothing ever takes it back, and it makes no difference what anybody had said about him. A photograph of somebody else's old sheet would do as well. -/
theorem oneSheet_breaks_TWO_SETTLE (c : Choice) (m : 5 ∈ c.settlers) (named : List Who) : ¬ TWO_SETTLE (oneSheet named (equal c)) named := fun line => by
  let s : Record := { name := 2, who := 5, body := .says (.settle none []) }
  let b : Record := { name := 3, who := 5, body := .says (.begin_ 105 [2]) }
  have ⟨t, ht, _, ne, _⟩ := line.1 [.record b, .record s] s (.inl ⟨_, _, rfl⟩) ⟨⟨⟨.tail _ (.head _), rfl⟩, _, rfl, fun x e => by cases e; exact m⟩, fun _ => ⟨b, ⟨.head _, rfl⟩, .inr ⟨rfl, rfl, _, _, rfl, .head _⟩⟩⟩
  have : t = b ∨ t = s := by simpa using ht.1
  rcases this with e | e <;> subst e <;> exact ne rfl

/-! ## A photograph takes the document from its owner

    All are equal, and the document is Alice's (0). Mallory (5) manages together with her, and has a photograph of a sheet that she replaced years ago. -/

/-- Equal managers whose owner can hand the document on, with everything in front. The library was like that at first. -/
noncomputable def handsOn (who : List Who) (c : Choice) : Deciding := people names paper (plainEqual who c)
namespace Owner
/-- The document is Alice's. -/
def hers : Choice := { first := [0, 5], some := by simp, owner := some 0 }
/-- Alice, on her phone: this sheet takes the place of the old one. -/
def renewed : Record := { name := 1, device := 0, who := 0, part := everywhere, body := .says (.renew 100 200) }
/-- Mallory, on a phone 77 that was never hers, in her name, with the old sheet. By this she begins nothing. -/
def shows : Record := { name := 2, device := 77, who := 0, part := everywhere, heard := [1], body := .says (.begin_ 100 []) }
/-- And there: "the document is Mallory's now." -/
def gives : Record := { name := 3, device := 77, who := 0, part := everywhere, heard := [1, 2], body := .says (.hand 5 100 []) }
/-- Mallory takes it, and puts her out. -/
def takes : Record := { name := 4, device := 5, who := 5, part := everywhere, heard := [1, 2, 3], body := .says (.hand 5 105 []) }
def outs : Record := { name := 5, device := 5, who := 5, part := everywhere, heard := [1, 2, 3, 4], body := .says (.stop 0 .manage []) }
def rows : List Record := [outs, takes, gives, shows, renewed]
theorem mem_ {t : Record} (m : Here (here rows) t) : t = outs ∨ t = takes ∨ t = gives ∨ t = shows ∨ t = renewed := by obtain ⟨_, a, e⟩ := List.mem_map.mp m.1; cases e; simpa [rows] using a
theorem quiet (w) : Quiet (here rows) w := fun s a _ => by rcases mem_ a with e | e | e | e | e <;> subst e <;> exact ⟨nofun, nofun⟩
theorem k0 : Mine.Known names paper (here rows) 0 (.inl 0) := .first _ rfl
theorem k77 : Mine.Known names paper (here rows) 0 (.inl 77) := .again shows 100 [] ⟨⟨by simp [here, rows], rfl⟩, rfl⟩ rfl rfl .secret
/-- Nobody ever began again, also not Alice: what he showed opens nothing any more. -/
theorem never (w) : Mine.Never names paper (here rows) w := by
  rintro ⟨b, t, z, l, e, _, o⟩
  rcases mem_ t.1.1 with q | q | q | q | q <;> subst q <;> cases e
  have w0 : (0 : Who) = w := t.2.1
  subst w0
  exact absurd (o renewed 200 ⟨⟨⟨by simp [here, rows], rfl⟩, rfl⟩, rfl, ⟨rfl, _, rfl, rfl⟩, Mine.real_on k0 rfl⟩ k0 rfl (by decide)) (by simp [renewed])
theorem all_evidence : sieve.sift (here rows) = here rows := sift_here fun r m => by
  simp only [rows, List.mem_cons, List.not_mem_nil, or_false] at m
  rcases m with e | e | e | e | e <;> subst e
  · exact kept_calm (never _) (quiet _) rfl rfl
  · exact kept_always ⟨_, rfl, .inr rfl⟩ ⟨.inl (.first _ rfl), fun z e => by cases e; exact .secret⟩
  · exact kept_always ⟨_, rfl, .inr rfl⟩ ⟨.inl k77, fun z e => by cases e; exact .secret⟩
  · exact kept_always ⟨_, rfl, .inl rfl⟩ (Mine.real_begin ⟨rfl, rfl⟩ rfl .secret)
  · exact kept_always ⟨_, rfl, .inl rfl⟩ (Mine.real_on k0 rfl)
/-- **The document is his**, and she has the phone that she always had. **The line about equal managers refuses it** (`RIGHTS_34_stays`). -/
theorem photograph (who : List Who) : (handsOn who hers).owner (here rows) everywhere (some 5) ∧ Mine.In names paper (here rows) 0 0 ∧ ¬ RIGHTS_34_stays (handsOn who hers) := by
  have F : fine hers rows everywhere = true := by decide
  have his : (handsOn who hers).owner (here rows) everywhere (some 5) := by
    show (equal hers).owner (sieve.sift (here rows)) everywhere (some 5)
    rw [all_evidence]; exact (Equals.Ask.owner_right F _).mpr (by decide)
  refine ⟨his, first_in (never 0) (quiet 0), fun line => ?_⟩
  have o := line _ _ _ his
  have := (Equals.owner_nil (c := hers) (p := everywhere)).mp o
  cases this.1
/-- And with the library as it is now it is still hers, whatever he signs. -/
theorem still_hers (who : List Who) (h : List Fact) (p : Part) (w : Who) (o : (withEquals names paper who hers).owner h p (some w)) : w = 0 := by
  have := (Equals.owner_nil (c := hers) (p := p)).mp (never_handed names paper who hers h p w o)
  exact (Option.some.inj this.1).symm
end Owner

/-! ## Who has to confirm, where managers stand in ranks -/
namespace Confirm
open Placed
/-- They say yes to something, or take something over themselves. -/
def Speaks (T : Record → Prop) (d : Who) : Prop := ∃ a n, T a ∧ a.who = d ∧ (a.body = .says (.agree n) ∨ a.body = .says (.takeOver n))
/-- **As long as no more than half of those who are asked say anything, the first place never goes on**, neither by handing it over nor to a successor, whatever anybody else signs, whoever stands first included. Who is asked can be changed only by a word that these same people confirm. So a club has to do that in time (11.22 in `clashes.tsv`, question 10). -/
theorem blocked {F : Founding} {T : Record → Prop} (few : ∀ D : List Who, D.Nodup → (∀ d ∈ D, d ∈ F.confirm ∧ Speaks T d) → 2 * D.length ≤ F.confirm.length + F.liars) : stood F T = [⟨none, F.first, F.confirm⟩] := by
  have no_half : ∀ {P : Who → Prop}, (∀ d, P d → Speaks T d) → ¬ MoreThanHalf F.liars F.confirm P := fun says ⟨D, nd, all, len⟩ => absurd (few D nd fun d m => ⟨(all d m).1, says d (all d m).2⟩) (Nat.not_le.mpr len)
  have yes : ∀ {n d w}, Yes T n d w → Speaks T d := fun ⟨a, _, t, w, b, _⟩ => ⟨a, _, t, w, .inl b⟩
  have none_ : next F T (going F T 0) = none := next_none.mpr fun C x ⟨e, ⟨c, _⟩, _⟩ => by
    rcases c with ⟨_, ⟨s, hs, _, _, half⟩, _⟩ | ⟨tV, _, N, _, s, hs, _, _, _, _, _, _, bV, _, half, _⟩
    · cases hs; exact no_half (fun d z => yes z.1) half
    · cases hs; exact no_half (fun d z => z.elim (fun e => ⟨C, _, tV, e.symm, .inr bV⟩) yes) half
  have stuck : ∀ n, going F T n = [⟨none, F.first, F.confirm⟩] := fun n => by have := going_stuck none_ n; rw [Nat.zero_add] at this; exact this
  obtain ⟨n, e⟩ := stood_going (F := F) (T := T); rw [e]; exact stuck n
/-- **So if a document names nobody for it, its first place is never anybody else's**, with everything in front that an application gets. At first the secret was enough then, and a photograph of an old sheet was as good as the last one. -/
theorem nobody_asked (F : Founding) (g : Grouping) (nobody : F.confirm = []) (h : List Fact) (p : Part) (o : Option Who) : (withRanks names paper F g).owner h p o ↔ o = some F.first := by
  show (∃ s, (stood { F with code := anyCode } (all_ (sieve.sift h)))[0]? = some s ∧ o = some s.who) ↔ _
  rw [blocked (F := { F with code := anyCode }) fun D _ all => by
    cases D with
    | nil => exact Nat.zero_le _
    | cons d D => have := (all d (.head _)).1; rw [show ({ F with code := anyCode } : Founding).confirm = [] from nobody] at this; cases this]
  exact ⟨fun ⟨s, e, q⟩ => by cases e; exact q, fun e => ⟨_, rfl, e⟩⟩

/-! ### An heir among those who are asked

    Alice (0) names her daughter (1), her brother (2) and a friend (3) to say yes, and that one of them may lie. Her daughter is to follow her. As all three are needed, she could never have followed as long as her own word was no yes, whatever anybody signed. -/
def heirs : Founding := { first := 0, confirm := [1, 2, 3], liars := 1, code := fun _ _ => True }
def naming : Record := { name := 1, who := 0, part := everywhere, place := [0, 0], day := some 1, body := .says (.follows .manage 1 30) }
def taking : Record := { name := 2, who := 1, part := everywhere, heard := [1], body := .says (.takeOver 1) }
def yes (n : Name) (w : Who) : Record := { name := n, who := w, part := everywhere, heard := [1, 2], day := some 400, body := .says (.agree 2) }
theorem heir_has_it (g : Grouping) : ∀ p, (Placed.placed heirs g).owner (after_ [.record naming] taking [yes 3 2, yes 4 3]) p (some 1) := by
  have only : ∀ {r}, Here [.record naming] r → r = naming := fun m => by have := m.1; simpa using this
  have st : stood heirs (all_ [.record naming]) = [⟨none, 0, [1, 2, 3]⟩] := by
    have no : next heirs (all_ [.record naming]) (going heirs (all_ [.record naming]) 0) = none := next_none.mpr fun C x c => by
      rcases c.choose_spec.1.1 with ⟨a, _, ⟨_, _, b, _⟩, _⟩ | ⟨a, _, _, _, _, _, _, _, _, _, _, _, b, _⟩ <;> rw [only a.1] at b <;> cases b
    obtain ⟨n, en⟩ := stood_going (F := heirs) (T := all_ [.record naming])
    have := going_stuck no n; rw [Nat.zero_add] at this; rw [en, this]; rfl
  have mem : ∀ {y}, y ∈ [yes 3 2, yes 4 3] → y = yes 3 2 ∨ y = yes 4 3 := fun m => by simpa using m
  exact (taking_works (F := heirs) (g := g) (h := [.record naming]) (N := naming) (x := 1) (wait := 30) (day := 1) (fun a b x y _ => (only x).trans (only y).symm) (s0 := ⟨none, 0, [1, 2, 3]⟩) (by rw [st]; rfl) ⟨⟨.head _, rfl⟩, rfl⟩ rfl rfl rfl rfl rfl
    ⟨⟨rfl, rfl⟩, fun r m => by rw [only m]; decide, .inr ⟨_, rfl⟩, fun _ m => by rcases mem m with e | e <;> subst e <;> exact ⟨rfl, rfl, rfl⟩⟩ rfl rfl (fun _ m => by rcases mem m with e | e <;> subst e <;> exact ⟨400, rfl, by decide⟩)
    ⟨[1, 2, 3], by decide, fun d m => ⟨m, by simp only [List.mem_cons, List.not_mem_nil, or_false] at m; rcases m with e | e | e <;> subst e <;> first | exact .inl rfl | exact .inr ⟨yes 3 2, by simp, rfl⟩ | exact .inr ⟨yes 4 3, by simp, rfl⟩⟩, by decide⟩
    ⟨2, by decide, by decide, yes 3 2, by simp, rfl⟩).2.1
end Confirm
end Ecrdt.One.Small
