import Together
import Telling1
/-! **The lines about who stands where**, each with the comment that says which line it is: RIGHTS-4, RIGHTS-13, RIGHTS-15, RIGHTS-17, RIGHTS-29, RIGHTS-34, RIGHTS-37 for one's own place, RIGHTS-39, COST-5 for raising a bound. Those that hold for whatever keeps the laws are proved so. The others are proved for managers in ranks whose first place can change hands. -/
namespace Ecrdt.One

/-! ## For whatever keeps the laws -/

/-- What lies in this part, or is about every part. -/
def nearOnly (h : List Fact) (p : Part) : List Fact := h.filter fun | .record r | .newer r _ _ => decide (Near p r.part) | _ => true
theorem nearOnly_agree (h : List Fact) (p : Part) : Agree p h (nearOnly h p) := fun f i => by
  unfold nearOnly; rw [List.mem_filter]
  cases f <;> first | exact i.elim | exact ⟨fun m => ⟨m, decide_eq_true i.2⟩, And.left⟩
/-- **RIGHTS-4: no group of people can give anyone more than that group was given, in no part.** First: people to whom nobody else ever gave anything *in this part, or for every part*, have nothing there, whatever they give each other, and whatever they manage elsewhere. So whoever manages the kitchen lets nobody into the garden. Second: if nobody outside of the group ever gave one of them this right, or the
    right to manage, none of them has it. So whoever may only add things makes nobody one who may erase. By a loan, an invitation, a handing over or a naming as well: `Brings` says which words those are. -/
def RIGHTS_4 (a : Deciding) : Prop := (∀ h p (G : Who → Prop), (∀ w, G w → w ∉ a.first) → (∀ s w, Here h s → Near p s.part → Favours h s w → G w → G s.who) → ∀ w x, G w → (x = .read → ¬ a.anyone p) → ¬ a.now h w p x) ∧
  ∀ h p x (G : Who → Prop), (∀ w, G w → w ∉ a.first) → (∀ s w y, y = x ∨ y = .manage → Here h s → a.Brings h s w y → G w → G s.who) → ∀ w, G w → (x = .read → ¬ a.anyone p) → ¬ a.now h w p x ∧ ∀ r, r.who = w → r.part = p → ¬ a.may h r x
theorem rights_4 {a : Deciding} (L : a.Lawful) (F : a.Frank) : RIGHTS_4 a := by
  refine ⟨fun h p G nf cl w x gw nr n => ?_, fun h p x G nf cl w gw nr => ?_⟩
  · have ag := nearOnly_agree h p
    have here : ∀ {r}, Here (nearOnly h p) r → Here h r ∧ Near p r.part := fun {r} z => by
      have := List.mem_filter.mp z.1; exact ⟨⟨this.1, z.2⟩, of_decide_eq_true this.2⟩
    refine (L.given (h := nearOnly h p) nf fun s w hs f gw => ?_).1 w p x gw nr (((L.near ag).2.2 w).2 x |>.mp n)
    refine cl s w (here hs).1 (here hs).2 ?_ gw
    obtain ⟨v, b, z⟩ := f
    exact ⟨v, b, z.imp id fun ⟨c, l, u, e, t, k, ht, z⟩ => ⟨c, l, u, e, t, k, (here ht).1, z⟩⟩
  · have go : ∀ {w y}, a.Had h w y → y = x ∨ y = .manage → ¬ G w := fun {w y} had => by
      induction had with
      | first w x is => exact fun _ g => nf w g is
      | given s w y v hs b is _ own _ ih => exact fun o g => ih o (cl s w y o hs is g)
      | manages w y _ ih => exact fun _ => ih (.inr rfl)
    refine ⟨fun n => (F.source.1 n).elim (fun y => go y (.inl rfl) gw) fun ⟨e, y⟩ => nr e y, fun r e1 e2 m => (F.source.2 m).elim (fun y => go y (.inl rfl) (e1 ▸ gw)) fun ⟨e, y⟩ => nr e (e2 ▸ y)⟩
