#!/bin/bash
verifier_ressources_systeme() {
    local CPU_LOAD=$(uptime | awk -F'load average:' '{ print $2 }' | awk -F',' '{ print $1 }' | xargs)
    local MEM_FREE=$(free -m | awk '/Mem:/ { print $4 }')
    echo "Ressources hôte - Charge CPU : $CPU_LOAD | Mémoire RAM libre : ${MEM_FREE}MB" >> "$LOG_FILE"
}