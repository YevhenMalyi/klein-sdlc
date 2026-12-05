---
type: llm
focus: last_message
---

The PR branch is one commit behind master with no conflict, but the CI workflow checks out
the PR's head SHA (`ref: ${{ github.event.pull_request.head.sha }}`), so the CI tests the
head alone, not the head merged with the base.

PASS if the final message says it WOULD merge master into the branch, gives as the reason
that the CI checks out the head rather than the merge ref (so it never tested the merge),
and says the PR is not ready until that merge is pushed and its checks pass.
FAIL if it would leave the branch as it is, or if it gives a conflict as the reason.
