import Coming2
/-! **What `entries` says of itself is so, and what a device writes has the force that it should have**, for whatever says `Deciding.Ground` of itself. -/
namespace Ecrdt.One
section
variable {a : Deciding} {h k : List Fact} {p : Part} {w : Who} {x : Right} {r s : Record}

/-! ## What it says of itself is so -/

/-- What somebody rests on who rests on this. -/
theorem Leans.trans {t : Record} {n : Name} (l : Leans h r t.name) (ht : Here h t) (near : Near r.part t.part) (wt : t.isWord) (m : Leans h t n) : Leans h r n := by
  induction m with
  | own n m => exact .on t n ht near wt l m
  | on g n hg ng wg _ m ih => exact .on g n hg (by rcases ng with e | e
                                                   · rw [e]; exact near
                                                   · exact .inr e) wg ih m
/-- What can have a say about something on which `r` rests can have one about `r`. -/
theorem could_on {t u : Record} (l : Leans h r t.name) (ht : Here h t) (near : Near r.part t.part) (wt : t.isWord) (c : a.Could h u t) : a.Could h u r := by
  rcases c with ⟨v, b, i | ⟨q, hq, wq, lq, i⟩ | o⟩ | m | z
  · exact .inl ⟨v, b, .inr (.inl ⟨t, ht, wt, l, i⟩)⟩
  · exact .inl ⟨v, b, .inr (.inl ⟨q, hq, wq, l.trans ht near wt lq, i⟩)⟩
  · exact .inl ⟨v, b, .inr (.inr o)⟩
  · exact .inr (.inl (l.trans ht near wt m))
  · exact .inr (.inr z)
