import Telling2
/-! **The lines about people, for the library of `Telling2`.** First what whoever decides has to promise for each. Then that the library keeps the lines if that is so. `../equal/Lines` and `Telling1` show it for managers who are all equal and for managers in ranks. -/
namespace Ecrdt.One

section
variable (a : Deciding)
/-- RIGHTS-44, asked of whoever decides. `named` says that something that was here may have named what turns up. -/
def Deciding.AtWorst (named : Bool) : Prop := ∀ {h p T}, Timely h → a.InRow h p → a.Late h p T → (named = false → a.NotNamed h p T) →
  (∀ s, a.Change h p s → ¬ a.Majority (a.moment h p s) p (fun v => ∃ t ∈ T, t.who = v) ∧ ∀ t ∈ T, ¬ a.owner (a.moment h p s) p (some t.who)) → ∀ v, let k := T.map .record ++ h
    (a.now h v p .manage ∧ ¬ a.open_ h v p .manage → a.now k v p .manage ∧ ¬ a.open_ k v p .manage ∨ a.open_ k v p .manage) ∧ (¬ a.now h v p .manage ∧ ¬ a.open_ h v p .manage → ¬ a.now k v p .manage ∧ ¬ a.open_ k v p .manage ∨ a.open_ k v p .manage)
/-- Whatever turns up late is new. So if nothing is missing, nobody had heard of it. -/
theorem Deciding.Complete.unheard {a : Deciding} {h : List Fact} {p : Part} {T : List Record} (full : a.Complete h p) (late : a.Late h p T) : a.NotNamed h p T := fun r hr e t m k => let ⟨u, hu, eu⟩ := full r hr e _ k; (late.2.2.1 t m u hu).1 eu
/-- RIGHTS-42: more than half are enough. -/
def Deciding.HalfIsEnough (named : Bool) : Prop := ∀ {h p}, Timely h → a.InRow h p → (∀ s, a.Change h p s → a.Seconded h p s) → a.Steady named h p
/-- RIGHTS-40 and RIGHTS-46: any group that is large enough. -/
def Deciding.AnyGroup : Prop := ∀ {h p D v}, Timely h → D ≠ [] → D.Nodup → a.takes ≤ D.length → (∀ d ∈ D, a.now h d p .manage ∧ ¬ a.open_ h d p .manage) → v ∉ D →
  (∃ ts : List Draft, (∀ t ∈ ts, t.by_ ∈ D ∧ t.says.staff) ∧ ∀ vs, a.Written p h ts vs → a.Reached (vs.map .record ++ h) p (.in_ v .manage)) ∧
    (¬ a.owner h p (some v) → ∃ ts : List Draft, (∀ t ∈ ts, t.by_ ∈ D ∧ t.says.staff) ∧ ∀ vs, a.Written p h ts vs → a.Reached (vs.map .record ++ h) p (.out v .manage))
end

section
variable {a : Deciding} {L : Library} {named : Bool}
theorem places {h k : List Fact} {p : Part} {v : Who} (up : a.now h v p .manage ∧ ¬ a.open_ h v p .manage → a.now k v p .manage ∧ ¬ a.open_ k v p .manage ∨ a.open_ k v p .manage)
    (off : ¬ a.now h v p .manage ∧ ¬ a.open_ h v p .manage → ¬ a.now k v p .manage ∧ ¬ a.open_ k v p .manage ∨ a.open_ k v p .manage) :
    (a.placeOf h p v .manage = .yes ∨ a.placeOf h p v .manage = .no) → a.placeOf k p v .manage = a.placeOf h p v .manage ∨ ∃ b, a.placeOf k p v .manage = .undecided b := fun o => by
  rcases o with e | e
  · exact (up (place_yes.mp e)).imp (fun z => (place_yes.mpr z).trans e.symm) fun z => let ⟨b, e, _⟩ := open_place z; ⟨b, e⟩
  · exact (off (place_no.mp e)).imp (fun z => (place_no.mpr z).trans e.symm) fun z => let ⟨b, e, _⟩ := open_place z; ⟨b, e⟩
theorem screen_RIGHTS_44 (law : a.Lawful) (F : a.Frank) (C : a.Clear) (S : Screen a L) (W : a.AtWorst named) : RIGHTS_44 a L := by
  intro me h p w T ti row full late few en en' v before after
  have a0 := screen_on law F C S me ti en; have a1 := screen_on law F C S me late.1 en'
  have ⟨x, y⟩ := W ti row late (fun _ => full.unheard late) few v
  show _ → L.place (L.on me _) w p v .manage = L.place (L.on me _) w p v .manage ∨ ∃ b, L.place (L.on me _) w p v .manage = _
  show (L.place (L.on me _) w p v .manage = _ ∨ L.place (L.on me _) w p v .manage = _) → _
  rw [a0.place v .manage, a1.place v .manage]; exact places x y
