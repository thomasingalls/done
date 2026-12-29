import Raising
/-! **Who can undo what somebody else decided, where the first place changes hands** (RIGHTS-12, RIGHTS-13, RIGHTS-39). The three lines of `RanksMeet`, said for the line of those who stood first. What is asked of a word is how high it comes from (`lvl`): from the first place now, from that place before, or from a seat below.

    They speak of evidence that changes nothing about who stands first (`line` is the same). What changes that is in `Standing1` and `Standing2`. -/
namespace Ecrdt.One
open Ranks (places height seat gives past known target aboutRight more)
namespace Placed
variable {S : Succession} {g : Grouping} {T U : Record → Prop}

/-- `d` ended this right of `w`, no other ending took its place, it comes from above every seat that they were given and from above every place in which they stood, and nobody who may has set it aside. -/
def StaysOut (S : Succession) (g : Grouping) (ok : Record → Prop) (w : Who) (k : Right) (d : Record) : Prop := Ending S g ok w k d ∧ (∀ r, ok r → About g r w k → gives r = true → lvl S d < top S r ∧ ¬ Lifts S r d) ∧
  (∀ m, S.at_ w = some m → lvl S d < m) ∧ ∀ r m, r.who = w → S.of_ r = some m → lvl S d < m
/-- `s` cannot set `d` aside: it comes from no higher up and is not by the same person, or had not heard of it. Or it is a permission for this that does not name it, for a seat below. -/
def Weak (S : Succession) (g : Grouping) (w : Who) (k : Right) (d s : Record) : Prop := lvl S d ≤ lvl S s ∧ (s.who ≠ d.who ∨ d.name ∉ s.heard) ∨ About g s w k ∧ gives s = true ∧ d.name ∉ s.heard ∧ lvl S d < top S s
/-- **An ending that nobody who may has set aside goes on keeping somebody out**, whatever is said by others from no higher up, and by whoever does not name it. -/
theorem stays_out (G : S.Good) {w k d} (out : StaysOut S g (Counts S g T) w k d) (more : ∀ s, T s → U s) (new : ∀ s, U s → ¬ T s → aboutRight s = true → Weak S g w k d s) (n : Option Record) (own : ∀ c, n = some c → c.who = w ∧ c.name ∉ known d ∧ ¬ S.fixed c)
    {x} (ex : g.of x = some k) : ¬ Has S g U w n x := by
  obtain ⟨en, all, a1, a2⟩ := out
  -- Words from above whoever made `d`, and other words of theirs, count as they did.
  have same : ∀ q, (U q ↔ T q) → lvl S q ≤ lvl S d ∧ (q.who = d.who ∨ lvl S q < lvl S d) → (Counts S g U q ↔ Counts S g T q) := by
    refine byHeight (S := S) fun q ih tq hi => ?_
    rw [counts_iff G, counts_iff G, tq]
    refine and_congr_right fun _ => ?_
    have lower_ : ∀ y, lvl S y < lvl S q → (∀ j, About g y q.who j → j = .manage → ¬ (q.who = w ∧ k = .manage)) → (∃ j, About g y q.who j ∧ j = .manage) → (Counts S g U y ↔ Counts S g T y) := fun y lt me ⟨j, ab, ej⟩ => by
      refine ih y lt ⟨fun uy => Classical.byContradiction fun ny => ?_, more y⟩ ⟨by omega, .inr (by omega)⟩
      rcases new y uy ny (Ranks.target_right ab.1) with z | z
      · omega
      · exact me j ab ej ⟨(ab.one z.1).1, (ab.one z.1).2.symm.trans ej⟩
    by_cases me : q.who = w ∧ k = .manage
    · -- Somebody whom `d` reaches does not speak from up there.
      obtain ⟨e, rfl⟩ := me
      refine iff_of_false ?_ ?_
      · rintro (⟨m, em, _⟩ | ⟨a, st, wi⟩)
        · have := a2 q m e em; have := lvl_from G em; omega
        · rw [e] at st
          have lo := lower G st.2.1 st.2.2.1
          have : lvl S d < top S a := by
            by_cases ta : T a
            · by_cases le : lvl S a < lvl S d
              · exact (all a ((ih a (Nat.lt_of_lt_of_le lo wi.1) ⟨fun _ => ta, more a⟩ ⟨Nat.le_of_lt le, .inr le⟩).mp st.1) st.2.1 st.2.2.1).1
              · omega
            · rcases new a st.1.here ta (Ranks.target_right st.2.1.1) with z | z
              · omega
              · exact z.2.2.2
          have := wi.1; omega
      · rintro (⟨m, em, _⟩ | ⟨a, st, wi⟩)
        · have := a2 q m e em; have := lvl_from G em; omega
        · rw [e] at st; have := (all a st.1 st.2.1 st.2.2.1).1; have := wi.1; omega
    · refine or_congr (keeps_own G fun y lt j ej ab => ?_) (exists_congr fun a => and_congr_left fun wi => stands_same G fun y lt ab => ?_)
      · cases ej; exact lower_ y lt (fun _ _ _ => me) ⟨_, ab, rfl⟩
      · exact lower_ y (Nat.lt_of_lt_of_le lt wi.1) (fun _ _ _ => me) ⟨_, ab, rfl⟩
  have old : ∀ q, Counts S g U q → About g q w k → d.name ∈ q.heard → lvl S q ≤ lvl S d ∧ (q.who = d.who ∨ lvl S q < lvl S d) → Counts S g T q := fun q c ab hq hi => by
    refine (same q ⟨fun uq => Classical.byContradiction fun nq => ?_, more q⟩ hi).mp c
    rcases new q uq nq (Ranks.target_right ab.1) with z | z
    · exact hi.2.elim (fun e => z.2.elim (fun n => n e) fun n => n hq) fun _ => by omega
    · exact z.2.2.1 hq
  have low : ∀ q, Counts S g U q → About g q w k → gives q = true → lvl S d < top S q := fun q c ab al => by
    have lo := lower G ab al
    by_cases tq : T q
    · by_cases le : lvl S q < lvl S d
      · exact (all q ((same q ⟨fun _ => tq, more q⟩ ⟨Nat.le_of_lt le, .inr le⟩).mp c) ab al).1
      · omega
    · rcases new q c.here tq (Ranks.target_right ab.1) with z | z
      · omega
      · exact z.2.2.2
  have en' : Ending S g (Counts S g U) w k d := ⟨(same d ⟨fun _ => en.1.here, more d⟩ ⟨Nat.le_refl _, .inl rfl⟩).mpr en.1, en.2.1, en.2.2.1, fun c hc abc alc ov => en.2.2.2 c (old c hc abc ov.1 ov.2) abc alc ov⟩
  rintro (⟨m, em, f | listed⟩ | ⟨j, e, r, ⟨hr, ab, al, _, b, tb, listed⟩, _⟩)
  · obtain ⟨c, hc, f⟩ := f; exact (own c hc).2.2 f
  · have lt : lvl S d < m := by cases n with
      | none => exact a1 m em
      | some c => exact a2 c m (own c rfl).1 em
    obtain ⟨c, hc, i⟩ := listed k d ex en' lt; exact (own c hc).2.1 i
  rw [ex] at e; cases e
  have none_ : ∀ q, Counts S g U q → About g q w k → gives q = true → ¬ Lifts S q d := fun q c ab al o => (all q (old q c ab o.1 o.2) ab al).2 o
  obtain ⟨c, hc, m⟩ := listed d en' ⟨low r hr ab al, fun ⟨_, o⟩ => o.elim (none_ r hr ab al) (tb.elim (fun e => e ▸ none_ r hr ab al) fun ⟨_, cb, go⟩ => none_ b cb (go.about ab) go.2.2.1)⟩
  exact (own c hc).2.1 m
