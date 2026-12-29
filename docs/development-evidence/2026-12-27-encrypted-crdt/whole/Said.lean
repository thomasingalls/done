import Core
/-! **One more word that does not concern a record changes nothing about it** (`no_word`). Together with `no_say` this is the whole of GO-1: these two lists are all that can change a
    verdict. RIGHTS-3, RIGHTS-9, RIGHTS-24, CHEAT-3, CHEAT-5 and GO-4 ask for nothing else, whoever decides. -/
namespace Ecrdt.One
variable {a : Deciding} {h : List Fact}

/-- Of the words in force only those that say how things stand. -/
def Stage.told (S : Stage) : Stage := { S with says := fun s => S.says s ∧ ∃ v, s.body = .says v ∧ v.judges = true }
section
variable (S : Stage)
theorem told_word {s : Record} {v : Word} (b : s.body = .says v) (j : v.judges = true) : S.told.says s ↔ S.says s := ⟨And.left, fun x => ⟨x, v, b, j⟩⟩
theorem told_listed (r : Record) : Listed S.told r ↔ Listed S r :=
  exists_congr fun _ => exists_congr fun _ => exists_congr fun _ => ⟨fun ⟨x, b, m⟩ => ⟨x.1, b, m⟩, fun ⟨x, b, m⟩ => ⟨(told_word S b rfl).mpr x, b, m⟩⟩
theorem told_behind (r : Record) : Behind S.told r ↔ Behind S r := by
  refine exists_congr fun s => exists_congr fun q => exists_congr fun l => ⟨fun ⟨x, b, n, m, al, y, e, c⟩ => ⟨x.1, b, n, m, al, y.1, e, c⟩, fun ⟨x, b, n, m, al, y, e, c⟩ =>
    ⟨(told_word S b rfl).mpr x, b, n, m, al, (told_word S c rfl).mpr y, e, c⟩⟩
theorem told_closes (e : Effect) (c : Record) : Closes S.told e c ↔ Closes S e c := by
  constructor
  · rintro ⟨x, no, rest⟩; exact ⟨x.1, fun o ho b => no o ((told_word S b rfl).mpr ho) b, rest⟩
  · rintro ⟨x, no, b, hs, l, d, rest⟩; exact ⟨(told_word S d rfl).mpr x, fun o ho => no o ho.1, b, hs, l, d, rest⟩
theorem told_final (r : Record) : Final S.told r ↔ Final S r := exists_congr fun _ => ⟨fun ⟨x, b⟩ => ⟨x.1, b⟩, fun ⟨x, b⟩ => ⟨(told_word S b rfl).mpr x, b⟩⟩
theorem told_prefer (r : Record) : Preferred S.told r ↔ Preferred S r := exists_congr fun _ => ⟨fun ⟨x, b⟩ => ⟨x.1, b⟩, fun ⟨x, b⟩ => ⟨(told_word S b rfl).mpr x, b⟩⟩
theorem told_shut (r : Record) (e : Effect) : ShutOff S.told r e ↔ ShutOff S r e := by
  unfold ShutOff Shuts; simp only [told_listed, told_final, told_prefer, told_closes]
theorem told_holds (s : Record) (g : Id) : Holds S.told s g ↔ Holds S s g := by
  unfold Holds; simp only [told_prefer]
  exact ⟨fun f t ds need most sh x b => f t ds need most sh ((told_word S b rfl).mpr x) b, fun f t ds need most sh x b => f t ds need most sh x.1 b⟩
theorem told_terms (n : Name) (ds : List Who) (need left : Nat) (sh : List (Who × Nat)) : Terms S.told n ds need left sh ↔ Terms S n ds need left sh := by
  unfold Terms; simp only [told_holds]
  exact exists_congr fun _ => exists_congr fun _ => exists_congr fun _ => ⟨fun ⟨x, e, b, r⟩ => ⟨x.1, e, b, r⟩, fun ⟨x, e, b, r⟩ => ⟨(told_word S b rfl).mpr x, e, b, r⟩⟩
