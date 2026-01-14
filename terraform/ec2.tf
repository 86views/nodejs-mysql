/* 
 ec2 instance resource
 new security group
     22 (ssh)
     443(https)
     3000 (node js) ip:3000
*/

resource "random_id" "suffix" {
  byte_length = 4
  keepers = {
    regenerate = "v1"
  }
  lifecycle {
    create_before_destroy = true
  }
}

resource "tls_private_key" "nodejs_key" {
  algorithm = "ED25519"  # Keep this — most secure
}

resource "aws_key_pair" "nodejs_kp" {
  key_name   = "nodejs-project-key-${random_id.suffix.hex}"
  public_key = tls_private_key.nodejs_key.public_key_openssh  # This is correct for ED25519
}

resource "local_file" "nodejs_pem" {
  # Use private_key_openssh for ED25519 (correct format)
  content         = tls_private_key.nodejs_key.private_key_openssh
  filename        = "/home/oluseun/projects/nodejs-mysql/config/nodejs-key"  # No .pem extension recommended
  file_permission = "0400"
}
# 3. Use the key in your EC2 instance
resource "aws_instance" "nodejs_server" {
 ami = data.aws_ami.ubuntu.id # Ubuntu
  instance_type               = "t3.micro"
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.nodejs_sg.id]
  key_name = aws_key_pair.nodejs_kp.key_name  # Updated reference

  # depends_on = [local_file.nodejs_pem, aws_s3_bucket.nodejs_app_bucket, aws_db_instance.node_rds_instance]
  depends_on = [
    aws_db_instance.node_rds_instance  # Only if user_data needs RDS endpoint
  ]
    
  /* 
 ec2 instance resource
 new security group
     22 (ssh)
     443(https)
     3000 (node js) ip:3000
*/

resource "random_id" "suffix" {
  byte_length = 4
  keepers = {
    regenerate = "v1"
  }
  lifecycle {
    create_before_destroy = true
  }
}

resource "tls_private_key" "nodejs_key" {
  algorithm = "ED25519"  # Keep this — most secure
}

resource "aws_key_pair" "nodejs_kp" {
  key_name   = "nodejs-project-key-${random_id.suffix.hex}"
  public_key = tls_private_key.nodejs_key.public_key_openssh  # This is correct for ED25519
}

resource "local_file" "nodejs_pem" {
  # Use private_key_openssh for ED25519 (correct format)
  content         = tls_private_key.nodejs_key.private_key_openssh
  filename        = "/home/oluseun/projects/nodejs-mysql/config/nodejs-key"  # No .pem extension recommended
  file_permission = "0400"
}
# 3. Use the key in your EC2 instance
resource "aws_instance" "nodejs_server" {
 ami = data.aws_ami.ubuntu.id # Ubuntu
  instance_type               = "t3.micro"
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.nodejs_sg.id]
  key_name = aws_key_pair.nodejs_kp.key_name  # Updated reference

  # depends_on = [local_file.nodejs_pem, aws_s3_bucket.nodejs_app_bucket, aws_db_instance.node_rds_instance]
  depends_on = [
    aws_db_instance.node_rds_instance  # Only if user_data needs RDS endpoint
  ]
    
  user_data = <<-EOF
#!/bin/bash
set -o pipefail

exec > >(tee /var/log/user-data.log | logger -t user-data -s 2>/dev/console) 2>&1

echo "🚀 Starting user data script..."

# Ensure ubuntu user & home exist
id ubuntu || useradd -m -s /bin/bash ubuntu
mkdir -p /home/ubuntu
chown ubuntu:ubuntu /home/ubuntu

echo "Updating system..."
apt-get update -y

echo "Installing prerequisites..."
apt-get install -y curl git ca-certificates build-essential netcat-traditional mysql-client

echo "Installing Node.js 20..."
curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
apt-get install -y nodejs

echo "Verifying git..."
git --version

echo "Cloning repository..."
REPO_DIR="/home/ubuntu/nodejs-mysql"
rm -rf "$REPO_DIR"

sudo -u ubuntu bash <<'CLONE_EOF'
cd /home/ubuntu
git clone https://github.com/86views/nodejs-mysql.git nodejs-mysql
CLONE_EOF

if [ ! -d "$REPO_DIR/.git" ]; then
  echo "❌ Git clone failed"
  exit 1
