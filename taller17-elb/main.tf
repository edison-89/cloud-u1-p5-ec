provider "aws" {
  region = "us-east-1"
}

//Crear el security group EC2
resource "aws_security_group" "mi-sg-ec2" {
  name        = "mi-security-group-terraform-ec2"               #nombre del security group
  description = "Security group para mi instancia de Terraform" #descripcion del security group 
  vpc_id      = "vpc-0b9910fe1593bf389"                         #ID del VPC donde se creará el security group
}

//Crear el security group ELB
resource "aws_security_group" "mi-sg-elb" {
  name        = "mi-security-group-terraform-elb"                   #nombre del security group
  description = "Security group para mi load balancer de Terraform" #descripcion del security group
  vpc_id      = "vpc-0b9910fe1593bf389"                             #ID del VPC donde se creará el security group
}


//reglas entrada SG EC2
// regla de entrada HTTP
resource "aws_vpc_security_group_ingress_rule" "http_ingress_ec2" {
  security_group_id            = aws_security_group.mi-sg-ec2.id
  referenced_security_group_id = aws_security_group.mi-sg-elb.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
}
// regla de entrada SSH opcional

//reglas salida SG EC2
//regla a internet
resource "aws_vpc_security_group_egress_rule" "internet_egress_ec2" {
  security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

//reglas entrada SG ELB
//regla de entrada HTTP
resource "aws_vpc_security_group_ingress_rule" "http_ingress_elb" {
  security_group_id = aws_security_group.mi-sg-elb.id
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

//reglas salida SG ELB
//regla de salida a HTTP hacia el SG EC2
resource "aws_vpc_security_group_egress_rule" "http_egress_elb" {
  security_group_id            = aws_security_group.mi-sg-elb.id
  referenced_security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
}


// creacion de la 3 instancias EC2
resource "aws_instance" "mi-instancia-ec2" {
  count                  = 3
  ami                    = "ami-03131b864b200af53" #AMI de Amazon Linux 2
  instance_type          = "t2.micro"
  key_name               = "mi-par-claves-elb"               #nombre de la llave creada
  vpc_security_group_ids = [aws_security_group.mi-sg-ec2.id] #asignar el security group EC2
  user_data              = <<-EOF
#!/bin/bash
 
dnf update -y
dnf install -y httpd
systemctl enable --now httpd
 
# Declarar las variables
IP=$(hostname -I)
USUARIO=$(whoami)
HOSTNAME=$(hostname)
FECHA=$(date)
 
# Pagina HTML (quitamos las comillas simples de EOF)
cat > /var/www/html/index.html <<EOF
<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="UTF-8">
<title>Mi primera instancia EC2</title>
</head>
<body>
<h1>Bienvenidos a AWS</h1>
<h1>IP: $IP</h1>
<h1>Usuario: $USUARIO</h1>
<h1>Hostname: $HOSTNAME</h1>
<h1>Fecha: $FECHA</h1>
</body>
</html>
EOF

  tags = {
    Name = "mi-instancia-ec2-${count.index + 1}" #nombre de la instancia
  }
}

//Crear el ALB
resource "aws_lb" "mi-alb" {
  name = "mi-alb-terraform"
  //false: balanceador publico, true: balanceador interno/privado
  internal           = false
  load_balancer_type = "application"
  ip_address_type    = "ipv4"
  security_groups    = [aws_security_group.mi-sg-elb.id] #asign
  subnets = [
    "subnet-0512db6d551691b21",
    "subnet-0d6cab2a2c5cf087c",
    "subnet-0773df76b1d41dca8",
    "subnet-0160061b989982d24",
    "subnet-00ff2406394c4f55f",
    "subnet-0e2b84cbacd6e8762"
  ] #subnets publicas del VPC


  tags = {
    Name = "mi-alb-terraform"
  }
}

//crear el target group
resource "aws_lb_target_group" "mi-target-group" {
  name             = "mi-target-group-terraform"
  port             = 80 //protocolo con el que se comunicara con las instancias
  protocol         = "HTTP"
  protocol_version = "HTTP1"
  target_type      = "instance" //tipo de target, puede ser instance, ip o lambda
  //VPC donde se encuentran las instancias EC2
  vpc_id                        = "vpc-0b9910fe1593bf389"
  load_balancing_algorithm_type = "round_robin" //algoritmo de balanceo de carga
  //health_check
  health_check {
    //habilitar health check
    enabled = true
    //protocolo de health check
    protocol            = "HTTP"
    port                = 80
    path                = "/"
    interval            = 30
    timeout             = 5 //tiempo maximo de espera para la respuesta del health check
    healthy_threshold   = 2 //numero de respuestas exitosas para considerar la instancia saludable
    unhealthy_threshold = 2 //numero de respuestas fallidas para considerar la instancia no saludable 
    matcher             = "200"
  }
  tags = {
    Name = "mi-target-group-terraform"
  }
}

//Asociar las instancias EC2 al target group
resource "aws_lb_target_group_attachment" "mi-target-group-attachment" {
  count = 3
  //identificador ARN del target group al que se asociaran las instancias EC2
  target_group_arn = aws_lb_target_group.mi-target-group.arn

  //identificador de la instancia EC2 que se asociara al target group
  target_id = aws_instance.mi-instancia-ec2[count.index].id

  //puerto donde estan escuchando las instancias EC2, debe ser el mismo que el del target group
  port = 80
}

//crear el listener del ALB
resource "aws_lb_listener" "mi-listener" {
  //identificador ARN del ALB al que se asociara el listener
  load_balancer_arn = aws_lb.mi-alb.arn
  //puerto donde escuchando el listener
  port     = 80
  protocol = "HTTP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.mi-target-group.arn
  }
}
