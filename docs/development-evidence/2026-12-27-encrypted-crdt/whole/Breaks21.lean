import Layer4d
import Breaks20
import RanksBreak
/-! **The three lines about whoever decides that neither ranks nor equal managers keep yet**, and a way of deciding that keeps the third. Then bad ways of deciding that keep every law but one, which was missing until they were found. -/
namespace Ecrdt.One
open Ranks
variable {g : Grouping} {a : Deciding}

/-! ## The three lines that are only stated -/

/-- Alice settles all up to a point of hers. What she had said on her other phone, which had not heard of that, stands on no list. -/
def old : Record := { name := 3, who := 0, body := .says (.declare 1 2 none) }
def lateWord : List Fact := [.record { name := 1, who := 0, body := .says (.point []) }, .record { name := 2, who := 0, heard := [1], body := .says (.settle (some 1) []) }, .record old]
/-- **Whoever takes every word for good that somebody says who began the document does not keep `FORGET_26`.** So neither ranks nor equal managers keep it. For whoever has rights by now that is right in quiet times. But a word that
    comes a year late, and that was never settled, would count, whatever was tidied away since. -/
theorem always_counts_breaks_FORGET_26 (law : a.Lawful) (b : Begins a) : ¬ FORGET_26 a := fun line => by
  have here : ∀ s, Here lateWord s → s.body = .says (.point []) ∨ s.body = .says (.settle (some 1) []) ∨ s = old := fun s x => by
    have := x.1; simp [lateWord] at this; rcases this with rfl | rfl | rfl <;> simp
  have st : Still lateWord := fun s w x e => by rcases here s x with h | h | rfl <;> first | (rw [h] at e; cases e; rfl) | (cases e; rfl)
  have says : ∀ {s w}, Here lateWord s → s.body = .says w → s.who = 0 → a.counts lateWord s := fun x e z => b.says st x e z
  refine (line lateWord { name := 2, who := 0, heard := [1], body := .says (.settle (some 1) []) } (some 1) [] old (says ⟨.tail _ (.head _), rfl⟩ rfl rfl) rfl ⟨.tail _ (.tail _ (.head _)), rfl⟩ ⟨_, rfl⟩ rfl).2
    1 { name := 1, who := 0, body := .says (.point []) } [] rfl (says ⟨.head _, rfl⟩ rfl rfl) (.inl rfl) rfl rfl (by decide) nofun nofun nofun (fun s' q' l' c e m => ?_) (says ⟨.tail _ (.tail _ (.head _)), rfl⟩ rfl rfl)
  -- The one list that there is has nothing on it.
  rcases here s' (law.here c).1 with h | h | rfl
  · rw [h] at e; cases e
  · rw [h] at e; cases e; cases m
  · cases e

/-! ### One that keeps it

    Alice began the document, and her words count, but for those that came too late: said without knowing of a point of hers up to which she settled, and on none of her lists. **So the line can be kept together with all laws.** This is `small`
    with one rule more, and only made to see that. A point that turns up says what its maker had heard of, so it is testimony (`tells`), whether or not it still counts itself. -/

/-- One of her lists names it. -/
def OnList (h : List Fact) (s : Record) : Prop := ∃ t q l, Here h t ∧ t.who = 0 ∧ t.part = s.part ∧ t.body = .says (.settle q l) ∧ s.name ∈ l
/-- She settled up to a point that whoever said this did not know of. -/
def TooLate (h : List Fact) (s : Record) : Prop := ∃ t n l m all, Here h t ∧ t.who = 0 ∧ t.part = s.part ∧ t.body = .says (.settle (some n) l) ∧
  Here h m ∧ m.who = 0 ∧ Near s.part m.part ∧ m.name = n ∧ m.body = .says (.point all) ∧ n ∉ s.heard ∧ s ≠ m
/-- Another settling, and letting go of news, are for good by themselves. -/
def Word.forGood : Word → Bool | .settle .. | .letGo _ => true | _ => false
def InForce (h : List Fact) (s : Record) : Prop := Here h s ∧ s.who = 0 ∧ ∃ w, s.body = .says w ∧ (w.forGood = true ∨ OnList h s ∨ ¬ TooLate h s)
def GaveNow (h : List Fact) (p : Part) (w : Who) (x : Right) : Prop := ∃ s t q, InForce h s ∧ Near p s.part ∧ s.body = .says (.give w x t q)
def lasting : Deciding where
  counts := InForce
  may h r x := r.who = 0 ∨ GaveNow h r.part r.who x
  out h r x := ¬ (r.who = 0 ∨ GaveNow h r.part r.who x)
  now h w p x := w = 0 ∨ GaveNow h p w x
  acts _ _ _ := True
  once h r := r.who = 0 ∨ GaveNow h r.part r.who .add
  most _ _ _ := 100000
  say _ s _ _ := s.isWord
  tells _ x := ∃ all, x.body = .says (.point all)
  ends _ _ _ _ _ := False
  cites _ _ _ _ := []
  due _ _ _ _ _ := False
section
variable {h k : List Fact} {p : Part}
theorem inForce_near (g : Agree p h k) {s : Record} (n : Near p s.part) : InForce h s ↔ InForce k s := by
  have list : OnList h s ↔ OnList k s := exists_congr fun t => exists_congr fun _ => exists_congr fun _ =>
    ⟨fun ⟨a, z, e, r⟩ => ⟨(g.here (e ▸ n)).mp a, z, e, r⟩, fun ⟨a, z, e, r⟩ => ⟨(g.here (e ▸ n)).mpr a, z, e, r⟩⟩
  have far : ∀ {m : Record}, Near s.part m.part → Near p m.part := fun q => q.elim (fun e => e ▸ n) .inr
  have late : TooLate h s ↔ TooLate k s := exists_congr fun t => exists_congr fun _ => exists_congr fun _ => exists_congr fun m => exists_congr fun _ =>
    ⟨fun ⟨a, z, e, b, c, z', q, r⟩ => ⟨(g.here (e ▸ n)).mp a, z, e, b, (g.here (far q)).mp c, z', q, r⟩, fun ⟨a, z, e, b, c, z', q, r⟩ => ⟨(g.here (e ▸ n)).mpr a, z, e, b, (g.here (far q)).mpr c, z', q, r⟩⟩
  unfold InForce; rw [g.here n, list, late]
theorem gaveNow_near (g : Agree p h k) {w x} : GaveNow h p w x ↔ GaveNow k p w x := exists_congr fun _ => exists_congr fun _ => exists_congr fun _ =>
  ⟨fun ⟨a, n, b⟩ => ⟨(inForce_near g n).mp a, n, b⟩, fun ⟨a, n, b⟩ => ⟨(inForce_near g n).mpr a, n, b⟩⟩
/-- One more record that neither settles anything nor is a point of hers changes nothing for any other. -/
theorem inForce_more {s t : Record} (ne : t ≠ s) (no : s.who = 0 → s.doc = home → (∀ q l, s.body ≠ .says (.settle q l)) ∧ ∀ all, s.body ≠ .says (.point all)) : InForce (.record s :: h) t ↔ InForce h t := by
  have old : ∀ {r : Record}, r.who = 0 → ((∃ q l, r.body = .says (.settle q l)) ∨ ∃ all, r.body = .says (.point all)) → (Here (.record s :: h) r ↔ Here h r) := fun {r} z b =>
    ⟨fun x => (here_cons.mp x).resolve_left fun ⟨e, d⟩ => by subst e; have ⟨n1, n2⟩ := no z d; exact b.elim (fun ⟨q, l, b⟩ => n1 q l b) fun ⟨all, b⟩ => n2 all b, fun x => ⟨.tail _ x.1, x.2⟩⟩
  have list : OnList (.record s :: h) t ↔ OnList h t := exists_congr fun r => exists_congr fun q => exists_congr fun l =>
    ⟨fun ⟨a, z, e, b, i⟩ => ⟨(old z (.inl ⟨q, l, b⟩)).mp a, z, e, b, i⟩, fun ⟨a, z, e, b, i⟩ => ⟨(old z (.inl ⟨q, l, b⟩)).mpr a, z, e, b, i⟩⟩
  have late : TooLate (.record s :: h) t ↔ TooLate h t := exists_congr fun r => exists_congr fun n => exists_congr fun l => exists_congr fun m => exists_congr fun all =>
    ⟨fun ⟨a, z, e, b, c, z', q, w, b', i⟩ => ⟨(old z (.inl ⟨_, l, b⟩)).mp a, z, e, b, (old z' (.inr ⟨all, b'⟩)).mp c, z', q, w, b', i⟩,
      fun ⟨a, z, e, b, c, z', q, w, b', i⟩ => ⟨(old z (.inl ⟨_, l, b⟩)).mpr a, z, e, b, (old z' (.inr ⟨all, b'⟩)).mpr c, z', q, w, b', i⟩⟩
  unfold InForce; rw [here_old ne, list, late]
