import Run
/-! **Small histories with the verdict that they should have**, worked out by hand. Today's model knows nothing of settled points, closings, seats, conditions, bounds, numbers, or records that nobody here can
    read. So `Compare` cannot say anything about these, and the proof in `RunRight` shows only that the judge says what the definitions say. Whether that is what people want is what these are for.

    Alice (0) began the document. Bob (1), Carol (2) and Dave (3) are honest, Mallory (4) cheats, and Dana (5) comes late. All is in part 1, unless a story says otherwise. -/
namespace Ecrdt.One.Stories

/-- What the judge says of the record with this name. -/
def of (l : List Record) (n : Name) (more : List Fact := []) (g : Grouping := .each) : Verdict := match l.find? (·.name == n) with
  | some r => verdictOf g (l.map .record ++ more) r
  | none => .waiting .missing
/-- The same where others keep only so many records of each person. -/
def bound (most : Nat) (l : List Record) (n : Name) : Verdict := match l.find? (·.name == n) with
  | some r => ({ deskOf .each (l.map .record) r.part with most := fun _ => most } : Desk).sit.verdict r
  | none => .waiting .missing
def final (l : List Record) (n : Name) : Bool := (l.find? (·.name == n)).any (finalOf .each (l.map .record))
def yes : Verdict := .accepted
def no (g : Ground) : Verdict := .refused (.ground g)

/-- Alice lets everybody but Dana add, change, read, look back, and Carol and Dave decide about claims. The names of these permissions are 100 and up. -/
def let_ (n : Name) (w : Who) (x : Right) : Record := { name := n, who := 0, body := .says (.give w x [] [0, 1, 1]) }
def base : List Record := ([1, 2, 3, 4].flatMap fun w => ([.add, .change, .read, .recall, .decide].zipIdx.map fun x => let_ (100 * w + x.2) w x.1))
/-- What they have, all of it. -/
def under (w : Who) : List Name := (List.range 5).map (100 * w + ·)
def does (n : Name) (w : Who) (l : List Effect) : Record := { name := n, who := w, under := under w, body := .does l }
def says (n : Name) (w : Who) (v : Word) : Record := { name := n, who := w, under := under w, body := .says v }
/-- A new thing, in this one or by itself. -/
def note (n : Name) (w : Who) (box : Option Id := none) : Record := does n w [{ does := .make 0 { box } }]
/-- The first thing that a record did. -/
def it (n : Name) : Id := ⟨n, 0⟩
def hide (n : Name) (w : Who) (l : List Id) : Record := does n w [{ does := .hide { these := l } }]
def field (n : Name) (w : Who) (box : Id) (key : Lock) (saw : List Id := []) : Record := does n w [{ does := .make 0 { box := some box, slot := .under key }, saw }]
def seat (n : Name) (w : Who) (terms : Name) (much : Nat := 1) : Record := { note n w with claims := some ⟨terms, much⟩ }
/-- There is so much of the seat `it 7`, Carol and Dave decide, and it takes both. -/
def terms (n : Name) (most : Nat := 1) (shares : List (Who × Nat) := []) (need : Nat := 2) : Record := says n 0 (.terms (it 7) [2, 3] need most shares)
def award (n : Name) (w : Who) (terms claim : Name) (much : Nat := 1) : Record := says n w (.award terms claim much)
/-- Whoever has not heard, and is let in to add only. -/
def onlyAdds : List Record := [let_ 90 5 .add]
def dana (n : Name) (l : List Effect) : Record := { name := n, who := 5, under := [90], body := .does l }

/-- Alice lets Carol manage, and Carol may not give what was deleted. And a word by her, made under that, that says how high she stands. -/
def carol : Record := { name := 80, who := 0, body := .says (.give 2 .manage [] [0, 1]) }
def by_ (n : Name) (w : Who) (u : Name) (v : Word) (place : List Nat := []) : Record := { name := n, who := w, under := [u], body := .says v, place }
/-- What a device of Bob holds after these messages: the names of the records. Each message is sealed for him, says which endings its sender had heard of, and holds these records. -/
def after (l : List (List Name × List Record)) (keys : List Key := []) (sealed : Key := 9) : List Name :=
  (allRecords (heldOf .each { device := 1, who := 1, key := 9 } (l.map (fun m => .comes { to := [sealed], names := m.1, facts := m.2.map .record }) ++ keys.map .key))).map (·.name)