/-- And word for word, where whoever is out can change nothing whatever somebody had named. -/
theorem screen_RIGHTS_44_wished (law : a.Lawful) (F : a.Frank) (C : a.Clear) (S : Screen a L) (W : a.AtWorst true) : RIGHTS_44_wished a L := by
  intro me h p w T ti row late few en en' v before after
  have a0 := screen_on law F C S me ti en; have a1 := screen_on law F C S me late.1 en'
  have ⟨x, y⟩ := W ti row late nofun few v
  show _ → L.place (L.on me _) w p v .manage = L.place (L.on me _) w p v .manage ∨ ∃ b, L.place (L.on me _) w p v .manage = _
  show (L.place (L.on me _) w p v .manage = _ ∨ L.place (L.on me _) w p v .manage = _) → _
  rw [a0.place v .manage, a1.place v .manage]; exact places x y
theorem screen_Alike (law : a.Lawful) (F : a.Frank) (C : a.Clear) (S : Screen a L) (G : a.AnyGroup) : Alike_ a L := by
  intro me h p w D v ti en s ne nd le all nv
  have sh := screen_on law F C S me ti en
  have g : Agree p h (onlyPart h p) := fun f i => (only_agrees h p f i).symm
  have sure : ∀ d ∈ D, a.now (onlyPart h p) d p .manage ∧ ¬ a.open_ (onlyPart h p) d p .manage := fun d m =>
    have ⟨n, o⟩ := place_yes.mp ((sh.place d .manage).symm.trans (all d m).1)
    ⟨(((law.near g).2.2 d).2 .manage).mp n, fun z => o (((law.nearby g d).1 .manage).mpr z)⟩
  have ⟨x, y⟩ := G (only_timely ti) ne nd le sure nv
  constructor
  · have ⟨_, each, so⟩ := x; exact (sh.can _ _).mpr (said_can law C each (fun d m => (all d m).2) so)
  · intro no
    have ⟨_, each, so⟩ := y fun o => by
      have := (sh.whose (some v)).mpr ((F.whose.1 g _).mpr o)
      rw [show L.whose (L.on me h) w p (some v) = false from no] at this; cases this
    exact (sh.can _ _).mpr (said_can law C each (fun d m => (all d m).2) so)
end

section
variable {K : Nat → Kind} {a : Deciding} {o : Placing} {h k : List Fact} {p : Part}
theorem same_more (s : Same h k) (l : List Fact) : Same (l ++ h) (l ++ k) := fun f => by rw [List.mem_append, List.mem_append, s f]
/-- The same is asked first on every device that has the same. -/
theorem signs_same (law : a.Lawful) (C : a.Clear) (s : Same h k) {D : List Who} {l : List Fact} (x : a.Signs D p h l) : a.Signs D p k l := by
  induction x with
  | none => exact .none
  | more l u x _ by_ w nr pr ih =>
    have sl : Same (l ++ h) (l ++ k) := fun f => by rw [List.mem_append, List.mem_append, s f]
    exact .more l u x ih by_ w nr ⟨pr.here, (law.device (sl.agrees everywhere) _ _).mp pr.signs, fun n m => pr.cites n ((C.cites_near (sl.agrees _) _ _ n).mpr m), fun t a wo n => pr.hears t ⟨(sl _).mpr a.1, a.2⟩ wo n, pr.itself,
      fun t a => pr.new t ⟨a.1.imp (sl _).mpr fun ⟨x, l', m⟩ => ⟨x, l', (sl _).mpr m⟩, a.2⟩⟩
theorem decided_same (law : a.Lawful) (s : Same h k) (v : Who) (r : Record) : a.Decided h p v r → a.Decided k p v r := fun ⟨hr, e, n, c, z⟩ => ⟨⟨(s _).mp hr.1, hr.2⟩, e, n, ((law.near (s.agrees p)).1 r n).mp c, z⟩
theorem had_same (law : a.Lawful) (s : Same h k) {w : Who} {x : Right} (y : a.Had h w x) : a.Had k w x := by
  have here_ : ∀ {r}, Here h r → Here k r := fun i => ⟨(s _).mp i.1, i.2⟩
  have took : ∀ {t}, a.TookOver h t → a.TookOver k t := fun ⟨u, y, d, c, z⟩ => ⟨u, y, d, ((law.near (s.agrees u.part)).1 u (.inl rfl)).mp c, z⟩
  have heir : ∀ {p w}, a.Heir h p w → a.Heir k p w := fun x => by
    induction x with
    | first w is => exact .first w is
    | handed t w q l hs b _ ih => exact .handed t w q l (here_ hs) b ih
    | followed t w d hs b _ to ih => exact .followed t w d (here_ hs) b ih (took to)
  induction y with
  | first w x is => exact .first w x is
  | given u w x v hs b' is _ _ t ih =>
    obtain ⟨v', e, z⟩ := is
    refine .given u w x v (here_ hs) b' ⟨v', e, ?_⟩ t ih
    cases v' <;> first | exact z | exact ⟨z.1, z.2.imp fun _ => heir⟩ | exact ⟨z.1, z.2.1, took z.2.2⟩ | exact ⟨let ⟨t, c, k, ht, y⟩ := z.1; ⟨t, c, k, here_ ht, y⟩, z.2⟩
  | manages w x _ ih => exact .manages w x ih
