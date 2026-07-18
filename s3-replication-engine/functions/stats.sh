#!/bin/bash


##############################################
# STATISTICS ENGINE
##############################################


STATS_FILE="${LOG_DIR}/${REPLICATION_ID}.stats.json"



collect_statistics()
{


log_notice "Collecting statistics"



if [ ! -f "$STATS_FILE" ]

then


cat > "$STATS_FILE" <<EOF

{
"replication_id":"$REPLICATION_ID",
"status":"$STATUS",
"source":"$SOURCE",
"destination":"$DESTINATION",
"bytes":0,
"speed":0,
"errors":0,
"checked":0,
"transferred":0
}

EOF


fi



BYTES=$(jq -r '.bytes' "$STATS_FILE")

SPEED=$(jq -r '.speed' "$STATS_FILE")

ERRORS=$(jq -r '.errors' "$STATS_FILE")

CHECKED=$(jq -r '.checked' "$STATS_FILE")

TRANSFERRED=$(jq -r '.transferred' "$STATS_FILE")



export BYTES
export SPEED
export ERRORS
export CHECKED
export TRANSFERRED



log_notice "Statistics"

log_notice "Bytes       : $BYTES"

log_notice "Speed       : $SPEED"

log_notice "Errors      : $ERRORS"

log_notice "Transferred : $TRANSFERRED"


}