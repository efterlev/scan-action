#!/usr/bin/env bash
# Run `efterlev init` + `efterlev scan` (and optionally `efterlev agent gap`)
# against the target dir. Emits findings-count, report-path, and store-dir
# as action outputs. Called by the composite action.

set -euo pipefail

TARGET="${EFTERLEV_TARGET_DIR:-.}"
BASELINE="${EFTERLEV_BASELINE:-fedramp-20x-moderate}"
RUN_GAP_AGENT="${EFTERLEV_RUN_GAP_AGENT:-false}"
FAIL_ON_FINDING="${EFTERLEV_FAIL_ON_FINDING:-false}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Choose invocation style based on install method. container install sets
# EFTERLEV_IMAGE in the workflow env; pipx install leaves it unset.
if [ -n "${EFTERLEV_IMAGE:-}" ]; then
  # Container mode. Mount workspace at /repo; target-dir is relative to it.
  RUN=(docker run --rm -v "${GITHUB_WORKSPACE}:/repo" -w /repo "${EFTERLEV_IMAGE}")
  TARGET_INSIDE="$TARGET"
else
  # pipx mode.
  RUN=(efterlev)
  TARGET_INSIDE="$TARGET"
fi

# Resolve store dir (host-side path that both modes write to).
STORE_DIR="${GITHUB_WORKSPACE}/${TARGET#./}"
STORE_DIR="${STORE_DIR%/}/.efterlev"
# Collapse any double-slashes.
STORE_DIR="$(echo "$STORE_DIR" | sed 's|//|/|g')"

cd "${GITHUB_WORKSPACE}"

echo "::group::efterlev init"
"${RUN[@]}" init --target "$TARGET_INSIDE" --baseline "$BASELINE" || {
  echo "::notice::efterlev init already initialized this directory; continuing"
}
echo "::endgroup::"

echo "::group::efterlev scan"
"${RUN[@]}" scan --target "$TARGET_INSIDE"
echo "::endgroup::"

# Optional: run the Gap Agent if requested AND key is present.
if [ "$RUN_GAP_AGENT" = "true" ]; then
  if [ -z "${ANTHROPIC_API_KEY:-}" ]; then
    echo "::warning::run-gap-agent is true but ANTHROPIC_API_KEY is not set; skipping agent"
  else
    echo "::group::efterlev agent gap"
    "${RUN[@]}" agent gap --target "$TARGET_INSIDE" || {
      echo "::warning::Gap Agent exited non-zero; continuing with scan findings only"
    }
    echo "::endgroup::"
  fi
fi

# Resolve outputs.
REPORT_PATH=""
if [ -d "${STORE_DIR}/reports" ]; then
  REPORT_PATH="$(ls -t "${STORE_DIR}/reports/"*.html 2>/dev/null | head -1 || true)"
fi

FINDINGS_COUNT=0
if [ -f "${STORE_DIR}/store.db" ]; then
  FINDINGS_COUNT="$(python3 "${SCRIPT_DIR}/count-findings.py" "${STORE_DIR}/store.db")"
fi

echo "findings-count=${FINDINGS_COUNT}" >> "$GITHUB_OUTPUT"
echo "report-path=${REPORT_PATH}" >> "$GITHUB_OUTPUT"
echo "store-dir=${STORE_DIR}" >> "$GITHUB_OUTPUT"

echo "Scan complete: ${FINDINGS_COUNT} finding(s); report at ${REPORT_PATH}; store at ${STORE_DIR}"

if [ "$FAIL_ON_FINDING" = "true" ] && [ "${FINDINGS_COUNT:-0}" -gt 0 ]; then
  echo "::error::${FINDINGS_COUNT} finding(s) detected and fail-on-finding is true; exiting non-zero"
  exit 1
fi
