import Counts
/-! What follows from the definitions alone, whoever may do what and whatever kinds of data there are.

    * A yes and a no exclude each other (`not_both`).
    * **A part answers for itself, always** (`part_alone`). In the 116 statements this was promised only where nothing in the part names anything outside, and one act by a
      stranger could end that. Here it needs no condition, because a verdict goes by a `Stage` and by nothing else.
    * The same evidence gives the same answers, in whatever order it came (`same_answers`).
    * **What has no say changes nothing** (`no_say`): one more act that nothing under a record names, that is not by the author of something under it, and that is no testimony
      about rights. This is the second half of GO-1, with every ground there is in the list.
    * What has opened stays open, and one open message gives just what is in it (`evidence_grows`, `evidence_bundle`). -/
namespace Ecrdt.One
variable {a : Deciding} {h k : List Fact} {S : Stage}

theorem not_both {r : Record} (b : Bad S r) : ¬ Good S r := by
  intro g
  cases b with
  | unmade _ no => cases g with | settled _ m _ => exact no m | fit _ m => exact no m
  | ground _ c o is =>
    cases g with
    | settled _ _ l => exact o l
    | fit _ _ cl => exact cl.2.1 c is
  | rests _ x o need is bad only =>
    cases g with
    | settled _ _ l => exact o l
    | fit _ _ _ _ _ _ found here rest => exact only _ (here _ need).1 (here _ need).2 (rest _ need)

/-! ## A part answers for itself -/

theorem Agree.symm {p : Part} (g : Agree p h k) : Agree p k h := fun f i => (g f i).symm
theorem Same.symm (s : Same h k) : Same k h := fun f => (s f).symm
theorem Same.agree (s : Same h k) (p : Part) : Agree p h k := fun f _ => s f
theorem Agree.here {p : Part} (g : Agree p h k) {r : Record} (n : Near p r.part) : Here h r ↔ Here k r :=
  ⟨fun x => ⟨(g (.record r) ⟨x.2, n⟩).mp x.1, x.2⟩, fun x => ⟨(g (.record r) ⟨x.2, n⟩).mpr x.1, x.2⟩⟩
