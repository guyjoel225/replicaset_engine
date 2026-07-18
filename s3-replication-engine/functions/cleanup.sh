#!/bin/bash


##############################################
# CLEANUP ENGINE
##############################################


cleanup_logs()
{


log_notice "Cleaning logs"


find "$LOG_DIR" \
-type f \
-name "*.log" \
-mtime +"$LOG_RETENTION_DAYS" \
-delete



}



cleanup_reports()
{


find "$REPORT_DIR" \
-type f \
-name "*.html" \
-mtime +"$REPORT_RETENTION_DAYS" \
-delete


}



cleanup_state()
{


find "$STATE_DIR" \
-type f \
-mtime +90 \
-delete


}



cleanup_all()
{


cleanup_logs

cleanup_reports

cleanup_state


log_success "Cleanup completed"


}