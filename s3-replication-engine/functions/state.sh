#!/bin/bash
maj_etat_job() {
    local STATUT="$1" local KEY="$2"
    rm -f "$STATE_DIR/running/${KEY}.pid" "$STATE_DIR/completed/${KEY}" "$STATE_DIR/failed/${KEY}"
    case "$STATUT" in
        "running")   echo "$$" > "$STATE_DIR/running/${KEY}.pid" ;;
        "completed") date +'%Y-%m-%d %H:%M:%S' > "$STATE_DIR/completed/${KEY}" ;;
        "failed")    date +'%Y-%m-%d %H:%M:%S' > "$STATE_DIR/failed/${KEY}" ;;
    esac
}