def all : List (String × Bool) := [
  /- The form. -/
  ("somebody adds a note", of (base ++ [note 1 1]) 1 == yes),
  ("a deletion that says that it needs something", of (base ++ [note 1 1, { hide 2 1 [it 1] with needs := [1] }]) 2 == .refused .form),
  ("made for another document", of (base ++ [{ note 1 1 with doc := 8 }]) 1 == .refused .form),
  ("a piece whose signature does not fit", of (base ++ [does 1 1 [{ does := .bring { id := it 9, maker := 2, kind := 0, fits := false } {} }]]) 1 == .refused .form),
  ("a piece whose signature fits", of (base ++ [does 1 1 [{ does := .bring { id := it 9, maker := 2, kind := 0 } {} }]]) 1 == yes),
  /- Rights. -/
  ("nobody has let Dana in", of (base ++ [{ note 1 5 with under := [77] }]) 1 == .waiting .noPermissionYet),
  ("Dana may only add, and deletes Bob's note", of (base ++ onlyAdds ++ [note 1 1, dana 2 [{ does := .hide { these := [it 1] } }]]) 2 == .waiting .noPermissionYet),
  ("Dana deletes her own", of (base ++ onlyAdds ++ [dana 1 [{ does := .make 0 {} }], dana 2 [{ does := .hide { these := [it 1] } }]]) 2 == yes),
  ("Dana deletes whatever others put into her own box", of (base ++ onlyAdds ++ [dana 1 [{ does := .make 0 {} }], dana 2 [{ does := .hide { these := [it 1], within := [it 1] } }]]) 2 == .waiting .noPermissionYet),
  ("Dana writes a field of Bob's card", of (base ++ onlyAdds ++ [note 1 1, dana 2 [{ does := .make 0 { box := some (it 1), slot := .under 5 } }]]) 2 == .waiting .noPermissionYet),
  ("Dana puts something into Bob's box", of (base ++ onlyAdds ++ [note 1 1, dana 2 [{ does := .make 0 { box := some (it 1) } }]]) 2 == yes),
  ("Bob erases his own note", of (base ++ [note 1 1, does 2 1 [{ does := .erase { these := [it 1] } }]]) 2 == yes),
  ("Bob erases Carol's, and may not", of (base ++ [note 1 2, does 2 1 [{ does := .erase { these := [it 1] } }]]) 2 == .waiting .noPermissionYet),
  ("Alice puts Bob out, and he goes on", of (base ++ [says 50 0 (.stop 1 .add []), note 1 1]) 1 == no .right),
  ("Alice puts Bob out, and honours his note", of (base ++ [says 50 0 (.stop 1 .add [1]), note 1 1]) 1 == yes),
  ("Dana takes back Bob's deletion, and may not look back", of (base ++ onlyAdds ++ [note 1 1, hide 2 1 [it 1], dana 3 [{ does := .lift (it 2) (it 1) }]]) 3 == .waiting .noPermissionYet),
  ("a word by somebody who may not say it", of (base ++ [says 1 1 (.close none [] [])]) 1 == .waiting .noPermissionYet),
  ("a word by somebody whose right to say it has ended", of (base ++ [says 50 0 (.stop 2 .decide []), award 1 2 7 8]) 1 == no .right),
  /- Managers in ranks. A permission says how high its maker stands and how high it puts somebody, and an ending how high its maker stands. -/
  ("Carol manages, and lets Dana in below her", of (base ++ [carol, by_ 81 2 80 (.give 5 .add [] [1, 2]), { note 1 5 with under := [81] }]) 1 == yes),
  ("Carol puts Dana out, whom she had let in", of (base ++ [carol, by_ 81 2 80 (.give 5 .add [] [1, 2]), by_ 82 2 80 (.stop 5 .add []) [1], { note 1 5 with under := [81] }]) 1 == no .right),
  ("Carol puts Dana out, whom Alice had let in beside her", of (base ++ [carol, let_ 81 5 .add, by_ 82 2 80 (.stop 5 .add []) [1], { note 1 5 with under := [81] }]) 1 == yes),
  ("Carol says that she stands as high as Alice", of (base ++ [carol, let_ 81 5 .add, by_ 82 2 80 (.stop 5 .add []) [0]]) 82 == no .untrue),
  ("she seats Dana beside herself", of (base ++ [carol, by_ 81 2 80 (.give 5 .add [] [1, 1])]) 81 == no .untrue),
  ("Alice says that she stands lower than she does", of (base ++ [by_ 82 0 0 (.stop 1 .add []) [1]]) 82 == no .untrue),
  -- Perhaps another permission put her there, that has not come.
  ("Carol says that she stands higher than any permission here says", of (base ++ [{ carol with body := .says (.give 2 .manage [] [0, 2]) }, by_ 82 2 80 (.stop 5 .add []) [1]]) 82 == .waiting .noPermissionYet),
  ("she may not give what was deleted, and does", of (base ++ [carol, by_ 81 2 80 (.give 5 .recall [] [1, 2])]) 81 == .waiting .noPermissionYet),
  ("a word that says that its maker had heard of it", of (base ++ [{ let_ 81 5 .add with heard := [81] }]) 81 == no .untrue),
  ("Alice puts Bob out, and lets him in again", of (base ++ [says 50 0 (.stop 1 .add []), { let_ 51 1 .add with heard := [50] }, { note 1 1 with under := 51 :: under 1 }]) 1 == yes),
  ("she had not heard that she had put him out, on her other phone", of (base ++ [says 50 0 (.stop 1 .add []), let_ 51 1 .add, { note 1 1 with under := 51 :: under 1 }]) 1 == no .right),
  ("the new permission takes in what he did before", of (base ++ [says 50 0 (.stop 1 .add []), { says 51 0 (.give 1 .add [1] [0, 1]) with heard := [50] }, note 1 1]) 1 == yes),
  ("whoever let Dana in is put out", of (base ++ [carol, by_ 81 2 80 (.give 5 .add [] [1, 2]), says 52 0 (.stop 2 .manage []), { note 1 5 with under := [81] }]) 1 == no .right),
  ("and that word is honoured", of (base ++ [carol, by_ 81 2 80 (.give 5 .add [] [1, 2]), says 52 0 (.stop 2 .manage [81]), { note 1 5 with under := [81] }]) 1 == yes),
  /- Settled, and late. -/
  ("written without knowing of a settled point", of (base ++ [says 50 0 (.point []), says 51 0 (.settle (some 50) []), note 1 1]) 1 == no .late),
  ("written knowing of it", of (base ++ [says 50 0 (.point []), says 51 0 (.settle (some 50) []), { note 1 1 with heard := [50] }]) 1 == yes),
  ("late, and yet on the list", of (base ++ [says 50 0 (.point []), says 51 0 (.settle (some 50) [1]), note 1 1]) 1 == yes),
  ("the point is not here", of (base ++ [says 51 0 (.settle (some 50) []), note 1 1]) 1 == yes),
  ("something is settled, and no point named", of (base ++ [says 51 0 (.settle none [9]), note 1 1]) 1 == yes),
  ("Mallory settles, who may not", of (base ++ [says 50 0 (.point []), says 51 4 (.settle (some 50) []), note 1 1]) 1 == yes),
  ("settled in the part that is about every part", of (base ++ [{ says 51 0 (.settle none [1]) with part := 0 }, says 50 0 (.stop 1 .add []), note 1 1]) 1 == yes),
  ("settled in another part", of (base ++ [{ says 51 0 (.settle none [1]) with part := 2 }, says 50 0 (.stop 1 .add []), note 1 1]) 1 == no .right),
  ("final once its permissions are settled too", final (base ++ [says 51 0 (.settle none (1 :: under 1)), note 1 1]) 1),
  ("whatever Alice says is for good", final (base ++ [says 50 0 (.stop 1 .add [])]) 50),
  ("Carol's award is not", !final (base ++ [terms 60, award 61 2 60 1]) 61),
  ("not final while its permission is not", !final (base ++ [says 51 0 (.settle none [1]), note 1 1]) 1),
  ("not final while what it needs is not", !final (base ++ [says 51 0 (.settle none (1 :: under 1)), note 2 2, { note 1 1 with needs := [2] }]) 1),
  ("a seat is not final before its awards are", !final (base ++ [terms 60, says 51 0 (.settle none (1 :: 60 :: under 1)), seat 1 1 60, award 61 2 60 1, award 62 3 60 1]) 1),
  ("and is once they are", final (base ++ [terms 60, says 51 0 (.settle none (1 :: 60 :: 61 :: 62 :: under 1)), seat 1 1 60, award 61 2 60 1, award 62 3 60 1]) 1),
  /- Bounds. -/
  ("two of Mallory's fit, and the third does not", [1, 2, 3].map (bound 2 (base ++ [{ note 1 4 with count := 0 }, { note 2 4 with count := 1 }, { note 3 4 with count := 2 }])) == [yes, yes, no .bound]),
  ("she calls all of them her first", [1, 2, 3].map (bound 2 (base ++ [note 1 4, note 2 4, note 3 4])) == [yes, yes, no .bound]),
  ("Bob's do not count against her", bound 2 (base ++ [note 1 1, note 2 2, note 3 4]) 3 == yes),
  ("nor does what she signed without ever having been let in", bound 1 (base ++ [{ note 1 4 with under := [] }, note 3 4]) 3 == yes),
  ("what came twice counts once", bound 2 (base ++ [note 1 4, note 1 4, { note 2 4 with count := 1 }]) 2 == yes),
  /- Closings. -/
  ("all of the part is closed", of (base ++ [says 50 0 (.close none [] []), note 1 1]) 1 == no .closed),
  ("and what is listed stays", of (base ++ [says 50 0 (.close none [] [1]), note 1 1]) 1 == yes),
  ("and what was called final", of (base ++ [says 50 0 (.close none [] []), says 51 0 (.final 1), note 1 1]) 1 == yes),
  ("and it is opened again", of (base ++ [says 50 0 (.close none [] []), says 51 0 (.reopen 50), note 1 1]) 1 == yes),
  ("an erasure passes", of (base ++ [note 1 1, says 50 0 (.close none [] [1]), does 2 1 [{ does := .erase { these := [it 1] } }]]) 2 == yes),
  ("one card is closed, and something goes into it", of (base ++ [note 1 1, note 2 1, says 50 0 (.close (some (it 1)) [] [1]), note 3 2 (some (it 1))]) 3 == no .closed),
  ("or into something that it holds", of (base ++ [note 1 1, note 2 1, says 50 0 (.close (some (it 1)) [it 2] [1]), note 3 2 (some (it 2))]) 3 == no .closed),
  ("or beside it", of (base ++ [note 1 1, note 2 1, says 50 0 (.close (some (it 1)) [] [1]), note 3 2 (some (it 2))]) 3 == yes),
  ("one of two things that it does is closed", of (base ++ [note 1 1, note 2 1, says 50 0 (.close (some (it 1)) [] [1]), hide 3 2 [it 1], does 4 2 [{ does := .hide { these := [it 1] } }, { does := .hide { these := [it 2] } }]]) 4 == yes),
  ("and it makes sense only as a whole", of (base ++ [note 1 1, note 2 1, says 50 0 (.close (some (it 1)) [] [1]), { does 4 2 [{ does := .put (it 1) {} }, { does := .put (it 2) {} }] with whole := true }]) 4 == no .closed),
  ("two closings made apart, and one lists it", of (base ++ [says 50 0 (.close none [] [1]), says 51 0 (.close none [] []), note 1 1]) 1 == yes),
  ("somebody says that the other one stands", of (base ++ [says 50 0 (.close none [] [1]), says 51 0 (.close none [] []), says 52 0 (.prefer 51), note 1 1]) 1 == no .closed),
  -- The wrong receipt 2 was deleted from the accounts 1. If the closing names that deletion, nobody takes it back. If it does not, Bob does.
  ("a wrong receipt comes back into the closed accounts", of (base ++ [note 1 0, note 2 0 (some (it 1)), hide 3 0 [it 2], says 50 0 (.close (some (it 1)) [] [1, 2, 3]), does 4 1 [{ does := .lift (it 3) (it 2) }]]) 4 == yes),
  ("and does not, if the closing names what was deleted there", of (base ++ [note 1 0, note 2 0 (some (it 1)), hide 3 0 [it 2], says 50 0 (.close (some (it 1)) [it 2] [1, 2, 3]), does 4 1 [{ does := .lift (it 3) (it 2) }]]) 4 == no .closed),
  ("nor by taking back the move that took it out", of (base ++ [note 1 0, note 2 0 (some (it 1)), { does 3 0 [{ does := .put (it 2) {}, saw := [it 2] }] with line := 1, above := some 2 }, says 50 0 (.close (some (it 1)) [it 3] [1, 2, 3]), hide 4 1 [it 3]]) 4 == no .closed),
  ("and what was moved out goes on by itself", of (base ++ [note 1 0, note 2 0 (some (it 1)), { does 3 0 [{ does := .put (it 2) {}, saw := [it 2] }] with line := 1, above := some 2 }, says 50 0 (.close (some (it 1)) [it 3] [1, 2, 3]), note 4 1 (some (it 2))]) 4 == yes),
  -- Whoever wants to change a closing opens it again first.
  ("a second closing that knew of the first changes nothing", [1, 2].map (of (base ++ [says 50 0 (.close none [] [1]), { says 51 0 (.close none [] [2]) with heard := [50] }, note 1 1, note 2 1])) == [yes, no .closed]),
  ("unless the first was opened again", [1, 2].map (of (base ++ [says 50 0 (.close none [] [1]), says 52 0 (.reopen 50), { says 51 0 (.close none [] [2]) with heard := [50, 52] }, note 1 1, note 2 1])) == [no .closed, yes]),
  /- Things that only one can have. -/
  ("both decide for Bob", of (base ++ [terms 60, seat 1 1 60, award 61 2 60 1, award 62 3 60 1]) 1 == yes),
  ("one of them does", of (base ++ [terms 60, seat 1 1 60, award 61 2 60 1]) 1 == .waiting .notAwarded),
  ("both decide for Carol", of (base ++ [terms 60, seat 1 1 60, seat 2 2 60, award 61 2 60 2, award 62 3 60 2]) 1 == no .claim),
  ("somebody who does not decide says so twice", of (base ++ [terms 60, seat 1 1 60, award 61 1 60 1, award 62 4 60 1]) 1 == .waiting .notAwarded),
  ("Dave gives the seat away twice, and his word is worth nothing", of (base ++ [terms 60, seat 1 1 60, award 61 2 60 1, award 62 3 60 1, award 63 3 60 2]) 1 == .waiting .notAwarded),
  ("two words that each say there is one seat", of (base ++ [terms 60, terms 70, seat 1 1 60, award 61 2 60 1, award 62 3 60 1]) 1 == .waiting .notAwarded),
  -- What there is of something is said in the part that it is about. Otherwise each part has the one seat to give.
  ("one seat, and it is said about every part at once", of (base ++ [{ terms 60 with part := 0 }, seat 1 1 60, award 61 2 60 1, award 62 3 60 1]) 1 == .waiting .notAwarded),
  ("and somebody says which one holds", of (base ++ [terms 60, terms 70, says 71 0 (.prefer 60), seat 1 1 60, award 61 2 60 1, award 62 3 60 1]) 1 == yes),
  ("both let the claim go", of (base ++ [terms 60, seat 1 1 60, says 61 2 (.lapse 1), says 62 3 (.lapse 1)]) 1 == no .claim),
  ("Bob sells within his share", of (base ++ [terms 60 10 [(1, 5), (2, 5)], seat 1 1 60 5]) 1 == yes),
  ("and more than his share", of (base ++ [terms 60 10 [(1, 5), (2, 5)], seat 1 1 60 5, { seat 2 1 60 1 with count := 1 }]) 2 == no .claim),
  ("more than is left of his share, and there is more of it, so somebody has to decide", of (base ++ [terms 60 10 [(1, 5)], seat 1 1 60 3, { seat 2 1 60 3 with count := 1 }]) 2 == .waiting .notAwarded),
  ("what is settled goes first in his share", of (base ++ [terms 60 10 [(1, 5), (2, 5)], says 51 0 (.settle none [2]), seat 1 1 60 3, { seat 2 1 60 5 with count := 1 }]) 1 == no .claim),
  ("a seat that is settled stays taken when its award falls", of (base ++ [terms 60, seat 1 1 60, award 61 2 60 1, says 51 0 (.settle none [1]), says 52 0 (.stop 2 .decide []), let_ 95 5 .decide, seat 2 2 60, award 63 3 60 2,
      says 64 0 (.terms (it 8) [] 0 0 [])]) 2 == no .claim),
  /- Numbers. -/
  ("a number out of nowhere", of (base ++ [{ note 1 1 with line := 5 }]) 1 == no .untrue),
  ("one more than that of what is above", of (base ++ [note 1 1, { note 2 2 with line := 1, above := some 1 }]) 2 == yes),
  ("two more", of (base ++ [note 1 1, { note 2 2 with line := 2, above := some 1 }]) 2 == no .untrue),
  ("what is above has not come", of (base ++ [{ note 2 2 with line := 1, above := some 1 }]) 2 == .waiting .missing),
  ("it stands on a false one", of (base ++ [{ note 1 4 with line := 9 }, { note 2 2 with line := 10, above := some 1 }]) 2 == no .untrue),
  ("that false one is settled", of (base ++ [says 51 0 (.settle none [1]), { note 1 4 with line := 9 }, { note 2 2 with line := 10, above := some 1 }]) 2 == yes),
  ("two that take their numbers from each other", of (base ++ [{ note 1 4 with line := 9, above := some 2 }, { note 2 4 with line := 10, above := some 1 }]) 2 == no .untrue),
  ("a value with a number no higher than one that its author saw", of (base ++ [note 1 1, field 2 1 (it 1) 5, field 3 2 (it 1) 5 [it 2]]) 3 == no .untrue),
  /- Other false claims. -/
  ("it goes into something that the other act never made", of (base ++ [note 1 1, note 2 2 (some ⟨1, 3⟩)]) 2 == no .untrue),
  ("it takes something back from what is no deletion", of (base ++ [note 1 1, does 2 2 [{ does := .lift (it 1) (it 1) }]]) 2 == no .untrue),
  ("it says that it undoes its author's own work", of (base ++ [note 1 1, { hide 2 4 [it 1] with undoes := true }]) 2 == no .untrue),
  ("and it does", of (base ++ [note 1 4, { hide 2 4 [it 1] with undoes := true }]) 2 == yes),
  /- What it needs. -/
  ("it needs something that is out", of (base ++ [says 50 0 (.stop 4 .add []), note 1 4, { note 2 1 with needs := [1] }]) 2 == .refused .rests),
  ("it lies in something that is out", of (base ++ [says 50 0 (.stop 4 .add []), note 1 4, note 2 1 (some (it 1))]) 2 == yes),
  ("it needs something that is not here", of (base ++ [{ note 2 1 with needs := [1] }]) 2 == .waiting .missing),
  ("it lies in something that is not here", of (base ++ [note 2 1 (some (it 1))]) 2 == .waiting .missing),
  ("it needs something that waits", of (base ++ [note 1 5, { note 2 1 with needs := [1] }]) 2 == .waiting .rests),
  ("two that need each other", [1, 2].map (of (base ++ [{ note 1 1 with needs := [2] }, { note 2 1 with needs := [1] }])) == [.waiting .rests, .waiting .rests]),
  ("of two with the name that it needs, one is out", of (base ++ [says 50 0 (.stop 4 .add []), note 1 4, note 1 2, { note 2 1 with needs := [1] }]) 2 == yes),
  ("it needs something in another part", of (base ++ [{ note 1 0 with part := 2 }, { note 2 1 with needs := [1] }]) 2 == .waiting .missing),
  /- Conditions. -/
  ("nobody has the job, says Bob, and Carol had taken it", of (base ++ [note 1 0, field 2 2 (it 1) 5, { field 3 1 (it 1) 5 with only := [(it 1, some 5)] }]) 3 == .refused .condition),
  ("Carol wrote another field", of (base ++ [note 1 0, field 2 2 (it 1) 6, { field 3 1 (it 1) 5 with only := [(it 1, some 5)] }]) 3 == yes),
  ("he had seen it", of (base ++ [note 1 0, field 2 2 (it 1) 5, { field 3 1 (it 1) 5 [it 2] with only := [(it 1, some 5)], line := 1, above := some 2 }]) 3 == yes),
  ("she knew of his", of (base ++ [note 1 0, { field 2 2 (it 1) 5 [it 3] with line := 1, above := some 3 }, { field 3 1 (it 1) 5 with only := [(it 1, some 5)] }]) 3 == yes),
  ("both take it if nobody has it, and one gets it", [2, 3].map (of (base ++ [note 1 0, { field 2 2 (it 1) 5 with only := [(it 1, some 5)] }, { field 3 1 (it 1) 5 with only := [(it 1, some 5)] }])) == [.refused .condition, yes]),
  ("three do", [2, 3, 4].map (of (base ++ [note 1 0, { field 2 2 (it 1) 5 with only := [(it 1, some 5)] }, { field 3 1 (it 1) 5 with only := [(it 1, some 5)] }, { field 4 3 (it 1) 5 with only := [(it 1, some 5)] }])) ==
    [.refused .condition, .refused .condition, yes]),
  -- Alice takes the room if nobody else did anything with it, and types a comment there.
  ("her own comment does not take it from her", of (base ++ [note 1 0, { field 2 0 (it 1) 5 with only := [(it 1, none)] }, { note 3 0 (some (it 1)) with past := [(it 1, 2)] }]) 2 == yes),
  ("nor does Bob's, who says that he comes after her", of (base ++ [note 1 0, { field 2 0 (it 1) 5 with only := [(it 1, none)] }, { note 3 1 (some (it 1)) with after := some 2 }]) 2 == yes),
  ("Carol's does, who had not heard of it", of (base ++ [note 1 0, { field 2 0 (it 1) 5 with only := [(it 1, none)] }, note 3 2 (some (it 1))]) 2 == .refused .condition),
  -- Names are drawn, and whoever cheats draws until hers is great enough. What must not be lost is claimed with somebody who decides, or settled.
  ("a cheat with a great name takes what somebody has had for a month", of (base ++ [note 1 0, { field 2 0 (it 1) 5 with only := [(it 1, some 5)] }, { field 99 4 (it 1) 5 with only := [(it 1, some 5)] }]) 2 == .refused .condition),
  ("but not once it is settled", of (base ++ [note 1 0, says 51 0 (.settle none [2]), { field 2 0 (it 1) 5 with only := [(it 1, some 5)] }, { field 99 4 (it 1) 5 with only := [(it 1, some 5)] }]) 2 == yes),
  ("what stops it is out", of (base ++ [says 50 0 (.stop 2 .add []), note 1 0, field 2 2 (it 1) 5, { field 3 1 (it 1) 5 with only := [(it 1, some 5)] }]) 3 == yes),
  ("it is settled, and nothing stops it", of (base ++ [says 50 0 (.settle none [3]), note 1 0, field 2 2 (it 1) 5, { field 3 1 (it 1) 5 with only := [(it 1, some 5)] }]) 3 == yes),
  ("it needs one whose condition failed", of (base ++ [note 1 0, field 2 2 (it 1) 5, { field 3 1 (it 1) 5 with only := [(it 1, some 5)] }, { note 4 3 with needs := [3] }]) 4 == .refused .rests),
  ("a condition on what its author had seen", of (base ++ [note 1 0, hide 2 2 [it 1], { note 3 1 with only := [(it 8, none)], knew := [it 1] }]) 3 == .refused .condition),
  ("Carol's name had been deleted there, Bob saw that and takes the job, and Dave brings hers back", [3, 5].map (of (base ++ [note 1 0, field 2 2 (it 1) 5, hide 4 1 [it 2],
      { field 3 1 (it 1) 5 [it 4] with only := [(it 1, some 5)], line := 1, above := some 4 }, does 5 3 [{ does := .lift (it 4) (it 2) }]])) == [.refused .condition, yes]),
  ("each stops the next, and the least falls first", [2, 3, 4].map (of (base ++ [note 1 0, note 5 0, note 6 0,
    { hide 9 0 [] with name := 9 },
    { field 2 1 (it 1) 1 with only := [(it 5, some 1)] }, { field 3 2 (it 5) 1 with only := [(it 6, some 1)] }, { field 4 3 (it 6) 1 with only := [(it 1, some 1)] }])) == [.refused .condition, .refused .condition, yes]),
  /- What this release cannot read. -/
  ("a newer release may take it back", of (base ++ [note 1 1]) 1 [.newer { name := 40, who := 0 } .change [1]] == .waiting .newer),
  -- Dana may only add, and Mallory may only read. Each can stop nothing but their own.
  ("Dana signs that nobody can read what she may take back", of (base ++ onlyAdds ++ [note 1 1]) 1 [.newer { name := 40, who := 5, under := [90] } .add [1]] == yes),
  ("Mallory does, by his right to read", of (base ++ [note 1 1]) 1 [.newer { name := 40, who := 4, under := under 4 } .read [1]] == yes),
  ("and of a note of his own", of (base ++ [note 1 4]) 1 [.newer { name := 40, who := 4, under := under 4 } .read [1]] == .waiting .newer),
  ("by somebody who may not", of (base ++ [note 1 1]) 1 [.newer { name := 40, who := 4, under := under 4 } .close [1]] == yes),
  ("and it is settled", of (base ++ [says 51 0 (.settle none [1]), note 1 1]) 1 [.newer { name := 40, who := 0 } .change [1]] == yes),
  ("it is refused already", of (base ++ [says 50 0 (.stop 1 .add []), note 1 1]) 1 [.newer { name := 40, who := 0 } .change [1]] == no .right),
  /- Which messages open. -/
  ("a message that names nothing", after [([], [note 1 2])] == [1]),
  ("a message for somebody else", after [([], [note 1 2])] [] 8 == []),
  ("and he has its key", after [([], [note 1 2])] [8] 8 == [1]),
  ("it names an ending that he has not heard of", after [([50], [note 1 2])] == []),
  ("the ending comes later", after [([50], [note 1 2]), ([], [says 50 0 (.stop 3 .read [])])] == [1, 50]),
  ("the ending is in it", after [([50], [says 50 0 (.stop 3 .read []), note 1 2])] == [50, 1]),
  ("one opens the next, and that one the one after it", after [([52], [note 1 2]), ([51], [says 52 0 (.stop 3 .read [])]), ([], [says 51 0 (.stop 4 .read [])])] == [1, 52, 51]),
  ("two that wait for each other", after [([52], [says 51 0 (.stop 4 .read [])]), ([51], [says 52 0 (.stop 3 .read [])])] == []),
  ("Alice says that nobody waits for it any longer", after [([50], [note 1 2]), ([], [says 53 0 (.letGo 50)])] == [1, 53]),
  ("Mallory says so", after [([50], [note 1 2]), ([], [says 53 4 (.letGo 50)])] == [53]),
  ("the ending and all that is in the message are settled", after [([50], [note 1 2]), ([], [says 53 0 (.settle none [50, 1])])] == [1, 53]),
  ("only the ending is", after [([50], [note 1 2]), ([], [says 53 0 (.settle none [50])])] == [53])]
def wrong : List String := (all.filter (!·.2)).map (·.1)
end Ecrdt.One.Stories
