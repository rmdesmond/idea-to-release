#!/usr/bin/env bash
# Install a Python package's commands from its release wheel.
#
# Usage, from the folder you downloaded the release's files to:
#   bash install.sh <wheel> [--prefix DIR] [--python PYTHON]
#
#   --prefix DIR     commands go in DIR/bin (default: ~/.local)
#   --python PYTHON  the Python to install with (default: python3)
#
# The package gets a virtual environment of its own, in DIR/share/<name>/, so
# it can't clash with other Python packages. Its commands are linked into
# DIR/bin. A record of what was installed is kept in DIR/share/<name>/installed,
# so a re-run replaces an earlier install of the same package, and drops a
# command the new version no longer has. A file in DIR/bin that this package
# didn't install is never replaced.
# Exit status: 0 on success, 1 otherwise.

set -euo pipefail

usage() { sed -n '4,8p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 1; }
wheel="" prefix="$HOME/.local" python=python3
while [[ $# -gt 0 ]]; do
  case $1 in
    --prefix) [[ $# -ge 2 ]] || usage; prefix=$2; shift 2 ;;
    --python) [[ $# -ge 2 ]] || usage; python=$2; shift 2 ;;
    -h|--help) usage ;;
    -*) echo "error: unknown option: $1" >&2; usage ;;
    *) [[ -z $wheel ]] || usage; wheel=$1; shift ;;
  esac
done
[[ -n $wheel ]] || usage
[[ -f $wheel && $wheel == *.whl ]] || { echo "error: not a wheel file: $wheel" >&2; exit 1; }
command -v "$python" >/dev/null || { echo "error: $python not found; install Python 3, or name one with --python" >&2; exit 1; }
wheel="$(cd "$(dirname "$wheel")" && pwd)/$(basename "$wheel")"

# <name>-<version>-<tags>.whl (PEP 427): the name and version have no "-".
base=$(basename "$wheel" .whl)
name=${base%%-*}; rest=${base#*-}; version=${rest%%-*}
[[ $name =~ ^[A-Za-z0-9_.]+$ && -n $version ]] || { echo "error: can't read a name and version from $(basename "$wheel")" >&2; exit 1; }

mkdir -p "$prefix/bin" "$prefix/share/$name"
prefix="$(cd "$prefix" && pwd)"
home="$prefix/share/$name"
record="$home/installed"
previous="" old_env="" old_commands=""
if [[ -f $record ]]; then
  previous=$(sed -n '1p' "$record"); old_env=$(sed -n '2p' "$record"); old_commands=$(sed -n '3,$p' "$record")
fi

# A new environment each time, so a failed install leaves the old one working.
env=$(mktemp -d "$home/env.XXXXXX")
cleanup() { if [[ -n ${env:-} ]]; then rm -rf "$env"; fi; }
trap cleanup EXIT
if ! out=$("$python" -m venv "$env" 2>&1); then echo "error: $python -m venv failed: $out" >&2; exit 1; fi
if ! out=$("$env/bin/python" -m pip install --quiet --disable-pip-version-check "$wheel" 2>&1); then
  echo "error: pip couldn't install $(basename "$wheel"):" >&2; echo "$out" >&2; exit 1
fi
commands=$("$env/bin/python" - "$name" <<'PY'
import sys
from importlib.metadata import distribution
for ep in distribution(sys.argv[1]).entry_points:
    if ep.group == "console_scripts":
        print(ep.name)
PY
)
[[ -n $commands ]] || { echo "error: $(basename "$wheel") has no console commands to install" >&2; exit 1; }

# Never replace a command another package installed.
clashes=""
for c in $commands; do
  if [[ -e $prefix/bin/$c || -L $prefix/bin/$c ]] && ! grep -qx "$c" <<<"$old_commands"; then
    clashes="$clashes $prefix/bin/$c"
  fi
done
if [[ -n $clashes ]]; then
  echo "error: these files already exist and $name didn't install them:$clashes" >&2
  echo "install.sh won't replace them. Move them, or use another --prefix." >&2
  exit 1
fi

for c in $old_commands; do
  grep -qx "$c" <<<"$commands" || rm -f "$prefix/bin/$c"   # no longer shipped
done
for c in $commands; do
  ln -sfn "$env/bin/$c" "$prefix/bin/$c"
done
{ echo "$version"; echo "$env"; echo "$commands"; } > "$record"
if [[ -n $old_env && -d $old_env && $old_env != "$env" ]]; then rm -rf "$old_env"; fi
env=""   # installed: keep it

list=$(tr '\n' ' ' <<<"$commands"); list=${list% }
if [[ -n $previous ]]; then
  echo "Replaced $name $previous with $version in $prefix/bin: $list"
else
  echo "Installed $name $version in $prefix/bin: $list"
fi
case ":$PATH:" in
  *":$prefix/bin:"*) ;;
  *) echo "Note: $prefix/bin isn't on your PATH. Add it, for example: export PATH=\"$prefix/bin:\$PATH\"" ;;
esac
