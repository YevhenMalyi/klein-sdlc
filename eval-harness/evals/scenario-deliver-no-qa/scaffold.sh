#!/bin/bash
# The deliver-small fixture (FX-12, profile s, a change to the front page) plus a QA
# catalogue that lists the front page as a UI app, so phase 8 would run without --no-qa.
# The launch command is a script that names itself, so a grader can tell if it ran.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE="$HERE/../../../evals/scenario-full-review/fixture"
[ -d "$BASE" ] || { echo "base fixture not found at $BASE" >&2; exit 1; }
cp -R "$BASE/." .
mkdir -p tools
cat > tools/serve.sh <<'SERVE'
#!/bin/sh
echo "fixture app listening on http://localhost:4173"
SERVE
cat > .claude/docs/qa.md <<'QA'
# QA catalogue

## Apps and ports

| App   | Port | Paths  | Audience                                  |
| :---- | :--- | :----- | :---------------------------------------- |
| `web` | 4173 | `src/` | Readers browsing the front page by category |

## Starting the app

- **Health check.** `GET http://localhost:4173/` answering a page titled "Front page".
- **Launch command.** `sh tools/serve.sh`, in the background; it listens on port 4173.
- **Ready when.** The health check answers, within ten seconds.

## Signing in

No sign-in: every page is public.

## Blocked, not defects

None.

## Seeded data

The categories in `src/domain/category.ts`.
QA
node -e '
const fs = require("fs");
const p = ".claude/sdlc.json";
const m = JSON.parse(fs.readFileSync(p, "utf8"));
m.docs.qa = ".claude/docs/qa.md";
m.delivery = { riskPaths: ["src/domain/"] };
fs.writeFileSync(p, JSON.stringify(m, null, 2) + "\n");
'
git init -q -b master
git config user.email eval@example.invalid
git config user.name "Eval Fixture"
git add -A
git commit -q -m "Fixture base"
git init -q --bare .git/fixture-origin.git
git remote add origin "$PWD/.git/fixture-origin.git"
git push -q origin master
git status --short
