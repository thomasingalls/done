import Everybody
import KeptBack
import Coming7
import Sealed
/-! **Small stories, played with everything in front that an application gets.** Two people who had built nothing of the fourth layer attacked it, and what they found that could be mended is here as an example, with what comes out now. In this small world somebody's first device bears their own number, and their first recovery secret is 100 more. Every answer about who manages is worked out by the program that is proved right (`Ask`), and what is evidence is worked out here. -/
namespace Ecrdt.One.Small
open Equals (Choice equal)
open Equals.Ask (here fine)
def names : Who → Device → Prop := fun w d => d = w
def paper : Who → Key := fun w => 100 + w
abbrev sieve : Sieve := ownDevices names paper
variable {h : List Fact} {w : Who}
/-- Whoever never put out a device, never left, and never began again with a secret that still opens anything, has their first device. -/
theorem first_in (nb : Mine.Never names paper h w) (np : ∀ s, Here h s → s.who = w → (∀ d l, s.body ≠ .says (.shut d l)) ∧ ∀ k l, s.body ≠ .says (.leave k l)) : Mine.In names paper h w w := by
  refine ⟨.yes _ _ _ none ⟨nb, rfl⟩ (fun _ e => nomatch e) (fun s x => ?_) fun s x => ?_, fun l g => ?_⟩
  · have ⟨n1, n2⟩ := np s x.1.1.1.1.1 x.1.1.1.2.1
    rcases x.2.1 with ⟨_, b⟩ | ⟨_, _, b⟩ <;> first | exact absurd b (n1 _ _) | exact absurd b (n2 _ _)
  · have ⟨n1, n2⟩ := np s x.1.1.1.1.1 x.1.1.1.2.1
    rcases x.2.1 with ⟨_, b⟩ | ⟨_, _, b⟩ <;> first | exact absurd b (n1 _ _) | exact absurd b (n2 _ _)
  · obtain ⟨t, _, k, n, b, _⟩ := g
    exact (np l t.1.1 t.2.1).2 k n b
theorem never_plain (no : ∀ s, Here h s → s.who = w → ∀ z l, s.body ≠ .says (.begin_ z l)) : Mine.Never names paper h w := fun ⟨b, t, z, l, e, _⟩ => no b t.1.1 t.2.1 z l e
/-- What they sign there is evidence, if they had heard all that was said about devices. -/
theorem kept_first {r : Record} (i : Mine.In names paper h r.who r.device) (heard : ∀ t, Here h t → Sieve.Sways t → t.name ∈ r.heard) (ns : r.shown = none) : sieve.keeps h r :=
  ((ownDevices_good names paper).new i (fun t a y _ => heard t a y) ns).1
/-- Nothing that this person said puts out a device of theirs, nor says that they leave. -/
def Quiet (h : List Fact) (w : Who) : Prop := ∀ s, Here h s → s.who = w → (∀ d l, s.body ≠ .says (.shut d l)) ∧ ∀ k l, s.body ≠ .says (.leave k l)
theorem no_hit {T B Ls : Record → Prop} {d n g s} (t : ∀ s, T s → Here h s ∧ s.who = w) (np : Quiet h w) (x : Mine.Hits T B Ls d n g s) : False := by
  have ⟨a, b⟩ := np s (t s x.1).1 (t s x.1).2
  rcases x.2.1 with ⟨_, e⟩ | ⟨_, _, e⟩ <;> first | exact a _ _ e | exact b _ _ e
theorem read_ {s : Record} (r : Mine.Read names paper h w s) : Here h s ∧ s.who = w := ⟨r.1.1.1.1, r.1.1.2.1⟩
theorem stands_first {r : Record} (nb : Mine.Never names paper h w) (np : Quiet h w) (d : r.device = w) : Mine.StandsAs names paper h w r :=
  ⟨⟨.first _ d, .inl nb, fun l g => absurd g.2.2 fun ⟨k, n, b, _⟩ => (np l g.1.1.1 g.1.2.1).2 k n b⟩,
    .yes _ _ _ none ⟨nb, d⟩ (fun _ e => nomatch e) (fun _ x => (no_hit (fun _ => read_) np x).elim) fun _ x => (no_hit (fun _ => read_) np x).elim⟩
/-- **What somebody signs on their first device is evidence**, as long as they never put out a device, never left and never began again. -/
theorem kept_calm {r : Record} (nb : Mine.Never names paper h r.who) (np : Quiet h r.who) (d : r.device = r.who) (ns : r.shown = none) : sieve.keeps h r :=
  ⟨fun _ => Mine.real_on (.first _ d) ns, fun _ => .inl (stands_first (r := r.mum) nb np d)⟩
