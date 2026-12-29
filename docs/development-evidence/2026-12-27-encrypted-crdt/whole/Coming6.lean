import Devices
import Coming5
/-! **Whoever left.** They say so themselves (`Word.leave`), on any device of theirs, and nobody has to agree. From then on no device is theirs any more (`devices`), so nothing that anybody signs for them is evidence, but what they listed. With their recovery secret they can begin again.

    Here is the other half. **Nobody who knows of it seals or gives them anything any more** (RIGHTS-31): they have no right in any part. One thing stays, that they are on the list of those who manage, if they were. Only whoever decides knows whether anybody else is left. So if all who manage leave at once, that did not work: each of them can show their
    secret and is there again, and can manage, or name somebody (RIGHTS-14). Otherwise the next device of somebody who manages takes them off that list, by itself. It is the word that puts them out, with all that they had listed.

    This stands outermost, in front of `devices`. -/
namespace Ecrdt.One
section
variable (named : Who → Device → Prop) (secret : Who → Key)
/-- They said that they leave, on a device that was theirs, and none is theirs now. -/
def HasLeft (h : List Fact) (w : Who) : Prop := (∃ v k l, Mine.Theirs named secret h w everywhere v ∧ v.body = .says (.leave k l)) ∧ ∀ d, ¬ Mine.In named secret h w d
/-- **Everything about people in a row**: whoever left, whose device something is, and what may stand behind that. -/
noncomputable def people (a : Deciding) : Deciding := { devices named secret a with
  now := fun h w p x => (devices named secret a).now h w p x ∧ (x = .manage ∨ ¬ HasLeft named secret h w)
  sealsTo := fun h me w p => (devices named secret a).sealsTo h me w p ∧ ¬ HasLeft named secret h w }
