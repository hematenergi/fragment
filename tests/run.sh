#!/usr/bin/env bash
# Fragment — tests for the guard.
#
# The guard is the load-bearing part of this repo. A guard nobody has seen fail
# is not trusted, and a guard nobody re-tests will quietly stop failing.
#
#   bash tests/run.sh
#
# Every case installs a clean template into a throwaway git repo, breaks exactly
# one thing, and asserts the guard's verdict.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
export NO_COLOR=1
TODAY=$(date '+%Y-%m-%d')

pass=0; failed=0
ok()   { printf '  ok    %s\n' "$1"; pass=$((pass+1)); }
bad()  { printf '  FAIL  %s\n' "$1"; failed=$((failed+1)); }

# --- a repo that the guard is happy with -----------------------------------
fixture() {
  d="$TMP/$1"; rm -rf "$d"; mkdir -p "$d"
  git -C "$d" init -q .
  git -C "$d" config user.email t@t; git -C "$d" config user.name t
  bash "$ROOT/install.sh" "$d" >/dev/null 2>&1

  # fill every <PLACEHOLDER> and stamp every date
  for f in "$d"/CLAUDE.md "$d"/AGENTS.md "$d"/START-HERE.md "$d"/docs/*.md "$d"/docs/*/*.md; do
    [ -f "$f" ] || continue
    perl -pi -e 's/<YYYY-MM-DD>/'"$TODAY"'/g; s/<[A-Z][^>]*>/filled in/g;' "$f"
  done
  perl -pi -e 's/^owner: unassigned$/owner: tester/' \
    "$d"/docs/AGENT-PROTOCOL.md "$d"/docs/STATE.md "$d"/docs/README.md

  # one real fragment, on the board and in the index
  cat > "$d/docs/plans/01-example.md" <<EOF
---
id: plan-01
title: "Example fragment"
status: todo
owner: tester
last-verified: $TODAY
depends-on: []
---

# 01 — Example fragment

## Work
- [ ] do the thing

## Done when
- [ ] the thing is done

## Validation

\`\`\`bash
echo ok
\`\`\`

## Session log
- \`$TODAY\` · tester · built the example · next: nothing
EOF
  printf '| 01 | [Example](plans/01-example.md) | `todo` | — |\n' >> "$d/docs/STATE.md"
  printf '| [`plans/01-example.md`](plans/01-example.md) | Example |\n' >> "$d/docs/README.md"

  git -C "$d" add -A >/dev/null 2>&1
  git -C "$d" commit -qm "fixture" >/dev/null 2>&1
  echo "$d"
}

# NOTE: this script runs under `set -o pipefail`, and the guard exits 1 by
# design. Never pipe its output straight into grep -- the pipeline would
# inherit the guard's exit code. Capture first, then match.
OUT=''; CODE=0
# The pre-existing cases isolate structural rules. Explicit HEAD compares an
# empty committed range; continuity.sh tests the real local default separately.
capture() {
  local comparison="${2:-}"
  if [ -z "$comparison" ] && git -C "$1" rev-parse --verify -q HEAD >/dev/null 2>&1; then comparison=HEAD; fi
  OUT=$( cd "$1" && BASE_REF="$comparison" bash scripts/docs-check.sh 2>&1 ); CODE=$?
}
# Avoid grep -q closing the pipe early: with pipefail that can make printf's
# SIGPIPE look like a missing match on macOS.
has()     { printf '%s\n' "$OUT" | grep -F -- "$1" >/dev/null; }
dump()    { printf '%s\n' "$OUT" | head -"${1:-6}" | sed 's/^/        /'; }

expect_fail()  { # dir, label, [substring], [base_ref]
  capture "$1" "${4:-}"
  if [ "$CODE" -ne 1 ]; then bad "$2  (expected FAILED, got exit $CODE)"; dump; return; fi
  if [ $# -lt 3 ] || has "$3"; then ok "$2"; else
    bad "$2  (failed, but not for the stated reason)"; dump; fi
}
expect_green() { # dir, label, [substring], [base_ref]
  capture "$1" "${4:-}"
  if [ "$CODE" -ne 0 ]; then bad "$2  (expected green, got exit $CODE)"; dump 8; return; fi
  if [ $# -lt 3 ] || has "$3"; then ok "$2"; else
    bad "$2  (green, but the expected line was absent)"; dump; fi
}
expect_warn() { expect_green "$1" "$2" "$3" "${4:-}"; }

echo "Fragment — guard tests"
echo

# ---------------------------------------------------------------------------
echo "agent package"
# ---------------------------------------------------------------------------
if cmp -s "$ROOT/skills/fragment/SKILL.md" "$ROOT/plugins/adopt-fragment/skills/fragment/SKILL.md"; then
  ok "the install skill matches its packaged plugin copy"
else
  bad "the install skill and packaged plugin copy drifted"
fi

# ---------------------------------------------------------------------------
echo "lint"
# ---------------------------------------------------------------------------
# CI ran shellcheck and nothing else did, so a warning rode into a tagged
# release: nobody had it installed locally, and `origin/main` was red for two
# commits before anyone looked. Running it here closes that gap for whoever
# does have it.
#
# A missing shellcheck is a visible skip rather than a failure. The one hard
# rule for this suite is that it needs nothing beyond bash and git, and making
# the tests unrunnable without a linter would break it to enforce a linter.
if command -v shellcheck >/dev/null 2>&1; then
  if shellcheck -S warning \
       "$ROOT/install.sh" \
       "$ROOT/template/scripts/docs-check.sh" \
       "$ROOT/template/scripts/recall.sh" \
       "$ROOT/template/scripts/state-prune.sh" \
       "$ROOT/template/scripts/load-context.sh" \
       "$ROOT/scripts/recall.sh" \
       "$ROOT/scripts/state-prune.sh" \
       "$ROOT/scripts/load-context.sh" \
       "$ROOT/scripts/install-local.sh" \
       "$ROOT/scripts/local-mode.sh" \
       "$ROOT/tests/run.sh" \
       "$ROOT/tests/recall.sh" \
       "$ROOT/tests/state-prune.sh" \
       "$ROOT/tests/load-context.sh" \
       "$ROOT/tests/link-fixtures.sh" \
       "$ROOT/tests/local-mode.sh" > "$TMP/shellcheck.out" 2>&1; then
    ok "shellcheck is clean at -S warning (the invocation CI uses)"
  else
    bad "shellcheck reports what CI will fail on"
    sed 's/^/        /' "$TMP/shellcheck.out" | head -24
  fi
else
  printf '  SKIP  shellcheck not installed — CI still runs it. brew install shellcheck\n'
fi

# ---------------------------------------------------------------------------
echo "adoption"
# ---------------------------------------------------------------------------
raw="$TMP/raw"; mkdir -p "$raw"; git -C "$raw" init -q .
install_out=$(bash "$ROOT/install.sh" "$raw" 2>&1)
if [[ "$install_out" == *"skills/fragment/SKILL.md"* ]]; then
  ok "installer points Claude Code users to the Fragment skill"
else
  bad "installer still points to the old skill path"
fi
for helper in recall.sh state-prune.sh load-context.sh; do
  if [ -x "$raw/scripts/$helper" ]; then
    ok "installer includes executable $helper"
  else
    bad "installer did not include executable $helper"
  fi
done
expect_fail "$raw" "an untouched install is NOT green — the guard is the to-do list" "template placeholders"
has 'no fragment yet'   && bad "  ... it demands dummy work" || ok "  ... it does not demand a dummy fragment"
has 'owner: unassigned' && ok "  ... and for a named owner"            || bad "  ... owner check"
has 'last-verified'     && ok "  ... and for real dates"               || bad "  ... date check"

base="$(fixture base)"
expect_green "$base" "a filled-in install is green"

d="$(fixture nocolor)"; capture "$d"
printf '%s' "$OUT" | grep -q $'\033' && bad "no ANSI codes when output is not a tty" || ok "no ANSI codes when output is not a tty"

# ---------------------------------------------------------------------------
echo; echo "index and frontmatter"
# ---------------------------------------------------------------------------
d="$(fixture idx)"; printf -- '---\nid: t\ntitle: t\nstatus: active\nowner: t\nlast-verified: %s\n---\n' "$TODAY" > "$d/docs/architecture/tmp.md"
expect_fail "$d" "an unindexed document fails" "not listed in docs/README.md"

d="$(fixture idx2)"; printf -- '---\nid: t\ntitle: t\nstatus: active\nowner: t\nlast-verified: %s\n---\n' "$TODAY" > "$d/docs/architecture/aXmd.md"
printf '\n| x | architectureXaXmdXmd |\n' >> "$d/docs/README.md"
expect_fail "$d" "index matching is literal, not regex (dots are dots)" "not listed"

d="$(fixture fm1)"; perl -pi -e 's/^last-verified: .*/last-verified: banana/' "$d/docs/GLOSSARY.md"
expect_fail "$d" "a non-date last-verified fails" "is not a date"

d="$(fixture fm2)"; perl -pi -e 's/^owner: .*/owner:/' "$d/docs/GLOSSARY.md"
expect_fail "$d" "an empty frontmatter value fails" "is empty"

d="$(fixture fm3)"; perl -pi -e 's/^status: active$/status: whatever/' "$d/docs/GLOSSARY.md"
expect_fail "$d" "an unknown status fails" "unknown status"

d="$(fixture fm4)"
perl -pi -e 's/^last-verified: .*/last-verified: 2020-01-01/' "$d/docs/GLOSSARY.md"
git -C "$d" commit -aqm touch
out=$(cd "$d" && bash scripts/docs-check.sh --inventory)
printf '%s\n' "$out" | grep -q 'last-verified says 2020-01-01' \
  && ok "commit/review discrepancy is visible in inventory" || bad "inventory lost date discrepancy"

# ---------------------------------------------------------------------------
echo; echo "links"
# ---------------------------------------------------------------------------
d="$(fixture lk1)"; printf '\n[x](./missing.md)\n' >> "$d/docs/STATE.md"
expect_fail "$d" "a dangling link fails" "dangling link"

d="$(fixture lk2)"; printf '\n[x](./missing.md#section)\n' >> "$d/docs/STATE.md"
expect_fail "$d" "a dangling link WITH an anchor also fails" "dangling link"

d="$(fixture lk3)"; printf '\n[ok](STATE.md#phase) [ext](https://example.com/a.md)\n' >> "$d/docs/README.md"
expect_green "$d" "a live anchor link and an external link are left alone"

d="$(fixture lk4)"
printf '\n```markdown\n[example](path/to/nothing.md)\n```\n' >> "$d/docs/README.md"
expect_green "$d" "a link inside a code fence is documentation, not a link"

# ---------------------------------------------------------------------------
echo; echo "front doors"
# ---------------------------------------------------------------------------
d="$(fixture fd1)"; rm "$d/CLAUDE.md"
expect_fail "$d" "a missing front door FAILS (it is not a warning)" "CLAUDE.md is missing"

d="$(fixture fd2)"; perl -pi -e 's/AGENT-PROTOCOL/SOMETHING-ELSE/g' "$d/AGENTS.md"
expect_fail "$d" "a front door that stops pointing at the protocol fails" "does not point at"

# ---------------------------------------------------------------------------
echo; echo "fragments"
# ---------------------------------------------------------------------------
d="$(fixture fr1)"
mk() { printf -- '---\nid: p%s\ntitle: p\nstatus: in-progress\nowner: t\nlast-verified: %s\n---\n# %s\n' "$1" "$TODAY" "$1" > "$2"; }
mk 02 "$d/docs/plans/02-a.md"; mkdir -p "$d/docs/plans/epic"; mk 03 "$d/docs/plans/epic/03-b.md"
printf '| 02 | [a](plans/02-a.md) | `in-progress` | — |\n| 03 | [b](plans/epic/03-b.md) | `in-progress` | — |\n' >> "$d/docs/STATE.md"
printf '| [`plans/02-a.md`](plans/02-a.md) | a |\n| [`plans/epic/03-b.md`](plans/epic/03-b.md) | b |\n' >> "$d/docs/README.md"
expect_fail "$d" "two in-progress fragments fail, even across subdirectories" "2 fragments in-progress"

d="$(fixture fr2)"; perl -pi -e 's/^status: todo$/status: done/' "$d/docs/plans/01-example.md"
expect_fail "$d" "a fragment whose status disagrees with the board fails" "says otherwise"

d="$(fixture fr3)"
perl -pi -e 's/^status: todo$/status: done/' "$d/docs/plans/01-example.md"
perl -pi -e 's/`todo`/`done`/' "$d/docs/STATE.md"
expect_fail "$d" "status: done with an unticked box fails" "checkbox(es) still unticked"

d="$(fixture fr4)"
perl -pi -e 's/^status: todo$/status: done/; s/^- \[ \]/- [x]/' "$d/docs/plans/01-example.md"
perl -pi -e 's/`todo`/`done`/' "$d/docs/STATE.md"
expect_green "$d" "status: done with every box ticked and commands recorded is green"

d="$(fixture fr5)"
perl -pi -e 's/^status: todo$/status: done/; s/^- \[ \]/- [x]/; s/^```.*$//' "$d/docs/plans/01-example.md"
perl -pi -e 's/`todo`/`done`/' "$d/docs/STATE.md"
expect_fail "$d" "status: done that records no commands fails" "records no commands"

d="$(fixture fr6)"; rm "$d/docs/plans/01-example.md"
perl -ni -e 'print unless /01-example/' "$d/docs/README.md"
expect_fail "$d" "a fragment on the board but missing from disk is caught" "dangling link"

# The gap that let the status split ship broken: every fixture happened to use
# `todo`, so the one combination that could not be satisfied — a document status
# on a fragment — was never exercised. Walk the whole vocabulary instead of
# trusting one representative value.
for st in active draft; do
  d="$(fixture "fv-$st")"
  perl -pi -e "s/^status: todo\$/status: $st/" "$d/docs/plans/01-example.md"
  perl -pi -e "s/\`todo\`/\`$st\`/" "$d/docs/STATE.md"
  expect_fail "$d" "a fragment marked '$st' is refused at the fragment, not blamed on the board" \
    "is a document status, not a fragment one"
done

for st in todo in-progress 'done' parked; do
  d="$(fixture "dv-$st")"
  perl -pi -e "s/^status: active\$/status: $st/" "$d/docs/GLOSSARY.md"
  expect_fail "$d" "a document marked '$st' is told it is not a fragment" \
    "is a fragment status, but this file is not a fragment"
done

# Every lifecycle status a fragment may legally carry must be able to reach
# green. If one cannot, the vocabulary is lying about itself — which is exactly
# what happened to `active`.
for st in todo in-progress; do
  d="$(fixture "reach-$st")"
  perl -pi -e "s/^status: todo\$/status: $st/" "$d/docs/plans/01-example.md"
  perl -pi -e "s/\`todo\`/\`$st\`/" "$d/docs/STATE.md"
  expect_green "$d" "a fragment can reach green as '$st'"
done

# ---------------------------------------------------------------------------
echo; echo "closing a fragment without finishing it"
# ---------------------------------------------------------------------------
# `parked` demanded nothing before, which made it the cheapest way for anyone —
# an agent most of all — to turn a red board green: park everything, explain
# nothing.
d="$(fixture park-bare)"
perl -pi -e 's/^status: todo$/status: parked/' "$d/docs/plans/01-example.md"
perl -pi -e 's/`todo`/`parked`/' "$d/docs/STATE.md"
expect_fail "$d" "parked without a reason is refused" "needs a 'reason:'"

d="$(fixture park-reason)"
perl -pi -e 's/^status: todo$/status: parked\nreason: "backend contract never arrived"/' "$d/docs/plans/01-example.md"
perl -pi -e 's/`todo`/`parked`/' "$d/docs/STATE.md"
expect_green "$d" "  ... and green once the reason is written"

d="$(fixture sup-bare)"
perl -pi -e 's/^status: todo$/status: superseded/' "$d/docs/plans/01-example.md"
perl -pi -e 's/`todo`/`superseded`/' "$d/docs/STATE.md"
expect_fail "$d" "superseded without a pointer is refused" "needs a 'superseded-by:'"

d="$(fixture sup-by)"
perl -pi -e 's/^status: todo$/status: superseded\nsuperseded-by: "shipped as task 41"/' "$d/docs/plans/01-example.md"
perl -pi -e 's/`todo`/`superseded`/' "$d/docs/STATE.md"
expect_green "$d" "  ... and green once it names what replaced it"

# This is the assertion that proves the two vocabularies still come from one
# list. Adding `superseded` to the fragment lifecycle without teaching the board
# about it would recreate the 0.1.0 defect exactly.
has 'no row in' && bad "  ... the board could not mirror 'superseded'" \
  || ok "  ... and the board can mirror it, so the two lists have not drifted"

# A superseded document is as much a dead end as a superseded fragment.
d="$(fixture sup-doc)"
perl -pi -e 's/^status: active$/status: superseded/' "$d/docs/GLOSSARY.md"
expect_fail "$d" "a superseded document also has to say what replaced it" "needs a 'superseded-by:'"

# ---------------------------------------------------------------------------
echo; echo "a queue nobody revisits"
# ---------------------------------------------------------------------------
# Staleness is measured from `last-verified` — the one field that means a human
# looked — and not from the file's commit date.
d="$(fixture stale)"
perl -pi -e 's/^last-verified: .*/last-verified: 2024-01-01/' "$d/docs/plans/01-example.md"
out=$(cd "$d" && BASE_REF=HEAD bash scripts/docs-check.sh --inventory)
printf '%s\n' "$out" | grep -q 'unverified for' && ok "old todo review date is an inventory clue" || bad "todo inventory missing"

# The regression that forced the measurement to change. The old check read the
# file's commit date, so one mechanical commit — a rename, a formatting sweep —
# reset the clock on every fragment at once, and in the repo this was written
# for the warning never fired once. Commit a touch dated now: the fragment is
# still unverified since 2024 and must still say so.
d="$(fixture bulk-touch)"
perl -pi -e 's/^last-verified: .*/last-verified: 2024-01-01/' "$d/docs/plans/01-example.md"
printf '\n<!-- reflowed by a formatting sweep -->\n' >> "$d/docs/plans/01-example.md"
git -C "$d" add -A >/dev/null 2>&1
git -C "$d" commit -qm "chore: formatting sweep" >/dev/null 2>&1
out=$(cd "$d" && bash scripts/docs-check.sh --inventory)
printf '%s\n' "$out" | grep -q 'unverified for' && ok "bulk touches do not reset inventory review age" || bad "bulk touch reset review age"

# The threshold is a knob, so a team that works in longer cycles is not nagged.
out=$( cd "$d" && STALE_TODO_DAYS=99999 bash scripts/docs-check.sh --inventory 2>&1 )
printf '%s\n' "$out" | grep -q 'unverified for' \
  && bad "  ... but STALE_TODO_DAYS did not raise the threshold" \
  || ok "  ... and STALE_TODO_DAYS raises the threshold"

# The other half of the rule: a fragment somebody verified today is left alone,
# so the warning stays worth reading.
d="$(fixture fresh-todo)"
out=$( cd "$d" && bash scripts/docs-check.sh 2>&1 )
printf '%s\n' "$out" | grep -q 'unverified for' \
  && bad "a freshly verified todo is nagged anyway" \
  || ok "a freshly verified todo is left alone"

# ---------------------------------------------------------------------------
echo; echo "installer"
# ---------------------------------------------------------------------------
d="$TMP/dry"; mkdir -p "$d"; git -C "$d" init -q .
out=$( bash "$ROOT/install.sh" --dry-run "$d" 2>&1 ); c=$?
[ "$c" -eq 0 ] && printf '%s\n' "$out" | grep -q 'Nothing was changed' \
  && ok "--dry-run reports what it would write" || bad "--dry-run exited $c"
# The whole point of a dry run is that it is inert. Assert the directory is
# still empty rather than trusting the message.
left=$(find "$d" -mindepth 1 -not -path "$d/.git*" | head -1)
[ -z "$left" ] && ok "  ... and writes nothing at all" || bad "  ... but it created $left"

bash "$ROOT/install.sh" "$d" >/dev/null 2>&1
out=$( bash "$ROOT/install.sh" "$d" 2>&1 )
printf '%s\n' "$out" | grep -q 'already installed here' \
  && ok "a second install recognises the existing one instead of looking like a failure" \
  || bad "re-install did not detect the existing copy"

# A copy from before versions existed must still be recognised as an install,
# not mistaken for a fresh target.
perl -ni -e 'print unless /^FRAGMENT_VERSION=/' "$d/scripts/docs-check.sh"
out=$( bash "$ROOT/install.sh" "$d" 2>&1 )
printf '%s\n' "$out" | grep -q 'too old to carry a version' \
  && ok "  ... and an unversioned older copy is named as such" \
  || bad "  ... unversioned copy was not recognised"

# Upgrade from a clean, recognised guard. Give a disposable copy of the
# installer a newer version while the target uses the checked-out template.
current_version=$(bash "$ROOT/install.sh" --version)
current_version=${current_version#fragment }
next_version="${current_version%.*}.$((${current_version##*.} + 1))"
upgrader="$TMP/upgrader"; mkdir -p "$upgrader"
cp "$ROOT/install.sh" "$upgrader/install.sh"
cp -R "$ROOT/template" "$upgrader/template"
NEXT_VERSION="$next_version" perl -pi -e 's/^FRAGMENT_VERSION="[0-9.]+"$/FRAGMENT_VERSION="$ENV{NEXT_VERSION}"/ or die "missing version stamp" if /^FRAGMENT_VERSION=/' \
  "$upgrader/template/scripts/docs-check.sh"
printf '\n# simulated next pruning-helper release\n' >> "$upgrader/template/scripts/state-prune.sh"
# This simulation recognises the source guard as its preceding version. Real
# release fingerprints in install.sh remain immutable; never update a released
# checksum merely because the development worktree changes.
read -r test_sum test_bytes _ < <(cksum "$ROOT/template/scripts/docs-check.sh")
CURRENT_VERSION="$current_version" FINGERPRINT="$test_sum:$test_bytes" perl -pi -e '
  BEGIN { $version = $ENV{CURRENT_VERSION} }
  $replaced += s/\Q$version\E:[0-9]+:[0-9]+/$version:$ENV{FINGERPRINT}/;
  END { die "expected one release fingerprint" unless $replaced == 1 }
' "$upgrader/install.sh" || exit 1

d="$TMP/upgrade-dry"; mkdir -p "$d"; git -C "$d" init -q .
bash "$ROOT/install.sh" "$d" >/dev/null 2>&1
before=$(cksum "$d/scripts/docs-check.sh")
out=$( bash "$upgrader/install.sh" --dry-run --upgrade "$d" 2>&1 ); c=$?
after=$(cksum "$d/scripts/docs-check.sh")
[ "$c" -eq 0 ] && printf '%s\n' "$out" | grep -q 'would upgrade scripts/docs-check.sh' \
  && [ "$before" = "$after" ] \
  && ok "--dry-run --upgrade reports the guard and writes nothing" \
  || bad "--dry-run --upgrade did not stay inert"

out=$( bash "$upgrader/install.sh" --upgrade "$d" 2>&1 ); c=$?
installed=$(sed -n 's/^FRAGMENT_VERSION="\(.*\)"$/\1/p' "$d/scripts/docs-check.sh" | head -1)
[ "$c" -eq 0 ] && printf '%s\n' "$out" | grep -q 'upgraded scripts/docs-check.sh' \
  && [ "$installed" = "$next_version" ] \
  && cmp -s "$d/scripts/docs-check.sh" "$upgrader/template/scripts/docs-check.sh" \
  && ok "--upgrade replaces an unmodified known guard" \
  || bad "--upgrade did not replace the known guard"
cmp -s "$d/scripts/state-prune.sh" "$upgrader/template/scripts/state-prune.sh" \
  && ok "  ... and advances a recognized pruning helper with it" \
  || bad "  ... recognized pruning helper did not advance"
printf '%s\n' "$out" | grep -q 'keep    AGENTS.md' \
  && ok "  ... and reports each existing non-guard file it retains" \
  || bad "  ... retained files were not named"

# A single team change makes the fingerprint unknown. The upgrade must leave
# the file byte-for-byte alone and explain that a manual merge is needed.
d="$TMP/upgrade-custom"; mkdir -p "$d"; git -C "$d" init -q .
bash "$ROOT/install.sh" "$d" >/dev/null 2>&1
printf '\n# team-specific guard rule\n' >> "$d/scripts/docs-check.sh"
before=$(cksum "$d/scripts/docs-check.sh")
out=$( bash "$upgrader/install.sh" --upgrade "$d" 2>&1 ); c=$?
after=$(cksum "$d/scripts/docs-check.sh")
[ "$c" -eq 0 ] && printf '%s\n' "$out" | grep -Fq "customised or unknown Fragment $current_version" \
  && [ "$before" = "$after" ] \
  && ok "--upgrade never overwrites a customised guard" \
  || bad "--upgrade overwrote or failed to name a customised guard"

# A released pruning helper is upgradeable by exact checksum; a hand-edited
# copy remains user-owned. Older installs missing the helper get the required
# auto-prune component without reinstalling their optional documentation.
d="$TMP/upgrade-old-pruner"; mkdir -p "$d"; git -C "$d" init -q .
bash "$ROOT/install.sh" "$d" >/dev/null 2>&1
cp "$ROOT/tests/fixtures/state-prune-0.6.0.sh" "$d/scripts/state-prune.sh"
out=$(bash "$ROOT/install.sh" --upgrade "$d" 2>&1); c=$?
[ "$c" -eq 0 ] && printf '%s\n' "$out" | grep -q 'upgraded scripts/state-prune.sh' \
  && cmp -s "$d/scripts/state-prune.sh" "$ROOT/template/scripts/state-prune.sh" \
  && ok "--upgrade replaces the recognized v0.6.0 pruning helper" \
  || bad "--upgrade did not update the recognized pruning helper"

d="$TMP/upgrade-missing-pruner"; mkdir -p "$d"; git -C "$d" init -q .
bash "$ROOT/install.sh" "$d" >/dev/null 2>&1
rm "$d/scripts/state-prune.sh"
out=$(bash "$ROOT/install.sh" --dry-run --upgrade "$d" 2>&1); c=$?
[ "$c" -eq 0 ] && printf '%s\n' "$out" | grep -q 'would add scripts/state-prune.sh' \
  && [ ! -e "$d/scripts/state-prune.sh" ] \
  && ok "--dry-run --upgrade previews the required missing pruning helper" \
  || bad "missing-helper dry run wrote files or omitted the helper"
out=$(bash "$ROOT/install.sh" --upgrade "$d" 2>&1); c=$?
[ "$c" -eq 0 ] && cmp -s "$d/scripts/state-prune.sh" "$ROOT/template/scripts/state-prune.sh" \
  && ok "--upgrade adds the missing pruning helper" \
  || bad "--upgrade did not add the missing pruning helper"

d="$TMP/upgrade-custom-pruner"; mkdir -p "$d"; git -C "$d" init -q .
bash "$ROOT/install.sh" "$d" >/dev/null 2>&1
printf '\n# adopter customization\n' >> "$d/scripts/state-prune.sh"
before=$(cksum "$d/scripts/state-prune.sh")
out=$(bash "$ROOT/install.sh" --upgrade "$d" 2>&1); c=$?
after=$(cksum "$d/scripts/state-prune.sh")
[ "$c" -eq 0 ] && printf '%s\n' "$out" | grep -q 'customised or unknown helper' \
  && [ "$before" = "$after" ] \
  && ok "--upgrade preserves a customised pruning helper" \
  || bad "--upgrade overwrote or failed to name a customised pruning helper"

# ---------------------------------------------------------------------------
echo; echo "release consistency"
# ---------------------------------------------------------------------------
# The version is written by hand in seven places. It drifted on the very release
# that introduced --version: the guard still said 0.1.0 while behaving
# differently from it, so the stamp meant to end "which version is this?" was
# the first thing to lie. Nothing here is clever; it just refuses to let the
# copies disagree.
V=$(sed -n 's/^FRAGMENT_VERSION="\(.*\)"$/\1/p' "$ROOT/template/scripts/docs-check.sh" | head -1)
case "$V" in
  [0-9]*.[0-9]*.[0-9]*) ok "the guard carries a version-shaped FRAGMENT_VERSION ($V)" ;;
  *) bad "FRAGMENT_VERSION is not a version: '$V'" ;;
