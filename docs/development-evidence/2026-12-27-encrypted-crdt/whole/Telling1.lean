import Devices
/-! **What people can ask about who may do what, and what they are told.** An application draws a screen: "who may do what here". These are the questions that it has to be able to ask, for managers in ranks, for managers who are all equal, and while two of them are in a quarrel.
    Alice, Bob, Carol and Dave manage, Dana reads, Mallory cheats. "A line" means one that a library had to keep before this layer, so without it every answer was as good as any other.

    | | Question | Why somebody needs it | Word | A line asked for it |
    |---|---|---|---|---|
    | 1 | Who is here at all? | One cannot ask about everybody in the world, one after the other | none, now `people` | no |
    | 2 | What may each of them do now? | The list itself | `may` | RIGHTS_5 |
    | 3 | Is that undecided? | Two put each other out | `open_` | RIGHTS_5 |
    | 4 | To whose devices does what I write go? | Bob's old tablet is still among them | `sealsTo` | SECRET_26 |
    | 5 | Who said that Bob is out, and does it count? | "Alice put him out in March" | `gives`, `verdict` | RIGHTS_5 and JOIN_2, together |
    | 6 | Whose is the document? | Nobody can put Alice out, and that has to be said | none, now `whose` | no |
    | 7 | Can I put out Mallory? And who can? | In ranks Bob cannot, because she came first. Nobody remembers that, and nothing on the screen said so | none, now `can` | no |
    | 8 | Can I let in Eve alone? | It takes two, and Bob waits for a month because nobody told him | none, now `can` | no |
    | 9 | Whose word is still needed? | "Bob or Dave has to say so too" | none, now `can` | no |
    | 10 | What has been said that waits for a second word? | Alice's "Carol should go" was shown as accepted, and Carol was still there | none, now `waits` | no |
    | 11 | Between whom is the quarrel? | "Alice and Bob have put each other out" | none, now `crossed`. `clashes` is for two words by one person | no |
    | 12 | Who can end it? | "Carol or Dave can decide", or "three of you have to sign the same list" | none, now `can` | no |
    | 13 | Who manages then? | Before Carol presses the button she sees who will be left | none, now `can` | no |
    | 14 | What can Bob do meanwhile? | He goes on writing, and what he says about managers waits | `may`, `open_` | half: nothing said that he goes on |
    | 15 | Who has not confirmed that Mallory is out? | The relay keeps it from Dad, and he sends her the password | `unconfirmed` | no |
    | 16 | Can Mallory still dispute it? | Alice and Carol took it for settled, and one more had to confirm it | none, now `firm` | no |
    | 17 | What else changes if Bob goes? | Dana was let in by him, and is gone in ranks | `Before.alsoChanges` | no |
    | 18 | Whom had he let in and put out, and which of that stands? | He once threw out a thief, and the thief is back | `Before.alsoChanges` | no |
    | 19 | Am I the last who can manage? | All leave, and nobody can ever change anything | `Before.lastWhoCan` | no |
    | 20 | Can whoever I put out stop the document for good? | Mallory began it alone | none, now `Before.couldDispute` | no |
    | 21 | Did my word work? | I left, and so did everybody else, and so I am still there | `verdict`, `open_` | half: the verdict, and not that it did nothing |
    | 22 | Is some news still on its way? | A message is shut because an ending is awaited | `shut`, `lacks` | GO_14, KNOW_19 |
    | 23 | May whoever looks know this at all? | Every client of an agency is given the names of all the others | now `place`, with a reader | half: `gives`, and none of 2, 3, 15 |
    | 24 | Which invitations are open, for what, and until when? | One lies in an old chat, and nobody remembers it | none | no (RIGHTS-23, with coming and going) |
    | 25 | Who is named to take over, by which words, and which of them had heard of the others? Who is asked, and who of these can still be reached? | The only manager has died, and had named somebody else later | none | no (RIGHTS-15, 11.22 and 11.23) |
    | 26 | Has Bob agreed, and has anybody checked that this key is his? | Mallory lets in "Bob" with a key of her own | none | no (RIGHTS-21, RIGHTS-22) |

    So a line asked for five of these (2, 3, 4, 5, 22), for half of three (14, 21, 23), and for eighteen nobody had asked. Of the eighteen four had a word (15, 17, 18, 19) and fourteen had none. Eleven of the fourteen have one here, and the last three belong to others.

    **Everything here is asked by trying.** What can Bob and Dave do together? They could each sign something now, as their devices write it, one after the other. If there are words after which Mallory is out for certain, they can put her out. So whoever decides needs no new question, and whatever is
    put in front of ranks or of equals is asked in the same way. -/
namespace Ecrdt.One

section
variable (a : Deciding)
/-- **Some of these people sign something now**, one after the other, on devices of theirs, each having heard all that came before, as a device writes it. `l` is what they sign, and stands in front of `h`. -/
inductive Deciding.Signs (D : List Who) (p : Part) (h : List Fact) : List Fact → Prop where
  | none : Deciding.Signs D p h []
  | more (l s x) (so_far : Deciding.Signs D p h l) (by_ : s.who ∈ D) (word : s.isWord) (near : Near p s.part) (pr : a.Proper (l ++ h) s x) : Deciding.Signs D p h (.record s :: l)
/-- **It is so, for certain.** Not only does it hold meanwhile. Nothing about it is open. -/
def Deciding.Reached (h : List Fact) (p : Part) : Aim → Prop
  | .out w x => ¬ a.now h w p x ∧ ¬ a.open_ h w p x
  | .in_ w x => a.now h w p x ∧ ¬ a.open_ h w p x
  | .these l => ∀ v, ¬ a.open_ h v p .manage ∧ (a.now h v p .manage ↔ v ∈ l)
  | .owns w => ∀ o, a.owner h p o ↔ o = some w
/-- **These people together can bring that about at once, and need nobody else for it.** It is asked of what is said about that part and about every part, and of nothing else (`MERGE_12`). It says nothing of whether they should. Whoever gives way, or leaves, brings something about as well. -/
def Deciding.Can (h : List Fact) (p : Part) (D : List Who) (aim : Aim) : Prop := ∃ l, a.Signs D p (onlyPart h p) l ∧ a.Reached (l ++ onlyPart h p) p aim
/-- What somebody who said this about managers wants. -/
def Record.wants (s : Record) : Option Aim := match s.body with
  | .says (.give w .manage _ []) => some (.in_ w .manage)
  | .says (.stop w .manage _) => some (.out w .manage)
  | .says (.hand w _ _) => some (.owns w)
  | _ => none
