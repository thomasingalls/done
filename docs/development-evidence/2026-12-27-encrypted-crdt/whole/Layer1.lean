import One
import Turning
import Devices
/-! **The rest of the first layer: what counts.** Every line of this layer that `Spec` does not state in full stands here, with all of the line in it, and one library keeps all of them together with those of `Spec`
    (`first_layer`).

    Most of them follow from `MERGE_14`, `GO_1` and `RIGHTS_9`. They are stated apart all the same, because each says what goes wrong without it, and because a library is easier to break one line at a time.
    `Layer1` proves them of `asMeant`, for any lawful way of deciding. -/
namespace Ecrdt.One

/-! ## What the statements have in common -/

/-- Neither `r` nor anything that it needs sets a condition. -/
abbrev Plain (S : Stage) (r : Record) : Prop := ∀ y, Under S r y → y.only = []
/-- `r` has nothing to do with `x`, whoever made either of them. For a word that is `Concerns`, and for an act `Apart`. Only the room that somebody's own records use up is left out. -/
def Unrelated (a : Deciding) (h : List Fact) (r x : Record) : Prop := (x.isWord → ¬ Concerns a h r x) ∧ (¬ x.isWord → ¬ a.tells h x ∧ Apart (stage a h r.part) r x)
/-- The same for several, one after another. -/
def EachUnrelated (a : Deciding) (h : List Fact) (r : Record) : List Record → Prop
  | [] => True
  | x :: l => Unrelated a (l.map .record ++ h) r x ∧ EachUnrelated a h r l
section
variable (a : Deciding) (L : Library)

/-! ## Every reason is true -/

/-- **What the library claims when it says this of an act.** A refusal has its ground in what is here, and is never put down to something that has not arrived. -/
def Truly (S : Stage) (s : L.State) (r : Record) : Verdict → Prop
  | .accepted => Good S r
  | .refused .form => ¬ r.WellMade
  | .refused (.ground g) => ¬ Listed S r ∧ Against S r g
  -- Something that it needs is refused, or is no act at all.
  | .refused .rests => ¬ Listed S r ∧ ∃ x, S.there x ∧ x.name ∈ r.needs ∧ (x.isWord ∨ Ref L s x)
  | .refused .condition => Fit S r ∧ Halted S (Acc L s) r
  | .waiting .newer => S.clouded r
  | .waiting .noPermissionYet => ∃ x, Takes S r x ∧ ¬ S.may r x ∧ ¬ S.out r x
  | .waiting .notAwarded => ∃ c, r.claims = some c ∧ ¬ Won S c.terms r.name c.much ∧ ¬ Shared S r c
  -- This is what an application can ask others for.
  | .waiting .missing => ∃ n, Absent S r n
  | .waiting .rests => ∃ x, S.there x ∧ x.name ∈ r.needs ∧ (L.verdict s x).isWaiting = true
  | _ => False
/-- And of a word. So a removal by somebody who may not remove anybody is not shown as if it were on its way. **Nor is one that says something which is never so** (`Stage.never`). Alice, who may do everything, signs a removal and states a wrong
    height in it. That never counts, and she would wait for a permission that nobody can give. -/
def TrulySaid (S : Stage) (r : Record) : Verdict → Prop
  | .accepted => S.says r
  | .refused why => why = .ground .right ∧ Denied S r ∨ why = .ground .untrue ∧ S.never r
  | .waiting why => why = .noPermissionYet ∧ ¬ S.says r ∧ ¬ Denied S r ∧ ¬ S.never r
/-- **Whatever reason is given is true, and there is one for every answer.** And nothing is said to count that is not here. Also the first half of KNOW-14. That an edit is saved, or was sent, is no verdict, and comes in with the
    log of a device (`Log`, layer 7). -/
def KNOW_5 : Prop := ∀ me l r, let h := held a me l; let S := stage a h r.part; let s := L.run me l; Calm l →
  (Here h r → (¬ r.isWord → Truly L S s r (L.verdict s r)) ∧ (r.isWord → TrulySaid S r (L.verdict s r))) ∧ (¬ Here h r → ¬ Acc L s r)
/-- **Damage changes nothing for good.** A message that came with something broken in it leaves no trace once the whole one is here and open, whichever was first, and whatever became of what stands on the outside of it. One
    that is broken throughout never leaves any. And no verdict remembers an earlier one. What was refused, or waited, is judged by what is here now, just as on a device that gets all of it at once. So it is accepted as soon
    as nothing is lacking. -/
def KNOW_3 : Prop :=
  (∀ me ps qs m d, Quiet (ps ++ qs) → .comes m ∈ ps ++ qs → Opens a (me.key :: typedKeys (ps ++ qs)) (held a me (ps ++ qs)) m → (∀ f ∈ d.facts, f ∈ m.facts ∨ ∃ n, f = .junk n) →
    Alike L (L.run me (ps ++ .comes d :: qs)) (L.run me (ps ++ qs))) ∧
  (∀ me ps qs d, Quiet (ps ++ qs) → (∀ f ∈ d.facts, ∃ n, f = .junk n) → Alike L (L.run me (ps ++ .comes d :: qs)) (L.run me (ps ++ qs))) ∧
  (∀ me l r, Calm l → L.verdict (L.run me l) r = L.verdict (L.on me (held a me l)) r) ∧
  ∀ me l more r, let h := held a me (l ++ more); let S := stage a h r.part; Calm l → Calm more → Here h r → ¬ r.isWord → Grounded h → Plain S r → Good S r → Acc L (L.run me (l ++ more)) r

/-! ## Conditions -/

/-- **A condition is tested against all that counts**, and so everywhere alike. Not against what came first, nor only against what its author saw. It fails if something that counts tells against it, unless one of the two had
    been made after having seen the other. It holds if nothing here does, and what the act needs counts. And it is never said to have failed where nothing here tells against it. Where such acts stop each other, `APP_6`
    says what becomes of them. **And nothing that has nothing to do with it turns the answer**, neither an act nor a word: one that is unrelated to it and to whatever leads to it (`BearsOn`), does nothing to what
    these have a condition on, and is no link in what their authors had seen. Otherwise a job could change hands whenever anybody types a letter there. This is the rest of GO-1 and of RIGHTS-9 for acts with a condition. -/
def TYPE_20 : Prop := (∀ me you l m r, Calm l → Calm m → Same (held a me l) (held a you m) → L.verdict (L.run me l) r = L.verdict (L.run you m) r) ∧
  (∀ me h r x, let k := .record x :: h; let S := stage a h r.part; let T := stage a k r.part; OneName k → Here h r → ¬ r.isWord →
    (∀ e, BearsOn S T r e → e ≠ x ∧ Unrelated a h e x ∧ (¬ x.isWord → NoSay S e x ∧ ¬ Touches T x e) ∧ ∀ y, (y = e ∨ S.there y ∧ Knew S e y) → x.name ∉ y.seen) →
    (Acc L (L.on me k) r ↔ Acc L (L.on me h) r) ∧ (Ref L (L.on me k) r ↔ Ref L (L.on me h) r)) ∧
  ∀ me l r, let h := held a me l; let S := stage a h r.part; let s := L.run me l; Calm l → Here h r → ¬ r.isWord → ¬ Listed S r →
    (Acc L s r → ∀ x, S.there x → ¬ x.isWord → Acc L s x → Touches S x r → x.name = r.name ∨ Knew S r x ∨ Knew S x r) ∧
    (Good S r → (∀ x, Fit S x → ¬ Stops S x r) → (∀ x, S.there x → x.name ∈ r.needs → Acc L s x) → Acc L s r) ∧
    (L.verdict s r = .refused .condition → ∃ x, Fit S x ∧ Stops S x r)

/-! ## Things that only one can have -/

/-- **Two people never have the same exclusive thing on a device that knows of both**, however often it was given away, on whichever phones, by whomever. The one excuse is that both claims are settled (see `CLAIM_3`).
    Whoever asks for none of it has no use of it, so that is left out. **Nor does anybody get it a second time in another part.** Whatever claims something by one word about how much there is, and counts, lies in one part, unless somebody
    settled one of the claims. Otherwise the one seat could be given to Bob in the board's part and to Carol in the staff's, and every device would know of both.
    And if everybody whose word it takes gave it to this one, and to nobody else, and nobody else has it or let it go, it is theirs. Otherwise a library could keep this by never giving anybody anything. -/
