#!/usr/bin/env bash
# package.build for the python-package target: build a project's sdist, then
# its wheel from that sdist, through the project's own PEP 517 build backend.
#
# Writes to <out-dir>, and prints each file's path, one per line:
#   <name>-<version>-<tags>.whl  the wheel
#   <name>-<version>.tar.gz      the sdist
#   README.md                    the release README (decision 0023)
#   install.sh                   installs the wheel's commands (see install.sh)
#   tutorial.md                  if the project has docs/tutorial.md (decision 0020)
#
# Usage: build.sh <version> <out-dir> [source-root] [release-url]
#   version      e.g. v0.1.0
#   out-dir      where the files are written (created if missing)
#   source-root  a clean copy of the tagged commit (default: the current directory)
#   release-url  the release's page, for the README (default: a placeholder)
# Exit status: 0 on success, 1 otherwise.

set -euo pipefail

[[ $# -ge 2 ]] || { echo "usage: build.sh <version> <out-dir> [source-root] [release-url]" >&2; exit 1; }
version=$1 out=$2 src="${3:-.}" url="${4:-the release page}"
here="$(cd "$(dirname "$0")" && pwd)"

[[ $version =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "error: version must look like v1.2.3, got: $version" >&2; exit 1; }
[[ -f $src/.project/config.yml ]] || { echo "error: $src/.project/config.yml not found" >&2; exit 1; }
[[ -f $src/pyproject.toml ]] || { echo "error: $src/pyproject.toml not found: a python-package project builds through it" >&2; exit 1; }
python3 -c 'import sys; sys.exit(sys.version_info < (3, 11))' 2>/dev/null \
  || { echo "error: package.build needs Python 3.11 or later as python3" >&2; exit 1; }
src="$(cd "$src" && pwd)"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
python3 "$here/pep517.py" "$src" "$work/dist" > "$work/built" || exit 1
sdist=$(sed -n 1p "$work/built") wheel=$(sed -n 2p "$work/built")

# The package must say the version the tag does: release.version_files keeps them in step.
want=${version#v}
got=$(python3 "$here/wheel.py" version "$wheel")
[[ $got == "$want" ]] || { echo "error: the package's version is $got, but the tag is $version: is the version file in .project/config.yml's release.version_files, and updated?" >&2; exit 1; }
got=$(python3 "$here/wheel.py" sdist-version "$sdist")
[[ $got == "$want" ]] || { echo "error: the sdist's version is $got, but the tag is $version" >&2; exit 1; }
[[ -n $(python3 "$here/wheel.py" scripts "$wheel") ]] || { echo "error: $(basename "$wheel") has no console commands ([project.scripts] in pyproject.toml)" >&2; exit 1; }

mkdir -p "$out"
out="$(cd "$out" && pwd)"
cp "$wheel" "$sdist" "$out/"
wheel="$out/$(basename "$wheel")" sdist="$out/$(basename "$sdist")"
bash "$here/describe.sh" readme "$version" "$url" "$wheel" "$src" > "$work/README.md"
cp "$work/README.md" "$out/README.md"
cp "$here/install.sh" "$out/install.sh"
chmod +x "$out/install.sh"
files=("$wheel" "$sdist" "$out/README.md" "$out/install.sh")
if [[ -f $src/docs/tutorial.md ]]; then cp "$src/docs/tutorial.md" "$out/tutorial.md"; files+=("$out/tutorial.md"); fi
printf '%s\n' "${files[@]}"
