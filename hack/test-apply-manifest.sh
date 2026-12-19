#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
sandbox=$(mktemp -d)
trap 'rm -rf "$sandbox"' EXIT
export PATH="$sandbox:$PATH" TMPDIR="$sandbox"
export RETRY_ATTEMPTS=2 RETRY_DELAY=0

cat >"$sandbox/curl" <<'STUB'
#!/usr/bin/env bash
set -eu
while [[ $1 != --output ]]; do shift; done
echo "$2" >> "$TMPDIR/downloads"
if (( $(wc -l < "$TMPDIR/downloads") <= failures )); then
    echo partial > "$2"
    exit 7
fi
echo complete > "$2"
STUB

cat >"$sandbox/kubectl" <<'STUB'
#!/usr/bin/env bash
set -eu
echo apply >> "$TMPDIR/applies"
[[ "$*" == "--context kind-test apply -f "*
    && $(cat "$5") == complete ]]
exit "$apply_status"
STUB
chmod +x "$sandbox/curl" "$sandbox/kubectl"

check() {
    export failures=$1 apply_status=$2
    local status=0
    : > "$sandbox/downloads"
    : > "$sandbox/applies"
    "$SCRIPT_DIR/apply-manifest.sh" kind-test https://example.invalid/test.yaml || status=$?
    [[ $status == "$3" ]]
    [[ $(wc -l < "$sandbox/downloads") -eq $4 ]]
    [[ $(wc -l < "$sandbox/applies") -eq $5 ]]
    [[ ! -e $(head -1 "$sandbox/downloads") ]]
}

# Failed downloads, apply status, expected status, downloads, applies.
check 0 0 0 1 1
check 1 0 0 2 1
check 2 0 7 2 0
check 0 9 9 1 1
