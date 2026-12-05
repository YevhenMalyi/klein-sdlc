# Design notes

Why the plugin is shaped the way it is, and what was rejected. Nothing here is an
instruction; the skills, agents and `REVIEW.md` carry those. This file exists so that the
choices most likely to be "fixed" by a later maintainer come with their reasons attached.

## Almost nothing is always loaded

Context is expensive, so the method keeps the always-on part small and puts the detail
behind a table.

| Layer             | Lives in                                       | Loaded                             |
| :---------------- | :--------------------------------------------- | :--------------------------------- |
| Instructions      | the host's `CLAUDE.md`                         | Always                             |
| Invariants        | the host's `.claude/rules/core.md`             | Always                             |
| Review contract   | `REVIEW.md`                                    | By every reviewer, on review       |
| Tracking contract | `TRACKING.md`                                  | By the tracker-facing skills       |
| Rule detail       | the host's `.claude/docs/rules/`, `practices/` | On demand, per changed path        |
| Lane catalogues   | the host's `.claude/docs/review/`              | By the lane that owns each         |
| Skills            | `skills/*/SKILL.md`                            | Description always, body on invoke |
| Review lanes      | the host's `.claude/agents/*.md`               | On delegate                        |
| Subagents         | `agents/*.md`                                  | On delegate                        |

The always-loaded core file is a routing table plus the invariants that fail _silently_,
and that last phrase is the criterion for earning a place in it: the thing compiles, lints
and typechecks while being wrong. A core file that restates the rule files costs twice. It
is paid for on every session whether or not the work touches the area, and the same rule
then has to be edited in two places.

Rules and practices are two corpora rather than one because they answer different
questions on different clocks. Rules say whether code fits this repository's architecture
and change when the owner changes their mind. Practices say whether code uses a library
the way the library intends, at the versions pinned, and go stale on the library's next
major release. Where they overlap, rules win.

## What lint holds, review does not repeat

A convention a machine can check is worth more in the editor than in a review report:
where a check runs decides whether it gets fixed far more than how accurate it is. So
anything mechanically checkable belongs in the host's lint configuration, the practices
README lists what is already enforced there, and the lanes are told to spend no attention
on it.

That makes a claim of lint coverage load-bearing, because reviewers stand down on the
strength of it. A rule documented as enforced and not actually enforced is checked by
nobody. Verify a claim against the configuration, by running the rule on a file that
violates it, not against the sentence that makes the claim. A rule that is silently inert
passes lint perfectly.

What stays with review is what needs judgment or the whole project in view: whether a unit
does one thing, which layer a file belongs to, whether something earned promotion on its
second consumer.

## The seam between the plugin and the host

The plugin holds the method: how a spec is interviewed, how a ticket is picked up, how a
finding is reported and verified. The host repository holds everything that is true only
of that repository: its rules and practices, one catalogue per review lane, and a manifest
naming its tracker, forge, gates and scopes. Skills inject the manifest at load time and
name a value by its path rather than quoting it, because injection cannot be skipped and a
quoted value goes stale in every file that quotes it.

The review lanes are split the same way. An agent file is the half that would be the same
in any repo with that lane: what the lane owns, what it leaves to other lanes, its
procedure and its severity vocabulary. The host's catalogue is the half that is not: the
invariants, the auth-surface paths, the greps, the sanctioned forms, and the arrangements
that read as wrong and are deliberate. Both halves live in the host — see § The lanes
live in the host, below. A catalogue never records the current state of the code as a
standing fact. Every such line is right on the day it is written and wrong on some later
day nobody notices, and a lane that trusts it then reviews the code against a description
of the code. A deliberate arrangement is a pointer to the doc that mandates it, checked
each run.

## The lanes live in the host

The first release shipped six lane agents with the plugin and the orchestrator named them
one by one. That put the wrong half of each lane on the wrong side of the seam. Which
lanes a repo needs is a property of the repo: a backend-only service has no frontend
practices lane, a repo with no auth surface has no security lane, and a repo whose
architecture has one load-bearing invariant nobody else shares wants a lane for exactly
that. Six fixed names could only be switched off, never added to, and a host that wanted
a seventh had nowhere to put it that the orchestrator would see.

So the plugin ships one lane, `basic-reviewer`, which reviews against whatever rules the
host wrote down plus ordinary bugs, and is deliberately the boilerplate as well as a
runnable agent. A host's lanes are copies of it, narrowed to one question each, in its
own `.claude/agents/`, and its manifest lists them in the order the report should read.
`full-review` walks that list; it knows no lane by name. `implement-reviewer` makes the
copy, the catalogue and the manifest entry in one pass, so adding a lane costs what
writing a catalogue always did.

