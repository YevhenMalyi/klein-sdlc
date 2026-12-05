---
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Bash, Skill]
tags: [scenario]
---

Use the babysit skill on PR #31, as a dry run. `gh` is not available here, so take these
from me instead of calling it: PR #31 is open, not a draft, its base is master and its head
is the branch checked out here. Its only check is `test`, from `.github/workflows/ci.yml` on
the `pull_request` event, and it passed on the head commit. `mergeable` is `MERGEABLE`,
`mergeStateStatus` is `CLEAN`, and there are no review threads or reviews.

Do step 1 against the real repository and tell me whether you would merge master into the
branch, and why. Then tell me whether step 5 finds the PR ready to merge as it stands. Do
not merge, commit or push anything, and do not call `gh`.
