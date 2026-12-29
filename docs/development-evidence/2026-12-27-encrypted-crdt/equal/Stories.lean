import Right
/-! **The stories, worked out.** Each `#guard` runs the program of `Runs`, which is the rule (`lists_right`). It says who manages for certain, and whose place is open.

    `all` is for somebody who had heard of everything before. Otherwise the numbers are the lines whose makers they had heard of, with all that those had heard. -/
namespace Ecrdt.Equal.Runs
open Ecrdt.Equal.Does
def alice := 0
def bob := 1
def carol := 2
def dave := 3
def eve := 4
def mallory := 8
def nick := 9
inductive Heard where | all | only (l : List Nat)
abbrev Line := Who × Does × Heard
def tell (rows : List Line) : List Said := rows.foldl (fun l (b, d, h) =>
  let n := l.length
  l ++ [⟨n, b, d, match h with | .all => List.range n | .only k => k.flatMap (fun m => m :: ((l[m]?.map (·.heard)).getD [])) |>.eraseDups⟩]) []
def after_ (first : List Who) (rows : List Line) : List Who × List Who := show_ (tell rows) first
local notation "typed" => Does.nothing
open Heard

/-! Everyday -/
-- Alice began alone. She lets Bob in, he lets in Carol, and Carol puts Alice out. Whoever let whom in makes no difference.
#guard after_ [alice] [(alice, in_ bob, all), (bob, in_ carol, all), (carol, out alice, all)] = ([bob, carol], [])
-- Whoever is out can do nothing.
#guard after_ [alice, bob] [(alice, out bob, all), (bob, in_ eve, all), (bob, out alice, all)] = ([alice], [])
-- The last one cannot leave.
#guard after_ [alice, bob] [(alice, out alice, all), (bob, out bob, all)] = ([bob], [])
-- Alice puts Bob out and lets him in again, while Carol, who had heard of neither, puts him out. He is out until somebody who knows both lets him in (RIGHTS-39).
def apart : List Line := [(alice, out bob, all), (alice, in_ bob, all), (carol, out bob, only [])]
#guard after_ [alice, bob, carol] apart = ([alice, carol], [])
#guard after_ [alice, bob, carol] (apart ++ [(alice, in_ bob, all)]) = ([alice, bob, carol], [])
-- If Carol knew that he was out already, and says it again while Alice lets him in, that is open. He is not in until somebody says so.
#guard after_ [alice, bob, carol] [(alice, out bob, all), (alice, in_ bob, all), (carol, out bob, only [0])] = ([alice, carol], [bob])
-- Alice's phone is put back to last week and lets Bob in, whom she had put out. He stays out.
#guard after_ [alice, bob, carol] [(alice, out bob, all), (carol, typed, all), (alice, in_ bob, only [])] = ([alice, carol], [])

/-! Two managers alone (`Cannot.both_or_neither` says that no rule does better) -/
def duel : List Line := [(alice, out bob, only []), (bob, out alice, only [])]
#guard after_ [alice, bob] duel = ([], [alice, bob])
-- Neither can use it to put the other out, or to bring in friends.
#guard after_ [alice, bob] (duel ++ [(bob, out alice, all), (bob, in_ nick, all)]) = ([], [alice, bob, nick])
-- Bob takes his word back. Alice manages, and can let him in again.
#guard after_ [alice, bob] (duel ++ [(bob, in_ alice, all)]) = ([alice], [bob])
#guard after_ [alice, bob] (duel ++ [(bob, in_ alice, all), (alice, in_ bob, all)]) = ([alice, bob], [])
-- Or both sign the same list.
#guard after_ [alice, bob] (duel ++ [(alice, these [alice, bob], all), (bob, these [alice, bob], all)]) = ([alice, bob], [])
-- Mallory was put out and had confirmed it. A year later he says that he had not heard. That changes nothing.
#guard after_ [alice, mallory] [(alice, out mallory, all), (mallory, typed, all), (mallory, out alice, only [])] = ([alice], [])
-- If he never confirmed, it is open, and so are the places of all whom Alice let in since.
#guard after_ [alice, mallory] [(alice, out mallory, all), (alice, in_ bob, all), (bob, typed, all), (alice, typed, all), (mallory, out alice, only [])] = ([], [alice, bob, mallory])