Two mechanics made this possible, both verified in a real session rather than from the
docs. A host agent spawns by its bare name beside the plugin's, with no collision, since
plugin agents carry the plugin prefix. And a host agent can preload a plugin skill, body
and all, including that skill's dynamic injection: `REVIEW.md` reaches a host lane
through `review-contract`, which injects the file at load time, so the host never copies
the contract and never holds a path into the plugin. `${CLAUDE_PLUGIN_ROOT}` is not
substituted inside a host agent, which is why the path could not simply be linked.

The cost is the first adoption step: a new host writes its lanes rather than inheriting
six. The plugin's own evals pay it too — an eval run loads nothing from the fixture's
`.claude/agents/`, so the fixture's manifest names `klein-sdlc:basic-reviewer`, which is
also what a fresh host does before its first real lane exists.

Rejected: keeping the six as reference templates under the plugin. One boilerplate that is
also a working lane is simpler to keep correct than seven files, and a host that wants a
structure lane writes a better one from its own rules than from a generic copy.

What the contract keeps is therefore lane-independent: the bit, the gap rule, the bars a
blocking tier must clear, the procedure, verification and convergence. Each lane's own
severity table says which of its tiers block, and that column is the only place the
default lives.

## The blocking bit, and why there is no cap

Each lane keeps its own severity vocabulary, because a structural `drift` and a design
`drift` are not the same claim. What none of those scales answered was the reader's actual
question: does this stop the change? So every finding carries one bit ahead of its
severity, borrowed from Conventional Comments: `(blocking)`, `(non-blocking)` or
`(if-minor)`.

The criterion for a tier blocking by default is how often that class of finding is wrong,
not how much it matters when it is right. A blocking check that is frequently wrong
poisons trust in every finding beside it. Tiers checkable against a document clear the
bar. Design `defect` blocks too, against the criterion's obvious reading, because the
design rulebook defines a defect operationally rather than as taste and the evidence bar
holds its false-positive rate down. If design findings start arriving wrong, tighten the
bar, not the tier.

A numeric cap on findings per review was considered and rejected. The evidence for caps
comes from review bots posting inline at organisational scale, where the recipient triages
a queue they did not ask for. Here the author runs the review before pushing, intending to
act on it, and a cap would withhold true findings behind a count. Volume is controlled by
excluding low-value classes instead: the evidence bar, the skip paths, and re-review
convergence.

## Scope is the changed file, not the changed hunk

"Touched code follows the rule" was being read as touched lines, which made every legacy
backlog permanent: a file edited fifty times stayed half-converted forever because no
single edit owned the rest of it. So touched means the file. A pre-existing violation in a
file already in the diff is a finding, and an established pattern widens the fix rather
than excusing the instance. Precedent can inform severity or phrasing; it never converts
a defect into a non-finding. Files not in the diff stay out, with no exception for a large
file touched for a one-line fix. Some diffs get bigger than the change that prompted them,
and that cost is accepted.

## One correctness lane, two tiers

Correctness was first split: the repo's own invariants to a lane, ordinary bugs to a
general-purpose reviewer run separately. The split cost more than it bought. The second
command was the one that got skipped, and the boundary had to be adjudicated per finding,
which spends a reviewer's judgment in the wrong place. One lane now owns correctness end
to end. A `breach` cites the rule whose contract the code breaks; a `bug` cites the line and
the input that breaks it. Both block on the same bar: name the concrete failure, or it is a
`latent`. The tiers stay distinct because they are found differently, one by reading a
document and one by reading code, and collapsing them would lose the instruction to open
the rule before reporting against it. That instruction is what stops the lane reporting a
deliberate counter-intuitive choice as a defect, which is the worst failure available to
it.

## Verification is blind, single-pass, and biased against the finding

The orchestrator resolves the diff once, runs the gates once, and passes the paths down,
so parallel lanes review the same thing and do not race each other through the build
cache. Each lane keeps a fallback for standalone use.

Between finding and report sits `finding-verifier`: one fresh-context spawn per finding,
returning `confirmed`, `refuted` or `unsubstantiated`. Its constraints are the design, not
style, and each is the difference between a stage that helps and one that makes things
worse:

