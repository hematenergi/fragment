# Changelog

## Unreleased

## 0.7.1 — 2026-12-10

### Fixed

- The shipped `secrets` job failed on every push in repositories owned by an
  organisation: `gitleaks-action` requires a licence key there, so nothing was
  scanned. The job now runs a pinned, checksum-verified gitleaks program, which
  needs no key and no `pull-requests` permission. Existing adopters must copy the
  new `secrets` job into their workflow.

## 0.7.0 — 2026-11-03

### Added

- `install.sh --local` installs the ordinary harness in an ignored `.fragment/`
  directory without editing host tracked files, front doors or CI. Ignore rules
  live in Git's local `info/exclude`, including for linked host worktrees.
- Local context has independent Git history without a remote. `local-mode.sh
  check` validates host changes and handoff structure; `local-mode.sh close`
  saves the next baseline only after the canonical guard succeeds.
- Host changes include HEAD, staged and unstaged diffs, and untracked file
  contents. An old handoff or a date-only edit cannot satisfy a later changed
  snapshot. Application diffs are hashed rather than stored in the context.
- Explicit agent-entry, backup, removal and worktree guidance. Existing local
  installations are preserved; local upgrade is not supported in this release.
- Private commits honor configured Git hooks and signing settings and start
  with the host's author identity when one is configured.

### Limits

Local checks do not provide shared CI enforcement or prove application
correctness. Each clone/worktree needs its own context and backup. The benchmark
remains incomplete; no time or token savings are claimed.

## 0.6.2 — 2026-10-11

### Fixed

- Automatic STATE pruning now finds dated entries across all sections, even
  when handoff sections follow the session log.
- If dated history alone cannot meet the budget, rows linked to plans whose
  matching frontmatter status is `done` or `superseded` can be archived, then
  `parked` rows if needed. Active, missing and mismatched plans stay hot; all
  removed text remains in the linked archive.
- Keep the newest dated record hot while older history and terminal plan rows
  can satisfy the 12,000-byte budget.
- Rebase relative Markdown links in archived entries so links remain connected
  in the vault graph.

### Benchmark status

The benchmark remains incomplete. There is no valid score or
tokens-to-competent result, and this release makes no performance claim.

## 0.6.1 — 2026-10-11

### Fixed

- STATE pruning now runs after a successful local `docs-check.sh` close. It
  keeps STATE within 12,000 UTF-8 bytes by archiving the oldest dated session
  records, preserves every record, and links the archive from hot STATE.
- Date order, not file position, determines which dated records move to the
  archive. CI comparisons, inventory runs and failed checks stay read-only.
- `install.sh --upgrade` updates only a recognized, unmodified pruning helper
  and adds it when missing; customized copies remain untouched.

### Benchmark status

The benchmark remains incomplete. There is no valid score or
tokens-to-competent result, and this release makes no performance claim.

## 0.6.0 — 2026-10-10

### Added

- Deterministic context tools: `recall.sh` ranks decisions and lessons by tags,
  titles and body matches; `state-prune.sh` archives older STATE session history
  with an explicit apply step; `load-context.sh` emits STATE plus ranked whole
  records under a conservative byte upper bound for a requested token budget.
- New decision and lesson records can use inline `tags: [topic, system]`
  frontmatter. Existing untagged records remain searchable, with no automatic
  adopter-file migration.

### Fixes

- Context commands now detect Windows directory-junction aliases when checking
  repository paths, closing a Git Bash bypass of the checkout boundary.
- `docs.yml` `secrets` job now grants `pull-requests: read`. On pull requests
  gitleaks-action lists the PR's commits; with only `contents: read` it got a
  403 and failed every PR while passing on push. Adopters: `install.sh` never
  overwrites an existing workflow, so add the two-line `permissions` block to
  your `.github/workflows/docs.yml` by hand. Found adopting Fragment in Kidney.

### Benchmark status

The Gemini benchmark is incomplete in this release. Its R4 Medulla calibration
stopped at the Free Tier daily request limit after 11 successful responses; the
quiz and task did not complete, so there is no valid score or tokens-to-competent
result. This release makes no benchmark-improvement claim. Follow-up benchmark
results will be published separately. Gemini Free Tier content may be used by
Google to improve its products.

## 0.5.0 — 2026-09-09

### Migration — session evidence now includes code changes

