#!/usr/bin/env bash
# Um Deployment que gasta CPU sem parar e não declara requests. Garante o metrics-server.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns pico; }
limpar
[ "${1:-}" = limpar ] && exit 0
garante_metrics_server
kubectl create namespace pico
cat <<YAML | kubectl -n pico apply -f -
apiVersion: apps/v1
kind: Deployment
metadata: { name: calculo }
spec:
  replicas: 1
  selector: { matchLabels: { app: calculo } }
  template:
    metadata: { labels: { app: calculo } }
    spec:
      terminationGracePeriodSeconds: 2
      containers:
        - name: calculo
          image: $IMG_BUSYBOX
          command: ["sh", "-c", "while true; do :; done"]
YAML
kubectl -n pico rollout status deploy/calculo --timeout=120s
