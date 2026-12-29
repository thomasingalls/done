import RowClear
import Lines
/-! **The lines about late words, about several who have to say the same, and about managers who are all equal, for the whole row.** `Telling3` says what whoever decides has to promise for each of them, and `../equal/Lines` that equal managers do. Here it is carried through every step that stands in front of them.

    Three of the steps say nothing about who manages (`SameHands`): that it takes two to settle, that managers raise a bound, and that people come by an invitation. The step for devices puts evidence aside, and is a matter for itself. -/
namespace Ecrdt.One

/-- **These two say the same of who manages, and of whose the document is**, whatever they say of anything else. `b` stands in front of `a`. -/
structure SameHands (a b : Deciding) : Prop where
  now : ∀ {h w p}, b.now h w p .manage ↔ a.now h w p .manage
  open_ : ∀ {h w p}, b.open_ h w p .manage ↔ a.open_ h w p .manage
  owner : b.owner = a.owner
  saidIn : b.saidIn = a.saidIn
  takes : b.takes = a.takes
  acts : b.acts = a.acts
  proper : ∀ {h s x}, b.Proper h s x → a.Proper h s x
  /- Whoever knows of a word in front knows of it behind, and the other way round. -/
  once : b.once = a.once
  counts : ∀ {h r v}, r.body = .says v → v.takes = none → (b.counts h r ↔ a.counts h r)
section
variable {a b : Deciding} (T : SameHands a b) {h : List Fact} {p : Part}
include T
theorem SameHands.reached {X : List Who} : b.Reached h p (.these X) ↔ a.Reached h p (.these X) := forall_congr' fun _ => and_congr (not_congr T.open_) (iff_congr T.now .rfl)
theorem SameHands.in_ {v : Who} : b.Reached h p (.in_ v .manage) ↔ a.Reached h p (.in_ v .manage) := and_congr T.now (not_congr T.open_)
theorem SameHands.out {v : Who} : b.Reached h p (.out v .manage) ↔ a.Reached h p (.out v .manage) := and_congr (not_congr T.now) (not_congr T.open_)
theorem SameHands.change {s : Record} : b.Change h p s ↔ a.Change h p s := by unfold Deciding.Change; rw [T.saidIn]
theorem SameHands.inRow : b.InRow h p ↔ a.InRow h p := by unfold Deciding.InRow; rw [T.saidIn]; simp only [T.change]
theorem SameHands.moment {s : Record} : b.moment h p s = a.moment h p s := by
  classical
  unfold Deciding.moment; refine List.filter_congr fun f _ => ?_
  cases f <;> first | rfl | (simp only [T.change])
theorem SameHands.majority {P : Who → Prop} : b.Majority h p P ↔ a.Majority h p P := by unfold Deciding.Majority; rw [T.owner]; simp only [T.now]
theorem SameHands.late {l : List Record} : b.Late h p l ↔ a.Late h p l := by unfold Deciding.Late; simp only [T.now, T.open_]
theorem SameHands.knows {s : Record} {v : Who} : b.Knows h s v ↔ a.Knows h s v :=
  exists_congr fun _ => and_congr .rfl (and_congr .rfl (and_congr .rfl (and_congr (or_congr (by rw [T.once]) (exists_congr fun _ => and_congr_right fun e => and_congr_right fun t => T.counts e t)) .rfl)))
theorem SameHands.seconded {s : Record} {P : Who → Prop} : b.SecondedBy h p s P ↔ a.SecondedBy h p s P := by
  unfold Deciding.SecondedBy; rw [T.moment, T.owner]; simp only [T.majority, T.knows, T.now]
theorem SameHands.last {r : Record} : b.LastChange h p r ↔ a.LastChange h p r := by unfold Deciding.LastChange; simp only [T.change]
theorem SameHands.notNamed {l : List Record} : b.NotNamed h p l ↔ a.NotNamed h p l := by unfold Deciding.NotNamed; rw [T.saidIn]
theorem SameHands.steady {named : Bool} : b.Steady named h p ↔ a.Steady named h p := by
  unfold Deciding.Steady; unfold Deciding.Seconded; rw [T.saidIn]; simp only [T.late, T.notNamed, T.change, T.seconded, T.now, T.open_]