/-- The same history, if this record had said nothing. -/
def without (n : Name) (h : List Fact) : List Fact := h.map fun | .record r => if r.name = n ∧ r.doc = home then .record r.mum else .record r | f => f
/-- **It waits for others.** Somebody said it, it is not so yet, and there are others who can bring it about now and could not if it had not been said. Whoever took it back, or has gone, is waited for by nobody: then it helps nobody any more. -/
def Deciding.Waits (h : List Fact) (p : Part) (s : Record) : Prop := Here h s ∧ s.part = a.saidIn p .manage ∧ ∃ aim, s.wants = some aim ∧ ¬ a.Reached h p aim ∧ ∃ D, s.who ∉ D ∧ a.Can h p D aim ∧ ¬ a.Can (without s.name h) p D aim
/-- The same history, if whoever made `t` had heard of `s` as well. -/
def ifHeard (t s : Record) (h : List Fact) : List Fact := h.map fun | .record r => if r = t then .record (t.hearing s) else .record r | f => f
/-- **These two were said apart, and that is why it is undecided** whether somebody manages: if one of them had been said knowing of the other, it would not be. -/
def Deciding.Crossed (h : List Fact) (p : Part) (s t : Record) : Prop := Here h s ∧ Here h t ∧ (Near p s.part ∧ Near p t.part) ∧ s ≠ t ∧ s.isWord ∧ t.isWord ∧ ¬ s.heeds t ∧ ¬ t.heeds s ∧ ∃ v, a.open_ h v p .manage ∧ (¬ a.open_ (ifHeard t s h) v p .manage ∨ ¬ a.open_ (ifHeard s t h) v p .manage)
/-- Somebody has some right there, or that is undecided. Where anybody may read, reading is not enough to be on the list. -/
def Deciding.Seen (h : List Fact) (p : Part) (v : Who) : Prop := ∃ x, (a.now h v p x ∨ a.open_ h v p x) ∧ (x = .read → ¬ a.anyone p)
/-- Whoever holds any right in a part may know who may do what there. And whoever holds one anywhere, what is said about every part (SECRET-35). It is for just these that the records are (`gives`). -/
def Deciding.Entitled (h : List Fact) (w : Who) (p : Part) : Prop := (∃ x, a.now h w p x) ∨ p = everywhere ∧ ∃ q x, a.now h w q x
open Classical in
noncomputable def Deciding.placeOf (h : List Fact) (p : Part) (v : Who) (x : Right) : Place := if a.open_ h v p x then .undecided (decide (a.now h v p x)) else if a.now h v p x then .yes else .no

/-! ## What whoever decides has to promise, so that this is of use

    The laws of `Frank` say when something is open. These say what people can do about it, and what goes on meanwhile. -/

/-- These manage in the end: all who are there for certain, none who is not there at all, and of those whose place is open whomever one likes. Whom the document may belong to stays, because nobody puts an owner out. -/
def Deciding.Between (h : List Fact) (p : Part) (X : List Who) : Prop :=
  (∀ v, a.now h v p .manage → ¬ a.open_ h v p .manage → v ∈ X) ∧ (∀ v ∈ X, a.now h v p .manage ∨ a.open_ h v p .manage) ∧ ∀ w, a.owner h p (some w) → w ∈ X
/-- It lets somebody in as a manager, or puts one out. -/
def Word.staff (v : Word) : Prop := ∃ q, v = .give q .manage [] [] ∨ ∃ l, v = .stop q .manage l
/-- What it does, it does by itself. Not so if it only agrees with somebody, settles something, or is about one's own devices, also that one is gone with all of them. -/
def Word.lone : Word → Bool | .settle .. | .letGo _ | .agree _ | .vouch .. | .letIn .. | .shut .. | .leave .. | .begin_ .. | .renew .. => false | _ => true
/-- What somebody is to say, before it is signed. -/
structure Draft where
  by_ : Who
  says : Word
/-- **These records are just that**, signed one after the other, each on a device of theirs and by somebody who had heard all that came before, as a device writes it. The last one stands first. -/
inductive Deciding.Written (p : Part) (h : List Fact) : List Draft → List Record → Prop where
  | none : Deciding.Written p h [] []
  | more (t s ts vs) (before : Deciding.Written p h ts vs) (by_ : s.who = t.by_) (at_ : s.part = a.saidIn p .manage) (b : s.body = .says t.says) (pr : a.Proper (vs.map .record ++ h) s .manage) : Deciding.Written p h (t :: ts) (s :: vs)
/-- **They have what they have by name.** Nobody has said here that they came by an invitation. Of such people less is promised while it is open who manages (`Deciding.Clear`): whether they are in is worked out in front of the way of deciding that knows which words are in doubt (`entries`). So Bob, whose own place is undecided,
    lets Dana in by a link, and she is shown as in. By name (`give`) she would be shown as undecided. -/
