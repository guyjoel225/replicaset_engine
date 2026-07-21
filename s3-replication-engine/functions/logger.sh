#!/bin/bash
log_info() { echo "$(date +'%Y-%m-%d %H:%M:%S') - [INFO] $1" >> "$LOG_FILE"; }
log_warn() { echo "$(date +'%Y-%m-%d %H:%M:%S') - [ATTENTION] $1" >> "$LOG_FILE"; }
log_error() { echo "$(date +'%Y-%m-%d %H:%M:%S') - [ERREUR] $1" >> "$LOG_FILE" >&2; }