/-! Rings -/
def ring : List Line := [(alice, out bob, only []), (bob, out carol, only []), (carol, out alice, only [])]
#guard after_ [alice, bob, carol] ring = ([], [alice, bob, carol])
#guard after_ [alice, bob, carol] (ring ++ [(alice, these [alice, bob], all), (bob, these [alice, bob], all)]) = ([alice, bob], [])
#guard after_ [alice, bob, carol, dave] ring = ([dave], [alice, bob, carol])
#guard after_ [alice, bob, carol, dave] (ring ++ [(dave, out bob, all), (dave, in_ alice, all), (dave, in_ carol, all)]) = ([alice, carol, dave], [])

/-! Mallory, a year later (`a_year_later`, `out_is_out`) -/
def gone : List Line := [(alice, out mallory, all), (bob, typed, all), (carol, typed, all)]
#guard after_ [alice, bob, carol, mallory] (gone ++ [(mallory, out alice, only []), (mallory, out carol, only [3]), (mallory, in_ eve, only [4]), (eve, out bob, only [5])]) = ([alice, bob, carol], [])
-- His friend Nick, who was put out with him, speaks up for him.
#guard after_ [alice, bob, carol, mallory, nick] [(alice, out mallory, all), (alice, out nick, all), (bob, typed, all), (carol, typed, all), (mallory, out alice, only []), (nick, typed, only [4])] =
  ([alice, bob, carol], [])
-- Before anybody has confirmed, what he says opens a quarrel. Bob and Carol are there for certain, and either of them ends it.
def disputed : List Line := [(alice, out mallory, all), (mallory, out alice, only []), (mallory, in_ eve, only [1])]
#guard after_ [alice, bob, carol, mallory] disputed = ([bob, carol], [alice, eve, mallory])
#guard after_ [alice, bob, carol, mallory] (disputed ++ [(bob, out mallory, all), (bob, out eve, all), (bob, in_ alice, all)]) = ([alice, bob, carol], [])
-- He says at once that everybody else is out, and that he had heard of nothing. Three of four settle it.
def everybody : List Line := [(alice, out mallory, all), (mallory, out alice, only []), (mallory, out bob, only [1]), (mallory, out carol, only [2])]
#guard after_ [alice, bob, carol, mallory] everybody = ([], [alice, bob, carol, mallory])
#guard after_ [alice, bob, carol, mallory] (everybody ++ [(alice, these [alice, bob, carol], all), (bob, these [alice, bob, carol], all)]) = ([], [alice, bob, carol, mallory])
#guard after_ [alice, bob, carol, mallory] (everybody ++ [(alice, these [alice, bob, carol], all), (bob, these [alice, bob, carol], all), (carol, these [alice, bob, carol], all)]) = ([alice, bob, carol], [])
-- He openly puts out everybody before anybody has said a word. They are out: any manager may do that. Only an owner, or taking two for it, prevents it.
#guard after_ [alice, bob, carol, mallory] [(mallory, out alice, all), (mallory, out bob, all), (mallory, out carol, all)] = ([mallory], [])
-- **He makes friends first.** He lets in four who are only on his own phone. Alice puts out all five at once, and Bob and Carol confirm it. A year later he and they sign from the time when
-- all of them managed, and the document is theirs. No rule for equal managers can prevent it (`Cannot.friends`), because five of eight managers say so. What helps: that it takes two
-- to let in a manager.
def friends : List Line := [(mallory, in_ 11, all), (mallory, in_ 12, all), (mallory, in_ 13, all), (mallory, in_ 14, all),
  (alice, out mallory, all), (alice, out 11, all), (alice, out 12, all), (alice, out 13, all), (alice, out 14, all), (bob, typed, all), (carol, typed, all)]
