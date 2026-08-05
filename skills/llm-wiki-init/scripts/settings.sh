#!/usr/bin/env bash
# Read llm-wiki's user-owned settings without evaluating them as shell code.

set -euo pipefail

usage() {
  printf 'usage: %s get browse.viewer\n' "${0##*/}" >&2
  exit 64
}

if [[ $# -ne 2 || $1 != get || $2 != browse.viewer ]]; then
  usage
fi

config_file="${XDG_CONFIG_HOME:-$HOME/.config}/llm-wiki/config.toml"
[[ -f "$config_file" ]] || exit 1

awk '
  function trim(value) {
    sub(/^[[:space:]]+/, "", value)
    sub(/[[:space:]]+$/, "", value)
    return value
  }

  function fail(message) {
    printf "llm-wiki: %s:%d: %s\n", FILENAME, FNR, message > "/dev/stderr"
    invalid = 1
    exit
  }

  function parse_string(raw,    quote, value, escaped, i, char, rest) {
    raw = trim(raw)
    quote = substr(raw, 1, 1)
    if (quote != "\"" && quote != "\047") {
      fail("browse.viewer must be a quoted TOML string")
    }

    value = ""
    escaped = 0
    for (i = 2; i <= length(raw); i++) {
      char = substr(raw, i, 1)

      if (quote == "\"" && escaped) {
        if (char == "n") value = value "\n"
        else if (char == "r") value = value "\r"
        else if (char == "t") value = value "\t"
        else if (char == "\"") value = value "\""
        else if (char == "\\") value = value "\\"
        else fail("browse.viewer contains an unsupported escape")
        escaped = 0
        continue
      }

      if (quote == "\"" && char == "\\") {
        escaped = 1
        continue
      }

      if (char == quote) {
        rest = trim(substr(raw, i + 1))
        if (rest != "" && substr(rest, 1, 1) != "#") {
          fail("unexpected content after browse.viewer")
        }
        return value
      }

      value = value char
    }

    fail("unterminated browse.viewer string")
  }

  /^[[:space:]]*#/ || /^[[:space:]]*$/ { next }

  /^[[:space:]]*\[/ {
    section = $0
    sub(/[[:space:]]*#.*/, "", section)
    section = trim(section)
    in_browse = (section == "[browse]")
    next
  }

  in_browse && /^[[:space:]]*viewer[[:space:]]*=/ {
    if (found) fail("browse.viewer is defined more than once")
    raw = $0
    sub(/^[^=]*=/, "", raw)
    value = parse_string(raw)
    found = 1
  }

  END {
    if (invalid) exit 2
    if (!found) exit 1
    print value
  }
' "$config_file"
