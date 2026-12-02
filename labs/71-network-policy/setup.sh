#!/usr/bin/env bash
# Três namespaces sem nenhuma política: tudo fala com tudo.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns dados app publico; }
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace dados
kubectl create namespace app
kubectl create namespace publico
kubectl label namespace app time=app
cria_app_eco dados db 1
cria_app_eco publico site 1
for p in api:api intruso:outro; do
  kubectl -n app run "${p%%:*}" --image="$IMG_BUSYBOX" --labels="papel=${p##*:}" --command -- sleep 360000
done
kubectl -n dados run vizinho --image="$IMG_BUSYBOX" --labels="papel=vizinho" --command -- sleep 360000
kubectl -n app wait --for=condition=Ready pod --all --timeout=120s
kubectl -n dados wait --for=condition=Ready pod --all --timeout=120s
