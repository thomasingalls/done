import Right
/-! **The stories, worked out.** Each `#guard` runs the program of `Runs`, which is the rule (`lists_right`). It says who manages for certain, and whose place is open.

    `all` is for somebody who had heard of everything before. Otherwise the numbers are the lines whose makers they had heard of, with all that those had heard. -/
namespace Ecrdt.Equal.Runs
open Ecrdt.Equal (Choice)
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
  l ++ [⟨n, b, d, match h with | .all => List.range n | .only k => k.flatMap (fun m => m :: ((l[m]?.map (·.heard)).getD [])) |>.eraseDups, [], true⟩]) []
def after_ (first : List Who) (rows : List Line) (c : Choice := {}) : List Who × List Who := show_ (tell rows) first c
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

/-! ## Where it takes two (`Several`) -/
def two : Choice := { takes := 2 }
def three : Choice := { takes := 3 }
/-- What somebody wants and others have not said yet. -/
def waiting (first : List Who) (rows : List Line) (c : Choice := two) : List (Who × Ecrdt.Equal.Does) := waits (tell rows) first c
-- Alice wants Mallory out. He is in, and everybody sees that she wants it. Bob says so too, and he is out at once. Nobody has to confirm that.
#guard after_ [alice, bob, carol, mallory] [(alice, out mallory, all)] two = ([alice, bob, carol, mallory], []) && waiting [alice, bob, carol, mallory] [(alice, out mallory, all)] = [(alice, out mallory)]
def gone2 : List Line := [(alice, out mallory, all), (bob, out mallory, all)]
#guard after_ [alice, bob, carol, mallory] gone2 two = ([alice, bob, carol], []) && waiting [alice, bob, carol, mallory] gone2 = []
-- Whatever he says a year later changes nothing, with friends whom he invents, and though nobody has confirmed anything (`two_were_enough`). Where one is enough, one word less would have been needed, and he could have opened a quarrel (`disputed`).
#guard after_ [alice, bob, carol, mallory] (gone2 ++ [(mallory, out alice, only []), (mallory, in_ nick, only []), (nick, out alice, all), (nick, out bob, all), (mallory, out bob, all)]) two = ([alice, bob, carol], [])
-- **His friends do not come in.** He lets in four, who are only on his own phone. Nobody else says so, so nobody is in. (Compare `friends`.)
#guard after_ [alice, bob, carol, mallory] [(mallory, in_ 11, all), (mallory, in_ 12, all), (11, in_ 12, all), (12, in_ 11, all), (11, out alice, all), (mallory, out alice, all)] two = ([alice, bob, carol, mallory], [])
-- Alice and Bob say it apart, on two trains. Each word waits. As soon as one of their devices has heard the other, it says it again, and he is out (`said_apart`). Carol can do that too.
def trains : List Line := [(alice, out mallory, only []), (bob, out mallory, only [])]
#guard after_ [alice, bob, carol, mallory] trains two = ([alice, bob, carol, mallory], []) && waiting [alice, bob, carol, mallory] trains = [(alice, out mallory), (bob, out mallory)]
#guard after_ [alice, bob, carol, mallory] (trains ++ [(bob, out mallory, all)]) two = ([alice, bob, carol], []) && after_ [alice, bob, carol, mallory] (trains ++ [(carol, out mallory, all)]) two = ([alice, bob, carol], [])
-- Two letters cross, and Bob and Carol each say so after Alice, without having heard of each other. Whoever is let in can act on either.
#guard after_ [alice, bob, carol, dave] [(alice, in_ eve, all), (bob, in_ eve, all), (carol, in_ eve, only [0]), (eve, out dave, only [2]), (alice, out dave, only [3])] two = ([alice, bob, carol, eve], [])
-- Nobody ever answers. Alice's word stands, for years. Then Bob says it too. It counts, because she still stands by it.
#guard after_ [alice, bob, carol, mallory] [(alice, out bob, all), (carol, typed, all), (dave, typed, all), (bob, typed, all), (mallory, out bob, all)] two = ([alice, carol, mallory], [])
-- She had taken it back. Then Mallory alone can do nothing. He says that he had not heard that. That is open, until most have confirmed that she took it back, or two decide.
def back_ : List Line := [(alice, out bob, all), (alice, in_ bob, all)]
#guard after_ [alice, bob, carol, mallory] (back_ ++ [(mallory, out bob, all)]) two = ([alice, bob, carol, mallory], [])
#guard after_ [alice, bob, carol, mallory] (back_ ++ [(mallory, out bob, only [0])]) two = ([alice, carol, mallory], [bob])
#guard after_ [alice, bob, carol, mallory] (back_ ++ [(bob, typed, all), (carol, typed, all), (mallory, out bob, only [0])]) two = ([alice, bob, carol, mallory], [])
-- She wanted Dave in, and takes that back, though he was never there. Then Bob alone does not get him in.
#guard after_ [alice, bob, carol] [(alice, in_ dave, all), (alice, out dave, all), (bob, in_ dave, all)] two = ([alice, bob, carol], [])
-- Whoever has gone meanwhile does not count any more. One more is needed.
#guard after_ [alice, bob, carol, mallory] [(alice, out mallory, all), (alice, out alice, all), (bob, out mallory, all)] two = ([bob, carol, mallory], [])
#guard after_ [alice, bob, carol, mallory] [(alice, out mallory, all), (alice, out alice, all), (bob, out mallory, all), (carol, out mallory, all)] two = ([bob, carol], [])
-- And neither does what was said for somebody who has been put out since, or who has left.
#guard after_ [alice, bob, carol, dave] [(carol, in_ dave, all), (alice, out dave, all), (bob, out dave, all), (alice, in_ dave, all)] two = ([alice, bob, carol], [])
-- Alice leaves while Bob, who had not heard, says so too. Nobody can say whether she was still there. Carol says it too, and that ends it.
def left_ : List Line := [(alice, out mallory, all), (alice, out alice, only [0]), (bob, out mallory, only [0])]
#guard after_ [alice, bob, carol, mallory] left_ two = ([bob, carol], [mallory]) && after_ [alice, bob, carol, mallory] (left_ ++ [(carol, out mallory, all)]) two = ([bob, carol], [])
-- **Two alone.** Neither can put out the other (`refuses`). Either can leave, and whoever stays acts alone.
#guard after_ [alice, mallory] [(alice, out mallory, all), (mallory, out alice, all), (alice, out mallory, all)] two = ([alice, mallory], [])
#guard after_ [alice, mallory] [(mallory, out mallory, all), (alice, in_ bob, all)] two = ([alice, bob], [])
-- One who begins alone lets in the second alone. From then on it takes both.
#guard after_ [alice] [(alice, in_ bob, all), (bob, out alice, all), (bob, in_ nick, all)] two = ([alice, bob], [])
-- **Two and two.** Alice and Bob put out Carol, while Carol and Dave put out Alice. Bob and Dave are there for certain. Together they end it, and one of them alone cannot.
def pairs_ : List Line := [(alice, out carol, only []), (bob, out carol, only [0]), (carol, out alice, only []), (dave, out alice, only [2])]
#guard after_ [alice, bob, carol, dave] pairs_ two = ([bob, dave], [alice, carol])
#guard after_ [alice, bob, carol, dave] (pairs_ ++ [(dave, out carol, all), (dave, in_ alice, all)]) two = ([bob, dave], [alice])
#guard after_ [alice, bob, carol, dave] (pairs_ ++ [(dave, out carol, all), (dave, in_ alice, all), (bob, out carol, all), (bob, in_ alice, all)]) two = ([alice, bob, dave], [])
-- **Two were deceived.** Mallory presents Nick, and Alice says yes. Nick is Mallory. From now on he is two, and does whatever he likes. Where it takes three, he would need another.
#guard after_ [alice, bob, carol, mallory] [(mallory, in_ nick, all), (alice, in_ nick, all), (mallory, out alice, all), (nick, out alice, all), (mallory, out bob, all), (nick, out bob, all), (mallory, out carol, all), (nick, out carol, all)] two = ([mallory, nick], [])
#guard after_ [alice, bob, carol, mallory] [(mallory, in_ nick, all), (alice, in_ nick, all), (bob, in_ nick, all), (mallory, out alice, all), (nick, out alice, all)] three = ([alice, bob, carol, mallory, nick], [])
-- He was one of the two who put out Dave. A year later he says that he had taken that back. He opens it, and two end it. Most had not confirmed it.
#guard after_ [alice, bob, carol, dave, mallory] [(mallory, out dave, all), (alice, out dave, all), (mallory, in_ dave, only [0])] two = ([alice, bob, carol, mallory], [dave])
#guard after_ [alice, bob, carol, dave, mallory] [(mallory, out dave, all), (alice, out dave, all), (bob, typed, all), (carol, typed, all), (mallory, in_ dave, only [0])] two = ([alice, bob, carol, mallory], [])
-- Two put out Bob and let him in again, while two others, who had not heard, put him out. He is out until two who know both let him in (RIGHTS-39).
#guard after_ [alice, bob, carol, dave, eve] [(alice, out bob, only []), (dave, out bob, only [0]), (alice, in_ bob, only [1]), (dave, in_ bob, only [2]), (carol, out bob, only []), (eve, out bob, only [4])] two = ([alice, carol, dave, eve], [])
-- **Alice began it alone** and is put out. A year later she says that she had let in Nick when she was still alone. Then there were two, so she could not have let in Bob alone. Nobody is certain any more, and nobody
-- can end it: only she was there in the beginning. That is worse than where one is enough (`alone_`). If two begin it, that lie does nothing.
#guard after_ [alice] [(alice, in_ bob, all), (alice, in_ carol, all), (bob, in_ carol, all), (bob, out alice, all), (carol, out alice, all), (bob, typed, all), (alice, in_ nick, only [])] two = ([], [alice, bob, carol, nick])
#guard after_ [alice, bob] [(alice, in_ carol, all), (bob, in_ carol, all), (bob, out alice, all), (carol, out alice, all), (alice, in_ nick, only [])] two = ([bob, carol], [])
-- **But two are not enough either.** Mallory and Alice began it. He was the first to say that Bob comes in, she said so too, and he has never confirmed that. Bob and Alice let in Carol, put out Mallory, and all three confirm it.
-- A year later he says that he had taken his word back before she agreed. Only the two of them were there then. So it is open, Alice alone is there for certain, and it takes two. Not even all three together can end it.
def began (first : Who) (more : List Line) : List Line := [(first, in_ bob, all), (alice + mallory - first, in_ bob, all)] ++ more ++
  [(alice, in_ carol, all), (bob, in_ carol, all), (alice, out mallory, all), (bob, out mallory, all), (alice, typed, all), (bob, typed, all), (carol, typed, all)]
