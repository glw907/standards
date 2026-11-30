#!/usr/bin/env bash
# Prove plugins/standards/bin/check-backlog passes a clean backlog and the pilot's, fails each
# seeded fault, and reports --next-id and --due. Every failing case is the clean tree with one
# change. CHECK_BACKLOG names another script to test.
set -uo pipefail
src=$(cd "$(dirname "$0")/.." && pwd)
script=${CHECK_BACKLOG:-$src/plugins/standards/bin/check-backlog}
pilot=$src/tests/fixtures/check-backlog/pilot
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fail() { echo "check-backlog-test: $*" >&2; exit 1; }

# fresh: rebuild the clean tree in $tmp/root and cd into it.
fresh() {
  rm -rf "$tmp/root"
  mkdir -p "$tmp/root/src/lib"
  cd "$tmp/root" || exit 2
  touch src/app.ts
  cat > BACKLOG.md <<'EOF'
# BACKLOG

> Header.

## Now

- [ ] **#7** Fix the thing `#bug` *(2026-11-20)*
  It breaks.
  Placement: now.

## Milestones

1. `alpha`: the first round.
2. `beta two`: the second, with a
   wrapped line.

### alpha

- [ ] **#6** Do alpha work *(2026-11-19)*
  Placement: milestone alpha.

### beta two

- [ ] **#5** Do beta work *(2026-11-18)*
  - a nested bullet
  Placement: milestone beta two.

## On touch

- [ ] **#4** Tidy the app file *(2026-11-17)*
  Placement: on touch `src/app.ts`.
- [ ] **#3** Tidy the lib folder *(2026-11-16)*
  Placement: on touch `src/lib/`.
- [ ] **#8** Bump it at the next sweep *(2026-11-15)*
  Placement: trigger the next dependency sweep.

## Unplaced

- [ ] **#9** An idea *(2026-11-29)* *(renumbered from #2, 2026-11-29)*
  Placement: unplaced.

## Won't do

- **#10** A ruled-out idea: not worth it (Owner, 2026-11-20)
EOF
  cat > BACKLOG-ARCHIVE.md <<'EOF'
# Backlog archive

- [x] **#2** An old item *(2026-11-01 → 2026-11-02)*
  Done: shipped.
- [x] **#1** An older item *(2026-10-01 → 2026-10-02)*
  Placement: unplaced.
EOF
}

# expect NAME CODE PATTERN [ARGS...]: run the script; check its exit code and that stdout holds
# PATTERN (a fixed string), or is exactly "ok" when PATTERN is "ok".
expect() {
  local name=$1 code=$2 pattern=$3 out got
  shift 3
  out=$(python3 -I "$script" "$@" 2>&1)
  got=$?
  [ "$got" -eq "$code" ] || fail "$name: exit $got, want $code; output: $out"
  if [ "$pattern" = ok ]; then
    [ "$out" = ok ] || fail "$name: output is not 'ok': $out"
  elif ! grep -qF -- "$pattern" <<<"$out"; then
    fail "$name: output lacks '$pattern': $out"
  fi
}

# edit SED FILE: apply one sed expression in place.
edit() { sed -i -e "$1" "$2"; }

fresh
expect "clean tree" 0 ok

fresh
rm BACKLOG-ARCHIVE.md
expect "no archive" 0 "not adopted"

fresh
rm BACKLOG.md
expect "archive without backlog" 1 "BACKLOG.md:1: file is missing"

# 1. A leading id twice across the files or within one; a citation is not an id.
fresh
edit 's/\*\*#9\*\*/**#2**/' BACKLOG.md
expect "id in both files" 1 "BACKLOG-ARCHIVE.md:3: id #2 also leads BACKLOG.md:39"

fresh
edit 's/\*\*#6\*\*/**#7**/' BACKLOG.md
expect "id twice in the backlog" 1 "BACKLOG.md:19: id #7 also leads BACKLOG.md:7"

fresh
edit 's/^- \*\*#10\*\* /- **#11** (renumbered from #1) /' BACKLOG.md
expect "renumbered citation" 0 ok

