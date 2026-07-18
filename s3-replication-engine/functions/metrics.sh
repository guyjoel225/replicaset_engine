#!/bin/bash


##############################################
# PROMETHEUS EXPORTER
##############################################



generate_metrics()
{


if [ "$ENABLE_METRICS" != "true" ]

then

return

fi



cat > "$PROMETHEUS_FILE" <<EOF


s3_replication_status{
status="$STATUS"
} 1



s3_replication_bytes_total $BYTES



s3_replication_speed_bytes $SPEED



s3_replication_errors_total $ERRORS



s3_replication_timestamp $(date +%s)



EOF



log_success "Metrics exported"


}