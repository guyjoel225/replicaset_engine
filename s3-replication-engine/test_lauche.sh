#!/bin/bash
# ==============================================================================
# LANCEUR AUTOMATIQUE : PLANIFICATION DES JOBS S3
# ==============================================================================

SCRIPT_DIR="$(dirname "$(readlink -f "$0")")"

# 1. Chargement de l'environnement
if [ -f "${SCRIPT_DIR}/config.env" ]; then
    source "${SCRIPT_DIR}/config.env"
else
    echo "Erreur : Fichier config.env introuvable."
    exit 1
fi

JOBS_FILE="${ENGINE_DIR}/jobs.txt"
MASTER_SCRIPT="${ENGINE_DIR}/deep_sync.sh"
GLOBAL_LAUNCH_LOG="${LOG_DIR}/launcher_global.log"

# Vérification de l'existence des fichiers cibles
if [ ! -f "$JOBS_FILE" ] || [ ! -f "$MASTER_SCRIPT" ]; then
    echo "Erreur : Fichier jobs.txt ou deep_sync.sh manquant."
    exit 1
fi

echo "=====================================================================" >> "$GLOBAL_LAUNCH_LOG"
echo "LANCEMENT DE LA SESSION DE PLANIFICATION : $(date +'%Y-%m-%d %H:%M:%S')" >> "$GLOBAL_LAUNCH_LOG"
echo "=====================================================================" >> "$GLOBAL_LAUNCH_LOG"

# 2. Lecture et exécution séquentielle des lignes du fichier jobs.txt
while IFS= read -r line || [ -n "$line" ]; do
    # Ignorer les lignes vides et les commentaires
    [[ -z "$line" || "$line" =~ ^[[:space:]]*# ]] && continue

    # Extraction de la source et de la destination
    SRC_JOB=$(echo "$line" | awk '{print $1}')
    DEST_JOB=$(echo "$line" | awk '{print $2}')

    if [ -z "$SRC_JOB" ] || [ -z "$DEST_JOB" ]; then
        echo "$(date +'%Y-%m-%d %H:%M:%S') - [ERREUR] Ligne mal configurée ignorée : $line" >> "$GLOBAL_LAUNCH_LOG"
        continue
    fi

    echo "$(date +'%Y-%m-%d %H:%M:%S') - [INFO] Démarrage du job: $SRC_JOB ➔ $DEST_JOB" >> "$GLOBAL_LAUNCH_LOG"
    
    # Appel du script maître de manière séquentielle
    $MASTER_SCRIPT "$SRC_JOB" "$DEST_JOB"
    JOB_RC=$?

    if [ $JOB_RC -eq 0 ]; then
        echo "$(date +'%Y-%m-%d %H:%M:%S') - [SUCCÈS] Job terminé avec succès pour $SRC_JOB" >> "$GLOBAL_LAUNCH_LOG"
    else
        echo "$(date +'%Y-%m-%d %H:%M:%S') - [ÉCHEC] Le job pour $SRC_JOB a échoué (Code: $JOB_RC)" >> "$GLOBAL_LAUNCH_LOG"
    fi
    echo "---------------------------------------------------------------------" >> "$GLOBAL_LAUNCH_LOG"

done < "$JOBS_FILE"

echo "=====================================================================" >> "$GLOBAL_LAUNCH_LOG"
echo "FIN DE LA SESSION DE PLANIFICATION : $(date +'%Y-%m-%d %H:%M:%S')" >> "$GLOBAL_LAUNCH_LOG"
echo "=====================================================================" >> "$GLOBAL_LAUNCH_LOG"