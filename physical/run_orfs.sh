#!/usr/bin/env bash

set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

sudo docker run --rm \
    --user "$(id -u):$(id -g)" \
    -e HOME=/tmp \
    -v "$PROJECT_ROOT:/work" \
    openroad/orfs:latest \
    bash -c '
        set -e
        cd /OpenROAD-flow-scripts
        source ./env.sh
        cd flow

        make \
            DESIGN_CONFIG=/work/physical/config.mk \
            WORK_HOME=/work/physical/run \
            NUM_CORES=4 \
            "$@"
    ' _ "$@"