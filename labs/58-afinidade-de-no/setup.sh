#!/usr/bin/env bash
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
# Labels nos workers: W1 é ssd/zona a, W2 é hdd/zona b.
limpar() {
  limpa_ns alocacao
  kubectl label node "$W1" "$W2" disco- zona- >/dev/null 2>&1 || true
}
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl label node "$W1" disco=ssd zona=a
kubectl label node "$W2" disco=hdd zona=b
kubectl create namespace alocacao