esac

# The newest dated section of the changelog is the release being shipped.
CL=$(grep -m1 -E '^## [0-9]+\.[0-9]+\.[0-9]+ ' "$ROOT/CHANGELOG.md" | sed -E 's/^## ([0-9.]+) .*/\1/')
[ "$CL" = "$V" ] && ok "  ... and the newest CHANGELOG entry is that same version" \
  || bad "  ... but the newest CHANGELOG entry is $CL"

# Historical evidence may name older releases. Check the copy-paste install
# prompt and the manual clone command, where a stale tag would install old code.
for f in README.md site/index.html; do
  grep -Fq "Install Fragment v$V" "$ROOT/$f" \
    && ok "  ... and $f install prompt names v$V" \
    || bad "  ... but $f install prompt does not name v$V"
done
grep -Fq -- "--branch v$V" "$ROOT/README.md" \
  && ok "  ... and README.md clone command uses v$V" \
  || bad "  ... but README.md clone command does not use v$V"

# ---------------------------------------------------------------------------
echo; echo "portability and reporting"
# ---------------------------------------------------------------------------
d="$(fixture ver)"
v=$( cd "$d" && bash scripts/docs-check.sh --version 2>&1 ); vc=$?
case "$v" in
  "fragment "[0-9]*.[0-9]*.[0-9]*) [ "$vc" -eq 0 ] && ok "--version reports the version it was installed from" \
      || bad "--version exited $vc" ;;
  *) bad "--version printed: $v" ;;
