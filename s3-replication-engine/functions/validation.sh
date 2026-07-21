#!/bin/bash
valider_environnement() {
    if ! command -v rclone &> /dev/null; then
        echo "Erreur : rclone n'est pas installé sur le système." && return 1
    fi
    if [ ! -f "$RCLONE_CONF" ]; then
        echo "Erreur : Fichier de configuration rclone absent ($RCLONE_CONF)." && return 1
    fi
    return 0
}