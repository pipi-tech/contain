#!/usr/bin/env bash
# contain demo — read-only, no VMs created or destroyed
set -euo pipefail

CONTAIN_BIN="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/bin/contain"

sep() { printf '\n%s\n\n' "___"; }

echo "===contain demo==="
echo "Backend: ${CONTAIN_DEFAULT_BACKEND:-virsh}"
sep

echo ">> contain check"
"$CONTAIN_BIN" check
sep

echo ">> contain list"
"$CONTAIN_BIN" list
sep

echo ">> contain plugins"
"$CONTAIN_BIN" plugins
sep

echo "To switch backends, edit config/defaults/contain.env:"
echo "  CONTAIN_DEFAULT_BACKEND=\"proxmox\""
echo "  CONTAIN_PROXMOX_HOST=\"ok\"    # hostname or IP of your Proxmox node"
