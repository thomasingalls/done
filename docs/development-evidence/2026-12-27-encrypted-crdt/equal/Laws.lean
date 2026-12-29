import Equals
import Ranked
/-! **What the interface does not ask yet.** Two ways of deciding that nobody would want keep every law of `Deciding.Lawful` and of `Deciding.Writes`: one in which everybody may do everything, and
    one in which nobody but the first person can ever do anything. Three laws are missing: nobody has a right that nobody gave them, whoever is let in is in, and whoever is put out is
    out. The first holds for managers in ranks and for equal ones. The other two are shown here for equal ones. For ranked ones they are RIGHTS-36 and RIGHTS-8 of today, and are carried
    over with `RanksWrite`. -/
namespace Ecrdt.One
open Ecrdt.Equal (Roll Point Goes Next Ends Live Most Works start)
open Choice

def anybody : Deciding where
  counts h s := Here h s ∧ s.isWord
  may _ _ _ := True
  out _ _ _ := False
  now _ _ _ _ := True
  acts _ _ _ := True
  once _ _ := True
  most _ _ _ := 100000
  say _ _ _ _ := False
  tells _ _ := False
  ends _ _ _ _ _ := False
  cites _ _ _ _ := []
  due _ _ _ _ _ := False
theorem here_near {p : Part} {h k : List Fact} (g : Agree p h k) {s : Record} (n : Near p s.part) : Here h s ↔ Here k s :=
  ⟨fun x => ⟨(g (.record s) ⟨x.2, n⟩).mp x.1, x.2⟩, fun x => ⟨(g (.record s) ⟨x.2, n⟩).mpr x.1, x.2⟩⟩
theorem here_act {h : List Fact} {x s : Record} (act : ¬ x.isWord) (w : s.isWord) : Here (.record x :: h) s ↔ Here h s :=
  ⟨fun ⟨i, d⟩ => ⟨(List.mem_cons.mp i).resolve_left fun q => act (by cases q; exact w), d⟩, fun ⟨i, d⟩ => ⟨.tail _ i, d⟩⟩
/-- **Everybody may do everything, and every law holds**, also those about what a device writes. -/
theorem anybody_lawful : anybody.Lawful where
  entitled _ _ _ := trivial
  here x := x
  near g := ⟨fun _ n => and_congr_left fun _ => here_near g n, fun _ _ => ⟨fun _ => ⟨.rfl, .rfl⟩, .rfl⟩, fun _ => ⟨rfl, fun _ => .rfl⟩⟩
  device _ _ _ := .rfl
  one _ o := o
  idle _ _ _ := ⟨fun _ _ => .rfl, fun _ _ _ => .rfl⟩
  quiet _ _ := ⟨.rfl, .rfl, fun _ => .rfl⟩
  still act _ := ⟨fun _ => and_congr_left fun w => here_act act w, fun _ => ⟨fun _ => ⟨.rfl, .rfl⟩, .rfl⟩, fun _ _ => ⟨rfl, fun _ => .rfl⟩⟩
  somebody _ := ⟨0, trivial⟩
  settled _ c _ := ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, c.2⟩
  dropped _ c _ := ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, c.2⟩
theorem anybody_writes : anybody.Writes where
  cited _ _ _ _ _ _ _ := trivial
  spared _ _ _ _ _ _ _ := trivial
  held _ e _ := e.elim
/-- Only the first person can do anything, and lets in nobody, whatever they sign. -/
def onlyOne : Deciding := { anybody with
  counts := fun h s => Here h s ∧ s.isWord ∧ s.who = 0, may := fun _ r _ => r.who = 0, out := fun _ r _ => r.who ≠ 0, now := fun _ w _ _ => w = 0, once := fun _ r => r.who = 0 }
theorem onlyOne_lawful : onlyOne.Lawful where
  entitled c _ _ := c.2.2
  here x := ⟨x.1, x.2.1⟩
  near g := ⟨fun _ n => and_congr_left fun _ => here_near g n, fun _ _ => ⟨fun _ => ⟨.rfl, .rfl⟩, .rfl⟩, fun _ => ⟨rfl, fun _ => .rfl⟩⟩
  device _ _ _ := .rfl
  one m o := o m
  idle _ _ _ := ⟨fun _ _ => .rfl, fun _ _ _ => .rfl⟩
  quiet _ _ := ⟨.rfl, .rfl, fun _ => .rfl⟩
  still act _ := ⟨fun _ => and_congr_left fun w => here_act act w.1, fun _ => ⟨fun _ => ⟨.rfl, .rfl⟩, .rfl⟩, fun _ _ => ⟨rfl, fun _ => .rfl⟩⟩
  somebody _ := ⟨0, rfl⟩
  settled _ c _ := ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, c.2⟩
  dropped _ c _ := ⟨⟨List.mem_append_left _ c.1.1, c.1.2⟩, c.2⟩
theorem onlyOne_writes : onlyOne.Writes where
  cited n b _ _ _ _ _ := b.trans n
  spared _ _ _ _ _ _ m := m
  held _ e _ := e.elim