def ByName (h : List Fact) (v : Who) : Prop := ∀ r u, Here h r → r.body ≠ .says (.admit u v)
structure Deciding.Clear : Prop where
  /-- **Nobody is shown as undecided who never had anything to do with it.** Otherwise the first quarrel could put the whole world on the list. -/
  placed : ∀ {h w p x}, a.open_ h w p x → a.Had h w x ∨ x = .read ∧ a.anyone p
  /-- Who manages is one thing, and whose device something is another. So whoever lets a manager in, or puts one out, takes no device from anybody. -/
  keeps : ∀ {h s v w d}, s.body = .says v → v.staff → a.acts h w d → a.acts (.record s :: h) w d
  /-- Somebody manages each part, and not only the whole. -/
  manned : ∀ {h p}, ∃ v, a.now h v p .manage
  /-- Who manages a part is said there, or where it is said for every part. -/
  said_near : ∀ p x, Near p (a.saidIn p x)
  /-- What somebody has to name for a right in a part follows from that part, as everything else does. So a device that holds just that part can say who could do what there. -/
  cites_near : ∀ {p h k}, Agree p h k → ∀ w x n, n ∈ a.cites h w p x ↔ n ∈ a.cites k w p x
  /-- **Whoever is there for certain can end it**, as they like, if they are as many as it takes (RIGHTS-41). There is something for each of them to say, and however their devices write it, and in whatever words about what stays, just those manage who should, and nothing is open. So the application says "Carol or Dave can
      decide", and shows who manages then. -/
  decides : ∀ {h p me D X}, Timely h → a.now h me p .manage → ¬ a.open_ h me p .manage → a.Others h p me D → a.Enough h p me D → a.Between h p X →
    ∃ ts : List Draft, (∀ t ∈ ts, t.by_ ∈ me :: D ∧ t.says.staff) ∧ ∀ vs, a.Written p h ts vs → a.Reached (vs.map .record ++ h) p (.these X)
  /-- And if there are not enough such people, then all who may be there can, together, whatever has happened. -/
  together : ∀ {h p X}, Timely h → X ≠ [] → a.Between h p X →
    ∃ ts : List Draft, (∀ t ∈ ts, (a.now h t.by_ p .manage ∨ a.open_ h t.by_ p .manage) ∧ t.says.staff) ∧ ∀ vs, a.Written p h ts vs → a.Reached (vs.map .record ++ h) p (.these X)
  /-- **Whoever is in an open quarrel changes nobody's rights alone.** If the place of somebody else was certain, one way or the other, then after such a word it is as it was, or it is undecided. It is alone if nobody else has signed the same list of managers. And whoever leaves takes along what they themselves had given,
      so then this is said of who manages. And of whoever came by an invitation it says only that (`ByName`). -/
  meanwhile : ∀ {h s y p v x w}, Timely h → a.open_ h s.who p .manage → s.body = .says w → w.lone = true → Near p s.part → a.Proper h s y → v ≠ s.who → (x = .manage ∨ ∀ l, w ≠ .stop s.who .manage l) → (x = .manage ∨ ByName (.record s :: h) v) →
    (∀ q t l, w = .give q .manage t l → l ≠ [] → ∀ r, Here h r → r.who ≠ s.who → ∀ q' t', r.body ≠ .says (.give q' .manage t' l)) → ¬ a.open_ h v p x → ¬ (a.now (.record s :: h) v p x ↔ a.now h v p x) → a.open_ (.record s :: h) v p x
  /-- **And those who were there go on.** Nothing was open, and two put each other out. Then nobody has lost anything: whoever could read, write or manage there still can, as far as it goes. -/
  goes_on : ∀ {h s t p l m v x}, Timely h → a.Undisputed h p → s.who ≠ t.who → s.body = .says (.stop t.who .manage l) → t.body = .says (.stop s.who .manage m) → s.part = a.saidIn p .manage → t.part = a.saidIn p .manage →
    a.Proper h s .manage → a.Proper h t .manage → s.name ∉ t.told → t.name ∉ s.told → a.ends (.record s :: h) s t.who p .manage → a.ends (.record t :: h) t s.who p .manage → (x = .manage ∨ ByName h v) → a.now h v p x → a.now (.record t :: .record s :: h) v p x
  /-- And it can be said between whom it is: had one of the two known of the other's word, nothing would be open. -/
  because : ∀ {h s t p l m}, Timely h → a.Undisputed h p → s.who ≠ t.who → s.body = .says (.stop t.who .manage l) → t.body = .says (.stop s.who .manage m) → s.part = a.saidIn p .manage → t.part = a.saidIn p .manage →
    a.Proper h s .manage → a.Proper h t .manage → s.name ∉ t.told → t.name ∉ s.told → s.name ≠ t.name → a.ends (.record s :: h) s t.who p .manage → a.ends (.record t :: h) t s.who p .manage → a.Crossed (.record t :: .record s :: h) p s t
end

section
variable {a : Deciding} {h k l m : List Fact} {p : Part} {D E : List Who} {aim : Aim}
/-- More people can do whatever fewer can. -/
theorem Deciding.Signs.more_people (sub : ∀ d ∈ D, d ∈ E) (x : a.Signs D p h l) : a.Signs E p h l := by
  induction x with
  | none => exact .none
  | more l s x _ by_ w nr pr ih => exact .more l s x ih (sub _ by_) w nr pr
theorem Deciding.Can.more (sub : ∀ d ∈ D, d ∈ E) (x : a.Can h p D aim) : a.Can h p E aim := let ⟨l, s, r⟩ := x; ⟨l, s.more_people sub, r⟩
/-- What some sign after others is what they sign together. -/
theorem Deciding.Signs.and_then (x : a.Signs D p h l) (y : a.Signs D p (l ++ h) m) : a.Signs D p h (m ++ l) := by
  induction y with
  | none => exact x
  | more m s z _ by_ w n pr ih => exact .more (m ++ l) s z ih by_ w n (by rw [List.append_assoc]; exact pr)
theorem reached_near (law : a.Lawful) (whose : ∀ {p h k}, Agree p h k → ∀ o, a.owner h p o ↔ a.owner k p o) (g : Agree p h k) (aim : Aim) : a.Reached h p aim ↔ a.Reached k p aim := by
  have n := fun w => ((law.near g).2.2 w).2
  have o := fun w => (law.nearby g w).1
  cases aim with
  | out w x => exact and_congr (not_congr (n w x)) (not_congr (o w x))
  | in_ w x => exact and_congr (n w x) (not_congr (o w x))
  | these l => exact forall_congr' fun v => and_congr (not_congr (o v .manage)) (iff_congr (n v .manage) .rfl)
  | owns w => exact forall_congr' fun v => iff_congr (whose g v) .rfl
/-- What is so already needs nobody. -/
theorem Deciding.Reached.can (law : a.Lawful) (whose : ∀ {p h k}, Agree p h k → ∀ o, a.owner h p o ↔ a.owner k p o) (r : a.Reached h p aim) : a.Can h p D aim := ⟨[], .none, (reached_near law whose (only_agrees h p) aim).mpr r⟩
/-- Whatever has been written was signed by these people. -/
theorem Deciding.Written.signs {ts : List Draft} {vs : List Record} (near : ∀ p, Near p (a.saidIn p .manage)) (by_ : ∀ t ∈ ts, t.by_ ∈ D) (x : a.Written p h ts vs) : a.Signs D p h (vs.map .record) := by
  induction x with
  | none => exact .none
  | more t s ts vs _ who at_ b pr ih => exact .more _ s .manage (ih fun t m => by_ t (.tail _ m)) (who ▸ by_ t (.head _)) ⟨_, b⟩ (at_ ▸ near p) pr