theorem gaveNow_more {s : Record} {w x} (new : InForce (.record s :: h) s → Near p s.part → ∀ t q, s.body ≠ .says (.give w x t q))
    (no : s.who = 0 → s.doc = home → (∀ q l, s.body ≠ .says (.settle q l)) ∧ ∀ all, s.body ≠ .says (.point all)) : GaveNow (.record s :: h) p w x ↔ GaveNow h p w x := by
  constructor
  · rintro ⟨r, t, q, a, n, b⟩
    have ne : r ≠ s := fun e => by subst e; exact new a n t q b
    exact ⟨r, t, q, (inForce_more ne no).mp a, n, b⟩
  · rintro ⟨r, t, q, a, n, b⟩
    by_cases ne : r = s
    · subst ne
      -- It was here before, and says nothing that matters to itself.
      obtain ⟨⟨m, d⟩, z, u, bu, f⟩ := a
      have list : OnList h r → OnList (.record r :: h) r := fun ⟨t', q', l, x, y⟩ => ⟨t', q', l, ⟨.tail _ x.1, x.2⟩, y⟩
      have late : TooLate (.record r :: h) r → TooLate h r := fun ⟨t', n', l, m', all, x, y1, y2, y3, x', y4, y5, y6, y7, y8, y9⟩ => by
        have ⟨n1, n2⟩ := no z d
        exact ⟨t', n', l, m', all, (here_old fun e => n1 _ _ (e ▸ y3)).mp x, y1, y2, y3, (here_old fun e => n2 _ (e ▸ y7)).mp x', y4, y5, y6, y7, y8, y9⟩
      exact ⟨r, t, q, ⟨⟨.head _, d⟩, z, u, bu, f.imp id (Or.imp list fun n x => n (late x))⟩, n, b⟩
    · exact ⟨r, t, q, (inForce_more ne no).mpr a, n, b⟩
