#!/bin/bash

# Chargement de la config et des fonctions
source config.env
source functions/mail.sh

# Simulation du fichier CSV
cat << 'EOF' > /tmp/s3_summary.csv
SUCCESS;huawei-obs-1:test-rep-1;huawei-obs-2:test-rep-2;N/A;/;0s;0
SUCCESS;huawei-obs-1:test-rep-1;huawei-obs-2:test-rep-3;N/A;/;0s;0
ERROR;huawei-obs-1:test-rep-1;huawei-obs-2:test-rep-4;N/A;/;0s;1
EOF

echo "--- DEBUT DU TEST MAIL GLOBAL ---"
envoyer_rapport_global
echo "--- FIN DU TEST ---"
