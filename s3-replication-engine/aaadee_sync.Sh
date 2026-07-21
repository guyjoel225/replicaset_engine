#!/bin/bash
# ==============================================================================
# SCRIPT MAÎTRE : RÉPLICATION DE RATTRAPAGE COMPLET (DEEP SYNC)
# ==============================================================================

# 1. Chargement de l'environnement et des variables globales
SCRIPT_DIR="$(dirname "$(readlink -f "$0")")"
if [ -f "${SCRIPT_DIR}/config.env" ]; then
    source "${SCRIPT_DIR}/config.env"
else
    echo "Erreur : Le fichier config.env est introuvable."
    exit 1
fi

# 2. Chargement des modules de fonctions
source "${ENGINE_DIR}/functions/lock.sh"
source "${ENGINE_DIR}/functions/mail.sh"

# 3. Vérification des paramètres d'entrée
if [ "$#" -ne 2 ]; then
    echo "Erreur : Vous devez fournir exactement 2 paramètres."
    echo "Usage  : $0 <REMOTE_SOURCE:BUCKET> <REMOTE_DESTINATION:BUCKET>"
    echo "Exemple: $0 huawei-obs:prod-bucket scality:backup-bucket"
    exit 1
fi

SRC="$1"
DEST="$2"

# 4. Nettoyage des arguments pour la création des fichiers uniques
CLEAN_SRC=$(echo "$SRC" | tr -cd '[:alnum:]_-')
CLEAN_DEST=$(echo "$DEST" | tr -cd '[:alnum:]_-')

# Définition des chemins dynamiques de logs et d'états
LOG_FILE="${LOG_DIR}/deep_sync_${CLEAN_SRC}_$(date +'%Y%m%d_%H%M%S').log"
STATE_FILE_RUNNING="${STATE_DIR}/running/${CLEAN_SRC}_to_${CLEAN_DEST}.pid"
STATE_FILE_COMPLETED="${STATE_DIR}/completed/${CLEAN_SRC}_to_${CLEAN_DEST}"
STATE_FILE_FAILED="${STATE_DIR}/failed/${CLEAN_SRC}_to_${CLEAN_DEST}"

# 5. Tentative d'acquisition du verrou via le module lock.sh
acquerir_verrou "$CLEAN_SRC" "$CLEAN_DEST"
if [ $? -ne 0 ]; then
    exit 1
fi

# 6. Gestion des états : Passage en statut "RUNNING"
mkdir -p "${STATE_DIR}/running" "${STATE_DIR}/completed" "${STATE_DIR}/failed"
echo "$$" > "$STATE_FILE_RUNNING"
rm -f "$STATE_FILE_COMPLETED" "$STATE_FILE_FAILED"

# 7. Initialisation de la journalisation
echo "=====================================================================" >> "$LOG_FILE"
echo "DÉBUT DE LA SYNCHRONISATION : $(date +'%Y-%m-%d %H:%M:%S')" >> "$LOG_FILE"
echo "Source      : $SRC" >> "$LOG_FILE"
echo "Destination : $DEST" >> "$LOG_FILE"
echo "=====================================================================" >> "$LOG_FILE"

# 8. Exécution industrielle de Rclone
rclone --config "$RCLONE_CONF" sync "$SRC" "$DEST" \
    --no-check-certificate \
    --s3-force-path-style \
    --transfers "$RCLONE_TRANSFERS" \
    --checkers "$RCLONE_CHECKERS" \
    --checksum \
    --update \
    --fast-list \
    --retries "$RCLONE_RETRIES" \
    --low-level-retries 15 \
    --s3-chunk-size "$RCLONE_CHUNK_SIZE" \
    --s3-upload-concurrency 8 \
    --max-backlog 200000 \
    --stats 10m \
    --stats-one-line \
    --log-level INFO >> "$LOG_FILE" 2>&1

SCRIPT_RC=$?

# 9. Traitement des résultats, cycle de vie et alertes
if [ $SCRIPT_RC -eq 0 ]; then
    echo "=====================================================================" >> "$LOG_FILE"
    echo "DEEP SYNC TERMINÉ AVEC SUCCÈS à $(date +'%Y-%m-%d %H:%M:%S')" >> "$LOG_FILE"
    echo "=====================================================================" >> "$LOG_FILE"
    
    # Mise à jour de l'état
    date +'%Y-%m-%d %H:%M:%S' > "$STATE_FILE_COMPLETED"
    rm -f "$STATE_FILE_RUNNING"
    
    # Notification Succès
    enregistrer_resultat_job "SUCCESS" "$SCRIPT_RC" "$SRC" "$DEST" "$LOG_FILE"
else
    echo "=====================================================================" >> "$LOG_FILE"
    echo "ERREUR lors du Deep Sync (Code: $SCRIPT_RC) à $(date +'%Y-%m-%d %H:%M:%S')" >> "$LOG_FILE"
    echo "=====================================================================" >> "$LOG_FILE"
    
    # Mise à jour de l'état
    echo "Code Retour: $SCRIPT_RC à $(date +'%Y-%m-%d %H:%M:%S')" > "$STATE_FILE_FAILED"
    rm -f "$STATE_FILE_RUNNING"
    
    # Notification Échec
    enregistrer_resultat_job "ERROR" "$SCRIPT_RC" "$SRC" "$DEST" "$LOG_FILE"
fi

exit $SCRIPT_RC
