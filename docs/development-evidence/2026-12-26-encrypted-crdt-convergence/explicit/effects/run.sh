#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
: "${RGA:?set RGA to the pinned bft-crdt-isabelle checkout}"
: "${CP:?set CP to the Scala 2.12.21 compiler, reflect and library jars}"
test "$(shasum -a 256 "$RGA/BFT_RGA.scala" | cut -d' ' -f1)" = df7ac1d401cf96bb04ea52d4f469f4f3ec855420cf8a79a9f4817909531dd1e1
tmp=$(mktemp -d)
trap 'rm -f "$tmp/run.jar" "$tmp/expected" "$tmp/observed"; rmdir "$tmp"' EXIT
java -Dscala.usejavacp=true -cp "$CP" scala.tools.nsc.Main -d "$tmp/run.jar" "$RGA/BFT_RGA.scala" ./*.scala >&2
if [ "$#" -eq 0 ]; then
  set -- Three Offline Continue Restore Loss Compare
fi
for main in "$@"; do
  if [ "$main" = Compare ]; then
    lean --run Effects.lean > "$tmp/expected"
    java -cp "$CP:$tmp/run.jar" Cuts > "$tmp/observed"
    test "$(wc -l < "$tmp/observed")" -eq 768
    diff -u "$tmp/expected" "$tmp/observed"
    shasum -a 256 < "$tmp/observed"
    continue
  fi
  java -cp "$CP:$tmp/run.jar" "$main"
done
