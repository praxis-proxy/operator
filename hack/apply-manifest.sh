#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
context=$1
url=$2
manifest=$(mktemp)
trap 'rm -f "$manifest"' EXIT

# Retry the read only. A failed apply may already have changed the cluster.
"$SCRIPT_DIR/retry.sh" curl --fail --location --silent --show-error \
    --max-time 120 --output "$manifest" "$url"
kubectl --context "$context" apply -f "$manifest"
