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


2.verify_report.py_---------------------------------------
(cd ~/customer_data && sha256sum * > ~/scripts/manifest.sha256)

cat << 'EOF' > ~/scripts/verify_report.py
#!/usr/bin/env python3
import hashlib
import os
import shutil
import subprocess
import sys
import tarfile

REMOTE_HOST = "group6-helper"
REMOTE_DIR = "/home/ubuntu/backups"
TMP_DIR = "/tmp/backup_verify"
MANIFEST_PATH = os.path.expanduser("~/scripts/manifest.sha256")

def sha256_file(filepath):
    h = hashlib.sha256()
    with open(filepath, "rb") as f:
        for chunk in iter(lambda: f.read(8192), b""):
            h.update(chunk)
    return h.hexdigest()

def main():
    if os.path.exists(TMP_DIR):
        shutil.rmtree(TMP_DIR)
    os.makedirs(TMP_DIR, exist_ok=True)

    cmd = f"ls -1t {REMOTE_DIR}/backup_*.tar.gz 2>/dev/null | head -n 1"
    latest = subprocess.check_output(["ssh", REMOTE_HOST, cmd], text=True).strip()
    if not latest:
        print("FINAL RESULT   : FAIL (No backups found)")
        sys.exit(1)

    archive_name = os.path.basename(latest)
    local_archive = os.path.join(TMP_DIR, archive_name)

    subprocess.run(["scp", "-q", f"{REMOTE_HOST}:{latest}", local_archive], check=True)
    with tarfile.open(local_archive, "r:gz") as tar:
        tar.extractall(path=TMP_DIR)

    extracted_dir = os.path.join(TMP_DIR, "customer_data")
    expected = {}
    with open(MANIFEST_PATH, "r") as f:
        for line in f:
            if line.strip():
                digest, fname = line.strip().split(None, 1)
                expected[fname] = digest

    actual_files = set(os.listdir(extracted_dir))
    expected_files = set(expected.keys())

    missing = expected_files - actual_files
    extra = actual_files - expected_files
    mismatched = [
        fn for fn in (expected_files & actual_files)
        if sha256_file(os.path.join(extracted_dir, fn)) != expected[fn]
    ]

    print("=== BACKUP VERIFICATION REPORT ===")
    print(f"Archive Tested : {archive_name}")
    print(f"Missing Files  : {list(missing) or 'None'}")
    print(f"Extra Files    : {list(extra) or 'None'}")
    print(f"Corrupted Files: {mismatched or 'None'}")

    shutil.rmtree(TMP_DIR)

    if missing or extra or mismatched:
        print("FINAL RESULT   : FAIL")
        sys.exit(1)
    print("FINAL RESULT   : PASS")

if __name__ == "__main__":
    main()
EOF

chmod +x ~/scripts/verify_report.py
python3 ~/scripts/verify_report.py

.

