#!/bin/bash

#acquerir_verrou() {
#    local SRC_CLEAN="$1"
#    local DEST_CLEAN="$2"
#    local LOCK_FILE="/var/run/s3_rep_${SRC_CLEAN}_to_${DEST_CLEAN}.lock"
#    
    # Association du descripteur 9 au fichier de verrou
#    exec 9>"$LOCK_FILE"
#    
#    if ! flock -n 9; then
#        echo "$(date +'%Y-%m-%d %H:%M:%S') - [ATTENTION] Verrou actif. Tâche déjà en cours pour ${SRC_CLEAN} ➔ ${DEST_CLEAN}." >> "${LOG_DIR}/lock_errors.log"
#        return 1
#    fi
#    return 0
#}


#!/bin/bash
# ==============================================================================
# MODULE : GESTION DES VERROUS
# ==============================================================================

acquerir_verrou() {
    local clean_src="$1"
    local clean_dest="$2"
    local lock_dir="${STATE_DIR}/locks/${clean_src}_to_${clean_dest}.lock"

    mkdir -p "${STATE_DIR}/locks"

    # Tentative de création atomique du dossier de verrou
    if mkdir "$lock_dir" 2>/dev/null; then
        echo "$$" > "${lock_dir}/pid"
        return 0
    else
        echo "[LOCK] Un verrou existe déjà pour ${clean_src} -> ${clean_dest}"
        return 1
    fi
}

liberer_verrou() {
    local clean_src="$1"
    local clean_dest="$2"
    local lock_dir="${STATE_DIR}/locks/${clean_src}_to_${clean_dest}.lock"

    if [ -d "$lock_dir" ]; then
        rm -rf "$lock_dir"
        echo "[LOCK] Verrou libéré pour ${clean_src} -> ${clean_dest}"
        return 0
    fi
    return 0
}