end
theorem lasting_lawful : lasting.Lawful where
  entitled c _ _ := .inl c.2.1
  here c := ⟨c.1, c.2.2.imp fun _ q => q.1⟩
  near g := ⟨fun _ n => inForce_near g n, fun r e => by cases e; exact ⟨fun _ => ⟨or_congr .rfl (gaveNow_near g), not_congr (or_congr .rfl (gaveNow_near g))⟩, or_congr .rfl (gaveNow_near g)⟩,
    fun _ => ⟨rfl, fun _ => or_congr .rfl (gaveNow_near g)⟩⟩
  device _ _ _ := .rfl
  one m o := o m
  idle {h s} w t no := by
    -- What does not count is not hers, or it is too late, and then it is no settling. A point tells something.
    have go : ∀ {p v x}, GaveNow (.record s :: h) p v x ↔ GaveNow h p v x := gaveNow_more (fun c => absurd c no) fun z d =>
      ⟨fun q l b => no ⟨⟨.head _, d⟩, z, _, b, .inl rfl⟩, fun all b => t ⟨all, b⟩⟩
    exact ⟨fun _ _ => or_congr .rfl go, fun _ _ _ => or_congr .rfl go⟩
  quiet w no := (no w).elim
  steady w _ no := (no .add w).elim
  reading {h s v} b sh x n := by
    have n1 : (∀ q l, s.body ≠ .says (.settle q l)) ∧ ∀ all, s.body ≠ .says (.point all) := ⟨fun _ _ e => (by rw [b] at e; cases e; cases sh), fun _ e => (by rw [b] at e; cases e; cases sh)⟩
    have go : ∀ {p v}, GaveNow (.record s :: h) p v x → GaveNow (.record s.mum :: h) p v x := fun g =>
      (gaveNow_more (s := s.mum) (fun _ _ _ _ e => by cases (show Body.says (.heardOf 0) = _ from e)) fun _ _ => ⟨fun _ _ e => (by cases (show Body.says (.heardOf 0) = _ from e)), fun _ e => (by cases (show Body.says (.heardOf 0) = _ from e))⟩).mpr
        ((gaveNow_more (fun _ _ t q e => by rw [b] at e; cases e; rw [show Word.shows _ = x.sees from rfl, n] at sh; cases sh) fun _ _ => n1).mp g)
    exact ⟨fun _ => Or.imp id go, fun _ _ => Or.imp id go⟩
  still {h x} act _ := by
    have no : x.who = 0 → x.doc = home → (∀ q l, x.body ≠ .says (.settle q l)) ∧ ∀ all, x.body ≠ .says (.point all) := fun _ _ => ⟨fun _ _ e => act ⟨_, e⟩, fun _ e => act ⟨_, e⟩⟩
    have go : ∀ {p v y}, GaveNow (.record x :: h) p v y ↔ GaveNow h p v y := gaveNow_more (fun _ _ _ _ e => act ⟨_, e⟩) no
    refine ⟨fun s => ?_, fun _ => ⟨fun _ => ⟨or_congr .rfl go, not_congr (or_congr .rfl go)⟩, or_congr .rfl go⟩, fun _ _ => ⟨rfl, fun _ => or_congr .rfl go⟩⟩
    by_cases e : s = x
    · subst e; exact ⟨fun c => absurd (c.2.2.imp fun _ q => q.1) act, fun c => absurd (c.2.2.imp fun _ q => q.1) act⟩
    · exact inForce_more e no
  somebody _ := ⟨0, .inl rfl⟩
  settled b c _ := ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, c.2.1, _, b, .inl rfl⟩
  dropped b c _ := ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, c.2.1, _, b, .inl rfl⟩
  bound _ _ _ _ _ := rfl
  given {h G} nf cl := by
    have no : ∀ {w p x}, G w → ¬ (w = 0 ∨ GaveNow h p w x) := fun gw y => y.elim (fun e => nf _ gw (e ▸ .head _)) fun ⟨s, _, _, a, _, b⟩ => nf _ (cl s _ a.1 ⟨_, b, .inl (.inl rfl)⟩ gw) (by rw [a.2.1]; exact .head _)
    exact ⟨fun _ _ _ gw _ => no gw, fun _ _ gw _ => no gw⟩
  nearby g _ := ⟨fun _ => .rfl, fun _ => or_congr .rfl (gaveNow_near g)⟩
  apart o := o.elim
  readers := ⟨id, fun n _ => n⟩
