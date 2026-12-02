#!/usr/bin/env bash
# install.describe, usage.describe and the release README for the
# python-package target.
#
#   describe.sh install <tag> <url> <wheel>
#       The install instructions, as Markdown.
#   describe.sh usage <wheel> [source-root]
#       How to use each console command: the real output of `<command> --help`,
#       from the wheel installed in a throw-away prefix.
#   describe.sh readme <tag> <url> <wheel> [source-root]
#       The release README (decision 0023): a title and four sections,
#       Version, About (the plan's summary), Install and Usage.
#
# source-root is a clean copy of the tagged commit (default: the current
# directory). <url> is the release's page.
# Exit status: 0 on success, 1 otherwise.

# The Markdown it prints uses backticks for code, inside single quotes on purpose.
# shellcheck disable=SC2016
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
usage() { echo "usage: describe.sh install <tag> <url> <wheel> | usage <wheel> [source-root] | readme <tag> <url> <wheel> [source-root]" >&2; exit 1; }

repo_name() {
  local n
  n=$(sed -n 's/^repo:[[:space:]]*//p' "$1/.project/config.yml" 2>/dev/null | head -1)
  [[ $n =~ ^[A-Za-z0-9._-]+$ ]] || { echo "error: no usable repo name in $1/.project/config.yml" >&2; exit 1; }
  printf '%s\n' "$n"
}

# The first paragraph of the plan's summary: after its title and Status line.
# Falls back to the README's first paragraph after its title.
about() {
  local src=$1 text=""
  if [[ -f $src/docs/plan/PLAN.md ]]; then
    text=$(awk '
      NR == 1 && /^# / { next }
      started && NF == 0 { exit }
      !started && (NF == 0 || /^Status:/) { next }
      !started && /^#/ { exit }
      { started = 1; print }
    ' "$src/docs/plan/PLAN.md")
  fi
  if [[ -z $text && -f $src/README.md ]]; then
    text=$(awk '
      !seen && /^# / { seen = 1; next }
      !seen { next }
      started && NF == 0 { exit }
      !started && (NF == 0 || /^[#>]/) { next }
      { started = 1; print }
    ' "$src/README.md")
  fi
  [[ -n $text ]] || { echo "error: no summary to use for About: docs/plan/PLAN.md and README.md have none" >&2; exit 1; }
  printf '%s\n' "$text"
}

describe_install() {
  local tag=$1 url=$2 wheel=$3 w needs
  w=$(basename "$wheel")
  needs=$(python3 "$here/wheel.py" requires-python "$wheel")
  cat <<END
You need Python${needs:+ $needs}. Download \`$w\` and \`install.sh\` from $url, then:

    bash install.sh $w                      # commands go in ~/.local/bin
    bash install.sh $w --prefix /usr/local  # or anywhere else: <prefix>/bin

\`install.sh\` gives the package a virtual environment of its own, under \`<prefix>/share/\`, and links its commands into \`<prefix>/bin\`. Re-running replaces an earlier install. A file of the same name that this package didn't install is never replaced. If \`<prefix>/bin\` isn't on your \`PATH\`, the script says how to add it.

Or install the wheel with any Python installer, into an environment of your choice:

    python3 -m pip install $w
    pipx install $w
END
}

describe_usage() {
  local wheel=$1 src=$2 work c out n=0
  work=$(mktemp -d)
  # shellcheck disable=SC2064  # expand $work now
  trap "rm -rf '$work'" RETURN
  if ! out=$(bash "$here/install.sh" "$wheel" --prefix "$work/prefix" 2>&1); then
    echo "error: couldn't install $(basename "$wheel") to run its commands: $out" >&2; return 1
  fi
  for c in $(python3 "$here/wheel.py" scripts "$wheel"); do
    n=$((n + 1))
    if ! out=$(cd "$work" && PATH="$work/prefix/bin:$PATH" "$c" --help 2>&1); then
      echo "error: \`$c --help\` failed: $out" >&2; return 1
    fi
    (( n > 1 )) && echo
    printf '### %s\n\n```\n$ %s --help\n%s\n```\n' "$c" "$c" "$out"
  done
  (( n > 0 )) || { echo "error: $(basename "$wheel") has no console commands" >&2; return 1; }
  if [[ -f $src/docs/tutorial.md ]]; then
    printf '\nA worked example, from installing to everyday use: `tutorial.md`, with this release.\n'
  fi
}

mode=${1:-}
case $mode in
  install)
    [[ $# -eq 4 ]] || usage
    describe_install "$2" "$3" "$4"
    ;;
  usage)
    [[ $# -ge 2 ]] || usage
    describe_usage "$2" "${3:-.}"
    ;;
  readme)
    [[ $# -ge 4 ]] || usage
    tag=$2 url=$3 wheel=$4 src="${5:-.}"
    repo=$(repo_name "$src")
    a=$(about "$src"); i=$(describe_install "$tag" "$url" "$wheel"); u=$(describe_usage "$wheel" "$src")
    printf '# %s %s\n\n## Version\n\n%s %s, released %s. Release notes: %s\n\n## About\n\n%s\n\n## Install\n\n%s\n\n## Usage\n\n%s\n' \
      "$repo" "$tag" "$repo" "$tag" "$(date -u +%Y-%m-%d)" "$url" "$a" "$i" "$u"
    ;;
  *) usage ;;
esac
