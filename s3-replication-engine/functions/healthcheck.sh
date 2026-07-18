#!/bin/bash


##############################################
# STORAGE HEALTH CHECK
##############################################


check_remote()
{


REMOTE="$1"


log_notice "Checking $REMOTE"



$RCLONE_BIN lsd \
"$REMOTE" \
--config="$RCLONE_CONFIG" \
>/dev/null 2>&1



if [ $? -ne 0 ]

then

log_error "Remote unavailable : $REMOTE"

return 1

fi



log_success "$REMOTE available"


}



check_storage()
{


check_remote "$SOURCE"


check_remote "$DESTINATION"


}