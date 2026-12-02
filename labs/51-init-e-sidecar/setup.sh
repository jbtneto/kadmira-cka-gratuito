#!/usr/bin/env bash
# Um Deployment que escreve log em arquivo (invisível para o kubectl logs) e um pod preso num init container.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns esteira; }
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace esteira
cat <<YAML | kubectl -n esteira apply -f -
apiVersion: apps/v1
kind: Deployment
metadata: { name: app }
spec:
  replicas: 1
  selector: { matchLabels: { app: app } }
  template:
    metadata: { labels: { app: app } }
    spec:
      terminationGracePeriodSeconds: 2
      containers:
        - name: app
          image: $IMG_BUSYBOX
          command: ["sh", "-c", "i=0; while true; do i=\$((i+1)); echo \"evento \$i registrado\" >> /var/log/app/app.log; sleep 2; done"]
          volumeMounts: [{ name: logs, mountPath: /var/log/app }]
      volumes:
        - { name: logs, emptyDir: {} }
---
apiVersion: v1
kind: Pod
metadata: { name: espera-banco }
spec:
  terminationGracePeriodSeconds: 2
  initContainers:
    - name: aguarda
      image: $IMG_BUSYBOX
      command: ["sh", "-c", "until nslookup banco.esteira.svc.cluster.local >/dev/null 2>&1; do echo aguardando o Service banco; sleep 3; done; echo banco encontrado"]
  containers:
    - { name: app, image: $IMG_BUSYBOX, command: ["sleep", "360000"] }
YAML
kubectl -n esteira rollout status deploy/app --timeout=120s
