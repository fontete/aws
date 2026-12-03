#!/usr/bin/env bash
# Entry point used by scripts/run-all.sh: deploy, then play the scenario.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
"$here/deploy.sh"
"$here/run-scenario.sh"