# 2. The five sections: unknown, missing, twice, out of order.
fresh
edit 's/^## Unplaced$/## Later/' BACKLOG.md
expect "unknown section" 1 "BACKLOG.md:37: section '## Later' is not one of the five"

fresh
edit "/^## Won't do$/d" BACKLOG.md
expect "missing section" 1 "BACKLOG.md:1: section '## Won't do' is missing"

fresh
echo "## Now" >> BACKLOG.md
expect "section twice" 1 "section '## Now' appears twice"

fresh
edit 's/^## Now$/## Unplaced/; 37s/^## Unplaced$/## Now/' BACKLOG.md
expect "sections out of order" 1 "BACKLOG.md:5: section '## Unplaced' is out of order"

# 3. The Placement line: present, last, single, in the vocabulary, and in its section.
fresh
edit '/Placement: now\./d' BACKLOG.md
expect "no placement" 1 "BACKLOG.md:7: open item does not end with a 'Placement:' line"

fresh
edit 's/^  Placement: now\.$/  Placement: now.\n  More text after it./' BACKLOG.md
expect "placement not last" 1 "BACKLOG.md:7: open item does not end with a 'Placement:' line"

fresh
edit 's/^  It breaks\.$/  Placement: unplaced./' BACKLOG.md
expect "two placements" 1 "BACKLOG.md:7: open item has 2 'Placement:' lines"

fresh
edit 's/Placement: now\./Placement: soon./' BACKLOG.md
expect "unknown placement" 1 "BACKLOG.md:9: placement 'soon' is not now"

fresh
edit 's/Placement: on touch `src\/app.ts`\./Placement: on touch src\/app.ts./' BACKLOG.md
expect "on touch without code marks" 1 "placement 'on touch src/app.ts' is not now"

fresh
edit 's/Placement: on touch `src\/app.ts`\./Placement: on touch `src\/app.ts` `src\/lib\/`./' BACKLOG.md
expect "on touch with two paths" 1 "is not now, milestone"

fresh
edit 's/Placement: unplaced\./Placement: now./' BACKLOG.md
expect "now under Unplaced" 1 "BACKLOG.md:40: placement 'now' sits outside '## Now'"

fresh
edit 's/Placement: milestone alpha\./Placement: milestone beta two./' BACKLOG.md
expect "milestone under the wrong ###" 1 \
  "BACKLOG.md:20: placement 'milestone beta two' sits outside '### beta two'"

fresh
edit 's/Placement: now\./Placement: trigger the next release./' BACKLOG.md
expect "trigger under Now" 1 "BACKLOG.md:9: placement 'trigger' sits outside '## On touch'"

fresh
edit 's/Placement: unplaced\./Placement: on touch `src\/app.ts`./' BACKLOG.md
expect "on touch under Unplaced" 1 "placement 'on touch' sits outside '## On touch'"

# 4. A closed item in the backlog, or an open one in the archive.
fresh
edit 's/^- \[ \] \*\*#7\*\*/- [x] **#7**/' BACKLOG.md
expect "closed item in the backlog" 1 "BACKLOG.md:7: closed '- [x]' item belongs in BACKLOG-ARCHIVE.md"

fresh
edit 's/^- \[x\] \*\*#1\*\*/- [ ] **#1**/' BACKLOG-ARCHIVE.md
expect "open item in the archive" 1 "BACKLOG-ARCHIVE.md:5: open '- [ ]' item belongs in BACKLOG.md"

# 5. The ordered list and the ### sections name the same milestones.
fresh
edit '/^2\. `beta two`/,/wrapped line\./d' BACKLOG.md
expect "### missing from the list" 1 "milestone '### beta two' is not in the ordered list"

fresh
edit 's/^1\. `alpha`: the first round\./1. `alpha`: the first round.\n3. `gamma`: later./' BACKLOG.md
expect "listed milestone with no ###" 1 "BACKLOG.md:14: milestone 'gamma' has no '### gamma' section"

# 6. An on touch path resolves from the repo root; a trailing slash marks a directory.
fresh
rm src/app.ts
expect "on touch file gone" 1 "BACKLOG.md:31: on touch file 'src/app.ts' does not exist"

