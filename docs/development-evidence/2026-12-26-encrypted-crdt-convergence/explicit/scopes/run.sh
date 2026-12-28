#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
: "${RGA:?set RGA to the pinned bft-crdt-isabelle checkout}"
: "${CP:?set CP to the Scala 2.12.21 compiler, reflect and library jars}"
test "$(shasum -a 256 "$RGA/BFT_RGA.scala" | cut -d' ' -f1)" = df7ac1d401cf96bb04ea52d4f469f4f3ec855420cf8a79a9f4817909531dd1e1
tmp=$(mktemp -d)
trap 'rm -f "$tmp/run.jar" "$tmp/pk" "$tmp/vk" "$tmp/letter"; rmdir "$tmp"' EXIT
export GOMAXPROCS=${GOMAXPROCS:-4}
(cd ../dana/proof && go build -mod=readonly -o "$tmp/letter" .)
"$tmp/letter" setup "$tmp/pk" "$tmp/vk"
java -Dscala.usejavacp=true -cp "$CP" scala.tools.nsc.Main -d "$tmp/run.jar" "$RGA/BFT_RGA.scala" ../effects/*.scala ../replacement/*.scala ../dana/*.scala ./*.scala >&2
if [ "$#" -eq 0 ]; then
  set -- Split Votes JoinFields Limits Reconsider
fi
lean ../dana/Boundary.lean
lean Grant.lean
for main in "$@"; do
  java -Xmx512m -cp "$CP:$tmp/run.jar" "$main" "$tmp"
done
