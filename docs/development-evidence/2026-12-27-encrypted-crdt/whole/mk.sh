#!/bin/sh
# LEAN=/path/to/lean/bin/lean BUILD=/some/folder ./mk.sh [file ...]
# Compiles the files given, in order, into that folder, or into a new one that it names at the end. Without any, all of them: about 15 seconds. `Ranked` needs three files of docs/lean. Two of these have the names of files
# here, so they are compiled under the names OldWords, OldMeaning and OldForce.
here=$(cd "$(dirname "$0")" && pwd); docs="$here/../lean"; lean=${LEAN:-lean}
out=${BUILD:-$(mktemp -d)}; mkdir -p "$out"; export LEAN_PATH="$out"; cd "$out" || exit 1
if [ ! -f OldForce.olean ]; then for f in Words Meaning Force; do
  sed -E 's/^import (Words|Meaning|Force)$/import Old\1/' "$docs/$f.lean" > Old$f.lean; "$lean" -o Old$f.olean Old$f.lean || exit 1; done; fi
[ $# -eq 0 ] && set -- Words Behind Counts Core Said Places Things Shape Stopping Sealed Spec Ranked Equal Meant Meets1 Meets2 Meets3 Claims One Next
cd "$here"
for f in "$@"; do "$lean" -DautoImplicit=false -o "$out/$f.olean" $f.lean > "$out/$f.log" 2>&1 || { head -c ${MAX:-3500} "$out/$f.log"; echo "FAILED $f"; exit 1; }; [ -s "$out/$f.log" ] && head -c ${MAX:-3500} "$out/$f.log"; done; echo "ok $out"
