#!/usr/bin/env bash
#: lab.sh: the owner starts and stops the lab of a phase (or of main) from the terminal.
#:
#: Usage: lab.sh [up] [<issue> | --main]   |   lab.sh down   |   lab.sh status
#:
#: The only method script the owner runs (written exception to rule 1 of AGENTS.md); a phase
#: child never starts the lab, it only quotes this command. The repository declares its lab in
#: .github/lab (a file of the repository, never overwritten by a method update), one line each:
#:   up: <command>      starts the lab
#:   down: <command>    stops it
#:   link: <path>       a file or folder outside git (.env, ...) to link into the worktree
#: Lines starting with # and blank lines are ignored.
#:
#: up (default): with no phase worktree it starts main; with one, that worktree; with several,
#: it lists "#n - title" and asks which (the answer comes from stdin; with no answer it exits
#: with the list). "up <n>" and "up --main" pick without asking. Each link: path that exists in
#: main becomes a symbolic link in the worktree to the file of main, never a copy; a real file
#: already there stays and a warning is printed. A link: path that git does not ignore also
#: warns, since the link could end in a commit. The up: command runs with the chosen folder as
#: the current directory and LAB_DIR, LAB_MAIN_DIR and LAB_ISSUE (empty for main) exported;
#: COMPOSE_PROJECT_NAME defaults to the slug of the repository, so every lab is the same compose project.
#: One lab at a time: the one registered in .worktrees/lab-active is stopped (its down: command,
#: run in its folder, or in main when the folder is gone) before the new one starts.
#: down: stops the registered lab and clears the registration. status: tells which lab is up.
#: Without .github/lab or without up: it exits non-zero saying what to declare, creating nothing.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=.method/scripts/lib/common.sh
source "$HERE/lib/common.sh"

main_dir="$(git worktree list --porcelain | sed -n '1s/^worktree //p')"
[ -n "$main_dir" ] || die "not inside a git repository"
conf="$main_dir/.github/lab"
registry="$main_dir/.worktrees/lab-active"

# conf_values <key>: the values of the lines "<key>: <value>" of .github/lab.
conf_values() {
  [ -f "$conf" ] || return 0
  sed -n -E "s/^${1}:[[:space:]]*(.*[^[:space:]])[[:space:]]*$/\\1/p" "$conf"
}
need_conf() { # need_conf <key>
  [ -f "$conf" ] || die ".github/lab does not exist: declare the lab of this repository there (lines 'up: <command>', 'down: <command>' and 'link: <path>')"
  [ -n "$(conf_values "$1")" ] || die ".github/lab has no '$1:' line: declare the command that $([ "$1" = up ] && echo starts || echo stops) the lab"
}
issue_title() { # issue_title <n>
  local t
  t="$(gh issue view "$1" --json title --jq .title 2>/dev/null || true)"
  printf '%s' "${t:-issue $1}"
}
# registered: prints "<dir>|<issue>|<label>" of the active lab; empty when none.
registered() { [ -f "$registry" ] && cat "$registry" || true; }

# phase_worktrees: "<n>\t<dir>" per phase worktree, ordered.
phase_worktrees() {
  local dir base n
  while IFS= read -r dir; do
    base="$(basename "$dir")"
    case "$base" in
      issue-[0-9]*) ;;
      *) continue ;;
    esac
    n="${base#issue-}"
    n="${n%%-*}"
    printf '%s\t%s\n' "$n" "$dir"
  done < <(git worktree list --porcelain | sed -n 's/^worktree //p' | sort)
}

run_cmd() { # run_cmd <dir> <issue> <command>
  (
    cd "$1"
    export LAB_DIR="$1" LAB_MAIN_DIR="$main_dir" LAB_ISSUE="$2"
    export COMPOSE_PROJECT_NAME="${COMPOSE_PROJECT_NAME:-$(slug_ascii "$(basename "$main_dir")")}"
    bash -c "$3"
  )
}

stop_registered() { # stop_registered: runs the down: of the registered lab and clears it
  local dir issue label cmd
  IFS='|' read -r dir issue label <<<"$(registered)"
  [ -n "$dir" ] || return 0
  [ -d "$dir" ] || dir="$main_dir"
  need_conf down
  cmd="$(conf_values down | tail -n 1)"
  echo "stopping the lab of $label"
  run_cmd "$dir" "$issue" "$cmd"
  rm -f "$registry"
}

