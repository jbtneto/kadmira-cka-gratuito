#!/usr/bin/env bash
# Um Deployment sem proteção contra manutenção e um nó marcado com disco=ssd.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns vigia; kubectl label node "$W1" "$W2" disco- >/dev/null 2>&1 || true; }
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace vigia
kubectl label node "$W1" disco=ssd
kubectl -n vigia create deployment atendimento --image="$IMG_NGINX" --replicas=3
kubectl -n vigia rollout status deploy/atendimento --timeout=120s