esac

# An installed copy must be able to name its own version. Without this a repo
# that adopted Fragment months ago cannot be told what it is running.
grep -q "^FRAGMENT_VERSION=" "$d/scripts/docs-check.sh" \
  && ok "the installed guard carries its version, not just the source repo" \
  || bad "installed guard has no FRAGMENT_VERSION"

# Documents do not always live in docs/. A repo that named the folder something
# else, or a monorepo, could not use the guard at all before this.
d="$(fixture root)"
mv "$d/docs" "$d/documentation"
out=$( cd "$d" && BASE_REF=HEAD DOCS_ROOT=documentation bash scripts/docs-check.sh 2>&1 ); c=$?
[ "$c" -eq 0 ] && ok "DOCS_ROOT relocates the whole guard" || { bad "DOCS_ROOT run exited $c"; printf '%s\n' "$out" | head -6 | sed 's/^/        /'; }
printf '%s\n' "$out" | grep -q 'docs/STATE.md' \
  && bad "  ... messages still say docs/" \
  || ok "  ... no hardcoded docs/STATE.md message"

# Excluding the attic must survive relocation — it is a quoting trap, and
# getting it wrong silently starts scanning archived documents.
mkdir -p "$d/documentation/_attic"
printf 'no frontmatter here at all\n' > "$d/documentation/_attic/old.md"
out=$( cd "$d" && BASE_REF=HEAD DOCS_ROOT=documentation bash scripts/docs-check.sh 2>&1 ); c=$?
[ "$c" -eq 0 ] && ok "  ... and _attic stays excluded under a relocated root" \
  || { bad "  ... _attic leaked into the scan"; printf '%s\n' "$out" | head -4 | sed 's/^/        /'; }

