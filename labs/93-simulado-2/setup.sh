#!/usr/bin/env bash
# Monta o cenário do simulado 2 e marca a hora de início.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() {
  limpa_ns prova2
  kubectl delete clusterrole ver-nos --ignore-not-found >/dev/null 2>&1 || true
  kubectl delete clusterrolebinding inspetor-nos --ignore-not-found >/dev/null 2>&1 || true
  kubectl delete priorityclass alta --ignore-not-found >/dev/null 2>&1 || true
  kubectl delete pv pv-prova2 --ignore-not-found --wait=true >/dev/null 2>&1 || true
  kubectl uncordon "$W2" >/dev/null 2>&1 || true
  kubectl config delete-context prova2 >/dev/null 2>&1 || true
  rm -rf "$home/93"
}
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/93"
kubectl create namespace prova2
kubectl -n prova2 create serviceaccount inspetor
kubectl -n prova2 create deployment loja --image="$IMG_NGINX" --replicas=2
cria_app_eco prova2 api 1
kubectl -n prova2 run frente --image="$IMG_BUSYBOX" --labels="papel=front" --command -- sleep 360000
kubectl -n prova2 run outro --image="$IMG_BUSYBOX" --labels="papel=outro" --command -- sleep 360000
cat <<YAML | kubectl -n prova2 apply -f -
apiVersion: apps/v1
kind: Deployment
metadata: { name: fila }
spec:
  replicas: 2
  selector: { matchLabels: { app: fila } }
  template:
    metadata: { labels: { app: fila } }
    spec:
      terminationGracePeriodSeconds: 1
      nodeSelector: { fila: dedicada }
      containers:
        - { name: fila, image: $IMG_BUSYBOX, command: [slep, "360000"] }
YAML
kubectl -n prova2 rollout status deploy/loja --timeout=180s
kubectl -n prova2 wait --for=condition=Ready pod/frente pod/outro --timeout=180s
date +%s > "$home/93/.inicio"