theorem stage_eq (law : a.Lawful) {p : Part} (g : Agree p h k) : stage a h p = stage a k p := by
  have ⟨c, m, w⟩ := law.near g
  unfold stage
  congr 1
  · funext r; exact propext (and_congr_left fun e => g.here (.inl e))
  · funext s; exact propext (and_congr_left fun n => c s n)
  · funext r x; exact propext (and_congr_right fun e => ((m r e).1 x).1)
  · funext r x; exact propext (and_congr_right fun e => ((m r e).1 x).2)
  · funext r; exact propext (and_congr_right fun e => or_congr (m r e).2 ((m r e).1 .add).1)
  · funext x; exact (w x).1
  · funext r; refine propext (exists_congr fun q => exists_congr fun x => exists_congr fun l => ?_)
    have mq : Near p q.part → (a.may h q x ↔ a.may k q x) := fun n => by
      have g' : Agree q.part h k := fun f i => g f (by
        rcases n with e | e <;> rw [e] at i
        · exact i
        · cases f <;> simp_all [InPart, Near])
      exact ((law.near g').2.1 q rfl).1 x |>.1
    exact ⟨fun ⟨i, d, n, m, t⟩ => ⟨(g (.newer q x l) ⟨d, n⟩).mp i, d, n, (mq n).mp m, t⟩, fun ⟨i, d, n, m, t⟩ => ⟨(g (.newer q x l) ⟨d, n⟩).mpr i, d, n, (mq n).mpr m, t⟩⟩
/-- **A part answers for itself.** Two histories that hold the same records of a part, and the same about every part, answer alike about it. -/
theorem part_alone (law : a.Lawful) {p : Part} (g : Agree p h k) (r : Record) :
    (Good (stage a h p) r ↔ Good (stage a k p) r) ∧ (Bad (stage a h p) r ↔ Bad (stage a k p) r) := by rw [stage_eq law g]; exact ⟨.rfl, .rfl⟩
theorem only_agrees (h : List Fact) (p : Part) : Agree p (onlyPart h p) h := by
  intro f i; unfold onlyPart; rw [List.mem_filter]; cases f <;> simp_all [InPart, Near]
/-- MERGE-1, MERGE-4, MERGE-7 and MERGE-10: order, grouping and repetition make no difference. -/
theorem same_answers (law : a.Lawful) (s : Same h k) (p : Part) (r : Record) :
    (Good (stage a h p) r ↔ Good (stage a k p) r) ∧ (Bad (stage a h p) r ↔ Bad (stage a k p) r) := part_alone law (s.agree p) r

/-! ## What has no say changes nothing -/

theorem covers_ids {d : Does} {i : Id} (m : i ∈ d.covers) : i ∈ d.ids := by cases d <;> simp_all [Does.covers, Does.ids]
theorem near_of {r : Record} {i : Id} (m : i ∈ r.ids ++ r.saw) : r.near i.act := by
  by_cases e : i.act = r.name
  · exact .inl e
  · exact .inr (List.mem_append_left _ (List.mem_append_right _ (List.mem_filter.mpr ⟨List.mem_map_of_mem m, by simp [e]⟩)))
theorem ids_names {r : Record} {i : Id} (m : i ∈ r.ids) : r.near i.act := near_of (List.mem_append_left _ m)
theorem saw_names {r : Record} {i : Id} (m : i ∈ r.saw) : r.near i.act := near_of (List.mem_append_right _ m)
theorem above_names {r : Record} {n : Name} (e : r.above = some n) : n ∈ r.names := List.mem_append_right _ (by simp [e])
theorem needs_names {r : Record} {n : Name} (m : n ∈ r.needs) : n ∈ r.names := List.mem_append_left _ (List.mem_append_left _ m)
theorem named {r z : Record} {n : Name} (e : z.name = n) (m : n ∈ r.needs) : z.name ∈ r.names := e ▸ needs_names m
theorem effect_ids {r : Record} {e : Effect} {i : Id} (m : e ∈ r.effects) (c : i ∈ e.does.ids) : i ∈ r.ids := List.mem_flatMap.mpr ⟨e, m, List.mem_append_left _ c⟩
theorem follows_names {r : Record} {i : Id} (m : i ∈ r.follows) : r.near i.act := by
  obtain ⟨e, me, mi⟩ := List.mem_flatMap.mp m
  split at mi
  · exact saw_names (List.mem_append_left _ (List.mem_flatMap.mpr ⟨e, me, mi⟩))
  · cases mi

/-- The same words in force and the same rights, with these records. -/
abbrev Stage.with_ (S : Stage) (T : Record → Prop) : Stage := { S with there := T }

section
variable {r x : Record} (q : NoSay S r x) {T : Record → Prop} (up : ∀ z, S.there z → T z) (new : ∀ z, T z → z = x ∨ S.there z)
include q up new
omit q in
theorem there_iff {z : Record} (ne : z ≠ x) : T z ↔ S.there z := ⟨fun t => (new z t).resolve_left ne, up z⟩
variable {y : Record} (u : Under S r y)
include u
theorem named_more {z : Record} (n : y.near z.name) : T z ↔ S.there z := there_iff up new fun e => (q.unnamed y u).1 (e ▸ n)
theorem by_name {i : Id} (n : y.near i.act) (P : Record → Prop) : (∃ z, T z ∧ z.name = i.act ∧ P z) ↔ ∃ z, S.there z ∧ z.name = i.act ∧ P z :=
  exists_congr fun z => ⟨fun ⟨t, e, p⟩ => ⟨(named_more q up new u (e ▸ n)).mp t, e, p⟩, fun ⟨t, e, p⟩ => ⟨up z t, e, p⟩⟩
theorem made_more {i : Id} (n : y.near i.act) (w : Who) (j : Nat) : MadeBy T i w j ↔ MadeBy S.there i w j := by
  have ⟨no, nob⟩ := q.unnamed y u
  refine exists_congr fun z => exists_congr fun m => exists_congr fun e => ⟨fun ⟨t, me, d⟩ => ⟨(new z t).resolve_left ?_, me, d⟩, fun ⟨t, me, d⟩ => ⟨up z t, me, d⟩⟩
  rintro rfl
  rcases d with ⟨_, _, _, rfl, _⟩ | ⟨b, at_, d, rfl, _⟩
  · exact no n
  · exact nob m e b at_ me d n
theorem knows_more {i : Id} (n : y.near i.act) : Knows T i ↔ Knows S.there i := by
  have ⟨no, nob⟩ := q.unnamed y u
  refine exists_congr fun z => ⟨fun ⟨t, m, e, me, d⟩ => ⟨(new z t).resolve_left ?_, m, e, me, d⟩, fun ⟨t, rest⟩ => ⟨up z t, rest⟩⟩
  rintro rfl
  rcases d with rfl | ⟨b, at_, d, rfl, _⟩
  · exact no n
  · exact nob m e b at_ me d n
theorem other_more {i : Id} (n : y.near i.act) : Other (S.with_ T) y i ↔ Other S y i := by
  unfold Other; simp only [made_more q up new u n]
  exact or_congr .rfl (by_name q up new u n fun z => z.who ≠ y.who)
theorem over_more {e : Effect} (me : e ∈ y.effects) : WritesOver (S.with_ T) y e ↔ WritesOver S y e := by
  refine exists_congr fun s => exists_congr fun k => and_congr_right fun sp => and_congr_right fun _ => or_congr ?_ ?_
  · refine exists_congr fun b => and_congr_right fun bx => other_more q up new u (ids_names (effect_ids me ?_))
    have : b ∈ s.ids := List.mem_append_left _ (by simp [bx])
    revert sp; cases e.does <;> intro sp <;> cases sp <;> simp [Does.ids, this]
  · exact exists_congr fun i => and_congr_right fun mi => other_more q up new u (saw_names (List.mem_append_left _ (List.mem_flatMap.mpr ⟨e, me, mi⟩)))
theorem takes_more (c : Right) : Takes (S.with_ T) y c ↔ Takes S y c := by
  have o {e : Effect} (me : e ∈ y.effects) {i : Id} (mi : i ∈ e.does.covers) := other_more q up new u (ids_names (effect_ids me (covers_ids mi)))
  cases c <;> simp only [Takes]
  · refine exists_congr fun e => and_congr_right fun me => exists_congr fun c => exists_congr fun i => and_congr_right fun d => ?_
    exact by_name q up new u (ids_names (effect_ids me (by simp [d, Does.ids]))) fun z => z.who ≠ y.who
  · exact exists_congr fun e => and_congr_right fun me => and_congr .rfl (or_congr (exists_congr fun i => and_congr_right fun mi => o me mi) (or_congr .rfl (over_more q up new u me)))
  · exact exists_congr fun e => and_congr_right fun me => and_congr .rfl (or_congr (exists_congr fun i => and_congr_right fun mi => o me mi) .rfl)
theorem ahead_more (z : Record) : Ahead (S.with_ T) y z ↔ Ahead S y z :=
  ⟨fun ⟨t, a2, a3, a4, a5⟩ => ⟨(new z t).resolve_left fun e => q.room y u ⟨e ▸ a2, e ▸ a3, e ▸ a5⟩, a2, a3, a4, a5⟩, fun ⟨t, rest⟩ => ⟨up z t, rest⟩⟩
omit u in
theorem levelled_more {y : Record} : Under S r y → (Levelled (S.with_ T) y ↔ Levelled S y) := by
  intro u
  constructor <;> intro l
  · induction l with
    | settled y l => exact .settled y l
    | zero y a z => exact .zero y a z
    | next y z ab is one _ ih => have t := (named_more q up new u (.inr (above_names ab))).mp is; exact .next y z ab t one (ih (.more y z u t (above_names ab)))
  · induction l with
    | settled y l => exact .settled y l
    | zero y a z => exact .zero y a z
    | next y z ab is one _ ih => exact .next y z ab (up z is) one (ih (.more y z u is (above_names ab)))
omit u in
theorem raised_more {y : Record} : Under S r y → (Raised (S.with_ T) y ↔ Raised S y) := by
  intro u
  constructor <;> intro l
  · induction l with
    | start y a z => exact .start y a z
    | jump y z ab is ne => exact .jump y z ab ((named_more q up new u (.inr (above_names ab))).mp is) ne
    | on y z ab is o _ ih => have t := (named_more q up new u (.inr (above_names ab))).mp is; exact .on y z ab t o (ih (.more y z u t (above_names ab)))
  · induction l with
    | start y a z => exact .start y a z
    | jump y z ab is ne => exact .jump y z ab (up z is) ne
    | on y z ab is o _ ih => exact .on y z ab (up z is) o (ih (.more y z u is (above_names ab)))
theorem untrue_more : Untrue (S.with_ T) y ↔ Untrue S y := by
  unfold Untrue
  refine or_congr (exists_congr fun i => and_congr_right fun m => by_name q up new u (follows_names m) fun z => y.line ≤ z.line) (or_congr (raised_more q up new u) (or_congr
    (exists_congr fun (i : Id) => and_congr_right fun m => by_name q up new u (ids_names m) fun z => z.effects[i.nth]? = none) (or_congr ?_ ?_)))
  · refine exists_congr fun f => and_congr_right fun mf => exists_congr fun c => exists_congr fun i => and_congr_right fun d => ?_
    have := by_name q up new u (i := c) (ids_names (effect_ids mf (by simp [d, Does.ids]))) fun z => ∃ e, z.effects[c.nth]? = some e ∧ ∀ s, e.does ≠ .hide s
    simpa only [exists_and_left] using this
  · refine and_congr .rfl (exists_congr fun i => and_congr_right fun m => ?_)
    obtain ⟨e, me, mi⟩ := List.mem_flatMap.mp m
    exact other_more q up new u (ids_names (effect_ids me (covers_ids mi)))
theorem against_more (c : Ground) : Against (S.with_ T) y c ↔ Against S y c := by
  cases c with
  | untrue => exact untrue_more q up new u
  | right => exact exists_congr fun c => and_congr (takes_more q up new u c) .rfl
  | bound => unfold Against Over; simp only [ahead_more q up new u]
  | late | closed | claim => exact .rfl
theorem clear_more : Clear (S.with_ T) y ↔ Clear S y := by
  unfold Clear Shared; simp only [takes_more q up new u, against_more q up new u, ahead_more q up new u]; exact .rfl
omit u in
theorem good_more {y : Record} (g : Good S y) : Under S r y → Good (S.with_ T) y := by
  induction g with
  | settled y made l => exact fun _ => .settled y made l
  | fit y made clear sky known level found here rest ih =>
    intro u
    exact .fit y made ((clear_more q up new u).mpr clear) sky (fun i m => (knows_more q up new u (ids_names m)).mpr (known i m)) ((levelled_more q up new u).mpr level)
      found (fun n m => ⟨up _ (here n m).1, (here n m).2⟩) fun n m => ih n m (.more y _ u (here n m).1 (named (here n m).2 m))
omit u in
theorem good_less {y : Record} (g : Good (S.with_ T) y) : Under S r y → Good S y := by
  induction g with
  | settled y made l => exact fun _ => .settled y made l
  | fit y made clear sky known level found here rest ih =>
    intro u
    have there : ∀ n ∈ y.needs, S.there (found n) := fun n m => (named_more q up new u (.inr (named (here n m).2 m))).mp (here n m).1
    exact .fit y made ((clear_more q up new u).mp clear) sky (fun i m => (knows_more q up new u (ids_names m)).mp (known i m))
      ((levelled_more q up new u).mp level) found (fun n m => ⟨there n m, (here n m).2⟩) fun n m => ih n m (.more y _ u (there n m) (named (here n m).2 m))
omit u in
theorem bad_more {y : Record} (b : Bad S y) : Under S r y → Bad (S.with_ T) y := by
  induction b with
  | unmade y no => exact fun _ => .unmade y no
  | ground y c o is => exact fun u => .ground y c o ((against_more q up new u c).mpr is)
  | rests y z o need is _ only ih =>
    intro u
    refine .rests y z o need (up z is) (ih (.more y z u is (needs_names need))) fun w tw nw gw => ?_
    have tw' := (named_more q up new u (.inr (nw ▸ needs_names need))).mp tw
    exact only w tw' nw (good_less q up new gw (.more y w u tw' (nw ▸ needs_names need)))