# A warning nobody must ever clear stops being read. The budget turns the count
# into a ratchet.
d="$(fixture budget)"
printf 'warnf "actionable project warning"\n' > "$d/scripts/docs-check.local.sh"
git -C "$d" add -A >/dev/null 2>&1; git -C "$d" commit -qm t >/dev/null 2>&1
out=$( cd "$d" && bash scripts/docs-check.sh 2>&1 ); c=$?
[ "$c" -eq 0 ] && ok "warnings alone still do not fail the build" || bad "a warning failed the build (exit $c)"
out=$( cd "$d" && bash scripts/docs-check.sh --max-warnings 0 2>&1 ); c=$?
[ "$c" -eq 1 ] && printf '%s\n' "$out" | grep -q 'budget is 0' \
  && ok "--max-warnings turns a surviving warning into a failure" \
  || { bad "--max-warnings did not bite (exit $c)"; printf '%s\n' "$out" | tail -3 | sed 's/^/        /'; }
out=$( cd "$d" && bash scripts/docs-check.sh --max-warnings 99 2>&1 ); c=$?
[ "$c" -eq 0 ] && ok "  ... and a budget with room to spare stays green" || bad "  ... generous budget failed (exit $c)"
out=$( cd "$d" && bash scripts/docs-check.sh --max-warnings later 2>&1 ); c=$?
[ "$c" -eq 2 ] && ok "  ... and a non-numeric budget is rejected, not ignored" || bad "  ... bad budget exited $c"

