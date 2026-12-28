#!/bin/sh
# Everything an agent or CI must pass before a change is done.
set -eu
cd "$(dirname "$0")/.."
sh -n src/launch.sh
sh -n scripts/build.sh
bash -n tests/launch_test.sh
if command -v shellcheck >/dev/null; then shellcheck -S warning src/launch.sh scripts/*.sh; else echo "shellcheck not installed, skipped"; fi
bash tests/launch_test.sh
sh scripts/build.sh
