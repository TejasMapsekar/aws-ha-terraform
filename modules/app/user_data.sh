#!/bin/bash
# Boot script for each app instance: nginx serving a status page and /health.
# app_name and db_host are filled in by Terraform's templatefile().
# shellcheck disable=SC2154
set -euo pipefail

dnf install -y nginx nmap-ncat

TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 300")
meta() { curl -s -H "X-aws-ec2-metadata-token: $TOKEN" "http://169.254.169.254/latest/meta-data/$1"; }
INSTANCE_ID=$(meta instance-id)
AZ=$(meta placement/availability-zone)

# Database reachability is checked at boot and shown on the page.
if nc -z -w 3 "${db_host}" 5432; then DB="reachable"; else DB="NOT reachable"; fi

cat > /usr/share/nginx/html/index.html <<EOF
<!doctype html><html><head><meta charset="utf-8"><title>${app_name}</title></head>
<body style="font-family:sans-serif;max-width:40rem;margin:3rem auto">
<h1>${app_name}</h1>
<p>Served by <b>$INSTANCE_ID</b> in <b>$AZ</b>.</p>
<p>PostgreSQL (RDS Multi-AZ) at the private endpoint is <b>$DB</b> from this instance.</p>
<p>Refresh a few times: the load balancer spreads requests across availability zones.</p>
</body></html>
EOF

echo ok > /usr/share/nginx/html/health
systemctl enable --now nginx
