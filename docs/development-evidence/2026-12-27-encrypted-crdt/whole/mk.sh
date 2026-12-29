#!/bin/sh
# LEAN=/path/to/lean/bin/lean BUILD=/some/folder ./mk.sh [file ...]
# Compiles the files given, in order, into that folder, or into a new one that it names at the end. Without any, all but the bad libraries: about 40 seconds.
#   ./mk.sh breaks   the bad libraries, after all the others have been compiled into the same folder. About a minute and a half.
#   ./mk.sh today    after them as well: holds `ranked` against the definitions of docs/lean. Two of these have the names of files here, so they are compiled under the names OldWords, OldMeaning and OldForce.
here=$(cd "$(dirname "$0")" && pwd); lean=${LEAN:-lean}
out=${BUILD:-$(mktemp -d)}; mkdir -p "$out"; export LEAN_PATH="$out"; cd "$out" || exit 1
# The managers who are all equal stand in ../equal: first the rule by itself, and `Equals` behind the interface.
equal="Rule Facts Later Talk Again Row Alike Keeps Settles Acts Rest Sure Apart Equals Laws Written Open Runs Right Carry Ask"
[ $# -eq 0 ] && set -- Words Behind $equal Counts Core Said Places Things Shape Stopping Settle Settling Turning Sealed Spec Ranks Ranked RanksMeet RanksSure Frank Devices Meant Meets1 Meets2 Meets3 Claims One Layer1 Run RunRight
if [ "$1" = today ]; then for f in Words Meaning Force; do
  sed -E 's/^import (Words|Meaning|Force)$/import Old\1/' "$here/../lean/$f.lean" > Old$f.lean; "$lean" -o Old$f.olean Old$f.lean || exit 1; done; set -- RanksToday; fi
[ "$1" = breaks ] && set -- RanksBreak Answers Goes Goes1 Goes2 Goes3 World World1 Saying Breaks1 Breaks2 Breaks3 Breaks4 Breaks5 Frame Seen Breaks6 Breaks7 Breaks8 Breaks9 Told Breaks10 Breaks11 Breaks12 Breaks13 Breaks14 Breaks15 \
  Breaks16 Breaks17 Breaks18 Breaks19 Breaks20 Breaks21 Breaks22 Breaks23 Breaks24 Breaks25 Breaks26 Breaks27 Breaks28 Breaks29 Breaks30 Breaks31 BreaksAll Played
for f in "$@"; do
  case " $equal " in *" $f "*) cd "$here/../equal";; *) cd "$here";; esac
  "$lean" -DautoImplicit=false -o "$out/$f.olean" $f.lean > "$out/$f.log" 2>&1 || { head -c ${MAX:-3500} "$out/$f.log"; echo "FAILED $f"; exit 1; }; [ -s "$out/$f.log" ] && head -c ${MAX:-3500} "$out/$f.log"; done; echo "ok $out"