theorem SameHands.letIn {C : Who → Prop} {v : Who} : b.LetIn h p C v ↔ a.LetIn h p C v := by unfold Deciding.LetIn; rw [T.saidIn, T.now]
theorem SameHands.calm : b.Undisputed h p ↔ a.Undisputed h p := by unfold Deciding.Undisputed; rw [T.owner]; simp only [T.open_]
theorem SameHands.reached' {aim : Aim} {r : Record} (w : r.wants = some aim) : b.Reached h p aim ↔ a.Reached h p aim := by
  unfold Record.wants at w; split at w <;> first | (cases w; done) | cases w
  · exact T.in_
  · exact T.out
  · show (∀ o, b.owner h p o ↔ _) ↔ ∀ o, a.owner h p o ↔ _; rw [T.owner]
theorem SameHands.noWish : b.NoWish h p ↔ a.NoWish h p :=
  forall_congr' fun _ => imp_congr T.change (imp_congr T.now (and_congr .rfl (forall_congr' fun _ => forall_congr' fun w => T.reached' w)))
theorem SameHands.atWorst {named : Bool} (W : a.AtWorst named) : b.AtWorst named := fun {h p l} ti row late un few v => by
  have := W ti (T.inRow.mp row) (T.late.mp late) (fun e => T.notNamed.mp (un e)) (fun s cs => by have x := few s (T.change.mpr cs); rwa [T.moment, T.majority, T.owner] at x) v
  simpa only [T.now, T.open_] using this
theorem SameHands.half {named : Bool} (H : a.HalfIsEnough named) : b.HalfIsEnough named := fun ti row all =>
  T.steady.mpr (H ti (T.inRow.mp row) fun s cs => T.seconded.mp (all s (T.change.mpr cs)))
theorem SameHands.anyGroup (G : a.AnyGroup) : b.AnyGroup := fun {h p D v} ti ne nd le sure nv => by
  have ⟨x, y⟩ := G (v := v) ti ne nd (T.takes ▸ le) (fun d m => ⟨T.now.mp (sure d m).1, fun o => (sure d m).2 (T.open_.mpr o)⟩) nv
  refine ⟨?_, fun no => ?_⟩
  · have ⟨ts, each, so⟩ := x; exact ⟨ts, each, fun vs w => T.in_.mpr (so vs (written_as T.proper T.saidIn w))⟩
  · have ⟨ts, each, so⟩ := y (T.owner ▸ no); exact ⟨ts, each, fun vs w => T.out.mpr (so vs (written_as T.proper T.saidIn w))⟩
theorem SameHands.oneAlone (O : a.OneAlone) : b.OneAlone := fun {h p C x} ti less nx fx stays own hands => by
  have ⟨y, z⟩ := O ti (fun l nd m => T.takes ▸ less l nd fun v i => ⟨(m v i).1, T.letIn.mpr (m v i).2⟩) nx (T.now.mp fx) (fun s hs e => stays s hs (by rw [T.saidIn]; exact e)) (fun o e => own o (T.owner ▸ e)) hands
  exact ⟨fun v e => T.letIn.mpr (y v (e.imp T.now.mp T.open_.mp)), fun v fv no => by rw [T.saidIn]; exact z v (T.now.mp fv) fun e => no ⟨T.now.mpr e.1, fun o => e.2 (T.open_.mp o)⟩⟩
theorem SameHands.firstWord (O : a.FirstWord) : b.FirstWord := fun {h p r v} ti un n other no nov nv at_ pr => by
  intro bd new u
  have ⟨x, y⟩ := O ti (T.calm.mp un) (T.now.mp n) (other.imp fun _ z => ⟨z.1, T.now.mp z.2⟩) (T.owner ▸ no) (T.owner ▸ nov) nv (T.saidIn ▸ at_) (T.proper pr) bd new u
  exact ⟨T.now.trans (x.trans T.now.symm), fun o => y (T.open_.mp o)⟩
theorem SameHands.goes (O : RIGHTS_31_stops a) : RIGHTS_31_stops b := fun {h p s l} ti un me other at_ bd pr => by
  have ⟨x, y, z, o⟩ := O ti (T.calm.mp un) (T.now.mp me) (other.imp fun _ z => ⟨z.1, T.now.mp z.2⟩) (T.saidIn ▸ at_) bd (T.proper pr)
  exact ⟨fun n => x (T.now.mp n), T.calm.mpr y, fun u nu => T.now.trans ((z u nu).trans T.now.symm), T.owner ▸ o⟩
