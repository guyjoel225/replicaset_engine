#!/bin/bash
# ==============================================================================
# LANCEUR AUTOMATIQUE : PARALLÉLISME DYNAMIQUE BASÉ SUR LES RESSOURCES
# ==============================================================================

rm -f /tmp/s3_summary.csv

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

# ==============================================================================
# SEUILS DE SÉCURITÉ RESSOURCES
# ==============================================================================
MIN_RAM_FREE_MB=500     # RAM minimale disponible (en Mo)
MAX_CPU_LOAD=4.0        # Charge CPU maximale tolérée (Load Average 1 min)
MAX_HARD_LIMIT=8        # Nombre absolu maximum de jobs simultanés (garde-fou)

# Fonction de vérification des ressources hôtes
verifier_disponibilite_ressources() {
    # 1. Verification de la RAM disponible (en Mo)
    local RAM_FREE=$(free -m | awk '/Mem:/ { print $7 }')
    
    # 2. Vérification de la charge CPU (Load Average 1 min)
    local CPU_LOAD=$(uptime | awk -F'load average:' '{ print $2 }' | awk -F',' '{ print $1 }' | xargs)

    # 3. Nombre de jobs actuellement en cours
    local CURRENT_JOBS=$(find "${STATE_DIR}/running" -type f -name "*.pid" 2>/dev/null | wc -l)

    # Comparaison avec awk pour gérer les décimaux du CPU Load
    local OVERLOAD=$(awk -v cpu="$CPU_LOAD" -v max_cpu="$MAX_CPU_LOAD" \
                         -v ram="$RAM_FREE" -v min_ram="$MIN_RAM_FREE_MB" \
                         -v jobs="$CURRENT_JOBS" -v max_jobs="$MAX_HARD_LIMIT" \
                         'BEGIN { if (cpu >= max_cpu || ram <= min_ram || jobs >= max_jobs) print 1; else print 0 }')

    return $OVERLOAD
}

# ==============================================================================
# EXECUTION
# ==============================================================================
if [ ! -f "$JOBS_FILE" ] || [ ! -f "$MASTER_SCRIPT" ]; then
    echo "Erreur : Fichier jobs.txt ou deep_sync.sh manquant."
    exit 1
fi

echo "=====================================================================" >> "$GLOBAL_LAUNCH_LOG"
echo "LANCEMENT DE LA SESSION ADAPTATIVE : $(date +'%Y-%m-%d %H:%M:%S')" >> "$GLOBAL_LAUNCH_LOG"
echo "=====================================================================" >> "$GLOBAL_LAUNCH_LOG"

while IFS= read -r line || [ -n "$line" ]; do
    [[ -z "$line" || "$line" =~ ^[[:space:]]*# ]] && continue

    SRC_JOB=$(echo "$line" | awk '{print $1}')
    DEST_JOB=$(echo "$line" | awk '{print $2}')

    if [ -z "$SRC_JOB" ] || [ -z "$DEST_JOB" ]; then
        echo "$(date +'%Y-%m-%d %H:%M:%S') - [ERREUR] Ligne ignorée : $line" >> "$GLOBAL_LAUNCH_LOG"
        continue
    fi

    # Attente active si les ressources système sont saturées
    while ! verifier_disponibilite_ressources; do
        echo "$(date +'%Y-%m-%d %H:%M:%S') - [PATIENCE] Ressources insuffisantes/saturées. Attente de libération..." >> "$GLOBAL_LAUNCH_LOG"
        sleep 5
    done

    echo "$(date +'%Y-%m-%d %H:%M:%S') - [INFO] Ressources OK. Démarrage du job: $SRC_JOB ➔ $DEST_JOB" >> "$GLOBAL_LAUNCH_LOG"

    # Lancement en arrière-plan
    (
        $MASTER_SCRIPT "$SRC_JOB" "$DEST_JOB"
        JOB_RC=$?
        if [ $JOB_RC -eq 0 ]; then
            echo "$(date +'%Y-%m-%d %H:%M:%S') - [SUCCÈS] Job terminé pour $SRC_JOB" >> "$GLOBAL_LAUNCH_LOG"
        else
            echo "$(date +'%Y-%m-%d %H:%M:%S') - [ÉCHEC] Le job pour $SRC_JOB a échoué (Code: $JOB_RC)" >> "$GLOBAL_LAUNCH_LOG"
        fi
    ) &

    # Légère pause pour laisser le temps au processus de créer son .pid
    sleep 1

done < "$JOBS_FILE"

# Attente globale de la fin de toutes les tâches en cours
wait

echo "=====================================================================" >> "$GLOBAL_LAUNCH_LOG"
echo "FIN DE LA SESSION DE PLANIFICATION : $(date +'%Y-%m-%d %H:%M:%S')" >> "$GLOBAL_LAUNCH_LOG"
echo "=====================================================================" >> "$GLOBAL_LAUNCH_LOG"

# 2. Envoi de l'UNIQUE mail de synthèse récapitulatif
source "${SCRIPT_DIR}/functions/mail.sh"
envoyer_rapport_global
