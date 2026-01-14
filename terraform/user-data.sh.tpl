#!/bin/bash
set -e # Exit on any error
exec > >(tee /var/log/user-data.log)
exec 2>&1
echo "🚀 Starting user data script..."

# Store database variables (passed from Terraform)
DB_ENDPOINT="${DB_ENDPOINT}"
DB_USERNAME="${DB_USERNAME}"
DB_PASSWORD="${DB_PASSWORD}"
DB_NAME="${DB_NAME}"

# --- Update system ---
echo "Updating system..."
sudo yum update -y

# --- Install prerequisites ---
echo "Installing prerequisites..."
# Add NodeSource repository for Node.js 20.x
curl -fsSL https://rpm.nodesource.com/setup_20.x | sudo bash -

# Install MySQL client (Amazon Linux 2)
sudo yum install -y gcc-c++ make git nodejs nmap-ncat
sudo yum install -y https://dev.mysql.com/get/mysql80-community-release-el7-7.noarch.rpm
sudo yum install -y mysql-community-client

# --- Clone the repository ---
echo "Cloning repository..."
sudo mkdir -p /home/ec2-user/nodejs-mysql
sudo git clone https://github.com/86views/nodejs-mysql.git /home/ec2-user/nodejs-mysql
cd /home/ec2-user/nodejs-mysql

# --- Create .env file dynamically ---
echo "Creating .env file..."
cat > .env <<EOT
DB_HOST=\${DB_ENDPOINT}  # Note: Use DB_HOST, not DB_ENDPOINT (your app expects DB_HOST)
DB_USER=\${DB_USERNAME}  # Note: Your app expects DB_USER, not DB_USERNAME
DB_PASS=\${DB_PASSWORD}  # Note: Your app expects DB_PASS, not DB_PASSWORD
DB_NAME=\${DB_NAME}
TABLE=users
PORT=3000
EOT

# Set secure permissions
sudo chmod 600 .env
sudo chown -R ec2-user:ec2-user /home/ec2-user/nodejs-mysql

# --- Install Node dependencies ---
echo "Installing npm dependencies..."
sudo -u ec2-user npm install

# --- Extract hostname from endpoint ---
DB_HOST_ONLY=\$(echo "\${DB_ENDPOINT}" | cut -d: -f1)
DB_PORT=\$(echo "\${DB_ENDPOINT}" | cut -d: -f2)

# --- Wait for RDS readiness ---
echo "Waiting for RDS database to be ready..."
MAX_RETRIES=60
RETRY_INTERVAL=10
COUNT=0

while ! nc -z "\$DB_HOST_ONLY" 3306; do
  COUNT=\$((COUNT + 1))
  if [ \$COUNT -ge \$MAX_RETRIES ]; then
    echo "❌ Database not reachable after \$((MAX_RETRIES * RETRY_INTERVAL / 60)) minutes. Exiting..."
    exit 1
  fi
  echo "Database not ready yet... retrying in \$RETRY_INTERVAL s (attempt \$COUNT/\$MAX_RETRIES)"
  sleep \$RETRY_INTERVAL
done
echo "✅ Database is ready!"


# --- Test database connection (securely) ---
echo "Testing database connection..."
# Create temporary .my.cnf with secure permissions
TEMP_MYCNF=$$(mktemp /tmp/my.cnf.XXXXXX)
cat > "$${TEMP_MYCNF}" <<EOF
[client]
user=${DB_USERNAME}
password=${DB_PASSWORD}
host=${DB_HOST}
port=3306
EOF
chmod 600 "$${TEMP_MYCNF}"
if mysql --defaults-file="$${TEMP_MYCNF}" -e "SHOW DATABASES;" > /dev/null 2>&1; then
    echo "✅ Database connection successful!"
else
    echo "❌ Database connection failed!"
    rm -f "$${TEMP_MYCNF}"
    exit 1
fi
# Remove temporary credentials file
rm -f "$${TEMP_MYCNF}"

# --- Create systemd service ---
echo "Creating systemd service..."
sudo tee /etc/systemd/system/nodejs-app.service > /dev/null <<EOT
[Unit]
Description=Node.js MySQL Application
After=network.target

[Service]
Type=simple
User=ec2-user
WorkingDirectory=/home/ec2-user/nodejs-mysql
EnvironmentFile=/home/ec2-user/nodejs-mysql/.env
ExecStart=/usr/bin/node server.js
Restart=always
RestartSec=10
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOT

# --- Enable and start service ---
sudo systemctl daemon-reload
sudo systemctl enable nodejs-app
sudo systemctl start nodejs-app

# --- Setup log rotation ---
sudo tee /etc/logrotate.d/nodejs-app > /dev/null <<EOT
/home/ec2-user/nodejs-mysql/app.log {
    daily
    rotate 7
    compress
    delaycompress
    missingok
    notifempty
    create 644 ec2-user ec2-user
}
EOT

echo "🎉 User data script completed successfully!"
echo "To check application status: sudo systemctl status nodejs-app"
echo "To view application logs: sudo journalctl -u nodejs-app -f"