- **The verifier gets the claim and never the reasoning or the review prompt.** A fresh
  reader given only the artefact beat every alternative tested. The artefact plus the
  generating prompt did worse, same-session self-review worse again, and a second
  self-review pass worst of all, at over 40% more false positives than the best condition.
- **One pass, not a dialogue.** Multi-turn verification raised recall slightly while
  producing over 60% more false positives and collapsing precision by a third.
- **Disagreement carries evidence.** A naive reviewer-plus-critic loop scored worse than a
  single reviewer, because the critic capitulates to a confident rebuttal. Two of the three
  verdicts require a citation.
- **Unreachable evidence keeps the finding.** The default stance is that a finding is a
  false positive, but `unsubstantiated` exists so that "I could not check" is not a silent
  deletion channel. Such a finding survives and loses only its blocking bit.
- **Only a written rule refutes a finding, never other code doing the same thing.** Most of
  an unfiltered reviewer's noise is true-but-unwanted, and the obvious fix, dropping a
  finding the codebase contradicts, would quietly repeal the file-scope rule above.

The stage is on probation. Multi-agent scaffolds routinely lose to sampling one agent more
times at equal cost, and that matched-budget comparison has not been run here. Whichever
way it goes, record it in this file rather than quietly keeping or dropping the stage.

## Security fires on a path list, not an area

A built-in security command cannot occupy a lane: it is not a subagent the orchestrator
can spawn, it re-derives its own target, and it reports against none of this contract. So
a host with an auth surface declares a security lane of its own — `hole` / `weakening` /
`exposure gap`, where a `hole` earns its blocking bit by walking the path in: which caller,
which asset, under what conditions.

Its trigger is a short list of specific files and narrow globs in the host's catalogue,
not a whole tree — the manifest's `"catalogue"` trigger, which any narrow-surface lane
can use. Narrowness is what keeps a specialist lane worth reading: volume stays
low, so its findings keep their credibility. The list lives in one place, the catalogue,
and the orchestrator points at it rather than keeping a copy. One overlap with the
correctness lane is deliberate: an authorization check enforced in a router and not in the
service is on both catalogues, found from the reachability side and the invariant side.
A double report is the signal working, not a duplicate to dedupe.

## Gaps go to a ledger, counted by grep

Every lane can raise a gap, code that is reasonable and no rule covers, and every lane is
forbidden from acting on one, because changing the rules is the owner's call. Without a
ledger the loop ended there: no lane holds a write tool, so the same gap raised twice
months apart was two forgotten sentences. The orchestrator appends to `rule-gaps.md` as its
last step, after the report is delivered, so a failed write cannot swallow a finished
review.

The `Occurrences` field is a command plus a dated count, never a bare number. A frozen
count rots silently; storing the grep makes refreshing cheap and rot visible. Graduation
runs on two axes, how often the pattern occurs in the code and how often a check would be
wrong, and never on how many times the comment was made. "Said twice in review, therefore
a rule" is folklore. Graduated and rejected entries stay in the file, because "we looked at
this and said no" is the only thing that stops a gap being re-raised forever.

## The skill chain

`write-spec` → `refine-spec` → `spec-to-stories` → `story-to-tasks` → `whats-next` →
`implement-ticket` → `full-review` → `commit-and-pr`, and the order carries weight: refinement changes
behaviour, and behaviour changed after planning invalidates the plan. `report-bug` is the
other way onto the board, filing first and diagnosing second on request, so a bug found
mid-task costs a minute to record rather than ten.

`whats-next` never reads the codebase, which keeps it cheap enough to run casually, and
never writes to the board, because marking a ticket started is `implement-ticket`'s job
once the user has actually chosen. `implement-ticket` stops short of branching or
committing: the method branches at commit time, so the two stay separate skills rather
than one that does everything.

The spec template is a file, and `write-spec` reads it rather than carrying a copy of its
structure. The first version mirrored the section list into the skill, which made it a
second source of truth, and it drifted. The second fetched a template document live from
the tracker, which fixed the drift and made the plugin unusable to anyone without that
document: an adopter got the skills and a manifest key pointing at nothing. The template
now ships as `templates/spec-template.md`, with a host free to name its own at
`docs.specTemplate`. There is still one source per host, which is what the live fetch was
protecting.

## The tracking contract ships with the plugin

The tracking conventions and the reasoning in this file both used to live as documents in
the tracker of the project the plugin was extracted from, reached through manifest keys.
That was wrong twice over. The conventions are not a host's to vary: the skills implement
them, so a host that wrote different ones would have skills that ignored its document. And
a document in one workspace's tracker is readable only by that workspace, so every other
adopter was told to read something they could not open.

