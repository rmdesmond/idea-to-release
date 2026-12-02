#!/usr/bin/env bash
# package.verify for the python-package target: install a release's wheel into
# a throw-away prefix and smoke-test the installed commands.
#
# Checks:
# - the build's folder has one wheel, one sdist, README.md and install.sh, and
#   the wheel and the sdist have the same version
# - install.sh installs every console command into <prefix>/bin, in a virtual
#   environment of its own, and each one's --help exits 0
# - the smoke test passes: the project's tests/smoke.sh, if it has one, run
#   with the installed commands first on PATH, from an empty folder
# - a second install replaces the first, and a file another package
#   installed is never replaced
# - README.md is the release README: it has the Version, About, Install and
#   Usage sections (decision 0023)
# - if the project has docs/tutorial.md, the release ships the same file
#
# Usage: verify.sh <out-dir> [source-root]
#   out-dir      the folder package.build wrote
#   source-root  where to find tests/smoke.sh and docs/tutorial.md (default: .)
# Exit status: 0 if every check passes, 1 otherwise.

set -uo pipefail

[[ $# -ge 1 && -d $1 ]] || { echo "usage: verify.sh <out-dir> [source-root]" >&2; exit 1; }
dir="$(cd "$1" && pwd)"
src="$(cd "${2:-.}" && pwd)"
here="$(cd "$(dirname "$0")" && pwd)"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
failures=0 checks=0
ok()   { checks=$((checks + 1)); }
fail() { echo "FAIL  $1"; failures=$((failures + 1)); checks=$((checks + 1)); }

shopt -s nullglob
wheels=("$dir"/*.whl) sdists=("$dir"/*.tar.gz)
shopt -u nullglob
(( ${#wheels[@]} == 1 )) || { echo "FAIL  expected one wheel in $dir, found ${#wheels[@]}"; exit 1; }
(( ${#sdists[@]} == 1 )) || { echo "FAIL  expected one sdist in $dir, found ${#sdists[@]}"; exit 1; }
wheel=${wheels[0]} sdist=${sdists[0]}
[[ -f $dir/install.sh ]] || { echo "FAIL  no install.sh in $dir"; exit 1; }

v_wheel=$(python3 "$here/wheel.py" version "$wheel") v_sdist=$(python3 "$here/wheel.py" sdist-version "$sdist")
if [[ -n $v_wheel && $v_wheel == "$v_sdist" ]]; then ok; else fail "the wheel says $v_wheel and the sdist says $v_sdist"; fi

prefix="$work/prefix"
if out=$(bash "$dir/install.sh" "$wheel" --prefix "$prefix" 2>&1); then ok; else fail "install.sh failed: $out"; fi

n=0
for c in $(python3 "$here/wheel.py" scripts "$wheel"); do
  n=$((n + 1))
  if [[ -x $prefix/bin/$c ]]; then ok; else fail "$c wasn't installed as an executable in <prefix>/bin"; continue; fi
  if out=$(cd "$work" && "$prefix/bin/$c" --help 2>&1); then ok; else fail "\`$c --help\` failed when installed: $out"; fi
done
(( n > 0 )) || fail "the wheel has no console commands"

if [[ -f $src/tests/smoke.sh ]]; then
  # Run from an empty folder, so the smoke test can only reach the installed commands.
  mkdir "$work/empty"
  if out=$(cd "$work/empty" && PATH="$prefix/bin:/usr/bin:/bin" bash "$src/tests/smoke.sh" 2>&1); then ok; else fail "tests/smoke.sh failed against the installed commands: $out"; fi
  smoke="tests/smoke.sh passed"
else
  smoke="no tests/smoke.sh, so only the install and --help were checked"
fi

if out=$(bash "$dir/install.sh" "$wheel" --prefix "$prefix" 2>&1) && grep -q '^Replaced' <<<"$out"; then ok; else fail "a second install didn't replace the first: $out"; fi
first=$(python3 "$here/wheel.py" scripts "$wheel" | head -1)
if [[ -n $first ]]; then
  mkdir -p "$work/other/bin" && echo theirs > "$work/other/bin/$first"
  if bash "$dir/install.sh" "$wheel" --prefix "$work/other" >/dev/null 2>&1; then fail "install.sh replaced a file another package installed"; else ok; fi
  if grep -qx theirs "$work/other/bin/$first"; then ok; else fail "a file another package installed was changed"; fi
fi

if [[ -f $dir/README.md ]]; then
  for s in Version About Install Usage; do
    if grep -qx "## $s" "$dir/README.md"; then ok; else fail "README.md has no \"## $s\" section"; fi
  done
else
  fail "no README.md: the release README"
fi

if [[ -f $src/docs/tutorial.md ]]; then
  if cmp -s "$src/docs/tutorial.md" "$dir/tutorial.md"; then ok; else fail "the project has docs/tutorial.md, but the release doesn't ship it (or ships another copy)"; fi
fi

if (( failures > 0 )); then
  echo "$failures of $checks check(s) failed for $(basename "$wheel")"
  exit 1
fi
echo "ok: $(basename "$wheel") installs $n command(s); $smoke; $checks checks passed"