def regret : Line := (mallory, out bob, only [0])
#guard after_ [alice, mallory] (began mallory [] ++ [regret]) two = ([alice], [bob, carol, mallory])
#guard after_ [alice, mallory] (began mallory [] ++ [regret] ++ [alice, bob, carol].map fun p => (p, these [alice, bob, carol], all)) two = ([alice], [bob, carol, mallory])
-- It does nothing if he has confirmed it once, or if he was the second to say it, or if three began it (`fixed_row`).
#guard after_ [alice, mallory] (began mallory [(mallory, typed, all)] ++ [regret]) two = ([alice, bob, carol], [])
#guard after_ [alice, mallory] (began alice [] ++ [regret]) two = ([alice, bob, carol], []) && after_ [alice, bob, mallory] (began mallory [] ++ [regret]) two = ([alice, bob, carol], [])
-- **A word once said is half of what it takes, also after it was taken back.** Dave and Eve are away for a year. Alice once wanted Bob out, and took it back. She and Bob put out Mallory. He says that he had agreed with her before she took it back.
-- More than half have not confirmed that she did. So it is open, and Bob's place too, and it takes two to end it. If Dave or Eve had confirmed it, nothing would happen.
def once : List Line := back_ ++ [(alice, out mallory, all), (bob, out mallory, all), (alice, typed, all), (bob, typed, all)]
#guard after_ [alice, bob, dave, eve, mallory] (once ++ [(mallory, out bob, only [0])]) two = ([alice, dave, eve], [bob, mallory])
#guard after_ [alice, bob, dave, eve, mallory] (once ++ [(dave, typed, all), (mallory, out bob, only [0])]) two = ([alice, bob, dave, eve], [])
-- Without that nothing he says matters, though more than half have confirmed nothing. Where one is enough he could stop everything with two words.
def away : List Line := [(alice, out mallory, all), (bob, out mallory, all), (alice, typed, all), (bob, typed, all)]
#guard after_ [alice, bob, dave, eve, mallory] (away ++ [(mallory, out alice, only []), (mallory, out bob, all)]) two = ([alice, bob, dave, eve], [])
#guard after_ [alice, bob, dave, eve, mallory] (away ++ [(mallory, out alice, only []), (mallory, out bob, only [4])]) = ([dave, eve], [alice, bob, mallory])
-- Where it takes three and three manage, one who refuses stays, though both others want them out.
#guard after_ [alice, bob, mallory] [(alice, out mallory, all), (bob, out mallory, all)] three = ([alice, bob, mallory], []) && after_ [alice, bob, carol, mallory] (gone2 ++ [(carol, out mallory, all)]) three = ([alice, bob, carol], [])