theorem ousts_same (law : a.Lawful) (C : a.Clear) (s : Same h k) {v : Who} {D : List Who} {l : List Fact} (x : a.Ousts h p v D l) : a.Ousts k p v D l :=
  have sl := same_more s l
  ⟨x.1, signs_same law C s x.2.1, fun u z => x.2.2.1 u (((law.nearby (sl.agrees p) u).1 .manage).mpr z), fun z => x.2.2.2 ((((law.near (sl.agrees p)).2.2 v).2 .manage).mpr z)⟩
theorem stuck_same (law : a.Lawful) (C : a.Clear) (s : Same h k) {v : Who} (x : a.Stuck h p v) : a.Stuck k p v := by
  obtain ⟨⟨D, l, o⟩, all⟩ := x
  refine ⟨⟨D, l, ousts_same law C s o⟩, fun D l o => ?_⟩
  have sl := same_more s l
  obtain ⟨T, t1, t2, t3, u, ou⟩ := all D l (ousts_same law C s.symm o)
  have sT := same_more sl (T.map .record)
  exact ⟨T, fun t m => ⟨(t1 t m).1, (t1 t m).2.1.imp id fun z x y => z x (had_same law sl.symm y), (t1 t m).2.2⟩, fun t m r a => t2 t m r ⟨(sl _).mpr a.1, a.2⟩, t3.imp fun _ q r a => q r ⟨(sT _).mpr a.1, a.2⟩, u, ((law.nearby (sT.agrees p) u).1 .manage).mp ou⟩
theorem warnings_same (law : a.Lawful) (C : a.Clear) (s : Same h k) (me v : Who) : warnings a h me v p = warnings a k me v p := by
  unfold warnings
  have sweeps : ∀ {h k : List Fact}, Same h k → a.Sweeps h p v → a.Sweeps k p v := fun {h k} s ⟨u, ne, n, t, d, w, y, no⟩ =>
    ⟨u, ne, (((law.near (s.agrees p)).2.2 u).2 .manage).mp n, t, d, w, y, fun z => no ((((law.near ((same_more s [.record t]).agrees p)).2.2 u).2 .manage).mpr z)⟩
  congr 1
  · exact propext ⟨sweeps s, sweeps s.symm⟩
  · exact propext (and_congr_right fun _ => forall_congr' fun u => imp_congr (or_congr (((law.near (s.agrees p)).2.2 u).2 .manage) ((law.nearby (s.agrees p) u).1 .manage)) (or_congr .rfl (forall_congr' fun d => not_congr (law.device (s.agrees everywhere) u d))))
  · exact funext fun n => propext (and_congr_right fun _ => exists_congr fun r => and_congr_left fun _ => ⟨decided_same law s v r, decided_same law s.symm v r⟩)
  · exact propext (and_congr_right fun _ => ⟨stuck_same law C s, stuck_same law C s.symm⟩)
theorem told_asks (law : a.Lawful) (C : a.Clear) (me : Owner) (h k : List Fact) (s : Same h k) (w : Nat) (q : Request) (d : Name) :
    (asTold K a o).ask ((asTold K a o).on me h) w q d = (asTold K a o).ask ((asTold K a o).on me k) w q d := by
  obtain ⟨g, sg, rg, hg⟩ := told_on (K := K) (a := a) (o := o) me h
  obtain ⟨g', sg', rg', hg'⟩ := told_on (K := K) (a := a) (o := o) me k
  rw [rg, rg']; show toldReply a _ q = toldReply a _ q
  unfold toldReply; show (match q.ousts me.who with | some (v, p) => _ | none => _) = _
  cases e : q.ousts me.who with
  | none => rfl
  | some x => show orElseNo (warnings a (held a me _) me.who x.1 x.2) = orElseNo (warnings a (held a me _) me.who x.1 x.2); rw [hg, hg', warnings_same law C (fun f => (sg f).trans ((s f).trans (sg' f).symm))]
/-- What is answered to somebody who wants this person to manage no more. -/
theorem told_reply (law : a.Lawful) (C : a.Clear) (me : Owner) (h : List Fact) {q : Request} {v : Who} (e : q.ousts me.who = some (v, p)) (w : Nat) (d : Name) :
    (asTold K a o).ask ((asTold K a o).on me h) w q d = orElseNo (warnings a h me.who v p) := by
  obtain ⟨g, sg, rg, hg⟩ := told_on (K := K) (a := a) (o := o) me h
  rw [rg]; show toldReply a _ q = _
  unfold toldReply; show (match q.ousts me.who with | some (v, p) => _ | none => _) = _
  rw [e]; show orElseNo (warnings a (held a me _) me.who v p) = _; rw [hg, warnings_same law C sg]
