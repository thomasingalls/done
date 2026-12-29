import Worst
import Simple
import Several
import Owner
import Bad
import Acts
import Cannot
import Apart
import Right
import Written
import Open
import Ask
import Lean.Elab.Command
/-! What everything rests on. `mk.sh` prints whatever is not one of the three axioms of Lean itself. -/
open Lean Elab Command in
run_cmd do
  let env ← getEnv
  let mut n := 0
  for (c, i) in env.constants.toList do
    let ours := match env.getModuleIdxFor? c with | some m => [`Rule, `Facts, `Simple, `Later, `Talk, `Again, `Row, `Alike, `Keeps, `Settles, `Apart, `Worst, `Rest, `Noise, `Several, `Owner, `Names, `Acts, `Cannot, `Runs, `Right, `Stories, `Bad, `Equals, `Laws, `Written, `Sure, `Open, `Carry, `Ask].contains env.header.moduleNames[m.toNat]! | none => false
    if ours && (i matches .thmInfo _) then
      n := n + 1
      let ax ← liftCoreM (collectAxioms c)
      let bad := ax.filter fun a => ![``propext, ``Classical.choice, ``Quot.sound].contains a
      unless bad.isEmpty do logWarning m!"{c} rests on {bad.toList}"
  if n < 1200 then logWarning m!"only {n} theorems looked at"