/-! ## One owner (`Owner`) -/
def hers : Choice := { owner := some alice }
def whose (first : List Who) (rows : List Line) (c : Choice := hers) : List Who := owners (tell rows) first c
-- Nobody else puts her out. In a duel she wins, and nothing is open.
#guard after_ [alice, bob, carol] [(bob, out alice, all), (carol, out alice, all), (bob, these [bob, carol], all), (carol, these [bob, carol], all)] hers = ([alice, bob, carol], [])
#guard after_ [alice, bob] duel hers = ([alice], [])
-- Two alone, and a year later. She had to confirm nothing (`two_with_owner`).
#guard after_ [alice, mallory] [(alice, out mallory, all), (mallory, out alice, only []), (mallory, in_ nick, only []), (nick, out alice, all)] hers = ([alice], [])
-- **He made friends first**, and they are more than all others. She put them out and has confirmed it. Nobody else had to (`owner_fixes`, and compare `friends`).
#guard after_ [alice, bob, mallory] [(mallory, in_ 11, all), (mallory, in_ 12, all), (mallory, in_ 13, all), (alice, out mallory, all), (alice, out 11, all), (alice, out 12, all), (alice, out 13, all),
  (mallory, out bob, only [2]), (11, typed, only [7]), (12, typed, only [7]), (13, typed, only [7])] hers = ([alice, bob], [])
