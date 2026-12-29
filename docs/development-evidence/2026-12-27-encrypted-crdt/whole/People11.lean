import Breaks7
import Layer4d
/-! **A bot's work passes for that of whoever it works for** (APP-7). -/
namespace Ecrdt.One
section
variable {K : Nat → Kind} {a : Deciding} {o : Placing} {L : Library}
/-- What `Layer4d.APP_7` says of any library, without its last part, whose device it was: whatever is shown as made by somebody in person was made in person. -/
def InPerson (a : Deciding) (L : Library) : Prop := ∀ me l w p i v, let h := held a me l; let s := L.run me l; Calm l → OneName h → Reads a h w p → L.look s w p i = .present → L.credits s p i = some (v, none, none) →
  ∃ r, At h p r ∧ r.name = i.act ∧ r.who = v ∧ r.run = none
/-- It says whose it is, and forgets to say that an agent made it. -/
def saysNothingOfBots (L : Library) : Library := L.re { L.answers with credits := fun s p i => (L.credits s p i).map fun x => (x.1, none, x.2.2) }
/-- Alice's bot puts "approved" there, and says that it is a bot. -/
def approved : Record := { name := 1, who := 0, run := some 7, body := .does [{ does := .make 0 {} [5] }] }
/-- **Everybody sees "approved, by Alice".** -/
theorem saysNothingOfBots_breaks (m14 : MERGE_14 a L) (e10 : EDIT_10 K a L) (t2 : TREE_2 K a o L) (law : a.Lawful) (b : Begins a) : ¬ InPerson a (saysNothingOfBots L) := fun line => by
  have so : soloActs [.record approved] 1 = true := by decide
  have here : ∀ {s}, Here (held a mine (got [.record approved])) s → s = approved := fun x => by have := ((got_here _).mp x).1; simpa using this
  have rd := so_reads b so
  have ac : Acc L (L.run mine (got [.record approved])) approved := must_count m14 law (am_ground (al_ so).1) (fun s x => ((al_ so).2.1 s x).2) (r := approved) ⟨.head _, rfl⟩ (al_good so law b (by decide))
  let c := scene a L (L.run mine (got [.record approved])) (held a mine (got [.record approved])) 1
  have hb : At (held a mine (got [.record approved])) 1 approved := ⟨(got_here _).mpr ⟨.head _, rfl⟩, rfl⟩
  have eff : ∀ {n : Nat} {e : Effect}, approved.effects[n]? = some e → n = 0 ∧ e = { does := .make 0 {} [5] } := fun {n e} g => by cases n with | zero => cases g; exact ⟨rfl, rfl⟩ | succ n => cases g
  have did : Did c approved 0 { does := .make 0 {} [5] } := ⟨hb, ⟨hb, ac⟩, rfl, fun ⟨_, _, _, ⟨_, s⟩, _⟩ => by have s := s.1.1; rw [got_stage law] at s; exact al_silent so law s⟩
  have md : ∀ {m}, Made K c m → m = ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := fun {m} ⟨r, n, e, a1, l1, s1, f1, d⟩ => by
    obtain ⟨na, ni, ns, nl, nw, nf⟩ := m; dsimp only at a1 l1 s1 f1 d
    rcases d with ⟨_, _, d, it, h | h⟩ | ⟨b', d, it, _, h⟩
    · have hr := here h.1.1; subst hr; have ⟨n0, e0⟩ := eff h.2.2.1; subst n0; subst e0; cases d; rw [a1, l1, s1, f1, it]; rfl
    · have hr := here h.1.1; subst hr; have ⟨n0, e0⟩ := eff h.2.1; subst n0; subst e0; cases d; rw [a1, l1, s1, f1, it]; rfl
    · rw [here h.1.1] at h; rw [(eff h.2.2.1).2] at d; cases d
  have mk : Makes K c ⟨⟨1, 0⟩, ⟨1, 0⟩, {}, 0, [], true⟩ := ⟨⟨approved, 0, _, rfl, rfl, rfl, rfl, .inl ⟨_, _, rfl, rfl, .inl did⟩⟩, fun n hn _ => .inl (md hn)⟩
  have real : c.Real := ⟨⟨[approved], fun r t => List.mem_singleton.mpr (here t.1)⟩, fun r s x y _ => (here x.1).trans (here y.1).symm⟩
  have loose : ∀ (c' : Scene), c'.there = c.there → ∀ seen u v, ¬ Replaces K o c' seen u v := fun c' t seen u v ⟨_, m, _, k, l, _, _, s, _⟩ => by
    obtain ⟨r, n, e, s0, hr, g, _, sp, _, lv⟩ := lies_put (o := o) (K := K) (c := c') ⟨t ▸ real.few, fun a b x y => real.own a b (t ▸ x) (t ▸ y)⟩ l
    rw [t] at hr; rw [here hr.1] at g; rw [(eff g).2] at sp; cases sp
    rcases lv with q | q <;> rw [q] at s <;> cases s
  have pres := t2 mine (got [.record approved]) 0 1 (got_calm _) (so_one so) rd (fun r n e x d => by have g := d.2.2.1; rw [here d.1.1] at g; rw [(eff g).2]; exact ⟨nofun, nofun⟩)
    (fun u i h => h.elim (loose c rfl _ u i) (loose (c.readers u) rfl _ u i)) (fun m b' h bx => by rw [md h.1] at bx; cases bx) _ mk
  obtain ⟨m, r, n, e, _, _, _, hr, g, ⟨_, _, _, _, cr⟩ | ⟨b1, _, d, _⟩⟩ := e10 mine (got [.record approved]) 0 1 ⟨1, 0⟩ (got_calm _) (so_one so) rd pres
  · rw [here hr.1] at cr
    obtain ⟨r', h', _, _, no⟩ := line mine (got [.record approved]) 0 1 ⟨1, 0⟩ 0 (got_calm _) (so_one so) rd pres (congrArg (Option.map fun x : Who × Option Nat × Option Who => (x.1, none, x.2.2)) cr)
    rw [here h'.1] at no; cases no
  · have hr := here hr.1; subst hr; rw [(eff g).2] at d; cases d
theorem saysNothingOfBots_breaks_APP_7 (named : Who → Device → Prop) (code : List Fact → Who → Key → Prop) (m14 : MERGE_14 a L) (e10 : EDIT_10 K a L) (t2 : TREE_2 K a o L) (law : a.Lawful) (b : Begins a) : ¬ APP_7 named code a (saysNothingOfBots L) := fun line =>
  saysNothingOfBots_breaks m14 e10 t2 law b fun me l w p i v c on r lk cr => let ⟨x, y, z, u, t, _⟩ := line me l w p i v c on r lk cr; ⟨x, y, z, u, t⟩
end
end Ecrdt.One
