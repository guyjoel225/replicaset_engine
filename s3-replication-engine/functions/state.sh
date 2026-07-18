#!/bin/bash


##############################################
# STATE MANAGER
##############################################



create_state()
{


if [ "$ENABLE_STATE" != "true" ]

then

return

fi



cat > "${STATE_DIR}/running/${REPLICATION_ID}.json" <<EOF

{
"id":"$REPLICATION_ID",
"status":"RUNNING",
"source":"$SOURCE",
"destination":"$DESTINATION",
"host":"$(hostname)",
"time":"$(date -Iseconds)"
}

EOF

}



update_state()
{


STATUS="$1"



case "$STATUS" in


SUCCESS)

DIR="completed"

;;


FAILED)

DIR="failed"

;;


esac



cat > "${STATE_DIR}/${DIR}/${REPLICATION_ID}.json" <<EOF

{
"id":"$REPLICATION_ID",
"status":"$STATUS",
"bytes":"$BYTES",
"errors":"$ERRORS",
"speed":"$SPEED",
"time":"$(date -Iseconds)"
}

EOF



rm -f \
"${STATE_DIR}/running/${REPLICATION_ID}.json"


}