import Frank
import Core
/-! **Nobody signs for somebody else.** A record says for whom it was signed, and by which device. Only the second is certain. Managers in ranks and managers who are all equal go by the first alone. So Mallory could write "Alice" into what he signs, and was Alice.

    Here is what goes in front of either of them, or of any other way of deciding: **whatever a device signs for somebody whose device it is not is no evidence of anything**, neither in what they do nor in what they say. A device is somebody's if it is their first (`named`), or if
    one of theirs let it in. The first one needs no word. People are called by a number that comes from the key of their first device, so nobody can claim it.

    It keeps all that the way of deciding behind it keeps, also about what a device writes, and it keeps `Deciding.Owned`. Left out, and for the layer of people: shutting a device out, beginning again with a recovery secret, and coming in by an invitation. -/
namespace Ecrdt.One

/-- `T` are the words about every part that are here. -/
inductive Theirs (named : Who → Device → Prop) (T : Record → Prop) (w : Who) : Device → Prop where
  | first (d) (is : named w d) : Theirs named T w d
  | letIn (s d k) (here : T s) (by_ : s.who = w) (on_ : Theirs named T w s.device) (b : s.body = .says (.letIn d k)) : Theirs named T w d
/-- Whoever it says it was signed for has this device. -/
def Own (named : Who → Device → Prop) (h : List Fact) (r : Record) : Prop := Theirs named (At h everywhere) r.who r.device
open Classical in
/-- What is left without whatever was signed for somebody else. -/
noncomputable def genuine (named : Who → Device → Prop) (h : List Fact) : List Fact := h.filter fun | .record r => decide (Own named h r) | .newer r _ _ => decide (Own named h r) | _ => true
/-- That way of deciding, once it has put aside what was signed for somebody else. Where such a record would be allowed if the device were theirs, it waits, because the word that lets it in can still come. -/
noncomputable def devices (named : Who → Device → Prop) (a : Deciding) : Deciding where
  counts h s := Own named h s ∧ a.counts (genuine named h) s
  may h r x := Own named h r ∧ a.may (genuine named h) r x
  out h r x := a.out (genuine named h) r x
  now h w p x := a.now (genuine named h) w p x
  acts h w d := Theirs named (At h everywhere) w d
  once h r := Own named h r ∧ a.once (genuine named h) r
  most h w p := a.most (genuine named h) w p
  /- Whoever lets a device in makes evidence of all that it signed. -/
  say h s r x := a.say (genuine named h) s r x ∨ ∃ d k, s.body = .says (.letIn d k)
  tells h x := a.tells (genuine named h) x
  ends h d w p x := a.ends (genuine named h) d w p x
  cites h w p x := a.cites (genuine named h) w p x
  due h w p x n := a.due (genuine named h) w p x n
  joint := a.joint
  first := a.first
  open_ h w p x := a.open_ (genuine named h) w p x
  sealsTo h me w p := a.sealsTo (genuine named h) me w p
  anyone := a.anyone
  saidIn := a.saidIn
  takes := a.takes
  owner h p o := a.owner (genuine named h) p o

section
variable {named : Who → Device → Prop} {a : Deciding} {h k : List Fact}
theorem theirs_up {T U : Record → Prop} (up : ∀ s, T s → U s) {w d} (t : Theirs named T w d) : Theirs named U w d := by
  induction t with
  | first d is => exact .first d is
  | letIn s d k here by_ _ b ih => exact .letIn s d k (up s here) by_ ih b
theorem own_up (sub : ∀ f ∈ h, f ∈ k) {r : Record} (o : Own named h r) : Own named k r := theirs_up (fun _ x => ⟨⟨sub _ x.1.1, x.1.2⟩, x.2⟩) o
theorem mem_genuine {f : Fact} : f ∈ genuine named h ↔ f ∈ h ∧ ∀ r, (f = .record r ∨ ∃ x l, f = .newer r x l) → Own named h r := by
  classical
  unfold genuine; rw [List.mem_filter]
  refine and_congr_right fun _ => ?_
  cases f with
  | record r => rw [decide_eq_true_eq]; exact ⟨fun o r' e => by rcases e with e | ⟨_, _, e⟩ <;> cases e; exact o, fun o => o r (.inl rfl)⟩
  | newer r x l => rw [decide_eq_true_eq]; exact ⟨fun o r' e => by rcases e with e | ⟨_, _, e⟩ <;> cases e; exact o, fun o => o r (.inr ⟨x, l, rfl⟩)⟩
  | _ => exact ⟨fun _ r e => (by rcases e with e | ⟨_, _, e⟩ <;> cases e), fun _ => rfl⟩
theorem genuine_sub : ∀ f ∈ genuine named h, f ∈ h := fun _ i => (mem_genuine.mp i).1
theorem genuine_here {r : Record} (x : Here (genuine named h) r) : Here h r := ⟨genuine_sub _ x.1, x.2⟩
theorem genuine_up (sub : ∀ f ∈ h, f ∈ k) : ∀ f ∈ genuine named h, f ∈ genuine named k := fun _ i =>
  have ⟨x, o⟩ := mem_genuine.mp i; mem_genuine.mpr ⟨sub _ x, fun r e => own_up sub (o r e)⟩
