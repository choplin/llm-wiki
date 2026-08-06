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
if implicit_setup_hits="$(grep -En "$implicit_setup_pattern" "${operation_skill_files[@]}")"; then
  printf '%s\n' "$implicit_setup_hits" >&2
  printf '%s\n' \
    'error: llm-wiki operation skills must not run setup implicitly' >&2
  exit 1
fi

args=(check --strict --allow-extra-frontmatter --allow-dirs agents --output compact)

# On CI, always show the report so the job log records what ran.
if [[ "${GITHUB_ACTIONS:-}" == "true" ]]; then
  exec skill-validator "${args[@]}" --emit-annotations skills/
fi

# Locally, stay silent on success and report only warnings and errors.
output="$(skill-validator "${args[@]}" skills/ 2>&1)" && exit 0
status=$?
printf '%s\n' "$output" >&2
exit "$status"