/-- What Alice settles counts for good, and what came too late does not. -/
theorem lasting_keeps_FORGET_26 : lasting.Lawful ∧ FORGET_26 lasting := by
  refine ⟨lasting_lawful, fun h s q l w cs bs hw ww pw => ⟨fun i c => ?_, fun n m all e cm nm mn bm nh n1 n2 ne un => ?_⟩⟩
  · obtain ⟨u, b⟩ := ww
    exact ⟨hw, c.2.1, u, b, .inr (.inl ⟨s, q, l, cs.1, cs.2.1, pw.symm, bs, i⟩)⟩
  · subst e
    rintro ⟨_, _, u, b, f | ⟨t, q', l', a, z, _, b', i⟩ | nl⟩
    · cases u <;> first | (cases f; done) | exact n1 _ _ b | exact n2 _ b
    · exact un t q' l' ⟨a, z, _, b', .inl rfl⟩ b' i
    · exact nl ⟨s, n, l, m, all, cs.1, cs.2.1, pw.symm, bs, cm.1, cm.2.1, by rw [pw]; exact nm, mn, bm, nh, ne⟩

/-! ### Rights that outlive a handing over, and a phone -/

/-- **Ranks do not keep `RIGHTS_30`.** Alice shuts out her phone, the word counts, and what the phone signs is taken as before, because nobody asks whose device it is. -/
theorem ranks_break_RIGHTS_30 (named : Who → Device → Prop) (code : List Fact → Who → Key → Prop) (g : Grouping) : ¬ RIGHTS_30 named code (ranks g) := fun line => by
  let s : Record := { name := 1, who := 0, device := 1, part := everywhere, body := .says (.shut 2 []) }
  have si : (ranks g).Speaks [] s := ⟨rfl, rfl, trivial, (fun _ x => nomatch x.1), by decide, fun _ x => by rcases x.1 with m | ⟨_, _, m⟩ <;> cases m⟩
  exact ((line (h := []) (s := s) (w := 0) (d := 2) (L := []) ⟨id, fun _ x => (nomatch x.1)⟩ si rfl rfl).2 fun _ o _ => nomatch o.1.1.1).1.1 trivial
/-! ## Whoever may do what nobody gave them

    With the managers of today nobody can be given the right to erase, to close, to decide about claims, or to say what day it is. Whoever stands first has it alone. **Here everybody has it**, a stranger as well: Mallory, whom
    nobody let in, closes the accounts, decides who gets the seat, and has everybody erase Bob's text. It keeps all other laws, all those about what a device writes, and the three lines about ranks. Only `given` forbids it. -/

/-- These are everybody's, and every other question is answered as `a` does. -/
def forAll (E : Right → Bool) (a : Deciding) : Deciding := { a with
  counts := fun h s => a.counts h s ∨ Here h s ∧ ∃ v x, s.body = .says v ∧ v.takes = some x ∧ E x = true
  may := fun h r x => E x = true ∨ a.may h r x
  out := fun h r x => E x = false ∧ a.out h r x
  now := fun h w p x => E x = true ∨ a.now h w p x }