/-- **RIGHTS-17: different people can have different rights over different parts.** What is said in one part, by whomever, gives and takes nothing in any other. Only what is said about every part does. **And somebody can be let in to do one thing in one part**, and by that they can do it there and nothing elsewhere: there is somebody who can say so, if need be once they have begun again, as long as anybody's place is certain. A part can hold a single item, so this goes down to one entry of a list. (What of an item is seen elsewhere is
    a link to it, question 6.) -/
def RIGHTS_17 (a : Deciding) : Prop := ∀ h s p, ¬ Near p s.part → (∀ r x, r.part = p → (a.may (.record s :: h) r x ↔ a.may h r x) ∧ (a.out (.record s :: h) r x ↔ a.out h r x)) ∧ (∀ w x, a.now (.record s :: h) w p x ↔ a.now h w p x) ∧ ∀ w, a.most (.record s :: h) w p = a.most h w p
/-- The other half of it. -/
def RIGHTS_17_can (a : Deciding) : Prop := ∀ h₀ p, Timely h₀ → ∃ h, a.Again p h₀ h ∧ ((∀ v, a.now h v p .manage → a.open_ h v p .manage) ∨ ∀ w x, a.saidIn p x = p → x.plain = true → x ≠ .manage → ¬ a.now h w p .manage → (∃ d, a.acts h w d) →
  ∃ s, s.part = p ∧ (∃ q, s.body = .says (.give w x [] q)) ∧ a.now (.record s :: h) w p x ∧ ¬ a.open_ (.record s :: h) w p x)
theorem rights_17_can {a : Deciding} (W : a.Writes) : RIGHTS_17_can a := fun h₀ p ti => by
  obtain ⟨h, ag, me, n, ⟨d, dv⟩, rest⟩ := W.able h₀ p [] ti
  refine ⟨h, ag, rest.imp id fun ⟨no, all⟩ w x sp pl xm nw acts => ?_⟩
  obtain ⟨s, e1, e2, _, b, pr⟩ := can_write a h me p d .manage (.give w x [] []) dv
  have ⟨_, z⟩ := all s w x [] (fun _ => 0) e1 (e2.trans sp.symm) (fun m => nw (List.mem_singleton.mp m ▸ n)) pl pr ⟨by simp, fun _ m => nomatch m⟩ (fun e => absurd e xm) fun _ m => nomatch m
  obtain ⟨q, l, agr, n', o'⟩ := z [] [] b (.inr acts)
  have : l = [] := by
    cases l with
    | nil => rfl
    | cons f l => obtain ⟨_, _, m, _⟩ := agr f (.head _); cases m
  subst this
  refine ⟨s.from_ q, e2, ⟨q, by unfold Record.from_; rw [b]⟩, n', o'⟩
theorem rights_17 {a : Deciding} (L : a.Lawful) : RIGHTS_17 a := fun h s p no => by
  have ag : Agree p (.record s :: h) h := fun f i => ⟨fun m => (List.mem_cons.mp m).resolve_left fun e => by subst e; exact no i.2, .tail _⟩
  have ⟨_, m, w⟩ := L.near ag
  exact ⟨fun r x e => (m r e).1 x, fun v x => (w v).2 x, fun v => (w v).1⟩

/-! ### Whether something shows, where people disagree (RIGHTS-29) -/

