# Configuracion del proveedor de AWS
provider "aws" {
  region = var.region
}

#creamos el security group
resource "aws_security_group" "mi-sg-efs-instancias-14" {
  name        = "mi-security-group-terraform-efs-instancias"                   #nombre del security group
  description = "Security group para mi instancia de Terraform" #descripcion del security group 
  vpc_id      = "vpc-0b9910fe1593bf389"                         #ID del VPC donde se creará el security group
}

#creamos el security group
resource "aws_security_group" "mi-sg-efs-14" {
  name        = "mi-security-group-terraform-efs"                   #nombre del security group
  description = "Security group para mi instancia de Terraform" #descripcion del security group 
  vpc_id      = "vpc-0b9910fe1593bf389"                         #ID del VPC donde se creará el security group
}

#Reglas SG Instancias

#Entrada
#entrada SSH
resource "aws_vpc_security_group_ingress_rule" "entrada_ssh_instancias" {
  security_group_id = aws_security_group.mi-sg-efs-instancias-14.id
  ip_protocol = "tcp"
  from_port = 22
  to_port = 22
  cidr_ipv4 = "0.0.0.0/0"
}

#Salida
#Salida a EFS 2049
resource "aws_vpc_security_group_egress_rule" "salida_efs" {
    security_group_id = aws_security_group.mi-sg-efs-instancias-14.id
    ip_protocol = "tcp"
    from_port = 2049
    to_port = 2049
    #Destino
    referenced_security_group_id = aws_security_group.mi-sg-efs-14.id
}

#Salida a Internet all traffiic
resource "aws_vpc_security_group_egress_rule" "salida_internet" {
    security_group_id = aws_security_group.mi-sg-efs-instancias-14.id
    ip_protocol = "-1"
    #Destino
    cidr_ipv4 = "0.0.0.0/0"
}


#Reglas SG EFS
#Entrada
#Regla entrada EFS 2049
resource "aws_vpc_security_group_ingress_rule" "entrada_efs" {
  security_group_id = aws_security_group.mi-sg-efs-14.id
  ip_protocol = "tcp"
  from_port = 2049
  to_port = 2049
  #Origen
  referenced_security_group_id = aws_security_group.mi-sg-efs-instancias-14.id
}

#Salida
#No se requiere reglas de salida