# ---------------------------------------------------------------------------
echo; echo "secrets"
# ---------------------------------------------------------------------------
sec() { d="$(fixture "sec$1")"; printf '\n%s\n' "$2" >> "$d/docs/STATE.md"; expect_fail "$d" "$3" "$4"; }
sec 3 '- k AKIAIOSFODNN7EXAMPLQ' "an AWS access key id is caught" "AWS access key"
sec 4 '- k ghp_16C7e42F292c6912E7710c838347Ae178B4a' "a GitHub token is caught" "GitHub token"
sec 5 '- k 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80' \
      "a bare 32-byte hex secret is caught" "If it is a SECRET"
sec 6 '- api_key = sk-abcdefghijklmnopqrstuvwxyz012345' "an api_key assignment is caught" "credential"

d="$(fixture sec7)"
printf '\n- commit hash 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80\n' >> "$d/docs/STATE.md"
expect_green "$d" "the same hex, named as a hash, is left alone"

# ---------------------------------------------------------------------------
echo; echo "local rules (the domain-specific extension point)"
# ---------------------------------------------------------------------------
d="$(fixture loc1)"
cat > "$d/scripts/docs-check.local.sh" <<'LOCAL'
scan 'northwind' | grep -q . && err "client name in a document"
LOCAL
printf '\n- the northwind migration\n' >> "$d/docs/STATE.md"
expect_fail "$d" "a local rules file is sourced and can fail the run" "client name in a document"