theorem orElse_first {l : List Before} {x : Before} (m : x ∈ l) : orElseNo l = .first l := by cases l with | nil => cases m | cons a l => rfl
theorem first_of {l bs : List Before} (e : orElseNo l = .first bs) : bs = l := by cases l with | nil => cases e | cons a l => cases e; rfl
theorem lines_RIGHTS_19 (law : a.Lawful) (C : a.Clear) : RIGHTS_19 a (asTold K a o) := by
  classical
  intro me h p win v q d ti _ _ e ne some_
  have : ∃ l : List Name, ∀ n, n ∈ l ↔ v ≠ me.who ∧ ∃ r, a.Decided h p v r ∧ r.name = n :=
    ⟨((h.filterMap fun | .record r => some r | _ => none).filter fun r => decide (a.Decided h p v r)).map (·.name), fun n => by
      simp only [List.mem_map, List.mem_filter, decide_eq_true_eq]
      exact ⟨fun ⟨r, ⟨_, x⟩, e⟩ => ⟨ne.symm, r, x, e⟩, fun ⟨_, r, x, e⟩ => ⟨r, ⟨List.mem_filterMap.mpr ⟨.record r, x.1.1, rfl⟩, x⟩, e⟩⟩⟩
  have ⟨y, ey, all⟩ := pick_there this
  have m : Before.alsoChanges y ∈ warnings a h me.who v p := by
    unfold warnings warnIf; refine List.mem_append_left _ (List.mem_append_right _ ?_)
    have ⟨r, x⟩ := some_
    rw [ite_eq_left ⟨r.name, ne.symm, r, x, rfl⟩, ey]; exact .head _
  exact ⟨_, y, (told_reply law C me h e win d).trans (orElse_first m), m, fun n => (all n).trans (and_iff_right ne.symm)⟩
theorem lines_RIGHTS_45 (law : a.Lawful) (C : a.Clear) : RIGHTS_45 a (asTold K a o) := by
  classical
  intro me h p win v q d ti _ _ e ne
  have ask := told_reply (K := K) (o := o) law C me h e win d
  have mem : Before.couldDispute v ∈ warnings a h me.who v p ↔ a.Stuck h p v := by
    unfold warnings warnIf
    constructor
    · intro m
      rcases List.mem_append.mp m with m | m
      · rcases List.mem_append.mp m with m | m
        · rcases List.mem_append.mp m with m | m <;> split at m <;> first | (cases m; done) | (cases List.mem_singleton.mp m)
        · split at m <;> first | (cases m; done) | (cases List.mem_singleton.mp m)
      · split at m
        · rename_i x; exact x.2
        · cases m
    · intro s; refine List.mem_append_right _ ?_
      rw [ite_eq_left ⟨ne.symm, s⟩]; exact .head _
  exact ⟨fun ⟨bs, e', m⟩ => mem.mp (first_of (ask.symm.trans e') ▸ m), fun s => ⟨_, ask.trans (orElse_first (mem.mpr s)), mem.mpr s⟩⟩
theorem lines_RIGHTS_45_devices (law : a.Lawful) (C : a.Clear) : RIGHTS_45_devices a (asTold K a o) := by
  classical
  intro me h p win v q d ti _ e
  have ask := told_reply (K := K) (o := o) law C me h e win d
  have mem : Before.couldTake v ∈ warnings a h me.who v p ↔ a.Sweeps h p v := by
    unfold warnings warnIf
    constructor
    · intro m
      rcases List.mem_append.mp m with m | m
      · rcases List.mem_append.mp m with m | m
        · rcases List.mem_append.mp m with m | m
          · split at m
            · assumption
            · cases m
          · split at m <;> first | (cases m; done) | (cases List.mem_singleton.mp m)
        · split at m <;> first | (cases m; done) | (cases List.mem_singleton.mp m)
      · split at m <;> first | (cases m; done) | (cases List.mem_singleton.mp m)
    · intro s; refine List.mem_append_left _ (List.mem_append_left _ (List.mem_append_left _ ?_))
      rw [ite_eq_left s]; exact .head _
  constructor
  · rintro ⟨bs, e, m⟩; rw [ask] at e; rw [first_of e] at m; exact mem.mp m
  · intro s; have m := mem.mpr s; exact ⟨_, ask.trans (orElse_first m), m⟩