theorem told_awarded (n : Name) (d : Who) (c : Name) (k : Nat) : Awarded S.told n d c k ↔ Awarded S n d c k :=
  exists_congr fun _ => ⟨fun ⟨x, e, b⟩ => ⟨x.1, e, b⟩, fun ⟨x, e, b⟩ => ⟨(told_word S b rfl).mpr x, e, b⟩⟩
theorem told_quorum (n : Name) (P : Who → Prop) : Quorum S.told n P ↔ Quorum S n P := by unfold Quorum Sound; simp only [told_terms, told_awarded]
theorem told_won (n c : Name) (k : Nat) : Won S.told n c k ↔ Won S n c k := by unfold Won; rw [told_quorum]; simp only [told_awarded]
theorem told_lost (c : Claim) (n : Name) : Lost S.told c n ↔ Lost S c n := by
  unfold Lost; simp only [told_terms, told_won, told_quorum]
  refine or_congr .rfl (iff_of_eq (congrArg (Quorum S c.terms) (funext fun d => propext (exists_congr fun s => ?_))))
  exact ⟨fun ⟨x, e, b⟩ => ⟨x.1, e, b⟩, fun ⟨x, e, b⟩ => ⟨(told_word S b rfl).mpr x, e, b⟩⟩
end

/-- Two stages with the same records, which agree on whatever a verdict about `r` goes by. -/
structure Near_ (S T : Stage) (r : Record) : Prop where
  there : T.there = S.there
  told : T.told.says = S.told.says
  rights : ∀ y, Under S r y → ∀ x, (T.may y x ↔ S.may y x) ∧ (T.out y x ↔ S.out y x)
  once : ∀ y z, Under S r y → S.there z → ¬ z.isWord → z.who = y.who → (T.once z ↔ S.once z)
  most : ∀ y, Under S r y → T.most y.who = S.most y.who
  clouded : T.clouded = S.clouded
section
variable {S T : Stage} {r : Record} (n : Near_ S T r)
include n
theorem words_same {P : Stage → Prop} (tell : ∀ S, P S.told ↔ P S) (only : ∀ A B : Stage, A.told.says = B.told.says → A.there = B.there → (P A.told ↔ P B.told)) : P T ↔ P S :=
  (tell T).symm.trans ((only T S n.told n.there).trans (tell S))
theorem listed_same (y : Record) : Listed T y ↔ Listed S y := words_same n (P := (Listed · y)) (told_listed · y) fun A B e _ => by unfold Listed; rw [e]
theorem shut_same (y : Record) (e : Effect) : ShutOff T y e ↔ ShutOff S y e :=
  words_same n (P := (ShutOff · y e)) (told_shut · y e) fun A B e _ => by unfold ShutOff Shuts Closes Final Preferred Listed; rw [e]
theorem won_same (t c : Name) (k : Nat) : Won T t c k ↔ Won S t c k :=
  words_same n (P := (Won · t c k)) (told_won · t c k) fun A B e _ => by unfold Won Quorum Sound Awarded Terms Holds Preferred; rw [e]
theorem lost_same (c : Claim) (m : Name) : Lost T c m ↔ Lost S c m :=
  words_same n (P := (Lost · c m)) (told_lost · c m) fun A B e _ => by unfold Lost Won Quorum Sound Awarded Terms Holds Preferred; rw [e]
variable {y : Record} (u : Under S r y)
include u
theorem ahead_same (z : Record) : Ahead T y z ↔ Ahead S y z := by
  unfold Ahead; rw [n.there]
  exact and_congr_right fun hz => and_congr_right fun act => and_congr_right fun hw => and_congr_left fun _ => n.once y z u hz act hw
