#!/bin/bash


##############################################
# UTILITIES
##############################################



generate_id()
{

uuidgen

}



timestamp()
{

date +"%Y%m%d_%H%M%S"

}



get_hostname()
{

hostname -s

}



human_size()
{

numfmt --to=iec "$1" 2>/dev/null || echo "$1"

}