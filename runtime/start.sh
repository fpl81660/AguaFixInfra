set -euo pipefail
cd /opt/aguafix
exec 9>.deploy.lock
flock -w 300 9
/usr/bin/python3 /opt/aguafix/configure.py
docker compose pull --policy always api migrations
docker compose up -d --wait --wait-timeout 180