omit u in
theorem bad_less {y : Record} (b : Bad (S.with_ T) y) : Under S r y → Bad S y := by
  induction b with
  | unmade y no => exact fun _ => .unmade y no
  | ground y c o is => exact fun u => .ground y c o ((against_more q up new u c).mp is)
  | rests y z o need is _ only ih =>
    intro u
    have tz := (named_more q up new u (.inr (needs_names need))).mp is
    exact .rests y z o need tz (ih (.more y z u tz (needs_names need))) fun w tw nw gw => only w (up w tw) nw (good_more q up new gw (.more y w u tw (nw ▸ needs_names need)))
omit u in
/-- **What has no say changes nothing.** The second half of GO-1, with GO-3, GO-5, GO-6 and the bound, the closings, the settled points and the claims all in it. -/
theorem no_say : (Good (S.with_ T) r ↔ Good S r) ∧ (Bad (S.with_ T) r ↔ Bad S r) :=
  ⟨⟨(good_less q up new · .self), (good_more q up new · .self)⟩, (bad_less q up new · .self), (bad_more q up new · .self)⟩
end
/-- One more act that is no testimony: only the records of its part are more. -/
theorem stage_more (law : a.Lawful) {x : Record} (act : ¬ x.isWord) (mute : ¬ a.tells h x) (p : Part) :
    stage a (.record x :: h) p = (stage a h p).with_ (At (.record x :: h) p) := by
  have ⟨c, m, w⟩ := law.still act mute
  unfold stage; congr 1
  · funext s; exact propext (and_congr (c s) .rfl)
  · funext r y; exact propext (and_congr .rfl ((m r).1 y).1)
  · funext r y; exact propext (and_congr .rfl ((m r).1 y).2)
  · funext r; exact propext (and_congr .rfl (or_congr (m r).2 ((m r).1 .add).1))
  · funext z; exact (w z p).1
  · funext r; refine propext (exists_congr fun q => exists_congr fun y => exists_congr fun l => and_congr ⟨fun i => (List.mem_cons.mp i).resolve_left (by simp), .tail _⟩ ?_)
    exact and_congr .rfl (and_congr .rfl (and_congr ((m q).1 y).1 .rfl))
