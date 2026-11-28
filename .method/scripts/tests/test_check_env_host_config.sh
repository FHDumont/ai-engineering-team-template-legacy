#!/usr/bin/env bash
# check-env.sh warns, without changing the exit code, about tracked files that cite a
# host config path outside $DUMONTECH_HOME (ADR-009).
# shellcheck source=.method/scripts/tests/lib.sh
source "$(dirname "$0")/lib.sh"

run_env() { # run_env <repo>: prints the output of check-env.sh and its exit code
  (cd "$1" && CHECK_ENV_OPENING=1 .method/scripts/check-env.sh 2>&1; echo "exit=$?")
}
mk() { # mk <content>: fake repo with one tracked script
  local r
  r="$(make_repo)"
  copy_scripts "$r"
  git -C "$r" remote add origin "https://github.com/acme/meu-app.git"
  printf '%s\n' "$1" >"$r/run.sh"
  git -C "$r" add .method run.sh
  git -C "$r" commit --quiet -m "chore: files"
  git -C "$r" checkout --quiet -b feat/x
  echo "$r"
}

out="$(run_env "$(mk 'source ~/.config/meu-app/agent.env')")"
assert_contains "$out" "warn: run.sh cites a host config path" "dot-config citation warns"
assert_contains "$out" "exit=0" "the warning does not change the exit code"

out="$(run_env "$(mk 'source ~/.meu-app/agent.env')")"
assert_contains "$out" "warn: run.sh cites" "dot-slug citation warns"

out="$(run_env "$(mk 'source "${HOME}/.config/x/a.env"')")"
assert_contains "$out" "warn: run.sh cites" "HOME in braces citation warns"

out="$(run_env "$(mk 'cache=~/.cache/meu-app/data')")"
assert_not_contains "$out" "host config path" "dot-cache is not config"

out="$(run_env "$(mk 'echo nothing')")"
assert_not_contains "$out" "host config path" "a repo without citations does not warn"

out="$(run_env "$(mk 'x=~/.config/ai-method/machine-limits.env')")"
assert_not_contains "$out" "host config path" "ai-method citations are skipped"

mkfile() { # mkfile <path> <content>: fake repo with a manifest and one tracked file at <path>
  local r
  r="$(make_repo)"
  copy_scripts "$r"
  git -C "$r" remote add origin "https://github.com/acme/meu-app.git"
  mkdir -p "$r/$(dirname "$1")" "$r/.github"
  printf "%s\n" "$2" >"$r/$1"
  printf '# manifest\n.github/update-notice.md\n' >"$r/.github/method-files.txt"
  git -C "$r" add .method .github "$1"
  git -C "$r" commit --quiet -m "chore: files"
  git -C "$r" checkout --quiet -b feat/x
  echo "$r"
}

out="$(run_env "$(mkfile docs/STATE.md 'config in ~/.config/meu-app/')")"
assert_contains "$out" "warn: docs/STATE.md cites a host config path" "a repo doc warns"

out="$(run_env "$(mkfile .github/workflows/deploy-prod.yml 'run: source ~/.config/meu-app/a.env')")"
assert_contains "$out" "warn: .github/workflows/deploy-prod.yml cites" "a repo workflow warns"

out="$(run_env "$(mkfile .github/update-notice.md 'see ~/.config/meu-app/a.env')")"
assert_not_contains "$out" "host config path" "a manifest file is skipped"

out="$(run_env "$(mkfile docs/process-design.md 'see ~/.config/meu-app/a.env')")"
assert_not_contains "$out" "host config path" "a method doc is skipped"

out="$(run_env "$(mkfile .env.example 'X=~/.config/meu-app/a.env')")"
assert_not_contains "$out" "host config path" ".env.example is skipped"

out="$(cd "$REPO" && CHECK_ENV_OPENING=1 .method/scripts/check-env.sh 2>&1 || true)"
assert_not_contains "$out" "host config path" "this repo does not warn"

finish
