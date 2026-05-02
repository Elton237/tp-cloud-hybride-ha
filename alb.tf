# alb.tf — ALB standalone
# VPC        : vpc-0eb214d416c9df2d3
# Subnet AZ1 : subnet-0531df856ab2d4001 (us-east-1a)
# Subnet AZ2 : subnet-0ff9c09a2d43d0752 (us-east-1b)
# EC2 cible  : i-02be61617c6f98e6d (44.200.239.46)

# ─── Security Group pour l'ALB ────────────────────────────────────
resource "aws_security_group" "alb_sg" {
  name        = "alb-odoo-sg"
  description = "Security group pour ALB Odoo"
  vpc_id      = "vpc-0eb214d416c9df2d3"

  ingress {
    description = "HTTP depuis Internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS depuis Internet"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Tout le trafic sortant"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "alb-odoo-sg"
  }
}

# ─── Application Load Balancer ────────────────────────────────────
resource "aws_lb" "odoo_alb" {
  name               = "odoo-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb_sg.id]

  # 2 subnets dans 2 AZ différentes — obligatoire pour l'ALB
  subnets = [
    "subnet-0531df856ab2d4001", # us-east-1a — EC2 existante
    "subnet-0ff9c09a2d43d0752"  # us-east-1b — AZ de secours
  ]

  enable_deletion_protection = false

  tags = {
    Name = "odoo-alb"
  }
}

# ─── Target Group — Odoo port 8069 ────────────────────────────────
resource "aws_lb_target_group" "odoo_tg" {
  name     = "odoo-target-group"
  port     = 8069
  protocol = "HTTP"
  vpc_id   = "vpc-0eb214d416c9df2d3"

  health_check {
    enabled             = true
    path                = "/web/health"
    port                = "8069"
    protocol            = "HTTP"
    healthy_threshold   = 2
    unhealthy_threshold = 3
    timeout             = 5
    interval            = 30
    matcher             = "200"
  }

  tags = {
    Name = "odoo-tg"
  }
}

# ─── Listener HTTP port 80 ────────────────────────────────────────
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.odoo_alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.odoo_tg.arn
  }
}

# ─── Attacher l'EC2 us-east-1a au Target Group ───────────────────
resource "aws_lb_target_group_attachment" "ec2_az1" {
  target_group_arn = aws_lb_target_group.odoo_tg.arn
  target_id        = "i-02be61617c6f98e6d" # EC2 us-east-1a — 44.200.239.46
  port             = 8069
}

# ─── Outputs ──────────────────────────────────────────────────────
output "alb_dns_name" {
  value       = aws_lb.odoo_alb.dns_name
  description = "DNS public de l'ALB — accès Odoo via ce DNS"
}

output "target_group_arn" {
  value       = aws_lb_target_group.odoo_tg.arn
  description = "ARN du Target Group Odoo"
}
