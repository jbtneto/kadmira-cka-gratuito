#!/usr/bin/env bash
# Solução comentada do lab 09.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=vitrine

# 1) O comando create deployment não aceita label extra. Gera o YAML, acrescenta o label no template e aplica.
kubectl -n $ns create deployment web --image="$IMG_NGINX" --replicas=3 --dry-run=client -o yaml |
  sed 's/^        app: web$/        app: web\n        camada: front/' | kubectl apply -f -
kubectl -n $ns rollout status deploy/web --timeout=120s

# 2) Os pods estão em ErrImagePull: a tag não existe. Corrige a imagem no ReplicaSet...
kubectl -n $ns describe pod -l app=fila | grep -m1 -i "failed\|pull" || true
kubectl -n $ns set image rs/fila fila="$IMG_BUSYBOX"
#    ...e apaga os pods. O ReplicaSet não troca pod que já existe: só usa o template novo em pod novo.
kubectl -n $ns delete pod -l app=fila --wait=false
espera 120 sh -c "[ \"\$(kubectl -n $ns get rs fila -o jsonpath='{.status.readyReplicas}')\" = 2 ]"

# 3) Escalar não cria ReplicaSet novo: o atual cresce.
kubectl -n $ns scale deployment api --replicas=4
kubectl -n $ns rollout status deploy/api --timeout=120s
kubectl -n $ns get deploy,rs