theorem SameHands.presentList (O : a.PresentList) : b.PresentList := fun {h k p F} th tk uh uk same own nh nk after dev v => by
  have ⟨x, y⟩ := O th tk (T.calm.mp uh) (T.calm.mp uk) (fun v => T.now.symm.trans ((same v).trans T.now)) (T.owner ▸ own) (T.noWish.mp nh) (T.noWish.mp nk) (T.saidIn ▸ after) (T.acts ▸ dev) v
  exact ⟨by simpa only [T.now, T.open_] using x, by simpa only [T.now, T.open_] using y⟩
end

theorem raising_hands (a : Deciding) : SameHands a (raising a) := ⟨.rfl, .rfl, rfl, rfl, rfl, rfl, fun pr => ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩, rfl, fun _ _ => .rfl⟩
theorem two_hands (named : List Who) (a : Deciding) : SameHands a (twoSettle named a) :=
  ⟨.rfl, .rfl, rfl, rfl, rfl, rfl, fun pr => ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩, rfl, fun e t => counts_both (not_settles e (by rw [t]; exact nofun))⟩
theorem entries_hands (a : Deciding) : SameHands a (entries a) :=
  ⟨entries_manage, entries_open, rfl, rfl, rfl, rfl, entries_proper, rfl, fun e t => entries_counts fun w x q => by rw [e] at q; cases q; cases t⟩

/-! ## With devices in front -/

section
open Sieve
variable {S : Sieve} {a : Deciding} (G : S.Good) (I : a.Inner) {h : List Fact} {p : Part}
include G
/-- Nothing that says nothing about devices changes what is evidence. -/
theorem keeps_past : ∀ {l : List Record}, (∀ t ∈ l, ¬ Sways t) → ∀ r, S.keeps (l.map .record ++ h) r ↔ S.keeps h r
  | [], _, _ => .rfl
  | t :: _, no, r => (same_keeps G (no t (.head _)) r).trans (keeps_past (fun u m => no u (.tail _ m)) r)
open Classical in
theorem sift_past : ∀ {l : List Record}, (∀ t ∈ l, ¬ Sways t) → S.sift (l.map .record ++ h) = (l.filter fun t => decide (S.keeps h t)).map .record ++ S.sift h
  | [], _ => rfl
  | t :: l, no => by
    have ih := sift_past (l := l) fun u m => no u (.tail _ m)
    have k := keeps_past G (h := h) (l := l) (fun u m => no u (.tail _ m)) t
    rw [List.map_cons, List.cons_append, List.filter_cons]
    by_cases o : S.keeps h t
    · rw [sift_one G (no t (.head _)) (k.mpr o), ih]; simp [o]
    · rw [sift_none G (no t (.head _)) fun z => o (k.mp z), ih]; simp [o]
theorem keeps_as {k : List Fact} (s : Same h k) (r : Record) : S.keeps h r ↔ S.keeps k r := (G.near (p := r.part) (fun f _ => s f) r (.inl rfl)).1
omit G in
theorem change_no_sways {s : Record} (c : a.Change h p s) : ¬ Sways s := no_sways fun v b => by
  obtain ⟨_, _, w, q, b', z⟩ := c; rw [b] at b'; cases b'
  rcases z with ⟨_, e⟩ | ⟨_, e⟩ | ⟨_, _, e⟩ <;> subst e <;> rfl
