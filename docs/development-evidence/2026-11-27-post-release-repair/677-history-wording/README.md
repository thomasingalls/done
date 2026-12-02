# Phase 677. Approved History and receive notices

History now says “Automatic history is waiting to check again.” after a connection failure or a race. When another device needs to act it says “Waiting for another of your devices to verify the snapshot. Open the app on it.”

For an unproved retained cut the receive notice reads “This device could not check the current snapshot against the history it kept, so it cannot catch up with that snapshot. It can try again with a newer one. Your writing on this device is kept.”

The focused Account History and sync notice files passed all 20 tests. The History subscription test checks both retry reasons, the peer state and zero commands on opening. Existing missing-key and connection notices keep their own checks.