-- Two of the others put each other out. She ends it alone.
def quarrel2 : List Line := [(bob, out carol, only []), (carol, out bob, only [])]
#guard after_ [alice, bob, carol] quarrel2 hers = ([alice], [bob, carol]) && after_ [alice, bob, carol] (quarrel2 ++ [(alice, out bob, all), (alice, in_ carol, all)]) hers = ([alice, carol], [])
-- She leaves. Then all others are equal, and it is nobody's.
#guard after_ [alice, bob, carol] [(alice, out alice, all), (bob, out carol, all)] hers = ([bob], []) && whose [alice, bob, carol] [(alice, out alice, all)] = []
-- If somebody lets her in again, she is a manager as everybody else. The document is not hers again.
#guard whose [alice, bob, carol] [(alice, out alice, all), (bob, in_ alice, all)] = [] && after_ [alice, bob, carol] [(alice, out alice, all), (bob, in_ alice, all), (carol, out alice, all)] hers = ([bob, carol], [])
-- That she has left she has confirmed herself, by saying so. As soon as one of the two others has confirmed it, she cannot come back with a lie. Before that it is open.
#guard after_ [alice, bob, carol] [(alice, out alice, all), (bob, typed, all), (alice, in_ nick, only []), (nick, out bob, all), (nick, out carol, all)] hers = ([bob, carol], [])
#guard after_ [alice, bob, carol] [(alice, out alice, all), (alice, in_ nick, only [])] hers = ([bob, carol], [nick])
-- **She hands it over to Bob, and he takes it.** Now he can put her out, and nobody can put him out.
def handed : List Line := [(alice, hand bob, all), (bob, hand bob, all)]
#guard whose [alice, bob, carol] [(alice, hand bob, all)] = [alice] && whose [alice, bob, carol] handed = [bob] && after_ [alice, bob, carol] (handed ++ [(alice, out bob, all), (bob, out alice, all)]) hers = ([bob, carol], [])
-- She offers it to Carol instead before Bob has said yes. She says herself which came first.
#guard whose [alice, bob, carol] [(alice, hand bob, all), (bob, hand bob, only [0]), (alice, hand carol, only [0]), (carol, hand carol, only [2])] = [carol]
-- Or she offers it to both on two devices, and both take it. Then it is open whose it is, until one of the two gives way. Who manages is not open.
def twice_ : List Line := [(alice, hand bob, only []), (alice, hand carol, only []), (bob, hand bob, only [0]), (carol, hand carol, only [1])]
#guard whose [alice, bob, carol] twice_ = [bob, carol] && after_ [alice, bob, carol] twice_ hers = ([alice, bob, carol], [])
-- She has confirmed that Bob has taken it, and so have Bob and Carol. A year later she says that she had handed it to Nick before. Nothing happens.
#guard whose [alice, bob, carol] (handed ++ [(alice, typed, all), (carol, typed, all), (alice, hand alice, only [0]), (alice, in_ nick, only []), (alice, hand nick, only [5]), (nick, hand nick, only [6])]) = [bob]
-- As long as she has not confirmed it, she can.
#guard whose [alice, bob, carol] (handed ++ [(carol, typed, all), (alice, hand alice, only [0])]) = [alice]
-- **She has died**, and nobody was named. She stays on the list for ever. What more than half have confirmed is fixed without her, because she says nothing.
#guard after_ [alice, bob, carol, dave, mallory] [(bob, out mallory, all), (carol, typed, all), (dave, typed, all), (mallory, out bob, only [])] hers = ([alice, bob, carol, dave], [])
-- **Two honest people are enough to be rid of the third.** She is not counted, because she says nothing. (She was at first. Then three of four would have been needed, and he could have stopped everything for good, with one word against each of them.)
def widow : List Line := [(bob, out mallory, all), (carol, typed, all), (bob, typed, all)]
#guard after_ [alice, bob, carol, mallory] (widow ++ [(mallory, out bob, only []), (mallory, out carol, only [3])]) hers = ([alice, bob, carol], [])
-- They can sign a list without her too, as long as she is on it.
#guard after_ [alice, bob, carol, dave] (quarrel2 ++ [(bob, out dave, only []), (dave, out bob, only [])] ++ [bob, carol].map fun p => (p, these [alice, bob, carol], all)) hers = ([alice, bob, carol], [])
-- But two whom she leaves behind are as two equals (`Cannot.two_alone`).
#guard after_ [alice, bob, mallory] [(bob, out mallory, all), (bob, typed, all), (mallory, out bob, only [])] hers = ([alice], [bob, mallory])
-- And where it takes two, one whom she leaves behind can do nothing any more.
#guard after_ [alice, bob] [(bob, in_ dave, all)] { takes := 2, owner := some alice } = ([alice, bob], [])
-- **An offer is over when that person is put out** (`offer_over`). She had offered it to Mallory, puts him out, and lets him in again a year later. He manages as everybody else does. (At first he could have taken it then.)
#guard whose [alice, bob, mallory] [(alice, hand mallory, all), (alice, out mallory, all), (alice, in_ mallory, all), (mallory, hand mallory, all)] = [alice]
-- She had offered it to Bob years before. He takes it.
#guard whose [alice, bob, carol] [(alice, hand bob, all), (alice, in_ dave, all), (carol, typed, all), (bob, hand bob, all)] = [bob]
-- She was at sea, and had put Alice's friend Bob out before the others put out Carol. What they had confirmed without her comes after what she had said.
#guard after_ [alice, bob, carol, dave, eve] [(bob, out carol, only []), (dave, typed, all), (eve, typed, all), (alice, out bob, only [])] hers = ([alice, carol, dave, eve], [])
-- Both. It is hers, and it takes two of the others.
#guard after_ [alice, bob, carol, mallory] [(mallory, out bob, all)] { takes := 2, owner := some alice } = ([alice, bob, carol, mallory], []) && after_ [alice, bob, carol, mallory] [(alice, out mallory, all)] { takes := 2, owner := some alice } = ([alice, bob, carol], [])

