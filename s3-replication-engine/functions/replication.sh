#!/bin/bash


##############################################
# REPLICATION ENGINE
##############################################


run_sync()
{


SOURCE="$1"

DESTINATION="$2"



create_state


calculate_resources



OPTIONS=(

sync

"$SOURCE"

"$DESTINATION"


"--config=$RCLONE_CONFIG"

"--stats=$STATS_INTERVAL"

"--stats-one-line-json"

"--use-json-log"

"--stats-file=$STATS_FILE"

"--log-level=$LOG_LEVEL"

"--log-file=$LOG_FILE"


"--transfers=$TRANSFERS"

"--checkers=$CHECKERS"

"--buffer-size=$BUFFER_SIZE"

"--s3-upload-concurrency=$S3_UPLOAD_CONCURRENCY"

"--max-backlog=$MAX_BACKLOG"

)



case "$VERIFY_MODE" in


checksum)

OPTIONS+=("--checksum")

;;


size-only)

OPTIONS+=("--size-only")

;;


none)

OPTIONS+=("--ignore-checksum")

;;


esac



if [ "$DRY_RUN" = "true" ]

then

OPTIONS+=("--dry-run")

log_warning "DRY RUN ENABLED"

fi




$RCLONE_BIN "${OPTIONS[@]}"


RESULT=$?



if [ $RESULT -eq 0 ]

then


STATUS="SUCCESS"

update_state SUCCESS

run_integrity_check

else


STATUS="FAILED"

update_state FAILED


fi



return $RESULT


}