import TableRight
/-! A page that is kept, and what an application is told when it changes.
    `Look` is what there is to show under one name, and `Change` is one thing that an application is told. `Shelf` is all that is asked of whatever keeps a
    page in order. Nothing here depends on what that order is, and nothing here knows how a look is worked out. That is in `Told`.
    `tell_right` proves that whoever had what was kept, and does what they are told, in order, has what is kept now. `tell_only` proves that nothing is
    told that did not change, and nothing twice. -/
namespace Ecrdt.Quick
namespace Told

/-! ## What there is to show, and changes to it -/

/-- What there is to show under one name: how the item looks, in which parts it is on view, what it shows, whom it is credited to, and how one's own act
    of this name was judged. Each list is in order, so that two looks that say the same are the same. If two acts of one's own shared a name, their
    verdicts would stand here together. -/
structure Look where
  cell : Cell := .unknown
  on : List Part := []
  shows : List Content := []
  credits : List Who := []
  mine : List Verdict := []
  deriving DecidableEq, Repr
/-- One thing that an application is told. -/
inductive Change where
  /-- This is what there is to show under this name now. -/
  | look (n : Name) (now : Look)
  /-- This item leaves the page of this part. -/
  | drop (p : Part) (n : Name)
  /-- This item comes on the page of this part, right after that one, or first. -/
  | put (p : Part) (n : Name) (after : Option Name)
  deriving DecidableEq, Repr
/-- What an application has: each page, and what there is to show under each name. -/
structure Screen where
  page : Part → List Name := fun _ => []
  look : Name → Look := fun _ => {}
/-- The page with `n` right after this one, or first. -/
def putAfter (n : Name) : Option Name → List Name → List Name
  | none, l => n :: l
  | some _, [] => [n]
  | some m, x :: l => if x = m then x :: n :: l else x :: putAfter n (some m) l
/-- What an application does when it is told something. It needs to know nothing about the order in which a page is kept. An item stands on a page once, so
    if it is put there again it moves. -/
def Change.on (a : Screen) : Change → Screen
  | .look n now => { a with look := fun m => if m = n then now else a.look m }
  | .drop p n => { a with page := fun q => if q = p then (a.page q).filter (· != n) else a.page q }
  | .put p n m => { a with page := fun q => if q = p then putAfter n m ((a.page q).filter (· != n)) else a.page q }

/-! ## A page that is kept -/

/-- All that is asked of whatever keeps a page in order. `up a b` says that `a` stands before `b`, and that may not change while things stand there. The
    library here keeps names in order of name. A real one keeps a page in order of place, and has to put something else here. No proof in this file would
    change. -/
structure Shelf where
  Page : Type
  up : Name → Name → Prop
  none : Page
  put : Page → Name → Page
  drop : Page → Name → Page
  list : Page → List Name
  /-- What stands right before this name, or would if it were there. Nothing if it comes first. -/
  prev : Page → Name → Option Name
  one_way : ∀ a b, up a b → ¬ up b a
  in_order : ∀ s, (list s).Pairwise up
  empty : list none = []
  mem_put : ∀ {s n m}, m ∈ list (put s n) ↔ m = n ∨ m ∈ list s
  mem_drop : ∀ {s n m}, m ∈ list (drop s n) ↔ m ≠ n ∧ m ∈ list s
  /-- Whatever stands before a name once it is there is what `prev` says. -/
  prev_put : ∀ {s n a b}, list (put s n) = a ++ n :: b → prev s n = a.getLast?

/-- What was told last: what there is to show under each name, and each page. A name that is not here has nothing to show. -/
structure Kept (S : Shelf) where
  looks : Std.HashMap Name Look := {}
  pages : Std.HashMap Part S.Page := {}
