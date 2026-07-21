#!/bin/bash
# ==============================================================================
# LANCEUR AUTOMATIQUE : PARALLÉLISME DYNAMIQUE BASÉ SUR LES RESSOURCES
# ==============================================================================

# Fichier de synthèse global
export SUMMARY_FILE="/tmp/s3_summary.csv"
rm -f "$SUMMARY_FILE"
touch "$SUMMARY_FILE" 2>/dev/null
chmod 666 "$SUMMARY_FILE" 2>/dev/null

SCRIPT_DIR="$(dirname "$(readlink -f "$0")")"

# 1. Chargement de l'environnement
if [ -f "${SCRIPT_DIR}/config.env" ]; then
    source "${SCRIPT_DIR}/config.env"
else
    echo "Erreur : Fichier config.env introuvable."
    exit 1
fi

ENGINE_DIR="${ENGINE_DIR:-$SCRIPT_DIR}"
JOBS_FILE="${1:-${ENGINE_DIR}/jobs.txt}"
MASTER_SCRIPT="${ENGINE_DIR}/deep_sync.sh"
GLOBAL_LAUNCH_LOG="${LOG_DIR}/launcher_global.log"

# Chargement du module mail
if [ -f "${ENGINE_DIR}/functions/mail.sh" ]; then
    source "${ENGINE_DIR}/functions/mail.sh"
else
    echo "Erreur : Fichier ${ENGINE_DIR}/functions/mail.sh introuvable."
    exit 1
fi

# ==============================================================================
# SEUILS DE SÉCURITÉ RESSOURCES
# ==============================================================================
MIN_RAM_FREE_MB=500     # RAM minimale disponible (en Mo)
MAX_CPU_LOAD=4.0        # Charge CPU maximale tolérée (Load Average 1 min)
MAX_HARD_LIMIT=8        # Nombre absolu maximum de jobs simultanés (garde-fou)

verifier_disponibilite_ressources() {
    local RAM_FREE=$(free -m | awk '/Mem:/ { print $7 }')
    local CPU_LOAD=$(uptime | awk -F'load average:' '{ print $2 }' | awk -F',' '{ print $1 }' | xargs)
    local CURRENT_JOBS=$(find "${STATE_DIR}/running" -type f -name "*.pid" 2>/dev/null | wc -l)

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
    echo "Erreur : Fichier jobs ($JOBS_FILE) ou deep_sync.sh manquant."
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
        echo "$(date +'%Y-%m-%d %H:%M:%S') - [PATIENCE] Ressources insuffisantes. Attente..." >> "$GLOBAL_LAUNCH_LOG"
        sleep 5
    done

    echo "$(date +'%Y-%m-%d %H:%M:%S') - [INFO] Démarrage job: $SRC_JOB ➔ $DEST_JOB" >> "$GLOBAL_LAUNCH_LOG"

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

    sleep 1

done < "$JOBS_FILE"

# Attente de la fin de toutes les tâches en arrière-plan
echo "[LAUNCHER] Attente de la fin de tous les jobs..."
wait

# Pause de sécurité pour garantir la fin des écritures I/O dans le fichier CSV
sleep 2

# ==============================================================================
# ENVOI DU RAPPORT GLOBAL
# ==============================================================================
if [ -s "$SUMMARY_FILE" ]; then
   
    echo "[LAUNCHER] Génération et envoi du rapport global..."
   
    envoyer_rapport_global
else
    echo "[ERREUR LAUNCHER] Le fichier de métriques ($SUMMARY_FILE) est vide ou introuvable. Mail global non envoyé." | tee -a "$GLOBAL_LAUNCH_LOG"
fi

echo "=====================================================================" >> "$GLOBAL_LAUNCH_LOG"
echo "FIN DE LA SESSION DE PLANIFICATION : $(date +'%Y-%m-%d %H:%M:%S')" >> "$GLOBAL_LAUNCH_LOG"
echo "=====================================================================" >> "$GLOBAL_LAUNCH_LOG"