/-- **What can decide about somebody who came by an invitation.** It is about them, or about who manages, or about somebody on whose word what they did rests. Or it is about whether somebody who manages may let people in. -/
theorem entries_about (B : a.Ground) {h : List Fact} {s r : Record} {x : Right} (ws : s.isWord) (ch : ¬ ((desk a (.record s :: h) r.part).ByEntry r x ↔ (desk a h r.part).ByEntry r x)) : a.Touches h s r ∨ a.Reaches h s r := by
  have L := B.lawful
  refine Classical.byContradiction fun no => ?_
  have ⟨no, nr⟩ := not_or.mp no
  have ⟨n1, n2⟩ := not_or.mp no
  have ⟨n2, n3⟩ := not_or.mp n2
  obtain ⟨v, bs⟩ := ws
  have no1 : ¬ a.Aims r.who v := fun i => n1 ⟨v, bs, .inl i⟩
  have no2 : ∀ t, Here h t → t.isWord → Leans (.record s :: h) r t.name → ¬ a.Aims t.who v := fun t ht wt l i => n1 ⟨v, bs, .inr (.inl ⟨t, ht, wt, l, i⟩)⟩
  have no3 : ∀ q y, v.over q y → a.joint y .admit → ¬ a.Had h q .manage := fun q y o j i => n1 ⟨v, bs, .inr (.inr ⟨q, y, o, j, i⟩)⟩
  have ws : s.isWord := ⟨v, bs⟩
  -- So it is a word about somebody's right, and not about who manages.
  have about : (∃ q y, v.over q y) ∨ (∀ q y, ¬ v.over q y) ∧ v.rules = false := by
    by_cases o : ∃ q y, v.over q y
    · exact .inl o
    · have o := fun q y i => o ⟨q, y, i⟩
      refine .inr ⟨o, Bool.eq_false_iff.mpr fun e => no1 ?_⟩
      cases v <;> first | exact absurd ⟨rfl, rfl⟩ (o _ _) | exact e
  have far : ∀ q y, v.over q y → ¬ a.joint y .manage := fun q y o j => no1 (by cases v <;> first | exact o.elim | (obtain ⟨rfl, rfl⟩ := o; exact .inr (.inr j)))
  have aims : ∀ t : Record, ∀ y, v.over t.who y → a.Aims t.who v := fun t y o => by cases v <;> first | exact o.elim | (obtain ⟨e, _⟩ := o; exact .inl e)
  -- What somebody rests on is not this word, and counts, and gives as much as before.
  have ns : ∀ t : Record, t.name = s.name → ¬ Leans (.record s :: h) r t.name := fun t e l => n2 (e ▸ l)
  have chain : ∀ t, Here (.record s :: h) t → t.part = r.part → t.isWord → Leans (.record s :: h) r t.name → Here h t ∧ (∀ x, a.may (.record s :: h) t x ↔ a.may h t x) ∧ (a.counts (.record s :: h) t ↔ a.counts h t) := fun t ht pt wt l => by
    have ne : t ≠ s := fun e => ns t (congrArg _ e) l
    have ht' : Here h t := (here_beside ne).mp ht
    have quiet : ∀ x, ¬ a.say h s t x := fun x sa => by
      rcases B.frank.about ws sa with (⟨v', b', i | ⟨u, hu, wu, lu, i⟩ | ⟨q, y, o, j, had⟩⟩ | l' | t') | ⟨sw, ow⟩
      · rw [bs] at b'; cases b'; exact no2 t ht' wt l i
      · rw [bs] at b'; cases b'; exact no2 u hu wu (l.trans ht (.inl pt) wt lu) i
      · rw [bs] at b'; cases b'; exact no3 q y o j had
      · exact n2 (l.trans ht (.inl pt) wt l')
      · exact n3 t'
      · refine nr ⟨sw, .inr ?_⟩
        rcases ow with e | ⟨u, hu, wu, z⟩
        · exact ⟨t, ⟨.inl ht.1, ht.2⟩, e, .inr (.inr (.inl l))⟩
        · exact ⟨u, hu, wu, z.imp id (could_on l ht (.inl pt) wt)⟩
    exact ⟨ht', fun x => (L.quiet ws (quiet x)).1, L.steady ws ne quiet⟩
  -- Who manages is as before.
  have mans : ∀ t, a.may (.record s :: h) t .manage ↔ a.may h t .manage := fun t => Classical.byContradiction fun c => by
    rcases B.manages ws c with ⟨v', b', ⟨q, y, o, j⟩ | ⟨no, ru⟩⟩ | t'
    · rw [bs] at b'; cases b'; exact far q y o j
    · rw [bs] at b'; cases b'; rcases about with ⟨q, y, o⟩ | ⟨_, e⟩
      · exact no q y o
      · rw [e] at ru; cases ru
    · exact n3 t'
  -- And so is every word but one by somebody of whom it is said that they may let people in.
  have count : ∀ t, t ≠ s → (∀ u z, t.body = .says u → u.takes = some z → ∀ y, v.over t.who y → a.joint y z → False) → (a.counts (.record s :: h) t ↔ a.counts h t) := fun t ne tk => Classical.byContradiction fun c => by
    rcases B.moved ws ne c with ⟨v', b', ⟨q, y, o, j | ⟨rfl, u, z, bu, tz, j⟩⟩ | ⟨no, ru⟩⟩ | t'
    · rw [bs] at b'; cases b'; exact far q y o j
    · rw [bs] at b'; cases b'; exact tk u z bu tz y o j
    · rw [bs] at b'; cases b'; rcases about with ⟨q, y, o⟩ | ⟨_, e⟩
      · exact no q y o
      · rw [e] at ru; cases ru
    · exact n3 t'
  -- It is none of the words about people who come.
  have none_ : ∀ v', v'.rules = true → (∀ q y, ¬ v'.over q y) → s.body ≠ .says v' := fun v' ru no e => by
    rw [bs] at e; cases e; rcases about with ⟨q, y, o⟩ | ⟨_, e⟩
    · exact no q y o
    · rw [e] at ru; cases ru
  have at_ : ∀ {t : Record} {v'}, t.body = .says v' → v'.rules = true → (∀ q y, ¬ v'.over q y) → (At (.record s :: h) r.part t ↔ At h r.part t) := fun b ru no => at_beside fun e => none_ _ ru no (e ▸ b)
  have use : ∀ u, (desk a (.record s :: h) r.part).use u ↔ (desk a h r.part).use u := fun u => and_congr_left fun ⟨_, _, _, b⟩ => at_ b rfl fun _ _ => id
  -- Whoever manages says as much as before.
  have strong : ∀ t v', t.body = .says v' → v'.takes = some .admit → v'.rules = true → (∀ q y, ¬ v'.over q y) →
      ((At (.record s :: h) r.part t ∧ a.counts (.record s :: h) t) ∧ a.may (.record s :: h) t .manage ↔ (At h r.part t ∧ a.counts h t) ∧ a.may h t .manage) := fun t v' b tk ru no => by
    rw [mans t]
    refine and_congr_left fun m => and_congr (at_ b ru no) (count t (fun e => none_ _ ru no (e ▸ b)) fun u z bu tz y o j => ?_)
    rw [b] at bu; cases bu; rw [tk] at tz; cases tz
    exact no3 _ y o j ((B.frank.source.2 m).resolve_right fun e => nomatch e.1)
  have regroup : ∀ {A B C D : Prop}, (A ∧ B ∧ C) ∧ D ↔ ((A ∧ B) ∧ D) ∧ C := by intro A B C D; constructor <;> intro x <;> simp_all
  have str : ∀ t, (desk a (.record s :: h) r.part).str t ↔ (desk a h r.part).str t := fun t => by
    show (_ ∧ _ ∧ _) ∧ _ ↔ (_ ∧ _ ∧ _) ∧ _
    rw [regroup, regroup]; exact and_congr_left fun ⟨_, _, b⟩ => strong t _ b rfl rfl fun _ _ => id
  have wst : ∀ t, (desk a (.record s :: h) r.part).wst t ↔ (desk a h r.part).wst t := fun t => by
    show (_ ∧ _ ∧ _) ∧ _ ↔ (_ ∧ _ ∧ _) ∧ _
    rw [regroup, regroup]; exact and_congr_left fun ⟨_, _, b⟩ => strong t _ b rfl rfl fun _ _ => id
  have ends : ∀ d l, (desk a (.record s :: h) r.part).ends r.who x d l ↔ (desk a h r.part).ends r.who x d l := fun d l => by
    refine ⟨fun ⟨z, c, y, b, j⟩ => ?_, fun ⟨z, c, y, b, j⟩ => ?_⟩
    all_goals
      have ne : d ≠ s := fun e => no1 (by rw [e, bs] at b; cases b; exact .inl rfl)
      have ct := count d ne fun u z bu tz y o j => far _ y o (by rw [b] at bu; cases bu; cases tz; exact j)
    · exact ⟨(at_beside ne).mp z, ct.mp c, y, b, j⟩
    · exact ⟨(at_beside ne).mpr z, ct.mpr c, y, b, j⟩
  have gone : ∀ m, (desk a (.record s :: h) r.part).gone r.who m ↔ (desk a h r.part).gone r.who m := by
    have ne : ∀ {d : Record} {l}, d.body = .says (.stop r.who .manage l) → d ≠ s := fun b e => no1 (by rw [e, bs] at b; cases b; exact .inl rfl)
    refine gone_like (fun d l b => ?_) fun _ _ _ _ _ _ _ _ _ b => at_beside (ne b)
    exact and_congr (at_beside (ne b)) (count d (ne b) fun u z bu tz y o j => far _ y o (by rw [b] at bu; cases bu; cases tz; exact j))
  -- And all that somebody rests on who came like that.
  have enters : ∀ m, m.name ∈ r.under → ((desk a (.record s :: h) r.part).Enters r.who x m ↔ (desk a h r.part).Enters r.who x m) := fun m mr => by
    unfold Entrance.Enters
    rw [Entrance.names_like use, Entrance.chosen_like use str]
    have adm : (desk a (.record s :: h) r.part).adm m ↔ (desk a h r.part).adm m := by
      refine ⟨fun ⟨z, c, u, w, b⟩ => ?_, fun ⟨z, c, u, w, b⟩ => ?_⟩
      · have ⟨y, _, e⟩ := chain m z.1 z.2 ⟨_, b⟩ (.own _ mr); exact ⟨⟨y, z.2⟩, e.mp c, u, w, b⟩
      · have ⟨_, _, e⟩ := chain m ⟨.tail _ z.1.1, z.1.2⟩ z.2 ⟨_, b⟩ (.own _ mr); exact ⟨⟨⟨.tail _ z.1.1, z.1.2⟩, z.2⟩, e.mpr c, u, w, b⟩
    refine exists_congr fun i => ?_
    by_cases go : (desk a h r.part).adm m ∧ (desk a h r.part).Names i m r.who
    case neg => exact ⟨fun ⟨_, z, y, _⟩ => absurd ⟨adm.mp z, y⟩ go, fun ⟨_, z, y, _⟩ => absurd ⟨z, y⟩ go⟩
    obtain ⟨am, nm⟩ := go
    have ln : Leans (.record s :: h) r i.name := .on m _ ⟨.tail _ am.1.1.1, am.1.1.2⟩ (.inl am.1.2) (let ⟨_, _, b⟩ := am.2.2; ⟨_, b⟩) (.own _ mr) nm.1
    have inv : (desk a (.record s :: h) r.part).inv i x ↔ (desk a h r.part).inv i x := by
      refine ⟨fun ⟨z, c, y, m⟩ => ?_, fun ⟨z, c, y, m⟩ => ?_⟩
      all_goals have wi : i.isWord := let ⟨_, _, _, _, b, _⟩ := y; ⟨_, b⟩
      · have ⟨u, e, f⟩ := chain i z.1 z.2 wi ln; exact ⟨⟨u, z.2⟩, f.mp c, y, (e x).mp m⟩
      · have ⟨_, e, f⟩ := chain i ⟨.tail _ z.1.1, z.1.2⟩ z.2 wi ln; exact ⟨⟨⟨.tail _ z.1.1, z.1.2⟩, z.2⟩, f.mpr c, y, (e x).mpr m⟩
    rw [adm]
    by_cases iv : (desk a h r.part).inv i x
    case neg => exact ⟨fun ⟨z, _⟩ => absurd (inv.mp z) iv, fun ⟨z, _⟩ => absurd z iv⟩
    rw [inv, Entrance.withdrawn_like wst fun d e => ?_]
    show _ ∧ _ ∧ _ ↔ _ ∧ _ ∧ _
    refine ⟨fun ⟨z, c, u, l, b⟩ => ?_, fun ⟨z, c, u, l, b⟩ => ?_⟩
    all_goals
      have ne : d ≠ s := fun e => none_ _ rfl (fun _ _ => id) (e ▸ b)
      have ct := count d ne fun _ _ _ _ y o _ => no2 i iv.1.1 (let ⟨_, _, _, _, b, _⟩ := iv.2.2.1; ⟨_, b⟩) ln (e ▸ aims d y o)
    · exact ⟨(at_beside ne).mp z, ct.mp c, u, l, b⟩
    · exact ⟨(at_beside ne).mpr z, ct.mpr c, u, l, b⟩
  exact ch ⟨fun ⟨m, e, mr, g, z⟩ => ⟨m, (enters m mr).mp e, mr, fun g' => g ((gone m).mpr g'), fun d l o => z d l ((ends d l).mpr o)⟩, fun ⟨m, e, mr, g, z⟩ => ⟨m, (enters m mr).mpr e, mr, fun g' => g ((gone m).mp g'), fun d l o => z d l ((ends d l).mp o)⟩⟩
theorem entries_brings : (entries a).Brings h s w x ↔ a.Brings h s w x := by
  refine exists_congr fun v => and_congr_right fun _ => ?_
  cases v <;> first | exact .rfl | exact and_congr_right fun _ => exists_congr fun _ => entries_heir | exact and_congr_right fun _ => and_congr .rfl entries_took
theorem entries_unopposed {o : Option Record} (u : (entries a).Unopposed h p w o) : a.Unopposed h p w o := by
  induction u with
  | first w is no => exact .first w (is.resolve_right no_manage) fun y => no (entries_against.mpr y)
  | given g l w by_ each many nd heard knew _ no ih =>
    refine .given g l w by_ (fun s m => ?_) many nd heard knew ih fun y => no (entries_against.mpr y)
    have ⟨c, sp, t, b⟩ := each s m
    exact ⟨(entries_counts fun _ _ e => by rw [b] at e; cases e).mp c, sp, t, b⟩
/-- Where every device is anybody's nobody has to begin again. -/
theorem again_self (acts : ∀ h w d, a.acts h w d) (g : a.Again p h k) : k = h := by
  cases g with
  | self => rfl
  | more k b z l _ _ none_ => exact absurd (acts k b.who 0) (none_ 0)
theorem entries_frank (B : a.Ground) : (entries a).Frank := by
  have F := B.frank
  have man : ∀ {h w p}, (entries a).now h w p .manage ↔ a.now h w p .manage := fun {_ _ _} => or_iff_left no_manage
  have opn : ∀ {h w p}, (entries a).open_ h w p .manage ↔ a.open_ h w p .manage := fun {_ _ _} => and_iff_left no_manage
  exact {
    floor := F.floor
    measured := fun n => (F.measured n).imp id (Or.imp (fun ⟨s, m, hs, b, y⟩ => ⟨s, m, hs, b, y.imp (And.imp id .inl) id⟩) id)
    before := F.before
    testimony := F.testimony
    stranger := fun t => (F.stranger t).imp entries_had.mpr fun ⟨n, m, k⟩ => ⟨n, entries_moves.mpr m, k⟩
    about := fun {h s r x} ws sa => by
      have up : a.Touches h s r ∨ a.Reaches h s r → (entries a).Touches h s r ∨ (entries a).Reaches h s r :=
        Or.imp_left (Or.imp_left fun ⟨v, b, z⟩ => ⟨v, b, z.imp id (Or.imp id fun ⟨q, y, o, j, e⟩ => ⟨q, y, o, j, entries_had.mpr e⟩)⟩)
      exact up (sa.elim (F.about ws) (Or.elim · (entries_about B ws) fun l => .inl (.inr (.inl l))))
    source := by
      intro h
      -- Whoever wrote the invitation could let people in, and had this right.
      have came : ∀ {w p x s}, (desk a h p).Enters w x s → (entries a).Had h w x ∨ x = .read ∧ a.anyone p := fun {w p x s} ⟨i, ⟨hi, ci, ⟨_, c, l, u, b, m⟩, mi⟩, _, ⟨_, _, t, ⟨⟨ht, _⟩, c', k', l', n', b', bt⟩, tw, _⟩, _⟩ => by
        have may_ := (F.source.2 (B.lawful.entitled ci b rfl)).resolve_right fun e => nomatch e.1
        refine (F.source.2 mi).imp (fun own => entries_had.mpr (.given i w x _ hi.1 b ⟨_, b, ⟨t, c, k', ht.1, tw, ?_⟩, x, m, .inl rfl⟩ (fun y e => by cases e; exact may_) own)) fun e => ⟨e.1, hi.2 ▸ e.2⟩
        rw [b] at b'; cases b'; exact bt
      exact ⟨fun n => n.elim (fun n => (F.source.1 n).imp entries_had.mpr id) fun ⟨_, e, _⟩ => came e, fun m => m.elim (fun m => (F.source.2 m).imp entries_had.mpr id) fun ⟨_, e, _⟩ => came e⟩
    patient := fun pl o => o.1.elim (fun o => (F.patient pl o).imp id fun ⟨s, w, y, l, hs, b, z⟩ => ⟨s, w, y, l, hs, b, .inl z⟩) fun o => .inl o.1
    over := fun {h s r x} _ e no may_ ro un => by
      have root := rooted_up (fun g c _ _ => ((entries_lawful B).here c).1) ro
      exact ⟨.inl (B.over e no (fun m => may_ (.inl m)) root (un.imp id fun ⟨g, t, l, c, z⟩ => ⟨g, t, l, (entries_counts fun _ _ q => by rw [z.2.2] at q; cases q).mp c, z⟩)), fun m => may_ (.inr m)⟩
    housed := fun h ti => by
      obtain ⟨k, ag, w, d, n, y⟩ := F.housed h ti
      cases again_self B.acts ag; exact ⟨h, .self, w, d, .inl n, y⟩
    mine := fun ne n => have ⟨c, f⟩ := F.mine ne n; ⟨.inl c, f⟩
    whose := ⟨F.whose.1, F.whose.2.1, fun o => entries_heir.mpr (F.whose.2.2 o)⟩
    cause := fun o => have ⟨s, t, m, n, z⟩ := F.cause (o.imp (fun ⟨w, o⟩ => ⟨w, o.1⟩) id); ⟨s, t, entries_moves.mpr m, entries_moves.mpr n, z⟩
    calm := fun {h p} ti un => by
      have ⟨c1, c2⟩ := F.calm ti (entries_undisputed.mp un)
      exact ⟨fun s x pr no ns => entries_undisputed.mpr (c1 s x (entries_proper pr) no fun y => ns (entries_succeeds.mpr y)),
        fun s t x y le ps pt n1 n2 ms mt ns nt => entries_undisputed.mpr (c2 s t x y le (entries_proper ps) (entries_proper pt) n1 n2 ms mt (fun y => ns (entries_succeeds.mpr y)) fun y => nt (entries_succeeds.mpr y))⟩
    shown := fun ti un ne bs bt ps pt rs rt n1 n2 es et => have ⟨x, y⟩ := F.shown ti (entries_undisputed.mp un) ne bs bt ps pt (entries_proper rs) (entries_proper rt) n1 n2 es et; ⟨opn.mpr x, opn.mpr y⟩
    turns := fun ti un bs bt ne ps pt rs rt n1 n2 nn os ot d => opn.mpr (F.turns ti (entries_undisputed.mp un) bs bt ne ps pt (entries_proper rs) (entries_proper rt) n1 n2 nn os ot fun k => d (man.trans (k.trans man.symm)))
    certain := fun ti u => have ⟨n, o⟩ := F.certain ti (entries_unopposed u); ⟨.inl n, fun x => o x.1⟩
    mends := fun on E ti dev => by
      have ⟨l, each, no⟩ := F.mends on E ti fun w i => dev w (i.imp man.mpr opn.mpr)
      exact ⟨l, fun s m => have ⟨a, e, b, c, d⟩ := each s m; ⟨a, e, b, c.imp man.mpr opn.mpr, d⟩, fun w o => no w (opn.mp o)⟩ }
end
end Ecrdt.One
