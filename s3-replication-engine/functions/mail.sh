#!/bin/bash
# ==============================================================================
# MODULE DE MESSAGERIE HTML ET COMPTABILITÉ DES JOBS
# ==============================================================================

SUMMARY_FILE="/tmp/s3_summary.csv"

# ------------------------------------------------------------------------------
# 1. FONCTION : Enregistrement de métrique + Mail unitaire HTML
# ------------------------------------------------------------------------------
enregistrer_resultat_job() {
    local STATUS="$1"
    local RC="$2"
    local SOURCE="$3"
    local DESTINATION="$4"
    local LOG_FILE="$5"

    local DATE=$(date +'%Y%m%d_%H%M%S')
    local HOST=$(hostname)

    # Configuration des adresses e-mail
    local MAIL_TO="${DESTINATAIRE_MAIL:-joel.konan@orange.com}"
    local MAIL_FROM="${SENDER_MAIL:-s3-replication@$(hostname)}"

    # Configuration Rclone
    local TRANSFERS="${RCLONE_TRANSFERS:-12}"
    local CHECKERS="${RCLONE_CHECKERS:-24}"
    local CHUNK_SIZE="${RCLONE_CHUNK_SIZE:-64M}"
    local ACTIVE_JOBS=$(find "${STATE_DIR}/running" -type f -name "*.pid" 2>/dev/null | wc -l)



# --------------------------------------------------------------------------
    # Extraction des métriques à partir du journal Rclone
    # --------------------------------------------------------------------------
    local TRANSFERRED="0 Bytes"
    local SPEED="0 Bytes/s"
    local DURATION="0s"
    local ERRORS="0"

    if [ -f "$LOG_FILE" ] && [ -s "$LOG_FILE" ]; then
        
        # 1. Extraction du Volume et Nettoyage des deux points (:)
        local RAW_STATS=$(grep -E -i "Transferred:|[0-9.]+\s*(Byte|B|KiB|MiB|GiB|TiB)" "$LOG_FILE" | tail -n 1)

        if [ -n "$RAW_STATS" ]; then
            if echo "$RAW_STATS" | grep -q -i "Transferred:"; then
                TRANSFERRED=$(echo "$RAW_STATS" | awk -F'Transferred:' '{print $2}' | awk -F',' '{print $1}' | xargs)
            else
                # On isole le volume et on supprime les éventuels deux points (:) avec sed
                TRANSFERRED=$(echo "$RAW_STATS" | awk -F'INFO' '{print $2}' | awk -F'/' '{print $1}' | awk -F',' '{print $1}' | sed 's/://g' | xargs)
            fi

            # Extraction de la vitesse si présente
            local PARSED_SPEED=$(echo "$RAW_STATS" | grep -oE "[0-9.]+\s*[a-zA-Z]+/s" | tail -n 1)
            [ -n "$PARSED_SPEED" ] && SPEED="$PARSED_SPEED"
        fi

        # Nettoyage de sécurité global si un ':' traîne encore dans TRANSFERRED
        TRANSFERRED=$(echo "$TRANSFERRED" | sed 's/://g' | xargs)

        if [ -z "$TRANSFERRED" ]; then
            if [ "$RC" -eq 0 ]; then
                TRANSFERRED="0 Bytes (À jour)"
            else
                TRANSFERRED="0 Bytes"
            fi
        fi

        # 2. Extraction des erreurs
        ERRORS=$(grep -i "Errors:" "$LOG_FILE" | tail -n 1 | awk '{print $2}')
        [ -z "$ERRORS" ] && ERRORS="0"

        # 3. Calcul de la Durée (Support des dates avec / et -)
        # On normalise les slashs '/' en tirets '-' pour la commande date
        local RAW_START=$(head -n 10 "$LOG_FILE" | grep -E "^[0-9]{4}[/-][0-9]{2}[/-][0-9]{2}" | head -n 1 | awk '{print $1" "$2}')
        local RAW_END=$(tail -n 10 "$LOG_FILE" | grep -E "^[0-9]{4}[/-][0-9]{2}[/-][0-9]{2}" | tail -n 1 | awk '{print $1" "$2}')

        if [ -n "$RAW_START" ] && [ -n "$RAW_END" ]; then
            local CLEAN_START=$(echo "$RAW_START" | tr '/' '-')
            local CLEAN_END=$(echo "$RAW_END" | tr '/' '-')

            local T_START=$(date -d "$CLEAN_START" +%s 2>/dev/null)
            local T_END=$(date -d "$CLEAN_END" +%s 2>/dev/null)

            if [ -n "$T_START" ] && [ -n "$T_END" ] && [ "$T_END" -ge "$T_START" ]; then
                local SECONDS=$((T_END - T_START))
                DURATION="${SECONDS}s"
            fi
        fi
    fi


    # Enregistrement dans le bilan CSV temporaire
    echo "${STATUS};${SOURCE};${DESTINATION};${TRANSFERRED};${SPEED};${DURATION};${RC}" >> "$SUMMARY_FILE"
    echo "[MÉTRIQUES ENREGISTRÉES] ${SOURCE} -> ${DESTINATION} | Statut: ${STATUS}"

    # --------------------------------------------------------------------------
    # Définition du visuel (Succès / Échec)
    # --------------------------------------------------------------------------
    if [ "$STATUS" = "SUCCESS" ]; then
        TITLE="✔ SUCCÈS RÉPLICATION S3"
        COLOR="#2e7d32"  # Vert moderne
        CHECK_RC="0 (OK)"
        ERROR_COLOR="#111111"
    else
        TITLE="✖ ÉCHEC RÉPLICATION S3"
        COLOR="#d32f2f"  # Rouge alerte
        CHECK_RC="Code d'erreur : ${RC}"
        ERROR_COLOR="#d32f2f"
    fi

    # --------------------------------------------------------------------------
    # Génération du HTML
    # --------------------------------------------------------------------------
    local HTML="/tmp/s3_report_${DATE}.html"

    cat > "$HTML" <<EOF
<!DOCTYPE html>
<html>
<head>
    <meta charset="utf-8">
</head>
<body style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; background-color: #f8f9fa; margin: 0; padding: 20px; color: #333333;">

    <table align="center" width="650" cellpadding="0" cellspacing="0" style="background-color: #ffffff; border: 1px solid #e0e0e0; border-radius: 8px; box-shadow: 0 4px 10px rgba(0,0,0,0.05); overflow: hidden; border-collapse: separate;">
        
        <!-- EN-TÊTE -->
        <tr>
            <td style="padding: 24px 30px; border-bottom: 2px solid ${COLOR};">
                <h2 style="color: ${COLOR}; margin: 0; font-size: 22px; font-weight: 700; letter-spacing: -0.5px;">
                    ${TITLE}
                </h2>
            </td>
        </tr>

        <!-- CONTENU -->
        <tr>
            <td style="padding: 20px 30px;">
                <table width="100%" cellpadding="10" cellspacing="0" style="border-collapse: collapse; font-size: 14px;">
                    
                    <tr style="background-color: #ffffff;">
                        <td width="30%" style="font-weight: 600; color: #555555; border-bottom: 1px solid #f0f0f0;">Serveur</td>
                        <td style="color: #111111; border-bottom: 1px solid #f0f0f0;"><b>${HOST}</b></td>
                    </tr>

                    <tr style="background-color: #f9fbfd;">
                        <td style="font-weight: 600; color: #555555; border-bottom: 1px solid #f0f0f0;">Date</td>
                        <td style="color: #111111; border-bottom: 1px solid #f0f0f0;">$(date)</td>
                    </tr>

                    <tr style="background-color: #ffffff;">
                        <td style="font-weight: 600; color: #555555; border-bottom: 1px solid #f0f0f0;">Source</td>
                        <td style="color: #0056b3; font-weight: 600; border-bottom: 1px solid #f0f0f0;">${SOURCE}</td>
                    </tr>

                    <tr style="background-color: #f9fbfd;">
                        <td style="font-weight: 600; color: #555555; border-bottom: 1px solid #f0f0f0;">Destination</td>
                        <td style="color: #0056b3; font-weight: 600; border-bottom: 1px solid #f0f0f0;">${DESTINATION}</td>
                    </tr>

                    <tr style="background-color: #ffffff;">
                        <td style="font-weight: 600; color: #555555; border-bottom: 1px solid #f0f0f0;">Jobs actifs</td>
                        <td style="color: #111111; border-bottom: 1px solid #f0f0f0;">${ACTIVE_JOBS}</td>
                    </tr>

                    <tr style="background-color: #f9fbfd;">
                        <td style="font-weight: 600; color: #555555; border-bottom: 1px solid #f0f0f0;">Transfers</td>
                        <td style="color: #111111; border-bottom: 1px solid #f0f0f0;">${TRANSFERS}</td>
                    </tr>

                    <tr style="background-color: #ffffff;">
                        <td style="font-weight: 600; color: #555555; border-bottom: 1px solid #f0f0f0;">Checkers</td>
                        <td style="color: #111111; border-bottom: 1px solid #f0f0f0;">${CHECKERS}</td>
                    </tr>

                    <tr style="background-color: #f9fbfd;">
                        <td style="font-weight: 600; color: #555555; border-bottom: 1px solid #f0f0f0;">Chunk Size</td>
                        <td style="color: #111111; border-bottom: 1px solid #f0f0f0;">${CHUNK_SIZE}</td>
                    </tr>

                    <tr style="background-color: #ffffff;">
                        <td style="font-weight: 600; color: #555555; border-bottom: 1px solid #f0f0f0;">Durée</td>
                        <td style="color: #111111; border-bottom: 1px solid #f0f0f0;">${DURATION}s</td>
                    </tr>

                    <tr style="background-color: #f9fbfd;">
                        <td style="font-weight: 600; color: #555555; border-bottom: 1px solid #f0f0f0;">Transfert</td>
                        <td style="color: #2e7d32; font-weight: 600; border-bottom: 1px solid #f0f0f0;">${TRANSFERRED}</td>
                    </tr>

                    <tr style="background-color: #ffffff;">
                        <td style="font-weight: 600; color: #555555; border-bottom: 1px solid #f0f0f0;">Vitesse</td>
                        <td style="color: #111111; border-bottom: 1px solid #f0f0f0;">${SPEED}</td>
                    </tr>

                    <tr style="background-color: #f9fbfd;">
                        <td style="font-weight: 600; color: #555555; border-bottom: 1px solid #f0f0f0;">Contrôle</td>
                        <td style="color: #111111; border-bottom: 1px solid #f0f0f0;">${CHECK_RC}</td>
                    </tr>

                    <tr style="background-color: #ffffff;">
                        <td style="font-weight: 600; color: #555555; border-bottom: 1px solid #f0f0f0;">Erreur</td>
                        <td style="color: ${ERROR_COLOR}; font-weight: bold; border-bottom: 1px solid #f0f0f0;">${ERRORS}</td>
                    </tr>

                    <tr style="background-color: #f9fbfd;">
                        <td style="font-weight: 600; color: #555555; vertical-align: top; padding-top: 12px;">Log</td>
                        <td style="color: #111111; vertical-align: top; padding-top: 12px;">
                            <code style="background-color: #eef2f5; padding: 4px 8px; border-radius: 4px; font-family: 'Courier New', Courier, monospace; font-size: 12px; color: #444444; display: block; word-break: break-all;">
                                ${LOG_FILE}
                            </code>
                        </td>
                    </tr>

                </table>
            </td>
        </tr>

        <!-- PIED DE PAGE -->
        <tr>
            <td style="padding: 15px 30px; background-color: #fafafa; border-top: 1px solid #eeeeee; text-align: center; font-size: 12px; color: #888888;">
                Rclone S3 Replication Engine — Notification automatique
            </td>
        </tr>

    </table>

</body>
</html>
EOF

    # --------------------------------------------------------------------------
    # Envoi du Mail (Alerte si ÉCHEC / Standard si SUCCÈS)
    # --------------------------------------------------------------------------
    local SUBJECT="[S3 ${STATUS}] ${SOURCE} -> ${DESTINATION}"
#
#    if [ "$STATUS" = "SUCCESS" ]; then
#        mail \
#            -s "$SUBJECT" \
#            -r "$MAIL_FROM" \
#            -a "Content-Type: text/html" \
#           "$MAIL_TO" < "$HTML"
#    else
    
    if [ "$STATUS" = "ERROR" ]; then
        mail \
            -s "$SUBJECT" \
            -r "$MAIL_FROM" \
            -a "Content-Type: text/html" \
            "$MAIL_TO" < "$HTML"
    fi

    rm -f "$HTML"
}





