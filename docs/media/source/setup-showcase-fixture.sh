#!/usr/bin/env bash
set -euo pipefail

showcase_root="$1"
repository_root="$2"
data_home="$showcase_root/data"
config_home="$showcase_root/config"
notebook="$data_home/llm-wiki"
demo_repository="$showcase_root/worktree/llm-wiki-demo"

mkdir -p "$data_home" "$config_home" "$demo_repository"
git init --quiet "$demo_repository"

XDG_DATA_HOME="$data_home" \
XDG_CONFIG_HOME="$config_home" \
  bash "$repository_root/skills/llm-wiki-init/scripts/setup.sh" >/dev/null

mkdir -p "$notebook/llm-wiki-demo"
cp "$repository_root/docs/media/source/fixtures/"*.md \
  "$notebook/llm-wiki-demo/"

zk --notebook-dir="$notebook" --no-input index
