import Ask
import Layer4
/-! **Whoever is put out can come back for certain, a year later, with one word that he had kept back.** This is about the rule of this folder as it stands, for managers who are all equal, and it is a fault. Everybody but him is honest, everybody has confirmed everything, and at no moment is anything shown as undecided. So RIGHTS-42 and RIGHTS-44 do not hold.

    The theorems about late words (`Equal.out_is_out`, `still_out`, `fixed_row`, `at_worst`, `late_nothing`) are right. They all assume that nobody had heard of what turns up late. But he can see to that himself beforehand: he signs a word, keeps it back, and shows another word of his that names it. Whoever has heard of the second is then after the first.

    Alice is 0, Bob 1, Carol 2, Mallory 5. Zed, 9, exists only on Mallory's phone. Every answer is worked out by the program that is proved right (`Ask`). -/
namespace Ecrdt.One.KeptBack
open Equals (Choice equal)
open Equals.Ask (here fine)
def out (n : Name) (by_ w : Who) (heard : List Name) : Record := { name := n, who := by_, part := everywhere, heard := heard, body := .says (.stop w .manage []) }
def in_ (n : Name) (by_ w : Who) (heard : List Name) : Record := { name := n, who := by_, part := everywhere, heard := heard, body := .says (.give w .manage [] []) }
def knows (n : Name) (by_ : Who) (heard : List Name) : Record := { name := n, who := by_, part := everywhere, heard := heard, body := .says (.heardOf 0) }
def four : Choice := { first := [0, 1, 2, 5], some := by simp }
theorem timely (l : List Record) (t : ∀ r ∈ l, ∀ n ∈ r.told, n < r.name) : Timely (here l) := ⟨id, fun r a => by obtain ⟨_, m, e⟩ := List.mem_map.mp a.1; cases e; exact t r m⟩

/-- Mallory: "Alice is out." He shows it to nobody. -/
def keptBack : Record := out 1 5 0 []
/-- Mallory: "Zed is in." It says that he had heard of the other one. This is all that anybody sees. -/
def shown : Record := in_ 2 5 9 [1]
/-- Alice puts him out. Her device names every word that it has. -/
def alice : Record := out 3 0 5 [2]
/-- Bob and Carol confirm it, and so does Alice once more. -/
def confirmed : List Record := [knows 6 0 [2, 3, 4, 5], knows 5 2 [2, 3, 4], knows 4 1 [2, 3], alice, shown]
/-- He is out, and nothing is open. Three of the four who managed have confirmed it. -/
theorem he_is_out : (equal four).Undisputed (here confirmed) everywhere ∧ ∀ w ∈ [0, 1, 2, 5, 9], (equal four).now (here confirmed) w everywhere .manage ↔ w ≠ 5 := by
  have F : fine four confirmed everywhere = true := by decide
  refine ⟨Equals.Ask.settled_right F (by decide), ?_⟩
  simp only [Equals.Ask.manages_right F (timely confirmed (by decide))]; decide
/-- **A year later he shows the first word. He manages again, Alice is out, and nothing is open.** -/
theorem he_is_back : (equal four).Undisputed (here (keptBack :: confirmed)) everywhere ∧ ∀ w ∈ [0, 1, 2, 5, 9], (equal four).now (here (keptBack :: confirmed)) w everywhere .manage ↔ w ≠ 0 := by
  have F : fine four (keptBack :: confirmed) everywhere = true := by decide
  refine ⟨Equals.Ask.settled_right F (by decide), ?_⟩
  simp only [Equals.Ask.manages_right F (timely (keptBack :: confirmed) (by decide))]; decide

/-! ## The same with somebody whom nobody knows yet -/