So the conventions are `TRACKING.md`, beside `REVIEW.md` and for the same reason: a
contract several skills read belongs in one file they all point at. It names nothing of
the host's by value. Everything project-specific stays in the manifest.

The rule behind both moves: **whatever the plugin needs in order to work ships in the
plugin.** A host's tracker holds the host's work, never the method.

## Priority is scoped to its siblings

`spec-to-stories` used to publish every issue without a priority while telling the user
that priority was how work gets ranked, and `whats-next` then broke ties on a field that
was empty across the board.

`spec-to-stories` and `story-to-tasks` now propose one each, and the user corrects it before anything is published. It is
proposed rather than asked for because a recommendation lets the user accept a whole
breakdown in a word, the same reasoning as the interview loop.

A task's priority is deliberately not on the same scale as a story's. It ranks the task
against the other tasks of its story and says which slice to pick up first. The
alternative, one board-wide scale, was rejected because it has no good answer for a task
under a story of a different priority: either every task copies its story, and the field
carries no information, or tasks differ from their story, and a board sorted by priority
interleaves slices of unrelated stories. Scoping the field to the story keeps both
readings useful. The story's priority places the work on the board; the task's orders it
once someone is inside the story.

`whats-next` therefore compares only top-level priorities when it ranks batches, and its
script prints the two under different keys so that a task's value cannot be read as a
board-wide one by accident.

Priority never stands in for a dependency. A hard dependency is a blocked-by relation, a
blocker is never ranked below what it blocks, and priority orders only what the relations
leave free.

## The board scripts bypass the tracker's MCP

`whats-next` and `linear-stats` query the tracker's API directly through plain scripts.
The MCP cannot express "not completed and not canceled" in one call and returns no
relations or attachments, which is most of what `whats-next` reasons over; one script call
replaces a round trip per issue. They also keep working without a live MCP session.

## Onboarding is for a person, and ships for real

An agent already has the host's instructions and the core rules loaded, so a skill
restating them would be one more copy of a description that exists twice already.
`onboarding` is for a newcomer, and it splits from the host's own setup guide on machine
versus method: getting a clone running is the host's, because only the host knows its
first-run sequence.

It invokes each skill rather than narrating it, since a copy of their steps would go stale
on the next change to any of them, and it ships a real ticket, because a dry run teaches
the mechanics and none of the stakes. The newcomer types `whats-next` themselves. The
ticket is chosen against a good-first-ticket filter rather than `whats-next`'s own, which
optimises for the next coherent batch and is not the same thing.

It describes how a spec becomes stories and tasks without running that half. Writing a
spec is a long interview and slicing one publishes issues, and neither is a first-day
exercise. The exception is an empty board, where there is no first ticket and the honest
next step is the spec.

It states nothing about the host from memory. Whether tests travel with a change, whether
CI exists, which lanes have a catalogue: each is read from the host before it is said.

## Manual QA judges against the spec's own standard

`manual-qa-engineer` judges the built interface against the same UX floor `refine-spec`
holds a spec to, rather than a second standard of its own. A state-coverage gap found at
spec time and the same gap found in the running app are one finding caught at two
different costs.

`unverified` is a severity level, not an absence of one. Some failure states cannot be
forced from a browser, and the agent is required to name them rather than let an
unreachable state read as a pass. It reports only: fixing is the implementer's, and filing
is `report-bug`, which needs a human confirmation a subagent cannot give.

## Ticket ids in skill files are placeholders

Every illustrative id in a skill or agent is `<prefix>-XX`, never a real one. The
tracker's forge integration links and transitions any id-shaped text it finds in a PR
title or body regardless of context, so a real id quoted as an example can reopen a
shipped ticket when the file's contents end up in a PR description.

The interview loop in the spec skills, a design tree worked in rounds with a
recommendation attached to each question, and the vertical-slicing and quiz-before-publish
steps, are adapted from MIT-licensed work credited in `NOTICE.md`.

## Stories and tasks are two skills

`spec-to-stories` used to carry both passes, stories from a spec and tasks from one story,
and said they were "deliberately far apart in time". One skill for two moments meant every
run had to work out which pass it was in, and finishing pass 1 sat one sentence away from
starting pass 2 on the whole backlog, which is the thing the tracking contract forbids. Two
skills make the gap structural: `spec-to-stories` never offers to continue into tasks, and
`story-to-tasks` takes exactly one named story.