theorem lines_RIGHTS_14_told (law : a.Lawful) (F : a.Frank) (C : a.Clear) : RIGHTS_14_told a (asTold K a o) := by
  classical
  constructor
  · intro me h p win q d ti _ only _ e
    have m : Before.lastWhoCan .manage ∈ warnings a h me.who me.who p := by
      unfold warnings warnIf; refine List.mem_append_left _ (List.mem_append_left _ (List.mem_append_right _ ?_))
      rw [ite_eq_left ⟨rfl, only⟩]; exact .head _
    exact ⟨_, (told_reply law C me h e win d).trans (orElse_first m), m⟩
  · intro me h p w ti en
    have sh := screen_on law F C (lines_Screen (K := K) (o := o) F C) me ti en
    have ⟨v, n⟩ := C.manned (p := p) (h := h)
    exact ⟨v, fun e => place_some.mpr (.inl n) ((sh.place v .manage).symm.trans e)⟩

/-! ## Who has not confirmed, and what is beyond dispute -/

/-- Somebody holds a right where the word of this name is said, and has not confirmed it. `me` may know of it. -/
def NotYet (a : Deciding) (h : List Fact) (me : Who) (n : Name) (v : Who) : Prop :=
  ∃ r, Here h r ∧ r.name = n ∧ r.isWord ∧ a.Entitled h me r.part ∧ (∃ q x, Near q r.part ∧ (x = .read → ¬ a.anyone q) ∧ (a.now h v q x ∨ a.open_ h v q x)) ∧ ¬ a.Knows h r v
theorem knows_same (law : a.Lawful) (s : Same h k) {r : Record} {v : Who} (x : a.Knows h r v) : a.Knows k r v := let ⟨m, ⟨hm, me⟩, e, w, d, z⟩ := x; ⟨m, ⟨⟨(s _).mp hm.1, hm.2⟩, me⟩, e, w, d.imp (((law.near (s.agrees m.part)).2.1 m rfl).2.mp) (fun ⟨w, b, t, c⟩ => ⟨w, b, t, ((law.near (s.agrees m.part)).1 m (.inl rfl)).mp c⟩), z⟩
theorem notYet_same (law : a.Lawful) (s : Same h k) {me : Who} {n : Name} {v : Who} (x : NotYet a h me n v) : NotYet a k me n v :=
  let ⟨r, hr, e, w, en, ⟨q, x, nq, no, z⟩, nk⟩ := x
  ⟨r, ⟨(s _).mp hr.1, hr.2⟩, e, w, (entitled_same law s me).mp en, ⟨q, x, nq, no, z.imp (((law.near (s.agrees q)).2.2 v).2 x).mp ((law.nearby (s.agrees q) v).1 x).mp⟩, fun y => nk (knows_same law s.symm y)⟩
theorem change_same (s : Same h k) {r : Record} (x : a.Change h p r) : a.Change k p r := ⟨⟨(s _).mp x.1.1, x.1.2⟩, x.2⟩
theorem moment_same (s : Same h k) (r : Record) : Same (a.moment h p r) (a.moment k p r) := fun f => by
  unfold Deciding.moment; rw [List.mem_filter, List.mem_filter, s f]
  refine and_congr_right fun _ => ?_
  cases f with
  | record u => simp only [decide_eq_true_eq]; exact ⟨fun z c => z (change_same s.symm c), fun z c => z (change_same s c)⟩
  | _ => exact .rfl
theorem seconded_same (law : a.Lawful) (F : a.Frank) (s : Same h k) {r : Record} {P Q : Who → Prop} (pq : ∀ v, P v → Q v) (x : a.SecondedBy h p r P) : a.SecondedBy k p r Q := by
  have sm := moment_same (a := a) (p := p) s r
  have now_ := fun v => ((law.near (sm.agrees p)).2.2 v).2 .manage
  have own_ := F.whose.1 (sm.agrees p)
  refine x.imp (fun ⟨o, ow, k, z⟩ => ⟨o, (own_ _).mp ow, knows_same law s k, pq o z⟩) (Or.imp (fun ⟨⟨all, yes, ia, na, ny, my, l, two⟩, th⟩ =>
    ⟨⟨all, yes, fun v => (ia v).trans (and_congr (now_ v) (not_congr (own_ _))), na, ny, fun v m => ⟨(my v m).1, knows_same law s (my v m).2.1, pq v (my v m).2.2⟩, l, two⟩, fun o ow => (((law.near (s.agrees p)).2.2 o).2 .manage).mp (th o ((own_ _).mpr ow))⟩) fun ⟨o, one, th, z⟩ => ⟨o, fun v n => one v ((now_ v).mpr n), (((law.near (s.agrees p)).2.2 o).2 .manage).mp th, pq o z⟩)
