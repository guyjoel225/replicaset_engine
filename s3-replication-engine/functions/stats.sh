#!/bin/bash
calculer_stats_bucket() {
    local BUCKET="$1"
    # Récupère la taille globale et le nombre d'objets sans transférer
    rclone --config "$RCLONE_CONF" size "$BUCKET"
}