variable {F : Founding} {h : List Fact}
/-- **Nobody gives back a right that somebody else ended, unless they stand above whoever did, or made that ending themselves and name it** (RIGHTS-12, RIGHTS-13, RIGHTS-39). That holds for one more word and for any number of them, for old permissions that arrive late, and for permissions whose makers had not heard of the ending. So an ending prevails over whoever had not heard of it. And of
    what that person did nothing comes back that the ending does not honour. **Of two such endings made apart only what both honour counts**, because this says so of each.
    `more` may hold anything but words that change who stands first. -/
def RIGHTS_39_line (F : Founding) (g : Grouping) (a : Deciding) : Prop := ∀ h more p w x k d, g.of x = some k → line F (more ++ h) p = line F h p → StaysOut (line F h p) g (Counts (line F h p) g (At h p)) w k d →
  (∀ s, Here more s → s.part = p → aboutRight s = true → Weak (line F h p) g w k d s) → ¬ a.now (more ++ h) w p x ∧ ∀ r, r.who = w → r.part = p → r.name ∉ known d → ¬ Fixed F h r → ¬ a.may (more ++ h) r x
theorem rights_39_line (F : Founding) (g : Grouping) : RIGHTS_39_line F g (placed F g) := by
  intro h more p w x k d ex same so q
  have xs : x ≠ .settle := fun e => by subst e; rw [g.settle] at ex; cases ex
  have out := fun n own => stays_out (U := At (more ++ h) p) (line_good h p) so (fun s a => ⟨⟨List.mem_append_right _ a.1.1, a.1.2⟩, a.2⟩) (fun s a n r => q s (at_later a n).1 a.2 r) n own ex
  have fin : ∀ n, (∀ c, n = some c → c.who = w ∧ c.name ∉ known d ∧ ¬ Fixed F h c) → ¬ HasR F g (more ++ h) p w n x := fun n own z => by
    rcases z with ⟨e, _⟩ | ⟨_, z⟩
    · exact xs e
    · rw [same] at z; exact out n own z
  exact ⟨fin none none_some, fun r e1 e2 nk nf => by subst e1 e2; exact fin (some r) fun _ e => by cases e; exact ⟨rfl, nk, nf⟩⟩
