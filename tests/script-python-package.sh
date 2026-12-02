#!/usr/bin/env bash
# The python-package target: a minimal package's release passes package.verify,
# with its smoke test, and each broken package fails the build or the verify.
#
# The fixture builds with a backend of its own (backend-path, standard library
# only), so the test needs no network. Needs Python 3.11 or later with venv.
# Without it, it skips, except in CI (CI is set), where it fails.
#
# The fixture files below are written with quoted heredocs on purpose: their
# $ signs belong to the generated files, not to this script.
# shellcheck disable=SC2016
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
t="$root/adapters/target/python-package"

if ! python3 -c 'import sys, venv, ensurepip; sys.exit(sys.version_info < (3, 11))' 2>/dev/null; then
  if [[ -n ${CI:-} ]]; then echo "python3 3.11+ with venv not found"; exit 1; fi
  echo "skip: python3 3.11+ with venv not found"
  exit 0
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# The fixture: package hello_py, version 1.2.3, commands hello-py and greet-py.
p="$work/project"
mkdir -p "$p/.project" "$p/hello_py" "$p/tests"
printf 'forge: local\nrepo: hello-py\ntarget: python-package\n' > "$p/.project/config.yml"
cat > "$p/pyproject.toml" <<'END'
[build-system]
requires = []
build-backend = "backend"
backend-path = ["_build"]

[project]
name = "hello-py"
version = "1.2.3"
requires-python = ">=3.11"

[project.scripts]
hello-py = "hello_py:main"
greet-py = "hello_py:greet"
END
cat > "$p/hello_py/__init__.py" <<'END'
import sys
def main():
    if sys.argv[1:] == ["--help"]:
        print("usage: hello-py [name]"); return 0
    print("hello, " + (sys.argv[1] if len(sys.argv) > 1 else "world")); return 0
def greet():
    if sys.argv[1:] == ["--help"]:
        print("usage: greet-py"); return 0
    print("salaam"); return 0
END
# A tiny PEP 517 backend: an sdist of the source, and a wheel of hello_py.
mkdir -p "$p/_build"
cat > "$p/_build/backend.py" <<'END'
import base64, hashlib, io, os, tarfile, tomllib, zipfile
def _meta():
    with open("pyproject.toml", "rb") as f:
        return tomllib.load(f)["project"]
def _norm(name):
    return name.replace("-", "_")
def build_sdist(sdist_directory, config_settings=None):
    m = _meta(); base = f"{_norm(m['name'])}-{m['version']}"
    path = os.path.join(sdist_directory, base + ".tar.gz")
    with tarfile.open(path, "w:gz") as tar:
        for top in ("pyproject.toml", "_build", "hello_py"):
            if os.path.exists(top):
                tar.add(top, arcname=f"{base}/{top}", filter=lambda i: None if "__pycache__" in i.name else i)
        info = f"Metadata-Version: 2.1\nName: {m['name']}\nVersion: {m['version']}\n".encode()
        ti = tarfile.TarInfo(f"{base}/PKG-INFO"); ti.size = len(info)
        tar.addfile(ti, io.BytesIO(info))
    return base + ".tar.gz"
def build_wheel(wheel_directory, config_settings=None, metadata_directory=None):
    m = _meta(); name = _norm(m["name"]); di = f"{name}-{m['version']}.dist-info"
    files = {}
    for f in sorted(os.listdir("hello_py")):
        if f.endswith(".py"):
            files[f"hello_py/{f}"] = open(f"hello_py/{f}", "rb").read()
    files[f"{di}/METADATA"] = (f"Metadata-Version: 2.1\nName: {m['name']}\nVersion: {m['version']}\n"
                              f"Requires-Python: {m.get('requires-python', '')}\n").encode()
    files[f"{di}/WHEEL"] = b"Wheel-Version: 1.0\nGenerator: fixture\nRoot-Is-Purelib: true\nTag: py3-none-any\n"
    eps = "".join(f"{k} = {v}\n" for k, v in m.get("scripts", {}).items())
    files[f"{di}/entry_points.txt"] = f"[console_scripts]\n{eps}".encode()
    record = []
    for n, data in files.items():
        digest = base64.urlsafe_b64encode(hashlib.sha256(data).digest()).rstrip(b"=").decode()
        record.append(f"{n},sha256={digest},{len(data)}")
    record.append(f"{di}/RECORD,,")
    files[f"{di}/RECORD"] = ("\n".join(record) + "\n").encode()
    whl = f"{name}-{m['version']}-py3-none-any.whl"
    with zipfile.ZipFile(os.path.join(wheel_directory, whl), "w") as z:
        for n, data in files.items():
            z.writestr(n, data)
    return whl
