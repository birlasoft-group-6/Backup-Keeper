cat << 'EOF' > ~/scripts/check.sh
#!/bin/bash
set -e

REMOTE_HOST="group6-helper"
REMOTE_DIR="/home/ubuntu/backups"

LATEST=$(ssh "$REMOTE_HOST" "ls -1t ${REMOTE_DIR}/backup_*.tar.gz 2>/dev/null | head -n 1")

if [ -z "$LATEST" ]; then
    echo "FAIL: No backups found on ${REMOTE_HOST}."
    exit 1
fi

FILENAME=$(basename "$LATEST")
SIZE=$(ssh "$REMOTE_HOST" "du -h ${LATEST} | cut -f1")
MOD_EPOCH=$(ssh "$REMOTE_HOST" "stat -c %Y ${LATEST}")
AGE_MINS=$(( ($(date +%s) - MOD_EPOCH) / 60 ))

echo "Latest Backup : $FILENAME"
echo "Size          : $SIZE"
echo "Age           : ${AGE_MINS} minutes old"

ssh "$REMOTE_HOST" "cd ${REMOTE_DIR} && sha256sum -c ${FILENAME}.sha256"
EOF

chmod +x ~/scripts/check.sh
~/scripts/check.sh
