# Plan: idea-to-release

Status: accepted 2026-12-02

idea-to-release is a set of agent skills that take a software project from a rough idea to a tagged release, with a person confirming the steps that matter. Each task keeps a permanent ID from the plan through its issue and change request to the notes of the release that shipped it. It's for developers working with a coding agent (built and tested with Claude Code).

## Scope

In (first release, v0.1.0):
- The seven skills: `idea-to-plan`, `repo-bootstrap`, `plan-to-issues`, `work-issue`, `ci-setup`, `repo-governance`, `cut-release`
- `conventions.md`, and the GitHub forge and tracker adapters with every verb the skills use implemented
- Target adapters, which package and install what a project ships: `agent-skills` (this repository) and `shell-cli` (decision 0013)
- This repository's own checks: `scripts/check-adapters.sh`, `scripts/check-plan.sh` and `tests/run.sh`
- Installation instructions, and an install script that puts the skills where each Agent Skills tool looks for them
- This repository built and released with its own skills, ending in tag `v0.1.0`

In (v0.2.0, M6):
- The skills as a Claude Code plugin, `i2r`, installed from this repository (decision 0019)
- No stored ledger: the trail from task to release is read from the plan, the issues, the change requests and the tags (decision 0018)
- The fix for the stale `blocked` labels found end to end
- An eighth skill, `write-tutorial`: an optional tutorial for a project, from real runs, shipped with its releases (decision 0020)

In (v0.3.0, M7):
- Three gates, each a skill: `idea-to-plan` ends in a private repository holding the plan, `accept-the-plan` readies the forge (setup, CI with placeholders, branch rules, issues) and marks the plan accepted, and `work-the-plan` works the accepted plan task by task to its releases (decisions 0021 and 0022)
- Six skills: `idea-to-plan`, `accept-the-plan`, `work-the-plan`, `work-issue`, `write-tutorial` and `cut-release`. `repo-bootstrap`, `ci-setup`, `repo-governance` and `plan-to-issues` are folded into `accept-the-plan`
- A README in every release archive: version, about, install and usage (decision 0023)
- This repository's README cleaned of leftovers from early planning

