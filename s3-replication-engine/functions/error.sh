#!/bin/bash


##############################################
# ERROR HANDLER
##############################################


error_handler()
{


EXIT_CODE=$?


log_error "Execution failed"

log_error "Exit code : $EXIT_CODE"



if [ -n "$REPLICATION_ID" ]
then

update_state FAILED 2>/dev/null || true

fi



exit "$EXIT_CODE"


}