link_files() { # link_files <worktree>
  local p src dst
  while IFS= read -r p; do
    src="$main_dir/$p"
    dst="$1/$p"
    [ -e "$src" ] || [ -L "$src" ] || continue
    git -C "$main_dir" check-ignore -q -- "$p" || echo "warning: link '$p' is not ignored by git: the link could end in a commit" >&2
    if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then continue; fi
    if [ -e "$dst" ] || [ -L "$dst" ]; then
      echo "warning: $p already exists in the worktree; left as it is" >&2
      continue
    fi
    mkdir -p "$(dirname "$dst")"
    ln -s "$src" "$dst"
    echo "linked $p"
  done < <(conf_values link)
}

choose() { # choose <arg>: sets target_dir, target_issue, target_label
  local rows count n dir answer
  target_dir="$main_dir" target_issue="" target_label="main"
  case "${1:-}" in
    --main) return 0 ;;
    "") ;;
    *[!0-9]*) die "unknown argument: $1 (see --help)" 2 ;;
    *)
      dir="$(phase_worktrees | awk -F'\t' -v n="$1" '$1 == n && !d { print $2; d = 1 }')"
      [ -n "$dir" ] || die "no worktree for phase #$1"
      target_dir="$dir" target_issue="$1" target_label="#$1 — $(issue_title "$1")"
      return 0 ;;
  esac
  rows="$(phase_worktrees)"
  [ -n "$rows" ] || return 0
  count="$(printf '%s\n' "$rows" | wc -l | tr -d ' ')"
  if [ "$count" = 1 ]; then
    IFS=$'\t' read -r n dir <<<"$rows"
  else
    echo "several phases are open:" >&2
    while IFS=$'\t' read -r n dir; do
      echo "  #$n — $(issue_title "$n")" >&2
    done <<<"$rows"
    printf 'which one (number, or "main")? ' >&2
    answer=""
    read -r answer || true
    answer="${answer#\#}"
    [ -n "$answer" ] || die "several phases are open and no answer was given: run 'lab.sh up <n>' or 'lab.sh up --main'"
    [ "$answer" != main ] || return 0
    dir="$(printf '%s\n' "$rows" | awk -F'\t' -v n="$answer" '$1 == n && !d { print $2; d = 1 }')"
    [ -n "$dir" ] || die "no worktree for phase #$answer"
    n="$answer"
  fi
  target_dir="$dir" target_issue="$n" target_label="#$n — $(issue_title "$n")"
}

cmd="up"
case "${1:-}" in
  -h|--help) print_help "$0"; exit 0 ;;
  up|down|status) cmd="$1"; shift ;;
esac

case "$cmd" in
  up)
    [ $# -le 1 ] || die "too many arguments (see --help)" 2
    need_conf up
    choose "${1:-}"
    reg_dir="" reg_issue=""
    IFS='|' read -r reg_dir reg_issue _ <<<"$(registered)"
    if [ -n "$reg_dir" ] && { [ "$reg_dir" != "$target_dir" ] || [ "$reg_issue" != "$target_issue" ]; }; then
      stop_registered
    fi
    [ "$target_dir" = "$main_dir" ] || link_files "$target_dir"
    echo "starting the lab of $target_label"
    # Register before running up:, so a lab that comes up halfway stays reachable by status/down.
    mkdir -p "$(dirname "$registry")"
    printf '%s|%s|%s\n' "$target_dir" "$target_issue" "$target_label" >"$registry"
    run_cmd "$target_dir" "$target_issue" "$(conf_values up | tail -n 1)" ||
      die "the up: command failed in $target_dir (the lab is registered: run 'lab.sh down' to stop what came up)"
    ;;
  down)
    [ $# -eq 0 ] || die "too many arguments (see --help)" 2
    if [ -z "$(registered)" ]; then echo "no lab is up"; exit 0; fi
    stop_registered
    ;;
  status)
    label=""
    IFS='|' read -r _ _ label <<<"$(registered)"
    if [ -n "$label" ]; then echo "lab up: $label"; else echo "no lab is up"; fi
    ;;
esac
