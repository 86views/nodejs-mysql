#!/bin/bash

# Set project root
PROJECT_ROOT="/home/oluseun/projects/nodejs-mysql"

# Go to project root
cd "$PROJECT_ROOT" || { echo "Failed to cd to $PROJECT_ROOT"; exit 1; }

echo "Step 1: Creating config directory if it doesn't exist..."
mkdir -p config

echo "Step 2: Destroying existing Terraform resources..."
cd terraform || { echo "terraform dir not found"; exit 1; }
terraform destroy -auto-approve

echo "Step 3: Getting current key name from Terraform (to delete old key if exists)..."
KEY_NAME=$(terraform output -raw key_pair_name 2>/dev/null || echo "")
if [ -n "$KEY_NAME" ]; then
    echo "Deleting old AWS key pair: $KEY_NAME"
    aws ec2 delete-key-pair --key-name "$KEY_NAME" || echo "Failed to delete key pair (may not exist)"
else
    echo "No existing key name found in outputs"
fi

echo "Step 4: Removing old local key files..."
cd ..
rm -f config/nodejs-key*

echo "Step 5: COMPLETELY removing Terraform state..."
cd terraform
rm -rf .terraform .terraform.lock.hcl terraform.tfstate* *.tfstate* crash.log

echo "Step 6: Letting Terraform create everything fresh..."
terraform init
terraform apply -auto-approve

echo "Step 7: Waiting 5 minutes for instance to initialize..."
sleep 300

echo "Step 8: Showing outputs..."
terraform output

echo "Step 9: Verifying the key file..."
if [ -f "../config/nodejs-key" ]; then
    echo "Key file found:"
    ls -l ../config/nodejs-key
    echo "Local Fingerprint (SHA256):"
    ssh-keygen -lf ../config/nodejs-key
else
    echo "ERROR: Key file not found at ../config/nodejs-key"
    echo "Searching for key files..."
    find "$PROJECT_ROOT" -name "nodejs-key*" -type f
fi

echo "Step 10: Attempting SSH connection..."
INSTANCE_IP=$(terraform output -raw instance_public_ip 2>/dev/null)
if [ -n "$INSTANCE_IP" ]; then
    echo "Trying to connect to ec2-user@$INSTANCE_IP..."
    cd "$PROJECT_ROOT"
    ssh -o StrictHostKeyChecking=no -o ConnectTimeout=30 -i config/nodejs-key ec2-user@"$INSTANCE_IP" "echo '✅ Successfully connected to instance!' && hostname && uptime"
else
    echo "ERROR: Could not get instance IP from outputs"
fi

echo "Setup complete! Use 'terraform output ssh_command' for the correct connection command."