# 1. On garde le Security Group (Inchangé)
resource "aws_security_group" "pritunl_sg" {
  name   = "pritunl-instance-sg"
  vpc_id = var.vpc_id

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 1194
    to_port     = 1194
    protocol    = "udp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

}

resource "aws_vpc_security_group_ingress_rule" "allow_ssh" {
  security_group_id = aws_security_group.pritunl_sg.id
  cidr_ipv4         = "0.0.0.0/0" # Pour ton TP, c'est OK. En prod, on mettrait ton IP uniquement.
  from_port         = 22
  ip_protocol       = "tcp"
  to_port           = 22
  }

# 2. Le Launch Template reste le même
resource "aws_launch_template" "pritunl" {
  name_prefix   = "pritunl-tpl-"
  image_id      = "ami-0c7217cdde317cfec"
  instance_type = "t3.micro"

  network_interfaces {
    associate_public_ip_address = true # Crucial : l'instance doit être joignable
    security_groups             = [aws_security_group.pritunl_sg.id]
  }

  user_data = filebase64("${path.module}/install_pritunl.sh")

  tag_specifications {
    resource_type = "instance"
    tags = { Name = "pritunl-ha-node" }
  }
}

# 3. MODIFICATION : L'Auto Scaling déploie en PUBLIC
resource "aws_autoscaling_group" "pritunl_asg" {
  desired_capacity    = 1
  max_size            = 1
  min_size            = 1
  # VERIFIE BIEN QUE C'EST "PUBLIC" ICI
  vpc_zone_identifier = var.public_subnet_ids 

  launch_template {
    id      = aws_launch_template.pritunl.id
    version = "$Latest"
  }
}

