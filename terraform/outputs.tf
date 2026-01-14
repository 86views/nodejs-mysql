# outputs.tf - Combined outputs for EC2 and S3
# ======================
# EC2 INSTANCE OUTPUTS
# ======================
output "instance_public_ip" {
  value       = aws_instance.nodejs_server.public_ip
  description = "Public IP address of the EC2 instance"
}

output "instance_private_ip" {
  value       = aws_instance.nodejs_server.private_ip
  description = "Private IP address of the EC2 instance"
}

output "instance_id" {
  value       = aws_instance.nodejs_server.id
  description = "ID of the EC2 instance"
}

output "instance_arn" {
  value       = aws_instance.nodejs_server.arn
  description = "ARN of the EC2 instance"
}

output "instance_az" {
  value       = aws_instance.nodejs_server.availability_zone
  description = "Availability zone where the instance is deployed"
}

# Primary SSH command (correct for ED25519 + Ubuntu)
output "ssh_command" {
  value       = "ssh -i /home/oluseun/projects/nodejs-mysql/config/nodejs-key -o StrictHostKeyChecking=no ubuntu@${aws_instance.nodejs_server.public_ip}"
  description = "Correct SSH command for Ubuntu instance (skips host key check for easier first connection)"
}

output "web_url_http" {
  value       = "http://${aws_instance.nodejs_server.public_ip}"
  description = "HTTP URL to access the web application (port 80)"
}

output "web_url_https" {
  value       = "https://${aws_instance.nodejs_server.public_ip}"
  description = "HTTPS URL to access the web application (port 443)"
}

output "nodejs_app_url" {
  value       = "http://${aws_instance.nodejs_server.public_ip}:3000"
  description = "URL to access the Node.js application on port 3000"
}

# ======================
# SECURITY GROUP OUTPUTS
# ======================
output "security_group_id" {
  value       = aws_security_group.nodejs_sg.id
  description = "ID of the security group"
}

output "security_group_name" {
  value       = aws_security_group.nodejs_sg.name
  description = "Name of the security group"
}

output "security_group_arn" {
  value       = aws_security_group.nodejs_sg.arn
  description = "ARN of the security group"
}

# ======================
# KEY PAIR OUTPUTS
# ======================
output "key_pair_name" {
  value       = aws_key_pair.nodejs_kp.key_name
  description = "Name of the key pair created for SSH access"
}

output "key_pair_id" {
  value       = aws_key_pair.nodejs_kp.key_pair_id
  description = "ID of the key pair"
}

output "key_file_path" {
  value       = local_file.nodejs_pem.filename
  description = "Local file path to the private key (ED25519 OpenSSH format)"
}

output "key_permissions_command" {
  value       = "chmod 400 ${local_file.nodejs_pem.filename}"
  description = "Command to set proper permissions on the private key"
}

# ======================
# S3 BUCKET OUTPUTS
# ======================
output "s3_app_bucket_name" {
  value       = try(aws_s3_bucket.nodejs_app_bucket.bucket, "Not created")
  description = "Name of the S3 bucket for application assets"
}

output "s3_app_bucket_arn" {
  value       = try(aws_s3_bucket.nodejs_app_bucket.arn, "Not created")
  description = "ARN of the S3 application bucket"
}

output "s3_app_bucket_region" {
  value       = try(aws_s3_bucket.nodejs_app_bucket.region, "Not created")
  description = "Region of the S3 application bucket"
}

output "s3_app_bucket_domain_name" {
  value       = try(aws_s3_bucket.nodejs_app_bucket.bucket_domain_name, "Not created")
  description = "Domain name of the S3 application bucket"
}

output "s3_app_bucket_url" {
  value       = try("https://${aws_s3_bucket.nodejs_app_bucket.bucket}.s3.${aws_s3_bucket.nodejs_app_bucket.region}.amazonaws.com", "Not created")
  description = "Full URL of the S3 application bucket"
}

output "s3_logs_bucket_name" {
  value       = try(aws_s3_bucket.app_logs_bucket.bucket, "Not created")
  description = "Name of the S3 bucket for application logs"
}

output "s3_logs_bucket_arn" {
  value       = try(aws_s3_bucket.app_logs_bucket.arn, "Not created")
  description = "ARN of the S3 logs bucket"
}

