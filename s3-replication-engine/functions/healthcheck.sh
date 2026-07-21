#!/bin/bash
verifier_sante_bucket() {
    local TARGET="$1"
    echo "Vérification d'accès à la cible : $TARGET"
    rclone --config "$RCLONE_CONF" lsd "$TARGET" &> /dev/null
    if [ $? -eq 0 ]; then
        echo "[HEALTH OK] Bucket accessible." && return 0
    else
        echo "[HEALTH CRITICAL] Impossible de joindre le bucket." && return 1
    fi
}