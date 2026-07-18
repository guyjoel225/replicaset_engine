#!/bin/bash


##############################################
# JOB MANAGER
##############################################


ACTIVE_JOBS=0



wait_available_slot()
{


while true

do


ACTIVE_JOBS=$(jobs -rp | wc -l)



if [ "$ACTIVE_JOBS" -lt "$MAX_PARALLEL" ]

then

break

fi



sleep 5


done


}