fi

echo "Creating .env file..."
cat > "$REPO_DIR/.env" <<EOT
# DB_HOST=${aws_db_instance.node_rds_instance.endpoint}
DB_HOST=${local.rds_endpoint}
DB_USER=${aws_db_instance.node_rds_instance.username}
DB_PASS=${aws_db_instance.node_rds_instance.password}
DB_NAME=${aws_db_instance.node_rds_instance.db_name}
TABLE=users
PORT=3000
EOT

chown -R ubuntu:ubuntu "$REPO_DIR"

echo "Installing npm dependencies..."
sudo -u ubuntu npm install --prefix "$REPO_DIR"

echo "Waiting for RDS..."
DB_HOST_ONLY=$(echo "${aws_db_instance.node_rds_instance.endpoint}" | cut -d: -f1)
until nc -z "$DB_HOST_ONLY" 3306; do
  echo "Waiting for DB..."
  sleep 10
done

echo "Installing PM2..."
npm install -g pm2

echo "Starting app with PM2..."
sudo -u ubuntu pm2 start npm --name nodejs-app -- start --cwd "$REPO_DIR"

echo "Configuring PM2 startup..."
env PATH=$PATH:/usr/bin pm2 startup systemd -u ubuntu --hp /home/ubuntu
sudo -u ubuntu pm2 save

echo "🎉 User data completed successfully"
EOF

   
  tags = {
    Name = "Nodejs-server"
  }
}

resource "aws_security_group" "nodejs_sg" {
  name        = "nodejs-sg"
  description = "Allow SSH, HTTP, HTTPS, Node.js, and MySQL"

  
  # SSH - ONLY from your IP address
  ingress {
    description = "SSH access from my IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    # cidr_blocks = ["143.105.102.150/32"] 
    cidr_blocks = [var.my_ip]
     # YOUR IP with /32 for single IP
  }
  
  # HTTP/Web access (public)
  ingress {
    description = "HTTP web access"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]  # Public web access
  }
  
  # HTTPS
  ingress {
    description = "HTTPS web access"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  # Node.js app port (if using custom port like 3000)
  ingress {
    description = "Node.js application port"
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  # MySQL port (optional - restrict this more if possible)
  ingress {
    description = "MySQL database access"
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    # cidr_blocks = ["143.105.102.150/32"]  # Only from your IP
     cidr_blocks = [var.my_ip]
  }
  
  # Allow all outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  tags = {
    Name = "nodejs-mysql-sg"
  }
}


# AMAZON LINUX
# data "aws_ami" "amazon_linux" {
#   most_recent = true
#   owners      = ["amazon"]

#   filter {
#     name   = "name"
#     values = ["amzn2-ami-hvm-*-x86_64-gp2"]
#   }

# }

#UBUNTU
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# ami = data.aws_ami.ubuntu.id

   
  tags = {
    Name = "Nodejs-server"
  }
}

resource "aws_security_group" "nodejs_sg" {
  name        = "nodejs-sg"
  description = "Allow SSH, HTTP, HTTPS, Node.js, and MySQL"

  
  # SSH - ONLY from your IP address
  ingress {
    description = "SSH access from my IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    # cidr_blocks = ["143.105.102.150/32"] 
    cidr_blocks = [var.my_ip]
     # YOUR IP with /32 for single IP
  }
  
  # HTTP/Web access (public)
  ingress {
    description = "HTTP web access"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]  # Public web access
  }
  
  # HTTPS
  ingress {
    description = "HTTPS web access"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  # Node.js app port (if using custom port like 3000)
  ingress {
    description = "Node.js application port"
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  # MySQL port (optional - restrict this more if possible)
  ingress {
    description = "MySQL database access"
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    # cidr_blocks = ["143.105.102.150/32"]  # Only from your IP
     cidr_blocks = [var.my_ip]
  }
  
  # Allow all outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  tags = {
    Name = "nodejs-mysql-sg"
  }
}


# AMAZON LINUX
# data "aws_ami" "amazon_linux" {
#   most_recent = true
#   owners      = ["amazon"]

#   filter {
#     name   = "name"
#     values = ["amzn2-ami-hvm-*-x86_64-gp2"]
#   }

# }

#UBUNTU
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# ami = data.aws_ami.ubuntu.id