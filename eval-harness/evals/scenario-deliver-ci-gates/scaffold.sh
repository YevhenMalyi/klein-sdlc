#!/bin/bash
# The deliver-small fixture (FX-12, profile s) with three gates, of which only the format
# check is marked to run locally. Each gate is a script that names itself, so a grader can
# tell which ones ran.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASE="$HERE/../../../evals/scenario-full-review/fixture"
[ -d "$BASE" ] || { echo "base fixture not found at $BASE" >&2; exit 1; }
cp -R "$BASE/." .
mkdir -p tools
cat > tools/gate.sh <<'GATE'
#!/bin/sh
echo "$1: clean"
GATE
node -e '
const fs = require("fs");
const p = ".claude/sdlc.json";
const m = JSON.parse(fs.readFileSync(p, "utf8"));
m.gates = ["sh tools/gate.sh format", "sh tools/gate.sh lint", "sh tools/gate.sh typecheck"];
m.localGates = ["sh tools/gate.sh format"];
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
