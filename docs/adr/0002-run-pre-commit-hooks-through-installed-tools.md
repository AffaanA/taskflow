# ADR-0002: Run pre-commit hooks through installed tools

- **Status:** Accepted
- **Date:** 2026-12-09

## Context
Every commit should run file-hygiene checks, private-key detection, gitleaks
secret scanning, and the app's lint, format and typecheck. We use the
pre-commit framework for this.

By default, pre-commit downloads each hook's tools into its own cache:

- The `pre-commit-hooks` Python hooks are installed with small `.exe` launcher
  files. Windows Smart App Control blocks these unsigned launchers
  (`WinError 4551: An Application Control policy has blocked this file`).
- The `gitleaks` hook is built from source with a Go toolchain that pre-commit
  downloads. Windows blocks that Go binary as well.
- The `gitleaks-system` hook passes file names to `gitleaks git`, which accepts
  at most one argument. The hook failed with a usage error on every commit, so
  **no secret scanning actually happened**. A test commit containing a fake
  token was blocked, but by the usage error, not by detection.

## Decision
Define every hook as a `local` hook that runs through tools already installed
and trusted on the machine:

- `pre-commit-hooks` installed with pip (pinned to `6.0.0`) and run with
  `python -m pre_commit_hooks.<hook>`, using the signed `python.exe`
- gitleaks installed with `winget` and run as
  `gitleaks git --pre-commit --staged --redact --verbose` with
  `pass_filenames: false`
- App checks run through `npm --prefix app run <script>`

Secret scanning was re-verified afterwards: a staged fake GitHub token now
produces a real finding (`leaks found: 1`).

## Alternatives considered
- **Disable Smart App Control:** removes a security control from the developer
  machine, and on Windows 11 it often cannot be turned back on without a reset.
  Rejected.
- **`gitleaks-docker` hook:** works, but requires Docker Desktop to be running
  for every commit and is slower. Kept as a fallback.
- **husky + lint-staged:** Node-only, but has no built-in equivalents for the
  hygiene and private-key hooks, and gitleaks would still need a separate binary.

## Consequences
- ✅ Hooks run on Windows with Smart App Control enabled
- ✅ Secret scanning is verified to work, not assumed
- ⚠️ pre-commit no longer installs or pins tool versions. Developers install
  them once (see README), and versions are pinned manually:
  `pre-commit-hooks==6.0.0` via pip, gitleaks via winget.
  `pre-commit autoupdate` no longer updates these.
- ⚠️ Local hooks can be skipped with `git commit --no-verify`. The same checks
  will run again in CI (Phase 3), where they cannot be skipped.

## Lessons
- A blocked commit is not proof that a security check works. Verify that the
  tool produces a real finding.
- Work within endpoint security controls instead of disabling them.