/-- And what is about devices, or for good, wherever it was signed, on a device that was theirs once. -/
theorem kept_always {r : Record} (a : r.always) (re : Mine.Real names paper h r.who r) : sieve.keeps h r := ⟨fun _ => re, fun n => absurd a n⟩
/-- Whoever has more opens at least as much. -/
theorem _root_.Ecrdt.One.Reach.more {S : Type} {wraps : S → S → Prop} {has has' : S → Prop} (up : ∀ x, has x → has' x) {x : S} (r : Reach wraps has x) : Reach wraps has' x := by
  induction r with
  | own k h => exact .own k (up k h)
  | through k m _ w ih => exact .through k m ih w
theorem sift_id (all : ∀ r, .record r ∈ h → sieve.keeps h r) (no : ∀ r x l, .newer r x l ∉ h) : sieve.sift h = h := by
  classical
  unfold Sieve.sift
  refine List.filter_eq_self.mpr fun f m => ?_
  cases f with
  | record r => exact decide_eq_true (all r m)
  | newer r x l => exact absurd m (no r x l)
  | _ => rfl
theorem sift_here {rows : List Record} (all : ∀ r ∈ rows, sieve.keeps (here rows) r) : sieve.sift (here rows) = here rows :=
  sift_id (fun r m => by obtain ⟨_, a, e⟩ := List.mem_map.mp m; cases e; exact all r a) fun r x l m => by obtain ⟨_, _, e⟩ := List.mem_map.mp m; cases e
theorem timely (l : List Record) (t : ∀ r ∈ l, ∀ n ∈ r.told, n < r.name) : Timely (here l) := KeptBack.timely l t
section
variable {who : List Who} {c : Choice} {p : Part}
/-- What gets as far as whoever decides: what is evidence, without the words by which somebody would hand the document on. -/
noncomputable abbrev within (h : List Fact) : List Fact := noHands.sift (sieve.sift h)
theorem within_here {rows : List Record} (ev : sieve.sift (here rows) = here rows) (no : ∀ r ∈ rows, ∀ x k l, r.body ≠ .says (.hand x k l)) : within (here rows) = here rows := by
  show noHands.sift (sieve.sift (here rows)) = _
  rw [ev]
  exact noHands_same fun r x k l m => by
    rcases m with m | ⟨_, _, m⟩ <;> obtain ⟨_, a, e⟩ := List.mem_map.mp m <;> cases e
    exact no r a x k l
/-- Who manages, in the whole row, follows from what equal managers say of the evidence. -/
theorem row_now : (withEquals names paper who c).now h w p .manage ↔ (equal c).now (within h) w p .manage :=
  people_manage.trans (entries_manage (a := equal c) (h := within h) (p := p) (w := w))
theorem row_open : (withEquals names paper who c).open_ h w p .manage ↔ (equal c).open_ (within h) w p .manage :=
  and_iff_left fun m => nomatch Entrance.InBy.guest m
theorem row_owner {o} : (withEquals names paper who c).owner h p o ↔ (equal c).owner (within h) p o := .rfl
end

/-- One secret for each part, each sealer and each set of endings, by any list of endings that somebody could think of. With `Endings` it is `plain`, and keeps the laws. -/
def keyedBy (E : List Fact → Part → Name → Prop) (a : Deciding) : Sealing := ⟨Part × Who × (Name → Prop), fun h me p => (p, me, E h p), fun k w x => a.sealsTo k x.2.1 w x.1 ∧ x.2.2 = E k x.1, fun _ _ => False⟩

/-! ## A bot decides nothing about who manages

    Alice (0) and Mallory (5) manage the list of part 1. Alice let in a bot, device 9, that may add things there, and nothing else. They put each other out, and nobody can say who was first. Then the bot adds one thing, and says that it had heard of Mallory's word and not of Alice's. At first that was Alice's testimony, and she was out for certain by her own bot. -/
namespace Bot
/-- Who manages part 1 is said in that part. One is enough. -/
def two : Choice := { first := [0, 5], some := by simp, own := fun p => p == 1 }
def letIn : Record := { name := 1, device := 0, who := 0, part := everywhere, body := .says (.letIn 9 900 (some [.add])) }
def alice : Record := { name := 2, device := 0, who := 0, part := 1, heard := [1], body := .says (.stop 5 .manage []) }
def mallory : Record := { name := 3, device := 5, who := 5, part := 1, heard := [1], body := .says (.stop 0 .manage []) }
/-- "Milk", by Alice's bot. -/
def milk : Record := { name := 4, device := 9, who := 0, run := some 1, part := 1, heard := [1, 3], body := .does [{ does := .make 0 {} }] }
def before : List Record := [mallory, alice, letIn]
def after : List Record := milk :: before
theorem mem_ {t : Record} (m : Here (here after) t) : t = milk ∨ t = mallory ∨ t = alice ∨ t = letIn := by
  obtain ⟨_, a, e⟩ := List.mem_map.mp m.1; cases e; simpa [after, before] using a
