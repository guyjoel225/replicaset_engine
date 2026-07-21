#!/bin/bash
verifier_securite_secrets() {
    # Vérification des droits du fichier d'environnement (Doit être 600)
    local PERMS=$(stat -c "%a" "$ENGINE_DIR/config.env" 2>/dev/null)
    if [ "$PERMS" != "600" ]; then
        echo "[ATTENTION SÉCURITÉ] Les permissions de config.env sont trop larges ($PERMS). Correction en cours..."
        chmod 600 "$ENGINE_DIR/config.env"
    fi
}