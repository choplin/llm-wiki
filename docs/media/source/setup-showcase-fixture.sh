#!/usr/bin/env bash
set -euo pipefail

showcase_root=$1
repository_root=$2

"$repository_root/scripts/setup-test-fixture.sh" "$showcase_root" >/dev/null
