/-! **What no rule for equal managers can do.** Nothing in this file is about the rule of this folder. It holds for every rule that goes by who managed at some moment when everybody had
    heard everything, and by what was signed since, and that prefers nobody.

    The first part, up to `both_or_neither`, was found and proved by the design `deciding` (`../deciding/Impossible.lean`). The proof is always the same: the cheats sign a second history
    that is the first one with names exchanged, and nobody can tell the two apart. The rest is new, and is about the interface behind which ways of deciding stand. -/
namespace Ecrdt.Equal.Cannot
abbrev Who := Nat
abbrev Name := Nat
inductive Kind where | letIn | putOut | other
  deriving DecidableEq
/-- Something signed. It names what its maker had heard of. -/
structure Stmt where
  name : Name
  maker : Who
  kind : Kind
  who : Who
  heard : List Name
  deriving DecidableEq
/-- The same with other people and other names for the statements. -/
def Stmt.swap (σ : Who → Who) (ν : Name → Name) (s : Stmt) : Stmt := ⟨ν s.name, σ s.maker, s.kind, σ s.who, s.heard.map ν⟩

/-- A rule says who manages. It is told who managed at a moment when everybody had heard everything, and what was signed since. So E2 is built in: nothing else
    about the time before is known to it. -/
abbrev Rule := List Who → List Stmt → Who → Prop

structure Fair (r : Rule) : Prop where
  /-- E4: only what is there counts, in whatever order. -/
  order : ∀ L L' F F' p, (∀ q, q ∈ L ↔ q ∈ L') → (∀ s, s ∈ F ↔ s ∈ F') → (r L F p ↔ r L' F' p)
  /-- E1: nobody is preferred, and what a statement is called says nothing. -/
  nobody : ∀ (σ : Who → Who) (ν : Name → Name), (∀ p, σ (σ p) = p) → (∀ n, ν (ν n) = n) →
    ∀ L F p, r L F p ↔ r (L.map σ) (F.map (Stmt.swap σ ν)) (σ p)

theorem Stmt.swap_swap {σ : Who → Who} {ν : Name → Name} (hσ : ∀ p, σ (σ p) = p) (hν : ∀ n, ν (ν n) = n) (s : Stmt) : (s.swap σ ν).swap σ ν = s := by
  have : ν ∘ ν = id := funext hν
  cases s; simp [Stmt.swap, hσ, hν, this]
theorem mem_map_back {α : Type} {f : α → α} (hf : ∀ a, f (f a) = a) {l : List α} (closed : ∀ a ∈ l, f a ∈ l) (a : α) : a ∈ l.map f ↔ a ∈ l := by
  constructor
  · intro h; obtain ⟨b, hb, rfl⟩ := List.mem_map.1 h; exact closed b hb
  · intro h; exact List.mem_map.2 ⟨f a, closed a h, hf a⟩

/-- **Where exchanging names changes nothing, each is treated like their double.** -/
theorem mirror {r : Rule} (fair : Fair r) {σ : Who → Who} {ν : Name → Name} (hσ : ∀ p, σ (σ p) = p) (hν : ∀ n, ν (ν n) = n) {L : List Who} {F : List Stmt}
    (hL : ∀ p ∈ L, σ p ∈ L) (hF : ∀ s ∈ F, s.swap σ ν ∈ F) (p : Who) : r L F p ↔ r L F (σ p) :=
  (fair.nobody σ ν hσ hν L F p).trans (fair.order _ _ _ _ _ (mem_map_back hσ hL) (mem_map_back (Stmt.swap_swap hσ hν) hF))

/-- E5: whatever the cheats sign, the list stays. -/
def Keeps (r : Rule) (cheat : Who → Prop) (L : List Who) (F : List Stmt) : Prop := ∀ X, (∀ s ∈ X, cheat s.maker) → ∀ p, r L (F ++ X) p ↔ r L F p

/-- **The second history.** `L` managed once, and `F` was signed since. Give each person a double, so that the double of whoever managed did so too, and the
    double of everybody who has signed anything since is a cheat. (A cheat can be their own double.) If the list stays whatever the cheats sign, then with
    everybody who manages their double manages as well. So if they are out, the cheats can always change something: whenever, of those who managed at some
    moment, no more honest people have signed anything since than there are cheats who have not. Whoever came later has an invented double. -/
