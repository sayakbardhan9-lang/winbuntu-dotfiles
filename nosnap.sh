#!/bin/bash

set -u

echo "=== Starting Snap Removal ==="

# 1. Remove all installed snap packages safely (no infinite loop)
echo "[1/4] Removing installed snap packages..."
if command -v snap >/dev/null 2>&1; then
    while true; do
        snaps=$(snap list 2>/dev/null | awk 'NR>1 {print $1}')
        [ -z "$snaps" ] && break

        removed_any=false
        for s in $snaps; do
            if sudo snap remove --purge "$s" 2>/dev/null; then
                removed_any=true
            fi
        done

        # Stop if remaining snaps are blocked or cannot be removed in this pass
        [ "$removed_any" = false ] && break
    done
fi

# 2. Stop snapd services and purge the daemon
echo "[2/4] Purging snapd daemon..."
sudo systemctl stop snapd.service snapd.socket snapd.seeded.service 2>/dev/null
sudo apt purge -y snapd

# 3. Clean leftover directories
echo "[3/4] Removing snap directories..."
rm -rf ~/snap
sudo rm -rf /snap /var/snap /var/lib/snapd /var/cache/snapd

# 4. Block snapd from being reinstalled during updates
echo "[4/4] Adding apt pin preference..."
sudo tee /etc/apt/preferences.d/nosnap.pref >/dev/null <<'EOF'
Package: snapd
Pin: release a=*
Pin-Priority: -10
EOF

echo "=== Snap has been completely removed! ==="
