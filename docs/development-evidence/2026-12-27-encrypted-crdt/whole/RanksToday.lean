import RanksMeet
import OldForce
/-! **`ranked` says what the 116 statements say**, wherever these say anything: for every list of today's rules in which no rule names one with a greater name. Then the same rules count, the same permissions hold,
    and the same is shut out. So the theorems of `docs/lean` about who may do what carry over, and a judge that agrees with one agrees with the other. -/
namespace Ecrdt.One.Ranks
def rightOf : Ecrdt.Kind → Right | .read => .read | .write => .add | .manage => .manage
/-- A rule of today as a record. -/
def recorded (q : Ecrdt.Rule) : Record where
  name := q.name
  who := q.by_
  part := q.part
  under := q.permits
  heard := q.heard
  place := [q.level]
  body := .says (if q.allow then .give q.who (rightOf q.kind) q.known [q.level, q.seat, if q.past then 1 else 0] else .stop q.who (rightOf q.kind) q.known)
theorem recorded_is (q : Ecrdt.Rule) : height (recorded q) = q.level ∧ gives (recorded q) = q.allow ∧ (q.allow = true → seat (recorded q) = q.seat ∧ past (recorded q) = q.past) ∧ (q.allow = false → past (recorded q) = false) ∧
    known (recorded q) = q.known ∧ target .today (recorded q) = some (q.who, rightOf q.kind) := by
  obtain ⟨name, by_, permits, level, doc, who, part, kind, allow, seat', past', known', heard⟩ := q
  cases allow <;> cases kind <;> cases past' <;> exact ⟨rfl, rfl, by first | (intro e; cases e; done) | exact fun _ => ⟨rfl, rfl⟩, by first | (intro e; cases e; done) | exact fun _ => rfl, rfl, rfl⟩
theorem right_one {j k} (e : rightOf j = rightOf k) : j = k := by cases j <;> cases k <;> first | rfl | cases e
/-- Rules of today that are here, for this document. None names a greater one, and an ending gives nothing that was deleted. -/
structure Today (l : List Ecrdt.Rule) : Prop where
  home : ∀ q ∈ l, q.doc = Ecrdt.home
  order : ∀ q ∈ l, ∀ n ∈ q.permits ++ q.heard, n < q.name
  plain : ∀ q ∈ l, q.allow = false → q.past = false
section
variable {l : List Ecrdt.Rule} (d : Today l) (p : Part)
abbrev olds (l : List Ecrdt.Rule) : List Ecrdt.Fact := l.map .rule
abbrev news (l : List Ecrdt.Rule) (p : Part) : Record → Prop := At ((l.map recorded).map .record) p
theorem ruled_iff {q : Ecrdt.Rule} : Ecrdt.Ruled (olds l) q ↔ q ∈ l ∧ q.doc = Ecrdt.home := by
  unfold Ecrdt.Ruled; exact and_congr_left fun _ => ⟨fun m => by obtain ⟨_, m, e⟩ := List.mem_map.mp m; cases e; exact m, fun m => List.mem_map.mpr ⟨q, m, rfl⟩⟩
theorem news_iff {r : Record} : news l p r ↔ ∃ q ∈ l, q.part = p ∧ recorded q = r := by
  constructor
  · rintro ⟨⟨m, _⟩, e⟩
    obtain ⟨_, m', e'⟩ := List.mem_map.mp m; cases e'
    obtain ⟨q, m'', rfl⟩ := List.mem_map.mp m'; exact ⟨q, m'', e, rfl⟩
  · rintro ⟨q, m, e, rfl⟩; exact ⟨⟨List.mem_map.mpr ⟨_, List.mem_map.mpr ⟨q, m, rfl⟩, rfl⟩, rfl⟩, e⟩
include d
theorem about_same {q : Ecrdt.Rule} (m : q ∈ l) {w k} : Ecrdt.About q w p k ↔ q.part = p ∧ About .today (recorded q) w (rightOf k) := by
  have r := recorded_is q
  have ord := d.order q m
  unfold Ecrdt.About Ecrdt.Rule.On About Fair
  rw [r.2.2.2.2.2, r.1, r.2.1]
  constructor
  · rintro ⟨⟨e, _, z, lo⟩, rfl, rfl⟩; exact ⟨e, rfl, fun i => Nat.lt_irrefl _ (ord _ i), z, fun a => by rw [(r.2.2.1 a).1]; exact lo a⟩
  · rintro ⟨e, t, _, z, lo⟩
    have t := Option.some.inj t
    exact ⟨⟨e, ord, z, fun a => (r.2.2.1 a).1 ▸ lo a⟩, congrArg Prod.fst t, right_one (congrArg Prod.snd t)⟩
