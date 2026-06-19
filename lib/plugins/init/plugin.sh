#!/usr/bin/env bash

contain_init_run() {
    if [ ! -f "$CONTAIN_ROOT/install.sh" ]; then
        echo "contain init: setup helper not found: $CONTAIN_ROOT/install.sh" >&2
        return 1
    fi

    bash "$CONTAIN_ROOT/install.sh" "$@"
}

