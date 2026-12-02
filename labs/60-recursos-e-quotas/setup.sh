#!/usr/bin/env bash
# Um pod que pede 64 CPUs e um namespace cuja quota só deixa nascer 2 dos 4 pods de um Deployment.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns cota cota-cheia; kubectl delete priorityclass critico --ignore-not-found >/dev/null; }
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace cota
kubectl create namespace cota-cheia
kubectl -n cota-cheia create quota limite --hard=pods=2
cat <<YAML | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata: { name: enorme, namespace: cota }
spec:
  terminationGracePeriodSeconds: 2
  containers:
    - name: enorme
      image: $IMG_BUSYBOX
      command: ["sleep", "360000"]
      resources:
        requests: { cpu: "64", memory: 64Mi }
---
apiVersion: apps/v1
kind: Deployment
metadata: { name: lotado, namespace: cota-cheia }
spec:
  replicas: 4
  selector: { matchLabels: { app: lotado } }
  template:
    metadata: { labels: { app: lotado } }
    spec:
      terminationGracePeriodSeconds: 2
      containers:
        - { name: lotado, image: $IMG_BUSYBOX, command: ["sleep", "360000"] }
YAML
espera 90 sh -c "[ \"\$(kubectl -n cota-cheia get deploy lotado -o jsonpath='{.status.readyReplicas}')\" = 2 ]"