In (v0.4.0, M8):
- A third target adapter, `cmake-binary`, for compiled command-line tools built with CMake, written for the `shajarah-tayyibah` project (#143)

In (v0.5.0, M9):
- On-demand CI for private repositories, where GitHub Actions minutes are limited: a change request runs the pipeline only when it carries the `ci:full` label, or when it's a release change request. Release tags always run it, and merges to the default branch never do. The rest of the time, work-issue's local runs are the check (decision 0026)
- `idea-to-plan` asks whether a project's repository will stay private. Only then does it ask about the CI mode, proposing on-demand. A repository that goes public keeps CI on every change, because Actions minutes on standard runners are free for public repositories
- `accept-the-plan` puts `ci:full` on the last task of each release milestone. This repository stays public, with CI on every change

Out (first release):
- Adapters for other forges or trackers (GitLab, Jira, Linear). The design allows them; none are built yet
- Testing on agents other than Claude Code (the install script knows their skill folders, but only Claude Code is tested)
- Targets other than `agent-skills` and `shell-cli` (macOS apps, Homebrew, packages, plugins): the design allows them; none are built yet
- Projects spread across several repositories
- Anything outside the agent: no separate CLI, app or hosted service

Out (v0.2.0):
- Packaging projects other than this one with the `agent-skills` target. It packages this repository only, and won't be generalised

Out (v0.3.0):
- A usage record of each skill run (which skill, the prompts, the questions and answers): considered and dropped, because the plan gate checks that what was asked for is what was understood, and the plan → issues → change requests → releases trail already records the rest
- Working several issues at once: `work-the-plan` works one task at a time and stops at each change request for the maintainer's merge

Out (v0.5.0):
- On-demand CI for forges other than GitHub. The conventions define the mode in neutral terms, and only the GitHub adapter renders it
- Choosing stages per label (`ci:lint`, say): the label runs the whole pipeline or nothing
- Reporting local runs to the forge as check results: the branch rules accept only checks from GitHub Actions, so local results go in the change request's body
- A git hook for local checks: work-issue runs them before each push, so no clone needs extra setup

In (v0.6.0, M10):
- A `local` forge adapter for a project with no hosting service: the repository is plain git on one machine, with no remote. Change requests are records in the tracker store, the maintainer merges them with the adapter's `merge.sh`, and git hooks guard the default branch
- A `local` tracker adapter: issues, labels, milestones, change requests and releases in a store outside the repository, a git repository of its own, found through `tracker_path` in the config (default `../<repo>-tracker`)
- The skills work from idea to release on a project with the local forge and tracker

In (v0.7.0, M11):
- A fourth target adapter, `python-package`, for Python command-line tools shipped as a wheel and an sdist, built through the project's own PEP 517 build backend with nothing but Python. It was written for the `local-repo-ui` project (#195)

Out (v0.6.0):
- Mixing a local adapter with a hosted one (the `github` forge with the `local` tracker, say)
- A remote for the local forge, even as a backup. The tracker store, being a git repository, can be backed up on its own
- Several people, or several machines, sharing one tracker store
- A web view or server for the store

See decisions 0007, 0013, 0018, 0019, 0021, 0022, 0023, 0024, 0026 and 0027.

## Constraints

- Skills are Markdown (`SKILL.md` in the Agent Skills format) with no runtime code of their own.
- Scripts use bash and standard tools only (`awk`, `sed`, `grep`), and work with both the BSD (macOS) and GNU (Linux) versions. No Python or Node dependency.
- Requires `git`, and `gh` 2.40 or later signed in with the `repo` scope. `ci-setup` also needs the `workflow` scope.
- The `local` forge and tracker need only `git` and the standard tools above: no `gh` and no network. Their store files are plain text that BSD `awk` can read, and their forge-specific sources (licence texts, owner name, `.gitignore`) come from the skill set or from git (decision 0027).
- This repository is public since 2026-11-26 (decision 0025, superseding 0016). It was private until then, from 2026-11-21 on GitHub Pro, which enforces branch rules on private repositories. Before that, `repo-governance` was tested on a public scratch repository, and this repository used the "enforced by procedure" fallback (decision 0012) until T-030 applied the rules.
- There is one maintainer. A required review can't be satisfied by the author, so the review rule is settled in T-018 before governance is applied.
- No deadline.

## Assumptions

None. Every choice above was confirmed during planning.

## Release target

Target: `agent-skills` - an archive of the skills, conventions and adapters, with an `install.sh` that puts them where each agent looks (decisions 0013 and 0014)

## Verification strategy

CI: always

Test levels:
- Format checks on the conventions' artefacts (adapters, plan)
- Fixture tests for each check script: valid files must pass, and invalid files must fail with a stated message
- End-to-end runs of the skills on scratch repositories, one at the end of each milestone from M2. These need GitHub credentials and a person to confirm admin steps, so they're plan tasks, not pipeline stages.

| Stage | Enabled | Reason |
|---|---|---|
| lint | yes | `scripts/check-adapters.sh` and `scripts/check-plan.sh` (the ledger check from T-008 was removed in T-034) |
| build | no | Markdown and shell scripts; nothing to compile |
| unit | yes | `tests/run.sh`: fixture tests for the check scripts |
| integration | no | End-to-end runs need GitHub credentials and a person to confirm admin steps; they're plan tasks (T-010, T-014, T-021, T-026), not automated |

Extra stages:

| Stage | Runs on | Mode | What it does |
|---|---|---|---|
| shellcheck | change_request | advisory | `shellcheck` on `scripts/`, `tests/` and the adapters' helper scripts |

## M1: Foundations

The conventions, `repo-bootstrap` and `idea-to-plan` exist, and this plan was written with `idea-to-plan`.

### T-001: Draft the shared conventions and README
Depends on: none
Done when:
- [x] `conventions.md` defines the vocabulary, neutral verbs, repository layout, config, plan, ledger, decision records, labels, issues, branches and commits, pipeline stages, releases, safety tiers and fallbacks
- [x] `README.md` describes the skill set, its design principles and the roadmap

### T-002: Add repo-bootstrap and its GitHub adapter verbs
Depends on: T-001
Issue: #1
Done when:
- [x] The forge and tracker adapters have a section for every verb, with `repo.describe`, `repo.create`, `repo.configure`, `cr.open` and `label.ensure` implemented
- [x] `skills/repo-bootstrap/SKILL.md` supports create and adopt modes, a dry run before admin actions, and re-runs that report no changes
- [x] `scripts/check-adapters.sh` checks verb coverage, and fails on a missing, empty or unknown verb section
- [x] Tested on a scratch repository (create mode and a re-run), then run on this repository in adopt mode
- [x] Decision record 0001 explains building the skills by hand before they can run on themselves

### T-003: Update the README licence section
Depends on: T-002
Issue: #4
Done when:
- [x] The README Licence section says MIT and links to `LICENSE` and decision 0002

### T-004: Reorder the roadmap
Depends on: T-001
Issue: #6
Done when:
- [x] The README roadmap puts `idea-to-plan` before `plan-to-issues`, and `repo-governance` after `ci-setup`
- [x] The README stage table matches, and says that labels come from `repo-bootstrap`
- [x] Decision record 0005 gives the reasons

### T-005: Add idea-to-plan and the plan format check
Depends on: T-001
Issue: #8
Done when:
- [x] `skills/idea-to-plan/SKILL.md` supports new and revise modes, never renumbers or reuses IDs, and records assumptions instead of inventing them
- [x] `scripts/check-plan.sh` validates a plan against conventions §5
- [x] `tests/run.sh` runs valid and invalid plan fixtures, and every invalid one fails with its stated message
- [x] Conventions §5 allows `Issue: #N` on a task (decision 0006), and the tracker adapter implements `issue.list`
- [x] Tested on a scratch project: a new plan, then a revision that drops one task and adds another

### T-006: Write the project plan with idea-to-plan
Depends on: T-005
Issue: #10
Done when:
- [x] `docs/plan/PLAN.md` covers the roadmap to v0.1.0, with completed work linked to its issues
- [x] `scripts/check-plan.sh` passes on it
- [x] The pipeline block of `.project/config.yml` matches the verification strategy
- [x] Decision record 0007 records the first release's scope

## M2: Plan to issues

`plan-to-issues` has turned this plan into GitHub milestones and issues, adopted the existing issues, and filled the ledger.

### T-007: Implement the tracker verbs for plan-to-issues
Depends on: T-002
Done when:
- [x] `milestone.ensure`, `issue.create`, `issue.update` and `issue.link` (blocks, blocked by, parent) are implemented in the tracker adapter, each with its check of existing state
- [x] `issue.link` uses GitHub's issue dependencies and sub-issues where available, and documents the fallback from conventions §14 where not
- [x] Each verb has been run against a scratch repository, including a second run that changes nothing
- [x] `scripts/check-adapters.sh` passes

### T-008: Add a ledger format check
Depends on: T-005
Done when:
- [x] `scripts/check-ledger.sh` validates `.project/ledger.yml` against conventions §6: known keys only, task IDs that exist in the plan, issue and change request numbers that are integers, versions in tag format, and ISO dates
- [x] `tests/run.sh` runs valid and invalid ledger fixtures, and every invalid one fails with its stated message
- [x] Works on BSD and GNU tools, with no YAML library

### T-009: Add the plan-to-issues skill
Depends on: T-007, T-008
Done when:
- [x] `skills/plan-to-issues/SKILL.md` creates milestones named `M<n>: <title>` and one issue per live task, following conventions §9 (title, body with *Done when* and `Plan-Task:` footer, type and priority labels)
- [x] It adopts the issue named by a task's `Issue:` line instead of creating one, and never creates a second issue for a task already in the ledger
- [x] It records dependencies with `issue.link`, and labels each issue `ready` or `blocked`
- [x] It writes ledger entries through a `chore(ledger): ...` change request, and the ledger passes `scripts/check-ledger.sh`
- [x] It shows a dry run before creating anything, and a re-run with no plan changes reports no changes
- [x] It stops and asks when the forge contradicts the ledger or the plan

### T-010: End-to-end test through plan-to-issues
Depends on: T-009
Done when:
- [x] On a new scratch repository: `repo-bootstrap` (create mode), `idea-to-plan`, then `plan-to-issues`
- [x] Every live task has exactly one issue in the right milestone, with the right labels and links, and the ledger matches
- [x] A second `plan-to-issues` run reports no changes
- [x] Problems found are fixed in the skills, or filed as issues

### T-011: Run plan-to-issues on this repository
Depends on: T-006, T-010
Done when:
- [x] Issues #1, #4, #6, #8 and #10 are adopted for T-002 to T-006, and the remaining tasks have new issues
- [x] T-018 is labelled `needs-decision`
- [x] The ledger covers every task and passes `scripts/check-ledger.sh`

### T-028: Put task IDs in issue titles
Depends on: T-009
Issue: #41
Done when:
- [x] Conventions §9: issue titles for plan tasks are `T-NNN: <title>`, recorded in a decision record
- [x] plan-to-issues writes new titles with the prefix, and adds a missing prefix to existing issues as a stated change, keeping their wording
- [x] Every plan issue on this repository has its task ID in its title, and a re-run reports no changes

### T-029: Put task titles in the ledger
Depends on: T-008, T-009
Issue: #50
Done when:
- [x] Conventions §6: every ledger entry has a quoted `title` copied from the plan, written and refreshed only by plan-to-issues
- [x] `scripts/check-ledger.sh` requires a quoted title and warns, without failing, when it differs from the plan; fixture tests cover both
- [x] plan-to-issues adds and refreshes titles, and this repository's ledger has a title on every entry

## M3: Issue to change request

`work-issue` takes a `ready` issue to an open change request that includes its tests, and this repository's tasks are worked with it from then on.

### T-012: Implement the change verbs for work-issue
Depends on: T-002
Done when:
- [x] `cr.update` and `cr.status` (checks, reviews, mergeability) are implemented in the forge adapter
- [x] Each has been run against a scratch repository's pull request
- [x] `scripts/check-adapters.sh` passes

### T-013: Add the work-issue skill
Depends on: T-009, T-012
Done when:
- [x] `skills/work-issue/SKILL.md` only picks up `ready` issues, and uses the branch name and commit format from conventions §10
- [x] It doesn't open a change request until the tests named in the task's *Done when* list exist and pass
- [x] It opens the change request with what changed, how it was verified and the closing reference, and never approves or merges its own change request
- [x] It doesn't touch the ledger
- [x] `CLAUDE.md` says to work this repository's tasks with `work-issue`

### T-014: End-to-end test through work-issue
Depends on: T-013
Done when:
- [x] On a new scratch repository: bootstrap, plan, issues, then `work-issue` on one `ready` issue
- [x] The change request has the right branch, title, body, tests and closing reference
- [x] `work-issue` refuses an issue labelled `blocked`
- [x] Problems found are fixed in the skills, or filed as issues

## M4: Pipeline and governance

`ci-setup` has generated this repository's pipeline, the review rule for a single maintainer is settled, and `repo-governance` works, proven on a public scratch repository and applied here with the fallback.

### T-015: Implement the pipeline verbs for GitHub Actions
Depends on: T-002
Done when:
- [x] `pipeline.render` writes workflow files from the config: the four core stages as jobs named exactly `lint`, `build`, `unit` and `integration`, and extra stages with their `runs_on` and `mode`
- [x] A disabled stage is rendered as a placeholder that carries its reason as a comment, prints `skipped: <reason>` and succeeds (conventions §11)
- [x] `pipeline.status` reports each stage's result for a commit or change request
- [x] `scripts/check-adapters.sh` passes

### T-016: Add the ci-setup skill
Depends on: T-015
Done when:
- [x] `skills/ci-setup/SKILL.md` renders the pipeline from `.project/config.yml` and opens a change request with the workflow files
- [x] On a scratch repository, the change request shows all four core checks, and the placeholders pass with their skip message
- [x] A re-run with an unchanged config reports no changes

### T-017: Run ci-setup on this repository
Depends on: T-008, T-016
Done when:
- [x] `lint` runs `scripts/check-adapters.sh`, `scripts/check-plan.sh` and `scripts/check-ledger.sh`, and `unit` runs `tests/run.sh`
- [x] `build` and `integration` are placeholders that give their reasons
- [x] The advisory `shellcheck` stage runs on change requests and doesn't block merges
- [x] A test branch with a broken plan fails `lint`

### T-018: Decide the review rule for a single maintainer
Depends on: none
Done when:
- [x] A decision record states how changes are reviewed while there's one maintainer, and what changes when a second one joins
- [x] `review.required_approvals` in `.project/config.yml` matches the decision

### T-019: Implement the access and rule verbs
Depends on: T-002
Done when:
- [x] `access.grant`, `access.list`, `rule.protect-branch`, `rule.require-review` and `rule.require-checks` are implemented in the forge adapter, using rulesets where available
- [x] The adapter documents the fallback for private repositories on free accounts (conventions §14)
- [x] `scripts/check-adapters.sh` passes

### T-020: Add the repo-governance skill
Depends on: T-016, T-018, T-019
Done when:
- [x] `skills/repo-governance/SKILL.md` protects the default branch, requires the core checks and the configured reviews, and manages visibility and access, with a dry run before every change
- [x] When the forge can't enforce a rule, it writes a decision record for the fallback instead of failing
- [x] A re-run with an unchanged config reports no changes

### T-021: End-to-end test through repo-governance
Depends on: T-020
Done when:
- [x] On a new public scratch repository: bootstrap, plan, issues, `work-issue`, `ci-setup`, then `repo-governance`
- [x] A direct push to the default branch is rejected, and the change request can't merge until its required checks pass
- [x] Problems found are fixed in the skills, or filed as issues

### T-022: Run repo-governance on this repository
Depends on: T-017, T-021
Done when:
- [x] The rules are applied where GitHub allows, and the fallback for this private repository is recorded in a decision record
- [x] The README notes how the default branch is protected while the repository is private

## M5: First release

Release: v0.1.0

The `cut-release` skill exists and packages releases through a target adapter, the skills can be installed with the install script, and v0.1.0 of this repository was cut with the skill itself, then its branch rules were enforced on the private repository.

### T-023: Implement the tag and release verbs
Depends on: T-002
Done when:
- [x] `tag.create`, `release.draft` and `release.publish` are implemented in the forge adapter
- [x] Each has been run against a scratch repository
- [x] `scripts/check-adapters.sh` passes

### T-031: Add the target verbs and the agent-skills target
Depends on: T-002
Done when:
- [x] Conventions §2 has a Target group (`package.build`, `package.verify`, `package.publish`, `install.describe`), and §4 a `target:` key naming `adapters/target/<name>.md`
- [x] `adapters/target/agent-skills.md` defines all four verbs, and `scripts/check-adapters.sh` checks target adapters against the Target group only
- [x] `package.build` and `package.verify` have been run on this repository: the archive installs into a temporary project, and the installed skills find the shared files
- [x] A decision record says where the shared files go once installed, and every skill finds them there

### T-024: Add the release skill
Depends on: T-008, T-023, T-031
Done when:
- [x] `skills/release/SKILL.md` derives the version bump from the commits since the last tag (conventions §12). With no earlier tag, the version is `v0.1.0` unless a `version` argument is given, and §12 says so
- [x] It updates `CHANGELOG.md` in the Keep a Changelog layout, from merged change request titles
- [x] It writes release notes listing each task with its issue and change request, from the ledger
- [x] It reconciles the ledger (`change_requests`, `merged`, `released_in`, `released`), filling in entries that have none from the merged change requests that closed their issues, and the result passes `scripts/check-ledger.sh`
- [x] It builds and verifies the package through the target adapter, attaches the artifacts to the draft, puts `install.describe` in the notes, and calls `package.publish` with `release.publish`
- [x] It drafts first, and publishes only after confirmation and only when every release gate passes

### T-025: Write installation instructions
Depends on: T-024
Done when:
- [x] The release archive has an `install.sh` that installs the skills, adapters, conventions and check scripts for a chosen agent (`claude`, `codex`, `copilot`, `gemini` or `generic`), into a project or the user's folder
- [x] The README explains how to install, what each part requires, and its roadmap is current
- [x] Following the instructions from a clean clone, in a new scratch project, gives working skills

### T-032: Ask for the release target when planning
Depends on: T-031
Done when:
- [x] `idea-to-plan` asks what the project ships and records it in a "Release target" plan section, reporting a missing target adapter as a gap to plan for
- [x] `repo-bootstrap` writes `target:` to `.project/config.yml`, and `scripts/check-plan.sh` accepts the new section

### T-033: Add the shell-cli target
Depends on: T-031
Done when:
- [x] `adapters/target/shell-cli.md` defines all four verbs: an archive of the project's commands with an `install.sh` that copies them to a `bin` folder
- [x] `scripts/check-adapters.sh` passes, and the verbs have been run on a scratch project

### T-026: End-to-end test from idea to release
Depends on: T-024, T-025, T-032, T-033
Done when:
- [x] On a new scratch repository with the skills installed from the instructions: every skill in order, through a published release
- [x] The project chose the `shell-cli` target in `idea-to-plan`, its release carries the archive, and installing from the release notes gives a working command
- [x] The release notes list the tasks that shipped, and the ledger is complete
- [x] Problems found are fixed in the skills, or filed as issues

### T-027: Release v0.1.0
Depends on: T-022, T-026
Done when:
- [x] Every release gate passes on the default branch
- [x] The `cut-release` skill drafts v0.1.0 with the `agent-skills` archive attached and `package.verify` passing, and it's published after confirmation
- [x] The README status and roadmap say the first release is out

### T-030: Enforce the branch rules on the private repository
Depends on: T-027
Done when:
- [x] `repo-governance` is run after its own confirmation and applies the branch rules to `main`, with a decision record superseding 0012
- [x] A direct push and a force push to `main` are rejected, and a change request with a failing core check can't be merged
- [x] The README's "How `main` is protected" section and roadmap describe the enforced rules

## M6: Plugin release

Release: v0.2.0

The ledger is gone, the skills install as the Claude Code plugin `i2r`, `work-issue` refreshes stale `blocked` labels, a tutorial shows how to use the skills, a `write-tutorial` skill writes one for any project and releases ship it, two small defects in the plan and the changelog rules are fixed, and v0.2.0 is released with the plugin.

### T-034: Remove the ledger
Depends on: none
Done when:
- [x] No skill, adapter or script reads or writes `.project/ledger.yml`; the file, `scripts/check-ledger.sh` and its tests are deleted, and the lint stage no longer runs the check
- [x] Conventions §6 becomes "Traceability": task → issue by the `Plan-Task:` footer, issue → change requests by `closes`, change request → release by its merge commit in the tag range
- [x] `cut-release` builds "Plan tasks delivered" from the change requests in the release, their issues and the plan, and lists tasks closed as completed with no change request
- [x] A `cut-release` dry run on this repository's history gives the same "Plan tasks delivered" as v0.1.0's notes
- [x] Decision 0018 records the removal, and #97 is closed as resolved

### T-035: Refresh a stale blocked label in work-issue
Depends on: none
Issue: #88
Done when:
- [x] When no issue is `ready`, `work-issue` proposes the first `blocked` issue, in plan order, whose blockers are all closed, and says its label is stale
- [x] On confirmation it moves that issue from `blocked` to `ready` before starting, and reports it
- [x] Conventions §8 says which skills may change state labels

### T-036: Offer the skills as the Claude Code plugin i2r
Depends on: T-034
Issue: #82
Done when:
- [x] The repository root is the plugin `i2r` and its own marketplace (`.claude-plugin/plugin.json` and `marketplace.json`), and `claude plugin validate --strict` passes
- [x] Installed from the marketplace, the seven skills load as `/i2r:<skill>` and find their shared files in the installed copy
- [x] The plugin's version follows releases: `cut-release` bumps it through `release.version_files`
- [x] The `agent-skills` target's `package.publish` and `install.describe`, and the README's Installing section, describe the plugin; `install.sh` stays for other agents
- [x] Decision 0019 records the name and the layout

### T-037: End-to-end test through the plugin
Depends on: T-035, T-036
Done when:
- [x] On a scratch repository, the plugin's skills take a small task through `work-issue` and cut a release with `cut-release`
- [x] The release's archive installs from its notes, and no ledger file is written
- [x] Problems found are fixed in the skills, or filed as issues

### T-038: Release v0.2.0
Depends on: T-037, T-039, T-040, T-041, T-042, T-043
Done when:
- [x] The `cut-release` skill drafts v0.2.0 with the `agent-skills` archive attached and `package.verify` passing, and it's published after confirmation
- [x] The plugin's manifests say 0.2.0, and a fresh `claude plugin install i2r@i2r` gets v0.2.0
- [x] The README roadmap says v0.2.0 is out

### T-039: Write a tutorial for the skills
Depends on: T-037
Done when:
- [x] `docs/tutorial.md` takes a new user through a small example project from idea to its first release: installing the plugin, then `idea-to-plan`, `repo-bootstrap`, `plan-to-issues`, `work-issue`, `ci-setup`, `repo-governance` and `cut-release`, in the order they're used
- [x] For each skill it shows how to start it, what it asks, the dry run it shows and what the user confirms, and what it changes in the repository and on the tracker
- [x] Its commands and outputs come from the end-to-end run in T-037, not from memory, and it says what to do when a step stops (a failing check, a blocked issue, a private repository's branch rules)
- [x] The README links to it from "Installing"

### T-040: Fix the unticked boxes of tasks done before work-issue ticked them
Depends on: none
Done when:
- [x] Every *Done when* box of T-006 to T-011 is ticked, and the change request lists the evidence for each task: its issue closed as completed and the change request that closed it
- [x] No other task's issue is closed as completed while the task has unticked boxes, checked across the whole plan

### T-041: Fix the changelog group for a breaking removal
Depends on: none
Done when:
- [x] Conventions §12 says that a breaking change whose summary starts with "remove" or "drop" goes under **Removed**, marked **Breaking:**, and not under **Changed**
- [x] `cut-release`'s changelog step says the same, and its dry-run example shows such an entry

### T-042: Add the write-tutorial skill
Depends on: T-039
Done when:
- [x] `skills/write-tutorial/SKILL.md` writes or updates `docs/tutorial.md` for the project: a small example that goes from installing it through its main uses, each step with what the user types and what comes back
- [x] Every command and output in the tutorial comes from a real run, never from memory. Shell steps are run in a clean copy of the default branch. Steps that aren't shell commands (an agent's skills, say) are quoted from a recorded run the user points to. If a step fails or no run exists, the skill stops and says so
- [x] It shows the outline before writing, and delivers the tutorial through a change request; it never merges it, and running it again only updates what changed
- [x] Conventions say where the tutorial lives and that it's optional, and the README, the plugin and the archive list eight skills
- [x] This repository's `docs/tutorial.md` is rewritten by the skill from T-039's recorded run
- [x] Decision 0020 records why tutorials come from real runs and are optional

### T-043: Ship the tutorial with releases
Depends on: T-042
Done when:
- [x] When `docs/tutorial.md` exists, the `shell-cli` and `agent-skills` archives include it, and their `package.verify` checks it's there
- [x] `cut-release`'s notes link to the tutorial at the release's tag, and its dry run warns when the tutorial was last changed before change requests in the release. It never requires a tutorial
- [x] On a scratch repository, `write-tutorial` writes a tutorial through a change request, and the next `cut-release` ships it in the archive and links it from the notes

## M7: Plan, accept, work

Release: v0.3.0

A project goes from an idea to an accepted plan to its releases through three skills: the plan is a gate that checks what was asked for is what was understood, accepting it readies the forge before any task is worked, and every release archive has its own README. v0.3.0 is released with six skills.

### T-044: Make idea-to-plan end in a private repository with the plan
Depends on: none
Done when:
- [x] In new mode, `idea-to-plan` ends by creating the repository, always private, with no visibility question, and committing the plan, its decision records and a `.project/config.yml` to the default branch, after a dry run and a yes (admin tier)
- [x] In an existing repository (adopt or revise mode), it opens a `docs/plan` change request instead, as it does today
- [x] Conventions §5 gives the plan a `Status:` line under its title, `draft` or `accepted <date>`, and `scripts/check-plan.sh` rejects a plan without a valid one, with fixtures for both. Revise mode sets it back to `draft`
- [x] Conventions §5 lets a milestone carry a `Release: vX.Y.Z` line under its heading, which `check-plan.sh` validates
- [x] Conventions §10 names the only commits made straight to the default branch: `idea-to-plan`'s first commit, and `accept-the-plan`'s setup before the branch rules exist
- [x] This repository's plan has a `Status:` line, and each release milestone a `Release:` line

### T-045: Add accept-the-plan: setup and CI
Depends on: T-044
Done when:
- [x] `skills/accept-the-plan/SKILL.md` refuses a plan that fails `check-plan.sh`, and shows one dry run of everything it will do, asking for one yes
- [x] It applies the rest of `repo-bootstrap`'s setup (standard files, labels, settings, licence, changelog, templates), kept as a supporting file in the skill's folder
- [x] It renders the pipeline with `ci-setup`'s procedure, kept as a supporting file: every core stage is present, and a stage whose command a task creates is a passing placeholder that names the task (conventions §11, `reason: "not set up yet: T-NNN adds it"`)
- [x] The first pipeline run on the default branch passes before it goes on
- [x] `idea-to-plan` writes "enable the `<stage>` stage and render the pipeline again" into the *Done when* of the task that creates a stage's command, and `work-issue` renders the pipeline in that task's change request
- [x] On a scratch repository, a new plan's setup and placeholder pipeline pass, and a second run reports no changes

### T-046: Add accept-the-plan: branch rules, issues and acceptance
Depends on: T-045
Done when:
- [x] After the pipeline passes, `accept-the-plan` applies the branch rules with `repo-governance`'s procedure, including the fallback record when the forge can't enforce them, kept as a supporting file
- [x] It creates and links the milestones and issues with `plan-to-issues`' procedure, kept as a supporting file, and closes the issues of dropped tasks
- [x] It sets the plan's `Status:` to `accepted <date>` through a change request, which is the first change request the branch rules apply to
- [x] A second run after a plan revision, or a change to the pipeline or the rules, changes only what differs, and a run with nothing changed reports no changes
- [x] `repo-bootstrap`, `ci-setup`, `repo-governance` and `plan-to-issues` are removed, every live mention (conventions, adapters, skills, `install.sh`, tests, README) names `accept-the-plan`, and the tests pass with the new skill set
- [x] On a scratch repository, the branch rules are active and the issues exist before any task is worked

### T-047: Add work-the-plan
Depends on: T-046
Done when:
- [x] `skills/work-the-plan/SKILL.md` refuses a plan whose `Status:` isn't `accepted`, and says to run `accept-the-plan`
- [x] It proposes the next task in plan order whose issue is `ready`, or whose `blocked` label is stale, and on a yes runs `work-issue` on it
- [x] It stops when the change request is open, and says to run it again after the merge. A second run with that change request still open says so and stops
- [x] When the last task of a milestone with a `Release:` line is merged, it offers `write-tutorial` (optional), then runs `cut-release` with that version, keeping cut-release's confirmations
- [x] When every task is done, it reports the plan complete
- [x] On a scratch repository, it refuses a draft plan, stops at each change request, and offers the release at the end of a release milestone

### T-048: Give every release archive its own README
Depends on: none
Done when:
- [x] Conventions §2 adds a target verb, `usage.describe`, and every target adapter implements it: `shell-cli` uses each installed command's `--help`, and `agent-skills` lists each skill with its description and how to invoke it
- [x] `cut-release` writes the release README: the version, an about section from the plan's summary, install from `install.describe`, and usage from `usage.describe`, all from real output. `package.build` puts it at the top of the archive in place of the project's README
- [x] `package.verify` fails when the README is missing, or lacks one of its four sections
- [x] `scripts/check-adapters.sh` covers 30 verbs, and the target tests cover the README, a missing section included

### T-049: Clean up the README
Depends on: T-047, T-048
Done when:
- [x] Phrases left from early planning are gone: "before the first release", contributions welcome "once the first release is out", "branch rules kept by procedure while it's private", "github.md first", and the numbered build-order roadmap with its paragraph on early gaps
- [x] A short status section points at the plan, the releases and the changelog instead
- [x] The flow diagram and the skills table show the three gates and the six skills, and the README says every release archive has its own README

### T-050: Test plan, accept and work end to end
Depends on: T-047, T-048
Done when:
- [x] Through the plugin, on a new scratch repository named after its deliverable, `idea-to-plan` from an empty folder leaves a private repository holding a draft plan
- [x] `accept-the-plan` leaves a passing placeholder pipeline, active branch rules and the issues, and marks the plan accepted, all before any task is worked
- [x] `work-the-plan` works every task, stopping at each change request, and the task that creates a stage's command enables that stage
- [x] At the release milestone it runs `cut-release`, and the archive's README has its four sections
- [x] Every problem found is fixed in this milestone or filed as an issue

### T-051: Update the tutorial for the three gates
Depends on: T-049, T-050
Done when:
- [x] `write-tutorial` rewrites `docs/tutorial.md` from T-050's recorded run, with `idea-to-plan`, `accept-the-plan` and `work-the-plan` as its steps

### T-052: Release v0.3.0
Depends on: T-049, T-050, T-051
Done when:
- [x] `cut-release` publishes v0.3.0 after both confirmations, with the plugin manifests at 0.3.0
- [x] A fresh install of the plugin gets v0.3.0 with six skills

## M8: Compiled targets

Release: v0.4.0

A project that ships compiled command-line tools built with CMake can release them through the `cmake-binary` target, and v0.4.0 is released with it.

### T-053: Add the cmake-binary target
Depends on: none
Issue: #143
Done when:
- [x] `adapters/target/cmake-binary.md` and `adapters/target/cmake-binary/` define `package.build`, `package.verify`, `package.publish`, `install.describe` and `usage.describe`, and `scripts/check-adapters.sh` passes
- [x] `package.build` builds a clean copy of the tag (Release, without tests), runs `cmake --install` into a staging prefix, and archives it as `<repo>-<tag>-<os>-<arch>.tar.gz` with `bin/`, `share/<repo>/`, `install.sh`, `VERSION`, the release README and `LICENSE`
- [x] `package.verify` installs the archive into a throw-away prefix and runs the project's `tests/smoke.sh` against the installed commands
- [x] A script test builds and verifies a fixture CMake project, and checks the failure cases; it runs in this repository's `unit` stage, on Linux in CI and on macOS locally
- [x] The README lists the new target

### T-054: Release v0.4.0
Depends on: T-053
Done when:
- [x] `cut-release` publishes v0.4.0 after both confirmations, with the plugin manifests at 0.4.0
- [x] A fresh install of the plugin gets v0.4.0, with `adapters/target/cmake-binary.md` in it

## M9: On-demand CI

Release: v0.5.0

A private project can work from issues and push freely without using up its GitHub Actions minutes: unlabelled change requests are checked locally by work-issue, and CI runs only on change requests labelled `ci:full`, on release change requests and on release tags. v0.5.0 is released with it.

### T-055: Define on-demand CI in the conventions
Depends on: none
Done when:
- [x] Conventions §4 adds `pipeline.ci` to the config, `always` or `on-demand`. A config without it means `always`, so existing projects are unchanged
- [x] Conventions §8 adds a pipeline label, `ci:full`, zero or one per issue or change request: "run the full pipeline on this change request". It says who sets it: accept-the-plan on the last task of each release milestone, work-issue when it copies it to the change request, cut-release on the release change request, and the maintainer by hand on anything else
- [x] Conventions §11 says what runs in each mode. `always` is the current behaviour. In `on-demand`, a change request runs the pipeline only if it carries `ci:full` or is a release change request (`chore/release-*`). Merges to the default branch run nothing, release tags always run, and a manual run is always possible. Skipped jobs count as passing, so the branch rules are the same in both modes. For a change request with no CI run, work-issue's local runs are the check
- [x] Conventions §11 says on-demand is for private repositories. A public repository uses `always`
- [x] Conventions §5 has the plan's *Verification strategy* state the mode in a `CI:` line. `scripts/check-plan.sh` accepts `always` and `on-demand`, rejects any other value, and accepts a plan without the line (read as `always`), with fixtures for each case
- [x] This repository's plan has `CI: always`

### T-056: Render on-demand CI for GitHub
Depends on: T-055
Done when:
- [x] With `pipeline.ci` missing or `always`, `render-pipeline.sh` output is byte-identical to today's, and the existing `ok` fixtures pass unchanged
- [x] With `on-demand`, the workflow:
  - triggers on `pull_request` (`opened`, `synchronize`, `reopened`, `labeled`), on pushes of release tags only, and on `workflow_dispatch`
  - adds a job condition: the change request carries `ci:full` or its head branch starts with `chore/release-`, and a `labeled` event starts a run only when the label added is `ci:full`
  - on a tag push, runs the stages that run on release tags in `always` (every core stage but `lint`, and extra stages on `release`), and on a manual run, every stage
  - adds a `concurrency` group that cancels an earlier run of the same change request
  - leaves scheduled extra stages unchanged
- [x] An unknown `pipeline.ci` value fails rendering, and writes nothing
- [x] `tests/render-pipeline-github` gains an `ok/on-demand` fixture and an `err/bad-ci.yml` fixture, and `tests/run.sh` passes
- [x] `adapters/forge/github.md` describes both modes under `pipeline.render`, and notes under `rule.require-checks` that skipped on-demand jobs satisfy the required checks. `scripts/check-adapters.sh` passes

### T-057: Plan and accept on-demand CI
Depends on: T-055
Done when:
- [x] `idea-to-plan` asks, in the *Constraints* topic, whether the repository will stay private or go public when the plan is accepted, and records the answer in *Constraints*
- [x] If the repository stays private, the *Verification strategy* topic asks about the CI mode and proposes `on-demand`. If it goes public, the mode is `always` and idea-to-plan doesn't ask. Either way it writes the plan's `CI:` line and the config's `pipeline.ci`
- [x] In on-demand mode, `accept-the-plan` creates the `ci:full` label with `label.ensure`, and puts it on the issue of the last task of each milestone with a `Release:` line. After a plan revision, a later run labels a new last task, and leaves labels added by hand alone
- [x] `accept-the-plan`'s dry run shows the CI mode and which issues get the label
- [x] When `accept-the-plan` makes an on-demand repository public, it says the mode is no longer needed and suggests switching to `always` with `idea-to-plan`

### T-058: Work and release with on-demand CI
Depends on: T-056, T-057
Done when:
- [x] `work-issue` runs every enabled stage before each push to the branch, not only before opening the change request, and records each pushed commit's results in the change request's body
- [x] In on-demand mode, `work-issue` copies `ci:full` from the issue to the change request it opens. Without the label, it doesn't wait for the pipeline: it reports that CI was skipped, and that the local runs are the check. With the label, it waits for the pipeline as it does now
- [x] In on-demand mode, `cut-release` checks the default branch's head by running every enabled stage locally, because merges run no CI, and puts `ci:full` on the release change request
- [x] In on-demand mode, `cut-release` requires every required stage to pass on the release change request and on the tag. A placeholder's pass counts. A `skipped` stage doesn't
- [x] With `always`, `work-issue` and `cut-release` behave as they do today

### T-059: Test on-demand CI end to end
Depends on: T-058
Done when:
- [x] Through the plugin, on a new private scratch repository with an on-demand plan: the jobs on an unlabelled change request are skipped and the branch rules allow its merge, a merge to the default branch starts no jobs, and the labelled last task, the release change request and the release tag each run every stage
- [x] The scratch repository's Actions runs show jobs only for those three runs
- [x] A scratch plan for a repository that will go public gets `CI: always`, with no question about the mode
- [x] Every problem found is fixed in this milestone or filed as an issue

### T-060: Release v0.5.0
Depends on: T-059
Done when:
- [x] `cut-release` publishes v0.5.0 after both confirmations, with the plugin manifests at 0.5.0
- [x] A fresh install of the plugin gets v0.5.0, and its `conventions.md` defines `pipeline.ci` and `ci:full`

## M10: Local forge and tracker

Release: v0.6.0

A project with no hosting service can go from idea to release with git alone on one machine: its issues and change requests live in a tracker store next to the repository, the maintainer merges with `merge.sh`, and releases are kept in the store. v0.6.0 is released with it.

### T-061: Define the local forge and tracker in the conventions
Depends on: none
Done when:
- [x] Conventions §4 adds `tracker_path` to the config: the tracker store's folder, relative to the repository root, read only by the `local` tracker, and `../<repo>-tracker` when missing. It says `owner` and `visibility` are optional for the `local` forge
- [x] Conventions say a forge adapter may declare `Remote: none`. Skills then skip every push and fetch step, and work from the local default branch instead of `origin/<default>`
- [x] Conventions §11 says that on a forge with no pipeline service, `pipeline.ci` doesn't apply: work-issue's local runs are the check on every change request, and cut-release runs the release gates locally
- [x] Conventions §14 adds a fallback for branch rules on a forge without them: git hooks as guard-rails, plus procedure (decision 0027)
- [x] `scripts/check-adapters.sh` and `scripts/check-plan.sh` pass

### T-062: Add the local tracker
Depends on: T-061
Done when:
- [x] `adapters/tracker/local.md` and `adapters/tracker/local/` define every tracker verb, and `scripts/check-adapters.sh` passes
- [x] The store at `tracker_path` holds `issues/NNNN.md` (`Key: value` header lines for title, state, labels, milestone, blocked-by, parent, closed date and reason, then a blank line and the body), `labels.md`, `milestones.md` and a `next` counter that issues and change requests share
- [x] The store is a git repository: the first write creates it with `git init` and says so, and every write is one commit naming the verb and the issue. `issue.list` with no store returns nothing and says the store doesn't exist yet
- [x] `issue.create` finds an existing issue by its `Plan-Task:` line instead of creating another, `issue.link` refuses a cycle, `issue.close` keeps the issue, and the `ensure` verbs report a difference instead of overwriting
- [x] A script test, `tests/script-tracker-local.sh`, exercises every verb on a temporary store, including the re-run and failure cases, and passes on macOS (bash 3.2, BSD tools) and on Linux in CI

### T-063: Add the local forge: repository, access and rules
Depends on: T-061
Done when:
- [x] `adapters/forge/local.md` has a section for every forge verb, declares `Remote: none`, and `scripts/check-adapters.sh` passes. The change, pipeline and release verbs say `Status: not yet implemented` until T-064 and T-065
- [x] `repo.describe` reports the repository's folder, default branch, merge method and whether the tracker store exists. `repo.create` runs `git init -b <default>` and adds no remote. `repo.configure` accepts only the `squash` merge method, and reports visibility and features as not applicable
- [x] `access.grant` and `access.list` are not applicable (one person, one machine): `access.list` reports the git user, and `access.grant` refuses and says why
- [x] `rule.protect-branch` installs a `pre-commit` hook that refuses commits on the default branch unless `merge.sh` makes them, and `rule.require-checks` records the required stages for `merge.sh`. Both are idempotent and report an existing different hook instead of overwriting it. `rule.require-review` accepts only 0 approvals, the single-maintainer rule (decision 0011)
- [x] The forge-specific sources work offline: licence texts for MIT, Apache-2.0, BSD-3-Clause, GPL-3.0 and MPL-2.0 under `adapters/forge/local/licences/` (any other licence: ask for its text), the owner's name from `git config user.name`, a `.gitignore` with only the OS and editor block, and no issue or change request templates
- [x] A script test, `tests/script-forge-local.sh`, covers these verbs and shows the hook refusing a direct commit on the default branch, and passes on macOS and Linux

### T-064: Add the local forge: change requests and merging
Depends on: T-062, T-063
Done when:
- [x] `cr.open` writes `crs/NNNN.md` in the tracker store (head, base, title, state, body), numbered from the shared counter, and refuses a second open change request for the same head
- [x] `cr.update` changes only what differs, `cr.status` reports `state`, `mergeable` (from a trial merge), `closes` (parsed from the body with the same closing words as GitHub) and "no checks reported", and `cr.list` returns the merged ones with number, title, merge date, merge commit and closes
- [x] `adapters/forge/local/merge.sh <N>`, for the maintainer, refuses a change request that isn't open, has conflicts or fails a required stage on the merge result. Otherwise it squash-merges it into the base as `<title> (#N)`, records the merge commit and date, and closes the issues it names. No skill runs it, and `cr.merge` stays the maintainer's
- [x] The script test covers opening, updating, merging, a conflict, a failing stage and a re-run, and passes on macOS and Linux

### T-065: Add the local forge: pipeline and releases
Depends on: T-064
Done when:
- [x] `pipeline.render` writes no CI files and says the stages run locally. `pipeline.status` runs the enabled stages on a commit in a clean worktree and reports each as `pass` or `fail`, and a disabled stage as a passing placeholder
- [x] `tag.create` makes an annotated tag, and refuses to move one that exists
- [x] `release.draft` writes `releases/<tag>/` in the tracker store, with the notes and the archives, marked as a draft. `release.publish` marks it published. Each is one commit in the store, and a published release is never overwritten
- [x] *Release and changelog links* say what a local release links to (paths at the tag, no URLs), so cut-release writes a changelog without link references
- [x] The script test covers these verbs and passes on macOS and Linux

### T-066: Plan and accept on the local forge
Depends on: T-065
Done when:
- [x] `idea-to-plan` offers `local` as the forge for a new repository (the default stays `github`), with the `local` tracker, and asks for `tracker_path`, proposing `../<repo>-tracker`. Step 10 creates the repository with no remote and pushes nothing, and the config has `tracker_path` and no `visibility`
- [x] With the `local` forge, `idea-to-plan` doesn't ask whether the repository stays private, or about the CI mode
- [x] With the `local` forge, `accept-the-plan`'s dry run shows the hooks in place of a ruleset, no CI files, and no visibility or access changes, and its apply step pushes nothing
- [x] With `github`, both skills behave as they do today

### T-067: Work and release on the local forge
Depends on: T-066
Done when:
- [x] With the `local` forge, `work-issue` runs the stages, opens the change request without pushing, records the local results in its body, and ends by telling the maintainer to run `merge.sh <N>`. `work-the-plan` stops at each change request with the same instruction
- [x] With the `local` forge, `cut-release` works from the local default branch, runs every enabled stage locally on the release commit and on the tag, has the maintainer merge the release change request with `merge.sh`, and keeps the release in the store
- [x] `write-tutorial` works with the `local` forge
- [x] With `github`, every skill behaves as it does today
- [x] The README lists the local forge and tracker, and how a project chooses them

### T-068: Test the local forge and tracker end to end
Depends on: T-067
Done when:
- [x] Through the plugin, on a scratch project in a temporary folder with no remote and `gh` not on `PATH`: idea-to-plan saves the plan, accept-the-plan readies it, two tasks are worked and merged with `merge.sh`, and cut-release releases v0.1.0 with its notes and archive in the store
- [x] The hook refuses a direct commit on the default branch, and the store's git log shows one commit per tracker write
- [x] Every problem found is fixed in this milestone or filed as an issue

### T-069: Release v0.6.0
Depends on: T-068
Done when:
- [x] `cut-release` publishes v0.6.0 after both confirmations, with the plugin manifests at 0.6.0
- [x] A fresh install of the plugin gets v0.6.0, with `adapters/forge/local.md` and `adapters/tracker/local.md` in it

## M11: Python packages

Release: v0.7.0

A project that ships a Python command-line tool can release it as a wheel and an sdist through the `python-package` target, and v0.7.0 is released with it.

### T-070: Add the python-package target
Depends on: none
Issue: #195
Done when:
- [x] `adapters/target/python-package.md` and `adapters/target/python-package/` define `package.build`, `package.verify`, `package.publish`, `install.describe` and `usage.describe`, and `scripts/check-adapters.sh` passes
- [x] `package.build` builds the sdist from a clean copy of the tag, then the wheel from that sdist, through the project's own PEP 517 build backend, needing only Python 3.11 or later. It stops if the built version isn't the tag's, and writes the release README and `install.sh` next to them
- [x] `package.verify` installs the wheel with `install.sh` into a throw-away prefix, in a virtual environment of its own, then runs each console command's `--help` and the project's `tests/smoke.sh` against the installed commands, and checks the sdist and the release README
- [x] A script test builds and verifies a fixture package with an in-tree build backend, so it needs no network, and checks the failure cases. It runs in this repository's `unit` stage
- [x] The README lists the new target

### T-071: Release v0.7.0
Depends on: T-070
Done when:
- [x] `cut-release` publishes v0.7.0 after both confirmations, with the plugin manifests at 0.7.0
- [x] A fresh install of the plugin gets v0.7.0, with `adapters/target/python-package.md` in it