d="$(fixture loc2)"
cat > "$d/scripts/docs-check.local.sh" <<'LOCAL'
scan 'northwind' | grep -q . && warnf "client name in a document"
LOCAL
printf '\n- the northwind migration\n' >> "$d/docs/STATE.md"
expect_warn "$d" "  ... and can warn instead of failing" "client name in a document"

d="$(fixture loc3)"
expect_green "$d" "  ... and its absence changes nothing"

d="$(fixture loc4)"
printf '\n- contract 0x1f9840a85d5aF5bf1D1762F925BDADdC4201F984 and host db01.internal\n' >> "$d/docs/STATE.md"
expect_green "$d" "the shipped guard has no opinion about any particular domain"

# ---------------------------------------------------------------------------
echo; echo "session ritual (CI)"
# ---------------------------------------------------------------------------
d="$(fixture ci1)"; b=$(git -C "$d" rev-parse HEAD)
printf '\n## note\n' >> "$d/docs/GLOSSARY.md"; git -C "$d" commit -aqm edit
expect_fail "$d" "docs changed without STATE.md fails" "no substantive handoff" "$b"
has 'gained no Session log' && bad "  ... and says only that (no contradictory second line)" \
                            || ok "  ... and says only that (no contradictory second line)"

d="$(fixture ci2)"; b=$(git -C "$d" rev-parse HEAD)
printf '\n## note\n' >> "$d/docs/GLOSSARY.md"; printf '\n- x · x\n' >> "$d/docs/STATE.md"
git -C "$d" commit -aqm cheat
expect_fail "$d" "a two-character session line is rejected as too thin" "no substantive handoff" "$b"