theorem at_more {x z : Record} {p : Part} : (At h p z → At (.record x :: h) p z) ∧ (At (.record x :: h) p z → z = x ∨ At h p z) := by
  constructor
  · exact fun ⟨⟨a, b⟩, c⟩ => ⟨⟨.tail _ a, b⟩, c⟩
  · rintro ⟨⟨a, b⟩, c⟩; rcases List.mem_cons.mp a with e | a
    · cases e; exact .inl rfl
    · exact .inr ⟨⟨a, b⟩, c⟩
theorem no_say_here (law : a.Lawful) {r x : Record} (p : Part) (act : ¬ x.isWord) (mute : ¬ a.tells h x) (q : NoSay (stage a h p) r x) :
    (Good (stage a (.record x :: h) p) r ↔ Good (stage a h p) r) ∧ (Bad (stage a (.record x :: h) p) r ↔ Bad (stage a h p) r) := by
  rw [stage_more law act mute]; exact no_say q (fun _ => at_more.1) fun _ => at_more.2

/-- **Nobody can claim a number that is out of reach** (COST-8). One that counts stands no higher than there are records in that part, or than those above something settled. So one
    record by a cheat never makes the numbers of everybody else's longer, and nobody writes something that no later change can get past (TYPE-14). -/
theorem in_reach {r : Record} (l : Levelled S r) (all : List Record) (has : ∀ x, S.there x → x ∈ all) : ∃ base, (base = 0 ∨ ∃ y, Listed S y ∧ base = y.line) ∧ r.line ≤ base + all.length := by
  have : ∃ base, (base = 0 ∨ ∃ y, Listed S y ∧ base = y.line) ∧ base ≤ r.line ∧ ∀ n, base ≤ n → n < r.line → ∃ x ∈ all, x.line = n := by
    induction l with
    | settled r l => exact ⟨_, .inr ⟨r, l, rfl⟩, Nat.le_refl _, fun n a b => by omega⟩
    | zero r _ z => exact ⟨0, .inl rfl, Nat.zero_le _, fun n a b => by omega⟩
    | next r y _ is one _ ih =>
      obtain ⟨b, is0, le, each⟩ := ih
      refine ⟨b, is0, by omega, fun n a lt => ?_⟩
      by_cases e : n = y.line
      · exact ⟨y, has y is, e.symm⟩
      · exact each n a (by omega)
  obtain ⟨b, is0, le, each⟩ := this
  refine ⟨b, is0, ?_⟩
  have sub : (List.range' b (r.line - b)) ⊆ all.map (·.line) := fun n m => by
    have := List.mem_range'_1.mp m
    obtain ⟨x, mx, e⟩ := each n this.1 (by omega)
    exact List.mem_map.mpr ⟨x, mx, e⟩
  have := (List.nodup_range' (s := b) (n := r.line - b)).length_le_of_subset sub
  simp only [List.length_range', List.length_map] at this; omega

/-! ## What has opened stays open -/

theorem mem_opened {keys : List Key} {ms : List Message} {n : Nat} {f : Fact} : f ∈ openedBy a keys ms (n + 1) ↔ ∃ m ∈ ms, Opens a keys (openedBy a keys ms n) m ∧ f ∈ m.facts := by
  simp [openedBy, and_assoc]
theorem mem_evidence {keys : List Key} {ms : List Message} {f : Fact} : f ∈ evidence a keys ms ↔ ∃ m ∈ ms, (∃ n, Opens a keys (openedBy a keys ms n) m) ∧ f ∈ m.facts := by
  simp only [evidence, List.mem_flatMap, List.mem_filter, decide_eq_true_eq]
  exact ⟨fun ⟨m, ⟨i, o⟩, x⟩ => ⟨m, i, o, x⟩, fun ⟨m, i, o, x⟩ => ⟨m, ⟨i, o⟩, x⟩⟩
section
variable (law : a.Lawful)
include law
theorem good_up {l : List Fact} (sub : ∀ f ∈ h, f ∈ l) {s : Record} (up : ∀ later, a.counts (h ++ later) s) : a.counts l s := by
  have same : Same (h ++ l) l := fun f => by rw [List.mem_append]; exact ⟨fun x => x.elim (sub f) id, .inr⟩
  exact ((law.near (same.agree s.part)).1 s (.inl rfl)).mp (up l)
theorem opens_up {ks ls : List Key} {l : List Fact} (kk : ∀ x ∈ ks, x ∈ ls) (sub : ∀ f ∈ h, f ∈ l) {m : Message} (o : Opens a ks h m) : Opens a ls l m := by
  have settled : ∀ n, SettledHere a h n → SettledHere a l n := fun n ⟨s, q, l', c, b, i⟩ => ⟨s, q, l', good_up law sub (law.settled b c), b, i⟩
  obtain ⟨⟨x, mx, hx⟩, all⟩ := o
  refine ⟨⟨x, mx, hx.imp (kk x) (sub _)⟩, fun n mn => ?_⟩
  rcases all n mn with ⟨r, i, e⟩ | own | ⟨s, c, b⟩ | ⟨y, z⟩
  · exact .inl ⟨r, ⟨sub _ i.1, i.2⟩, e⟩
  · exact .inr (.inl own)
  · exact .inr (.inr (.inl ⟨s, good_up law sub (law.dropped b c), b⟩))
  · exact .inr (.inr (.inr ⟨settled _ y, fun r i => settled _ (z r i)⟩))
theorem opened_up {ks ls : List Key} {ms ns : List Message} (kk : ∀ x ∈ ks, x ∈ ls) (mm : ∀ m ∈ ms, m ∈ ns) : ∀ n, ∀ f ∈ openedBy a ks ms n, f ∈ openedBy a ls ns n
  | 0, _, i => nomatch i
  | n + 1, f, i => by
    obtain ⟨m, im, o, x⟩ := mem_opened.mp i
    exact mem_opened.mpr ⟨m, mm m im, opens_up law kk (opened_up kk mm n) o, x⟩
/-- More messages, and more secrets, never take evidence away. -/
theorem evidence_grows {ks ls : List Key} {ms ns : List Message} (kk : ∀ x ∈ ks, x ∈ ls) (mm : ∀ m ∈ ms, m ∈ ns) {f : Fact} (i : f ∈ evidence a ks ms) : f ∈ evidence a ls ns := by
  obtain ⟨m, im, ⟨n, o⟩, x⟩ := mem_evidence.mp i
  exact mem_evidence.mpr ⟨m, mm m im, ⟨n, opens_up law kk (opened_up law kk mm n) o⟩, x⟩
theorem rounds {ks : List Key} {ms : List Message} {n : Nat} : ∀ {f}, f ∈ openedBy a ks ms n → f ∈ openedBy a ks ms (n + 1) := by
  induction n with
  | zero => exact fun i => nomatch i
  | succ n ih =>
    intro f i; obtain ⟨m, im, o, x⟩ := mem_opened.mp i
    exact mem_opened.mpr ⟨m, im, opens_up law (fun _ => id) (fun _ => ih) o, x⟩
theorem rounds_le {ks : List Key} {ms : List Message} {n m : Nat} (le : n ≤ m) {f} (i : f ∈ openedBy a ks ms n) : f ∈ openedBy a ks ms m := by
  induction le with | refl => exact i | step _ ih => exact rounds law ih
/-- After some round nothing more opens. -/
theorem all_open (ks : List Key) (ms : List Message) : ∃ n, ∀ f, f ∈ evidence a ks ms ↔ f ∈ openedBy a ks ms n := by
  have : ∀ l : List Message, (∀ m ∈ l, m ∈ ms) → ∃ n, ∀ m ∈ l, (∃ k, Opens a ks (openedBy a ks ms k) m) → Opens a ks (openedBy a ks ms n) m := by
    intro l; induction l with
    | nil => exact fun _ => ⟨0, fun _ i => nomatch i⟩
    | cons b l ih =>
      intro sub
      obtain ⟨n, all⟩ := ih fun m i => sub m (.tail _ i)
      by_cases c : ∃ k, Opens a ks (openedBy a ks ms k) b
      · obtain ⟨k, o⟩ := c
        refine ⟨max n k, fun m i e => (List.mem_cons.mp i).elim (fun q => q ▸ opens_up law (fun _ => id) (fun _ => rounds_le law (Nat.le_max_right _ _)) o) fun i => ?_⟩
        exact opens_up law (fun _ => id) (fun _ => rounds_le law (Nat.le_max_left _ _)) (all m i e)
      · exact ⟨n, fun m i e => (List.mem_cons.mp i).elim (fun q => absurd (q ▸ e) c) fun i => all m i e⟩
  obtain ⟨n, all⟩ := this ms fun _ => id
  refine ⟨n + 1, fun f => ⟨fun i => ?_, fun i => ?_⟩⟩
  · obtain ⟨m, im, o, x⟩ := mem_evidence.mp i; exact mem_opened.mpr ⟨m, im, all m im o, x⟩
  · obtain ⟨m, im, o, x⟩ := mem_opened.mp i; exact mem_evidence.mpr ⟨m, im, ⟨n, o⟩, x⟩
/-- **What is open is just what opens by what is open.** -/
theorem open_iff (ks : List Key) (ms : List Message) {m : Message} : Opens a ks (evidence a ks ms) m ↔ ∃ n, Opens a ks (openedBy a ks ms n) m := by
  obtain ⟨n, e⟩ := all_open law ks ms
  exact ⟨fun o => ⟨n, opens_up law (fun _ => id) (fun f => (e f).mp) o⟩, fun ⟨k, o⟩ => opens_up law (fun _ => id) (fun f x => (mem_evidence.mpr (by
    cases k with | zero => cases x | succ k => obtain ⟨m, im, o, y⟩ := mem_opened.mp x; exact ⟨m, im, ⟨k, o⟩, y⟩))) o⟩
theorem evidence_same {ks ls : List Key} {ms ns : List Message} (kk : ∀ x, x ∈ ks ↔ x ∈ ls) (mm : ∀ m, m ∈ ms ↔ m ∈ ns) : Same (evidence a ks ms) (evidence a ls ns) :=
  fun _ => ⟨evidence_grows law (fun x => (kk x).mp) fun m => (mm m).mp, evidence_grows law (fun x => (kk x).mpr) fun m => (mm m).mpr⟩
end
/-- One open message gives just what is in it. -/
theorem evidence_bundle (me : Owner) (h : List Fact) : Same (held a me [Library.bundle me h]) h := by
  intro f; unfold held; rw [mem_evidence]
  simp only [mail, Library.bundle, List.filterMap_cons, List.filterMap_nil, List.mem_singleton, exists_eq_left]
  exact ⟨And.right, fun i => ⟨⟨0, ⟨me.key, by simp⟩, fun n m => nomatch m⟩, i⟩⟩
theorem mail_append (l m : List Event) : mail (l ++ m) = mail l ++ mail m := by simp [mail]
theorem keys_append (l m : List Event) : typedKeys (l ++ m) = typedKeys l ++ typedKeys m := by simp [typedKeys]
theorem held_grows (law : a.Lawful) (me : Owner) (l m : List Event) : ∀ f ∈ held a me l, f ∈ held a me (l ++ m) := by
  intro f i; unfold held at i ⊢; rw [mail_append, keys_append]
  exact evidence_grows law (fun x i => by simp only [List.mem_cons, List.mem_append] at i ⊢; exact i.imp id .inl) (fun _ => List.mem_append_left _) i
end Ecrdt.One
