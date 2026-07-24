# S3 Replication Manager Engine v2.0

## Présentation

S3 Replication Manager Engine est un moteur automatisé de réplication de données basé sur **rclone**.

Il permet de synchroniser des objets entre différents systèmes compatibles S3 tout en fournissant :

- une exécution parallèle des tâches ;
- une optimisation automatique des ressources système ;
- une gestion des verrous ;
- un suivi des jobs ;
- une génération de métriques ;
- une génération de rapports ;
- un système de notification ;
- une journalisation détaillée.

Le moteur a été conçu pour fonctionner avec des environnements S3 hybrides tels que :

- Huawei Cloud OBS
- Hitachi Content Software Platform (HCS)
- Scality RING / ARTESCA
- MinIO
- AWS S3
- autres solutions compatibles S3


---

# Architecture du moteur

L'architecture actuelle est organisée autour de deux composants principaux :

```
                    launcher.sh
                         |
                         |
                         v

                 Gestionnaire de jobs

                         |
             +-----------+-----------+
             |                       |
             v                       v

       deep_sync.sh             deep_sync.sh
             |                       |
             |                       |
             v                       v

          rclone                  rclone

             |                       |

          S3 Source             S3 Destination

```


---

# Composants

## launcher.sh

Le launcher est le gestionnaire d'orchestration.

Ses responsabilités :

- lecture du fichier de jobs ;
- contrôle des ressources système ;
- lancement parallèle des réplications ;
- limitation du nombre de jobs simultanés ;
- suivi global d'exécution ;
- génération du rapport global ;
- nettoyage automatique.


### Exemple

Fichier :

```
jobs.txt
```


Contenu :

```
huawei-obs-1:test-rep-1 huawei-obs-2:test-rep-2

huawei-obs-1:test-rep-1 huawei-obs-2:test-rep-3
```


Lancement :

```bash
./launcher.sh jobs.txt
```


Mode simulation :

```bash
./launcher.sh jobs.txt --dry-run
```


---

# deep_sync.sh

Le moteur d'exécution d'une réplication.

Chaque ligne du fichier jobs représente une instance indépendante.


Responsabilités :

- validation source/destination ;
- création du verrou ;
- calcul des ressources ;
- génération du profil rclone ;
- lancement de la synchronisation ;
- collecte des statistiques ;
- export des métriques ;
- notification.


Flux :

```
Source S3

   |

   v

Validation

   |

   v

Autotuning ressources

   |

   v

Rclone Sync

   |

   v

Collecte métriques

   |

   v

Rapport

```


---

# Optimisation automatique des ressources

Le moteur adapte automatiquement les paramètres rclone selon :

- CPU disponible ;
- mémoire disponible ;
- charge système ;
- nombre de jobs actifs.


Paramètres ajustés :

```
--transfers

--checkers

--buffer-size

--s3-upload-concurrency

```


Exemple :

Machine :

```
CPU      : 8 cores
RAM      : 16 GB
Jobs     : 2
```


Profil généré :

```
Transfers : 12

Checkers  : 16

Buffer    : 256M

S3 concur : 4
```


---

# Gestion du parallélisme

Le moteur supporte plusieurs réplications simultanées.


Exemple :

```
Job 1

OBS-1
 |
 |
OBS-2


Job 2

OBS-1
 |
 |
OBS-3

```


Chaque job possède :

- son PID ;
- son verrou ;
- son fichier log ;
- son état ;
- ses métriques.


---

# Gestion des verrous

Afin d'éviter deux réplications identiques simultanées :

Exemple :

```
huawei-obs-1:test

        |

huawei-obs-2:test

```


Le moteur crée un verrou :

```
state/running/

source_to_destination.pid

```


Si un job existe déjà :

```
[LOCK] Synchronisation déjà en cours.
```


---

# Sécurité

Fonctionnalités intégrées :

## Masquage des informations sensibles

Les logs filtrent :

```
password=

secret=

token=

key=

```


## Support TLS personnalisé

Options disponibles :

