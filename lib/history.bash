#!/usr/bin/env bash
# shellcheck shell=bash
# Timestamped history helpers shared by hsearch and the bashrc hook.

hs_config_path() {
  printf '%s\n' "${HS_CONFIG:-$HOME/.config/hsearch/history.yaml}"
}

hs_config_get() {
  local key=$1 default=${2-} config
  config=$(hs_config_path)
  python3 - "$config" "$key" "$default" <<'PY'
import json
import os
import sys

path, key, default = sys.argv[1], sys.argv[2], sys.argv[3]
data = {}
if os.path.exists(path):
    with open(path, encoding="utf-8") as fh:
        data = json.load(fh)
value = data.get(key, default)
if isinstance(value, list):
    print("\n".join(str(item) for item in value))
else:
    print(value)
PY
}

hs_expand_home() {
  case "$1" in
    "~/"*) printf '%s/%s\n' "$HOME" "${1:2}" ;;
    *) printf '%s\n' "$1" ;;
  esac
}

hs_now() {
  date +%s
}

hs_should_ignore() {
  local cmd=$1 ignore pattern
  ignore=$(hs_config_get ignore "")
  [ -n "$ignore" ] || return 1
  while IFS= read -r pattern; do
    [ -n "$pattern" ] || continue
    if [ "$cmd" = "$pattern" ]; then
      return 0
    fi
  done <<< "$ignore"
  return 1
}

hs_normalize() {
  local cmd=$1
  cmd="${cmd#"${cmd%%[![:space:]]*}"}"
  cmd="${cmd%"${cmd##*[![:space:]]}"}"
  printf '%s\n' "$cmd"
}

hs_append() {
  local raw cmd ts index window last
  raw=${1-}
  cmd=$(hs_normalize "$raw")
  [ -n "$cmd" ] || return 0
  if hs_should_ignore "$cmd"; then
    return 0
  fi
  ts=$(hs_now)
  index=$(hs_expand_home "$(hs_config_get index_file "$HOME/.bash_history.tsv")")
  window=$(hs_config_get dedupe_window 40)
  case "$window" in
    ''|*[!0-9]*) window=40 ;;
  esac
  mkdir -p "$(dirname -- "$index")"
  last=$(tail -n "$window" "$index" 2>/dev/null | cut -f2- | grep -Fx -- "$cmd" | tail -n 1 || true)
  if [ -n "$last" ]; then
    return 0
  fi
  printf '%s\t%s\n' "$ts" "$cmd" >> "$index"
}

hs_search() {
  local pattern=$1 limit=${2:-20} index
  index=$(hs_expand_home "$(hs_config_get index_file "$HOME/.bash_history.tsv")")
  if [ ! -f "$index" ]; then
    return 1
  fi
  awk -F '\t' -v pat="$pattern" -v lim="$limit" '
    {
      command = substr($0, index($0, "\t") + 1)
      if (command ~ pat) {
        when = strftime("%Y-%m-%d %H:%M", $1)
        printf "%s  %s\n", when, command
        found = 1
        seen++
        if (seen >= lim) {
          exit
        }
      }
    }
    END {
      if (!found) {
        exit 1
      }
    }
  ' "$index"
}
