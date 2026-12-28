#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
: "${RGA:?set RGA to the pinned bft-crdt-isabelle checkout}"
: "${CP:?set CP to the Scala 2.12.21 compiler, reflect and library jars}"
test "$(shasum -a 256 "$RGA/BFT_RGA.scala" | cut -d' ' -f1)" = df7ac1d401cf96bb04ea52d4f469f4f3ec855420cf8a79a9f4817909531dd1e1
tmp=$(mktemp -d)
trap 'rm -f "$tmp/run.jar"; rmdir "$tmp"' EXIT
java -Dscala.usejavacp=true -cp "$CP" scala.tools.nsc.Main -d "$tmp/run.jar" "$RGA/BFT_RGA.scala" ./*.scala
for main in "${@:-Three}"; do
  java -cp "$CP:$tmp/run.jar" "$main"
done