```
--no-check-certificate
```

pour les environnements utilisant des certificats internes.


## S3 Path Style

Support des appliances S3 :

```
--s3-force-path-style
```


---

# Vérification d'intégrité

Modes supportés :

## checksum

Comparaison par hash :

```
--checksum
```


## size-only

Comparaison par taille :

```
--size-only
```


## none

Aucune vérification.


Configuration :

```
VERIFY_MODE=checksum
```


---

# Logs

Chaque réplication génère son propre fichier.


Exemple :

```
logs/

huawei-obs-1_test-rep-1_huawei-obs-2_test-rep-2.log

```


Informations collectées :

- date ;
- source ;
- destination ;
- paramètres rclone ;
- ressources utilisées ;
- erreurs ;
- statut final.


---

# Métriques

Le moteur exporte :

- volume transféré ;
- vitesse ;
- durée ;
- erreurs ;
- nombre d'objets ;
- ressources utilisées.


Format prévu :

```
Prometheus metrics
CSV
HTML Report
```


---

# Notifications

Support actuel :

- Email via Postfix.


Événements :

- succès ;
- échec ;
- rapport global.


---

# Structure actuelle

```
s3-replication-engine/

├── launcher.sh

├── deep_sync.sh

├── config.env

├── jobs.txt


├── functions/

│   ├── autotune.sh

│   ├── metrics.sh

│   ├── mail.sh

│   ├── cleanup.sh

│   └── state.sh


├── logs/

├── reports/

├── state/

│   └── running/


└── rclone.conf

```


---

# Configuration

Exemple :

```bash
RCLONE_BIN=/usr/bin/rclone

RCLONE_CONF=/path/rclone.conf

LOG_DIR=/path/logs

STATE_DIR=/path/state

VERIFY_MODE=size-only

DRY_RUN=false

```


---

# Exemple d'exécution


Lancement :

```bash
./launcher.sh jobs.txt
```


Résultat :

```
[INFO] Démarrage job

source -> destination


[SUCCESS] Job terminé

```


---

# Limitations actuelles

Version 2.0 :

- pas encore d'interface graphique ;
- pas encore de stockage PostgreSQL ;
- gestion utilisateur absente ;
- planification externe nécessaire.


Ces fonctionnalités seront intégrées dans les prochaines versions.


---
# Dépendances du moteur

| Dépendance                         | Obligatoire | Utilisation                                              |
| ---------------------------------- | ----------- | -------------------------------------------------------- |
| Bash ≥ 5.0                         | ✅           | Exécution des scripts                                    |
| rclone ≥ 1.70 (ou version validée) | ✅           | Synchronisation S3                                       |
| uuid-runtime                       | ✅           | Génération des Job ID (`uuidgen`)                        |
| coreutils                          | ✅           | `date`, `cat`, `tee`, `tr`, `sort`, `head`, `tail`, etc. |
| gawk                               | ✅           | Analyse des métriques et traitement des sorties          |
| sed                                | ✅           | Traitement et nettoyage des chaînes                      |
| grep                               | ✅           | Recherche dans les fichiers et logs                      |
| findutils                          | ✅           | `find`, `xargs`                                          |
| procps                             | ✅           | `free`, `uptime`, `pkill`, `ps`                          |
| util-linux                         | ✅           | Outils système complémentaires (`flock`, etc.)           |
| bc                                 | ⚠️          | Calculs décimaux (si utilisé dans l'autotuning)          |
| Postfix                            | ⚠️          | Envoi des notifications par e-mail                       |
| mailutils                          | ⚠️          | Commande `mail` utilisée par le module de notification   |

--------
# Roadmap

## Version 2.1

- Base PostgreSQL
- Historique des jobs
- API REST


## Version 2.2

- Dashboard Web
- Gestion utilisateurs


## Version 3.0

- Plateforme complète de gestion S3 Replication
- Monitoring temps réel
- Haute disponibilité


---

# Auteur
JOEL KONAN
S3 Replication Manager Engine

Version : 2.0
