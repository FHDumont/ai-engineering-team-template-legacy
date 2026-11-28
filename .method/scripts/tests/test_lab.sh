#!/usr/bin/env bash
# Tests of lab.sh (issue #355): target choice, links, switching labs, declaration errors.
# shellcheck source=.method/scripts/tests/lib.sh
source "$(dirname "$0")/lib.sh"

repo="$(make_repo)"
copy_scripts "$repo"
printf '.worktrees/\n.env\n' >"$repo/.gitignore"
mkdir -p "$repo/.github"
cat >"$repo/.github/lab" <<'L'
# comment
up: echo "UP $LAB_ISSUE in $(pwd -P)" >>"$LAB_MAIN_DIR/../lab.log"
down: echo "DOWN $LAB_ISSUE in $(pwd -P)" >>"$LAB_MAIN_DIR/../lab.log"
link: .env
link: missing-file
L
git -C "$repo" add .method .gitignore .github
git -C "$repo" commit --quiet -m "chore: scripts"
echo SECRET >"$repo/.env"
printf '#!/bin/sh\nexit 1\n' >"$TMP/gh-stub"
mkdir -p "$TMP/bin"
cp "$TMP/gh-stub" "$TMP/bin/gh"
chmod +x "$TMP/bin/gh"
export PATH="$TMP/bin:$PATH"

lab() { (cd "$repo" && .method/scripts/lab.sh "$@"); }
log() { cat "$TMP/lab.log" 2>/dev/null || true; }
reset() { rm -f "$TMP/lab.log" "$repo/.worktrees/lab-active"; }
mainp="$(cd "$repo" && pwd -P)"

# No worktree: main.
reset
assert_status 0 "up with no worktree" lab
assert_contains "$(log)" "UP  in $mainp" "starts main"
assert_contains "$(lab status)" "lab up: main" "status says main"

# A worktree: it is chosen, links are made, the real file is kept.
git -C "$repo" worktree add --quiet -b feat/issue-7-x "$repo/.worktrees/issue-7" main
wt="$(cd "$repo/.worktrees/issue-7" && pwd -P)"
reset
assert_status 0 "up with one worktree" lab up
assert_contains "$(log)" "UP 7 in $wt" "starts the worktree with it as cwd"
assert_eq "$mainp/.env" "$(readlink "$wt/.env")" ".env is a symbolic link to main"
assert_eq 0 "$([ -e "$wt/missing-file" ] || [ -L "$wt/missing-file" ] && echo 1 || echo 0)" "a missing link path creates nothing"
assert_contains "$(lab status)" "#7" "status names the phase"

# Real file stays, with a warning.
rm "$wt/.env"
echo MINE >"$wt/.env"
reset
assert_status 0 "up keeps a real file" lab up
assert_eq MINE "$(cat "$wt/.env")" "real file intact"
assert_contains "$(last_output)" "warning: .env already exists" "warns"
rm "$wt/.env"

# Several worktrees: asks, answer from stdin.
git -C "$repo" worktree add --quiet -b feat/issue-8-y "$repo/.worktrees/issue-8" main
wt8="$(cd "$repo/.worktrees/issue-8" && pwd -P)"
reset
assert_status 1 "several worktrees and no answer" sh -c "cd '$repo' && .method/scripts/lab.sh up </dev/null"
assert_contains "$(last_output)" "#8" "lists the phases"
assert_eq "" "$(log)" "nothing started without an answer"
printf '8\n' | (cd "$repo" && .method/scripts/lab.sh up >/dev/null 2>&1)
assert_contains "$(log)" "UP 8 in $wt8" "the answer picks the phase"

# Switching: down of the registered lab first, never two registered.
reset
lab up 7 >/dev/null 2>&1
lab up 8 >/dev/null 2>&1
assert_eq "DOWN 7 in $wt" "$(log | sed -n 2p)" "down of the previous lab runs first"
assert_eq "UP 8 in $wt8" "$(log | sed -n 3p)" "then the new lab starts"
assert_eq 1 "$(wc -l <"$repo/.worktrees/lab-active" | tr -d ' ')" "one registration"
lab up --main >/dev/null 2>&1
assert_eq "DOWN 8 in $wt8" "$(log | sed -n 4p)" "main switch stops the phase"
assert_contains "$(lab status)" "main" "status says main after the switch"

# Registered folder gone: the down runs in main.
lab up 7 >/dev/null 2>&1
rm -rf "$wt"
git -C "$repo" worktree prune
: >"$TMP/lab.log"
assert_status 0 "down with the folder gone" lab down
assert_contains "$(log)" "DOWN 7 in $mainp" "down runs in main"
assert_contains "$(lab status)" "no lab is up" "registration cleared"

# Missing declaration.
mv "$repo/.github/lab" "$TMP/lab.saved"
reset
assert_status 1 "no .github/lab" lab up
assert_contains "$(last_output)" "declare" "says what to declare"
assert_eq 0 "$([ -e "$repo/.worktrees/lab-active" ] && echo 1 || echo 0)" "no registration"
printf '# only comments\n' >"$repo/.github/lab"
assert_status 1 "no up: line" lab up
assert_contains "$(last_output)" "up:" "names the missing line"
assert_status 0 "--help works" lab --help
rm "$repo/.github/lab"
mv "$TMP/lab.saved" "$repo/.github/lab"

# An up: that fails halfway still leaves the registration: status and down reach what is up.
cp "$repo/.github/lab" "$TMP/lab.saved"
cat >"$repo/.github/lab" <<'L'
up: echo "UP $LAB_ISSUE in $(pwd -P)" >>"$LAB_MAIN_DIR/../lab.log"; echo "half-up" >&2; exit 3
down: echo "DOWN $LAB_ISSUE in $(pwd -P)" >>"$LAB_MAIN_DIR/../lab.log"
L
reset
assert_status 1 "up that fails exits non-zero" lab up --main
assert_contains "$(last_output)" "up: command failed" "says the up: command failed"
assert_contains "$(lab status)" "lab up: main" "status reaches the lab that failed"
assert_contains "$(cat "$repo/.worktrees/lab-active")" "$mainp" "registration names the folder where up ran"
: >"$TMP/lab.log"
assert_status 0 "down after a failed up" lab down
assert_contains "$(log)" "DOWN  in $mainp" "down runs the down: in that folder"
assert_contains "$(lab status)" "no lab is up" "registration cleared by down"
reset
lab up --main >/dev/null 2>&1 || true
: >"$TMP/lab.log"
lab up 8 >/dev/null 2>&1 || true
assert_eq "DOWN  in $mainp" "$(log | sed -n 1p)" "another up runs the down: of the failed lab first"
mv "$TMP/lab.saved" "$repo/.github/lab"

finish