def CLAIM_1 : Prop :=
  (∀ me l p g, let h := held a me l; let s := L.run me l; let S := stage a h p; Calm l → OneName h → (∀ t ds need m sh, S.says t → t.part ≠ everywhere → t.body = .says (.terms g ds need m sh) → m ≤ 1) →
    ∀ r r' k k', S.there r → S.there r' → ¬ r.isWord → ¬ r'.isWord → Acc L s r → Acc L s r' → Asks S r g (k + 1) → Asks S r' g (k' + 1) → r = r' ∨ Listed S r ∧ Listed S r') ∧
  (∀ me l r r' c c', let h := held a me l; let s := L.run me l; Calm l → OneName h → Here h r → Here h r' → ¬ r.isWord → ¬ r'.isWord → Acc L s r → Acc L s r' → r.claims = some c → r'.claims = some c' → c.terms = c'.terms →
    r.part = r'.part ∨ Listed (stage a h r.part) r ∨ Listed (stage a h r'.part) r') ∧
  ∀ me l r t g ds need, let h := held a me l; let S := stage a h r.part; Calm l → OneName h → Here h r → ¬ r.isWord → r.claims = some ⟨t.name, 1⟩ → S.says t → t.part ≠ everywhere → t.body = .says (.terms g ds need 1 []) → 0 < need →
    (∀ u ds need m sh, S.says u → u.part ≠ everywhere → u.body = .says (.terms g ds need m sh) → u = t) →
    (∃ d : List Who, d.Nodup ∧ need ≤ d.length ∧ ∀ w ∈ d, w ∈ ds ∧ Awarded S t.name w r.name 1 ∧ ∀ c k, Awarded S t.name w c k → c = r.name ∧ k = 1) →
    (∀ c k, Won S t.name c k ∨ Spent S t.name c k → c = r.name) → (∀ s, S.says s → s.body ≠ .says (.lapse r.name)) →
    L.verdict (L.run me l) r ≠ .refused (.ground .claim) ∧ L.verdict (L.run me l) r ≠ .waiting .notAwarded
/-- **While a claim waits, everything else that its author does counts as it would without the claim**, as long as it does not rest on it and there is still room for it. The waiting claim uses up one record of theirs, like any
    other. That they can go on writing in that state, and see it at once, is in `LOCAL_1` and `EDIT_15`, which make no exception for it. -/
def CLAIM_5 : Prop := ∀ me h r c, let k := .record c :: h; Grounded k → Here h r → ¬ r.isWord → ¬ c.isWord → c.claims ≠ none → (L.verdict (L.on me k) c).isWaiting = true → Unrelated a h r c →
  StillFits (stage a h r.part) (stage a k r.part) r → Plain (stage a h r.part) r → Acc L (L.on me h) r → Acc L (L.on me k) r
/-- **Nothing is called final before everything that it rests on is final too**: whatever it needs, the permissions that it was made under, and for a claim the terms and the awards that gave it the thing, or its maker's own
    share. A permission or an award is final once somebody who may settle has listed it. And a word is called final only if it is in force for good. -/
def CLAIM_7 : Prop := ∀ me l r, let h := held a me l; let S := stage a h r.part; let s := L.run me l; Calm l → Here h r → L.final s r = true →
  (¬ r.isWord → Listed S r ∧ (∀ n ∈ r.needs, ∃ x, S.there x ∧ x.name = n ∧ L.final s x = true) ∧ (∀ n ∈ r.under, SettledHere a h n) ∧ ∀ c, r.claims = some c → Secured S r c) ∧
  (r.isWord → ∀ more, a.counts (h ++ more) r)

/-! ## Going on -/

/-- **Whatever is lost, and however often, whoever lost it loses nothing that does not rest on it.** `lost` are any records, by the same person or by others: what counted with them here counts without them. So a gap in
    somebody's own work holds up nothing after it. -/
def GO_3 : Prop := ∀ me h r (lost : List Record), let k := lost.map .record ++ h; Grounded k → OneName k → Here h r → ¬ r.isWord → Plain (stage a h r.part) r → EachUnrelated a h r lost →
  Acc L (L.on me k) r → Acc L (L.on me h) r
/-- **After something of theirs was refused, whoever still has the right goes on as before**, and nobody has to say anything first. `x` is what was refused, an act or a word, for whatever reason. The one exception is their own
    bound, or what they may take without asking: a record that was refused has used up room like any other, because others had to keep it to know that. -/
def GO_4 : Prop := ∀ me h r x, let k := .record x :: h; Grounded k → OneName k → Here h r → ¬ r.isWord → r.who = x.who → Ref L (L.on me k) x → Unrelated a h r x →
  (¬ x.isWord → StillFits (stage a h r.part) (stage a k r.part) r) → Plain (stage a h r.part) r → Acc L (L.on me h) r → Acc L (L.on me k) r
/-- **Somebody else's faulty edit never makes anybody's own work unacceptable**, also if they had seen it, say that they came after it, or typed beside it or into it. If it is unrelated, it makes no difference whether it is
    here. And whatever is refused is refused for itself, or for something that it says it needs. What it merely names never is the reason, whatever became of that. -/
def GO_5 : Prop :=
  (∀ me h r x, let k := .record x :: h; Grounded k → Here h r → ¬ r.isWord → ¬ x.isWord → ¬ Acc L (L.on me k) x → (∀ y, Under (stage a h r.part) r y → y.who ≠ x.who) → Unrelated a h r x → Plain (stage a h r.part) r →
    (Acc L (L.on me k) r ↔ Acc L (L.on me h) r) ∧ (Ref L (L.on me k) r ↔ Ref L (L.on me h) r)) ∧
  ∀ me l r, let h := held a me l; let S := stage a h r.part; Calm l → Grounded h → Here h r → ¬ r.isWord → Ref L (L.run me l) r →
    ∃ y, Under S r y ∧ (¬ y.WellMade ∨ (¬ Listed S y ∧ ∃ g, Against S y g) ∨ y.only ≠ [])
/-- **Ordinary work is never refused because its author had not seen something of somebody else's**, but for these. A word that turns up ended a right that it takes, or shows that the permission it was made under never held.
    Or it closed what the work was done to. Or by it whatever does not know of some point came too late, and the work says that its author did not. Or by it more is over somebody's bound than was before, because it took back
    that somebody had raised it, or let count what they had done earlier. An act by somebody else never does it. "Ordinary" is what sets no condition and claims nothing. What it needs is asked as well. -/
def GO_6 : Prop := ∀ me h r x, let k := .record x :: h; let S := stage a h r.part; let T := stage a k r.part; Grounded k → OneName k → Here h r → ¬ r.isWord → (∀ y, Under S r y → y.only = [] ∧ y.claims = none) →
  Apart S r x → (∀ y, Under S r y → y.who ≠ x.who ∨ x.isWord) → (¬ x.isWord → ¬ a.tells h x) → Ref L (L.on me k) r → Ref L (L.on me h) r ∨
  x.isWord ∧ ∃ y, Under S r y ∧ ((∃ c, Takes S y c ∧ T.out y c ∧ ¬ S.out y c) ∨ (Against T y .closed ∧ ¬ Against S y .closed) ∨ (Behind T y ∧ ¬ Behind S y) ∨ (Over T y ∧ ¬ Over S y))

/-! ## Contradictions, and splits -/

/-- **A contradiction holds back only the two statements, and what they concern.** Whatever Mallory says twice about one role or one seat, all acts that neither of the two concerns fare as if she had said nothing, and every other
    word keeps its force that neither of the two has a say about. -/
def CHEAT_3 : Prop := ∀ me h c d, let k := .record c :: .record d :: h; Grounded k → OneName k → Contradict k c d →
  (∀ r, Here h r → ¬ r.isWord → ¬ Concerns a h r d → ¬ Concerns a (.record d :: h) r c → Plain (stage a h r.part) r →
    (Acc L (L.on me k) r ↔ Acc L (L.on me h) r) ∧ (Ref L (L.on me k) r ↔ Ref L (L.on me h) r)) ∧
  ∀ t, Here h t → t.isWord → t ≠ c → t ≠ d → (∀ x, ¬ a.say h d t x ∧ ¬ a.say (.record d :: h) c t x) → (Acc L (L.on me k) t ↔ Acc L (L.on me h) t)
/-- **After a split all valid work of every side counts.** `h` is what one side had, and `j` is all that both had, or all that any number of sides had. Whatever counted for one side counts now, unless a word of the others
    concerns it (`Concerns`: it ended a right, came with a point that makes this too late, closed something). Or unless it turns out, now that all is here, that this, or something that it needs, is over its author's bound,
    says something false, takes a right that it did not seem to take, or claims what somebody else has for good. Nothing else is ever a reason, such as which side was larger, or heard of the other first. Acts that say who
    had heard of what, where that decides about rights, are left out (`Deciding.tells`), and so are records of a newer release that only the others hold (`EVOLVE_12`). -/
def CHEAT_5 : Prop := ∀ me h j r, let S := stage a h r.part; let T := stage a j r.part; (∀ f ∈ h, f ∈ j) → Grounded j → OneName j → Here h r → ¬ r.isWord → Plain T r →
  (∀ x g, .record x ∈ j → ¬ x.isWord → (∀ f ∈ g, f ∈ j) → ¬ a.tells g x) → (∀ q x l, .newer q x l ∈ j → .newer q x l ∈ h) → Acc L (L.on me h) r → ¬ Acc L (L.on me j) r →
  (∃ s g, .record s ∈ j ∧ .record s ∉ h ∧ s.isWord ∧ (∀ f ∈ h, f ∈ g) ∧ (∀ f ∈ g, f ∈ j) ∧ Concerns a g r s) ∨
  ∃ y, Under S r y ∧ (Over T y ∨ Untrue T y ∨ (∃ c, Takes T y c ∧ ¬ Takes S y c) ∨
    ∃ c, y.claims = some c ∧ (Shared S y c ∧ ¬ Shared T y c ∨ ∃ z g much, T.there z ∧ ¬ S.there z ∧ ¬ z.isWord ∧ Listed S z ∧ Regarding S c.terms g ∧ Asks S z g much))

/-! ## Reading is not writing -/

/-- **Whoever can read something cannot change it by that.** An act counts only if whoever made it has the right to add something there, and each right that it takes besides. What anybody can open, and whatever secrets they
    have, has no say in it. And whoever was let in to see something can do nothing by that which they could not do without: what they made counts only if they had the other rights anyway, and nobody is said to have them. -/
def RIGHTS_3 : Prop :=
  (∀ me l r, let h := held a me l; let S := stage a h r.part; Calm l → Here h r → ¬ r.isWord → Acc L (L.run me l) r → ¬ Listed S r → a.may h r .add ∧ ∀ x, Takes S r x → a.may h r x) ∧
  (∀ me h k r, (∀ f ∈ k, match f with | .record _ | .newer .. => False | _ => True) → L.verdict (L.on me (k ++ h)) r = L.verdict (L.on me h) r) ∧
  ∀ me h s v, s.body = .says v → v.shows = true →
    (∀ r, Here h r → ¬ r.isWord → Acc L (L.on me (.record s :: h)) r → ¬ Listed (stage a (.record s :: h) r.part) r → ∀ x, x.sees = false → Takes (stage a (.record s :: h) r.part) r x → a.may (.record s.mum :: h) r x) ∧
    ∀ w p x, x.sees = false → L.may (L.on me (.record s :: h)) w p x = true → a.now (.record s.mum :: h) w p x
end
/-! # One library keeps them -/
section
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-- Of an act that nothing else speaks against, the library accepts it just if it stands. -/
theorem acc_stands (me : Owner) {l : List Event} (c : Calm l) (p : Part) : let S := stage a (held a me l) p; ∀ e, Fit S e → (Acc (asMeant K a o) ((asMeant K a o).run me l) e ↔ standing_ S e) := by
  intro S e fe
  unfold Acc; rw [show (asMeant K a o).verdict ((asMeant K a o).run me l) e = answer S e from (verdict_is me c e).trans (by rw [fe.1.2])]
  rcases answer_good fe.2.2 fe.1 with ⟨x, y⟩ | ⟨y, ⟨x, _⟩ | ⟨x, _⟩⟩
  · exact ⟨fun _ => y, fun _ => x⟩
  all_goals exact ⟨fun z => absurd (x.symm.trans z) (by simp), fun z => absurd z y⟩
theorem lines_KNOW_5 (law : a.Lawful) : KNOW_5 a (asMeant K a o) := by
  intro me l r h S s c
  refine ⟨fun he => ?_, fun no ac => ?_⟩
  rotate_left
  · -- What is not here waits, or is refused.
    have ac := (verdict_is me c r).symm.trans ac
    have nt : ¬ S.there r := fun t => no t.1
    unfold answer at ac; repeat' split at ac
    all_goals first | exact no (law.here (‹S.says r›).1).1 | exact ‹¬¬ _› nt | (cases ac; done)
  have v : ∀ x, x.part = r.part → (asMeant K a o).verdict s x = answer S x := fun x e => (verdict_is me c x).trans (by rw [e])
  refine ⟨fun act => ?_, fun w => ?_⟩
  · rw [v r rfl]
    by_cases b : Bad S r
    · rw [answer_bad act b]
      rcases bad_reason b with ⟨e, no⟩ | ⟨g, e, is⟩ | ⟨e, nl, x, hx, need, bx⟩ <;> rw [e]
      · exact no
      · exact is
      · refine ⟨nl, x, hx, need, ?_⟩
        by_cases ax : x.isWord
        · exact .inl ax
        · refine .inr ?_; unfold Ref; rw [v x hx.2]; exact bad_ref ax bx
    by_cases g : Good S r
    · rcases answer_good g ⟨he, rfl⟩ with ⟨e, _⟩ | ⟨no, ⟨e, hal⟩ | ⟨e, hal⟩⟩ <;> rw [e]
      · exact g
      all_goals have fr : Fit S r := ⟨⟨he, rfl⟩, act, g⟩
      all_goals have same := acc_stands (K := K) (a := a) (o := o) me c r.part
      · exact ⟨fr, hal.imp (fun ⟨x, fx, sx, st⟩ => ⟨x, fx, (same x fx).mpr sx, st⟩) fun ⟨y, x, fy, st, r1, fx, sx, r2⟩ => ⟨y, x, fy, st, r1, fx, (same x fx).mpr sx, r2⟩⟩
      · -- No condition of its own failed, so something that it needs did.
        have nl : ¬ Listed S r := fun l => no (.inl l)
        rcases (right_answer h r.part r fr).2 no with ⟨x, fx, sx, st⟩ | ⟨y, x, fy, st, r1, fx, sx, r2⟩ | ⟨n, fn, rn, nn⟩
        · exact absurd (.inl ⟨x, fx, sx, st⟩) hal
        · exact absurd (.inr ⟨y, x, fy, st, r1, fx, sx, r2⟩) hal
        · refine ⟨nl, n, fn.1, rn.2.2, .inr ?_⟩
          unfold Ref; rw [v n fn.1.2]
          rcases answer_good fn.2.2 fn.1 with ⟨_, y⟩ | ⟨_, ⟨x, _⟩ | ⟨x, _⟩⟩
          · exact absurd y nn
          all_goals rw [x]; rfl
    · rw [answer_waits act b g]
      rcases wait_reason b g with ⟨e, x⟩ | ⟨e, x⟩ | ⟨e, x⟩ | ⟨e, x⟩ | ⟨e, x, hx, need, gx, bx⟩ <;> rw [e]
      · exact x
      · exact x
      · exact x
      · exact x
      · have ax : ¬ x.isWord := fun w => bx (.unmade x fun m => m.acts w)
        exact ⟨x, hx, need, by rw [v x hx.2, answer_waits ax bx gx]; rfl⟩
  · rw [v r rfl]; unfold answer; rw [ite_eq_left w]
    by_cases y : S.says r
    · rw [ite_eq_left y]; exact y
    rw [ite_eq_right y]
    by_cases d : Denied S r
    · rw [ite_eq_left d]; exact .inl ⟨rfl, d⟩
    rw [ite_eq_right d]
    by_cases n : S.never r
    · rw [ite_eq_left n]; exact .inr ⟨rfl, n⟩
    · rw [ite_eq_right n]; exact ⟨rfl, y, d, n⟩

/-! ## Damage -/

theorem opens_past (law : a.Lawful) {ks : List Key} {h l : List Fact} (sub : ∀ f ∈ h, f ∈ l ∨ ∃ n, f = .junk n) {m : Message} (o : Opens a ks h m) : Opens a ks l m := by
  let js := h.filter fun | .junk _ => true | _ => false
  have in1 : ∀ f ∈ h, f ∈ js ++ l := fun f m => List.mem_append.mpr ((sub f m).symm.imp (fun ⟨n, e⟩ => by subst e; exact List.mem_filter.mpr ⟨m, rfl⟩) id)
  have o' := opens_up law (ls := ks) (fun _ => id) in1 o
  have ag : ∀ p, Agree p (js ++ l) l := fun p f i => by
    rw [List.mem_append]; refine or_iff_right fun m => ?_; have t := (List.mem_filter.mp m).2; cases f <;> first | exact i | cases t
  have cs : ∀ s, a.counts (js ++ l) s → a.counts l s := fun s => ((law.near (ag s.part)).1 s (.inl rfl)).mp
  have st : ∀ n, SettledHere a (js ++ l) n → SettledHere a l n := fun n ⟨s, q, k, x, y⟩ => ⟨s, q, k, cs s x, y⟩
  obtain ⟨⟨k, mk, hk⟩, all⟩ := o'
  refine ⟨⟨k, mk, hk.imp id fun x => (List.mem_append.mp x).resolve_left fun m => by have := (List.mem_filter.mp m).2; cases this⟩, fun n mn => ?_⟩
  rcases all n mn with ⟨r, i, e⟩ | own | ⟨s, x, y⟩ | ⟨x, y⟩
  · exact .inl ⟨r, ⟨(List.mem_append.mp i.1).resolve_left fun m => (by have := (List.mem_filter.mp m).2; cases this), i.2⟩, e⟩
  · exact .inr (.inl own)
  · exact .inr (.inr (.inl ⟨s, cs s x, y⟩))
  · exact .inr (.inr (.inr ⟨st n x, fun r i => st _ (y r i)⟩))
/-- A message of which each part came whole in another one, or is broken, adds nothing that anybody can go by. -/
theorem damage (law : a.Lawful) (me : Owner) {ps qs : List Event} {d : Message} (c : Quiet (ps ++ qs))
    (covered : ∀ h : List Fact, (∀ f ∈ h, f ∈ held a me (ps ++ qs)) → Opens a (me.key :: typedKeys (ps ++ qs)) h d → ∀ f ∈ d.facts, f ∈ held a me (ps ++ qs) ∨ ∃ n, f = .junk n) :
    Alike (asMeant K a o) ((asMeant K a o).run me (ps ++ .comes d :: qs)) ((asMeant K a o).run me (ps ++ qs)) := by
  have c' : Quiet (ps ++ .comes d :: qs) := fun e i => by
    rcases List.mem_append.mp i with i | i
    · exact c e (List.mem_append_left _ i)
    · rcases List.mem_cons.mp i with rfl | i
      · trivial
      · exact c e (List.mem_append_right _ i)
  rw [ran, ran]
  refine alike law _ _ fun f u => ?_
  show f ∈ held a me (remembers (ps ++ .comes d :: qs)) ↔ f ∈ held a me (remembers (ps ++ qs))
  rw [held_quiet me c', held_quiet me c]
  have ks : typedKeys (ps ++ .comes d :: qs) = typedKeys (ps ++ qs) := by simp [typedKeys]
  have ms : ∀ x, x ∈ mail (ps ++ .comes d :: qs) ↔ x = d ∨ x ∈ mail (ps ++ qs) := fun x => by simp only [mail, List.filterMap_append, List.filterMap_cons, List.mem_append, List.mem_cons]; exact or_left_comm
  have rounds_ : ∀ n, ∀ f ∈ openedBy a (me.key :: typedKeys (ps ++ .comes d :: qs)) (mail (ps ++ .comes d :: qs)) n, f ∈ held a me (ps ++ qs) ∨ ∃ n, f = .junk n := by
    intro n; induction n with
    | zero => exact fun _ i => nomatch i
    | succ n ih =>
      intro f i; obtain ⟨x, ix, op, xf⟩ := mem_opened.mp i
      rw [ks] at op
      have op' : Opens a (me.key :: typedKeys (ps ++ qs)) (held a me (ps ++ qs)) x := opens_past law (by rw [← ks]; exact ih) op
      rcases (ms x).mp ix with rfl | ix
      · exact covered _ (fun _ => id) op' f xf
      · exact .inl (mem_evidence.mpr ⟨x, ix, (open_iff law _ _).mp op', xf⟩)
  constructor
  · intro i; unfold held at i; obtain ⟨n, e⟩ := all_open law _ _
    exact (rounds_ n f ((e f).mp i)).resolve_right fun ⟨n, e⟩ => by subst e; exact u
  · intro i; unfold held at i ⊢; rw [ks]; exact evidence_grows law (fun _ => id) (fun x m => (ms x).mpr (.inr m)) i
theorem lines_KNOW_3 (law : a.Lawful) : KNOW_3 a (asMeant K a o) := by
  refine ⟨fun me ps qs m d c im op facts => damage law me c fun h sub _ f mf => (facts f mf).imp (fun i => ?_) id, fun me ps qs d c all => damage law me c fun _ _ _ f mf => .inr (all f mf), fun me l r c => ?_,
    fun me l more r c d he act g pl good => (lines_MERGE_14 me (l ++ more) r (calm_append c d) he act).2.2.2 g pl good⟩
  · exact mem_evidence.mpr ⟨m, List.mem_filterMap.mpr ⟨_, im, rfl⟩, (open_iff law _ _).mp op, i⟩
  · rw [verdict_on law]; exact verdict_is me c r
/-! ## One record more, or less -/

theorem Grounded.tail {f : Fact} {h : List Fact} (g : Grounded (f :: h)) : Grounded h := g.imp fun _ t r i => t r ⟨.tail _ i.1, i.2⟩
theorem OneName.tail {f : Fact} {h : List Fact} (g : OneName (f :: h)) : OneName h := fun a b x y => g a b ⟨.tail _ x.1, x.2⟩ ⟨.tail _ y.1, y.2⟩
/-- Where nothing sets a condition, yes and no are just what `Good` and `Bad` say. -/
theorem on_plain (law : a.Lawful) (me : Owner) {h : List Fact} {r : Record} (g : Grounded h) (he : Here h r) (act : ¬ r.isWord) (pl : Plain (stage a h r.part) r) :
    let L := asMeant K a o; (Acc L (L.on me h) r ↔ Good (stage a h r.part) r) ∧ (Ref L (L.on me h) r ↔ Bad (stage a h r.part) r) := by
  intro L; unfold Acc Ref; rw [show L.verdict _ r = _ from verdict_on law me h r]
  obtain ⟨time, t⟩ := g
  by_cases b : Bad (stage a h r.part) r
  · rw [answer_bad act b]; exact ⟨⟨(fun h => nomatch h), fun g => absurd g (not_both b)⟩, ⟨fun _ => b, fun _ => rfl⟩⟩
  by_cases k : Good (stage a h r.part) r
  · have y := ((answer_good k ⟨he, rfl⟩).resolve_right fun z => z.1 (free_stands t _ r (Nat.le_refl _) ⟨⟨he, rfl⟩, act, k⟩ pl)).1
    rw [y]; exact ⟨⟨fun _ => k, fun _ => rfl⟩, ⟨(fun h => nomatch h), fun q => absurd q b⟩⟩
  · rw [answer_waits act b k]; exact ⟨⟨(fun h => nomatch h), fun q => absurd q k⟩, ⟨(fun h => nomatch h), fun q => absurd q b⟩⟩
/-- What `r` needs is the same after something that it does not name. -/
theorem under_more {h : List Fact} {r x : Record} (no : ∀ y, Under (stage a h r.part) r y → x.name ∉ y.needs) (y : Record) : Under (stage a (.record x :: h) r.part) r y ↔ Under (stage a h r.part) r y := by
  constructor <;> intro u <;> induction u with
  | self => exact .self
  | more y z _ is n ih => first | exact .more y z ih (at_more.1 is) n | exact .more y z ih ((at_more.2 is).resolve_left fun e => no y ih (e ▸ n)) n
theorem unnamed_ {h : List Fact} {r x : Record} (un : Unrelated a h r x) : ∀ y, Under (stage a h r.part) r y → x.name ∉ y.needs := fun y u m => by
  by_cases w : x.isWord
  · exact un.1 w (.named y u (.inr (needs_names m)))
  · exact ((un.2 w).2.unnamed y u).1 (.inr (needs_names m))
theorem plain_more {h : List Fact} {r x : Record} (un : Unrelated a h r x) (pl : Plain (stage a h r.part) r) : Plain (stage a (.record x :: h) r.part) r := fun y u => pl y ((under_more (unnamed_ un) y).mp u)
/-- If it counts without it, it counts with it, if there is still room. -/
theorem good_with (law : a.Lawful) {h : List Fact} {r x : Record} (one : x.isWord → OneName (.record x :: h)) (un : Unrelated a h r x) (fits : ¬ x.isWord → StillFits (stage a h r.part) (stage a (.record x :: h) r.part) r)
    (g : Good (stage a h r.part) r) : Good (stage a (.record x :: h) r.part) r := by
  by_cases w : x.isWord
  · exact (no_word law (one w) w (un.1 w)).1.mpr g
  · have ⟨mute, ap⟩ := un.2 w
    have fits := fits w
    rw [stage_more law w mute] at fits ⊢
    exact good_more (fun _ => at_more.1) (fun z t => (at_more.2 t).elim (fun e => .inr (e ▸ ap)) .inl) fits g .self
/-- And if it counts with it, it counts without it. -/
theorem good_without (law : a.Lawful) {h : List Fact} {r x : Record} (one : OneName (.record x :: h)) (un : Unrelated a h r x) (g : Good (stage a (.record x :: h) r.part) r) : Good (stage a h r.part) r := by
  by_cases w : x.isWord
  · exact (no_word law one w (un.1 w)).1.mp g
  · have ⟨mute, ap⟩ := un.2 w
    rw [stage_more law w mute] at g
    exact good_less (fun _ => at_more.1) (fun z t => (at_more.2 t).elim (fun e => .inr (e ▸ ap)) .inl) g .self

/-! ## The lines -/

/-- Whatever leads somewhere is itself fit. -/
theorem lead_head {S : Stage} {x y : Record} (t : Leads (Stops S) (Rests S) (Fit S) x y) : Fit S x := by induction t with | single h => exact h.1 | tail _ _ ih => exact ih
/-- What has nothing to do with it does not turn the answer. -/
theorem unturned (law : a.Lawful) (me : Owner) {h : List Fact} {r x : Record} (one : OneName (.record x :: h)) (he : Here h r) (act : ¬ r.isWord) :
    let S := stage a h r.part; let T := stage a (.record x :: h) r.part
    (∀ e, BearsOn S T r e → e ≠ x ∧ Unrelated a h e x ∧ (¬ x.isWord → NoSay S e x ∧ ¬ Touches T x e) ∧ ∀ y, (y = e ∨ S.there y ∧ Knew S e y) → x.name ∉ y.seen) →
    let L := asMeant K a o; (Acc L (L.on me (.record x :: h)) r ↔ Acc L (L.on me h) r) ∧ (Ref L (L.on me (.record x :: h)) r ↔ Ref L (L.on me h) r) := by
  intro S T far L
  have there : ∀ {z}, z ≠ x → (T.there z ↔ S.there z) := fun ne => ⟨fun t => (at_more.2 t).resolve_left ne, at_more.1⟩
  have part : ∀ e, BearsOn S T r e → e.part = r.part := fun e q => q.elim (congrArg Record.part) fun q => q.elim (fun t => (lead_head t).1.2) fun t => (lead_head t).1.2
  have both : ∀ e, BearsOn S T r e → (Good T e ↔ Good S e) ∧ (Bad T e ↔ Bad S e) ∧ (Listed T e ↔ Listed S e) := fun e q => by
    have ⟨_, un, ns, _⟩ := far e q
    have pe := part e q
    by_cases w : x.isWord
    · have g := no_word law one w (un.1 w); have ⟨_, near⟩ := word_parts law one w (un.1 w)
      rw [pe] at g near
      exact ⟨g.1, g.2, listed_same near .self .self⟩
    · have g := no_say_here law r.part w (un.2 w).1 (ns w).1
      exact ⟨g.1, g.2, by show Listed (stage a (.record x :: h) r.part) e ↔ _; rw [stage_more law w (un.2 w).1 r.part]; exact .rfl⟩
  have still : ∀ e, BearsOn S T r e → ¬ Touches T x e := fun e q => by
    by_cases w : x.isWord
    · -- A word does nothing to anything.
      obtain ⟨v, bv⟩ := w
      have none_ : x.effects = [] := by unfold Record.effects; rw [bv]
      have ids : x.ids = [] := by unfold Record.ids; rw [none_]; rfl
      have cov : x.covers = [] := by unfold Record.covers; rw [none_]; rfl
      rintro (⟨⟨b, k⟩, _, h⟩ | ⟨_, i, _, h⟩)
      · cases k with
        | none => rw [ids] at h; cases h
        | some k => obtain ⟨f, mf, _⟩ := h; rw [none_] at mf; cases mf
      · rw [cov] at h; cases h
    · exact ((far e q).2.2.1 w).2
  -- What their authors had seen is the same.
  have knew : ∀ {e z}, (∀ y, (y = e ∨ S.there y ∧ Knew S e y) → x.name ∉ y.seen) → (Knew T e z ↔ Knew S e z) := fun {e z} far => by
    have down : ∀ {y z}, Knew T y z → (y = e ∨ S.there y ∧ Knew S e y) → Knew S y z := fun k => by
      induction k with
      | sees y z n => exact fun _ => .sees y z n
      | through y w z is n _ ih =>
        intro b
        have iw : S.there w := (at_more.2 is).resolve_left fun q => far y b (q ▸ n)
        exact .through y w z iw n (ih (.inr ⟨iw, b.elim (fun q => q ▸ .sees y w n) fun q => knew_on q.2 q.1 (.sees y w n)⟩))
    have up : ∀ {y z}, Knew S y z → Knew T y z := fun k => by
      induction k with | sees y z n => exact .sees y z n | through y w z is n _ ih => exact .through y w z (at_more.1 is) n ih
    exact ⟨fun k => down k (.inl rfl), up⟩
  have fit : ∀ e, BearsOn S T r e → (Fit T e ↔ Fit S e) := fun e q => and_congr (there (far e q).1) (and_congr .rfl (both e q).1)
  have touch : ∀ y e, BearsOn S T r e → (Touches T y e ↔ Touches S y e) := fun y e q => by
    refine or_congr (exists_congr fun c => and_congr_right fun mc => ?_) .rfl
    obtain ⟨b, k⟩ := c
    cases k with
    | none => exact .rfl
    | some k =>
      refine exists_congr fun f => and_congr_right fun _ => or_congr .rfl (exists_congr fun d => exists_congr fun i => and_congr_right fun _ => ?_)
      refine exists_congr fun w => exists_congr fun n => exists_congr fun g => exists_congr fun s => and_congr_left fun ⟨get, _, sp, bx, sl⟩ => ?_
      exact there fun e' => still e q (.inl ⟨_, mc, g, List.mem_of_getElem? (e' ▸ get), .inl ⟨s, sp, bx, sl⟩⟩)
  have stops : ∀ y e, BearsOn S T r y → BearsOn S T r e → (Stops T y e ↔ Stops S y e) := fun y e qy qe =>
    and_congr (not_congr (both e qe).2.2) (and_congr (touch y e qe) (and_congr .rfl (and_congr (not_congr (knew (far e qe).2.2.2)) (not_congr (knew (far y qy).2.2.2)))))
  have rests : ∀ e n, BearsOn S T r e → BearsOn S T r n → (Rests T e n ↔ Rests S e n) := fun e n qe qn => and_congr (not_congr (both e qe).2.2) (and_congr (fit n qn) .rfl)
  have stand : standing_ T r ↔ standing_ S r := or_congr (both r (.inl rfl)).2.2 (chosen_same (fits h r.part) (fits (.record x :: h) r.part) fit stops rests)
  have ⟨g, b, _⟩ := both r (.inl rfl)
  have ht : S.there r := ⟨he, rfl⟩; have ht' : T.there r := at_more.1 ht
  unfold Acc Ref; rw [show L.verdict _ r = _ from verdict_on law me _ r, show L.verdict _ r = _ from verdict_on law me h r]
  by_cases bh : Bad S r
  · rw [answer_bad act bh, answer_bad act (b.mpr bh)]; exact ⟨⟨(fun h => nomatch h), (fun h => nomatch h)⟩, .rfl⟩
  by_cases gh : Good S r
  · rcases answer_good gh ht with ⟨x, y⟩ | ⟨y, x⟩ <;> rcases answer_good (g.mpr gh) ht' with ⟨x', y'⟩ | ⟨y', x'⟩
    · rw [x, x']; exact ⟨.rfl, .rfl⟩
    · exact absurd (stand.mpr y) y'
    · exact absurd (stand.mp y') y
    · rcases x with ⟨x, _⟩ | ⟨x, _⟩ <;> rcases x' with ⟨x', _⟩ | ⟨x', _⟩ <;> rw [x, x'] <;> exact ⟨⟨(fun h => nomatch h), (fun h => nomatch h)⟩, ⟨fun _ => rfl, fun _ => rfl⟩⟩
  · rw [answer_waits act bh gh, answer_waits act (fun q => bh (b.mp q)) fun q => gh (g.mp q)]; exact ⟨⟨(fun h => nomatch h), (fun h => nomatch h)⟩, .rfl⟩
theorem lines_TYPE_20 (law : a.Lawful) : TYPE_20 a (asMeant K a o) := by
  refine ⟨fun me you l m r c d s => congrFun ((lines_MERGE_2 law).2.1 me you l m c d s).1 r, fun me h r x one he act far => unturned law me one he act far, fun me l r => ?_⟩
  intro h S s c he act nl
  have j := (lines_APP_6 (K := K) (a := a) (o := o) me l r.part c).1
  have good : ∀ x, S.there x → ¬ x.isWord → Acc (asMeant K a o) s x → Fit S x := fun x hx ax ac => ⟨hx, ax, by
    have := (answer_yes ax ((verdict_is me c x).symm.trans ac)).1; rwa [show x.part = r.part from hx.2] at this⟩
  refine ⟨fun ac x hx ax acx to => ?_, fun g none_ needs => ?_, fun e => ?_⟩
  · have fr := good r ⟨he, rfl⟩ act ac
    refine Classical.byContradiction fun no => ?_
    have ⟨n1, n2⟩ := not_or.mp no; have ⟨n2, n3⟩ := not_or.mp n2
    exact ((j r fr).1 ac).1 x (good x hx ax acx) ⟨nl, to, n1, n2, n3⟩ acx
  · exact j.stands _ _ ⟨⟨he, rfl⟩, act, g⟩ none_ fun n fn rn => needs n fn.1 rn.2.2
  · have t := ((lines_KNOW_5 (K := K) (o := o) law me l r c).1 he).1 act
    rw [e] at t
    exact t.2.elim (fun ⟨x, fx, _, st⟩ => ⟨x, fx, st⟩) fun ⟨y, _, fy, st, _⟩ => ⟨y, fy, st⟩
/-- What gives a claim its thing was said in the claim's own part. -/
theorem terms_here {h : List Fact} {p : Part} {n : Name} {ds need left sh} (law : a.Lawful) (t : Terms (stage a h p) n ds need left sh) : ∃ x, Here h x ∧ x.name = n ∧ x.part = p := by
  obtain ⟨x, _, _, ⟨⟨c, nr⟩, ne⟩, e, _⟩ := t; exact ⟨x, (law.here c).1, e, nr.resolve_right ne⟩
theorem lines_CLAIM_1 (law : a.Lawful) : CLAIM_1 a (asMeant K a o) := by
  refine ⟨?_, ?_, ?_⟩
  · intro me l p g h s S c one bound r r' k k' hr hr' ar ar' ac ac' as as'
    refine Classical.or_iff_not_imp_left.mpr fun ne => ?_
    have all := ((lines_CLAIM_3 (K := K) (o := o) law).1 me l p g 1 c one bound [(r, k + 1), (r', k' + 1)] (by simpa using ne) fun x m => by
      rcases List.mem_cons.mp m with rfl | m
      · exact ⟨hr, ar, ac, as⟩
      · cases List.mem_singleton.mp m; exact ⟨hr', ar', ac', as'⟩).resolve_left (by simp; omega)
    exact ⟨all _ (.head _), all _ (.tail _ (.head _))⟩
  · intro me l r r' k k' h s c one hr hr' ar ar' ac ac' e e' same
    refine Classical.or_iff_not_imp_right.mpr fun nl => ?_
    have ⟨nl, nl'⟩ := not_or.mp nl
    have find : ∀ {x : Record} {d : Claim}, Here h x → ¬ x.isWord → Acc (asMeant K a o) s x → x.claims = some d → ¬ Listed (stage a h x.part) x → ∃ t, Here h t ∧ t.name = d.terms ∧ t.part = x.part := fun {x d} _ ax acc ed no => by
      cases (answer_yes ax ((verdict_is me c x).symm.trans acc)).1 with
      | settled _ _ li => exact absurd li no
      | fit _ _ clr => exact (clr.2.2 d ed).elim (fun ⟨_, _, _, _, t, _⟩ => terms_here law t) fun ⟨_, _, _, _, _, t, _⟩ => terms_here law t
    obtain ⟨t, ht, nt, pt⟩ := find hr ar ac e nl
    obtain ⟨t', ht', nt', pt'⟩ := find hr' ar' ac' e' nl'
    cases one t t' ht ht' (nt.trans (same.trans nt'.symm)); exact pt.symm.trans pt'
  · intro me l r t g ds need h S c one he act cl says own b pos only ⟨d, nd, le, each⟩ none_ stays
    have k := ((lines_KNOW_5 (K := K) (o := o) law me l r c).1 he).1 act
    have mine : ∀ {ds' need' left sh}, Terms S t.name ds' need' left sh → left = 1 := by
      rintro ds' need' left sh ⟨u, g', most, ⟨us, _⟩, un, ub, _, _, sum⟩
      cases one u t (law.here us.1).1 (law.here says.1).1 un
      rw [b] at ub; cases ub; simpa using sum
    refine ⟨fun e => ?_, fun e => ?_⟩ <;> rw [e] at k
    · obtain ⟨_, c', cl', lost⟩ := k; rw [cl] at cl'; cases cl'
      rcases lost with ⟨ds', need', left, sh, tm, l, _, nm, ⟨_, all, lt⟩ | ⟨all, lt⟩⟩ | ⟨_, _, _, _, _, pos, l, _, len, each⟩
      · cases mine tm
        cases l with
        | nil => exact absurd lt (by simp)
        | cons x l => exact nm (none_ _ _ (all x (.head _)) ▸ .head _)
      · cases l with
        | nil => exact absurd lt (Nat.not_lt_zero _)
        | cons x l => exact nm (none_ _ _ (.inr (all x (.head _))) ▸ .head _)
      · cases l with
        | nil => exact absurd len (Nat.not_le.mpr pos)
        | cons w l => obtain ⟨s, hs, _, b⟩ := (each w (.head _)).2.2; exact stays s hs b
    · obtain ⟨c', cl', no, _⟩ := k; rw [cl] at cl'; cases cl'
      refine no ⟨ds, need, 1, [], ⟨t, g, 1, ⟨says, own⟩, rfl, b, fun u ds' need' m sh hu pu bu => .inl (congrArg Record.name (only u ds' need' m sh hu pu bu)), List.nodup_nil, rfl⟩, pos, d, nd, le, fun w hw => ?_⟩
      have ⟨i, aw, all⟩ := each w hw
      refine ⟨i, fun l ndl al => ?_, aw⟩
      cases l with
      | nil => exact Nat.zero_le _
      | cons x l => cases l with
        | nil => have := (all _ _ (al x (.head _))).2; simp [this]
        | cons y l =>
          have e1 := (all _ _ (al x (.head _))).1; have e2 := (all _ _ (al y (.tail _ (.head _)))).1
          simp [e1, e2] at ndl
theorem lines_CLAIM_5 (law : a.Lawful) : CLAIM_5 a (asMeant K a o) := by
  intro me h r c k g he act ca _ _ un fits pl ac
  have he' : Here k r := ⟨.tail _ he.1, he.2⟩
  exact (on_plain law me g he' act (plain_more un pl)).1.mpr (good_with law (fun w => absurd w ca) un (fun _ => fits) ((on_plain law me g.tail he act pl).1.mp ac))
theorem lines_CLAIM_7 : CLAIM_7 a (asMeant K a o) := by
  intro me l r h S s c he f
  have f := (final_is me c r).mp f
  refine ⟨fun act => ?_, fun w => (f.resolve_left fun x => x.1 w).2⟩
  · have firm := (f.resolve_right fun x => act x.1).2
    cases firm with
    | mk _ made li un cl found here rest =>
      refine ⟨li, fun n m => ⟨found n, (here n m).1, (here n m).2, (final_is me c _).mpr (.inl ?_)⟩, fun n m => ?_, cl⟩
      · have fx := rest n m
        rw [show (found n).part = r.part from (here n m).1.2]
        exact ⟨by cases fx; exact Record.WellMade.acts ‹_›, fx⟩
      · obtain ⟨s, q, ns, hs, b, i⟩ := un n m; exact ⟨s, q, ns, hs.1, b, i⟩
theorem lines_GO_3 (law : a.Lawful) : GO_3 a (asMeant K a o) := by
  intro me h r lost k g one he act pl each ac
  have here : ∀ l : List Record, Here (l.map .record ++ h) r := fun l => ⟨List.mem_append_right _ he.1, he.2⟩
  have pls : ∀ l, EachUnrelated a h r l → Plain (stage a (l.map .record ++ h) r.part) r := fun l => by
    induction l with
    | nil => exact fun _ => pl
    | cons x l ih => exact fun e => plain_more e.1 (ih e.2)
  have down : ∀ l, OneName (l.map .record ++ h) → EachUnrelated a h r l → Good (stage a (l.map .record ++ h) r.part) r → Good (stage a h r.part) r := fun l => by
    induction l with
    | nil => exact fun _ _ g => g
    | cons x l ih => exact fun o e g => ih o.tail e.2 (good_without law o e.1 g)
  have gh : Grounded h := g.imp fun _ t r i => t r ⟨List.mem_append_right _ i.1, i.2⟩
  exact (on_plain law me gh he act pl).1.mpr (down lost one each ((on_plain law me g (here lost) act (pls lost each)).1.mp ac))
theorem lines_GO_4 (law : a.Lawful) : GO_4 a (asMeant K a o) := by
  intro me h r x k g one he act _ _ un fits pl ac
  have he' : Here k r := ⟨.tail _ he.1, he.2⟩
  exact (on_plain law me g he' act (plain_more un pl)).1.mpr (good_with law (fun _ => one) un fits ((on_plain law me g.tail he act pl).1.mp ac))
/-- Whatever is refused has something wrong with itself, or with something that it needs. -/
theorem bad_for {S : Stage} {r : Record} (b : Bad S r) : ∃ y, Under S r y ∧ (¬ y.WellMade ∨ ¬ Listed S y ∧ ∃ g, Against S y g) := by
  have up : ∀ {r z y : Record}, S.there z → z.name ∈ r.needs → Under S z y → Under S r y := fun iz n u => by
    induction u with | self => exact .more _ _ .self iz n | more y x _ is n ih => exact .more y x ih is n
  induction b with
  | unmade y no => exact ⟨y, .self, .inl no⟩
  | ground y g o is => exact ⟨y, .self, .inr ⟨o, g, is⟩⟩
  | rests y z _ need is _ _ ih => obtain ⟨w, u, e⟩ := ih; exact ⟨w, up is need u, e⟩
theorem lines_GO_5 (law : a.Lawful) : GO_5 a (asMeant K a o) := by
  constructor
  · intro me h r x k g he act ax _ who un pl
    have ⟨mute, ap⟩ := un.2 ax
    exact lines_GO_1 law me h r x g he act ax mute { ap with room := fun y u e => who y u e.2.1.symm } pl
  · intro me l r h S c g he act rf
    by_cases pl : Plain S r
    · have m := lines_MERGE_14 (K := K) (a := a) (o := o) me l r c he act
      have b : Bad S r := (m.2.2.1 rf).resolve_right fun ⟨good, _⟩ => by
        have ac := m.2.2.2 g pl good; unfold Ref at rf; rw [show (asMeant K a o).verdict _ r = _ from ac] at rf; cases rf
      obtain ⟨y, u, e⟩ := bad_for b; exact ⟨y, u, e.imp id .inl⟩
    · obtain ⟨y, e⟩ := Classical.not_forall.mp pl; have ⟨u, e⟩ := Classical.not_imp.mp e
      exact ⟨y, u, .inr (.inr e)⟩
theorem lines_GO_6 (law : a.Lawful) : GO_6 a (asMeant K a o) := by
  intro me h r x k S T g one he act plain ap who mute rf
  have he' : Here k r := ⟨.tail _ he.1, he.2⟩
  have pl : Plain S r := fun y u => (plain y u).1
  have no : ∀ y, Under S r y → x.name ∉ y.needs := fun y u m => (ap.unnamed y u).1 (.inr (needs_names m))
  have pk : Plain T r := fun y u => pl y ((under_more no y).mp u)
  by_cases w : x.isWord
  · -- Only a word can do it. Whatever it changes about one of these is one of the excuses.
    refine Classical.or_iff_not_imp_right.mpr fun ex => (on_plain law me g.tail he act pl).2.mpr ?_
    have ex : ∀ y, Under S r y → (∀ c, Takes S y c → T.out y c → S.out y c) ∧ (Against T y .closed → Against S y .closed) ∧ (Behind T y → Behind S y) ∧ (Over T y → Over S y) := fun y u =>
      ⟨fun c t o => Classical.byContradiction fun n => ex ⟨w, y, u, .inl ⟨c, t, o, n⟩⟩, fun o => Classical.byContradiction fun n => ex ⟨w, y, u, .inr (.inl ⟨o, n⟩)⟩,
        fun o => Classical.byContradiction fun n => ex ⟨w, y, u, .inr (.inr (.inl ⟨o, n⟩))⟩, fun o => Classical.byContradiction fun n => ex ⟨w, y, u, .inr (.inr (.inr ⟨o, n⟩))⟩⟩
    have up : ∀ z, S.there z → T.there z := fun _ => at_more.1
    have new : ∀ z, T.there z → S.there z ∨ Apart S r z := fun z t => (at_more.2 t).elim (fun e => .inr (e ▸ ap)) .inl
    have li : ∀ z, Listed S z → Listed T z := fun z ⟨s, q, l, hs, b, i⟩ => ⟨s, q, l, ⟨good_up law (fun _ m => .tail _ m) (law.settled b hs.1), hs.2⟩, b, i⟩
    have raised : ∀ z, Raised T z → Raised (S.with_ T.there) z := fun z ra => by
      induction ra with
      | start z a b => exact .start z a b
      | jump z v ab is ne => exact .jump z v ab is ne
      | on z v ab is o _ ih => exact .on z v ab is (fun l => o (li v l)) ih
    have down : ∀ y, Bad T y → Under S r y → Bad S y := fun y b => by
      induction b with
      | unmade y no => exact fun _ => .unmade y no
      | ground y gr o is =>
        intro u
        refine .ground y gr (fun l => o (li y l)) ?_
        have ⟨e1, e2, e3, e4⟩ := ex y u
        cases gr with
        | untrue =>
          refine (untrue_more up new u).mp ?_
          exact is.imp id (Or.imp (raised y) id)
        | right => obtain ⟨c, t, out⟩ := is; have t := (takes_more up new u c).mp t; exact ⟨c, t, e1 c t out⟩
        | late => exact e3 is
        | bound => exact e4 is
        | closed => exact e2 is
        | claim => obtain ⟨c, cl, _⟩ := is; rw [(plain y u).2] at cl; cases cl
      | rests y z o need is _ only ih =>
        intro u
        have iz := (named_more up new u (.inr (needs_names need))).mp is
        have bz := ih (.more y z u iz need)
        refine .rests y z (fun l => o (li y l)) need iz bz fun v hv nv gv => ?_
        cases one.tail v z hv.1 iz.1 nv; exact not_both bz gv
    exact down r ((on_plain law me g he' act pk).2.mp rf) .self
  · left
    exact (lines_GO_1 law me h r x g he act w (mute w) { ap with room := fun y u e => (who y u).elim (fun n => n e.2.1.symm) w } pl).2.mp rf
/-- What the library says of a word, on a device that has just this. -/
theorem on_word (law : a.Lawful) (me : Owner) (h : List Fact) {t : Record} (w : t.isWord) : Acc (asMeant K a o) ((asMeant K a o).on me h) t ↔ a.counts h t := by
  unfold Library.on; rw [word_is me (calm_bundle me h) w]; exact (law.near ((evidence_bundle me h).agree t.part)).1 t (.inl rfl)
theorem lines_CHEAT_3 (law : a.Lawful) : CHEAT_3 a (asMeant K a o) := by
  intro me h c d k g one ⟨_, _, _, _, v, u, bc, bd, _⟩
  have wc : c.isWord := ⟨v, bc⟩; have wd : d.isWord := ⟨u, bd⟩
  constructor
  · intro r he act nd nc pl
    have he' : Here (.record d :: h) r := ⟨.tail _ he.1, he.2⟩
    have un : Unrelated a h r d := ⟨fun _ => nd, fun x => absurd wd x⟩
    have s1 := lines_RIGHTS_9 (K := K) (o := o) law me h r d g.tail one.tail he act wd nd pl
    have s2 := lines_RIGHTS_9 (K := K) (o := o) law me _ r c g one he' act wc nc (plain_more un pl)
    exact ⟨s2.1.trans s1.1, s2.2.trans s1.2⟩
  · intro t _ wt nc nd say
    rw [on_word law me k wt, on_word law me h wt]
    exact (law.steady wc nc fun x => (say x).2).trans (law.steady wd nd fun x => (say x).1)
theorem lines_RIGHTS_3 (law : a.Lawful) : RIGHTS_3 a (asMeant K a o) := by
  refine ⟨fun me l r => ?_, fun me h k r no => ?_, fun me h s v b sh => ⟨fun r he act ac nl x sx tk => ?_, fun w p x sx m => ?_⟩⟩
  · intro h S c he act ac nl
    have good := (answer_yes act ((verdict_is me c r).symm.trans ac)).1
    cases good with
    | settled _ _ l => exact absurd l nl
    | fit _ _ clr => exact ⟨(clr.1 .add trivial).2, fun x t => (clr.1 x t).2⟩
  · rw [verdict_on law, verdict_on law]
    refine congrArg (answer · r) (stage_eq law fun f i => ?_)
    rw [List.mem_append]; refine or_iff_right fun m => ?_; have := no f m; cases f <;> first | exact this | exact i
  · have good := (answer_yes act ((verdict_on law me _ r).symm.trans ac)).1
    cases good with
    | settled _ _ l => exact absurd l nl
    | fit _ _ clr => exact ((law.reading b sh x sx).1 r) (clr.1 x tk).2
  · have n := ((lines_RIGHTS_5 (K := K) (a := a) (o := o) me [Library.bundle me (.record s :: h)] (calm_bundle me _)).1 w p x).1.mp m
    exact (law.reading b sh x sx).2 w p ((((law.near ((evidence_bundle me _).agree p)).2.2 w).2 x).mp n)
/-! ## After a split -/

/-- More acts, contents and damage, and no word and no record of a newer release: only the records of the part are more. -/
theorem stage_acts (law : a.Lawful) {h : List Fact} {p : Part} : ∀ rest : List Fact, (∀ f ∈ rest, match f with | .record x => ¬ x.isWord | .newer .. => False | _ => True) →
    (∀ x g, .record x ∈ rest → (∀ f ∈ g, f ∈ rest ++ h) → ¬ a.tells g x) → stage a (rest ++ h) p = (stage a h p).with_ (At (rest ++ h) p) := by
  intro rest; induction rest with
  | nil => exact fun _ _ => rfl
  | cons f rest ih =>
    intro kind mute
    have ih := ih (fun f m => kind f (.tail _ m)) fun x g m sub => mute x g (.tail _ m) fun f i => .tail _ (sub f i)
    have other : (∀ q, ¬ InPart q f) → stage a (f :: (rest ++ h)) p = (stage a h p).with_ (At (f :: (rest ++ h)) p) := fun no => by
      have e : stage a (f :: (rest ++ h)) p = stage a (rest ++ h) p := stage_eq law fun g i => by rw [List.mem_cons]; exact or_iff_right fun e => no p (e ▸ i)
      have e' : At (f :: (rest ++ h)) p = At (rest ++ h) p := congrArg Stage.there e
      rw [e, ih, e']
    have k := kind f (.head _)
    show stage a (f :: (rest ++ h)) p = _
    cases f with
    | record x => rw [stage_more (h := rest ++ h) law k (mute x _ (.head _) fun f i => .tail _ i), ih]; rfl
    | newer => exact k.elim
    | _ => exact other fun _ i => i
theorem levelled_up {S : Stage} {U : Record → Prop} (up : ∀ z, S.there z → U z) {y : Record} (l : Levelled S y) : Levelled (S.with_ U) y := by
  induction l with
  | settled y l => exact .settled y l
  | zero y a z => exact .zero y a z
  | next y z ab is one _ ih => exact .next y z ab (up z is) one ih
theorem lines_CHEAT_5 (law : a.Lawful) : CHEAT_5 a (asMeant K a o) := by
  classical
  intro me h j r S T sub g one he act pl mute new ac nac
  refine Classical.byContradiction fun ex => nac ?_
  have ⟨noword, no⟩ := not_or.mp ex
  have he' : Here j r := ⟨sub _ he.1, he.2⟩
  -- First come the acts of the others, and then their words.
  let isW : Fact → Prop := fun f => ∃ s, f = .record s ∧ s.isWord
  let rest := j.filter fun f => decide (f ∉ h ∧ ¬ isW f)
  let ws := j.filter fun f => decide (f ∉ h ∧ isW f)
  let k := rest ++ h
  let R := stage a k r.part
  have memR : ∀ f, f ∈ rest ↔ f ∈ j ∧ f ∉ h ∧ ¬ isW f := fun f => by simp only [rest, List.mem_filter, decide_eq_true_eq]
  have memW : ∀ f, f ∈ ws ↔ f ∈ j ∧ f ∉ h ∧ isW f := fun f => by simp only [ws, List.mem_filter, decide_eq_true_eq]
  have kj : ∀ f ∈ k, f ∈ j := fun f m => (List.mem_append.mp m).elim (fun m => ((memR f).mp m).1) (sub f)
  have eR : R = S.with_ (At k r.part) := stage_acts law rest (fun f m => by
      have ⟨m1, m2, m3⟩ := (memR f).mp m
      cases f with
      | record x => exact fun w => m3 ⟨x, rfl, w⟩
      | newer q x l => exact m2 (new q x l m1)
      | _ => trivial) fun x g m s => mute x g ((memR _).mp m).1 (fun w => ((memR _).mp m).2.2 ⟨x, rfl, w⟩) fun f i => kj f (s f i)
  have up : ∀ z, S.there z → At k r.part z := fun z x => ⟨⟨List.mem_append_right _ x.1.1, x.1.2⟩, x.2⟩
  have oneOf : ∀ {l : List Fact}, (∀ f ∈ l, f ∈ j) → OneName l := fun s x y hx hy => one x y ⟨s _ hx.1, hx.2⟩ ⟨s _ hy.1, hy.2⟩
  -- None of their words concerns this, so all that a verdict goes by is the same after them.
  have words : ∀ l : List Fact, (∀ f ∈ l, f ∈ ws) → let Q := stage a (l ++ k) r.part
      (Good Q r ↔ Good R r) ∧ (∀ y, Under Q r y ↔ Under R r y) ∧ ∀ y, Under R r y → (∀ g, Against Q y g ↔ Against R y g) ∧ (∀ x, Takes Q y x ↔ Takes R y x) ∧ ∀ c, y.claims = some c → (Shared Q y c ↔ Shared R y c) := by
    intro l; induction l with
    | nil => exact fun _ => ⟨.rfl, fun _ => .rfl, fun _ _ => ⟨fun _ => .rfl, fun _ => .rfl, fun _ _ => .rfl⟩⟩
    | cons f l ih =>
      intro all
      obtain ⟨g1, u1, a1⟩ := ih fun f m => all f (.tail _ m)
      obtain ⟨jf, nf, s, rfl, w⟩ := (memW f).mp (all f (.head _))
      have lj : ∀ f ∈ l ++ k, f ∈ j := fun f m => (List.mem_append.mp m).elim (fun m => ((memW f).mp (all f (.tail _ m))).1) (kj f)
      have o : OneName (.record s :: (l ++ k)) := oneOf fun f m => (List.mem_cons.mp m).elim (fun e => e ▸ jf) (lj f)
      have nc : ¬ Concerns a (l ++ k) r s := fun c => noword ⟨s, _, jf, nf, w, fun f m => List.mem_append_right _ (List.mem_append_right _ m), lj, c⟩
      have ⟨u2, a2⟩ := word_keeps law o w nc
      refine ⟨(no_word law o w nc).1.trans g1, fun y => (u2 y).trans (u1 y), fun y u => ?_⟩
      have ⟨x1, x2, x3⟩ := a1 y u; have ⟨y1, y2, y3⟩ := a2 y ((u1 y).mpr u)
      exact ⟨fun g => (y1 g).trans (x1 g), fun x => (y2 x).trans (x2 x), fun c cl => (y3 c cl).trans (x3 c cl)⟩
  have eT : T = stage a (ws ++ k) r.part := stage_eq law fun f _ => by
    refine ⟨fun m => ?_, fun m => (List.mem_append.mp m).elim (fun m => ((memW f).mp m).1) (kj f)⟩
    by_cases i : f ∈ h
    · exact List.mem_append_right _ (List.mem_append_right _ i)
    by_cases w : isW f
    · exact List.mem_append_left _ ((memW f).mpr ⟨m, i, w⟩)
    · exact List.mem_append_right _ (List.mem_append_left _ ((memR f).mpr ⟨m, i, w⟩))
  have ⟨g1, u1, a1⟩ := words ws fun _ => id
  rw [← eT] at g1 u1 a1
  have goodS := (answer_yes act ((verdict_on law me h r).symm.trans ac)).1
  suffices goodR : Good R r from (on_plain law me g he' act pl).1.mpr (g1.mpr goodR)
  -- And with the acts alone everything is as it was, but for what is left out.
  have newR : ∀ z, At k r.part z → S.there z ∨ NoRival S r z := fun z hz => Classical.or_iff_not_imp_left.mpr fun nz => by
    have ⟨zj, _, zw⟩ := (memR _).mp ((List.mem_append.mp hz.1.1).resolve_right fun m => nz ⟨⟨m, hz.1.2⟩, hz.2⟩)
    have az : ¬ z.isWord := fun w => zw ⟨z, rfl, w⟩
    exact ⟨fun y c g m u cl r1 _ as li => no ⟨y, u, .inr (.inr (.inr ⟨c, cl, .inr ⟨z, g, m, ⟨⟨zj, hz.1.2⟩, hz.2⟩, nz, az, li, r1, as⟩⟩))⟩, fun _ _ _ _ _ _ _ _ _ b => absurd ⟨_, b⟩ az⟩
  have uR : ∀ {y}, Under S r y → Under R r y := fun u => by rw [eR]; induction u with | self => exact .self | more y x _ is n ih => exact .more y x ih (up x is) n
  have joined : ∀ y, Good S y → Under S r y → Good R y := fun y good => by
    induction good with
    | settled y made l => intro _; rw [eR]; exact .settled y made l
    | fit y made clear sky known level found here rest ih =>
      intro u
      have ⟨x1, x2, x3⟩ := a1 y (uR u)
      have ex := fun e => no ⟨y, u, e⟩
      have ⟨n1, ex⟩ := not_or.mp ex; have ⟨n2, ex⟩ := not_or.mp ex; have ⟨n3, n4⟩ := not_or.mp ex
      have tk : ∀ c, Takes R y c → Takes S y c := fun c t => Classical.byContradiction fun nt => n3 ⟨c, (x2 c).mpr t, nt⟩
      have fit : ∀ c, y.claims = some c → Shared S y c → Shared (S.with_ (At k r.part)) y c := fun c cl s => by
        rw [← eR]; exact (x3 c cl).mp (Classical.byContradiction fun nt => n4 ⟨c, cl, .inl ⟨s, nt⟩⟩)
      have again : ∀ g, ¬ Against R y g := fun g is => by
        cases g with
        | untrue => exact n2 ((x1 .untrue).mpr is)
        | bound => exact n1 ((x1 .bound).mpr is)
        | right => obtain ⟨c, t, o⟩ := is; rw [eR] at o; exact clear.2.1 .right ⟨c, tk c t, o⟩
        | late => rw [eR] at is; exact clear.2.1 .late is
        | closed => rw [eR] at is; exact clear.2.1 .closed is
        | claim => rw [eR] at is; obtain ⟨c, cl, l⟩ := is; exact clear.2.1 .claim ⟨c, cl, lost_down up newR u cl (fit c cl) l⟩
      have found' := ih
      rw [eR] at again tk ⊢
      refine .fit y made ⟨fun c t => clear.1 c (tk c t), again, fun c cl => (clear.2.2 c cl).imp id (fit c cl)⟩ sky (fun i m => ?_) (levelled_up up level) found (fun n m => ⟨up _ (here n m).1, (here n m).2⟩) fun n m => ?_
      · obtain ⟨x, hx, rest⟩ := known i m; exact ⟨x, up x hx, rest⟩
      · have := found' n m (.more y _ u (here n m).1 (by rw [(here n m).2]; exact m)); rwa [eR] at this
  exact joined r goodS .self
/-! ## All of it together -/

/-- What this file asks for. -/
structure KeptToo (a : Deciding) (L : Library) : Prop where
  know_5 : KNOW_5 a L
  know_3 : KNOW_3 a L
  type_20 : TYPE_20 a L
  claim_1 : CLAIM_1 a L
  claim_5 : CLAIM_5 a L
  claim_7 : CLAIM_7 a L
  go_3 : GO_3 a L
  go_4 : GO_4 a L
  go_5 : GO_5 a L
  go_6 : GO_6 a L
  cheat_3 : CHEAT_3 a L
  cheat_5 : CHEAT_5 a L
  rights_3 : RIGHTS_3 a L
theorem keeps_too (law : a.Lawful) : KeptToo a (asMeant K a o) where
  know_5 := lines_KNOW_5 law
  know_3 := lines_KNOW_3 law
  type_20 := lines_TYPE_20 law
  claim_1 := lines_CLAIM_1 law
  claim_5 := lines_CLAIM_5 law
  claim_7 := lines_CLAIM_7
  go_3 := lines_GO_3 law
  go_4 := lines_GO_4 law
  go_5 := lines_GO_5 law
  go_6 := lines_GO_6 law
  cheat_3 := lines_CHEAT_3 law
  cheat_5 := lines_CHEAT_5 law
  rights_3 := lines_RIGHTS_3 law
end
/-- **One library keeps every line of the first layer, together with all the others that are kept so far**, whoever decides, whatever the kinds of data choose, and however places are ordered. -/
theorem first_layer {K : Nat → Kind} {a : Deciding} {o : Placing} (law : a.Lawful) (order : o.Lawful) : Kept K a o (asMeant K a o) ∧ KeptToo a (asMeant K a o) := ⟨together law order, keeps_too law⟩
/-- With managers in ranks, whichever rights are given together: as today (`ranked`), or each by itself (`ranks .each`). And with managers who are all equal, whatever an application chooses for them. -/
theorem first_layer_for (K : Nat → Kind) : (∀ g, ∃ L, Kept K (ranks g) ways L ∧ KeptToo (ranks g) L) ∧ ∀ c, ∃ L, Kept K (Equals.equal c) ways L ∧ KeptToo (Equals.equal c) L :=
  ⟨fun g => ⟨_, first_layer (ranks_lawful g) ways_lawful⟩, fun c => ⟨_, first_layer (Equals.equal_lawful c) ways_lawful⟩⟩
/-- **And with devices in front of either**, where nobody signs for somebody else. `named` says which device is somebody's first, and `secret` which recovery secret. -/
theorem with_devices (K : Nat → Kind) (named : Who → Device → Prop) (secret : Who → Key) :
    (∀ g, ∃ L, Kept K (devices named secret (ranks g)) ways L ∧ KeptToo (devices named secret (ranks g)) L) ∧ ∀ c, ∃ L, Kept K (devices named secret (Equals.equal c)) ways L ∧ KeptToo (devices named secret (Equals.equal c)) L :=
  ⟨fun g => ⟨_, first_layer (both_with_devices named secret g Equals.one_).1.1 ways_lawful⟩, fun c => ⟨_, first_layer (both_with_devices named secret .each c).2.1 ways_lawful⟩⟩
end Ecrdt.One