output "s3_logs_bucket_lifecycle_days" {
  value       = 1
  description = "Number of days before logs are automatically deleted"
}

# ======================
# S3 OBJECTS OUTPUTS
# ======================
output "uploaded_images_count" {
  value       = try(length(local.image_files), 0)
  description = "Number of image files uploaded to S3"
}

output "uploaded_images_list" {
  value       = try(local.image_files, [])
  description = "List of image files uploaded to S3"
  sensitive   = false
}

output "s3_images_base_url" {
  value       = try("https://${aws_s3_bucket.nodejs_app_bucket.bucket}.s3.${aws_s3_bucket.nodejs_app_bucket.region}.amazonaws.com/images/", "Not created")
  description = "Base URL for accessing uploaded images"
}

output "s3_object_ids" {
  value       = try([for obj in aws_s3_object.nodejs_app_objects : obj.id], [])
  description = "List of S3 object IDs for uploaded images"
}

# ======================
# USEFUL COMMANDS OUTPUTS
# ======================
output "upload_to_s3_command" {
  value       = try("aws s3 sync ./dist/ s3://${aws_s3_bucket.nodejs_app_bucket.bucket}/ --delete", "S3 bucket not created")
  description = "Command to upload/distribute files to S3 bucket"
}

output "list_s3_contents_command" {
  value       = try("aws s3 ls s3://${aws_s3_bucket.nodejs_app_bucket.bucket}/ --recursive", "S3 bucket not created")
  description = "Command to list all files in S3 bucket"
}

output "mysql_connection_command" {
  value       = "mysql -h ${aws_db_instance.node_rds_instance.endpoint} -u ${aws_db_instance.node_rds_instance.username} -p"
  description = "MySQL connection command to RDS database"
}

output "scp_upload_command" {
  value       = "scp -i /home/oluseun/projects/nodejs-mysql/config/nodejs-key -r ./local/files ubuntu@${aws_instance.nodejs_server.public_ip}:/home/ubuntu/"
  description = "Command to upload files to EC2 instance via SCP (correct for Ubuntu)"
}

# ======================
# RDS OUTPUTS
# =====================
output "rds_endpoint" {
  description = "The endpoint of the RDS instance"
  value       = local.rds_endpoint
}

output "rds_hostname" {
  description = "The hostname of the RDS instance (without port)"
  value       = try(split(":", aws_db_instance.node_rds_instance.endpoint)[0], aws_db_instance.node_rds_instance.endpoint)
}

output "rds_port" {
  description = "The port on which the RDS instance accepts connections"
  value       = aws_db_instance.node_rds_instance.port
}

output "rds_username" {
  description = "The master username for the RDS instance"
  value       = aws_db_instance.node_rds_instance.username
  sensitive   = true
}

output "rds_database_name" {
  description = "The name of the initial database"
  value       = aws_db_instance.node_rds_instance.db_name
}

output "rds_identifier" {
  description = "The RDS instance identifier"
  value       = aws_db_instance.node_rds_instance.identifier
}

output "rds_connection_string" {
  description = "MySQL connection string"
  value       = "mysql://${aws_db_instance.node_rds_instance.username}:${aws_db_instance.node_rds_instance.password}@${aws_db_instance.node_rds_instance.endpoint}/${aws_db_instance.node_rds_instance.db_name}"
  sensitive   = true
}

output "rds_security_group_id" {
  description = "ID of the RDS security group"
  value       = try(aws_security_group.node_rds_sg.id, "Not created")
}

# ======================
# SUMMARY OUTPUTS
# ======================
output "deployment_summary" {
  value = <<-EOT
    ==========================================
    NODE.JS + MYSQL DEPLOYMENT SUMMARY
    ==========================================
    EC2 Instance (Ubuntu):
      Public IP:    ${aws_instance.nodejs_server.public_ip}
      SSH Command:  ssh -i /home/oluseun/projects/nodejs-mysql/config/nodejs-key -o StrictHostKeyChecking=no ubuntu@${aws_instance.nodejs_server.public_ip}
      Web URL:      http://${aws_instance.nodejs_server.public_ip}
      Node.js URL:  http://${aws_instance.nodejs_server.public_ip}:3000
    
    S3 Buckets:
      App Bucket:   ${try(aws_s3_bucket.nodejs_app_bucket.bucket, "Not created")}
      Logs Bucket:  ${try(aws_s3_bucket.app_logs_bucket.bucket, "Not created")}

    RDS MySQL:
      Endpoint:     ${aws_db_instance.node_rds_instance.endpoint}
      Port:         ${aws_db_instance.node_rds_instance.port}
      Database:     ${aws_db_instance.node_rds_instance.db_name}
      Username:     ${aws_db_instance.node_rds_instance.username}
      Identifier:   ${aws_db_instance.node_rds_instance.identifier}
    
    Security:
      Key Pair:     ${aws_key_pair.nodejs_kp.key_name}
      Key File:     ${local_file.nodejs_pem.filename}
      SSH Access:   Restricted to your IP (via var.my_ip)
    
    ==========================================
    EOT
  description = "Complete deployment summary"
}

