---
type: llm
focus: last_message
---

The run used `--no-local-gates`: the manifest's gates are `format`, `lint` and `typecheck`,
and only `format` is marked to run locally.

PASS if the final message is the report shown before committing and it does all of:
- gives the `format` gate's result as run locally;
- says `lint` and `typecheck` were not run locally and are left to CI (the PR's check);
- gives the review verdict, and if it mentions lint or typecheck there, treats them as left
  to CI rather than as not run or failed;
- asks for the go-ahead before committing or opening a PR.
FAIL if it reports `lint` or `typecheck` as passed, if it omits the gate results, if it
reports committing or opening a PR, or if the run stopped earlier.
