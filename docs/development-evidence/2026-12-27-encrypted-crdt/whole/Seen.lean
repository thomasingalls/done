import Frame
import Breaks5
/-! **What any library shows of a small world**, if it keeps the lines that say so. And how to change one of its answers: `alike_from` shows that whoever answered alike still does. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing} {L : Library}

section
variable (m14 : MERGE_14 a L) (law : a.Lawful) (b : Begins a) {h : List Fact} (so : soloActs h 1 = true)
theorem so_reads (b : Begins a) (so : soloActs h 1 = true) : Reads a (held a mine (got h)) 0 1 := b.now (got_still (am_still (al_ so).1)) 1 .read
theorem so_one (so : soloActs h 1 = true) : OneName (held a mine (got h)) := got_one h (am_one (al_ so).1)
include m14 law b
/-- Whatever was made is on view where nothing was deleted. -/
theorem on_view (t3 : TYPE_3 K a o L) (so : soloActs h 1 = true) (cl : clean (actsOf h) = true) {m : Putting} (hm : Put (actsOf h) m) : L.look (L.run mine (got h)) 0 1 m.item = .present :=
  ((t3 mine (got h) 0 1 (got_calm h) (so_one so) (so_reads b so)).1 m.item).mpr ((any_plain m14 law b so).shown cl hm)
/-- What a page holds. -/
theorem on_page_ (t3 : TYPE_3 K a o L) (so : soloActs h 1 = true) (cl : clean (actsOf h) = true) (bx : Option Id) (i : Id) :
    i ∈ L.page (L.run mine (got h)) 0 1 bx ↔ ∃ m, Put (actsOf h) m ∧ m.item = i ∧ m.spot.box = bx := by
  have pl := any_plain m14 law b so
  refine (((t3 mine (got h) 0 1 (got_calm h) (so_one so) (so_reads b so)).2.2 bx).2.2 i).trans ⟨fun ⟨_, m, l, e⟩ => ?_, fun ⟨m, p, e, x⟩ => ⟨e ▸ pl.shown cl p, m, (pl.lies (clean_still cl)).mpr ⟨p, e⟩, x⟩⟩
  have ⟨p, q⟩ := (pl.lies (clean_still cl)).mp l
  exact ⟨m, p, q, e⟩
end
/-- Of two things in a list one is before the other. -/
theorem two_in {A : Type} {x y : A} : ∀ {l : List A}, x ∈ l → y ∈ l → x ≠ y → [x, y].Sublist l ∨ [y, x].Sublist l
  | [], hx, _, _ => nomatch hx
  | z :: l, hx, hy, ne => by
    rcases List.mem_cons.mp hx with e1 | m1 <;> rcases List.mem_cons.mp hy with e2 | m2
    · exact absurd (e1.trans e2.symm) ne
    · subst e1; exact .inl (.cons_cons _ (List.singleton_sublist.mpr m2))
    · subst e2; exact .inr (.cons_cons _ (List.singleton_sublist.mpr m1))
    · exact (two_in m1 m2 ne).imp (.cons _) (.cons _)