/-- **And nobody takes anything from somebody who stands as high as they do** (RIGHTS-13), neither by a word about them nor by one about whoever let them in. Whoever stands in the first place now loses nothing by anybody's word: not by that of whoever stood there before, and not by that of all others together. -/
def RIGHTS_13_line (F : Founding) (g : Grouping) (a : Deciding) : Prop := ∀ h s, let p := s.part; let L := line F h p; line F (.record s :: h) p = L →
  (∀ w x n, (∀ c, n = some c → c.who = w ∧ c.part = p) → x ≠ .settle → ((∃ m, from_ L w n = some m ∧ m ≤ lvl L s ∧ Keeps L g (Counts L g (At h p)) w (g.of x) n) ∨ ∃ k b, g.of x = some k ∧ Stands L g (Counts L g (At h p)) w k n b ∧ (x = .recall → past b = true) ∧ top L b ≤ lvl L s) →
    match n with | none => a.now (.record s :: h) w p x | some r => a.may (.record s :: h) r x) ∧
  ∀ w x, a.owner h p (some w) → x ≠ .settle → a.now (.record s :: h) w p x
theorem rights_13_line (F : Founding) (g : Grouping) : RIGHTS_13_line F g (placed F g) := by
  intro h s p L same
  have G : L.Good := line_good h p
  have fin : ∀ w x n, x ≠ .settle → ((∃ m, from_ L w n = some m ∧ m ≤ lvl L s ∧ Keeps L g (Counts L g (At h p)) w (g.of x) n) ∨ ∃ k b, g.of x = some k ∧ Stands L g (Counts L g (At h p)) w k n b ∧ (x = .recall → past b = true) ∧ top L b ≤ lvl L s) → HasR F g (.record s :: h) p w n x := fun w x n xs z => by
    refine .inr ⟨xs, ?_⟩
    rw [same]
    by_cases d : s.doc = home
    · rw [show At (.record s :: h) p = more s (At h p) from at_here d]
      refine z.imp (fun ⟨m, em, le, k⟩ => keeps_near (fun m' em' _ _ q l _ => ?_) k) fun ⟨k, b, e, st, pa, le⟩ => ⟨k, e, b, (above_stands G le).mpr st, pa⟩
      rw [em] at em'; cases em'
      exact (above_stays G q (fun e => by subst e; omega) (by omega)).symm
    · rw [show At (.record s :: h) p = At h p from at_other fun c => d c.1]
      exact z.imp (fun ⟨_, _, _, k⟩ => k) fun ⟨k, b, e, st, pa, _⟩ => ⟨k, e, b, st, pa⟩
  refine ⟨fun w x n own xs z => ?_, fun w x ⟨t, e0, ew⟩ xs => ?_⟩
  · cases n with
    | none => exact fin w x none xs z
    | some r => have ⟨e1, e2⟩ := own r rfl; have := fin w x (some r) xs z; rw [← e1, ← e2] at this; exact this
  · obtain ⟨t0, a, at0, _⟩ := now_first (F := F) h p
    rw [e0] at a; cases a; cases ew
    exact fin _ x none xs (.inl ⟨0, at0, Nat.zero_le _, 0, at0, .inr fun _ d _ _ l => absurd l (Nat.not_lt_zero _)⟩)