/-- Nick, 9, whom nobody ever let in, says that Alice is out. Everybody hears it, and it does nothing. An honest device names it all the same (RIGHTS-38). -/
def nick : Record := out 2 9 0 [1]
def alice2 : Record := out 3 0 5 [2]
def confirmed2 : List Record := [knows 5 2 [2, 3, 4], knows 4 1 [2, 3], alice2, nick]
/-- Mallory shows that he had let Nick in on the first day. -/
def friend : Record := in_ 1 5 9 []
theorem friend_too : (equal four).Undisputed (here confirmed2) everywhere ∧ (∀ w ∈ [0, 1, 2, 5, 9], (equal four).now (here confirmed2) w everywhere .manage ↔ w ∈ [0, 1, 2]) ∧
    (equal four).Undisputed (here (friend :: confirmed2)) everywhere ∧ ∀ w ∈ [0, 1, 2, 5, 9], (equal four).now (here (friend :: confirmed2)) w everywhere .manage ↔ w ≠ 0 := by
  have F : fine four confirmed2 everywhere = true := by decide
  have F' : fine four (friend :: confirmed2) everywhere = true := by decide
  refine ⟨Equals.Ask.settled_right F (by decide), ?_, Equals.Ask.settled_right F' (by decide), ?_⟩
  · simp only [Equals.Ask.manages_right F (timely confirmed2 (by decide))]; decide
  · simp only [Equals.Ask.manages_right F' (timely (friend :: confirmed2) (by decide))]; decide

/-! ## And with a phone that nobody knows yet

    With devices in front, what he signs on a phone that is not his is no evidence, and equal managers do not hear of it. But every honest device names it. Once he says that the phone is his, it is evidence, and everybody had heard of it. Here is what they hear before and after. -/
def onPhone : Record := out 2 5 0 []
theorem phone_too : (∀ w ∈ [0, 1, 2, 5], (equal four).now (here [knows 5 2 [2, 3, 4], knows 4 1 [2, 3], alice2]) w everywhere .manage ↔ w ≠ 5) ∧
    (equal four).Undisputed (here [knows 5 2 [2, 3, 4], knows 4 1 [2, 3], alice2, onPhone]) everywhere ∧ ∀ w ∈ [0, 1, 2, 5], (equal four).now (here [knows 5 2 [2, 3, 4], knows 4 1 [2, 3], alice2, onPhone]) w everywhere .manage ↔ w ≠ 0 := by
  have F : fine four [knows 5 2 [2, 3, 4], knows 4 1 [2, 3], alice2] everywhere = true := by decide
  have F' : fine four [knows 5 2 [2, 3, 4], knows 4 1 [2, 3], alice2, onPhone] everywhere = true := by decide
  refine ⟨?_, Equals.Ask.settled_right F' (by decide), ?_⟩
  · simp only [Equals.Ask.manages_right F (timely _ (by decide))]; decide
  · simp only [Equals.Ask.manages_right F' (timely _ (by decide))]; decide

/-! ## What helps

    **To have heard of something that did nothing then is not to have heard of what it does now.** So a word that names something which is not here should do nothing until that is here, and an honest device should not name it either. Then nothing that turns up later was known to anything that has a say (`whole_unheard`), and that is
    just what the theorems about late words ask for. This is not built into the rule yet. -/

/-- Whatever is named here is here. -/
def Whole (h : List Fact) : Prop := ∀ r, Here h r → ∀ n ∈ r.told, ∃ t, Here h t ∧ t.name = n
/-- **Then nobody has heard of anything that is not here.** -/
theorem whole_unheard {h : List Fact} (w : Whole h) {T : List Record} (new : ∀ t ∈ T, ∀ r, Here h r → r.name ≠ t.name) : ∀ r, Here h r → ∀ t ∈ T, t.name ∉ r.told := fun r a t m k => let ⟨u, hu, e⟩ := w r a _ k; new t m u hu e
/-- Alice's device sees that `shown` names something that is not here. It does nothing, and she does not say that she has heard of it. -/
def aliceKnows : Record := out 3 0 5 []
def told : List Record := [knows 5 2 [3, 4], knows 4 1 [3], aliceKnows]
/-- **Then he stays out**, whatever he shows a year later. -/
theorem cured : (∀ w ∈ [0, 1, 2, 5, 9], (equal four).now (here told) w everywhere .manage ↔ w ∈ [0, 1, 2]) ∧ (equal four).Undisputed (here (keptBack :: shown :: told)) everywhere ∧
    ∀ w ∈ [0, 1, 2, 5, 9], (equal four).now (here (keptBack :: shown :: told)) w everywhere .manage ↔ w ∈ [0, 1, 2] := by
  have F : fine four told everywhere = true := by decide
  have F' : fine four (keptBack :: shown :: told) everywhere = true := by decide
  refine ⟨?_, Equals.Ask.settled_right F' (by decide), ?_⟩
  · simp only [Equals.Ask.manages_right F (timely _ (by decide))]; decide
  · simp only [Equals.Ask.manages_right F' (timely _ (by decide))]; decide

/-! ## Of whom nobody can be rid (RIGHTS-45) -/

/-- Mallory began the document alone, let in Alice and Bob, and they put him out and confirmed it. -/
def lone : Choice := { first := [5], some := by simp }
def begun : List Record := [knows 14 1 [11, 12, 13], out 13 0 5 [11, 12], in_ 12 5 1 [11], in_ 11 5 0 []]
/-- Mallory says that he had let in Nick before all others, when nobody else was there. Nick puts out Alice. -/
def firstDay : List Record := out 16 9 0 [15] :: in_ 15 5 9 [] :: begun
/-- **Then nobody can say who was first**, although all who are left had confirmed that he is out, and are more than half of those who managed. Whether Alice is there is open, and whether Nick is. -/
theorem founder_opens : (equal lone).Undisputed (here begun) everywhere ∧ ¬ (equal lone).now (here begun) 5 everywhere .manage ∧ (equal lone).open_ (here firstDay) 0 everywhere .manage ∧ (equal lone).open_ (here firstDay) 9 everywhere .manage := by
  have F : fine lone begun everywhere = true := by decide
  have F' : fine lone firstDay everywhere = true := by decide
  exact ⟨Equals.Ask.settled_right F (by decide), fun n => absurd ((Equals.Ask.manages_right F (timely _ (by decide)) 5).mp n) (by decide), (Equals.Ask.disputed_right F' 0).mpr (by decide), (Equals.Ask.disputed_right F' 9).mpr (by decide)⟩
/-- And so can one of two. Three who began it together have nothing to fear from one of them, once both others have said that they know. -/
def pair : Choice := { first := [0, 5], some := by simp }
def three : Choice := { first := [0, 1, 5], some := by simp }
theorem one_of_two_opens : (equal pair).open_ (here [out 15 5 0 [], out 13 0 5 []]) 0 everywhere .manage ∧ ¬ (equal three).open_ (here [out 15 5 0 [], knows 14 1 [13], out 13 0 5 []]) 0 everywhere .manage := by
  have F : fine pair [out 15 5 0 [], out 13 0 5 []] everywhere = true := by decide
  have F' : fine three [out 15 5 0 [], knows 14 1 [13], out 13 0 5 []] everywhere = true := by decide
  exact ⟨(Equals.Ask.disputed_right F 0).mpr (by decide), fun o => absurd ((Equals.Ask.disputed_right F' 0).mp o) (by decide)⟩
end Ecrdt.One.KeptBack