/-! ## Nobody has a right that nobody gave them -/

/-- **A group to whom nobody else ever gave anything has nothing** (RIGHTS-2, RIGHTS-4, RIGHTS-20). `first` are those whom the beginning names, and `gives s w` says that `s` would give `w`
    something. So whoever is never let in can do nothing and is sent nothing, however many people they invent, who let each other in. -/
def Deciding.Given (a : Deciding) (first : Who → Prop) (gives : Record → Who → Prop) : Prop :=
  ∀ h (G : Who → Prop), (∀ w, G w → ¬ first w) → (∀ s w, Here h s → gives s w → G w → G s.who) → ∀ w p x, G w → ¬ a.now h w p x
def Record.gives (s : Record) (w : Who) : Prop := ∃ x t l, s.body = .says (.give w x t l)
theorem anybody_not_given (first : Who → Prop) (w : Who) (n : ¬ first w) : ¬ anybody.Given first Record.gives := fun g =>
  g [] (· = w) (fun _ e => e ▸ n) (fun _ _ i _ _ => by cases i.1) w everywhere .read rfl trivial

section
variable {c : Choice} {T : Record → Prop} {G : Who → Prop} (cl : ∀ s, T s → ∀ p, (people c).lets s p → G p → G s.who)
include cl
/-- Nobody of `G` is on the list, and nothing that they did counts. -/
def Clean (G : Who → Prop) (r : Roll Record) : Prop := (∀ p, r.has p → ¬ G p) ∧ (∀ m, r.may m → r.has m.who) ∧ ∀ m, r.kept m → ¬ G m.who
theorem clean_ends {K : Record → Prop} (sub : ∀ n, K n → T n) {r e : Roll Record} (h : Clean G r) (x : Ends (people c) r K e) : Clean G e := by
  refine Ecrdt.Equal.ends_keeps (P := Clean G) (fun n kn r' ih wo => ?_) (fun _ _ _ i => i) h x
  have ⟨a, b, k⟩ := ih
  have tn := sub n kn
  refine ⟨?_, Ecrdt.Equal.works_tidy (w := (people c)) (r := r') b wo, ?_⟩ <;> (unfold Works at wo; unfold Roll.with_)
  · split at wo
    · rename_i q d; rintro p (rfl | hp)
      · exact fun gp => a _ (b n wo.1.1) (cl n tn _ (.inl d) gp)
      · exact a p hp
    · exact fun p hp => a p hp.2
    · rename_i l d; intro p hp gp
      obtain ⟨_, ⟨_, yes, _, _, _, v, _, two⟩, _⟩ := wo
      match yes, v, two with
      | q :: _, v, _ => obtain ⟨as_, u, ku, bu, du, _⟩ := v q (.head _); exact h.1 q as_.1 (bu ▸ cl u (sub u ku) p (.inr ⟨l, du, hp⟩) gp)
    · exact a
    · exact wo.elim
  · split at wo
    · rename_i q d; rintro m (⟨e, _⟩ | hm)
      · exact fun gp => a _ (b n wo.1.1) (cl n tn _ (.inl d) (e ▸ gp))
      · exact k m hm
    · exact fun m hm => k m hm.1
    · rename_i l d; rintro m ⟨hm | ⟨hp, _⟩, _⟩ gp
      · exact k m hm gp
      · obtain ⟨_, ⟨_, yes, _, _, _, v, _, two⟩, _⟩ := wo
        match yes, v, two with
        | q :: _, v, _ => obtain ⟨as_, u, ku, bu, du, _⟩ := v q (.head _); exact h.1 q as_.1 (bu ▸ cl u (sub u ku) _ (.inr ⟨l, du, hp⟩) gp)
    · exact k
    · exact wo.elim
theorem clean_goes {s t : Point Record} (h : Clean G s.roll) (g : Goes (people c) T s t) : Clean G t.roll := by
  induction g with
  | here => exact h
  | on t K _ k ih =>
    have one := fun {e} (x : Ends (people c) t.roll K e) => clean_ends cl (fun n kn => (k.live n kn).here) ih x
    exact ⟨fun p ⟨_, x, hp⟩ => (one x).1 p hp, Ecrdt.Equal.fix_tidy ih.2.1 k.toFirst, fun m hm => hm.elim (fun a => let ⟨e, x⟩ := k.can; (one x).2.2 m (a e x)) fun ⟨_, _, x, hm⟩ => (one x).2.2 m hm⟩
end
/-- For equal managers: whoever begins the document, or is named for settling, and nobody else without having been let in. -/
theorem equal_given (c : Choice) : (equal c).Given (fun w => w ∈ c.first ∨ w ∈ c.settlers) fun s w => s.gives w ∨ (people c).lets s w := by
  intro h G nf cl w p x gw n
  have clean : ∀ q t, c.Last (At h q) t → Clean G t.roll ∧ ∀ e, Ends (people c) t.roll (Live (people c) (At h q) t) e → Clean G e := fun q t l => by
    have cl' : ∀ s, At h q s → ∀ p, (people c).lets s p → G p → G s.who := fun s a p i gp => cl s p a.1 (.inr i) gp
    have : Clean G t.roll := clean_goes cl' (s := start (people c) (· ∈ c.first)) ⟨fun p hp gp => nf p gp (.inl hp), fun _ m => m, fun m hm gp => nf _ gp (.inl hm)⟩ l.1
    exact ⟨this, fun e en => clean_ends cl' (fun n lv => lv.here) this en⟩
  have off : ¬ c.Maybe (At h (c.list p)) (·.has w) := fun ⟨t, l, e, en, hw⟩ => ((clean _ t l).2 e en).1 w hw gw
  cases x with
  | settle => exact nf w gw (.inr n)
  | manage => exact n.elim (fun y => off (yes_maybe y)) fun y => y.2.elim off fun z => nf w gw (.inl z.2)
  | _ =>
    obtain ⟨t, l, e, en, hw | ⟨g, _, ⟨a, k, _, d⟩, _⟩⟩ := yes_maybe n
    · exact off ⟨t, l, e, en, hw⟩
    · exact ((clean _ t l).2 e en).2.2 g k (cl g w a.1 (.inl ⟨_, _, _, d⟩) gw)
/-- And for managers in ranks, whoever stands first. -/
theorem ranked_given : ranked.Given (· = 0) Record.gives := by
  intro h G nf cl w p x gw n
  have none : ∀ q : Ecrdt.Rule, Ecrdt.Counts (old p h) q → q.allow = true → ¬ G q.who := by
    refine Ecrdt.byLevel fun q ih cq al gq => ?_
    have by_ : G q.by_ := by
      obtain ⟨r, ar, e⟩ := ruled_old.mp cq.here
      have : r.gives q.who ∧ r.who = q.by_ := by
        unfold old1 at e; split at e
        · rename_i b; obtain ⟨_, _, rfl⟩ := Option.map_eq_some_iff.mp e; exact ⟨⟨_, _, _, b⟩, rfl⟩
        · obtain ⟨_, _, rfl⟩ := Option.map_eq_some_iff.mp e; cases al
        · cases e
      exact this.2 ▸ cl r _ ar.1 this.1 gq
    rcases (Ecrdt.counts_iff.mp cq).2 with f | ⟨a, st, wi⟩
    · exact nf _ by_ f
    · have low := Ecrdt.lower st.2.1.1 st.2.2.1
      exact ih a (Nat.lt_of_lt_of_le low wi.1) st.1 st.2.2.1 (st.2.1.2.1.symm ▸ by_)
  have rule : ∀ k, ¬ Ecrdt.Allowed (old p h) w p k .none := fun k al => al.elim (nf w gw) fun ⟨r, st⟩ => none r st.1 st.2.2.1 (st.2.1.2.1.symm ▸ gw)
  cases x <;> first | exact rule _ n | exact n.elim (nf w gw) (fun ⟨r, st, _⟩ => none r st.1 st.2.2.1 (st.2.1.2.1.symm ▸ gw)) | exact nf w gw n

/-! ## Whoever is let in is in, and whoever is put out is out

    Said of a manager who is on every list, and had heard all that is said about the list and about that part. For managers in ranks the same has to be asked with "and nobody above them has
    ended it", and "stands above them". -/
section
variable {c : Choice} {h : List Fact} {p : Part} {r : Record} {v : Who}
theorem few_at (h : List Fact) (q : Part) : Ecrdt.Equal.Few (At h q) :=
  ⟨h.filterMap fun | .record r => some r | _ => none, fun n a => List.mem_filterMap.mpr ⟨.record n, a.1.1, rfl⟩⟩
theorem same_part {q : Part} (d : r.doc = home) (e : r.part = q) : At (.record r :: h) q = Ecrdt.Equal.Both (At h q) (· = r) := by rw [at_more d e]; exact funext fun n => propext Or.comm
theorem lists_of {T : Record → Prop} {t : Point Record} (l : c.Last T t) {e : Roll Record} (en : Ends (people c) t.roll (Live (people c) T t) e) : Ecrdt.Equal.Lists (people c) T (· ∈ c.first) e.has :=
  ⟨e, ⟨t, l.1, l.2, en⟩, fun _ => .rfl⟩
variable (ground : Ecrdt.Equal.Grounded (people c) (At h (c.list p))) (sure : Ecrdt.Equal.Free (people c) (At h (c.list p)) (· ∈ c.first) r.who) (home_ : r.doc = home)
include ground sure home_
/-- Somebody is let in as a manager, where one is enough. (`let_manager_in` is for every choice.) -/
theorem lets_manager (simple : (people c).Simple) {t : List Name} (at_ : r.part = c.list p) (b : r.body = .says (.give v .manage t [])) (heard : ∀ s, At h (c.list p) s → (people c).after r s) : (equal c).now (.record r :: h) v p .manage := by
  have d : (people c).does r = .in_ v := by show r.managers = _; unfold Record.managers; rw [b]; rfl
  have few := few_at h (c.list p)
  have talk := Ecrdt.Equal.talk (w := (people c)) simple few (first := (· ∈ c.first)) (v := r) (by rw [d]; simp) heard
  rw [← same_part home_ at_] at talk
  have all : ∀ X, Ecrdt.Equal.Lists (people c) (At (.record r :: h) (c.list p)) (· ∈ c.first) X → X v := fun X x => by
    obtain ⟨Y, y, e⟩ := (talk X).mp x; exact (e v).mpr (by unfold Ecrdt.Equal.Plain; rw [d]; exact .inr ⟨sure Y y, rfl⟩)
  obtain ⟨e, c'⟩ := Ecrdt.Equal.exists_comes (w := (people c)) few ground (start (people c) (· ∈ c.first))
  obtain ⟨e, ⟨t, g, stop, en⟩, _⟩ := (talk _).mpr ⟨e.has, ⟨e, c', fun _ => .rfl⟩, fun _ => .rfl⟩
  exact .inl ⟨t, ⟨g, stop⟩, ⟨e, en, all _ (lists_of ⟨g, stop⟩ en)⟩, .inl fun e en => all _ (lists_of ⟨g, stop⟩ en)⟩
/-- And put out. -/
theorem ends_manager (simple : (people c).Simple) {l : List Name} (at_ : r.part = c.list p) (b : r.body = .says (.stop v .manage l)) (ne : r.who ≠ v) (heard : ∀ s, At h (c.list p) s → (people c).after r s) :
    ¬ (equal c).now (.record r :: h) v p .manage := by
  have d : (people c).does r = .out v := by show r.managers = _; unfold Record.managers; rw [b]
  have few := few_at h (c.list p)
  have talk := Ecrdt.Equal.talk (w := (people c)) simple few (first := (· ∈ c.first)) (v := r) (by rw [d]; simp) heard
  rw [← same_part home_ at_] at talk
  have plain : ∀ Y, Ecrdt.Equal.Lists (people c) (At h (c.list p)) (· ∈ c.first) Y → ¬ Ecrdt.Equal.Plain (people c) r Y v ∧ Ecrdt.Equal.Plain (people c) r Y r.who := fun Y y => by
    unfold Ecrdt.Equal.Plain; rw [d]; exact ⟨fun x => x.2 ⟨sure Y y, rfl, _, ne, sure Y y⟩, sure Y y, fun x => ne x.2.1⟩
  have all : ∀ X, Ecrdt.Equal.Lists (people c) (At (.record r :: h) (c.list p)) (· ∈ c.first) X → ¬ X v ∧ X r.who := fun X x => by
    obtain ⟨Y, y, e⟩ := (talk X).mp x; exact ⟨fun z => (plain Y y).1 ((e v).mp z), (e _).mpr (plain Y y).2⟩
  obtain ⟨e, c'⟩ := Ecrdt.Equal.exists_comes (w := (people c)) few ground (start (people c) (· ∈ c.first))
  obtain ⟨e, ⟨t, g, stop, en⟩, _⟩ := (talk _).mpr ⟨e.has, ⟨e, c', fun _ => .rfl⟩, fun _ => .rfl⟩
  rintro (y | y)
  · obtain ⟨t, l, e, en, hv⟩ := yes_maybe y; exact (all _ (lists_of l en)).1 hv
  · exact y.1 ⟨r.who, t, ⟨g, stop⟩, ⟨e, en, (all _ (lists_of ⟨g, stop⟩ en)).2⟩, .inl fun e en => (all _ (lists_of ⟨g, stop⟩ en)).2⟩
omit ground sure home_ in
/-- **As many as it takes let somebody in as a manager, or put one out**, whatever the application chose, and however much is open. Each of them is on every list, had heard all that is said about the list, and those
    before them. If one is enough it is one. If the document is somebody's, it can be them alone. -/
theorem managers_agree {rs : List Record} {D : List Who} (ground : Ecrdt.Equal.Grounded (people c) (At h (c.list p))) (nd : D.Nodup) (some : D ≠ []) (homes : ∀ s ∈ rs, s.doc = home ∧ s.part = c.list p)
    (sure : ∀ d ∈ D, Ecrdt.Equal.Free (people c) (At h (c.list p)) (· ∈ c.first) d)
    (enough : c.takes ≤ D.length ∨ ∀ e, Ecrdt.Equal.Comes (people c) (At h (c.list p)) (start (people c) (· ∈ c.first)) e → ∀ d ∈ D, e.owner d) (row : Ecrdt.Equal.Row (people c) (At h (c.list p)) rs)
    (by_ : ∀ s ∈ rs, s.who ∈ D) (each : ∀ d ∈ D, ∃ s ∈ rs, s.who = d) :
    ((∀ s ∈ rs, ∃ t, s.body = .says (.give v .manage t [])) → (equal c).now (rs.map .record ++ h) v p .manage) ∧
    ((∀ s ∈ rs, ∃ l, s.body = .says (.stop v .manage l)) → v ∉ D → (∀ e, Ecrdt.Equal.Comes (people c) (At h (c.list p)) (start (people c) (· ∈ c.first)) e → ¬ e.owner v) →
      ¬ (equal c).now (rs.map .record ++ h) v p .manage) := by
  have few := few_at h (c.list p)
  have eq : At (rs.map .record ++ h) (c.list p) = Ecrdt.Equal.Both (At h (c.list p)) (· ∈ rs) := funext fun n => propext
    ⟨fun ⟨⟨m, a⟩, b⟩ => (List.mem_append.mp m).elim (fun m => let ⟨s, ms, e⟩ := List.mem_map.mp m; .inr (by cases e; exact ms)) fun m => .inl ⟨⟨m, a⟩, b⟩,
      fun q => q.elim (fun ⟨⟨m, a⟩, b⟩ => ⟨⟨List.mem_append_right _ m, a⟩, b⟩) fun m => ⟨⟨List.mem_append_left _ (List.mem_map_of_mem m), (homes n m).1⟩, (homes n m).2⟩⟩
  have have_ : ∀ e, Ecrdt.Equal.Comes (people c) (At h (c.list p)) (start (people c) (· ∈ c.first)) e → ∀ d ∈ D, e.has d := fun e x d m => sure d m _ ⟨e, x, fun _ => .rfl⟩
  have can := Ecrdt.Equal.exists_comes (w := people c) (Ecrdt.Equal.few_both few (Ecrdt.Equal.few_list rs)) (Ecrdt.Equal.ground_row few ground row) (start (people c) (· ∈ c.first))
  obtain ⟨e1, t1, g1, s1, x1⟩ := can
  constructor
  · intro says
    have d : ∀ s ∈ rs, (people c).does s = .in_ v := fun s m => by obtain ⟨t, b⟩ := says s m; show s.managers = _; unfold Record.managers; rw [b]; rfl
    have res := Ecrdt.Equal.agree (w := people c) (first := (· ∈ c.first)) (D := D) (In := (· = v)) (Out := fun _ => False) few row nd some enough have_ by_ (fun s m => .inl ⟨v, rfl, d s m⟩)
      (fun q e d' m => let ⟨s, ms, b⟩ := each d' m; ⟨s, ms, b, e ▸ d s ms⟩) (fun _ => False.elim) (fun _ _ => id) (fun _ _ => id) fun _ _ _ _ => id
    have all : ∀ e, Ends (people c) t1.roll (Live (people c) (Ecrdt.Equal.Both (At h (c.list p)) (· ∈ rs)) t1) e → e.has v := fun e x => by
      obtain ⟨_, _, k⟩ := res e ⟨t1, g1, s1, x⟩; exact (k v).1.mpr (.inl rfl)
    refine .inl ?_; show c.Yes (At _ (c.list p)) _; rw [eq]; exact ⟨t1, ⟨g1, s1⟩, ⟨e1, x1, all e1 x1⟩, .inl all⟩
  · intro says nv no
    have d : ∀ s ∈ rs, (people c).does s = .out v := fun s m => by obtain ⟨t, b⟩ := says s m; show s.managers = _; unfold Record.managers; rw [b]
    have res := Ecrdt.Equal.agree (w := people c) (first := (· ∈ c.first)) (D := D) (In := fun _ => False) (Out := (· = v)) few row nd some enough have_ by_ (fun s m => .inr ⟨v, rfl, d s m⟩)
      (fun _ => False.elim) (fun q e d' m => let ⟨s, ms, b⟩ := each d' m; ⟨s, ms, b, e ▸ d s ms⟩) (fun _ => False.elim) (fun d' m e => nv (e ▸ m)) fun e x q o k => no e x (k ▸ o)
    obtain ⟨a, ma⟩ : ∃ a, a ∈ D := by cases D with | nil => exact absurd rfl some | cons a _ => exact ⟨a, .head _⟩
    have all : ∀ e, Ecrdt.Equal.Comes (people c) (Ecrdt.Equal.Both (At h (c.list p)) (· ∈ rs)) (start (people c) (· ∈ c.first)) e → ¬ e.has v ∧ e.has a := fun e x => by
      obtain ⟨e0, x0, k⟩ := res e x
      exact ⟨fun hv => ((k v).1.mp hv).elim id fun h => h.2 rfl, (k a).1.mpr (.inr ⟨have_ e0 x0 a ma, fun e => nv (e ▸ ma)⟩)⟩
    show ¬ (c.Yes (At _ (c.list p)) _ ∨ (¬ ∃ q, c.Yes (At _ (c.list p)) _) ∧ _); rw [eq]
    rintro (y | y)
    · obtain ⟨t, l, e, en, hv⟩ := yes_maybe y; exact (all e ⟨t, l.1, l.2, en⟩).1 hv
    · exact y.1 ⟨a, t1, ⟨g1, s1⟩, ⟨e1, x1, (all e1 ⟨t1, g1, s1, x1⟩).2⟩, .inl fun e en => (all e ⟨t1, g1, s1, en⟩).2⟩
omit home_ in
/-- The same ends come out with one more word that is not about managers, and whose maker had heard everything. Whoever made it is on every list, so it counts. -/
theorem counts_all (none : r.part = c.list p → (people c).does r = .nothing) (heard : ∀ s, At h (c.list p) s → (people c).after r s) : c.SameEnd (At h (c.list p)) (At (.record r :: h) (c.list p)) ∧
    (∃ t, c.Last (At h (c.list p)) t ∧ ∃ e, Ends (people c) t.roll (Live (people c) (At h (c.list p)) t) e) ∧ ∀ t, c.Last (At h (c.list p)) t → ∀ e, Ends (people c) t.roll (Live (people c) (At h (c.list p)) t) e → e.kept r := by
  obtain ⟨e, t, g, stop, en⟩ := Ecrdt.Equal.exists_comes (w := (people c)) (few_at h (c.list p)) ground (start (people c) (· ∈ c.first))
  exact ⟨dumb_mute fun q => ⟨none q, fun ⟨_, b, _, hb, _, _, _, _, _, k⟩ => k (heard b hb).1⟩, ⟨t, ⟨g, stop⟩, e, en⟩, fun t l e en => ((kept_own heard l).2 e en).mpr (sure _ (lists_of l en))⟩
/-- Somebody is given any other right. -/
theorem lets_other {x : Right} {t l : List Name} (x1 : x ≠ .manage) (x2 : x ≠ .settle) (at_ : r.part = p) (b : r.body = .says (.give v x t l))
    (heard : ∀ s, At h (c.list p) s ∨ At h p s → (people c).after r s) : (equal c).now (.record r :: h) v p x := by
  have none : (people c).does r = .nothing := by show r.managers = _; unfold Record.managers; rw [b]; cases x <;> first | rfl | exact absurd rfl x1
  obtain ⟨se, ⟨t', l', e', en'⟩, kept⟩ := counts_all ground sure (fun _ => none) fun s a => heard s (.inl a)
  have all : ∀ e : Roll Record, e.kept r → e.has v ∨ ∃ g t, Gives (At (.record r :: h) p) e v x g t ∧ ∀ d l, Stops (At (.record r :: h) p) e v x d l → (people c).knows g d := fun e k =>
    .inr ⟨r, t, ⟨⟨⟨.head _, home_⟩, at_⟩, k, l, b⟩, fun d l' ⟨a, _, i⟩ => (List.mem_cons.mp a.1.1).elim (fun z => by cases z; exact .inl rfl) fun m => (heard d (.inr ⟨⟨m, a.1.2⟩, a.2⟩)).1⟩
  have y : c.Yes (At h (c.list p)) (has (At (.record r :: h) p) v x) := by
    cases x <;> first | exact absurd rfl x1 | exact absurd rfl x2 | exact ⟨t', l', ⟨e', en', all e' (kept t' l' e' en')⟩, .inl fun e en => all e (kept t' l' e en)⟩
  have y := (same_answer se (P := has (At (.record r :: h) p) v x) (Q := has (At (.record r :: h) p) v x) fun _ _ => ⟨.rfl, fun _ _ => .rfl⟩).1.mpr y
  cases x <;> first | exact absurd rfl x1 | exact absurd rfl x2 | exact y
/-- And loses it, unless they manage. Then they have every right. -/
theorem ends_other {x : Right} {l : List Name} (x1 : x ≠ .manage) (x2 : x ≠ .settle) (at_ : r.part = p) (b : r.body = .says (.stop v x l)) (off : ¬ c.Maybe (At h (c.list p)) (·.has v))
    (heard : ∀ s, At h (c.list p) s ∨ At h p s → (people c).after r s) : ¬ (equal c).now (.record r :: h) v p x := by
  have none : (people c).does r = .nothing := by show r.managers = _; unfold Record.managers; rw [b]; cases x <;> first | rfl | exact absurd rfl x1
  obtain ⟨se, _, kept⟩ := counts_all ground sure (fun _ => none) fun s a => heard s (.inl a)
  intro n
  have y : c.Yes (At (.record r :: h) (c.list p)) (has (At (.record r :: h) p) v x) := by cases x <;> first | exact absurd rfl x1 | exact absurd rfl x2 | exact n
  obtain ⟨t, l1, e, en, y⟩ := yes_maybe ((same_answer se (P := has (At (.record r :: h) p) v x) (Q := has (At (.record r :: h) p) v x) fun _ _ => ⟨.rfl, fun _ _ => .rfl⟩).1.mp y)
  have : e.has v ∨ ∃ g t, Gives (At (.record r :: h) p) e v x g t ∧ ∀ d l, Stops (At (.record r :: h) p) e v x d l → (people c).knows g d := by
    cases x <;> first | exact absurd rfl x1 | exact absurd rfl x2 | exact y
  rcases this with y | ⟨g, _, ⟨a, _, _, i⟩, all⟩
  · exact off ⟨t, l1, e, en, y⟩
  · have k := all r l ⟨⟨⟨.head _, home_⟩, at_⟩, kept t l1 e en, b⟩
    rcases List.mem_cons.mp a.1.1 with z | m
    · cases z; rw [b] at i; cases i
    · exact (heard g (.inr ⟨⟨m, a.1.2⟩, a.2⟩)).2 k
end

/-! ## Do managers in ranks stand behind it?

    They keep `Lawful` (`ranked_lawful`, in `whole/Ranked.lean`). But as they are written there they are not the managers of the 116 statements, and one of the laws for writing is false. -/

/-- **Nobody but the first person can put anybody out.** `Word.stop` says nothing about how high its maker stands, so `old1` takes every ending for one from the very top, and one by anybody
    else goes beyond their permission and never counts. Today a manager can put out whoever stands below them (RIGHTS-8, RIGHTS-33). So `Word.stop` needs a `place`, as `Word.give` has. -/
theorem ranked_stops {h : List Fact} {s : Record} {w : Who} {x : Right} {l : List Name} (counts : ranked.counts h s) (b : s.body = .says (.stop w x l)) : s.who = 0 := by
  rcases counts.2.2 with ⟨q, e, cq⟩ | ⟨_, z⟩
  · have : q.level = 0 ∧ q.by_ = s.who := by
      unfold old1 at e; rw [b] at e; obtain ⟨_, _, rfl⟩ := Option.map_eq_some_iff.mp e; exact ⟨rfl, rfl⟩
    exact this.2 ▸ Ecrdt.top_level cq this.1
  · exact z

/-- **`Writes.held` is false for them.** Alice ends Bob's right to add. Then she gives him the right to change things, and names that ending. Today's model has one word for both, so he can add
    again. The law only asks whether a permission *to add* names the ending. It has to ask that of any permission that gives this right, whatever it is called. -/
theorem ranked_not_held : ¬ ranked.Writes := by
  intro wr
  let s : Record := { name := 1, who := 0, body := .says (.stop 5 .add []) }
  let g : Record := { name := 2, who := 0, heard := [1], body := .says (.give 5 .change [] [0, 1]) }
  let h : List Fact := [.record g, .record s]
  let qs : Ecrdt.Rule := { name := 1, by_ := 0, permits := [], who := 5, part := 1, kind := .write, allow := false, known := [], heard := [] }
  let qg : Ecrdt.Rule := { name := 2, by_ := 0, permits := [], level := 0, who := 5, part := 1, kind := .write, allow := true, seat := 1, past := false, known := [], heard := [1] }
  have es : old1 s = some qs := rfl
  have eg : old1 g = some qg := rfl
  have hs : Here h s := ⟨.tail _ (.head _), rfl⟩
  have hg : Here h g := ⟨.head _, rfl⟩
  have ons : qs.On 1 := ⟨rfl, by simp [qs], fun _ => rfl, by simp [qs]⟩
  have ong : qg.On 1 := ⟨rfl, by simp [qg], fun _ => rfl, by simp [qg]⟩
  have cs : Ecrdt.Counts (old 1 h) qs := Ecrdt.counts_iff.mpr ⟨⟨ruled_old.mpr ⟨s, ⟨hs, rfl⟩, es⟩, ons⟩, .inl rfl⟩
  have cg : Ecrdt.Counts (old 1 h) qg := Ecrdt.counts_iff.mpr ⟨⟨ruled_old.mpr ⟨g, ⟨hg, rfl⟩, eg⟩, ong⟩, .inl rfl⟩
  have only : ∀ q, Ecrdt.Counts (old 1 h) q → q = qs ∨ q = qg := fun q c => by
    obtain ⟨r, ⟨⟨m, _⟩, _⟩, e⟩ := ruled_old.mp c.here
    rcases List.mem_cons.mp m with z | m
    · cases z; rw [eg] at e; cases e; exact .inr rfl
    · cases List.mem_singleton.mp m; rw [es] at e; cases e; exact .inl rfl
  have ending : Ecrdt.Ending (old 1 h) 5 1 .write qs := ⟨cs, ⟨ons, rfl, rfl⟩, rfl, fun q c _ al o => by
    rcases only q c with rfl | rfl
    · exact absurd o.1 (by simp [qs])
    · cases al⟩
  have ends : ranked.ends h s 5 1 .add := ⟨by decide, .write, qs, rfl, es, ending, fun q c _ al => by
    rcases only q c with rfl | rfl
    · cases al
    · exact Nat.zero_lt_one⟩
  refine (wr.held (l := []) (s := s) (w := 5) (p := 1) (x := .add) rfl ends fun g' hg' ⟨t, q, b⟩ => ?_).1 (.inr ⟨qg, cg, ⟨ong, rfl, rfl⟩, rfl, (fun _ e => nomatch e), qg, .inl rfl, fun d e r => ?_⟩)
  · rcases List.mem_cons.mp hg'.1 with z | m
    · cases z; cases b
    · cases List.mem_singleton.mp m; cases b
  · rcases only d e.1 with rfl | rfl
    · exact (r.2 ⟨by simp [qg, qs], .inl ⟨by simp [qg, qs], Nat.le_refl _, .inl rfl⟩⟩).elim
    · cases e.2.2.1
/-- Asked like that, it holds. An ending holds against all that it does not name, until a permission for the same kind of right names it. -/
theorem ranked_held {h : List Fact} {w : Who} {p : Part} {x : Right} {s : Record} {l : List Name} (b : s.body = .says (.stop w x l)) (e : ranked.ends h s w p x)
    (no : ∀ g, Here h g → (∃ y t q, kindOf y = kindOf x ∧ g.body = .says (.give w y t q)) → s.name ∉ g.heard) : ¬ ranked.now h w p x ∧ ∀ r, r.who = w → r.part = p → r.name ∉ l → ¬ ranked.may h r x := by
  obtain ⟨nf, k, q, kx, eq, en, above⟩ := e
  have known : q.known = l ∧ q.name = s.name := by unfold old1 at eq; rw [b] at eq; obtain ⟨_, _, rfl⟩ := Option.map_eq_some_iff.mp eq; exact ⟨rfl, rfl⟩
  have rule : ∀ n r, Ecrdt.Stands (old p h) w p k n r → ∃ c, n = Option.some c ∧ c.act ∈ l := fun n r ⟨ok, ab, al, _, bb, _, st⟩ => by
    have ⟨c, e, m⟩ := st q en ⟨above r ok ab al, fun z => by
      obtain ⟨g, ag, eg⟩ := ruled_old.mp ok.here
      unfold old1 at eg; split at eg
      · rename_i w' y t pl bd
        obtain ⟨k', ky, rfl⟩ := Option.map_eq_some_iff.mp eg
        have : w' = w := ab.2.1
        subst this
        exact no g ag.1 ⟨y, t, pl, by rw [ky, kx, show k' = k from ab.2.2], bd⟩ (known.2 ▸ z.1)
      · obtain ⟨_, _, rfl⟩ := Option.map_eq_some_iff.mp eg; cases al
      · cases eg⟩
    exact ⟨c, e, known.1 ▸ m⟩
  have none : ∀ r, ¬ Ecrdt.Stands (old p h) w p k .none r := fun r st => let ⟨_, e, _⟩ := rule _ r st; by cases e
  refine ⟨fun n => ?_, fun r rw_ rp nl m => ?_⟩
  · cases x <;> first | (cases kx; done) | (cases kx; exact n.elim nf fun ⟨r, st⟩ => none r st) | (cases kx; exact n.elim nf fun ⟨r, st, _⟩ => none r st)
  · subst rw_ rp
    have none : ∀ q, ¬ Ecrdt.Stands (old r.part h) r.who r.part k (cite r) q := fun q st => let ⟨c, e, m⟩ := rule _ q st; by cases e; exact nl m
    cases x <;> first | (cases kx; done) | (cases kx; exact m.elim nf fun ⟨q, st⟩ => none q st) | (cases kx; exact m.elim nf fun ⟨q, st, _⟩ => none q st)
/-- And whoever may do something can show that they may. -/
theorem ranked_cited {h : List Fact} {w : Who} {p : Part} {x : Right} {r : Record} (n : ranked.now h w p x) (by_ : r.who = w) (at_ : r.part = p) (under : ∀ n ∈ ranked.cites h w p x, n ∈ r.under) :
    ranked.may h r x := by
  subst by_ at_
  have rule : ∀ k q, kindOf x = Option.some k → Ecrdt.Stands (old r.part h) r.who r.part k .none q → Ecrdt.Stands (old r.part h) r.who r.part k (cite r) q := by
    rintro k q kx ⟨ok, ab, al, cv, b, th, st⟩
    obtain ⟨g, ag, eg⟩ := ruled_old.mp ok.here
    have name : q.name = g.name := by unfold old1 at eg; split at eg <;> first | (obtain ⟨_, _, rfl⟩ := Option.map_eq_some_iff.mp eg; rfl) | cases eg
    have m : q.name ∈ r.under := under _ (List.mem_filterMap.mpr ⟨.record g, ag.1.1, by
      dsimp only; rw [ite_eq_left ⟨k, q, kx, eg, ok, ab, al, cv, b, th, st⟩, name]⟩)
    exact ⟨ok, ab, al, fun c e => by cases e; exact .inl m, b, th.imp id fun t => ⟨fun c e => by cases e; exact m, t.2⟩, fun d e re => let ⟨_, z, _⟩ := st d e re; by cases z⟩
  cases x
  case «recall» => exact n.imp id fun ⟨q, st, pa⟩ => ⟨q, rule _ q rfl st, pa⟩
  all_goals first | exact n.imp id fun ⟨q, st⟩ => ⟨q, rule _ q rfl st⟩ | exact n
end Ecrdt.One
