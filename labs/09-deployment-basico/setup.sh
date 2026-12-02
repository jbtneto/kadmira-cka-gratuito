#!/usr/bin/env bash
# Um ReplicaSet com a tag da imagem errada e um Deployment com uma réplica.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns vitrine; }
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace vitrine
kubectl -n vitrine create deployment api --image="$IMG_NGINX" --replicas=1
cat <<YAML | kubectl -n vitrine apply -f -
apiVersion: apps/v1
kind: ReplicaSet
metadata: { name: fila }
spec:
  replicas: 2
  selector: { matchLabels: { app: fila } }
  template:
    metadata: { labels: { app: fila } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - { name: fila, image: "busybox:1.37-nao-existe", command: [sleep, "360000"] }
YAML
kubectl -n vitrine rollout status deploy/api --timeout=120s
