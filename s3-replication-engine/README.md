# comment lance un job
# ./launcher.sh jobs.txt
# Configurer la charge 
# MAX_PARALLEL=2 définissez le nombre de chage à exécuté 
# configuration de notre job en tant que un demon système
# Installation 
# cp systemd/s3-replication.service /etc/systemd/system/
# puis systemctl daemon-reload
# Activze systemctl enable s3-replication
# Démarrer
# systemctl start s3-replication

S3 Replication Manager v1
Bash Replication Engine

Version : 1.0

Moteur de réplication S3 compatible stockage objet.

1. Présentation

S3 Replication Manager v1 est un moteur automatisé de réplication basé sur rclone.

Il permet de synchroniser des données entre plusieurs plateformes compatibles S3 :

AWS S3
Huawei OBS
Hitachi Content Software Platform (HCS)
Scality RING
Scality ARTESCA
MinIO
Ceph RGW

Le moteur est conçu pour fonctionner dans des environnements :

production ;
datacenter ;
cloud hybride ;
PRA/PCA ;
sauvegarde inter-sites.
2. Objectifs

Le moteur fournit :

réplication automatisée ;
optimisation automatique des performances ;
exécution parallèle ;
contrôle d'intégrité ;
génération de rapports ;
supervision ;
notifications ;
historique d'exécution.
3. Architecture
s3-replication-engine/


├── config.env

├── deep_sync.sh

├── launcher.sh

├── rclone.conf


├── functions/

│
├── logger.sh

│
├── resources.sh

│
├── replication.sh

│
├── security.sh

│
├── retry.sh

│
├── state.sh

│
├── stats.sh

│
├── report.sh

│
├── metrics.sh

│
├── mail.sh

│
├── cleanup.sh

│
├── integrity.sh

│
└── backup.sh


├── logs/

├── reports/

├── metrics/

├── archive/


└── state/

    ├── running/

    ├── completed/

    └── failed/
4. Fonctionnement général

Le processus complet :

Utilisateur

    |

    |

deep_sync.sh


    |

    |

Validation environnement


    |

    |

Validation sécurité


    |

    |

Test disponibilité S3


    |

    |

Calcul ressources


    |

    |

rclone sync


    |

    |

Collecte statistiques


    |

    |

Contrôle intégrité


    |

    |

Rapport HTML


    |

    |

Notification

5. Prérequis système
Systèmes supportés
Ubuntu 22.04+
Debian 12+
Rocky Linux 9+
RHEL 9+
Ressources recommandées

Pour production :

Ressource	Minimum	Recommandé
CPU	4 cores	16 cores
RAM	8 Go	32 Go
Disque système	20 Go	100 Go
Réseau	1 Gb/s	10 Gb/s
6. Installation
Installer les dépendances
Ubuntu/Debian
apt update

apt install \
rclone \
jq \
uuid-runtime \
postfix \
mailutils
Rocky/RHEL
dnf install \
rclone \
jq \
util-linux \
postfix
7. Installation du moteur

Copier le projet :

/opt/s3-replication-engine

Exemple :

cp -r s3-replication-engine /opt/

Donner les permissions :

