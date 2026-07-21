#!/usr/bin/env bash
set -euo pipefail

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo=$(cd -- "$here/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

export HOME="$tmp/home"
mkdir -p "$HOME/.config/hsearch"
cat > "$HOME/.config/hsearch/history.yaml" <<'JSON'
{
  "history_file": "~/.bash_history",
  "index_file": "~/.bash_history.tsv",
  "dedupe_window": 3,
  "ignore": ["ls", "cd", "pwd"]
}
JSON

# shellcheck source=../lib/history.bash
source "$repo/lib/history.bash"

fail() {
  printf 'not ok: %s\n' "$1" >&2
  exit 1
}

count_index() {
  if [ -f "$HOME/.bash_history.tsv" ]; then
    wc -l < "$HOME/.bash_history.tsv" | tr -d ' '
  else
    printf '0\n'
  fi
}

hs_append "echo one"
[ "$(count_index)" = "1" ] || fail "append writes one row"

hs_append "echo one"
[ "$(count_index)" = "1" ] || fail "window dedupe blocks repeat"

hs_append "ls"
[ "$(count_index)" = "1" ] || fail "ignore list blocks no-op"

hs_append "echo two"
hs_append "echo three"
hs_append "echo four"
hs_append "echo one"
[ "$(count_index)" = "5" ] || fail "old duplicate leaves window"

hs_search 'echo two' 1 > "$tmp/search.out"
grep -q 'echo two' "$tmp/search.out" || fail "search prints match"
[ "$(wc -l < "$tmp/search.out" | tr -d ' ')" = "1" ] || fail "search limit applies"

if hs_search 'missing' 5 >/dev/null 2>&1; then
  fail "missing pattern returns non-zero"
fi

printf 'ok: history helpers\n'