namespace Kept
variable {S : Shelf} (k : Kept S)
def look (n : Name) : Look := k.looks.getD n {}
def page (p : Part) : S.Page := k.pages.getD p S.none
/-- What an application has that was told everything. -/
def screen : Screen := ⟨fun p => S.list (k.page p), k.look⟩
/-! In what follows a pair is what is kept so far and what there is to tell so far. -/
/-- Of the names that are asked about, those under which there is something else to show now, and what. -/
def news (now : Name → Look) (asked : List Name) : List (Name × Look) :=
  asked.filterMap fun n => let l := now n; if l = k.look n then none else some (n, l)
def drop (n : Name) (s : Kept S × Array Change) (p : Part) : Kept S × Array Change :=
  let (k, out) := s
  ({ k with pages := inPlace k.pages S.none p (S.drop · n) }, out.push (.drop p n))
def put (n : Name) (s : Kept S × Array Change) (p : Part) : Kept S × Array Change :=
  let (k, out) := s
  let after := S.prev (k.page p) n
  ({ k with pages := inPlace k.pages S.none p (S.put · n) }, out.push (.put p n after))
/-- Writes down what there is to show under one name now, and adds what to tell about it. -/
def note (s : Kept S × Array Change) (new : Name × Look) : Kept S × Array Change :=
  let (k, out) := s
  let (n, now) := new
  let was := (k.look n).on
  (now.on.filter (!was.contains ·)).foldl (put n)
    ((was.filter (!now.on.contains ·)).foldl (drop n) ({ k with looks := k.looks.insert n now }, out.push (.look n now)))