envoyer_rapport_global() {
    # 1. Vérification de l'existence du fichier résumé
    if [ ! -f "$SUMMARY_FILE" ] || [ ! -s "$SUMMARY_FILE" ]; then
        echo "[MAIL GLOBAL] Aucun résumé à envoyer ($SUMMARY_FILE introuvable ou vide)."
        return 0
    fi

    # 2. Variables de configuration
    local MAIL_TO="${DESTINATAIRE_MAIL:-joel.konan@orange.com}"
    local MAIL_FROM="${SENDER_MAIL:-s3-replication@$(hostname)}"
    local HOST=$(hostname)
    local DATE=$(date +'%Y-%m-%d %H:%M:%S')

    # 3. Calcul des statistiques
    local TOTAL_JOBS=$(wc -l < "$SUMMARY_FILE" | xargs)
    local SUCCESS_JOBS=$(grep -c "^SUCCESS" "$SUMMARY_FILE")
    local ERROR_JOBS=$(grep -c "^ERROR" "$SUMMARY_FILE")

    local SUBJECT="[S3 RECAP] ${SUCCESS_JOBS}/${TOTAL_JOBS} OK - ${HOST}"

    # 4. Génération des lignes du tableau HTML avec AWK
    local TABLE_ROWS=$(awk -F';' '{
        color = ($1 == "SUCCESS") ? "#2e7d32" : "#d32f2f";
        print "<tr>"
        print "  <td style=\"padding:6px; color:" color "; font-weight:bold;\">" $1 "</td>"
        print "  <td style=\"padding:6px;\">" $2 "</td>"
        print "  <td style=\"padding:6px;\">" $3 "</td>"
        print "  <td style=\"padding:6px;\">" $4 "</td>"
        print "  <td style=\"padding:6px;\">" $6 "</td>"
        print "</tr>"
    }' "$SUMMARY_FILE")

    # 5. Construction du fichier HTML court
    local HTML_FILE="/tmp/s3_recap.html"

    cat <<EOF > "$HTML_FILE"
<!DOCTYPE html>
<html>
<head><meta charset="utf-8"></head>
<body style="font-family: Arial, sans-serif; font-size: 13px; color: #333; padding: 10px;">

    <h3 style="margin-bottom: 5px;">Récapitulatif Réplication S3</h3>
    <p style="margin: 0 0 10px 0; color: #666;">
        <b>Serveur :</b> ${HOST} | <b>Date :</b> ${DATE}<br>
        <b>Bilan :</b> ${TOTAL_JOBS} Jobs |
        <span style="color: #2e7d32;"><b>${SUCCESS_JOBS} Succès</b></span> |
        <span style="color: #d32f2f;"><b>${ERROR_JOBS} Échecs</b></span>
    </p>

    <table border="1" cellpadding="0" cellspacing="0" style="border-collapse: collapse; width: 100%; border-color: #ccc; font-size: 12px;">
        <tr style="background-color: #f2f2f2; text-align: left;">
            <th style="padding:6px;">Statut</th>
            <th style="padding:6px;">Source</th>
            <th style="padding:6px;">Destination</th>
            <th style="padding:6px;">Volume</th>
            <th style="padding:6px;">Durée</th>
        </tr>
        ${TABLE_ROWS}
    </table>

    <p style="font-size: 11px; color: #999; margin-top: 15px;">Notification automatique Rclone S3</p>

</body>
</html>
EOF

    # 6. Envoi avec en-tête HTML minimal
    echo "[MAIL GLOBAL] Envoi du récapitulatif HTML léger..."
    mail -s "$SUBJECT" -r "$MAIL_FROM" -a "Content-Type: text/html; charset=UTF-8" "$MAIL_TO" < "$HTML_FILE"

    # 7. Nettoyage
    rm -f "$HTML_FILE"
    rm -f "$SUMMARY_FILE"
}
