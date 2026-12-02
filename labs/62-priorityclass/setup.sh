#!/usr/bin/env bash
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
# Um Deployment sem classe de prioridade. As classes criadas pelo aluno são do cluster: a limpeza apaga.
limpar() {
  limpa_ns prioridade
  kubectl delete priorityclass critica baixa --ignore-not-found >/dev/null 2>&1 || true
}
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace prioridade
kubectl -n prioridade create deployment pagamentos --image="$IMG_NGINX" --replicas=2
kubectl -n prioridade rollout status deploy/pagamentos --timeout=120s
