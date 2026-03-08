#!/bin/bash
# ============================================================
# Userdata Script - DevOps Project 02
# Pulls web app from repo and starts Apache
# ============================================================

set -e

LOG_FILE="/var/log/userdata.log"
exec > >(tee -a $LOG_FILE) 2>&1

echo "[$(date)] Starting userdata execution..."

# Update system
yum update -y

# Install Apache if not already done via AMI
if ! systemctl is-active --quiet httpd; then
  yum install -y httpd
fi

# Pull app code from S3 or repo
# Uncomment and update the line below to pull from S3
# aws s3 cp s3://YOUR-BUCKET-NAME/app/ /var/www/html/ --recursive

# OR pull from GitHub repo
# git clone https://github.com/YOUR_USERNAME/devops-project-02-vpc-aws.git /tmp/app
# cp -r /tmp/app/html-web-app/* /var/www/html/

# For demo: write a basic health check page
echo "OK" > /var/www/html/health.html

# Set permissions
chown -R apache:apache /var/www/html/
chmod -R 755 /var/www/html/

# Start and enable Apache
systemctl start httpd
systemctl enable httpd

echo "[$(date)] Apache started successfully."
echo "[$(date)] Userdata script complete."