d="$(fixture ci3)"; b=$(git -C "$d" rev-parse HEAD)
printf '\n## note\n' >> "$d/docs/GLOSSARY.md"
printf '\n- `%s` · claude · 01 · glossary gained a term for the fill model · next: nothing\n' "$TODAY" >> "$d/docs/STATE.md"
git -C "$d" commit -aqm ritual
expect_green "$d" "a real session line passes" "" "$b"

d="$(fixture ci4)"
expect_fail "$d" "an unusable BASE_REF fails instead of silently skipping" \
  "BASE_REF" "0000000000000000000000000000000000000000"

# stale board: rewrite the fixture commit with an old COMMITTER date (%ct is
# what the guard reads; --date only moves the author date).
d="$(fixture ci5)"
OLD=$(date -v-40d '+%Y-%m-%dT%H:%M:%S' 2>/dev/null || date -d '40 days ago' '+%Y-%m-%dT%H:%M:%S')
( cd "$d" && GIT_COMMITTER_DATE="$OLD" GIT_AUTHOR_DATE="$OLD" git commit -q --amend --no-edit --allow-empty )
out=$(cd "$d" && bash scripts/docs-check.sh --inventory)
printf '%s\n' "$out" | grep -q 'unchanged for' && ok "old board appears in inventory" || bad "old board inventory missing"
c="$TMP/clone"; rm -rf "$c"; git clone -q "$d" "$c" 2>/dev/null
out=$(cd "$c" && bash scripts/docs-check.sh --inventory)
printf '%s\n' "$out" | grep -q 'unchanged for' && ok "board inventory survives a clone" || bad "clone reset board inventory"

