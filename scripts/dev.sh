#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
"$ROOT/scripts/build.sh"
exec "$ROOT/scripts/device.sh" "$($ROOT/scripts/find-hap.sh app)"
