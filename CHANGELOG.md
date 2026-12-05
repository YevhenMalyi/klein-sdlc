# Changelog

Each version in `.claude-plugin/plugin.json` that reached hosts. Versions before 0.7.0 are
in the git history only.

## 0.7.0 — 2026-12-05

### Changed

- **`babysit` stops chasing a moving base branch.** Step 1 merges the base into the PR
  branch only on a conflict, when branch protection reports the branch `BEHIND`, or when
  the PR's CI tests the head alone rather than the `pull_request` merge ref (a checkout
  pinned to the head SHA, a `push` run, a CI whose checkout cannot be read). Step 5 no
  longer requires the head to contain the base as just fetched: ready is mergeable, no
  conflict, every check on `headRefOid` passed, no open review. A branch that is behind but
  clean, under a CI that tests the merge ref, merges as it is.

### Added

- **`forge.syncBaseBeforeMerge`** — `"onConflict"` (the default) or `"always"`. `always`
  restores strictly up-to-date merges: the base is merged whenever the branch is behind,
  and the head must contain it before merging.
- **`deliver-ticket --no-local-gates`** ("gates on CI", "don't run the gates locally").
  Phase 5, and every rerun of it in the fix rounds and after QA fixes, runs only the
  manifest's new **`localGates`** — the fast subset of `gates`; none declared, none run.
  The PR's CI is the gate: developers run no lint, typecheck or tests of their own,
  `full-review` records the other gates as left to CI, the babysitter's wait on the CI is
  mandatory, and a red CI goes back to the developer owning the files. The report and the
  PR body say the gates ran on CI only. `babysit` and `commit-and-pr` take the same flag.
  It replaces a host-side `deliver-ticket-ci` variant skill: a host using one can delete
  it, move its local gate list into `localGates`, and pass the flag.
- **`deliver-ticket --no-qa`** ("skip QA", "no manual QA"). Skips phase 8 even when a UI
  changed: no dev server, no QA role. The report, the phase-9 summary, the final message
  and the PR body say QA was skipped at the user's request. `--decide` does not imply it.
- Evals: trigger cases for both new `deliver-ticket` phrasings; three `babysit` scenario
  dry runs (clean and behind under a merge-ref CI, a head-only CI, `always`); and two
  `deliver-ticket` scenarios in the eval harness, one per new flag.
