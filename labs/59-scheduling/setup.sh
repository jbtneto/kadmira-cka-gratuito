#!/usr/bin/env bash
# Segundo worker vira nó dedicado (taint + label). Um Deployment fica Pending por causa do seletor de nó.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() {
  limpa_ns agenda
  kubectl taint node "$W2" dedicado- >/dev/null 2>&1 || true
  kubectl label node "$W2" hardware- >/dev/null 2>&1 || true
  kubectl label node "$W1" "$W2" disco- >/dev/null 2>&1 || true
}
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl taint node "$W2" dedicado=gpu:NoSchedule
kubectl label node "$W2" hardware=gpu
kubectl create namespace agenda
cat <<YAML | kubectl -n agenda apply -f -
apiVersion: apps/v1
kind: Deployment
metadata: { name: relatorio }
spec:
  replicas: 1
  selector: { matchLabels: { app: relatorio } }
  template:
    metadata: { labels: { app: relatorio } }
    spec:
      nodeSelector: { disco: ssd }
      terminationGracePeriodSeconds: 2
      containers:
        - name: relatorio
          image: $IMG_BUSYBOX
          command: ["sleep", "360000"]
YAML
sleep 5
