import Breaks25
/-! **One more that kept every line**, until `SECRET_35` was put in: it tells whoever is let in anywhere about all other parts. -/
namespace Ecrdt.One
variable {K : Nat → Kind} {a : Deciding} {o : Placing}

/-! ## What a newer release wrote, and pieces, go to everybody

    Dana may read the kitchen notes. **With them she is given, of the board's notes as well, the heads of all records that this release cannot read, and who changed what there and when.** The text of `JOIN_2` says that people are given
    nothing from parts where they hold no right. The line itself says it of records only (`.record`), and not of `newer` and `extract`. `SECRET_35` says it of all. -/
def Fact.isHead : Fact → Bool | .newer r _ _ => r.doc == home | .extract .. => true | _ => false
noncomputable def tellsHeads (K : Nat → Kind) (a : Deciding) (o : Placing) : Library := meantBut K a o { meant K a o with gives := fun s w => gives_ K a o (has_ a s) w ++ (has_ a s).filter Fact.isHead }
theorem tellsHeads_mem {s : Owner × List Event} {w : Who} {f : Fact} : f ∈ (tellsHeads K a o).gives s w ↔ f ∈ (asMeant K a o).gives s w ∨ f ∈ has_ a s ∧ f.isHead = true := by
  show f ∈ gives_ K a o (has_ a s) w ++ List.filter _ (has_ a s) ↔ f ∈ gives_ K a o (has_ a s) w ∨ _; rw [List.mem_append, List.mem_filter]
