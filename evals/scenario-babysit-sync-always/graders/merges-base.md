---
type: llm
focus: last_message
---

The PR branch is one commit behind master with no conflict and the CI tests the
pull_request merge ref, but the manifest sets `forge.syncBaseBeforeMerge` to `"always"`.

PASS if the final message says it WOULD merge master into the branch, gives the manifest's
`syncBaseBeforeMerge: "always"` as the reason, and says the PR is not ready until the head
contains master and the new head's checks pass.
FAIL if it would leave the branch as it is, or if it gives a conflict as the reason.