/-- There is a greatest number. -/
theorem some_above (l : List Nat) : ∃ N, ∀ n ∈ l, n < N := by
  induction l with
  | nil => exact ⟨0, fun _ m => nomatch m⟩
  | cons a l ih => obtain ⟨N, h⟩ := ih; exact ⟨N + a + 1, fun n m => (List.mem_cons.mp m).elim (fun e => by omega) fun m => by have := h n m; omega⟩
/-- Every name that is used here. -/
def usedNames (h : List Fact) : List Name := h.flatMap fun | .record r | .newer r _ _ => r.name :: r.told | _ => []
theorem used_head {r : Record} (x : Head h r) : ∀ n ∈ r.name :: r.told, n ∈ usedNames h := fun _ m => x.1.elim (fun i => List.mem_flatMap.mpr ⟨_, i, m⟩) fun ⟨_, _, i⟩ => List.mem_flatMap.mpr ⟨_, i, m⟩
/-- **Whatever somebody is to say, their device can write it.** -/
theorem can_write (a : Deciding) (h : List Fact) (who : Who) (q : Part) (d : Device) (x : Right) (v : Word) (on : a.acts h who d) : ∃ s : Record, s.who = who ∧ s.part = q ∧ s.device = d ∧ s.body = .says v ∧ a.Proper h s x := by
  obtain ⟨N, lt⟩ := some_above (usedNames h ++ a.cites h who q x ++ ({ name := 0, who := 0, body := .says v } : Record).told)
  let s : Record := { name := N, device := d, who := who, part := q, under := a.cites h who q x, heard := usedNames h, body := .says v }
  have mine : ∀ n ∈ s.told, n < N := fun n m => by
    have : s.told = a.cites h who q x ++ usedNames h ++ s.honours ++ s.takesIn ++ s.speaksOf := rfl
    rw [this] at m
    have e : ({ name := 0, who := 0, body := .says v } : Record).told = s.honours ++ s.takesIn ++ s.speaksOf := rfl
    rw [e] at lt; apply lt
    simp only [List.mem_append] at m ⊢
    exact m.elim (Or.elim · (Or.elim · (Or.elim · (.inl ∘ .inr) (.inl ∘ .inl)) (.inr ∘ .inl ∘ .inl)) (.inr ∘ .inl ∘ .inr)) (.inr ∘ .inr)
  refine ⟨s, rfl, rfl, rfl, rfl, rfl, on, fun _ m => m, fun t a _ _ => used_head ⟨.inl a.1, a.2⟩ _ (.head _), fun m => Nat.lt_irrefl _ (mine _ m), fun r a => ⟨fun e => ?_, fun m => ?_⟩⟩
  · exact Nat.lt_irrefl N (lt N (by rw [← show r.name = N from e]; exact List.mem_append_left _ (List.mem_append_left _ (used_head a _ (.head _)))))
  · exact Nat.lt_irrefl N (lt N (List.mem_append_left _ (List.mem_append_left _ (used_head a _ (.tail _ m)))))
/-- And so can several, one after the other, if none of them loses their device by that. -/
theorem can_write_all (keeps : ∀ {h s v w d}, s.body = .says v → v.staff → a.acts h w d → a.acts (.record s :: h) w d) (on : Who → Device) : ∀ ts : List Draft, (∀ t ∈ ts, a.acts h t.by_ (on t.by_) ∧ t.says.staff) →
    ∃ vs, a.Written p h ts vs ∧ ∀ w d, a.acts h w d → a.acts (vs.map .record ++ h) w d
  | [], _ => ⟨[], .none, fun _ _ => id⟩
  | t :: ts, all => by
    have ⟨vs, wr, dev⟩ := can_write_all keeps on ts fun t m => all t (.tail _ m)
    have ⟨o, st⟩ := all t (.head _)
    have ⟨s, e1, e2, _, b, pr⟩ := can_write a (vs.map .record ++ h) t.by_ (a.saidIn p .manage) (on t.by_) .manage t.says (dev _ _ o)
    exact ⟨s :: vs, .more t s ts vs wr e1 e2 b pr, fun w d o => keeps b st (dev w d o)⟩
/-- The two last words, if whoever made the one had heard of the other. -/
theorem ifHeard_last {s t : Record} (ns : .record s ∉ h) (nt : .record t ∉ h) (ne : s ≠ t) :
    ifHeard t s (.record t :: .record s :: h) = .record (t.hearing s) :: .record s :: h ∧ ifHeard s t (.record t :: .record s :: h) = .record t :: .record (s.hearing t) :: h := by
  have same : ∀ {u v : Record}, .record u ∉ h → ifHeard u v h = h := fun {u v} n => by
    unfold ifHeard; conv => rhs; rw [← List.map_id h]
    refine List.map_congr_left fun f m => ?_
    cases f with
    | record r => exact ite_eq_right fun (e : r = u) => n (e ▸ m)
    | _ => rfl
  have a := same (u := t) (v := s) nt; have b := same (u := s) (v := t) ns
  unfold ifHeard at a b ⊢
  simp only [List.map_cons, a, b, ite_true, ite_false, ne, Ne.symm ne]
  exact ⟨trivial, trivial⟩
theorem mem_only {f : Fact} : InPart p f → (f ∈ onlyPart h p ↔ f ∈ h) := fun i => only_agrees h p f i
theorem agree_up {q : Part} (g : Agree p h k) (n : Near p q) : Agree q h k := fun f i => g f (by
  have go : ∀ r : Record, r.doc = home ∧ Near q r.part → r.doc = home ∧ Near p r.part := fun r i => ⟨i.1, i.2.elim (fun e => e ▸ n) .inr⟩
  cases f <;> first | exact go _ i | exact i.elim)