omit d in
theorem lifts_same (r e : Ecrdt.Rule) : Lifts (recorded r) (recorded e) ↔ Ecrdt.Over r e := by unfold Lifts Ecrdt.Over; rw [(recorded_is r).1, (recorded_is e).1]; exact .rfl
/-- What is asked about, in both ways. -/
def Asked : Ecrdt.Cited → Option Record → Prop | none, none => True | some c, some r => c.act = r.name ∧ c.permits = r.under | _, _ => False
omit d in
theorem asked_covers {n m} (a : Asked n m) (r : Ecrdt.Rule) : (Ecrdt.Covers r n ↔ Covers (recorded r) m) ∧ (Ecrdt.CitedBy r n ↔ CitedBy (recorded r) m) ∧
    ∀ e : Ecrdt.Rule, (∃ c, n = some c ∧ c.act ∈ e.known) ↔ ∃ c, m = some c ∧ c.name ∈ known (recorded e) := by
  cases n with
  | none => cases m with
    | some x => exact a.elim
    | none => exact ⟨⟨fun _ => none_some, fun _ => none_some⟩, ⟨fun _ => none_some, fun _ => none_some⟩, fun e => ⟨fun ⟨_, e, _⟩ => (by cases e), fun ⟨_, e, _⟩ => (by cases e)⟩⟩
  | some c => cases m with
    | none => exact a.elim
    | some x =>
    obtain ⟨a1, a2⟩ := a
    have kn := fun q => (recorded_is q).2.2.2.2.1
    refine ⟨⟨fun f _ e => ?_, fun f _ e => ?_⟩, ⟨fun f _ e => ?_, fun f _ e => ?_⟩, fun q => ⟨fun ⟨_, e, i⟩ => ?_, fun ⟨_, e, i⟩ => ?_⟩⟩
    · cases e; have := f c rfl; rw [kn, ← a1, ← a2]; exact this
    · cases e; have := f x rfl; rw [kn, ← a1, ← a2] at this; exact this
    · cases e; have := f c rfl; rw [← a2]; exact this
    · cases e; have := f x rfl; rw [← a2] at this; exact this
    · cases e; exact ⟨x, rfl, by rw [kn, ← a1]; exact i⟩
    · cases e; exact ⟨c, rfl, by rw [kn, ← a1] at i; exact i⟩
theorem goes_same {r b : Ecrdt.Rule} (mb : b ∈ l) (pr : r.part = p) (ar : r.allow = true) : r.GoesOn b ↔ b.part = p ∧ GoesOn .today (recorded r) (recorded b) := by
  have R := recorded_is r; have B := recorded_is b
  have ob := about_same d r.part mb (w := r.who) (k := r.kind)
  unfold Ecrdt.Rule.GoesOn GoesOn
  rw [ob, R.2.2.2.2.2, B.2.2.2.2.2, B.2.1, (R.2.2.1 ar).1, (R.2.2.1 ar).2]
  constructor
  · rintro ⟨h, ⟨e, t, f⟩, a, s, z⟩; rw [(B.2.2.1 a).1, (B.2.2.1 a).2]; exact ⟨e.trans pr, h, ⟨B.2.2.2.2.2.symm.trans t, f⟩, a, s, z⟩
  · rintro ⟨e, h, ⟨t, f⟩, a, s, z⟩; rw [(B.2.2.1 a).1, (B.2.2.1 a).2] at *; exact ⟨h, ⟨e.trans pr.symm, B.2.2.2.2.2.trans t, f⟩, a, s, z⟩