theorem mem_b {t : Record} (m : Here (here before) t) : t = mallory ∨ t = alice ∨ t = letIn := by
  obtain ⟨_, a, e⟩ := List.mem_map.mp m.1; cases e; simpa [before] using a
section
variable {h : List Fact} (all : ∀ t, Here h t → t = milk ∨ t = mallory ∨ t = alice ∨ t = letIn)
include all
theorem never (w) : Mine.Never names paper h w := never_plain fun s a _ z l b => by rcases all s a with e | e | e | e <;> subst e <;> cases b
theorem plainly {s : Record} (a : Here h s) : (∀ d l, s.body ≠ .says (.shut d l)) ∧ ∀ k l, s.body ≠ .says (.leave k l) := by rcases all s a with e | e | e | e <;> subst e <;> exact ⟨nofun, nofun⟩
theorem quiet (w) : Quiet h w := fun _ a _ => plainly all a
theorem calm {r : Record} (e : r = mallory ∨ r = alice ∨ r = letIn) : sieve.keeps h r :=
  kept_calm (never all _) (quiet all _) (by rcases e with e | e | e <;> subst e <;> rfl) (by rcases e with e | e | e <;> subst e <;> rfl)
/-- What the bot does is evidence, as Alice's. -/
theorem bots (m : Here h letIn) : sieve.keeps h milk := by
  refine ⟨fun ⟨v, b, _⟩ => (nomatch b), fun _ => .inr ⟨⟨nofun, fun ⟨v, b⟩ => nomatch b⟩, ⟨.inl (never all _), fun l g => absurd g.2.2 fun ⟨k, n, b, _⟩ => (quiet all 0 l g.1.1.1 g.1.2.1).2 k n b⟩, letIn, [.add], ?_, ?_, ⟨900, rfl⟩, by decide, fun s x => ?_⟩⟩
  · exact ⟨⟨m, rfl⟩, rfl, ⟨rfl, _, rfl, rfl⟩, Mine.real_on (.first _ rfl) rfl⟩
  · exact stands_first (never all _) (quiet all _) rfl
  · exact (no_hit (fun _ => read_) (quiet all 0) x).elim
end
theorem all_after : within (here after) = here after := within_here (sift_here fun r m => by
  have a := fun t => mem_ (t := t)
  rcases List.mem_cons.mp m with e | m
  · subst e; exact bots a ⟨by simp [here, after, before], rfl⟩
  · exact calm a (by simpa [before] using m)) fun r m => by
  simp only [after, before, List.mem_cons, List.not_mem_nil, or_false] at m
  rcases m with e | e | e | e <;> subst e <;> exact nofun
theorem all_before : within (here before) = here before := within_here (sift_here fun r m => calm (fun t x => .inr (mem_b x)) (by simpa [before] using m)) fun r m => by
  simp only [before, List.mem_cons, List.not_mem_nil, or_false] at m
  rcases m with e | e | e <;> subst e <;> exact nofun

/-- **Before the bot did anything the places of both are undecided, and both manage meanwhile.** With everything in front that an application gets. -/
theorem undecided (who : List Who) : let d := withEquals names paper who two; let h := here before
    (d.open_ h 0 1 .manage ∧ d.open_ h 5 1 .manage) ∧ d.now h 0 1 .manage ∧ d.now h 5 1 .manage := by
  intro d h
  have F : fine two before 1 = true := by decide
  have ti : Timely (here before) := timely before (by decide)
  simp only [d, h, row_open, row_now, all_before, Equals.Ask.disputed_right F, Equals.Ask.manages_right F ti]; decide
/-- **Then the bot adds one thing, and nothing about that has changed.** Its act counts, as Alice's, and says nothing about who was first. -/
theorem still_undecided (who : List Who) : let d := withEquals names paper who two; let h := here after
    sieve.keeps h milk ∧ (d.open_ h 0 1 .manage ∧ d.open_ h 5 1 .manage) ∧ d.now h 0 1 .manage ∧ d.now h 5 1 .manage := by
  intro d h
  have F : fine two after 1 = true := by decide
  have ti : Timely (here after) := timely after (by decide)
  refine ⟨bots (fun _ => mem_) ⟨.tail _ (.tail _ (.tail _ (.head _))), rfl⟩, ?_⟩
  exact ⟨⟨row_open.mpr (by rw [all_after]; exact (Equals.Ask.disputed_right F 0).mpr (by decide)), row_open.mpr (by rw [all_after]; exact (Equals.Ask.disputed_right F 5).mpr (by decide))⟩,
    row_now.mpr (by rw [all_after]; exact (Equals.Ask.manages_right F ti 0).mpr (by decide)), row_now.mpr (by rw [all_after]; exact (Equals.Ask.manages_right F ti 5).mpr (by decide))⟩
