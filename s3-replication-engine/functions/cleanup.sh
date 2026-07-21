#!/bin/bash
nettoyer_session() {
    local LOCK_FILE_PATH="$1"
    # Relâche le descripteur de verrou flock propre à la session
    exec 9>&-
    [ -f "$LOCK_FILE_PATH" ] && rm -f "$LOCK_FILE_PATH"
    # Supprime les logs vieux de plus de 30 jours pour préserver le disque
    find "$LOG_DIR" -type f -name "*.log" -mtime +30 -delete
}