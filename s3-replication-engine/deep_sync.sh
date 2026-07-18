#!/bin/bash


set -E


trap error_handler ERR



BASE_DIR="$(cd "$(dirname "$0")" && pwd)"



source "$BASE_DIR/config.env"



for MODULE in "$BASE_DIR"/functions/*.sh

do

source "$MODULE"

done




REPLICATION_ID=$(generate_id)


export REPLICATION_ID



init_logger



log_notice "================================"

log_notice "$APP_NAME"

log_notice "Version : $VERSION"

log_notice "ID : $REPLICATION_ID"

log_notice "Host : $(get_hostname)"

log_notice "================================"



validate_environment

SOURCE="$1"

DESTINATION="$2"



if [ -z "$SOURCE" ] || [ -z "$DESTINATION" ]

then

echo "Usage:"
echo "./deep_sync.sh source destination"

exit 1

fi



security_check


check_storage


create_lock



run_sync "$SOURCE" "$DESTINATION"

collect_statistics


generate_html_report


generate_metrics


send_notification


release_lock


log_success "Engine initialized"

case "$1" in


--cleanup)

cleanup_all

exit 0

;;


--archive)

archive_logs

exit 0

;;


--backup)

backup_configuration

exit 0

;;


esac