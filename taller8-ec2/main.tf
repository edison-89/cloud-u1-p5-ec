# Configuracion del proveedor de AWS
provider "aws" {
  region = "us-east-1" #region donde se desplegarán los recursos
}

#creamos el security group
resource "aws_security_group" "mi-sg" {
  name        = "mi-security-group-terraform"                   #nombre del security group
  description = "Security group para mi instancia de Terraform" #descripcion del security group 
  vpc_id      = "vpc-0b9910fe1593bf389"                         #ID del VPC donde se creará el security group
  #regla de entrada para SSH
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  #regla de salida para HTTP.
  egress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

#declaracion de los recursos de AWS
resource "aws_instance" "mi_instancia_2" {
  ami             = "ami-0c230065b91270bc6"         # ID de la imagen de Amazon Linux 2
  instance_type   = "t2.micro"                      #tipo de instancia
  key_name        = "mi-primera-llaves-ec"          #nombre del par de claves para acceder a la instancia
  security_groups = [aws_security_group.mi-sg.name] #asignamos el security group a la instancia
  tags = {
    Name = "MiInstanciaTerraform2" #etiqueta para identificar la instancia
  }
  vpc_security_group_ids = [aws_security_group.mi-sg.id] #asignamos el security group a la instancia
}