/-- One permission holds in both ways, if the same words from above it count. -/
theorem stands_today {ok : Ecrdt.Rule → Prop} {ok' : Record → Prop} (here : ∀ q, ok q → q ∈ l) (here' : ∀ r, ok' r → news l p r) {w k n m} {a : Ecrdt.Rule} (ma : a ∈ l) (as : Asked n m)
    (s : ∀ q ∈ l, q.part = p → q.level < a.seat → (ok q ↔ ok' (recorded q))) : Ecrdt.StandsBy ok w p k n a ↔ a.part = p ∧ Stands .today ok' w (rightOf k) m (recorded a) := by
  have cv := asked_covers as
  have en : ∀ e ∈ l, e.level < a.seat → (Ecrdt.EndingBy ok w p k e ↔ e.part = p ∧ Ending .today ok' w (rightOf k) (recorded e)) := fun e me lt => by
    have E := recorded_is e
    unfold Ecrdt.EndingBy Ending
    rw [about_same d p me, E.2.1]
    constructor
    · rintro ⟨h, ⟨pe, ab⟩, al, no⟩
      refine ⟨pe, (s e me pe lt).mp h, ab, al, fun c hc abc alc ov => ?_⟩
      obtain ⟨c, mc, pc, rfl⟩ := (news_iff p).mp (here' c hc)
      have ov := (lifts_same c e).mp ov
      exact no c ((s c mc pc (Nat.lt_of_le_of_lt ov.2.1 lt)).mpr hc) ((about_same d p mc).mpr ⟨pc, abc⟩) ((recorded_is c).2.1 ▸ alc) ov
    · rintro ⟨pe, h, ab, al, no⟩
      refine ⟨(s e me pe lt).mpr h, ⟨pe, ab⟩, al, fun c hc abc alc ov => ?_⟩
      have ⟨pc, abc⟩ := (about_same d p (here c hc)).mp abc
      exact no _ ((s c (here c hc) pc (Nat.lt_of_le_of_lt ov.2.1 lt)).mp hc) abc ((recorded_is c).2.1.trans alc) ((lifts_same c e).mpr ov)
  have A := recorded_is a
  -- An ending reaches it in both ways.
  have re : a.allow = true → ∀ e b : Ecrdt.Rule, Ecrdt.Reaches e a b ↔ Reaches (recorded e) (recorded a) (recorded b) := fun al e b => by
    unfold Ecrdt.Reaches Reaches; rw [(recorded_is e).1, (A.2.2.1 al).1, lifts_same, lifts_same]; exact .rfl
  unfold Ecrdt.StandsBy Stands
  rw [about_same d p ma, A.2.1, (cv a).1]
  constructor
  · rintro ⟨h, ⟨pa, ab⟩, al, c, b, tb, all⟩
    have oa := (about_same d p ma (w := w) (k := k)).mpr ⟨pa, ab⟩
    have th : Through .today ok' (recorded a) m (recorded b) := by
      rcases tb with e | ⟨x, hb, go⟩
      · exact .inl (congrArg _ e)
      · have g' := (goes_same d p (here b hb) pa al).mp go
        exact .inr ⟨(cv a).2.1.mp x, (s b (here b hb) g'.1 (Ecrdt.goesOn_lower go)).mp hb, g'.2⟩
    refine ⟨pa, (s a ma pa (Ecrdt.lower oa.1 al)).mp h, ab, al, c, recorded b, th, fun e he r => ?_⟩
    obtain ⟨e, me, pe, rfl⟩ := (news_iff p).mp (here' e he.1)
    have r := (re al e b).mpr r
    exact ((cv a).2.2 e).mp (all e ((en e me r.1).mpr ⟨pe, he⟩) r)
  · rintro ⟨pa, h, ab, al, c, b, tb, all⟩
    have oa := (about_same d p ma (w := w) (k := k)).mpr ⟨pa, ab⟩
    have lo := Ecrdt.lower oa.1 al
    obtain ⟨b0, mb, eb, tb'⟩ : ∃ b0 ∈ l, recorded b0 = b ∧ Ecrdt.ThroughBy ok a n b0 := by
      rcases tb with e | ⟨x, hb, go⟩
      · exact ⟨a, ma, e.symm, .inl rfl⟩
      · obtain ⟨b0, mb, pb, rfl⟩ := (news_iff p).mp (here' b hb)
        have go := (goes_same d p mb pa al).mpr ⟨pb, go⟩
        exact ⟨b0, mb, rfl, .inr ⟨(cv a).2.1.mpr x, (s b0 mb pb (Ecrdt.goesOn_lower go)).mpr hb, go⟩⟩
    subst eb
    refine ⟨(s a ma pa lo).mpr h, ⟨pa, ab⟩, al, c, b0, tb', fun e he r => ?_⟩
    have me := here e he.1
    exact ((cv a).2.2 e).mpr (all _ ((en e me r.1).mp he).2 ((re al e b0).mp r))
/-- **The same rules count.** -/
theorem counts_today : ∀ q ∈ l, q.part = p → (Ecrdt.Counts (olds l) q ↔ Counts .today (news l p) (recorded q)) := by
  refine fun q => Ecrdt.byLevel (P := fun q => q ∈ l → q.part = p → (Ecrdt.Counts (olds l) q ↔ Counts .today (news l p) (recorded q))) (fun q ih mq pq => ?_) q
  have Q := recorded_is q
  rw [Ecrdt.counts_iff, counts_iff]
  have on_ : (Ecrdt.Ruled (olds l) q ∧ q.On q.part) ↔ news l p (recorded q) ∧ ∃ w k, About .today (recorded q) w k := by
    refine ⟨fun ⟨_, o⟩ => ⟨(news_iff p).mpr ⟨q, mq, pq, rfl⟩, _, _, ((about_same d q.part mq (w := q.who) (k := q.kind)).mp ⟨o, rfl, rfl⟩).2⟩, fun ⟨_, w, k, ab⟩ => ⟨ruled_iff.mpr ⟨mq, d.home q mq⟩, ?_⟩⟩
    have : About .today (recorded q) q.who (rightOf q.kind) := ⟨Q.2.2.2.2.2, ab.2⟩
    exact ((about_same d q.part mq).mpr ⟨rfl, this⟩).1
  refine and_congr on_ (or_congr .rfl ?_)
  have as : Asked q.cited (some (recorded q)) := ⟨rfl, rfl⟩
  have pas : past (recorded q) = true ↔ q.past = true := by
    cases a : q.allow with
    | true => rw [(Q.2.2.1 a).2]
    | false => rw [Q.2.2.2.1 a, d.plain q mq a]
  have st : ∀ a ∈ l, a.seat ≤ q.level → (Ecrdt.Stands (olds l) q.by_ q.part .manage q.cited a ↔ a.part = p ∧ Stands .today (Counts .today (news l p)) q.by_ .manage (some (recorded q)) (recorded a)) := fun a ma le => by
    rw [pq]; exact stands_today d p (fun q c => (ruled_iff.mp c.here).1) (fun r c => c.here) ma as fun x mx px lt => ih x (Nat.lt_of_lt_of_le lt le) mx px
  constructor
  · rintro ⟨a, sa, wi⟩
    have ma := (ruled_iff.mp sa.1.here).1
    have A := (recorded_is a).2.2.1 sa.2.2.1
    exact ⟨recorded a, ((st a ma wi.1).mp sa).2, by rw [A.1, Q.1]; exact wi.1, fun z => A.2.trans (wi.2 (pas.mp z))⟩
  · rintro ⟨a, sa, wi⟩
    obtain ⟨a, ma, pa, rfl⟩ := (news_iff p).mp sa.1.here
    have A := (recorded_is a).2.2.1 ((recorded_is a).2.1 ▸ sa.2.2.1)
    have le : a.seat ≤ q.level := by have := wi.1; rwa [A.1, Q.1] at this
    exact ⟨a, (st a ma le).mpr ⟨pa, sa⟩, le, fun z => A.2.symm.trans (wi.2 (pas.mpr z))⟩
/-- **And the same people may do the same**, for whatever is asked about. -/
theorem allowed_today {w k n m} (as : Asked n m) : (Ecrdt.Allowed (olds l) w p k n ↔ Holds .today (news l p) w (rightOf k) m) ∧
    (Ecrdt.MayRecall (olds l) w p n ↔ Has .today (news l p) w m .recall) := by
  have st : ∀ {k} a, a ∈ l → (Ecrdt.Stands (olds l) w p k n a ↔ a.part = p ∧ Stands .today (Counts .today (news l p)) w (rightOf k) m (recorded a)) := fun a ma =>
    stands_today d p (fun q c => (ruled_iff.mp c.here).1) (fun r c => c.here) ma as fun x mx px _ => counts_today d p x mx px
  constructor
  · refine or_congr .rfl ⟨fun ⟨a, s⟩ => ⟨_, ((st a (ruled_iff.mp s.1.here).1).mp s).2⟩, fun ⟨a, s⟩ => ?_⟩
    obtain ⟨a, ma, pa, rfl⟩ := (news_iff p).mp s.1.here; exact ⟨a, (st a ma).mpr ⟨pa, s⟩⟩
  · refine or_congr .rfl ⟨fun ⟨a, s, z⟩ => ⟨.read, rfl, _, ((st a (ruled_iff.mp s.1.here).1).mp s).2, fun _ => ((recorded_is a).2.2.1 s.2.2.1).2.trans z⟩, fun ⟨k, e, a, s, z⟩ => ?_⟩
    cases e
    obtain ⟨a, ma, pa, rfl⟩ := (news_iff p).mp s.1.here
    have s' := (st (k := .read) a ma).mpr ⟨pa, s⟩
    exact ⟨a, s', ((recorded_is a).2.2.1 s'.2.2.1).2.symm.trans (z rfl)⟩
theorem backed_today : ∀ q ∈ l, q.part = p → (Ecrdt.Backed (olds l) q ↔ Backed .today (news l p) (recorded q)) := by
  have cite : ∀ (a q : Ecrdt.Rule), Ecrdt.CitedBy a q.cited ↔ CitedBy (recorded a) (some (recorded q)) := fun a q => (asked_covers (n := q.cited) (m := some (recorded q)) ⟨rfl, rfl⟩ a).2.1
  have pas : ∀ q ∈ l, (past (recorded q) = true ↔ q.past = true) := fun q mq => by
    cases a : q.allow with
    | true => rw [((recorded_is q).2.2.1 a).2]
    | false => rw [(recorded_is q).2.2.2.1 a, d.plain q mq a]
  have on_ : ∀ q ∈ l, (q.On q.part ↔ ∃ w k, About .today (recorded q) w k) := fun q mq =>
    ⟨fun o => ⟨_, _, ((about_same d q.part mq (w := q.who) (k := q.kind)).mp ⟨o, rfl, rfl⟩).2⟩, fun ⟨w, k, ab⟩ => ((about_same d q.part mq (w := q.who) (k := q.kind)).mpr ⟨rfl, (recorded_is q).2.2.2.2.2, ab.2⟩).1⟩
  have within : ∀ q ∈ l, ∀ a ∈ l, a.allow = true → (q.Within a ↔ Within (recorded q) (recorded a)) := fun q mq a _ al => by
    unfold Ecrdt.Rule.Within Within; rw [((recorded_is a).2.2.1 al).1, ((recorded_is a).2.2.1 al).2, (recorded_is q).1, pas q mq]
  intro q mq pq
  constructor
  · intro b; induction b with
    | first q hq is f => exact .first _ ((news_iff p).mpr ⟨q, mq, pq, rfl⟩) ((on_ q mq).mp is) f
    | under q a hq is gi wi rest ih =>
      have ma := (ruled_iff.mp rest.here).1
      have ab := (about_same d q.part ma).mp gi.1
      exact .under _ (recorded a) ((news_iff p).mpr ⟨q, mq, pq, rfl⟩) ((on_ q mq).mp is) ab.2 ((recorded_is a).2.1.trans gi.2.1) ((cite a q).mp gi.2.2) ((within q mq a ma gi.2.1).mp wi) (ih ma (ab.1.trans pq))
  · intro b
    generalize e : recorded q = r at b
    induction b generalizing q with
    | first r hr is f => subst e; exact .first q (ruled_iff.mpr ⟨mq, d.home q mq⟩) ((on_ q mq).mpr is) f
    | under r a hr is to yes ci wi rest ih =>
      subst e
      obtain ⟨a, ma, pa, rfl⟩ := (news_iff p).mp rest.here
      have al := (recorded_is a).2.1.symm.trans yes
      exact .under q a (ruled_iff.mpr ⟨mq, d.home q mq⟩) ((on_ q mq).mpr is) ⟨(about_same d q.part ma (k := .manage)).mpr ⟨pa.trans pq.symm, to⟩, al, (cite a q).mpr ci⟩ ((within q mq a ma al).mpr wi) (ih a ma pa rfl)
/-- **And the same is shut out.** -/
theorem barred_today {w k n m} (as : Asked n m) : Ecrdt.Barred (olds l) w p k n ↔ Barred .today (news l p) w (rightOf k) m := by
  have cn := counts_today d p; have bk := backed_today d p; have cv := asked_covers as
  have inl_ : ∀ {q}, Ecrdt.Ruled (olds l) q → q ∈ l := fun h => (ruled_iff.mp h).1
  have en : ∀ e ∈ l, (Ecrdt.Ending (olds l) w p k e ↔ e.part = p ∧ Ending .today (Counts .today (news l p)) w (rightOf k) (recorded e)) := fun e me => by
    unfold Ecrdt.Ending Ecrdt.EndingBy Ending
    rw [about_same d p me, (recorded_is e).2.1]
    constructor
    · rintro ⟨h, ⟨pe, ab⟩, al, no⟩
      refine ⟨pe, (cn e me pe).mp h, ab, al, fun c hc abc alc ov => ?_⟩
      obtain ⟨c, mc, pc, rfl⟩ := (news_iff p).mp hc.here
      exact no c ((cn c mc pc).mpr hc) ((about_same d p mc).mpr ⟨pc, abc⟩) ((recorded_is c).2.1 ▸ alc) ((lifts_same c e).mp ov)
    · rintro ⟨pe, h, ab, al, no⟩
      refine ⟨(cn e me pe).mpr h, ⟨pe, ab⟩, al, fun c hc abc alc ov => ?_⟩
      have mc := inl_ hc.here
      have ⟨pc, abc⟩ := (about_same d p mc).mp abc
      exact no _ ((cn c mc pc).mp hc) abc ((recorded_is c).2.1.trans alc) ((lifts_same c e).mpr ov)
  -- What an ending does not honour.
  have nk : ∀ e : Ecrdt.Rule, (∀ c, n = some c → c.act ∉ e.known) ↔ ∀ c, m = some c → c.name ∉ known (recorded e) := fun e => by
    have := not_congr ((cv e).2.2 e); simpa only [not_exists, not_and] using this
  have some_ : ∀ {P : Record → Prop} {Q : Ecrdt.Rule → Prop}, (∀ r, P r → news l p r) → (∀ q, Q q → q ∈ l) → (∀ q ∈ l, Q q ↔ q.part = p ∧ P (recorded q)) → ((∃ q, Q q) ↔ ∃ r, P r) := fun hP hQ s =>
    ⟨fun ⟨q, h⟩ => ⟨_, ((s q (hQ q h)).mp h).2⟩, fun ⟨r, h⟩ => by obtain ⟨q, mq, pq, rfl⟩ := (news_iff p).mp (hP r h); exact ⟨q, (s q mq).mpr ⟨pq, h⟩⟩⟩
  refine or_congr (and_congr (some_ (fun r h => h.1.1.here) (fun q h => inl_ h.1.1.here) fun q mq => ?_) (or_congr (or_congr .rfl (some_ (fun r h => h.1.here) (fun q h => inl_ h.1.here) fun q mq => ?_)) ?_))
    (some_ (fun r h => h.1.here) (fun q h => inl_ h.1.here) fun q mq => ?_)
  · rw [en q mq, nk q, and_assoc]
  · rw [about_same d p mq, (recorded_is q).2.1, (cv q).1]
    exact ⟨fun ⟨c, ⟨pq, a⟩, z⟩ => ⟨pq, (cn q mq pq).mp c, a, z⟩, fun ⟨pq, c, a, z⟩ => ⟨(cn q mq pq).mpr c, ⟨pq, a⟩, z⟩⟩
  · -- Every permission that it names is here.
    have one : ∀ m', (∃ r j, Ecrdt.Backed (olds l) r ∧ Ecrdt.About r w p j ∧ r.name = m') ↔ ∃ r j, Backed .today (news l p) r ∧ About .today r w j ∧ r.name = m' := fun m' => by
      constructor
      · rintro ⟨q, j, b, a, e⟩
        have mq := inl_ b.here; have ⟨pq, a⟩ := (about_same d p mq).mp a
        exact ⟨_, _, (bk q mq pq).mp b, a, e⟩
      · rintro ⟨r, j, b, a, e⟩
        obtain ⟨q, mq, pq, rfl⟩ := (news_iff p).mp b.here
        have t := (recorded_is q).2.2.2.2.2
        have := a.1.symm.trans t; cases this
        exact ⟨q, q.kind, (bk q mq pq).mpr b, (about_same d p mq).mpr ⟨pq, a⟩, e⟩
    cases n with
    | none => cases m with
      | none => exact ⟨fun _ => none_some, fun _ => none_some⟩
      | some x => exact as.elim
    | some c => cases m with
      | none => exact as.elim
      | some x =>
      have a2 := as.2
      exact ⟨fun f _ e i hi => by cases e; exact (one i).mp (f c rfl i (a2 ▸ hi)), fun f _ e i hi => by cases e; exact (one i).mpr (f x rfl i (a2 ▸ hi))⟩
  · rw [about_same d p mq, (recorded_is q).2.1, (cv q).2.1]
    exact ⟨fun ⟨b, c, ⟨pq, a⟩, z⟩ => ⟨pq, (bk q mq pq).mp b, fun y => c ((cn q mq pq).mpr y), a, z⟩, fun ⟨pq, b, c, a, z⟩ => ⟨(bk q mq pq).mpr b, fun y => c ((cn q mq pq).mp y), ⟨pq, a⟩, z⟩⟩
end
end Ecrdt.One.Ranks
