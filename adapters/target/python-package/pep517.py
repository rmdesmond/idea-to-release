#!/usr/bin/env python3
"""A minimal PEP 517 build frontend, standard library only (Python 3.11 or later).

Builds a project's sdist, then its wheel from that sdist (as `python -m build`
does, so a file missing from the sdist shows up as a broken wheel), with the
project's own build backend, in a throw-away virtual environment.

Usage: pep517.py <source-root> <out-dir>
Prints the sdist's path, then the wheel's. Exit status: 0 on success, 1 otherwise.
"""

from __future__ import annotations

import json
import os
import subprocess
import sys
import tarfile
import tempfile
import tomllib
import venv
from pathlib import Path

# Run inside the build environment: call one backend hook, print its result as JSON.
HOOK = r"""
import importlib, json, os, sys
backend_name, backend_path, hook, args = sys.argv[1], json.loads(sys.argv[2]), sys.argv[3], json.loads(sys.argv[4])
sys.path[:0] = backend_path
mod, _, obj = backend_name.partition(":")
backend = importlib.import_module(mod)
for part in filter(None, obj.split(".")):
    backend = getattr(backend, part)
fn = getattr(backend, hook, None)
if fn is None:
    result = [] if hook.startswith("get_requires") else None
else:
    result = fn(*args)
print("\n@@RESULT@@" + json.dumps(result))
"""


def fail(message: str) -> None:
    print(f"error: {message}", file=sys.stderr)
    sys.exit(1)


def build_system(src: Path) -> tuple[list[str], str, list[str]]:
    try:
        data = tomllib.loads((src / "pyproject.toml").read_text())
    except FileNotFoundError:
        fail(f"{src}/pyproject.toml not found")
    except tomllib.TOMLDecodeError as e:
        fail(f"{src}/pyproject.toml isn't valid TOML: {e}")
    bs = data.get("build-system", {})
    requires = bs.get("requires", ["setuptools>=40.8.0"])
    backend = bs.get("build-backend", "setuptools.build_meta:__legacy__")
    paths = [str((src / p).resolve()) for p in bs.get("backend-path", [])]
    return requires, backend, paths


class Env:
    def __init__(self, root: Path) -> None:
        venv.create(root, with_pip=False, clear=True)  # pip only if something needs installing
        self.python = root / ("Scripts/python.exe" if os.name == "nt" else "bin/python")
        self.has_pip = False

    def install(self, requires: list[str]) -> None:
        if not requires:
            return
        if not self.has_pip:
            r = subprocess.run([str(self.python), "-m", "ensurepip", "--default-pip"], capture_output=True, text=True)
            if r.returncode != 0:
                fail(f"couldn't add pip to the build environment:\n{r.stdout}{r.stderr}")
            self.has_pip = True
        cmd = [str(self.python), "-m", "pip", "install", "--quiet", "--disable-pip-version-check", *requires]
        r = subprocess.run(cmd, capture_output=True, text=True)
        if r.returncode != 0:
            fail(f"couldn't install the build requirements {requires}:\n{r.stdout}{r.stderr}")

    def hook(self, cwd: Path, backend: str, paths: list[str], name: str, *args: object):
        cmd = [str(self.python), "-c", HOOK, backend, json.dumps(paths), name, json.dumps(list(args))]
        r = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True)
        out = r.stdout.rpartition("\n@@RESULT@@")
        if r.returncode != 0 or not out[1]:
            fail(f"the build backend's {name} failed:\n{r.stdout}{r.stderr}")
        return json.loads(out[2])


def main() -> None:
    if len(sys.argv) != 3:
        fail("usage: pep517.py <source-root> <out-dir>")
    src, out = Path(sys.argv[1]).resolve(), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    out = out.resolve()
    requires, backend, paths = build_system(src)
    with tempfile.TemporaryDirectory() as tmp:
        env = Env(Path(tmp) / "env")
        env.install(requires)
        env.install(env.hook(src, backend, paths, "get_requires_for_build_sdist", {}))
        sdist = out / env.hook(src, backend, paths, "build_sdist", str(out), {})
        # The wheel is built from the sdist, not the source tree.
        unpacked = Path(tmp) / "sdist"
        with tarfile.open(sdist) as tar:
            tar.extractall(unpacked, filter="data")
        tops = [p for p in unpacked.iterdir() if p.is_dir()]
        if len(tops) != 1:
            fail(f"{sdist.name} should hold one top folder")
        top = tops[0]
        _, backend2, paths2 = build_system(top)
        env.install(env.hook(top, backend2, paths2, "get_requires_for_build_wheel", {}))
        wheel = out / env.hook(top, backend2, paths2, "build_wheel", str(out), {}, None)
    print(sdist)
    print(wheel)


if __name__ == "__main__":
    main()
