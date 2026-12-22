#!/usr/bin/env bash
# Switch how workers start: systemd socket activation or the sudo launcher.
#   ./switch.sh systemd | sudo | status
set -euo pipefail
cd "$(dirname "$0")"
mode="${1:-status}"
case "$mode" in
  systemd|sudo|status) ;;
  *) echo "usage: $0 systemd|sudo|status" >&2; exit 2 ;;
esac
exec docker compose exec cnt cnt-mode "$mode"
