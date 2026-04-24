#!/usr/bin/env bash
# Install Efterlev via pipx or pull the container image.
# Called by the composite action; reads EFTERLEV_INSTALL_METHOD and
# EFTERLEV_VERSION from env.

set -euo pipefail

METHOD="${EFTERLEV_INSTALL_METHOD:-pipx}"
VERSION="${EFTERLEV_VERSION:-latest}"

case "$METHOD" in
  pipx)
    # pipx is pre-installed on GitHub-hosted runners.
    if [ "$VERSION" = "latest" ]; then
      pipx install efterlev
    else
      # Accept both "0.1.0" and "v0.1.0"
      VERSION="${VERSION#v}"
      pipx install "efterlev==${VERSION}"
    fi
    # Sanity check
    efterlev --version
    ;;

  container)
    # Pull now so `docker run` in run-scan.sh does not pull from within
    # the scan step (keeps step timings clean).
    if [ "$VERSION" = "latest" ]; then
      IMAGE="ghcr.io/efterlev/efterlev:latest"
    else
      VERSION="${VERSION#v}"
      IMAGE="ghcr.io/efterlev/efterlev:v${VERSION}"
    fi
    docker pull "$IMAGE"
    # Propagate to run-scan.sh via the workflow env file.
    echo "EFTERLEV_IMAGE=${IMAGE}" >> "$GITHUB_ENV"
    ;;

  *)
    echo "::error::Unknown install-method: '${METHOD}'. Valid values: 'pipx', 'container'."
    exit 1
    ;;
esac