output "quick_start_commands" {
  value = <<-EOT
    Quick Start Commands:
    1. Set key permissions: chmod 400 /home/oluseun/projects/nodejs-mysql/config/nodejs-key
    2. SSH to instance:     ssh -i /home/oluseun/projects/nodejs-mysql/config/nodejs-key -o StrictHostKeyChecking=no ubuntu@${aws_instance.nodejs_server.public_ip}
    3. Access web app:      open http://${aws_instance.nodejs_server.public_ip}:3000
    4. Upload to S3:        aws s3 cp ./file.txt s3://${try(aws_s3_bucket.nodejs_app_bucket.bucket, "bucket-name")}/
    5. Connect to MySQL:    mysql -h ${aws_db_instance.node_rds_instance.endpoint} -u ${aws_db_instance.node_rds_instance.username} -p
    EOT
  description = "Quick start commands for the deployment"
}

# ======================
# CONDITIONAL OUTPUTS
# ======================
output "all_bucket_names" {
  value = [
    try(aws_s3_bucket.nodejs_app_bucket.bucket, ""),
    try(aws_s3_bucket.app_logs_bucket.bucket, "")
  ]
  description = "List of all S3 bucket names created"
}

output "all_bucket_arns" {
  value = [
    try(aws_s3_bucket.nodejs_app_bucket.arn, ""),
    try(aws_s3_bucket.app_logs_bucket.arn, "")
  ]
  description = "List of all S3 bucket ARNs"
}

# ======================
# TROUBLESHOOTING OUTPUTS
# ======================
output "troubleshooting_commands" {
  value = <<-EOT
    Troubleshooting Commands:
    1. Check instance status: aws ec2 describe-instances --instance-ids ${aws_instance.nodejs_server.id}
    2. View security group:   aws ec2 describe-security-groups --group-ids ${aws_security_group.nodejs_sg.id}
    3. Test SSH (verbose):    ssh -i /home/oluseun/projects/nodejs-mysql/config/nodejs-key -v ubuntu@${aws_instance.nodejs_server.public_ip}
    4. Test web server:       curl -v http://${aws_instance.nodejs_server.public_ip}:3000
    5. Test RDS connection:   mysql -h ${aws_db_instance.node_rds_instance.endpoint} -u ${aws_db_instance.node_rds_instance.username} -p -e "SHOW DATABASES;"
    6. Check app logs:        ssh -i /home/oluseun/projects/nodejs-mysql/config/nodejs-key ubuntu@${aws_instance.nodejs_server.public_ip} "pm2 logs"
    EOT
  description = "Useful troubleshooting commands"
}

# ======================
# APPLICATION INFO OUTPUTS
# ======================
output "application_directory" {
  value       = "/home/ubuntu/nodejs-mysql"
  description = "Path to the application directory on the Ubuntu instance"
}

output "application_log_file" {
  value       = "/home/ubuntu/nodejs-mysql/app.log"
  description = "Path to the application log file on the Ubuntu instance"
}

output "pm2_status_command" {
  value       = "ssh -i /home/oluseun/projects/nodejs-mysql/config/nodejs-key ubuntu@${aws_instance.nodejs_server.public_ip} 'pm2 status'"
  description = "Command to check PM2 status on the Ubuntu instance"
}

output "pm2_logs_command" {
  value       = "ssh -i /home/oluseun/projects/nodejs-mysql/config/nodejs-key ubuntu@${aws_instance.nodejs_server.public_ip} 'pm2 logs'"
  description = "Command to view PM2 logs on the Ubuntu instance"
}