provider "aws" {
  region = "us-east-1"
}

# Security Group EC2
resource "aws_security_group" "mi_sg_ec2" {
  name        = "sg_ec2"
  description = "Security group for EC2 instances"
  vpc_id      = "vpc-0b9910fe1593bf389"
}

# Security Group ELB
resource "aws_security_group" "mi_sg_elb" {
  name        = "sg_elb"
  description = "Security group for ELB"
  vpc_id      = "vpc-0b9910fe1593bf389"
}

# Reglas ELB
resource "aws_vpc_security_group_ingress_rule" "regla_entrada_elb_http" {
  security_group_id = aws_security_group.mi_sg_elb.id
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
  cidr_ipv4         = "0.0.0.0/0"
}

# CORRECCION: salida del ELB exclusivamente hacia las EC2
resource "aws_vpc_security_group_egress_rule" "regla_salida_elb_ec2" {
  security_group_id            = aws_security_group.mi_sg_elb.id
  from_port                    = 80
  to_port                      = 80
  ip_protocol                  = "tcp"
  referenced_security_group_id = aws_security_group.mi_sg_ec2.id
}

# Reglas EC2
resource "aws_vpc_security_group_ingress_rule" "regla_entrada_ec2_http" {
  security_group_id            = aws_security_group.mi_sg_ec2.id
  from_port                    = 80
  to_port                      = 80
  ip_protocol                  = "tcp"
  referenced_security_group_id = aws_security_group.mi_sg_elb.id
}

resource "aws_vpc_security_group_egress_rule" "regla_salida_ec2_internet" {
  security_group_id = aws_security_group.mi_sg_ec2.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# Instancias EC2
resource "aws_instance" "mi_instancia_ec2_elb" {
  ami           = "ami-03131b864b200af53"
  instance_type = "t2.medium"
  key_name      = "mi-par-claves-elb"
  count         = 3

  user_data = <<-USER_DATA
    #!/bin/bash

    dnf update -y
    dnf install -y httpd
    dnf install -y git

    git clone https://github.com/edison-89/app-web-cloud.git /var/www/html/

    systemctl enable --now httpd

    sed -i "s/HOSTNAME/$(hostname)/g" /var/www/html/index.html

    echo "OK" > /var/www/html/health.html

  USER_DATA

  tags = {
    Name = "mi_instancia_ec2_elb_${count.index + 1}"
  }

  vpc_security_group_ids = [aws_security_group.mi_sg_ec2.id]
}

# Application Load Balancer
resource "aws_lb" "mi_elb" {
  name               = "mi-elb-sa"
  internal           = false
  load_balancer_type = "application"
  ip_address_type    = "ipv4"

  security_groups = [
    aws_security_group.mi_sg_elb.id
  ]

  subnets = [
    "subnet-0512db6d551691b21",
    "subnet-0d6cab2a2c5cf087c",
    "subnet-0773df76b1d41dca8",
    "subnet-0160061b989982d24",
    "subnet-00ff2406394c4f55f",
    "subnet-0e2b84cbacd6e8762"
  ]

  tags = {
    Name = "mi_elb_sa"
  }
}

# Target Group
resource "aws_lb_target_group" "mi_target_group" {
  name                          = "mi-target-group-sa"
  port                          = 80
  protocol                      = "HTTP"
  protocol_version              = "HTTP1"
  target_type                   = "instance"
  vpc_id                        = "vpc-0b9910fe1593bf389"
  load_balancing_algorithm_type = "round_robin"

  health_check {
    enabled             = true
    protocol            = "HTTP"
    port                = 80
    path                = "/health.html"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
    matcher             = "200"
  }

  tags = {
    Name = "mi_target_group_sa"
  }
}

# Asociacion de las instancias EC2 al Target Group
resource "aws_lb_target_group_attachment" "mi_target_group_attachment" {
  count            = 3
  target_group_arn = aws_lb_target_group.mi_target_group.arn
  target_id        = aws_instance.mi_instancia_ec2_elb[count.index].id
  port             = 80
}

# Listener
resource "aws_lb_listener" "mi_listener" {
  load_balancer_arn = aws_lb.mi_elb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.mi_target_group.arn
  }
}