theorem at_all {p : Part} (g : Agree p h k) : At h everywhere = At k everywhere := g.at_ (.inr rfl)
theorem own_near {p : Part} (g : Agree p h k) (r : Record) : Own named h r ↔ Own named k r := by unfold Own; rw [at_all g]
theorem genuine_near {p : Part} (g : Agree p h k) : Agree p (genuine named h) (genuine named k) := fun f i => by
  rw [mem_genuine, mem_genuine, g f i]; exact and_congr_right fun _ => forall_congr' fun r => imp_congr_right fun _ => own_near g r
/-- It lets a device in, and says so on a device of whoever it is for. Only then does anything become evidence that was none. -/
def Opens_ (named : Who → Device → Prop) (h : List Fact) (s : Record) : Prop := (∃ d k, s.body = .says (.letIn d k)) ∧ Own named h s ∧ s.doc = home
theorem theirs_more {s : Record} (no : ¬ Opens_ named h s) {w d} : Theirs named (At (.record s :: h) everywhere) w d ↔ Theirs named (At h everywhere) w d := by
  refine ⟨fun t => ?_, theirs_up fun _ x => ⟨⟨.tail _ x.1.1, x.1.2⟩, x.2⟩⟩
  induction t with
  | first d is => exact .first d is
  | letIn t d k here by_ _ b ih =>
    refine .letIn t d k ⟨⟨(List.mem_cons.mp here.1.1).resolve_left fun e => ?_, here.1.2⟩, here.2⟩ by_ ih b
    cases e; exact no ⟨⟨d, k, b⟩, by unfold Own; rw [by_]; exact ih, here.1.2⟩
theorem own_more {s : Record} (no : ¬ Opens_ named h s) (r : Record) : Own named (.record s :: h) r ↔ Own named h r := theirs_more no
open Classical in
theorem genuine_more {s : Record} (no : ¬ Opens_ named h s) : genuine named (.record s :: h) = if Own named h s then .record s :: genuine named h else genuine named h := by
  have rest : h.filter (fun | .record r => decide (Own named (.record s :: h) r) | .newer r _ _ => decide (Own named (.record s :: h) r) | _ => true) = genuine named h := by
    unfold genuine; refine List.filter_congr fun f _ => ?_
    cases f <;> first | rfl | (simp only [own_more no])
  unfold genuine at rest ⊢; rw [List.filter_cons, rest]; simp only [own_more no, decide_eq_true_eq]
/-- One more record that lets no device in. Behind, it is one more, or nothing. -/
theorem split_more {s : Record} (no : ¬ Opens_ named h s) {P : List Fact → Prop} (more : Own named h s → P (.record s :: genuine named h)) (none_ : ¬ Own named h s → P (genuine named h)) : P (genuine named (.record s :: h)) := by
  rw [genuine_more no]; split
  · exact more ‹_›
  · exact none_ ‹_›
theorem no_letIn {s : Record} (no : ¬ ∃ d k, s.body = .says (.letIn d k)) : ¬ Opens_ named h s := fun x => no x.1
end

/-- What somebody else signs changes nothing about whose device something is. -/
theorem theirs_other {named : Who → Device → Prop} {h : List Fact} {s : Record} {w : Who} {d : Device} (ne : s.who ≠ w) (t : Theirs named (At (.record s :: h) everywhere) w d) : Theirs named (At h everywhere) w d := by
  induction t with
  | first d is => exact .first d is
  | letIn u d k here by_ _ b ih => exact .letIn u d k ⟨⟨(List.mem_cons.mp here.1.1).resolve_left fun e => by cases e; exact ne by_, here.1.2⟩, here.2⟩ by_ ih b
