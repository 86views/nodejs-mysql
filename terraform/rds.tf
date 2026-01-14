/*

- rds tf resource
- security group
  -3306
     security group => nodejs_server
     cidr_block =  ["local_ip"]

- output

*/


resource "aws_db_instance" "node_rds_instance" {
  allocated_storage      = 10
  db_name                = "nodejs_mysql"
  identifier             = "nodejs-rds-database"
  engine                 = "mysql"
  engine_version         = "8.0"
  instance_class         = "db.t4g.micro"
  username               = "admin"
  password               = "GOODman0011"
  parameter_group_name   = "default.mysql8.0"
  skip_final_snapshot    = true
  publicly_accessible    = true
  vpc_security_group_ids = [aws_security_group.node_rds_sg.id]

}

resource "aws_security_group" "node_rds_sg" {
  name        = "allow-mysql"
  description = "Allow Mysql traffic"
  vpc_id      = "vpc-0eb9c93f3e1a8ae49"




  # Allow MySQL from EC2 security group
  ingress {
    description     = "MySQL from EC2 instances"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.nodejs_sg.id]
  }

  # Allow MySQL from your local IP (for database management)
  ingress {
    description = "MySQL from my local machine"
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    # cidr_blocks = ["143.105.102.150/32"]
     cidr_blocks = [var.my_ip]
  }


  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"

  }
  tags = {
    Name = "mysql-rds-sg"
  }
}


locals {
  rds_endpoint = element(
    split(":", aws_db_instance.node_rds_instance.endpoint),
    0
  )
}

