#!/bin/bash


##############################################
# ARCHIVE ENGINE
##############################################



archive_logs()
{


if [ "$COMPRESS_LOGS" != "true" ]

then

return

fi



DATE=$(date +"%Y%m%d")



tar czf \
"$ARCHIVE_DIR/logs_${DATE}.tar.gz" \
"$LOG_DIR"/*.log \
2>/dev/null



if [ $? -eq 0 ]

then

rm -f "$LOG_DIR"/*.log


log_success "Logs archived"

fi


}
