#!/usr/bin/env bash
# Rebuilds the installable shader pack zip (shaders/ must sit at the root of the zip).
set -euo pipefail
cd "$(dirname "$0")"
rm -f GoldenHour-Shaders.zip
zip -rq -X GoldenHour-Shaders.zip shaders README.md
echo "built GoldenHour-Shaders.zip"
