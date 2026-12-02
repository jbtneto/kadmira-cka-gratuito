#!/usr/bin/env bash
# Um Deployment sem configuração nenhuma (cadastro) e outro que pede uma chave que não existe (fila).
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns cadastro; }
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace cadastro
cat <<YAML | kubectl -n cadastro apply -f -
apiVersion: apps/v1
kind: Deployment
metadata: { name: cadastro }
spec:
  replicas: 1
  selector: { matchLabels: { app: cadastro } }
  template:
    metadata: { labels: { app: cadastro } }
    spec:
      containers:
        - name: app
          image: $IMG_BUSYBOX
          command: ["sleep", "360000"]
---
apiVersion: v1
kind: ConfigMap
metadata: { name: fila-config }
data:
  url: amqp://fila:5672
---
apiVersion: apps/v1
kind: Deployment
metadata: { name: fila }
spec:
  replicas: 1
  selector: { matchLabels: { app: fila } }
  template:
    metadata: { labels: { app: fila } }
    spec:
      containers:
        - name: fila
          image: $IMG_BUSYBOX
          command: ["sleep", "360000"]
          env:
            - name: FILA_URL
              valueFrom:
                configMapKeyRef: { name: fila-config, key: URL }
YAML
kubectl -n cadastro rollout status deploy/cadastro --timeout=120s
espera 60 sh -c "kubectl -n cadastro get pods -l app=fila | grep -q CreateContainerConfigError"
