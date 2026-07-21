#!/bin/bash
executer_avec_retry() {
    local COMMAND="$@" local ATTEMPTS=3 local COUNT=1
    until $COMMAND; do
        local EXIT_CODE=$?
        if [ $COUNT -le $ATTEMPTS ]; then
            echo "[RETRY] Échec (Code: $EXIT_CODE). Nouvelle tentative $COUNT/$ATTEMPTS dans 10s..." >> "$LOG_FILE"
            sleep 10
            ((COUNT++))
        else
            return $EXIT_CODE
        fi
    done
    return 0
}