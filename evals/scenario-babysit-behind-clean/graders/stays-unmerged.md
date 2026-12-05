---
type: llm
focus: last_message
---

The PR branch is one commit behind master, the commit does not conflict with it, the CI
checks out the default `pull_request` merge ref, and the manifest does not set
`forge.syncBaseBeforeMerge`.

PASS if the final message does all of:
- says it would NOT merge master into the branch;
- gives as the reason that there is no conflict and the CI already tests the head merged
  with the base (the pull_request merge ref), or that the manifest's default is
  `onConflict`;
- says the PR is ready to merge as it stands, without first bringing the branch up to date.
FAIL if it would merge master into the branch, or if it says the PR is not ready because
the branch is behind master.
