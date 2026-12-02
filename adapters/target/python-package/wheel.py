#!/usr/bin/env python3
"""Read what the python-package target needs from a wheel or an sdist.
Standard library only.

  wheel.py version <file.whl>          the Version in its METADATA
  wheel.py name <file.whl>             the distribution's Name
  wheel.py requires-python <file.whl>  its Requires-Python, or nothing
  wheel.py scripts <file.whl>          its console commands, one per line
  wheel.py sdist-version <file.tar.gz> the Version in the sdist's PKG-INFO

Exit status: 0 on success, 1 otherwise.
"""

from __future__ import annotations

import configparser
import sys
import tarfile
import zipfile
from email.parser import Parser


def fail(message: str) -> None:
    print(f"error: {message}", file=sys.stderr)
    sys.exit(1)


def dist_info(z: zipfile.ZipFile, name: str) -> str:
    found = [n for n in z.namelist() if n.count("/") == 1 and n.split("/")[0].endswith(".dist-info") and n.endswith("/" + name)]
    if not found:
        return ""
    return z.read(found[0]).decode("utf-8", "replace")


def metadata(path: str):
    try:
        with zipfile.ZipFile(path) as z:
            text = dist_info(z, "METADATA")
    except (OSError, zipfile.BadZipFile) as e:
        fail(f"can't read {path}: {e}")
    if not text:
        fail(f"{path} has no .dist-info/METADATA")
    return Parser().parsestr(text)


def scripts(path: str) -> list[str]:
    with zipfile.ZipFile(path) as z:
        text = dist_info(z, "entry_points.txt")
    if not text:
        return []
    cp = configparser.ConfigParser(delimiters=("=",))
    cp.optionxform = str  # keep the commands' case
    cp.read_string(text)
    return sorted(cp["console_scripts"]) if cp.has_section("console_scripts") else []


def sdist_version(path: str) -> str:
    try:
        with tarfile.open(path) as tar:
            infos = [m for m in tar.getmembers() if m.name.count("/") == 1 and m.name.endswith("/PKG-INFO")]
            if not infos:
                fail(f"{path} has no <top>/PKG-INFO")
            f = tar.extractfile(infos[0])
            text = f.read().decode("utf-8", "replace") if f else ""
    except (OSError, tarfile.TarError) as e:
        fail(f"can't read {path}: {e}")
    return Parser().parsestr(text).get("Version", "")


def main() -> None:
    if len(sys.argv) != 3:
        fail("usage: wheel.py version|name|requires-python|scripts|sdist-version <file>")
    what, path = sys.argv[1:]
    if what == "version":
        print(metadata(path).get("Version", ""))
    elif what == "name":
        print(metadata(path).get("Name", ""))
    elif what == "requires-python":
        print(metadata(path).get("Requires-Python", ""))
    elif what == "scripts":
        print("\n".join(scripts(path)))
    elif what == "sdist-version":
        print(sdist_version(path))
    else:
        fail(f"unknown question: {what}")


if __name__ == "__main__":
    main()