theorem firm_same (law : a.Lawful) (F : a.Frank) (s : Same h k) {r : Record} (x : a.Firm h p r) : a.Firm k p r := by
  obtain ⟨⟨c, last⟩, all⟩ := x
  refine ⟨⟨change_same s c, fun t y => last t (change_same s.symm y)⟩, fun T ⟨t1, t2, t3, t4⟩ un hon v => ?_⟩
  have sT := same_more s (T.map .record)
  have now_ := fun {h k : List Fact} (s : Same h k) (v : Who) => ((law.near (s.agrees p)).2.2 v).2 .manage
  have open_ := fun {h k : List Fact} (s : Same h k) (v : Who) => (law.nearby (s.agrees p) v).1 .manage
  have ⟨x, y⟩ := all T ⟨t1.imp fun _ q r a => q r ⟨(sT _).mp a.1, a.2⟩, fun t m => have ⟨a1, a2, a3⟩ := t2 t m; ⟨a1, fun z => a2 ((now_ s _).mp z), fun z => a3 ((open_ s _).mp z)⟩, fun t m r a => t3 t m r ⟨(s _).mp a.1, a.2⟩, t4⟩
    nofun (fun u cu ku => seconded_same law F s.symm (fun v hv t m e w hw => hv t m e w ⟨(s _).mp hw.1, hw.2⟩) (hon u (change_same s cu) (seconded_same law F s (fun _ => id) ku))) v
  exact ⟨(now_ sT v).symm.trans (x.trans (now_ s v)), (open_ sT v).symm.trans (y.trans (open_ s v))⟩