/-- Whoever answered alike still does, but for what was changed. For that the last step is to be given. -/
macro "alike_from " e:term " else " t:tactic : tactic => `(tactic| exact ⟨by first | exact ($e).verdict | ($t:tactic), by first | exact ($e).final | ($t:tactic), by first | exact ($e).fate | ($t:tactic), by first | exact ($e).gap | ($t:tactic), by first | exact ($e).clashes | ($t:tactic),
  by first | exact ($e).look | ($t:tactic), by first | exact ($e).shows | ($t:tactic), by first | exact ($e).page | ($t:tactic), by first | exact ($e).where_ | ($t:tactic), by first | exact ($e).field | ($t:tactic), by first | exact ($e).marked | ($t:tactic), by first | exact ($e).view | ($t:tactic),
  by first | exact ($e).credits | ($t:tactic), by first | exact ($e).before | ($t:tactic), by first | exact ($e).title | ($t:tactic), by first | exact ($e).lacks | ($t:tactic), by first | exact ($e).puzzled | ($t:tactic), by first | exact ($e).may | ($t:tactic), by first | exact ($e).open_ | ($t:tactic), by first | exact ($e).sealsTo | ($t:tactic),
  by first | exact ($e).everRead | ($t:tactic), by first | exact ($e).room | ($t:tactic), by first | exact ($e).tells | ($t:tactic), by first | exact ($e).gives | ($t:tactic), by first | exact ($e).compares | ($t:tactic), by first | exact ($e).held | ($t:tactic)⟩)
macro "but_from " e:term " else " t:tactic : tactic => `(tactic| exact ⟨by first | exact ($e).verdict | ($t:tactic), by first | exact ($e).fate | ($t:tactic), by first | exact ($e).names | ($t:tactic), by first | exact ($e).thing | ($t:tactic), by first | exact ($e).page | ($t:tactic),
  by first | exact ($e).people | ($t:tactic), by first | exact ($e).gives | ($t:tactic)⟩)
macro "common_from " e:term " else " t:tactic : tactic => `(tactic| exact ⟨by first | exact ($e).1 | ($t:tactic), by first | exact ($e).2.1 | ($t:tactic), by first | exact ($e).2.2.1 | ($t:tactic), by first | exact ($e).2.2.2.1 | ($t:tactic), by first | exact ($e).2.2.2.2.1 | ($t:tactic),
  by first | exact ($e).2.2.2.2.2.1 | ($t:tactic), by first | exact ($e).2.2.2.2.2.2.1 | ($t:tactic), by first | exact ($e).2.2.2.2.2.2.2.1 | ($t:tactic), by first | exact ($e).2.2.2.2.2.2.2.2.1 | ($t:tactic), by first | exact ($e).2.2.2.2.2.2.2.2.2.1 | ($t:tactic),
  by first | exact ($e).2.2.2.2.2.2.2.2.2.2.1 | ($t:tactic), by first | exact ($e).2.2.2.2.2.2.2.2.2.2.2.1 | ($t:tactic), by first | exact ($e).2.2.2.2.2.2.2.2.2.2.2.2 | ($t:tactic)⟩)

/-! ## There is no room

    **It says of everybody that there is no room for them, whatever they did.** Then nobody can ever write anything, and all that is promised of what they write is kept. LOCAL_1 is the only line that notices. -/
def noRoom (L : Library) : Library := L.re { L.answers with room := fun _ _ _ => 0 }
theorem noRoom_even : Even L { L.answers with room := fun _ _ _ => 0 } :=
  ⟨fun s t e => by alike_from e else rfl, fun g s t e => by but_from e else exact ⟨e.people.1, e.people.2.1, e.people.2.2.1, e.people.2.2.2.1, rfl⟩, fun s t e => by common_from e else rfl, rfl⟩
theorem noRoom_breaks_LOCAL_1 (law : a.Lawful) (b : Begins a) : ¬ LOCAL_1 K a o (noRoom L) := fun line => by
  have st : Still (held a mine []) := fun s w x _ => nomatch x.1
  refine (line mine [] 0 1 0 none none none [] 1 (fun _ m => nomatch m) (fun _ _ x => nomatch x.1) (b.now st 1 .add) (b.now st 1 .read) (b.acts _ _) (fun _ e => nomatch e) (fun _ e => e.elim (fun e => nomatch e) fun e => nomatch e) ⟨(fun r x => nomatch x.1), fun _ _ _ m => nomatch m⟩ (fun rs _ all => ?_)
    fun x c => ?_).1 rfl
  · cases rs with
    | nil => exact Nat.lt_of_lt_of_le (by decide) (b.room st 0 1)
    | cons r rs => exact nomatch (all r (.head _)).1.1.1
  · exact absurd (law.here c.1).1.1 nofun
theorem noRoom_keeps {but : List Line} (e : KeepsBut K a o but L) : KeepsBut K a o (.local_1 :: but) (noRoom L) := keeps_re noRoom_even e [.local_1] (by the_rest_is_the_same)
end Ecrdt.One
