#!/bin/bash
extraire_metriques_rclone() {
    local CURRENT_LOG="$1"
    local METRICS_FILE="${ENGINE_DIR}/metrics/metrics_$(date +'%Y%m%d').stats"
    
    local DEBIT=$(grep -i "Transferred:" "$CURRENT_LOG" | grep -oE '[0-9.]+ [a-zA-Z]+/s' | tail -n 1)
    local CHECKS=$(grep -i "Checks:" "$CURRENT_LOG" | tail -n 1 | xargs)
    
    echo "$(date +'%H:%M:%S') - Débit: $DEBIT | $CHECKS" >> "$METRICS_FILE"
}