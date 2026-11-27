#!/usr/bin/env bash
# Prove the stack is highly available, the way you'd test it before go-live:
#   1. hammer the ALB once a second and count non-200 responses
#   2. terminate one app instance  -> ALB drains it, ASG launches a replacement
#   3. force an RDS Multi-AZ failover -> standby becomes primary in the other AZ
# Run from the repo root after `terraform apply`. Needs: aws cli, curl, terraform.
set -euo pipefail

URL=$(terraform output -raw app_url)
ASG=$(terraform output -raw asg_name)
DB=$(terraform output -raw db_endpoint | cut -d. -f1)
LOG=$(mktemp)

echo "Probing $URL every second (log: $LOG)"
( while true; do
    code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 3 "$URL" || echo 000)
    echo "$(date +%T) $code" >> "$LOG"; sleep 1
  done ) &
PROBE=$!
trap 'kill $PROBE 2>/dev/null' EXIT
sleep 10

VICTIM=$(aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
  --query 'AutoScalingGroups[0].Instances[0].InstanceId' --output text)
echo "Terminating app instance $VICTIM"
aws ec2 terminate-instances --instance-ids "$VICTIM" >/dev/null

echo "Forcing RDS failover on $DB"
aws rds reboot-db-instance --db-instance-identifier "$DB" --force-failover >/dev/null
aws rds wait db-instance-available --db-instance-identifier "$DB"

echo "Waiting for the ASG to be back to full healthy capacity..."
for _ in $(seq 1 60); do
  read -r healthy desired victim_left < <(aws autoscaling describe-auto-scaling-groups \
    --auto-scaling-group-names "$ASG" --output text --query \
    "AutoScalingGroups[0].[length(Instances[?HealthStatus=='Healthy' && LifecycleState=='InService']), DesiredCapacity, length(Instances[?InstanceId=='$VICTIM'])]")
  if [ "$healthy" -ge "$desired" ] && [ "$victim_left" -eq 0 ]; then
    break
  fi
  sleep 10
done

total=$(wc -l < "$LOG")
failed=$(grep -vc ' 200$' "$LOG" || true)
echo
echo "Requests: $total   non-200: $failed   availability: $(awk -v t="$total" -v f="$failed" 'BEGIN{printf "%.2f%%", (t-f)*100/t}')"
echo "New instances in ASG:"
aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
  --query 'AutoScalingGroups[0].Instances[].[InstanceId,AvailabilityZone,HealthStatus]' --output table