Local checks now include pending code and documentation changes. Record results
in STATE or select the affected checkout destinations with `--handoff`; metadata
alone does not count. Use explicit Git pathspecs to scope generated or parallel
work. CI must provide its actual comparison base; unavailable bases fail instead
of silently falling back to another commit.

The guard upgrade preserves custom protocols and workflows. Review the source
role and CI guidance deliberately when adopting this release. Date/size clues
remain available with `--inventory` and no longer consume warning budgets.

### Changes

- Historical review-date and size clues move to `--inventory`, outside warning
  budgets. Daily checks focus on core, open work, changed docs and contracts
  selected with `--check-doc`; adopting a mature repo needs no historical bulk
  migration or dummy fragment.
- Local session checks cover staged, unstaged and new non-ignored work; CI uses
  the explicit `BASE_REF` range and fails invalid bases. Git pathspecs select
  scope; `--worktree` includes pending changes against a chosen base.
- Repeatable `--handoff` selects affected checkout evidence destinations. Body
  changes replace the English-heading/middle-dot log heuristic. GREEN reports
  structural evidence and its limits, with no unconditional closing question.
- Source-role guidance covers existing daily formats, authority, permissions,
  rollover, partial updates, retries and portable decisions. Review these
  changes in user-owned protocols/workflows during upgrade; see
  [migration guidance](docs/continuity.md#migrating-an-existing-install).
- The installer no longer treats a matching version string as proof that a
  guard's bytes match upstream. `--upgrade` also leaves absent optional templates
  absent, so a guard upgrade cannot reinstall documentation a team omitted.

## 0.4.0 — 2026-09-09

### Added — an upgrade path that does not erase the team

`bash install.sh --upgrade /path/to/repo` now updates
`scripts/docs-check.sh` when, and only when, it is byte-for-byte a recognised
Fragment guard from 0.1.0 through 0.3.0. The installer reports every other
existing file as retained for manual merge. A customised or unrecognised guard
is never overwritten; the output names it and explains why it stayed put.

`--dry-run --upgrade` previews the exact result without touching the target.
This is deliberately a guard-only upgrade: templates are designed to be
customised, while the guard is the shared component that needs a safe route
forward.

## 0.3.0 — 2026-09-09

### Upgrading from 0.2.0 — every parked fragment needs a reason

`status: parked` now requires a `reason:` in the frontmatter, and the new
`status: superseded` requires a `superseded-by:`. Existing parked fragments will
fail until you add one line each. That is the whole migration.

### Added — somewhere to put a fragment the world overtook

Most fragments do not end by being finished. They get overtaken by work that
happened elsewhere, or they stop mattering. Until now the vocabulary had nowhere
to say so: `done` demands ticked boxes and pasted commands, which work done
outside the fragment cannot supply, and `parked` demanded nothing at all.

- **`superseded` joins the fragment lifecycle**, and must name what replaced it
  in `superseded-by:` — another fragment, a ticket, a commit. A superseded file
  with no pointer is a dead end, which is the thing this repo exists to prevent.
  It applies to documents too, where the same promise was already being made in
  the glossary and never enforced.
- **`parked` now costs a `reason:`.** It used to demand nothing, which made it
  the cheapest way for anyone — an agent most of all — to turn a red board
  green: park everything, explain nothing. The guard's own error message
  suggested it ("or park the fragment and say why") while never checking that a
  why was written.
- **A `todo` nobody has verified for 30 days now warns**, with `STALE_TODO_DAYS`
  to change the threshold. A queue nobody revisits is not a queue; this is what
  surfaces the fragments that were quietly overtaken, instead of leaving them to
  look like work that is still coming.

  It measures `last-verified`, not the file's commit date. The first cut of this
  check used the commit date and never fired once, in the one repository using
  Fragment for real — a rename, a formatting pass or a frontmatter sweep touches
  every fragment at once and resets the whole queue's clock, and one such commit
  had landed the week before. `last-verified` is the only field here whose
  meaning is a human confirming the document is still true, which makes it the
  only one a mechanical commit cannot bump honestly. The check needs no git at
  all now. Written up in `docs/lessons/measuring-touch-instead-of-review.md`.

### Added — Fragment uses Fragment

Until now `docs/` here held a single file and the guard was never pointed at the
repository that ships it. Every defect found so far had to be found in somebody
else's project first — including the status-vocabulary bug in 0.2.0 and the
staleness measurement above.

- **The harness is installed into its own root**: `docs/STATE.md` as the board,
  `docs/plans/` carrying the four open items as real fragments, `docs/decisions/`
  and `docs/lessons/`, and the shipped `docs.yml` workflow running the guard on
  every push. Core and fragment-workflow tiers only — no non-engineer layer, no
  runbooks, no research, because the README's own advice says to strip what does
  not apply.
- `scripts/docs-check.sh` is a third byte-identical copy of the canonical guard,
  with a test that fails if it drifts.
- The session ritual now applies here: a change touching `docs/` that leaves
  `docs/STATE.md` alone fails the build.

**It found something on the first run.** gitleaks — part of the workflow Fragment
ships — flags `tests/run.sh`, which carries a fake AWS key id and a fake GitHub
token because the guard's secret tripwire has to be tested against something
secret-shaped. `.gitleaks.toml` exempts that one file, and the shipped workflow
now warns adopters that a repository testing a detector needs to allowlist the
path rather than pin a fingerprint.

### Fixed — main was red, and only CI knew

`origin/main` had been failing since `266f08c`, and 0.2.0 was tagged and
released on top of a red build. The cause was one word: `done` sitting
unquoted in a `for` list in `tests/run.sh`, which shellcheck reads as the
loop's closing keyword (SC1010). Bash runs it correctly — all four iterations
happen — so no test was silently lost. It was purely a lint failure, and it
still stopped the build.

- **`tests/run.sh` now runs shellcheck itself**, with the same invocation CI
  uses. shellcheck was enforced in exactly one place, and that place was not
  the one anybody looks at before pushing — which is this project's own
  argument about single points of enforcement, pointed the wrong way.
- A missing shellcheck prints a visible `SKIP` rather than failing. The suite's
  one hard rule is that it needs nothing beyond `bash` and `git`, and making
  the tests unrunnable without a linter to enforce a linter would break it.

### Changed

- The two status vocabularies are now written once and everything derives from
  them, including the board's accepted tokens. Adding `superseded` to the
  lifecycle without teaching the board about it would have recreated the 0.1.0
  defect exactly; a test now asserts the board can mirror every fragment status.

## 0.2.0 — 2026-09-09

### Upgrading from 0.1.0 — this one can turn an existing repo red

`status: active` on a fragment now **fails**, where 0.1.0 let it warn forever.
If your `docs/plans/` has fragments marked `active`, `draft` or `superseded`,
they will each raise an error until you move them onto the fragment lifecycle:
`todo`, `in-progress`, `done` or `parked`. A fragment being worked on right now
is `in-progress`.

That is the point — those fragments were never satisfiable before, so the red is
older than this release. But it arrives the moment you copy the new guard in,
and the installer does not overwrite files, so it arrives when you choose.

### Fixed — a fragment could declare a status it was then punished for

- **`status: active` on a fragment was impossible to satisfy.** The frontmatter
  check accepted `active`, `draft` and `superseded` on any document; the board
  check only recognised `todo`, `in-progress`, `done`, `parked`. So a fragment
  marked `active` either warned forever ("no row carries a `status` token") or,
  if you did add a row, failed with *"one of them is lying"* — blaming two files
  that were both telling the truth. No board edit could clear it; the only way
  out was to guess a different status.

  `HOW-WE-WORK.md` was teaching the wrong word: *"One **active** fragment at a
  time"*, when the lifecycle value is `in-progress`. That sentence is where the
  broken state came from in the repo Fragment was extracted from — eleven
  fragments marked `active`, eleven permanent warnings, and a board column
  filled with prose because no token fit.

  The two vocabularies are now enforced separately, at the file: documents are
  `active`/`draft`/`superseded`, fragments are `todo`/`in-progress`/`done`/`parked`.
  The error names the vocabulary it wanted instead of pointing at the board.

- **The tests could not have caught it.** Every fragment fixture used
  `status: todo` — the one value that worked. The suite now walks the whole
  vocabulary in both directions and asserts every legal fragment status can
  actually reach green.

- **`is_fragment()` is now the single definition of what a fragment is.** The
  vocabulary check and the board check used to describe that set separately.

### Added

- **`--version`**, on both the guard and the installer. An installed copy
  carries `FRAGMENT_VERSION`, so a repo that adopted Fragment months ago can be
  asked what it is running — previously nothing on disk recorded it.
- **`install.sh --dry-run`** — list what would be written, touch nothing.
- **Re-running the installer recognises an existing install** and names both
  versions, instead of looking like a fresh install that mostly skipped.
- **`DOCS_ROOT`** — documents no longer have to live in `docs/`. The path was
  hardcoded in about thirty places, which kept the guard out of every repo that
  had settled on another name, and out of monorepos entirely.
- **`--max-warnings N`** — fail when more than N warnings survive. Warnings
  still never fail the build on their own; this makes the count a ratchet once
  the backlog is down, so it stays something people read.

## 0.1.0 — 2026-08-28

The guard was audited against the private repo it was extracted from, and
against its own claims. Both found problems.

### Fixed — the guard was passing things it promised to catch

- **An untouched install used to come out green.** Every `<PLACEHOLDER>` intact,
  every `owner: unassigned`, every `last-verified: <YYYY-MM-DD>`, no fragments —
  green, exit 0. The README called the guard "your to-do list"; it was not one.
  It now fails until the install is genuinely finished, and names each thing.
- **Frontmatter was checked for key presence only.** `last-verified: banana`,
  `owner:` empty and `id:` empty all passed. Values are now validated;
  `last-verified` must be a real ISO date.
- **The session-ritual rule could be satisfied with two characters.** A line
  reading `- x ·` passed. It now has to look like a handoff, and says so with
  the offending line when it does not.
- **The staleness check never ran in CI.** It read filesystem mtime, which every
  `git clone` resets to now. It reads git commit dates now, and there is a test
  that clones the repo and asserts the warning survives.
- **Dangling links with an `#anchor` were skipped entirely.** Only bare `.md`
  links were checked.
- **`docs/plans/*.md` was not recursive**, so a third `in-progress` fragment in a
  subdirectory evaded the one-at-a-time rule.
- **The index check used the path as a regex**, so `.` matched any character.
- **A contradictory pair of messages** could print together: "STATE.md did not
  change" immediately followed by "STATE.md changed but...".
- **An unusable `BASE_REF`** — the all-zero SHA GitHub sends on the first push to
  a branch — silently skipped the ritual check and reported green. It now says
  it skipped, and the workflow falls back to `HEAD~1`.
- **`install.sh` with a non-existent target** resolved the destination to the
  empty string and attempted to copy the template into `/`.
- **Windows checkouts converted Markdown fixtures to CRLF**, so the guard's
  cross-platform suite failed before exercising the intended cases. Root
  attributes now keep shell and Markdown files on LF without dropping Windows CI.
- **The public example linked to documents that were not shipped.** Its complete
  documentation snapshot now runs through the guard as a regression case.

### Fixed — regressions introduced when the guard was extracted

Diffing against the origin repo found the open-source copy was *weaker* than the
version that earned the credibility:

- **A missing `CLAUDE.md`/`AGENTS.md` had been demoted from failure to warning.**
  Restored to a failure.
- **The public-identifier check had been dropped entirely.** It is restored, and
  it is currently firing on five files in the origin repo.

### Added

- `tests/run.sh` — 43 cases. The guard had none.
- `status: done` now means done: unticked checkboxes and a fragment that records
  no commands both fail. Language-independent by construction.
- Fragment `status:` is cross-checked against its row on the board. Two places
  claiming different things is the exact drift this project exists to prevent.
- `last-verified` is compared against the file's git history, and warns when the
  content is newer than its last review.
- Secret patterns for AWS key ids, GitHub tokens, Slack tokens and PEM private
  keys. The previous set caught 2 of 6 planted credentials.
- `scripts/docs-check.local.sh` — an extension point the guard sources if it
  exists. Domain-specific rules belong to the repo that needs them, not to
  everyone who installs this. The first pass at restoring the dropped
  public-identifier check put a domain-specific pattern in the shared script,
  which contradicted the one claim on the front page: stack-agnostic. It is now
  an example in `docs-check.local.sh.example` and the shipped guard has no
  opinion about any domain.
- gitleaks in the shipped CI workflow. The in-guard patterns are a tripwire; a
  half-built scanner that people trust is worse than none.
- `.gitattributes` — `eol=lf` for the shell script, and `merge=union` on
  `STATE.md` so two people appending on the same day do not conflict.
- `examples/online-shop/` — a complete filled-in repo, green, checked by CI,
  with a test that fails if its vendored copy of the guard ever drifts from the
  canonical one.
- `CASE-STUDY.md`, `CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md`, issue
  and PR templates, and CI for this repo on Linux, macOS and Windows/Git Bash.