theorem lines_RIGHTS_42 (law : a.Lawful) (F : a.Frank) (C : a.Clear) {named : Bool} (W : a.HalfIsEnough named) : RIGHTS_42 a (asTold K a o) := by
  classical
  intro me h p w ti en s
  obtain ⟨g, sg, rg, hg⟩ := told_on (K := K) (a := a) (o := o) me h
  have es : s = (me, [Library.bundle me h]) := rg
  have firm_ : ∀ n, (asTold K a o).firm s w p n = true ↔ ∃ r, r.name = n ∧ a.Firm h p r := fun n => by
    rw [es]; refine so_iff.trans ?_
    show a.Entitled (held a me _) w p ∧ (∃ r, r.name = n ∧ a.Firm (held a me _) p r) ↔ _
    rw [hg]; exact (and_iff_right ((entitled_same law sg w).mpr en)).trans (exists_congr fun r => and_congr_right fun _ => ⟨firm_same law F sg, firm_same law F sg.symm⟩)
  refine ⟨fun r v hr wd one em => ?_, fun r last row full all => (firm_ _).mpr ⟨r, rfl, last, fun T late _ => W ti row all T late fun _ => full.unheard late⟩, fun r hr one => (firm_ _).trans ⟨fun ⟨u, eu, fu⟩ => (one u r fu.1.1.1 hr eu) ▸ fu, fun x => ⟨r, rfl, x⟩⟩, fun r last one f T late hon en' v => ?_⟩
  · have : ∃ l : List Who, ∀ v, v ∈ l ↔ NotYet a g me.who r.name v := by
      refine ⟨(peopleOf a g).filter fun v => decide (NotYet a g me.who r.name v), fun v => ?_⟩
      rw [List.mem_filter, decide_eq_true_eq]
      refine ⟨And.right, fun x => ⟨?_, x⟩⟩
      obtain ⟨_, _, _, _, _, ⟨q, x, _, no, z⟩, _⟩ := x
      exact had_listed ((z.elim F.source.1 C.placed : a.Had g v x ∨ x = .read ∧ a.anyone q).resolve_right fun z => no z.1 z.2)
    have ⟨y, ey, all⟩ := pick_there this
    have e : (asTold K a o).unconfirmed s r.name = y := by
      rw [es]; show (pick fun l : List Who => ∀ v, v ∈ l ↔ NotYet a (held a me _) me.who r.name v).getD [] = y; rw [hg, ey]; rfl
    rw [e]
    refine (all v).trans (Iff.trans ⟨notYet_same law sg, notYet_same law sg.symm⟩ ⟨fun ⟨u, hu, un, _, _, z, nk⟩ => ?_, fun ⟨z, nk⟩ => ⟨r, hr, rfl, wd, em, z, nk⟩⟩)
    cases one u r hu hr un; exact ⟨z, nk⟩
  · obtain ⟨u, eu, fu⟩ := (firm_ _).mp f
    cases one u r fu.1.1.1 last.1.1 eu
    have ⟨x, y⟩ := fu.2 T late nofun hon v
    have S := lines_Screen (K := K) (o := o) F C
    show (asTold K a o).place _ w p v .manage = (asTold K a o).place _ w p v .manage
    rw [(screen_on law F C S me late.1 en').place v .manage, (screen_on law F C S me ti en).place v .manage]
    unfold Deciding.placeOf; rw [propext x, propext y]
end

section
variable (a : Deciding)
/-- RIGHTS-46, first half, of whoever decides: fewer than it takes can do nothing, with whatever friends they invent. -/
def Deciding.OneAlone : Prop := ∀ {h p} {C : Who → Prop} {x}, Timely h → (∀ l : List Who, l.Nodup → (∀ v ∈ l, C v ∧ a.LetIn h p C v) → l.length < a.takes) → ¬ C x → a.now [] x p .manage → (∀ s, Here h s → s.part = a.saidIn p .manage → ¬ C s.who → ¬ s.against x) →
  (∀ o, a.owner [] p (some o) → ¬ C o) → (∀ s, Here h s → ¬ C s.who → ∀ c k l, C c → s.body ≠ .says (.hand c k l)) →
    (∀ v, a.now h v p .manage ∨ a.open_ h v p .manage → a.LetIn h p C v) ∧ ∀ v, a.now [] v p .manage → ¬ (a.now h v p .manage ∧ ¬ a.open_ h v p .manage) → ∃ r, Here h r ∧ r.part = a.saidIn p .manage ∧ r.against v ∧ (¬ C r.who ∨ r.who = v)
/-- And its last: what one alone has said changes nobody's place. -/
def Deciding.FirstWord : Prop := ∀ {h p r v}, Timely h → a.Undisputed h p → a.now h r.who p .manage → (∃ u, u ≠ r.who ∧ a.now h u p .manage) → ¬ a.owner h p (some r.who) → ¬ a.owner h p (some v) → v ≠ r.who → r.part = a.saidIn p .manage → a.Proper h r .manage →
  (r.body = .says (.give v .manage [] []) ∨ ∃ l, r.body = .says (.stop v .manage l)) → (∀ u, Here h u → u.part = r.part → (∀ t l, u.body ≠ .says (.give v .manage t l)) ∧ ∀ l, u.body ≠ .says (.stop v .manage l)) →
    ∀ u, (a.now (.record r :: h) u p .manage ↔ a.now h u p .manage) ∧ ¬ a.open_ (.record r :: h) u p .manage
/-- RIGHTS-40, second half: the present list is all that anybody has to know. -/
def Deciding.PresentList : Prop := ∀ {h k p} {F : List Record}, Timely (F.map .record ++ h) → Timely (F.map .record ++ k) → a.Undisputed h p → a.Undisputed k p → (∀ v, a.now h v p .manage ↔ a.now k v p .manage) → (∀ o, a.owner h p o ↔ a.owner k p o) →
  a.NoWish h p → a.NoWish k p → (∀ f ∈ F, f.doc = home ∧ f.part = a.saidIn p .manage ∧ ∀ r, Here h r ∨ Here k r → r.name ≠ f.name ∧ f.name ∉ r.told ∧ (r.isWord → Near f.part r.part → r.name ∈ f.heard)) →
    (∀ f ∈ F, a.acts h f.who f.device ∧ a.acts k f.who f.device ∧ f.shown = none ∧ ∀ v, f.body = .says v → v.lone = true) → ∀ v, let x := F.map .record ++ h; let y := F.map .record ++ k
      (a.now x v p .manage ∧ ¬ a.open_ x v p .manage ↔ a.now y v p .manage ∧ ¬ a.open_ y v p .manage) ∧ (¬ a.now x v p .manage ∧ ¬ a.open_ x v p .manage ↔ ¬ a.now y v p .manage ∧ ¬ a.open_ y v p .manage)
end
section
variable {a : Deciding} {L : Library}
theorem screen_RIGHTS_46 (law : a.Lawful) (F : a.Frank) (C : a.Clear) (S : Screen a L) (many : 1 < a.takes → a.OneAlone ∧ a.AnyGroup ∧ a.FirstWord) : RIGHTS_46 a L := by
  intro two
  have ⟨one, group, word⟩ := many two
  refine ⟨fun me h p w B x ti en less nx fx stays own hands => ?_, screen_Alike law F C S group, fun me h p w r v ti un n other no nv ne at_ pr bd new en en' u => ?_⟩
  · have sh := screen_on law F C S me ti en
    have ⟨a1, a2⟩ := one ti less nx fx stays own hands
    exact ⟨fun v z => a1 v (place_some.mp fun e => z ((sh.place v .manage).trans e)), fun v fv z => a2 v fv fun k => z ((sh.place v .manage).trans (place_yes.mpr k))⟩
  · have ⟨x, y⟩ := word ti un n other no nv ne at_ pr bd new u
    have ti1 : Timely (.record r :: h) := timely_with ti (fun u a => pr.new u ⟨.inl a.1, a.2⟩) pr.itself
    show L.place _ w p u .manage = L.place _ w p u .manage
    rw [(screen_on law F C S me ti1 en').place u .manage, (screen_on law F C S me ti en).place u .manage]
    unfold Deciding.placeOf; rw [propext x, ite_eq_right y, ite_eq_right (un.1 u)]
theorem screen_RIGHTS_40 (law : a.Lawful) (F : a.Frank) (C : a.Clear) (S : Screen a L) (G : a.AnyGroup) (P : a.PresentList) : RIGHTS_40 a L := by
  refine ⟨screen_Alike law F C S G, fun me h k p w Fs th tk uh uk same own nh nk after dev eh ek v => ?_⟩
  have a1 := screen_on law F C S me th eh; have a2 := screen_on law F C S me tk ek
  have ⟨x, y⟩ := P th tk uh uk same own nh nk after dev v
  show (L.place _ w p v .manage = _ ↔ L.place _ w p v .manage = _) ∧ (L.place _ w p v .manage = _ ↔ L.place _ w p v .manage = _)
  rw [a1.place v .manage, a2.place v .manage]
  exact ⟨place_yes.trans (x.trans place_yes.symm), place_no.trans (y.trans place_no.symm)⟩
end

/-! ## Managers in ranks -/

section
variable (g : Grouping)
theorem ranks_same {h : List Fact} {p : Part} {T : List Record} (late : (ranks g).Late h p T) (v : Who) (x : Right) : (ranks g).now (T.map .record ++ h) v p x ↔ (ranks g).now h v p x :=
  Ranks.has_all (ranks_late g (fun t m => ⟨(late.2.1 t m).1, (late.2.1 t m).2.1⟩) fun t m r a => have ⟨n1, n2, n3, _⟩ := late.2.2.1 t m r a; ⟨n1, n2, n3⟩) v none x
/-- **Whoever is out can change nothing**, whatever date it claims, and also if somebody had named it. So in ranks everything is beyond dispute that counts, and nobody has to confirm it. -/
theorem ranks_atWorst : (ranks g).AtWorst true := fun _ _ late _ _ v =>
  ⟨fun k => .inl ⟨(ranks_same g late v .manage).mpr k.1, id⟩, fun k => .inl ⟨fun z => k.1 ((ranks_same g late v .manage).mp z), id⟩⟩
/-- Nobody can ever make it undecided. So nobody is warned of that. -/
theorem ranks_never_stuck {h : List Fact} {p : Part} {v : Who} : ¬ (ranks g).Stuck h p v := fun ⟨⟨D, l, o⟩, all⟩ => let ⟨_, _, _, _, _, z⟩ := all D l o; z.elim
theorem ranks_half : (ranks g).HalfIsEnough true := fun _ _ _ _ late _ _ v => ⟨ranks_same g late v .manage, .rfl⟩
end

/-! ## Whom nobody has to fear -/

/-- **If the others can put somebody out so that each change was confirmed by more than half without them, nobody is warned** (RIGHTS-45). So whoever is warned of was there when somebody came in whom too few others have confirmed: they began the document alone, or were one of two. -/
theorem not_stuck {a : Deciding} (F : a.Frank) {h : List Fact} {p : Part} {v : Who} {D : List Who} {l : List Fact} (o : a.Ousts h p v D l) (firm : a.Steady false (l ++ h) p)
    (others : ∀ s, a.Change (l ++ h) p s → a.SecondedBy (l ++ h) p s fun w => w ≠ v ∧ a.Had (l ++ h) w .manage) : ¬ a.Stuck h p v := fun ⟨_, all⟩ => by
  obtain ⟨T, t1, t2, t3, u, ou⟩ := all D l o
  have out : ∀ t ∈ T, ¬ a.now (l ++ h) t.who p .manage := fun t m n => by
    rcases (t1 t m).2.1 with e | e
    · exact o.2.2.2 (e ▸ n)
    · exact (F.source.1 n).elim (e _) fun z => nomatch z.1
  have late : a.Late (l ++ h) p T := ⟨t3, fun t m => ⟨(t1 t m).1, out t m, o.2.2.1 _⟩, fun t m r a => have ⟨n1, n2⟩ := t2 t m r a
    ⟨n1, fun z => n2 (by unfold Record.told; simp [z]), fun z => n2 (by unfold Record.told; simp [z]), fun z => n2 (by unfold Record.told; simp [z])⟩, fun t m => (t1 t m).2.2⟩
  -- Whoever confirmed something once managed, and so is no invented friend.
  have honest : ∀ s, a.Change (l ++ h) p s → a.SecondedBy (l ++ h) p s (Honest (l ++ h) (a.saidIn p .manage) T) := fun s c => by
    have good : ∀ {w}, w ≠ v ∧ a.Had (l ++ h) w .manage → Honest (l ++ h) (a.saidIn p .manage) T w := fun ⟨ne, hd⟩ t m e => ((t1 t m).2.1.elim (fun z => ne (e.symm.trans z)) fun z => z _ (e ▸ hd)).elim
    exact (others s c).imp (fun ⟨w, ow, k, z⟩ => ⟨w, ow, k, good z⟩) (Or.imp (fun ⟨⟨al, yes, ia, na, ny, my, le, two⟩, th⟩ => ⟨⟨al, yes, ia, na, ny, fun w m => ⟨(my w m).1, (my w m).2.1, good (my w m).2.2⟩, le, two⟩, th⟩) fun ⟨w, one, th, z⟩ => ⟨w, one, th, good z⟩)
  exact o.2.2.1 u (((firm T late (fun _ r a _ t m k => (t2 t m r a).2 (by unfold Record.told; simp [k])) fun s c _ => honest s c) u).2.mp ou)
end Ecrdt.One