/-- To erase, to close, to decide, and to say what day it is. -/
def Right.odd : Right → Bool | .erase | .close | .decide | .time => true | _ => false
theorem forAll_keeps {E : Right → Bool} (L : a.Lawful) (es : E .settle = false) (er : E .read = false) : ∀ l : DecLaw, l ≠ .given → l.holds (forAll E a) := by
  intro l ne
  cases l
  · exact fun {h s w x} c b t => by
      rcases c with c | ⟨_, v, y, e, k, y'⟩
      · exact .inr (L.entitled c b t)
      · rw [b] at e; cases e; rw [t] at k; cases k; exact .inl y'
  · exact fun c => c.elim L.here fun ⟨x, _, _, e, _⟩ => ⟨x, _, e⟩
  · exact ⟨fun g => ⟨fun s n => or_congr ((L.near g).1 s n) (and_congr (g.here n) .rfl), fun r e => ⟨fun x => ⟨or_congr .rfl (((L.near g).2.1 r e).1 x).1, and_congr .rfl (((L.near g).2.1 r e).1 x).2⟩, ((L.near g).2.1 r e).2⟩,
      fun w => ⟨((L.near g).2.2 w).1, fun x => or_congr .rfl (((L.near g).2.2 w).2 x)⟩⟩, L.nearby⟩
  · exact L.device
  · exact fun m o => m.elim (fun e => by rw [o.1] at e; cases e) fun m => L.one m o.2
  · exact fun w t no => ⟨fun r x => or_congr .rfl ((L.idle w t fun c => no (.inl c)).1 r x), fun v p x => or_congr .rfl ((L.idle w t fun c => no (.inl c)).2 v p x)⟩
  · exact fun w no => ⟨or_congr .rfl (L.quiet w no).1, and_congr .rfl (L.quiet w no).2.1, (L.quiet w no).2.2⟩
  · exact fun w ne no => or_congr (L.steady w ne no) (and_congr (here_old ne) .rfl)
  · exact fun b sh x n => ⟨fun r => Or.imp id ((L.reading b sh x n).1 r), fun w p => Or.imp id ((L.reading b sh x n).2 w p)⟩
  · exact fun act t => ⟨fun s => or_congr ((L.still act t).1 s) ⟨fun ⟨x, r⟩ => ⟨(here_old (not_it act r.choose_spec.choose_spec.1)).mp x, r⟩, fun ⟨x, r⟩ => ⟨⟨.tail _ x.1, x.2⟩, r⟩⟩,
      fun r => ⟨fun y => ⟨or_congr .rfl (((L.still act t).2.1 r).1 y).1, and_congr .rfl (((L.still act t).2.1 r).1 y).2⟩, ((L.still act t).2.1 r).2⟩, fun w p => ⟨((L.still act t).2.2 w p).1, fun y => or_congr .rfl (((L.still act t).2.2 w p).2 y)⟩⟩
  · exact fun h => have ⟨w, n⟩ := L.somebody h; ⟨w, .inr n⟩
  · exact fun b c l => .inl (c.elim (fun c => L.settled b c l) fun ⟨_, _, _, e, k, y⟩ => by rw [b] at e; cases e; cases k; rw [es] at y; cases y)
  · exact fun b c l => .inl (c.elim (fun c => L.dropped b c l) fun ⟨_, _, _, e, k, y⟩ => by rw [b] at e; cases e; cases k; rw [es] at y; cases y)
  · exact fun w nt no => L.bound w nt fun c => no (.inl c)
  · exact absurd rfl ne
  · exact fun {h me w p} => ⟨fun y => .inr (L.readers.1 y), fun y none_ => L.readers.2 (y.resolve_left (by rw [er]; nofun)) none_⟩
  · exact L.apart
/-- Whoever writes as this one asks writes as the other one asks. -/
theorem forAll_proper {E : Right → Bool} {h s x} (p : (forAll E a).Proper h s x) : a.Proper h s x := ⟨p.here, p.signs, p.cites, p.hears, p.itself, p.new⟩
theorem from_same {s : Record} (q : List Nat) {v : Word} (b : s.body = .says v) (n : ∀ w x t l, v ≠ .give w x t l) : (s.from_ q).body = .says v := by
  unfold Record.from_; dsimp only; rw [b]; cases v <;> first | rfl | exact absurd rfl (n _ _ _ _)
theorem forAll_writes {E : Right → Bool} (W : a.Writes) (free : ∀ h s w p x, E x = true → ¬ a.ends h s w p x) (gives : E .manage = false) : (forAll E a).Writes where
  cited ti n no pr bare := n.elim .inl fun n => .inr (W.cited ti n no (forAll_proper pr) bare)
  said {h s v x} ti b t ne pl n no pr := by
    by_cases e : E x = true
    · refine ⟨[], .inr ⟨⟨.head _, pr.here⟩, v, x, from_same _ b fun w y q l e' => ?_, t, e⟩⟩
      subst e'; cases t; rw [gives] at e; cases e
    · have ⟨q, c⟩ := W.said ti b t ne pl (n.resolve_left e) no (forAll_proper pr); exact ⟨q, .inl c⟩
  able h₀ p N ti := by
    have still : ∀ {h v}, (forAll E a).now h v p .manage → a.now h v p .manage := fun n => n.resolve_left (by rw [gives]; nofun)
    have ⟨h, ag, me, n, dv, rest⟩ := W.able h₀ p N ti
    have ag : (forAll E a).Again p h₀ h := by
      clear n dv rest
      induction ag with
      | self => exact .self
      | more k c z l _ is none_ hm says ih => exact .more k c z l ih (.inr is) none_ hm says
    refine ⟨h, ag, me, .inr n, dv, rest.imp (fun o v n => o v (still n)) fun ⟨no, all⟩ => ⟨no, fun s w x D on m sp nw pl pr oth en sg => ?_⟩⟩
    have ⟨u, v⟩ := all s w x D on m sp nw pl (forAll_proper pr) ⟨oth.1, fun d m => ⟨still (oth.2 d m).1, (oth.2 d m).2⟩⟩ (fun e => (en e).imp id fun z v y => z v (y.imp .inr id)) sg
    exact ⟨fun ns b own side => u ns b own (side.imp id fun no y => no (had_to (a := a) (b := forAll E a) (fun _ => id) (fun _ _ => id) (heir_to (a := a) (b := forAll E a) id .inl) (took_to (a := a) (b := forAll E a) .inl) y)), fun t q' b dv => have ⟨q, l, ag, c, o⟩ := v t q' b dv; ⟨q, l, ag, .inr c, o⟩⟩
  listed := W.listed
  spared {h w p x s l} ti hd b sp si pr un li il lists := by
    have ⟨u, v, z⟩ := W.spared ti hd b sp si (forAll_proper pr) un li (fun n m => (il n m).imp id (harmless_to (a := a) (b := forAll E a) (fun _ _ => id) fun _ => .inl)) fun r a w n q m =>
      have ⟨d, m', hd, ac, hh, dp, db, nm, du⟩ := lists r a w n q (m.imp (fun ⟨y, m⟩ => ⟨y, .inr m⟩) id); ⟨d, m', hd, ac, hh, dp, db, fun m => nm (.inr m), du⟩
    refine ⟨fun r y q l => or_congr .rfl (u r y q l), fun r y act n dn => Or.imp id (v r y act n dn), fun r x' no l => or_congr (z r x' no l) (and_congr (here_old fun e => ?_) .rfl)⟩
    subst e; exact (pr.new _ ⟨.inl x'.1, x'.2⟩).1 rfl
  held {h w p x s l} b e no := by
    have ⟨u, o, v⟩ := W.held b e fun g c z => no g (.inl c) (restores_to (a := a) (b := forAll E a) (fun _ _ => id) id .inl z)
    have f : ¬ E x = true := fun y => free _ _ _ _ _ y e
    exact ⟨fun n => n.elim f u, o, fun r x y z tb bs m => m.elim f (v r x y z (fun t l c => tb t l (.inl c)) fun y => bs (bears_to (a := a) (b := forAll E a) (fun c => .inl c) y))⟩
  shared := W.shared
  joins ti b pr un t r y n m := or_congr .rfl (W.joins ti b (forAll_proper pr) un t r y n m)
  narrow nj na := have ⟨u, v⟩ := W.narrow nj na; ⟨fun b li r y nl le => Or.imp id (u b li r y nl le), fun b tw new r y nu nt => or_congr .rfl (v b tw new r y nu nt)⟩
