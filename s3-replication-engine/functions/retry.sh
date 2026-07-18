#!/bin/bash


##############################################
# RETRY ENGINE
##############################################


execute_retry()
{


COMMAND="$@"


ATTEMPT=1

DELAY=$RETRY_DELAY



while [ "$ATTEMPT" -le "$MAX_RETRY" ]

do



log_notice "Attempt $ATTEMPT/$MAX_RETRY"



eval "$COMMAND"



RESULT=$?



if [ "$RESULT" -eq 0 ]

then

return 0

fi



log_warning "Failed code=$RESULT"



sleep "$DELAY"



DELAY=$((DELAY * BACKOFF_FACTOR))


ATTEMPT=$((ATTEMPT+1))


done



return 1


}