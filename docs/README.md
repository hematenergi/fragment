---
id: docs-index
title: Document index
status: active
owner: hematenergi
last-verified: 2026-10-11
---

# Document index

**Every file under `docs/` is listed on this page.** Anything unlisted is treated
as junk — `scripts/docs-check.sh` will find it. Registration means a markdown
link whose target is the file's path relative to `docs/`, exactly like the rows
below.

The one exception is `docs/_attic/`, which the guard ignores entirely.

> This repository runs its own guard against itself. `scripts/docs-check.sh` is a
> byte-identical copy of `../template/scripts/docs-check.sh`, and a test in
> `../tests/run.sh` fails if the two ever drift. See
> [`decisions/0001-one-canonical-guard-vendored-copies.md`](decisions/0001-one-canonical-guard-vendored-copies.md).

## Start and state

| File | What it is |
|---|---|
| [`STATE.md`](STATE.md) | **Where the work stands.** Read first, written last |
| [`AGENT-PROTOCOL.md`](AGENT-PROTOCOL.md) | The rules, for every agent and every human |
| [`continuity.md`](continuity.md) | Source roles, daily rollover, scoped checks and migration |
| [`why.md`](why.md) | Every rule in Fragment, and the failure that produced it |

## Fragments

| File | What it is |
|---|---|
| [`plans/README.md`](plans/README.md) | How fragments work |
| [`plans/00-template.md`](plans/00-template.md) | Template for a new one |
| [`plans/01-installer-cannot-upgrade.md`](plans/01-installer-cannot-upgrade.md) | `done` — an old install can upgrade its unmodified guard safely |
| [`plans/02-no-way-down-from-a-warning-pile.md`](plans/02-no-way-down-from-a-warning-pile.md) | `superseded` — 05 separates inventory from actionable warnings |
| [`plans/03-last-verified-is-the-loudest-rule.md`](plans/03-last-verified-is-the-loudest-rule.md) | `superseded` — 05 moves review to relevant claims when used |
| [`plans/04-version-written-by-hand.md`](plans/04-version-written-by-hand.md) | `todo` — seven places, one command |
| [`plans/05-continuity-without-administration.md`](plans/05-continuity-without-administration.md) | `done` — inventory, scoped handoff and source authority |
| [`plans/08-v06-context-features.md`](plans/08-v06-context-features.md) | `done` — deterministic retrieval, STATE pruning, and token-budgeted loading |
| [`plans/10-v06-release-before-benchmark.md`](plans/10-v06-release-before-benchmark.md) | `done` — v0.6.0 published with honest benchmark-pending notes |
| [`plans/11-site-production-evidence.md`](plans/11-site-production-evidence.md) | `done` — publish observed v0.5.0 production evidence on the homepage and README |
| [`plans/12-public-presence.md`](plans/12-public-presence.md) | `done` — distinct skill listing, install paths, package manifests, and aligned public metadata |
| [`plans/13-fix-skills-catalog-links.md`](plans/13-fix-skills-catalog-links.md) | `done` — public install pages link to the canonical skill source while skills.sh catalog data is stale |
| [`plans/14-restore-skills-presence.md`](plans/14-restore-skills-presence.md) | `done` — restore the skills.sh repository link and explain its stale entry |
| [`plans/15-restore-skills-sh-fragment-slug.md`](plans/15-restore-skills-sh-fragment-slug.md) | `done` — restore the `fragment` skill slug and verify the direct install page |
| [`plans/16-fragment-site-illustration.md`](plans/16-fragment-site-illustration.md) | `done` — add an original illustration to the homepage and canonical skill source |
| [`plans/17-fragment-copy-audit.md`](plans/17-fragment-copy-audit.md) | `done` — make Fragment's value clearer and keep internal research notes local |
| [`plans/18-automatic-state-pruning.md`](plans/18-automatic-state-pruning.md) | `done` — make STATE pruning automatic and budget-driven |
| [`plans/19-adopter-safe-state-pruning.md`](plans/19-adopter-safe-state-pruning.md) | `done` — make automatic STATE pruning work for adopters |
| [`plans/21-local-mode.md`](plans/21-local-mode.md) | `done` — v0.7.0 local installation and verified handoffs published |

## Decisions

| File | What it settles |
|---|---|
| [`decisions/README.md`](decisions/README.md) | Decision format and the next number |
| [`decisions/0001-one-canonical-guard-vendored-copies.md`](decisions/0001-one-canonical-guard-vendored-copies.md) | Three copies of the guard, checked by a test, never symlinked |
| [`decisions/0002-continuity-evidence-and-inventory.md`](decisions/0002-continuity-evidence-and-inventory.md) | Scope, structural evidence, inventory and source authority |
| [`decisions/0003-defer-benchmark-spend-until-v06-features.md`](decisions/0003-defer-benchmark-spend-until-v06-features.md) | Develop v0.6 features before API spending; keep the benchmark protocol frozen |
| [`decisions/0005-release-v06-with-benchmark-pending.md`](decisions/0005-release-v06-with-benchmark-pending.md) | Publish v0.6.0 from shipped feature evidence; follow with benchmark results |
| [`decisions/0006-keep-skills-platform-presence.md`](decisions/0006-keep-skills-platform-presence.md) | `superseded` — preserve the repository listing while the renamed skill was unavailable |
| [`decisions/0007-restore-skills-sh-fragment-slug.md`](decisions/0007-restore-skills-sh-fragment-slug.md) | Restore the single `fragment` skill slug for a direct skills.sh install page |
| [`decisions/0008-automatic-state-pruning.md`](decisions/0008-automatic-state-pruning.md) | `superseded` — original automatic STATE pruning behavior |
| [`decisions/0009-prune-state-across-sections.md`](decisions/0009-prune-state-across-sections.md) | Apply the STATE budget across sections and explicit terminal plan rows |
| [`decisions/0010-local-context-history.md`](decisions/0010-local-context-history.md) | Keep opt-in local context and its evidence history separate from the host repo |

## Lessons

| File | The rule it produced |
|---|---|
| [`lessons/README.md`](lessons/README.md) | Symptom → Root cause → Rule, and when to write one |
| [`lessons/silent-replacement-deleted-a-feature.md`](lessons/silent-replacement-deleted-a-feature.md) | Every automated replacement asserts that it landed |
| [`lessons/a-rule-enforced-only-in-ci.md`](lessons/a-rule-enforced-only-in-ci.md) | Anything CI can fail on, the local suite runs too |
| [`lessons/measuring-touch-instead-of-review.md`](lessons/measuring-touch-instead-of-review.md) | Name the question a proxy actually answers |
| [`lessons/the-secret-scanner-flagged-the-tests.md`](lessons/the-secret-scanner-flagged-the-tests.md) | A repo that tests a detector needs an allowlist for its fixtures |
| [`lessons/the-secret-scanner-never-ran.md`](lessons/the-secret-scanner-never-ran.md) | A red CI job nobody reads is not a check |
| [`lessons/history-is-not-session-evidence.md`](lessons/history-is-not-session-evidence.md) | A documentation clue is not a verified error or unfinished handoff |
| [`lessons/git-location-environment-overrides.md`](lessons/git-location-environment-overrides.md) | Reject inherited Git location overrides before changing private context |
| [`lessons/a-section-heading-is-not-a-history-boundary.md`](lessons/a-section-heading-is-not-a-history-boundary.md) | Search history across sections and corroborate terminal rows |
