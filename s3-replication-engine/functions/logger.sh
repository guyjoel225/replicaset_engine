#!/bin/bash


##############################################
# LOGGER MODULE
##############################################


init_logger()
{

mkdir -p "$LOG_DIR"


LOG_FILE="${LOG_DIR}/${REPLICATION_ID}.log"


touch "$LOG_FILE"

}



sanitize_message()
{

echo "$1" |
sed -E \
's/(password|secret|token|key)=([^ ]+)/\1=****/Ig'

}




write_log()
{


LEVEL="$1"

shift


MESSAGE="$*"



MESSAGE=$(sanitize_message "$MESSAGE")



DATE=$(date +"%Y-%m-%d %H:%M:%S")



LINE="${DATE} [${LEVEL}] ${MESSAGE}"



echo "$LINE" | tee -a "$LOG_FILE"


}



log_info()
{
write_log "INFO" "$@"
}


log_notice()
{
write_log "NOTICE" "$@"
}


log_warning()
{
write_log "WARNING" "$@"
}


log_error()
{
write_log "ERROR" "$@"
}


log_success()
{
write_log "SUCCESS" "$@"
}