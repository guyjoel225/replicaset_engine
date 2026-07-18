#!/bin/bash



BASE_DIR="$(cd "$(dirname "$0")" && pwd)"



source "$BASE_DIR/config.env"



for MODULE in "$BASE_DIR"/functions/*.sh

do

source "$MODULE"

done



mkdir -p runtime/pids

mkdir -p reports/batch



JOB_FILE="${1:-$JOB_FILE}"



if [ ! -f "$JOB_FILE" ]

then

echo "Job file missing"

exit 1

fi



BATCH_ID=$(uuidgen)



BATCH_REPORT="${REPORT_DIR}/batch/${BATCH_ID}.report"



TOTAL=0

SUCCESS=0

FAILED=0



echo "================================"

echo "S3 Replication Batch"

echo "ID : $BATCH_ID"

echo "================================"



while read SOURCE DESTINATION

do



[[ "$SOURCE" =~ ^#.*$ ]] && continue


[ -z "$SOURCE" ] && continue



TOTAL=$((TOTAL+1))



wait_available_slot



echo

echo "Starting job $TOTAL"

echo "$SOURCE -> $DESTINATION"



(

./deep_sync.sh \
"$SOURCE" \
"$DESTINATION"



if [ $? -eq 0 ]

then

echo "SUCCESS" > \
"runtime/jobs/job_${TOTAL}.status"


else

echo "FAILED" > \
"runtime/jobs/job_${TOTAL}.status"


fi



) &



PID=$!



echo $PID > \
"runtime/pids/job_${TOTAL}.pid"



done < "$JOB_FILE"



wait



for RESULT in runtime/jobs/*.status

do


STATUS=$(cat "$RESULT")



if [ "$STATUS" = "SUCCESS" ]

then

SUCCESS=$((SUCCESS+1))


else

FAILED=$((FAILED+1))


fi


done



cat > "$BATCH_REPORT" <<EOF

S3 Replication Batch Report

ID:

$BATCH_ID


Total jobs:

$TOTAL


Successful:

$SUCCESS


Failed:

$FAILED


Date:

$(date -Iseconds)

EOF



echo

echo "================================"

echo "Batch completed"

echo

echo "Total   : $TOTAL"

echo "Success : $SUCCESS"

echo "Failed  : $FAILED"

echo "================================"