omit G in
theorem change_down {s : Record} : a.Change (S.sift h) p s ↔ (S.front a).Change h p s ∧ S.keeps h s := ⟨fun ⟨x, z⟩ => ⟨⟨here_of x, z⟩, (sift_here.mp x).2⟩, fun ⟨⟨x, z⟩, k⟩ => ⟨sift_here.mpr ⟨x, k⟩, z⟩⟩
/-- How things stood when this was said, with what is evidence. -/
theorem sift_moment (s : Record) : Same (S.sift ((S.front a).moment h p s)) (a.moment (S.sift h) p s) := by
  classical
  let out := h.filterMap fun | .record r => if (S.front a).Change h p r ∧ ¬ s.heeds r then some r else none | _ => none
  have mo : ∀ r, r ∈ out → (S.front a).Change h p r := fun r m => by
    obtain ⟨f, _, e⟩ := List.mem_filterMap.mp m
    cases f <;> first | (cases e; done) | (dsimp only at e; split at e <;> cases e; exact (by assumption : _ ∧ _).1)
  have all : Same h (out.map .record ++ (S.front a).moment h p s) := fun f => by
    rw [List.mem_append]; unfold Deciding.moment; rw [List.mem_filter]
    constructor
    · intro m
      cases f with
      | record r =>
        by_cases q : (S.front a).Change h p r ∧ ¬ s.heeds r
        · exact .inl (List.mem_map.mpr ⟨r, List.mem_filterMap.mpr ⟨_, m, ite_eq_left q⟩, rfl⟩)
        · exact .inr ⟨m, decide_eq_true fun c => Classical.byContradiction fun n => q ⟨c, n⟩⟩
      | _ => exact .inr ⟨m, rfl⟩
    · rintro (m | m)
      · obtain ⟨r, i, e⟩ := List.mem_map.mp m; subst e; exact (mo r i).1.1
      · exact m.1
  have k : ∀ r, S.keeps ((S.front a).moment h p s) r ↔ S.keeps h r := fun r => (keeps_past G (l := out) (fun t m => change_no_sways (mo t m)) r).symm.trans (keeps_as G all r).symm
  intro f
  rw [mem_sift]; unfold Deciding.moment; rw [List.mem_filter, List.mem_filter, mem_sift]
  change (f ∈ h ∧ _) ∧ (∀ r, _ → S.keeps ((S.front a).moment h p s) r) ↔ _
  simp only [k]
  cases f with
  | record r => 
    simp only [decide_eq_true_eq]
    exact ⟨fun ⟨⟨m, c⟩, o⟩ => ⟨⟨m, o⟩, fun d => c (change_down.mp d).1⟩, fun ⟨⟨m, o⟩, c⟩ => ⟨⟨m, fun d => c (change_down.mpr ⟨d, o r (.inl rfl)⟩)⟩, o⟩⟩
  | _ => exact ⟨fun ⟨⟨m, _⟩, o⟩ => ⟨⟨m, o⟩, rfl⟩, fun ⟨⟨m, o⟩, _⟩ => ⟨⟨m, rfl⟩, o⟩⟩