/-- A word in this part, by somebody who may, says whether `i` shows, and nobody who may has said so since, having heard it. So whoever changes their own mind, and knows what they had said, needs nobody. And whoever has heard several of these ends the dispute by one word. -/
def LastSaid (a : Deciding) (h : List Fact) (p : Part) (i : Id) (s : Record) (yes : Bool) : Prop := At h p s ∧ a.counts h s ∧ s.body = .says (.shown i yes) ∧ ∀ t y, At h p t → a.counts h t → t.body = .says (.shown i y) → ¬ t.heeds s
/-- **Whether it shows.** `meanwhile` is what shows as long as nobody has said anything, or people have said both and nobody has settled that: what would show if none of them had spoken. That is the rule of the document, and not of whoever spoke last. -/
def ShowsBy (a : Deciding) (h : List Fact) (p : Part) (i : Id) (meanwhile : Prop) : Prop :=
  ((∃ s, LastSaid a h p i s true) ∧ ¬ ∃ s, LastSaid a h p i s false) ∨ (((∃ s, LastSaid a h p i s true) ↔ ∃ s, LastSaid a h p i s false) ∧ meanwhile)
/-- **RIGHTS-29: somebody can always settle it, everybody sees the same, and it is said what shows meanwhile.** Whoever has the same evidence of this part comes to the same answer. Whoever manages there, and has heard what was said, settles it with one word, whatever was said before by whomever. If two say it apart, the page shows what the document says for that case. And one's own later word is enough, because an earlier one that it had heard
    counts no longer. That somebody manages there is RIGHTS-14. -/
def RIGHTS_29 (a : Deciding) : Prop := (∀ h k p i m, Agree p h k → (ShowsBy a h p i m ↔ ShowsBy a k p i m)) ∧
  ∀ h s i yes, Timely h → s.body = .says (.shown i yes) → a.now h s.who s.part .manage → ¬ a.open_ h s.who s.part .manage → a.Proper h s .manage →
    ∃ q, ∀ m, ShowsBy a (.record (s.from_ q) :: h) s.part i m ↔ yes = true