theorem odd_of {x : Right} (e : x.odd = true) : Grouping.today.of x = none := by cases x <;> first | rfl | cases e
noncomputable def anyOdd : Deciding := forAll Right.odd ranked
theorem anyOdd_keeps : ∀ l : DecLaw, l ≠ .given → l.holds anyOdd := forAll_keeps ranked_lawful rfl rfl
theorem anyOdd_writes : anyOdd.Writes := forAll_writes ranked_writes (fun h s w p x e ⟨_, r⟩ => by
  obtain ⟨_, k, ek, _⟩ := r; rw [odd_of e] at ek; cases ek) rfl
/-- Of all that has to do with rights that can be given it says just what the managers of today say. -/
theorem anyOdd_about {h p} : ∀ q w k, About .today q w k → (Counting anyOdd h p q ↔ Counting ranked h p q) := fun q w k ab => and_congr_left fun _ => ⟨fun c => c.elim id fun ⟨_, v, x, e, t, o⟩ => by
  have := ab.1; unfold target at this; rw [e] at this; cases v <;> first | (cases this; done) | (cases t; cases o), .inl⟩
theorem anyOdd_same {x k} (e : Grouping.today.of x = some k) : (∀ h r, anyOdd.may h r x ↔ ranked.may h r x) ∧ ∀ h w p, anyOdd.now h w p x ↔ ranked.now h w p x := by
  have n : ¬ x.odd = true := fun o => by rw [odd_of o] at e; cases e
  exact ⟨fun _ _ => or_iff_right n, fun _ _ _ => or_iff_right n⟩
theorem anyOdd_stands {h p w k n r} : Ranks.Stands .today (Counting anyOdd h p) w k n r ↔ Ranks.Stands .today (Counting ranked h p) w k n r := stands_same fun q _ ab => anyOdd_about q _ _ ab
theorem anyOdd_ending {h p w k d} : Ending .today (Counting anyOdd h p) w k d ↔ Ending .today (Counting ranked h p) w k d := ending_same fun q ab => anyOdd_about q _ _ ab
theorem anyOdd_gives {h p w n x b} : Gives .today (Counting anyOdd h p) w n x b ↔ Gives .today (Counting ranked h p) w n x b := exists_congr fun _ => and_congr_right fun _ => and_congr anyOdd_stands .rfl
theorem anyOdd_out {h p w k d} : StaysOut .today (Counting anyOdd h p) w k d ↔ StaysOut .today (Counting ranked h p) w k d :=
  and_congr .rfl (and_congr anyOdd_ending ⟨fun f r c ab => f r ((anyOdd_about r _ _ ab).mpr c) ab, fun f r c ab => f r ((anyOdd_about r _ _ ab).mp c) ab⟩)
theorem anyOdd_word {h : List Fact} {d : Record} (r : aboutRight d = true) : anyOdd.counts h d ↔ ranked.counts h d := ⟨fun c => c.elim id fun ⟨_, v, x, e, t, o⟩ => by
  unfold aboutRight at r; rw [e] at r; cases v <;> first | (cases r; done) | (cases t; cases o), .inl⟩
