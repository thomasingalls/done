import Devices1
import Layer1
/-! **One library keeps all of this together**, with a person's devices in front of whoever decides: what is said of what counts and of what is shown (`Kept`, `KeptToo`), what is said of devices and agents (`ForDevices`), and that nothing is shown as made by somebody that was not made on a device of theirs (`APP_7`). -/
namespace Ecrdt.One
theorem devices_library (K : Nat → Kind) (named : Who → Device → Prop) (secret : Who → Key) {a : Deciding} (I : a.Inner) :
    let d := devices named secret a; let code := Mine.Shows named secret; ∃ L, Kept K d ways L ∧ KeptToo d L ∧ ForDevices named code d ∧ APP_7 named code d L :=
  have k := first_layer (K := K) (devices_inner named secret I).1 ways_lawful
  ⟨_, k.1, k.2, devices_lines named secret I, devices_APP_7 named secret I k.1.edit_10 k.1.merge_14⟩
/-- For managers in ranks and for managers who are all equal, whatever an application chooses, for whatever kinds of data, and whoever has which first device and which first secret. -/
theorem both_libraries (K : Nat → Kind) (named : Who → Device → Prop) (secret : Who → Key) : let code := Mine.Shows named secret
    (∀ g, let d := devices named secret (ranks g); ∃ L, Kept K d ways L ∧ KeptToo d L ∧ ForDevices named code d ∧ APP_7 named code d L) ∧
    ∀ c, let d := devices named secret (Equals.equal c); ∃ L, Kept K d ways L ∧ KeptToo d L ∧ ForDevices named code d ∧ APP_7 named code d L :=
  ⟨fun g => devices_library K named secret (ranks_inner g), fun c => devices_library K named secret (equal_inner c)⟩
end Ecrdt.One
