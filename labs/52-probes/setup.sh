#!/usr/bin/env bash
# atendimento sem probes; faturamento com uma liveness que nunca passa (reinicia para sempre).
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns central; }
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace central
kubectl -n central create deployment atendimento --image="$IMG_NGINX" --replicas=3
cat <<YAML | kubectl -n central apply -f -
apiVersion: apps/v1
kind: Deployment
metadata: { name: faturamento }
spec:
  replicas: 1
  selector: { matchLabels: { app: faturamento } }
  template:
    metadata: { labels: { app: faturamento } }
    spec:
      terminationGracePeriodSeconds: 2
      containers:
        - name: faturamento
          image: $IMG_BUSYBOX
          command: ["sh", "-c", "touch /tmp/pronto; sleep 360000"]
          livenessProbe:
            exec: { command: ["cat", "/tmp/vivo"] }
            initialDelaySeconds: 2
            periodSeconds: 3
            failureThreshold: 2
YAML
kubectl -n central rollout status deploy/atendimento --timeout=120s
espera 60 sh -c "[ \"\$(kubectl -n central get pods -l app=faturamento -o jsonpath='{.items[0].status.containerStatuses[0].restartCount}')\" -ge 1 ]"
