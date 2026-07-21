#!/bin/bash

envoyer_notification() {
    local STATUT="$1"       # SUCCESS ou ERROR
    local CODE_RETOUR="$2"  # Code de sortie rclone ($?)
    local SRC_NAME="$3"     # Bucket source
    local DEST_NAME="$4"    # Bucket destination
    local CURRENT_LOG="$5"  # Fichier log de la tâche

    # Configuration des variables dynamiques demandées pour le template
    local DATE=$(date +'%Y%m%d_%H%M%S')
    local HOST=$(hostname)
   # Ancienne ligne :
    # local ACTIVE_JOBS=$(find "${STATE_DIR}/running" -type f -name "*.pid" 2>/dev/null | wc -l)

    # Nouvelle logique : On compte les AUTRES jobs en parallèle + 1 (le job actuel)
    local OTHER_JOBS=$(find "${STATE_DIR}/running" -type f -name "*.pid" 2>/dev/null | wc -l)
    local ACTIVE_JOBS=$((OTHER_JOBS + 1)) 
   
    local NB_ERREURS=$(grep -iE "error|failed" "${CURRENT_LOG}" | wc -l)

   
   # ==============================================================================
    # EXTRACTION SÉCURISÉE PAR REGEX (Ignore totalement le timestamp)
    # ==============================================================================
    # 1. On récupère la ligne contenant le pourcentage
    local STATS_LINE=$(grep -i "INFO" "${CURRENT_LOG}" | grep "%" | tail -n 1)

    # 2. On extrait le premier volume juste avant le slash (ex: 13.637 MiB)
    local VOLUME_TRANSMIS=$(echo "$STATS_LINE" | grep -oE '[0-9.]+ [a-zA-Z]+ /' | awk '{print $1, $2}')
    [ -z "$VOLUME_TRANSMIS" ] && VOLUME_TRANSMIS="0 Bytes (Déjà synchronisé)"

    # 3. On extrait la vitesse (ex: 0 B/s)
    local VITESSE=$(echo "$STATS_LINE" | grep -oE '[0-9.]+ [a-zA-Z]+/s' | tail -n 1)
    [ -z "$VITESSE" ] && VITESSE="0 B/s"




    # Calcul de la durée (différence entre la création du log et maintenant)
    local START_TIME=$(stat -c %Y "${CURRENT_LOG}" 2>/dev/null)
    local END_TIME=$(date +%s)
    local DURATION=$((END_TIME - START_TIME))

    # Configuration visuelle selon le statut
    local COLOR="#2ecc71"
    local TITLE="✔ RÉPLICATION RÉUSSIE"
    if [ "${STATUT}" != "SUCCESS" ]; then
        COLOR="#e74c3c"
        TITLE="✖ ÉCHEC DE LA RÉPLICATION"
    fi

    # ==============================================================================
    # MAIL HTML (Approche fichier temporaire via cat)
    # ==============================================================================
    local HTML="/tmp/s3_report_${DATE}.html"

    cat > "$HTML" <<EOF
<html>
<body style="font-family:Arial,sans-serif;background:#f4f4f4;padding:20px">
<table width="700" style="background:white;border:1px solid #ddd;padding:20px;margin:0 auto;border-collapse:collapse;">
<tr>
<td>
<h2 style="color:${COLOR};margin-top:0;">
${TITLE}
</h2>
<hr style="border:0;border-top:1px solid #eee;margin-bottom:20px;">
<table cellpadding="8" style="font-size:14px;width:100%;">
<tr><td width="30%"><b>Serveur</b></td><td>${HOST}</td></tr>
<tr><td><b>Date</b></td><td>$(date)</td></tr>
<tr><td><b>Source</b></td><td>${SRC_NAME}</td></tr>
<tr><td><b>Destination</b></td><td>${DEST_NAME}</td></tr>
<tr><td><b>Jobs actifs</b></td><td>${ACTIVE_JOBS}</td></tr>
<tr><td><b>Transfers</b></td><td>${RCLONE_TRANSFERS:-Défaillant}</td></tr>
<tr><td><b>Checkers</b></td><td>${RCLONE_CHECKERS:-Défaillant}</td></tr>
<tr><td><b>Chunk Size</b></td><td>${RCLONE_CHUNK_SIZE:-Défaillant}</td></tr>
<tr><td><b>Durée</b></td><td>${DURATION}s</td></tr>
<tr><td><b>Transfert</b></td><td>${VOLUME_TRANSMIS}</td></tr>
<tr><td><b>Vitesse</b></td><td>${VITESSE}</td></tr>
<tr><td><b>Contrôle</b></td><td>${CODE_RETOUR}</td></tr>
<tr><td><b>Erreur</b></td><td>${NB_ERREURS} lignes suspectes</td></tr>
<tr><td><b>Log</b></td><td>${CURRENT_LOG}</td></tr>
</table>
</td>
</tr>
</table>
</body>
</html>
EOF

    # ==============================================================================
    # ENVOI MAIL
    # ==============================================================================
    local SUBJECT="[S3 ${STATUT}] ${SRC_NAME} -> ${DEST_NAME}"

    if [ "${STATUT}" = "SUCCESS" ]; then
        mail \
        -s "$SUBJECT" \
        -r "$SENDER_MAIL" \
        -a "MIME-Version: 1.0" \
        -a "Content-Type: text/html; charset=UTF-8" \
        "$DESTINATAIRE_MAIL" < "$HTML"
    else
        # Si mutt est installé, c'est le plus robuste pour les pièces jointes :
        if command -v mutt &> /dev/null; then
            mutt -s "$SUBJECT" \
                 -e "set content_type=text/html" \
                 -b "$SENDER_MAIL" \
                 -a "${CURRENT_LOG}" -- \
                 "$DESTINATAIRE_MAIL" < "$HTML"
        else
            # Alternative standard : On envoie le HTML et on écrit le chemin du log en clair
            # pour éviter le bug des pièces jointes brutes dans le corps
            mail \
            -s "$SUBJECT" \
            -r "$SENDER_MAIL" \
            -a "MIME-Version: 1.0" \
            -a "Content-Type: text/html; charset=UTF-8" \
            "$DESTINATAIRE_MAIL" < "$HTML"
        fi
    fi

    # Nettoyage propre du rapport temporaire
    rm -f "$HTML"
}
