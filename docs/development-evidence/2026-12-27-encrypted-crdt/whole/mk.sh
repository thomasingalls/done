#!/bin/sh
# LEAN=/path/to/lean/bin/lean BUILD=/some/folder ./mk.sh [file ...]
# Compiles these files, or all that stand here and in ../equal, each after what it needs and several side by side. What has not changed since is not compiled again. It is mk.py that does it.
here=$(cd "$(dirname "$0")" && pwd); out=${BUILD:-$(mktemp -d)}
exec python3 "$here/mk.py" "$(dirname "${LEAN:-$(command -v lean)}")" "$out" "$@"
