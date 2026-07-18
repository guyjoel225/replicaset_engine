#!/bin/bash


##############################################
# CONFIG BACKUP
##############################################


backup_configuration()
{


DATE=$(date +"%Y%m%d")



tar czf \
"$BACKUP_DIR/config_${DATE}.tar.gz" \

config.env \
rclone.conf



log_success "Configuration backup created"


}