/-- Had she typed it herself, it would have been decided: she had gone on from his word, and not from her own. -/
theorem herself : let h := here [{ milk with run := none, device := 0 }, mallory, alice, letIn]; (equal two).Undisputed h 1 ∧ ¬ (equal two).now h 0 1 .manage := by
  have F : fine two [{ milk with run := none, device := 0 }, mallory, alice, letIn] 1 = true := by decide
  exact ⟨Equals.Ask.settled_right F (by decide), fun n => absurd ((Equals.Ask.manages_right F (timely _ (by decide)) 0).mp n) (by decide)⟩
/-- The bot was let in to add things, and its device is nobody's. So this is not a stolen phone, and no word of anybody's about their devices is needed. -/
theorem only_a_bot : milk.run ≠ none ∧ ¬ milk.isWord ∧ ¬ Mine.In names paper (here after) 0 9 := by
  refine ⟨by decide, (fun ⟨_, b⟩ => nomatch b), fun i => ?_⟩
  have go : ∀ x, Mine.Known names paper (here after) 0 x → x ≠ .inl 9 := fun x k => by
    induction k with
    | first d e => intro q; cases q; exact absurd (show (9 : Nat) = 0 from e) (by decide)
    | secret => exact nofun
    | letIn s d k a _ b _ _ => rcases mem_ a.1 with e | e | e | e <;> subst e <;> cases b
    | again s z l a _ b _ _ => rcases mem_ a.1 with e | e | e | e <;> subst e <;> cases b
    | renew s z z' a _ b _ _ _ _ _ => exact nofun
  exact go _ (Mine.in_known i) rfl

/-! ## The owner's bot -/

