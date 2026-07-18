#!/bin/bash


##############################################
# INTEGRITY CHECK
##############################################


run_integrity_check()
{


if [ "$VERIFY_MODE" = "none" ]

then

log_warning "Integrity check disabled"

return

fi



log_notice "Integrity verification"



$RCLONE_BIN check \
"$SOURCE" \
"$DESTINATION" \
--config="$RCLONE_CONFIG"



RESULT=$?



if [ $RESULT -eq 0 ]

then


log_success "Integrity OK"



else


log_error "Integrity FAILED"


STATUS="FAILED"


fi



}