chmod +x \
deep_sync.sh \
launcher.sh \
functions/*.sh
8. Configuration rclone

Le moteur utilise :

rclone.conf

Exemple :

[huawei]

type=s3

provider=HuaweiOBS

access_key_id=xxxxx

secret_access_key=xxxxx

endpoint=obs.example.com



[hcs]

type=s3

provider=Other

access_key_id=xxxxx

secret_access_key=xxxxx

endpoint=https://hcs.example.com

Tester :

rclone listremotes

Résultat :

huawei:
hcs:
9. Configuration générale

Fichier :

config.env
Réplication
VERIFY_MODE=size-only

Valeurs possibles :

Valeur	Description
none	aucune vérification
size-only	comparaison taille
checksum	comparaison hash
Performance

Exemple :

AUTO_TUNING=true

MAX_TRANSFERS=64

MAX_CHECKERS=64

BUFFER_SIZE=256M

Le moteur adapte automatiquement :

transfers ;
checkers ;
buffer ;
concurrence S3.
10. Première réplication

Commande :

./deep_sync.sh \
source:bucket \
destination:bucket

Exemple :

./deep_sync.sh \
huawei:data-prod \
hcs:data-backup
11. Mode simulation

Avant une réplication réelle :

DRY_RUN=true

Puis :

./deep_sync.sh \
huawei:data \
hcs:backup

Le moteur affiche :

fichiers ajoutés ;
fichiers modifiés ;
suppressions prévues.

Aucune modification n'est effectuée.

12. Exécution multi-jobs

Créer :

jobs.txt

Exemple :

huawei:data01 hcs:data01

huawei:data02 hcs:data02

minio:data aws:backup

Lancer :

./launcher.sh jobs.txt
Limiter les jobs parallèles

Dans :

config.env

:

MAX_PARALLEL=4

Exemple :

4 réplications maximum simultanées
13. Logs

Chaque réplication possède :

logs/

UUID.log

Exemple :

logs/

8e92fd22.log

Contenu :

2026-07-18 15:20:00

NOTICE Starting replication


SUCCESS Storage available


NOTICE Resource tuning


SUCCESS Replication finished
14. Rapports HTML

Les rapports sont générés dans :

reports/

Exemple :

reports/

8e92fd22.html

Informations :

statut ;
source ;
destination ;
durée ;
volume ;
débit ;
erreurs.
15. Etats de réplication

Chaque exécution possède un état :

state/

├── running

├── completed

└── failed

Exemple :

{
"id":"8e92fd22",
"status":"SUCCESS",
"bytes":"342343242",
"errors":0
}
16. Supervision

Les métriques sont exportées :

metrics/replication.prom

Format :

Prometheus.

Exemple :

s3_replication_bytes_total 342342342

s3_replication_errors_total 0

s3_replication_speed_bytes 82342342

Compatible :

Prometheus ;
Grafana ;
Zabbix ;
Centreon.
17. Notifications

Le moteur utilise :

Priorité :

1. postfix
Notifications Email

Le moteur utilise Postfix comme agent SMTP local.

Architecture :

Replication Engine

        |

        |

Postfix

        |

        |

SMTP Relay

        |

        |

Destination Mail

Avantages :

file d'attente SMTP ;
retry automatique ;
meilleure intégration Exchange ;
compatible environnement entreprise ;
gestion centralisée des erreurs SMTP.
8. Gestion des erreurs Postfix

Exemple :

SMTP indisponible :

Postfix queue:

deferred

Le moteur de réplication reste :

SUCCESS

mais la notification sera retentée par Postfix.

C'est préférable car :

la réplication ne doit pas échouer à cause du mail ;
Postfix gère lui-même les reprises.
9. État final notification
Fonction	Avant	Après
Envoi mail	sendmail/mail	Postfix
Queue SMTP	❌	✅
Retry SMTP	limité	✅
Exchange	moyen	✅
Gmail SMTP	possible	✅
Logs SMTP	faible	✅

2. mail

Informations envoyées :

statut ;
volume ;
débit ;
erreurs ;
rapport.
18. Maintenance
Nettoyage
./deep_sync.sh --cleanup

Supprime :

anciens logs ;
anciens rapports ;
anciens états.
Archivage
./deep_sync.sh --archive

Création :

archive/

logs_DATE.tar.gz
Backup configuration
./deep_sync.sh --backup

Sauvegarde :

config.env ;
rclone.conf.
19. Service Systemd

Installation :

cp systemd/s3-replication.service \
/etc/systemd/system/

Activation :

systemctl daemon-reload

systemctl enable s3-replication

systemctl start s3-replication
20. Sécurité

Le moteur applique :

✅ validation des remotes
✅ masquage secrets logs
✅ séparation configuration/code
✅ dry-run
✅ contrôle intégrité
✅ verrouillage exécution

21. Dépannage
rclone non trouvé

Erreur :

rclone missing

Solution :

which rclone
Remote inaccessible

Tester :

rclone lsd remote:
Réplication bloquée

Vérifier :

ls state/running
Logs :
tail -f logs/*.log
22. Évolution future

Le moteur est conçu pour devenir un worker derrière :

React Dashboard

        |

Node.js API

        |

PostgreSQL

        |

Queue Redis

        |

S3 Replication Engine

Conclusion

S3 Replication Manager v1 fournit un moteur de réplication S3 professionnel avec :

optimisation automatique ;
haute disponibilité ;
supervision ;
reporting ;
contrôle d'intégrité ;
architecture modulaire.

Il constitue la base d'une future plateforme complète de gestion de réplication objet.