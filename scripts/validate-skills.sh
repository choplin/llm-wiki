#!/usr/bin/env bash
set -euo pipefail

readonly expected_version="v1.5.6"

if ! command -v skill-validator >/dev/null 2>&1; then
  printf 'error: skill-validator %s is required\n' "$expected_version" >&2
  exit 127
fi

actual_version="$(skill-validator --version)"
if [[ "$actual_version" != "skill-validator version $expected_version" ]]; then
  printf 'error: expected skill-validator %s, got %s\n' \
    "$expected_version" "$actual_version" >&2
  exit 1
fi

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

operation_skill_files=(
  skills/llm-wiki-base/SKILL.md
  skills/llm-wiki-capture/SKILL.md
  skills/llm-wiki-distill/SKILL.md
  skills/llm-wiki-overview/SKILL.md
  skills/llm-wiki-retrieve/SKILL.md
)
implicit_setup_pattern='(bash|sh) .*scripts/setup\.sh|Every llm-wiki skill runs that setup first|run its Setup|Setup resolves|Setup \+ scope'
if grep -En "$implicit_setup_pattern" "${operation_skill_files[@]}"; then
  printf '%s\n' \
    'error: llm-wiki operation skills must not run setup implicitly' >&2
  exit 1
fi

args=(check --strict --allow-extra-frontmatter)
if [[ "${GITHUB_ACTIONS:-}" == "true" ]]; then
  args+=(--emit-annotations)
fi

exec skill-validator "${args[@]}" skills/