/-- Alice owns the document, and four others manage. She is asked first what came first, and her bot is not. -/
def owned : Choice := { first := [0, 1, 2, 3, 5], some := by simp, own := fun p => p == 1, owner := some 0 }
/-- Bob (1) and Mallory put each other out. -/
def bob : Record := { name := 2, device := 1, who := 1, part := 1, heard := [1], body := .says (.stop 5 .manage []) }
def mallory2 : Record := { name := 3, device := 5, who := 5, part := 1, heard := [1], body := .says (.stop 1 .manage []) }
theorem owners_bot : (equal owned).open_ (here [mallory2, bob, letIn]) 1 1 .manage ∧ (equal owned).open_ (here [milk, mallory2, bob, letIn]) 1 1 .manage := by
  have F : fine owned [mallory2, bob, letIn] 1 = true := by decide
  have F' : fine owned [milk, mallory2, bob, letIn] 1 = true := by decide
  exact ⟨(Equals.Ask.disputed_right F 1).mpr (by decide), (Equals.Ask.disputed_right F' 1).mpr (by decide)⟩
end Bot

/-! ## Whose reading ends with somebody else's right

    Dave (3) may let people in, and does not manage. He wrote an invitation, Dana (6) used it, and Carol (1), who manages, said that it was she. Now Alice (0) ends that Dave may let people in, and lists nothing. So his invitation is out of force, and Dana may not read any more. At first no message had to name that word, and she read on. -/
namespace Reads
def club : Choice := { first := [0, 1], some := by simp }
def mayLetIn : Record := { name := 1, device := 0, who := 0, part := 1, body := .says (.give 3 .admit [] []) }
def mayRead : Record := { name := 2, device := 0, who := 0, part := 1, heard := [1], body := .says (.give 3 .read [] []) }
def link : Record := { name := 3, device := 3, who := 3, part := 1, under := [1, 2], heard := [1, 2], body := .says (.invite 77 [.read] none) }
def uses : Record := { name := 4, device := 6, who := 6, part := 1, under := [3], heard := [3], body := .says (.useOf 3 77 60) }
def letsIn : Record := { name := 5, device := 1, who := 1, part := 1, under := [3, 4], heard := [1, 2, 3, 4], body := .says (.admit 4 6) }
/-- Alice, who had heard everything: Dave lets in nobody any more, and nothing stays of what he did by that. -/
def ends : Record := { name := 6, device := 0, who := 0, part := 1, heard := [1, 2, 3, 4, 5], body := .says (.stop 3 .admit []) }
def before : List Record := [letsIn, uses, link, mayRead, mayLetIn]
def after : List Record := ends :: before
theorem mem_ {t : Record} (m : Here (here after) t) : t = ends ∨ t = letsIn ∨ t = uses ∨ t = link ∨ t = mayRead ∨ t = mayLetIn := by obtain ⟨_, a, e⟩ := List.mem_map.mp m.1; cases e; simpa [after, before] using a
theorem mem_b {t : Record} (m : Here (here before) t) : t = letsIn ∨ t = uses ∨ t = link ∨ t = mayRead ∨ t = mayLetIn := by obtain ⟨_, a, e⟩ := List.mem_map.mp m.1; cases e; simpa [before] using a
section
variable {rows : List Record} (all : ∀ t, Here (here rows) t → t = ends ∨ t = letsIn ∨ t = uses ∨ t = link ∨ t = mayRead ∨ t = mayLetIn) (home_ : ∀ r ∈ rows, r.doc = home)
include all home_
theorem evidence : sieve.sift (here rows) = here rows ∧ within (here rows) = here rows := (fun e => ⟨e, within_here e fun r m => by
    rcases all r ⟨List.mem_map.mpr ⟨r, m, rfl⟩, home_ r m⟩ with e | e | e | e | e | e <;> subst e <;> exact nofun⟩) <| sift_here fun r m => by
  have q : ∀ s, Here (here rows) s → (∀ z l, s.body ≠ .says (.begin_ z l)) ∧ (∀ d l, s.body ≠ .says (.shut d l)) ∧ ∀ k l, s.body ≠ .says (.leave k l) := fun s a => by rcases all s a with e | e | e | e | e | e <;> subst e <;> exact ⟨nofun, nofun, nofun⟩
  have hr := all r ⟨List.mem_map.mpr ⟨r, m, rfl⟩, home_ r m⟩
  refine kept_calm (never_plain fun s a _ => (q s a).1) (fun s a _ => (q s a).2) ?_ ?_ <;> rcases hr with e | e | e | e | e | e <;> subst e <;> rfl
omit home_ in
theorem never_left (w) : ¬ HasLeft names paper (here rows) w := fun ⟨⟨v, k, l, t, b⟩, _⟩ => by rcases all v t.1.1 with e | e | e | e | e | e <;> subst e <;> cases b
end
variable (who : List Who)
/-- What a program says of who may read, and whom one seals to. -/
def inBy (rows : List Record) : Bool := (Coming.clerk club rows 1).inBy 6 .read
theorem dana {rows : List Record} (F : ∀ r ∈ rows, fine club rows r.part = true) (F1 : fine club rows 1 = true) (all : ∀ t, Here (here rows) t → t = ends ∨ t = letsIn ∨ t = uses ∨ t = link ∨ t = mayRead ∨ t = mayLetIn) (home_ : ∀ r ∈ rows, r.doc = home) (no : Equals.Ask.now club rows 1 6 .read = false) :
    ((withEquals names paper who club).now (here rows) 6 1 .read ↔ Equals.Ask.now club rows 1 6 .read = true ∨ inBy rows = true) ∧ (inBy rows = true → ∀ me, (withEquals names paper who club).sealsTo (here rows) me 6 1) := by
  have ⟨ev, evw⟩ := evidence all home_
  have cl := Coming.clerk_right (p := 1) F home_
  have e1 : (entries (equal club)).now (here rows) 6 1 .read ↔ Equals.Ask.now club rows 1 6 .read = true ∨ inBy rows = true := by rw [← Equals.Ask.now_right F1 (by decide)]; exact Clerk.now_right (K := Coming.clerk club rows 1) cl 6 .read
  refine ⟨⟨fun n => ?_, fun n => ⟨?_, .inr (never_left all 6)⟩⟩, fun i me => ⟨?_, never_left all 6⟩⟩
  · have := n.1; rw [show (devices names paper (standingEqual who club)).now (here rows) = (plainEqual who club).now (within (here rows)) from rfl, evw] at this; exact e1.mp this
  · show (plainEqual who club).now (within (here rows)) 6 1 .read; rw [evw]; exact e1.mpr n
  · show (plainEqual who club).sealsTo (within (here rows)) me 6 1; rw [evw]
    -- Whoever came in by an invitation, and may read, is sealed to.
    refine .inr ?_
    have := (Clerk.now_right (K := Coming.clerk club rows 1) cl 6 .read).mpr (.inr i)
    rcases this with x | x
    · exact absurd ((Equals.Ask.now_right F1 (by decide) 6).mp x) (by rw [no]; decide)
    · exact x
/-- **She may read before, and not after.** -/
theorem out_by_that : (withEquals names paper who club).now (here before) 6 1 .read ∧ ¬ (withEquals names paper who club).now (here after) 6 1 .read := by
  have a := (dana who (rows := before) (by decide) (by decide) (fun t m => .inr (mem_b m)) (by decide) (by decide)).1
  have b := (dana who (rows := after) (by decide) (by decide) (fun t m => mem_ m) (by decide) (by decide)).1
  exact ⟨a.mpr (by decide), fun n => absurd (b.mp n) (by decide)⟩
/-- **Alice's word is an ending that everybody has to hear of**, and before it there was none like it. -/
theorem ending : Endings (withEquals names paper who club) (here after) 1 6 ∧ ¬ Endings (withEquals names paper who club) (here before) 1 6 := by
  have ⟨ev, evw⟩ := evidence (rows := after) (fun t m => mem_ m) (by decide)
  have L := (people_laws names paper (standingEqual_inner who club)).1
  have hr : Here (here after) ends := ⟨by simp [here, after], rfl⟩
  have k : sieve.keeps (here after) ends := (Sieve.sift_here.mp (ev.symm ▸ hr)).2
  refine ⟨⟨ends, _, ⟨k, ?_⟩, .inl rfl, rfl, rfl, rfl, fun e => by cases e⟩, fun ⟨s, w, c, _, e, _⟩ => ?_⟩
  · refine ⟨nofun, ?_⟩
    show (plainEqual who club).counts (within (here after)) ends
    rw [evw]
    exact ⟨.inl ⟨hr, _, rfl, fun x t => by cases t; exact (Equals.Ask.may_right (c := club) (rows := after) (p := 1) (by decide) (r := ends) (by simp [after]) rfl .manage).mpr (by decide)⟩, fun z => by rcases z with ⟨_, _, e⟩ | ⟨_, e⟩ <;> cases e⟩
  · rcases mem_b (L.here c).1 with q | q | q | q | q <;> subst q <;> exact absurd e (by decide)
/-- **So with any sealing that keeps the laws Dana cannot open what Alice writes from then on**, with what she was given while she could read. -/
theorem reads_no_more (s : Sealing) (L : s.Lawful (withEquals names paper who club)) : ¬ Reach s.wraps (s.given (here before) 6) (s.key (here after) 0 1) := fun r =>
  L.shut (fun k w => k = here before ∧ w = 6) (here after) 0 1 (fun k w ⟨e, _⟩ all => by subst e; exact (ending who).2 ((all 6).mp (ending who).1))
    (Reach.more (fun x y => ⟨_, _, ⟨rfl, rfl⟩, y⟩) r)
/-- Dave's friend who manages said that it was Dana, before and after. That word is on every list of endings, because of two whom an invitation could have been for one is out by it. -/
theorem letting_in {rows : List Record} (F : ∀ r ∈ rows, fine club rows r.part = true) (all : ∀ t, Here (here rows) t → t = ends ∨ t = letsIn ∨ t = uses ∨ t = link ∨ t = mayRead ∨ t = mayLetIn) (home_ : ∀ r ∈ rows, r.doc = home)
    (m : letsIn ∈ rows) (can : Equals.Ask.may club rows 1 letsIn .admit = true) : Endings (withEquals names paper who club) (here rows) 1 5 := by
  have ⟨ev, evw⟩ := evidence all home_
  have hr : Here (here rows) letsIn := ⟨List.mem_map.mpr ⟨_, m, rfl⟩, rfl⟩
  have k : sieve.keeps (here rows) letsIn := (Sieve.sift_here.mp (ev.symm ▸ hr)).2
  refine ⟨letsIn, _, ⟨k, ?_⟩, .inl rfl, rfl, rfl, rfl, fun e => by cases e⟩
  refine ⟨nofun, ?_⟩
  show (plainEqual who club).counts (within (here rows)) letsIn
  rw [evw]
  exact ⟨.inl ⟨hr, _, rfl, fun x t => by cases t; exact (Equals.Ask.may_right (F _ m) m rfl .admit).mpr can⟩, fun z => by rcases z with ⟨_, _, e⟩ | ⟨_, e⟩ <;> cases e⟩
/-- Somebody seals by a list on which it does not stand that a person no longer lets others in. The library did that at first. -/
def noAdmit (a : Deciding) (h : List Fact) (p : Part) (n : Name) : Prop := Endings a h p n ∧ ∀ s, Here h s → s.name = n → ∀ v l, s.body ≠ .says (.stop v .admit l)
/-- **Then Dana reads on, and the laws for sealing refuse it.** -/
theorem noAdmit_refused : ¬ (keyedBy (noAdmit (withEquals names paper who club)) (withEquals names paper who club)).Lawful (withEquals names paper who club) := fun L => by
  refine reads_no_more who _ L (.own _ ⟨(dana who (rows := before) (by decide) (by decide) (fun t m => .inr (mem_b m)) (by decide) (by decide)).2 (by decide) 0, ?_⟩)
  have law := (people_laws names paper (standingEqual_inner who club)).1
  have only : ∀ {rows : List Record}, (∀ t, Here (here rows) t → t = ends ∨ t = letsIn ∨ t = uses ∨ t = link ∨ t = mayRead ∨ t = mayLetIn) → ∀ n, noAdmit (withEquals names paper who club) (here rows) 1 n → n = 5 := fun all n ⟨⟨s, w, c, _, e, b, r, _⟩, no⟩ => by
    rcases all s (law.here c).1 with q | q | q | q | q | q <;> subst q <;> cases b <;> first | exact e.symm | exact absurd rfl (no _ (law.here c).1 e _ _) | exact absurd r (by decide)
  have a := letting_in who (rows := after) (by decide) (fun t m => mem_ m) (by decide) (by decide) (by decide)
  have b := letting_in who (rows := before) (by decide) (fun t m => .inr (mem_b m)) (by decide) (by decide) (by decide)
  have plain : ∀ {rows : List Record}, (∀ t, Here (here rows) t → t = ends ∨ t = letsIn ∨ t = uses ∨ t = link ∨ t = mayRead ∨ t = mayLetIn) → ∀ s, Here (here rows) s → s.name = 5 → ∀ v l, s.body ≠ .says (.stop v .admit l) := fun all s m e v l => by
    rcases all s m with q | q | q | q | q | q <;> subst q <;> first | exact absurd e (by decide) | exact fun b => by cases b
  funext n
  exact propext ⟨fun x => by cases only (fun t m => mem_ m) n x; exact ⟨b, plain fun t m => .inr (mem_b m)⟩, fun x => by cases only (fun t m => .inr (mem_b m)) n x; exact ⟨a, plain fun t m => mem_ m⟩⟩
end Reads

/-! ## Whoever leaves reads no more, whatever they say that they had heard

    Alice (0) let Dana in to read (6). Dana signs that she leaves, on her own phone, and says that she had heard of nothing. Everybody sees that she is gone, and speaks freely. At first that word was no ending that a message has to name, because by what she says she had never had a right there. So she read on. -/
namespace Spy
def club : Choice := { first := [0], some := by simp }
def mayRead : Record := { name := 1, device := 0, who := 0, part := 1, body := .says (.give 6 .read [] []) }
/-- "I leave", and nothing about what she had heard. -/
def goes : Record := { name := 2, device := 6, who := 6, part := everywhere, body := .says (.leave none []) }
def before : List Record := [mayRead]
def after : List Record := [goes, mayRead]
theorem mem_ {t : Record} (m : Here (here after) t) : t = goes ∨ t = mayRead := by obtain ⟨_, a, e⟩ := List.mem_map.mp m.1; cases e; simpa [after] using a
theorem mem_b {t : Record} (m : Here (here before) t) : t = mayRead := by obtain ⟨_, a, e⟩ := List.mem_map.mp m.1; cases e; simpa [before] using a
variable (who : List Who)
noncomputable abbrev d := withEquals names paper who club
theorem before_kept : within (here before) = here before := (within_here · fun r m => by cases List.mem_singleton.mp m; exact nofun) <| sift_here fun r m => by
  cases List.mem_singleton.mp m
  exact kept_calm (never_plain fun s a _ => by cases mem_b a; exact nofun) (fun s a _ => by cases mem_b a; exact ⟨nofun, nofun⟩) rfl rfl
/-- She reads, and whoever writes seals to her. -/
theorem she_reads : (d who).now (here before) 6 1 .read ∧ (d who).sealsTo (here before) 9 6 1 := by
  have F : fine club before 1 = true := by decide
  have n : (d who).now (here before) 6 1 .read := by
    refine ⟨?_, .inr fun ⟨⟨v, k, l, t, b⟩, _⟩ => by cases mem_b t.1.1; cases b⟩
    show (plainEqual who club).now (within (here before)) 6 1 .read
    rw [before_kept]
    exact .inl ((Equals.Ask.now_right F (by decide) 6).mpr (by decide))
  exact ⟨n, (people_laws names paper (standingEqual_inner who club)).1.readers.2 n fun s a => by cases mem_b a; decide⟩
theorem never : Mine.Never names paper (here after) 6 := never_plain fun s a _ => by rcases mem_ a with e | e <;> subst e <;> exact nofun
theorem no_shut {T B Ls : Record → Prop} {dv n g s} (t : ∀ s, T s → Here (here after) s ∧ ¬ s.leaves) (x : Mine.Hits T B Ls dv n g s) : False := by
  have ⟨a, nl⟩ := t s x.1
  rcases mem_ a with e | e <;> subst e
  · exact nl ⟨_, _, rfl⟩
  · rcases x.2.1 with ⟨_, b⟩ | ⟨_, _, b⟩ <;> cases b
theorem theirs : Mine.Theirs names paper (here after) 6 everywhere goes := ⟨⟨⟨by simp [here, after], rfl⟩, rfl⟩, rfl, ⟨rfl, _, rfl, rfl⟩, Mine.real_on (.first _ rfl) rfl⟩
theorem is_gone : Mine.Gone names paper (here after) 6 goes := by
  have h := fun s (r : Mine.Read names paper (here after) 6 s) => (⟨r.1.1.1.1, r.1.2⟩ : Here (here after) s ∧ ¬ s.leaves)
  exact ⟨theirs, fun b l => absurd ⟨b, l.1⟩ never, none, [], rfl, .inl (.yes _ _ _ none ⟨never, rfl⟩ (fun _ e => nomatch e) (fun s x => (no_shut h x).elim) fun s x => (no_shut h x).elim)⟩
/-- **She is gone**: the word counts, she has no device and no right, and nobody seals to her. -/
theorem she_is_gone : (d who).counts (here after) goes ∧ (∀ x, ¬ (d who).acts (here after) 6 x) ∧ (∀ p x, x ≠ .manage → ¬ (d who).now (here after) 6 p x) ∧ ∀ me p, ¬ (d who).sealsTo (here after) me 6 p := by
  have I := standingEqual_inner who club
  have k : sieve.keeps (here after) goes := kept_always ⟨_, rfl, .inl rfl⟩ theirs.2.2.2
  have c : (d who).counts (here after) goes := ⟨k, I.free (Sieve.sift_here.mpr ⟨⟨by simp [here, after], rfl⟩, k⟩) rfl rfl⟩
  have no : ∀ x, ¬ (d who).acts (here after) 6 x := fun x i => i.2 goes is_gone
  have ⟨a, b, _⟩ := people_RIGHTS_31 names paper I.lawful (here after) goes 6 none [] c rfl rfl rfl no
  exact ⟨c, no, a, b⟩
/-- **Her word is an ending that everybody has to hear of**, whatever she says that she had heard. Without it she has a right there. -/
theorem ending : Endings (d who) (here after) 1 2 ∧ ¬ Endings (d who) (here before) 1 2 := by
  refine ⟨⟨goes, _, (she_is_gone who).1, .inr rfl, rfl, rfl, rfl, fun _ => ⟨[2], .read, ?_⟩⟩, fun ⟨s, w, c, _, e, _⟩ => ?_⟩
  · rw [show leftOut goes [2] (here after) = here before from by decide]; exact (she_reads who).1
  · cases mem_b ((people_laws names paper (standingEqual_inner who club)).1.here c).1; exact absurd e (by decide)
/-- **So with any sealing that keeps the laws she cannot open what Alice writes from then on.** -/
theorem hears_no_more (s : Sealing) (L : s.Lawful (d who)) : ¬ Reach s.wraps (s.given (here before) 6) (s.key (here after) 9 1) := fun r =>
  L.shut (fun k w => k = here before ∧ w = 6) (here after) 9 1 (fun k w ⟨e, _⟩ all => by subst e; exact (ending who).2 ((all 2).mp (ending who).1))
    (Reach.more (fun x y => ⟨_, _, ⟨rfl, rfl⟩, y⟩) r)
/-- Somebody goes by what a leaver says that they had heard. The library did that at first. -/
def asTheySay (a : Deciding) (h : List Fact) (p : Part) (n : Name) : Prop := ∃ s w, a.counts h s ∧ Near p s.part ∧ s.name = n ∧ s.body = .says w ∧ w.endsReading = true ∧ (w.takes = none → ∃ x, a.now (asHeard s h) s.who p x)
/-- **Then she reads on, and the laws for sealing refuse it.** -/
theorem asTheySay_refused : ¬ (keyedBy (asTheySay (d who)) (d who)).Lawful (d who) := fun L => by
  have none_ : ∀ {rows : List Record}, (∀ t, Here (here rows) t → t = goes ∨ t = mayRead) → ∀ n, ¬ asTheySay (d who) (here rows) 1 n := by
    rintro rows all n ⟨s, w, c, _, _, b, r, has⟩
    have L := (people_laws names paper (standingEqual_inner who club)).1
    rcases all s (L.here c).1 with e | e <;> subst e <;> cases b
    · obtain ⟨x, y⟩ := has rfl
      -- By what she says that she had heard nobody had ever let her in.
      refine (L.given (h := asHeard goes (here rows)) (G := (· = 6)) (fun w e => by subst e; exact (by decide : (6 : Nat) ∉ [0] ++ ([] : List Nat))) fun s w a _ _ => ?_).1 6 1 x rfl (fun _ => id) y
      have m := List.mem_filter.mp a.1
      rcases all s ⟨m.1, a.2⟩ with e | e <;> subst e
      · rfl
      · exact absurd m.2 (by simp [Record.isWord, mayRead, goes])
    · cases r
  exact hears_no_more who _ L (.own _ ⟨(she_reads who).2, funext fun n => propext ⟨fun x => absurd x (none_ (rows := after) (fun t => mem_) n), fun x => absurd x (none_ (rows := before) (fun t a => .inr (mem_b a)) n)⟩⟩)
end Spy
end Ecrdt.One.Small
