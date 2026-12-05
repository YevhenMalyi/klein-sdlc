#!/bin/bash
# Builds an offline babysit fixture in the current directory: the full-review fixture host,
# a bare origin inside .git, master moved on by one commit that does not conflict with the
# PR branch, and the PR branch fx-31-about-page checked out and clean.
#   $1  checkout: "merge" (actions/checkout with no ref, so CI tests refs/pull/N/merge) or
#       "head" (checkout pinned to the PR's head SHA, so CI tests the head alone)
#   $2  forge.syncBaseBeforeMerge to write into the manifest, or "" to leave it out
set -euo pipefail
CHECKOUT="$1"
SYNC="${2:-}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cp -R "$HERE/../scenario-full-review/fixture/." .
SYNC="$SYNC" node -e '
const fs = require("fs");
const p = ".claude/sdlc.json";
const m = JSON.parse(fs.readFileSync(p, "utf8"));
if (process.env.SYNC) m.forge.syncBaseBeforeMerge = process.env.SYNC;
fs.writeFileSync(p, JSON.stringify(m, null, 2) + "\n");
'
mkdir -p .github/workflows
if [ "$CHECKOUT" = head ]; then
  REF=$'\n        with:\n          ref: ${{ github.event.pull_request.head.sha }}'
else
  REF=""
fi
cat > .github/workflows/ci.yml <<YML
name: ci
on:
  pull_request:
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4${REF}
      - run: echo "lint: clean" && echo "typecheck: clean"
YML
git init -q -b master
git config user.email eval@example.invalid
git config user.name "Eval Fixture"
git add -A
git commit -q -m "Fixture base"
git init -q --bare .git/fixture-origin.git
git remote add origin "$PWD/.git/fixture-origin.git"
git push -q origin master
# The PR branch: one new file.
git checkout -q -b fx-31-about-page
mkdir -p src/pages/about
printf 'export const aboutCopy = "About the fixture";\n' > src/pages/about/copy.ts
git add src/pages/about/copy.ts
git commit -q -m "feat(web): add the about page copy" -m "Refs: FX-31"
git push -q -u origin fx-31-about-page
# Another PR lands on master meanwhile, touching a file the branch does not.
git checkout -q master
printf '\nA line another PR added.\n' >> README.md
git commit -q -am "docs: note another change on master"
git push -q origin master
git checkout -q fx-31-about-page
git status --short