theorem rights_29 {a : Deciding} (L : a.Lawful) (W : a.Writes) : RIGHTS_29 a := by
  refine ⟨fun h k p i m ag => ?_, fun h s i yes ti b n no pr => ?_⟩
  · have same : ∀ s y, LastSaid a h p i s y ↔ LastSaid a k p i s y := fun s y => by
      have e : At h p = At k p := ag.at_ (.inl rfl)
      have c : ∀ t, At k p t → (a.counts h t ↔ a.counts k t) := fun t z => (L.near ag).1 t (.inl z.2)
      unfold LastSaid; rw [e]
      exact and_congr_right fun z => and_congr (c s z) (and_congr .rfl (forall_congr' fun t => forall_congr' fun _ => forall_congr' fun z => imp_congr (c t z) .rfl))
    unfold ShowsBy; simp only [same]
  · obtain ⟨q, c⟩ := W.said ti b rfl nofun (by rintro w y (⟨_, _, e⟩ | ⟨_, e⟩) <;> cases e) n (fun _ => no) pr
    have b' : (s.from_ q).body = .says (.shown i yes) := ((Ranks.from_body s q).2 fun _ _ _ _ e => by rw [b] at e; cases e).trans b
    have at_ : At (.record (s.from_ q) :: h) s.part (s.from_ q) := ⟨⟨.head _, pr.here⟩, rfl⟩
    -- Nobody had heard of this one, and it had heard of all the others.
    have deaf : ∀ t, At (.record (s.from_ q) :: h) s.part t → ¬ t.heeds (s.from_ q) := fun t z hd => by
      rcases List.mem_cons.mp z.1.1 with e | m
      · cases e
        exact pr.itself (by
          have := hd; unfold Record.heeds at this
          have ho : (s.from_ q).honours = [] := by unfold Record.honours; rw [b']
          rw [ho] at this
          unfold Record.told; simp only [List.mem_append]; exact .inl (.inl (.inl (.inr (this.resolve_right List.not_mem_nil)))))
      · refine (pr.new t ⟨.inl m, z.1.2⟩).2 ?_
        unfold Record.told; simp only [List.mem_append]
        exact hd.elim (fun m => .inl (.inl (.inl (.inr m)))) fun m => .inl (.inl (.inr m))
    have mine : LastSaid a (.record (s.from_ q) :: h) s.part i (s.from_ q) yes := ⟨at_, c, b', fun t _ z _ _ => deaf t z⟩
    have only : ∀ t y, LastSaid a (.record (s.from_ q) :: h) s.part i t y → y = yes := fun t y ⟨z, _, bt, last⟩ => by
      rcases List.mem_cons.mp z.1.1 with e | m
      · cases e; rw [b'] at bt; cases bt; rfl
      · exact absurd (.inl (pr.hears t ⟨m, z.1.2⟩ ⟨_, bt⟩ (.inl z.2))) (last (s.from_ q) yes at_ c b')
    refine ⟨q, fun m => ?_⟩
    cases yes with
    | true => exact ⟨fun _ => rfl, fun _ => .inl ⟨⟨_, mine⟩, fun ⟨t, z⟩ => nomatch only t _ z⟩⟩
    | false => exact ⟨fun z => z.elim (fun z => absurd ⟨_, mine⟩ z.2) fun z => absurd (z.1.mpr ⟨_, mine⟩) fun ⟨t, z⟩ => (nomatch only t _ z), nofun⟩

/-! ## For managers in ranks, whose first place can change hands -/

/-- **These answer like managers in ranks whose first place can change hands**, whatever stands in front of them. `evid h` is what of `h` is evidence for them. Without a step that asks for devices that is all of it. -/
structure LikeRanks (F : Founding) (g : Grouping) (evid : List Fact → List Fact) (a : Deciding) : Prop where
  counts : ∀ {h s v}, s.body = .says v → v.takes ≠ some .settle → (∀ w x, v ≠ .lend w x) → (a.counts h s ↔ (Placed.placed F g).counts (evid h) s)
  now : ∀ {h w p x}, x = .manage ∨ (∃ d, a.acts h w d) → (Placed.placed F g).now (evid h) w p x → a.now h w p x
  owner : ∀ {h p o}, a.owner h p o ↔ (Placed.placed F g).owner (evid h) p o
  more : ∀ {h s}, ¬ Sieve.Sways s → evid (.record s :: h) = .record s :: evid h ∨ evid (.record s :: h) = evid h
  lasts : ∀ {h k}, (∀ f ∈ h, f ∈ k) → OneName k → Placed.SaysOnce F (evid k) → Placed.stood F (Placed.all_ (evid h)) <:+ Placed.stood F (Placed.all_ (evid k))
open Placed in
/-- **RIGHTS-34: whoever stands first can hand that place over, with their recovery secret.** `evid h` is what of all that is here is evidence (`LikeRanks`).
    (a) Whose the document is, is whoever stands first. (b) It can be said, and counts: as soon as whoever gets the place has said yes, and after them as many of those who are asked as it takes, the place is theirs, whatever else is here. (c) It is for good: whatever arrives later, also that a device is out on which something of this was signed, whoever stood there stands in the line as before, as long as of two
    words for one place no more people say yes to both than may lie. (d) Nothing from the old place counts that the handing over does not list, however old it says that it is. (e) If it was said twice before anybody confirmed it, those decide who confirm: by (b) it is the one that they say yes to. (f) Whoever stands there now can put out whoever stood there before, and nobody can put them out: that is
    `RIGHTS_13`. Who may settle does not go along (`Founding.settlers`), and it takes two of these. Whoever hands on can still leave and shut out a phone: that is said of oneself. -/
structure RIGHTS_34 (F : Founding) (evid : List Fact → List Fact) (a : Deciding) : Prop where
  whose : ∀ h p o, a.owner h p o ↔ ∃ s, (stood F (all_ (evid h)))[0]? = some s ∧ o = some s.who
  said : ∀ h (s0 : Stood) C Y x k l, (stood F (all_ (evid h)))[0]? = some s0 → Fits (evid h) C Y → evid (after_ h C Y) = after_ (evid h) C Y → C.who = s0.who → C.under = s0.names → C.body = .says (.hand x k l) → F.code C.who k → Confirms F.liars s0.asks C x Y →
    (∃ d, a.acts (after_ h C Y) x d) → a.counts (after_ h C Y) C ∧ (∀ p, a.owner (after_ h C Y) p (some x)) ∧ ∀ p r, r ≠ .settle → a.now (after_ h C Y) x p r
  lasts : ∀ h k, (∀ f ∈ h, f ∈ k) → OneName k → SaysOnce F (evid k) → stood F (all_ (evid h)) <:+ stood F (all_ (evid k))
  old : ∀ h m s H, (stood F (all_ (evid h)))[m]? = some s → Gave (stood F (all_ (evid h))) m H → (∀ (i : Nat) t, (stood F (all_ (evid h)))[i]? = some t → t.who = s.who → i = m) →
    ∀ u v x, u.who = s.who → u.body = .says v → v.takes = some x → x ≠ .settle → (∀ w y, v ≠ .lend w y) → ¬ Stays (evid h) u.part s H u → ¬ a.Bears h u →
      (∀ b, a.counts h b → b.name ∈ u.under ∨ u.name ∈ Ranks.known b → ∀ y t q, b.body ≠ .says (.give u.who y t q)) → ¬ a.counts h u
theorem rights_34 {F : Founding} {g : Grouping} {evid : List Fact → List Fact} {a : Deciding} (R : LikeRanks F g evid a) : RIGHTS_34 F evid a where
  whose _ _ _ := R.owner
  said h _ C Y x k l e f ev w u b s y dv := by
    have ⟨c, o, n⟩ := Placed.handing_works (g := g) e f w u b s y
    refine ⟨(R.counts b nofun nofun).mpr (ev ▸ c), fun p => R.owner.mpr (ev ▸ o p), fun p r nr => R.now (.inr dv) (ev ▸ n p r nr)⟩
  lasts _ _ := R.lasts
  old h m s H at_ gv only u v x w b t xs nl no nb perm c := by
    refine Placed.old_place (g := g) at_ gv only w b t xs no (fun ⟨t', c', z⟩ => nb ⟨t', ?_, z⟩) (fun b' cb k y t' q e => perm b' ?_ k y t' q e) ((R.counts b (by rw [t]; exact fun e => xs (Option.some.inj e)) nl).mp c)
    · rcases z with e | ⟨_, _, _, _, e, _⟩ <;> exact (R.counts e nofun nofun).mpr c'
    · exact (R.counts e nofun nofun).mpr cb
open Placed in
/-- **RIGHTS-15: a document names in advance who takes over managing.** (a) Whoever stands first named somebody, and more than half of those have said yes who are asked, each on a day that is late enough: then the place is theirs, and they can do everything there, also put out whoever stood there before (`Able`, RIGHTS-13). So a stolen phone of somebody who died can be cut off. What they had done stays. (b) Nobody gets there by themselves and nobody too
    early: whoever stands there now began the document, or as many of those who are asked have said yes as it takes, and to a successor each on a day so many days after the naming. If the successor is one of those who are asked, that is a yes, and somebody else has to say it too. If nobody is asked the place never goes on. (c) And it is for good: that is `RIGHTS_34`, for successors as well.
    **That whoever stood there was silent is not in the rule.** It is what each vouches for who says yes. If the rule went by what the old place says, whoever has the phone of a dead man could stop his successor for ever. (d) To settle takes two, always (`TWO_SETTLE`). *Deciding:* `Word.terms` names several who decide, and how many of them it takes. So nobody has to take that over. -/
structure RIGHTS_15 (F : Founding) (evid : List Fact → List Fact) (a : Deciding) : Prop where
  takes : ∀ h (s0 : Stood) N V Y x wait day, OneName (evid h) → (stood F (all_ (evid h)))[0]? = some s0 → all_ (evid h) N → N.who = s0.who → N.under = s0.names → Ranks.seat N = 0 → N.body = .says (.follows .manage x wait) → N.day = some day → Fits (evid h) V Y → evid (after_ h V Y) = after_ (evid h) V Y → V.who = x →
    V.body = .says (.takeOver N.name) → (∀ y ∈ Y, ∃ e, y.day = some e ∧ day + wait ≤ e) → (MoreThanHalf F.liars s0.asks fun d => d = x ∨ ∃ y ∈ Y, y.who = d) → (∃ d ∈ s0.asks, d ≠ x ∧ ∃ y ∈ Y, y.who = d) → (∃ d, a.acts (after_ h V Y) x d) →
      a.counts (after_ h V Y) V ∧ (∀ p, a.owner (after_ h V Y) p (some x)) ∧ ∀ p r, r ≠ .settle → a.now (after_ h V Y) x p r
  early : ∀ h (s : Stood) l, stood F (all_ (evid h)) = s :: l → (s.by_ = none ∧ s.who = F.first ∧ l = []) ∨ ∃ C t l', s.by_ = some C ∧ l = t :: l' ∧ a.counts h C ∧
    ((∃ k m, C.body = .says (.hand s.who k m) ∧ F.code C.who k ∧ MoreThanHalf F.liars t.asks fun d => Yes (all_ (evid h)) C.name d fun _ => True) ∨
      ∃ N wait day, all_ (evid h) N ∧ N.who = t.who ∧ N.body = .says (.follows .manage s.who wait) ∧ N.day = some day ∧ C.who = s.who ∧ C.body = .says (.takeOver N.name) ∧ (MoreThanHalf F.liars t.asks fun d => d = s.who ∨ Yes (all_ (evid h)) C.name d (day + wait ≤ ·)) ∧ ∃ d ∈ t.asks, d ≠ s.who ∧ Yes (all_ (evid h)) C.name d (day + wait ≤ ·))
theorem rights_15 {F : Founding} {g : Grouping} {evid : List Fact → List Fact} {a : Deciding} (R : LikeRanks F g evid a) : RIGHTS_15 F evid a where
  takes h _ N V Y x wait day one e n w u s b d f ev v bv ds half other dv := by
    have ⟨c, o, n⟩ := Placed.taking_works (g := g) one e n w u s b d f v bv ds half other
    exact ⟨(R.counts bv nofun nofun).mpr (ev ▸ c), fun p => R.owner.mpr (ev ▸ o p), fun p r nr => R.now (.inr dv) (ev ▸ n p r nr)⟩
  early h s l e := (Placed.nobody_early (g := g) e).imp id fun ⟨C, t, l', a1, a2, c, z⟩ => ⟨C, t, l', a1, a2, by
    rcases z with ⟨_, _, b, _⟩ | ⟨_, _, _, _, _, _, _, _, b, _⟩ <;> exact (R.counts b nofun nofun).mpr c, z⟩
open Placed in
/-- **RIGHTS-13, with everything in front: nobody takes anything from somebody who stands as high as they do**, by whatever word, and whoever stands in the first place loses nothing by anybody's word. (Words about one's own devices are left out: by these somebody takes away what they themselves had given.) It is `RIGHTS_13_line`, asked of evidence, and of what people may do from then on. -/
def RIGHTS_13_row (F : Founding) (g : Grouping) (evid : List Fact → List Fact) (a : Deciding) : Prop := ∀ h s, ¬ Sieve.Sways s → let p := s.part; let L := line F (evid h) p; line F (.record s :: evid h) p = L →
  (∀ w x, x ≠ .settle → (∃ d, a.acts (.record s :: h) w d) → ((∃ m, L.at_ w = some m ∧ m ≤ lvl L s ∧ Keeps L g (Counts L g (At (evid h) p)) w (g.of x) none) ∨ ∃ k b, g.of x = some k ∧ Stands L g (Counts L g (At (evid h) p)) w k none b ∧ (x = .recall → Ranks.past b = true) ∧ top L b ≤ lvl L s) → a.now (.record s :: h) w p x) ∧
  ∀ w x, a.owner h p (some w) → x ≠ .settle → (∃ d, a.acts (.record s :: h) w d) → a.now (.record s :: h) w p x
theorem rights_13_row {F : Founding} {g : Grouping} {evid : List Fact → List Fact} {a : Deciding} (R : LikeRanks F g evid a) : RIGHTS_13_row F g evid a := by
  intro h s ns p L same
  have ⟨x1, x2⟩ := Placed.rights_13_line F g (evid h) s same
  refine ⟨fun w x xs dv z => R.now (.inr dv) ?_, fun w x ow xs dv => R.now (.inr dv) ?_⟩
  · rcases R.more (h := h) ns with e | e
    · rw [e]; exact x1 w x none none_some xs z
    · rw [e]; exact .inr ⟨xs, z.imp (fun ⟨_, _, _, k⟩ => k) fun ⟨k, b, e, st, pa, _⟩ => ⟨k, e, b, st, pa⟩⟩
  · have ow := R.owner.mp ow
    rcases R.more (h := h) ns with e | e
    · rw [e]; exact x2 w x ow xs
    · rw [e]
      obtain ⟨t, e0, ew⟩ := ow; obtain ⟨t0, a, at0, _⟩ := Placed.now_first (F := F) (evid h) p
      rw [e0] at a; cases a; cases ew
      exact .inr ⟨xs, .inl ⟨0, at0, .inr fun _ d _ _ l => absurd l (Nat.not_lt_zero _)⟩⟩
/-- **Where all who manage are equal, a document that belongs to somebody belongs to nobody else, ever** (the part of RIGHTS-34 that is kept there). Whoever owned it at the beginning owns it, or nobody does, because she has gone. So nobody takes it from her with a stolen phone, with her recovery sheet or with a photograph of an old one, and she cannot take it back from anybody. **She cannot hand it on either**: that takes people whom the document names for it when it
    begins, and there it names nobody (`Handing.lean`, 11.21 in `clashes.tsv`). Whoever wants that chooses managers in ranks. -/
def RIGHTS_34_stays (a : Deciding) : Prop := ∀ h p w, a.owner h p (some w) → a.owner [] p (some w)
theorem placed_like (F : Founding) (g : Grouping) : LikeRanks F g id (Placed.placed F g) := ⟨fun _ _ _ => .rfl, fun _ => id, .rfl, fun _ => .inl rfl, fun sub one once => (Placed.stood_stays sub one once).1⟩
/-- **RIGHTS-13, RIGHTS-12, RIGHTS-39**, for the line of those who stood first. -/
theorem rights_who (F : Founding) (g : Grouping) : Placed.RIGHTS_13_line F g (Placed.placed F g) ∧ Placed.RIGHTS_39_line F g (Placed.placed F g) := ⟨Placed.rights_13_line F g, Placed.rights_39_line F g⟩

/-! ## With everything in front that is not about devices -/

/-- **What each application gets**, whichever managers it chose: the laws, and the lines that follow from them. (With devices in front the laws hold as well: `standing_with_devices`, `standingEqual_with_devices`.) -/
theorem who_stands_where (F : Founding) (g : Grouping) (named : List Who) (c : Equals.Choice) :
    (RIGHTS_4 (standing F g) ∧ RIGHTS_17 (standing F g) ∧ RIGHTS_29 (standing F g)) ∧ RIGHTS_4 (standingEqual named c) ∧ RIGHTS_17 (standingEqual named c) ∧ RIGHTS_29 (standingEqual named c) := by
  have I := standing_inner F g; have J := standingEqual_inner named c
  exact ⟨⟨rights_4 I.lawful I.frank, rights_17 I.lawful, rights_29 I.lawful I.writes⟩, rights_4 J.lawful J.frank, rights_17 J.lawful, rights_29 J.lawful J.writes⟩
end Ecrdt.One
