# Création du VPC
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = { Name = "tp-aws-vpc" }
}

# Sous-réseaux Publics (pour l'ALB et le NAT Gateway)
resource "aws_subnet" "public" {
  count                   = length(var.public_subs)
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subs[count.index]
  availability_zone       = var.azs[count.index]
  map_public_ip_on_launch = true

  tags = { Name = "public-sub-${count.index}" }
}

# Sous-réseaux Privés (pour Pritunl et RDS)
resource "aws_subnet" "private" {
  count             = length(var.private_subs)
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subs[count.index]
  availability_zone = var.azs[count.index]

  tags = { Name = "private-sub-${count.index}" }
}

# Internet Gateway
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "main-igw" }
}

# Route Table pour le Public
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = { Name = "pritunl-public-rt" }
}

resource "aws_route_table_association" "public_assoc" {
  # On compte combien de subnets ont été créés par la ressource aws_subnet.public
  count          = length(aws_subnet.public) 
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}