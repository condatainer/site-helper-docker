#!/usr/bin/env bash
# A certificate your browser trusts, made with mkcert.
#   ./cert.sh create   make cert/cert.pem and cert/key.pem
#   ./cert.sh delete   remove the pair and the local CA that mkcert installed
set -euo pipefail
cd "$(dirname "$0")"

need_mkcert() {
  command -v mkcert >/dev/null || { echo "mkcert: command not found" >&2; exit 1; }
}

restart_if_up() {
  if [ -n "$(docker compose ps -q cnt 2>/dev/null)" ]; then
    docker compose restart
  fi
}

case "${1:-}" in
  create)
    need_mkcert
    echo "mkcert adds a local CA to this computer's trust store (system and browsers)."
    echo "It is removed by: ./cert.sh delete"
    mkcert -install
    mkcert -cert-file cert/cert.pem -key-file cert/key.pem localhost 127.0.0.1 ::1
    chmod 0644 cert/cert.pem cert/key.pem
    restart_if_up
    echo "Done. Open https://localhost:8443/" ;;
  delete)
    need_mkcert
    echo "Removing cert/cert.pem, cert/key.pem and the local CA from the trust store."
    rm -f cert/cert.pem cert/key.pem
    mkcert -uninstall
    restart_if_up
    echo "Done. nginx uses the built-in certificate again." ;;
  *)
    echo "usage: $0 create|delete" >&2
    exit 2 ;;
esac
