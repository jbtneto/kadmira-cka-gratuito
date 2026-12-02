#!/usr/bin/env bash
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
# Dois pods soltos. O UID de cada um fica guardado para provar que não foram recriados.
limpar() { limpa_ns tamanho; }
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace tamanho
cat <<YAML | kubectl -n tamanho apply -f -
apiVersion: v1
kind: Pod
metadata: { name: api }
spec:
  containers:
    - name: api
      image: $IMG_NGINX
      resources:
        requests: { cpu: 100m, memory: 32Mi }
        limits: { cpu: 200m, memory: 64Mi }
---
apiVersion: v1
kind: Pod
metadata: { name: cache }
spec:
  containers:
    - name: cache
      image: $IMG_NGINX
      resizePolicy:
        - { resourceName: memory, restartPolicy: RestartContainer }
      resources:
        requests: { cpu: 50m, memory: 32Mi }
        limits: { cpu: 100m, memory: 64Mi }
YAML
kubectl -n tamanho wait --for=condition=Ready pod --all --timeout=120s
kubectl -n tamanho create configmap origem --from-literal=api="$(jp tamanho pod/api '{.metadata.uid}')" --from-literal=cache="$(jp tamanho pod/cache '{.metadata.uid}')"