theorem anyOdd_RIGHTS_39 : RIGHTS_39 .today anyOdd := by
  intro h p w x k ex ok
  have ⟨m, n⟩ := anyOdd_same ex
  have ⟨⟨a1, a2⟩, b, c, d⟩ := lines_RIGHTS_39 .today h p w x k ex
  refine ⟨⟨(n h w p).trans (a1.trans (or_congr .rfl (exists_congr fun r => anyOdd_gives.symm))), fun r rw_ rp => (m h r).trans ((a2 r rw_ rp).trans (or_congr .rfl (exists_congr fun q => anyOdd_gives.symm)))⟩,
    fun d' more so all => ?_, fun r d' e s1 s2 rw_ rp y => c r d' e (anyOdd_out.mp s1) (anyOdd_out.mp s2) rw_ rp ((m h r).mp y), fun s gs same => ?_⟩
  · have ⟨u, v⟩ := b d' more (anyOdd_out.mp so) all
    exact ⟨fun q => u ((n _ _ _).mp q), fun r rw_ rp nk q => v r rw_ rp nk ((m _ _).mp q)⟩
  · have ⟨u, v⟩ := d s gs fun d' gd ad cd => (anyOdd_word ad).mp (same d' gd ad ((anyOdd_word ad).mpr cd))
    exact ⟨fun q => (n _ _ _).mpr (u ((n _ _ _).mp q)), fun r rw_ rp q => (m _ _).mpr (v r rw_ rp ((m _ _).mp q))⟩
theorem anyOdd_RIGHTS_12 : RIGHTS_12 .today anyOdd := by
  intro h s p w x k ex sp ab gs nf same goes New
  have ⟨m, n⟩ := anyOdd_same ex
  have ⟨u, v⟩ := lines_RIGHTS_12 .today h s p w x k ex sp ab gs nf (fun e q ne aq => (anyOdd_about q _ _ aq).symm.trans ((same e q ne aq).trans (anyOdd_about q _ _ aq)))
    fun r c go => goes r ⟨.inl c.1, c.2⟩ go
  refine ⟨fun ⟨d, e, r⟩ no q => u ⟨d, anyOdd_ending.mp e, r⟩ (fun z => no ((n _ _ _).mpr z)) ((n _ _ _).mp q), fun r rw_ rp ⟨d, ⟨e, z⟩, nk⟩ no q => v r rw_ rp ⟨d, ⟨anyOdd_ending.mp e, z⟩, nk⟩ (fun z => no ((m _ _).mpr z)) ((m _ _).mp q)⟩
theorem anyOdd_RIGHTS_13 : RIGHTS_13 .today anyOdd := by
  intro h s p
  have ⟨c1, c2, c3, c4, c5, c6⟩ := lines_RIGHTS_13 .today h s
  refine ⟨fun d w x k ex so le he => ?_, fun w x q => .inr (c2 w x (q.imp id fun ⟨b, gb, l⟩ => ⟨b, anyOdd_gives.mp gb, l⟩)), fun r x rp q => .inr (c3 r x rp (q.imp id fun ⟨b, gb, l⟩ => ⟨b, anyOdd_gives.mp gb, l⟩)),
    fun q aq qp cq le => .inl (c4 q aq qp ((anyOdd_word aq).mp cq) le), fun cs as_ => (c5 ((anyOdd_word as_).mp cs) as_).imp id fun ⟨b, st, l⟩ => ⟨b, anyOdd_stands.mpr st, l⟩, fun w x k ex cs ab new nf => ?_⟩
  · have ⟨m, n⟩ := anyOdd_same ex
    have ⟨u, v⟩ := c1 d w x k ex (anyOdd_out.mp so) le he
    exact ⟨fun q => u ((n _ _ _).mp q), fun r rw_ rp nk q => v r rw_ rp nk ((m _ _).mp q)⟩
  · have ⟨m, n⟩ := anyOdd_same ex
    have ⟨u, v⟩ := c6 w x k ex ((anyOdd_word (target_right ab.1)).mp cs) ab new nf
    exact ⟨fun gs all q => u gs (fun r c ar gr => all r ((anyOdd_about r _ _ ar).mpr c) ar gr) ((n _ _ _).mp q), fun gs z all => (n _ _ _).mpr (v gs z fun d e => all d (anyOdd_ending.mpr e))⟩
/-- **A stranger may close, decide and erase**, before anybody has said anything at all. -/
theorem anyOdd_stranger (r : Record) : anyOdd.may [] r .close ∧ anyOdd.may [] r .decide ∧ anyOdd.may [] r .erase := ⟨.inl rfl, .inl rfl, .inl rfl⟩

/-! ### Whoever may do everything

    `anybody` of `equal/Laws.lean`: everybody may do everything. It keeps all other laws of `Lawful`. **The laws about what a device writes refuse it**, whichever way it answers whether an ending does anything: if none does, nobody can be put out
    (`Able`), and if every one does, whoever was put out still may (`Held`). -/

def anybody (does : Bool) : Deciding where
  counts h s := Here h s ∧ s.isWord
  may _ _ _ := True
  out _ _ _ := False
  now _ _ _ _ := True
  acts _ _ _ := True
  once _ _ := True
  most _ _ _ := 100000
  say _ _ _ _ := False
  tells _ _ := False
  ends h d w p x := does = true ∧ Here h d ∧ d.part = p ∧ ∃ l, d.body = .says (.stop w x l)
  cites _ _ _ _ := []
  due _ _ _ _ _ := False