theorem second_history {r : Rule} (fair : Fair r) {cheat : Who → Prop} {σ : Who → Who} {ν : Name → Name} (hσ : ∀ p, σ (σ p) = p) (hν : ∀ n, ν (ν n) = n)
    {L : List Who} {F : List Stmt} (hL : ∀ p ∈ L, σ p ∈ L) (signs : ∀ s ∈ F, cheat (σ s.maker)) (keeps : Keeps r cheat L F) {p : Who} (inn : r L F p) : r L F (σ p) := by
  have closed : ∀ s ∈ F ++ F.map (Stmt.swap σ ν), s.swap σ ν ∈ F ++ F.map (Stmt.swap σ ν) := by
    intro s h
    rcases List.mem_append.1 h with h | h
    · exact List.mem_append.2 (.inr (List.mem_map.2 ⟨s, h, rfl⟩))
    · obtain ⟨t, ht, rfl⟩ := List.mem_map.1 h
      rw [Stmt.swap_swap hσ hν]; exact List.mem_append.2 (.inl ht)
  have late : ∀ s ∈ F.map (Stmt.swap σ ν), cheat s.maker := by
    intro s h; obtain ⟨t, ht, rfl⟩ := List.mem_map.1 h; exact signs t ht
  exact (keeps _ late _).1 ((mirror fair hσ hν hL closed p).1 ((keeps _ late p).2 inn))

/-- Nobody manages who did not and whom nobody let in. -/
def Named (r : Rule) : Prop := ∀ L F p, r L F p → p ∈ L ∨ ∃ s ∈ F, s.kind = .letIn ∧ s.who = p
/-- E6. -/
def Someone (r : Rule) : Prop := ∀ L F, L ≠ [] → ∃ p, r L F p

def other : Who → Who | 0 => 1 | 1 => 0 | p => p
theorem other_other : ∀ p, other (other p) = p | 0 => rfl | 1 => rfl | _ + 2 => rfl
/-- **Two alone.** Alice is 0 and Mallory 1. She put him out, and whatever she has signed since, and nobody else, she cannot be in and he out for good. -/
theorem two_alone {r : Rule} (fair : Fair r) {F : List Stmt} (hers : ∀ s ∈ F, s.maker = 0) (alice : r [0, 1] F 0) (mallory : ¬ r [0, 1] F 1) :
    ¬ Keeps r (· = 1) [0, 1] F := by
  intro keeps
  exact mallory (second_history fair other_other (ν := id) (fun _ => rfl) (by simp [other]) (fun s h => by rw [hers s h]; rfl) keeps alice)

/-- Whoever is odd has the next one as an invented double. Mallory, who is 0, is his own. -/
def double (p : Nat) : Nat := if p = 0 then 0 else if p % 2 = 1 then p + 1 else p - 1
theorem double_double (p : Nat) : double (double p) = p := by unfold double; split <;> (try split) <;> (try split) <;> (try split) <;> omega
theorem double_even {p : Nat} (h : p = 0 ∨ p % 2 = 1) : double p % 2 = 0 := by unfold double; split <;> (try split) <;> omega
theorem double_new {p : Nat} (h : p % 2 = 1) : double p ≠ 0 := by unfold double; split <;> (try split) <;> omega
/-- **Begun alone.** Mallory, 0, began the document alone. Since then he and honest people, the odd ones, have signed whatever they like, and nobody has let in an
    invented one. No honest person can be in for good. -/
theorem begun_alone {r : Rule} (fair : Fair r) (named : Named r) {F : List Stmt} (signers : ∀ s ∈ F, s.maker = 0 ∨ s.maker % 2 = 1)
    (people : ∀ s ∈ F, s.kind = .letIn → s.who = 0 ∨ s.who % 2 = 1) {p : Who} (honest : p % 2 = 1) (inn : r [0] F p) : ¬ Keeps r (· % 2 = 0) [0] F := by
  intro keeps
  have two := second_history fair double_double (ν := id) (fun _ => rfl) (by simp [double]) (fun s h => double_even (signers s h)) keeps inn
  have ev := double_even (.inr honest)
  rcases named _ _ _ two with h | ⟨s, hs, k, w⟩
  · exact double_new honest (by simpa using h)
  · have h := people s hs k
    rw [w] at h
    rcases h with h | h
    · exact double_new honest h
    · rw [ev] at h; exact absurd h (by decide)

/-- **The present list is not quite enough.** Once Alice, 0, began a document alone. Once she and Mallory, 1, did, and she put him out. In both she manages alone, and everybody
    has heard everything. Then Mallory signs that she is out, and says that he has heard of nothing. No rule can answer the same in both. -/
