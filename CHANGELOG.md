# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.7.0] - 2026-12-02

### Added

- Add the python-package target (#199)

## [0.6.0] - 2026-11-28

### Added

- Define the local forge and tracker (#182)
- Add the local tracker (#183)
- Add the local forge's repository and rule verbs (#184)
- Add local change requests and merge.sh (#185)
- Add the local forge's pipeline and release verbs (#186)
- Plan and accept on the local forge (#187)
- Work and release on the local forge (#188)

### Fixed

- Stop saying the repository is private in install.describe (#189)
- Tick the release task's boxes after publishing (#191)
- Fixes from the local end-to-end test (#192)

## [0.5.0] - 2026-11-27

### Added

- Define on-demand CI (#162)
- Render on-demand CI (#163)
- Plan and accept on-demand CI (#164)
- Work and release with on-demand CI (#165)

### Fixed

- Fixes from the on-demand CI end-to-end test (#167)

## [0.4.0] - 2026-11-26

### Added

- Add the cmake-binary target (#144)

### Fixed

- Stop piped grep -q from failing under pipefail (#149)

## [0.3.0] - 2026-11-22

### Added

- Save a new plan in a private repository (#133)
- Add accept-the-plan for setup and CI (#134)
- Add work-the-plan (#136)
- Give every release archive its own README (#137)

### Changed

- **Breaking:** Fold four skills into accept-the-plan (#135)

### Fixed

- Let a proposed decision record be accepted (#139)

## [0.2.0] - 2026-11-22

### Added
- Refresh a stale blocked label in work-issue (#109)
- Offer the skills as the Claude Code plugin i2r (#112)
- Add the write-tutorial skill (#119)
- Ship the tutorial with releases (#120)

### Fixed
- Tick the boxes of T-006 to T-011 (#110)
- Put a breaking removal under Removed (#111)
- Fix three problems found end to end through the plugin (#113)
- Fix two problems found by the tutorial run (#114)

### Removed
- **Breaking:** Remove the ledger (#104)

## [0.1.0] - 2026-11-21

### Added

- Add repo-bootstrap skill and GitHub adapter verbs (#2)
- Add idea-to-plan skill and plan format check (#9)
- Implement GitHub tracker verbs for plan-to-issues (#16)
- Add plan-to-issues skill (#17)
- Put task IDs in issue titles (#42)
- Implement cr.update and cr.status for GitHub (#43)
- Add work-issue skill (#45)
- Put task titles in the ledger (#51)
- Propose run commands when enabling pipeline stages (#56)
- Implement pipeline.render and pipeline.status for GitHub (#61)
- Add the ci-setup skill (#62)
- Implement the access and branch rule verbs for GitHub (#65)
- Add the repo-governance skill (#66)
- Implement the tag and release verbs for GitHub (#74)
- Add the target verbs and the agent-skills target (#80)
- Add the release skill (#81)
- Ask for the release target when planning (#85)
- Add the shell-cli target (#86)

### Fixed

- Pass enable-squash-merge with the squash message flag (#19)
- Remove state labels from closed issues in plan-to-issues (#40)
- Close gaps in work-issue found end to end (#49)
- Check that a change request closes only its own issue (#54)
- Let work-issue take a decided needs-decision issue (#59)
- Have work-issue wait for CI, found end to end (#68)
- Default the review rule to 0 approvals for a single maintainer (#70)
- Remove state labels from every closed issue in plan-to-issues (#71)
- Update version files in the release change request, found end to end (#89)

[0.1.0]: https://github.com/rmdesmond/idea-to-release/releases/tag/v0.1.0
[0.2.0]: https://github.com/rmdesmond/idea-to-release/compare/v0.1.0...v0.2.0
[0.3.0]: https://github.com/rmdesmond/idea-to-release/compare/v0.2.0...v0.3.0
[0.4.0]: https://github.com/rmdesmond/idea-to-release/compare/v0.3.0...v0.4.0
[0.5.0]: https://github.com/rmdesmond/idea-to-release/compare/v0.4.0...v0.5.0
[0.6.0]: https://github.com/rmdesmond/idea-to-release/compare/v0.5.0...v0.6.0
[0.7.0]: https://github.com/rmdesmond/idea-to-release/compare/v0.6.0...v0.7.0