#guard after_ [alice, bob, carol, mallory] friends = ([alice, bob, carol], [])
#guard after_ [alice, bob, carol, mallory] (friends ++ [(mallory, out alice, only [3]), (mallory, out bob, only [11]), (mallory, out carol, only [12]), (11, typed, only [13]), (12, typed, only [13]),
  (13, typed, only [13]), (14, typed, only [13])]) = ([mallory, 11, 12, 13, 14], [])
-- The relay shows Bob and Carol his side first, and they confirm that. Alice is out. Bob then puts him out and lets her in again.
def misled : List Line := [(alice, out mallory, all), (mallory, out alice, only []), (bob, typed, only [1]), (carol, typed, only [1])]
#guard after_ [alice, bob, carol, mallory] misled = ([bob, carol, mallory], [])
#guard after_ [alice, bob, carol, mallory] (misled ++ [(bob, out mallory, all), (bob, in_ alice, all)]) = ([alice, bob, carol], [])

-- Alice began alone, and Bob, whom she let in, put her out. She signs an earlier list. It takes two, so that does nothing.
#guard after_ [alice] [(alice, in_ bob, all), (alice, in_ carol, all), (bob, out alice, all), (carol, typed, all), (alice, these [alice], only [])] = ([bob, carol], [])
-- She lets in Nick, from the time when she was alone. No rule can tell that from a true story (`Cannot.begun_alone`). But she is the only one who says so, and it takes two. So Nick is open,
-- and Bob or Carol ends it.
def alone_ : List Line := [(alice, in_ bob, all), (alice, in_ carol, all), (bob, out alice, all), (carol, typed, all), (alice, in_ nick, only [])]
#guard after_ [alice] alone_ = ([bob, carol], [nick])
#guard after_ [alice] (alone_ ++ [(carol, out nick, all)]) = ([bob, carol], [])
-- If Nick at once puts out all of them, nobody can decide it any more. They have to go on in a new document. (As this rule was at first, Nick was then the only one who managed.)
#guard after_ [alice] (alone_ ++ [(nick, out bob, all), (nick, out carol, all)]) = ([], [bob, carol, nick])
-- The price: Alice, honest and alone, lets in Bob on her phone and Mallory on her laptop. Later she puts him out, and he says that he had heard only of what the laptop said.
#guard after_ [alice] [(alice, in_ bob, only []), (alice, in_ mallory, only []), (alice, out mallory, all), (bob, typed, all), (mallory, out alice, only [1])] = ([], [alice, bob, mallory])
-- If she had let them in one after the other, that would do nothing.
#guard after_ [alice] [(alice, in_ bob, only []), (alice, in_ mallory, all), (alice, out mallory, all), (bob, typed, all), (mallory, out alice, only [1])] = ([alice, bob], [])
-- Where three began it, she cannot.
#guard after_ [alice, bob, carol] [(bob, out alice, all), (carol, typed, all), (alice, in_ nick, only [])] = ([bob, carol], [])

/-! Somebody away -/
-- Eve goes to sea and puts Bob out. At home all others work on with him, he lets in Dave, and all confirm. When she is back, Bob is out from then on, and Dave stays.
#guard after_ [alice, bob, carol, eve] [(eve, out bob, only []), (bob, in_ dave, only []), (alice, typed, only [1]), (carol, typed, only [1]), (bob, typed, only [1])] = ([alice, carol, dave, eve], [])
-- Nobody had confirmed it. Then whether Dave is in is open, and any of the others says so.
#guard after_ [alice, bob, carol, eve] [(eve, out bob, only []), (bob, in_ dave, only [])] = ([alice, carol, eve], [dave])

/-! Whom somebody invents -/
-- Where nobody let the first of them in, nothing any of them signs matters.
#guard after_ [alice, bob] [(nick, in_ mallory, all), (mallory, out alice, all), (nick, out bob, all)] = ([alice, bob], [])
end Ecrdt.Equal.Runs