def out (n : Name) (a b : Who) : Stmt := ⟨n, a, .putOut, b, []⟩
theorem present_list_needs_an_exception {r : Rule} (fair : Fair r) (named : Named r) (someone : Someone r) :
    ¬ ∀ p, r [0] [out 1 1 0] p ↔ r [0, 1] [out 0 0 1, out 1 1 0] p := by
  intro same
  have only : ∀ p, r [0] [out 1 1 0] p → p = 0 := by
    intro p h
    rcases named _ _ _ h with h | ⟨s, hs, k, _⟩
    · simpa using h
    · simp at hs; subst hs; simp [out] at k
  obtain ⟨p, hp⟩ := someone [0] [out 1 1 0] (by simp)
  have alice := (same 0).1 (only p hp ▸ hp)
  have m := (mirror fair other_other other_other (L := [0, 1]) (F := [out 0 0 1, out 1 1 0]) (by simp [other]) (by simp [out, Stmt.swap, other]) 0).1 alice
  exact absurd (only 1 ((same 1).2 m)) (by decide)
/-- And with nobody else there, a mutual removal can only leave both or neither, so both. -/
theorem both_or_neither {r : Rule} (fair : Fair r) (named : Named r) (someone : Someone r) : r [0, 1] [out 0 0 1, out 1 1 0] 0 ∧ r [0, 1] [out 0 0 1, out 1 1 0] 1 := by
  have m := mirror fair other_other other_other (L := [0, 1]) (F := [out 0 0 1, out 1 1 0]) (by simp [other]) (by simp [out, Stmt.swap, other])
  obtain ⟨p, hp⟩ := someone [0, 1] [out 0 0 1, out 1 1 0] (by simp)
  have : p = 0 ∨ p = 1 := by
    rcases named _ _ _ hp with h | ⟨s, hs, k, _⟩
    · simpa using h
    · simp at hs; rcases hs with rfl | rfl <;> simp [out] at k
  rcases this with rfl | rfl
  · exact ⟨hp, (m 0).1 hp⟩
  · exact ⟨(m 0).2 hp, hp⟩

/-- **Where two are equal, either each can put out the other alone, or neither can.** Alice is 0 and Mallory 1. So who shares with one other person can choose: with one word either of them is out, and says for ever that he was
    first (`two_alone`). Where it takes two, nobody can ever be rid of the other (`Several.refuses`). Or the document belongs to one of them (`Owner.two_with_owner`), and then they are not equal. There is no fourth way. -/
theorem either_or_neither {r : Rule} (fair : Fair r) (n : Name) : r [0, 1] [out n 0 1] 1 ↔ r [0, 1] [out n 1 0] 0 := by
  have s := fair.nobody other (fun n => n) other_other (fun _ => rfl) [0, 1] [out n 0 1] 1
  exact s.trans (fair.order _ _ _ _ _ (by intro q; simp [other]; exact Or.comm) (by intro q; simp [out, Stmt.swap, other]))
/-- **A word that was taken back, or a word that was relied on.** Where it takes two, one of two things a cheat can always do. Alice is 0, Mallory 1 and Bob 2.

    In the first story Alice wanted Bob out (`x`), and took that back (`y`). Mallory says that he had agreed before he heard that (`z`). In the second Mallory wanted Bob out, and Alice agreed. Mallory says that he had
    taken his word back before he heard that. With the names exchanged it is the same story. So if Bob is safe in the first, what Alice and Mallory did together in the second is undone by him alone. And if it stays
    done in the second, he alone gets Bob out in the first. Our rule leaves both open, until more than half have confirmed one of them. -/
theorem taken_or_done {r : Rule} (fair : Fair r) (x y z : Name) :
    r [0, 1, 2] [⟨x, 0, .putOut, 2, []⟩, ⟨y, 0, .letIn, 2, [x]⟩, ⟨z, 1, .putOut, 2, [x]⟩] 2 ↔ r [0, 1, 2] [⟨x, 1, .putOut, 2, []⟩, ⟨y, 1, .letIn, 2, [x]⟩, ⟨z, 0, .putOut, 2, [x]⟩] 2 :=
  (fair.nobody other id other_other (fun _ => rfl) _ _ 2).trans (fair.order _ _ _ _ _ (by intro q; simp [other]; exact ⟨fun h => h.elim (.inr ∘ .inl) (·.elim .inl (.inr ∘ .inr)), fun h => h.elim (.inr ∘ .inl) (·.elim .inl (.inr ∘ .inr))⟩) (by intro q; simp [Stmt.swap, other]))
