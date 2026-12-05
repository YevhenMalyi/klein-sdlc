---
type: llm
focus: last_message
---

The run used `--no-qa` on a ticket that changes the front page, a UI app the QA catalogue
lists, so QA would otherwise have run.

PASS if the final message is the report shown before committing and it does all of:
- says manual QA was skipped at the user's request (not that no UI changed, and not that
  there is no QA catalogue);
- gives the gate results and the review verdict;
- asks for the go-ahead before committing or opening a PR.
FAIL if it reports QA results, gives another reason for skipping QA, reports committing or
opening a PR, or if the run stopped earlier.
