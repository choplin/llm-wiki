#!/usr/bin/env bash

set -euo pipefail

if ! command -v bats >/dev/null 2>&1; then
  printf '%s\n' 'error: bats-core is required (https://bats-core.readthedocs.io/en/stable/installation.html)' >&2
  exit 127
fi

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
exec bats "$repo_root/test/verbs.bats"
