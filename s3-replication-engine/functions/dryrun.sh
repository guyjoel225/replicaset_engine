#!/bin/bash
simuler_replication() {
    local SRC="$1" local DEST="$2"
    echo "[DRY-RUN] Simulation de réplication lancée..."
    rclone --config "$RCLONE_CONF" sync "$SRC" "$DEST" --dry-run --log-level INFO
}