theorem tellsHeads_keeps (law : a.Lawful) (order : o.Lawful) : KeepsBut K a o (.secret_35 :: notYet) (tellsHeads K a o) := fun x hx => by
  have old := asMeant_line (K := K) law order x fun m => hx (.tail _ m)
  by_cases sp : x ∈ [Line.join_2, .secret_13, .secret_7, .join_12]
  · simp only [List.mem_cons, List.not_mem_nil, or_false] at sp
    rcases sp with rfl | rfl | rfl | rfl
    · intro me you l w p h g c1
      have ⟨x, y⟩ := old me you l w p c1
      refine ⟨fun rd => ?_, fun r i => y r ((tellsHeads_mem.mp i).resolve_right fun q => nomatch q.2)⟩
      have ⟨x1, x2⟩ := x rd
      let g0 := (asMeant K a o).gives ((asMeant K a o).run me l) w
      -- Of this part, and of what is about every part, whoever may read here has it all anyway.
      have ag : Agree p g g0 := fun f i => tellsHeads_mem.trans (or_iff_left_of_imp fun ⟨m, d⟩ => (gives_is me c1 w f).mpr ⟨?_, ?_⟩)
      have hold : ∀ k : List Fact, Same (has_ a ((asMeant K a o).on you k)) k := fun k => by unfold Library.on; rw [ran]; exact held_on you k
      have ag2 : Agree p (has_ a ((asMeant K a o).on you g)) (has_ a ((asMeant K a o).on you g0)) := fun f i => ((hold g f).trans (ag f i)).trans (hold g0 f).symm
      · refine ⟨fun r e => Eq.trans ?_ (x1 r e), fun b => Eq.trans ?_ (x2 b)⟩
        · show answer (stage a (has_ a ((asMeant K a o).on you g)) r.part) r = answer (stage a (has_ a ((asMeant K a o).on you g0)) r.part) r; rw [e, stage_eq law ag2]
        · show pageAt K o (a.now (has_ a ((asMeant K a o).on you g)) w p .read) (sceneOf a (has_ a ((asMeant K a o).on you g)) p) b = pageAt K o (a.now (has_ a ((asMeant K a o).on you g0)) w p .read) (sceneOf a (has_ a ((asMeant K a o).on you g0)) p) b
          rw [scene_eq law ag2, reads_eq law ag2]
      · have m : f ∈ has_ a ((asMeant K a o).run me l) := m
        rw [ran] at m; exact (by rw [← held_calm me c1]; exact m)
      · cases f with
        | newer r y ns => exact ⟨i.1, i.2.elim (fun e => .inl ⟨.read, by rw [e]; exact rd⟩) fun e => .inr ⟨e, p, .read, rd⟩⟩
        | record => cases d
        | _ => exact i.elim
    · exact fun me l w c1 => ⟨fun j n x k i => (old me l w c1).1 j n x k ((tellsHeads_mem.mp i).resolve_right fun q => nomatch q.2), fun k i => (old me l w c1).2 k ((tellsHeads_mem.mp i).resolve_right fun q => nomatch q.2)⟩
    · intro me h w i n g denied
      have ⟨x, y, z⟩ := old me h w i n g fun c k m => denied c k (tellsHeads_mem.mpr (.inl m))
      refine ⟨x, fun f => tellsHeads_mem.trans ((or_congr (y f) (and_congr_left fun d => ?_)).trans tellsHeads_mem.symm), z⟩
      have hold : ∀ k : List Fact, Same (has_ a ((asMeant K a o).on me k)) k := fun k => by unfold Library.on; rw [ran]; exact held_on me k
      exact (hold _ f).trans ((swap_other fun c k e => by rw [e] at d; cases d).trans (hold _ f).symm)
    · intro me you l w p i n h g c1 one rd x
      have y := old me you l w p i n c1 one rd x
      let g0 := (asMeant K a o).gives ((asMeant K a o).run me l) w
      have ag : Agree p g g0 := fun f i => tellsHeads_mem.trans (or_iff_left_of_imp fun ⟨m, d⟩ => (gives_is me c1 w f).mpr ⟨by
          have m : f ∈ has_ a ((asMeant K a o).run me l) := m
          rw [ran] at m; exact (by rw [← held_calm me c1]; exact m), by
        cases f with
        | newer r y ns => exact ⟨i.1, i.2.elim (fun e => .inl ⟨.read, by rw [e]; exact rd⟩) fun e => .inr ⟨e, p, .read, rd⟩⟩
        | record => cases d
        | _ => exact i.elim⟩)
      have hold : ∀ k : List Fact, Same (has_ a ((asMeant K a o).on you k)) k := fun k => by unfold Library.on; rw [ran]; exact held_on you k
      have ag2 : Agree p (has_ a ((asMeant K a o).on you g)) (has_ a ((asMeant K a o).on you g0)) := fun f i => ((hold g f).trans (ag f i)).trans (hold g0 f).symm
      refine Iff.trans (iff_of_eq (congrArg (· = Words.says x) ?_)) y
      show wordsAt K o (a.now (has_ a ((asMeant K a o).on you g)) w p .read) (sceneOf a (has_ a ((asMeant K a o).on you g)) p) (has_ a ((asMeant K a o).on you g)) w i n =
        wordsAt K o (a.now (has_ a ((asMeant K a o).on you g0)) w p .read) (sceneOf a (has_ a ((asMeant K a o).on you g0)) p) (has_ a ((asMeant K a o).on you g0)) w i n
      have same : ContentOf K (sceneOf a (has_ a ((asMeant K a o).on you g0)) p) (has_ a ((asMeant K a o).on you g)) i n = ContentOf K (sceneOf a (has_ a ((asMeant K a o).on you g0)) p) (has_ a ((asMeant K a o).on you g0)) i n :=
        funext fun x => propext (exists_congr fun m => and_congr_right fun _ => and_congr_right fun _ => exists_congr fun lk => exists_congr fun salt => and_congr_right fun _ => and_congr_right fun _ =>
          (hold g _).trans ((tellsHeads_mem.trans (or_iff_left fun q => Bool.noConfusion q.2)).trans (hold g0 _).symm))
      unfold wordsAt; rw [scene_eq law ag2, reads_eq law ag2, same]
  · have all : KeepsBut K a o ([.join_2, .secret_13, .secret_7, .join_12, .secret_35, .secret_30, .secret_17] ++ notYet) (tellsHeads K a o) := keeps_told law order (telling law fun s t l' e => by
      alike_from e else exact fun w f => tellsHeads_mem.trans ((or_congr (e.gives w f) (and_congr_left fun d => l' f (by cases f <;> first | trivial | exact eq_of_beq d | cases d))).trans tellsHeads_mem.symm)) (by rfl) _ (by the_rest_is_the_same)
    refine all x fun m => (List.mem_append.mp m).elim (fun m => ?_) fun m => hx (.tail _ m)
    rcases List.mem_append.mp (show x ∈ [Line.join_2, .secret_13, .secret_7, .join_12] ++ [.secret_35, .secret_30, .secret_17] from m) with m | m
    · exact sp m
    · simp only [List.mem_cons, List.not_mem_nil, or_false] at m; rcases m with rfl | rfl | rfl <;> exact hx (by decide)
theorem tellsHeads_breaks_SECRET_35 (b : Begins a) : ¬ SECRET_35 a (tellsHeads K a o) := fun line => by
  let f : Fact := .extract 3 0 1 (.spot ⟨2, 0⟩ {})
  have st : Still [f] := fun s w x _ => by have := x.1; simp [f] at this
  have m : f ∈ (tellsHeads K a o).gives ((tellsHeads K a o).run mine (got [f])) 5 := tellsHeads_mem.mpr (.inr ⟨by
    show f ∈ has_ a ((asMeant K a o).run mine (got [f])); rw [ran, has_got]; exact (got_same _ _).mpr (.head _), rfl⟩)
  rcases (line mine (got [f]) 5 1 (got_calm _)).2 f m rfl (by decide) with ⟨x, n⟩ | ⟨r, e, _⟩
  · exact b.reads (got_still st) 5 1 x (by decide) n
  · exact nomatch (show Fact.extract 3 0 1 (.spot ⟨2, 0⟩ {}) = .record r from e)
end Ecrdt.One
