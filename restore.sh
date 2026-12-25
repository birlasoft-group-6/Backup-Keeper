# 1. Create restore.sh
cat << 'EOF' > ~/scripts/restore.sh
#!/bin/bash
set -e

REMOTE_HOST="group6-helper"
REMOTE_DIR="/home/ubuntu/backups"
LIVE_DIR="$HOME/customer_data"
SAFETY_DIR="/tmp/pre_restore_safety"
TMP_DIR="/tmp/restore_stage"

LATEST=$(ssh "$REMOTE_HOST" "ls -1t ${REMOTE_DIR}/backup_*.tar.gz 2>/dev/null | head -n 1")
if [ -z "$LATEST" ]; then
    echo "ERROR: No backup found on ${REMOTE_HOST}."
    exit 1
fi

# Save current live state first so rollback is possible
rm -rf "$SAFETY_DIR" "$TMP_DIR"
mkdir -p "$SAFETY_DIR" "$TMP_DIR"
cp -a "${LIVE_DIR}/." "$SAFETY_DIR/"

# Download and extract latest backup
scp -q "${REMOTE_HOST}:${LATEST}" "${TMP_DIR}/restore.tar.gz"
tar -xzf "${TMP_DIR}/restore.tar.gz" -C "$TMP_DIR"

# Replace live data with restored copy
rm -rf "${LIVE_DIR:?}/"*
cp -a "${TMP_DIR}/customer_data/." "$LIVE_DIR/"
rm -rf "$TMP_DIR"

echo "RESTORE COMPLETE from $(basename "$LATEST")."
echo "Pre-restore safety copy saved in: $SAFETY_DIR"
EOF
