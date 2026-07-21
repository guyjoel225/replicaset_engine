#!/bin/bash
# ==============================================================================
# MOTEUR DE SYNCHRONISATION RCLONE (DEEP SYNC)
# ==============================================================================

SRC_JOB="$1"
DEST_JOB="$2"

if [ -z "$SRC_JOB" ] || [ -z "$DEST_JOB" ]; then
    echo "Erreur : Source ou Destination non spécifiée."
    exit 1
fi

SCRIPT_DIR="$(dirname "$(readlink -f "$0")")"

# 1. Chargement de l'environnement
if [ -f "${SCRIPT_DIR}/config.env" ]; then
    source "${SCRIPT_DIR}/config.env"
else
    echo "Erreur : Fichier config.env introuvable."
    exit 1
fi

# Chargement robuste des fonctions mail (chemin absolu basé sur SCRIPT_DIR si ENGINE_DIR n'est pas défini)
ENGINE_DIR="${ENGINE_DIR:-$SCRIPT_DIR}"
if [ -f "${ENGINE_DIR}/functions/mail.sh" ]; then
    source "${ENGINE_DIR}/functions/mail.sh"
else
    echo "Erreur : Module ${ENGINE_DIR}/functions/mail.sh introuvable."
    exit 1
fi

# Nettoyage des caractères spéciaux pour les noms de fichiers/verrous
SAFE_SRC=$(echo "$SRC_JOB" | tr -cd '[:alnum:]_-')
SAFE_DEST=$(echo "$DEST_JOB" | tr -cd '[:alnum:]_-')

LOCK_FILE="${STATE_DIR}/running/${SAFE_SRC}_to_${SAFE_DEST}.pid"
CURRENT_LOG="${LOG_DIR}/sync_${SAFE_SRC}_to_${SAFE_DEST}.log"

# Gestion du verrou d'exécution
mkdir -p "${STATE_DIR}/running" 2>/dev/null
if [ -f "$LOCK_FILE" ]; then
    OLD_PID=$(cat "$LOCK_FILE" 2>/dev/null)
    if kill -0 "$OLD_PID" 2>/dev/null; then
        echo "[LOCK] Synchronisation déjà en cours (PID: $OLD_PID). Abandon."
        exit 1
    fi
fi

# Enregistrement du PID courant
echo $$ > "$LOCK_FILE"

# Nettoyage automatique du fichier de verrou à la fermeture du script
trap 'rm -f "$LOCK_FILE"; echo "[LOCK] Verrou libéré pour ${SRC_JOB} -> ${DEST_JOB}"' EXIT

echo "$(date +'%Y-%m-%d %H:%M:%S') - Début réplication : ${SRC_JOB} -> ${DEST_JOB}" > "$CURRENT_LOG"

# ==============================================================================
# EXÉCUTION OPTIMISÉE DE RCLONE SYNC
# ==============================================================================
rclone ${RCLONE_CONF:+--config "$RCLONE_CONF"} sync "$SRC_JOB" "$DEST_JOB" \
    --no-check-certificate \
    --s3-force-path-style \
    --transfers "${RCLONE_TRANSFERS:-12}" \
    --checkers "${RCLONE_CHECKERS:-24}" \
    --checksum \
    --update \
    --fast-list \
    --retries "${RCLONE_RETRIES:-3}" \
    --low-level-retries 15 \
    --s3-chunk-size "${RCLONE_CHUNK_SIZE:-64M}" \
    --s3-upload-concurrency 8 \
    --max-backlog 200000 \
    --stats 10m \
    --stats-one-line \
    --log-level INFO \
    --log-file="$CURRENT_LOG"

RCLONE_RC=$?

# Évaluation du statut
if [ $RCLONE_RC -eq 0 ]; then
    STATUT="SUCCESS"
else
    STATUT="ERROR"
fi

# Enregistrement du résultat et envoi de l'alerte
enregistrer_resultat_job "$STATUT" "$RCLONE_RC" "$SRC_JOB" "$DEST_JOB" "$CURRENT_LOG"

exit $RCLONE_RC