# ---------------------------------------------------------------------------
echo; echo "this repository, checked by the thing it ships"
# ---------------------------------------------------------------------------
# Fragment did not use Fragment for its first three releases, and every defect
# found so far was found in somebody else's repository. These two cases are the
# whole reason the next one gets found here first.
expect_green "$ROOT" "Fragment's own docs pass Fragment's own guard"

if cmp -s "$ROOT/scripts/docs-check.sh" "$ROOT/template/scripts/docs-check.sh"; then
  ok "  ... running a verbatim copy of the canonical guard"
else
  bad "  ... but scripts/docs-check.sh has drifted from template/scripts/docs-check.sh"
fi

# ---------------------------------------------------------------------------
echo; echo "published example"
# ---------------------------------------------------------------------------
expect_green "$ROOT/examples/online-shop" "the filled-in example is green"

# The example vendors the guard rather than forking it. That is the rule this
# project preaches, and it broke here once already during extraction.
if cmp -s "$ROOT/examples/online-shop/scripts/docs-check.sh" "$ROOT/template/scripts/docs-check.sh"; then
  ok "  ... and its guard is a verbatim copy of the canonical one"
else
  bad "  ... example guard has drifted from template/scripts/docs-check.sh"
fi

d="$TMP/exlocal"; rm -rf "$d"; cp -R "$ROOT/examples/online-shop" "$d"
perl -pi -e "s/^Tested by:.*\$/(removed)/" "$d/docs/runbooks/take-the-shop-offline.md"
expect_fail "$d" "  ... and its local rules actually bite" "no 'Tested by:' line"

d="$TMP/exphone"; rm -rf "$d"; cp -R "$ROOT/examples/online-shop" "$d"
printf '\n- she called from +6281234567890\n' >> "$d/docs/STATE.md"
expect_fail "$d" "  ... including the one that keeps customer details out" "shaped like a phone number"

d="$TMP/exdate"; rm -rf "$d"; cp -R "$ROOT/examples/online-shop" "$d"
printf '\n- settled on 2026-08-24, revisited 2026-08-26\n' >> "$d/docs/STATE.md"
expect_green "$d" "  ... and a date is not mistaken for one"

# The retrieval command ships in the template and is copied byte-for-byte for
# Fragment's own checkout. Ranking behavior is tested against disposable docs.
if cmp -s "$ROOT/scripts/recall.sh" "$ROOT/template/scripts/recall.sh"; then
  ok "recall command matches its shipped template"
else
  bad "recall command has drifted from its shipped template"
fi
if bash "$ROOT/tests/recall.sh"; then
  ok "recall command behavior is covered"
else
  bad "recall command tests failed"
fi
if cmp -s "$ROOT/scripts/state-prune.sh" "$ROOT/template/scripts/state-prune.sh"; then
  ok "state-prune command matches its shipped template"
else
  bad "state-prune command has drifted from its shipped template"
fi
if bash "$ROOT/tests/state-prune.sh"; then
  ok "state-prune command behavior is covered"
else
  bad "state-prune command tests failed"
fi
if cmp -s "$ROOT/scripts/load-context.sh" "$ROOT/template/scripts/load-context.sh"; then
  ok "load-context command matches its shipped template"
else
  bad "load-context command has drifted from its shipped template"
fi
if bash "$ROOT/tests/load-context.sh"; then
  ok "load-context command behavior is covered"
else
  bad "load-context command tests failed"
fi

echo
# shellcheck source=tests/continuity.sh
. "$ROOT/tests/continuity.sh"
if bash "$ROOT/tests/local-mode.sh"; then
  ok "local install and handoff evidence behavior is covered"
else
  bad "local-mode tests failed"
fi
if [ "$failed" -gt 0 ]; then printf 'FAILED — %s passed, %s failed\n' "$pass" "$failed"; exit 1; fi
printf 'GREEN — %s tests passed\n' "$pass"
