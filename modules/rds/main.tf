# Groupe de sous-réseaux pour la base de données
resource "aws_docdb_subnet_group" "main" {
  name       = "pritunl-db-subnet-group"
  subnet_ids = var.private_subnet_ids
}

# Cluster DocumentDB (Haute Disponibilité)
resource "aws_docdb_cluster" "mongodb" {
  cluster_identifier      = "pritunl-cluster"
  engine                  = "docdb"
  master_username         = "pritunl_admin"
  master_password         = var.db_password
  db_subnet_group_name    = aws_docdb_subnet_group.main.name
  vpc_security_group_ids  = [aws_security_group.db_sg.id]
  skip_final_snapshot     = true
}

# Instance dans le cluster
resource "aws_docdb_cluster_instance" "cluster_instances" {
  count              = 1 # On peut mettre 2 pour une HA réelle
  identifier         = "pritunl-db-instance-${count.index}"
  cluster_identifier = aws_docdb_cluster.mongodb.id
  instance_class     = "db.t3.medium"
}

# Groupe de Sécurité pour la DB
resource "aws_security_group" "db_sg" {
  name        = "pritunl-db-sg"
  vpc_id      = var.vpc_id

  # Autorise MongoDB (port 27017) uniquement depuis le VPC
  ingress {
    from_port   = 27017
    to_port     = 27017
    protocol    = "tcp"
    cidr_blocks = ["10.0.0.0/16"] 
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}