omit u in
theorem takes_same (x : Right) : Takes T y x ↔ Takes S y x := by cases x <;> simp only [Takes, WritesOver, Other, n.there]
omit u in
theorem levelled_same (z : Record) : Levelled T z ↔ Levelled S z := by
  constructor <;> intro l <;> induction l with
  | settled z l => exact .settled z (by first | exact (listed_same n z).mp l | exact (listed_same n z).mpr l)
  | zero z a b => exact .zero z a b
  | next z w a is one _ ih => exact .next z w a (by first | exact n.there ▸ is | (rw [n.there]; exact is)) one ih
omit u in
theorem raised_same (z : Record) : Raised T z ↔ Raised S z := by
  constructor <;> intro l <;> induction l with
  | start z a b => exact .start z a b
  | jump z w a is ne => exact .jump z w a (by first | exact n.there ▸ is | (rw [n.there]; exact is)) ne
  | on z w a is o _ ih => exact .on z w a (by first | exact n.there ▸ is | (rw [n.there]; exact is)) (by first | exact fun l => o ((listed_same n w).mpr l) | exact fun l => o ((listed_same n w).mp l)) ih
theorem against_same (g : Ground) : Against T y g ↔ Against S y g := by
  cases g with
  | untrue => unfold Against Untrue Other; simp only [raised_same n, n.there]
  | right => exact exists_congr fun x => and_congr (takes_same n x) (n.rights y u x).2
  | late => exact words_same n (P := (Behind · y)) (told_behind · y) fun A B e _ => by unfold Behind; rw [e]
  | bound => unfold Against Over; rw [n.most y u]; simp only [ahead_same n u]
  | closed => unfold Against; simp only [shut_same n]
  | claim => unfold Against; simp only [lost_same n]
theorem clear_same : Clear T y ↔ Clear S y := by
  have sh : ∀ c, Shared T y c ↔ Shared S y c := fun c => by
    have tm : ∀ a b d e, Terms T c.terms a b d e ↔ Terms S c.terms a b d e := fun a b d e =>
      words_same n (P := (Terms · c.terms a b d e)) (told_terms · c.terms a b d e) fun A B e _ => by unfold Terms Holds Preferred; rw [e]
    unfold Shared; simp only [tm, ahead_same n u]
  unfold Clear; simp only [takes_same n, (n.rights y u _).1, against_same n u, won_same n, sh]
omit u in
theorem good_same {y : Record} (g : Good S y) : Under S r y → Good T y := by
  induction g with
  | settled y made l => exact fun _ => .settled y made ((listed_same n y).mpr l)
  | fit y made clear sky known level found here rest ih =>
    intro u
    exact .fit y made ((clear_same n u).mpr clear) (n.clouded ▸ sky) (n.there ▸ known) ((levelled_same n y).mpr level) found (n.there ▸ here) fun m i => ih m i (.more y _ u (here m i).1 (named (here m i).2 i))
omit u in
theorem bad_same {y : Record} (goods : ∀ z, Under S r z → (Good T z → Good S z)) (b : Bad S y) : Under S r y → Bad T y := by
  induction b with
  | unmade y no => exact fun _ => .unmade y no
  | ground y g o is => exact fun u => .ground y g (fun l => o ((listed_same n y).mp l)) ((against_same n u g).mpr is)
  | rests y z o need is _ only ih =>
    intro u
    refine .rests y z (fun l => o ((listed_same n y).mp l)) need (n.there ▸ is) (ih (.more y z u is (needs_names need))) fun w tw nw gw => ?_
    have tw' : S.there w := n.there ▸ tw
    exact only w tw' nw (goods w (.more y w u tw' (nw ▸ needs_names need)) gw)
end
theorem under_same {S T : Stage} (e : T.there = S.there) {r y : Record} (u : Under T r y) : Under S r y := by
  induction u with | self => exact .self | more y x _ is m ih => exact .more y x ih (e ▸ is) m
