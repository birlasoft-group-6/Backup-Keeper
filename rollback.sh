# 2. Create rollback.sh
cat << 'EOF' > ~/scripts/rollback.sh
#!/bin/bash
set -e

LIVE_DIR="$HOME/customer_data"
SAFETY_DIR="/tmp/pre_restore_safety"

if [ ! -d "$SAFETY_DIR" ]; then
    echo "ERROR: No pre-restore safety snapshot found to roll back to."
    exit 1
fi

rm -rf "${LIVE_DIR:?}/"*
cp -a "${SAFETY_DIR}/." "$LIVE_DIR/"

echo "ROLLBACK COMPLETE: Reverted to pre-restore state."
EOF

chmod +x ~/scripts/restore.sh ~/scripts/rollback.sh