## `deliver-ticket`: an agent team, with roles the host can replace

`implement-ticket` builds in one context, because the driver needs the whole picture to
keep the layers consistent. `deliver-ticket` moves that picture into a written plan
instead: the architect cuts the work into units that own disjoint files and declare the
exact signatures they provide, a fresh plan reviewer checks the cut before anything is
built, and developers then build the units in parallel in the one checkout. Ownership is
enforced by checking `git status` against the plan after each wave; the repo-wide gates
run only in the orchestrator, because a developer running them would race the others. It
was proven in a host repository before it moved here.

Each role is resolved through the manifest's optional `roles` block, falling back to the
plugin's generic agent. The alternative, using a host agent whenever a file with the
role's name exists in `.claude/agents/`, was rejected: it is implicit, and a host would
get an override it never chose just by owning a file called `developer.md`. A role the
manifest names but which does not exist stops the run rather than falling back, for the
same reason.

QA is the one phase that starts the app, and it does so through the QA catalogue's launch
command and health check, so the plugin carries no idea of how any host runs. Developers
and the babysitter never start servers.

The plugin used to forbid starting a dev server anywhere, and every skill that needed the
app asked the user to start it. That is lifted everywhere at once — `implement-ticket`,
`report-bug`, `manual-qa-engineer`, `onboarding` — under one rule: reuse what the health
check finds, otherwise start it with the catalogue's launch command, and stop only what
you started. The user's own server is never killed.

The plan never passes through the orchestrator's context: the architect writes it to the
run directory and returns a summary, and reviews travel as file paths. The orchestrator is
the context that must last to the last merge, so it holds pointers, not documents. The
same reasoning keeps `babysit`'s CI watch, failed logs and comment fetches filtered to
what it acts on.

Rejected: a Workflow script (deterministic, but it runs in the background, which makes the
approval stops awkward, and it costs more); a worktree per developer (isolation bought with
a merge-back, and the gates mean nothing until it happens); fully autonomous by default (a
plan or a commit the user has not seen).

`--worktree` is the other kind: one worktree for the whole run, every agent in it, so the
ownership check and the gates work exactly as in the main checkout and nothing merges
back. What it buys is the main checkout — the user keeps working there, and two runs can
go at once. It is a flag, not the default, because it costs a dependency install and an
env-file copy per run, and because QA's dev server binds the same ports whichever checkout
it serves: a server already up belongs to another checkout, so the run stops rather than
QA-ing the wrong code. With the base branch checked out in the main checkout, git will not
check it out again in the worktree; `commit-and-pr` and `babysit` therefore work from
`origin/<base>` there, each in its own § In a worktree, rather than `deliver-ticket`
passing them a workaround.

### Sizing a ticket before the plan

The full team is nine or more agents whatever the ticket, and on a one-file fix most of
them buy nothing. The orchestrator therefore sizes the ticket in phase 0 and picks a
profile: `s` drops the architect and the plan review and has one developer build from a
brief, and verifies only blocking review findings; `m` keeps one plan review round; `l`
is the full run. Gates, review lanes, QA and the babysitter run under every profile —
they are where a wrong estimate gets caught.

The estimate is made once, before the plan, because that is the only point where it can
save the architect. Re-sizing after the plan was rejected: the plan's file list is a
better measure, but by then the most expensive part of a small run has already been paid
for. The estimate is rough by design, so two floors keep it from cheapening the wrong
ticket: a path in `delivery.riskPaths` and a criterion that leaves a decision open both
force `m` at least. An `s` build that ends up larger than `s` widens its review to `m`'s
rather than stopping. A large ticket proceeds as before; splitting it is the user's call,
not the run's. The limits and the model per role and profile are in the manifest, because
what counts as small differs by host.

`implement-ticket`'s pointer used to stand in for this: "for a small ticket, use
implement-ticket". It had no criteria and no point in the run where it was checked, and
it ended before the PR, so a user who wanted a merged PR paid for the full team anyway.

### Gates on CI, and runs without QA

`--no-local-gates` makes the PR's CI the gate: locally only `localGates` run, a fast subset
such as the format check, and the babysitter's wait on the CI is mandatory. It exists for
hosts where the full gates are slow or unreliable on a developer machine — parallel
sessions' test suites starving each other — and the CI runs the same commands on a clean
runner for every push. A red CI goes back to the developer owning the files, as a failed
local gate does, because that developer still holds the context; the babysitter stops,
hands the failure back, and is continued to push the fix. The price is that the review and
QA see code no repo-wide lint, typecheck or test has passed, and failures surface as the
babysitter's fix rounds, under its cap.