/-! ## What becomes of what somebody did (`ending_keeps`, `thrown`, `thrown_out`) -/
/-- The lines, where some endings do not name what stands in these lines, though their maker had heard of it. -/
def without (rows : List Line) (gone : List (Nat × List Nat)) : List Said := (tell rows).map fun s => { s with leaves := (gone.filter (·.1 == s.name)).flatMap (·.2) }
/-- What becomes of the first so many lines: counts (1), does not (2), or nobody can say yet (0). -/
def becomes (a : List Said) (first : List Who) (k : Nat) (c : Choice := {}) : List Nat := (a.take k).map fun m => stays a first m c
def rolf := 10
def zoe := 11
-- **Rolf was paid for his ratings.** Alice has read all three. She lets the first stand, and the two others are gone. Or she lets all stand, or none.
def ratings : List Line := [(rolf, typed, all), (rolf, typed, all), (rolf, typed, all), (alice, out rolf, all)]
#guard becomes (tell ratings) [alice, bob, rolf] 3 = [1, 1, 1] && becomes (without ratings [(3, [1, 2])]) [alice, bob, rolf] 3 = [1, 2, 2] && becomes (without ratings [(3, [0, 1, 2])]) [alice, bob, rolf] 3 = [2, 2, 2]
-- Carol puts him out too, without having heard of Alice, and lets all stand. What Alice threw out is gone.
#guard becomes (without (ratings ++ [(carol, out rolf, only [2])]) [(3, [1, 2])]) [alice, bob, carol, rolf] 3 = [1, 2, 2]
-- **Mallory leaves a minute before he is thrown out**, and lets everything stand that he ever did. Bob knows that he is gone, and throws it out all the same. That can be a year later.
def slipped : List Line := [(mallory, typed, all), (mallory, typed, all), (mallory, out mallory, all), (bob, out mallory, all)]
#guard becomes (tell (slipped.take 3)) [alice, bob, mallory] 2 = [1, 1] && becomes (without slipped [(3, [0, 1])]) [alice, bob, mallory] 2 = [2, 2] && after_ [alice, bob, mallory] slipped = ([alice, bob], [])
-- Nothing that Bob says brings back what somebody else threw out.
#guard becomes (without (ratings ++ [(bob, out rolf, all)]) [(3, [1])]) [alice, bob, rolf] 3 = [1, 2, 1]
-- **Eve puts him out while he leaves**, and does not let stand what he did. Nobody can say which was first, he is out both ways, and what she says about what he did counts as if he had been there.
def crossing : List Line := [(mallory, typed, all), (mallory, out mallory, all), (eve, out mallory, only [0])]
#guard becomes (without crossing [(2, [0])]) [alice, eve, mallory] 1 = [2]
-- But if more than half have confirmed long ago that he left, and Eve, who was at sea, had not heard that he was gone, then her word changes nothing. Now she knows it, and says it again.
def sea : List Line := [(mallory, typed, all), (mallory, out mallory, all), (alice, typed, all), (bob, typed, all), (carol, typed, all), (eve, out mallory, only [0])]
#guard becomes (without sea [(5, [0])]) [alice, bob, carol, eve, mallory] 1 = [1] && becomes (without (sea ++ [(eve, out mallory, all)]) [(5, [0]), (6, [0])]) [alice, bob, carol, eve, mallory] 1 = [2]
-- Whoever is out, or never was there, throws out nothing.
#guard becomes (without (slipped.take 3 ++ [(nick, out mallory, all), (mallory, out mallory, all)]) [(3, [0, 1]), (4, [0, 1])]) [alice, bob, mallory] 2 = [1, 1]
-- **Zoe left years ago.** Alice and Bob quarrel, and end it by signing a list, on which she is not. What she did stays, and nobody had to think of it. Mallory was there until then, and what he did stays as far as those who sign let it.
def settled_ : List Line := [(zoe, typed, all), (mallory, typed, all), (zoe, out zoe, all), (alice, out bob, all), (bob, out alice, only [2])] ++ [alice, bob, carol].map fun p => (p, these [alice, bob, carol], all)
#guard after_ [alice, bob, carol, mallory, zoe] settled_ = ([alice, bob, carol], []) && becomes (without settled_ [(5, [0, 1]), (6, [0, 1]), (7, [0, 1])]) [alice, bob, carol, mallory, zoe] 2 = [1, 2]
-- **Where it takes two, something goes only if two let it go** (`one_keeps`). Alice and Bob put Rolf out. She lets the last two go, he the first two. So the second goes.
#guard becomes (without (ratings ++ [(bob, out rolf, all)]) [(3, [1, 2]), (4, [0, 1])]) [alice, bob, carol, rolf] 3 two = [1, 2, 1]
-- Alice wants Zoe out, and lets stand all that she did. Mallory is quick to agree, and names nothing. Zoe is out, and nothing is lost.
def agreed : List Line := [(zoe, typed, all), (zoe, typed, all), (alice, out zoe, all), (mallory, out zoe, all)]
#guard after_ [alice, bob, mallory, zoe] agreed two = ([alice, bob, mallory], []) && becomes (without agreed [(3, [0, 1])]) [alice, bob, mallory, zoe] 2 two = [1, 1]
-- Zoe has left in friendship. Mallory says years later that she is out, and that nothing stays. That is one word, and does nothing. If Bob says it too, it is gone.
def friend : List Line := [(zoe, typed, all), (zoe, out zoe, all), (mallory, out zoe, all)]
#guard becomes (without friend [(2, [0])]) [alice, bob, mallory, zoe] 1 two = [1] && becomes (without (friend ++ [(bob, out zoe, all)]) [(2, [0]), (3, [0])]) [alice, bob, mallory, zoe] 1 two = [2]
-- Alice had once wanted Zoe out, and nobody had answered. Then Zoe left. What Alice had said is no help to Mallory, because she did not know then that Zoe would go.
#guard becomes (without [(zoe, typed, all), (alice, out zoe, all), (zoe, out zoe, all), (mallory, out zoe, all)] [(1, [0]), (3, [0])]) [alice, bob, mallory, zoe] 1 two = [1]
-- Two and two have put out Alice and Carol. Four sign a list without Carol, and without Zoe, who has nothing to do with it. Mallory is the last to sign. What the three others name of Zoe's stays, also if he does not. If two do not name it, it goes.
def quarrel3 : List Line := [(zoe, typed, all), (alice, out carol, only [0]), (bob, out carol, only [1]), (carol, out alice, only [0]), (nick, out alice, only [3])] ++ [alice, bob, nick, mallory].map fun p => (p, these [alice, bob, mallory, nick], all)
#guard after_ [alice, bob, carol, mallory, nick, zoe] quarrel3 two = ([alice, bob, mallory, nick], []) && becomes (without quarrel3 [(8, [0])]) [alice, bob, carol, mallory, nick, zoe] 1 two = [1]
#guard becomes (without quarrel3 [(7, [0]), (8, [0])]) [alice, bob, carol, mallory, nick, zoe] 1 two = [2]
-- What Zoe did herself, and says once she has signed such a list without herself, is no way back. It takes two, only Alice and Zoe have signed that she is not on it, and nobody has seen what she later says is older (`unnamed_ends`).
def gives_way : List Line := [(alice, out zoe, only []), (bob, out zoe, only [0]), (zoe, out alice, only []), (nick, out alice, only [2])] ++ [alice, nick, zoe].map (fun p => (p, these [alice, bob, nick], all)) ++ [(zoe, typed, only [])]
#guard after_ [alice, bob, nick, zoe] gives_way two = ([alice, bob, nick], []) && (becomes (tell gives_way) [alice, bob, nick, zoe] 8 two)[7]? = some 2
-- What Zoe signs after she had heard of it counts in no case, and neither does what she says is older and nobody had seen.
#guard becomes (tell [(alice, out zoe, all), (mallory, out zoe, all), (zoe, typed, all), (zoe, typed, only [])]) [alice, bob, mallory, zoe] 4 two = [1, 1, 2, 2]
-- An owner's word is enough for that too.
#guard becomes (without friend [(2, [0])]) [alice, bob, mallory, zoe] 1 { takes := 2, owner := some mallory } = [2]
-- **Dave has no word in what stays of his own.** Alice, Bob and Carol have signed a list without him, each without having heard of the others, and do not name what he typed. As soon as somebody who has heard all three signs the same, the list holds.
-- That is Dave, and he names all that he ever did. It goes all the same.
def signed_ : List Line := [(dave, typed, all), (alice, out dave, only [0]), (dave, out alice, only [0])] ++ ([alice, bob, carol].map fun p => (p, these [alice, bob, carol], only [1, 2])) ++ [(dave, these [alice, bob, carol], all)]
#guard after_ [alice, bob, carol, dave] (signed_.take 6) = ([bob, carol], [alice, dave]) && after_ [alice, bob, carol, dave] signed_ = ([alice, bob, carol], [])
#guard becomes (without signed_ [(1, [0]), (3, [0]), (4, [0]), (5, [0])]) [alice, bob, carol, dave] 1 = [2] && becomes (without signed_ [(1, [0])]) [alice, bob, carol, dave] 1 = [1]
end Ecrdt.Equal.Runs
