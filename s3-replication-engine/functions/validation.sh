#!/bin/bash


##############################################
# VALIDATION
##############################################



validate_environment()
{


log_notice "Environment validation"



if ! command -v rclone >/dev/null 2>&1
then

log_error "rclone missing"

exit 1

fi



if ! command -v jq >/dev/null 2>&1
then

log_error "jq missing"

exit 1

fi



if [ ! -f "$RCLONE_CONFIG" ]
then

log_error "rclone.conf missing"

exit 1

fi



mkdir -p \
"$LOG_DIR" \
"$REPORT_DIR" \
"$METRICS_DIR"



log_success "Environment OK"


}