variable {named : Who → Device → Prop} {secret : Who → Key} {a : Deciding} {h k : List Fact} {p : Part} {w : Who} {x : Right} {r s : Record}
theorem left_alike (e : Mine.Alike_ named secret h k w everywhere) : HasLeft named secret h w ↔ HasLeft named secret k w := by unfold HasLeft; rw [e.all]; exact and_congr .rfl (forall_congr' fun d => not_congr (e.in_ d))
theorem left_near (g : Agree p h k) (w : Who) : HasLeft named secret h w ↔ HasLeft named secret k w := left_alike (Mine.alike_agree g (.inr rfl))
theorem left_more (no : ¬ Sieve.Sways s) (w : Who) : HasLeft named secret (.record s :: h) w ↔ HasLeft named secret h w := left_alike (Mine.alike_more fun y => no y.2.1)
/-- Who manages is asked behind. -/
theorem people_manage : (people named secret a).now h w p .manage ↔ (devices named secret a).now h w p .manage := and_iff_left (.inl rfl)
theorem people_took : (people named secret a).TookOver h s ↔ (devices named secret a).TookOver h s := .rfl
theorem people_heir : (people named secret a).Heir h p w ↔ (devices named secret a).Heir h p w := by
  constructor <;> intro i <;> induction i with
  | first w is => exact .first w is
  | handed s w k l hs b _ ih => exact .handed s w k l hs b ih
  | followed s w d hs b _ t ih => exact .followed s w d hs b ih t
theorem people_had : (people named secret a).Had h w x ↔ (devices named secret a).Had h w x :=
  ⟨had_to (a := people named secret a) (b := devices named secret a) (fun _ => id) (fun _ _ => id) people_heir.mp id, had_to (a := devices named secret a) (b := people named secret a) (fun _ => id) (fun _ _ => id) people_heir.mpr id⟩
theorem people_moves : (people named secret a).Moves h s ↔ (devices named secret a).Moves h s := and_congr .rfl (and_congr .rfl people_had)
theorem people_against : (people named secret a).Against h w ↔ (devices named secret a).Against h w := by unfold Deciding.Against; simp only [people_moves]; exact .rfl
theorem people_succeeds : (people named secret a).Succeeds h s ↔ (devices named secret a).Succeeds h s := by unfold Deciding.Succeeds; simp only [people_moves]
theorem people_brings : (people named secret a).Brings h s w x ↔ (devices named secret a).Brings h s w x := by
  refine exists_congr fun v => and_congr_right fun _ => ?_
  cases v <;> first | exact .rfl | exact and_congr_right fun _ => exists_congr fun _ => people_heir
theorem people_unopposed {o : Option Record} (u : (people named secret a).Unopposed h p w o) : (devices named secret a).Unopposed h p w o := by
  induction u with
  | first w is no => exact .first w is.1 fun y => no (people_against.mpr y)
  | given g l w by_ each many nd heard knew _ no ih => exact .given g l w by_ each many nd heard knew ih fun y => no (people_against.mpr y)
theorem people_again (g : (devices named secret a).Again p h k) : (people named secret a).Again p h k := by
  induction g with
  | self => exact .self
  | more k b z l _ is none_ home_ says ih => exact .more k b z l ih (people_manage.mpr is) none_ home_ says

theorem people_proper (pr : (people named secret a).Proper h s x) : (devices named secret a).Proper h s x := ⟨pr.here, pr.signs, pr.cites, pr.hears, pr.itself, pr.new⟩

/-- **With whoever left taken off, all laws hold as before.** -/
theorem people_laws (named : Who → Device → Prop) (secret : Who → Key) (I : a.Inner) : (people named secret a).Lawful ∧ (people named secret a).Frank ∧ (people named secret a).Writes ∧ (people named secret a).Owned named (Mine.Shows named secret) := by
  obtain ⟨L, F, W, O⟩ := devices_inner named secret I
  have sways_not : ∀ {s : Record} {v : Word}, s.body = .says v → v.sways = false → ¬ Sieve.Sways s := fun b y ⟨_, v', b', y'⟩ => by rw [b] at b'; cases b'; rw [y] at y'; cases y'
  have now_ : ∀ {h k w p x}, ((devices named secret a).now h w p x ↔ (devices named secret a).now k w p x) → (HasLeft named secret h w ↔ HasLeft named secret k w) → ((people named secret a).now h w p x ↔ (people named secret a).now k w p x) := fun n l => and_congr n (or_congr .rfl (not_congr l))
  refine ⟨?_, ?_, ?_, O⟩
  · exact {
      entitled := L.entitled, here := L.here, device := L.device, one := L.one, quiet := L.quiet, steady := L.steady, settled := L.settled, dropped := L.dropped, bound := L.bound, apart := L.apart
      near := fun g => have ⟨c, m, n⟩ := L.near g; ⟨c, m, fun w => ⟨(n w).1, fun x => now_ ((n w).2 x) (left_near g w)⟩⟩
      idle := fun {h s} ws nt nc => by
        have ⟨m, n⟩ := L.idle ws nt nc
        refine ⟨m, fun w p x => now_ (n w p x) (left_alike (Mine.alike_more fun ⟨by_, ⟨hd, v, b, y⟩, re⟩ => nc ?_))⟩
        -- A word about their devices that is evidence counts.
        have kept : Mine.Kept named secret (.record s :: h) s := ⟨fun _ => by_ ▸ re, fun no => absurd ⟨v, b, .inl y⟩ no⟩
        exact ⟨kept, I.free (Sieve.sift_here.mpr ⟨⟨.head _, hd⟩, kept⟩) b y⟩
      reading := fun {h s v} b sh x sx => by
        have ⟨m, n⟩ := L.reading (h := h) b sh x sx
        have ns : ¬ Sieve.Sways s := sways_not b (by cases v <;> first | rfl | cases sh)
        exact ⟨m, fun w p y => ⟨n w p y.1, y.2.imp id fun no l => no ((left_more ns w).mpr ((left_more (sways_not (s := s.mum) rfl rfl) w).mp l))⟩⟩
      still := fun {h x} act nt => by
        have ⟨c, m, n⟩ := L.still act nt
        exact ⟨c, m, fun w p => ⟨(n w p).1, fun y => now_ ((n w p).2 y) (left_more (fun ⟨_, v, b, _⟩ => act ⟨v, b⟩) w)⟩⟩
      somebody := fun h => (L.somebody h).imp fun _ => people_manage.mpr
      given := fun nf cl => have ⟨n, m⟩ := L.given nf cl; ⟨fun w p x g no y => n w p x g no y.1, m⟩
      nearby := fun g w => have ⟨o, s⟩ := L.nearby g w; ⟨o, fun me => and_congr (s me) (not_congr (left_near g w))⟩
      readers := fun {h me w p} => ⟨fun y => ⟨L.readers.1 y.1, .inr y.2⟩, fun n no => ⟨L.readers.2 n.1 no, n.2.resolve_left nofun⟩⟩ }
  · exact {
      floor := F.floor
      before := F.before, measured := F.measured, testimony := F.testimony, patient := F.patient, over := F.over, mine := F.mine
      stranger := fun t => (F.stranger t).imp people_had.mpr fun ⟨n, m, k⟩ => ⟨n, people_moves.mpr m, k⟩
      about := fun ws sa => (F.about ws sa).imp_left (Or.imp_left fun ⟨v, b, z⟩ => ⟨v, b, z.imp id (Or.imp id fun ⟨q, y, o, j, e⟩ => ⟨q, y, o, j, people_had.mpr e⟩)⟩)
      source := ⟨fun n => (F.source.1 n.1).imp people_had.mpr id, fun m => (F.source.2 m).imp people_had.mpr id⟩
      housed := fun h ti => have ⟨k, g, w, d, n, y⟩ := F.housed h ti; ⟨k, people_again g, w, d, people_manage.mpr n, y⟩
      whose := ⟨F.whose.1, F.whose.2.1, fun o => people_heir.mpr (F.whose.2.2 o)⟩
      cause := fun o => have ⟨s, t, m, n, z⟩ := F.cause o; ⟨s, t, people_moves.mpr m, people_moves.mpr n, z⟩
      calm := fun ti un => have ⟨c1, c2⟩ := F.calm ti un; ⟨fun s x pr no ns => c1 s x (people_proper pr) no fun y => ns (people_succeeds.mpr y), fun s t x y le ps pt n1 n2 ms mt ns nt => c2 s t x y le (people_proper ps) (people_proper pt) n1 n2 ms mt (fun y => ns (people_succeeds.mpr y)) fun y => nt (people_succeeds.mpr y)⟩
      shown := fun ti un ne bs bt ps pt rs rt => F.shown ti un ne bs bt ps pt (people_proper rs) (people_proper rt)
      turns := fun ti un bs bt ne ps pt rs rt n1 n2 nn os ot d => F.turns ti un bs bt ne ps pt (people_proper rs) (people_proper rt) n1 n2 nn os ot fun k => d (people_manage.trans (k.trans people_manage.symm))
      certain := fun ti u => have ⟨n, o⟩ := F.certain ti (people_unopposed u); ⟨people_manage.mpr n, o⟩
      mends := fun on E ti dev => have ⟨l, each, no⟩ := F.mends on E ti fun w i => dev w (i.imp people_manage.mpr id); ⟨l, fun s m => have ⟨a, e, b, c, d⟩ := each s m; ⟨a, e, b, c.imp people_manage.mpr id, d⟩, no⟩ }
  · exact {
      cited := fun ti n no pr => W.cited ti n.1 no (people_proper pr)
      said := fun ti b t nx pl n no pr => W.said ti b t nx pl n.1 no (people_proper pr)
      able := fun h p E ti => by
        have ⟨k, g, me, n, d, rest⟩ := W.able h p E ti
        refine ⟨k, people_again g, me, people_manage.mpr n, d, rest.imp (fun all v y => all v (people_manage.mp y)) fun ⟨no, all⟩ => ⟨no, fun s w x D on by_ at_ nw pl pr oth en sign => ?_⟩⟩
        have ⟨a1, a2⟩ := all s w x D on by_ at_ nw pl (people_proper pr) ⟨oth.1, fun d m => ⟨people_manage.mp (oth.2 d m).1, (oth.2 d m).2⟩⟩ (fun e => (en e).imp id fun f v o => f v (o.imp people_manage.mpr id)) sign
        refine ⟨fun ns b ow side => a1 ns b ow (side.imp id fun f y => f (people_had.mpr y)), fun t q' b dv => ?_⟩
        have ⟨q, l, ag, n, o⟩ := a2 t q' b dv
        refine ⟨q, l, ag, ⟨n, dv.imp id fun ⟨d, y⟩ lf => ?_⟩, o⟩
        -- None of these words is about a device.
        have go : ∀ l' : List Fact, (∀ f ∈ l', f ∈ l) → ∀ w, Mine.Alike_ named secret (l' ++ .record (s.from_ q) :: k) (.record (s.from_ q) :: k) w everywhere := fun l' => by
          induction l' with
          | nil => exact fun _ _ => ⟨rfl, rfl, rfl⟩
          | cons f l' ih =>
            intro sub w
            obtain ⟨t', e, _, _, b', _⟩ := ag f (sub f (.head _))
            subst e
            have a1 : Mine.Alike_ named secret (.record t' :: (l' ++ .record (s.from_ q) :: k)) (l' ++ .record (s.from_ q) :: k) w everywhere := Mine.alike_more fun ⟨_, ⟨_, v, bv, y⟩, _⟩ => by
              rcases b' with b' | ⟨b', _⟩
              · rw [b'] at bv; cases bv; cases y
              · rw [b'] at bv; unfold Record.from_ at bv; rw [b] at bv; cases bv; cases y
            have a2 := ih (fun f m => sub f (.tail _ m)) w
            exact ⟨a1.known.trans a2.known, a1.all.trans a2.all, a1.lists.trans a2.lists⟩
        have e1 := (go l (fun _ => id) w).in_ d
        have e2 := (Mine.alike_more (named := named) (secret := secret) (h := k) (s := s.from_ q) (w := w) (p := everywhere) fun ⟨_, ⟨_, v, bv, y⟩, _⟩ => by unfold Record.from_ at bv; rw [b] at bv; cases bv; cases y).in_ d
        exact lf.2 d (e1.mpr (e2.mpr y))
      listed := W.listed, shared := W.shared, narrow := W.narrow
      spared := fun ti hd b sp si pr => W.spared ti hd b sp si (people_proper pr)
      joins := fun ti b pr => W.joins ti b (people_proper pr)
      held := fun b e no => have ⟨x1, xo, x2⟩ := W.held b e fun g c z => no g c (z.imp id fun ⟨n, z⟩ => ⟨n, people_brings.mpr z⟩); ⟨fun n => x1 n.1, xo, x2⟩ }
end
end Ecrdt.One
