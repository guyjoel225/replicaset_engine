#!/bin/bash


##############################################
# LOCK MANAGER
##############################################


create_lock()
{


if [ "$ENABLE_LOCK" != "true" ]
then

return

fi



mkdir -p "$LOCK_DIR"



LOCK_FILE="${LOCK_DIR}/${REPLICATION_ID}.lock"



if [ -f "$LOCK_FILE" ]
then

log_error "Replication already running"

exit 1

fi



echo $$ > "$LOCK_FILE"



}



release_lock()
{


if [ -f "$LOCK_FILE" ]
then

rm -f "$LOCK_FILE"

fi


}