fresh
rm -r src/lib
expect "on touch directory gone" 1 "BACKLOG.md:33: on touch directory 'src/lib/' does not exist"

fresh
edit 's/`src\/app.ts`/`src\/app.ts\/`/' BACKLOG.md
expect "file marked as a directory" 1 "on touch directory 'src/app.ts/' does not exist"

fresh
edit 's/`src\/lib\/`/`src\/lib`/' BACKLOG.md
expect "directory without its slash" 1 "BACKLOG.md:33: on touch path 'src/lib' is a directory; end it with a slash"

fresh
edit 's/`src\/app.ts`/`\/etc\/hostname`/' BACKLOG.md
expect "absolute on touch path" 1 "on touch path '/etc/hostname' is not a path from the repo root"

# The pilot's two files pass once their On touch paths exist, and fault on each one that doesn't.
rm -rf "$tmp/pilot"
mkdir -p "$tmp/pilot"
cp "$pilot/BACKLOG.md" "$pilot/BACKLOG-ARCHIVE.md" "$tmp/pilot/"
cd "$tmp/pilot" || exit 2
out=$(python3 -I "$script")
[ "$(grep -c 'does not exist$' <<<"$out")" -eq 33 ] || fail "pilot without paths: want 33 faults: $out"
paths=$(sed -nE 's/^ +Placement: on touch `([^`]+)`\.$/\1/p' BACKLOG.md | sort -u)
while read -r p; do
  case $p in
    */) mkdir -p "$p" ;;
    *) mkdir -p "$(dirname "$p")" && touch "$p" ;;
  esac
done <<<"$paths"
expect "pilot fixture" 0 ok

# --next-id: one past the highest id in both files, the working tree, and every branch.
fresh
expect "next id outside git" 0 11 --next-id
[ "$(python3 -I "$script" --next-id)" = 11 ] || fail "next id outside git is not 11"
git init -q -b main .
git -c user.name=t -c user.email=t@example.com add BACKLOG.md BACKLOG-ARCHIVE.md
git -c user.name=t -c user.email=t@example.com commit -qm base
git switch -qc side
edit 's/\*\*#9\*\*/**#40**/' BACKLOG.md
git -c user.name=t -c user.email=t@example.com commit -qam side
git switch -q main
[ "$(python3 -I "$script" --next-id)" = 41 ] || fail "next id misses the local branch"
git switch -qc remote
edit 's/\*\*#9\*\*/**#70**/' BACKLOG.md
git -c user.name=t -c user.email=t@example.com commit -qam remote
git update-ref refs/remotes/origin/remote HEAD
git switch -q main
git branch -qD remote
[ "$(python3 -I "$script" --next-id)" = 71 ] || fail "next id misses the remote-tracking branch"
edit 's/\*\*#7\*\*/**#90**/' BACKLOG.md
[ "$(python3 -I "$script" --next-id)" = 91 ] || fail "next id misses the working tree"

# --due: an Unplaced item over 30 days past its newest date mark, or with none, is printed.
fresh
[ -z "$(CHECK_BACKLOG_TODAY=2026-12-29 python3 -I "$script" --due)" ] || fail "due at 30 days"
CHECK_BACKLOG_TODAY=2026-12-30 expect "due at 31 days" 0 "BACKLOG.md:39: #9 newest date 2026-11-29, 31 days old" --due
edit 's/\*(renumbered from #2, 2026-11-29)\*/*(swept 2026-12-20)*/' BACKLOG.md
[ -z "$(CHECK_BACKLOG_TODAY=2026-12-30 python3 -I "$script" --due)" ] || fail "swept stamp not counted"
edit 's/ \*(2026-11-29)\* \*(swept 2026-12-20)\*//' BACKLOG.md
CHECK_BACKLOG_TODAY=2026-12-01 expect "no date" 0 "BACKLOG.md:39: #9 carries no date" --due
CHECK_BACKLOG_TODAY=not-a-date expect "bad date override" 0 "#9 carries no date" --due
rm BACKLOG-ARCHIVE.md
CHECK_BACKLOG_TODAY=2026-12-01 expect "due before adoption" 0 "#9 carries no date" --due

echo "check-backlog-test: ok"