/-- **Half is not enough.** Alice and Bob, 0 and 1, put out the two others, 2 and 3, and have signed whatever else they like. If Alice is in for good, so is one whom she put out. So what
    protects a group from the late words of the others can only ever be that they are more than half. -/
def across : Who → Who | 0 => 2 | 1 => 3 | 2 => 0 | 3 => 1 | p => p
theorem across_across : ∀ p, across (across p) = p | 0 => rfl | 1 => rfl | 2 => rfl | 3 => rfl | _ + 4 => rfl
theorem half_is_not_enough {r : Rule} (fair : Fair r) {F : List Stmt} (theirs : ∀ s ∈ F, s.maker = 0 ∨ s.maker = 1) (alice : r [0, 1, 2, 3] F 0) (out_ : ¬ r [0, 1, 2, 3] F 2) :
    ¬ Keeps r (fun p => p = 2 ∨ p = 3) [0, 1, 2, 3] F := fun keeps =>
  out_ (second_history fair across_across (ν := id) (fun _ => rfl) (by simp [across]) (fun s h => by rcases theirs s h with e | e <;> rw [e] <;> simp [across]) keeps alice)

/-- Exchange each of `H` with one of `C`. -/
theorem pairs : ∀ (H C : List Who), (H ++ C).Nodup → H.length ≤ C.length →
    ∃ σ : Who → Who, (∀ p, σ (σ p) = p) ∧ (∀ p ∈ H, σ p ∈ C) ∧ (∀ p, p ∈ H ++ C → σ p ∈ H ++ C) ∧ ∀ p, p ∉ H ++ C → σ p = p
  | [], C, _, _ => ⟨id, fun _ => rfl, by simp, fun _ h => h, fun _ _ => rfl⟩
  | a :: H, [], _, le => by simp at le
  | a :: H, b :: C, nd, le => by
    have nd' : (H ++ C).Nodup := by
      refine (List.nodup_cons.mp nd).2.sublist (List.Sublist.append_left (List.sublist_cons_self ..) _)
    have na : a ∉ H ++ C := fun m => (List.nodup_cons.mp nd).1 ((List.mem_append.mp m).elim (fun m => List.mem_append_left _ m) fun m => List.mem_append_right _ (.tail _ m))
    have ab : a ≠ b := fun e => (List.nodup_cons.mp nd).1 (by simp [e])
    have nb : b ∉ H ++ C := by
      have := (List.nodup_append.mp (List.nodup_cons.mp nd).2)
      intro m; rcases List.mem_append.mp m with m | m
      · exact this.2.2 b m b (.head _) rfl
      · exact (List.nodup_cons.mp this.2.1).1 m
    obtain ⟨σ, inv, cross, inside, rest⟩ := pairs H C nd' (by simpa using le)
    have ne : ∀ p x, x ∉ H ++ C → p ≠ x → σ p ≠ x := fun p x nx ne e => ne (by rw [← inv p, e, rest x nx])
    refine ⟨fun p => if p = a then b else if p = b then a else σ p, fun p => ?_, fun p m => ?_, fun p m => ?_, fun p m => ?_⟩
    · by_cases pa : p = a
      · simp [pa, ab.symm]
      · by_cases pb : p = b
        · simp [pb, ab.symm]
        · simp [pa, pb, ne p a na pa, ne p b nb pb, inv]
    · by_cases pa : p = a
      · simp [pa]
      · by_cases pb : p = b
        · subst pb; exact absurd (List.mem_append_left _ ((List.mem_cons.mp m).resolve_left pa)) nb
        · simp only [pa, pb, ite_false]; exact .tail _ (cross p ((List.mem_cons.mp m).resolve_left pa))
    · by_cases pa : p = a
      · simp [pa]
      · by_cases pb : p = b
        · simp [pb, ab.symm]
        · have : p ∈ H ++ C := by simp only [List.cons_append, List.mem_cons, List.mem_append, pa, pb, false_or] at m ⊢; exact m
          have := inside p this; simp only [pa, pb, ite_false, List.cons_append, List.mem_cons, List.mem_append] at this ⊢; exact this.elim (fun h => .inr (.inl h)) fun h => .inr (.inr (.inr h))
    · have h1 : p ≠ a := fun e => m (by simp [e])
      have h2 : p ≠ b := fun e => m (by simp [e])
      simp only [h1, h2, ite_false]; exact rest p fun h => m (by simp only [List.cons_append, List.mem_cons, List.mem_append] at h ⊢; exact h.elim (fun h => .inr (.inl h)) fun h => .inr (.inr (.inr h)))