/-- To let in a device takes no right, so such a word always counts. -/
def FreeDevices (a : Deciding) : Prop := ∀ h s d k, Here h s → s.body = .says (.letIn d k) → a.counts h s
theorem devices_lawful {named : Who → Device → Prop} {a : Deciding} (L : a.Lawful) (free : FreeDevices a) : (devices named a).Lawful := by
  -- A word that lets a device in counts, if it was signed on one of theirs.
  have counted : ∀ {h s}, ¬ (devices named a).counts (.record s :: h) s → ¬ Opens_ named h s := fun {h s} no ⟨⟨d, k, b⟩, o, home_⟩ =>
    no ⟨own_up (fun _ => .tail _) o, free _ s d k ⟨mem_genuine.mpr ⟨.head _, fun r e => by rcases e with e | ⟨_, _, e⟩ <;> cases e; exact own_up (fun _ => .tail _) o⟩, home_⟩ b⟩
  exact {
    entitled := fun c b t => ⟨c.1, L.entitled c.2 b t⟩
    here := fun c => have ⟨x, w⟩ := L.here c.2; ⟨genuine_here x, w⟩
    near := fun {p h k} g => by
      have ⟨c, m, w⟩ := L.near (genuine_near (named := named) g)
      exact ⟨fun s n => and_congr (own_near g s) (c s n), fun r e => ⟨fun x => ⟨and_congr (own_near g r) ((m r e).1 x).1, ((m r e).1 x).2⟩, and_congr (own_near g r) (m r e).2⟩, w⟩
    device := fun g w d => by show Theirs named _ w d ↔ Theirs named _ w d; rw [at_all g]
    one := fun m o => L.one m.2 o
    idle := fun {h s} w t no => by
      have n := counted no
      have c : Own named h s → ¬ a.counts (.record s :: genuine named h) s := fun o c => no ⟨(own_more n s).mpr o, by classical rw [genuine_more n, ite_eq_left o]; exact c⟩
      have all : (∀ r x, a.may (genuine named (.record s :: h)) r x ↔ a.may (genuine named h) r x) ∧ ∀ w p x, a.now (genuine named (.record s :: h)) w p x ↔ a.now (genuine named h) w p x :=
        split_more n (P := fun g => (∀ r x, a.may g r x ↔ a.may (genuine named h) r x) ∧ ∀ w p x, a.now g w p x ↔ a.now (genuine named h) w p x) (fun o => L.idle w t (c o)) fun _ => ⟨fun _ _ => .rfl, fun _ _ _ => .rfl⟩
      exact ⟨fun r x => and_congr (own_more n r) (all.1 r x), all.2⟩
    quiet := fun {h s r x} w no => by
      have ⟨no, nl⟩ := not_or.mp no
      have n := no_letIn (named := named) (h := h) nl
      have all := split_more n (P := fun g => (a.may g r x ↔ a.may (genuine named h) r x) ∧ (a.out g r x ↔ a.out (genuine named h) r x) ∧ (x = .add → (a.once g r ↔ a.once (genuine named h) r)))
        (fun _ => L.quiet w no) fun _ => ⟨.rfl, .rfl, fun _ => .rfl⟩
      exact ⟨and_congr (own_more n r) all.1, all.2.1, fun e => and_congr (own_more n r) (all.2.2 e)⟩
    steady := fun {h s t} w ne no => by
      have n := no_letIn (named := named) (h := h) (not_or.mp (no .add)).2
      exact and_congr (own_more n t) (split_more n (P := fun g => a.counts g t ↔ a.counts (genuine named h) t) (fun _ => L.steady w ne fun x y => no x (.inl y)) fun _ => .rfl)
    reading := fun {h s v} b sh x sx => by
      have n : ¬ Opens_ named h s := no_letIn fun ⟨_, _, e⟩ => by rw [b] at e; cases e; cases sh
      have n' : ¬ Opens_ named h s.mum := no_letIn fun ⟨_, _, e⟩ => by cases e
      have all : (∀ r, a.may (genuine named (.record s :: h)) r x → a.may (genuine named (.record s.mum :: h)) r x) ∧ ∀ w p, a.now (genuine named (.record s :: h)) w p x → a.now (genuine named (.record s.mum :: h)) w p x := by
        classical
        rw [genuine_more n, genuine_more n']
        by_cases o : Own named h s
        · rw [ite_eq_left o, ite_eq_left (show Own named h s.mum from o)]; exact L.reading b sh x sx
        · rw [ite_eq_right o, ite_eq_right (show ¬ Own named h s.mum from o)]; exact ⟨fun _ => id, fun _ _ => id⟩
      exact ⟨fun r m => ⟨(own_more n' r).mpr ((own_more n r).mp m.1), all.1 r m.2⟩, all.2⟩
    still := fun {h x} act t => by
      have n := no_letIn (named := named) (h := h) (s := x) fun ⟨_, _, e⟩ => act ⟨_, e⟩
      have all := split_more n (P := fun g => (∀ s, a.counts g s ↔ a.counts (genuine named h) s) ∧ (∀ r, (∀ y, (a.may g r y ↔ a.may (genuine named h) r y) ∧ (a.out g r y ↔ a.out (genuine named h) r y)) ∧ (a.once g r ↔ a.once (genuine named h) r)) ∧
          ∀ w p, a.most g w p = a.most (genuine named h) w p ∧ ∀ y, a.now g w p y ↔ a.now (genuine named h) w p y)
        (fun _ => L.still act t) fun _ => ⟨fun _ => .rfl, fun _ => ⟨fun _ => ⟨.rfl, .rfl⟩, .rfl⟩, fun _ _ => ⟨rfl, fun _ => .rfl⟩⟩
      exact ⟨fun s => and_congr (own_more n s) (all.1 s), fun r => ⟨fun y => ⟨and_congr (own_more n r) ((all.2.1 r).1 y).1, ((all.2.1 r).1 y).2⟩, and_congr (own_more n r) (all.2.1 r).2⟩, all.2.2⟩
    somebody := fun _ => L.somebody _
    settled := fun b c later => ⟨own_up (fun _ => List.mem_append_left _) c.1, good_up L (genuine_up fun _ => List.mem_append_left _) (L.settled b c.2)⟩
    dropped := fun b c later => ⟨own_up (fun _ => List.mem_append_left _) c.1, good_up L (genuine_up fun _ => List.mem_append_left _) (L.dropped b c.2)⟩
    bound := fun {h s} w no v p => by
      have n := counted no
      have c : Own named h s → ¬ a.counts (.record s :: genuine named h) s := fun o c => no ⟨(own_more n s).mpr o, by classical rw [genuine_more n, ite_eq_left o]; exact c⟩
      exact split_more n (P := fun g => a.most g v p = a.most (genuine named h) v p) (fun o => L.bound w (c o) v p) fun _ => rfl
    given := fun nf cl => have x := L.given nf fun s w hs f gw => cl s w (genuine_here hs) (by
        obtain ⟨v, b, i⟩ := f; exact ⟨v, b, i.imp id fun ⟨c, l, u, e, t, k, ht, z⟩ => ⟨c, l, u, e, t, k, genuine_here ht, z⟩⟩) gw
      ⟨x.1, fun r x' gr y m => x.2 r x' gr y m.2⟩
    nearby := fun g w => L.nearby (genuine_near g) w
    apart := fun o => have ⟨s, t, hs, ht, z⟩ := L.apart o; ⟨s, t, genuine_here hs, genuine_here ht, z⟩
    readers := ⟨L.readers.1, fun n no => L.readers.2 n fun s x => no s (genuine_here x)⟩ }

/-- **And so nobody does anything in somebody else's name.** -/
theorem devices_owned (named : Who → Device → Prop) (a : Deciding) : (devices named a).Owned named :=
  ⟨fun t => by
      cases t with
      | first _ is => exact .inl is
      | letIn s _ k here by_ _ b => exact .inr ⟨s, here.1, by_, .inl ⟨k, b⟩⟩,
    fun {h _ _} m => .inl ⟨h, fun _ => id, m.1⟩⟩
/-- What a word brings behind them it brings with devices in front. -/
theorem brings_up {named : Who → Device → Prop} {a : Deciding} {h : List Fact} {s : Record} {w : Who} {x : Right} (b : a.Brings (genuine named h) s w x) : (devices named a).Brings h s w x := by
  obtain ⟨v, b, z⟩ := b
  refine ⟨v, b, ?_⟩
  cases v <;> first | exact z | exact ⟨let ⟨t, c, k, ht, y⟩ := z.1; ⟨t, c, k, genuine_here ht, y⟩, z.2⟩
theorem had_up {named : Who → Device → Prop} {a : Deciding} {h : List Fact} {w : Who} {x : Right} (y : a.Had (genuine named h) w x) : (devices named a).Had h w x := by
  induction y with
  | first w x is => exact .first w x is
  | given s w x v hs b is _ _ t ih => exact .given s w x v (genuine_here hs) b (brings_up is) t ih
  | manages w x _ ih => exact .manages w x ih
theorem moves_up {named : Who → Device → Prop} {a : Deciding} {h : List Fact} {s : Record} (m : a.Moves (genuine named h) s) : (devices named a).Moves h s := ⟨genuine_here m.1, m.2.1, had_up m.2.2⟩
theorem spoke_up {named : Who → Device → Prop} {a : Deciding} {h : List Fact} {w : Who} (x : a.Against (genuine named h) w) : (devices named a).Against h w :=
  x.imp (fun ⟨s, y, l, m, z⟩ => ⟨s, y, l, moves_up m, z⟩) fun ⟨s, t, q, q', m, m', l, ms, mt, z⟩ => ⟨s, t, q, q', m, m', l, moves_up ms, moves_up mt, z⟩
theorem heir_up {named : Who → Device → Prop} {a : Deciding} {h : List Fact} {p : Part} {w : Who} (x : a.Heir (genuine named h) p w) : (devices named a).Heir h p w := by
  induction x with
  | first w is => exact .first w is
  | handed s w k l hs b _ ih => exact .handed s w k l (genuine_here hs) b ih
/-- Whoever nobody spoke against at all, nobody spoke against who has a say behind the devices. -/
theorem unopposed_down {named : Who → Device → Prop} {a : Deciding} {h : List Fact} {p : Part} {w : Who} {o : Option Record} (x : (devices named a).Unopposed h p w o) : a.Unopposed (genuine named h) p w o := by
  induction x with
  | first w is no => exact .first w is fun y => no (spoke_up y)
  | given g l w by_ each many nd heard knew _ no ih => exact .given g l w by_ (fun s m => have ⟨x, y, z⟩ := each s m; ⟨x.2, y, z⟩) many nd heard knew ih fun y => no (spoke_up y)
/-- Written as it should be with devices in front, it is so behind them. -/
theorem devices_proper {named : Who → Device → Prop} {a : Deciding} (acts : ∀ h w d, a.acts h w d) {h : List Fact} {s : Record} {x : Right} (pr : (devices named a).Proper h s x) : a.Proper (genuine named h) s x :=
  ⟨pr.here, acts _ _ _, pr.cites, fun t a w n => pr.hears t (genuine_here a) w n, pr.itself, fun r a => pr.new r ⟨a.1.imp (genuine_sub _) fun ⟨x, l, m⟩ => ⟨x, l, genuine_sub _ m⟩, a.2⟩⟩
/-- One more word that lets in no device, signed on a device of whoever it is for: behind, it is one more. -/
theorem genuine_one {named : Who → Device → Prop} {h : List Fact} {s : Record} (o : Own named h s) (no : ¬ ∃ d k, s.body = .says (.letIn d k)) : genuine named (.record s :: h) = .record s :: genuine named h := by
  classical rw [genuine_more (no_letIn no), ite_eq_left o]
theorem genuine_all {named : Who → Device → Prop} {h : List Fact} : ∀ {l : List Fact}, (∀ f ∈ l, ∃ t, f = .record t ∧ Own named h t ∧ ¬ ∃ d k, t.body = .says (.letIn d k)) → genuine named (l ++ h) = l ++ genuine named h
  | [], _ => rfl
  | f :: l, all => by
    obtain ⟨t, rfl, o, no⟩ := all f (.head _)
    rw [List.cons_append, genuine_one (own_up (fun _ m => List.mem_append_right _ m) o) no, genuine_all fun f m => all f (.tail _ m)]; rfl
theorem genuine_timely {named : Who → Device → Prop} {h : List Fact} (t : Timely h) : Timely (genuine named h) := t.imp fun _ i r a => i r (genuine_here a)
theorem genuine_head {named : Who → Device → Prop} {h : List Fact} {r : Record} (a : Head (genuine named h) r) : Head h r := ⟨a.1.imp (genuine_sub _) fun ⟨x, l, m⟩ => ⟨x, l, genuine_sub _ m⟩, a.2⟩
theorem genuine_honoured {named : Who → Device → Prop} {h : List Fact} {s : Record} {n : Name} (x : Honoured (genuine named h) s n) : Honoured h s n := x.imp id fun ⟨d, w, x, l, m, hd, z⟩ => ⟨d, w, x, l, m, genuine_here hd, z⟩
/-- What it says of itself is so, if that is so of the way of deciding behind it, everybody has a first device, and there is as much room for everybody whatever is said. -/
theorem devices_frank {named : Who → Device → Prop} {a : Deciding} (L : a.Lawful) (F : a.Frank) (acts : ∀ h w d, a.acts h w d) (root : ∀ w, ∃ d, named w d) (same : ∀ h k w p, a.most h w p = a.most k w p) : (devices named a).Frank where
  room n no := F.room n fun s m x => no s m (genuine_here x)
  measured n := (n (same _ _ _ _)).elim
  testimony act t := have ⟨s, u, hs, hu, z⟩ := F.testimony act t; ⟨s, u, genuine_here hs, genuine_here hu, z⟩
  stranger t := (F.stranger t).imp had_up fun ⟨n, m, k⟩ => ⟨n, moves_up m, k⟩
  about {h s r x} w say := by
    rcases say with y | ⟨d, k, b⟩
    · rcases F.about w y with y | y | ⟨u, t, hu, ht, z⟩
      · exact .inl y
      · exact .inr (.inl (leans_up (fun f i => (List.mem_cons.mp i).elim (fun e => e ▸ .head _) fun i => .tail _ (genuine_sub f i)) y))
      · exact .inr (.inr ⟨u, t, genuine_here hu, genuine_here ht, z⟩)
    · exact .inl ⟨_, b, rfl⟩
  source := ⟨fun n => (F.source.1 n).imp had_up id, fun m => (F.source.2 m.2).imp had_up id⟩
  patient pl o := (F.patient pl o).imp (rooted_up fun _ x _ _ => genuine_here x) fun ⟨s, w, y, l, hs, b, z⟩ => ⟨s, w, y, l, genuine_here hs, b, .inl z⟩
  over ac e no m ro un := F.over (acts _ _ _) e (fun z => no (genuine_honoured z)) (fun z => m ⟨ac, z⟩) (rooted_up (fun _ x _ _ => x.2) ro) (un.imp id fun ⟨g, t, l, c, z⟩ => ⟨g, t, l, c.2, z⟩)
  housed h := have ⟨w, n⟩ := L.somebody (genuine named h); have ⟨d, r⟩ := root w; ⟨w, d, n, .first d r⟩
  mine ne n := (n ⟨theirs_other ne, theirs_up fun _ x => ⟨⟨.tail _ x.1.1, x.1.2⟩, x.2⟩⟩).elim
  whose := ⟨fun g o => F.whose.1 (genuine_near g) o, fun _ p t => F.whose.2.1 _ p (genuine_timely t), fun o => heir_up (F.whose.2.2 o)⟩
  cause o := have ⟨s, u, hs, hu, z⟩ := F.cause o; ⟨s, u, moves_up hs, moves_up hu, z⟩
  calm {h p} ti un := by
    have ⟨c1, c2⟩ := F.calm (genuine_timely ti) un
    refine ⟨fun s x pr no => ?_, fun s t x y le rs rt n1 n2 ms mt => ?_⟩
    · have u := c1 s x (devices_proper acts pr) no
      rw [← genuine_one (h := h) pr.signs fun ⟨d, k, e⟩ => no d k e] at u; exact u
    · have ls : ¬ ∃ d k, s.body = .says (.letIn d k) := fun ⟨_, _, e⟩ => ms _ e
      have lt : ¬ ∃ d k, t.body = .says (.letIn d k) := fun ⟨_, _, e⟩ => mt _ e
      have os : Own named h s := rs.signs; have ot : Own named h t := rt.signs
      have u := c2 s t x y le (devices_proper acts rs) (devices_proper acts rt) n1 n2 ms mt
      rw [← genuine_one (h := h) os ls, ← genuine_one (own_up (fun _ => .tail _) ot) lt] at u; exact u
  shown {h s t p l m} ti un ne bs bt ps pt rs rt n1 n2 es et := by
    have ls : ¬ ∃ d k, s.body = .says (.letIn d k) := fun ⟨_, _, e⟩ => by rw [bs] at e; cases e
    have lt : ¬ ∃ d k, t.body = .says (.letIn d k) := fun ⟨_, _, e⟩ => by rw [bt] at e; cases e
    have os : Own named h s := rs.signs; have ot : Own named h t := rt.signs
    have es : a.ends (genuine named (.record s :: h)) s t.who p .manage := es
    have et : a.ends (genuine named (.record t :: h)) t s.who p .manage := et
    rw [genuine_one os ls] at es; rw [genuine_one ot lt] at et
    show a.open_ (genuine named _) _ _ _ ∧ a.open_ (genuine named _) _ _ _
    rw [genuine_one (own_up (fun _ => .tail _) ot) lt, genuine_one os ls]
    exact F.shown (genuine_timely ti) un ne bs bt ps pt (devices_proper acts rs) (devices_proper acts rt) n1 n2 es et
  turns {h s t p q u l m v} ti un bs bt ne ps pt rs rt n1 n2 nn os ot d := by
    have ls : ¬ ∃ d k, s.body = .says (.letIn d k) := fun ⟨_, _, e⟩ => by rw [bs] at e; cases e
    have lt : ¬ ∃ d k, t.body = .says (.letIn d k) := fun ⟨_, _, e⟩ => by rw [bt] at e; cases e
    have own_s : Own named h s := rs.signs; have own_t : Own named h t := rt.signs
    have two : ∀ {x y : Record}, Own named h x → Own named h y → (¬ ∃ d k, x.body = .says (.letIn d k)) → (¬ ∃ d k, y.body = .says (.letIn d k)) → genuine named (.record x :: .record y :: h) = .record x :: .record y :: genuine named h := fun ox oy lx ly => by
      rw [genuine_one (own_up (fun _ => .tail _) ox) lx, genuine_one oy ly]
    show a.open_ (genuine named _) _ _ _
    rw [two own_t own_s lt ls]
    refine F.turns (genuine_timely ti) un bs bt ne ps pt (devices_proper acts rs) (devices_proper acts rt) n1 n2 nn os ot fun k => d ?_
    show a.now (genuine named _) _ _ _ ↔ a.now (genuine named _) _ _ _
    rw [two (x := t.hearing s) (y := s) own_t own_s lt ls, two (x := s.hearing t) (y := t) own_s own_t ls lt]; exact k
  certain ti un := F.certain (genuine_timely ti) (unopposed_down un)
  mends {h p} on ti dev := by
    have ⟨l, each, no⟩ := F.mends (h := genuine named h) (p := p) on (genuine_timely ti) fun _ _ => acts _ _ _
    refine ⟨l, each, fun w => ?_⟩
    show ¬ a.open_ (genuine named _) _ _ _
    rw [genuine_all fun f m => ?_]; exact no w
    obtain ⟨s, ms, rfl⟩ := List.mem_map.mp m
    obtain ⟨_, d, at_, v, b⟩ := each s ms
    exact ⟨s, rfl, by unfold Own; rw [d]; exact dev _ at_, fun ⟨_, _, e⟩ => by rw [b] at e; cases e⟩

/-! ## And what a device writes has the force that it should have -/

/-- **With devices in front, all nine laws about what a device writes hold as before**, if they hold behind it and everybody has a first device. Whoever signs signs on a device of theirs, and so do those who agree. How a device goes is for the layer of people. -/
theorem devices_writes {named : Who → Device → Prop} {a : Deciding} (L : a.Lawful) (W : a.Writes) (acts : ∀ h w d, a.acts h w d) (root : ∀ w, ∃ d, named w d) : (devices named a).Writes where
  cited ti n no pr := ⟨pr.signs, W.cited (genuine_timely ti) n no (devices_proper acts pr)⟩
  said {h s v x} ti b t nx pl n no pr := by
    have ⟨q, c⟩ := W.said (genuine_timely ti) b t nx pl n no (devices_proper acts pr)
    have o : Own named h (s.from_ q) := pr.signs
    refine ⟨q, own_up (fun _ => .tail _) o, ?_⟩
    rw [genuine_one o]; exact c
    rintro ⟨d, k, e⟩
    unfold Record.from_ at e; rw [b] at e; cases v <;> first | (cases e; done) | (cases t; done)
  able h p ti := by
    have ⟨me, n, _, rest⟩ := W.able (genuine named h) p (genuine_timely ti)
    have ⟨d0, r0⟩ := root me
    refine ⟨me, n, ⟨d0, .first d0 r0⟩, rest.imp id fun ⟨no, all⟩ => ⟨no, fun s w x D on by_ at_ nw pl pr oth en sign => ?_⟩⟩
    have ⟨a1, a2⟩ := all s w x D on by_ at_ nw pl (devices_proper acts pr) oth en fun _ _ => acts _ _ _
    -- They all sign on devices of theirs, and none of them lets one in.
    have go : ∀ {q l}, (∀ d k, (s.from_ q).body ≠ .says (.letIn d k)) → Agreeing D on (s.from_ q) l → genuine named (l ++ .record (s.from_ q) :: h) = l ++ .record (s.from_ q) :: genuine named h := fun {q l} nl ag => by
      have o : Own named h (s.from_ q) := pr.signs
      rw [genuine_all fun f m => ?_, genuine_one o fun ⟨d, k, e⟩ => nl d k e]
      obtain ⟨t, e, td, dv, b⟩ := ag f m
      refine ⟨t, e, own_up (h := h) (fun _ => .tail _) (by unfold Own; rw [dv]; exact sign _ td), fun ⟨d, k, z⟩ => ?_⟩
      rcases b with b | ⟨b, _⟩
      · rw [b] at z; cases z
      · exact nl d k (b.symm.trans z)
    refine ⟨fun ns b ow side => ?_, fun t q' b => ?_⟩
    · have ⟨q, l, ag, e⟩ := a1 ns b ow (side.imp id fun no x => no (had_up x))
      refine ⟨q, l, ag, ?_⟩
      show a.ends (genuine named _) _ _ _ _
      rw [go (fun d k z => by unfold Record.from_ at z; rw [b] at z; cases z) ag]; exact e
    · have ⟨q, l, ag, e⟩ := a2 t q' b
      refine ⟨q, l, ag, ?_⟩
      show a.now (genuine named _) _ _ _ ∧ ¬ a.open_ (genuine named _) _ _ _
      rw [go (fun d k z => by unfold Record.from_ at z; rw [b] at z; cases z) ag]; exact e
  listed h w p x := W.listed (genuine named h) w p x
  spared {h w p x s l} ti hd b sp si pr un li lists := by
    have no : ¬ ∃ d k, s.body = .says (.letIn d k) := fun ⟨_, _, e⟩ => by rw [b] at e; cases e
    have o : Own named h s := pr.signs
    have own := own_more (named := named) (no_letIn (h := h) no)
    have hd' : OneHead (genuine named h) := ⟨fun r t a b => hd.1 r t (genuine_head a) (genuine_head b), fun r x y l m a b => hd.2 r x y l m (genuine_sub _ a) (genuine_sub _ b)⟩
    have owner_ : ∀ {r}, Head (genuine named h) r → Own named h r := fun {r} a => a.1.elim (fun m => (mem_genuine.mp m).2 r (.inl rfl)) fun ⟨x, l, m⟩ => (mem_genuine.mp m).2 r (.inr ⟨x, l, rfl⟩)
    have ⟨c1, c2, c3⟩ := W.spared (genuine_timely ti) hd' b sp si (devices_proper acts pr) un li fun r a w n q m =>
      have ⟨d, m, hd, ad, dp, z⟩ := lists r (genuine_head a) w n q ⟨owner_ a, m⟩
      ⟨d, m, ⟨mem_genuine.mpr ⟨hd.1, fun r e => by rcases e with e | ⟨_, _, e⟩ <;> cases e; exact ad⟩, hd.2⟩, acts _ _ _, dp, z⟩
    refine ⟨fun r y i => ?_, fun r y nw no' m => ?_, fun r hr nl => ?_⟩
    · show Own named _ r ∧ a.may (genuine named _) r y ↔ Own named h r ∧ _
      rw [genuine_one o no]
      by_cases q : Own named h r
      · refine and_congr (own r) (c1 r y (i.imp (fun ⟨x, y⟩ => ⟨⟨mem_genuine.mpr ⟨x.1, fun r e => by rcases e with e | ⟨_, _, e⟩ <;> cases e; exact q⟩, x.2⟩, y⟩) fun ⟨⟨m, x⟩, d, y⟩ =>
          ⟨⟨m, mem_genuine.mpr ⟨x, fun r e => by rcases e with e | ⟨_, _, e⟩ <;> cases e; exact q⟩⟩, d, fun z => y (genuine_sub _ z)⟩))
      · exact ⟨fun z => absurd ((own r).mp z.1) q, fun z => absurd z.1 q⟩
    · have m : Own named _ r ∧ a.may (genuine named _) r y := m
      rw [genuine_one o no] at m
      exact ⟨(own r).mp m.1, c2 r y nw (fun t a => no' t (genuine_head a)) m.2⟩
    · show Own named _ r ∧ a.counts (genuine named _) r ↔ Own named h r ∧ _
      rw [genuine_one o no]
      by_cases q : Own named h r
      · exact and_congr (own r) (c3 r ⟨mem_genuine.mpr ⟨hr.1, fun r e => by rcases e with e | ⟨_, _, e⟩ <;> cases e; exact q⟩, hr.2⟩ nl)
      · exact ⟨fun z => absurd ((own r).mp z.1) q, fun z => absurd z.1 q⟩
  held {h w p x s l} b e no := by
    have ⟨x1, xo, x2⟩ := W.held b e fun g c y => no g ⟨(mem_genuine.mp (L.here c).1.1).2 g (.inl rfl), c⟩ y
    exact ⟨x1, xo, fun r e1 e2 n m => x2 r e1 e2 (fun z => n (genuine_honoured z)) m.2⟩
  shared j h s w p := W.shared j _ s w p
  joins {h w x s t q} ti b pr un tn r y nu nt := by
    have no : ¬ ∃ d k, s.body = .says (.letIn d k) := fun ⟨_, _, e⟩ => by rw [b] at e; cases e
    have o : Own named h s := pr.signs
    show Own named _ r ∧ a.may (genuine named _) r y ↔ _ ∧ _
    rw [genuine_one o no]
    exact and_congr (own_more (no_letIn no) r) (W.joins (genuine_timely ti) b (devices_proper acts pr) un tn r y nu nt)
  narrow {h s w x} nj := by
    have ⟨n1, n2⟩ := W.narrow (h := genuine named h) (s := s) (w := w) (x := x) nj
    have lm : ¬ ∃ d k, s.mum.body = .says (.letIn d k) := fun ⟨_, _, e⟩ => by cases e
    have both : (¬ ∃ d k, s.body = .says (.letIn d k)) → (Own named h s → genuine named (.record s :: h) = .record s :: genuine named h ∧ genuine named (.record s.mum :: h) = .record s.mum :: genuine named h) ∧
        (¬ Own named h s → genuine named (.record s :: h) = genuine named h ∧ genuine named (.record s.mum :: h) = genuine named h) := fun no =>
      ⟨fun o => ⟨genuine_one o no, genuine_one (s := s.mum) o lm⟩, fun o => by classical exact ⟨by rw [genuine_more (no_letIn no), ite_eq_right o], by rw [genuine_more (no_letIn lm), ite_eq_right (show ¬ Own named h s.mum from o)]⟩⟩
    constructor
    · intro l b li r y nl le m
      have no : ¬ ∃ d k, s.body = .says (.letIn d k) := fun ⟨_, _, e⟩ => by rw [b] at e; cases e
      have m : Own named _ r ∧ a.may (genuine named _) r y := m
      refine ⟨(own_more (no_letIn no) r).mpr ((own_more (no_letIn lm) r).mp m.1), ?_⟩
      show a.may (genuine named _) r y
      by_cases o : Own named h s
      · rw [((both no).1 o).1]; have m := m.2; rw [((both no).1 o).2] at m
        exact n1 b (fun m hm => li m (genuine_here hm)) r y nl (fun g hg gw k => le g (genuine_here hg) gw (leans_up (fun f i => (List.mem_cons.mp i).elim (fun e => e ▸ .head _) fun i => .tail _ (genuine_sub f i)) k)) m
      · rw [((both no).2 o).1]; have m := m.2; rwa [((both no).2 o).2] at m
    · intro t q b new r y nu nt
      have no : ¬ ∃ d k, s.body = .says (.letIn d k) := fun ⟨_, _, e⟩ => by rw [b] at e; cases e
      show Own named _ r ∧ a.may (genuine named _) r y ↔ Own named _ r ∧ a.may (genuine named _) r y
      refine and_congr ((own_more (no_letIn no) r).trans (own_more (no_letIn lm) r).symm) ?_
      by_cases o : Own named h s
      · rw [((both no).1 o).1, ((both no).1 o).2]; exact n2 b (fun r a => new r (genuine_head a)) r y nu nt
      · rw [((both no).2 o).1, ((both no).2 o).2]

/-! ## Behind it, managers in ranks, and managers who are all equal -/

theorem ranks_free (g : Grouping) : FreeDevices (ranks g) := fun h s d k x b => ⟨x, ⟨_, b⟩, by
  have : Ranks.aboutRight s = false := by unfold Ranks.aboutRight; rw [b]
  rw [this]; exact fun v x e t => by rw [b] at e; cases e; cases t⟩
theorem equal_free (c : Equals.Choice) : FreeDevices (Equals.equal c) := fun _ _ _ _ x b => ⟨x, _, b, nofun⟩
/-- One person began the document, and settles. -/
def Equals.one_ : Equals.Choice := { first := [0], some := by simp, settlers := [0] }
/-- **Both kinds of managers, with devices, keep every law of the interface, what it says of itself, all nine about what a device writes, and that nobody signs for somebody else.** For managers who are all equal that is so however many it takes and
    whosever the document is. So the one library of the first layer keeps all its lines with them (`with_devices`). -/
theorem both_with_devices {named : Who → Device → Prop} (root : ∀ w, ∃ d, named w d) (g : Grouping) (c : Equals.Choice) :
    ((devices named (ranks g)).Lawful ∧ (devices named (ranks g)).Frank ∧ (devices named (ranks g)).Writes ∧ (devices named (ranks g)).Owned named) ∧
      (devices named (Equals.equal c)).Lawful ∧ (devices named (Equals.equal c)).Frank ∧ (devices named (Equals.equal c)).Writes ∧ (devices named (Equals.equal c)).Owned named :=
  ⟨⟨devices_lawful (ranks_lawful g) (ranks_free g), devices_frank (ranks_lawful g) (ranks_frank g) (fun _ _ _ => trivial) root fun _ _ _ _ => rfl, devices_writes (ranks_lawful g) (ranks_writes g) (fun _ _ _ => trivial) root, devices_owned _ _⟩,
    devices_lawful (Equals.equal_lawful c) (equal_free c), devices_frank (Equals.equal_lawful c) (Equals.equal_frank c) (fun _ _ _ => trivial) root fun _ _ _ _ => rfl,
      devices_writes (Equals.equal_lawful c) (Equals.equal_writes c) (fun _ _ _ => trivial) root, devices_owned _ _⟩
end Ecrdt.One
