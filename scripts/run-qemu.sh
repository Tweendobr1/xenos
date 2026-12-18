#!/usr/bin/env bash
#
# Boot the most recent ISO in QEMU (Linux host with KVM).
#
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/.."

ISO="$(ls -1t out/*.iso 2>/dev/null | head -n1 || true)"
[[ -n "$ISO" ]] || { echo "No ISO in out/. Run ./build.sh first." >&2; exit 1; }

exec qemu-system-x86_64 \
    -m 4096 \
    -smp 2 \
    -enable-kvm \
    -cpu host \
    -cdrom "$ISO" \
    -boot d \
    -vga virtio \
    "$@"
