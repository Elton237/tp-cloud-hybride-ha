# 🏗️ TP Cloud Hybride Haute Disponibilité — Odoo sur AWS

## 📋 Description

Infrastructure cloud hybride déployée sur AWS avec une application Odoo 17 en haute disponibilité,
interconnectée à un environnement local via VPN Pritunl. Le projet couvre deux TPs :

- **TP1** — Infrastructure AWS automatisée via Terraform (IaC)
- **TP2** — Déploiement Docker Odoo + Réplication PostgreSQL Master-Replica

---

## 🏛️ Architecture

```
Internet / Users
      │
      ▼
Application Load Balancer (ALB)
      │
      ├──────────────────────────┐
      ▼                          ▼
AWS VPC (10.0.0.0/16)
├── AZ us-east-1a               AZ us-east-1b
│   ├── EC2 (ASG)               ├── EC2 (ASG)
│   ├── Pritunl VPN Server      ├── Pritunl VPN Standby
│   ├── Odoo 17 (Primary)       ├── Odoo 17 (Standby)
│   ├── PostgreSQL (Primary)    ├── Amazon RDS (Multi-AZ)
│   └── AWS Lambda              └── Amazon S3
│
│   WAL Streaming (via VPN)
│         │
▼         ▼
Réseau Local (Windows)
├── Pritunl VPN Client (10.34.68.2)
├── PostgreSQL 15 (Replica) — port 5433
├── Odoo 17 (Local) — port 8069
└── DBeaver
```

---

## 🛠️ Stack technique

| Service | Rôle |
|---|---|
| AWS VPC Multi-AZ | Réseau isolé et sécurisé |
| EC2 + Auto Scaling Group | Calcul avec scalabilité automatique |
| Application Load Balancer | Distribution du trafic Multi-AZ |
| Amazon RDS Multi-AZ | Base de données managée avec failover auto |
| Amazon S3 | Stockage filestore Odoo et backups |
| AWS Lambda | Traitement asynchrone / événementiel |
| Terraform | Infrastructure as Code |
| Pritunl VPN | Tunnel chiffré AWS ↔ Local |
| Docker | Conteneurisation Odoo + PostgreSQL |
| Odoo 17 | Application ERP |
| PostgreSQL 15 | Réplication WAL Streaming |
| DBeaver | Accès graphique aux bases de données |

---

## 📁 Structure du projet

```
tp-cloud-hybride-ha/
├── terraform/
│   ├── main.tf                 # Point d'entrée Terraform
│   ├── variables.tf            # Variables globales
│   ├── outputs.tf              # Outputs (endpoints, IPs...)
│   ├── alb.tf                  # Application Load Balancer
│   └── modules/
│       ├── vpc/                # VPC, subnets, IGW, routes
│       ├── ec2/                # EC2, ASG, Security Groups
│       ├── rds/                # RDS Multi-AZ PostgreSQL
│       ├── s3/                 # Bucket S3
│       └── lambda/             # Fonction Lambda
├── docker/
│   ├── docker-compose.yml          # Nœud Primary (AWS EC2)
│   ├── docker-compose-local.yml    # Nœud Replica (local)
│   └── setup-replica.sh            # Script init réplication
├── scripts/
│   └── install_pritunl.sh      # Installation Pritunl VPN
├── docs/
│   └── architecture.xml        # Diagramme draw.io
├── .gitignore
└── README.md
```

---

## 🚀 Déploiement

### Prérequis

- Terraform >= 1.0
- AWS CLI configuré (`aws configure`)
- Docker Desktop
- Pritunl VPN client
- Git Bash (Windows)

### 1. Cloner le repository

```bash
git clone https://github.com/VOTRE_USERNAME/tp-cloud-hybride-ha.git
cd tp-cloud-hybride-ha
```

### 2. Déployer l'infrastructure AWS (TP1)

```bash
cd terraform
terraform init
terraform plan
terraform apply
```

### 3. Connecter le VPN Pritunl

- Ouvrir le client Pritunl
- Importer le profil VPN généré par le serveur Pritunl sur l'EC2
- Se connecter — IP VPN attribuée : `10.34.68.2`

### 4. Démarrer le nœud Primary (sur l'EC2)

```bash
cd docker
docker compose up -d
```

Vérifier le niveau WAL :
```bash
docker exec pg_primary psql -U odoo -d postgres -c "SHOW wal_level;"
```

### 5. Démarrer le nœud Replica (en local)

```bash
cd docker
docker compose -f docker-compose-local.yml up -d
docker restart pg_replica
```

Vérifier la connexion de réplication :
```bash
# Sur l'EC2
docker exec pg_primary psql -U odoo -d postgres \
  -c "SELECT client_addr, state, sync_state FROM pg_stat_replication;"
```

Résultat attendu :
```
 client_addr |   state   | sync_state
-------------+-----------+------------
 10.34.68.2  | streaming | async
```

---

## ✅ Tests de validation

### Test réplication

```bash
# Insérer sur le Primary
docker exec pg_primary psql -U odoo -d postgres \
  -c "INSERT INTO test_replication (message) VALUES ('Test HA');"

# Vérifier sur le Replica
docker exec pg_replica psql -U odoo -d postgres \
  -c "SELECT * FROM test_replication;"
```

### Test failover (résilience)

```bash
# Arrêter le Primary
docker stop pg_primary

# Promouvoir le Replica
docker exec pg_replica psql -U odoo -d postgres -c "SELECT pg_promote();"

# Vérifier les écritures sur l'ancien Replica
docker exec pg_replica psql -U odoo -d postgres \
  -c "INSERT INTO test_replication (message) VALUES ('Replica promu !');"
```

### Test Load Balancer

```bash
# Vérifier la réponse ALB
curl -I http://$(terraform output -raw alb_dns_name)

# Vérifier la distribution du trafic
for i in {1..10}; do
  curl -s http://$(terraform output -raw alb_dns_name)/
done
```

---

## 🌐 Accès

| Service | URL |
|---|---|
| Odoo Primary (AWS) | http://10.34.68.1:8069 |
| Odoo Local | http://localhost:8069 |
| ALB DNS | http://\<alb-dns\>.us-east-1.elb.amazonaws.com |
| PostgreSQL Primary | 10.34.68.1:5432 |
| PostgreSQL Replica | localhost:5433 |

---

## ⚠️ Note sur la réplication Master-Master

Le sujet demandait une configuration Master-Master. Après analyse, PostgreSQL ne supporte pas
nativement ce mode car il génèrerait des conflits d'écriture non résolubles automatiquement.

Nous avons implémenté une architecture **Primary-Replica avec failover manuel** via `pg_promote()`,
qui est la solution standard et correcte pour la haute disponibilité Odoo.

Une vraie architecture Master-Master nécessiterait des extensions comme **BDR** ou **Patroni**.

---

## 👤 Auteur

**Elton** — Yaoundé, Cameroun  
TP Infrastructure Cloud Hybride — 2026