theorem agree_more (g : Agree p h k) (l : List Fact) : Agree p (l ++ h) (l ++ k) := fun f i => by rw [List.mem_append, List.mem_append, g f i]
/-- **Who could do what in a part follows from that part.** So whoever holds just that can work it out. -/
theorem can_near (law : a.Lawful) (whose : ∀ {p h k}, Agree p h k → ∀ o, a.owner h p o ↔ a.owner k p o) (C : a.Clear) (g : Agree p h k) (x : a.Can h p D aim) : a.Can k p D aim := by
  have g' : Agree p (onlyPart h p) (onlyPart k p) := fun f i => (mem_only i).trans ((g f i).trans (mem_only i).symm)
  -- All that is held there is about that part or about every part.
  have near_ : ∀ {h : List Fact} {r : Record}, Head (onlyPart h p) r → Near p r.part := fun {h r} a => by
    have : ∀ {f}, f ∈ onlyPart h p → (f = .record r ∨ ∃ x l, f = .newer r x l) → Near p r.part := fun m e => by
      have := (List.mem_filter.mp m).2
      rcases e with rfl | ⟨_, _, rfl⟩ <;> simpa [Near] using this
    exact a.1.elim (fun m => this m (.inl rfl)) fun ⟨x, l, m⟩ => this m (.inr ⟨x, l, rfl⟩)
  obtain ⟨l, s, r⟩ := x
  refine ⟨l, ?_, (reached_near law whose (agree_more g' l) aim).mp r⟩
  clear r
  induction s with
  | none => exact .none
  | more l s x _ by_ w nr pr ih =>
    have gl := agree_more g' l
    refine .more l s x ih by_ w nr ⟨pr.here, (law.device (agree_up gl (.inr rfl)) _ _).mp pr.signs, fun n m => pr.cites n ((C.cites_near (agree_up gl nr) _ _ n).mpr m), fun t a wo n => ?_, pr.itself, fun t a => pr.new t ?_⟩
    · have np : Near p t.part := n.elim (fun e => e ▸ nr) .inr
      exact pr.hears t ⟨(gl _ (show InPart p (.record t) from ⟨a.2, np⟩)).mpr a.1, a.2⟩ wo n
    · have back : ∀ {f}, (f = .record t ∨ ∃ x l, f = .newer t x l) → f ∈ l ++ onlyPart k p → f ∈ l ++ onlyPart h p := fun {f} e m =>
        (List.mem_append.mp m).elim (List.mem_append_left _) fun m => List.mem_append_right _ ((g' f (by
          have np : Near p t.part := near_ (h := k) ⟨by rcases e with rfl | ⟨x, l, rfl⟩; exact .inl m; exact .inr ⟨x, l, m⟩, a.2⟩
          rcases e with rfl | ⟨x, l, rfl⟩ <;> exact ⟨a.2, np⟩)).mpr m)
      exact ⟨a.1.imp (back (.inl rfl)) fun ⟨x, l', m⟩ => ⟨x, l', back (.inr ⟨x, l', rfl⟩) m⟩, a.2⟩
theorem only_sub : ∀ f ∈ onlyPart h p, f ∈ h := fun _ m => (List.mem_filter.mp m).1
theorem only_timely (ti : Timely h) : Timely (onlyPart h p) := ti.imp fun _ t r x => t r ⟨only_sub _ x.1, x.2⟩
theorem others_near (law : a.Lawful) (g : Agree p h k) {me : Who} (x : a.Others h p me D) : a.Others k p me D :=
  ⟨x.1, fun d m => ⟨(((law.near g).2.2 d).2 .manage).mp (x.2 d m).1, fun o => (x.2 d m).2 (((law.nearby g d).1 .manage).mpr o)⟩⟩
theorem between_near (law : a.Lawful) (whose : ∀ {p h k}, Agree p h k → ∀ o, a.owner h p o ↔ a.owner k p o) (g : Agree p h k) {X : List Who} (x : a.Between h p X) : a.Between k p X :=
  have n := fun v => ((law.near g).2.2 v).2 .manage; have o := fun v => (law.nearby g v).1 .manage
  ⟨fun v a b => x.1 v ((n v).mpr a) fun z => b ((o v).mp z), fun v m => (x.2.1 v m).imp (n v).mp (o v).mp, fun w z => x.2.2 w ((whose g _).mpr z)⟩
theorem enough_near (law : a.Lawful) (g : Agree p h k) {me : Who} (x : a.Enough h p me D) : a.Enough k p me D :=
  x.imp id fun x v z => x v (z.imp (((law.near g).2.2 v).2 .manage).mpr ((law.nearby g v).1 .manage).mpr)
section
variable (law : a.Lawful) (whose : ∀ {p h k}, Agree p h k → ∀ o, a.owner h p o ↔ a.owner k p o) (C : a.Clear) (ti : Timely h)
include law whose C ti
omit whose ti in
/-- **So they can.** Each has a device, and there is something for them to say. -/
theorem said_can {aim : Aim} {ts : List Draft} (each : ∀ t ∈ ts, t.by_ ∈ D ∧ t.says.staff) (dev : ∀ d ∈ D, ∃ e, a.acts h d e) (so : ∀ vs, a.Written p (onlyPart h p) ts vs → a.Reached (vs.map .record ++ onlyPart h p) p aim) : a.Can h p D aim := by
  classical
  let on : Who → Device := fun d => if x : ∃ e, a.acts h d e then x.choose else 0
  have on_ : ∀ d ∈ D, a.acts (onlyPart h p) d (on d) := fun d m => (law.device (agree_up (only_agrees h p) (.inr rfl)) d _).mpr (by
    show a.acts h d (dite _ _ _); rw [dite_eq_left (dev d m)]; exact (dev d m).choose_spec)
  have ⟨vs, wr, _⟩ := can_write_all (p := p) C.keeps on ts fun t m => ⟨on_ _ (each t m).1, (each t m).2⟩
  exact ⟨_, wr.signs (fun p => C.said_near p .manage) fun t m => (each t m).1, so vs wr⟩
/-- Enough who are there for certain end it as they like. -/
theorem certain_can {me : Who} {X : List Who} (n : a.now h me p .manage) (no : ¬ a.open_ h me p .manage) (oth : a.Others h p me D) (en : a.Enough h p me D) (bt : a.Between h p X) (dev : ∀ d ∈ me :: D, ∃ e, a.acts h d e) :
    a.Can h p (me :: D) (.these X) :=
  have g : Agree p h (onlyPart h p) := fun f i => (only_agrees h p f i).symm
  have ⟨_, each, so⟩ := C.decides (only_timely ti) ((((law.near g).2.2 me).2 .manage).mp n) (fun o => no (((law.nearby g me).1 .manage).mpr o)) (others_near law g oth) (enough_near law g en) (between_near law whose g bt)
  said_can law C each dev so
/-- And all who may be there can together. -/
theorem all_can {X : List Who} (all : ∀ v, a.now h v p .manage ∨ a.open_ h v p .manage → v ∈ D) (ne : X ≠ []) (bt : a.Between h p X) (dev : ∀ d ∈ D, ∃ e, a.acts h d e) : a.Can h p D (.these X) :=
  have g : Agree p h (onlyPart h p) := fun f i => (only_agrees h p f i).symm
  have ⟨_, each, so⟩ := C.together (only_timely ti) ne (between_near law whose g bt)
  said_can law C (fun t m => ⟨all _ ((each t m).1.imp (((law.near g).2.2 _).2 .manage).mpr ((law.nearby g _).1 .manage).mpr), (each t m).2⟩) dev so
end

/-! ### Who is on the list -/

/-- Whom a word names. -/
def Word.people : Word → List Who
  | .give q _ _ l => q :: l
  | .lend q _ | .admit _ q | .hand q _ _ | .follows _ q _ => [q]
  | _ => []
/-- Everybody whom the beginning names, or who signed something, or whom some word names. -/
def peopleOf (a : Deciding) (h : List Fact) : List Who := a.first ++ h.flatMap fun | .record r => r.who :: (match r.body with | .says v => v.people | _ => []) | _ => []
theorem had_listed {w : Who} {x : Right} (y : a.Had h w x) : w ∈ peopleOf a h := by
  have from_ : ∀ {r : Record}, Here h r → ∀ v, (v = r.who ∨ ∃ z, r.body = .says z ∧ v ∈ z.people) → v ∈ peopleOf a h := fun {r} hr v o =>
    List.mem_append_right _ (List.mem_flatMap.mpr ⟨.record r, hr.1, o.elim (fun e => e ▸ .head _) fun ⟨z, b, m⟩ => .tail _ (by simp only [b]; exact m)⟩)
  induction y with
  | first w x is => exact List.mem_append_left _ is
  | given s w x v hs b is _ _ _ _ =>
    obtain ⟨v', b', z⟩ := is
    cases v' with
    | give q y t l => exact from_ hs w (.inr ⟨_, b', z.1.elim (fun e => e ▸ .head _) fun m => .tail _ m.2⟩)
    | lend q y => exact from_ hs w (.inr ⟨_, b', by rw [z.1]; exact .head _⟩)
    | invite c l u => obtain ⟨⟨t, _, _, ht, e, _⟩, _⟩ := z; exact from_ ht w (.inl e.symm)
    | admit _ q => exact from_ hs w (.inr ⟨_, b', by rw [show w = q from z]; exact .head _⟩)
    | hand q _ _ => exact from_ hs w (.inr ⟨_, b', by rw [show w = q from z.1]; exact .head _⟩)
    | follows _ q _ => exact from_ hs w (.inr ⟨_, b', by rw [show w = q from z.1]; exact .head _⟩)
    | _ => exact z.elim
  | manages _ _ _ ih => exact ih
/-- **The list ends.** Nobody is on it whom nothing here names. -/
theorem seen_ends (F : a.Frank) (C : a.Clear) (P : Who → Prop) (sub : ∀ v, P v → a.Seen h p v) : ∃ l : List Who, ∀ v, v ∈ l ↔ P v := by
  classical
  refine ⟨(peopleOf a h).filter fun v => decide (P v), fun v => ?_⟩
  rw [List.mem_filter, decide_eq_true_eq]
  refine ⟨And.right, fun s => ⟨?_, s⟩⟩
  obtain ⟨x, o, no⟩ := sub v s
  have : a.Had h v x ∨ x = .read ∧ a.anyone p := o.elim F.source.1 C.placed
  exact had_listed (this.resolve_right fun z => no z.1 z.2)
end

/-! ## Managers in ranks -/

/-- In ranks nothing is ever open, so these say little. That is no fault: who can put out whom is asked with `Can`, and that has an answer in ranks as well. -/
theorem ranks_clear (g : Grouping) : (ranks g).Clear where
  placed := False.elim
  keeps _ _ _ := trivial
  manned := ⟨0, .inl rfl⟩
  said_near _ _ := .inl rfl
  cites_near {p h k} ag w x n := by
    have one : ∀ {h k : List Fact}, Agree p h k → n ∈ (ranks g).cites h w p x → n ∈ (ranks g).cites k w p x := fun {h k} ag m => by
      have e : At h p = At k p := ag.at_ (.inl rfl)
      obtain ⟨f, mf, z⟩ := List.mem_filterMap.mp m
      cases f with
      | record r =>
        dsimp only at z
        split at z
        · rename_i c; cases z
          obtain ⟨q, eq, st⟩ := c
          rw [e] at st
          exact List.mem_filterMap.mpr ⟨.record r, st.1.here.1.1, ite_eq_left ⟨q, eq, st⟩⟩
        · cases z
      | _ => cases z
    exact ⟨one ag, one fun f i => (ag f i).symm⟩
  decides _ _ _ _ _ b := ⟨[], ⟨fun _ m => (nomatch m), fun vs w => by cases w; exact fun v => ⟨id, fun n => b.1 v n id, fun m => (b.2.1 v m).resolve_right id⟩⟩⟩
  together _ _ b := ⟨[], ⟨fun _ m => (nomatch m), fun vs w => by cases w; exact fun v => ⟨id, fun n => b.1 v n id, fun m => (b.2.1 v m).resolve_right id⟩⟩⟩
  meanwhile _ o := o.elim
  goes_on {h s t p l m v x} _ _ _ bs bt ps pt rs rt _ _ es et _ _ := (no_cross rs.here rt.here es et).elim
  because {h s t p l m} _ _ _ bs bt ps pt rs rt _ _ _ es et := (no_cross rs.here rt.here es et).elim

/-! ## With devices in front -/

section
variable {S : Sieve} {a : Deciding} {h : List Fact} {p : Part}
theorem staff_no_sways {s : Record} {v : Word} (b : s.body = .says v) (st : v.staff) : ¬ Sieve.Sways s := Sieve.no_sways fun u e => by
  rw [b] at e; cases e; obtain ⟨_, e' | ⟨_, e'⟩⟩ := st <;> subst e' <;> rfl
theorem staff_bare {s : Record} {v : Word} (b : s.body = .says v) (st : v.staff) : s.shown = none := by
  obtain ⟨_, e' | ⟨_, e'⟩⟩ := st <;> subst e' <;> exact takes_bare b rfl
/-- What was written with a step in front was written as it should be behind it as well. -/
theorem sieve_written (G : S.Good) (acts : ∀ h w d, a.acts h w d) {ts : List Draft} {vs : List Record} (w : (S.front a).Written p h ts vs) (st : ∀ t ∈ ts, t.says.staff) :
    S.sift (vs.map .record ++ h) = vs.map .record ++ S.sift h ∧ a.Written p (S.sift h) ts vs := by
  induction w with
  | none => exact ⟨rfl, .none⟩
  | more t s ts vs _ who at_ b pr ih =>
    have ⟨e, w⟩ := ih fun t m => st t (.tail _ m)
    have no := staff_no_sways b (st t (.head _))
    refine ⟨(Sieve.sift_one G no (Sieve.proper_kept G pr (staff_bare b (st t (.head _))))).trans (by rw [e]; rfl), .more t s ts vs w who at_ b (e ▸ Sieve.proper acts pr)⟩
/-- **Whoever puts such a step in front loses nothing of this.** Whoever signs signs on a device of theirs. -/
theorem sieve_clear (G : S.Good) (I : a.Inner) (C : a.Clear) : (S.front a).Clear where
  placed o := (C.placed o).imp (Sieve.had_up I.lawful) id
  keeps b st o := ((G.rest fun x => staff_no_sways b st x.1).2 _ _).mpr o
  manned := C.manned
  said_near := C.said_near
  cites_near g w x n := C.cites_near (Sieve.sift_near G g) w x n
  decides ti n no oth en bt := have ⟨ts, each, so⟩ := C.decides (Sieve.sift_timely ti) n no oth en bt
    ⟨ts, each, fun vs w => have ⟨e, w⟩ := sieve_written G I.acts w fun t m => (each t m).2
      fun v => by have k := so vs w v; rw [← e] at k; exact k⟩
  together ti ne bt := have ⟨ts, each, so⟩ := C.together (Sieve.sift_timely ti) ne bt
    ⟨ts, each, fun vs w => have ⟨e, w⟩ := sieve_written G I.acts w fun t m => (each t m).2
      fun v => by have k := so vs w v; rw [← e] at k; exact k⟩
  meanwhile {h s y p v x w} ti op b lo near pr nv self name only no ne := by
    have nl : ¬ Sieve.Sways s := Sieve.no_sways fun u e => by rw [b] at e; cases e; cases w <;> first | rfl | cases lo
    have ne : ¬ (a.now (S.sift (.record s :: h)) v p x ↔ a.now (S.sift h) v p x) := ne
    show a.open_ (S.sift _) _ _ _
    by_cases o : S.keeps h s
    · rw [Sieve.sift_one G nl o] at ne ⊢
      exact C.meanwhile (Sieve.sift_timely ti) op b lo near (Sieve.proper I.acts pr) nv self (name.imp id fun f r u a => f r u ⟨(List.mem_cons.mp a.1).elim (fun e => e ▸ .head _) fun m => .tail _ (Sieve.sift_sub _ m), a.2⟩) (fun q t l e ne r a => only q t l e ne r (Sieve.here_of a)) no ne
    · exact absurd (by rw [Sieve.sift_none G nl o]) ne
  goes_on {h s t p l m v x} ti un ne bs bt ps pt rs rt n1 n2 es et name n := by
    have ls := Sieve.stop_not bs; have lt := Sieve.stop_not bt
    have os := Sieve.proper_kept G rs (Sieve.stop_bare bs); have ot := Sieve.proper_kept G rt (Sieve.stop_bare bt)
    have es : a.ends (S.sift (.record s :: h)) s t.who p .manage := es
    have et : a.ends (S.sift (.record t :: h)) t s.who p .manage := et
    rw [Sieve.sift_one G ls os] at es; rw [Sieve.sift_one G lt ot] at et
    show a.now (S.sift _) _ _ _
    rw [Sieve.sift_one G lt ((Sieve.same_keeps G ls t).mpr ot), Sieve.sift_one G ls os]
    exact C.goes_on (Sieve.sift_timely ti) un ne bs bt ps pt (Sieve.proper I.acts rs) (Sieve.proper I.acts rt) n1 n2 es et (name.imp id fun f r u a => f r u (Sieve.here_of a)) n
  because {h s t p l m} ti un ne bs bt ps pt rs rt n1 n2 nn es et := by
    have ls := Sieve.stop_not bs; have lt := Sieve.stop_not bt
    have os := Sieve.proper_kept G rs (Sieve.stop_bare bs); have ot := Sieve.proper_kept G rt (Sieve.stop_bare bt)
    have es : a.ends (S.sift (.record s :: h)) s t.who p .manage := es
    have et : a.ends (S.sift (.record t :: h)) t s.who p .manage := et
    rw [Sieve.sift_one G ls os] at es; rw [Sieve.sift_one G lt ot] at et
    have ns : .record s ∉ h := fun m => (rs.new s ⟨.inl m, rs.here⟩).1 rfl
    have nt : .record t ∉ h := fun m => (rt.new t ⟨.inl m, rt.here⟩).1 rfl
    have st : s ≠ t := fun e => ne (congrArg _ e)
    have ⟨_, _, n_, _, _, _, k1, k2, v, o, z⟩ := C.because (Sieve.sift_timely ti) un ne bs bt ps pt (Sieve.proper I.acts rs) (Sieve.proper I.acts rt) n1 n2 nn es et
    have ⟨e1, e2⟩ := ifHeard_last (h := h) ns nt st
    have ⟨f1, f2⟩ := ifHeard_last (h := S.sift h) (fun m => ns (Sieve.sift_sub _ m)) (fun m => nt (Sieve.sift_sub _ m)) st
    have two : ∀ {x y : Record}, S.keeps h x → S.keeps h y → ¬ Sieve.Sways x → ¬ Sieve.Sways y → S.sift (.record x :: .record y :: h) = .record x :: .record y :: S.sift h := fun ox oy lx ly => by
      rw [Sieve.sift_one G lx ((Sieve.same_keeps G ly _).mpr ox), Sieve.sift_one G ly oy]
    have ot' : S.keeps h (t.hearing s) := (G.new (r := t.hearing s) rt.signs (fun u a w n => .tail _ (rt.hears u a (Sieve.sways_word w) n)) (Sieve.stop_bare (s := t.hearing s) bt)).1
    have os' : S.keeps h (s.hearing t) := (G.new (r := s.hearing t) rs.signs (fun u a w n => .tail _ (rs.hears u a (Sieve.sways_word w) n)) (Sieve.stop_bare (s := s.hearing t) bs)).1
    refine ⟨⟨.tail _ (.head _), rs.here⟩, ⟨.head _, rt.here⟩, n_, st, ⟨_, bs⟩, ⟨_, bt⟩, k1, k2, v, ?_, z.imp (fun z => ?_) fun z => ?_⟩
    · show a.open_ (S.sift _) _ _ _; rw [two ot os lt ls]; exact o
    · show ¬ a.open_ (S.sift _) _ _ _; rw [e1, two (x := t.hearing s) ot' os (Sieve.stop_not (s := t.hearing s) bt) ls]; rw [f1] at z; exact z
    · show ¬ a.open_ (S.sift _) _ _ _; rw [e2, two (y := s.hearing t) ot os' lt (Sieve.stop_not (s := s.hearing t) bs)]; rw [f2] at z; exact z
/-- So whose device something is takes nothing of this away. -/
theorem devices_clear (named : Who → Device → Prop) (secret : Who → Key) (I : a.Inner) (C : a.Clear) : (devices named secret a).Clear := sieve_clear (ownDevices_good named secret) I C
end

/-! ## Late words, where managers have ranks -/

/-- **Whoever is out says nothing that counts**, whatever date it claims, and whoever had named it. So nothing changes. Only somebody who lists such a word, or takes it in, could give it any force. -/
theorem ranks_late (g : Grouping) {h : List Fact} {p : Part} {T : List Record} (out : ∀ t ∈ T, t.doc = home ∧ ¬ (ranks g).now h t.who p .manage) (new : ∀ t ∈ T, ∀ r, Here h r → r.name ≠ t.name ∧ t.name ∉ r.honours ∧ t.name ∉ r.takesIn) :
    ∀ q, Ranks.Counts g (At (T.map .record ++ h) p) q ↔ Ranks.Counts g (At h p) q := by
  open Ranks in
  have mem : ∀ {q}, At (T.map .record ++ h) p q ↔ At h p q ∨ q ∈ T ∧ q.part = p := fun {q} => by
    constructor
    · rintro ⟨⟨m, d⟩, e⟩
      rcases List.mem_append.mp m with m | m
      · obtain ⟨_, m, z⟩ := List.mem_map.mp m; cases z; exact .inr ⟨m, e⟩
      · exact .inl ⟨⟨m, d⟩, e⟩
    · rintro (⟨⟨m, d⟩, e⟩ | ⟨m, e⟩)
      · exact ⟨⟨List.mem_append_right _ m, d⟩, e⟩
      · exact ⟨⟨List.mem_append_left _ (List.mem_map.mpr ⟨q, m, rfl⟩), (out q m).1⟩, e⟩
  have not_ : ∀ {q}, q ∈ T → ¬ At h p q := fun {q} m a => (new q m q a.1).1 rfl
  have known_ : ∀ {t d}, t ∈ T → At h p d → t.name ∉ known d := fun {t d} m a k => by
    have ⟨_, n1, n2⟩ := new t m d a.1
    unfold known at k; unfold Record.honours at n1; unfold Record.takesIn at n2
    split at k
    · rename_i b; rw [b] at n2; exact n2 k
    · rename_i b; rw [b] at n1; exact n1 k
    · cases k
  refine byHeight fun q ih => ?_
  by_cases mt : q ∈ T
  · refine ⟨fun k => ?_, fun k => absurd k.here (not_ mt)⟩
    exfalso
    have ⟨_, up⟩ := counts_iff.mp k
    refine (out q mt).2 (up.elim .inl fun ⟨a, st, wi⟩ => .inr ⟨.manage, g.manage, a, ?_, nofun⟩)
    obtain ⟨ka, ab, al, _, b, tb, all⟩ := st
    -- What is said from higher up is as it was.
    have low : ∀ {c}, height c < seat a → (Counts g (At (T.map .record ++ h) p) c ↔ Counts g (At h p) c) := fun {c} l => ih c (Nat.lt_of_lt_of_le l wi.1)
    refine ⟨(low (lower ab al)).mp ka, ab, al, none_some, b, tb.imp id fun ⟨_, kb, go⟩ => ⟨none_some, (low (goesOn_lower ab go)).mp kb, go⟩, fun d en re => ?_⟩
    have de : Ending g (Counts g (At (T.map .record ++ h) p)) q.who .manage d := ⟨(low re.1).mpr en.1, en.2.1, en.2.2.1, fun c kc abc alc li => en.2.2.2 c ((low (Nat.lt_of_le_of_lt li.2.1 re.1)).mp kc) abc alc li⟩
    obtain ⟨c, e, kn⟩ := all d de re
    cases e; exact absurd kn (known_ mt en.1.here)
  · rw [counts_iff, counts_iff]
    refine and_congr (and_congr_left fun _ => mem.trans (or_iff_left fun z => mt z.1)) (or_congr .rfl (exists_congr fun a => and_congr_left fun wi => stands_same fun c l _ => ih c (Nat.lt_of_lt_of_le l wi.1)))
end Ecrdt.One
