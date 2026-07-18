#!/bin/bash


##############################################
# RESOURCE ENGINE
##############################################


get_cpu()
{

nproc

}



get_memory()
{

free -m | awk '/Mem:/ {print $7}'

}



get_load()
{

awk '{print $1}' /proc/loadavg

}



get_active_replications()
{

pgrep -fc "rclone sync" || echo 1

}



calculate_resources()
{


CPU=$(get_cpu)

MEM=$(get_memory)

LOAD=$(get_load)


JOBS=$(get_active_replications)



if [ "$JOBS" -lt 1 ]
then

JOBS=1

fi



#################################
# Transfers
#################################


TRANSFERS=$((CPU * 3 / JOBS))


if [ "$TRANSFERS" -gt "$MAX_TRANSFERS" ]
then

TRANSFERS=$MAX_TRANSFERS

fi



if [ "$TRANSFERS" -lt 4 ]
then

TRANSFERS=4

fi



#################################
# Checkers
#################################


CHECKERS=$((TRANSFERS * 2))


if [ "$CHECKERS" -gt "$MAX_CHECKERS" ]
then

CHECKERS=$MAX_CHECKERS

fi



#################################
# Buffer
#################################


if [ "$MEM" -gt 16000 ]
then

BUFFER_SIZE="512M"


elif [ "$MEM" -gt 8000 ]
then

BUFFER_SIZE="256M"


else

BUFFER_SIZE="128M"


fi



#################################
# S3 multipart
#################################


S3_UPLOAD_CONCURRENCY=$((CPU / JOBS))


if [ "$S3_UPLOAD_CONCURRENCY" -lt 2 ]
then

S3_UPLOAD_CONCURRENCY=2

fi



export TRANSFERS
export CHECKERS
export BUFFER_SIZE
export S3_UPLOAD_CONCURRENCY



log_notice "Resource tuning"

log_notice "CPU        : $CPU"

log_notice "Memory     : ${MEM} MB"

log_notice "Load       : $LOAD"

log_notice "Jobs       : $JOBS"

log_notice "Transfers  : $TRANSFERS"

log_notice "Checkers   : $CHECKERS"

log_notice "Buffer     : $BUFFER_SIZE"

log_notice "S3 concur  : $S3_UPLOAD_CONCURRENCY"


}