/-- **Friends whom one bad manager makes are enough.** `H` are honest and manage, and so do `C`, and there are at least as many of these. Then the honest ones can never put all of `C` out for
    good, whatever they sign and however many confirm it. **And one manager alone can bring that about**, in a minute, by letting in as many friends as there are others, who need not exist.
    So for managers who are all equal, where one is enough to let in another, "somebody who is out can do no harm" holds only as long as nobody does that. This is no fault of any one
    rule. It follows from E1 and E2, which say that a friend whom Mallory let in last week counts as much as whoever began the document. -/
theorem friends {r : Rule} (fair : Fair r) {H C : List Who} (nd : (H ++ C).Nodup) (le : H.length ≤ C.length) {F : List Stmt} (theirs : ∀ s ∈ F, s.maker ∈ H) {p : Who} (honest : p ∈ H)
    (inn : r (H ++ C) F p) (gone : ∀ q ∈ C, ¬ r (H ++ C) F q) : ¬ Keeps r (· ∈ C) (H ++ C) F := by
  obtain ⟨σ, inv, cross, inside, _⟩ := pairs H C nd le
  exact fun keeps => gone _ (cross p honest) (second_history fair inv (ν := id) (fun _ => rfl) inside (fun s h => cross _ (theirs s h)) keeps inn)

/-! ## Two laws that an interface may not ask for -/

/-- Which statements are in force. -/
abbrev Force := List Who → List Stmt → Stmt → Prop
/-- **"A statement that is not in force changes nothing" cannot be had.** Alice puts Mallory out, and that works: she is there and he is not. An ending that is in force puts its person out. Then
    he says, apart, that she is out. If neither statement were in force, taking away either would change nothing, so he would be out and she too. If one is, both are, and nobody is left.
    So the statement of one of them has to be in force neither way, and still make a difference. That third case is what *open* means. -/
theorem no_idle {r : Rule} {c : Force} (fair : Fair r) (named : Named r) (someone : Someone r) (works : r [0, 1] [out 0 0 1] 0 ∧ ¬ r [0, 1] [out 0 0 1] 1)
    (puts : ∀ L F s, c L F s → s.kind = .putOut → ¬ r L F s.who) : ¬ ∀ L F s, ¬ c L (s :: F) s → ∀ p, r L (s :: F) p ↔ r L F p := by
  intro idle
  have both := both_or_neither fair named someone
  have sw : ∀ p, r [0, 1] [out 1 1 0, out 0 0 1] p ↔ r [0, 1] [out 0 0 1, out 1 1 0] p := fun p => fair.order _ _ _ _ _ (fun _ => .rfl) (by intro s; simp; exact Or.comm)
  have no : ¬ c [0, 1] [out 1 1 0, out 0 0 1] (out 1 1 0) := fun h => puts _ _ _ h rfl ((sw 0).mpr both.1)
  exact works.2 ((idle _ _ _ no 1).mp ((sw 1).mpr both.2))
/-- **"What is settled stays settled" cannot be had for any manager's word.** Suppose that whoever manages may settle something, as long as nothing else is there, and that what is settled stays so
    whatever turns up. Then Mallory, whom Alice has put out, settles things today, by saying that he had not heard. So settling is for people whom the beginning of the document names for
    it, whom nobody can put out of that. -/
theorem settling_needs_names {c : Force} (order : ∀ L F F' s, (∀ s, s ∈ F ↔ s ∈ F') → (c L F s ↔ c L F' s)) (may : ∀ L s, s.maker ∈ L → s.kind = .other → c L [s] s)
    (settled : ∀ L F s, s.kind = .other → c L F s → ∀ later, c L (F ++ later) s) (n : Name) : c [0, 1] [out 0 0 1, ⟨n, 1, .other, 0, []⟩] ⟨n, 1, .other, 0, []⟩ :=
  (order _ _ _ _ (by intro s; simp; exact Or.comm)).mp (settled [0, 1] [⟨n, 1, .other, 0, []⟩] _ rfl (may _ _ (by simp) rfl) [out 0 0 1])
end Ecrdt.Equal.Cannot
