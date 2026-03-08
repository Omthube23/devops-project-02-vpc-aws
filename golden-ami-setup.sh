#!/bin/bash
# ============================================================
# Golden AMI Setup Script - DevOps Project 02
# Run this on a base EC2 instance, then create an AMI from it.
# ============================================================

set -e
echo "========================================"
echo " Golden AMI Bootstrap - DevOps Project 02"
echo "========================================"

# 1. Update system packages
echo "[1/6] Updating system..."
sudo yum update -y

# 2. Install AWS CLI v2
echo "[2/6] Installing AWS CLI..."
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip -q awscliv2.zip
sudo ./aws/install
rm -rf awscliv2.zip aws/
aws --version

# 3. Install Apache Web Server
echo "[3/6] Installing Apache..."
sudo yum install -y httpd
sudo systemctl enable httpd
sudo systemctl start httpd
echo "Apache installed: $(httpd -v | head -1)"

# 4. Install Git
echo "[4/6] Installing Git..."
sudo yum install -y git
git --version

# 5. Install & configure CloudWatch Agent
echo "[5/6] Installing CloudWatch Agent..."
sudo yum install -y amazon-cloudwatch-agent

# Create CloudWatch agent config
sudo tee /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json > /dev/null <<'EOF'
{
  "agent": {
    "metrics_collection_interval": 60,
    "run_as_user": "cwagent"
  },
  "metrics": {
    "namespace": "CustomEC2Metrics",
    "metrics_collected": {
      "mem": {
        "measurement": ["mem_used_percent", "mem_available_percent"],
        "metrics_collection_interval": 60
      },
      "disk": {
        "measurement": ["used_percent"],
        "metrics_collection_interval": 60,
        "resources": ["/"]
      }
    }
  },
  "logs": {
    "logs_collected": {
      "files": {
        "collect_list": [
          {
            "file_path": "/var/log/httpd/access_log",
            "log_group_name": "/ec2/apache/access",
            "log_stream_name": "{instance_id}"
          },
          {
            "file_path": "/var/log/httpd/error_log",
            "log_group_name": "/ec2/apache/error",
            "log_stream_name": "{instance_id}"
          }
        ]
      }
    }
  }
}
EOF

# Start CloudWatch agent
sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a fetch-config -m ec2 \
  -s -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json

sudo systemctl enable amazon-cloudwatch-agent

# 6. Verify AWS SSM Agent
echo "[6/6] Checking SSM Agent..."
sudo yum install -y amazon-ssm-agent
sudo systemctl enable amazon-ssm-agent
sudo systemctl start amazon-ssm-agent
echo "SSM Agent status: $(systemctl is-active amazon-ssm-agent)"

# Install custom memory metrics script
sudo mkdir -p /opt/scripts
sudo tee /opt/scripts/push-memory-metrics.sh > /dev/null < scripts/push-memory-metrics.sh
sudo chmod +x /opt/scripts/push-memory-metrics.sh

# Add to crontab - runs every minute
(crontab -l 2>/dev/null; echo "* * * * * /opt/scripts/push-memory-metrics.sh >> /var/log/memory-metrics.log 2>&1") | crontab -

echo ""
echo "========================================"
echo " Golden AMI setup complete! ✅"
echo " Next: Stop this instance and create AMI"
echo "========================================"
