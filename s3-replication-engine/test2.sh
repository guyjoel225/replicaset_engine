#!/bin/bash
# ==============================================================================
# LANCEUR AUTOMATIQUE : PLANIFICATION DES JOBS S3 EN PARALLÈLE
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

# CONFIGURATION DU PARALLÉLISME
MAX_PARALLEL_JOBS=3  # Nombre maximum de buckets à synchroniser en même temps

# Vérification de l'existence des fichiers cibles
if [ ! -f "$JOBS_FILE" ] || [ ! -f "$MASTER_SCRIPT" ]; then
    echo "Erreur : Fichier jobs.txt ou deep_sync.sh manquant."
    exit 1
fi

echo "=====================================================================" >> "$GLOBAL_LAUNCH_LOG"
echo "LANCEMENT DE LA SESSION EN PARALLÈLE : $(date +'%Y-%m-%d %H:%M:%S')" >> "$GLOBAL_LAUNCH_LOG"
echo "=====================================================================" >> "$GLOBAL_LAUNCH_LOG"

# 2. Lecture et exécution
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

    # Gestion de la limite de parallélisme
    CURRENT_JOBS=$(find "${STATE_DIR}/running" -type f -name "*.pid" 2>/dev/null | wc -l)
    while [ "$CURRENT_JOBS" -ge "$MAX_PARALLEL_JOBS" ]; do
        sleep 5
        CURRENT_JOBS=$(find "${STATE_DIR}/running" -type f -name "*.pid" 2>/dev/null | wc -l)
    done

    echo "$(date +'%Y-%m-%d %H:%M:%S') - [INFO] Démarrage en arrière-plan du job: $SRC_JOB ➔ $DEST_JOB" >> "$GLOBAL_LAUNCH_LOG"
    
    # --- APPEL EN ARRIÈRE-PLAN ('&') ---
    (
        $MASTER_SCRIPT "$SRC_JOB" "$DEST_JOB"
        JOB_RC=$?
        if [ $JOB_RC -eq 0 ]; then
            echo "$(date +'%Y-%m-%d %H:%M:%S') - [SUCCÈS] Job terminé pour $SRC_JOB" >> "$GLOBAL_LAUNCH_LOG"
        else
            echo "$(date +'%Y-%m-%d %H:%M:%S') - [ÉCHEC] Le job pour $SRC_JOB a échoué (Code: $JOB_RC)" >> "$GLOBAL_LAUNCH_LOG"
        fi
    ) &

done < "$JOBS_FILE"

# Attente critique de la fin de tous les processus fils avant de clore la session
wait

echo "=====================================================================" >> "$GLOBAL_LAUNCH_LOG"
echo "FIN DE LA SESSION DE PLANIFICATION : $(date +'%Y-%m-%d %H:%M:%S')" >> "$GLOBAL_LAUNCH_LOG"
echo "=====================================================================" >> "$GLOBAL_LAUNCH_LOG"
