#!/bin/sh
# LEAN=/path/to/lean/bin/lean BUILD=/some/folder ./mk.sh [file ...]
# Copies the files given, in order, into that folder and compiles them there, or in a new folder that it names at the end. Without any, all of them: about half a minute.
# Words and Behind are those of ../whole.
here=$(cd "$(dirname "$0")" && pwd); lean=${LEAN:-lean}; out=${BUILD:-$(mktemp -d)}; mkdir -p "$out"; export LEAN_PATH="$out"; cd "$out" || exit 1
[ $# -eq 0 ] && set -- Rule Facts Simple Later Talk Again Row Alike Keeps Settles Apart Rest Noise Worst Several Owner Names Acts Cannot Runs Right Stories Bad Sure Carry Words Behind Equals Laws Written Open Ask Check
for f in "$@"; do case $f in
    Words|Behind) cp "$here/../whole/$f.lean" .;;
    *) cp "$here/$f.lean" .;; esac
  "$lean" -DautoImplicit=false -o $f.olean $f.lean > $f.log 2>&1 || { head -c ${MAX:-4000} $f.log; echo "FAILED $f"; exit 1; }
  [ -s $f.log ] && head -c ${MAX:-4000} $f.log; done; echo "ok $out"