theorem Near_.symm {S T : Stage} {r : Record} (n : Near_ S T r) : Near_ T S r where
  there := n.there.symm
  told := n.told.symm
  rights y u x := let q := n.rights y (under_same n.there u) x; ⟨q.1.symm, q.2.symm⟩
  once y z u hz act w := (n.once y z (under_same n.there u) (n.there ▸ hz) act w).symm
  most y u := (n.most y (under_same n.there u)).symm
  clouded := n.clouded.symm
theorem near_same {S T : Stage} {r : Record} (n : Near_ S T r) : (Good T r ↔ Good S r) ∧ (Bad T r ↔ Bad S r) := by
  have up {z} (u : Under S r z) : Under T r z := under_same n.symm.there u
  exact ⟨⟨(good_same n.symm · .self), (good_same n · .self)⟩, (bad_same n.symm (fun z u g => good_same n g (under_same n.there u)) · .self),
    (bad_same n (fun z u g => good_same n.symm g (up u)) · .self)⟩

/-- **One more word that does not concern a record changes nothing about it**, whoever says it and whoever decides. -/
theorem no_word (law : a.Lawful) {r s : Record} (w : s.isWord) (no : ¬ Concerns a h r s) :
    (Good (stage a (.record s :: h) r.part) r ↔ Good (stage a h r.part) r) ∧ (Bad (stage a (.record s :: h) r.part) r ↔ Bad (stage a h r.part) r) := by
  have eff : s.effects = [] := by obtain ⟨v, e⟩ := w; unfold Record.effects; rw [e]
  let S := stage a h r.part
  let M := S.with_ (At (.record s :: h) r.part)
  -- That it is here makes no difference, because nothing names it and it is no act.
  have q : NoSay S r s := ⟨fun y u => ⟨fun m => no (.named y u m), fun n e b at_ g _ => by rw [eff] at g; cases g⟩, fun y u x => x.1 w⟩
  have there : (Good M r ↔ Good S r) ∧ (Bad M r ↔ Bad S r) := no_say q (fun _ => at_more.1) fun _ => at_more.2
  have under : ∀ {y : Record}, Under M r y → Under S r y := fun {y} u => by
    induction u with
    | self => exact .self
    | more y x _ is n ih => exact .more y x ih ((at_more.2 is).resolve_left fun e => (q.unnamed y ih).1 (.inr (e ▸ n))) n
  -- And neither does what it says.
  have near : Near_ M (stage a (.record s :: h) r.part) r := by
    refine ⟨rfl, funext fun t => propext ?_, fun y u x => ?_, fun y z u hz act e => ?_, fun y u => ?_, funext fun t => propext ?_⟩
    · refine and_congr_left fun ⟨v, b, j⟩ => and_congr_left fun near => ?_
      exact Classical.byContradiction fun ne => no (.stands t v near b j ne)
    · have := law.quiet (r := y) (x := x) w fun say => no (.right y x (under u) say)
      exact ⟨and_congr_right fun _ => this.1, and_congr_right fun _ => this.2.1⟩
    · refine and_congr_right fun _ => ?_
      have at_ : At h r.part z := (at_more.2 hz).resolve_left fun e => act (e ▸ w)
      have := law.quiet (r := z) (x := .add) w fun say => no (.room y z (under u) at_ e say)
      exact or_congr (this.2.2 rfl) this.1
    · exact Classical.byContradiction fun ne => no (.most y (under u) ne)
    · refine exists_congr fun p => exists_congr fun x => exists_congr fun ns => ?_
      have m : .newer p x ns ∈ h → (a.may (.record s :: h) p x ↔ a.may h p x) := fun i => (law.quiet (r := p) (x := x) w fun say => no (.newer p x ns i say)).1
      exact ⟨fun ⟨i, d, n, y, t⟩ => have i := (List.mem_cons.mp i).resolve_left (by simp); ⟨i, d, n, (m i).mp y, t⟩, fun ⟨i, d, n, y, t⟩ => ⟨.tail _ i, d, n, (m i).mpr y, t⟩⟩
  exact ⟨(near_same near).1.trans there.1, (near_same near).2.trans there.2⟩
end Ecrdt.One
