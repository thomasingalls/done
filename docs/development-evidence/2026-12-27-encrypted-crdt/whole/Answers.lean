import Spec
/-! **Changing an answer.** Many mistakes sit in one answer: a page in the wrong order, a removal shown as done. `Library.re` changes answers and leaves everything else of a library alone. Whatever line does not ask for that
    answer cannot notice. So what is said of such a mistake is said **of whatever library makes it**. -/
namespace Ecrdt.One

/-- What a library answers, apart from what it holds, what it writes and sends, and the copy for its owner. -/
structure Answers (S : Type) where
  verdict : S → Record → Verdict
  final : S → Record → Bool
  fate : S → Id → Fate
  gap : S → Part → Name → Bool
  clashes : S → Name → Name → Bool
  look : S → Who → Part → Id → Look
  shows : S → Who → Part → Id → Nat → Words
  page : S → Who → Part → Option Id → List Id
  where_ : S → Who → Part → Id → Option Spot
  field : S → Who → Part → Id → Lock → List Id
  marked : S → Who → Part → Id → Id → Bool
  view : S → Who → Part → Id → View
  credits : S → Part → Id → Option (Who × Option Nat × Option Who)
  before : S → Who → Name → Option Id → List Id
  title : S → Who → Part → Id → Words
  lacks : S → Part → Id → Who → Bool
  standing : S → Part → Standing
  puzzled : S → Part → Bool
  shut : S → List (Device × List Name)
  opens : S → Message → Bool
  may : S → Who → Part → Right → Bool
  open_ : S → Who → Part → Right → Bool
  sealsTo : S → Part → Device → Who → Bool
  everRead : S → Id → Who → Bool
  unconfirmed : S → Name → List Who
  room : S → Who → Part → Nat
  tells : S → List Notice
  changes : S → Who → List Change
  log : S → Name → List Log
  drafts : S → List (Nat × Content)
  gives : S → Who → List Fact
  export_ : S → List (Id × List Words)
  compares : S → Who → Fact → Bool
  held : S → Id → List Name
  wire : Message → Sight
def Library.answers (L : Library) : Answers L.State := ⟨
  L.verdict, L.final, L.fate, L.gap, L.clashes, L.look, L.shows, L.page, L.where_, L.field, L.marked, L.view, L.credits, L.before, L.title, L.lacks, L.standing, L.puzzled, L.shut,
  L.opens, L.may, L.open_, L.sealsTo, L.everRead, L.unconfirmed, L.room, L.tells, L.changes, L.log, L.drafts, L.gives, L.export_, L.compares, L.held, L.wire⟩
/-- The same library with these answers. -/
def Library.re (L : Library) (A : Answers L.State) : Library := { L with
  verdict := A.verdict, final := A.final, fate := A.fate, gap := A.gap, clashes := A.clashes, look := A.look, shows := A.shows, page := A.page, where_ := A.where_,
  field := A.field, marked := A.marked, view := A.view, credits := A.credits, before := A.before, title := A.title, lacks := A.lacks, standing := A.standing, puzzled := A.puzzled,
  shut := A.shut, opens := A.opens, may := A.may, open_ := A.open_, sealsTo := A.sealsTo, everRead := A.everRead, unconfirmed := A.unconfirmed, room := A.room, tells := A.tells,
  changes := A.changes, log := A.log, drafts := A.drafts, gives := A.gives, export_ := A.export_, compares := A.compares, held := A.held, wire := A.wire }
theorem re_run (L : Library) (A : Answers L.State) (me : Owner) (l : List Event) : (L.re A).run me l = L.run me l := rfl
theorem re_answers (L : Library) : L.re L.answers = L := rfl
end Ecrdt.One