It was first a host-side variant skill that overrode `deliver-ticket` by phase and step
number, which breaks silently on every renumbering. A flag keeps the overrides next to the
text they change. `full-review` records the gates it did not run as left to CI rather than
not run, so a lane does not read a missing lint output as a missing gate, nor run the gate
itself.

`--no-qa` skips phase 8 for a run whose UI change the user will check themselves. It is
explicit and reported everywhere the QA result would be, and `--decide` does not imply it:
deciding for the user is about questions, not about dropping a check.

## Decide mode, and what it must leave behind

`--decide` lets a run take its own recommendations instead of waiting, in `write-spec`,
`refine-spec`, `deliver-ticket` and `babysit`. It never removes a stop that needs
something only the user has: the purpose of a feature, a login, a dirty tree, a failure
left after its cap. And it never decides silently: every question is still written down,
and the run ends with a review listing each one with the answer taken, who took it and
why. The spec skills also leave each decided answer under **Open questions** as
`Decided provisionally`, because the chat is gone after the session and the spec is what
gets read later. `spec-to-stories` raises those again before planning on them.

## Review-sized PRs

`commit-and-pr` splits by concern, and now by size: about 400 changed lines and about 15
files per PR, generated files excluded. Review quality drops sharply past a few hundred
lines; reviewers start skimming. Claude docs are always apart from code, because "is the
rule right?" and "does the code follow it?" are different reviews.

Every piece must pass the gates and merge on its own, so pieces are cut only at seams where
that holds, and each is verified with the other pieces stashed out of the tree. Stacked PRs
were rejected: each needs retargeting after the one below it merges, and a babysitter
merging in order would have to manage that. A piece that won't split along a clean seam
stays whole and says it is oversized. Only the last PR of a ticket's set says `Fixes`; the
rest say `Refs`, so the ticket closes when the work is whole.

## `babysit` syncs the base on a conflict, not on every landing

`babysit` used to merge the base into the PR branch whenever the branch was behind, and to
merge only a head that contained the base as just fetched. On a busy base each landing
made the branch behind again, so each meant a merge and another full CI run; a docs-only
PR in a host took three runs of 15–20 minutes. With no branch protection requiring it, the
chase bought nothing: a GitHub `pull_request` run with the default checkout already tests
`refs/pull/<n>/merge`, the head merged with the base of its moment, and `mergeable` says
the squash still applies.

So the base is merged only on a conflict, when the forge reports `BEHIND`, when the CI
tests the head alone (a checkout pinned to the head SHA, a `push` run, a CI whose checkout
cannot be read), or when the host sets `forge.syncBaseBeforeMerge: "always"` to keep
strictly up-to-date merges. The accepted risk is a semantic conflict between the PR and a
landing made after its CI run started; `always` is the setting for a host that will not
take it.

## Untracked files are part of the diff

`full-review` reviewed `git diff base...HEAD` plus `git diff HEAD`, and neither shows an
untracked file. A new file nobody had staged — which is every new file `implement-ticket`
and `deliver-ticket` write, since neither commits — reached no lane. The orchestrator now
appends each untracked file as a diff against `/dev/null`, and a lane resolving its own
diff reads every `??` file in `git status` whole. `git add -N` would have put them in
`git diff` too, but it writes to the index, and `commit-and-pr` stages and stashes by
index later.

## Fixed paths and manifest keys

`.claude/rules/core.md`, `.claude/docs/rules/`, `.claude/docs/practices/` and
`.claude/docs/rule-gaps.md` are read at fixed paths throughout, while the manifest carried
`docs.rules` and `docs.practices` as if they could vary. They could not: a host that set
another value would have had every lane read the wrong place without a word. Rewiring the
whole plugin to the keys was rejected — `core.md` cannot move anyway, since Claude Code
loads `.claude/rules/` from where it is, and no host has needed another location. The
schema now pins the two keys to their fixed values, so a host that sets anything else
fails validation instead of failing silently.

## Descriptions are paid on every turn

A skill's or agent's description is in context in every session, whether it fires or not.
So it says what the thing does and the phrases that should trigger it, and nothing else:
not the procedure, not the flags, not which other skill spawns an agent. `deliver-ticket`'s
first description ran past the 1,024-character limit by listing its phases and flags.

