#!/bin/bash
generer_rapport_execution() {
    local SRC="$1" local DEST="$2" local CODE="$3"
    local REPORT_FILE="${ENGINE_DIR}/reports/REP_${CLEAN_SRC}_$(date +'%Y%m%d').txt"
    {
        echo "RAPPORT D'AUDIT TECHNIQUE S3"
        echo "Date        : $(date)"
        echo "Statut Code : $CODE"
        echo "Liaison     : $SRC -> $DEST"
    } > "$REPORT_FILE"
}