/-- **One permission more takes nothing from anybody**, unless an ending begins to count by it (RIGHTS-39: permissions add up). -/
theorem grows (G : S.Good) (more : ∀ r, T r → U r) (still : ∀ d, Counts S g U d → gives d = false → Counts S g T d) {w n x} (y : Has S g T w n x) : Has S g U w n x := by
  have step : ∀ {w k n a}, (∀ q, lvl S q < top S a → Counts S g T q → Counts S g U q) → Stands S g (Counts S g T) w k n a → Stands S g (Counts S g U) w k n a := fun up ⟨ha, ab, al, cv, b, tb, all⟩ =>
    ⟨up _ (lower G ab al) ha, ab, al, cv, b, through_up G ab (fun q l _ => up q l) tb, fun d hd en => all d ⟨still d hd.1 hd.2.2.1, hd.2.1, hd.2.2.1, fun c hc abc alc ov =>
      hd.2.2.2 c (up c (Nat.lt_of_le_of_lt ov.2.1 en.1) hc) abc alc ov⟩ en⟩
  have keep : ∀ {w k n}, (∀ m, from_ S w n = some m → ∀ q, lvl S q < m → Counts S g T q → Counts S g U q) → Keeps S g (Counts S g T) w k n → Keeps S g (Counts S g U) w k n := fun up ⟨m, e, z⟩ =>
    ⟨m, e, z.imp id fun all j d ej hd l => all j d ej ⟨still d hd.1 hd.2.2.1, hd.2.1, hd.2.2.1, fun c hc abc alc ov => hd.2.2.2 c (up m e c (Nat.lt_of_le_of_lt ov.2.1 l) hc) abc alc ov⟩ l⟩
  have up : ∀ q, Counts S g T q → Counts S g U q := by
    refine byHeight (S := S) fun q ih c => ?_
    rw [counts_iff G] at c ⊢
    exact ⟨⟨more q c.1.1, c.1.2⟩, c.2.imp (keep fun m e x l => ih x (Nat.lt_of_lt_of_le l (lvl_from G e))) fun ⟨a, s, wi⟩ => ⟨a, step (fun x lt => ih x (Nat.lt_of_lt_of_le lt wi.1)) s, wi⟩⟩
  exact y.imp (keep fun _ _ q _ => up q) fun ⟨k, e, r, st, z⟩ => ⟨k, e, r, step (fun q _ => up q) st, z⟩
end Placed
end Ecrdt.One
