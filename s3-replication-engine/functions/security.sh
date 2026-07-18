#!/bin/bash


##############################################
# SECURITY
##############################################


security_check()
{


if [ "$ENABLE_SECURITY" != "true" ]

then

return

fi



log_notice "Security validation"



for REMOTE in "$SOURCE" "$DESTINATION"

do


NAME=${REMOTE%%:*}



$RCLONE_BIN listremotes \
--config="$RCLONE_CONFIG" \
| grep -q "^${NAME}:"



if [ $? -ne 0 ]

then

log_error "Unknown remote $NAME"

exit 1

fi


done



log_success "Security validation OK"


}