include I
theorem majority_down {s : Record} {P : Who → Prop} : (S.front a).Majority ((S.front a).moment h p s) p P ↔ a.Majority (a.moment (S.sift h) p s) p P := by
  have ag : Agree p _ _ := (sift_moment (a := a) (p := p) (h := h) G s).agrees p
  have n := fun v => ((I.lawful.near ag).2.2 v).2 .manage; have o := fun x => I.frank.whose.1 ag x
  unfold Deciding.Majority
  exact exists_congr fun _ => exists_congr fun _ => and_congr (forall_congr' fun v => iff_congr .rfl (and_congr (n v) (not_congr (o _)))) .rfl
theorem alone_down {s : Record} {v : Who} : (S.front a).now ((S.front a).moment h p s) v p .manage ↔ a.now (a.moment (S.sift h) p s) v p .manage :=
  ((I.lawful.near ((sift_moment (a := a) (p := p) (h := h) G s).agrees p)).2.2 v).2 .manage
theorem owner_down {s : Record} {x : Option Who} : (S.front a).owner ((S.front a).moment h p s) p x ↔ a.owner (a.moment (S.sift h) p s) p x :=
  I.frank.whose.1 ((sift_moment (a := a) (p := p) (h := h) G s).agrees p) x
omit G I in
theorem row_down (r : (S.front a).InRow h p) : a.InRow (S.sift h) p := ⟨fun s t cs ct => r.1 s t (change_down.mp cs).1 (change_down.mp ct).1, fun s hs => r.2 s (here_of hs)⟩
omit G I in
theorem knows_down {s : Record} {v : Who} : (S.front a).Knows h s v ↔ a.Knows (S.sift h) s v := by
  constructor
  · rintro ⟨r, ⟨hr, me⟩, e, w, k, z⟩
    rcases k with ⟨k, o⟩ | ⟨x, b, t, k, c⟩
    · exact ⟨r, ⟨sift_here.mpr ⟨hr, k⟩, me⟩, e, w, .inl o, z⟩
    · exact ⟨r, ⟨sift_here.mpr ⟨hr, k⟩, me⟩, e, w, .inr ⟨x, b, t, c⟩, z⟩
  · rintro ⟨r, ⟨hr, me⟩, e, w, k, z⟩
    have ⟨hr, o⟩ := sift_here.mp hr
    exact ⟨r, ⟨hr, me⟩, e, w, k.imp (⟨o, ·⟩) fun ⟨x, b, t, c⟩ => ⟨x, b, t, o, c⟩, z⟩
theorem seconded_down {s : Record} {P Q : Who → Prop} (pq : ∀ v, P v → Q v) (x : (S.front a).SecondedBy h p s P) : a.SecondedBy (S.sift h) p s Q :=
  x.imp (fun ⟨o, ow, k, z⟩ => ⟨o, (owner_down G I).mp ow, knows_down.mp k, pq _ z⟩) (Or.imp (fun ⟨m, all⟩ => ⟨(majority_down G I).mp (m.imp fun _ z => z.imp fun _ ⟨a, b, c, d, e⟩ => ⟨a, b, c, fun v i => ⟨(d v i).1, knows_down.mp (d v i).2.1, pq _ (d v i).2.2⟩, e⟩),
    fun o ow => all o ((owner_down G I).mpr ow)⟩) fun ⟨o, one, th, z⟩ => ⟨o, fun v n => one v ((alone_down G I).mpr n), th, pq _ z⟩)
theorem seconded_up {s : Record} {P Q : Who → Prop} (pq : ∀ v, P v → Q v) (x : a.SecondedBy (S.sift h) p s P) : (S.front a).SecondedBy h p s Q :=
  x.imp (fun ⟨o, ow, k, z⟩ => ⟨o, (owner_down G I).mpr ow, knows_down.mpr k, pq _ z⟩) (Or.imp (fun ⟨m, all⟩ => ⟨(majority_down G I).mpr (m.imp fun _ z => z.imp fun _ ⟨a, b, c, d, e⟩ => ⟨a, b, c, fun v i => ⟨(d v i).1, knows_down.mpr (d v i).2.1, pq _ (d v i).2.2⟩, e⟩),
    fun o ow => all o ((owner_down G I).mp ow)⟩) fun ⟨o, one, th, z⟩ => ⟨o, fun v n => one v ((alone_down G I).mp n), th, pq _ z⟩)
omit I in
open Classical in
/-- What turns up late, as far as it is evidence, is late behind as well. -/
theorem late_down {T : List Record} (l : (S.front a).Late h p T) : S.sift (T.map .record ++ h) = (T.filter fun t => decide (S.keeps h t)).map .record ++ S.sift h ∧ a.Late (S.sift h) p (T.filter fun t => decide (S.keeps h t)) := by
  obtain ⟨ti, out, new, no⟩ := l
  have e := sift_past G (h := h) (l := T) fun t m => no_sways fun v b => (no t m v b).1
  exact ⟨e, e ▸ sift_timely ti, fun t m => out t (List.mem_filter.mp m).1, fun t m r hr => new t (List.mem_filter.mp m).1 r (here_of hr), fun t m => no t (List.mem_filter.mp m).1⟩
theorem sieve_atWorst {named : Bool} (W : a.AtWorst named) : (S.front a).AtWorst named := fun {h p T} ti row late un few v => by
  classical
  have ⟨e, l⟩ := late_down G late
  have sub : ∀ {t}, t ∈ T.filter (fun t => decide (S.keeps h t)) → t ∈ T := fun m => (List.mem_filter.mp m).1
  have := W (sift_timely ti) (row_down row) l (fun q r hr e t m => un q r (here_of hr) e t (sub m)) (fun s cs => by
    have ⟨x, y⟩ := few s (change_down.mp cs).1
    exact ⟨fun m => x ((majority_down G I).mpr (m.imp fun _ z => z.imp fun _ ⟨a, b, c, d, e⟩ => ⟨a, b, c, fun v i => ⟨(d v i).1, (d v i).2.imp fun _ z => ⟨sub z.1, z.2⟩⟩, e⟩)), fun t m o => y t (sub m) ((owner_down G I).mpr o)⟩) v
  dsimp only at this ⊢
  rw [← e] at this; exact this
theorem sieve_half {named : Bool} (H : a.HalfIsEnough named) : (S.front a).HalfIsEnough named := fun {h p} ti row all T late un honest v => by
  classical
  have ⟨e, l⟩ := late_down G late
  have sub : ∀ {t}, t ∈ T.filter (fun t => decide (S.keeps h t)) → t ∈ T := fun m => (List.mem_filter.mp m).1
  have := H (sift_timely ti) (row_down row) (fun s cs => seconded_down G I (fun _ => id) (all s (change_down.mp cs).1)) _ l (fun q r hr e t m => un q r (here_of hr) e t (sub m))
    (fun s cs _ => seconded_down G I (fun w hw t m x u hu => hw t (sub m) x u (here_of hu)) (honest s (change_down.mp cs).1 (all s (change_down.mp cs).1))) v
  rw [← e] at this; exact this
theorem sieve_anyGroup (O : a.AnyGroup) : (S.front a).AnyGroup := fun {h p D v} ti ne nd le sure nv => by
  have ⟨x, y⟩ := O (v := v) (sift_timely ti) ne nd le sure nv
  have go : ∀ {aim : Aim}, (∃ ts : List Draft, (∀ t ∈ ts, t.by_ ∈ D ∧ t.says.staff) ∧ ∀ vs, a.Written p (S.sift h) ts vs → a.Reached (vs.map .record ++ S.sift h) p aim) →
      ∃ ts : List Draft, (∀ t ∈ ts, t.by_ ∈ D ∧ t.says.staff) ∧ ∀ vs, (S.front a).Written p h ts vs → a.Reached (S.sift (vs.map .record ++ h)) p aim := fun ⟨ts, each, so⟩ =>
    ⟨ts, each, fun vs w => have ⟨e, w⟩ := sieve_written G I.acts w fun t m => (each t m).2; e ▸ so vs w⟩
  exact ⟨go x, fun no => go (y no)⟩
omit G I in
theorem sieve_oneAlone (O : a.OneAlone) : (S.front a).OneAlone := fun {h p C x} ti less nx fx stays own hands => by
  have up : ∀ {v}, a.LetIn (S.sift h) p C v → (S.front a).LetIn h p C v := fun l => l.imp id fun ⟨s, q, t, l, hs, z⟩ => ⟨s, q, t, l, here_of hs, z⟩
  have e0 : S.sift [] = [] := by classical rfl
  have ⟨y, z⟩ := O (sift_timely ti) (fun l nd m => less l nd fun v i => ⟨(m v i).1, up (m v i).2⟩) nx (by have : a.now (S.sift []) x p .manage := fx; rwa [e0] at this) (fun s hs => stays s (here_of hs)) (fun o w => own o (show a.owner (S.sift []) p _ by rw [e0]; exact w)) (fun s hs => hands s (here_of hs))
  exact ⟨fun v e => up (y v e), fun v fv no => have ⟨r, hr, z⟩ := z v (by have : a.now (S.sift []) v p .manage := fv; rwa [e0] at this) no; ⟨r, here_of hr, z⟩⟩
theorem sieve_firstWord (O : a.FirstWord) : (S.front a).FirstWord := fun {h p r v} ti un n other no nov nv at_ pr bd new u => by
  have ns : ¬ Sways r := no_sways fun w b => by rcases bd with e | ⟨_, e⟩ <;> rw [b] at e <;> cases e <;> rfl
  have k := proper_kept G pr (bd.elim (takes_bare · rfl) fun ⟨_, e⟩ => takes_bare e rfl)
  have := O (sift_timely ti) un n other no nov nv at_ (proper I.acts pr) bd (fun u hu => new u (here_of hu)) u
  rw [← sift_one G ns k] at this; exact this
theorem sieve_goes (O : RIGHTS_31_stops a) : RIGHTS_31_stops (S.front a) := fun {h p s l} ti un me other at_ bd pr => by
  have ns : ¬ Sways s := no_sways fun w b => by rw [b] at bd; cases bd; rfl
  have k := proper_kept G pr (takes_bare bd rfl)
  have := O (sift_timely ti) un me other at_ bd (proper I.acts pr)
  rw [← sift_one G ns k] at this; exact this
theorem sieve_presentList (O : a.PresentList) : (S.front a).PresentList := fun {h k p F} th tk uh uk same own nh nk after dev v => by
  have quiet : ∀ f ∈ F, ¬ Sways f := fun f m => no_sways fun w b => by have := (dev f m).2.2.2 w b; cases w <;> first | rfl | cases this
  have good : ∀ {h : List Fact}, (∀ f ∈ F, S.acts h f.who f.device ∧ ∀ r, Here h r → r.isWord → Near f.part r.part → r.name ∈ f.heard) → S.sift (F.map .record ++ h) = F.map .record ++ S.sift h := fun {h} ok => by
    classical
    rw [sift_past G quiet, List.filter_eq_self.mpr fun f m => decide_eq_true (G.new (ok f m).1 (fun t ht w n => (ok f m).2 t ht (sways_word w) n) (dev f m).2.2.1).1]
  have eh := good (h := h) fun f m => ⟨(dev f m).1, fun r hr w n => ((after f m).2.2 r (.inl hr)).2.2 w n⟩
  have ek := good (h := k) fun f m => ⟨(dev f m).2.1, fun r hr w n => ((after f m).2.2 r (.inr hr)).2.2 w n⟩
  have wish : ∀ {h : List Fact}, (S.front a).NoWish h p → a.NoWish (S.sift h) p := fun n r c => n r (change_down.mp c).1
  have := O (F := F) (by have := sift_timely (S := S) th; rwa [eh] at this) (by have := sift_timely (S := S) tk; rwa [ek] at this) uh uk same own (wish nh) (wish nk)
    (fun f m => ⟨(after f m).1, (after f m).2.1, fun r hr => (after f m).2.2 r (hr.imp here_of here_of)⟩) (fun f m => ⟨I.acts _ _ _, I.acts _ _ _, (dev f m).2.2⟩) v
  dsimp only at this ⊢
  rw [← eh, ← ek] at this; exact this
end

/-! ## The whole row -/

/-- What whoever decides has to promise for these lines. `named` is as in RIGHTS_42. Where one is enough RIGHTS_46 says nothing. -/
structure Deciding.Hands (a : Deciding) (named : Bool) : Prop where
  worst : a.AtWorst named
  half : a.HalfIsEnough named
  many : 1 < a.takes → a.OneAlone ∧ a.AnyGroup ∧ a.FirstWord
/-- **All who manage are equal** (RIGHTS-40). -/
def Deciding.AllAlike (a : Deciding) : Prop := a.AnyGroup ∧ a.PresentList ∧ RIGHTS_31_stops a
theorem SameHands.hands {a b : Deciding} (T : SameHands a b) {named : Bool} (H : a.Hands named) : b.Hands named :=
  ⟨T.atWorst H.worst, T.half H.half, fun two => have ⟨x, y, z⟩ := H.many (T.takes ▸ two); ⟨T.oneAlone x, T.anyGroup y, T.firstWord z⟩⟩
theorem SameHands.alike {a b : Deciding} (T : SameHands a b) (H : a.AllAlike) : b.AllAlike := ⟨T.anyGroup H.1, T.presentList H.2.1, T.goes H.2.2⟩
theorem sieve_hands {S : Sieve} (G : S.Good) {a : Deciding} (I : a.Inner) {named : Bool} (H : a.Hands named) : (S.front a).Hands named :=
  ⟨sieve_atWorst G I H.worst, sieve_half G I H.half, fun two => have ⟨x, y, z⟩ := H.many two; ⟨sieve_oneAlone x, sieve_anyGroup G I y, sieve_firstWord G I z⟩⟩
theorem sieve_alike {S : Sieve} (G : S.Good) {a : Deciding} (I : a.Inner) (H : a.AllAlike) : (S.front a).AllAlike := ⟨sieve_anyGroup G I H.1, sieve_presentList G I H.2.1, sieve_goes G I H.2.2⟩
theorem equal_hands (c : Equals.Choice) (good : ∀ o, c.owner = some o → o ∈ c.first) : (Equals.equal c).Hands false :=
  ⟨Equals.equal_atWorst c, Equals.equal_half c, fun two => ⟨Equals.equal_oneAlone c good, Equals.equal_anyGroup c, Equals.equal_firstWord c two⟩⟩
/-- **Managers who are all equal, with everything in front.** -/
theorem standingEqual_hands (named : List Who) (c : Equals.Choice) (good : ∀ o, c.owner = some o → o ∈ c.first) : (standingEqual named c).Hands false :=
  sieve_hands noHands_good (plainEqual_inner named c) ((two_hands named _).hands ((raising_hands _).hands ((entries_hands _).hands (equal_hands c good))))
theorem standingEqual_alike (named : List Who) (c : Equals.Choice) : (standingEqual named c).AllAlike :=
  sieve_alike noHands_good (plainEqual_inner named c) ((two_hands named _).alike ((raising_hands _).alike ((entries_hands _).alike ⟨Equals.equal_anyGroup c, Equals.equal_presentList c, Equals.equal_goes c⟩)))
end Ecrdt.One
