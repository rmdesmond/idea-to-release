# Target adapter: python-package

Packages and installs a Python project's command-line tools: a wheel and an sdist, built through the project's own build backend (PEP 517). The wheel installs with the shipped `install.sh`, into a virtual environment of its own, with its commands linked into a `bin` folder on the user's `PATH`. It also installs with `pip` or `pipx`. Use it for Python tools with console commands (`[project.scripts]`). Publishing to PyPI isn't part of it: that would be a channel of its own (decision 0013).

Skills call the verbs by name. The commands live in `adapters/target/python-package/`. Every Target verb in `conventions.md` §2 has a section here, and `scripts/check-adapters.sh` checks it.

## What's shipped

The release's files, each attached to the release:

```
<name>-<version>-<tags>.whl   the wheel, built from the sdist
<name>-<version>.tar.gz       the sdist
README.md                     the release README (decision 0023), not the project's own
install.sh                    installs the wheel's commands (below)
tutorial.md                   if the project has docs/tutorial.md (decision 0020)
```

`<name>` and `<version>` are the package's own, as its build backend writes them: `local_repo_ui-0.1.0-py3-none-any.whl` for the tag `v0.1.0`.

`install.sh <wheel> [--prefix DIR]` makes a virtual environment in `DIR/share/<name>/`, installs the wheel into it with `pip`, and links the wheel's console commands into `DIR/bin` (`~/.local` by default). It keeps a record of what it installed, so a re-run replaces an earlier install and drops a command the new version no longer has. It never replaces a file it didn't install.

## What the project provides

- **`pyproject.toml`** with a `[build-system]` table naming its build backend and what that needs (`hatchling`, `setuptools`, `flit_core`, or one in the repository with `backend-path`), and the version, in step with the tag through `release.version_files` (conventions §12).
- **Console commands** in `[project.scripts]`, each with a `--help` option that exits 0. The release README's Usage section is their output.
- **A summary,** for the release README's About section: the plan's first paragraph, or the README's.
- **Optionally, `docs/tutorial.md`:** the project's tutorial, written by write-tutorial. It's shipped as it is.
- **Optionally, `tests/smoke.sh`:** a short test of the *installed* commands. `package.verify` runs it from an empty folder, with the installed commands first on `PATH`, so it can't reach the repository's own code. It should exit 0 when they work.

## Prerequisites

- Python 3.11 or later as `python3`, with `venv` and `ensurepip` (on Debian and Ubuntu: the `python3-venv` package). Nothing else to install: `pep517.py` is a build frontend of the standard library only.
- Network access, if the build backend isn't installed yet, or the package has dependencies: `pip` fetches them.
- bash 3.2 or later, and `git`, to take a clean copy of the tagged commit.

---

## Target

### package.build

- **Tier:** write (local files only)
- **Inputs:** version (`v<major>.<minor>.<patch>`), the tag it was cut from, and the release's page, for the README
- **Check existing state:** none needed. Building is cheap, so build again, and only `package.verify`'s result counts.
- **Command:** build from a clean copy of the tag, never from the working tree:
  ```sh
  src=$(mktemp -d); git archive <tag> | tar -x -C "$src"
  <skill-set>/adapters/target/python-package/build.sh <version> <out> "$src" <release-url>
  ```
  It runs `pep517.py`, which:
  1. makes a throw-away virtual environment and installs the backend's requirements into it
  2. builds the sdist from the source
  3. builds the wheel from the sdist, so a file the sdist leaves out shows up as a broken wheel, as `python -m build` does

  Then it checks that the wheel and the sdist carry the tag's version, and that the wheel has console commands. It writes the release README with `describe.sh readme`: Version, About, Install (`install.describe`) and Usage (`usage.describe`).
  `<skill-set>` is where the idea-to-release files are: `../idea-to-release/` from an installed skill (conventions §3).
- **Output:** the release's files, one path per line, as listed under *What's shipped*. `release.draft` attaches them all.
- **Errors:**
  - no `.project/config.yml`, no `pyproject.toml`, or Python older than 3.11
  - the build backend fails, with its output
  - the package's version isn't the tag's: `release.version_files` is missing the version file, or it wasn't updated
  - no console commands, or a command whose `--help` fails
  - no summary for About

### package.verify

- **Tier:** read (works in a temporary folder)
- **Inputs:** the folder `package.build` wrote, and the clean copy of the tag (for `tests/smoke.sh` and `docs/tutorial.md`)
- **Check existing state:** not applicable.
- **Command:**
  ```sh
  <skill-set>/adapters/target/python-package/verify.sh <out> "$src"
  ```
  It installs the wheel with `install.sh` into a throw-away prefix and checks:
  - one wheel and one sdist, with the same version
  - every console command is installed and executable, and its `--help` exits 0
  - `tests/smoke.sh` passes, if the project has one
  - a second install replaces the first
  - a file another package installed is never replaced
  - the release ships the project's `docs/tutorial.md` unchanged, if it has one
  - `README.md` has the Version, About, Install and Usage sections
- **Output:** `ok: … installs N command(s); …; M checks passed`, or one `FAIL` line per problem and exit 1. A failure is a release gate: don't draft or publish.

### package.publish

- **Tier:** admin
- **Inputs:** the release's files, and the release
- **Check existing state:** not applicable.
- **Command:** none. The files are published with the forge release: `release.draft` attaches them, and `release.publish` makes them public. Uploading to PyPI isn't part of this target.
- **Output:** "published with the forge release".

### install.describe

- **Tier:** read
- **Inputs:** the tag (`v0.1.0`), the release URL and the wheel
- **Command:**
  ```sh
  <skill-set>/adapters/target/python-package/describe.sh install <tag> <url> <wheel>
  ```
  It prints the Python version the wheel needs (its `Requires-Python`), where to download the wheel and `install.sh`, how to run `install.sh` with or without `--prefix`, and the `pip` and `pipx` alternatives.
- **Output:** the Markdown, for the release notes and the release README.

### usage.describe

- **Tier:** read
- **Inputs:** the wheel, and the clean copy of the tag
- **Command:**
  ```sh
  <skill-set>/adapters/target/python-package/describe.sh usage <wheel> "$src"
  ```
  It installs the wheel into a throw-away prefix, runs each console command with `--help`, and prints the real output, one section per command, plus a pointer to `tutorial.md` if the project has one.
- **Output:** the Markdown, for the release README's Usage section. A command whose `--help` fails is an error.