END
printf 'MIT\n' > "$p/LICENSE"
printf '# hello-py\n\nSays hello, in Python.\n' > "$p/README.md"
printf '#!/usr/bin/env bash\nset -e\n[ "$(hello-py you)" = "hello, you" ]\n[ "$(greet-py)" = salaam ]\n' > "$p/tests/smoke.sh"

# A good build: wheel, sdist, README and install.sh; verify passes with the smoke test.
out=$("$t/build.sh" v1.2.3 "$work/out" "$p" https://example.com/r/v1.2.3)
for f in hello_py-1.2.3-py3-none-any.whl hello_py-1.2.3.tar.gz README.md install.sh; do
  grep -qx "$work/out/$f" <<<"$out" || { echo "build didn't print $f:"; echo "$out"; exit 1; }
done
res=$("$t/verify.sh" "$work/out" "$p") || { echo "verify failed on a good build: $res"; exit 1; }
grep -q 'installs 2 command(s); tests/smoke.sh passed' <<<"$res" || { echo "unexpected verify output: $res"; exit 1; }

# The release README: four sections, Usage from the installed commands' --help.
readme="$work/out/README.md"
for h in '# hello-py v1.2.3' '## Version' '## About' '## Install' '## Usage' 'Says hello, in Python.' '$ hello-py --help' 'usage: hello-py [name]' '$ greet-py --help'; do
  grep -qxF -- "$h" "$readme" || { echo "the release README lacks: $h"; cat "$readme"; exit 1; }
done
grep -qF 'You need Python >=3.11. Download `hello_py-1.2.3-py3-none-any.whl` and `install.sh` from https://example.com/r/v1.2.3' "$readme" \
  || { echo "Install doesn't name the wheel, the Python and the URL"; cat "$readme"; exit 1; }

# The wheel is built from the sdist: a file the sdist leaves out breaks the wheel.
cp -R "$p" "$work/leaky"
sed -i.bak 's/for top in ("pyproject.toml", "_build", "hello_py")/for top in ("pyproject.toml", "_build")/' "$work/leaky/_build/backend.py"
if res=$("$t/build.sh" v1.2.3 "$work/out2" "$work/leaky" 2>&1); then echo "build accepted an sdist without the package"; exit 1; fi
grep -q "the build backend's build_wheel failed" <<<"$res" || { echo "unexpected build output: $res"; exit 1; }

# The package's version must be the tag's.
if res=$("$t/build.sh" v1.2.4 "$work/out3" "$p" 2>&1); then echo "build accepted a version that isn't the tag's"; exit 1; fi
grep -q "the package's version is 1.2.3, but the tag is v1.2.4" <<<"$res" || { echo "unexpected build output: $res"; exit 1; }

# A broken backend stops the build, with its output.
cp -R "$p" "$work/broken"
printf 'raise RuntimeError("backend exploded")\n' >> "$work/broken/_build/backend.py"
if res=$("$t/build.sh" v1.2.3 "$work/out4" "$work/broken" 2>&1); then echo "build accepted a broken backend"; exit 1; fi
grep -q "backend exploded" <<<"$res" || { echo "the backend's error wasn't shown: $res"; exit 1; }

# No pyproject.toml, no console commands, or a command whose --help fails: no build.
cp -R "$p" "$work/nopy" && rm "$work/nopy/pyproject.toml"
if res=$("$t/build.sh" v1.2.3 "$work/out5" "$work/nopy" 2>&1); then echo "build accepted a project without pyproject.toml"; exit 1; fi
grep -q "pyproject.toml not found" <<<"$res" || { echo "unexpected build output: $res"; exit 1; }
cp -R "$p" "$work/noscripts"
sed -i.bak '/^\[project.scripts\]/,$d' "$work/noscripts/pyproject.toml"
if res=$("$t/build.sh" v1.2.3 "$work/out6" "$work/noscripts" 2>&1); then echo "build accepted a package without commands"; exit 1; fi
grep -q "has no console commands" <<<"$res" || { echo "unexpected build output: $res"; exit 1; }
cp -R "$p" "$work/nohelp"
sed -i.bak 's/print("usage: greet-py"); return 0/return 3/' "$work/nohelp/hello_py/__init__.py"
if "$t/build.sh" v1.2.3 "$work/out7" "$work/nohelp" >/dev/null 2>&1; then echo "build accepted a command whose --help fails"; exit 1; fi

# A failing smoke test fails verify.
cp -R "$p" "$work/smoky"
printf '#!/usr/bin/env bash\n[ "$(greet-py)" = hello ]\n' > "$work/smoky/tests/smoke.sh"
if res=$("$t/verify.sh" "$work/out" "$work/smoky" 2>&1); then echo "verify accepted a failing smoke test"; exit 1; fi
grep -q 'tests/smoke.sh failed against the installed commands' <<<"$res" || { echo "unexpected verify output: $res"; exit 1; }

# install.sh: a re-install replaces the first, drops a command the new version
# no longer has, and never replaces a file it didn't install.
pfx="$work/pfx"
bash "$work/out/install.sh" "$work/out/hello_py-1.2.3-py3-none-any.whl" --prefix "$pfx" >/dev/null
[[ $("$pfx/bin/hello-py" there) == "hello, there" ]] || { echo "the installed command doesn't run"; exit 1; }
cp -R "$p" "$work/v2"
sed -i.bak -e 's/^version = "1.2.3"/version = "1.3.0"/' -e '/^greet-py = /d' "$work/v2/pyproject.toml"
"$t/build.sh" v1.3.0 "$work/out8" "$work/v2" >/dev/null
res=$(bash "$work/out8/install.sh" "$work/out8/hello_py-1.3.0-py3-none-any.whl" --prefix "$pfx")
grep -q '^Replaced hello_py 1.2.3 with 1.3.0' <<<"$res" || { echo "unexpected install output: $res"; exit 1; }
[[ ! -e $pfx/bin/greet-py && -x $pfx/bin/hello-py ]] || { echo "a re-install kept a command the new version doesn't have"; exit 1; }
(( $(find "$pfx/share/hello_py" -maxdepth 1 -name 'env.*' | wc -l) == 1 )) || { echo "the old environment was left behind"; exit 1; }
mkdir -p "$work/other/bin" && echo theirs > "$work/other/bin/hello-py"
if bash "$work/out/install.sh" "$work/out/hello_py-1.2.3-py3-none-any.whl" --prefix "$work/other" >/dev/null 2>&1; then echo "install.sh replaced another package's file"; exit 1; fi
grep -qx theirs "$work/other/bin/hello-py" || { echo "another package's file was changed"; exit 1; }

# A tutorial is shipped, and verify checks the copy.
mkdir -p "$p/docs" && printf '# Tutorial\n' > "$p/docs/tutorial.md"
"$t/build.sh" v1.2.3 "$work/out9" "$p" >/dev/null
"$t/verify.sh" "$work/out9" "$p" >/dev/null || { echo "verify failed with a tutorial"; exit 1; }
grep -qF '`tutorial.md`, with this release' "$work/out9/README.md" || { echo "the README doesn't point at the tutorial"; exit 1; }
printf '# Changed\n' > "$p/docs/tutorial.md"
if "$t/verify.sh" "$work/out9" "$p" >/dev/null 2>&1; then echo "verify accepted a stale tutorial"; exit 1; fi

echo "ok"