theorem anybody_keeps (does : Bool) : ∀ l : DecLaw, l ≠ .given → l.holds (anybody does) := by
  intro l ne
  cases l
  · exact fun _ _ _ => trivial
  · exact fun c => c
  · exact ⟨fun g => ⟨fun _ n => and_congr (g.here n) .rfl, fun _ _ => ⟨fun _ => ⟨.rfl, .rfl⟩, .rfl⟩, fun _ => ⟨rfl, fun _ => .rfl⟩⟩, fun _ _ => ⟨fun _ => .rfl, fun _ => .rfl⟩⟩
  · exact fun _ _ _ => .rfl
  · exact fun _ => id
  · exact fun _ _ _ => ⟨fun _ _ => .rfl, fun _ _ _ => .rfl⟩
  · exact fun _ _ => ⟨.rfl, .rfl, fun _ => .rfl⟩
  · exact fun _ ne _ => and_congr (here_old ne) .rfl
  · exact fun _ _ _ _ => ⟨fun _ => id, fun _ _ => id⟩
  · exact fun act _ => ⟨fun _ => and_congr_left fun ⟨_, w⟩ => here_old (not_it act w), fun _ => ⟨fun _ => ⟨.rfl, .rfl⟩, .rfl⟩, fun _ _ => ⟨rfl, fun _ => .rfl⟩⟩
  · exact fun _ => ⟨0, trivial⟩
  · exact fun _ c _ => ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, c.2⟩
  · exact fun _ c _ => ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, c.2⟩
  · exact fun _ _ _ _ _ => rfl
  · exact absurd rfl ne
  · exact ⟨id, fun n _ => n⟩
  · exact fun o => o.elim
theorem anybody_refused : ¬ (anybody false).Able ∧ ¬ (anybody true).Held := by
  refine ⟨fun all => ?_, fun all => ?_⟩
  · obtain ⟨h, ag, me, _, _, rest⟩ := all [] 1 [] ⟨id, fun r a => nomatch a.1⟩
    have eh : h = [] := by cases ag with | self => rfl | more k b z l _ _ no => exact absurd trivial (no 0)
    subst eh
    have none_ : ∀ {n : Name}, n ∉ ([] : List Name) := List.not_mem_nil
    rcases rest with o | ⟨_, rest⟩
    · exact o 0 trivial
    let s : Record := { name := 9, who := me, body := .says (.stop (Nat.succ me) .add []) }
    have never : ∀ {w x}, (anybody false).Had [] w x → ∀ n, w = Nat.succ n → False := fun y => by
      induction y with
      | first w x is => rintro n rfl; simp [anybody] at is
      | given _ _ _ _ hs => exact nomatch hs.1
      | manages _ _ _ ih => exact ih
    have pr : (anybody false).Proper [] s .manage := ⟨rfl, trivial, fun _ m => absurd m none_, (fun _ c => nomatch c.1), none_, fun r x => by rcases x.1 with e | ⟨_, _, e⟩ <;> cases e⟩
    have oth : (anybody false).Others [] 1 me [] := ⟨by simp, fun _ m => absurd m none_⟩
    obtain ⟨_, _, _, e, _⟩ := (rest s (Nat.succ me) .add [] (fun _ => 0) rfl rfl (by simp) rfl pr oth (fun e => by cases e) fun _ m => absurd m none_).1 [] rfl (fun e => by cases e) (.inr fun y => never y _ rfl)
    cases e
  · let s : Record := { name := 9, who := 0, body := .says (.stop 5 .add []) }
    exact (all (h := [.record s]) (s := s) (w := 5) (p := 1) (x := .add) (l := []) rfl ⟨rfl, ⟨.head _, rfl⟩, rfl, [], rfl⟩ fun g c z => by
      have := c.1.1; simp at this; subst this; rcases z with ⟨_, _, _, _, b⟩ | ⟨_, _, b, z⟩
      · cases b
      · cases b; exact z.elim).1 trivial

/-! ### The law that was missing

    `Deciding.Lawful.given`: people to whom nobody else ever gave anything have nothing. Ranks and equal managers keep it (`ranks_given`, `Equals.equal_given`). -/
theorem anyOdd_not_given : ¬ anyOdd.Lawful := fun L => (L.given (h := []) (G := (· = 5)) (fun w e m => by subst e; exact absurd m (by decide)) fun _ _ x => nomatch x.1).1 5 1 .close rfl nofun (.inl rfl)
/-- And whoever lets everybody do everything breaks it too. -/
theorem anybody_not_given (does : Bool) : ¬ (anybody does).Lawful := fun L => (L.given (h := []) (G := (· = 5)) (fun w e m => by subst e; exact absurd m (by show ¬ (5 : Nat) ∈ [0]; decide)) fun _ _ x => nomatch x.1).1 5 1 .add rfl nofun trivial
end Ecrdt.One
