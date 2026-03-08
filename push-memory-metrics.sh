#!/bin/bash
# ============================================================
# Custom Memory Metrics → AWS CloudWatch
# Run via cron every minute: * * * * * /opt/scripts/push-memory-metrics.sh
# ============================================================

REGION="ap-south-1"        # Change to your AWS region
NAMESPACE="CustomEC2Metrics"
INSTANCE_ID=$(curl -s http://169.254.169.254/latest/meta-data/instance-id)

# Get memory stats (in KB)
MEM_TOTAL=$(grep MemTotal /proc/meminfo | awk '{print $2}')
MEM_FREE=$(grep MemFree /proc/meminfo | awk '{print $2}')
MEM_AVAILABLE=$(grep MemAvailable /proc/meminfo | awk '{print $2}')
MEM_USED=$((MEM_TOTAL - MEM_AVAILABLE))
MEM_USED_PERCENT=$(echo "scale=2; $MEM_USED * 100 / $MEM_TOTAL" | bc)

echo "Instance: $INSTANCE_ID | MemUsed: ${MEM_USED}KB (${MEM_USED_PERCENT}%)"

# Push to CloudWatch
aws cloudwatch put-metric-data \
  --region "$REGION" \
  --namespace "$NAMESPACE" \
  --metric-name "MemoryUsedPercent" \
  --dimensions InstanceId="$INSTANCE_ID" \
  --value "$MEM_USED_PERCENT" \
  --unit "Percent"

aws cloudwatch put-metric-data \
  --region "$REGION" \
  --namespace "$NAMESPACE" \
  --metric-name "MemoryUsedMB" \
  --dimensions InstanceId="$INSTANCE_ID" \
  --value "$((MEM_USED / 1024))" \
  --unit "Megabytes"

echo "Metrics pushed to CloudWatch at $(date)"