/-- Goes through the news and says what to tell, in order. Where an item comes is said as the page stands when its turn comes, and not as it stood before. -/
def tell (news : List (Name × Look)) : Kept S × Array Change := news.foldl note (k, #[])
end Kept

/-! ### Whoever does what they are told has what the library has -/

/-- To put something after the last of the first part puts it between the two parts. -/
theorem putAfter_right {n : Name} : ∀ {a b : List Name}, (a ++ b).Nodup → putAfter n a.getLast? (a ++ b) = a ++ n :: b
  | [], _, _ => by simp [putAfter]
  | [x], b, _ => by simp [putAfter]
  | x :: y :: a, b, d => by
    have ih := putAfter_right (n := n) (a := y :: a) (b := b) (List.nodup_cons.mp d).2
    rw [List.getLast?_cons_cons]
    obtain ⟨m, e⟩ : ∃ m, (y :: a).getLast? = some m := ⟨_, List.getLast?_eq_some_getLast (by simp)⟩
    rw [e] at ih ⊢
    have ne : x ≠ m := fun q => (List.nodup_cons.mp d).1 (q ▸ List.mem_append_left _ (List.mem_of_getLast? e))
    show putAfter n (some m) (x :: (y :: a ++ b)) = _
    rw [putAfter, ite_eq_right ne, ih]; rfl
namespace Shelf
variable (S : Shelf)
theorem same {a b : List Name} (pa : a.Pairwise S.up) (pb : b.Pairwise S.up) (s : ∀ n, n ∈ a ↔ n ∈ b) : a = b := one_order S.one_way pa pb s
theorem nodup {l : List Name} (p : l.Pairwise S.up) : l.Nodup := p.imp fun {a b} u (e : a = b) => S.one_way a b u (by rw [e] at u ⊢; exact u)
theorem list_drop (s n) : S.list (S.drop s n) = (S.list s).filter (· != n) := S.same (S.in_order _) ((S.in_order _).filter _) fun m => by
  rw [S.mem_drop, List.mem_filter, bne_iff_ne, and_comm]
theorem list_put (s n) : S.list (S.put s n) = putAfter n (S.prev s n) ((S.list s).filter (· != n)) := by
  obtain ⟨a, b, e⟩ := List.append_of_mem (S.mem_put (s := s) (n := n).mpr (.inl rfl))
  have o := S.in_order (S.put s n)
  have d := S.nodup o
  rw [e] at o d
  have rest : (S.list s).filter (· != n) = a ++ b := by
    refine S.same ((S.in_order _).filter _) (o.sublist (List.Sublist.append_left (List.sublist_cons_self ..) _)) fun m => ?_
    have q := S.mem_put (s := s) (n := n) (m := m)
    have apart : m ∈ a ++ b → m ≠ n := fun h q => by simp only [List.nodup_append, List.nodup_cons] at d; grind
    rw [e] at q; rw [List.mem_filter, bne_iff_ne]
    simp only [List.mem_append, List.mem_cons] at q apart ⊢; grind
  rw [S.prev_put e, rest, e, putAfter_right (rest ▸ (S.nodup (S.in_order _)).filter _)]
/-- What stands before a name depends only on what is on the page. -/
theorem prev_same {s t : S.Page} (e : S.list s = S.list t) (n) : S.prev s n = S.prev t n := by
  obtain ⟨a, b, q⟩ := List.append_of_mem (S.mem_put (s := s) (n := n).mpr (.inl rfl))
  rw [S.prev_put q, S.prev_put (a := a) (b := b)]
  rw [← q]; exact S.same (S.in_order _) (S.in_order _) fun m => by rw [S.mem_put, S.mem_put, e]
end Shelf

namespace Kept
variable {S : Shelf}
/-- What is on a page there is what is said to be on view in that part. -/
def Agrees (k : Kept S) : Prop := ∀ p n, n ∈ S.list (k.page p) ↔ p ∈ (k.look n).on
theorem look_none (n) : ({} : Kept S).look n = {} := Std.HashMap.getD_empty
theorem page_none (p) : ({} : Kept S).page p = S.none := Std.HashMap.getD_empty
theorem screen_none : ({} : Kept S).screen = {} := by
  unfold screen; simp only [page_none, S.empty]; congr; exact funext look_none
theorem agrees_none : Agrees ({} : Kept S) := fun p n => by rw [page_none, look_none, S.empty]; simp
/-- `t` came from `s`, and what was added to tell does the same to a screen. -/
def Told (s t : Kept S × Array Change) : Prop := ∃ new : List Change, t.2.toList = s.2.toList ++ new ∧ new.foldl Change.on s.1.screen = t.1.screen
theorem Told.trans {r s t : Kept S × Array Change} (a : Told r s) (b : Told s t) : Told r t :=
  have ⟨x, ex, fx⟩ := a; have ⟨y, ey, fy⟩ := b; ⟨x ++ y, by rw [ey, ex, List.append_assoc], by rw [List.foldl_append, fx, fy]⟩
theorem Told.all {α} {f : Kept S × Array Change → α → Kept S × Array Change} (one : ∀ s a, Told s (f s a)) : ∀ (l : List α) s, Told s (l.foldl f s)
  | [], s => ⟨[], by simp, rfl⟩
  | a :: l, s => (one s a).trans (Told.all one l (f s a))
theorem screen_eq {k k' : Kept S} (page : ∀ p, S.list (k.page p) = S.list (k'.page p)) (look : k.look = k'.look) : k.screen = k'.screen := by
  unfold screen; rw [look, funext page]
theorem page_change (k : Kept S) (p q : Part) (f) : ({ k with pages := inPlace k.pages S.none p f } : Kept S).page q = if q = p then f (k.page p) else k.page q := by
  unfold page; rw [getD_inPlace]
  by_cases e : q = p
  · rw [ite_eq_left e, ite_eq_left (beq_iff_eq.mpr e.symm)]
  · rw [ite_eq_right e, ite_eq_right fun q => e (beq_iff_eq.mp q).symm]
theorem look_insert (k : Kept S) (n m : Name) (x : Look) : ({ k with looks := k.looks.insert n x } : Kept S).look m = if m = n then x else k.look m := by
  unfold look; rw [Std.HashMap.getD_insert]
  by_cases e : m = n
  · rw [ite_eq_left e, ite_eq_left (beq_iff_eq.mpr e.symm)]
  · rw [ite_eq_right e, ite_eq_right fun q => e (beq_iff_eq.mp q).symm]
theorem told_drop (n) (s : Kept S × Array Change) (p) : Told s (drop n s p) := by
  refine ⟨[.drop p n], by simp [drop], congrArg (Screen.mk · s.1.look) (funext fun q => ?_)⟩
  show _ = S.list (Kept.page _ q)
  rw [drop, page_change]; split
  · rename_i e; rw [e, S.list_drop]; rfl
  · rfl
theorem told_put (n) (s : Kept S × Array Change) (p) : Told s (put n s p) := by
  refine ⟨[.put p n (S.prev (s.1.page p) n)], by simp [put], congrArg (Screen.mk · s.1.look) (funext fun q => ?_)⟩
  show _ = S.list (Kept.page _ q)
  rw [put, page_change]; split
  · rename_i e; rw [e, S.list_put]; rfl
  · rfl
theorem told_note (s : Kept S × Array Change) (new) : Told s (note s new) := by
  unfold note; dsimp only
  refine Told.trans (Told.trans ?_ (Told.all (told_drop _) _ _)) (Told.all (told_put _) _ _)
  exact ⟨[.look new.1 new.2], by simp, congrArg (Screen.mk fun p => S.list (s.1.page p)) (funext fun m => (look_insert ..).symm)⟩
/-- **Whoever had what the library showed, and does what they are told, in order, has what it shows now.** -/
theorem tell_right (k : Kept S) (news) : (k.tell news).2.toList.foldl Change.on k.screen = (k.tell news).1.screen := by
  obtain ⟨new, e, f⟩ := Told.all told_note news (k, #[])
  have e : (k.tell news).2.toList = new := e.trans (List.nil_append _)
  rw [e]; exact f
/-- What is told depends only on what an application has that was told everything, and on the news. -/
theorem tell_same {k k' : Kept S} (e : k.screen = k'.screen) (news) : (k.tell news).2 = (k'.tell news).2 := by
  let Alike (s t : Kept S × Array Change) := s.1.screen = t.1.screen ∧ s.2 = t.2
  have go : ∀ {s s' t t'}, Alike s s' → Told s t → Told s' t' → t.2 = t'.2 → Alike t t' := fun {s s' t t'} a ⟨x, ex, fx⟩ ⟨y, ey, fy⟩ o => by
    have : x = y := by rw [o, ey, a.2] at ex; exact (List.append_cancel_left ex).symm
    exact ⟨by rw [← fx, ← fy, a.1, this], o⟩
  have page : ∀ {s s'}, Alike s s' → ∀ p, S.list (s.1.page p) = S.list (s'.1.page p) := fun a p => congrFun (congrArg Screen.page a.1) p
  refine (List.foldl_rel (r := Alike) (a := (k, #[])) (b := (k', #[])) ⟨e, rfl⟩ fun new _ s s' a => ?_).2
  have look : s.1.look = s'.1.look := congrArg Screen.look a.1
  unfold note; dsimp only; rw [look]
  refine List.foldl_rel (r := Alike) (List.foldl_rel (r := Alike) ⟨?_, by rw [a.2]⟩ fun p _ s s' a => ?_) fun p _ s s' a => ?_
  · exact screen_eq (fun p => page a p) (funext fun m => by rw [look_insert, look_insert, look])
  · exact go a (told_drop ..) (told_drop ..) (by simp only [drop, a.2])
  · exact go a (told_put ..) (told_put ..) (by simp only [put, a.2, S.prev_same (page a p)])

/-! ### Nothing is told that did not change, and nothing twice -/

/-- What a change is about: a look, an item that leaves a page, or one that comes on it. -/
def what : Change → Nat × Part × Name
  | .look n _ => (0, 0, n) | .drop p n => (1, p, n) | .put p n _ => (2, p, n)
/-- What comes of leaving these pages, and below of coming on these. -/
theorem drops (n : Name) : ∀ (ps : List Part) (s : Kept S × Array Change), let r := ps.foldl (drop n) s
    r.1.look = s.1.look ∧ (∀ p m, m ∈ S.list (r.1.page p) ↔ m ∈ S.list (s.1.page p) ∧ ¬ (m = n ∧ p ∈ ps)) ∧ r.2.toList = s.2.toList ++ ps.map (.drop · n)
  | [], s => by simp
  | q :: ps, s => by
    have ih := drops n ps (drop n s q)
    refine ⟨ih.1, fun p m => ?_, ih.2.2.trans (by simp [drop])⟩
    rw [List.foldl_cons, ih.2.1, drop, page_change]
    by_cases e : p = q
    · rw [ite_eq_left e, S.mem_drop, e]; simp; grind
    · rw [ite_eq_right e]; simp [e]
theorem puts (n : Name) : ∀ (ps : List Part) (s : Kept S × Array Change), let r := ps.foldl (put n) s
    r.1.look = s.1.look ∧ (∀ p m, m ∈ S.list (r.1.page p) ↔ m ∈ S.list (s.1.page p) ∨ m = n ∧ p ∈ ps) ∧
      ∃ new, r.2.toList = s.2.toList ++ new ∧ new.map what = ps.map (2, ·, n) ∧ ∀ c ∈ new, ∃ p a, c = .put p n a
  | [], s => by simp
  | q :: ps, s => by
    have ih := puts n ps (put n s q)
    obtain ⟨new, a, b, c⟩ := ih.2.2
    refine ⟨ih.1, fun p m => ?_, .put q n (S.prev (s.1.page q) n) :: new, a.trans (by simp [put]), by simp [b, what], fun x m => ?_⟩
    · rw [List.foldl_cons, ih.2.1, put, page_change]
      by_cases e : p = q
      · rw [ite_eq_left e, S.mem_put, e]; simp; grind
      · rw [ite_eq_right e]; simp [e]
    · exact (List.mem_cons.mp m).elim (fun e => ⟨_, _, e⟩) (c x)
/-- What is told about one name: how it looks, and the pages that it leaves and comes on. -/
theorem note_adds (s : Kept S × Array Change) (n : Name) (now : Look) (old : Agrees s.1) : let r := note s (n, now)
    Agrees r.1 ∧ (∀ m, r.1.look m = if m = n then now else s.1.look m) ∧ ∃ new, r.2.toList = s.2.toList ++ new ∧
      new.map what = (0, 0, n) :: (((s.1.look n).on.filter (!now.on.contains ·)).map (1, ·, n) ++ (now.on.filter (!(s.1.look n).on.contains ·)).map (2, ·, n)) ∧
      ∀ m x, .look m x ∈ new → x = now := by
  obtain ⟨k, out⟩ := s
  unfold note; dsimp only
  generalize e : ({ k with looks := k.looks.insert n now }, out.push (.look n now)) = s₀
  have looks : ∀ m, s₀.1.look m = if m = n then now else k.look m := fun m => by rw [← e]; exact look_insert ..
  have pages : s₀.1.page = k.page := by rw [← e]; rfl
  have told : s₀.2.toList = out.toList ++ [.look n now] := by rw [← e]; simp
  have d := drops n ((k.look n).on.filter (!now.on.contains ·)) s₀
  generalize ((k.look n).on.filter (!now.on.contains ·)).foldl (drop n) s₀ = s₁ at d
  have u := puts n (now.on.filter (!(k.look n).on.contains ·)) s₁
  generalize (now.on.filter (!(k.look n).on.contains ·)).foldl (put n) s₁ = s₂ at u
  have look : ∀ m, s₂.1.look m = if m = n then now else k.look m := fun m => by rw [u.1, d.1, looks]
  obtain ⟨new, a, b, c⟩ := u.2.2
  refine ⟨fun p m => ?_, look, .look n now :: (((k.look n).on.filter (!now.on.contains ·)).map (.drop · n) ++ new), by rw [a, d.2.2, told]; simp, ?_,
    fun m x q => ?_⟩
  · rw [u.2.1, d.2.1, pages, old p m, look]
    by_cases e : m = n
    · subst e; simp; grind
    · simp [e]
  · simp only [List.map_cons, List.map_append, b, List.map_map]; rfl
  · simp only [List.mem_cons, List.mem_append, List.mem_map, Change.look.injEq] at q
    rcases q with q | ⟨_, _, q⟩ | q
    · exact q.2
    · cases q
    · obtain ⟨_, _, q⟩ := c _ q; cases q
/-- Something about one name is told only if it is so: there is something else to show, or the item leaves that page, or it comes on it. -/
def Changed (a b : Screen) : Change → Prop
  | .look n now => now = b.look n ∧ now ≠ a.look n
  | .drop p n => n ∈ a.page p ∧ n ∉ b.page p
  | .put p n _ => n ∉ a.page p ∧ n ∈ b.page p
/-- Afterwards everything that was new is written down and the rest stands as it stood. And nothing is told but what changed, and nothing twice. -/
theorem tell_only (k : Kept S) (old : Agrees k) (news : List (Name × Look)) (once : (news.map (·.1)).Nodup)
    (new : ∀ q ∈ news, q.2 ≠ k.look q.1 ∧ q.2.on.Nodup) (was : ∀ n, (k.look n).on.Nodup) : let r := k.tell news
    Agrees r.1 ∧ (∀ n x, (n, x) ∈ news → r.1.look n = x) ∧ (∀ n, n ∉ news.map (·.1) → r.1.look n = k.look n) ∧
      (r.2.toList.map what).Nodup ∧ ∀ c ∈ r.2, Changed k.screen r.1.screen c := by
  -- The same from any point on: each name is as it was in `k` until its turn comes, and then what is told about it is what `note_adds` says.
  suffices main : ∀ (l : List (Name × Look)) (s : Kept S × Array Change), (l.map (·.1)).Nodup → Agrees s.1 →
      (∀ q ∈ l, s.1.look q.1 = k.look q.1 ∧ q.2 ≠ k.look q.1 ∧ q.2.on.Nodup) →
      let r := l.foldl note s
      Agrees r.1 ∧ (∀ n x, (n, x) ∈ l → r.1.look n = x) ∧ (∀ n, n ∉ l.map (·.1) → r.1.look n = s.1.look n) ∧
        ∃ new, r.2.toList = s.2.toList ++ new ∧ (new.map what).Nodup ∧ ∀ c ∈ new, (what c).2.2 ∈ l.map (·.1) ∧ match c with
          | .look n now => (n, now) ∈ l
          | .drop p n => p ∈ (k.look n).on ∧ ∃ x, (n, x) ∈ l ∧ p ∉ x.on
          | .put p n _ => p ∉ (k.look n).on ∧ ∃ x, (n, x) ∈ l ∧ p ∈ x.on by
    obtain ⟨agrees, now, rest, new', e, nodup, each⟩ := main news (k, #[]) once old fun q m => ⟨rfl, new q m⟩
    have e : (k.tell news).2.toList = new' := e.trans (List.nil_append _)
    refine ⟨agrees, now, rest, e ▸ nodup, fun c m => ?_⟩
    have := each c (e ▸ Array.mem_toList_iff.mpr m)
    cases c with
    | look n x => exact ⟨(now n x this.2).symm, (new _ this.2).1⟩
    | drop p n =>
      obtain ⟨_, a, x, m, b⟩ := this
      exact ⟨(old p n).mpr a, fun q => b (now n x m ▸ (agrees p n).mp q)⟩
    | put p n =>
      obtain ⟨_, a, x, m, b⟩ := this
      exact ⟨fun q => a ((old p n).mp q), (agrees p n).mpr (now n x m ▸ b)⟩
  intro l
  induction l with
  | nil => intro s _ ag _; exact ⟨ag, by simp, by simp, [], by simp, by simp, by simp⟩
  | cons q l ih =>
    intro s d ag each
    obtain ⟨n, now⟩ := q
    rw [List.map_cons, List.nodup_cons] at d
    have mine := each _ List.mem_cons_self
    dsimp only at mine d
    obtain ⟨ag₁, look₁, new₁, e₁, w₁, x₁⟩ := note_adds s n now ag
    have other : ∀ q ∈ l, q.1 ≠ n := fun q m e => d.1 (e ▸ List.mem_map_of_mem m)
    obtain ⟨ag₂, now₂, rest₂, new₂, e₂, d₂, each₂⟩ := ih (note s (n, now)) d.2 ag₁ fun q m => by
      rw [look₁, ite_eq_right (other q m)]; exact each q (List.mem_cons_of_mem _ m)
    have about : ∀ c ∈ new₁, (what c).2.2 = n := fun c m => by
      have := w₁ ▸ List.mem_map_of_mem (f := what) m
      simp only [List.mem_cons, List.mem_append, List.mem_map] at this
      rcases this with e | ⟨_, _, e⟩ | ⟨_, _, e⟩ <;> first | rw [e] | rw [← e]
    refine ⟨ag₂, fun m x h => ?_, fun m no => ?_, new₁ ++ new₂, by rw [List.foldl_cons, e₂, e₁, List.append_assoc], ?_, fun c m => ?_⟩
    · rcases List.mem_cons.mp h with h | h
      · cases h; rw [List.foldl_cons, rest₂ n d.1, look₁, ite_eq_left rfl]
      · exact now₂ m x h
    · rw [List.map_cons, List.mem_cons, not_or] at no
      rw [List.foldl_cons, rest₂ m no.2, look₁, ite_eq_right no.1]
    · rw [List.map_append, List.nodup_append]
      refine ⟨?_, d₂, fun a ma b mb e => ?_⟩
      · rw [w₁, mine.1, List.nodup_cons, List.nodup_append]
        have one : ∀ (i : Nat) {l : List Part}, l.Nodup → (l.map (i, ·, n)).Nodup := fun i l d =>
          List.pairwise_map.mpr (d.imp fun ne e => ne (Prod.mk.inj (Prod.mk.inj e).2).1)
        refine ⟨by simp, one 1 ((was n).filter _), one 2 (mine.2.2.filter _), fun a ma b mb e => ?_⟩
        simp only [List.mem_map] at ma mb; grind
      · obtain ⟨c, mc, rfl⟩ := List.mem_map.mp ma
        obtain ⟨c', mc', rfl⟩ := List.mem_map.mp mb
        exact d.1 (about c mc ▸ e ▸ (each₂ c' mc').1)
    · rcases List.mem_append.mp m with m | m
      · refine ⟨by rw [about c m]; exact List.mem_cons_self, ?_⟩
        have w := w₁ ▸ List.mem_map_of_mem (f := what) m
        have a := about c m
        rw [mine.1] at w
        cases c with
        | look m' x => cases a; exact List.mem_cons.mpr (.inl (by rw [x₁ _ _ m]; rfl))
        | drop p m' => cases a; simp [what] at w; exact ⟨w.1, now, List.mem_cons_self, w.2⟩
        | put p m' => cases a; simp [what] at w; exact ⟨w.2, now, List.mem_cons_self, w.1⟩
      · have := each₂ c m
        refine ⟨List.mem_cons_of_mem _ this.1, ?_⟩
        cases c with
        | look => exact List.mem_cons_of_mem _ this.2
        | drop | put => obtain ⟨_, a, x, m, b⟩ := this; exact ⟨a, x, List.mem_cons_of_mem _ m, b⟩
end Kept
end Told
end Ecrdt.Quick
